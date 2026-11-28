extends Node
## QA only: analog Input actions feed the untouched player controller and its collisions.
## No transform/pose writes, no velocity writes, no speed or physics constant changes.
signal finished(report: Dictionary)

const CameraRig = preload("res://cornertest_b/junction/camera.gd")
var player: CharacterBody3D
var camera: Camera3D
var main: Node
var route: Array[Vector3] = []
var samples: Array[Dictionary] = []
var reached: Array[int] = [0]
var elapsed := 0.0
var limit_seconds := 45.0
var target := 1
var ticks := 0
var off_floor_seconds := 0.0
var max_off_floor_seconds := 0.0
var min_y := INF
var max_y := -INF
var max_tick_distance := 0.0
var scene_id := 0
var world_id := 0
var world_ids: Array[int] = []
var _previous := Vector3.ZERO
var _done := false
var _settle_left := -1.0
var _best_distance := INF
var _last_progress_time := 0.0
var _initial := Vector3.ZERO
var _passage_images: Array[String] = []
var _passage_triggers: Array[String] = []


func setup(p_player: CharacterBody3D, p_camera: Camera3D, p_main: Node, seconds: float) -> void:
	player = p_player
	camera = p_camera
	main = p_main
	route = CameraRig.route_points()
	limit_seconds = seconds
	scene_id = main.get_instance_id()
	world_id = (main.get("world") as Node).get_instance_id()
	world_ids.append(world_id)
	_initial = player.global_position
	_previous = _initial
	process_physics_priority = -100
	print("[walk_check] start=%s route_points=%d original_player input_only run_action" % [_initial, route.size()])


func _physics_process(delta: float) -> void:
	if _done or not player:
		return
	elapsed += delta
	ticks += 1
	var position_now := player.global_position
	if target == 5:
		for capture in [[91.1, "annex_entry"], [93.4, "annex_exit"]]:
			var label: String = capture[1]
			if -position_now.z >= float(capture[0]) and not _passage_triggers.has(label):
				_passage_triggers.append(label)
				_capture_passage.call_deferred(label)
	var tick_distance := position_now.distance_to(_previous)
	max_tick_distance = maxf(max_tick_distance, tick_distance)
	_previous = position_now
	min_y = minf(min_y, position_now.y)
	max_y = maxf(max_y, position_now.y)
	if player.is_on_floor():
		off_floor_seconds = 0.0
	elif elapsed > 0.3:
		off_floor_seconds += delta
	max_off_floor_seconds = maxf(max_off_floor_seconds, off_floor_seconds)
	if ticks % 30 == 0:
		_sample()
	if not is_instance_valid(main) or main.get_instance_id() != scene_id:
		_finish(false, "scene_reloaded")
		return
	var current_world: Node = main.get("world")
	if current_world == null or current_world.get_instance_id() != world_id:
		if current_world and not world_ids.has(current_world.get_instance_id()):
			world_ids.append(current_world.get_instance_id())
		_finish(false, "world_replaced")
		return
	if position_now.y < -1.0:
		_finish(false, "fell_below_walkway")
		return
	if tick_distance > maxf(0.5, delta * 3.4 * 4.0):
		_finish(false, "unexpected_position_jump_or_respawn")
		return
	if off_floor_seconds > 0.8:
		_finish(false, "lost_floor_for_over_0.8s")
		return
	if elapsed >= limit_seconds:
		_finish(false, "timeout")
		return
	if _settle_left >= 0.0:
		_release()
		_settle_left -= delta
		if _settle_left <= 0.0:
			var end_distance := Vector2(position_now.x - route[-1].x, position_now.z - route[-1].z).length()
			_finish(end_distance < 0.4, "complete" if end_distance < 0.4 else "endpoint_drift")
		return
	var goal: Vector3 = route[target]
	var difference := goal - position_now
	difference.y = 0.0
	var distance := difference.length()
	if distance < 0.27:
		reached.append(target)
		print("[walk_check] waypoint=%d reached=%s floor=%s" % [target, position_now, player.is_on_floor()])
		target += 1
		_best_distance = INF
		_last_progress_time = elapsed
		if target >= route.size():
			_release()
			_settle_left = 1.0
			return
		goal = route[target]
		difference = goal - position_now
		difference.y = 0.0
		distance = difference.length()
	if distance + 0.03 < _best_distance:
		_best_distance = distance
		_last_progress_time = elapsed
	if elapsed - _last_progress_time > 4.0:
		_finish(false, "stuck_at_waypoint_%d" % target)
		return
	var wish := difference.normalized().rotated(Vector3.UP, -camera.global_rotation.y)
	_release()
	Input.action_press("move_right" if wish.x > 0.0 else "move_left", absf(wish.x))
	Input.action_press("move_back" if wish.z > 0.0 else "move_forward", absf(wish.z))
	# Real Shift action on straight stretches; release close to turns/end to brake normally.
	if distance > 1.6:
		Input.action_press("run")


func _sample() -> void:
	var row := {"physics_tick": ticks, "seconds": elapsed, "target_waypoint": target,
		"player": _vec(player.global_position), "floor": player.is_on_floor(),
		"velocity": _vec(player.velocity), "camera": _vec(camera.global_position),
		"camera_rotation": _vec(camera.rotation), "scene_instance_id": scene_id, "world_instance_id": world_id}
	samples.append(row)
	print("[walk_check] tick=%d target=%d pos=%s floor=%s camera=%s" % [ticks, target,
		player.global_position, player.is_on_floor(), camera.global_position])


func _finish(passed: bool, reason: String) -> void:
	_done = true
	_release()
	_sample()
	var end := player.global_position
	var route_json: Array = []
	for point in route:
		route_json.append(_vec(point))
	var report := {"passed": passed, "reason": reason, "seconds": elapsed, "physics_ticks": ticks,
		"route": route_json, "reached_waypoints": reached, "start": _vec(_initial), "end": _vec(end),
		"endpoint_distance_m": Vector2(end.x - route[-1].x, end.z - route[-1].z).length(),
		"min_player_y": min_y, "max_player_y": max_y, "max_tick_displacement_m": max_tick_distance,
		"max_off_floor_seconds": max_off_floor_seconds, "scene_instance_id": scene_id,
		"world_instance_id": world_id, "world_instance_count": world_ids.size(), "world_instance_ids": world_ids,
		"single_scene_instance": is_instance_valid(main) and main.get_instance_id() == scene_id,
		"input_only": true, "speed_constants_changed": false, "teleport_commands": 0,
		"low_clearance_spike": true, "nominal_centerline_head_clearance_m": 0.06,
		"estimated_static_hat_edge_clearance_m": 0.009,
		"clearance_note": "Approximate static geometry estimate only; actual gait/hat envelope still needs visual review. The nominal 6 cm at centerline is not a guaranteed minimum.",
		"visual_scope": "Physics/collision validation plus two passage images for manual inspection; no automatic silhouette clearance claim.",
		"passage_images": _passage_images,
		"samples": samples}
	print("[walk_check] %s reason=%s end=%s seconds=%.2f" % ["PASS" if passed else "FAIL", reason, end, elapsed])
	finished.emit(report)


func _capture_passage(label: String) -> void:
	var options: Dictionary = main.get("opts")
	var output: String = String(options["shot"]).get_basename() + "_" + label + ".png"
	await RenderingServer.frame_post_draw
	var error := player.get_viewport().get_texture().get_image().save_png(output)
	if error == OK:
		_passage_images.append(output)
	print("[walk_check] passage image %s err=%d" % [output, error])


func _release() -> void:
	for action in ["move_left", "move_right", "move_forward", "move_back", "run"]:
		Input.action_release(action)


func _vec(value: Vector3) -> Array[float]:
	return [value.x, value.y, value.z]
