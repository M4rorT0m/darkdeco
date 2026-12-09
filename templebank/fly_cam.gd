extends "res://tower/fly_cam.gd"
## H temple composition, J human-scale entrance. The inherited style lens stays upright.
const BranchPlan = preload("res://templebank/plan.gd")
func setup(p_look,p_cfg,p_opts: Dictionary) -> void:
	super.setup(p_look,p_cfg,p_opts)
	if not opts.has("pose"):
		home()
func home() -> void:
	_set_view(Vector3(-108.11,BranchPlan.entry_y()+29,177.90),15)
func _set_view(at: Vector3,heading: float) -> void:
	pos=at
	yaw=-deg_to_rad(heading)
	pitch=0
	lens_shift=0
	_apply()
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not Sim.shot_mode and event.physical_keycode==KEY_J:
		_set_view(Vector3(-17,BranchPlan.entry_y()+5,76),0)
		return
	super._unhandled_input(event)
