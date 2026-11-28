extends SceneTree
## QA only: use the real root/current_scene lifecycle while keeping the window minimized.
## The unchanged main scene owns --shot and --shot-frames, including screenshot output.

var args: Dictionary = {}
var requested_size := Vector2i(1672, 941)
var draw_frames := 0


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--"):
			var pair := argument.substr(2).split("=", true, 1)
			args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var dimensions := String(args.get("size", "1672x941")).split("x")
	if dimensions.size() == 2:
		requested_size = Vector2i(int(dimensions[0]), int(dimensions[1]))
	Engine.max_fps = 60
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.size = requested_size
	# Cocoa can round the native window to even backing pixels while minimized.
	# Render at the explicit design size, independently of its rounded window size.
	root.content_scale_size = requested_size
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.mode = Window.MODE_MINIMIZED
	process_frame.connect(_draw_minimized)
	_start.call_deferred()


func _start() -> void:
	var error := change_scene_to_file("res://scenes/main.tscn")
	if error != OK:
		push_error("[transfer_capture] main scene failed: %d" % error)
		quit(2)
		return
	await scene_changed
	root.mode = Window.MODE_MINIMIZED
	print("[transfer_capture] current_scene=%s direct_root_child=%s viewport=%s" % [
		current_scene.name, current_scene.get_parent() == root, root.size])
	if args.has("sweep-out"):
		_sweep.call_deferred()


func _draw_minimized() -> void:
	draw_frames += 1
	var viewport_rid := root.get_viewport_rid()
	RenderingServer.viewport_set_update_mode(viewport_rid, RenderingServer.VIEWPORT_UPDATE_ALWAYS)
	RenderingServer.force_draw(false)
	if draw_frames == 1:
		print("[transfer_capture] forced minimized root draw")


func _settle() -> void:
	for frame in 2:
		await process_frame
		await RenderingServer.frame_post_draw


func _sweep() -> void:
	var main := current_scene
	var rig: Node = main.get("rig")
	if rig == null or not rig.has_method("set_debug_progress"):
		push_error("[transfer_capture] sweep needs rig.set_debug_progress(0..1)")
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
	var error := OK
	for index in positions.size():
		var progress := positions[index]
		rig.call("set_debug_progress", progress)
		var normal_index := roundi(progress * 8.0)
		if absf(progress - float(normal_index) / 8.0) < 0.000001:
			env.background_color = original
			await _settle()
			error |= root.get_texture().get_image().save_png(out.path_join("frame_%02d.png" % (normal_index + 1)))
		env.background_color = Color("#ff00ff")
		await _settle()
		var magenta := "sample_%03d_magenta.png" % index
		error |= root.get_texture().get_image().save_png(out.path_join(magenta))
		env.background_color = Color("#00ff00")
		await _settle()
		var green := "sample_%03d_green.png" % index
		error |= root.get_texture().get_image().save_png(out.path_join(green))
		var camera: Camera3D = look.get("camera")
		var player: Node3D = get_first_node_in_group("player")
		records.append({"index": index, "progress": progress, "magenta": magenta, "green": green,
			"camera_position": _vec(camera.global_position), "camera_rotation": _vec(camera.rotation),
			"player_position": _vec(player.global_position) if player else [],
			"scene_instance_id": main.get_instance_id()})
		if index % 10 == 0:
			print("[sweep] %d / %d s=%.6f" % [index + 1, positions.size(), progress])
	env.background_color = original
	var manifest := {"scene": args.get("scene", "cornertest"), "samples": records,
		"scene_instance_id": scene_id, "scene_builds": 1, "image_size": [requested_size.x, requested_size.y],
		"rendered_with": Engine.get_version_info(), "backgrounds": ["#ff00ff", "#00ff00"],
		"frames_settled_per_color": 2, "save_error": error,
		"current_scene_is_root_child": current_scene == main and main.get_parent() == root}
	var file := FileAccess.open(out.path_join("sweep.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "\t"))
	file.close()
	print("SWEEP_SAVED %s samples=%d err=%d" % [out, positions.size(), error])
	quit(0 if error == OK else 2)


func _vec(value: Vector3) -> Array[float]:
	return [value.x, value.y, value.z]
