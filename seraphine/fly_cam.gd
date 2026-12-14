extends "res://tower/fly_cam.gd"
## H frames the upper building, J the main doors, B the pendant, T the sky salon.
const House = preload("res://seraphine/plan.gd")


func setup(p_look, p_cfg, p_opts: Dictionary) -> void:
	super.setup(p_look, p_cfg, p_opts)
	if not opts.has("pose"):
		home()


func home() -> void:
	var distance := (House.top_y() - House.entry_y()) + 198.0
	_frame_house((House.entry_y() + House.top_y()) * 0.5 - 17.0, 0.0, distance, -7.0)


## Frame centre is offset from the optical axis by the project's shifted lens.
func _frame_house(height: float, z: float, dist: float, heading: float) -> void:
	yaw = -deg_to_rad(heading)
	var side := (Builder.W * 0.5 - Builder.U0) * dist / Builder.F
	pos = Vector3(sin(yaw) * dist - cos(yaw) * side, height, z + cos(yaw) * dist + sin(yaw) * side)
	pitch = 0.0
	lens_shift = 0.0
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not Sim.shot_mode:
		match event.physical_keycode:
			KEY_J:
				_frame_house(House.entry_y() + 2.2, House.FRONT, 18.3, 1.0)
				lens_shift = _pitch_to_shift(deg_to_rad(7.0))
				_apply()
				return
			KEY_B:
				_frame_house(House.span_y() - 30.0, 0.0, 100.0, -10.0)
				return
			KEY_T:
				_frame_house(House.salon_y() + 8.0, House.LOGGIA, 39.0, 2.0)
				return
	super._unhandled_input(event)
