extends Node
## Optional guided walk presses the existing player's input actions: real collisions,
## acceleration and gait. No teleporting in live play. Space starts/stops the demo.
const Route = preload("res://cornertest_b/path.gd")
var enabled := false
var target_index := 1
var _ticks := 0

func setup(_world, opts: Dictionary) -> void:
	process_physics_priority = -100
	enabled = opts.has("corner-demo")
	if enabled:
		var pl = get_tree().get_first_node_in_group("player")
		if pl:
			pl._active = true
	Engine.max_fps = 60

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_SPACE:
		enabled = not enabled
		if enabled:
			var pl = get_tree().get_first_node_in_group("player")
			var distance: float = Route.progress(pl.global_position) * Route.length_m() if pl else 0.0
			var along := 0.0
			target_index = Route.POINTS.size()
			for i in range(1, Route.POINTS.size()):
				along += Route.POINTS[i - 1].distance_to(Route.POINTS[i])
				if along > distance + 0.14:
					target_index = i
					break
			if target_index >= Route.POINTS.size():
				enabled = false
		if not enabled:
			_release()

func _physics_process(_dt: float) -> void:
	if not enabled:
		return
	if target_index >= Route.POINTS.size():
		enabled = false
		_release()
		return
	var pl = get_tree().get_first_node_in_group("player")
	if pl == null:
		return
	var goal: Vector3 = Route.POINTS[target_index]
	var delta: Vector3 = goal - pl.global_position
	delta.y = 0.0
	if delta.length() < 0.14:
		target_index += 1
		if target_index >= Route.POINTS.size():
			enabled = false
			_release()
			print("[corner] WALK_COMPLETE player=%s" % pl.global_position)
			return
		goal = Route.POINTS[target_index]
		delta = goal - pl.global_position
		delta.y = 0.0
	var cam := get_viewport().get_camera_3d()
	var wish := delta.normalized().rotated(Vector3.UP, -cam.global_rotation.y)
	_release()
	Input.action_press("move_right" if wish.x > 0.0 else "move_left", absf(wish.x))
	Input.action_press("move_back" if wish.z > 0.0 else "move_forward", absf(wish.z))
	_ticks += 1
	if _ticks % 120 == 0:
		print("[corner] walking target=%d pos=%s floor=%s" % [target_index, pl.global_position, pl.is_on_floor()])

func _release() -> void:
	for action in ["move_left", "move_right", "move_forward", "move_back"]:
		Input.action_release(action)
