extends SceneTree
## Native-display integration check; --headless cannot capture the mouse.
## macOS: run from the repository root with the project's Godot 4.7.2 executable:
## godot --path . --script res://speeder/tools/flight_check.gd -- --scene=speeder --cam=0,8,15,0,-15 --no-hud
## On macOS, --position -2500,-2500 keeps the temporary test window offscreen.
## Windows: use the hidden-desktop runner required by AGENTS.md.
## This instantiates the actual main scene and exercises its real input and collision paths.
## --cam isolates controller tests from the interactive follow camera; camera framing is reviewed separately.

const Sim = preload("res://scripts/sim.gd")
const Vehicle = preload("res://speeder/actors/vehicle.gd")
const Dock = preload("res://speeder/actors/dock.gd")
const DT := 1.0 / 60.0
var main: Node
var vehicle: CharacterBody3D
var pilot: Node3D
var dock: Node3D
var failures: PackedStringArray = []
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		print("FAIL: ", label)
	else:
		print("PASS: ", label)

func tick(frames: int, command := Vector3.ZERO, brake := false) -> void:
	for i in frames:
		await physics_frame
		vehicle.advance(DT, command, brake)

func place_flight(at: Vector3, yaw := PI / 2.0) -> void:
	vehicle.state = Vehicle.State.Flight
	vehicle.global_position = at
	vehicle.heading = yaw
	vehicle.aim_yaw = yaw
	vehicle.aim_pitch = 0.0
	vehicle.rotation = Vector3(0.0, yaw - PI / 2.0, 0.0)
	vehicle.velocity = Vector3.ZERO
	dock.set_berthed(false)

func key(code: int, pressed: bool, echo := false) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	e.echo = echo
	Input.parse_input_event(e)
	await process_frame

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("SPEEDER CHECK requires a native display: headless does not capture mouse input.")
		quit(2)
		return
	if not OS.get_cmdline_user_args().has("--cam=0,8,15,0,-15"):
		printerr("SPEEDER CHECK requires --cam=0,8,15,0,-15 after -- to isolate vehicle control from the follow camera.")
		quit(2)
		return
	# Keep normal 1/60 s physics steps while advancing ten times faster in wall time.
	Engine.physics_ticks_per_second = 600
	Engine.time_scale = 10.0
	Engine.max_fps = 600
	Sim.shot_mode = true
	Sim.frozen = true
	Sim.scene = "speeder"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	vehicle = get_first_node_in_group("speeder_vehicle")
	dock = get_first_node_in_group("speeder_dock")
	if vehicle == null or dock == null:
		print("FAIL: scene actors missing")
		quit(1)
		return
	vehicle.set_physics_process(false)
	check(is_equal_approx(vehicle.get_physics_process_delta_time(), DT), "accelerated test retains normal physics step")
	pilot = vehicle.pilot
	check(vehicle.state == Vehicle.State.Docked, "starts docked")
	check(vehicle.global_position.is_equal_approx(Dock.BERTH), "exact initial berth")
	check(vehicle.driver.visible and not pilot.visible, "driver shown, walker hidden")
	check(vehicle.driver.global_basis.get_scale().is_equal_approx(Vector3.ONE), "driver scale remains 1")
	check(vehicle.assembly.get_node("Model").global_basis.get_scale().is_equal_approx(Vector3.ONE * 0.8), "vehicle model scale remains .8")
	check(dock.berthed and not dock.gate.visible and dock.gate_body.collision_layer == 0, "docked gate open without collider")
	check(pilot.walker.collision_layer == 0, "hidden walker no collision")

	vehicle.interact()
	check(vehicle.is_walking() and not vehicle.driver.visible and pilot.visible, "F exit swaps visibility")
	check(pilot.walker.global_position.is_equal_approx(Dock.EXIT), "exit feet on platform")
	check(pilot.walker.collision_layer == 2 and pilot.walker.collision_mask == 5, "walking collides with world and hull")
	check(pilot.walker.rig.global_basis.get_scale().is_equal_approx(Vector3.ONE), "walking detective same full scale")
	pilot.walker.global_position = Dock.EXIT + Vector3(0, 0, 3)
	vehicle.interact()
	check(vehicle.is_walking(), "distant walker cannot enter")
	pilot.walker.global_position = Dock.EXIT
	vehicle.interact()
	check(vehicle.state == Vehicle.State.Docked and vehicle.driver.visible and not pilot.visible, "F enter restores seated driver")
	check(pilot.walker.collision_layer == 0 and not pilot.walker.is_physics_processing(), "enter disables walker physics and collisions")

	# Actual unhandled keyboard path: echoed/held Space must not undock.
	Sim.shot_mode = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "native window supports captured input state")
	vehicle.reset_at_dock()
	await key(KEY_SPACE, true, true)
	check(vehicle.state == Vehicle.State.Docked, "Space echo cannot undock")
	await key(KEY_SPACE, false)
	await key(KEY_SPACE, true)
	check(vehicle.state == Vehicle.State.Undocking, "fresh Space begins undock")
	check(not dock.berthed and dock.gate.visible and dock.gate_body.collision_layer == 1, "undock closes visible gate and collider")
	await tick(108)
	check(vehicle.state == Vehicle.State.Flight, "undock completes")
	check(vehicle.global_position.distance_to(Dock.BERTH + Vector3(-4, .4, -3)) < 0.02, "undock clears the platform")
	await key(KEY_SPACE, false)

	# Docking eligibility: fixed approach side, height, line, angle, speed and sweep.
	place_flight(Dock.BERTH + Vector3(6,0,0))
	await physics_frame
	check(vehicle.docking_obstacle().is_empty(), "valid approach accepted")
	place_flight(Dock.BERTH + Vector3(6,0,.5))
	check(not vehicle.docking_obstacle().is_empty(), "assisted path rejects an intersected rail")
	vehicle.interact()
	check(vehicle.state == Vehicle.State.Flight, "rejected docking leaves manual flight active")
	vehicle.global_position = Dock.BERTH + Vector3(9,0,0)
	check(not vehicle.docking_obstacle().is_empty(), "too far rejected")
	vehicle.global_position = Dock.BERTH + Vector3(-2,0,0)
	check(not vehicle.docking_obstacle().is_empty(), "opposite approach rejected")
	vehicle.global_position = Dock.BERTH + Vector3(6,.8,0)
	check(not vehicle.docking_obstacle().is_empty(), "wrong elevation rejected")
	vehicle.global_position = Dock.BERTH + Vector3(6,0,.8)
	check(not vehicle.docking_obstacle().is_empty(), "wrong lateral line rejected")
	place_flight(Dock.BERTH + Vector3(6,0,0), PI / 2.0 + deg_to_rad(30))
	check(not vehicle.docking_obstacle().is_empty(), "wrong heading rejected")
	place_flight(Dock.BERTH + Vector3(6,0,0))
	vehicle.velocity = Vector3(-3,0,0)
	check(not vehicle.docking_obstacle().is_empty(), "excess approach speed rejected")
	vehicle.velocity = Vector3.ZERO
	await key(KEY_SPACE, true)
	await key(KEY_F, true)
	await key(KEY_F, false)
	check(vehicle.state == Vehicle.State.Docking, "actual F begins valid docking")
	var approach := vehicle.global_position
	await tick(50)
	check(vehicle.global_position.x < approach.x and vehicle.global_position.x > 0.0, "dock assist visibly interpolates")
	await tick(65)
	check(vehicle.state == Vehicle.State.Docked and vehicle.global_position.distance_to(Dock.BERTH) < .001, "dock completes at exact berth")
	await key(KEY_SPACE, true, true)
	check(vehicle.state == Vehicle.State.Docked, "Space held through docking cannot undock")
	await key(KEY_SPACE, false)
	await key(KEY_SPACE, true)
	check(vehicle.state == Vehicle.State.Undocking, "Space release then fresh press undocks")
	await key(KEY_SPACE, false)
	await tick(110)

	# Movement and visual banking far away from dock: controlled impulses in physics frames.
	place_flight(Vector3(40, 10, 0))
	var local_driver: Transform3D = vehicle.driver.transform
	await tick(120, Vector3(0,0,1))
	check(vehicle.velocity.x < -15.0 and absf(vehicle.velocity.z) < .01, "W accelerates in nose direction")
	check(vehicle.global_position.x < 20.0, "forward motion changes world position")
	var speed_before: float = vehicle.velocity.length()
	await tick(10)
	check(vehicle.velocity.length() < speed_before and vehicle.velocity.length() > 5.0, "released thrust coasts then slows")
	await tick(90, Vector3.ZERO, true)
	check(vehicle.velocity.length() == 0.0, "Space brake reaches stationary hover")
	await tick(120, Vector3(0,0,-1))
	check(vehicle.velocity.x > 2.5 and vehicle.velocity.length() <= Vehicle.REVERSE_SPEED + .01, "S reverses slowly")
	await tick(90, Vector3.ZERO, true)
	await tick(60, Vector3(1,0,0))
	check(vehicle.velocity.z < -3.0 and absf(vehicle.velocity.x) < .01, "right arrow strafes relative to nose")
	check(absf(vehicle.assembly.rotation.x) > .05, "strafe visibly banks vehicle")
	await tick(90, Vector3.ZERO, true)
	await tick(60, Vector3(0,1,0))
	check(vehicle.velocity.y > 3.0, "E climbs")
	await tick(90, Vector3.ZERO, true)
	await tick(60, Vector3(0,-1,0))
	check(vehicle.velocity.y < -3.0, "Q descends")
	await tick(90, Vector3.ZERO, true)
	vehicle.aim_yaw = 0.0
	await tick(180, Vector3(0,0,1))
	check(absf(vehicle.heading) < .02 and vehicle.velocity.z < -15, "nose and travel follow changed camera heading")
	check(vehicle.driver.transform.is_equal_approx(local_driver), "flight preserves seated driver transform")
	check(vehicle.driver.global_basis.get_scale().is_equal_approx(Vector3.ONE), "banking preserves driver scale")
	check(vehicle.assembly.get_node("Model").global_basis.get_scale().is_equal_approx(Vector3.ONE * .8), "banking preserves model scale")
	place_flight(Vector3(40, 1, -30))
	await tick(180, Vector3(0,-1,0))
	check(vehicle.global_position.y >= Vehicle.HOVER_HEIGHT - .001, "ground hover floor enforced")

	place_flight(Vector3(0, 4, -5))
	await tick(180, Vector3(-1,0,0))
	check(vehicle.global_position.z < .40 and vehicle.global_position.z > .10, "flying hull stops against actual jetty rail")

	# Actual walker physics, actual InputMap, actual platform and hull colliders.
	vehicle.reset_at_dock()
	vehicle.interact()
	var walker: CharacterBody3D = pilot.walker
	walker._active = true
	main.look.camera.set_meta("walk_yaw", true)
	main.look.camera.global_rotation = Vector3.ZERO
	await tick(12)
	check(walker.is_on_floor() and absf(walker.global_position.y - Dock.DECK_Y) < .04, "walker stands on actual deck collision")
	Input.action_press("move_back")
	await tick(220)
	Input.action_release("move_back")
	await tick(30)
	check(walker.global_position.z > Dock.EXIT.z + 2.0, "WASD moves actual walker")
	check(walker.global_position.z < 6.70 and walker.global_position.y > Dock.DECK_Y - .04, "far rail blocks walker at visible boundary")
	Input.action_press("move_right")
	await tick(360)
	Input.action_release("move_right")
	await tick(30)
	check(walker.global_position.x < 4.70 and walker.global_position.x > 4.50, "side rail blocks walker")
	pilot.show_at(Dock.EXIT, PI)
	walker._active = true
	Input.action_press("move_forward")
	await tick(150)
	Input.action_release("move_forward")
	await tick(30)
	check(walker.global_position.z > 1.45 and walker.global_position.y > Dock.DECK_Y - .1, "parked hull blocks boarding opening without falling")
	print("BOARDING_OPENING_POSITION ", walker.global_position)
	pilot.show_at(Dock.EXIT, PI)
	walker._active = true
	dock.set_berthed(false)
	Input.action_press("move_forward")
	await tick(120)
	Input.action_release("move_forward")
	await tick(15)
	check(walker.global_position.z >= 1.98, "closed gate blocks actual walker")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var still := walker.global_position
	Input.action_press("move_back")
	await tick(60)
	Input.action_release("move_back")
	check(walker.global_position.distance_to(still) < .04, "released mouse prevents walker input")
	walker.global_position.y = 2.0
	vehicle.advance(DT, Vector3.ZERO, false)
	check(walker.global_position.is_equal_approx(Dock.EXIT), "fall fallback returns to safe exit")
	check(vehicle.global_position.is_equal_approx(Dock.BERTH), "walking never moves parked ship")

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("SPEEDER CHECKS ", checks, " / FAILURES ", failures.size())
	for failure in failures:
		print("FAILED: ", failure)
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
