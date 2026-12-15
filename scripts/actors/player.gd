extends CharacterBody3D
## The player-controlled walker.
##   WASD / arrows (actions move_left/right/forward/back), Shift (run) - camera relative:
##   the camera looks down -Z without rotation, so forward = -Z (away from the camera),
##   right = +X. Gravity, procedural walk cycle driven by the distance actually travelled
##   (feet stay planted). Feel (all critically damped springs, frame-rate independent):
##   * velocity eases in and out (no linear ramps), a heavier start than stop,
##   * facing turns with angular momentum; a tight turn while slow takes a little step,
##   * the body leans into acceleration and banks into turns,
##   * stopping finishes the current step and settles the feet side by side,
##   * idle breathing when standing.
## Shot mode (Sim.shot_mode): frozen in the concept pose, unless a --player-test script is
## given; then the script feeds the input (physics ticks) so shots can verify collisions:
##   --player-test="right:1.2,forward+run:2.5,left:0.8"   (action[+action]:seconds, ...)
## Actions in the script: left, right, forward, back, run, wait.

const Sim = preload("res://scripts/sim.gd")

const WALK_SPEED := 1.3
const RUN_SPEED := 3.4
const ACCEL_T := 0.32        ## s: velocity spring smooth time while speeding up
const DECEL_T := 0.26        ## s: ... while slowing down
const TURN_W := 11.0         ## rad/s: facing spring natural frequency
const LEAN_K := 4.0          ## deg of lean per m/s^2 of forward acceleration
const LEAN_MAX := 11.0
const HEM_W := 7.0           ## coat hem spring: natural frequency (rad/s) ...
const HEM_Z := 0.32          ## ... and damping ratio (under-damped: it swings and settles)
const HEM_K := 0.045         ## m of hem offset per m/s^2
const HEM_MAX := 0.16
const ARM_K := 5.0           ## deg of arm lag per m/s^2
const BANK_K := 2.6          ## deg of bank per (rad/s * m/s)
const BANK_MAX := 6.0
const SETTLE_RATE := 1.8     ## phase/s while finishing a step after stopping
const GRAVITY := 9.8
const CAPSULE_R := 0.26
const CAPSULE_H := 1.80

var rig: Node3D
var walk_speed := WALK_SPEED
var run_speed := RUN_SPEED
var stride_world := 1.0      ## world meters per gait cycle at full walking stride
var yaw := 0.0
var phase := 0.0
var gait := 1.0              ## current gait amount (0 stand .. 1 walk .. 1.3 run)
var concept_pose := {}       ## {pos, yaw, phase}
var fall_reset_y := -30.0     ## World scenes can place walkable floors below the default origin.
var _test: Array = []        ## [[PackedStringArray actions, end_time], ...]
var _test_t := 0.0
var _test_step := -1
var _active := true
var _vel_v := Vector3.ZERO   ## velocity spring state
var _yaw_v := 0.0            ## facing spring angular velocity
var _lean := 0.0
var _bank := 0.0
var _prev_hv := Vector3.ZERO
var _t := 0.0
var _hem := Vector2.ZERO     ## coat hem offset (rig local x = left, y = forward)
var _hem_v := Vector2.ZERO
var _arms := 0.0


func setup_player(p_rig: Node3D, pose: Dictionary, test_script: String) -> void:
	rig = p_rig
	# the player walks and runs on motion capture (scripts/actors/gait_clips.gd)
	rig.cfg["mocap"] = true
	add_child(rig)
	concept_pose = pose
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = CAPSULE_R
	cap.height = CAPSULE_H
	cs.shape = cap
	cs.position = Vector3(0, CAPSULE_H * 0.5, 0)
	add_child(cs)
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50.0)
	floor_constant_speed = true
	floor_stop_on_slope = true
	safe_margin = 0.02
	position = pose["pos"]
	yaw = pose["yaw"]
	phase = pose["phase"]
	gait = 1.0
	_apply_pose()
	if test_script != "":
		_parse_test(test_script)
		# shots run uncapped; lock frames to physics ticks so `--frames N` ~ N / 60 seconds
		Engine.max_fps = Engine.physics_ticks_per_second
	# frozen in the concept pose for screenshots, unless a test script drives the player
	_active = not Sim.shot_mode or not _test.is_empty()


func _parse_test(src: String) -> void:
	var t := 0.0
	for item in src.split(",", false):
		var kv := item.strip_edges().split(":")
		if kv.size() != 2:
			continue
		t += float(kv[1])
		_test.append([kv[0].split("+"), t])
	print("[people] player test: %d steps, %.2f s" % [_test.size(), t])


func _test_pressed(action: String) -> bool:
	if _test_step < 0 or _test_step >= _test.size():
		return false
	return (_test[_test_step][0] as PackedStringArray).has(action)


func _input_vector() -> Vector2:
	if not _test.is_empty():
		var v := Vector2.ZERO
		if _test_pressed("left"): v.x -= 1.0
		if _test_pressed("right"): v.x += 1.0
		if _test_pressed("forward"): v.y -= 1.0
		if _test_pressed("back"): v.y += 1.0
		return v.limit_length(1.0)
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back")


func _running() -> bool:
	if not _test.is_empty():
		return _test_pressed("run")
	return Input.is_action_pressed("run")


func _physics_process(delta: float) -> void:
	if not _active:
		return
	if not _test.is_empty():
		_test_t += delta
		var step := _test.size()
		for i in _test.size():
			if _test_t < float(_test[i][1]):
				step = i
				break
		if step != _test_step:
			print("[people] player test t=%.2f step %d pos=(%.2f, %.2f, %.2f) d=%.2f" % [_test_t, step, position.x, position.y, position.z, -position.z])
			_test_step = step
	_t += delta
	var inp := _input_vector()
	# camera relative: the fixed camera looks down -Z, x right
	var wish := Vector3(inp.x, 0.0, inp.y)
	# a camera that turns (the casino's rail, casino/camera_rail.gd) marks itself with the meta
	# "walk_yaw": the input turns with its yaw, so "forward" stays "into the picture"
	var cam := get_viewport().get_camera_3d()
	if cam != null and cam.has_meta("walk_yaw"):
		wish = wish.rotated(Vector3.UP, cam.global_rotation.y)
	var target_speed: float = (run_speed if _running() else walk_speed) * minf(wish.length(), 1.0)
	var want: Vector3 = wish.normalized() * target_speed if wish.length() > 0.01 else Vector3.ZERO
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	var st: float = ACCEL_T if want.length() > hv.length() + 0.01 else DECEL_T
	hv = _smooth_damp(hv, want, st, delta)
	if want == Vector3.ZERO and hv.length() < 0.02:
		hv = Vector3.ZERO
		_vel_v = Vector3.ZERO
	velocity.x = hv.x
	velocity.z = hv.z
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	var before := global_position
	move_and_slide()
	# fell off the world (should not happen with the nav colliders): respawn
	if global_position.y < fall_reset_y:
		global_position = concept_pose["pos"]
		velocity = Vector3.ZERO
	var moved := global_position - before
	moved.y = 0.0
	var spd: float = moved.length() / maxf(delta, 1e-4)
	# facing: a critically damped spring toward the travel (or wished) direction
	var face_dir: Vector3 = hv if hv.length() > 0.12 else want
	var yaw_rate := 0.0
	if face_dir.length() > 0.05:
		var target_yaw: float = atan2(face_dir.x, face_dir.z)
		var err: float = wrapf(target_yaw - yaw, -PI, PI)
		_yaw_v += (TURN_W * TURN_W * err - 2.0 * TURN_W * _yaw_v) * delta
	else:
		_yaw_v *= exp(-2.0 * TURN_W * delta)
	yaw_rate = _yaw_v
	yaw = wrapf(yaw + _yaw_v * delta, -PI, PI)
	# gait amount follows the real ground speed (walk = 1, run up to 1.3)
	var g_target: float = clampf(spd / walk_speed, 0.0, 1.0)
	if spd > walk_speed:
		g_target = 1.0 + 0.3 * clampf((spd - walk_speed) / (run_speed - walk_speed), 0.0, 1.0)
	if rig.has_method("stride_m") and bool(rig.cfg.get("mocap", false)):
		stride_world = rig.stride_m(gait)
	var adv: float = moved.length() / (stride_world * maxf(gait if gait < 1.0 else 1.0, 0.45))
	if spd < 0.08:
		# standing: finish the step so the feet end side by side (phase 0.25 / 0.75), and
		# a turn on the spot shuffles the feet a little
		var turn_step: float = absf(yaw_rate) * delta * 0.09
		var rest: float = fposmod(phase - 0.25, 0.5)
		var left: float = 0.0 if rest < 0.002 else 0.5 - rest
		if turn_step > 0.0005:
			adv += turn_step
			g_target = maxf(g_target, 0.35)
		elif left > 0.0:
			adv += minf(left, SETTLE_RATE * delta)
			g_target = maxf(g_target, 0.4 * clampf(left / 0.25, 0.0, 1.0))
	gait = _approach(gait, g_target, 3.0 if g_target > gait else 2.2, delta)
	phase += adv
	# lean into acceleration, bank into turns (springs keep them soft)
	var acc: Vector3 = (hv - _prev_hv) / maxf(delta, 1e-4)
	_prev_hv = hv
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var lean_t: float = clampf(acc.dot(fwd) * LEAN_K, -LEAN_MAX, LEAN_MAX) + 7.0 * clampf((spd - walk_speed) / (run_speed - walk_speed), 0.0, 1.0)
	var bank_t: float = clampf(yaw_rate * spd * BANK_K, -BANK_MAX, BANK_MAX)
	_lean = lerpf(_lean, lean_t, 1.0 - exp(-6.0 * delta))
	# coat: an under-damped spring pulled opposite to the body's acceleration (incl. the
	# centripetal one in turns), so it trails on a start, swings forward on a stop and
	# flares out of a turn, then settles
	var left := Vector3(cos(yaw), 0.0, -sin(yaw))
	var cen: Vector3 = fwd.cross(Vector3.UP) * (-yaw_rate * spd)    # centripetal accel
	var a_tot: Vector3 = acc + cen
	var a_loc := Vector2(a_tot.dot(left), a_tot.dot(fwd))
	var hem_t: Vector2 = (-a_loc * HEM_K).limit_length(HEM_MAX)
	_hem_v += (HEM_W * HEM_W * (hem_t - _hem) - 2.0 * HEM_Z * HEM_W * _hem_v) * delta
	_hem += _hem_v * delta
	_hem = _hem.limit_length(HEM_MAX * 1.3)
	# arms lag the same way (they hang from the shoulders)
	_arms = lerpf(_arms, clampf(-a_loc.y * ARM_K, -18.0, 18.0), 1.0 - exp(-5.0 * delta))
	_bank = lerpf(_bank, bank_t, 1.0 - exp(-6.0 * delta))
	_apply_pose(spd)


## critically damped spring (Unity-style SmoothDamp) for vectors
func _smooth_damp(cur: Vector3, target: Vector3, smooth_t: float, dt: float) -> Vector3:
	var omega: float = 2.0 / maxf(smooth_t, 1e-4)
	var x: float = omega * dt
	var ex: float = 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var change: Vector3 = cur - target
	var temp: Vector3 = (_vel_v + change * omega) * dt
	_vel_v = (_vel_v - temp * omega) * ex
	return target + (change + temp) * ex


## smooth exponential approach (frame-rate independent)
static func _approach(cur: float, target: float, rate: float, dt: float) -> float:
	return lerpf(cur, target, 1.0 - exp(-rate * dt))


func _apply_pose(spd: float = WALK_SPEED) -> void:
	rig.rotation = Vector3(0.0, yaw, 0.0)
	var breath: float = sin(TAU * _t / 4.2) * clampf(1.0 - gait * 2.0, 0.0, 1.0)
	rig.pose_walk(phase, gait, clampf(spd / walk_speed, 0.0, 1.0), {"lean": _lean, "bank": _bank, "breath": breath, "hem": _hem, "arms": _arms})
