extends SceneTree
## Exercise the installed quarter with the actual pilot capsule and flight controller.
## macOS: GODOT --path . --position -2500,-2500 --script res://lantern/check.gd -- --no-hud
## Windows: run via the hidden desktop. No keyboard events or mouse capture required.

const Sim = preload("res://scripts/sim.gd")
const Vehicle = preload("res://speeder/actors/vehicle.gd")
const Skyline = preload("res://lantern/skyline.gd")
const Promenade = preload("res://lantern/promenade.gd")
const DT := 1.0 / 60.0
const HOME := Vector3(-3.16, 0, 10.6)
const BRIDGE := Vector3(-6.5, 0, -9.5)
const ROUTE := [
	Vector3(-12, 0, 8), Vector3(-17, 0, 8), Vector3(-10, 0, 8),  # Café
	Vector3(-6.5, 0, 4), BRIDGE, Vector3(-6.5, 0, -25),
	Vector3(-40.5, 0, -25), Vector3(-6.5, 0, -25),  # Casino
	Vector3(40.5, 0, -25), Vector3(16, 0, -25),  # Valmont
	Vector3(16, 3.6, -9.5), Vector3(16, 0, 4), Vector3(16, 0, 13),
	Vector3(-3.16, 0, 13), HOME,
]

var vehicle: CharacterBody3D
var walker: CharacterBody3D
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> bool:
	if not ok:
		failures += 1
		printerr("[lantern] FAIL ", label)
	return ok


func run() -> void:
	# Ten times as many steps per second, keeping each move_and_slide tick at 1/60 s.
	Engine.physics_ticks_per_second = 600
	Engine.time_scale = 10.0
	Engine.max_physics_steps_per_frame = 64
	Sim.scene = "lantern"
	Sim.shot_mode = true
	Sim.frozen = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	await physics_frame
	await physics_frame
	vehicle = get_first_node_in_group("speeder_vehicle")
	if check(vehicle != null and vehicle.is_walking(), "spawn on foot beside the speeder"):
		vehicle.set_physics_process(false)
		walker = vehicle.pilot.walker
		walker.set_physics_process(false)
		check(walker.global_position.distance_to(HOME) < 0.1, "boarding point at home")
		check(walker.rig.global_basis.get_scale().is_equal_approx(Vector3.ONE), "full-size detective")
		check_views()
		check_arcade()
		var complete := true
		for p: Vector3 in ROUTE:
			var reached := await walk_to(p)
			if not reached:
				complete = false
				break
			if p == BRIDGE:
				var probe := walker.global_transform.translated(Vector3.UP * 0.06)
				for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT]:
					check(walker.test_move(probe, side * 4.0), "bridge railing " + str(side))
		if not complete:
			# Still test flight independently after reporting the first blocked segment.
			vehicle.reset_at_dock()
		await flight()
	print("[lantern] failures: ", failures)
	main.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)


func check_views() -> void:
	# Include the street fixtures as well as the buildings. A quarter turn's
	# worth of long views should survive on both crossings, in total.
	var space := walker.get_world_3d().direct_space_state
	for stand: Vector3 in [BRIDGE, Vector3(16, Promenade.HEIGHT, BRIDGE.z)]:
		var eye := stand + Vector3.UP * 1.65
		var clear := 0
		for i in 360:
			var ray := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(i)) * 100.0
			var query := PhysicsRayQueryParameters3D.create(eye, eye + ray, Skyline.FLIGHT)
			if space.intersect_ray(query).is_empty():
				clear += 1
		print("[lantern] 100 m views at ", stand, ": ", clear, "/360")
		check(clear >= 90, "open skyline at " + str(stand))


func check_arcade() -> void:
	for side: float in [-1.0, 1.0]:
		var edge := side * Promenade.ARCADE_HW
		var z := (Promenade.SOUTH.end.y + Promenade.ARCADE_BACK) * 0.5
		var probe := Transform3D(Basis.IDENTITY, Vector3(edge - side, 0.06, z))
		check(walker.test_move(probe, Vector3.DOWN * 0.2), "arcade floor " + str(side))
		check(walker.test_move(probe, Vector3.RIGHT * side * 2.0), "arcade rail " + str(side))


func check_diagonals() -> void:
	for side: float in [-1.0, 1.0]:
		var motion := Vector3(side * 140, 0, 88)
		var start := Transform3D(Basis.looking_at(motion), Vector3(0, 9, BRIDGE.z))
		check(not vehicle.test_move(start, motion), vehicle.model_name + " past MERIDIAN " + str(side))


func walk_to(goal: Vector3) -> bool:
	# Only command horizontal travel. The capsule must follow the actual ramps,
	# with the same layer selection and floor snap that the pilot uses in play.
	var speed: float = walker.run_speed
	var limit := ceili((walker.global_position.distance_to(goal) * 1.5 + 2.0) / (speed * DT))
	for i in limit:
		await physics_frame
		vehicle.advance(DT, Vector3.ZERO, false)
		var step := goal - walker.global_position
		step.y = 0.0
		walker.velocity = (step / DT).limit_length(speed)
		walker.velocity.y = -0.5
		walker.move_and_slide()
		if walker.global_position.y < -0.15:
			break
		if walker.global_position.distance_to(goal) < 0.12 and walker.is_on_floor():
			print("[lantern] reached ", goal)
			return true
	return check(false, "route to %s stopped at %s, grounded=%s" % [goal, walker.global_position, walker.is_on_floor()])


func flight() -> void:
	vehicle.interact()
	if not check(vehicle.state == Vehicle.State.Docked, "board on return"):
		return
	var start := vehicle.global_position
	for i in 45:
		await physics_frame
		vehicle.advance(DT, Vector3.UP, false)
	check(vehicle.is_flying() and vehicle.global_position.y > start.y + 1.0, "direct vertical takeoff")
	var above := vehicle.global_position
	for i in 36:
		await physics_frame
		vehicle.advance(DT, Vector3(0, 0, 1), false)
	var travel := vehicle.global_position - above
	check(vehicle.is_flying() and Vector2(travel.x, travel.z).length() > 1.0, "free forward flight")
	check_diagonals()
	# Sweep the complete Atlas hull. A short deck must still leave usable air
	# between the bridges, above the quarter and around both landmark towers.
	var centre := Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(0, 9, -9.5))
	check(not vehicle.test_move(centre, Vector3.DOWN * 80), "dive through the central opening")
	check(not vehicle.test_move(centre, Vector3.UP * 521), "climb clear of the crowns")
	for side: float in [-1.0, 1.0]:
		var sky := Transform3D(Basis.IDENTITY, Vector3(0, 530, -9.5))
		check(not vehicle.test_move(sky, Vector3.RIGHT * side * 600), "free flight over " + str(side))
		var lane := Transform3D(Basis.IDENTITY, Vector3(0, 9, 14))
		check(not vehicle.test_move(lane, Vector3.RIGHT * side * 130), "street-level flight lane " + str(side))
	# Stage a low approach over the other court. There is no registered pad here.
	vehicle.global_position = Vector3(0, 3.8, -25)
	vehicle.velocity = Vector3.ZERO
	await physics_frame
	vehicle.interact()
	for i in 240:
		if vehicle.state != Vehicle.State.Docking:
			break
		await physics_frame
		vehicle.advance(DT, Vector3.ZERO, false)
	if check(vehicle.state == Vehicle.State.Docked and vehicle.berth.get("dynamic", false)
			and vehicle.landing.validate(vehicle.berth), "free landing on the Courier court"):
		vehicle.interact()
		check(vehicle.is_walking() and walker.global_position.z < -19, "disembark on the far court")
		print("[lantern] landed and disembarked at ", walker.global_position)
	vehicle.reset_at_dock()
	check(vehicle.is_walking() and walker.global_position.distance_to(HOME) < 0.1, "reset to boarding point")
	for p in [Vector3(HOME.x, 0, 13), Vector3(4.55, 0, 13), Vector3(4.55, 0, 7.67)]:
		if not await walk_to(p):
			return
	vehicle.interact()
	check(vehicle.state == Vehicle.State.Docked and vehicle.model_name == "Speedster", "switch to Speedster")
	var speedster_start := vehicle.global_position
	for i in 45:
		await physics_frame
		vehicle.advance(DT, Vector3.UP, false)
	print("[lantern] vertical travel, Atlas ", above.y - start.y, " m, Speedster ",
		vehicle.global_position.y - speedster_start.y, " m")
	check(vehicle.is_flying() and vehicle.global_position.y > speedster_start.y + 1.0, "take off in Speedster")
	check_diagonals()
	vehicle.reset_at_dock()
	check(vehicle.is_walking() and vehicle.driving_atlas, "restore both cars")
