extends SceneTree
## Headless integration check for the coachwork workshop, using the real main scene.
## godot --headless --path . --script res://speeder/variants/check.gd -- --no-hud
## Checks model selection, occupant fit, collision coverage and unchanged handling.
const Sim = preload("res://scripts/sim.gd")
const Session = preload("res://speeder/variants/session.gd")
const Driver = preload("res://speeder/driver.gd")
const Vehicle = preload("res://speeder/actors/vehicle.gd")
const Turbines = preload("res://speeder/variants/turbines.gd")
const Rotors = preload("res://speeder/rotors.gd")
const DT := 1.0 / 60.0
var main: Node
var vehicle
var checks := 0
var failures: PackedStringArray = []


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	print("PASS: " if ok else "FAIL: ", label)
	if not ok:
		failures.append(label)


func _load_scene(scene_name: String, selected: int, flight: bool) -> void:
	if is_instance_valid(main):
		main.queue_free()
		await process_frame
	Session.initialized = true
	Session.selected = selected
	Session.flight = flight
	Sim.scene = scene_name
	Sim.spawn = ""
	Sim.shot_mode = true
	Sim.frozen = true
	Sim.t = 0.0
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	# Only the explicit test steps advance gameplay; no OS mouse capture is required.
	for node in main.find_children("*", "", true, false):
		node.set_process(false)
		node.set_physics_process(false)
		node.set_process_input(false)
		node.set_process_unhandled_input(false)
	main.set_process(false)
	main.set_process_unhandled_input(false)
	vehicle = get_first_node_in_group("speeder_vehicle")


func _anchors() -> PackedVector3Array:
	var geometry: Node3D = vehicle.assembly.get_node("Model")
	var rig = vehicle.driver
	var result := PackedVector3Array([geometry.to_local(Driver.eye_position(rig))])
	for joint in [rig.pelvis, rig.neck] + rig.shoulders + rig.elbows + rig.knees + rig.ankles:
		result.append(geometry.to_local(joint.global_position))
	return result


func _same_anchors(a: PackedVector3Array, b: PackedVector3Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i].distance_to(b[i]) > 0.0001:
			return false
	return true


func _mesh_summary() -> Dictionary:
	var count := 0
	var shapes := PackedInt64Array()
	var amber_front := false
	var amber_tail := false
	var minimum := Vector3.INF
	var maximum := -Vector3.INF
	var overflow := 0.0
	var hull: CollisionShape3D = vehicle.hull_shape
	var model: Node3D = vehicle.assembly.get_node("Model")
	for node in vehicle.assembly.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		if instance.mesh == null:
			continue
		var tail: bool = is_instance_valid(vehicle.rear_lights) and vehicle.rear_lights.is_ancestor_of(instance)
		for surface in instance.mesh.get_surface_count():
			var arrays := instance.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var colours = arrays[Mesh.ARRAY_COLOR]
			# Equal bounding boxes can still enclose very different coachwork.
			if model.is_ancestor_of(instance):
				shapes.append(hash(vertices))
			for i in vertices.size():
				var world_vertex := instance.to_global(vertices[i])
				var local_vertex: Vector3 = vehicle.assembly.to_local(world_vertex)
				if colours != null and ((tail and not amber_tail) or (not amber_front and local_vertex.x < -0.5)):
					var c: Color = colours[i]
					if c.r > 0.75 and c.r > c.g and c.g > c.b:
						if tail:
							amber_tail = local_vertex.x > 1.65
						else:
							amber_front = true
				minimum = minimum.min(local_vertex)
				maximum = maximum.max(local_vertex)
				count += 1
				if is_instance_valid(hull):
					# Independently test the final collider's actual transformed geometry.
					var p := hull.to_local(world_vertex)
					var cylinder := hull.shape as CylinderShape3D
					overflow = maxf(overflow, absf(p.y) - cylinder.height * 0.5)
					overflow = maxf(overflow, Vector2(p.x, p.z).length() - cylinder.radius)
	return {"count": count, "shapes": shapes, "minimum": minimum, "maximum": maximum,
		"overflow": overflow, "lamps": amber_front and amber_tail}


func _same_mesh(a: Dictionary, b: Dictionary) -> bool:
	return a.count == b.count and a.shapes == b.shapes and a.minimum.is_equal_approx(b.minimum) \
		and a.maximum.is_equal_approx(b.maximum)


func _fan_fits(model: Node3D, centre: Vector3, shell: MeshInstance3D, blades: MeshInstance3D) -> bool:
	# Only measure the lip ahead of the shaft. A nacelle can widen, taper or
	# change height behind it, and each body can use a different intake size.
	var inverse := model.global_transform.affine_inverse()
	var rim := AABB(centre, Vector3.ZERO)
	for p: Vector3 in (inverse * shell.global_transform) * shell.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if p.x <= centre.x:
			rim = rim.expand(p)
	var scale := rim.size.x / 0.136
	var radius := 0.60 * scale
	var axis := rim.get_center()
	if radius <= 0.0 or Vector2(axis.y - centre.y, axis.z - centre.z).length() > 0.005:
		return false
	if absf(rim.size.y * 0.5 - radius) > 0.01 or rim.size.z * 0.5 < radius - 0.01:
		return false
	var span := 0.0
	for p: Vector3 in (inverse * blades.global_transform) * blades.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		span = maxf(span, Vector2(p.y - centre.y, p.z - centre.z).length())
	return span > 0.5 * radius and span < radius


func _check_equipment(label: String, summary: Dictionary) -> void:
	var model: Node3D = vehicle.assembly.get_node("Model")
	check(summary.lamps and model.find_children("*", "Light3D", true, false).is_empty(),
		label + ": painted amber lamps at nose and tail without engine lights")
	vehicle.set_rear_light(false)
	var off: bool = not vehicle.rear_lights.is_visible_in_tree()
	vehicle.set_rear_light(true)
	check(off and vehicle.rear_lights.is_visible_in_tree(), label + ": rear lamps switch off and on")
	var classic := label in ["tourer", "streamliner"]
	if classic:
		check(model.find_children("*Turbine*", "Node3D", true, false).size() == 4,
			label + ": four turbines fitted below fenders")
	var left := Vector3.ZERO
	for side in ["Left", "Right"]:
		var pivot := model.get_node_or_null("Rotors/" + side) as Node3D
		var shell := model.find_child("FrontTurbine" + side, true, false) as Node3D
		var mesh := shell.get_node_or_null("surfaces") as MeshInstance3D if shell else null
		var blades := pivot.get_node_or_null("surfaces") as MeshInstance3D if pivot else null
		if not mesh or not blades:
			check(false, label + ": missing " + side + " intake or blades")
			continue
		var centre := model.to_local(pivot.global_position)
		if side == "Left":
			left = centre
		else:
			check(left.z < 0 and centre.is_equal_approx(left * Vector3(1, 1, -1)),
				label + ": front shafts mirror each other across the centreline")
		if classic:
			check(is_equal_approx(centre.y, Turbines.HUB_Y) and is_equal_approx(absf(centre.z), Turbines.AXIS),
				label + ": classic fan height and offset preserved")
		# Measure in the rotor frame so upward-facing ducts use their shaft axis.
		var rotors := pivot.get_parent() as Node3D
		check(_fan_fits(rotors, pivot.position, mesh, blades), label + ": " + side + " fan fits its own intake")


func _flight_trace() -> Array:
	vehicle.state = Vehicle.State.Flight
	vehicle.global_position = Vector3(0, 100, 0)
	vehicle.heading = PI * 0.5
	vehicle.aim_yaw = vehicle.heading
	vehicle.aim_pitch = 0.0
	vehicle.rotation = Vector3.ZERO
	vehicle.velocity = Vector3.ZERO
	vehicle.roll.reset()
	vehicle.reset_attitude()
	vehicle.dock.set_berthed(false)
	vehicle._update_visual(0.0)
	var result: Array = []
	# Start the roll once forward speed clears 60 km/h, then release during
	# the manoeuvre and turn under thrust after the wings have levelled.
	for i in 180:
		await physics_frame
		if i in [0, 45]:
			vehicle.steer_mouse(Vector2(32, -12))
		var command := Vector3(0, 0, 1) if i < 60 else Vector3(0.25, 0.1, 1)
		vehicle.advance(DT, command, false, 1.0 if i == 50 else 0.0, -1.0 if i >= 150 else 0.0)
		if i % 15 == 14:
			result.append([vehicle.global_position, vehicle.velocity,
				vehicle._flight_frame.get_rotation_quaternion(), vehicle.roll.angle,
				vehicle._hover_level_strength])
	return result


func _same_trace(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i][0].distance_to(b[i][0]) > 0.0005 or a[i][1].distance_to(b[i][1]) > 0.0005:
			print("TRACE sample ", i, " position error ", a[i][0].distance_to(b[i][0]), " velocity error ", a[i][1].distance_to(b[i][1]))
			return false
		# Component distance avoids acos amplification of float rounding for identical quaternions.
		var qa: Quaternion = a[i][2]
		var qb: Quaternion = b[i][2]
		if minf((qa - qb).length(), (qa + qb).length()) > 0.00001:
			print("TRACE sample ", i, " angular error ", a[i][2].angle_to(b[i][2]), " quaternions ", a[i][2], " / ", b[i][2])
			return false
		if absf(a[i][3] - b[i][3]) > 0.0001 or absf(a[i][4] - b[i][4]) > 0.0001:
			print("TRACE sample ", i, " roll/assistance error ", absf(a[i][3] - b[i][3]), " / ", absf(a[i][4] - b[i][4]))
			return false
	return true


func run() -> void:
	check(Session.IDS.slice(0, 3) == ["tourer", "streamliner", "original"] and Session.IDS.size() >= 13
		and Session.TITLES.size() == Session.IDS.size() and Session.NOTES.size() == Session.IDS.size(),
		"original slots preserved and at least ten additional named bodies available")
	await _load_scene("speeder", 2, true)
	if vehicle == null:
		printerr("COACHWORK CHECK: original speeder missing")
		quit(1)
		return
	var original_anchors := _anchors()
	var original_mesh := _mesh_summary()
	var original_trace: Array = await _flight_trace()
	var summaries := {}
	for index in Session.IDS.size():
		var label: String = Session.IDS[index]
		await _load_scene("coachwork", index, false)
		check(vehicle != null, label + ": selected workshop vehicle exists")
		if vehicle == null:
			continue
		check(vehicle.variant_index == index and vehicle.inspection, label + ": selection opens inspection mode")
		check(get_nodes_in_group("speeder_vehicle").size() == 1, label + ": exactly one active vehicle")
		check(vehicle.hull_shape == null and vehicle.pilot == null, label + ": empty workshop has no flight collider or walker")
		check(not is_instance_valid(vehicle.dock), label + ": inspection has no dock dependency")
		check(_same_anchors(_anchors(), original_anchors), label + ": original seated joints and eye point preserved")
		check(main.rig.controller.get_script().resource_path == "res://speeder/inspection_camera.gd",
			label + ": established inspection camera is active")
		await _load_scene("coachwork", index, true)
		check(not vehicle.inspection and vehicle.upright_flight(), label + ": flight uses accepted roadster controller")
		check(vehicle.state == Vehicle.State.Docked, label + ": test flight starts safely docked")
		check(vehicle.driver.global_basis.get_scale().is_equal_approx(Vector3.ONE), label + ": detective retains full size")
		check(vehicle.assembly.get_node("Model").scale.is_equal_approx(Vector3.ONE * 0.8), label + ": body retains established scale")
		check(_same_anchors(_anchors(), original_anchors), label + ": flight preserves hands, legs and eye position")
		var summary := _mesh_summary()
		if index == 2:
			check(_same_mesh(summary, original_mesh), "original choice preserves the existing vehicle geometry")
		else:
			var distinct := not _same_mesh(summary, original_mesh)
			for other in summaries.values():
				distinct = distinct and not _same_mesh(summary, other)
			check(distinct, label + ": geometry differs from the original and all earlier bodies")
		summaries[label] = summary
		check(summary.count > 0 and summary.overflow <= 0.0001, label + ": final hull encloses every body and driver vertex")
		check(vehicle.speed_limit_kmh() == 125.0, label + ": initial speed limit unchanged")
		check(is_instance_valid(vehicle.rear_lights), label + ": model completed with switchable rear lights")
		if index != 2 and is_instance_valid(vehicle.rear_lights):
			_check_equipment(label, summary)
		check(not vehicle.test_move(vehicle.global_transform, Vector3.ZERO, null, vehicle.safe_margin, true),
			label + ": enlarged hull is clear of the test jetty at rest")
		var camera = main.rig.controller
		check(camera.get_script().resource_path == "res://speeder/camera.gd", label + ": existing flight camera reused")
		camera.toggle_view()
		camera._update_view(0.0, true)
		check(camera.is_cockpit_view() and not vehicle.driver.get_node(Driver.HEAD_PATH).visible,
			label + ": cockpit view hides original head and hat")
		check(camera.camera.global_position.distance_to(Driver.eye_position(vehicle.driver)) < 0.001,
			label + ": cockpit camera sits at seated eye point")
		camera.toggle_view()
		camera._update_view(0.0, true)
		check(vehicle.driver.get_node(Driver.HEAD_PATH).visible, label + ": chase view restores head and hat")
		vehicle.interact()
		check(vehicle.is_walking() and not vehicle.driver.visible and vehicle.pilot.visible,
			label + ": existing boarding transition exits onto test jetty")
		vehicle.interact()
		check(vehicle.state == Vehicle.State.Docked and vehicle.driver.visible,
			label + ": existing boarding transition returns to seat")
		var trace: Array = await _flight_trace()
		check(_same_trace(trace, original_trace), label + ": identical thrust, mouse, roll and yaw inputs reproduce the original flight trace")
		var fans := vehicle.assembly.get_node_or_null(^"Model/Rotors") as Rotors
		check(fans != null and fans.angular_speed > 0.0 and absf(fans.get_node("Left").rotation.x) > 0.001
			and is_equal_approx(fans.get_node("Left").rotation.x, -fans.get_node("Right").rotation.x),
			label + ": front fans counter-rotate in flight")
		var needle := vehicle.assembly.get_node_or_null(^"Model/SpeedometerNeedle") as Node3D
		check(needle != null and absf(needle.rotation.x - Vehicle.Cockpit.speedometer_angle(
			vehicle.maneuver_speed() * 3.6)) < 0.001, label + ": cockpit needle tracks measured flight speed")
	check(summaries.size() == Session.IDS.size(), "every workshop ID is unique and loaded successfully")
	print("COACHWORK CHECK: ", checks - failures.size(), "/", checks, " passed")
	if is_instance_valid(main):
		main.queue_free()
		await process_frame
	quit(0 if failures.is_empty() else 1)
