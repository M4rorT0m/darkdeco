extends "res://speeder/actors/vehicle.gd"
## Dock destinations come from the actual installed city's platforms. There is no approach
## heading requirement: a checked lift / align / lower manoeuvre fits the available deck.
const Plan = preload("res://openworld/plan.gd")
const Collisions = preload("res://openworld/speeder/collisions.gd")
const APPROACH_DISTANCE := 14.0
const CLEARANCE := 3.2

var registry: Node
var berth: Dictionary = {}
var _last_floor := Vector3.ZERO
var _route: Array[Vector3] = []
var _route_yaws: Array[float] = []
var _route_index := 0
var _segment_from := Vector3.ZERO
var _segment_yaw := 0.0
var _segment_time := 0.0
var _segment_duration := 1.0
var _landing := false

func setup(world, opts: Dictionary) -> void:
	world_mode = true
	var base_opts := opts.duplicate()
	base_opts.erase("start-flight")
	base_opts.erase("start-walking")
	super.setup(world, base_opts)
	collision_mask = Collisions.FLIGHT_LAYER
	# Same stair slope tolerance as the established open-world detective.
	pilot.walker.floor_max_angle = deg_to_rad(66.0)
	registry.rebuilt.connect(_on_berths_rebuilt)
	if opts.has("start-flight"):
		pilot.hide_pilot()
		driver.visible = _show_driver
		state = State.Flight
		global_position = Vector3(berth["position"]) + Vector3(berth["depart"])
		aim_yaw = heading
	if opts.has("start-docked"):
		pilot.hide_pilot()
		driver.visible = _show_driver
		state = State.Docked
	_update_visual(0.0)

func reset_at_dock() -> void:
	berth = registry.home().duplicate()
	global_position = berth["position"]
	heading = float(berth["heading"])
	aim_yaw = heading
	aim_pitch = 0.0
	rotation = Vector3(0, heading - PI / 2.0, 0)
	velocity = Vector3.ZERO
	_visual_pitch = 0.0
	_visual_bank = 0.0
	roll.reset()
	_space_armed = not _space_held and not Input.is_physical_key_pressed(KEY_SPACE)
	_route.clear()
	_notice_time = 0.0
	state = State.Docked
	if is_instance_valid(pilot):
		pilot.hide_pilot()
		driver.visible = _show_driver
		_exit_vehicle()

func advance(delta: float, command: Vector3, brake: bool, roll_input := 0.0) -> void:
	_notice_time = maxf(0.0, _notice_time - delta)
	match state:
		State.Flight:
			roll.step(delta, roll_input, brake)
			_fly(delta, command, brake)
		State.Docking, State.Undocking: _berth_transition(delta)
		State.Docked, State.Walking:
			velocity = Vector3.ZERO
			global_position = berth["position"]
			rotation.y = heading - PI / 2.0
			if is_walking():
				if pilot.walker.is_on_floor():
					_last_floor = pilot.walker.global_position
				elif pilot.walker.global_position.y < _last_floor.y - 15.0:
					pilot.show_at(_last_floor + Vector3.UP * 0.03, pilot.walker.yaw)
	_update_visual(delta)

func minimum_height() -> float:
	return Plan.ground_y() + HOVER_HEIGHT

func interact() -> void:
	match state:
		State.Flight:
			var reason := docking_obstacle()
			if not reason.is_empty():
				_note(reason)
				return
			var candidate: Dictionary = registry.nearest(global_position).duplicate()
			var parking_yaw: float = registry.fit_heading(candidate, heading)
			var target: Vector3 = candidate["position"]
			var high := maxf(global_position.y, target.y + CLEARANCE)
			var points: Array[Vector3] = [Vector3(global_position.x, high, global_position.z),
				Vector3(target.x, high, target.z), target]
			var yaws: Array[float] = [heading, parking_yaw, parking_yaw]
			if not _route_clear(points, yaws):
				_note("Anflug versperrt · außen neben oder über den Steg fliegen")
				return
			berth = candidate
			berth["heading"] = parking_yaw
			_start_route(points, yaws, true)
		State.Docked: _exit_vehicle()
		State.Walking:
			if _near_entry():
				pilot.hide_pilot()
				driver.visible = _show_driver
				state = State.Docked
				aim_yaw = heading
				aim_pitch = 0.0
				_space_armed = false

func docking_obstacle() -> String:
	var candidate: Dictionary = registry.nearest(global_position)
	if candidate.is_empty():
		return "Kein Anlegesteg in der Nähe"
	var delta: Vector3 = global_position - Vector3(candidate["position"])
	if Vector2(delta.x, delta.z).length() > APPROACH_DISTANCE:
		return "Zum markierten Anlegesteg fliegen"
	if absf(delta.y) > 6.0:
		return "Auf Höhe des Stegs gehen · Q / E"
	if velocity.length() > DOCK_SPEED:
		return "Zum Anlegen abbremsen · Leertaste"
	return ""

func begin_undock() -> void:
	if state != State.Docked:
		return
	var at: Vector3 = berth["position"]
	var points: Array[Vector3] = [at + Vector3.UP * CLEARANCE, at + Vector3(berth["depart"])]
	var yaws: Array[float] = [heading, heading]
	if not _route_clear(points, yaws):
		_note("Abflug versperrt · zunächst Platz schaffen")
		return
	_start_route(points, yaws, false)

func _start_route(points: Array[Vector3], yaws: Array[float], landing: bool) -> void:
	_route = points
	_route_yaws = yaws
	_route_index = 0
	_landing = landing
	state = State.Docking if landing else State.Undocking
	velocity = Vector3.ZERO
	_visual_pitch = 0.0
	_visual_bank = 0.0
	if hull_shape != null:
		hull_shape.rotation.z = PI / 2.0
	aim_yaw = heading
	aim_pitch = 0.0
	_space_armed = false
	_begin_segment()

func _begin_segment() -> void:
	_segment_from = global_position
	_segment_yaw = heading
	_segment_time = 0.0
	_segment_duration = maxf(0.65, maxf(_segment_from.distance_to(_route[_route_index]) / 4.5,
		absf(wrapf(_route_yaws[_route_index] - heading, -PI, PI)) / 1.2))

func _berth_transition(delta: float) -> void:
	_segment_time += delta
	var t := clampf(_segment_time / _segment_duration, 0.0, 1.0)
	var ease := t * t * (3.0 - 2.0 * t)
	var next := _segment_from.lerp(_route[_route_index], ease)
	var next_heading := lerp_angle(_segment_yaw, _route_yaws[_route_index], ease)
	if not _pose_clear(next, next_heading):
		_abort_route()
		return
	heading = next_heading
	rotation.y = heading - PI / 2.0
	var hit := move_and_collide(next - global_position)
	if hit != null:
		_abort_route()
		return
	roll.reset(lerp_angle(roll.angle, 0.0, 1.0 - exp(-5.0 * delta)))
	aim_yaw = lerp_angle(aim_yaw, heading, 1.0 - exp(-4.0 * delta))
	velocity = Vector3.ZERO
	if t < 1.0:
		return
	_route_index += 1
	if _route_index < _route.size():
		_begin_segment()
		return
	state = State.Docked if _landing else State.Flight
	roll.reset()
	aim_yaw = heading
	aim_pitch = 0.0
	_space_armed = false

func _route_clear(points: Array[Vector3], yaws: Array[float]) -> bool:
	var from := global_position
	var from_yaw := heading
	for i in points.size():
		var steps := maxi(2, ceili(maxf(from.distance_to(points[i]) / 0.3,
			absf(wrapf(yaws[i] - from_yaw, -PI, PI)) / 0.06)))
		for j in range(steps + 1):
			var t := float(j) / float(steps)
			if not _pose_clear(from.lerp(points[i], t), lerp_angle(from_yaw, yaws[i], t)):
				return false
		from = points[i]
		from_yaw = yaws[i]
	return true

func _pose_clear(at: Vector3, yaw: float) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = hull_shape.shape
	query.transform = Transform3D(Basis(Vector3.UP, yaw - PI / 2.0), at) * Transform3D(Basis(Vector3.BACK, PI / 2.0), BODY_PIVOT)
	query.collision_mask = Collisions.FLIGHT_LAYER
	query.exclude = [get_rid()]
	query.margin = safe_margin
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _abort_route() -> void:
	state = State.Flight
	velocity = Vector3.ZERO
	aim_yaw = heading
	_note("Anlegehilfe unterbrochen · Weg ist versperrt")

func _exit_vehicle() -> void:
	var exit_at := Vector3.INF
	for point: Vector3 in registry.exit_points(berth, heading):
		if _exit_clear(point):
			exit_at = point
			break
	if not exit_at.is_finite():
		_note("Ausstieg versperrt")
		return
	berth["exit"] = exit_at
	state = State.Walking
	driver.visible = false
	pilot.show_at(exit_at + Vector3.UP * 0.02, heading)
	_last_floor = exit_at
	var driver_side := Basis(Vector3.UP, heading - PI / 2.0) * Vector3.BACK
	var side := 1.0 if (exit_at - global_position).dot(driver_side) >= 0.0 else -1.0
	aim_yaw = heading - side * 0.65
	aim_pitch = 0.0

func _exit_clear(at: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at - Vector3.UP * 0.3, 1)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y < 0.65:
		return false
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.26
	capsule.height = 1.8
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.94)
	query.collision_mask = 5
	query.exclude = [pilot.walker.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _near_entry() -> bool:
	for point: Vector3 in registry.exit_points(berth, heading):
		if pilot.walker.global_position.distance_to(point) < 1.5:
			return true
	return false

func waypoint() -> Dictionary:
	var candidate: Dictionary = registry.nearest(global_position) if state == State.Flight else berth
	return candidate if not candidate.is_empty() else berth

func status_text() -> String:
	if _notice_time > 0.0:
		return _notice
	match state:
		State.Walking: return "ZU FUSS · " + String(berth.get("label", "MERIDIAN"))
		State.Docked: return "GEPARKT · " + String(berth["label"])
		State.Docking: return "ANLEGEN · " + String(berth["label"])
		State.Undocking: return "ABLEGEN"
	return "FREIER FLUG" if velocity.length() > 0.3 else "SCHWEBEN"

func prompt_text() -> String:
	match state:
		State.Walking: return "F · Einsteigen" if _near_entry() else "Zum Speeder gehen, um einzusteigen"
		State.Docked: return "Leertaste · Ablegen     F · Aussteigen"
		State.Flight:
			var reason := docking_obstacle()
			return "F · Anlegen" if reason.is_empty() else reason
	return ""

func _note(message: String) -> void:
	_notice = message
	_notice_time = 3.0

func _update_visual(delta: float) -> void:
	super._update_visual(delta)
	if is_instance_valid(_shadow_node):
		_shadow_node.visible = state in [State.Docked, State.Walking]
		if not berth.is_empty():
			_shadow_node.global_position.y = float(berth["deck_y"]) + 0.008

func _on_berths_rebuilt() -> void:
	if berth.is_empty():
		return
	var replacement: Dictionary = registry.by_id(String(berth["id"]))
	if replacement.is_empty():
		reset_at_dock()
		return
	if state in [State.Docked, State.Walking]:
		var shift: Vector3 = Vector3(replacement["position"]) - Vector3(berth["position"])
		berth = replacement.duplicate()
		berth["heading"] = heading
		global_position += shift
		if is_walking():
			pilot.walker.global_position += shift
			_last_floor += shift
	elif state in [State.Docking, State.Undocking]:
		_abort_route()
