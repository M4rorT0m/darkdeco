extends "res://openworld/fly_cam.gd"
## Standard free-flight controls at speeder scale, without the city's tuning or haze.
## The inherited movement, mouse look, lens switch and speed presets stay identical.
const Model = preload("res://speeder/model.gd")

func setup(p_look, _cfg, p_opts: Dictionary) -> void:
	look = p_look
	opts = p_opts
	camera = look.camera
	speed_idx = 1  # 3.4 m/s: useful around one vehicle
	set_style(not opts.has("free"))
	home()
	if opts.has("pose"):
		var c := String(opts["pose"]).split(",")
		if c.size() >= 4:
			pos = Vector3(float(c[0]), float(c[1]), float(c[2]))
			yaw = -deg_to_rad(float(c[3]))
			var p := -deg_to_rad(float(c[4])) if c.size() > 4 else 0.0
			if style:
				lens_shift = _pitch_to_shift(p)
			else:
				pitch = clampf(p, -PITCH_MAX, PITCH_MAX)
		else:
			push_error("[speeder] --pose needs x,y,z,yaw[,pitch]")
	_apply()
	hud = Hud.new()
	add_child(hud)
	hud.visible = not opts.has("no-hud") and (not Sim.shot_mode or opts.has("hud"))
	_refresh_hud()
	if not Sim.shot_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	# Forward only the standard camera controls; city-editing keys have no role here.
	if event is InputEventKey and event.physical_keycode not in [KEY_TAB, KEY_H, KEY_V, KEY_F3]:
		return
	super._unhandled_input(event)


func _process(delta: float) -> void:
	if camera == null or not active:
		return
	if not Sim.shot_mode:
		_fly(delta)
	_apply()
	_refresh_hud()


func home() -> void:
	# Front quarter shows both intakes, the cowl and the open two-seat cockpit.
	yaw = -deg_to_rad(43.0)
	var distance := 10.5 * Model.SCALE
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var backward := Vector3(sin(yaw), 0.0, cos(yaw))
	var side := (Builder.W * 0.5 - Builder.U0) * distance / Builder.F if style else 0.0
	pos = Vector3(0.40, 3.9, 0.0) * Model.SCALE + backward * distance - right * side
	pitch = 0.0 if style else -atan(2.3 * Model.SCALE / distance)
	lens_shift = _pitch_to_shift(-atan(2.3 * Model.SCALE / distance)) if style else 0.0
	_apply()


func _refresh_hud() -> void:
	if hud == null or not hud.visible:
		return
	hud.show_hint("WASD move  E/Q up/down  mouse look  Shift faster  wheel speed\nH home  V style/perspective  L rear light  Tab/RMB mouse  F3 hints  M scenes  |  %.1f m/s  %s" % [
		_speed(), "STYLE" if style else "PERSPECTIVE"])
