extends "res://speeder/actors/vehicle.gd"
## Shared hover flight. Steering changes course, suspension only moves the body.
signal dive_frame_reversed

# A flat turn banks below the chase camera's roll-follow threshold.
const CURVE_BANK := 35.0 * PI / 180.0
const MAX_DIVE_GAIN := (Dynamics.DIVE_SPEED_KMH - Dynamics.MAX_SPEED_KMH) / 3.6
const DIVE_DRAG := 1.1
const DIVE_DECAY := 2.0 # m/s of remembered descent lost per second
const MAX_DESCENT_MEMORY := 125.0 / 3.6
const GRAVITY := 9.81
const LATERAL_ACCEL := 40.0
const THRUST_ACCEL := 32.0
const BRAKE_ACCEL := 50.0
const VERTICAL_ACCEL := 20.0
const PITCH_RATE := 85.0 * PI / 180.0
const ROLL_RATE := 150.0 * PI / 180.0
const MAX_ROLL_RATE := 205.0 * PI / 180.0
const ROLL_SECONDS := 1.55
const RIGHTING_RATE := 200.0 * PI / 180.0
const LEVEL_WINDOW := 5.0 * PI / 180.0
const BANK_WINDOW := 35.0 * PI / 180.0
const HOVER_SPEED := 0.3
const INPUT_GRACE := 0.40
const LEVEL_FADE := 0.25
const AIM_CATCHUP := 1.2
const LEVEL_RESPONSE := 2.8
const STEERING_RESPONSE := 5.0
const PULL_UP_RESPONSE := 15.0
const AIM_LEAD_SECONDS := 0.6

var _upright := true
var _recent_descent := 0.0
var _dive_gain := 0.0
var _gliding := false
var _bank_idle := 0.0
var _pitch_idle := 10.0
var _key_rate := 0.0
var _turn_bank := 0.0
var _sway := Vector2.ZERO # lateral bank (rad), vertical displacement (m)
var _sway_rate := Vector2.ZERO
var _roll_held := false
var _roll_direction := 0.0
var _roll_start := 0.0
var _roll_offset := 0.0
var _roll_time := 0.0


func setup(world, opts: Dictionary) -> void:
	_upright = not opts.has("classic-flight")
	super.setup(world, opts)


func upright_flight() -> bool:
	return _upright and not inspection


func hover_leveling() -> float:
	return _hover_level_strength if upright_flight() else super.hover_leveling()


func _pitch_target(request: float, climb_limit: float) -> float:
	# At flying speed allow the target to lead the nose across a pole.
	# The actual pose is folded back into the new heading only on crossing.
	var lead := PITCH_RATE * AIM_LEAD_SECONDS
	var down := PI / 2.0 + lead if Dynamics.roll_speed_reached(_motion_speed) else PI / 2.0
	var up := PI / 2.0 + lead if is_equal_approx(climb_limit, PI / 2.0) else climb_limit
	return clampf(request, -down, up)


func steer_mouse(relative: Vector2, sensitivity := 0.0022, view_bank := 0.0) -> void:
	if not upright_flight():
		super.steer_mouse(relative, sensitivity, view_bank)
		return
	# Keep the horizontal and vertical mouse axes independent of the passive
	# turn bank. Only a deliberate roll changes the pilot's steering axes.
	var motion := Vector2(relative.x * Dynamics.yaw_gain(_motion_speed) * 1.25,
		relative.y * lerpf(0.65, 1.0, maneuver_authority())) * sensitivity
	if motion.is_zero_approx():
		return
	# Reverse from the nose, without first unwinding up to 51 degrees of
	# queued pitch. With bank a vertical swipe can also steer the heading.
	var vertical := Vector2(0.0, motion.y).rotated(-roll.angle)
	motion = motion.rotated(-roll.angle)
	var yaw_error := wrapf(aim_yaw - heading, -PI, PI)
	var pitch_error := aim_pitch + _visual_pitch
	if pitch_error * motion.y > 0.0 and not is_zero_approx(motion.y):
		pitch_error = 0.0
	if yaw_error * motion.x > 0.0 and not is_zero_approx(vertical.x):
		yaw_error = 0.0
	var yaw_lead := Dynamics.yaw_rate(_motion_speed) * AIM_LEAD_SECONDS
	var pitch_lead := PITCH_RATE * AIM_LEAD_SECONDS
	aim_yaw = wrapf(heading + clampf(yaw_error - motion.x, -yaw_lead, yaw_lead), -PI, PI)
	var pitch := -_visual_pitch + clampf(pitch_error - motion.y, -pitch_lead, pitch_lead)
	aim_pitch = _pitch_target(pitch, Dynamics.climb_limit(_motion_speed, _recent_descent))
	if is_flying():
		if not is_zero_approx(relative.y):
			_pitch_idle = 0.0
		_note_manual_steering()


func reset_attitude() -> void:
	_reset_motion()
	super.reset_attitude()


func _reset_motion() -> void:
	_recent_descent = 0.0
	_dive_gain = 0.0
	_gliding = false
	_bank_idle = 0.0
	_pitch_idle = 10.0
	_key_rate = 0.0
	_turn_bank = 0.0
	_sway = Vector2.ZERO
	_sway_rate = Vector2.ZERO
	_roll_direction = 0.0
	_roll_start = 0.0
	_roll_offset = 0.0
	_roll_time = 0.0
	_roll_held = false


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
	var previous := _flight_frame
	var pitch := atan2(-previous.z.y, Vector2(previous.z.x, previous.z.z).length())
	# Preserve the combined attitude when importing a tilted pose.
	if previous.y.y < -0.00001 or absf(previous.x.y) > 0.00001:
		heading = Dynamics.horizontal_heading(previous, heading)
		var target := aim_basis()
		aim_yaw = Dynamics.horizontal_heading(target, heading)
		aim_pitch = asin(clampf(-target.z.y, -1.0, 1.0))
		var level := Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, pitch)
		roll.reset(roll.angle + atan2(previous.x.dot(level.y), previous.x.dot(level.x)))
		previous = level
	# A qualifying dive gives enough time to pull from straight down through
	# straight up. The climb limit also checks the speed actually retained.
	var descent := clampf(-velocity.y, 0.0, _motion_speed)
	if descent * 3.6 >= Dynamics.FULL_PULL_OUT_KMH:
		descent = MAX_DESCENT_MEMORY
	_recent_descent = maxf(descent, _recent_descent - DIVE_DECAY * delta)
	if brake or not Dynamics.roll_speed_reached(_motion_speed):
		_recent_descent = 0.0
	var climb_limit := Dynamics.climb_limit(_motion_speed, _recent_descent)
	# Re-evaluate held A/D every tick. Use the same measured speed as the HUD.
	# At speed neither the parking thrusters nor their sway receive this input.
	var manual_roll := 0.0
	if Dynamics.roll_speed_reached(_motion_speed):
		manual_roll = command.x
		command.x = 0.0
	var turning := not is_zero_approx(yaw_input) or absf(_key_rate) > deg_to_rad(3.0)
	var rolling := _roll_direction != 0.0 or (not brake and not is_zero_approx(manual_roll))
	_update_level_assist(delta, pitch, turning or rolling, not brake and not is_zero_approx(command.y))
	_step_roll(delta, roll_input, manual_roll, brake)
	var next := _steer(delta, pitch, _key_yaw(delta, yaw_input), climb_limit)
	# A float32 Vector2 rounded to either vertical is still on this course.
	var through_vertical := absf(next.y) > PI / 2.0 + 0.000001
	var half_turn := signf(next.y) * PI
	if through_vertical:
		next.x = wrapf(next.x + PI, -PI, PI)
		next.y = half_turn - next.y
	var proposed := Basis(Vector3.UP, next.x) * Basis(Vector3.RIGHT, next.y)
	var pivot_world := to_global(BODY_PIVOT)
	if proposed.z.distance_squared_to(previous.z) < 0.000000000001 or _flight_pose_clear(proposed, pivot_world):
		if through_vertical:
			# Yaw and roll change coordinates together at the pole. Keep the
			# visible pose, steering target and velocity rotation continuous.
			aim_yaw = wrapf(aim_yaw + PI, -PI, PI)
			aim_pitch = half_turn - aim_pitch
			roll.angle = wrapf(roll.angle + PI, -PI, PI)
			if _roll_direction != 0.0:
				_roll_offset = PI - _roll_offset
			previous *= Basis(Vector3.BACK, PI)
			dive_frame_reversed.emit()
		_flight_frame = proposed
		heading = next.x
		pitch = next.y
	else:
		# Discard blocked commands instead of springing back into an unreachable aim.
		_flight_frame = previous
		aim_yaw = heading
		aim_pitch = pitch
		_key_rate = 0.0
	_level_heading = heading
	rotation = Vector3(0.0, heading - PI / 2.0, 0.0)
	global_position = pivot_world - global_basis * BODY_PIVOT
	_visual_pitch = -pitch
	_update_visual(0.0)
	var before := velocity
	# Enter a glide only on an actual descent faster than the lift thrusters.
	# Keep it through the pull-out until thrust, braking or a hover takes over.
	_gliding = not brake and command.is_zero_approx() and _motion_speed > HOVER_SPEED \
		and (_gliding or velocity.y < -CLIMB_SPEED)
	if _gliding or (command.z > 0.0 and not brake):
		# Carry the existing trajectory around the arc, even if the pilot
		# releases W to pull out of a dive.
		var grip := 1.0 if _gliding else 0.85 * smoothstep(0.0, 45.0, velocity.dot(-previous.z))
		var arc := _flight_frame * previous.transposed()
		velocity = Basis.IDENTITY.slerp(arc, grip) * velocity
	if _gliding:
		# Independent horizontal and vertical braking would steepen the dive.
		velocity = velocity.move_toward(Vector3.ZERO, VERTICAL_ACCEL * delta)
	else:
		_apply_thrust(delta, command, brake, climb_limit)
	move_and_slide()
	_motion_speed = minf(velocity.length(), get_real_velocity().length())
	if global_position.y < minimum_height():
		global_position.y = minimum_height()
		velocity.y = maxf(0.0, velocity.y)
	# Projecting the cross product fades the bank near vertical flight.
	var corner_rate := previous.z.cross(_flight_frame.z).y / delta
	_suspension(delta, 0.0 if brake else command.x, corner_rate, (velocity - before) / delta)


func _key_yaw(delta: float, axis: float) -> float:
	# Taper the rate gently at cruise. Integrate the smoothed input exactly
	# so a held turn passes each complete revolution without a seam.
	var rate := lerpf(deg_to_rad(90.0), deg_to_rad(40.0), smoothstep(0.0, MAX_SPEED, _motion_speed))
	var target := -clampf(axis, -1.0, 1.0) * rate
	var response := 14.0 if is_zero_approx(axis) else 10.0
	var decay := exp(-response * delta)
	var angle := target * delta + (_key_rate - target) * (1.0 - decay) / response
	_key_rate = target + (_key_rate - target) * decay
	return angle


func _update_level_assist(delta: float, pitch: float, manoeuvring: bool, lifting: bool) -> void:
	# A quiet mouse can mean a steady dive. Wait for the nose, aim and actual
	# path to return near the horizon, or for the craft to stop and hover.
	_steering_idle += delta
	_pitch_idle += delta
	var inclined := maxf(absf(pitch), absf(aim_pitch)) > LEVEL_WINDOW
	var vertical_path := absf(velocity.y) > velocity.length() * sin(LEVEL_WINDOW)
	var off_level := _motion_speed > HOVER_SPEED and (inclined or vertical_path)
	var aim_error := maxf(absf(aim_pitch - pitch), absf(angle_difference(heading, aim_yaw)))
	var catching_aim := _steering_idle < AIM_CATCHUP and aim_error > deg_to_rad(3.0)
	if manoeuvring or lifting or off_level or catching_aim:
		_level_idle = 0.0
	else:
		_level_idle += delta
	# Tiny corrections and a shallow climb or descent can still be straight
	# flight. Settle the bank independently, leaving the chosen pitch intact.
	# A slow outside loop can run out of climb authority while inverted.
	# Give a steep climb extra time for the next pull before levelling the
	# wings. Protect a sustained dive and the ambiguous heading at a pole.
	var steady_climb := pitch >= BANK_WINDOW and pitch < deg_to_rad(85.0) and _pitch_idle > 0.8
	var straight := not manoeuvring and aim_error < deg_to_rad(1.0) \
		and (absf(pitch) < BANK_WINDOW or steady_climb)
	_bank_idle = _bank_idle + delta if straight else 0.0
	_hover_level_strength = smoothstep(INPUT_GRACE, INPUT_GRACE + LEVEL_FADE, _level_idle)
	# Parking thrusters and yaw can stay active indefinitely at a hover.
	# Only intentional pitch input may hold the nose up or down there.
	var hover := 1.0 - smoothstep(CLIMB_SPEED, CLIMB_SPEED * 2.0, _motion_speed)
	_hover_level_strength = maxf(_hover_level_strength, hover * smoothstep(0.20, 0.50, _pitch_idle))


func _steer(delta: float, pitch: float, key_yaw: float, climb_limit: float) -> Vector2:
	# Heading is independent of the horizontal projection of the nose.
	# Even when pointing straight down, Q/E steers the eventual pull-out.
	var yaw_rate := Dynamics.yaw_rate(_motion_speed)
	var lead := yaw_rate * AIM_LEAD_SECONDS
	var yaw_error := clampf(wrapf(aim_yaw - heading, -PI, PI), -lead, lead)
	aim_yaw = wrapf(heading + key_yaw + yaw_error, -PI, PI)
	aim_pitch = _pitch_target(aim_pitch, climb_limit)
	aim_pitch *= exp(-LEVEL_RESPONSE * _hover_level_strength * delta)
	# The body eases into the target even when it lies beyond vertical.
	var response := 1.0 - exp(-STEERING_RESPONSE * delta)
	var mouse_yaw := clampf(yaw_error * response, -yaw_rate * delta, yaw_rate * delta)
	# Use the actual descent speed for a quicker pull-out. Keep the angular
	# rate cap so the turn stays continuous and carries the current momentum.
	var pitch_rate := STEERING_RESPONSE
	if aim_pitch > pitch:
		var dive := smoothstep(0.0, Dynamics.FULL_PULL_OUT_KMH, -velocity.y * 3.6)
		pitch_rate = lerpf(STEERING_RESPONSE, PULL_UP_RESPONSE, dive)
	var tilt := clampf((aim_pitch - pitch) * (1.0 - exp(-pitch_rate * delta)), -PITCH_RATE * delta, PITCH_RATE * delta)
	return Vector2(wrapf(heading + key_yaw + mouse_yaw, -PI, PI), pitch + tilt)


func _step_roll(delta: float, arrow: float, manual: float, brake: bool) -> void:
	var was_held := _roll_held
	_roll_held = absf(arrow) > 0.001
	if _motion_speed <= CLIMB_SPEED:
		_roll_direction = 0.0
	# A/D can take over a single roll without snapping the body back to level.
	if not brake and absf(manual) > 0.001:
		_roll_direction = 0.0
		var rate := lerpf(ROLL_RATE, MAX_ROLL_RATE, Dynamics.high_speed_fraction(_motion_speed))
		roll.track_rate(delta, -clampf(manual, -1.0, 1.0) * rate, 10.0)
		return
	if _roll_held and not was_held and not brake and _roll_direction == 0.0:
		var forward_speed := minf(_motion_speed, velocity.dot(-_flight_frame.z))
		if forward_speed * 3.6 >= Dynamics.FREE_FLIGHT_KMH - 0.01 and _flight_frame.y.y > 0.0:
			_roll_direction = -signf(arrow)
			_roll_start = roll.angle
			_roll_offset = 0.0
			_roll_time = 0.0
	if _roll_direction == 0.0:
		# Allow a handoff from A/D to a pull, then gently right the body
		# on a steady course. A slow hover still gets full assistance.
		var straight_assist := 0.5 * smoothstep(INPUT_GRACE, INPUT_GRACE + 0.6, _bank_idle)
		var assist := maxf(straight_assist, hover_stability())
		if not Dynamics.roll_speed_reached(_motion_speed):
			assist = maxf(assist, _hover_level_strength)
		var target := clampf(-roll.angle * 8.0, -RIGHTING_RATE, RIGHTING_RATE) * assist
		roll.track_rate(delta, target, 32.0)
		if absf(roll.angle) < 0.0001 and absf(roll.rate) < 0.001:
			roll.reset()
		return
	_hover_level_strength = 0.0
	_roll_time += delta
	var span := _roll_direction * TAU - _roll_start
	var duration := ROLL_SECONDS * absf(span) / TAU
	var t := minf(1.0, _roll_time / duration)
	roll.angle = wrapf(_roll_start + _roll_offset + span * smoothstep(0.0, 1.0, t), -PI, PI)
	roll.rate = span * 6.0 * t * (1.0 - t) / duration
	if t >= 1.0:
		roll.reset(_roll_offset)
		_roll_direction = 0.0


func _suspension(delta: float, strafe: float, yaw_rate: float, acceleration: Vector3) -> void:
	var speed := maxf(0.0, velocity.dot(-_flight_frame.z))
	var lean := CURVE_BANK * tanh(yaw_rate * speed / (3.0 * GRAVITY))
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


func _limit_climb(motion: Vector3, course: Basis, limit: float) -> Vector3:
	# Rotate excess lift toward the horizon, preserving speed. This also
	# works at 90 degrees where a slope based on tan(pitch) is singular.
	var speed := motion.length()
	if motion.y <= speed * sin(limit):
		return motion
	var flat := Vector3(motion.x, 0.0, motion.z)
	var direction := flat.normalized() if flat.length_squared() > 0.000001 else -course.z
	return (direction * cos(limit) + Vector3.UP * sin(limit)) * speed


func _powered_speed_limit(delta: float, forward: Vector3, powered: bool) -> float:
	var cruise := speed_limit()
	if not powered or cruise * 3.6 < Dynamics.FREE_FLIGHT_KMH or not Dynamics.roll_speed_reached(_motion_speed):
		_dive_gain = 0.0
		return cruise
	# Gravity along the path accelerates a powered dive. A vertical thruster,
	# a speed-wheel change or pushing against a wall cannot build a reserve.
	var slope := minf(-forward.y, -velocity.y / _motion_speed)
	var acceleration := GRAVITY * slope
	var retained := clampf(velocity.length() - cruise, 0.0, _dive_gain)
	var cap := minf(MAX_DIVE_GAIN, cruise * 0.2)
	_dive_gain = clampf(retained + (acceleration - DIVE_DRAG * retained) * delta, 0.0, cap)
	if acceleration > 0.0:
		velocity += forward * minf(acceleration * delta, maxf(0.0, cruise + _dive_gain - velocity.length()))
	return cruise + _dive_gain


func _apply_thrust(delta: float, command: Vector3, brake: bool, climb_limit: float) -> void:
	var forward := -_flight_frame.z
	var level := Basis(Vector3.UP, heading)
	var limit := _powered_speed_limit(delta, forward, command.z > 0.0 and not brake)
	# Backing out is a horizontal parking manoeuvre, even during a dive.
	var want := forward * command.z * limit if command.z >= 0.0 else -level.z * command.z * REVERSE_SPEED
	# Lateral parking thrusters stay horizontal even while the body leans.
	want += level.x * command.x * STRAFE_SPEED + Vector3.UP * command.y * CLIMB_SPEED
	# Lift remains available from rest. It cannot turn a powered climb
	# into a vertical launch by stacking Space with forward thrust.
	if command.z > 0.0:
		want = _limit_climb(want, level, climb_limit)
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
		# Also bound the actual path during acceleration and changes of course.
		if command.z > 0.0:
			velocity = _limit_climb(velocity, level, climb_limit)


func status_text() -> String:
	if upright_flight() and is_flying() and _notice_time <= 0.0:
		if _motion_speed <= HOVER_SPEED:
			return "SCHWEBEN · SELBSTAUFRICHTEND"
		return "FLUG · MANÖVER" if _hover_level_strength == 0.0 and _bank_idle <= INPUT_GRACE else "FLUG · SELBSTAUFRICHTEND"
	return super.status_text()
