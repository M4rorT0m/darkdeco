extends SceneTree
## Integration regression for the shared open-cockpit flight controller.
## macOS: GODOT --path . --position -2500,-2500 --script res://speeder/tools/upright_check.gd -- --scene=speeder --hud
## Windows: use the hidden-desktop runner required by AGENTS.md.
## Input handlers are called deterministically; shot mode suppresses unrelated OS mouse events.
## --camera-maneuvers-only reruns steering, pitch, full turns and camera checks.

const Sim = preload("res://scripts/sim.gd")
const Vehicle = preload("res://speeder/actors/vehicle.gd")
const Dock = preload("res://speeder/actors/dock.gd")
const Cockpit = preload("res://speeder/cockpit.gd")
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


func tick(frames: int, command := Vector3.ZERO, brake := false, roll_axis := 0.0, yaw_axis := 0.0, dt := DT) -> void:
	for i in frames:
		await physics_frame
		vehicle.advance(dt, command, brake, roll_axis, yaw_axis)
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
	main.menu.set_process_input(false)
	vehicle.set_process_unhandled_input(false)
	rig.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	check(vehicle.upright_flight(), "practice scene selects the open-cockpit flight controller")
	var camera_only := OS.get_cmdline_user_args().has("--camera-maneuvers-only")
	if not camera_only:
		print("CHECK STAGE berth")
		await _check_berth()
		print("CHECK STAGE hover")
		await _check_hover()
		await _check_slow_recovery()
		print("CHECK STAGE rolls")
		await _check_rolls()
		print("CHECK STAGE A/D speed change")
		await _check_strafe_to_roll()
	print("CHECK STAGE mouse directions")
	await _check_mouse_directions()
	print("CHECK STAGE pitch stops")
	await _check_pitch_stops()
	print("CHECK STAGE roll into dive")
	await _check_roll_into_dive()
	await _check_immediate_pull()
	await _check_loops()
	await _check_bank_assist()
	print("CHECK STAGE heading turns")
	await _check_heading_turns()
	print("CHECK STAGE camera")
	await _check_camera()
	if not camera_only:
		print("CHECK STAGE recovery")
		await _check_recovery()
		print("CHECK STAGE movement")
		await _check_movement()
		print("CHECK STAGE speedometer")
		await _check_speedometer()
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
	await cruise(125.0)
	await tick(35, Vector3(0, 0, 1), false, 1.0)
	check(absf(vehicle.roll.angle) > 1.0, "reset test begins partway through a powered roll")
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
			if i % 12 == 0:
				vehicle.steer_mouse(Vector2(0, -direction * 80.0))
			await tick(1, Vector3.ZERO, true)
			peak = maxf(peak, pitch(vehicle._flight_frame) * direction)
		check(peak > deg_to_rad(12), "body deliberately pitches while stationary with Ctrl held")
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


func _check_slow_recovery() -> void:
	for command: Vector3 in [Vector3.ZERO, Vector3.UP, Vector3.DOWN, Vector3.BACK]:
		await cruise(125.0)
		mouse(Vector2(0, 360))
		await tick(42, Vector3(1, 0, 1))
		check(absf(vehicle.roll.angle) > 1.4 and pitch(body_frame()) < -.3, "enter slow flight from a banked descent")
		if command == Vector3.BACK:
			vehicle.adjust_speed_limit(-30.0)
		await tick(300, command, false, 0.0, 1.0)
		check(body_frame().y.y > .999 and absf(vehicle.roll.rate) < .001,
			"low-speed yaw and thrusters cannot hold the speeder on its side: " + str(command))


func _check_rolls() -> void:
	for kmh in [0.0, 50.0, 125.0, 350.0]:
		for direction: float in [-1.0, 1.0]:
			if kmh == 0.0:
				place()
			else:
				await cruise(kmh)
			var command := Vector3(0, 0, 1) if kmh > 0 else Vector3.ZERO
			var origin: Vector3 = vehicle.focus_position()
			var accumulated := 0.0
			var minimum_up := 1.0
			var max_camera_error := 0.0
			var max_step := 0.0
			var max_speed := 0.0
			var tap: bool = kmh == 125.0
			var finish_frame := 0
			for i in 240:
				var old: float = vehicle.roll.angle
				await tick(1, command, false, 0.0 if tap and i > 0 else direction)
				var step := wrapf(vehicle.roll.angle - old, -PI, PI)
				accumulated += step
				if finish_frame == 0 and absf(accumulated) >= TAU - .0001:
					finish_frame = i + 1
				max_step = maxf(max_step, absf(step))
				minimum_up = minf(minimum_up, vehicle.cockpit_transform().basis.y.y)
				max_camera_error = maxf(max_camera_error, absf(wrapf(vehicle.roll.angle + vehicle._visual_bank - rig._chase_roll.angle, -PI, PI)))
				max_speed = maxf(max_speed, vehicle.velocity.length() * 3.6)
			var label := "%s roll %.0f km/h, direction %.0f: " % ["tap" if tap else "held", kmh, direction]
			if kmh < 60.0:
				check(minimum_up > .95 and absf(accumulated) < .01, label + "no roll at parking speed")
			else:
				check(absf(accumulated * direction + TAU) < .01 and minimum_up < -.98,
					label + "exactly one full roll through inversion")
				check(absf(finish_frame * DT - 1.55) < .04, label + "manoeuvre lasts 1.55 seconds")
			check(max_step < deg_to_rad(6.0), label + "angle wrapping causes no rotation jump")
			check(max_camera_error < deg_to_rad(60.1), label + "chase camera stays above the hull through a complete roll")
			check(max_speed <= kmh + .1, label + "rolling does not create speed")
			if kmh == 0.0:
				check(origin.distance_to(vehicle.focus_position()) < .02, label + "no pivot drift while hovering")
			check(vehicle.cockpit_transform().basis.y.y > .999, label + "finishes upright even while held")
			check(absf(vehicle.roll.rate) < deg_to_rad(.5), label + "rotation stops at the end of the manoeuvre")
			check(rig.camera.global_basis.y.y > .999, label + "camera also returns upright")

	# Holding a rejected roll through take-off must not queue a surprise inversion.
	place()
	vehicle.adjust_speed_limit(100.0)
	var minimum_up := 1.0
	for i in 180:
		await tick(1, Vector3(0, 0, 1), false, 1.0)
		minimum_up = minf(minimum_up, body_frame().y.y)
	check(vehicle.maneuver_speed() * 3.6 > 60.0 and minimum_up > .95, "roll needs a fresh press after reaching flight speed")
	await tick(1, Vector3(0, 0, 1))
	await tick(46, Vector3(0, 0, 1), false, 1.0)
	check(body_frame().y.y < -.98, "release and press starts a new roll")
	await tick(180, Vector3(0, 0, 1))
	check(body_frame().y.y > .999, "a roll released halfway finishes upright")


func _check_strafe_to_roll() -> void:
	# The wheel selects limits on either side of 60. Test the exact boundary
	# using the measured sample consumed at the start of the physics tick.
	for kmh in [59.99, 60.0, 60.01]:
		place()
		vehicle.speed_limit_index = Vehicle.SPEED_LIMITS_KMH.find(125)
		vehicle.velocity = Vector3.FORWARD * (kmh / 3.6)
		vehicle._motion_speed = kmh / 3.6
		await tick(1, Vector3(1, 0, 1))
		if kmh < 60.0:
			check(vehicle.velocity.x > 0.1 and is_zero_approx(vehicle.roll.angle),
				"D still strafes just below 60 km/h with a higher limit")
		else:
			check(absf(vehicle.velocity.x) < .001 and vehicle.roll.rate < 0.0,
				"D rolls without strafe at %.2f km/h" % kmh)

	for side: float in [-1.0, 1.0]:
		var command := Vector3(side, 0, 1)
		await cruise(50.0)
		await tick(30, command)
		check(vehicle.velocity.x * side > 1.0 and is_zero_approx(vehicle.roll.angle),
			"low-speed A/D moves sideways without rolling")
		vehicle.speed_limit_index = Vehicle.SPEED_LIMITS_KMH.find(125)
		await tick(45, command)
		check(absf(vehicle.velocity.x) < .001 and vehicle.roll.angle * side < -0.5,
			"held A/D crosses into a manual roll and stops lateral thrust")
		vehicle.speed_limit_index = Vehicle.SPEED_LIMITS_KMH.find(50)
		await tick(1, command)
		check(vehicle.roll.rate * side < -1.0 and absf(vehicle.velocity.x) < .001,
			"lowering the limit alone does not switch back to strafe")
		await tick(150, command)
		check(vehicle.velocity.x * side > 1.0 and absf(vehicle.roll.angle) < .001
			and absf(vehicle.roll.rate) < .001, "held A/D resumes strafe and levels below 60 km/h")


func _check_mouse_directions() -> void:
	for cockpit: bool in [false, true]:
		for swipe: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			await cruise(125.0)
			rig.first_person = cockpit
			rig._update_view(0.0, true)
			var before: Basis = rig.camera.global_basis
			var desired := before.x * swipe.x - before.y * swipe.y
			var label := "%s mouse %s: " % ["cockpit" if cockpit else "chase", swipe]
			mouse(swipe * 90.0)
			check((-vehicle.aim_basis().z).dot(desired) > .005, label + "steers toward the requested side of the screen")
			await tick(15, Vector3.BACK)
			check((-body_frame().z).dot(desired) > .005 and (-rig.camera.global_basis.z).dot(desired) > .005,
				label + "both view and nose follow the swipe")
			check(vehicle.velocity.dot(desired) > .05, label + "thrust follows the new direction")


func _check_pitch_stops() -> void:
	for kmh: float in [0.0, 125.0]:
		var limit := deg_to_rad(42.0 if kmh == 0.0 else 63.7)
		for cockpit: bool in [false, true]:
			if kmh == 0.0:
				place()
			else:
				await cruise(kmh)
			rig.first_person = cockpit
			rig._update_view(0.0, true)
			var label := "%.0f km/h / %s: " % [kmh, "cockpit" if cockpit else "chase"]
			var origin: Vector3 = vehicle.focus_position()
			var command := Vector3.BACK if kmh > 0.0 else Vector3.ZERO
			var max_pitch := 0.0
			var peak_step := 0.0
			var last_step := 0.0
			var min_up := 1.0
			# Keep pulling after reaching the upper stop. Lift + W must also
			# respect the flight-path limit once the craft is at cruise speed.
			for i in 240:
				var previous := pitch(body_frame())
				mouse(Vector2(0, -40))
				await tick(1, command, kmh == 0.0)
				var frame := body_frame()
				max_pitch = maxf(max_pitch, maxf(pitch(frame), pitch(vehicle.aim_basis())))
				min_up = minf(min_up, frame.y.y)
				var step := pitch(frame) - previous
				peak_step = maxf(peak_step, step)
				if previous > limit - deg_to_rad(2.0):
					last_step = maxf(last_step, step)
			check(max_pitch <= limit + .005 and absf(pitch(body_frame()) - limit) < .005
				and min_up > -.0001, label + "climb follows actual speed without looping over the top")
			check(last_step < 0.6 * peak_step, label + "pitch eases into the climb stop")
			if kmh > 0.0:
				check(vehicle.velocity.normalized().dot(-body_frame().z) > .999,
					label + "forward climb follows the nose")
				for i in 90:
					mouse(Vector2(0, -40))
					await tick(1, command + Vector3.UP)
				check(vehicle.velocity.normalized().y <= sin(limit) + .002,
					label + "adding Space cannot force a steeper climb at speed")

			# Reverse immediately after sustained upward input, then hold a dive
			# long enough for the vertical velocity to reach the selected limit.
			mouse(Vector2(0, 40))
			check(pitch(vehicle.aim_basis()) < limit - deg_to_rad(0.5), label + "no buffered pull-up at the stop")
			var max_step := 0.0
			var max_camera_step := 0.0
			var minimum_boom_height := INF
			for i in 780:
				var before := body_frame()
				var camera_before: Basis = rig.camera.global_basis
				if i < 480:
					# Stop moving the mouse at vertical. Continued input
					# would intentionally push through into an outside loop.
					var down := clampf((vehicle.aim_pitch + PI / 2.0) * 300.0, 0.0, 40.0)
					mouse(Vector2(0, down if kmh > 0 else 40.0))
				elif i >= 600 and kmh > 0.0 and vehicle.aim_pitch < deg_to_rad(-3.0):
					mouse(Vector2(0, -18))
				await tick(1, command, kmh == 0.0)
				var after := body_frame()
				max_step = maxf(max_step, angle(before, after))
				max_camera_step = maxf(max_camera_step, angle(camera_before, rig.camera.global_basis))
				min_up = minf(min_up, after.y.y)
				if not cockpit:
					minimum_boom_height = minf(minimum_boom_height, chase_height_over_body())
				if i == 479:
					check((-after.z).distance_to(Vector3.DOWN) < .001 and (-rig.camera.global_basis.z).distance_to(Vector3.DOWN) < .001,
						label + "dive points straight down in both hull and camera")
					if kmh > 0.0:
						check(vehicle.velocity.normalized().dot(Vector3.DOWN) > .9999 and absf(vehicle.maneuver_speed() * 3.6 - 150.0) < .2,
							label + "vertical descent earns a bounded speed gain")
					else:
						check(origin.distance_to(vehicle.focus_position()) < .02, label + "Ctrl holds the pivot throughout pitch input")
				if i == 599 and kmh > 0.0:
					check((-after.z).dot(Vector3.DOWN) > .999 and (-rig.camera.global_basis.z).dot(Vector3.DOWN) > .999,
						label + "pausing the mouse leaves the dive vertical")
			check(min_up >= -.0001 and max_step < deg_to_rad(4.0) and max_camera_step < deg_to_rad(6.0),
				label + "stopping the mouse at vertical holds the dive without flipping")
			if not cockpit:
				check(minimum_boom_height > .5, label + "chase boom stays above the hull through descent and recovery")
			check(body_frame().y.y > .999 and rig.camera.global_basis.y.y > .999 and body_frame().z.dot(Vector3.BACK) > .999,
				label + "hover or manual pull-out levels ship and camera on the original course")


func _check_roll_into_dive() -> void:
	for side: float in [-1.0, 1.0]:
		await cruise(125.0)
		rig.first_person = side > 0.0
		rig._update_view(0.0, true)
		for i in 120:
			await tick(1, Vector3(side, 0, 1))
			if absf(vehicle.roll.angle) > deg_to_rad(173.5):
				break
		# Change hands from A/D to a local pull, including a short pause.
		await tick(8 if side > 0.0 else 0, Vector3.BACK)
		for i in 36:
			mouse(Vector2(0, -17))
			await tick(1, Vector3.BACK)
		var requested: float = vehicle.aim_pitch
		var bank: float = vehicle.roll.angle
		await tick(240, Vector3.BACK)
		check(requested < deg_to_rad(-40.0) and absf(pitch(body_frame()) - requested) < .01,
			"an inverted pull keeps the commanded descent with a quiet mouse")
		check(absf(bank) > deg_to_rad(170.0) and absf(angle_difference(bank, vehicle.roll.angle)) < .01
			and absf(vehicle.heading) < deg_to_rad(3.0), "the half roll holds without yawing off course")
		check(rig.camera.global_basis.y.dot(body_frame().y) > .999, "camera holds the rolled dive with the pilot")
		for i in 100:
			if vehicle.aim_pitch > deg_to_rad(-3.0):
				break
			mouse(Vector2(0, 17))
			await tick(1, Vector3.BACK)
		await tick(240, Vector3.BACK)
		check(body_frame().y.y > .999 and rig.camera.global_basis.y.y > .999,
			"both axes recover after the pilot returns to level flight")

	await cruise(125.0)
	await tick(28, Vector3(1, 0, 1))
	var bank_before_turn: float = vehicle.roll.angle
	await tick(120, Vector3.BACK, false, 0.0, 1.0)
	check(absf(vehicle.heading) > 1.0 and absf(angle_difference(bank_before_turn, vehicle.roll.angle)) < .15,
		"holding E preserves the deliberate bank during the turn")
	await tick(180, Vector3.BACK)
	check(body_frame().y.y > .999, "steady flight after the turn restores the upright body")


func _check_immediate_pull() -> void:
	for cockpit in [false, true]:
		for kmh: float in [125.0, 350.0]:
			# Exercise a banked pull, a throttle release and both sides of vertical.
			for frames in [42, 52, 60, 65, 72]:
				await cruise(kmh)
				rig.first_person = cockpit
				if frames == 52:
					vehicle.roll.reset(deg_to_rad(25.0))
				rig._update_view(0.0, true)
				for i in frames:
					mouse(Vector2(0, 32))
					await tick(1, Vector3.BACK)
				var label := "%.0f km/h, %d ticks, %s: " % [kmh, frames, "cockpit" if cockpit else "chase"]
				var hull := body_frame()
				var view: Basis = rig.camera.global_basis
				var motion := vehicle.get_real_velocity()
				var speed: float = vehicle.maneuver_speed()
				check(motion.y < 0 and absf(vehicle.aim_pitch - pitch(hull)) > deg_to_rad(35),
					label + "active dive still has substantial steering lead")
				var gliding: bool = frames == 60
				mouse(Vector2(0, -7))
				await tick(1, Vector3.ZERO if gliding else Vector3.BACK)
				check(hull.z.signed_angle_to(body_frame().z, hull.x) > 0.0
					and view.z.signed_angle_to(rig.camera.global_basis.z, view.x) > 0.0,
					label + "first small pull reverses the nose and view on the next tick")
				check(motion.signed_angle_to(vehicle.get_real_velocity(), hull.x) > 0.0,
					label + "the actual path follows the first pull")
				if gliding:
					check(vehicle.maneuver_speed() < speed and vehicle.maneuver_speed() > speed - .5,
						label + "releasing thrust bleeds speed gradually")
				else:
					check(vehicle.maneuver_speed() >= speed - .05, label + "powered pull retains dive speed")

	# Gliding is independent of the 60 km/h roll threshold.
	await cruise(50.0)
	for i in 42:
		mouse(Vector2(0, 32))
		await tick(1, Vector3.BACK)
	var descent := vehicle.get_real_velocity()
	mouse(Vector2(0, -7))
	await tick(1)
	check(descent.y < -5.0 and descent.signed_angle_to(vehicle.get_real_velocity(), Vector3.RIGHT) > 0.0,
		"a slow pull without thrust immediately bends the path upward")
	await tick(180)
	check(vehicle.velocity.is_zero_approx() and body_frame().y.y > .999,
		"gliding still comes to an upright stop")


func _check_loops() -> void:
	for cockpit in [false, true]:
		for kmh: float in [125.0, 250.0, 350.0]:
			await cruise(kmh)
			rig.first_person = cockpit
			rig._update_view(0.0, true)
			var label := "%.0f km/h / %s: " % [kmh, "cockpit" if cockpit else "chase"]
			if kmh == 125.0:
				# At the default cruise setting only a real dive opens the loop.
				for i in 150:
					mouse(Vector2(0, clampf((vehicle.aim_pitch + deg_to_rad(75.0)) * 300.0, 0.0, 35.0)))
					await tick(1, Vector3.BACK)
				check(vehicle.maneuver_speed() * 3.6 > 140.0, label + "dive accelerates before pulling up")
			var direction := -1.0 if kmh == 350.0 and not cockpit else 1.0
			var sweep := 0.0
			var path := 0.0
			var largest_step := 0.0
			var camera_step := 0.0
			var min_speed := INF
			var max_speed := 0.0
			for i in 300:
				var before := body_frame()
				var view: Basis = rig.camera.global_basis
				var motion: Vector3 = vehicle.get_real_velocity()
				mouse(Vector2(0, -32 * direction))
				await tick(1, Vector3.BACK)
				sweep += direction * before.z.signed_angle_to(body_frame().z, Vector3.RIGHT)
				path += direction * motion.signed_angle_to(vehicle.get_real_velocity(), Vector3.RIGHT)
				largest_step = maxf(largest_step, angle(before, body_frame()))
				camera_step = maxf(camera_step, angle(view, rig.camera.global_basis))
				min_speed = minf(min_speed, vehicle.maneuver_speed() * 3.6)
				max_speed = maxf(max_speed, vehicle.maneuver_speed() * 3.6)
				if sweep >= TAU:
					break
			check(sweep >= TAU and absf(path - TAU) < deg_to_rad(3.0),
				label + "both nose and actual trajectory pass both poles and complete a loop")
			check(largest_step < deg_to_rad(3) and camera_step < deg_to_rad(5),
				label + "loop keeps the hull and view continuous")
			check(min_speed > kmh - 3.0 and max_speed > kmh + 8.0 and max_speed <= kmh + 30.1,
				label + "momentum carries through the pull and builds on the way down")
			await tick(240, Vector3.ZERO, true)
			check(body_frame().y.y > .999 and vehicle.velocity.is_zero_approx(), label + "braking restores a level hover")

	await cruise(350.0)
	for i in 270:
		mouse(Vector2(0, clampf((vehicle.aim_pitch + PI / 2.0) * 300.0, 0.0, 40.0)))
		await tick(1, Vector3.BACK)
	check(absf(vehicle.maneuver_speed() * 3.6 - 380.0) < .2 and vehicle.speed_limit_kmh() == 350.0,
		"a long dive reaches 380 km/h without changing the cruise setting")
	var needle := vehicle.assembly.get_node(^"Model/SpeedometerNeedle") as Node3D
	check(absf(needle.rotation.x - Cockpit.speedometer_angle(380.0)) < .005
		and needle.rotation.x < Cockpit.speedometer_angle(350.0) - .3, "the needle tracks speed above cruise")
	for i in 420:
		mouse(Vector2(0, clampf(vehicle.aim_pitch * 300.0, -40.0, 0.0)))
		await tick(1, Vector3.BACK)
	check(absf(vehicle.maneuver_speed() * 3.6 - 350.0) < .2, "excess speed bleeds off in level flight")


func _check_bank_assist() -> void:
	for degrees: float in [-20.0, 0.0, 15.0, 40.0]:
		await cruise(125.0)
		vehicle.aim_pitch = deg_to_rad(degrees)
		await tick(90, Vector3.BACK)
		await tick(28, Vector3(1, 0, 1))
		await tick(12, Vector3.BACK)
		check(absf(vehicle.roll.angle) > 0.9, "bank waits for the pilot to start a manoeuvre")
		for i in 240:
			mouse(Vector2(0.5 if i % 2 else -0.5, 0))
			await tick(1, Vector3.BACK)
		check(absf(vehicle.roll.angle) < .01 and absf(pitch(body_frame()) - deg_to_rad(degrees)) < .01,
			"straight flight recentres bank despite mouse jitter while keeping %.0f° pitch" % degrees)
	await cruise(75.0)
	for i in 420:
		mouse(Vector2(0, 35))
		await tick(1, Vector3.BACK)
	check(body_frame().y.y < -0.5, "a slow outside loop reaches its inverted climb limit")
	await tick(300, Vector3.BACK)
	check(body_frame().y.y > 0.5, "release after a slow outside loop cannot leave the pilot inverted")


func _check_heading_turns() -> void:
	for kmh: float in [0.0, 125.0, 350.0]:
		for side: float in [-1.0, 1.0]:
			if kmh == 0.0:
				place()
			else:
				await cruise(kmh)
			var command := Vector3.BACK if kmh > 0.0 else Vector3.ZERO
			var label := "%s at %.0f km/h: " % ["Q" if side < 0.0 else "E", kmh]
			var start: Vector3 = vehicle.focus_position()
			var arc := 0.0
			var min_step := INF
			var max_step := 0.0
			var max_camera_step := 0.0
			var min_up := 1.0
			# Sum the signed motion of the actual nose across the ±PI seam.
			# The second lap catches hidden stops at the original heading.
			for i in 1800:
				var before := body_frame()
				var camera_before: Basis = rig.camera.global_basis
				await tick(1, command, false, 0.0, side)
				var after := body_frame()
				var step := -side * before.z.signed_angle_to(after.z, Vector3.UP)
				arc += step
				if i >= 45:
					min_step = minf(min_step, step)
					max_step = maxf(max_step, step)
				max_camera_step = maxf(max_camera_step, angle(camera_before, rig.camera.global_basis))
				min_up = minf(min_up, after.y.y)
				if arc >= TAU * 2.0:
					break
			check(arc >= TAU * 2.0 and min_step > 0.0, label + "two uninterrupted heading turns in the requested direction")
			check(max_step < deg_to_rad(3.0) and max_step < min_step * 1.25, label + "steady yaw through heading wrap")
			check(min_up > 0.0 and max_camera_step < deg_to_rad(7.0), label + "turn and camera bank remain continuous")
			if kmh == 0.0:
				check(vehicle.focus_position().distance_to(start) < .02, label + "turning in place preserves the pivot")
			else:
				check(min_up < .99 and absf(vehicle.focus_position().y - start.y) < .02, label + "powered turns bank without altitude drift")
			await tick(180, command)
			check(body_frame().y.y > .999 and rig.camera.global_basis.y.y > .999
				and body_frame().z.dot(Vector3.BACK) > .97, label + "release settles upright on the completed course")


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
	await tick(360, Vector3.ZERO, true)
	check(body_frame().y.dot(Vector3.UP) > .999, "braking a combined manoeuvre to a hover restores level flight")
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
		check(body_frame().y.dot(Vector3.UP) > .999 and max_step < deg_to_rad(4.0),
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
	check(vehicle.velocity.y > 3.0 and Vector2(vehicle.velocity.x, vehicle.velocity.z).length() < .01, "height thrusters work while level")
	check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "vertical thrusters do not require nose tilt")
	for side: float in [-1.0, 1.0]:
		place()
		var pivot: Vector3 = vehicle.focus_position()
		await tick(60, Vector3.ZERO, false, 0.0, side)
		check(-vehicle.heading * side > deg_to_rad(10.0) and vehicle.focus_position().distance_to(pivot) < .02,
			"Q/E turn the hovering speeder in place without moving its pivot")
		await tick(120)
		var right := Basis(Vector3.UP, vehicle.heading).x
		await tick(45, Vector3.RIGHT * side)
		check(vehicle.velocity.normalized().dot(right) * side > .999,
			"A/D strafe relative to the new heading without gaining altitude")
		await tick(180)
		check(vehicle.velocity.length() < .01 and body_frame().y.y > .999, "released strafe settles into upright hover")
	place()
	for i in 60:
		mouse(Vector2(0, -8))
		await tick(1, Vector3(0, 0, 1))
	check(pitch(vehicle._flight_frame) > deg_to_rad(25) and vehicle.velocity.y > 1.0, "active vertical steering produces a deliberate powered climb")
	await tick(600, Vector3(0, 0, 1))
	check(pitch(vehicle._flight_frame) > deg_to_rad(25.0), "a powered climb holds pitch when mouse input pauses")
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


func _check_speedometer() -> void:
	place()
	var needle := vehicle.assembly.get_node_or_null(^"Model/SpeedometerNeedle") as Node3D
	check(needle != null, "speedometer hand exists on the playable model")
	if needle == null:
		return
	vehicle.speed_limit_index = Vehicle.SPEED_LIMITS_KMH.find(125)
	await tick(3)
	var zero := Cockpit.speedometer_angle(0.0)
	var full := Cockpit.speedometer_angle(350.0)
	check(absf(needle.rotation.x - zero) < .005, "speedometer reads zero with a nonzero selected limit")
	await tick(120, Vector3(0, 0, 1))
	check(absf(needle.rotation.x - Cockpit.speedometer_angle(125.0)) < .005
		and absf(needle.rotation.x - lerpf(zero, full, 125.0 / 350.0)) < .005, "125 km/h gives proportional needle deflection")
	vehicle.adjust_speed_limit(100.0)
	await tick(180, Vector3(0, 0, 1))
	check(absf(needle.rotation.x - full) < .005 and absf(full - zero) > PI, "350 km/h reaches the last numbered mark")
	await tick(30, Vector3.ZERO, true)
	var braking_kmh: float = vehicle.maneuver_speed() * 3.6
	check(braking_kmh > 0.0 and braking_kmh < 350.0
		and absf(needle.rotation.x - Cockpit.speedometer_angle(braking_kmh)) < .005, "needle follows actual speed during braking")
	await tick(150, Vector3.ZERO, true)
	check(absf(needle.rotation.x - zero) < .005, "braking to a halt returns the needle to zero")
	await tick(90, Vector3(0, 0, -1))
	check(absf(vehicle.velocity.z * 3.6 - 18.0) < .1 and absf(needle.rotation.x - Cockpit.speedometer_angle(18.0)) < .005,
		"reverse reaches 18 km/h and the needle shows its magnitude")


func _check_camera() -> void:
	await cruise(125.0)
	await tick(46, Vector3(0, 0, 1), false, 1.0)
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
		var dt := 1.0 / float(fps)
		await tick(fps / 2, Vector3.ZERO, true, 0.0, 0.0, dt)
		pitches.append(pitch(vehicle._flight_frame))
		check(vehicle.cockpit_transform().basis.y.y > .25, "hover pitch remains upright at %d Hz" % fps)
		await tick(fps * 5, Vector3.ZERO, true, 0.0, 0.0, dt)
		check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "released hover settles at %d Hz" % fps)
		check(absf(rig.camera.global_basis.x.y) < .001, "chase horizon stays level at %d Hz" % fps)
		place()
		vehicle.speed_limit_index = Vehicle.SPEED_LIMITS_KMH.find(125)
		vehicle.velocity = Vector3(0, 0, -125.0 / 3.6)
		await tick(3, Vector3(0, 0, 1), false, 0.0, 0.0, dt)
		await tick(fps / 2, Vector3(0, 0, 1), false, 1.0, 0.0, dt)
		banks.append(vehicle.roll.angle + vehicle._visual_bank)
		check(vehicle.roll.angle < -1.0, "powered roll underway after half a second at %d Hz" % fps)
		await tick(fps * 2, Vector3(0, 0, 1), false, 0.0, 0.0, dt)
		check(body_frame().y.y > .999 and rig.camera.global_basis.y.y > .999, "roll and camera settle at %d Hz" % fps)
	check(absf(banks[0] - banks[1]) < .03 and absf(banks[1] - banks[2]) < .03, "bank response is consistent at 30/60/144 Hz")
	check(absf(pitches[0] - pitches[1]) < .02 and absf(pitches[1] - pitches[2]) < .02, "pitch response is consistent at 30/60/144 Hz")
	Engine.physics_ticks_per_second = 600
