extends SceneTree
## Native regression: bank-following chase camera and held-RMB free look in both views.
## macOS: GODOT --path . --position -2500,-2500 --script res://speeder/tools/lookaround_check.gd -- --scene=speeder --hud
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

func input(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	await process_frame

func mouse_button(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = pressed
	await input(event)

func mouse_move(relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = relative
	await input(event)

func key(code: int, pressed := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	await input(event)

func tick(frames: int, command := Vector3.ZERO, roll_axis := 0.0) -> void:
	for i in frames:
		await physics_frame
		vehicle.advance(DT, command, false, roll_axis)
		rig._update_view(DT)

func place(cockpit := false, bank := 0.0) -> void:
	rig.end_free_look()
	rig.first_person = cockpit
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
	vehicle.roll.reset(bank)
	vehicle.reset_attitude()
	rig._update_view(0.0, true)

# Bank/cockpit steering checks fly at real measured speed; hover has separate
# stabilisation tests and intentionally no longer supports stationary full rolls.
func cruise(cockpit := false, bank := 0.0) -> void:
	place(cockpit)
	vehicle.velocity = -vehicle.aim_basis().z * Vehicle.MAX_SPEED
	vehicle.advance(DT, Vector3(0, 0, 1), false)
	vehicle.roll.reset(bank)
	vehicle._update_visual(0.0)
	rig._update_view(0.0, true)

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("LOOKAROUND CHECK requires native mouse capture")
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
	await _check_bank_follow()
	Sim.shot_mode = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "native mouse capture available")
	for cockpit in [false, true]:
		await _check_free_look(cockpit)
	await _check_input_guards()
	await _check_rolled_steering()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("LOOKAROUND CHECKS ", checks, " / FAILURES ", failures.size())
	for failure in failures:
		print("FAILED: ", failure)
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

func _check_bank_follow() -> void:
	cruise()
	var original: Basis = rig.camera.global_basis
	vehicle.roll.reset(deg_to_rad(43))
	vehicle._update_visual(0.0)
	rig._update_view(DT)
	check(angle(rig.camera.global_basis, original) < .002, "chase stays steady below 45-degree bank threshold")
	vehicle.roll.reset(deg_to_rad(47))
	vehicle._update_visual(0.0)
	rig._update_view(DT)
	check(angle(rig.camera.global_basis, original) > .005, "chase starts following above 45 degrees")
	await tick(240, Vector3(0, 0, 1))
	check(rig.camera.global_basis.y.dot(vehicle.cockpit_transform().basis.y) > .999, "held bank settles to ship's upper side")
	for fps in [30, 60, 144]:
		for direction in [-1.0, 1.0]:
			cruise()
			var dt := 1.0 / float(fps)
			var min_top_dot := 1.0
			var max_step := 0.0
			var max_forward_error := 0.0
			var previous: Basis = rig.camera.global_basis
			var swept := 0.0
			for i in fps * 9:
				await physics_frame
				var before: float = vehicle.roll.angle
				vehicle.advance(dt, Vector3(0, 0, 1), false, direction)
				swept += wrapf(vehicle.roll.angle - before, -PI, PI)
				rig._update_view(dt)
				min_top_dot = minf(min_top_dot, rig.camera.global_basis.y.dot(vehicle.cockpit_transform().basis.y))
				max_step = maxf(max_step, angle(previous, rig.camera.global_basis))
				max_forward_error = maxf(max_forward_error, rig.camera.global_basis.z.distance_to(vehicle.aim_basis().z))
				previous = rig.camera.global_basis
			var label := "roll %.0f at %d Hz" % [direction, fps]
			check(absf(swept) > TAU * 2.0, label + ": spans repeated complete turns")
			check(min_top_dot > .45, label + ": chase never flips to underside")
			check(max_step < .35, label + ": camera bank remains continuous through angle wrap")
			check(max_forward_error < .001, label + ": banking preserves forward aim")
			await tick(240, Vector3(0, 0, 1))
			check(rig.camera.global_basis.y.dot(vehicle.cockpit_transform().basis.y) > .999, label + ": camera settles after roll stops")

func _check_free_look(cockpit: bool) -> void:
	cruise(cockpit)
	var label := "cockpit" if cockpit else "chase"
	var aim: Basis = vehicle.aim_basis()
	var before_view: Transform3D = rig.camera.global_transform
	await mouse_button(true)
	check(rig.free_look, label + ": held RMB enters free look")
	check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, label + ": RMB preserves captured cursor")
	await mouse_move(Vector2(350, -120))
	rig._update_view(DT)
	check(angle(vehicle.aim_basis(), aim) < .001, label + ": looking around never steers the craft")
	check(angle(rig.camera.global_basis, before_view.basis) > .2, label + ": mouse rotates view while held")
	if cockpit:
		check(rig.camera.global_position.distance_to(vehicle.cockpit_transform().origin) < .001, "cockpit free look keeps the eye fixed")
	else:
		check(rig.camera.global_position.distance_to(before_view.origin) > 1.0, "chase free look orbits around the speeder")
		check(rig.camera.unproject_position(vehicle.focus_position()).distance_to(root.get_visible_rect().size * .5) < 1.0, "chase free look keeps the speeder framed")
	await key(KEY_W, true)
	var start := vehicle.global_position
	for i in 60:
		await physics_frame
		vehicle._physics_process(DT)
		rig._update_view(DT)
	check(vehicle.global_position.distance_to(start) > 10.0 and vehicle.velocity.length() > 25.0, label + ": W thrust continues while looking around")
	check(angle(vehicle.aim_basis(), aim) < .001, label + ": flight direction remains unchanged during free look")
	var bank_before: float = vehicle.roll.angle
	await key(KEY_D, true)
	for i in 45:
		await physics_frame
		vehicle._physics_process(DT)
		rig._update_view(DT)
	await key(KEY_D, false)
	await key(KEY_W, false)
	check(absf(wrapf(vehicle.roll.angle - bank_before, -PI, PI)) > .5, label + ": keyboard roll continues during free look")
	check(angle(vehicle.aim_basis(), aim) < .001, label + ": rolling while looking around does not alter flight aim")
	var view_at_release: Basis = rig.camera.global_basis
	await mouse_button(false)
	check(not rig.free_look, label + ": releasing RMB ends free look")
	check(angle(vehicle.aim_basis(), aim) < .001, label + ": release does not transfer view direction into steering")
	rig._update_view(DT)
	check(angle(rig.camera.global_basis, view_at_release) < .35, label + ": return starts smoothly without view snap")
	await tick(180, Vector3(0, 0, 1))
	var centered: Basis = vehicle.cockpit_transform().basis if cockpit else vehicle.aim_basis() * Basis(Vector3.BACK, rig._chase_roll.angle)
	check(angle(rig.camera.global_basis, centered) < .005, label + ": release returns to normal forward view")
	check(angle(vehicle.aim_basis(), aim) < .001, label + ": recentering never changes aim")
	await mouse_move(Vector2(25, 0))
	check(angle(vehicle.aim_basis(), aim) > .005, label + ": normal mouse steering resumes after release")

func _check_input_guards() -> void:
	place()
	await mouse_button(true)
	await mouse_move(Vector2(100, 0))
	await key(KEY_TAB)
	await key(KEY_TAB, false)
	check(not rig.free_look and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Tab cancels free look and releases cursor")
	await mouse_button(false)
	await mouse_button(true)
	check(not rig.free_look and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "RMB with released cursor does not unexpectedly capture or steer")
	await mouse_button(false)
	await key(KEY_TAB)
	await key(KEY_TAB, false)
	check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Tab recaptures for flight")
	await mouse_button(true)
	paused = true
	await process_frame
	paused = false
	check(not rig.free_look, "opening a paused menu cancels free look")
	await mouse_button(false)
	await mouse_button(true)
	var aim_before_focus: Basis = vehicle.aim_basis()
	rig.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not rig.free_look, "application focus loss cancels free look")
	await mouse_move(Vector2(100, 0))
	check(angle(vehicle.aim_basis(), aim_before_focus) < .001, "held RMB after focus loss cannot suddenly steer")
	await mouse_button(false)
	await mouse_button(true)
	check(rig.free_look, "fresh RMB press works after focus-loss cancellation")
	await key(KEY_V)
	await key(KEY_V, false)
	check(not rig.free_look, "view-mode switch cancels held free look")
	await mouse_button(false)
	await mouse_button(true)
	await key(KEY_R)
	await key(KEY_R, false)
	check(not rig.free_look, "reset cancels free look")
	await mouse_button(false)
	vehicle._update_visual(0.0)
	vehicle.interact()
	rig._update_view(DT)
	check(vehicle.is_walking() and not rig.free_look, "exiting leaves free look inactive")
	await mouse_button(true)
	check(not rig.free_look, "walking does not start flight free look")
	await mouse_button(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	place()
	Sim.shot_mode = true
	await mouse_button(true)
	check(not rig.free_look, "capture helper mode ignores RMB")
	await mouse_button(false)
	Sim.shot_mode = false

func _check_rolled_steering() -> void:
	for bank in [PI / 2.0, PI, -PI / 2.0]:
		for horizontal in [true, false]:
			cruise(false, bank)
			var view: Basis = rig.camera.global_basis
			await mouse_move(Vector2(30, 0) if horizontal else Vector2(0, -30))
			var direction: Vector3 = -vehicle.aim_basis().z
			var along := direction.dot(view.x if horizontal else view.y)
			var across := absf(direction.dot(view.y if horizontal else view.x))
			check(along > .007 and across < .002, "rolled chase mouse remains screen-relative at %.0f degrees" % rad_to_deg(bank))
