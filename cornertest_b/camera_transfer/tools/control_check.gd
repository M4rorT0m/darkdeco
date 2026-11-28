extends "res://cornertest_b/camera_transfer/tools/capture.gd"
## Adapter control QA: no pose/velocity writes; short walks use the original Input controller.
## Q/E use the physical-key input state; mouse/Tab/R events enter the rig's real handler.

const OriginalRail = preload("res://cornertest/camera_rail.gd")

var rig: Node
var camera: Camera3D
var player: Node3D
var records: Array[Dictionary] = []
var checks: Dictionary = {}
var output_dir := ""
var initial_player := Vector3.ZERO
var scene_id := 0
var image_error := OK
var movement_samples: Array[Dictionary] = []
var key_samples: Array[Dictionary] = []


func _start() -> void:
	await super._start()
	_control_check.call_deferred()


func _control_check() -> void:
	rig = current_scene.get("rig")
	if rig == null or not ("overview" in rig) or not ("_frozen" in rig):
		push_error("[transfer_controls] requires the transferred orbit camera")
		quit(2)
		return
	camera = (current_scene.get("look") as Node).get("camera")
	player = get_first_node_in_group("player") as Node3D
	if player == null:
		push_error("[transfer_controls] requires the original player")
		quit(2)
		return
	# --shot already freezes the original player; only resume the camera's live path.
	rig.set("_frozen", false)
	initial_player = player.global_position
	scene_id = current_scene.get_instance_id()
	output_dir = String(args["controls-out"])
	DirAccess.make_dir_recursive_absolute(output_dir)
	# The deferred Cocoa minimize/focus-out notification can clear the first key
	# immediately after scene_changed. Let native input settle before testing keys.
	await _ticks(60)
	await _checkpoint("start")
	var before_q: float = rig.get("_walk_yaw")
	await _hold_physical_key(KEY_Q, 30, "walk_q")
	var after_q: float = rig.get("_walk_yaw")
	checks["q_rotates"] = wrapf(after_q - before_q, -PI, PI) > 0.1
	await _checkpoint("q")
	await _hold_physical_key(KEY_E, 30, "walk_e")
	var after_e: float = rig.get("_walk_yaw")
	checks["e_rotates_back"] = wrapf(after_e - after_q, -PI, PI) < -0.1
	await _checkpoint("e")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	rig.call("_unhandled_input", press)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(80, -20)
	rig.call("_unhandled_input", motion)
	press.pressed = false
	rig.call("_unhandled_input", press)
	checks["right_drag_rotates"] = absf(wrapf(float(rig.get("_walk_yaw")) - after_e, -PI, PI)) > 0.1
	await _ticks(30)
	await _checkpoint("drag")
	checks["orbit_keeps_player_position"] = initial_player.distance_to(player.global_position) < 0.00001
	var manual_s_before: float = rig.get("s_cam")
	await _walk_world(Vector3.FORWARD, 90)
	checks["manual_mode_stays_active"] = bool(rig.get("_manual_orbit"))
	checks["manual_progress_updates"] = float(rig.get("s_cam")) > manual_s_before + 1.0
	checks["manual_progress_in_meters"] = absf(float(rig.get("s_cam")) - _expected_meters()) < 0.15
	await _checkpoint("manual_walk")
	var position_before_reset := player.global_position
	_key_event(KEY_R)
	await _ticks(30)
	checks["r_restores_auto"] = not bool(rig.get("_manual_orbit")) and not bool(rig.get("overview"))
	checks["r_keeps_current_player_position"] = position_before_reset.distance_to(player.global_position) < 0.00001
	checks["r_retains_progress"] = float(rig.get("s_cam")) > manual_s_before + 1.0
	await _checkpoint("reset")
	var before_zoom: float = rig.call("_target_distance")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	rig.call("_unhandled_input", wheel)
	var after_zoom: float = rig.call("_target_distance")
	checks["wheel_zooms"] = after_zoom < before_zoom - 0.01
	await _ticks(30)
	checks["wheel_keeps_auto_active"] = not bool(rig.get("_manual_orbit"))
	checks["wheel_zoom_persists_in_auto"] = float(rig.call("_target_distance")) < before_zoom - 0.01
	await _checkpoint("zoom")
	_key_event(KEY_TAB)
	checks["tab_overview"] = bool(rig.get("overview")) and camera.projection == Camera3D.PROJECTION_PERSPECTIVE
	var overview_yaw_before: float = rig.get("_overview_yaw")
	press.pressed = true
	rig.call("_unhandled_input", press)
	motion.relative = Vector2(35, 0)
	rig.call("_unhandled_input", motion)
	press.pressed = false
	rig.call("_unhandled_input", press)
	checks["overview_drag_rotates"] = absf(wrapf(float(rig.get("_overview_yaw")) - overview_yaw_before, -PI, PI)) > 0.1
	checks["overview_drag_preserves_walk_auto"] = not bool(rig.get("_manual_orbit"))
	var overview_yaw_after_drag: float = rig.get("_overview_yaw")
	await _hold_physical_key(KEY_Q, 15, "overview_q")
	checks["overview_q_rotates"] = wrapf(float(rig.get("_overview_yaw")) - overview_yaw_after_drag, -PI, PI) > 0.1
	checks["overview_q_preserves_walk_auto"] = not bool(rig.get("_manual_orbit"))
	await _checkpoint("overview")
	var overview_s_before: float = rig.get("s_cam")
	await _walk_world(Vector3.FORWARD, 90)
	checks["overview_progress_updates"] = float(rig.get("s_cam")) > overview_s_before + 1.0
	checks["overview_progress_in_meters"] = absf(float(rig.get("s_cam")) - _expected_meters()) < 0.15
	checks["overview_stays_active"] = bool(rig.get("overview"))
	await _checkpoint("overview_walk")
	_key_event(KEY_TAB)
	checks["tab_restores_walk"] = not bool(rig.get("overview")) and camera.projection == Camera3D.PROJECTION_FRUSTUM
	checks["tab_restores_walk_auto_after_overview_orbit"] = not bool(rig.get("_manual_orbit"))
	var backward_s_before: float = rig.get("s_cam")
	await _walk_world(Vector3.BACK, 60)
	checks["backward_progress_decreases"] = float(rig.get("s_cam")) < backward_s_before - 0.5
	checks["backward_progress_in_meters"] = absf(float(rig.get("s_cam")) - _expected_meters()) < 0.15
	checks["single_scene"] = current_scene.get_instance_id() == scene_id and current_scene.get_parent() == root
	await _checkpoint("backward")
	checks["images_saved"] = image_error == OK
	var passed := true
	for value in checks.values():
		passed = passed and bool(value)
	var report := {"passed": passed, "checks": checks, "samples": records,
		"movement_samples": movement_samples, "key_samples": key_samples, "scene_instance_id": scene_id,
		"movement": "original player, analog camera-relative Input actions only; no pose/velocity writes",
		"q_e_input": "Input.parse_input_event physical keys",
		"other_input": "real rig _unhandled_input handler with constructed events"}
	var file := FileAccess.open(output_dir.path_join("controls.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print("[transfer_controls] passed=%s checks=%s" % [passed, checks])
	quit(0 if passed else 1)


func _physical_key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _hold_physical_key(code: int, frames: int, label: String) -> void:
	_physical_key(code, true)
	var observed_pressed := 0
	for tick in frames:
		await physics_frame
		if Input.is_physical_key_pressed(code):
			observed_pressed += 1
	_physical_key(code, false)
	key_samples.append({"label": label, "requested_ticks": frames,
		"observed_pressed_ticks": observed_pressed})


func _key_event(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	rig.call("_unhandled_input", event)


func _ticks(count: int) -> void:
	for tick in count:
		await physics_frame


func _walk_world(direction: Vector3, frames: int) -> void:
	player.set("_active", true)
	var previous := player.global_position
	var max_step := 0.0
	var minimum_y := previous.y
	for tick in frames + 60:
		_release_walk()
		if tick < frames:
			var local_direction := direction.rotated(Vector3.UP, -camera.global_rotation.y)
			Input.action_press("move_right" if local_direction.x > 0.0 else "move_left", absf(local_direction.x))
			Input.action_press("move_back" if local_direction.z > 0.0 else "move_forward", absf(local_direction.z))
			Input.action_press("run")
		await physics_frame
		max_step = maxf(max_step, previous.distance_to(player.global_position))
		minimum_y = minf(minimum_y, player.global_position.y)
		previous = player.global_position
	_release_walk()
	player.set("_active", false)
	await _settle()
	var label := "movement_%d" % movement_samples.size()
	checks[label + "_no_jump"] = max_step < 0.3
	checks[label + "_floor"] = minimum_y > -0.2 and bool(player.call("is_on_floor"))
	movement_samples.append({"direction": _vec(direction), "input_ticks": frames,
		"braking_ticks": 60, "maximum_step_m": max_step, "minimum_y": minimum_y,
		"position": _vec(player.global_position), "s_cam_m": rig.get("s_cam"),
		"expected_meters": _expected_meters()})


func _release_walk() -> void:
	for action in ["move_left", "move_right", "move_forward", "move_back", "run"]:
		Input.action_release(action)


func _expected_meters() -> float:
	var along := 0.0
	var best_distance := INF
	var answer := 0.0
	for index in range(1, OriginalRail.ROUTE.size()):
		var a: Vector3 = OriginalRail.ROUTE[index - 1]
		var ab: Vector3 = OriginalRail.ROUTE[index] - a
		var fraction := clampf((player.global_position - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var distance_squared := player.global_position.distance_squared_to(a + ab * fraction)
		if distance_squared < best_distance:
			best_distance = distance_squared
			answer = along + ab.length() * fraction
		along += ab.length()
	return answer


func _checkpoint(label: String) -> void:
	await _settle()
	var filename := label + ".png"
	image_error |= root.get_texture().get_image().save_png(output_dir.path_join(filename))
	records.append({"label": label, "image": filename, "camera": _vec(camera.global_position),
		"rotation": _vec(camera.rotation), "projection": camera.projection,
		"player": _vec(player.global_position), "s_cam_m": rig.get("s_cam")})
