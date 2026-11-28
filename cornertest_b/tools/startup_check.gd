extends SceneTree
## Minimized startup check using Godot's real current_scene lifecycle.
## Unlike the screenshot SubViewport, this matches a regular project launch.

var frames := 0


func _initialize() -> void:
	Engine.max_fps = 60
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.mode = Window.MODE_MINIMIZED
	process_frame.connect(_check_frame)
	_start.call_deferred()


func _start() -> void:
	var error := change_scene_to_file("res://scenes/main.tscn")
	if error != OK:
		push_error("Startup could not load main.tscn: %d" % error)
		quit(1)


func _check_frame() -> void:
	if current_scene == null:
		return
	frames += 1
	if frames >= 90:
		print("STARTUP_CHECK_COMPLETE scene=%s frames=%d" % [current_scene.name, frames])
		quit(0)
