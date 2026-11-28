extends Node3D
## SEAT: the detective's chair at the poker table, and sitting down on it.
##
## The chair (centerpiece.gd PLAYER_CHAIR; the centerpiece's static build skips it) is a moving
## node here, built with CP.build_chair, with its own flat shadow that moves with it.
##
## In the game: when the detective is on or near the dais (_can_click: within CLICK_R of the
## table's axis, in the open floor between the staircase and the slot machines) the chair
## answers the mouse: a thin warm rim and a soft warm lift while the pointer is over it. A left
## click takes the keyboard away (player._active), walks him to the chair's open side (around
## the table if he stands on the far side) and plays the sequence. As soon as he is down on
## the seat (T_STAGE) the camera gets set_stage("table") (group "casino_camera"), so its glide
## overlaps the chair sliding in. A right click, or holding a move key for a moment, plays it
## backward, calls set_stage("walk") and gives the keyboard back.
##
## The sequence is a pure function of its time tau (_apply): 0 = he stands at the chair's side,
## T_END = he sits with his hands on the rail. Forward it runs from 0 to T_END, standing up it
## runs back. The stretches (seconds) are the T_* constants:
##   reach   his near hand goes to the chair's back
##   pull    the chair slides out SLIDE m, the hand with it
##   step    he lets go and steps round in front of the seat (the game's walk, slow)
##   sit     he lowers himself: hips back and down, feet planted, the body bowing forward
##   scoot   the chair slides back in under him, his hands on the seat
##   hands   his hands come up onto the table's rail
## Seated he is the rig's pose_sit, like the other players (casino/actors/players.gd).
## He is moved by this script along a path (no physics) from the click until he stands again
## beside the chair: the table and its chairs are one collider block (nav.gd) that he could
## not enter otherwise.
##
## Command line:
##   --sit          run it right after the start, from wherever he is placed (e.g. --rail=1).
##                  In a shot the sequence has its own clock, 1/60 s per rendered frame, so
##                  `--frames N` shows the moment N / 60 s after the start (his walk to the
##                  chair comes first: about 3.5 s from --rail=1).
##   --sit-at=TAU   hold the sequence at TAU seconds (0..T_END; more = seated), no walk
##   --seat-hover   show the chair's hover light (to check it in a shot)
## Checks for shots (with --sit):
##   --sit-from=X,Z   put him at world (X, Z) first (e.g. beyond the table: he walks round it)
##   --sit-up=S       stand up again S seconds after he sat down
##   --seat-debug     print the chair's outline on the screen (the click area) and the states

const Sim = preload("res://scripts/sim.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const K = preload("res://casino/regions/kit.gd")
const CP = preload("res://casino/regions/centerpiece.gd")
const Players = preload("res://casino/actors/players.gd")

# ---- the sequence (seconds) ----
const T_TURN := [0.0, 0.45]      ## arriving: the last of the walk dies away, he faces the table
const T_REACH := [0.05, 0.6]
const T_PULL := [0.5, 1.3]
const T_LET := [1.25, 1.7]
const T_STEP := [1.35, 2.75]
const T_SIT := [2.7, 3.65]
const T_SCOOT := [3.65, 4.5]
const T_HANDS := [4.3, 5.0]
const T_END := 5.0
const T_STAGE := 3.65            ## he is down: the camera starts its move to the table view
const BACK_SPEED := 1.2          ## standing up runs the sequence backward, a little faster

# ---- places, in the chair's frame at its place (x = the sitter's right, z = away from the table) ----
const SLIDE := 0.35              ## how far the chair is pulled out
const SIDE := Vector2(0.62, 0.64)       ## where he stands to pull it: the open side (no neighbour there)
const STEP_VIA := Vector2(0.66, -0.12)  ## his step round the seat's corner bends through here
const GRAB := Vector3(0.15, 1.0, 0.335) ## where his hand holds the back (its top corner on his side)
const STEP_STRIDE := 0.9         ## m of path per gait cycle while stepping in
const STEP_GAIT := 0.7
const ELBOW_OUT := 42.0          ## deg: his elbows on the rail (less than the others: his coat is wide)

# ---- the walk to the chair ----
const CLICK_R := 12.0            ## m from the table's axis: nearer than this the chair can be clicked ...
const CLICK_X := [-7.0, 5.5]     ## ... between the staircase (x < -7.5) and the slot machines (x > 6): a clear straight walk
const WALK := 1.3                ## m/s (player.gd WALK_SPEED)
const RUN := 3.4                 ## m/s (player.gd RUN_SPEED)
const KEEP_OUT := Vector2(3.0, 2.45)    ## half axes around the table he does not cut through (nav.gd oval + 0.2)
const AROUND := Vector2(3.25, 2.7)      ## ... and the oval he walks along to get round it
const HOVER_PAD := 6.0           ## px around the chair's outline that still count as "on it"

enum { FREE, APPROACH, SEQ, SEATED, HOLD }

var world
var player: CharacterBody3D
var rig: Node3D
var chair: Node3D
var state := FREE
var tau := 0.0
var dir := 1.0

var _home: Transform3D           ## the chair at its place
var _edge := 0.3                 ## the table's edge in front of the chair's origin
var _yaw_table := 0.0            ## facing the table
var _walk_cfg: Dictionary = {}
var _sit_cfg: Dictionary = {}
var _was_active := true
var _pending := false            ## --sit: start on the first frame (the camera places him after setup)
var _hold_at := -1.0             ## --sit-at
var _force_hover := false
var _hover := false
var _glow := 0.0
var _mats: Array = []            ## the rim's and the lift's materials
var _lights: Array = []          ## their mesh instances
var _path: PackedVector3Array = PackedVector3Array()
var _path_len: PackedFloat32Array = PackedFloat32Array()
var _s := 0.0                    ## m walked along _path
var _v := 0.0
var _yaw0 := 0.0                 ## how he arrived at the chair's side
var _phase0 := 0.25
var _gait0 := 0.0
var _step_len: PackedFloat32Array = PackedFloat32Array()
var _key_hold := 0.0
var _staged := false
var _debug := false
var _from := Vector3.INF         ## --sit-from
var _up_after := -1.0            ## --sit-up
var _sat := 0.0                  ## s since he sat down


func setup(p_world, opts: Dictionary) -> void:
	world = p_world
	_home = CP.chair_xform(CP.PLAYER_CHAIR)
	_edge = Players.edge_dist(CP.PLAYER_CHAIR)
	var f: Vector3 = -_home.basis.z
	_yaw_table = atan2(f.x, f.z)
	_build_chair()
	# arc length along the step round the seat
	_step_len.append(0.0)
	for i in range(1, 25):
		_step_len.append(_step_len[i - 1] + _step_at(float(i - 1) / 24.0).distance_to(_step_at(float(i) / 24.0)))
	_force_hover = opts.has("seat-hover")
	_debug = opts.has("seat-debug")
	if opts.has("sit-from"):
		var c: PackedStringArray = String(opts["sit-from"]).split(",")
		if c.size() >= 2:
			_from = Vector3(float(c[0]), 0.0, float(c[1]))
	if opts.has("sit-up"):
		_up_after = float(opts["sit-up"])
	if opts.has("sit-at"):
		_hold_at = clampf(float(opts["sit-at"]), 0.0, T_END)
		_pending = true
	elif opts.has("sit"):
		_pending = true
		if Sim.shot_mode:
			# a shot renders uncapped; the camera's glides run on real time (camera_rail.gd is
			# live with --sit), so hold the shot at 60 frames a second: frame N = N / 60 s for both
			Engine.max_fps = 60


# =====================================================================================
# the chair
# =====================================================================================

func _build_chair() -> void:
	chair = Node3D.new()
	chair.name = "PlayerChair"
	chair.transform = _home
	add_child(chair)
	var b = world.new_builder(chair, "seat")
	# a local build: the chair is seen from its back (local +Z) and from above
	b.view_origin = Vector3(0.0, 4.0, 1000.0)
	b.fog = 0.0
	b.light = 0.0
	CP.build_chair(b)
	# its flat shadow on the platform, away from the table's light (centerpiece.gd _shadows)
	var pts := PackedVector3Array()
	var cols: Array = []
	for i in 20:
		var t: float = TAU * float(i) / 20.0
		pts.append(Vector3(sin(t) * 0.34, 0.004, 0.22 + cos(t) * 0.52))
		cols.append(Color(Color("#12181c"), 0.5))
	b.overlay_poly(pts, cols, 1.0, 0.0)
	b.commit()
	# the hover light: the same mesh twice more. The rim is its back faces pushed out along
	# their normals, so a thin warm line shows around the chair's outline from any side; the
	# lift adds a little warmth on the faces one sees. Both fade with _glow.
	var body := chair.get_node_or_null("surfaces") as MeshInstance3D
	if body == null:
		return
	for spec in [["Rim", "cull_front, blend_mix", 0.02, Color("#f6ae5c")], ["Lift", "cull_back, blend_add", 0.003, Color("#7a4a26")]]:
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, %s;\nuniform float k = 0.0;\nuniform float grow = 0.01;\nuniform vec3 tint = vec3(1.0);\nvoid vertex() { VERTEX += NORMAL * grow; }\nvoid fragment() { ALBEDO = pow(tint, vec3(2.2)); ALPHA = k; }\n" % spec[1]
		var m := ShaderMaterial.new()
		m.shader = sh
		m.render_priority = 1
		m.set_shader_parameter("grow", spec[2])
		var c: Color = spec[3]
		m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
		var mi := MeshInstance3D.new()
		mi.name = String(spec[0])
		mi.mesh = body.mesh
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		chair.add_child(mi)
		_mats.append(m)
		_lights.append(mi)


## is the pointer on the chair? Its bounds, projected with the camera as it is now.
func _pointer_on_chair() -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var hw: float = CP.CHAIR_W * 0.5
	var pts := PackedVector2Array()
	for x in [-hw, hw]:
		for y in [0.0, CP.CHAIR_H]:
			for z in [-0.24, 0.37]:
				var p: Vector3 = chair.global_transform * Vector3(x, y, z)
				if cam.is_position_behind(p):
					return false
				pts.append(cam.unproject_position(p))
	var hull: PackedVector2Array = Geometry2D.convex_hull(pts)
	if _debug and Engine.get_process_frames() % 60 == 0:
		print("[seat] chair outline px %s  pointer %s" % [str(hull), str(get_viewport().get_mouse_position())])
	if hull.size() > 3 and hull[0] == hull[hull.size() - 1]:
		hull.remove_at(hull.size() - 1)
	var grown: Array = Geometry2D.offset_polygon(hull, HOVER_PAD)
	if not grown.is_empty():
		hull = grown[0]
	return Geometry2D.is_point_in_polygon(get_viewport().get_mouse_position(), hull)


func _can_click() -> bool:
	if state != FREE or Sim.shot_mode or _player() == null:
		return false
	var p: Vector3 = player.global_position
	return Vector2(p.x - CP.CX, p.z + CP.CD).length() < CLICK_R and p.x > float(CLICK_X[0]) and p.x < float(CLICK_X[1])


func _light_chair(dt: float) -> void:
	var want: float = 1.0 if (_hover or _force_hover) else 0.0
	_glow = want if Sim.shot_mode else move_toward(_glow, want, dt / 0.16)
	for i in _lights.size():
		(_lights[i] as MeshInstance3D).visible = _glow > 0.001
		(_mats[i] as ShaderMaterial).set_shader_parameter("k", _glow * (1.0 if i == 0 else 0.1))


# =====================================================================================
# input
# =====================================================================================

func _input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or Sim.shot_mode:
		return
	if mb.button_index == MOUSE_BUTTON_LEFT and _can_click() and _pointer_on_chair():
		_begin()
		get_viewport().set_input_as_handled()
	elif mb.button_index == MOUSE_BUTTON_RIGHT and (state == SEATED or (state == SEQ and dir > 0.0)):
		_stand_up()
		get_viewport().set_input_as_handled()


func _move_key() -> bool:
	return not Sim.shot_mode and Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.5


func _process(delta: float) -> void:
	# a shot renders as fast as it can: there the sequence counts frames (1/60 s each)
	var dt: float = 1.0 / 60.0 if Sim.shot_mode else minf(delta, 0.1)
	if _pending:
		_pending = false
		if _hold_at >= 0.0:
			if _take_player():
				_yaw0 = _yaw_table
				_phase0 = 0.25
				_gait0 = 0.0
				tau = _hold_at
				state = HOLD
		else:
			if _from.is_finite() and _player() != null:
				_from.y = ground_y(_from)
				player.global_position = _from
			_begin()
	match state:
		FREE:
			_hover = _can_click() and _pointer_on_chair()
			if _debug and Sim.shot_mode:
				_pointer_on_chair()
		APPROACH:
			_hover = false
			if _move_key():
				_give_back()          # he changed his mind
			else:
				_approach(dt)
		SEQ:
			_hover = false
			tau = clampf(tau + dir * dt * (1.0 if dir > 0.0 else BACK_SPEED), 0.0, T_END)
			if dir > 0.0 and tau >= T_STAGE and not _staged:
				_staged = true
				_stage("table")
			_apply(tau)
			if dir > 0.0 and tau >= T_END:
				state = SEATED
				_key_hold = 0.0
				_sat = 0.0
				_say("seated")
			elif dir < 0.0 and tau <= 0.0:
				_give_back()
		SEATED:
			_apply(T_END)
			_sat += dt
			_key_hold = _key_hold + dt if _move_key() else 0.0
			if _key_hold > 0.3 or (_up_after >= 0.0 and _sat >= _up_after):
				_up_after = -1.0
				_stand_up()
		HOLD:
			_apply(tau)
	_light_chair(dt)


# =====================================================================================
# taking the walker over, and giving him back
# =====================================================================================

func _player() -> CharacterBody3D:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as CharacterBody3D
		rig = player.rig if player != null else null
	return player


func _take_player() -> bool:
	if _player() == null or rig == null:
		return false
	_was_active = player._active
	player._active = false           # scripts/actors/player.gd: its _physics_process stands still
	player.velocity = Vector3.ZERO
	if _walk_cfg.is_empty():
		_walk_cfg = rig.cfg
		_sit_cfg = _walk_cfg.duplicate()
		for key in ["thigh_fwd", "knee_flex", "hem_front"]:
			_sit_cfg[key] = Players.SIT[key]
		_sit_cfg["seat_h"] = Players.SEAT_TOP + Players.HIP_UP - 0.07
		_sit_cfg["lean"] = 6.0
		_sit_cfg["head_pitch"] = 12.0
		_sit_cfg["hem_back"] = Players.SIT["hem_back"]
		_sit_cfg["hem_side"] = 0.25
	return true


func _begin() -> void:
	if not _take_player():
		return
	_plan(player.global_position, _home * Vector3(SIDE.x, 0.0, SIDE.y))
	_s = 0.0
	_v = Vector2(player._prev_hv.x, player._prev_hv.z).length()      # he keeps his pace (a run eases to a walk)
	_staged = false
	dir = 1.0
	state = APPROACH
	_say("walking to the chair, %.1f m" % _path_len[_path_len.size() - 1])


func _stand_up() -> void:
	_gait0 = 0.0
	dir = -1.0
	state = SEQ
	_say("standing up")
	if _staged:
		_staged = false
		_stage("walk")


func _give_back() -> void:
	state = FREE
	if player == null:
		return
	rig.cfg = _walk_cfg
	player.velocity = Vector3.ZERO
	player._vel_v = Vector3.ZERO
	player._prev_hv = Vector3.ZERO
	player._yaw_v = 0.0
	player._active = _was_active
	_say("the walker is free again at (%.2f, %.2f, %.2f)" % [player.global_position.x, player.global_position.y, player.global_position.z])


func _say(what: String) -> void:
	if _debug:
		print("[seat] ", what)


func _stage(stage: String) -> void:
	var cam := get_tree().get_first_node_in_group("casino_camera")
	if cam != null and cam.has_method("set_stage"):
		cam.set_stage(stage)
	_say("stage %s%s" % [stage, "" if cam != null else " (no camera in group casino_camera)"])


# =====================================================================================
# the walk to the chair's side
# =====================================================================================

## the height of the ground he walks on: the hall floor, the dais as nav.gd's cone, the platform
static func ground_y(p: Vector3) -> float:
	var r: float = Vector2(p.x - CP.CX, p.z + CP.CD).length()
	var r0: float = float(K.DAIS_R[0])
	var r1: float = float(K.DAIS_R[K.DAIS_R.size() - 1])
	return K.DAIS_TOP * clampf((r0 - r) / (r0 - r1), 0.0, 1.0)


## does the straight line a-b cut through the table and its chairs?
static func _blocked(a: Vector3, b: Vector3) -> bool:
	var p := Vector2((a.x - CP.CX) / KEEP_OUT.x, (a.z + CP.CD) / KEEP_OUT.y)
	var q := Vector2((b.x - CP.CX) / KEEP_OUT.x, (b.z + CP.CD) / KEEP_OUT.y)
	var d: Vector2 = q - p
	var t: float = -p.dot(d) / maxf(d.length_squared(), 1e-9)
	# only a line that passes the table on its way counts: one that starts or ends close to
	# it and leads away (he stands at a chair's back) is free
	return t > 0.02 and t < 0.98 and (p + d * t).length() < 1.0


## The path from a to the chair's side g: straight, or round the table along the oval AROUND
## (the short way), with its corners rounded.
func _plan(a: Vector3, g: Vector3) -> void:
	var pts: Array = [a]
	if _blocked(a, g):
		var ta: float = atan2((a.z + CP.CD) / AROUND.y, (a.x - CP.CX) / AROUND.x)
		var tg: float = atan2((g.z + CP.CD) / AROUND.y, (g.x - CP.CX) / AROUND.x)
		var d: float = wrapf(tg - ta, -PI, PI)
		var n: int = maxi(int(ceil(absf(d) / deg_to_rad(12.0))), 1)
		for j in range(0, n + 1):
			var t: float = ta + d * float(j) / n
			pts.append(Vector3(CP.CX + cos(t) * AROUND.x, 0.0, -CP.CD + sin(t) * AROUND.y))
		# no detour where he can see further along the oval
		while pts.size() > 2 and not _blocked(a, pts[2]):
			pts.remove_at(1)
	pts.append(g)
	for _i in 3:                      # Chaikin: cut the corners, keep the ends
		if pts.size() < 3:
			break
		var sm: Array = [pts[0]]
		for j in pts.size() - 1:
			sm.append((pts[j] as Vector3).lerp(pts[j + 1], 0.25))
			sm.append((pts[j] as Vector3).lerp(pts[j + 1], 0.75))
		sm.append(pts[pts.size() - 1])
		pts = sm
	_path = PackedVector3Array()
	_path_len = PackedFloat32Array()
	for j in pts.size():
		var p: Vector3 = pts[j]
		p.y = 0.0
		_path.append(p)
		_path_len.append(0.0 if j == 0 else _path_len[j - 1] + Vector2(p.x - _path[j - 1].x, p.z - _path[j - 1].z).length())


func _path_at(s: float) -> Vector3:
	var n: int = _path.size()
	var i := 1
	while i < n - 1 and _path_len[i] < s:
		i += 1
	var seg: float = _path_len[i] - _path_len[i - 1]
	return _path[i - 1].lerp(_path[i], clampf((s - _path_len[i - 1]) / maxf(seg, 1e-6), 0.0, 1.0))


func _approach(dt: float) -> void:
	var total: float = _path_len[_path_len.size() - 1]
	var left: float = total - _s
	# into his stride, and slowing into the last steps
	_v = move_toward(_v, lerpf(0.3, WALK, smoothstep(0.0, 0.9, left)), 3.0 * dt)
	var step: float = minf(_v * dt, left)
	_s += step
	var p: Vector3 = _path_at(_s)
	var ahead: Vector3 = _path_at(minf(_s + 0.3, total)) - _path_at(maxf(_s - 0.05, 0.0))
	var yaw_t: float = atan2(ahead.x, ahead.z) if ahead.length() > 0.01 else player.yaw
	# over the last steps he turns to face the table
	yaw_t = lerp_angle(yaw_t, _yaw_table, 1.0 - smoothstep(0.15, 0.9, left))
	player.yaw = lerp_angle(player.yaw, yaw_t, 1.0 - exp(-9.0 * dt))
	p.y = lerpf(player.global_position.y, ground_y(p), 1.0 - exp(-14.0 * dt))
	player.global_position = p
	# the game's gait, driven by the distance covered (scripts/actors/player.gd)
	var g: float = clampf(_v / WALK, 0.0, 1.0) + 0.3 * clampf((_v - WALK) / (RUN - WALK), 0.0, 1.0)
	player.gait = lerpf(player.gait, g, 1.0 - exp(-3.0 * dt))
	var stride: float = rig.stride_m(player.gait) if rig.has_method("stride_m") else player.stride_world
	player.phase += step / (stride * maxf(minf(player.gait, 1.0), 0.45))
	_settle_player(dt)
	rig.cfg = _walk_cfg
	player._apply_pose(_v)
	if left <= 0.004:
		_yaw0 = player.yaw
		_phase0 = player.phase
		_gait0 = player.gait
		tau = 0.0
		state = SEQ
		_say("at the chair's side")


## the lean, bank and coat swing the controller left behind die away
func _settle_player(dt: float) -> void:
	var k: float = exp(-6.0 * dt)
	player._lean *= k
	player._bank *= k
	player._arms *= k
	player._hem *= k
	player._hem_v *= k


# =====================================================================================
# the sequence
# =====================================================================================

static func _e(t: float, span: Array) -> float:
	return smoothstep(float(span[0]), float(span[1]), t)


## his step from the chair's side round the seat's corner to in front of it (chair frame, u 0..1)
func _step_at(u: float) -> Vector2:
	var stand := Vector2(0.0, Players.HIP_BACK + SLIDE - _foot_fwd())
	return SIDE.lerp(STEP_VIA, u).lerp(STEP_VIA.lerp(stand, u), u)


## how far in front of his hips his feet stand when he sits (the rig's pose_sit with _sit_cfg)
func _foot_fwd() -> float:
	var th: float = deg_to_rad(float(Players.SIT["thigh_fwd"]))
	var kn: float = deg_to_rad(float(Players.SIT["knee_flex"]))
	return PersonRig.THIGH * sin(th) + PersonRig.SHIN * sin(th - kn)


func _apply(t: float) -> void:
	if _player() == null:
		return
	var slide: float = SLIDE * (_e(t, T_PULL) - _e(t, T_SCOOT))
	chair.transform = _home * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, slide))
	player._lean = 0.0
	player._bank = 0.0
	player._arms = 0.0
	player._hem = Vector2.ZERO
	if t < float(T_SIT[0]):
		_apply_standing(t)
	else:
		_apply_sitting(t, slide)


## on his feet: at the chair's side, pulling it, stepping in front of it
func _apply_standing(t: float) -> void:
	var u: float = _e(t, T_STEP)
	var q: Vector2 = _step_at(u)
	player.global_position = _home * Vector3(q.x, 0.0, q.y)
	# he keeps facing the table and only half turns into his step
	var tan: Vector2 = _step_at(minf(u + 0.02, 1.0)) - _step_at(maxf(u - 0.02, 0.0))
	var tw: Vector3 = _home.basis * Vector3(tan.x, 0.0, tan.y)
	var into: float = wrapf(atan2(tw.x, tw.z) - _yaw_table, -PI, PI) * 0.45 * sin(PI * u)
	player.yaw = lerp_angle(_yaw0, _yaw_table, _e(t, T_TURN)) + into
	var ut: float = clampf((t - float(T_STEP[0])) / (float(T_STEP[1]) - float(T_STEP[0])), 0.0, 1.0)
	var along: float = _step_len[24] * u
	player.phase = _phase0 + along / STEP_STRIDE
	player.gait = _gait0 * (1.0 - _e(t, T_TURN)) + STEP_GAIT * smoothstep(0.0, 0.25, ut) * (1.0 - smoothstep(0.7, 1.0, ut))
	rig.cfg = _walk_cfg
	player._apply_pose(WALK * player.gait)
	# the hand on the chair's back: he bends to it a little
	var w: float = _e(t, T_REACH) * (1.0 - _e(t, T_LET))
	if w > 0.0:
		var hang: Array = [(rig.shoulders[1] as Node3D).basis, (rig.elbows[1] as Node3D).rotation]
		rig.torso.rotation.x += deg_to_rad(9.0) * w
		rig.neck.rotation.x -= deg_to_rad(5.0) * w
		var grab: Vector3 = rig.global_transform.affine_inverse() * (chair.global_transform * GRAB)
		Players.reach(rig, 1, grab, 15.0)
		_mix_arm(1, hang, w)


## from standing in front of the seat (k 0) down onto it (k 1), then in to the table
func _apply_sitting(t: float, slide: float) -> void:
	var k: float = _e(t, T_SIT)
	var seat: Vector3 = Players.sit_xform(CP.PLAYER_CHAIR, slide).origin
	var q: Vector2 = _step_at(1.0)
	var feet: Vector3 = _home * Vector3(q.x, 0.0, q.y)
	player.global_position = feet.lerp(seat, k)
	player.yaw = _yaw_table
	rig.rotation = Vector3(0.0, player.yaw, 0.0)
	# seated: the rig's own pose, hands on the seat while the chair moves, then up on the rail
	rig.cfg = _sit_cfg
	Players.sit(rig, Sim.t)
	var hands: float = _e(t, T_HANDS)
	rig.neck.rotation.y = deg_to_rad(Players.head_turn(Sim.t, 9.0, 14.0, 5)) * hands
	for i in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var on_seat := Vector3(0.265 * side, Players.SEAT_TOP + 0.02, 0.03)
		var on_rail: Vector3 = Players.hand_rest(i, _edge, slide)
		var p: Vector3 = on_seat.lerp(on_rail, hands) + Vector3(0.0, 0.07, -0.05) * sin(PI * hands)
		Players.reach(rig, i, p, lerpf(8.0, ELBOW_OUT, hands))
	if k >= 1.0:
		return
	var sit: Array = [rig.torso.rotation, rig.neck.rotation, rig.pelvis.position.y]
	var arms: Array = []
	for i in 2:
		arms.append([(rig.shoulders[i] as Node3D).basis, (rig.elbows[i] as Node3D).rotation])
	# standing: the walker's own rest pose
	rig.cfg = _walk_cfg
	player.gait = 0.0
	player._apply_pose(0.0)
	# between the two: hips back and down over planted feet, the body bowing forward
	var bow: float = deg_to_rad(24.0) * sin(PI * k)
	rig.pelvis.position = Vector3(0.0, lerpf(rig.pelvis.position.y, sit[2], k), 0.0)
	rig.pelvis.rotation = Vector3.ZERO
	rig.torso.rotation = (rig.torso.rotation as Vector3).lerp(sit[0], k) + Vector3(bow, 0.0, 0.0)
	rig.neck.rotation = (rig.neck.rotation as Vector3).lerp(sit[1], k) - Vector3(bow * 0.6, 0.0, 0.0)
	for i in 2:
		var stand: Array = [(rig.shoulders[i] as Node3D).basis, (rig.elbows[i] as Node3D).rotation]
		(rig.shoulders[i] as Node3D).basis = arms[i][0]
		(rig.elbows[i] as Node3D).rotation = arms[i][1]
		_mix_arm(i, stand, k)
		(rig.hips[i] as Node3D).position.z = 0.0
		rig._hip_z[i] = 0.0
		var ik: Vector2 = PersonRig.leg_ik(PersonRig.ANKLE_H - rig.pelvis.position.y, _foot_fwd() * k)
		rig._set_leg(i, ik.x, ik.y, 0.0)
	rig._update_skirt(_hem(k))


## arm i is posed; blend it back toward `from` ([shoulder basis, elbow rotation]) by 1 - w
func _mix_arm(i: int, from: Array, w: float) -> void:
	var sh: Node3D = rig.shoulders[i]
	var el: Node3D = rig.elbows[i]
	var a: Quaternion = (from[0] as Basis).orthonormalized().get_rotation_quaternion()
	var b: Quaternion = sh.basis.orthonormalized().get_rotation_quaternion()
	sh.basis = Basis(a.slerp(b, w))
	el.rotation = (from[1] as Vector3).lerp(el.rotation, w)


## the coat's hem between hanging (k 0, person_rig.gd _skirt_walk at rest) and draped over
## the seat (k 1, Players.seat_hem)
func _hem(k: float) -> PackedVector3Array:
	var hem := PackedVector3Array()
	var n: int = PersonRig.SKIRT_N
	var seated: PackedVector3Array = Players.seat_hem(_sit_cfg)
	for i in n:
		var a: float = TAU * float(i) / float(n)
		var c: float = cos(a)
		var s: float = sin(a)
		var hang := Vector3(float(_walk_cfg.get("hem_side", 0.245)) * s, PersonRig.HEM_Y,
			(float(_walk_cfg.get("hem_front", 0.19)) if c >= 0.0 else float(_walk_cfg.get("hem_back", 0.22))) * c - 0.01)
		hem.append(hang.lerp(seated[i], k))
	return hem
