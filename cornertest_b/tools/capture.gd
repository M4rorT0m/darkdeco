extends SceneTree
## macOS screenshot runner: minimized root, full-resolution offscreen SubViewport.
## The original main scene still owns screenshot timing, scene construction and shaders.

var args: Dictionary = {}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--"):
			var parts := arg.substr(2).split("=", true, 1)
			args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.mode = Window.MODE_MINIMIZED
	_start.call_deferred()


func _start() -> void:
	var size := Vector2i(1672, 941)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--size="):
			var parts := arg.substr(7).split("x")
			size = Vector2i(int(parts[0]), int(parts[1]))
	var viewport := SubViewport.new()
	viewport.name = "CaptureViewport"
	viewport.size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_8X
	viewport.use_debanding = true
	root.add_child(viewport)
	var scene := load("res://scenes/main.tscn") as PackedScene
	var main := scene.instantiate()
	viewport.add_child(main)
	root.size = Vector2i(64, 64)
	root.mode = Window.MODE_MINIMIZED
	if args.has("sweep-out"):
		_sweep.call_deferred(main, viewport)


func _settle() -> void:
	# Every color/pose gets two completed draws: no stale viewport texture or glow.
	for frame in 2:
		await process_frame
		await RenderingServer.frame_post_draw


func _sweep(main: Node, viewport: SubViewport) -> void:
	var rig: Node = main.get("rig")
	if rig == null or not rig.has_method("set_debug_progress"):
		push_error("Sweep requires rig.set_debug_progress(s).")
		quit(2)
		return
	var out: String = args["sweep-out"]
	DirAccess.make_dir_recursive_absolute(out)
	var count := maxi(121, int(args.get("sweep-samples", "121")))
	var positions: Array[float] = []
	for index in count:
		positions.append(float(index) / float(count - 1))
	for index in 9:
		var value := float(index) / 8.0
		if not positions.has(value):
			positions.append(value)
	positions.sort()
	var look: Node = main.get("look")
	var env: Environment = look.get("env")
	var original := Color(String(look.get("background")))
	var records: Array[Dictionary] = []
	var scene_id := main.get_instance_id()
	var error: int = OK
	for index in positions.size():
		var s := positions[index]
		rig.call("set_debug_progress", s)
		var normal_index := roundi(s * 8.0)
		if absf(s - float(normal_index) / 8.0) < 0.000001:
			env.background_color = original
			await _settle()
			error |= viewport.get_texture().get_image().save_png(out.path_join("frame_%02d.png" % (normal_index + 1)))
		env.background_color = Color("#ff00ff")
		await _settle()
		var magenta := "sample_%03d_magenta.png" % index
		error |= viewport.get_texture().get_image().save_png(out.path_join(magenta))
		env.background_color = Color("#00ff00")
		await _settle()
		var green := "sample_%03d_green.png" % index
		error |= viewport.get_texture().get_image().save_png(out.path_join(green))
		var camera: Camera3D = look.get("camera")
		var player: Node3D = get_first_node_in_group("player")
		records.append({"index": index, "progress": s, "magenta": magenta, "green": green,
			"camera_position": _vec(camera.global_position), "camera_rotation": _vec(camera.rotation),
			"player_position": _vec(player.global_position) if player else [],
			"scene_instance_id": main.get_instance_id()})
		if index % 10 == 0:
			print("[sweep] %d / %d s=%.6f" % [index + 1, positions.size(), s])
	env.background_color = original
	var manifest := {"scene": args.get("scene", "city"), "samples": records,
		"scene_instance_id": scene_id, "scene_builds": 1, "image_size": [viewport.size.x, viewport.size.y],
		"rendered_with": Engine.get_version_info(), "backgrounds": ["#ff00ff", "#00ff00"],
		"frames_settled_per_color": 2, "save_error": error}
	var file := FileAccess.open(out.path_join("sweep.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "\t"))
	file.close()
	print("SWEEP_SAVED %s samples=%d err=%d" % [out, positions.size(), error])
	quit(0 if error == OK else 2)


func _vec(value: Vector3) -> Array[float]:
	return [value.x, value.y, value.z]
