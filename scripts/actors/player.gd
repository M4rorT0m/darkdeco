extends CharacterBody3D
## The player-controlled walker.
##   WASD / arrows (actions move_left/right/forward/back), Shift (run) - camera relative:
##   the camera looks down -Z without rotation, so forward = -Z (away from the camera),
##   right = +X. Gravity, smooth turning toward the movement direction, procedural walk cycle
##   driven by the distance actually travelled (feet stay planted).
## Shot mode (Sim.shot_mode): frozen in the concept pose, unless a --player-test script is
## given; then the script feeds the input (physics ticks) so shots can verify collisions:
##   --player-test="right:1.2,forward+run:2.5,left:0.8"   (action[+action]:seconds, ...)
## Actions in the script: left, right, forward, back, run, wait.

const Sim = preload("res://scripts/sim.gd")

const WALK_SPEED := 1.45
const RUN_SPEED := 3.4
const ACCEL := 7.0
const DECEL := 9.0
const TURN_RATE := 9.0
const GRAVITY := 9.8
const CAPSULE_R := 0.26
const CAPSULE_H := 1.80

var rig: Node3D
var stride_world := 1.0      ## world meters per gait cycle at full walking stride
var yaw := 0.0
var phase := 0.0
var gait := 1.0              ## current gait amount (0 stand .. 1 walk .. 1.3 run)
var concept_pose := {}       ## {pos, yaw, phase}
var _test: Array = []        ## [[PackedStringArray actions, end_time], ...]
var _test_t := 0.0
var _test_step := -1
var _active := true


func setup_player(p_rig: Node3D, pose: Dictionary, test_script: String) -> void:
	rig = p_rig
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
	var inp := _input_vector()
	# camera relative: the fixed camera looks down -Z, x right
	var wish := Vector3(inp.x, 0.0, inp.y)
	var target_speed: float = (RUN_SPEED if _running() else WALK_SPEED) * minf(wish.length(), 1.0)
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	var want: Vector3 = wish.normalized() * target_speed if wish.length() > 0.01 else Vector3.ZERO
	var rate: float = ACCEL if want.length() > hv.length() else DECEL
	hv = hv.move_toward(want, rate * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	var before := global_position
	move_and_slide()
	# fell off the world (should not happen with the nav colliders): respawn
	if global_position.y < -30.0:
		global_position = concept_pose["pos"]
		velocity = Vector3.ZERO
	var moved := global_position - before
	moved.y = 0.0
	var spd: float = moved.length() / maxf(delta, 1e-4)
	if hv.length() > 0.05:
		var target_yaw: float = atan2(hv.x, hv.z)
		yaw = lerp_angle(yaw, target_yaw, 1.0 - exp(-TURN_RATE * delta))
	# gait amount follows the real ground speed (walk = 1, run up to 1.3)
	var g_target: float = clampf(spd / WALK_SPEED, 0.0, 1.0)
	if spd > WALK_SPEED:
		g_target = 1.0 + 0.3 * clampf((spd - WALK_SPEED) / (RUN_SPEED - WALK_SPEED), 0.0, 1.0)
	gait = move_toward(gait, g_target, 4.0 * delta)
	phase += moved.length() / (stride_world * maxf(gait, 0.45))
	_apply_pose(spd)


func _apply_pose(spd: float = WALK_SPEED) -> void:
	rig.rotation = Vector3(0.0, yaw, 0.0)
	rig.pose_walk(phase, gait, clampf(spd / WALK_SPEED, 0.0, 1.0))
