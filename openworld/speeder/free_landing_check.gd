extends SceneTree
## City regression check: real unregistered surfaces, safe exits and direct ground starts.
## macOS: GODOT --headless --path . --script res://openworld/speeder/free_landing_check.gd -- --scene=openworld --no-hud --buildings-watch=0 --dropin-actors=0
## Windows: use the hidden-desktop runner required by AGENTS.md.

const Sim = preload("res://scripts/sim.gd")
const Vehicle = preload("res://speeder/actors/vehicle.gd")
const Roadster = preload("res://speeder/actors/roadster.gd")
const Plan = preload("res://openworld/plan.gd")
const DT := 1.0 / 60.0
var main: Node
var vehicle: CharacterBody3D
var collision_service: Node
var city: Node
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


func tick(frames: int, command := Vector3.ZERO, brake := false, roll_input := 0.0, yaw_input := 0.0) -> void:
	for i in frames:
		await physics_frame
		vehicle.advance(DT, command, brake, roll_input, yaw_input)


func run() -> void:
	Engine.physics_ticks_per_second = 600
	Engine.time_scale = 10.0
	Engine.max_physics_steps_per_frame = 64
	Sim.scene = "openworld"
	Sim.shot_mode = true
	Sim.frozen = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	vehicle = get_first_node_in_group("speeder_vehicle")
	collision_service = get_first_node_in_group("speeder_world_collision")
	city = get_first_node_in_group("openworld_city")
	if vehicle == null or collision_service == null or city == null:
		push_error("Open-world speeder or collision service is missing")
		quit(1)
		return
	vehicle.set_physics_process(false)
	await physics_frame
	await physics_frame
	check(vehicle.is_walking(), "spawn on foot beside MERIDIAN speeder")
	var upright := OS.get_cmdline_user_args().has("--upright-flight")
	check(vehicle.get_script().get_base_script() == Roadster and vehicle.upright_flight() == upright,
		"city defaults to the original Speedster handling")
	check(vehicle.pilot.walker.collision_mask == 5, "MERIDIAN retains its authored walking navigation")
	await _check_direct_start(Vector3(0, 1, 0), "Up climb" if upright else "E climb")
	await _check_direct_start(Vector3(0, 0, 1), "W forward")
	await _check_direct_start(Vector3.RIGHT, "D strafe" if upright else "Right arrow strafe")
	if upright:
		await _check_strafe_recovery()
		await _check_city_roll_recovery()
		await _check_city_maneuvers()
	else:
		await _check_free_flight()

	var generated: MeshInstance3D = city._build.get_node("surfaces")
	var decor: MeshInstance3D = city._build.get_node("decor/surfaces")
	var casino: MeshInstance3D = city._handbuilt.get_node("casino/build/shaft/surfaces")
	var decor_id := decor.get_instance_id()
	check(collision_service._bodies.has(decor_id), "visible architectural decor has exact collision")
	if collision_service._bodies.has(decor_id):
		check(collision_service._bodies[decor_id].body.collision_layer == 8, "architectural decor uses flight layer without replacing authored ramps")
	for source: MeshInstance3D in [generated, casino, decor]:
		var sample := _sample_surface(source)
		check(not sample.is_empty(), "find an unregistered broad surface in " + str(source.get_path()))
		if not sample.is_empty():
			await _check_surface(sample, source)
	await _check_hover_berth()

	# A visible scene cannot leave a hidden architectural collision behind.
	decor.visible = false
	collision_service.refresh()
	check(collision_service._bodies[decor_id].body.collision_layer == 0, "hiding architectural decor disables its collision")
	decor.visible = true
	collision_service.refresh()
	check(collision_service._bodies[decor_id].body.collision_layer == 8, "showing architectural decor restores its collision")
	await _check_removed_berth(decor)
	await _check_vertical_collision()
	vehicle.reset_at_dock()
	check(vehicle.is_walking() and vehicle.berth.id == "meridian_plaza", "reset returns to MERIDIAN on foot")
	print("FREE LANDING CHECKS ", checks, " / FAILURES ", failures.size())
	for failure in failures:
		print("FAILED: ", failure)
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)


func _check_direct_start(command: Vector3, label: String) -> void:
	vehicle.reset_at_dock()
	vehicle.interact()
	check(vehicle.state == Vehicle.State.Docked and vehicle.is_ground_parked(), label + ": entering leaves ship parked on its floor")
	var start := vehicle.global_position
	await tick(1)
	check(vehicle.state == Vehicle.State.Docked and vehicle.global_position.is_equal_approx(start), label + ": neutral controls keep parking position")
	vehicle.begin_undock()
	check(vehicle.state == Vehicle.State.Docked and vehicle._route.is_empty(), label + ": ground parking does not start an undock route")
	await tick(1, command, false, 1.0 if vehicle.upright_flight() else 0.0)
	check(vehicle.state == Vehicle.State.Flight, label + ": one thrust frame starts direct flight")
	check(vehicle._route.is_empty() and vehicle.global_position.distance_to(start) < 0.1, label + ": no automatic lift, glide or departure teleport")
	check(vehicle.velocity.length() > 0.0, label + ": thrust produces immediate movement")
	check(is_zero_approx(vehicle.roll.rate), label + ": no aerobatic roll from rest")


func _check_free_flight() -> void:
	_place_flight(Vector3(0, Plan.top_y() + 1000.0, 0), 0.0)
	vehicle.adjust_speed_limit(20.0)
	vehicle.velocity = Vector3.FORWARD * vehicle.speed_limit()
	await tick(3, Vector3.BACK)
	for i in 120:
		vehicle.steer_mouse(Vector2(0, -12))
		await tick(1, Vector3.BACK)
	check(_combined().y.y < -.9 and _combined().z.z < -.9,
		"free flight pitches through vertical to an inverted course")
	await tick(360, Vector3.ZERO, true)
	var stopped := vehicle.global_position
	await tick(60)
	check(vehicle.velocity.is_zero_approx() and vehicle.global_position.distance_to(stopped) < .01,
		"braking holds a stationary hover without thrust")
	check(_combined().y.y > .999, "idle hover recovers upright after inversion")
	vehicle.speed_limit_index = 7


func _check_strafe_recovery() -> void:
	for side: float in [-1.0, 1.0]:
		_place_flight(Vector3(0, Plan.top_y() + 1000.0, 0), 0.0)
		var lean := 0.0
		var rebound := 0.0
		for i in 45:
			await tick(1, Vector3.RIGHT * side)
			lean = maxf(lean, side * vehicle.cockpit_transform().basis.y.x)
		check(lean > .01 and lean < .4 and vehicle.velocity.x * side > 1.0,
			"city strafe leans gently into the movement")
		for i in 180:
			await tick(1)
			rebound = minf(rebound, side * vehicle.cockpit_transform().basis.y.x)
		check(rebound < -.001 and rebound > -lean, "strafe release rocks back with a smaller amplitude")
		check(vehicle.velocity.length() < .01 and vehicle.cockpit_transform().basis.y.y > .999
			and absf(vehicle.heading) < .001, "strafe release settles level without yaw or drift")


func _check_city_roll_recovery() -> void:
	# Use real city physics well above the architecture, so only the world's
	# controller dispatch is under test; detailed tuning is covered in the flight trial.
	var rig: Node = main.rig.controller
	for kmh in [50.0, 125.0, 350.0]:
		_place_flight(Vector3(0, Plan.top_y() + 1000.0, 0), 0.0)
		vehicle.speed_limit_index = Vehicle.SPEED_LIMITS_KMH.find(int(kmh))
		vehicle.velocity = Vector3(0, 0, -kmh / 3.6)
		await tick(3, Vector3(0, 0, 1))
		var turned := 0.0
		var direction := 1.0 if kmh == 125.0 else -1.0
		var min_up := 1.0
		for i in 180:
			var before: float = vehicle.roll.angle
			# Release at the inverted point. The manoeuvre must still finish.
			await tick(1, Vector3(0, 0, 1), false, direction if min_up > -.98 else 0.0)
			turned += wrapf(vehicle.roll.angle - before, -PI, PI)
			min_up = minf(min_up, vehicle.cockpit_transform().basis.y.y)
		if kmh < 60.0:
			check(min_up > .95 and absf(turned) < .01, "no inverted roll below manoeuvre speed")
		else:
			check(min_up < -.98 and absf(turned * direction + TAU) < .01,
				"city finishes one roll after inverted release at %.0f km/h" % kmh)
		await tick(120, Vector3(0, 0, 1))
		rig._update_view(DT)
		check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999,
			"city restores upright attitude while W remains held at %.0f km/h" % kmh)
		check(vehicle.maneuver_speed() * 3.6 > kmh - 1.0,
			"city recovery preserves powered forward flight at %.0f km/h" % kmh)
		check(rig.camera.global_basis.y.dot(Vector3.UP) > .999,
			"city chase camera settles upright with the body at %.0f km/h" % kmh)
	vehicle.speed_limit_index = 7


func _combined() -> Basis:
	return vehicle._flight_frame * Basis(Vector3.BACK, vehicle.roll.angle + vehicle._visual_bank)


func _check_city_maneuvers() -> void:
	var rig: Node = main.rig.controller
	_place_flight(Vector3(0, Plan.top_y() + 1000.0, 0), 0.0)
	vehicle.velocity = Vector3(0, 0, -125.0 / 3.6)
	var climb := 0.0
	var min_up := 1.0
	var max_step := 0.0
	for i in 480:
		var before := _combined()
		var down := clampf((vehicle.aim_pitch + PI / 2.0) * 300.0, 0.0, 32.0)
		vehicle.steer_mouse(Vector2(0, -32.0 if i < 180 else down))
		await tick(1, Vector3(0, 0, 1))
		var after := _combined()
		var step := before.z.signed_angle_to(after.z, before.x)
		climb = maxf(climb, -after.z.y)
		max_step = maxf(max_step, absf(step))
		min_up = minf(min_up, after.y.dot(Vector3.UP))
		if i == 179:
			check(climb < sin(deg_to_rad(66.0)) and -after.z.y > sin(deg_to_rad(62.0))
				and vehicle.velocity.normalized().y > .87, "125 km/h cruise permits a steep climb short of vertical")
	check((-_combined().z).distance_to(Vector3.DOWN) < .001 and vehicle.velocity.normalized().y < -.9999,
		"city dive reaches vertical flight under thrust")
	check(max_step < deg_to_rad(3.0) and min_up >= -.0001 and _combined().is_finite(),
		"city descent stops smoothly at the commanded vertical attitude")
	await tick(480, Vector3(0, 0, 1))
	rig._update_view(DT)
	check((-_combined().z).dot(Vector3.DOWN) > .999 and (-rig.camera.global_basis.z).dot(Vector3.DOWN) > .999,
		"city dive stays vertical with a quiet mouse under thrust")
	check(absf(vehicle.maneuver_speed() * 3.6 - 150.0) < .2, "city dive gains speed above 125 km/h")
	var loop := 0.0
	var path := 0.0
	for i in 300:
		var before := _combined()
		var motion: Vector3 = vehicle.get_real_velocity()
		vehicle.steer_mouse(Vector2(0, -30))
		await tick(1, Vector3.BACK)
		loop += before.z.signed_angle_to(_combined().z, Vector3.RIGHT)
		path += motion.signed_angle_to(vehicle.get_real_velocity(), Vector3.RIGHT)
		if loop >= TAU:
			break
	check(loop >= TAU and absf(path - TAU) < deg_to_rad(3.0),
		"pulling out of a city dive completes a full loop in both attitude and path")
	for i in 120:
		if vehicle.aim_pitch < deg_to_rad(-3.0):
			vehicle.steer_mouse(Vector2(0, -18))
		await tick(1, Vector3.BACK)
	await tick(180, Vector3.BACK)
	rig._update_view(DT)
	check(_combined().y.dot(Vector3.UP) > .999 and rig.camera.global_basis.y.dot(Vector3.UP) > .999,
		"city body and camera level after steering back to the horizon")

	# Pass the reversed course and keep holding each key for a full circle.
	for side: float in [-1.0, 1.0]:
		var start := Vector3(0, Plan.top_y() + 1000.0, 0)
		_place_flight(start, 0.0)
		vehicle.velocity = Vector3(0, 0, -125.0 / 3.6)
		await tick(3, Vector3(0, 0, 1))
		var lowest_up := 1.0
		var arc := 0.0
		var halfway := false
		for i in 900:
			var before: float = vehicle.heading
			await tick(1, Vector3(0, 0, 1), false, 0.0, side)
			arc -= side * wrapf(vehicle.heading - before, -PI, PI)
			lowest_up = minf(lowest_up, _combined().y.y)
			if not halfway and arc >= PI:
				halfway = true
				check((vehicle.global_position.x - start.x) * side > 1.0 and (-_combined().z).dot(Vector3.BACK) > .99,
					"city yaw passes the reversed course on the requested side")
			if arc >= TAU:
				break
		check(arc >= TAU and lowest_up > 0.0 and lowest_up < .999,
			"powered city yaw banks through a full circle without inverting")
		check(absf(vehicle.global_position.y - start.y) < .1, "city yaw holds altitude")
		await tick(240, Vector3(0, 0, 1))
		rig._update_view(DT)
		check(vehicle.velocity.normalized().dot(Vector3.FORWARD) > .97 and (-_combined().z).dot(Vector3.FORWARD) > .97,
			"yaw release after a full turn retains the original course under thrust")
		check(_combined().y.y > .999 and rig.camera.global_basis.y.y > .999,
			"city yaw release levels the body and chase camera")


func _place_flight(at: Vector3, yaw: float) -> void:
	vehicle.pilot.hide_pilot()
	vehicle.driver.visible = true
	vehicle.state = Vehicle.State.Flight
	vehicle.global_position = at
	vehicle.velocity = Vector3.ZERO
	vehicle.heading = yaw
	vehicle.aim_yaw = yaw
	vehicle.aim_pitch = 0.0
	vehicle.rotation = Vector3(0, yaw - PI / 2.0, 0)
	vehicle._visual_pitch = 0.0
	vehicle._visual_bank = 0.0
	vehicle.roll.reset()
	vehicle.reset_attitude()
	vehicle._invalidate_candidate()


func _sample_surface(source: MeshInstance3D) -> Dictionary:
	# Obtain test positions from real triangles, far from the original named berths.
	# This avoids depending on a particular random city layout or inventing a test floor.
	var faces: PackedVector3Array = source.mesh.get_faces()
	for i in range(0, faces.size(), 3):
		var a: Vector3 = source.global_transform * faces[i]
		var b: Vector3 = source.global_transform * faces[i + 1]
		var c: Vector3 = source.global_transform * faces[i + 2]
		if absf(a.y - b.y) > 0.01 or absf(a.y - c.y) > 0.01:
			continue
		if (b - a).cross(c - a).length() < 100.0:
			continue
		var point := (a + b + c) / 3.0
		if absf(point.x) > 800.0 or absf(point.z) > 700.0:
			continue
		var registered := false
		for old: Dictionary in vehicle.registry.berths:
			if point.distance_to(old.position) < 25.0:
				registered = true
		if registered:
			continue
		var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.12, point - Vector3.UP * 0.12, 8)
		var hit := root.world_3d.direct_space_state.intersect_ray(ray)
		if hit.is_empty() or hit.normal.y < 0.95:
			continue
		# A cheap exact-pose probe picks a suitable test seed. The controller below
		# must then rediscover it using the public neighbourhood search itself.
		for yaw: float in [0.0, PI / 2.0]:
			var candidate: Dictionary = vehicle.landing._ground_candidate(point, yaw, hit)
			if not candidate.is_empty():
				print("UNREGISTERED SURFACE ", source.get_path(), " at ", point, " heading ", yaw)
				return candidate
	return {}


func _check_surface(sample: Dictionary, source: MeshInstance3D) -> void:
	var label := str(source.get_path())
	_place_flight(sample.position + Vector3.UP * 2.0, float(sample.heading))
	await physics_frame
	check(vehicle.docking_obstacle().is_empty(), "unregistered approach accepted: " + label)
	check(bool(vehicle._candidate.get("dynamic", false)), "landing candidate comes from physical geometry: " + label)
	var found: Dictionary = vehicle._candidate.duplicate()
	if found.is_empty():
		return
	vehicle.interact()
	check(vehicle.state == Vehicle.State.Docking, "real assisted landing starts: " + label)
	for i in 900:
		if vehicle.state not in [Vehicle.State.Docking, Vehicle.State.Undocking]:
			break
		await tick(1)
	check(vehicle.state == Vehicle.State.Docked, "real assisted landing completes: " + label)
	if vehicle.state != Vehicle.State.Docked:
		print("LANDING STATUS ", vehicle.status_text())
		return
	check(vehicle.global_position.distance_to(found.position) < 0.03, "ship reaches discovered surface: " + label)
	vehicle.interact()
	check(vehicle.is_walking(), "safe exit from unregistered surface: " + label)
	if not vehicle.is_walking():
		return
	var walker: CharacterBody3D = vehicle.pilot.walker
	walker._active = true
	await tick(45)
	check(walker.is_on_floor(), "actual walker stands on unregistered surface: " + label)
	check(absf(walker.global_position.y - float(vehicle.berth.deck_y)) < 0.06, "walker remains at surface height: " + label)
	check(walker.collision_mask == collision_service.walker_mask_at(walker.global_position), "walker uses applicable floor collision: " + label)
	# Preserve a short physical step away from the hull. A legacy absolute Y=-30
	# respawn check would silently teleport every lower-city walker back to entry.
	var before := walker.global_position
	var away := (before - vehicle.global_position) * Vector3(1, 0, 1)
	walker.velocity = away.normalized() * 0.8
	await tick(15)
	check(walker.global_position.distance_to(before) > 0.02, "walking motion survives below-city respawn checks: " + label)
	vehicle.interact()
	check(vehicle.state == Vehicle.State.Docked, "re-enter from unregistered surface: " + label)
	await tick(1, Vector3(0, 1, 0))
	check(vehicle.state == Vehicle.State.Flight and vehicle._route.is_empty(), "direct takeoff from newly found roof/deck: " + label)
	# Coming to rest on a broad floor should also allow a direct F exit, without a route.
	_place_flight(sample.position, float(sample.heading))
	await physics_frame
	vehicle.interact()
	check(vehicle.is_walking(), "resting on a floor exits immediately: " + label)
	check(vehicle._route.is_empty(), "direct floor exit has no landing manoeuvre: " + label)


func _check_hover_berth() -> void:
	# The narrow MERIDIAN bridge around its central opening is visible, but is not
	# one of the original registered loading docks. Its hole cannot support the hull.
	_place_flight(Vector3(225.0, 244.576, -15.0), 0.0)
	await physics_frame
	vehicle._refresh_candidate(true)
	var candidate: Dictionary = vehicle._candidate.duplicate()
	check(not candidate.is_empty(), "find a hover berth alongside the central bridge opening")
	if candidate.is_empty():
		return
	check(not bool(candidate.get("ground", true)), "central bridge hole is not classified as a parking floor")
	vehicle.interact()
	check(vehicle.state == Vehicle.State.Docking, "narrow bridge hover approach starts")
	for i in 900:
		if vehicle.state not in [Vehicle.State.Docking, Vehicle.State.Undocking]:
			break
		await tick(1)
	check(vehicle.state == Vehicle.State.Docked, "narrow bridge hover approach completes")
	if vehicle.state != Vehicle.State.Docked:
		return
	vehicle.interact()
	check(vehicle.is_walking(), "hover berth exits onto actual narrow bridge")
	if not vehicle.is_walking():
		return
	vehicle.pilot.walker._active = true
	await tick(45)
	check(vehicle.pilot.walker.is_on_floor(), "hover berth walker stands on the bridge rather than the hole")
	vehicle.interact()
	check(vehicle.state == Vehicle.State.Docked, "re-enter from narrow bridge")
	vehicle.begin_undock()
	check(vehicle.state == Vehicle.State.Undocking, "edge hover berth retains assisted departure")
	for i in 900:
		if vehicle.state != Vehicle.State.Undocking:
			break
		await tick(1)
	check(vehicle.state == Vehicle.State.Flight, "edge departure clears the actual bridge")


func _check_vertical_collision() -> void:
	# Compare a controlled descent with a held vertical dive into the same floor.
	await _descent_to_floor(50.0)
	await _descent_to_floor(90.0)
	vehicle.speed_limit_index = 7


func _descent_to_floor(degrees: float) -> void:
	for kmh in [125.0, 350.0]:
		_place_flight(Vector3(10000.0, Plan.ground_y() + 120.0, 0.0), 0.0)
		vehicle.speed_limit_index = Vehicle.SPEED_LIMITS_KMH.find(int(kmh))
		vehicle.velocity = Vector3(0, 0, -kmh / 3.6)
		check(is_equal_approx(vehicle.minimum_height(), Plan.ground_y() + vehicle.landing.hover_height()),
			"level city hull keeps the selected model's ground hover height")
		var reached_floor := false
		var max_down := 0.0
		var min_clearance := INF
		for i in 480:
			var error: float = -deg_to_rad(degrees) - vehicle.aim_pitch
			var pixels := clampf(-error * 250.0, -40.0, 40.0)
			if absf(pixels) < .01:
				pixels = .01 if i % 2 == 0 else -.01
			vehicle.steer_mouse(Vector2(0, pixels))
			await tick(1, Vector3(0, 0, 1))
			max_down = maxf(max_down, (-vehicle._flight_frame.z).dot(Vector3.DOWN))
			var hull: CylinderShape3D = vehicle.hull_shape.shape
			var pose: Transform3D = vehicle.hull_shape.global_transform
			var half_y := hull.height * .5 * absf(pose.basis.y.y) + hull.radius * Vector2(pose.basis.x.y, pose.basis.z.y).length()
			var clearance := pose.origin.y - half_y - Plan.ground_y()
			min_clearance = minf(min_clearance, clearance)
			reached_floor = reached_floor or (clearance <= vehicle.safe_margin + .001 and vehicle.velocity.y >= -.0001)
		var label := "%.0f-degree descent at %.0f km/h: " % [degrees, kmh]
		check(absf(asin(clampf(max_down, 0.0, 1.0)) - deg_to_rad(degrees)) < deg_to_rad(1.0),
			label + "reaches the requested pitch")
		check(reached_floor, label + "reaches floor clearance and stops sinking")
		check(min_clearance >= vehicle.safe_margin - .001,
			label + "pitched hull stays above floor throughout descent")
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = vehicle.hull_shape.shape
		query.transform = vehicle.hull_shape.global_transform
		query.collision_mask = 8
		query.exclude = [vehicle.get_rid()]
		check(root.world_3d.direct_space_state.intersect_shape(query, 1).is_empty(),
			label + "pitched hull does not penetrate the world floor")
		print(label, "minimum floor clearance %.5f m" % min_clearance)


func _check_removed_berth(source: MeshInstance3D) -> void:
	var sample := _sample_surface(source)
	check(not sample.is_empty(), "find an actual dynamic berth for removal regression")
	if sample.is_empty():
		return
	_place_flight(sample.position, float(sample.heading))
	await physics_frame
	vehicle.interact()
	vehicle.interact()
	await tick(1, Vector3(0, 1, 0))
	vehicle.global_position += Vector3.UP * 20.0
	var in_flight := vehicle.global_position
	check(vehicle.state == Vehicle.State.Flight, "depart dynamic berth before its surface changes")
	# A city/building rebuild emits the same registry notification. Remove the real
	# support mesh so validation fails, rather than fabricating a false detector result.
	source.visible = false
	vehicle.registry.rebuild()
	check(vehicle.state == Vehicle.State.Flight and vehicle.global_position.is_equal_approx(in_flight),
		"removing an old berth does not teleport an actively flying vehicle")
	source.visible = true
	collision_service.refresh()
	await physics_frame
	_place_flight(sample.position, float(sample.heading))
	await physics_frame
	vehicle.interact()
	check(vehicle.is_walking() and bool(vehicle.berth.get("dynamic", false)), "park again on actual dynamic support")
	source.visible = false
	vehicle.registry.rebuild()
	check(vehicle.is_walking() and vehicle.berth.id == "meridian_plaza",
		"removing the occupied berth returns player to safe MERIDIAN spawn")
	source.visible = true
	collision_service.refresh()
	await physics_frame
