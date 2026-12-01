extends Node
## Camera rig of scene "station_hall" (scene config CAMERA_RIG): a RAIL camera in the manner of
## casino/camera_rail.gd (read its header): the pose is a function of WHERE THE WALKER IS.
## His progress s (0 at Plan.START on the south platform, 1 at GOAL, the foot of the MERIDIAN
## stair at the hall's west end) picks a point on the rail:
##   s (walker) -> frame guard (never move on further than keeps him in the frame)
##              -> critically damped spring in time (FOLLOW_W)
##              -> ease_s(): slow start, so the first steps still show the entry frame
##              -> pose_at(e): natural cubic splines through the RAIL knots
## Unlike the casino, every channel is keyed directly: position, yaw, pitch, focal length and
## the principal point (the lens shift that keeps verticals vertical while framing low or high).
## The rail: the entry frame looks west-north-west from the hall's south-east corner (the glass
## wall glowing on the right, the train standing in front of it, the west tunnel mouth and the
## MERIDIAN stair ahead); as he walks west the camera trails him along the south platform and
## swings left, so the colonnade's openings (the red sky) and the stair come into the frame.
## Off the line (the footbridge, the north platform) the guard holds the progress back so he
## stays in the frame.
##
## Debug args (as the casino's):
##   --pose=entry|mid|end              a fixed pose (mid = e 0.5, end = e 1)
##   --pose=x,y,z,yaw,pitch,f,ppu,ppv  any fixed pose: position (m), yaw to the RIGHT of looking
##                                     down -Z and pitch DOWN in degrees, focal length (px),
##                                     principal point (px). Looking west is yaw -90.
##   --rail=S                          put the walker at progress S on his line to GOAL
##   --walker=x,z[,yaw_deg]            put the walker at a world point (walk checks)
##   --par=mx,my                       fixed mouse parallax, -1..1 each
##   --cam-shift=x,y,z                 extra offset in world axes (tools/holes.py)
##   --rail-log[=N|all]                print the pose every Nth frame
##   --rail-dump=N                     print N + 1 poses along the rail (tools/rail_sheet.py)

const Builder = preload("res://scripts/builder.gd")
const Plan = preload("res://station_hall/plan.gd")
const Sim = preload("res://scripts/sim.gd")

## [x, y, z, yaw right deg, pitch down deg, focal px, principal point u, v]
const ENTRY := [34.5, 4.4, 32.0, -62.0, 0.0, 1000.0, 620.0, 540.0]

## where the walk ends (s = 1): in front of the MERIDIAN stair's foot
const GOAL := Vector3(-15.0, 0.0, 26.0)

## Rail knots: [e, x, y, z, yaw right deg, pitch down deg, focal px, ppu, ppv]. The first
## knot is ENTRY (rebuilt from it when the splines are solved).
const RAIL := [
	[0.00, 34.5, 4.4, 32.0, -62.0, 0.0, 1000.0, 620.0, 540.0],
	[0.40, 24.0, 4.4, 30.5, -70.0, 0.0, 980.0, 660.0, 530.0],
	[0.75, 12.0, 4.5, 27.0, -83.0, 0.0, 940.0, 760.0, 515.0],
	[1.00, 3.0, 4.6, 24.0, -95.0, 0.0, 900.0, 860.0, 500.0],
]
const END_SLOPE := 0.6
const GUARD_FREE := [300.0, 60.0, 80.0]
const GUARD_HOLD := [120.0, 15.0, 20.0]
const WALKER_H := 1.9
const FOLLOW_W := 2.2
const PARALLAX_SMOOTH := 3.0

var camera: Camera3D
var look
var debug_shift := Vector3.ZERO
var parallax_amp := Vector2.ZERO
var parallax := Vector2.ZERO
var s_cam := 0.0
var s_vel := 0.0
var _fixed: Array = []
var _par_fixed := false
var _log := 0
var _live := false
var _frame := 0
var _mouse_in := true

static var _m2: Array = []
static var _k: Array = []


func setup(p_look, cfg: GDScript, opts: Dictionary) -> void:
	look = p_look
	camera = look.camera
	camera.set_meta("walk_yaw", true)   # scripts/actors/player.gd: walk relative to this camera's yaw
	add_to_group("station_hall_camera")
	parallax_amp = cfg.PARALLAX
	if opts.has("rail-log"):
		var lv := String(opts["rail-log"])
		_log = 1 if lv == "all" else (10 if lv == "1" else maxi(int(lv), 1))
	_live = opts.has("player-test")
	if opts.has("cam-shift"):
		var c: Array = Array(String(opts["cam-shift"]).split(",")).map(func(s): return float(s))
		debug_shift = Vector3(c[0], c[1], c[2])
	if opts.has("par"):
		var c2: Array = Array(String(opts["par"]).split(",")).map(func(s): return float(s))
		parallax = Vector2(clampf(c2[0], -1.0, 1.0) * parallax_amp.x, -clampf(c2[1], -1.0, 1.0) * parallax_amp.y)
		_par_fixed = true
	if opts.has("pose"):
		var name := String(opts["pose"])
		if name == "entry":
			_fixed = ENTRY
		elif name == "mid":
			_fixed = pose_at(0.5)
		elif name == "end":
			_fixed = pose_at(1.0)
		else:
			var v: Array = Array(name.split(",")).map(func(s): return float(s))
			if v.size() >= 8:
				_fixed = v
			else:
				push_error("[station_hall] --pose needs entry, mid, end or 8 numbers")
	if opts.has("rail"):
		_place_walker_rail(clampf(float(opts["rail"]), 0.0, 1.0))
	if opts.has("walker"):
		var w: Array = Array(String(opts["walker"]).split(",")).map(func(s): return float(s))
		_place_walker(Vector3(w[0], 0.0, w[1]), deg_to_rad(w[2]) if w.size() > 2 else NAN)
	s_cam = _target_progress()
	s_vel = 0.0
	_update(0.0)
	var p: Array = _fixed if not _fixed.is_empty() else pose_at(ease_s(s_cam))
	print("[rail] s=%.4f e=%.4f pose=%s" % [s_cam, ease_s(s_cam), _fmt(p)])
	if opts.has("rail-dump"):
		var n: int = maxi(int(opts["rail-dump"]), 1)
		for i in n + 1:
			var si: float = float(i) / n
			var w2: Vector3 = Plan.START.lerp(GOAL, si)
			print("[rail-dump] s=%.4f e=%.4f pose=%s walker=%.3f,%.3f,%.3f" % [si, ease_s(si), _fmt(pose_at(ease_s(si))), w2.x, w2.y, w2.z])


static func _fmt(pose: Array) -> String:
	return ",".join(PackedStringArray(pose.map(func(x): return "%.4f" % x)))


# ---------------------------------------------------------------------------------------
# the rail (static)
# ---------------------------------------------------------------------------------------

static func ease_s(s: float) -> float:
	s = clampf(s, 0.0, 1.0)
	return (3.0 - END_SLOPE) * s * s + (END_SLOPE - 2.0) * s * s * s


static func pose_at(e: float) -> Array:
	if e <= 0.0:
		return ENTRY
	e = clampf(e, 0.0, 1.0)
	var c: Array = []
	for ch in range(1, 9):
		c.append(_spline(ch, e))
	return c


## Frame pixel of world point p seen from a pose (Vector2.INF if behind the camera).
static func project(pose: Array, p: Vector3) -> Vector2:
	var basis := Basis.from_euler(Vector3(deg_to_rad(-float(pose[4])), deg_to_rad(-float(pose[3])), 0.0))
	var q: Vector3 = (p - Vector3(pose[0], pose[1], pose[2])) * basis
	if -q.z < 0.05:
		return Vector2.INF
	return Vector2(float(pose[6]) + float(pose[5]) * q.x / -q.z, float(pose[7]) - float(pose[5]) * q.y / -q.z)


static func progress_of(p: Vector3) -> float:
	var ab := Vector2(GOAL.x - Plan.START.x, GOAL.z - Plan.START.z)
	var ap := Vector2(p.x - Plan.START.x, p.z - Plan.START.z)
	return clampf(ap.dot(ab) / ab.length_squared(), 0.0, 1.0)


static func framing(pose: Array, p: Vector3) -> float:
	var a: Vector2 = project(pose, p)
	var b: Vector2 = project(pose, p + Vector3(0.0, WALKER_H, 0.0))
	if not (a.is_finite() and b.is_finite()):
		return -1.0
	var side: float = minf(minf(a.x, b.x), Builder.W - maxf(a.x, b.x))
	return minf(minf((side - GUARD_HOLD[0]) / (GUARD_FREE[0] - GUARD_HOLD[0]), (Builder.H - a.y - GUARD_HOLD[1]) / (GUARD_FREE[1] - GUARD_HOLD[1])),
		(b.y - GUARD_HOLD[2]) / (GUARD_FREE[2] - GUARD_HOLD[2]))


## the progress with the frame guard (casino/camera_rail.gd guarded_progress)
static func guarded_progress(p: Vector3) -> float:
	var sn: float = progress_of(p)
	if sn <= 0.0 or framing(pose_at(ease_s(sn)), p) >= 1.0:
		return sn
	var lo := 0.0
	var hi := sn
	for _i in 18:
		var mid: float = (lo + hi) * 0.5
		if mid < sn * smoothstep(0.0, 1.0, framing(pose_at(ease_s(mid)), p)):
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


static func _spline(ch: int, e: float) -> float:
	if _m2.is_empty():
		_solve()
	var n: int = _k.size()
	var i := 0
	while i < n - 2 and e > float(_k[i + 1][0]):
		i += 1
	var t0: float = _k[i][0]
	var t1: float = _k[i + 1][0]
	var h: float = t1 - t0
	var a: float = (t1 - e) / h
	var b: float = (e - t0) / h
	var m: Array = _m2[ch]
	return a * float(_k[i][ch]) + b * float(_k[i + 1][ch]) + ((a * a * a - a) * float(m[i]) + (b * b * b - b) * float(m[i + 1])) * h * h / 6.0


static func _solve() -> void:
	_k = RAIL.duplicate(true)
	var row: Array = [0.0]
	row.append_array(ENTRY)
	_k[0] = row
	var n: int = _k.size()
	_m2 = []
	for ch in 9:
		var m: Array = []
		m.resize(n)
		m.fill(0.0)
		if ch > 0 and n > 2:
			var cp: Array = []
			var dp: Array = []
			cp.resize(n)
			dp.resize(n)
			cp[0] = 0.0
			dp[0] = 0.0
			for i in range(1, n - 1):
				var h0: float = float(_k[i][0]) - float(_k[i - 1][0])
				var h1: float = float(_k[i + 1][0]) - float(_k[i][0])
				var rhs: float = 6.0 * ((float(_k[i + 1][ch]) - float(_k[i][ch])) / h1 - (float(_k[i][ch]) - float(_k[i - 1][ch])) / h0)
				var den: float = 2.0 * (h0 + h1) - h0 * float(cp[i - 1])
				cp[i] = h1 / den
				dp[i] = (rhs - h0 * float(dp[i - 1])) / den
			for i in range(n - 2, 0, -1):
				m[i] = float(dp[i]) - float(cp[i]) * float(m[i + 1])
		_m2.append(m)


# ---------------------------------------------------------------------------------------
# following the walker
# ---------------------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_mouse_in = false
	elif what == NOTIFICATION_WM_MOUSE_ENTER or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_mouse_in = true


func _process(delta: float) -> void:
	if camera == null:
		return
	_update(delta)
	_frame += 1
	if _log > 0 and _frame % _log == 0:
		var pl := _player()
		var w: Vector3 = pl.global_position if pl != null else Vector3.ZERO
		print("[rail] f=%d s_cam=%.4f cam=(%.3f, %.3f, %.3f) yaw=%.2f walker=(%.3f, %.3f, %.3f)" % [_frame, s_cam,
			camera.position.x, camera.position.y, camera.position.z, -rad_to_deg(camera.rotation.y), w.x, w.y, w.z])


func _update(delta: float) -> void:
	var snap: bool = (Sim.shot_mode and not _live) or delta <= 0.0
	var comparing: bool = look != null and look.compare_mode != 0
	var target: float = 0.0 if comparing else _target_progress()
	if snap or comparing:
		s_cam = target
		s_vel = 0.0
	else:
		var c1: float = s_cam - target
		var c2: float = s_vel + FOLLOW_W * c1
		var ex: float = exp(-FOLLOW_W * delta)
		s_cam = target + (c1 + c2 * delta) * ex
		s_vel = (c2 - FOLLOW_W * (c1 + c2 * delta)) * ex
	if not _par_fixed:
		var pt: Vector2 = Vector2.ZERO if (comparing or snap or Sim.shot_mode) else _parallax_target()
		if snap or comparing:
			parallax = pt
		else:
			parallax = parallax.lerp(pt, 1.0 - exp(-PARALLAX_SMOOTH * delta))
	var pose: Array = _fixed if (not _fixed.is_empty() and not comparing) else pose_at(ease_s(s_cam))
	apply_pose(Vector3(pose[0], pose[1], pose[2]), deg_to_rad(-float(pose[3])), deg_to_rad(-float(pose[4])), float(pose[5]), Vector2(pose[6], pose[7]))
	camera.position += camera.basis.x * parallax.x + camera.basis.y * parallax.y + debug_shift


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D


func _target_progress() -> float:
	var pl := _player()
	if pl == null:
		return 0.0
	return guarded_progress(pl.global_position)


func _parallax_target() -> Vector2:
	if not _mouse_in:
		return Vector2.ZERO
	var vp := get_viewport()
	var size: Vector2 = vp.get_visible_rect().size
	var mp: Vector2 = vp.get_mouse_position()
	if not Rect2(Vector2.ZERO, size).has_point(mp):
		return Vector2.ZERO
	var m: Vector2 = (mp / size * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
	return Vector2(m.x * parallax_amp.x, -m.y * parallax_amp.y)


## --rail=S: the walker at progress S on his line to GOAL, mid-stride, heading along it
func _place_walker_rail(s: float) -> void:
	var p: Vector3 = Plan.START.lerp(GOAL, s)
	var dirv: Vector3 = (GOAL - Plan.START).normalized()
	_place_walker(p, atan2(dirv.x, dirv.z), 0.5 + s * Plan.START.distance_to(GOAL))


## put the walker at p facing yaw (radians, the model's +Z; NAN = along the walk)
func _place_walker(p: Vector3, yaw: float, dist := 0.0) -> void:
	var pl := _player()
	if pl == null:
		return
	pl.global_position = p
	if "yaw" in pl:
		if is_nan(yaw):
			var dirv: Vector3 = (GOAL - Plan.START).normalized()
			yaw = atan2(dirv.x, dirv.z)
		pl.yaw = yaw
		if "phase" in pl and "stride_world" in pl and dist > 0.0:
			pl.phase = 0.5 + dist / maxf(pl.stride_world, 0.1)
		if pl.has_method("_apply_pose"):
			pl._apply_pose()


## Place the camera (casino/camera_rail.gd apply_pose): position, yaw / pitch in radians
## (Godot's sense), focal length f (px) and principal point pp (frame px).
func apply_pose(pos: Vector3, yaw: float, pitch: float, f: float, pp: Vector2) -> void:
	var s: float = camera.near / f
	camera.size = Builder.H * s
	camera.frustum_offset = Vector2((Builder.W * 0.5 - pp.x) * s, (pp.y - Builder.H * 0.5) * s)
	camera.position = pos
	camera.rotation = Vector3(pitch, yaw, 0.0)
