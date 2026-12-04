extends "res://speeder/actors/vehicle.gd"
## Shared scene 1 / scene 7 flight: free manoeuvres with idle attitude assistance.
## Aim and body retain their complete orientation through loops and inverted flight.
const CURVE_BANK := 18.0 * PI / 180.0
const GRAVITY := 9.81
const LATERAL_ACCEL := 40.0
const THRUST_ACCEL := 32.0
const BRAKE_ACCEL := 50.0
const VERTICAL_ACCEL := 20.0
const PITCH_RATE := 85.0 * PI / 180.0
const ROLL_MIN_RATE := 90.0 * PI / 180.0
const ROLL_MAX_RATE := 130.0 * PI / 180.0
const ROLL_RESPONSE := 8.0
const MOUSE_SAMPLE_HOLD := 0.08
const LEVEL_RESPONSE := 9.0
const LEVEL_RATE := 240.0 * PI / 180.0
const AIM_LEAD_SECONDS := 0.6

var _upright := true
var _mouse_idle := 10.0
var _pitch_idle := 10.0


func setup(world, opts: Dictionary) -> void:
	_upright = not opts.has("classic-flight")
	super.setup(world, opts)


func upright_flight() -> bool:
	return _upright and not inspection


func hover_leveling() -> float:
	return _hover_level_strength if upright_flight() else super.hover_leveling()


func reset_at_dock() -> void:
	_mouse_idle = 10.0
	_pitch_idle = 10.0
	super.reset_at_dock()


func reset_attitude() -> void:
	_mouse_idle = 10.0
	_pitch_idle = 10.0
	super.reset_attitude()


func steer_mouse(relative: Vector2, sensitivity := 0.0022, view_bank := 0.0) -> void:
	if not upright_flight():
		super.steer_mouse(relative, sensitivity, view_bank)
		return
	# Flight controls follow the craft, including in the lagging chase view:
	# pull-up in inverted flight initially points down into a half-loop.
	# RMB still uses screen-relative free look in the camera controller.
	var frame := aim_basis()
	var bank := Basis(Vector3.BACK, roll.angle + _visual_bank)
	var craft := frame * bank
	var motion := Vector2(relative.x * Dynamics.yaw_gain(_motion_speed) * 1.25,
		relative.y * lerpf(0.65, 1.0, maneuver_authority())) * sensitivity
	# Bound one event before constructing an axis-angle, so huge mouse deltas
	# cannot wrap around 360 degrees or leave seconds of commands queued.
	motion.x = clampf(motion.x, -_yaw_rate_limit() * AIM_LEAD_SECONDS, _yaw_rate_limit() * AIM_LEAD_SECONDS)
	motion.y = clampf(motion.y, -PITCH_RATE * AIM_LEAD_SECONDS, PITCH_RATE * AIM_LEAD_SECONDS)
	var turn := craft.y * -motion.x + craft.x * -motion.y
	if turn.length_squared() < 0.000000000001:
		return
	_aim_frame = (Basis(turn.normalized(), turn.length()) * frame).orthonormalized()
	if is_flying():
		_mouse_idle = 0.0
		if absf(motion.y) > 0.000001:
			_pitch_idle = 0.0
		_note_manual_steering()
		_hover_active = false
		if _flight_ready:
			_aim_frame = _limited_maneuver_target(_aim_frame)
	_store_aim_angles()


func _yaw_rate_limit() -> float:
	return Dynamics.yaw_rate(_motion_speed)


func _local_turn(from: Basis, to: Basis) -> Vector3:
	var difference := (from.get_rotation_quaternion().inverse() * to.get_rotation_quaternion()).normalized()
	if difference.w < 0.0:
		difference = -difference
	# atan2 remains accurate for sub-degree physics steps. get_axis() falls back
	# to an unnormalised vector near identity, which would erase gentle banking.
	var vector := Vector3(difference.x, difference.y, difference.z)
	var length := vector.length()
	return vector * (2.0 * atan2(length, difference.w) / length) if length > 0.0000001 else Vector3.ZERO


func _turn_fraction(turn: Vector3, seconds: float) -> float:
	# Components are measured in the actual craft axes, not a projected world
	# heading which flips by 180 degrees when the nose passes a vertical pole.
	var fraction := 1.0
	if absf(turn.x) > 0.00001:
		fraction = minf(fraction, PITCH_RATE * seconds / absf(turn.x))
	if absf(turn.y) > 0.00001:
		fraction = minf(fraction, _yaw_rate_limit() * seconds / absf(turn.y))
	if absf(turn.z) > 0.00001:
		fraction = minf(fraction, PITCH_RATE * seconds / absf(turn.z))
	return fraction


func _limited_maneuver_target(target: Basis) -> Basis:
	var bank := Basis(Vector3.BACK, roll.angle + _visual_bank)
	var turn := _local_turn(_flight_frame * bank, target * bank)
	return _flight_frame.slerp(target, _turn_fraction(turn, AIM_LEAD_SECONDS)).orthonormalized()


func _fly(delta: float, command: Vector3, brake: bool, roll_input := 0.0) -> void:
	if not upright_flight():
		super._fly(delta, command, brake, roll_input)
		return
	if delta <= 0.0:
		return
	if not _flight_ready:
		_flight_frame = Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, -_visual_pitch)
		_flight_ready = true
	_mouse_idle += delta
	_pitch_idle += delta
	var target := _limited_maneuver_target(aim_basis())
	var rolling := absf(roll_input) > 0.001
	# Only active roll/pitch manoeuvres suspend assistance. The tiny mouse hold
	# bridges event sampling, not an intentional post-release waiting period.
	var assist := not rolling and _pitch_idle >= MOUSE_SAMPLE_HOLD
	var quiet := _mouse_idle >= MOUSE_SAMPLE_HOLD
	if assist:
		roll.rate = 0.0  # No extra tilt from coasting after the roll key is released.
	else:
		_step_manual_roll(delta, roll_input)
	var bank := Basis(Vector3.BACK, roll.angle + _visual_bank)
	var previous := _flight_frame
	var turn := _local_turn(previous * bank, target * bank)
	var blend := minf(1.0 - exp(-4.0 * delta), _turn_fraction(turn, delta))
	var proposed := previous.slerp(target, blend).orthonormalized()
	_hover_level_strength = 1.0 if assist else 0.0
	if assist:
		var combined := proposed * bank
		var recovered: Basis
		if quiet:
			var course := Dynamics.horizontal_heading(combined, _level_heading)
			if not _hover_active:
				_hover_heading = course
			else:
				# Retain legitimate rate-limited yaw tracking, while keeping a fixed
				# recovery course through near-vertical quaternion interpolation.
				var before_course := Dynamics.horizontal_heading(previous, course)
				_hover_heading += wrapf(course - before_course, -PI, PI)
			var level := Basis(Vector3.UP, _hover_heading)
			var error := _local_turn(combined, level).length()
			var amount := 1.0 - exp(-LEVEL_RESPONSE * delta)
			if error > 0.00001:
				amount = minf(amount, LEVEL_RATE * delta / error)
			recovered = combined.slerp(level, amount).orthonormalized()
			# Cancel queued tilt; retain only pending yaw at the normal steering
			# rate. Applying a second slow aim filter would delay recovery again.
			var aim_course := Dynamics.horizontal_heading(target, course)
			var lead := clampf(wrapf(aim_course - course, -PI, PI), -_yaw_rate_limit() * AIM_LEAD_SECONDS, _yaw_rate_limit() * AIM_LEAD_SECONDS)
			target = Basis(Vector3.UP, lead) * recovered * bank.inverse()
		else:
			# Normal horizontal steering must not lock a released bank. Right the
			# actual combined pose around its nose, retaining the curve's small lean.
			var up := Vector3.UP - combined.z * combined.z.dot(Vector3.UP)
			var correction := Basis.IDENTITY
			if up.length_squared() > 0.0025:
				up = up.normalized().rotated(combined.z, _visual_bank)
				var error := combined.y.signed_angle_to(up, combined.z)
				correction = Basis(combined.z, clampf(error * (1.0 - exp(-LEVEL_RESPONSE * delta)), -LEVEL_RATE * delta, LEVEL_RATE * delta))
			recovered = correction * combined
			target = correction * target
		proposed = (recovered * bank.inverse()).orthonormalized()
	_hover_active = assist and quiet
	_aim_frame = target.orthonormalized()
	_store_aim_angles()
	var pivot_world := to_global(BODY_PIVOT)
	if proposed.z.distance_squared_to(previous.z) < 0.000000000001 or _flight_pose_clear(proposed, pivot_world):
		_flight_frame = proposed
	else:
		# Discard blocked commands instead of springing back into an unreachable aim.
		_aim_frame = _flight_frame
		_store_aim_angles()
	_level_heading = Dynamics.horizontal_heading(_flight_frame, _level_heading)
	heading = _level_heading
	rotation = Vector3(0.0, heading - PI / 2.0, 0.0)
	global_position = pivot_world - global_basis * BODY_PIVOT
	var local_rate := _local_turn(previous * bank, _flight_frame * bank) / delta
	var forward_speed := maxf(0.0, velocity.dot(-_flight_frame.z))
	var moving := smoothstep(0.0, 30.0, _motion_speed * 3.6)
	var curve_bank := clampf(atan2(local_rate.y * forward_speed, GRAVITY), -CURVE_BANK, CURVE_BANK) * moving
	var desired_bank := 0.0 if assist and quiet else curve_bank - command.x * deg_to_rad(5.0)
	_visual_bank = lerpf(_visual_bank, desired_bank, 1.0 - exp(-(LEVEL_RESPONSE if assist and quiet else 4.0) * delta))
	_visual_pitch = -asin(clampf(-_flight_frame.z.y, -1.0, 1.0))
	_update_visual(0.0)
	_move_upright(delta, command, brake)


func _step_manual_roll(delta: float, input_axis: float) -> void:
	var active := absf(input_axis) > 0.001
	var target_rate := -clampf(input_axis, -1.0, 1.0) * lerpf(ROLL_MIN_RATE, ROLL_MAX_RATE, maneuver_authority())
	var response := ROLL_RESPONSE if active else 12.0
	var decay := exp(-response * delta)
	roll.angle = wrapf(roll.angle + target_rate * delta + (roll.rate - target_rate) * (1.0 - decay) / response, -PI, PI)
	roll.rate = target_rate + (roll.rate - target_rate) * decay
	if not active and absf(roll.rate) < 0.00001:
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
