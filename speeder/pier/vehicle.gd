extends "res://openworld/speeder/vehicle.gd"
## The pier uses the city's flight and surface landing controller, with three
## fixed starting bays in place of the live city registry.
const Deck = preload("res://speeder/pier/deck.gd")
const Velour = preload("res://speeder/variants/streamliner.gd")
const START := Vector3(0, Deck.Y + 0.02, -5.05)
var deck: Deck


class Bays extends Node:
	const HOME_ID := "Atlas"
	var original_pad := pad("Speedster", -Deck.SPACING, HOVER_HEIGHT)
	var centre: Dictionary
	var left: Dictionary

	func pad(title: String, x: float, height: float) -> Dictionary:
		return {"id": title, "label": "TESTSTEG 01", "heading": 0.0, "ground": true,
			"position": Vector3(x, Deck.Y + height, 0), "deck_y": Deck.Y,
			"depart": Vector3.UP * 4.0}

	func home() -> Dictionary:
		return centre

	func exit_points(place: Dictionary, _yaw: float) -> Array[Vector3]:
		var x := float(place.position.x)
		return [Vector3(x - 2.55, Deck.Y, 1.17), Vector3(x + 2.55, Deck.Y, 1.17)]


class PierLanding extends Landing:
	# Reserve the launch rail's raised position even while it is below deck.
	# A level landing can otherwise leave the nose across the moving barrier.
	func _hull_clear(at: Vector3, yaw: float) -> bool:
		var basis := Basis(Vector3.UP, yaw - PI / 2.0)
		var centre := at + basis * PIVOT
		if centre.y + _hull.radius > Deck.Y and centre.y - _hull.radius < Deck.Y + Deck.RAIL_H:
			var extent := basis.x.abs() * (_hull.height * 0.5) + basis.z.abs() * _hull.radius
			if absf(centre.x) <= Deck.HALF_WIDTH + extent.x \
					and absf(centre.z - Deck.RAIL_Z) <= extent.z + Deck.POST:
				return false
		return super._hull_clear(at, yaw)


func setup(world, opts: Dictionary) -> void:
	deck = get_tree().get_first_node_in_group("test_pier_deck")
	registry = Bays.new()
	add_child(registry)
	landing = PierLanding.new()
	# The inspection options belong to the separate body workshop.
	var trial := opts.duplicate()
	for key in ["no-speeder", "inspect", "free", "pose"]:
		trial.erase(key)
	super.setup(world, trial)
	# The workshop floor is on the standard world layer. The pier uses
	# the same flight layer as a city deck, parked hulls use layer 4.
	collision_mask |= 1
	var car := _add_parked(world, "Velour", Velour, registry.pad("Velour", Deck.SPACING, HOVER_HEIGHT))
	var size := Workshop.measure_envelope(car.geometry, car)
	var hull := car.hull.shape as CylinderShape3D
	hull.height = size.x
	hull.radius = size.y
	car.shadow.scale = Vector3(size.x / 6.7, 1.0, 1.62) * Model.SCALE
	var clearance := Landing.clearance_for(hull.radius)
	car.deck_drop = maxf(0.0, clearance + size.z - Workshop.ATLAS_DECK_GAP)
	registry.left = registry.pad("Velour", Deck.SPACING, clearance)
	car.move_to(registry.left)
	if opts.has("inside-check"):
		for other in unattended:
			load("res://tower/regions/env.gd")._inside_check(other.geometry)


func _build_model(world, geometry: Node3D) -> void:
	_build_atlas(world, geometry)
	registry.centre = registry.pad("Atlas", 0.0, landing.hover_height())


func _home_pad(title: String) -> Dictionary:
	return registry.left if title == "Velour" else registry.original_pad


func reset_at_dock() -> void:
	super.reset_at_dock()
	deck.set_departing(false)
	# Starting in the aisle leaves both the fan faces and the bay names in view.
	state = State.Walking
	driver.visible = false
	pilot.show_at(START, 0.0)
	pilot.walker.collision_mask = _walker_mask_at(START)
	_last_floor = START
	aim_yaw = PI


func _walker_mask_at(_point: Vector3) -> int:
	return 1 | 4 | 8


func _floor_level() -> float:
	return 0.0


func _entry_distance(place: Dictionary) -> float:
	var distance := super._entry_distance(place)
	# From the front aisle, F also boards the car directly in front of you.
	if not place.get("dynamic", false):
		var nose := Vector3(place.position.x, Deck.Y, -4.95)
		distance = minf(distance, pilot.walker.global_position.distance_to(nose))
	return distance


func walk_camera_scale() -> float:
	var at: Vector3 = pilot.walker.global_position
	var aisle := Vector2(at.x, at.z - START.z).length()
	return lerpf(2.0, 1.0, smoothstep(0.5, 6.8, aisle))


func advance(delta: float, command: Vector3, brake: bool, roll_input := 0.0, yaw_input := 0.0) -> void:
	super.advance(delta, command, brake, roll_input, yaw_input)
	# Retract the front rail for low departures. Restore the protected edge
	# once the entire craft clears it or climbs above the railing.
	var p := global_position
	var near_front := absf(p.x) < Deck.HALF_WIDTH + 4.5 and p.z < 1.5 and p.z > Deck.FRONT - 5.0
	deck.set_departing(is_flying() and near_front and p.y > Deck.Y - 0.5 and p.y < Deck.Y + 2.5)


func waypoint() -> Dictionary:
	if is_flying():
		return {"position": registry.home().position, "label": "TESTSTEG 01"}
	return berth


func status_text() -> String:
	if _notice_time <= 0.0 and is_walking():
		return "TESTSTEG 01"
	if _notice_time <= 0.0 and state == State.Docked:
		return "GEPARKT · " + model_name.to_upper()
	return super.status_text()


func prompt_text() -> String:
	if state == State.Docked and not _exit_pending and not _depart_pending:
		var features := "    C · Verdeck    T · Türen" if driving_atlas else ""
		return "W · Start    F · Aussteigen" + features + "    B halten · Front"
	if is_flying() and velocity.length() > DOCK_SPEED:
		return "B halten · Rotoransicht     %s · Bremsen     R · Teststeg" % ("Ctrl" if upright_flight() else "Leertaste")
	return super.prompt_text()
