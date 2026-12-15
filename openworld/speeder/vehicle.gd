extends "res://speeder/actors/roadster.gd"
## Land on real nearby surfaces instead of a fixed whitelist. Deck parking takes off
## directly; only a hover berth alongside an edge uses a departure manoeuvre.
const Plan = preload("res://openworld/plan.gd")
const Collisions = preload("res://openworld/speeder/collisions.gd")
const Landing = preload("res://openworld/speeder/landing.gd")
const Parked = preload("res://openworld/speeder/parked.gd")
const Tourer = preload("res://speeder/variants/tourer.gd")
const Cabriolet = preload("res://speeder/variants/cabriolet.gd")
const Workshop = preload("res://speeder/variants/vehicle.gd")
const CLEARANCE := 3.2
const RISE_SECONDS := 0.48

var unattended: Array[Parked] = []
# MERIDIAN has a single second car. The test pier has two.
var parked: Parked:
	get: return unattended.front() if not unattended.is_empty() else null
var atlas: Cabriolet
var _atlas_size := Vector2.ZERO
var deck_drop := 0.0
var _rise_left := 0.0
var model_name := "Speedster"
var driving_atlas: bool:
	get: return model_name == "Atlas"
var _exit_pending := false
var _depart_pending := false
var registry: Node
var landing = Landing.new()
var collision_service: Node
var _candidate: Dictionary = {}
var _candidate_until := 0
var _candidate_origin := Vector3.INF
var _candidate_heading := 0.0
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
	landing.setup(self)
	collision_service = get_tree().get_first_node_in_group("speeder_world_collision")
	var base_opts := opts.duplicate()
	base_opts.erase("start-flight")
	base_opts.erase("start-walking")
	# Both playable fleets use the original Speedster flight model. Keep the
	# scripted getaway and the standalone handling trials on their own settings.
	if Sim.scene in ["openworld", "pier"] and not opts.has("upright-flight"):
		base_opts["classic-flight"] = true
	super.setup(world, base_opts)
	collision_mask = Collisions.FLIGHT_LAYER
	if driving_atlas:
		collision_mask |= 4
		_add_parked(world, "Speedster", Model, registry.original_pad)
		_shadow_node.scale.x *= hull_shape.shape.height / 6.7
		_shadow_node.scale.z *= 1.62
	# Same stair slope tolerance as the established open-world detective.
	pilot.walker.floor_max_angle = deg_to_rad(66.0)
	pilot.walker.fall_reset_y = _floor_level() - 30.0
	if registry.has_signal("rebuilt"):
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

func _build_model(world, geometry: Node3D) -> void:
	# The scripted getaway and the remote yard keep the original alone.
	if Sim.scene != "openworld" or registry.home().id != registry.HOME_ID:
		super._build_model(world, geometry)
		return
	_build_atlas(world, geometry)
	registry.pair_at_meridian(landing.hover_height())

func _build_atlas(world, geometry: Node3D) -> void:
	model_name = "Atlas"
	rear_lights = Tourer.build(world, geometry)
	atlas = Cabriolet.new()
	atlas.setup(world, geometry)
	driver = Driver.build(world, assembly, geometry, 1.0 if world_mode else 0.0)
	var dimensions := Workshop.measure_envelope(assembly)
	_atlas_size = Vector2(dimensions.x, dimensions.y)
	landing.set_envelope(_atlas_size)
	deck_drop = maxf(0.0, landing.hover_height() + dimensions.z - Workshop.ATLAS_DECK_GAP)

func _add_parked(world, title: String, body: GDScript, pad: Dictionary) -> Parked:
	var car := Parked.new()
	car.name = "Parked" + title
	car.model_name = title
	get_parent().add_child(car)
	car.setup(world, self, pad, body)
	unattended.append(car)
	return car

func _exchange_vehicles(car: Parked) -> void:
	car.exchange(self)
	var hull := hull_shape.shape as CylinderShape3D
	landing.set_envelope(Vector2(hull.height, hull.radius))
	_rise_left = 0.0
	_update_visual(0.0)

func reset_at_dock() -> void:
	_exit_pending = false
	_depart_pending = false
	_rise_left = 0.0
	for car in unattended:
		if car.model_name == "Atlas":
			_exchange_vehicles(car)
			break
	for car in unattended:
		var pad := _home_pad(car.model_name)
		if not pad.is_empty():
			car.move_to(pad)
	if atlas:
		atlas.set_pose(atlas.roof_amount, 0.0)
		if not parked:
			# Base setup creates its standard hull after building the model.
			hull_shape.shape.height = _atlas_size.x
			hull_shape.shape.radius = _atlas_size.y
	berth = registry.home().duplicate()
	berth["ground"] = true
	_invalidate_candidate()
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
	reset_attitude()
	if is_instance_valid(pilot):
		pilot.hide_pilot()
		driver.visible = _show_driver
		_exit_vehicle()
	_update_visual(0.0)

func _home_pad(_title: String) -> Dictionary:
	return registry.original_pad

func walk_camera_scale() -> float:
	# Frame both cars on the forecourt. Blend back to the usual walking
	# distance when leaving the pair or when either car has flown away.
	if not parked or berth.get("dynamic", false) or parked.berth.get("dynamic", false):
		return 1.0
	var midpoint := (global_position + parked.global_position) * 0.5
	var distance := focus_position().distance_to(midpoint)
	return lerpf(2.04, 1.0, smoothstep(2.5, 6.5, distance))

func _unhandled_input(event: InputEvent) -> void:
	if driving_atlas and not is_walking() and not Sim.shot_mode and not get_tree().paused \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_C:
				atlas.roof_closed = not atlas.roof_closed
				get_viewport().set_input_as_handled()
				return
			KEY_T:
				if state == State.Docked and not _exit_pending and not _depart_pending:
					if atlas.doors_open or _doors_clear():
						atlas.doors_open = not atlas.doors_open
					else:
						_note("Zu wenig Platz für die Türen")
				get_viewport().set_input_as_handled()
				return
	super._unhandled_input(event)

func _doors_clear() -> bool:
	var sweep := BoxShape3D.new()
	sweep.size = Vector3(1.70, 0.96, 1.62)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sweep
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	for side: float in [-1.0, 1.0]:
		query.transform = assembly.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.87, 0.92, side * 1.77))
		if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return false
	return true

func _closing_doors() -> bool:
	if not driving_atlas:
		return false
	atlas.doors_open = false
	return atlas.door_amount > 0.0

func advance(delta: float, command: Vector3, brake: bool, roll_input := 0.0, yaw_input := 0.0) -> void:
	_notice_time = maxf(0.0, _notice_time - delta)
	if atlas:
		atlas.advance(delta)
		if not atlas.door_moving():
			if _exit_pending:
				_exit_pending = false
				_exit_vehicle()
			elif _depart_pending:
				_depart_pending = false
				begin_undock()
	match state:
		State.Flight:
			_rise_left = maxf(0.0, _rise_left - delta)
			_fly(delta, command, brake, roll_input, yaw_input)
		State.Docking, State.Undocking: _berth_transition(delta)
		State.Docked, State.Walking:
			var moving := command.length_squared() > 0.0 or not is_zero_approx(yaw_input)
			if state == State.Docked and is_ground_parked() and not brake and moving:
				if _closing_doors():
					_update_visual(delta)
					return
				_start_ground_flight()
				_fly(delta, command, false, roll_input, yaw_input)
				_update_visual(delta)
				return
			velocity = Vector3.ZERO
			global_position = berth["position"]
			rotation.y = heading - PI / 2.0
			if is_walking():
				pilot.walker.collision_mask = _walker_mask_at(pilot.walker.global_position)
				if pilot.walker.is_on_floor():
					_last_floor = pilot.walker.global_position
				elif pilot.walker.global_position.y < _last_floor.y - 15.0:
					pilot.show_at(_last_floor + Vector3.UP * 0.03, pilot.walker.yaw)
	_update_visual(delta)

func _walker_mask_at(point: Vector3) -> int:
	return collision_service.walker_mask_at(point)

func _floor_level() -> float:
	return Plan.ground_y()

func minimum_height() -> float:
	var floor_y := _floor_level() + landing.hover_height()
	if is_instance_valid(hull_shape) and hull_shape.shape is CylinderShape3D:
		# The city's very large floor triangles can leave a pitched cylinder partly
		# penetrating after a slide. Keep its actual lower edge above that floor;
		# the existing hover height still applies when the hull is level.
		var hull: CylinderShape3D = hull_shape.shape
		var frame := hull_shape.global_basis
		var extent_y := hull.height * .5 * absf(frame.y.y) + hull.radius * Vector2(frame.x.y, frame.z.y).length()
		var center_y := hull_shape.global_position.y - global_position.y
		floor_y = maxf(floor_y, _floor_level() + extent_y - center_y + safe_margin)
	return floor_y

func interact() -> void:
	match state:
		State.Flight:
			_refresh_candidate(true)
			var reason := docking_obstacle()
			if not reason.is_empty():
				_note(reason)
				return
			var candidate: Dictionary = _candidate.duplicate()
			var parking_yaw: float = candidate["heading"]
			var target: Vector3 = candidate["position"]
			# Already resting over a floor: F gets out without a docking lift or glide.
			if bool(candidate.get("ground", false)) and global_position.distance_to(target) < 0.65 and velocity.length() < 0.4:
				if _pose_clear(target, parking_yaw):
					berth = candidate
					global_position = target
					heading = parking_yaw
					rotation.y = heading - PI / 2.0
					_visual_pitch = 0.0
					_visual_bank = 0.0
					roll.reset()
					velocity = Vector3.ZERO
					state = State.Docked
					aim_yaw = heading
					aim_pitch = 0.0
					reset_attitude()
					_exit_vehicle()
					return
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
		State.Docked:
			if _closing_doors():
				_depart_pending = false
				_exit_pending = true
			else:
				_exit_vehicle()
		State.Walking:
			# riding a lift (openworld/lift/lift.gd): the key is the lift's, the speeder does not board
			var choice := _boarding_target()
			if choice >= 0 and not has_meta("lift_ride"):
				if choice > 0:
					_exchange_vehicles(unattended[choice - 1])
				pilot.hide_pilot()
				driver.visible = _show_driver
				state = State.Docked
				aim_yaw = heading
				aim_pitch = 0.0
				_space_armed = false

func docking_obstacle() -> String:
	if velocity.length() > DOCK_SPEED:
		return "Zum Landen abbremsen · " + ("Ctrl" if upright_flight() else "Leertaste")
	_refresh_candidate()
	if _candidate.is_empty():
		return "Langsam über oder neben eine Terrasse fliegen"
	return ""

func is_ground_parked() -> bool:
	return bool(berth.get("ground", false))

func _start_ground_flight() -> void:
	_rise_left = RISE_SECONDS if deck_drop > 0.0 else 0.0
	state = State.Flight
	velocity = Vector3.ZERO
	_route.clear()
	_space_armed = false
	_invalidate_candidate()
	reset_attitude()

func _invalidate_candidate() -> void:
	_candidate.clear()
	_candidate_until = 0
	_candidate_origin = Vector3.INF

func _refresh_candidate(force := false) -> void:
	var now := Time.get_ticks_msec()
	# A landing search is useful only at approach speed; avoid expensive queries in transit.
	if not force and velocity.length() > DOCK_SPEED + 1.0:
		_candidate.clear()
		_candidate_until = now + 250
		return
	if not force and now < _candidate_until and global_position.distance_to(_candidate_origin) < 1.0 and absf(wrapf(heading - _candidate_heading, -PI, PI)) < 0.15:
		return
	_candidate = landing.find(global_position, heading)
	_candidate_origin = global_position
	_candidate_heading = heading
	_candidate_until = now + 250

func _exit_points() -> Array[Vector3]:
	return landing.exits(berth, heading) if bool(berth.get("dynamic", false)) else registry.exit_points(berth, heading)

func begin_undock() -> void:
	if state != State.Docked or is_ground_parked():
		return
	if _closing_doors():
		_exit_pending = false
		_depart_pending = true
		return
	var at: Vector3 = berth["position"]
	var points: Array[Vector3] = [at + Vector3.UP * CLEARANCE, at + Vector3(berth["depart"])]
	var yaws: Array[float] = [heading, heading]
	if not _route_clear(points, yaws):
		_note("Abflug versperrt · zunächst Platz schaffen")
		return
	_start_route(points, yaws, false)

func _start_route(points: Array[Vector3], yaws: Array[float], landing: bool) -> void:
	if state == State.Flight:
		_prepare_berth_attitude()
	_route = points
	_route_yaws = yaws
	_route_index = 0
	_landing = landing
	state = State.Docking if landing else State.Undocking
	velocity = Vector3.ZERO
	_visual_pitch = 0.0
	_visual_bank = 0.0
	aim_yaw = heading
	aim_pitch = 0.0
	reset_attitude()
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
	query.collision_mask = collision_mask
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
	for point: Vector3 in _exit_points():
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
	pilot.walker.collision_mask = _walker_mask_at(exit_at)
	_last_floor = exit_at
	var driver_side := Basis(Vector3.UP, heading - PI / 2.0) * Vector3.BACK
	var side := 1.0 if (exit_at - global_position).dot(driver_side) >= 0.0 else -1.0
	aim_yaw = heading - side * 0.65
	if driving_atlas and berth.get("id") == registry.HOME_ID:
		aim_yaw = PI
	aim_pitch = 0.0

func _exit_clear(at: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at - Vector3.UP * 0.3, 9)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y < 0.65:
		return false
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.26
	capsule.height = 1.8
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.94)
	query.collision_mask = 13
	query.exclude = [pilot.walker.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _entry_distance(place: Dictionary) -> float:
	var points: Array[Vector3] = landing.exits(place, place.heading) if place.get("dynamic", false) else registry.exit_points(place, place.heading)
	var best := INF
	for point: Vector3 in points:
		best = minf(best, pilot.walker.global_position.distance_to(point))
	return best

func _boarding_target() -> int:
	# Index zero is the controller's current car. Positive indices select a parked one.
	var nearest := _entry_distance(berth)
	var choice := 0
	for i in unattended.size():
		var distance := _entry_distance(unattended[i].berth)
		if distance < nearest:
			nearest = distance
			choice = i + 1
	return choice if nearest < 1.5 else -1

func waypoint() -> Dictionary:
	if state != State.Flight:
		return berth
	_refresh_candidate()
	return _candidate if not _candidate.is_empty() else {"position": global_position, "label": ""}

func status_text() -> String:
	if _notice_time > 0.0:
		return _notice
	match state:
		State.Walking: return "ZU FUSS · " + String(berth.get("label", "MERIDIAN"))
		State.Docked: return "GEPARKT · " + String(berth["label"])
		State.Docking: return ("LANDEN · " if is_ground_parked() else "ANLEGEN · ") + String(berth["label"])
		State.Undocking: return "ABLEGEN"
	return super.status_text()

func prompt_text() -> String:
	match state:
		State.Walking:
			var choice := _boarding_target()
			if choice < 0:
				return "Zum Speeder gehen, um einzusteigen"
			return "F · In den %s einsteigen" % (model_name if choice == 0 else unattended[choice - 1].model_name)
		State.Docked:
			if _exit_pending or _depart_pending or (driving_atlas and not atlas.doors_open and atlas.door_moving()):
				return "Türen schließen"
			var features := "     C · Verdeck     T · Türen" if driving_atlas else ""
			if is_ground_parked():
				return "W / %s · Start     F · Aussteigen" % ("Leertaste" if upright_flight() else "E") + features
			return "Leertaste · Ablegen     F · Aussteigen" + features
		State.Flight:
			var reason := docking_obstacle()
			if not reason.is_empty():
				return reason
			if bool(_candidate.get("ground", false)):
				return "F · Aussteigen" if global_position.distance_to(_candidate["position"]) < 0.65 and velocity.length() < 0.4 else "F · Landen"
			return "F · Anlegen"
	return ""

func _note(message: String) -> void:
	_notice = message
	_notice_time = 3.0

## The flight cylinder reserves room to roll. On a solid deck, settle the
## coachwork, driver and eye point together inside that reserved space.
## A side berth already places the sill beside the jetty.
func _boarding_drop() -> float:
	if deck_drop <= 0.0 or not is_ground_parked():
		return 0.0
	match state:
		State.Walking, State.Docked:
			return deck_drop
		State.Docking:
			if _route_index == _route.size() - 1:
				return deck_drop * (1.0 - smoothstep(0.0, 0.9, global_position.y - berth.position.y))
		State.Flight:
			if _rise_left > 0.0:
				# Banking immediately after launch needs the clearance sooner.
				var bank := absf(sin(roll.angle + _visual_bank))
				var hull := hull_shape.shape as CylinderShape3D
				var room := deck_drop - hull.radius * bank - 0.5 * hull.height * absf(sin(_visual_pitch))
				return clampf(room, 0.0, deck_drop * smoothstep(0.0, RISE_SECONDS, _rise_left))
	return 0.0

func focus_position() -> Vector3:
	return super.focus_position() - Vector3.UP * (0.0 if is_walking() else _boarding_drop())

func _update_visual(delta: float) -> void:
	super._update_visual(delta)
	if delta > 0.0:
		for car in unattended:
			car.geometry.get_node("Rotors").advance(delta, false, 0.0)
	assembly.position.y -= _boarding_drop()
	if is_instance_valid(_shadow_node):
		_shadow_node.visible = state in [State.Docked, State.Walking]
		if not berth.is_empty():
			_shadow_node.global_position.y = float(berth["deck_y"]) + 0.008

func _on_berths_rebuilt() -> void:
	if berth.is_empty():
		return
	_invalidate_candidate()
	if parked and not parked.berth.get("dynamic", false) and not registry.original_pad.is_empty():
		parked.move_to(registry.original_pad if driving_atlas else registry.home())
	if bool(berth.get("dynamic", false)):
		collision_service.refresh()
		if state in [State.Docking, State.Undocking]:
			_abort_route()
		elif state in [State.Docked, State.Walking] and not landing.validate(berth):
			reset_at_dock()
		return
	var replacement: Dictionary = registry.by_id(String(berth["id"]))
	if parked and not driving_atlas:
		replacement = registry.original_pad
	if replacement.is_empty():
		reset_at_dock()
		return
	if state in [State.Docked, State.Walking]:
		var shift: Vector3 = Vector3(replacement["position"]) - Vector3(berth["position"])
		berth = replacement.duplicate()
		berth["heading"] = heading
		berth["ground"] = true
		global_position += shift
		if is_walking():
			pilot.walker.global_position += shift
			_last_floor += shift
	elif state in [State.Docking, State.Undocking]:
		_abort_route()
