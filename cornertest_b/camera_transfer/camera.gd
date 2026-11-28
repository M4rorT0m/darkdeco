extends Node
## Movement port from the saved junction/camera.gd: same follow damping, orbit controls,
## zoom, overview and wall avoidance. Only the neutral path is fitted to GitHub's stairs.
## The original GitHub rail supplies safe neutral offsets; the pivot follows the REAL
## player, including side paths. No world mesh, navigation or actor is changed.
## --junction-view=entry|corner|across|reverse|overview; --orbit=degrees turns right.
## --junction-distance=meters, --junction-pitch=degrees (positive looks down), --no-hud.
## --rail=S retains GitHub's METRES (or "end"); set_debug_progress uses 0..1 for QA.

const Sim = preload("res://scripts/sim.gd")
const OriginalRail = preload("res://cornertest/camera_rail.gd")
const WALK_ARM := Vector3(-19.293, 4.0, 34.667)
const WALK_TARGET_HEIGHT := 1.2
const OVERVIEW_CENTER := Vector3(40.0, 35.0, -85.0)
const TURN_SPEED := 0.96
const WALL_MARGIN := 0.35

var camera: Camera3D
var player: CharacterBody3D
var overview := false
var _walk_yaw := 0.0
var _walk_pitch := 0.0
var _walk_distance := WALK_ARM.length()
var _overview_yaw := deg_to_rad(-10.0)
var _overview_pitch := deg_to_rad(-72.0)
var _overview_distance := 400.0
var _yaw := 0.0
var _pitch := 0.0
var _distance := WALK_ARM.length()
var _arm_length := WALK_ARM.length()
var _pivot := Vector3.ZERO
var _overview_center := OVERVIEW_CENTER
var _dragging := false
var _frozen := false
var _camera_mask: int = 1 << 20   # camera-only copies of existing opaque surfaces
var _walk_lens: Dictionary = {}
var _status: Label
var _initialized := false
var _options: Dictionary = {}
var _debug_log := false
var _log_frames := 0
var _manual_orbit := false
var s_cam := 0.0   # Public METRES: the unchanged GitHub people actor reads this.
var _route_math: Node
var _neutral_arm := WALK_ARM
var _target_neutral_arm := WALK_ARM
var _zoom_factor := 1.0
var _forced_progress := 0.0
var _fixed_pose: Array = []


func setup(look, cfg: GDScript, opts: Dictionary) -> void:
	camera = look.camera
	_options = opts
	_frozen = Sim.shot_mode
	player = get_tree().get_first_node_in_group("player") as CharacterBody3D
	_route_math = OriginalRail.new()
	_route_math.call("_measure")
	camera.set_meta("walk_yaw", true)
	add_to_group("junction_camera")
	_walk_lens = {"projection": camera.projection, "size": camera.size,
		"frustum_offset": camera.frustum_offset, "near": camera.near, "fov": camera.fov}
	var constants := cfg.get_script_constant_map()
	if constants.has("JUNCTION_CENTER"):
		_overview_center = constants["JUNCTION_CENTER"]
	if constants.has("CAMERA_COLLISION_MASK"):
		_camera_mask = int(constants["CAMERA_COLLISION_MASK"])
	_build_camera_collision()
	_debug_log = opts.has("junction-log")
	set_debug_view(String(opts.get("junction-view", "entry")))
	if opts.has("rail"):
		var rail_arg := String(opts["rail"])
		var meters: float = _route_math.length() if rail_arg == "end" else float(rail_arg)
		set_debug_progress(meters / _route_math.length())
	if opts.has("orbit"):
		_manual_orbit = true
		_set_target_yaw(-deg_to_rad(float(opts["orbit"])))
	if opts.has("junction-pitch"):
		_manual_orbit = true
		_set_target_pitch(-deg_to_rad(float(opts["junction-pitch"])))
	if opts.has("junction-distance"):
		_set_target_distance(float(opts["junction-distance"]))
	_apply_projection()
	_snap_to_targets()
	if opts.has("pose"):
		for part in String(opts["pose"]).split(","):
			_fixed_pose.append(float(part))
		if _fixed_pose.size() < 4:
			_fixed_pose.clear()
			push_error("[cornertest] --pose needs x,y,z,yaw")
		_place_camera(0.0)
	if opts.has("inside-check"):
		_inside_check()
	if not opts.has("no-hud") and (not opts.has("shot") or opts.has("hud")):
		_make_hud()
	print("[junction] view=%s camera=%s yaw=%.2f; one scene, free orbit" % [
		String(opts.get("junction-view", "entry")), camera.position, rad_to_deg(camera.rotation.y)])


func set_debug_view(view_name: String) -> void:
	_fixed_pose.clear()
	overview = view_name == "overview"
	_manual_orbit = false
	_zoom_factor = 1.0
	var progress := route_progress(player.global_position) if player else _forced_progress
	_update_route_view(progress)
	if overview:
		_overview_yaw = deg_to_rad(-10.0)
		_overview_pitch = deg_to_rad(-72.0)
		_overview_distance = 400.0
	elif view_name == "reverse":
		_walk_yaw += PI
		_manual_orbit = true
	if camera:
		_apply_projection()
		_snap_to_targets()


static func route_points() -> Array[Vector3]:
	var points: Array[Vector3] = []
	points.assign(OriginalRail.ROUTE)
	return points


static func corner_point() -> Vector3:
	return OriginalRail.ROUTE[5]


static func route_progress(point: Vector3) -> float:
	var route := route_points()
	var along := 0.0
	var best := INF
	var answer := 0.0
	for index in range(1, route.size()):
		var a: Vector3 = route[index - 1]
		var ab: Vector3 = route[index] - a
		var t := clampf((point - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var distance_squared := point.distance_squared_to(a + t * ab)
		if distance_squared < best:
			best = distance_squared
			answer = along + t * ab.length()
		along += ab.length()
	return answer / along


func set_debug_progress(s: float) -> void:
	# Explicit screenshot/sweep hook only. Interactive play never calls or teleports here.
	var progress := clampf(s, 0.0, 1.0)
	_forced_progress = progress
	var lengths: Array[float] = []
	var total := 0.0
	var route := route_points()
	for index in range(1, route.size()):
		var length: float = route[index - 1].distance_to(route[index])
		lengths.append(length)
		total += length
	var remaining := progress * total
	var at: Vector3 = route[-1]
	var heading := PI
	for index in lengths.size():
		if remaining <= lengths[index] or index == lengths.size() - 1:
			var a: Vector3 = route[index]
			var b: Vector3 = route[index + 1]
			at = a.lerp(b, clampf(remaining / lengths[index], 0.0, 1.0))
			heading = atan2(b.x - a.x, b.z - a.z)
			break
		remaining -= lengths[index]
	if player:
		player.global_position = at
		player.velocity = Vector3.ZERO
		player.yaw = heading
		player.gait = 0.0
		player._apply_pose(0.0)
	_frozen = true
	overview = false
	_manual_orbit = false
	_zoom_factor = 1.0
	s_cam = progress * total
	_update_route_view(progress)
	_apply_projection()
	_snap_to_targets()


func _unhandled_input(event: InputEvent) -> void:
	if _frozen:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = event.pressed
			get_viewport().set_input_as_handled()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var factor := 0.87 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.87
			_set_target_distance(_target_distance() * factor)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		if not overview:
			_manual_orbit = true
		_set_target_yaw(_target_yaw() - event.relative.x * 0.006)
		_set_target_pitch(_target_pitch() - event.relative.y * 0.004)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_TAB:
			overview = not overview
			_dragging = false
			_apply_projection()
			_snap_to_targets()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_R:
			# Reset the view only. The detective stays where the user walked.
			set_debug_view("entry")
			get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if not camera:
		return
	var progress := route_progress(player.global_position) if player else _forced_progress
	var blend := 1.0 if _frozen else 1.0 - exp(-10.0 * delta)
	s_cam = lerpf(s_cam, progress * _route_math.length(), blend)
	if not _frozen:
		var turn := float(Input.is_physical_key_pressed(KEY_Q)) - float(Input.is_physical_key_pressed(KEY_E))
		if turn != 0.0:
			if not overview:
				_manual_orbit = true
			_set_target_yaw(_target_yaw() + turn * TURN_SPEED * delta)
		if not overview and not _manual_orbit and player:
			# Normal play follows the same spatial bend as the debug sweep until the user orbits.
			_update_route_view(progress)
	_yaw = lerp_angle(_yaw, _target_yaw(), blend)
	_pitch = lerpf(_pitch, _target_pitch(), blend)
	_distance = lerpf(_distance, _target_distance(), blend)
	var target := _target_pivot()
	_pivot = target if _frozen else _pivot.lerp(target, blend)
	_place_camera(delta)
	_log_frames += 1
	if _debug_log and _log_frames % 60 == 0:
		print("[junction] camera=%s yaw=%.2f pitch=%.2f arm=%.2f player=%s floor=%s" % [
			camera.position, rad_to_deg(_yaw), rad_to_deg(_pitch), _arm_length,
			player.global_position if player else Vector3.ZERO, player.is_on_floor() if player else false])
	if _status:
		_status.text = ("ÜBERSICHT" if overview else "GEHANSICHT") + "  ·  " + \
			"WASD/Pfeile: gehen   Umschalt: laufen   Rechts ziehen / Q E: drehen   Rad: Abstand   Tab: Ansicht   R: Autoansicht"


func _apply_projection() -> void:
	if overview:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 55.0
	else:
		camera.projection = _walk_lens["projection"]
		camera.size = _walk_lens["size"]
		camera.frustum_offset = _walk_lens["frustum_offset"]
		camera.fov = _walk_lens["fov"]
	camera.near = _walk_lens["near"]


func _update_route_view(progress: float) -> void:
	var meters: float = progress * _route_math.length()
	var pose: Array = _route_math.pose_at(meters)
	var on_route: Vector3 = _route_math.route_point(meters) + Vector3.UP * WALK_TARGET_HEIGHT
	var neutral_position := Vector3(pose[0], pose[1], pose[2])
	_walk_yaw = -deg_to_rad(float(pose[3]))
	_walk_pitch = 0.0
	_target_neutral_arm = Basis(Vector3.UP, _walk_yaw).inverse() * (neutral_position - on_route)
	_walk_distance = clampf(_target_neutral_arm.length() * _zoom_factor, 8.0, 90.0)


func _target_pivot() -> Vector3:
	if overview:
		return _overview_center
	var at: Vector3 = player.global_position if player else _route_math.route_point(_forced_progress * _route_math.length())
	return at + Vector3.UP * WALK_TARGET_HEIGHT


func _snap_to_targets() -> void:
	_yaw = _target_yaw()
	_pitch = _target_pitch()
	_distance = _target_distance()
	_arm_length = _distance
	_neutral_arm = _target_neutral_arm
	_pivot = _target_pivot()
	_initialized = false
	_place_camera(0.0)


func _place_camera(delta: float) -> void:
	if not _fixed_pose.is_empty():
		camera.position = Vector3(_fixed_pose[0], _fixed_pose[1], _fixed_pose[2])
		camera.rotation = Vector3(-deg_to_rad(float(_fixed_pose[4])) if _fixed_pose.size() > 4 else 0.0,
			-deg_to_rad(float(_fixed_pose[3])), 0.0)
		return
	var basis := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch)
	var blend := 1.0 if _frozen or not _initialized else 1.0 - exp(-10.0 * delta)
	_neutral_arm = _neutral_arm.lerp(_target_neutral_arm, blend)
	var local_arm := Vector3.BACK if overview else _neutral_arm.normalized()
	var offset := basis * local_arm * _distance
	var desired := _pivot + offset
	var allowed := _safe_arm(_pivot, desired, basis)
	# Retract immediately before a wall; only extension is damped. No position lerp through walls.
	if _frozen or not _initialized or allowed < _arm_length:
		_arm_length = allowed
	else:
		_arm_length = lerpf(_arm_length, allowed, 1.0 - exp(-7.0 * delta))
	camera.global_transform = Transform3D(basis, _pivot + offset.normalized() * _arm_length)
	_initialized = true


func _safe_arm(pivot: Vector3, desired: Vector3, basis: Basis) -> float:
	var length := pivot.distance_to(desired)
	if overview:
		# Model overview is deliberately outside the walk camera's obstruction constraint.
		return length
	var space := camera.get_world_3d().direct_space_state
	var excluded: Array[RID] = []
	if player:
		excluded.append(player.get_rid())
	var allowed := length
	# Center plus near-plane corners. The side rays protect the near clip plane at a corner.
	for corner in [Vector2.ZERO, Vector2(-0.22, -0.14), Vector2(0.22, -0.14), Vector2(-0.22, 0.14), Vector2(0.22, 0.14)]:
		var endpoint: Vector3 = desired + basis * Vector3(corner.x, corner.y, 0.0)
		var query := PhysicsRayQueryParameters3D.create(pivot, endpoint, _camera_mask, excluded)
		query.collide_with_areas = false
		query.hit_from_inside = true
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			var hit_position: Vector3 = hit["position"]
			var fraction := pivot.distance_to(hit_position) / maxf(pivot.distance_to(endpoint), 0.001)
			allowed = minf(allowed, maxf(0.0, length * fraction - WALL_MARGIN))
	return allowed


func _target_yaw() -> float:
	return _overview_yaw if overview else _walk_yaw


func _target_pitch() -> float:
	return _overview_pitch if overview else _walk_pitch


func _target_distance() -> float:
	return _overview_distance if overview else _walk_distance


func _set_target_yaw(value: float) -> void:
	if overview:
		_overview_yaw = wrapf(value, -PI, PI)
	else:
		_walk_yaw = wrapf(value, -PI, PI)


func _set_target_pitch(value: float) -> void:
	if overview:
		_overview_pitch = clampf(value, deg_to_rad(-75.0), deg_to_rad(-10.0))
	else:
		_walk_pitch = clampf(value, deg_to_rad(-55.0), deg_to_rad(15.0))


func _set_target_distance(value: float) -> void:
	if overview:
		_overview_distance = clampf(value, 50.0, 400.0)
	else:
		_walk_distance = clampf(value, 8.0, 90.0)
		_zoom_factor = _walk_distance / maxf(_target_neutral_arm.length(), 0.01)


func _exit_tree() -> void:
	if is_instance_valid(_route_math):
		_route_math.free()


func _build_camera_collision() -> void:
	# Camera sensors only: reuse exact meshes; do not edit the world's rendering or nav.
	var world: Node = get_parent().get("world")
	if world == null:
		return
	var count := 0
	for region_name in ["left_building", "right_upper", "right_edge", "shop", "junction",
		"walkway", "left_bridge", "train_bridge", "chasm", "east_street"]:
		var region: Node = world.get_node_or_null(region_name)
		if region == null:
			continue
		for child in region.get_children():
			var mesh := child as MeshInstance3D
			if mesh == null or mesh.name != "surfaces" or mesh.mesh == null:
				continue
			var shape := mesh.mesh.create_trimesh_shape() as ConcavePolygonShape3D
			shape.backface_collision = true
			var body := StaticBody3D.new()
			body.name = "CameraOnly_" + region_name
			body.collision_layer = _camera_mask
			body.collision_mask = 0
			var collision := CollisionShape3D.new()
			collision.shape = shape
			body.add_child(collision)
			add_child(body)
			body.global_transform = mesh.global_transform
			count += 1
	print("[camera_transfer] %d camera-only obstruction meshes; original world unchanged" % count)


func _inside_check() -> void:
	# Preserve the upstream render diagnostic without relying on current_scene in _ready.
	var shader := Shader.new()
	shader.code = "shader_type spatial;\nrender_mode unshaded, cull_front, fog_disabled, shadows_disabled;\nvoid fragment() { ALBEDO = vec3(1.0, 0.0, 1.0); }\n"
	var material := ShaderMaterial.new()
	material.shader = shader
	var world: Node = get_parent().get("world")
	var todo: Array[Node] = [world]
	while not todo.is_empty():
		var node: Node = todo.pop_back()
		for child in node.get_children():
			todo.append(child)
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null or mesh.name not in ["surfaces", "windows"]:
			continue
		var twin := MeshInstance3D.new()
		twin.mesh = mesh.mesh
		twin.material_override = material
		mesh.add_child(twin)


func _make_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "JunctionControls"
	layer.layer = 105
	add_child(layer)
	var bar := PanelContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -36.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.04, 0.05, 0.90)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	bar.add_theme_stylebox_override("panel", style)
	layer.add_child(bar)
	_status = Label.new()
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.add_theme_font_size_override("font_size", 14)
	_status.add_theme_color_override("font_color", Color("#b9c7c9"))
	bar.add_child(_status)
