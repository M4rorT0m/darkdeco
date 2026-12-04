extends "res://speeder/actors/vehicle.gd"
## Scene 1 trial: agile free rolls against a continuous self-righting spring.
## Scene 7 continues to instantiate vehicle.gd until this handling is playtested.
const PITCH_UP := 60.0 * PI / 180.0
const PITCH_DOWN := 50.0 * PI / 180.0
const CURVE_BANK := 18.0 * PI / 180.0
const GRAVITY := 9.81
const LATERAL_ACCEL := 40.0
const THRUST_ACCEL := 32.0
const BRAKE_ACCEL := 50.0
const VERTICAL_ACCEL := 20.0
const PITCH_RATE := 85.0 * PI / 180.0
const ROLL_MIN_RATE := 90.0 * PI / 180.0
const ROLL_MAX_RATE := 130.0 * PI / 180.0
const ROLL_RESTORE_MAX := 120.0 * PI / 180.0
const ROLL_RESTORE_GAIN := 2.8
const ROLL_RESPONSE := 8.0

var _upright := true
var _pitch_idle := 10.0


func setup(world, opts: Dictionary) -> void:
	_upright = not opts.has("classic-flight")
	super.setup(world, opts)


func upright_flight() -> bool:
	return _upright and not inspection


func hover_leveling() -> float:
	# This profile rights itself at cruise speed too, so camera recovery must not
	# inherit the classic hover-only speed gate.
	return _hover_level_strength if upright_flight() else super.hover_leveling()


func reset_at_dock() -> void:
	_pitch_idle = 10.0
	super.reset_at_dock()


func reset_attitude() -> void:
	_pitch_idle = 10.0
	super.reset_attitude()


func steer_mouse(relative: Vector2, sensitivity := 0.0022, view_bank := 0.0) -> void:
	if not upright_flight():
		super.steer_mouse(relative, sensitivity, view_bank)
		return
	# Keep axial roll in one place (roll.angle). World yaw and pitch cannot hide a
	# second bank that would fight the spring or reappear during recovery.
	var frame := aim_basis()
	var yaw := Dynamics.horizontal_heading(frame, heading)
	var pitch := asin(clampf(-frame.z.y, -1.0, 1.0))
	var pitch_gain := lerpf(0.65, 1.0, maneuver_authority())
	var motion := Vector2(relative.x * Dynamics.yaw_gain(_motion_speed) * 1.25, relative.y * pitch_gain) * sensitivity
	motion = motion.rotated(-view_bank)
	if motion.length_squared() < 0.000000000001:
		return
	yaw = wrapf(yaw - motion.x, -PI, PI)
	var change := -motion.y
	# Increasing resistance near the limit feels softer than hitting a hard wall.
	# Reverse input has full authority immediately; discarded input is never queued.
	if change * pitch > 0.0:
		var bound := PITCH_UP if pitch >= 0.0 else PITCH_DOWN
		change *= 1.0 - 0.85 * smoothstep(bound * 0.7, bound, absf(pitch))
	pitch = clampf(pitch + change, -PITCH_DOWN, PITCH_UP)
	if absf(motion.y) > 0.000001:
		_pitch_idle = 0.0
	if is_flying():
		yaw = _bounded_yaw(yaw)
		_note_manual_steering()
	_set_upright_aim(yaw, pitch)


func _bounded_yaw(yaw: float) -> float:
	# A wider high-speed turn must not leave several seconds of steering queued
	# after the mouse stops. Keep aim within 0.6 seconds of attainable rotation.
	var lead := minf(Dynamics.yaw_lead(_motion_speed), _yaw_rate_limit() * 0.6)
	return heading + clampf(wrapf(yaw - heading, -PI, PI), -lead, lead)


func _yaw_rate_limit() -> float:
	return Dynamics.yaw_rate(_motion_speed)


func _set_upright_aim(yaw: float, pitch: float) -> void:
	_aim_frame = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, clampf(pitch, -PITCH_DOWN, PITCH_UP))
	_store_aim_angles()


func _fly(delta: float, command: Vector3, brake: bool, roll_input := 0.0) -> void:
	if not upright_flight():
		super._fly(delta, command, brake, roll_input)
		return
	if delta <= 0.0:
		return
	if not _flight_ready:
		_flight_frame = Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, clampf(-_visual_pitch, -PITCH_DOWN, PITCH_UP))
		_flight_ready = true
	var aim := aim_basis()
	var yaw := Dynamics.horizontal_heading(_flight_frame, heading)
	var pitch := asin(clampf(-_flight_frame.z.y, -1.0, 1.0))
	var target_yaw := Dynamics.horizontal_heading(aim, yaw)
	var target_pitch := clampf(asin(clampf(-aim.z.y, -1.0, 1.0)), -PITCH_DOWN, PITCH_UP)
	var forward_speed := maxf(0.0, velocity.dot(-_flight_frame.z))
	var moving := smoothstep(0.0, 30.0, _motion_speed * 3.6)
	# Keep high-speed resistance, but remove the previous very wide, slow curve
	# envelope. A/D rolls about the nose instead of forcing an additional yaw turn.
	var yaw_cap := _yaw_rate_limit()
	var banking := clampf(roll_input, -1.0, 1.0)
	_pitch_idle += delta
	# Give a deliberate pitch input time to reach the body, then relax the nose
	# at every speed, including with W held. Thrust is not an attitude lock.
	var caught_pitch := absf(target_pitch - pitch) < deg_to_rad(3.0) or _pitch_idle > 1.2
	var recovering := _pitch_idle > 0.5 and caught_pitch
	if recovering:
		target_pitch = lerpf(target_pitch, 0.0, 1.0 - exp(-1.8 * delta))
	_hover_level_strength = 1.0 if absf(banking) < 0.001 else 0.0
	target_yaw = _bounded_yaw(target_yaw)
	_set_upright_aim(target_yaw, target_pitch)
	var yaw_error := wrapf(target_yaw - yaw, -PI, PI)
	var next_yaw := yaw + clampf(yaw_error * (1.0 - exp(-4.0 * delta)), -yaw_cap * delta, yaw_cap * delta)
	var pitch_step := (target_pitch - pitch) * (1.0 - exp(-4.0 * delta))
	var next_pitch := clampf(pitch + clampf(pitch_step, -PITCH_RATE * delta, PITCH_RATE * delta), -PITCH_DOWN, PITCH_UP)
	var proposed := Basis(Vector3.UP, next_yaw) * Basis(Vector3.RIGHT, next_pitch)
	var pivot_world := to_global(BODY_PIVOT)
	var previous_yaw := yaw
	if proposed.z.distance_squared_to(_flight_frame.z) < 0.000000000001 or _flight_pose_clear(proposed, pivot_world):
		_flight_frame = proposed
	else:
		# Do not store an unreachable turn against a wall or the ground.
		_set_upright_aim(yaw, pitch)
	heading = Dynamics.horizontal_heading(_flight_frame, heading)
	_level_heading = heading
	rotation = Vector3(0.0, heading - PI / 2.0, 0.0)
	global_position = pivot_world - global_basis * BODY_PIVOT
	var yaw_rate := wrapf(heading - previous_yaw, -PI, PI) / delta
	var curve_bank := clampf(atan2(yaw_rate * forward_speed, GRAVITY), -CURVE_BANK, CURVE_BANK) * moving
	var target_bank := curve_bank - command.x * deg_to_rad(5.0)
	_step_spring_roll(delta, banking, target_bank)
	_visual_bank = 0.0
	_visual_pitch = -asin(clampf(-_flight_frame.z.y, -1.0, 1.0))
	_update_visual(0.0)
	_move_upright(delta, command, brake)


func _step_spring_roll(delta: float, input_axis: float, turn_bank: float) -> void:
	var active := absf(input_axis) > 0.001
	# Wrapped proportional error has a definite return direction even at exactly
	# upside down. A sine-only restoring force would get stuck there.
	var error := wrapf(turn_bank - roll.angle, -PI, PI)
	var restore := clampf(error * ROLL_RESTORE_GAIN, -ROLL_RESTORE_MAX, ROLL_RESTORE_MAX)
	var manual := -input_axis * lerpf(ROLL_MIN_RATE, ROLL_MAX_RATE, maneuver_authority())
	# Manual authority always exceeds opposing spring force, so a held key can
	# complete repeated rolls. Releasing it restores full self-righting strength.
	var target_rate := manual + restore * (0.2 if active else 1.0)
	var decay := exp(-ROLL_RESPONSE * delta)
	roll.angle = wrapf(roll.angle + target_rate * delta + (roll.rate - target_rate) * (1.0 - decay) / ROLL_RESPONSE, -PI, PI)
	roll.rate = target_rate + (roll.rate - target_rate) * decay
	if not active and absf(error) < 0.0001 and absf(roll.rate) < 0.0001:
		roll.angle = turn_bank
		roll.rate = 0.0


func _move_upright(delta: float, command: Vector3, brake: bool) -> void:
	var forward := -_flight_frame.z
	var level := Basis(Vector3.UP, heading)
	var limit := speed_limit()
	var want := forward * command.z * (limit if command.z >= 0.0 else REVERSE_SPEED)
	# Lateral parking thrusters stay horizontal even while the body leans.
	want += level.x * command.x * STRAFE_SPEED + Vector3.UP * command.y * CLIMB_SPEED
	want = want.limit_length(limit)
	if brake:
		velocity = velocity.move_toward(Vector3.ZERO, BRAKE_ACCEL * delta)
	else:
		# Separate acceleration from the requested top speed. High-speed direction
		# changes retain momentum instead of redirecting velocity in one frame.
		var local_velocity := level.inverse() * velocity
		var local_want := level.inverse() * want
		var slow_down := command.z <= 0.0 or velocity.length() > limit + 0.1
		var forward_accel := BRAKE_ACCEL * 0.65 if slow_down else THRUST_ACCEL
		local_velocity.x = move_toward(local_velocity.x, local_want.x, LATERAL_ACCEL * delta)
		local_velocity.y = move_toward(local_velocity.y, local_want.y, VERTICAL_ACCEL * delta)
		local_velocity.z = move_toward(local_velocity.z, local_want.z, forward_accel * delta)
		velocity = (level * local_velocity).limit_length(maxf(velocity.length(), limit))
	move_and_slide()
	_motion_speed = minf(velocity.length(), get_real_velocity().length())
	if global_position.y < minimum_height():
		global_position.y = minimum_height()
		velocity.y = maxf(0.0, velocity.y)


func status_text() -> String:
	if upright_flight() and is_flying() and _notice_time <= 0.0:
		return "FLUG · SELBSTAUFRICHTEND" if velocity.length() > 0.3 else "SCHWEBEN · SELBSTAUFRICHTEND"
	return super.status_text()
