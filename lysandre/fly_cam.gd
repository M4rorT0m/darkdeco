extends "res://tower/fly_cam.gd"
## Frame the private floors with the city lens. The keyboard views also
## work after flying away and respect the current layer spacing.
const House = preload("res://lysandre/plan.gd")


func setup(p_look, p_cfg, p_opts: Dictionary) -> void:
	super.setup(p_look, p_cfg, p_opts)
	if not opts.has("pose"):
		home()


func _view(p: Vector3, turn: float, up: float) -> void:
	pos = p
	yaw = -deg_to_rad(turn)
	pitch = 0.0 if style else deg_to_rad(up)
	lens_shift = _pitch_to_shift(deg_to_rad(up))
	_apply()


func home() -> void:
	_view(Vector3(0, House.garden_y(), 580), -17, 7)


func _unhandled_input(event: InputEvent) -> void:
	if camera != null and active and not Sim.shot_mode and event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_I:
				_view(Vector3(-133, House.entry_y() - 98, 346), 7, 0)
				return
			KEY_O:
				_view(Vector3(3, House.entry_y() - 48, 101), 15, 6)
				return
			KEY_J:
				_view(Vector3(9, House.entry_y() + 8, 119), -23, 12)
				return
			KEY_K:
				_view(Vector3(-2, House.garden_y() + 4.3, 29), -13, 3)
				return
			KEY_L:
				_view(Vector3(25, House.salon_y() + 16, 242), -23, 2)
				return
			KEY_N:
				_view(Vector3(-5, House.entry_y() + 1.7, 54), -3, 6)
				return
	super._unhandled_input(event)
