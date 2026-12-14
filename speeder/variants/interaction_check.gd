extends SceneTree
## Native input smoke: selector reloads, boarding, undocking and both camera modes.
## Godot --path . --position -2500,-2500 --script res://speeder/variants/interaction_check.gd -- --hud
const Sim = preload("res://scripts/sim.gd")
const Session = preload("res://speeder/variants/session.gd")
var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	print("PASS: " if ok else "FAIL: ", label)
	if not ok:
		failures += 1


func frames(n := 8) -> void:
	for i in n:
		await physics_frame


func ship():
	return get_first_node_in_group("speeder_vehicle")


func key(code: Key, pressed := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	await process_frame


func tap(code: Key) -> void:
	await key(code)
	await key(code, false)
	await frames(12)


func capture(name: String) -> void:
	await create_timer(0.55).timeout  # Let the normal scene fade finish.
	await RenderingServer.frame_post_draw
	var path := "res://screenshots/coachwork/%s.png" % name
	var err := root.get_texture().get_image().save_png(path)
	check(err == OK, "saved " + path)


func _view() -> Dictionary:
	var camera: Camera3D = current_scene.look.camera
	return {"pose": camera.global_transform, "mode": camera.projection,
		"offset": camera.frustum_offset, "speed": current_scene.rig.controller.speed_idx}


func _same_view(expected: Dictionary) -> bool:
	var actual := _view()
	return actual.pose.is_equal_approx(expected.pose) and actual.mode == expected.mode \
		and actual.offset.is_equal_approx(expected.offset) and actual.speed == expected.speed


func _move_view() -> void:
	# Pose the real inspection controller off its home view, independently of
	# whether the OS lets this off-screen test window capture mouse movement.
	var rig = current_scene.rig.controller
	rig.pos += Vector3(0.38, 0.12, -0.21)
	rig.yaw += 0.075
	rig.look_vertical(-42.0)


func run() -> void:
	var folder := ProjectSettings.globalize_path("res://screenshots/coachwork")
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		printerr("Cannot create workshop capture directory ", folder)
		quit(1)
		return
	Session.initialized = true
	Session.selected = 0
	Session.flight = false
	Sim.scene = "coachwork"
	Sim.shot_mode = false
	Sim.frozen = false
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await frames(20)
	check(ship().inspection and Session.selected == 0, "starts in tourer workshop")
	var home := _view()
	_move_view()
	current_scene.rig.controller.step_speed(1)
	var comparison := _view()
	await tap(KEY_K)
	check(ship().inspection and ship().variant_index == 1, "K reloads next body")
	check(_same_view(comparison), "K preserves the shifted inspection lens, pose and speed")
	await tap(KEY_V)
	_move_view()
	comparison = _view()
	await tap(KEY_J)
	check(ship().variant_index == 0, "J reloads previous body")
	check(_same_view(comparison), "J preserves the freely pitched perspective and speed")
	await tap(KEY_J)
	check(ship().variant_index == 2, "selection wraps to original")
	await tap(KEY_K)
	check(ship().variant_index == 0, "selection wraps back to tourer")
	await tap(KEY_V)
	current_scene.rig.controller.step_speed(-1)
	await tap(KEY_H)
	check(_same_view(home), "H still returns to the original workshop framing")
	for index in 2:
		var title: String = Session.IDS[index]
		if index == 1:
			await tap(KEY_K)
			await tap(KEY_H)
		await capture(title + "_workshop")
		if index == 1:
			await tap(KEY_V)
		_move_view()
		comparison = _view()
		await tap(KEY_ENTER)
		check(Session.flight and not ship().inspection and ship().variant_index == index,
			title + ": Enter starts selected flight trial")
		# Off-screen native runs may lose OS capture while the window changes scenes.
		# Restore it through the same documented Tab action as a player after focus loss.
		await create_timer(0.5).timeout
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			await tap(KEY_TAB)
		check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, title + ": flight input captured")
		await tap(KEY_K)
		check(ship().variant_index == index, title + ": body cannot change mid-flight")
		await tap(KEY_V)
		check(current_scene.rig.controller.is_cockpit_view(), title + ": V enters cockpit")
		await capture(title + "_cockpit")
		await tap(KEY_V)
		await tap(KEY_F)
		check(ship().is_walking(), title + ": F exits onto jetty")
		await tap(KEY_F)
		check(not ship().is_walking(), title + ": F boards again")
		await tap(KEY_SPACE)
		await frames(115)
		check(ship().is_flying(), title + ": Space undocks with enlarged hull")
		await key(KEY_W)
		await frames(40)
		await key(KEY_W, false)
		check(ship().velocity.length() > 5.0, title + ": forward thrust works")
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP
		wheel.pressed = true
		Input.parse_input_event(wheel)
		await frames()
		check(ship().speed_limit_kmh() == 150.0, title + ": wheel adjusts existing speed limit")
		var look := InputEventMouseButton.new()
		look.button_index = MOUSE_BUTTON_RIGHT
		look.pressed = true
		Input.parse_input_event(look)
		await frames()
		check(current_scene.rig.controller.free_look, title + ": held RMB enables free look")
		look = look.duplicate()
		look.pressed = false
		Input.parse_input_event(look)
		await frames()
		check(not current_scene.rig.controller.free_look, title + ": release restores steering")
		await tap(KEY_BACKSPACE)
		check(not Session.flight and ship().inspection and Session.selected == index,
			title + ": Backspace returns to the same body in workshop")
		check(_same_view(comparison), title + ": Backspace restores the pre-flight camera")
	await tap(KEY_ENTER)
	current_scene.switch_scene("speeder")
	await scene_changed
	current_scene.switch_scene("coachwork")
	await scene_changed
	await frames()
	check(ship().inspection and not Session.flight and _same_view(home),
		"returning from another scene reopens inspection with the home view")
	print("COACHWORK INPUT: ", checks - failures, "/", checks, " passed")
	quit(0 if failures == 0 else 1)
