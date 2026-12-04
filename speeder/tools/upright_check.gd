extends SceneTree
## Integration regression for free 3D manoeuvres with idle self-righting in scenes 1/7.
## macOS: GODOT --path . --position -2500,-2500 --script res://speeder/tools/upright_check.gd -- --scene=speeder --hud
## Windows: use the hidden-desktop runner required by AGENTS.md.
## Input handlers are called deterministically; shot mode suppresses unrelated OS mouse events.
## --camera-maneuvers-only reruns loops, half-roll/pull-up and camera checks after camera-only edits.
## --direct-recovery-only reruns release timing, full rolls/loops and connected manoeuvres.

const Sim = preload("res://scripts/sim.gd")
const Vehicle = preload("res://speeder/actors/vehicle.gd")
const Dock = preload("res://speeder/actors/dock.gd")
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


func pitch(frame: Basis) -> float:
	return asin(clampf(-frame.z.y, -1.0, 1.0))


func body_frame() -> Basis:
	return vehicle._flight_frame * Basis(Vector3.BACK, vehicle.roll.angle + vehicle._visual_bank)


func chase_height_over_body() -> float:
	return (rig.camera.global_position - vehicle.focus_position()).dot(body_frame().y)


func place() -> void:
	rig.end_free_look()
	rig.first_person = false
	rig._rmb_blocked = false
	rig._look_yaw = 0.0
	rig._look_pitch = 0.0
	vehicle.state = Vehicle.State.Flight
	vehicle.pilot.hide_pilot()
	vehicle.driver.visible = true
	vehicle.dock.set_berthed(false)
	vehicle.global_position = Vector3(0, 1000, 0)
	vehicle.heading = 0.0
	vehicle.aim_yaw = 0.0
	vehicle.aim_pitch = 0.0
	vehicle._visual_pitch = 0.0
	vehicle._visual_bank = 0.0
	vehicle.rotation = Vector3(0, -PI / 2.0, 0)
	vehicle.velocity = Vector3.ZERO
	vehicle.roll.reset()
	vehicle.reset_attitude()
	rig._update_view(0.0, true)


func tick(frames: int, command := Vector3.ZERO, brake := false, bank_axis := 0.0, dt := DT) -> void:
	for i in frames:
		await physics_frame
		vehicle.advance(dt, command, brake, bank_axis)
		rig._update_view(dt)


func cruise(kmh: float) -> void:
	place()
	vehicle.speed_limit_index = Vehicle.SPEED_LIMITS_KMH.find(int(kmh))
	vehicle.velocity = Vector3(0, 0, -kmh / 3.6)
	await tick(3, Vector3(0, 0, 1))
	check(absf(vehicle.maneuver_speed() * 3.6 - kmh) < .2, "real movement samples %.0f km/h" % kmh)


func mouse(relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = relative
	Sim.shot_mode = false
	rig._unhandled_input(event)
	Sim.shot_mode = true


func right_mouse(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = pressed
	Sim.shot_mode = false
	rig._unhandled_input(event)
	Sim.shot_mode = true


func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("UPRIGHT CHECK requires native mouse capture")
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
	# Only the explicit handler calls below drive input. OS Escape/scene keys
	# must not silently end or replace this deterministic test scene.
	main.set_process_unhandled_input(false)
	main.menu.set_process_unhandled_input(false)
	vehicle.set_process_unhandled_input(false)
	rig.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	check(vehicle.upright_flight(), "scene 1 selects free manoeuvres with idle self-righting")
	if OS.get_cmdline_user_args().has("--direct-recovery-only"):
		print("CHECK STAGE direct_release")
		await _check_direct_release()
		print("CHECK STAGE rolls")
		await _check_rolls()
		print("CHECK STAGE loops")
		await _check_loops()
		print("CHECK STAGE split_s")
		await _check_split_s()
		print("CHECK STAGE recovery")
		await _check_recovery()
		print("CHECK STAGE camera")
		await _check_camera()
		print("CHECK STAGE rates")
		await _check_rates()
	elif OS.get_cmdline_user_args().has("--camera-maneuvers-only"):
		print("CHECK STAGE loops")
		await _check_loops()
		print("CHECK STAGE split_s")
		await _check_split_s()
		print("CHECK STAGE camera")
		await _check_camera()
	else:
		print("CHECK STAGE berth")
		await _check_berth()
		print("CHECK STAGE hover")
		await _check_hover()
		print("CHECK STAGE direct_release")
		await _check_direct_release()
		print("CHECK STAGE rolls")
		await _check_rolls()
		print("CHECK STAGE loops")
		await _check_loops()
		print("CHECK STAGE split_s")
		await _check_split_s()
		print("CHECK STAGE recovery")
		await _check_recovery()
		print("CHECK STAGE movement")
		await _check_movement()
		print("CHECK STAGE camera")
		await _check_camera()
		print("CHECK STAGE collision")
		await _check_collision()
		print("CHECK STAGE rates")
		await _check_rates()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("UPRIGHT CHECKS ", checks, " / FAILURES ", failures.size())
	for failure in failures:
		print("FAILED: ", failure)
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)


func _check_berth() -> void:
	check(vehicle.state == Vehicle.State.Docked, "practice starts seated at the berth")
	check(vehicle.dock.berthed and not vehicle.dock.gate.visible, "boarding gate opens at occupied berth")
	vehicle.interact()
	check(vehicle.is_walking() and vehicle.pilot.visible and not vehicle.driver.visible, "exit keeps the established walking detective")
	vehicle.interact()
	check(vehicle.state == Vehicle.State.Docked and vehicle.driver.visible, "boarding returns to the seated detective")
	vehicle.begin_undock()
	await tick(120)
	check(vehicle.is_flying(), "departure reaches manual flight")
	check(vehicle.focus_position().distance_to(Dock.BERTH) > 3.0, "departure gives the hull clearance from the jetty")
	check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "departure starts upright without old bank")
	place()
	vehicle.steer_mouse(Vector2(400, -500))
	await tick(60, Vector3.ZERO, true, 1.0)
	vehicle.reset_at_dock()
	vehicle._update_visual(0.0)
	check(vehicle.state == Vehicle.State.Docked and vehicle.roll.angle == 0.0, "reset clears the bank and returns to berth")
	vehicle.begin_undock()
	await tick(180)
	check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "reset and renewed departure contain no stale tilt")
	check(vehicle.driver.global_basis.get_scale().is_equal_approx(Vector3.ONE), "full-size detective is preserved")
	check(vehicle.assembly.get_node("Model").global_basis.get_scale().is_equal_approx(Vector3.ONE * .8), "approved vehicle scale is preserved")


func _check_hover() -> void:
	for direction in [-1.0, 1.0]:
		place()
		var origin: Vector3 = vehicle.focus_position()
		vehicle.steer_mouse(Vector2(0, -direction * 300.0))
		var initial_pitch: float = pitch(vehicle.aim_basis())
		check(initial_pitch * direction > deg_to_rad(15), "stationary mouse pitch is available in both directions")
		vehicle.steer_mouse(Vector2(0, direction * 40.0))
		check(pitch(vehicle.aim_basis()) * direction < initial_pitch * direction - .005, "counter-steering immediately reverses the requested pitch")
		var peak := 0.0
		for i in 90:
			vehicle.steer_mouse(Vector2(0, -direction * (80.0 / 12.0)))
			await tick(1, Vector3.ZERO, true)
			peak = maxf(peak, pitch(vehicle._flight_frame) * direction)
		check(peak > deg_to_rad(12), "body deliberately pitches while stationary with Space held")
		check(vehicle.velocity.length() < .001 and origin.distance_to(vehicle.focus_position()) < .02, "hover pitch does not move the flight pivot")
		await tick(600, Vector3.ZERO, true)
		check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "idle hover restores a horizontal body")
		check(rig.camera.global_basis.y.dot(Vector3.UP) > .999, "idle hover also restores the chase view")
	place()
	var course := 0.0
	for i in 900:
		var old: float = vehicle.heading
		vehicle.steer_mouse(Vector2(40, 0))
		await tick(1, Vector3.ZERO, true)
		course += wrapf(vehicle.heading - old, -PI, PI)
	check(absf(course) > TAU, "upright profile still permits a complete stationary heading turn")
	check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "stationary heading rotation stays upright")


func _check_rolls() -> void:
	for kmh in [0.0, 125.0, 350.0]:
		for direction in [-1.0, 1.0]:
			if kmh == 0.0:
				place()
			else:
				await cruise(kmh)
			var origin: Vector3 = vehicle.focus_position()
			var accumulated := 0.0
			var minimum_up := 1.0
			var max_camera_error := 0.0
			var max_step := 0.0
			var max_speed := 0.0
			for i in 480:
				var old: float = vehicle.roll.angle
				await tick(1, Vector3(0, 0, 1) if kmh > 0 else Vector3.ZERO, kmh == 0.0, direction)
				var step := wrapf(vehicle.roll.angle - old, -PI, PI)
				accumulated += step
				max_step = maxf(max_step, absf(step))
				minimum_up = minf(minimum_up, vehicle.cockpit_transform().basis.y.dot(Vector3.UP))
				max_camera_error = maxf(max_camera_error, absf(wrapf(vehicle.roll.angle + vehicle._visual_bank - rig._chase_roll.angle, -PI, PI)))
				max_speed = maxf(max_speed, vehicle.velocity.length() * 3.6)
			var label := "held roll %.0f km/h, direction %.0f: " % [kmh, direction]
			check(accumulated * direction < -TAU, label + "A/D can complete deliberate full rolls")
			check(minimum_up < -.95, label + "the manoeuvre passes through inversion")
			check(max_step < deg_to_rad(4.0), label + "angle wrapping causes no rotation jump")
			check(max_camera_error < deg_to_rad(60.1), label + "chase camera stays above the hull through a complete roll")
			check(max_speed <= maxf(kmh, .1) + .1, label + "rolling does not create speed")
			if kmh == 0.0:
				check(origin.distance_to(vehicle.focus_position()) < .02, label + "Space-held roll has no pivot drift")
			await tick(300, Vector3(0, 0, 1) if kmh > 0 else Vector3.ZERO, kmh == 0.0)
			check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, label + "release returns upright even under powered flight")
			check(absf(vehicle.roll.rate) < deg_to_rad(.5), label + "release damps roll momentum")
			check(rig.camera.global_basis.y.dot(Vector3.UP) > .999, label + "camera also returns upright")

	# A released inverted pose now starts recovering immediately too. A connected
	# manoeuvre explicitly supplies pitch input on release rather than relying on grace.
	place()
	vehicle.roll.reset(PI)
	vehicle._note_manual_steering()
	await tick(1, Vector3.ZERO, true)
	check(body_frame().y.dot(Vector3.UP) > -cos(deg_to_rad(1)), "released inversion starts recovering in the first tick")
	await tick(480, Vector3.ZERO, true)
	check(body_frame().y.dot(Vector3.UP) > .999, "quiet input cannot leave a permanent inverted hover")


func _check_direct_release() -> void:
	for kmh in [0.0, 125.0, 350.0]:
		for degrees in [-60.0, -30.0, 30.0, 60.0]:
			if kmh == 0.0:
				place()
			else:
				await cruise(kmh)
			var command := Vector3(0, 0, 1) if kmh > 0 else Vector3.ZERO
			for i in 240:
				await tick(1, command, kmh == 0.0, -signf(degrees))
				if absf(vehicle.roll.angle) >= deg_to_rad(absf(degrees)):
					break
			var initial := acos(clampf(body_frame().y.dot(Vector3.UP), -1.0, 1.0))
			var label := "direct release %.0f degrees / %.0f km/h: " % [degrees, kmh]
			check(initial >= deg_to_rad(absf(degrees) - 1), label + "actual A/D input reaches the requested tilt")
			await tick(1, command, kmh == 0.0)
			var first := acos(clampf(body_frame().y.dot(Vector3.UP), -1.0, 1.0))
			check(first < initial - deg_to_rad(.05), label + "first released physics tick already reduces tilt")
			await tick(11, command, kmh == 0.0)
			var early := acos(clampf(body_frame().y.dot(Vector3.UP), -1.0, 1.0))
			check(early < initial * .5, label + "more than half the tilt is removed within 0.2 seconds")
			await tick(24, command, kmh == 0.0)
			var settled := acos(clampf(body_frame().y.dot(Vector3.UP), -1.0, 1.0))
			var camera_tilt := acos(clampf(rig.camera.global_basis.y.dot(Vector3.UP), -1.0, 1.0))
			check(settled < deg_to_rad(5), label + "body is nearly level within 0.6 seconds")
			check(camera_tilt < deg_to_rad(5), label + "camera also settles promptly")
			print("DIRECT RELEASE ", degrees, " deg @ ", kmh, " km/h: first=", rad_to_deg(first), " after .2s=", rad_to_deg(early), " after .6s=", rad_to_deg(settled), " camera=", rad_to_deg(camera_tilt))

	# Steering around a normal bend must not suspend recovery of the released
	# manual bank. The small coordinated curve bank remains legitimate.
	for kmh in [125.0, 350.0]:
		for direction in [-1.0, 1.0]:
			await cruise(kmh)
			for i in 240:
				await tick(1, Vector3(0, 0, 1), false, direction)
				if absf(vehicle.roll.angle) >= deg_to_rad(60):
					break
			var initial := acos(clampf(body_frame().y.dot(Vector3.UP), -1.0, 1.0))
			var course: float = vehicle.heading
			var first := initial
			for i in 36:
				mouse(Vector2(40, 0))
				await tick(1, Vector3(0, 0, 1))
				if i == 0:
					first = acos(clampf(body_frame().y.dot(Vector3.UP), -1.0, 1.0))
			var settled := acos(clampf(body_frame().y.dot(Vector3.UP), -1.0, 1.0))
			var label := "release while steering %.0f km/h / %.0f: " % [kmh, direction]
			check(first < initial, label + "horizontal mouse input does not delay released-bank recovery")
			check(settled < deg_to_rad(23), label + "only the small coordinated curve bank remains after 0.6 seconds")
			check(absf(wrapf(vehicle.heading - course, -PI, PI)) > deg_to_rad(3), label + "horizontal steering remains responsive during recovery")
			print("DIRECT TURN RELEASE ", kmh, " / ", direction, ": first=", rad_to_deg(first), " after .6s=", rad_to_deg(settled))


func _check_loops() -> void:
	for kmh in [0.0, 125.0, 350.0]:
		for direction in [-1.0, 1.0]:
			if kmh == 0.0:
				place()
			else:
				await cruise(kmh)
			var origin: Vector3 = vehicle.focus_position()
			var accumulated := 0.0
			var max_up := -1.0
			var min_up := 1.0
			var min_body_up := 1.0
			var max_step := 0.0
			var max_camera_step := 0.0
			var minimum_boom_height := INF
			var peak_speed := vehicle.velocity.length()
			for i in 900:
				var before := body_frame()
				var camera_before: Basis = rig.camera.global_basis
				mouse(Vector2(0, -direction * 28.0))
				await tick(1, Vector3(0, 0, 1) if kmh > 0 else Vector3.ZERO, kmh == 0.0)
				var after := body_frame()
				accumulated += before.z.signed_angle_to(after.z, before.x)
				max_up = maxf(max_up, -after.z.y)
				min_up = minf(min_up, -after.z.y)
				min_body_up = minf(min_body_up, after.y.y)
				max_step = maxf(max_step, angle(before, after))
				max_camera_step = maxf(max_camera_step, angle(camera_before, rig.camera.global_basis))
				minimum_boom_height = minf(minimum_boom_height, chase_height_over_body())
				peak_speed = maxf(peak_speed, vehicle.velocity.length())
				if accumulated * direction > TAU + .1:
					break
			var label := "pitch loop %.0f km/h, direction %.0f: " % [kmh, direction]
			check(accumulated * direction > TAU, label + "continued local pitch completes a full loop")
			check(max_up > .98 and min_up < -.98 and min_body_up < -.98, label + "crosses both vertical poles and inverted flight")
			check(max_step < deg_to_rad(4.0), label + "body remains continuous through vertical flight")
			check(max_camera_step < deg_to_rad(6.0), label + "camera has no pole flip")
			check(peak_speed * 3.6 <= maxf(kmh, .1) + .1, label + "loop cannot create overspeed")
			if kmh == 0.0:
				check(origin.distance_to(vehicle.focus_position()) < .02, label + "Space brakes translation without blocking pitch")
			for i in 600:
				await tick(1, Vector3(0, 0, 1) if kmh > 0 else Vector3.ZERO, kmh == 0.0)
				minimum_boom_height = minf(minimum_boom_height, chase_height_over_body())
			check(minimum_boom_height > .5, label + "chase boom remains above the hull through pitch and recovery")
			check(body_frame().y.dot(Vector3.UP) > .999, label + "release returns the complete body upright")
			check(rig.camera.global_basis.y.dot(Vector3.UP) > .999, label + "camera recovers with the complete body")


func _check_split_s() -> void:
	for cockpit in [false, true]:
		for kmh in [125.0, 350.0]:
			await cruise(kmh)
			rig.first_person = cockpit
			rig._update_view(0.0, true)
			var initial_forward := -body_frame().z
			var start_y: float = vehicle.focus_position().y
			var accumulated_roll := 0.0
			var minimum_boom_height := INF
			# Start pulling as soon as the half roll completes. Ordinary release has
			# immediate recovery; continued deliberate pitch keeps the manoeuvre free.
			for i in 300:
				var old: float = vehicle.roll.angle
				await tick(1, Vector3(0, 0, 1), false, 1.0)
				accumulated_roll += wrapf(vehicle.roll.angle - old, -PI, PI)
				minimum_boom_height = minf(minimum_boom_height, chase_height_over_body())
				if absf(accumulated_roll) >= deg_to_rad(175.0):
					break
			var label := "half roll and pull-up %.0f km/h / %s: " % [kmh, "cockpit" if cockpit else "chase"]
			check(body_frame().y.dot(Vector3.UP) < -.94, label + "A/D reaches inverted powered flight")
			var accumulated_pitch := 0.0
			var early_down := 0.0
			var minimum_y := start_y
			var max_step := 0.0
			var peak_speed := vehicle.velocity.length()
			for i in 600:
				var before := body_frame()
				mouse(Vector2(0, -28))
				await tick(1, Vector3(0, 0, 1))
				var after := body_frame()
				accumulated_pitch += before.z.signed_angle_to(after.z, before.x)
				if i < 30:
					early_down = minf(early_down, -after.z.y)
				minimum_y = minf(minimum_y, vehicle.focus_position().y)
				minimum_boom_height = minf(minimum_boom_height, chase_height_over_body())
				max_step = maxf(max_step, angle(before, after))
				peak_speed = maxf(peak_speed, vehicle.velocity.length())
				if accumulated_pitch > PI:
					break
			check(early_down < -.15, label + "pulling up while inverted initially points the nose downward")
			check(accumulated_pitch > PI and (-body_frame().z).dot(initial_forward) < -.9, label + "local half-loop reverses the heading")
			check(minimum_y < start_y - 10.0, label + "powered reversal follows a descending trajectory")
			check(max_step < deg_to_rad(4.0), label + "the combined manoeuvre has no attitude snap")
			check(peak_speed * 3.6 <= kmh + .1, label + "the manoeuvre preserves the speed limit")
			for i in 600:
				await tick(1, Vector3(0, 0, 1))
				minimum_boom_height = minf(minimum_boom_height, chase_height_over_body())
			if not cockpit:
				check(minimum_boom_height > .5, label + "chase boom stays above the hull through the reversal and recovery")
			check(body_frame().y.dot(Vector3.UP) > .999 and (-body_frame().z).dot(initial_forward) < -.9,
				label + "release settles upright on the reversed course")
			check(vehicle.velocity.normalized().dot(initial_forward) < -.9,
				label + "the ship actually travels back along the reversed course")


func _check_recovery() -> void:
	for kmh in [0.0, 125.0, 350.0]:
		for degrees in [-180.0, -179.0, -90.0, 90.0, 179.0, 180.0]:
			if kmh == 0.0:
				place()
			else:
				await cruise(kmh)
			vehicle.roll.reset(deg_to_rad(degrees))
			vehicle._update_visual(0.0)
			rig._update_view(0.0, true)
			await tick(300, Vector3(0, 0, 1) if kmh > 0 else Vector3.ZERO, kmh == 0.0)
			var label := "recovery from %.0f degrees at %.0f km/h: " % [degrees, kmh]
			check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999 and absf(vehicle.roll.rate) < deg_to_rad(.5), label + "spring cannot rest sideways or upside down")
			check(rig.camera.global_basis.y.dot(Vector3.UP) > .999, label + "camera recovers with the craft")
	await cruise(125.0)
	for i in 600:
		mouse(Vector2(20, -25 if i < 300 else 25))
		await tick(1, Vector3(0, 0, 1), false, 1.0)
	check(body_frame().is_finite() and absf(body_frame().determinant() - 1.0) < .001,
		"combined local pitch, yaw and roll retain a finite orthonormal attitude")
	await tick(600, Vector3(0, 0, 1))
	check(body_frame().y.dot(Vector3.UP) > .999, "combined tilted roll returns horizontal while W remains held")
	check(rig.camera.global_basis.y.dot(Vector3.UP) > .999, "camera levels the combined pose rather than either component")

	# A half loop plus half roll is already upright. Separate springs on the two
	# bookkeeping components must not turn it upside down during recovery.
	place()
	vehicle._flight_frame = Basis(Vector3.RIGHT, PI)
	vehicle._aim_frame = vehicle._flight_frame
	vehicle._store_aim_angles()
	vehicle.roll.reset(PI)
	vehicle._update_visual(0.0)
	rig._update_view(0.0, true)
	var minimum_up := 1.0
	for i in 480:
		await tick(1, Vector3.ZERO, true)
		minimum_up = minf(minimum_up, body_frame().y.dot(Vector3.UP))
	check(minimum_up > .999, "already-upright half-loop plus half-roll never rolls over during recovery")
	check((-body_frame().z).dot(Vector3.BACK) > .999, "combined recovery preserves the reversed course")

	for degrees in [-90.0, 90.0]:
		place()
		vehicle._flight_frame = Basis(Vector3.RIGHT, deg_to_rad(degrees))
		vehicle._aim_frame = vehicle._flight_frame
		vehicle._store_aim_angles()
		vehicle._update_visual(0.0)
		rig._update_view(0.0, true)
		var max_step := 0.0
		for i in 600:
			var before := body_frame()
			await tick(1, Vector3.ZERO, true)
			max_step = maxf(max_step, angle(before, body_frame()))
		check(body_frame().y.dot(Vector3.UP) > .999 and max_step < deg_to_rad(4.1),
			"exact vertical %.0f-degree release recovers smoothly" % degrees)


func _check_movement() -> void:
	place()
	vehicle.adjust_speed_limit(100.0)
	check(vehicle.speed_limit_kmh() == 350.0, "350 km/h wheel maximum is retained")
	await tick(1, Vector3(0, 0, 1))
	check(vehicle.velocity.length() > 0.0 and vehicle.velocity.length() < 1.0, "thrust starts with bounded acceleration")
	await tick(59, Vector3(0, 0, 1))
	check(vehicle.velocity.length() * 3.6 > 80.0, "one second of thrust responds materially faster than the preceding trial")
	await tick(540, Vector3(0, 0, 1))
	check(vehicle.maneuver_speed() * 3.6 > 345.0 and vehicle.velocity.length() * 3.6 <= 350.1, "sustained forward thrust reaches the 350 km/h limit")
	var old_speed: float = vehicle.velocity.length()
	await tick(1, Vector3.ZERO, true)
	check(vehicle.velocity.length() < old_speed and vehicle.velocity.length() > old_speed - 1.0, "brake begins smoothly without a velocity snap")
	await tick(180, Vector3.ZERO, true)
	check(vehicle.velocity.length() < .01, "held brake comes to rest")
	vehicle.adjust_speed_limit(-100.0)
	check(vehicle.speed_limit_kmh() == 5.0, "5 km/h wheel minimum is retained")
	await tick(300, Vector3(1, 1, 1))
	check(vehicle.velocity.length() * 3.6 <= 5.1, "combined strafe/climb/thrust respects low docking speed")
	place()
	vehicle.adjust_speed_limit(100.0)
	await tick(240, Vector3(0, 1, 0))
	check(vehicle.velocity.y > 3.0 and Vector2(vehicle.velocity.x, vehicle.velocity.z).length() < .01, "Q/E height thrusters work while level")
	check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "vertical thrusters do not require nose tilt")
	place()
	for i in 60:
		mouse(Vector2(0, -8))
		await tick(1, Vector3(0, 0, 1))
	check(pitch(vehicle._flight_frame) > deg_to_rad(25) and vehicle.velocity.y > 1.0, "active vertical steering produces a deliberate powered climb")
	await tick(600, Vector3(0, 0, 1))
	check(absf(pitch(vehicle._flight_frame)) < .01, "pitch returns toward level after input stops even with W held")
	var rates: Array[float] = []
	var banks: Array[float] = []
	for kmh in [125.0, 350.0]:
		await cruise(kmh)
		var course := 0.0
		for i in 120:
			var old: float = vehicle.heading
			vehicle.steer_mouse(Vector2(100, 0))
			await tick(1, Vector3(0, 0, 1))
			course += absf(wrapf(vehicle.heading - old, -PI, PI))
		rates.append(course / 2.0)
		banks.append(absf(vehicle.roll.angle + vehicle._visual_bank))
	check(rates[0] > rates[1] * 1.25, "high speed still creates wider turns for sustained steering")
	check(rates[1] > deg_to_rad(12), "350 km/h steering is no longer restricted to sluggish four-degree turns")
	check(banks[0] > .05 and banks[1] > .05, "mouse turns produce a visible coordinated bank")
	await cruise(350.0)
	vehicle.steer_mouse(Vector2(1000, 0))
	var aim_lead := absf(wrapf(vehicle.aim_yaw - vehicle.heading, -PI, PI))
	check(aim_lead > .01 and aim_lead <= deg_to_rad(15.0), "large high-speed swipe cannot queue more than a short attainable turn")
	await tick(10, Vector3(0, 0, 1))
	var before_reverse: float = vehicle.heading
	vehicle.steer_mouse(Vector2(-1000, 0))
	await tick(1, Vector3(0, 0, 1))
	check(wrapf(vehicle.heading - before_reverse, -PI, PI) > 0.0, "high-speed counter-steering reverses the turn immediately")
	await tick(90, Vector3(0, 0, 1))
	var settled_heading: float = vehicle.heading
	await tick(1, Vector3(0, 0, 1))
	var settled_rate := absf(wrapf(vehicle.heading - settled_heading, -PI, PI)) / DT
	print("RELEASED YAW RATE at 1.5s: ", rad_to_deg(settled_rate))
	check(settled_rate < deg_to_rad(.2), "released high-speed steering nearly settles within 1.5 seconds")
	await tick(30, Vector3(0, 0, 1))
	settled_heading = vehicle.heading
	await tick(1, Vector3(0, 0, 1))
	settled_rate = absf(wrapf(vehicle.heading - settled_heading, -PI, PI)) / DT
	check(settled_rate < deg_to_rad(.1), "released high-speed steering fully settles within two seconds")


func _check_camera() -> void:
	place()
	await tick(90, Vector3.ZERO, true, 1.0)
	check(absf(rig._chase_roll.angle) > deg_to_rad(30), "exterior view follows a deliberate large roll")
	rig.toggle_view()
	check(rig.is_cockpit_view(), "V enters the existing seated cockpit")
	check(angle(rig.camera.global_basis, vehicle.cockpit_transform().basis) < .001, "cockpit follows the actual rolling body attitude")
	var aim: Basis = vehicle.aim_basis()
	right_mouse(true)
	mouse(Vector2(120, -40))
	check(rig.free_look and absf(rig._look_yaw) > .1, "RMB enables cockpit free look")
	check(angle(aim, vehicle.aim_basis()) < .0001, "RMB mouse movement does not steer the speeder")
	right_mouse(false)
	await tick(300, Vector3.ZERO, true)
	check(absf(rig._look_yaw) + absf(rig._look_pitch) < .001, "released free look recentres smoothly")
	rig.toggle_view()
	check(not rig.is_cockpit_view() and absf(rig.camera.global_basis.x.y) < .001, "return to chase view restores the level horizon")
	place()
	vehicle.steer_mouse(Vector2(0, -450))
	await tick(25, Vector3.ZERO, true)
	vehicle.roll.reset(deg_to_rad(145))
	vehicle._update_visual(0.0)
	right_mouse(true)
	for i in 480:
		mouse(Vector2(1, 0))
		await tick(1, Vector3.ZERO, true)
	check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "continuous free look does not postpone hover levelling")
	right_mouse(false)

	for cockpit in [false, true]:
		for degrees in [-90.0, 90.0, 160.0]:
			for input in [Vector2(40, 0), Vector2(0, -40)]:
				place()
				vehicle.roll.reset(deg_to_rad(degrees))
				vehicle._update_visual(0.0)
				rig.first_person = cockpit
				rig._update_view(0.0, true)
				# Deliberately leave chase camera lagging the ship: flight axes must
				# belong to the aircraft, not drift with the cinematic camera.
				if not cockpit:
					rig._chase_roll.angle -= deg_to_rad(40)
				var before: Vector3 = -vehicle.aim_basis().z
				var expected_axis: Vector3 = body_frame().x if input.x != 0.0 else body_frame().y
				mouse(input)
				var change: Vector3 = -vehicle.aim_basis().z - before
				check(change.dot(expected_axis) > .005,
					"%s mouse axes remain aircraft-local at %.0f degrees roll" % ["cockpit" if cockpit else "chase", degrees])


func _check_collision() -> void:
	place()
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
	var max_pitch := 0.0
	for i in 180:
		vehicle.steer_mouse(Vector2(0, -100))
		await tick(1, Vector3.ZERO, true)
		max_pitch = maxf(max_pitch, pitch(vehicle._flight_frame))
	check(max_pitch > .02 and max_pitch < deg_to_rad(30), "low ceiling physically limits the nose-up manoeuvre")
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = vehicle.hull_shape.shape
	query.transform = vehicle.hull_shape.global_transform
	query.collision_mask = vehicle.collision_mask
	query.exclude = [vehicle.get_rid()]
	check(root.world_3d.direct_space_state.intersect_shape(query, 1).is_empty(), "bounded hover manoeuvre never penetrates the ceiling")
	await tick(600, Vector3.ZERO, true)
	check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "a blocked aim eventually yields to idle recovery")
	ceiling.queue_free()
	await process_frame
	await cruise(350.0)
	var wall := StaticBody3D.new()
	var wall_node := CollisionShape3D.new()
	var wall_shape := BoxShape3D.new()
	wall_shape.size = Vector3(60, 60, .2)
	wall_node.shape = wall_shape
	wall.add_child(wall_node)
	main.add_child(wall)
	wall.global_position = Vector3(0, 1000, vehicle.global_position.z - 40.0)
	await physics_frame
	await physics_frame
	await tick(180, Vector3(0, 0, 1))
	check(vehicle.global_position.z > wall.global_position.z, "350 km/h flight cannot tunnel through a thin wall")
	check(vehicle.maneuver_speed() < .1, "wall contact reports actual stopped speed")
	wall.queue_free()
	await process_frame


func _check_rates() -> void:
	var banks: Array[float] = []
	var pitches: Array[float] = []
	for fps in [30, 60, 144]:
		Engine.physics_ticks_per_second = fps * 10
		await physics_frame
		await physics_frame
		place()
		vehicle.steer_mouse(Vector2(0, -500))
		await tick(fps / 2, Vector3.ZERO, true, 1.0, 1.0 / float(fps))
		banks.append(vehicle.roll.angle + vehicle._visual_bank)
		pitches.append(pitch(vehicle._flight_frame))
		check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .25, "combined hover manoeuvre remains finite before a full roll at %d Hz" % fps)
		await tick(fps * 10, Vector3.ZERO, true, 0.0, 1.0 / float(fps))
		check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "released hover settles at %d Hz" % fps)
		check(absf(rig.camera.global_basis.x.y) < .001, "chase horizon stays level at %d Hz" % fps)
	check(absf(banks[0] - banks[1]) < .03 and absf(banks[1] - banks[2]) < .03, "bank response is consistent at 30/60/144 Hz")
	check(absf(pitches[0] - pitches[1]) < .02 and absf(pitches[1] - pitches[2]) < .02, "pitch response is consistent at 30/60/144 Hz")
	Engine.physics_ticks_per_second = 600
