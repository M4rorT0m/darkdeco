extends Node
## The chase camera stays attached to the current ship position at every speed.
## Flight follows the complete mouse frame without inheriting A/D vehicle roll;
## V switches to the existing driver's eye point, including the ship's full bank.
## Walking retains the painted level shift lens.
## The old workshop camera is still available with --inspect / --pose / --free.

const Sim = preload("res://scripts/sim.gd")
const Builder = preload("res://scripts/builder.gd")
const Inspection = preload("res://speeder/inspection_camera.gd")
const FlightHud = preload("res://speeder/hud.gd")
const SENS := 0.0022
const FLIGHT_DISTANCE := 10.8
const WALK_DISTANCE := 5.5
const CAMERA_RADIUS := 0.30
const COCKPIT_FOV := 78.0
const COCKPIT_NEAR := 0.04

var camera: Camera3D
var vehicle: Node3D
var hud: CanvasLayer
var inspection: Node
var first_person := false
var orbit_yaw := PI / 2.0
var orbit_pitch := 0.0
var _focus := Vector3.ZERO
var _distance := FLIGHT_DISTANCE
var _was_walking := false
var _ready_view := false
var _cockpit_active := false
var _chase_near := 0.1
var _camera_sphere := SphereShape3D.new()


func setup(look, cfg, opts: Dictionary) -> void:
	camera = look.camera
	vehicle = get_tree().get_first_node_in_group("speeder_vehicle")
	if opts.has("inspect") or opts.has("pose") or opts.has("free") or vehicle == null:
		inspection = Inspection.new()
		add_child(inspection)
		inspection.setup(look, cfg, opts)
		set_process(false)
		set_process_unhandled_input(false)
		return
	# Read the vehicle's final visual pose after its own per-frame update.
	process_priority = 100
	_chase_near = camera.near
	_camera_sphere.radius = CAMERA_RADIUS
	camera.projection = Camera3D.PROJECTION_FRUSTUM
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = Builder.H * camera.near / Builder.F
	camera.set_meta("walk_yaw", true)
	orbit_yaw = vehicle.aim_yaw
	orbit_pitch = vehicle.aim_pitch
	hud = FlightHud.new()
	add_child(hud)
	hud.visible = not opts.has("no-hud") and (not Sim.shot_mode or opts.has("hud"))
	_update_view(0.0, true)
	if not Sim.shot_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if Sim.shot_mode or vehicle == null or get_tree().paused:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if vehicle.is_walking():
			orbit_yaw = wrapf(orbit_yaw - event.relative.x * SENS, -PI, PI)
			orbit_pitch = clampf(orbit_pitch - event.relative.y * SENS, -0.35, 0.45)
		else:
			if is_cockpit_view():
				vehicle.steer_cockpit_mouse(event.relative, SENS)
			else:
				vehicle.steer_mouse(event.relative, SENS)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not vehicle.is_walking() and not vehicle.inspection:
			var direction := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
			vehicle.adjust_speed_limit(direction * (event.factor if event.factor > 0.0 else 1.0))
			_update_hud()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_toggle_mouse()
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_V:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not vehicle.is_walking():
				toggle_view()
				get_viewport().set_input_as_handled()
		KEY_TAB:
			_toggle_mouse()
			get_viewport().set_input_as_handled()
		KEY_F3:
			hud.visible = not hud.visible
			get_viewport().set_input_as_handled()
		KEY_R:
			vehicle.reset_at_dock()
			_update_view(0.0, true)
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_instance_valid(vehicle):
		return
	_update_view(delta, not _ready_view)
	_update_hud()


func _update_view(delta: float, snap := false) -> void:
	var walking: bool = vehicle.is_walking()
	var cockpit := is_cockpit_view()
	var mode_changed := cockpit != _cockpit_active or walking != _was_walking
	if mode_changed:
		snap = true
	_cockpit_active = cockpit
	vehicle.set_cockpit_view(cockpit)
	if not walking:
		orbit_yaw = vehicle.aim_yaw
		orbit_pitch = vehicle.aim_pitch
	elif not _was_walking:
		# Preserve the direction of the previous view through the exit transition.
		orbit_yaw = vehicle.aim_yaw if snap or vehicle.world_mode else (camera.global_rotation.y if _ready_view else vehicle.aim_yaw)
		orbit_pitch = 0.0
	_was_walking = walking
	var blend := 1.0 if snap else 1.0 - exp(-5.0 * delta)
	var target: Vector3 = vehicle.focus_position()
	# Smoothing a moving world point makes lag proportional to speed (~13 m at
	# 250 km/h). Seated views share the current ship pose instead of its old path.
	_focus = _focus.lerp(target, blend) if walking else target
	if cockpit:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.near = COCKPIT_NEAR
		camera.fov = COCKPIT_FOV
		camera.frustum_offset = Vector2.ZERO
		camera.global_transform = vehicle.cockpit_transform()
		_ready_view = true
		return
	camera.projection = Camera3D.PROJECTION_FRUSTUM
	camera.near = _chase_near
	camera.size = Builder.H * camera.near / Builder.F
	_distance = lerpf(_distance, WALK_DISTANCE if walking else FLIGHT_DISTANCE, blend)
	var view_frame: Basis = Basis(Vector3.UP, orbit_yaw) if walking else vehicle.aim_basis()
	var desired: Vector3
	if walking:
		desired = _focus + view_frame.z * (_distance * cos(orbit_pitch))
		desired.y += 1.75 - sin(orbit_pitch) * _distance
	else:
		# The boom is constant in the complete aim frame: at +/-90 degrees it never
		# collapses into the model, and continued mouse motion carries it over the pole.
		# A/D rolls only the ship. The camera follows mouse attitude, not ship bank.
		desired = _focus + view_frame.z * _distance + view_frame.y * 3.1
	desired.y = maxf(desired.y, vehicle.minimum_height() - 0.126)
	desired = _clear_camera(_focus, desired)
	camera.global_position = desired
	camera.global_basis = view_frame
	var local_target := view_frame.inverse() * (_focus - desired)
	var depth := maxf(-local_target.z, 0.3)
	camera.frustum_offset = Vector2(local_target.x, local_target.y) * camera.near / depth
	_ready_view = true


func _clear_camera(from: Vector3, to: Vector3) -> Vector3:
	# Sweep a volume, so near-plane corners cannot skim through rails or facades.
	var mask: int = vehicle.collision_mask | (4 if vehicle.is_walking() else 0)
	var query := PhysicsRayQueryParameters3D.create(from, to, mask)
	var exclusions: Array[RID] = []
	if vehicle is CollisionObject3D and not vehicle.is_walking():
		exclusions.append(vehicle.get_rid())
	if is_instance_valid(vehicle.pilot) and is_instance_valid(vehicle.pilot.walker):
		exclusions.append(vehicle.pilot.walker.get_rid())
	query.exclude = exclusions
	var space := vehicle.get_world_3d().direct_space_state
	var motion := to - from
	var sphere := PhysicsShapeQueryParameters3D.new()
	sphere.shape = _camera_sphere
	sphere.transform = Transform3D(Basis.IDENTITY, from)
	sphere.motion = motion
	sphere.margin = 0.02
	sphere.collision_mask = mask
	sphere.exclude = exclusions
	var fraction: float = space.cast_motion(sphere)[0]
	var safe := from + motion * maxf(0.0, fraction - 0.04 / maxf(motion.length(), 0.01)) if fraction < 1.0 else to
	# A sphere sweep ignores initial overlaps. The centre ray still stops a boom
	# aimed into a wall when the player starts very close to that wall.
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var ray_safe: Vector3 = hit.position + hit.normal * (CAMERA_RADIUS + 0.04)
		if from.distance_squared_to(ray_safe) < from.distance_squared_to(safe):
			safe = ray_safe
	return safe


func is_cockpit_view() -> bool:
	return first_person and is_instance_valid(vehicle) and not vehicle.is_walking() and not vehicle.inspection


func toggle_view() -> void:
	if not is_instance_valid(vehicle) or vehicle.is_walking() or vehicle.inspection or get_tree().paused:
		return
	first_person = not first_person
	_update_view(0.0, true)
	_update_hud()


func _update_hud() -> void:
	if hud == null or not hud.visible:
		return
	var walking: bool = vehicle.is_walking()
	var berth: Dictionary = vehicle.waypoint()
	var berth_position: Vector3 = berth["position"]
	var distance: float = vehicle.global_position.distance_to(berth_position)
	# Floating-body thrust can remain nonzero against a wall; show measured travel speed.
	var actual_speed: float = vehicle.get_real_velocity().length() if vehicle.is_flying() else 0.0
	hud.refresh(vehicle.status_text(), vehicle.prompt_text(), actual_speed,
		vehicle.global_position.y, walking, Sim.shot_mode or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, vehicle.speed_limit_kmh(), is_cockpit_view())
	var target := berth_position + Vector3(0, 1.5, 0)
	var screen_size := get_viewport().get_visible_rect().size
	var screen := camera.unproject_position(target)
	var behind := camera.is_position_behind(target)
	var outside := behind or not Rect2(Vector2(90, 90), screen_size - Vector2(180, 240)).has_point(screen)
	var direction := ""
	if outside:
		var to_dock := target - camera.global_position
		var angle := atan2(to_dock.dot(camera.global_basis.x), to_dock.dot(-camera.global_basis.z))
		direction = "◀ " if angle < 0 else "▶ "
		if behind:
			direction = "↶ " if angle < 0 else "↷ "
			screen = Vector2(100.0 if angle < 0 else screen_size.x - 100.0, screen_size.y * 0.45)
		screen.x = clampf(screen.x, 100.0, screen_size.x - 100.0)
		screen.y = clampf(screen.y, 105.0, screen_size.y - 200.0)
	hud.waypoint(screen, direction + String(berth["label"]) + " · %.0f m" % distance,
		not walking and distance > 4.0)


func _toggle_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	if is_instance_valid(vehicle):
		vehicle.set_cockpit_view(false)
	if not Sim.shot_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
