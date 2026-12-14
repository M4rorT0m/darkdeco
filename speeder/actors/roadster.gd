extends "res://speeder/actors/vehicle.gd"
## Shared hover flight. Steering changes course, suspension only moves the body.
const CURVE_BANK := 63.0 * PI / 180.0
const GRAVITY := 9.81
const LATERAL_ACCEL := 40.0
const THRUST_ACCEL := 32.0
const BRAKE_ACCEL := 50.0
const VERTICAL_ACCEL := 20.0
const PITCH_RATE := 85.0 * PI / 180.0
const ROLL_SECONDS := 1.55
const MAX_INVERTED_TIME := 2.8
const UNLOADED_GRACE := 0.25
const RIGHTING_RATE := 200.0 * PI / 180.0
const INPUT_GRACE := 0.40
const LEVEL_FADE := 0.35
const AIM_CATCHUP := 1.2
const LEVEL_RESPONSE := 2.8
const STEERING_RESPONSE := 5.0
const AIM_LEAD_SECONDS := 0.6

var _upright := true
var _key_rate := 0.0
var _turn_bank := 0.0
var _sway := Vector2.ZERO # lateral bank (rad), vertical displacement (m)
var _sway_rate := Vector2.ZERO
var _roll_held := false
var _roll_direction := 0.0
var _roll_time := 0.0
var _pitch_rate := 0.0
var _inverted_time := 0.0
var _unloaded_time := 0.0
var _righting := false


func setup(world, opts: Dictionary) -> void:
	_upright = not opts.has("classic-flight")
	super.setup(world, opts)


func upright_flight() -> bool:
	return _upright and not inspection


func hover_leveling() -> float:
	return _hover_level_strength if upright_flight() else super.hover_leveling()


func steer_mouse(relative: Vector2, sensitivity := 0.0022, view_bank := 0.0) -> void:
	if not upright_flight():
		super.steer_mouse(relative, sensitivity, view_bank)
		return
	if _righting:
		return
	# Follow intentional rolls. The passive lean of a turn or a lateral
	# thruster must never mix a horizontal mouse swipe into a climb.
	var frame := aim_basis()
	var bank := Basis(Vector3.BACK, roll.angle)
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
	var bank := Basis(Vector3.BACK, roll.angle)
	var turn := _local_turn(_flight_frame * bank, target * bank)
	return _flight_frame.slerp(target, _turn_fraction(turn, AIM_LEAD_SECONDS)).orthonormalized()


func reset_attitude() -> void:
	_reset_motion()
	super.reset_attitude()


func _reset_motion() -> void:
	_key_rate = 0.0
	_turn_bank = 0.0
	_sway = Vector2.ZERO
	_sway_rate = Vector2.ZERO
	_roll_direction = 0.0
	_roll_time = 0.0
	_roll_held = false
	_pitch_rate = 0.0
	_inverted_time = 0.0
	_unloaded_time = 0.0
	_righting = false


func _update_visual(delta: float) -> void:
	if not is_flying() and _flight_ready:
		_reset_motion()
	super._update_visual(delta)
	if is_flying() and upright_flight():
		assembly.position.y += _sway.y


func _fly(delta: float, command: Vector3, brake: bool, roll_input := 0.0, yaw_input := 0.0) -> void:
	if not upright_flight():
		super._fly(delta, command, brake, roll_input, yaw_input)
		return
	if delta <= 0.0:
		return
	if not _flight_ready:
		_flight_frame = Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, -_visual_pitch)
		_flight_ready = true
	_step_roll(delta, roll_input, brake)
	var previous := _flight_frame
	var yaw := _key_yaw(delta, yaw_input)
	var proposed := _steer(delta, yaw)
	var pivot_world := to_global(BODY_PIVOT)
	if proposed.z.distance_squared_to(previous.z) < 0.000000000001 or _flight_pose_clear(proposed, pivot_world):
		_flight_frame = proposed
	else:
		# Discard blocked commands instead of springing back into an unreachable aim.
		_aim_frame = _flight_frame
		_hover_active = false
		_key_rate = 0.0
		_store_aim_angles()
	_level_heading = Dynamics.horizontal_heading(_flight_frame, _level_heading)
	heading = _level_heading
	rotation = Vector3(0.0, heading - PI / 2.0, 0.0)
	global_position = pivot_world - global_basis * BODY_PIVOT
	var local_rate := _local_turn(previous, _flight_frame) / delta
	_pitch_rate = local_rate.x
	_visual_pitch = -asin(clampf(-_flight_frame.z.y, -1.0, 1.0))
	_update_visual(0.0)
	var before := velocity
	_move_upright(delta, command, brake)
	# Only a change in horizontal course loads the cornering thrusters.
	# Projecting the cross product also fades the bank near vertical flight.
	var corner_rate := previous.z.cross(_flight_frame.z).y / delta
	_suspension(delta, 0.0 if brake else command.x, corner_rate, (velocity - before) / delta)


func _key_yaw(delta: float, axis: float) -> float:
	# Turn on the spot at low speed. At cruise the lateral thrusters have
	# to bend the flight path as well, so limit the requested cornering load.
	var rate := minf(deg_to_rad(85.0), LATERAL_ACCEL * 0.92 / maxf(1.0, _motion_speed))
	var target := -clampf(axis, -1.0, 1.0) * rate
	var response := 14.0 if is_zero_approx(axis) else 10.0
	var decay := exp(-response * delta)
	var angle := target * delta + (_key_rate - target) * (1.0 - decay) / response
	_key_rate = target + (_key_rate - target) * decay
	return angle


func _check_inversion(delta: float, up: float) -> void:
	# A pulled loop generates inward acceleration (v * angular velocity).
	# A straight inverted glide, negative-G push or mouse jitter does not.
	if up < 0.0:
		_inverted_time += delta
		var loaded := _motion_speed * _pitch_rate > 0.8 * GRAVITY
		_unloaded_time = 0.0 if loaded else _unloaded_time + delta
		if _inverted_time >= MAX_INVERTED_TIME or _unloaded_time >= UNLOADED_GRACE:
			_righting = true
	else:
		_inverted_time = 0.0
		_unloaded_time = 0.0
		if up > 0.985:
			_righting = false


func _steer(delta: float, yaw: float) -> Basis:
	# An automatic roll always finishes on its own. Level the underlying course
	# independently so that releasing the key halfway never strands the pilot.
	var bank := Basis.IDENTITY if _roll_direction != 0.0 else Basis(Vector3.BACK, roll.angle)
	var body := _flight_frame * bank
	var was_righting := _righting
	_check_inversion(delta, body.y.y)
	_steering_idle += delta
	var target := aim_basis()
	var catchup := _flight_frame.get_rotation_quaternion().angle_to(target.get_rotation_quaternion()) > deg_to_rad(3.0)
	var strength := smoothstep(INPUT_GRACE, INPUT_GRACE + LEVEL_FADE, _steering_idle)
	if catchup and _steering_idle < AIM_CATCHUP:
		strength = 0.0
	if _righting:
		strength = 1.0
	_hover_level_strength = strength
	if strength > 0.0:
		if not _hover_active or (_righting and not was_righting):
			_hover_heading = Dynamics.horizontal_heading(_flight_frame, _level_heading)
		var level := Basis(Vector3.UP, _hover_heading)
		var correction := 1.0 if _righting else 1.0 - exp(-LEVEL_RESPONSE * strength * delta)
		target = ((target * bank).slerp(level, correction) * bank.inverse()).orthonormalized()
	else:
		target = _limited_maneuver_target(target)
	_hover_active = strength > 0.0
	# Rotate both frames around world up, including the recovery heading.
	# This preserves the new course even with no mouse movement.
	var spin := Basis(Vector3.UP, yaw)
	_hover_heading = wrapf(_hover_heading + yaw, -PI, PI)
	_aim_frame = (spin * target).orthonormalized()
	_store_aim_angles()
	if _righting:
		# A diagonal quaternion interpolation out of a pitched half-loop
		# would swing the nose sideways and command a second bank. Unwind
		# pitch and axial tilt on the recovered course at a bounded rate.
		var level := Basis(Vector3.UP, _hover_heading)
		var pitch := asin(clampf(-body.z.y, -1.0, 1.0))
		var unbanked := level * Basis(Vector3.RIGHT, pitch)
		var tilt := atan2(body.x.dot(unbanked.y), body.x.dot(unbanked.x))
		var error := Vector2(pitch, tilt).length()
		var remaining := maxf(exp(-8.0 * delta), 1.0 - RIGHTING_RATE * delta / maxf(error, 0.00001))
		return (level * Basis(Vector3.RIGHT, pitch * remaining)
			* Basis(Vector3.BACK, tilt * remaining) * bank.inverse()).orthonormalized()
	var turn := _local_turn(_flight_frame * bank, target * bank)
	var fraction := _turn_fraction(turn, delta)
	if strength > 0.0 and turn.length() > 0.00001:
		fraction = maxf(fraction, PITCH_RATE * strength * delta / turn.length())
	var blend := minf(1.0 - exp(-STEERING_RESPONSE * delta), fraction)
	return (spin * _flight_frame.slerp(target, blend)).orthonormalized()


func _step_roll(delta: float, axis: float, brake: bool) -> void:
	var pressed := absf(axis) > 0.001
	if pressed and not _roll_held and not brake and not _righting and _roll_direction == 0.0:
		var forward_speed := minf(_motion_speed, velocity.dot(-_flight_frame.z))
		if forward_speed * 3.6 >= Dynamics.FREE_FLIGHT_KMH - 0.01 and _flight_frame.y.y > 0.0:
			_roll_direction = -signf(axis)
			_roll_time = 0.0
	_roll_held = pressed
	if _roll_direction == 0.0:
		return
	_roll_time += delta
	var t := minf(1.0, _roll_time / ROLL_SECONDS)
	roll.angle = wrapf(_roll_direction * TAU * smoothstep(0.0, 1.0, t), -PI, PI)
	roll.rate = _roll_direction * TAU * 6.0 * t * (1.0 - t) / ROLL_SECONDS
	if t >= 1.0:
		roll.reset()
		_roll_direction = 0.0


func _suspension(delta: float, strafe: float, yaw_rate: float, acceleration: Vector3) -> void:
	var speed := maxf(0.0, velocity.dot(-_flight_frame.z))
	var lean := clampf(atan2(yaw_rate * speed, GRAVITY), -CURVE_BANK, CURVE_BANK)
	lean *= smoothstep(0.0, 18.0, speed) * clampf(_flight_frame.y.y, 0.0, 1.0)
	_turn_bank = lerpf(_turn_bank, lean, 1.0 - exp(-5.0 * delta))
	# Exact underdamped spring. On release the body crosses neutral once
	# visibly, then settles, without adding drift to the actual trajectory.
	var target := Vector2(-deg_to_rad(7.0) * strafe, -minf(0.055, acceleration.length() * 0.0015))
	var offset := _sway - target
	var impulse := (_sway_rate + offset * 4.8) / 10.0
	var c := cos(10.0 * delta)
	var s := sin(10.0 * delta)
	var decay := exp(-4.8 * delta)
	_sway = target + (offset * c + impulse * s) * decay
	_sway_rate = (_sway_rate * c - (impulse * 4.8 + offset * 10.0) * s) * decay
	_visual_bank = _turn_bank + _sway.x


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
