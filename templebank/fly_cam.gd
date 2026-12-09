extends "res://tower/fly_cam.gd"
## H stepped silhouette, J shopping passage, T garden terrace, B entire city root.
const BranchPlan = preload("res://templebank/plan.gd")
func setup(p_look,p_cfg,p_opts: Dictionary) -> void:
	super.setup(p_look,p_cfg,p_opts)
	if not opts.has("pose"):
		home()
func home() -> void:
	_set_view(Vector3(-223.9,BranchPlan.street_y()+65,276.3),22)
func _set_view(at: Vector3,heading: float) -> void:
	pos=at
	yaw=-deg_to_rad(heading)
	pitch=0
	lens_shift=0
	_apply()
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not Sim.shot_mode:
		match event.physical_keycode:
			KEY_J:
				_set_view(Vector3(-53.2,BranchPlan.street_y()+6,117),12)
				return
			KEY_T:
				_set_view(Vector3(-58.2,BranchPlan.garden_y()+6,113.1),15)
				return
			KEY_B:
				_set_view(Vector3(-579.5,(BranchPlan.ground_y()+BranchPlan.crown_y())*0.5,715),22)
				return
	super._unhandled_input(event)
