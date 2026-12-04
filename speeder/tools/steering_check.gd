extends SceneTree
## Native integration checks for speed-dependent horizontal steering stiffness.
## macOS: GODOT --path . --position -2500,-2500 --script res://speeder/tools/steering_check.gd -- --scene=speeder --hud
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

func place() -> void:
	rig.end_free_look()
	rig.first_person = false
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

func tick(frames: int, command := Vector3(0, 0, 1), dt := DT) -> void:
	for i in frames:
		await physics_frame
		vehicle.advance(dt, command, false)
		rig._update_view(dt)

func cruise(kmh: float, pitch := 0.0, bank := 0.0, cockpit := false) -> void:
	place()
	vehicle.speed_limit_index = Vehicle.SPEED_LIMITS_KMH.find(int(kmh))
	vehicle.velocity = Vector3(0, 0, -kmh / 3.6)
	await tick(3)
	vehicle.aim_pitch = pitch
	vehicle._visual_pitch = -pitch
	vehicle._flight_frame = vehicle.aim_basis()
	vehicle.velocity = -vehicle._flight_frame.z * kmh / 3.6
	vehicle.roll.reset(bank)
	vehicle._update_visual(0.0)
	rig.first_person = cockpit
	rig._update_view(0.0, true)

func mouse(relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = relative
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	await process_frame

func button(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	await process_frame

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("STEERING CHECK requires native mouse capture")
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
	await _check_response_curve()
	await _check_turns_and_lead()
	await _check_frame_rates()
	Sim.shot_mode = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _check_view_axes()
	await _check_free_look()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("STEERING CHECKS ", checks, " / FAILURES ", failures.size())
	for failure in failures:
		print("FAILED: ", failure)
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

func _check_response_curve() -> void:
	var responses: Array[float] = []
	for kmh in [125.0, 250.0, 350.0]:
		await cruise(kmh)
		check(absf(vehicle.maneuver_speed() * 3.6 - kmh) < .15, "real movement reaches %.0f km/h for swipe comparison" % kmh)
		var before: Basis = vehicle.aim_basis()
		vehicle.steer_mouse(Vector2(100, 0))
		responses.append(angle(before, vehicle.aim_basis()))
	check(responses[0] > responses[1] * 1.3 and responses[1] > responses[2] * 1.3, "identical swipes steer less at125/250/350 " + str(responses))
	var slope_a := log(responses[0] / responses[1]) / 125.0
	var slope_b := log(responses[1] / responses[2]) / 100.0
	check(slope_a > .003 and absf(slope_a - slope_b) < .0003, "horizontal response decreases exponentially with actual speed")
	await cruise(250.0)
	var before: Basis = vehicle.aim_basis()
	vehicle.steer_mouse(Vector2(0, -100))
	var pitch_at_250 := angle(before, vehicle.aim_basis())
	await cruise(350.0)
	before = vehicle.aim_basis()
	vehicle.steer_mouse(Vector2(0, -100))
	check(absf(angle(before, vehicle.aim_basis()) - pitch_at_250) < .001, "vertical mouse response retains its approved high-speed tuning")
	await cruise(350.0)
	before = vehicle.aim_basis()
	vehicle.steer_mouse(Vector2(200, 0))
	var batch: Basis = vehicle.aim_basis()
	await cruise(350.0)
	for i in 100:
		vehicle.steer_mouse(Vector2(2, 0))
	check(angle(batch, vehicle.aim_basis()) < .001, "small swipes do not depend on mouse event batching")
	place()
	vehicle.adjust_speed_limit(100.0)
	vehicle.steer_mouse(Vector2(100, 0))
	check(angle(Basis.IDENTITY, vehicle.aim_basis()) > responses[2] * 1.5, "selected350 limit does not impose high-speed stiffness while parked")
	print("STEERING SWIPE radians at125/250/350=", responses)

func _check_turns_and_lead() -> void:
	var rates: Array[float] = []
	var radii: Array[float] = []
	for kmh in [125.0, 250.0, 350.0]:
		await cruise(kmh)
		var swept := 0.0
		var max_lead := 0.0
		var max_bank := 0.0
		for i in 45:
			var before: Basis = vehicle._flight_frame
			vehicle.steer_mouse(Vector2(3000, 0))
			max_lead = maxf(max_lead, angle(vehicle._flight_frame, vehicle.aim_basis()))
			await tick(1)
			swept += angle(before, vehicle._flight_frame)
			max_bank = maxf(max_bank, absf(vehicle._visual_bank))
		var rate := swept / (45.0 * DT)
		rates.append(rate)
		radii.append(vehicle.maneuver_speed() / rate)
		check(max_lead < deg_to_rad(41.0), "%.0f km/h rapid swipes cannot queue an unlimited turn" % kmh)
		check(max_bank > .01, "%.0f km/h physical curve has visible banking" % kmh)
		if kmh == 350.0:
			check(max_lead < deg_to_rad(17.0), "350 km/h target and chase view stay close to the nose")
		var before_reversal: Basis = vehicle._flight_frame
		vehicle.steer_mouse(Vector2(-3000, 0))
		check((-vehicle.aim_basis().z).dot(before_reversal.x) < .01, "%.0f km/h opposite swipe immediately cancels the pending right turn" % kmh)
		vehicle.steer_mouse(Vector2(-3000, 0))
		check((-vehicle.aim_basis().z).dot(before_reversal.x) < -.05, "%.0f km/h continued opposite swipe steers left without queued right input" % kmh)
		var released_target: Basis = vehicle.aim_basis()
		await tick(240)
		check(angle(released_target, vehicle.aim_basis()) < .001, "%.0f km/h stopped mouse input adds no hidden steering" % kmh)
		check(angle(vehicle._flight_frame, released_target) < .01, "%.0f km/h released steering settles promptly" % kmh)
	check(rates[0] > rates[1] * 1.3 and rates[1] > rates[2] * 1.2, "physical left/right turns become slower with speed " + str(rates))
	check(radii[0] < radii[1] * .6 and radii[1] < radii[2] * .7, "high-speed flight produces substantially wider real curves " + str(radii))
	await cruise(125.0)
	for i in 4:
		vehicle.steer_mouse(Vector2(3000, 0))
	check(angle(vehicle._flight_frame, vehicle.aim_basis()) > deg_to_rad(25.0), "125 km/h establishes a larger target lead for acceleration check")
	vehicle.adjust_speed_limit(100.0)
	vehicle.velocity = -vehicle._flight_frame.z * Vehicle.MAX_SPEED
	await tick(3)
	check(vehicle.maneuver_speed() * 3.6 > 345.0, "acceleration check reaches actual top speed without a new mouse event")
	check(angle(vehicle._flight_frame, vehicle.aim_basis()) < deg_to_rad(16.0), "target lead shrinks with rising speed even without another mouse event")
	print("STEERING body rates=", rates, " radii=", radii)

func _check_frame_rates() -> void:
	var sweeps: Array[float] = []
	for fps in [30, 60, 144]:
		await cruise(350.0)
		var swept := 0.0
		for i in fps * 2:
			var before: Basis = vehicle._flight_frame
			vehicle.steer_mouse(Vector2(1800.0 / float(fps), 0))
			await tick(1, Vector3(0, 0, 1), 1.0 / float(fps))
			swept += angle(before, vehicle._flight_frame)
		check(swept > .2 and swept < .8, "350 km/h steering remains effective and restrained at%d Hz" % fps)
		sweeps.append(swept)
	check(sweeps.max() - sweeps.min() < .03, "steering turn distance is consistent across30/60/144 Hz " + str(sweeps))

func _check_view_axes() -> void:
	for cockpit in [false, true]:
		for pitch in [0.0, PI / 2.0]:
			for bank in [-PI / 2.0, -PI / 4.0, PI / 4.0, PI / 2.0]:
				for horizontal in [false, true]:
					await cruise(350.0, pitch, bank, cockpit)
					var view: Basis = rig.camera.global_basis
					var before: Vector3 = -vehicle.aim_basis().z
					await mouse(Vector2(30, 0) if horizontal else Vector2(0, -30))
					var change: Vector3 = -vehicle.aim_basis().z - before
					var along := change.dot(view.x if horizontal else view.y)
					var across := absf(change.dot(view.y if horizontal else view.x))
					check(along > .007 and across < .001, "350 km/h screen axis stays correct, cockpit%s pitch%.0f bank%.0f horizontal%s (along%.5f across%.5f capture%s blocked%s)" % [cockpit, rad_to_deg(pitch), rad_to_deg(bank), horizontal, along, across, Input.mouse_mode, rig._rmb_blocked])

func _check_free_look() -> void:
	for cockpit in [false, true]:
		var offsets: Array[float] = []
		for kmh in [125.0, 350.0]:
			await cruise(kmh, 0.0, 0.0, cockpit)
			var before: Basis = vehicle.aim_basis()
			await button(true)
			await mouse(Vector2(300, 0))
			offsets.append(absf(rig._look_yaw))
			check(rig.free_look and angle(before, vehicle.aim_basis()) < .001, "RMB bypasses flight steering at%.0f km/h, cockpit%s" % [kmh, cockpit])
			await button(false)
			await tick(180)
			check(angle(before, vehicle.aim_basis()) < .001 and absf(rig._look_yaw) < .001, "free-look return leaves the same flight heading (angle%.5f offset%.5f)" % [angle(before, vehicle.aim_basis()), rig._look_yaw])
		check(absf(offsets[0] - offsets[1]) < .001 and offsets[1] > .6, "free-look sensitivity is independent of flight stiffness")
