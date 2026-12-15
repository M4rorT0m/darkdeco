extends SceneTree
## macOS: godot --headless --path . --script res://speeder/pier/check.gd -- --scene=pier --no-hud
## Exercise the same three bodies throughout, including after parking and reset.
const Sim = preload("res://scripts/sim.gd")
const Vehicle = preload("res://speeder/actors/vehicle.gd")
const DT := 1.0 / 60.0
const BAYS := {"Atlas": 0.0, "Velour": 6.6, "Speedster": -6.6}
var vehicle
var homes := {}
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)


func tick(frames: int, command := Vector3.ZERO, brake := false) -> void:
	for i in frames:
		await physics_frame
		vehicle.advance(DT, command, brake)


func run() -> void:
	Engine.physics_ticks_per_second = 600
	Engine.time_scale = 10.0
	Sim.scene = "pier"
	Sim.shot_mode = true
	Sim.frozen = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	await physics_frame
	vehicle = get_first_node_in_group("speeder_vehicle")
	var motors := main.find_children("Rotors", "", true, false)
	if vehicle == null or motors.size() != BAYS.size():
		push_error("Expected one pier controller and three rotor assemblies")
		quit(1)
		return
	vehicle.set_physics_process(false)
	var use_upright := OS.get_cmdline_user_args().has("--upright-flight")
	check(vehicle.upright_flight() == use_upright, "pier defaults to the original Speedster handling")
	var spawn: Vector3 = vehicle.pilot.walker.global_position
	check(vehicle.is_walking() and get_nodes_in_group("player").size() == 1, "one detective on foot")
	check(vehicle.prompt_text().contains("Atlas"), "F can board Atlas at spawn")
	for motor in motors:
		var model: Node3D = motor.get_parent()
		homes[motor] = model.global_position
		check(model.is_visible_in_tree() and root.get_camera_3d().is_position_in_frustum(model.global_position),
			"all three cars visible from spawn")
		check(is_zero_approx(motor.angular_speed), "unoccupied fans start at rest")
	for model_name in BAYS:
		await exercise(model_name, BAYS[model_name])
	vehicle.reset_at_dock()
	await tick(180)
	check(vehicle.is_walking() and vehicle.pilot.walker.global_position.distance_to(spawn) < 0.1,
		"reset restores the detective to the pier")
	check_parked()
	print("PIER CHECK: %d/%d passed" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func check_parked(active = null) -> void:
	for motor in homes:
		if motor == active:
			continue
		check(motor.get_parent().global_position.distance_to(homes[motor]) < 0.05,
			"parked model stays in its own bay at boarding height")
		check(is_zero_approx(motor.angular_speed), "parked rotors spin down independently")


func exercise(model_name: String, x: float) -> void:
	vehicle.pilot.show_at(Vector3(x + 2.55, 5.02, 1.17), 0.0)
	await physics_frame
	check(vehicle.prompt_text().containsn(model_name), model_name + " boarding prompt")
	vehicle.interact()
	check(vehicle.state == Vehicle.State.Docked and absf(vehicle.global_position.x - x) < 0.1,
		model_name + " boarded from its own side")
	var motor = vehicle._geometry.get_node("Rotors")
	check(absf(homes[motor].x - x) < 0.1, model_name + " keeps its own rotors")
	await tick(1)
	var first: float = motor.angular_speed
	await tick(119)
	var idle: float = motor.angular_speed
	check(first > 0.0 and first < idle, model_name + " spools up gradually while parked")
	vehicle.adjust_speed_limit(20.0)
	await tick(30)
	check(absf(motor.angular_speed - idle) < 0.001, "speed limit alone leaves idle unchanged")
	var left: float = motor.get_node("Left").rotation.x
	var right: float = motor.get_node("Right").rotation.x
	await tick(10)
	var dl := angle_difference(left, motor.get_node("Left").rotation.x)
	var dr := angle_difference(right, motor.get_node("Right").rotation.x)
	check(dl * dr < 0.0, model_name + " front blades counter-rotate")
	await tick(30, Vector3.UP)
	var moving: float = motor.angular_speed
	check(vehicle.is_flying() and vehicle.maneuver_speed() > 0.0 and moving > idle,
		model_name + " gains rotor speed with actual travel")
	check_parked(motor)
	await tick(90, Vector3.ZERO, true)
	check(motor.angular_speed > 0.0 and motor.angular_speed < moving, model_name + " brakes back to idle")
	vehicle.interact()
	await tick(180)
	if vehicle.state == Vehicle.State.Docked:
		vehicle.interact()
	check(vehicle.is_walking() and not vehicle.driver.visible, model_name + " can land and disembark")
	# Reset from a moving vehicle after the last two transfers.
	if model_name == "Speedster":
		vehicle.interact()
		await tick(100, Vector3(0, 0, 1))
		check(vehicle.global_position.z < -8.0 and motor.angular_speed > moving,
			"forward departure clears the pier and spins faster than a slow climb")
		var cruise: float = motor.angular_speed
		# The original engine approaches cruise exponentially.
		await tick(160 if vehicle.upright_flight() else 240, Vector3(0, 0, 1))
		check(vehicle.maneuver_speed() * 3.6 > 349.0 and motor.angular_speed > cruise,
			"both the craft and rotors accelerate up to 350 km/h")
		check_parked(motor)
