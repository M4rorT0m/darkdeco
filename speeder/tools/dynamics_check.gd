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

# Exercise the real camera handler deterministically while shot mode suppresses
# unrelated desktop input between physics ticks. Native event routing/focus guards
# are covered separately in lookaround_check.gd and speed_check.gd.
func mouse_button(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = pressed
	var was_shot: bool = Sim.shot_mode
	Sim.shot_mode = false
	rig._unhandled_input(event)
	Sim.shot_mode = was_shot

func mouse_move(relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = relative
	var was_shot: bool = Sim.shot_mode
	Sim.shot_mode = false
	rig._unhandled_input(event)
	Sim.shot_mode = was_shot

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
	await _check_hover_obstacles_and_reset()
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
	check(vehicle.maneuver_speed() < .001 and vehicle.maneuver_authority() < .001, "350 km/h selected limit gives no extra stationary manoeuvre authority")
	var before: Basis = vehicle.aim_basis()
	vehicle.steer_mouse(Vector2(100, 0))
	check(angle(before, vehicle.aim_basis()) > .03, "hover yaw remains available for parking")
	var target: Basis = vehicle.aim_basis()
	await tick(300)
	check(angle(target, vehicle._flight_frame) < .01, "hover body follows slow parking yaw")
	# A single large pull must reach its intended vertical pose before assistance
	# returns, rather than only moving the camera while the body stays horizontal.
	for brake in [false, true]:
		for direction in [-1.0, 1.0]:
			place(0.0, 0.0, 0.0)
			var pivot: Vector3 = vehicle.focus_position()
			vehicle.steer_mouse(Vector2(0, -direction * PI / (2.0 * .0022 * .35)))
			check((-vehicle.aim_basis().z).dot(Vector3.UP * direction) > .999, "stationary pitch accepts a vertical target, brake %s direction %.0f" % [brake, direction])
			var max_vertical := 0.0
			var max_step := 0.0
			var previous: Basis = vehicle.cockpit_transform().basis
			for i in 240:
				await tick(1, Vector3.ZERO, brake)
				max_vertical = maxf(max_vertical, (-vehicle._flight_frame.z).dot(Vector3.UP * direction))
				max_step = maxf(max_step, angle(previous, vehicle.cockpit_transform().basis))
				previous = vehicle.cockpit_transform().basis
			check(max_vertical > .995, "body reaches vertical before passive recovery, brake %s direction %.0f (dot %.5f)" % [brake, direction, max_vertical])
			check(max_step < .08, "manual hover pitch remains smooth")
			check(vehicle.velocity.length() < .001 and vehicle.focus_position().distance_to(pivot) < .01, "pitch while hovering never adds translation")
			await tick(600, Vector3.ZERO, brake)
			check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "idle hover restores upright body after deliberate pitch")
			check(rig.camera.global_basis.y.dot(Vector3.UP) > .999, "idle hover restores camera horizon after deliberate pitch")
	# A/D can complete full rolls while hovering, including while Space holds the
	# translation brake. Releasing the control restores the same passive assistance.
	for direction in [-1.0, 1.0]:
		place(0.0, 0.0, 0.0)
		var pivot: Vector3 = vehicle.focus_position()
		var swept := 0.0
		var min_top_dot := 1.0
		for i in 1000:
			var old: float = vehicle.roll.angle
			await tick(1, Vector3.ZERO, true, direction)
			swept += wrapf(vehicle.roll.angle - old, -PI, PI)
			min_top_dot = minf(min_top_dot, rig.camera.global_basis.y.dot(vehicle.cockpit_transform().basis.y))
		check(absf(swept) > TAU, "held A/D completes a stationary full roll with Space held")
		check(vehicle.hover_leveling() < .001, "deliberate roll temporarily overrides passive assistance")
		check(min_top_dot > .45, "camera stays on the upper side during manual hover roll")
		check(vehicle.velocity.length() < .001 and vehicle.focus_position().distance_to(pivot) < .01, "stationary roll does not silently strafe or climb")
		await tick(600, Vector3.ZERO, true)
		check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999 and rig.camera.global_basis.y.dot(Vector3.UP) > .999, "released hover roll settles body and camera upright")
	await cruising(10.0)
	for i in 120:
		vehicle.steer_mouse(Vector2(0, -10))
		await tick(1, Vector3(0, 0, 1))
	check((-vehicle._flight_frame.z).y > .5, "slow approach flight can deliberately lift the nose")
	check(vehicle.hover_leveling() < .001, "continuous slow-speed mouse control wins over assistance")
	await tick(600)
	check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "slow approach returns to upright hover after controls are released")

func _check_hover_obstacles_and_reset() -> void:
	place(0.0, 0.0, 0.0)
	var ceiling := StaticBody3D.new()
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(20, .2, 20)
	shape_node.shape = shape
	ceiling.add_child(shape_node)
	main.add_child(ceiling)
	ceiling.global_position = Vector3(0, 1003, 0)
	await physics_frame
	await physics_frame
	vehicle.steer_mouse(Vector2(0, -PI / (2.0 * .0022 * .35)))
	var max_vertical := 0.0
	for i in 240:
		await tick(1)
		max_vertical = maxf(max_vertical, -vehicle._flight_frame.z.y)
	check(max_vertical > .05 and max_vertical < .8, "hover steering respects the overhead hull clearance")
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = vehicle.hull_shape.shape
	query.transform = vehicle.hull_shape.global_transform
	query.collision_mask = vehicle.collision_mask
	query.exclude = [vehicle.get_rid()]
	query.margin = 0.0
	check(root.world_3d.direct_space_state.intersect_shape(query, 1).is_empty(), "manual hover pitch does not penetrate the ceiling")
	await tick(600)
	check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999 and vehicle.hover_leveling() > .99, "blocked manual target times out into passive recovery")
	ceiling.queue_free()
	await process_frame
	place(0.0, 0.0, 0.0)
	vehicle.steer_mouse(Vector2(0, -300))
	check(vehicle.hover_leveling() < .001, "manual input starts the hover grace period")
	vehicle.reset_at_dock()
	check(vehicle.hover_leveling() > .99, "reset immediately clears manual grace before any render frame")
	vehicle._update_visual(0.0)
	check(vehicle.hover_leveling() > .99, "reset clears pending manual hover grace")
	vehicle.begin_undock()
	await tick(180)
	check(vehicle.is_flying() and vehicle.hover_leveling() > .99, "departure restores idle assistance without stale steering timers")
	vehicle.steer_mouse(Vector2(0, -100))
	check(vehicle.hover_leveling() < .001 and -vehicle.aim_basis().z.y > .05, "fresh hover pitch works after reset and departure")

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
	await tick(600, Vector3.ZERO, true)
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
	await tick(600, Vector3(0, 0, 1), false)
	check(vehicle.global_position.z > -7.0 and vehicle.get_slide_collision_count() > 0, "collision wall actually blocks full forward thrust")
	check(vehicle.maneuver_speed() < .1 and vehicle.maneuver_authority() < .01, "blocked movement cannot preserve high-speed manoeuvre authority")
	var body_up: float = vehicle.cockpit_transform().basis.y.dot(Vector3.UP)
	check(body_up > .999, "full thrust into a wall still recovers upright after releasing roll (up %.5f)" % body_up)
	wall.queue_free()
	await process_frame

func _check_free_look() -> void:
	Sim.shot_mode = true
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
		check(not rig.free_look and rig.camera.global_basis.y.dot(Vector3.UP) > .999, "releasing free look returns to the recovered level view (held %s, up %.5f, cockpit %s)" % [rig.free_look, rig.camera.global_basis.y.dot(Vector3.UP), cockpit])
		place(0.0, 0.0, 0.0)
		vehicle.steer_mouse(Vector2(0, -600))
		rig.first_person = cockpit
		rig._update_view(0.0, true)
		await tick(60)
		await mouse_button(true)
		for i in 600:
			if i % 30 == 0:
				await mouse_move(Vector2(10, 0))
			await tick(1)
		check(vehicle.hover_leveling() > .99 and vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "continuous RMB looking does not renew manual steering grace")
		await mouse_button(false)
	Sim.shot_mode = true

func _check_banked_controls() -> void:
	Sim.shot_mode = true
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
		for bank in [-PI / 2.0, PI / 4.0, PI]:
			for horizontal in [false, true]:
				place(0.0, bank, 0.0)
				rig.first_person = cockpit
				rig._update_view(0.0, true)
				var view: Basis = rig.camera.global_basis
				await mouse_move(Vector2(60, 0) if horizontal else Vector2(0, -60))
				var forward: Vector3 = -vehicle.aim_basis().z
				var along := forward.dot(view.x if horizontal else view.y)
				var across := absf(forward.dot(view.y if horizontal else view.x))
				check(along > .04 and across < .001, "stationary mouse remains screen-relative at %.0f bank, cockpit %s, horizontal %s" % [rad_to_deg(bank), cockpit, horizontal])
		place(PI, PI, 0.7)
		rig.first_person = cockpit
		rig._update_view(0.0, true)
		var view: Basis = rig.camera.global_basis
		await mouse_move(Vector2(100, 0))
		check((-vehicle.aim_basis().z).dot(view.x) > .02, "hover yaw works after a half loop plus half roll, cockpit %s" % cockpit)
		await tick(240)
		check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "hover yaw preserves upright composite pose, cockpit %s" % cockpit)
	Sim.shot_mode = true
