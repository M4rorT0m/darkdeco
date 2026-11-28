extends Node
## Camera rig of the casino (scene config CAMERA_RIG): a RAIL camera. The casino has its own
## lens (casino/regions/kit.gd) and, unlike every other scene, a camera that travels and turns.
##
## The pose is a function of WHERE THE WALKER IS, not of time: his progress s (0 at his start
## K.WALKER, 1 at GOAL, the near-left foot of the dais) picks a point on the rail. If he
## stops, the camera settles; if he walks back, it glides back.
##   s (walker)  ->  frame guard (never push in further than keeps him in the frame)
##               ->  critically damped spring in time (FOLLOW_W; exact, frame-rate independent)
##               ->  ease_s(): slow start, so the first steps still show the entry frame
##               ->  pose_at(e): natural cubic splines through the RAIL knots
## The rail is a right-hand curve: the camera first trails the walker (forward and a little
## left), then swings right toward the poker table while it rises and the lens opens up.
## At e = 0 the pose is EXACTLY POSES.entry (the concept frame).
##
## What is keyed (RAIL): the camera position, a small pitch, the focal length and the frame
## pixel (uT, vT) on which the CENTER OF THE TABLE TOP sits. Yaw and principal point follow:
## the optical axis always points at the hall's axis through the table, so the dais, the table
## and the chandelier stay symmetric (no skew) all the way, and the look down onto the felt
## comes mostly from the lens shift (principal point high in the frame), which keeps the
## verticals vertical.
##
## Mouse parallax (config PARALLAX, like scripts/camera_rig.gd): the mouse slides the camera
## in its own image plane. F1 / F2 compare return to the exact entry pose.
##
## Two stages (casino/DESIGN.md section 10). The rig is in group "casino_camera":
##   get_tree().get_first_node_in_group("casino_camera").set_stage("table")
##   "walk"   the rail above.
##   "table"  the close view down onto the poker table from behind the detective's chair
##            (TABLE_VIEW), for the card game. set_stage() glides between the rail pose and
##            that view in about 3 s (two critically damped springs in a row on the blend,
##            so the move starts and ends softly and may be reversed at any moment), and back.
##            With the camera comes the MOOD of the second concept (casino/reference/
##            concept_table.png): the hall and the platform sink into near-black, the light
##            stays on the felt and the players. Two layers fade in with the blend: a dark
##            wash lying on the platform, its steps and the floor around the dais (under the
##            chairs and players, so they keep their light), and a soft dark frame around the
##            table in screen space, drawn under the post filter. Both are gone on the rail.
##
## Debug args:
##   --pose=entry|mid|end|table        a fixed pose (mid = the rail at e 0.5, end = e 1,
##                                     table = the view of the table stage, in that stage)
##   --stage=table                     start in the table stage (with --rail=1: he stands at the dais)
##   --stage-blend=B                   hold the stage change at B (0 = rail .. 1 = table view)
##   --no-mood                         the table stage without its darkening
##   --pose=x,y,z,yaw,pitch,f,ppu,ppv  any fixed pose: position (m), yaw to the RIGHT and pitch
##                                     DOWN in degrees, focal length (px), principal point (px)
##   --rail=S                          put the walker at progress S (0..1) on his line to GOAL
##                                     (and the camera where it then belongs)
##   --par=mx,my                       fixed mouse parallax, -1..1 each (casino/tools/rail_holes.py)
##   --cam-shift=x,y,z                 extra offset in world axes (tools/holes.py)
##   --rail-log[=N|all]                print the pose every Nth frame (default 10; checking a scripted walk)
##   --rail-dump=N                     print N + 1 poses along the rail (casino/tools/rail_sheet.py)

const Builder = preload("res://scripts/builder.gd")
const K = preload("res://casino/regions/kit.gd")
const Sim = preload("res://scripts/sim.gd")

## [x, y, z, yaw right deg, pitch down deg, focal px, principal point u, v]
## entry is the concept (never change it). mid and end are the rail at e = 0.5 and e = 1,
## written out for reference; --pose=mid / end always use the live rail (pose_at), and
## --pose=table the view of the table stage (table_pose(): TABLE_VIEW below).
const POSES := {
	"entry": [0.0, 3.1, 0.0, 0.0, 0.0, 2600.0, 1068.0, 450.0],
	"mid": [-4.2, 3.7, -17.0, 7.52, 1.0, 1946.0, 1005.0, 432.6],
	"end": [-4.0, 5.2, -34.0, 15.12, 3.0, 1250.0, 960.0, 258.8],
}

## the point the camera frames: the center of the table top
const TABLE := Vector3(0.0, K.TABLE_TOP, -K.D_DAIS)
## where the walk ends (s = 1): the near-left foot of the dais. Holding "forward" all the way
## from the start lands here, because forward follows the turning camera.
const GOAL := Vector3(-3.2, 0.0, -43.85)

## Rail knots: [e, x, y, z, pitch down deg, focal px, uT, vT]   (uT, vT: where the center of
## the table top sits in the frame). Natural cubic splines run through them.
## The first knot is the entry pose; its row is rebuilt from POSES.entry and TABLE when the
## splines are solved (_solve), so the move always starts exactly in the concept frame, even
## if the table's anchor in kit.gd changes.
const RAIL := [
	[0.00, 0.0, 3.10, 0.0, 0.0, 2600.0, 1068.0, 537.9],
	[0.25, -2.2, 3.20, -8.5, 0.2, 2257.0, 1048.0, 540.0],
	[0.50, -4.2, 3.70, -17.0, 1.0, 1946.0, 1005.0, 535.0],
	[0.75, -5.0, 4.50, -25.5, 2.2, 1628.0, 970.0, 518.0],
	[1.00, -4.0, 5.20, -34.0, 3.0, 1250.0, 960.0, 496.0],
]
const END_SLOPE := 0.5          ## de/ds at s = 1: the camera still trails him as he arrives
## Frame guard: how far inside the frame (px) the walker must be for the camera to push in
## freely [left / right, bottom (his feet), top (his hat)], and the margins at which the
## push-in is fully held back. Between them the camera gives way softly.
const GUARD_FREE := [300.0, 60.0, 80.0]
const GUARD_HOLD := [120.0, 15.0, 20.0]
const WALKER_H := 1.9           ## m, feet to hat
const FOLLOW_W := 2.4           ## 1/s: natural frequency of the progress spring (lag = 2 / w)
const PARALLAX_SMOOTH := 3.0    ## 1/s, how softly the camera follows the mouse

## The view of the table stage, as a knot row without e: [x, y, z, pitch down deg, focal px,
## uT, vT]. From the south-west, behind the detective's chair (centerpiece.gd PLAYER_CHAIR),
## 28 degrees down onto the felt: the table spans half the frame, the seated detective fits
## under it.
const TABLE_VIEW := [-4.2, 6.2, -41.2, 8.0, 1950.0, 900.0, 450.0]
const STAGES := ["walk", "table"]
const STAGE_W := 3.4            ## 1/s: the two springs of the stage change (95 % after 2.3 s, at rest after 3 s)
const STAGE_PARALLAX := 0.15    ## share of the mouse parallax that is left in the table stage

## The mood of the table stage (colors and strengths read off concept_table.png, where the
## floor around the table is about #17191c .. #302421 and the felt #4b2a23 .. #5e2c24).
const MOOD_WASH := Color("#141416")     ## the wash on the platform and the floor
const MOOD_WASH_A := 0.93               ## its opacity away from the table
const MOOD_FRAME := Color("#0b0d10")    ## the dark frame around the table (screen space)
const MOOD_INSIDE := 0.2                ## how much the frame dims the table itself ...
const MOOD_OUTSIDE := 0.72              ## ... and the corners of the picture
const MOOD_KEEP := 3.3                  ## m around the table center that stays lit (table and players)

const SH_MOOD_WASH := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.01);
uniform float strength = 0.0;
void fragment() {
	ALBEDO = tint;
	ALPHA = COLOR.a * strength;
}
"""

const SH_MOOD_FRAME := """
shader_type canvas_item;
uniform vec2 center = vec2(0.5, 0.5);
uniform vec2 radius = vec2(0.3, 0.3);
uniform float strength = 0.0;
uniform float inside = 0.15;
uniform float outside = 0.6;
uniform vec3 tint = vec3(0.04, 0.05, 0.06);
void fragment() {
	float d = length((UV - center) / radius);
	COLOR = vec4(tint, mix(inside, outside, smoothstep(0.85, 2.0, d)) * strength);
}
"""

var camera: Camera3D
var look                       ## scripts/look.gd
var debug_shift := Vector3.ZERO
var parallax_amp := Vector2.ZERO
var parallax := Vector2.ZERO   ## smoothed mouse offset (m, in the image plane)
var s_cam := 0.0               ## smoothed progress
var s_vel := 0.0
var stage := "walk"            ## the stage asked for (set_stage)
var stage_b := 0.0             ## where the camera is between the rail (0) and the table view (1)
var stage_v := 0.0
var stage_a := 0.0             ## the first of the two springs of the stage change
var stage_av := 0.0
var _stage_fixed := false      ## --stage-blend: stage_b is held
var _mood_on := true
var _mood_wash: MeshInstance3D
var _mood_wash_mat: ShaderMaterial
var _mood_frame: ColorRect
var _mood_frame_mat: ShaderMaterial
var _fixed: Array = []         ## --pose: a fixed pose, the rail is off
var _par_fixed := false
var _log := 0                  ## --rail-log: print every _log-th frame
var _live := false             ## a scripted walk or sit (--player-test, --sit) in a shot: follow as in the game
var _frame := 0
var _mouse_in := true

static var _m2: Array = []     ## second derivatives of the splines, per channel
static var _k: Array = []      ## the knots in use: RAIL with its first row taken from the entry pose


func setup(p_look, cfg: GDScript, opts: Dictionary) -> void:
	look = p_look
	camera = look.camera
	camera.set_meta("walk_yaw", true)   # scripts/actors/player.gd: walk relative to this camera's yaw
	add_to_group("casino_camera")
	parallax_amp = cfg.PARALLAX
	if opts.has("rail-log"):
		var lv := String(opts["rail-log"])
		_log = 1 if lv == "all" else (10 if lv == "1" else maxi(int(lv), 1))
	_live = opts.has("player-test") or opts.has("sit")
	if opts.has("stage"):
		set_stage(String(opts["stage"]))
		stage_b = 1.0 if stage == "table" else 0.0
		stage_a = stage_b
	if opts.has("stage-blend"):
		stage_b = clampf(float(opts["stage-blend"]), 0.0, 1.0)
		_stage_fixed = true
	_mood_on = not opts.has("no-mood")
	if _mood_on:
		_make_mood()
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
			_fixed = POSES["entry"]
		elif name == "mid":
			_fixed = pose_at(0.5)
		elif name == "end":
			_fixed = pose_at(1.0)
		elif name == "table":
			# the last frame as the player sees it: the pose and the stage (mood, stage foreground)
			_fixed = table_pose()
			set_stage("table")
			stage_b = 1.0
			stage_a = 1.0
		else:
			var v: Array = Array(name.split(",")).map(func(s): return float(s))
			if v.size() >= 8:
				_fixed = v
			else:
				push_error("[casino] --pose needs a name (entry, mid, end, table) or 8 numbers")
	if opts.has("rail"):
		_place_walker(clampf(float(opts["rail"]), 0.0, 1.0))
	s_cam = _target_progress()
	s_vel = 0.0
	_update(0.0)
	var p: Array = _fixed if not _fixed.is_empty() else stage_pose(ease_s(s_cam), stage_b)
	print("[rail] s=%.4f e=%.4f stage=%.3f pose=%s" % [s_cam, ease_s(s_cam), stage_b, _fmt(p)])
	if opts.has("rail-dump"):
		var n: int = maxi(int(opts["rail-dump"]), 1)
		for i in n + 1:
			var si: float = float(i) / n
			var w: Vector3 = K.WALKER.lerp(GOAL, si)
			print("[rail-dump] s=%.4f e=%.4f pose=%s walker=%.3f,%.3f,%.3f" % [si, ease_s(si), _fmt(pose_at(ease_s(si))), w.x, w.y, w.z])
		for i in 9:
			print("[stage-dump] b=%.4f pose=%s" % [i / 8.0, _fmt(stage_pose(1.0, i / 8.0))])


## Change the stage: "walk" (the rail) or "table" (the close view of the poker table). The
## camera glides there in about 3 s; calling it again on the way turns the glide around softly.
func set_stage(stage_name: String) -> void:
	if not STAGES.has(stage_name):
		push_warning("[casino] set_stage: unknown stage %s (walk, table)" % stage_name)
		return
	stage = stage_name


static func _fmt(pose: Array) -> String:
	return ",".join(PackedStringArray(pose.map(func(x): return "%.4f" % x)))


# ---------------------------------------------------------------------------------------
# The rail (static: tools and other scripts may ask for poses)
# ---------------------------------------------------------------------------------------

## Camera progress e for walker progress s: slow out of the entry frame, and still moving
## (slope END_SLOPE) as he reaches the goal, so the camera never runs ahead of him.
static func ease_s(s: float) -> float:
	s = clampf(s, 0.0, 1.0)
	return (3.0 - END_SLOPE) * s * s + (END_SLOPE - 2.0) * s * s * s


## The rail pose at camera progress e (0..1), as [x, y, z, yaw right deg, pitch down deg,
## focal px, principal point u, v]. e <= 0 is exactly the entry pose.
static func pose_at(e: float) -> Array:
	if e <= 0.0:
		return POSES["entry"]
	return pose_of(channels_at(e))


## The keyed values of the rail at e: [x, y, z, pitch down deg, focal px, uT, vT].
static func channels_at(e: float) -> Array:
	e = clampf(e, 0.0, 1.0)
	var c: Array = []
	for ch in range(1, 8):
		c.append(_spline(ch, e))
	return c


## The pose of the table stage (8 numbers, like POSES).
static func table_pose() -> Array:
	return pose_of(TABLE_VIEW)


## The pose between the rail at e (b = 0) and the table view (b = 1): the keyed values are
## blended (the focal length in log space), yaw and principal point follow as on the rail, so
## the table center travels in a straight line across the frame.
static func stage_pose(e: float, b: float) -> Array:
	if b <= 0.0:
		return pose_at(e)
	var a: Array = channels_at(e)
	var c: Array = []
	for i in 7:
		c.append(lerpf(float(a[i]), float(TABLE_VIEW[i]), minf(b, 1.0)))
	c[4] = exp(lerpf(log(float(a[4])), log(float(TABLE_VIEW[4])), minf(b, 1.0)))
	return pose_of(c)


## Keyed values [x, y, z, pitch down deg, focal px, uT, vT] -> pose (yaw and principal point).
static func pose_of(c: Array) -> Array:
	var pos := Vector3(c[0], c[1], c[2])
	var pitch: float = c[3]
	var f: float = c[4]
	# the optical axis points at the hall's axis through the table: yaw from the position
	var to: Vector3 = TABLE - pos
	var yaw: float = rad_to_deg(atan2(to.x, -to.z))
	# principal point: the table center sits on (uT, vT)
	var dist: float = Vector2(to.x, to.z).length()
	var below: float = atan2(-to.y, dist) - deg_to_rad(pitch)   # angle of the table below the axis
	return [pos.x, pos.y, pos.z, yaw, pitch, f, c[5], c[6] - f * tan(below)]


## Frame pixel of world point p seen from a pose (Vector2.INF if it is behind the camera).
static func project(pose: Array, p: Vector3) -> Vector2:
	var basis := Basis.from_euler(Vector3(deg_to_rad(-float(pose[4])), deg_to_rad(-float(pose[3])), 0.0))
	var q: Vector3 = (p - Vector3(pose[0], pose[1], pose[2])) * basis   # into camera space
	if -q.z < 0.05:
		return Vector2.INF
	return Vector2(float(pose[6]) + float(pose[5]) * q.x / -q.z, float(pose[7]) - float(pose[5]) * q.y / -q.z)


## Walker progress along his line from the start to GOAL (0..1), from his position.
static func progress_of(p: Vector3) -> float:
	var ab := Vector2(GOAL.x - K.WALKER.x, GOAL.z - K.WALKER.z)
	var ap := Vector2(p.x - K.WALKER.x, p.z - K.WALKER.z)
	return clampf(ap.dot(ab) / ab.length_squared(), 0.0, 1.0)


## How well the walker (feet at p) sits inside the frame of a pose: >= 1 comfortably inside,
## 0 at the hold margins (GUARD_HOLD), negative beyond them.
static func framing(pose: Array, p: Vector3) -> float:
	var a: Vector2 = project(pose, p)
	var b: Vector2 = project(pose, p + Vector3(0.0, WALKER_H, 0.0))
	if not (a.is_finite() and b.is_finite()):
		return -1.0
	var side: float = minf(minf(a.x, b.x), Builder.W - maxf(a.x, b.x))
	return minf(minf((side - GUARD_HOLD[0]) / (GUARD_FREE[0] - GUARD_HOLD[0]), (Builder.H - a.y - GUARD_HOLD[1]) / (GUARD_FREE[1] - GUARD_HOLD[1])),
		(b.y - GUARD_HOLD[2]) / (GUARD_FREE[2] - GUARD_HOLD[2]))


## The walker's progress with the frame guard: on his way to the table this is progress_of(p).
## If he wanders off (the stairs, the slot machines), the rail would turn away from him, so
## the progress is held back to where he still sits inside the frame: the solution s of
## s = progress_of(p) * smoothstep(framing at s), found by bisection (continuous in p).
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


## natural cubic spline: second derivatives at the knots (zero at both ends), per channel
static func _solve() -> void:
	_k = RAIL.duplicate(true)
	var en: Array = POSES["entry"]
	var t: Vector2 = project(en, TABLE)
	_k[0] = [0.0, en[0], en[1], en[2], en[4], en[5], t.x, t.y]
	var n: int = _k.size()
	_m2 = []
	for ch in 8:
		var m: Array = []
		m.resize(n)
		m.fill(0.0)
		if ch > 0 and n > 2:
			# tridiagonal system (Thomas algorithm) over the inner knots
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
# Following the walker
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
		print("[rail] f=%d dt=%.5f s_cam=%.5f cam=(%.4f, %.4f, %.4f) yaw=%.4f f=%.2f walker=(%.3f, %.3f, %.3f) stage=%.5f" % [_frame, delta, s_cam,
			camera.position.x, camera.position.y, camera.position.z, -rad_to_deg(camera.rotation.y), camera.near * Builder.H / camera.size, w.x, w.y, w.z, stage_b])


func _update(delta: float) -> void:
	# shots are exact (no smoothing), except a scripted walk, which runs as the game does
	var snap: bool = (Sim.shot_mode and not _live) or delta <= 0.0
	var comparing: bool = look != null and look.compare_mode != 0
	# progress: a critically damped spring toward the walker's progress (closed form, so the
	# result does not depend on the frame rate)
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
		if absf(s_cam - target) < 1e-6 and absf(s_vel) < 1e-6:
			s_cam = target
			s_vel = 0.0
	# the stage change: two such springs in a row on the blend between the rail and the table
	# view (the second follows the first), so the glide starts without a jolt, has no overshoot
	# and can be turned around at any moment. Small fixed sub-steps keep it frame-rate independent.
	if not _stage_fixed:
		var st: float = 1.0 if stage == "table" else 0.0
		if snap:
			stage_a = st
			stage_av = 0.0
			stage_b = st
			stage_v = 0.0
		else:
			var steps: int = clampi(ceili(delta * 240.0), 1, 64)
			var h: float = delta / steps
			var dx: float = exp(-STAGE_W * h)
			for _i in steps:
				var a1: float = stage_a - st
				var a2: float = stage_av + STAGE_W * a1
				stage_a = st + (a1 + a2 * h) * dx
				stage_av = (a2 - STAGE_W * (a1 + a2 * h)) * dx
				var d1: float = stage_b - stage_a
				var d2: float = stage_v + STAGE_W * d1
				stage_b = stage_a + (d1 + d2 * h) * dx
				stage_v = (d2 - STAGE_W * (d1 + d2 * h)) * dx
			if absf(stage_b - st) < 1e-5 and absf(stage_v) < 1e-5 and absf(stage_a - st) < 1e-5:
				stage_a = st
				stage_av = 0.0
				stage_b = st
				stage_v = 0.0
	# mouse parallax (the compare overlays and shots need the exact pose)
	if not _par_fixed:
		var pt: Vector2 = Vector2.ZERO if (comparing or snap or Sim.shot_mode) else _parallax_target()
		if snap or comparing:
			parallax = pt
		else:
			parallax = parallax.lerp(pt, 1.0 - exp(-PARALLAX_SMOOTH * delta))
	var blend: float = 0.0 if comparing else clampf(stage_b, 0.0, 1.0)
	var pose: Array = _fixed if (not _fixed.is_empty() and not comparing) else stage_pose(ease_s(s_cam), blend)
	apply_pose(Vector3(pose[0], pose[1], pose[2]), deg_to_rad(-float(pose[3])), deg_to_rad(-float(pose[4])), float(pose[5]), Vector2(pose[6], pose[7]))
	_update_mood(pose, blend)
	# the close table view is for playing cards: the mouse hardly moves the camera there
	var par: Vector2 = Vector2.ZERO if (comparing and not _par_fixed) else parallax * lerpf(1.0, STAGE_PARALLAX, blend)
	camera.position += camera.basis.x * par.x + camera.basis.y * par.y + debug_shift


## The two layers of the table stage's mood (see the header). Built once, invisible on the rail.
func _make_mood() -> void:
	# 1. the wash: rings on the platform, on each step and on the floor around the dais
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var c := Vector3(TABLE.x, 0.0, TABLE.z)
	var lift := 0.02
	# [inner radius, outer radius, height, opacity inside, opacity outside]
	var rings: Array = [
		[0.9, 1.7, K.DAIS_TOP, 0.7, 0.88],
		[1.7, 2.6, K.DAIS_TOP, 0.88, MOOD_WASH_A],
		[2.6, float(K.DAIS_R[K.DAIS_R.size() - 1]), K.DAIS_TOP, MOOD_WASH_A, MOOD_WASH_A],
	]
	for i in range(K.DAIS_R.size() - 1, 0, -1):      # the step tops, from the platform outward
		rings.append([float(K.DAIS_R[i]), float(K.DAIS_R[i - 1]), K.DAIS_STEP * i, MOOD_WASH_A, MOOD_WASH_A])
	rings.append([float(K.DAIS_R[0]), 9.0, 0.01, MOOD_WASH_A, 0.75])
	rings.append([9.0, 22.0, 0.01, 0.75, 0.0])
	var seg := 96
	for r in rings:
		for i in seg:
			var a0: float = TAU * float(i) / seg
			var a1: float = TAU * float(i + 1) / seg
			var d0 := Vector3(cos(a0), 0.0, sin(a0))
			var d1 := Vector3(cos(a1), 0.0, sin(a1))
			var up := Vector3(0.0, float(r[2]) + lift, 0.0)
			var p00: Vector3 = c + d0 * float(r[0]) + up
			var p01: Vector3 = c + d1 * float(r[0]) + up
			var p10: Vector3 = c + d0 * float(r[1]) + up
			var p11: Vector3 = c + d1 * float(r[1]) + up
			var ci := Color(1.0, 1.0, 1.0, float(r[3]))
			var co := Color(1.0, 1.0, 1.0, float(r[4]))
			# two triangles, wound to face up
			for v in [[p00, ci], [p10, co], [p11, co], [p00, ci], [p11, co], [p01, ci]]:
				verts.append(v[0])
				cols.append(v[1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var sh := Shader.new()
	sh.code = SH_MOOD_WASH
	_mood_wash_mat = ShaderMaterial.new()
	_mood_wash_mat.shader = sh
	_mood_wash_mat.render_priority = 5      # after the painted light, the glows and the floor's gloss
	_mood_wash_mat.set_shader_parameter("tint", MOOD_WASH)
	_mood_wash = MeshInstance3D.new()
	_mood_wash.name = "MoodWash"
	_mood_wash.mesh = mesh
	_mood_wash.material_override = _mood_wash_mat
	_mood_wash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mood_wash.layers = 1 << 19           # paint on the floor: not for the mirrored floor's cameras (reflection.gd)
	_mood_wash.visible = false
	add_child(_mood_wash)
	# 2. the frame: a canvas layer under the post filter (scripts/look.gd: layer 100)
	var layer := CanvasLayer.new()
	layer.name = "MoodFrame"
	layer.layer = 90
	add_child(layer)
	_mood_frame = ColorRect.new()
	_mood_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mood_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh2 := Shader.new()
	sh2.code = SH_MOOD_FRAME
	_mood_frame_mat = ShaderMaterial.new()
	_mood_frame_mat.shader = sh2
	_mood_frame_mat.set_shader_parameter("tint", Vector3(MOOD_FRAME.r, MOOD_FRAME.g, MOOD_FRAME.b))
	_mood_frame_mat.set_shader_parameter("inside", MOOD_INSIDE)
	_mood_frame_mat.set_shader_parameter("outside", MOOD_OUTSIDE)
	_mood_frame.material = _mood_frame_mat
	_mood_frame.visible = false
	layer.add_child(_mood_frame)


## Fade the mood with the stage blend and keep its frame on the table as the camera moves.
func _update_mood(pose: Array, blend: float) -> void:
	if _mood_wash == null:
		return
	var m: float = smoothstep(0.0, 1.0, blend)
	_mood_wash.visible = m > 0.001
	_mood_frame.visible = m > 0.001
	if m <= 0.001:
		return
	_mood_wash_mat.set_shader_parameter("strength", m)
	_mood_frame_mat.set_shader_parameter("strength", m)
	# the lit island in the frame: the table and the seated players around it
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in 16:
		var a: float = TAU * float(i) / 16.0
		for h in [0.0, 0.6]:
			var q: Vector2 = project(pose, TABLE + Vector3(cos(a) * MOOD_KEEP, h, sin(a) * MOOD_KEEP * 0.82))
			if q.is_finite():
				lo = lo.min(q)
				hi = hi.max(q)
	if lo.x < hi.x:
		var size := Vector2(Builder.W, Builder.H)
		_mood_frame_mat.set_shader_parameter("center", (lo + hi) * 0.5 / size)
		_mood_frame_mat.set_shader_parameter("radius", (hi - lo) * 0.5 / size)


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


## --rail=S: the walker stands at progress S on his line to GOAL, mid-stride, heading into
## the picture as the camera sees it there.
func _place_walker(s: float) -> void:
	var pl := _player()
	if pl == null:
		return
	var p: Vector3 = K.WALKER.lerp(GOAL, s)
	pl.global_position = p
	if s > 0.0 and "yaw" in pl:
		var cam_yaw: float = deg_to_rad(-float(pose_at(ease_s(s))[3]))
		var fwd: Vector3 = Vector3(0, 0, -1).rotated(Vector3.UP, cam_yaw)
		pl.yaw = atan2(fwd.x, fwd.z)
		if "phase" in pl and "stride_world" in pl:
			pl.phase = 0.5 + s * K.WALKER.distance_to(GOAL) / maxf(pl.stride_world, 0.1)
		if pl.has_method("_apply_pose"):
			pl._apply_pose()


## Place the camera: position, yaw / pitch (radians, Godot's sense: yaw > 0 turns LEFT,
## pitch > 0 looks UP; 0 / 0 = looking down -Z), focal length f (px) and principal point pp
## (the frame pixel the optical axis goes through).
func apply_pose(pos: Vector3, yaw: float, pitch: float, f: float, pp: Vector2) -> void:
	var s: float = camera.near / f          # near-plane meters per frame pixel
	camera.size = Builder.H * s
	camera.frustum_offset = Vector2((Builder.W * 0.5 - pp.x) * s, (pp.y - Builder.H * 0.5) * s)
	camera.position = pos
	camera.rotation = Vector3(pitch, yaw, 0.0)
