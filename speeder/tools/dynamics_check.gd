extends SceneTree
## Native regression for actual-speed manoeuvres and upright hover recovery.
## macOS: GODOT --path . --position -2500,-2500 --script res://speeder/tools/dynamics_check.gd -- --scene=speeder --hud
## Windows: use the hidden-desktop runner required by AGENTS.md.

const Sim = preload("res://scripts/sim.gd")
const Vehicle = preload("res://speeder/actors/vehicle.gd")
const DT := 1.0 / 60.0
var main: Node
var vehicle: CharacterBody3D
var rig: Node
var checks := 0
var failures: PackedStringArray = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ", label)

func angle(a: Basis, b: Basis) -> float:
	return a.get_rotation_quaternion().angle_to(b.get_rotation_quaternion())

func place(pitch := 0.0, bank := 0.0, yaw := 0.7) -> void:
	rig.end_free_look()
	rig.first_person = false
	vehicle.state = Vehicle.State.Flight
	vehicle.pilot.hide_pilot()
	vehicle.driver.visible = true
	vehicle.dock.set_berthed(false)
	vehicle.global_position = Vector3(0, 1000, 0)
	vehicle.heading = yaw
	vehicle.aim_yaw = yaw
	vehicle.aim_pitch = pitch
	vehicle._visual_pitch = -pitch
	vehicle._visual_bank = 0.0
	vehicle.rotation = Vector3(0, yaw - PI / 2.0, 0)
	vehicle.velocity = Vector3.ZERO
	vehicle.roll.reset(bank)
	vehicle.reset_attitude()
	rig._update_view(0.0, true)

func tick(frames: int, command := Vector3.ZERO, brake := false, roll_axis := 0.0, dt := DT) -> void:
	for i in frames:
		await physics_frame
		vehicle.advance(dt, command, brake, roll_axis)
		rig._update_view(dt)

func cruising(kmh: float) -> void:
	place(0.0, 0.0, 0.0)
	vehicle.speed_limit_index = Vehicle.SPEED_LIMITS_KMH.find(int(kmh))
	vehicle.velocity = Vector3(0, 0, -kmh / 3.6)
	await tick(3, Vector3(0, 0, 1))
	check(absf(vehicle.maneuver_speed() * 3.6 - kmh) < .15, "real movement samples %.0f km/h" % kmh)

func mouse_button(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	await process_frame

func mouse_move(relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = relative
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	await process_frame

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("DYNAMICS CHECK requires native mouse capture")
		quit(2)
		return
	Engine.physics_ticks_per_second = 600
	Engine.time_scale = 10.0
	Engine.max_physics_steps_per_frame = 64
	Engine.max_fps = 600
	Sim.scene = "speeder"
	Sim.shot_mode = true
	Sim.frozen = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	vehicle = get_first_node_in_group("speeder_vehicle")
	rig = main.rig
	vehicle.set_physics_process(false)
	rig.set_process(false)
	vehicle.adjust_speed_limit(100.0)
	await _check_hover_recovery()
	await _check_still_controls()
	await _check_compensated_strafe()
	await _check_speed_response()
	await _check_braking()
	await _check_collision_speed()
	await _check_free_look()
	await _check_banked_controls()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("DYNAMICS CHECKS ", checks, " / FAILURES ", failures.size())
	for failure in failures:
		print("FAILED: ", failure)
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

func _check_hover_recovery() -> void:
	for pose in [Vector2(0, 20), Vector2(0, -110), Vector2(40, 70), Vector2(-60, -130), Vector2(180, 0), Vector2(90, 170), Vector2(-90, -170), Vector2(135, 100), Vector2(180, 180)]:
		place(deg_to_rad(pose.x), deg_to_rad(pose.y))
		var pivot: Vector3 = vehicle.focus_position()
		var forward: Vector3 = -vehicle._flight_frame.z
		forward.y = 0.0
		if forward.length() < .001:
			forward = -(Basis(Vector3.UP, .7)).z
		forward = forward.normalized()
		var previous: Basis = vehicle.cockpit_transform().basis
		var max_step := 0.0
		var min_body_up := 1.0
		var min_camera_up := 1.0
		for i in 600:
			await tick(1)
			max_step = maxf(max_step, angle(previous, vehicle.cockpit_transform().basis))
			min_body_up = minf(min_body_up, vehicle.cockpit_transform().basis.y.dot(Vector3.UP))
			min_camera_up = minf(min_camera_up, rig.camera.global_basis.y.dot(Vector3.UP))
			previous = vehicle.cockpit_transform().basis
		var label := "hover from pitch %.0f / bank %.0f" % [pose.x, pose.y]
		check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, label + ": full body settles upright")
		var composite_aim: Basis = vehicle.aim_basis() * Basis(Vector3.BACK, vehicle.roll.angle)
		check(composite_aim.y.dot(Vector3.UP) > .999, label + ": combined steering and roll frame settles upright")
		check(rig.camera.global_basis.y.dot(Vector3.UP) > .999, label + ": camera returns to level including small banks")
		var course_dot: float = (-vehicle._flight_frame.z).dot(forward)
		check(course_dot > .995, label + ": horizontal course is preserved through recovery (dot %.5f)" % course_dot)
		check(max_step < .12, label + ": recovery has no angular snap")
		check(vehicle.focus_position().distance_to(pivot) < .01 and vehicle.velocity.length() < .001, label + ": recovery does not translate the pivot")
		if pose == Vector2(180, 180):
			check(min_body_up > .999, "half loop plus half roll is already upright and never tips during hover")
			check(min_camera_up > .999, "already-upright composite pose never tips the camera during hover")
	for fps in [30, 60, 144]:
		place(deg_to_rad(75), deg_to_rad(170))
		await tick(fps * 10, Vector3.ZERO, false, 0.0, 1.0 / float(fps))
		check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "upright hover recovery at %d Hz" % fps)
		check(rig.camera.global_basis.y.dot(Vector3.UP) > .999, "camera hover recovery at %d Hz" % fps)

func _check_still_controls() -> void:
	place(0.0, 0.0, 0.0)
	vehicle.adjust_speed_limit(100.0)
	await tick(1)
	check(vehicle.maneuver_speed() < .001 and vehicle.maneuver_authority() < .001, "350 km/h selected limit gives no stationary manoeuvre authority")
	var before: Basis = vehicle.aim_basis()
	vehicle.steer_mouse(Vector2(100, 0))
	check(angle(before, vehicle.aim_basis()) > .03, "hover yaw remains available for parking")
	var target: Basis = vehicle.aim_basis()
	await tick(300)
	check(angle(target, vehicle._flight_frame) < .01, "hover body follows slow parking yaw")
	for i in 240:
		vehicle.steer_mouse(Vector2(0, -50))
		await tick(1, Vector3.ZERO, false, 1.0)
	check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "held pitch and roll cannot invert a stationary craft")
	check(absf(vehicle.roll.angle) < .005, "stationary A/D does not accumulate a hidden roll")
	check(absf(vehicle.aim_basis().z.y) < .005, "stationary mouse pitch does not accumulate a hidden climb")
	await cruising(10.0)
	for i in 180:
		vehicle.steer_mouse(Vector2(0, -30))
		await tick(1, Vector3(0, 0, 1), false, -1.0)
	check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .995, "slow approach speed retains upright stabilisation under held inputs")

func _check_speed_response() -> void:
	var yaw_gains: Array[float] = []
	var pitch_gains: Array[float] = []
	var roll_rates: Array[float] = []
	var body_turns: Array[float] = []
	var authority: Array[float] = []
	for kmh in [75.0, 125.0, 250.0]:
		await cruising(kmh)
		authority.append(vehicle.maneuver_authority())
		var before: Basis = vehicle.aim_basis()
		vehicle.steer_mouse(Vector2(80, 0))
		yaw_gains.append(angle(before, vehicle.aim_basis()))
		await cruising(kmh)
		before = vehicle.aim_basis()
		vehicle.steer_mouse(Vector2(0, -80))
		pitch_gains.append(angle(before, vehicle.aim_basis()))
		await cruising(kmh)
		await tick(120, Vector3(0, 0, 1), false, 1.0)
		roll_rates.append(absf(vehicle.roll.rate))
		await cruising(kmh)
		before = vehicle._flight_frame
		vehicle.aim_yaw = PI / 2.0
		await tick(1, Vector3(0, 0, 1))
		body_turns.append(angle(before, vehicle._flight_frame))
	for values in [pitch_gains, roll_rates]:
		check(values[0] > 0.0 and values[1] > values[0] * 1.05 and values[2] > values[1] * 1.05, "actual speed progressively increases angular response " + str(values))
	check(yaw_gains[0] > yaw_gains[1] * 1.05 and yaw_gains[1] > yaw_gains[2] * 1.05, "actual speed progressively stiffens horizontal mouse input " + str(yaw_gains))
	check(body_turns[2] < body_turns[1] * .8 and body_turns[2] > 0.0, "fast horizontal body turns are rate limited " + str(body_turns))
	check((authority[2] - authority[1]) / 125.0 > (authority[1] - authority[0]) / 50.0, "manoeuvre authority grows progressively instead of linearly")
	check(roll_rates[2] > deg_to_rad(90.0) and roll_rates[2] < deg_to_rad(96.0), "250 km/h retains the approved full roll speed")
	await cruising(250.0)
	var swept := 0.0
	for i in 600:
		var old: float = vehicle.roll.angle
		await tick(1, Vector3(0, 0, 1), false, 1.0)
		swept += wrapf(vehicle.roll.angle - old, -PI, PI)
	check(absf(swept) > TAU * 2.0, "high-speed flight still permits repeated complete rolls")
	print("DYNAMICS RESPONSE yaw=", yaw_gains, " pitch=", pitch_gains, " roll=", roll_rates, " body=", body_turns)

func _check_compensated_strafe() -> void:
	vehicle.adjust_speed_limit(100.0)
	for pose in [Vector2(0, PI / 2.0), Vector2(0, PI), Vector2(PI, PI)]:
		place(pose.x, pose.y)
		await tick(600)
		var body: Basis = vehicle.cockpit_transform().basis
		var public_forward := -(Basis(Vector3.UP, vehicle.heading)).z
		check(public_forward.dot(-body.z) > .999, "public parking heading matches the recovered nose at pitch %.0f / roll %.0f" % [rad_to_deg(pose.x), rad_to_deg(pose.y)])
		await tick(120, Vector3(1, 0, 0))
		var motion: Vector3 = vehicle.get_real_velocity()
		check(motion.dot(body.x) > 4.0 and absf(motion.y) < .02 and absf(motion.dot(body.z)) < .02, "recovered strafe follows the visible horizontal right axis at pitch %.0f / roll %.0f (right %.3f, up %.3f, forward %.3f)" % [rad_to_deg(pose.x), rad_to_deg(pose.y), motion.dot(body.x), motion.y, motion.dot(body.z)])
		check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .995, "strafe retains upright hover after compensated roll")
		var before_berth: Basis = vehicle.cockpit_transform().basis
		vehicle._prepare_berth_attitude()
		vehicle.state = Vehicle.State.Docking
		vehicle._update_visual(0.0)
		rig._update_view(DT)
		check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "entering a berth keeps the recovered composite pose upright")
		check(angle(before_berth, vehicle.cockpit_transform().basis) < .001, "entering a berth transfers the actual visible attitude without a roll snap")
		check(rig.camera.global_basis.y.dot(Vector3.UP) > .999, "entering a berth does not restore an obsolete camera bank")

func _check_braking() -> void:
	await cruising(250.0)
	vehicle.roll.reset(deg_to_rad(170))
	vehicle.aim_pitch = deg_to_rad(70)
	vehicle._flight_frame = vehicle.aim_basis()
	vehicle._update_visual(0.0)
	rig._update_view(0.0, true)
	await tick(600, Vector3.ZERO, true, 1.0)
	check(vehicle.maneuver_speed() < .01 and vehicle.velocity.length() < .01, "Space brakes top-speed flight to a stationary hover")
	check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "braking from a steep rolled attitude ends upright")
	check(rig.camera.global_basis.y.dot(Vector3.UP) > .999, "camera finishes upright after braking")

func _check_collision_speed() -> void:
	await cruising(250.0)
	vehicle.global_position = Vector3(0, 1000, 0)
	vehicle.roll.reset(deg_to_rad(160))
	vehicle._update_visual(0.0)
	var wall := StaticBody3D.new()
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(40, 40, .1)
	shape_node.shape = shape
	wall.add_child(shape_node)
	main.add_child(wall)
	wall.global_position = Vector3(0, 1000, -10)
	await physics_frame
	await physics_frame
	await tick(600, Vector3(0, 0, 1), false, 1.0)
	check(vehicle.global_position.z > -7.0 and vehicle.get_slide_collision_count() > 0, "collision wall actually blocks full forward thrust")
	check(vehicle.maneuver_speed() < .1 and vehicle.maneuver_authority() < .01, "blocked movement cannot preserve high-speed manoeuvre authority")
	var body_up: float = vehicle.cockpit_transform().basis.y.dot(Vector3.UP)
	check(body_up > .999, "full thrust into a wall still recovers upright despite held roll (up %.5f)" % body_up)
	wall.queue_free()
	await process_frame

func _check_free_look() -> void:
	Sim.shot_mode = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for cockpit in [false, true]:
		place(0.0, deg_to_rad(100), 0.0)
		rig.first_person = cockpit
		rig._update_view(0.0, true)
		await mouse_button(true)
		await mouse_move(Vector2(350, -120))
		var aim: Basis = vehicle.aim_basis()
		check(rig.free_look, "held RMB remains available during hover recovery")
		check(angle(aim, Basis.IDENTITY) < .001, "free-look mouse movement adds no steering input while stabilising")
		await tick(600)
		var body_up: float = vehicle.cockpit_transform().basis.y.dot(Vector3.UP)
		check(rig.free_look and body_up > .999, "hover recovery continues while freely looking around (held %s, up %.5f, cockpit %s)" % [rig.free_look, body_up, cockpit])
		await mouse_button(false)
		await tick(180)
		check(not rig.free_look and rig.camera.global_basis.y.dot(Vector3.UP) > .999, "releasing free look returns to the recovered level view")
	Sim.shot_mode = true

func _check_banked_controls() -> void:
	Sim.shot_mode = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for cockpit in [false, true]:
		for bank in [-PI / 4.0, PI / 4.0]:
			for horizontal in [false, true]:
				await cruising(125.0)
				vehicle.roll.reset(bank)
				vehicle._update_visual(0.0)
				rig.first_person = cockpit
				rig._update_view(0.0, true)
				var view: Basis = rig.camera.global_basis
				await mouse_move(Vector2(30, 0) if horizontal else Vector2(0, -30))
				var forward: Vector3 = -vehicle.aim_basis().z
				var along := forward.dot(view.x if horizontal else view.y)
				var across := absf(forward.dot(view.y if horizontal else view.x))
				check(along > .02 and across < .001, "125 km/h mouse stays screen-relative at %.0f bank, cockpit %s, horizontal %s" % [rad_to_deg(bank), cockpit, horizontal])
		place(PI, PI, 0.7)
		rig.first_person = cockpit
		rig._update_view(0.0, true)
		var view: Basis = rig.camera.global_basis
		await mouse_move(Vector2(100, 0))
		check((-vehicle.aim_basis().z).dot(view.x) > .02, "hover yaw works after a half loop plus half roll, cockpit %s" % cockpit)
		await tick(240)
		check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "hover yaw preserves upright composite pose, cockpit %s" % cockpit)
	Sim.shot_mode = true
