extends SceneTree
## Native mouse-wheel speed integration check, including full-speed swept collision.
## macOS: GODOT --path . --position -2500,-2500 --script res://speeder/tools/speed_check.gd -- --scene=speeder --hud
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

func wheel(up: bool, factor := 1.0, pressed := true) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
	event.factor = factor
	event.pressed = pressed
	Input.parse_input_event(event)
	await process_frame

func tick(frames: int, command := Vector3.ZERO, brake := false) -> void:
	for i in frames:
		await physics_frame
		vehicle.advance(DT, command, brake)

func place() -> void:
	vehicle.state = Vehicle.State.Flight
	vehicle.pilot.hide_pilot()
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

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("SPEED CHECK requires a native display for captured mouse input")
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
	Sim.shot_mode = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "native mouse capture available")
	check(is_equal_approx(vehicle.speed_limit_kmh(), 125.0), "new flight defaults to 125 km/h")
	var berth: Vector3 = vehicle.global_position
	await wheel(true)
	check(is_equal_approx(vehicle.speed_limit_kmh(), 150.0), "wheel up increases parked speed limit")
	check(vehicle.state == Vehicle.State.Docked and vehicle.global_position.is_equal_approx(berth), "scrolling parked ship does not launch it")
	await wheel(false)
	check(is_equal_approx(vehicle.speed_limit_kmh(), 125.0), "wheel down decreases speed limit")
	await wheel(true, 1.0, false)
	check(is_equal_approx(vehicle.speed_limit_kmh(), 125.0), "wheel release does not change limit")
	await wheel(true, .5)
	check(is_equal_approx(vehicle.speed_limit_kmh(), 125.0), "fractional wheel input waits for full notch")
	await wheel(true, .5)
	check(is_equal_approx(vehicle.speed_limit_kmh(), 150.0), "fractional wheel input accumulates")
	await wheel(true, 100.0)
	check(is_equal_approx(vehicle.speed_limit_kmh(), 350.0), "upper wheel bound is 350 km/h")
	await wheel(false)
	check(is_equal_approx(vehicle.speed_limit_kmh(), 325.0), "overscroll at upper bound creates no scroll debt")
	await wheel(false, 100.0)
	check(is_equal_approx(vehicle.speed_limit_kmh(), 5.0), "lower wheel bound is 5 km/h")
	await wheel(true)
	check(is_equal_approx(vehicle.speed_limit_kmh(), 10.0), "overscroll at lower bound creates no scroll debt")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await wheel(true)
	check(is_equal_approx(vehicle.speed_limit_kmh(), 10.0), "released cursor cannot change flight limit")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	paused = true
	await wheel(true)
	paused = false
	check(is_equal_approx(vehicle.speed_limit_kmh(), 10.0), "paused game cannot change flight limit")
	vehicle.inspection = true
	await wheel(true)
	vehicle.inspection = false
	check(is_equal_approx(vehicle.speed_limit_kmh(), 10.0), "inspection mode does not change vehicle speed limit")
	Sim.shot_mode = true
	await wheel(true)
	Sim.shot_mode = false
	check(is_equal_approx(vehicle.speed_limit_kmh(), 10.0), "frozen capture mode ignores flight speed input")
	vehicle.interact()
	check(vehicle.is_walking(), "test exits to walking mode")
	await wheel(true)
	check(is_equal_approx(vehicle.speed_limit_kmh(), 10.0), "on-foot wheel does not alter parked speed limit")
	vehicle.interact()
	check(vehicle.state == Vehicle.State.Docked and is_equal_approx(vehicle.speed_limit_kmh(), 10.0), "re-entry retains chosen limit")
	vehicle.reset_at_dock()
	check(is_equal_approx(vehicle.speed_limit_kmh(), 10.0), "reset retains chosen limit")
	place()
	await wheel(true, 100.0)
	await tick(60)
	check(vehicle.velocity.is_zero_approx(), "scrolling during hover does not add thrust")
	await tick(480, Vector3(0, 0, 1))
	check(absf(vehicle.velocity.length() * 3.6 - 350.0) < .1, "forward thrust reaches 350 km/h")
	var before: Vector3 = vehicle.velocity
	await wheel(false, 100.0)
	check(vehicle.velocity.is_equal_approx(before), "lowering limit does not snap velocity")
	await tick(1, Vector3(0, 0, 1))
	check(vehicle.velocity.length() < before.length() and vehicle.velocity.length() > vehicle.speed_limit(), "lower limit begins smooth automatic deceleration")
	await tick(240, Vector3(0, 0, 1))
	check(absf(vehicle.velocity.length() * 3.6 - 5.0) < .1, "continued W settles to 5 km/h minimum")
	check(vehicle.velocity.length() < Vehicle.DOCK_SPEED, "minimum cruise is slow enough for docking")
	place()
	await tick(360, Vector3(1, 1, 1))
	check(vehicle.velocity.length() <= vehicle.speed_limit() + .01, "combined movement respects selected low cap")
	await wheel(true, 100.0)
	await tick(480, Vector3(1, 1, 1))
	check(vehicle.velocity.length() <= Vehicle.MAX_SPEED + .01, "combined movement cannot exceed 350 km/h")
	await tick(120, Vector3.ZERO, true)
	check(vehicle.velocity.is_zero_approx(), "Space brake stops top-speed flight")
	place()
	vehicle.velocity = Vector3(0, 0, -Vehicle.MAX_SPEED)
	var wall := StaticBody3D.new()
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(10, 10, .1)
	shape_node.shape = shape
	wall.add_child(shape_node)
	main.add_child(wall)
	wall.global_position = Vector3(0, 1000, -10)
	await physics_frame
	await physics_frame
	await tick(30, Vector3(0, 0, 1))
	check(vehicle.global_position.z > -7.0 and vehicle.global_position.z < -5.0, "350 km/h hull sweep stops at thin wall")
	check(vehicle.get_real_velocity().length() < .1 and vehicle.get_slide_collision_count() > 0, "thin-wall contact stops actual forward movement")
	rig.hud.visible = true
	rig._update_hud()
	check(rig.hud._telemetry.text.begins_with("0 km/h"), "HUD shows actual zero speed while blocked at full thrust")
	check(rig.hud._telemetry.text.contains("350"), "HUD displays selected 350 km/h limit")
	check(rig.hud._keys.text.contains("Mausrad"), "HUD explains mouse-wheel adjustment")
	wall.queue_free()
	await process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("SPEED LIMIT CHECKS ", checks, " / FAILURES ", failures.size())
	for failure in failures:
		print("FAILED: ", failure)
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
