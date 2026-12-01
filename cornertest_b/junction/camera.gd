extends Node
## Spatial auto-follow plus manual orbit; no scene switching.
## Walk view: original city lens; initial camera (0,7,-22) for home (19.293,0,-66).
## Overview: centered perspective orbit around the junction, independent of the walker.
## --junction-view=entry|corner|across|reverse|overview; --orbit=degrees turns right.
## --junction-distance=meters, --junction-pitch=degrees (positive looks down), --no-hud.
## --rail=S freezes a single spatial route pose for inspecting the camera, 0..1.

const Sim = preload("res://scripts/sim.gd")
const Layout = preload("res://cornertest_b/junction/layout.gd")
const WALK_ARM := Vector3(-19.293, 5.8, 44.0)
const WALK_TARGET_HEIGHT := 1.2
const OVERVIEW_CENTER := Vector3(15.0, 50.0, -130.0)
const BANK_YAW := -0.9838811174   # direction (+.832283, 0, -.554351), along the same railway/canyon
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
var _camera_mask: int = 2   # buildings only: path/floor/railing layer 1 must not collapse the orbit
var _walk_lens: Dictionary = {}
var _status: Label
var _initialized := false
var _options: Dictionary = {}
var _debug_log := false
var _log_frames := 0
var _manual_orbit := false
var _pass_height_blend := 0.0


func setup(look, cfg: GDScript, opts: Dictionary) -> void:
	camera = look.camera
	_options = opts
	_frozen = Sim.shot_mode
	player = get_tree().get_first_node_in_group("player") as CharacterBody3D
	camera.set_meta("walk_yaw", true)
	add_to_group("junction_camera")
	_walk_lens = {"projection": camera.projection, "size": camera.size,
		"frustum_offset": camera.frustum_offset, "near": camera.near, "fov": camera.fov}
	var constants := cfg.get_script_constant_map()
	if constants.has("JUNCTION_CENTER"):
		_overview_center = constants["JUNCTION_CENTER"]
	if constants.has("CAMERA_COLLISION_MASK"):
		_camera_mask = int(constants["CAMERA_COLLISION_MASK"])
	_debug_log = opts.has("junction-log")
	set_debug_view(String(opts.get("junction-view", "entry")))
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
	if opts.has("rail"):
		set_debug_progress(float(opts["rail"]))
	if not opts.has("no-hud") and (not opts.has("shot") or opts.has("hud")):
		_make_hud()
	print("[junction] view=%s camera=%s yaw=%.2f; one scene, free orbit" % [
		String(opts.get("junction-view", "entry")), camera.position, rad_to_deg(camera.rotation.y)])


func set_debug_view(view_name: String) -> void:
	overview = view_name == "overview"
	_manual_orbit = view_name != "entry"
	_pass_height_blend = 0.0
	match view_name:
		"corner":
			_walk_yaw = deg_to_rad(-75.0)
			_walk_pitch = 0.0
			_pass_height_blend = 1.0
		"across":
			_walk_yaw = BANK_YAW
			_walk_pitch = deg_to_rad(-3.0)
			_walk_distance = WALK_ARM.length()
		"reverse":
			_walk_yaw = BANK_YAW + PI
			_walk_pitch = deg_to_rad(-3.0)
		"overview":
			_overview_yaw = deg_to_rad(-10.0)
			_overview_pitch = deg_to_rad(-72.0)
			_overview_distance = 400.0
		_:
			_walk_yaw = 0.0
			_walk_pitch = 0.0
			_walk_distance = WALK_ARM.length()
	if camera:
		_apply_projection()
		_snap_to_targets()


static func route_points() -> Array[Vector3]:
	# Diagnostic route around the UNCHANGED original stair/gallery and under its annex.
	# The x15.2 passage is a low-clearance spike limitation, not a finished doorway.
	return [Vector3(19.293, 0, -66), Vector3(16.1, 0, -74),
		Vector3(16.9, 0, -84), Vector3(16.9, 0, -88.2),
		Vector3(15.2, 0, -90.4), Vector3(15.2, 0, -93.8),
		Layout.point_on_bank(19.0, -25.5), Layout.point_on_bank(38.0, -26.0), Layout.point_on_bank(65.0, -26.0)]


static func corner_point() -> Vector3:
	return Layout.point_on_bank(19.0, -25.5)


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
	_update_route_view(progress)
	_walk_distance = WALK_ARM.length()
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
	if not _frozen:
		var turn := float(Input.is_physical_key_pressed(KEY_Q)) - float(Input.is_physical_key_pressed(KEY_E))
		if turn != 0.0:
			_manual_orbit = true
			_set_target_yaw(_target_yaw() + turn * TURN_SPEED * delta)
		if not overview and not _manual_orbit and player:
			# Normal play follows the same spatial bend as the debug sweep until the user orbits.
			var progress := route_progress(player.global_position)
			_update_route_view(progress)
	var blend := 1.0 if _frozen else 1.0 - exp(-10.0 * delta)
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
			"WASD/Pfeile: gehen   Umschalt: laufen   Rechts ziehen / Q E: drehen   Rad: Abstand   Tab: Ansicht   R: Autoansicht   M: Szenen"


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
	# Move to the canyon side BEFORE the player passes the opaque original d93 wall.
	# A 75-degree lead briefly sees the annex from the north, then returns to bank heading.
	var lead := deg_to_rad(-75.0) * smoothstep(0.06, 0.245, progress)
	_walk_yaw = lerpf(lead, BANK_YAW, smoothstep(0.44, 0.68, progress))
	_walk_pitch = deg_to_rad(-3.0) * smoothstep(0.48, 0.78, progress)
	_pass_height_blend = smoothstep(0.12, 0.24, progress) * (1.0 - smoothstep(0.48, 0.68, progress))


func _target_pivot() -> Vector3:
	if overview:
		return _overview_center
	return (player.global_position if player else Vector3(19.293, 0, -66)) + Vector3.UP * WALK_TARGET_HEIGHT


func _snap_to_targets() -> void:
	_yaw = _target_yaw()
	_pitch = _target_pitch()
	_distance = _target_distance()
	_arm_length = _distance
	_pivot = _target_pivot()
	_initialized = false
	_place_camera(0.0)


func _place_camera(delta: float) -> void:
	var basis := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch)
	var walk_arm := WALK_ARM
	walk_arm.y = lerpf(WALK_ARM.y, 3.1, _pass_height_blend)   # eye about4.3m through the low annex pass
	var local_arm := Vector3.BACK if overview else walk_arm.normalized()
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
			allowed = minf(allowed, maxf(0.4, length * fraction - WALL_MARGIN))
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
