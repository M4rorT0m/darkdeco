extends "res://tower/fly_cam.gd"
## Style lens throughout. H composition, J public forecourt, T temple, B air dock.
const BankPlan = preload("res://bank/plan.gd")
func setup(p_look,p_cfg,p_opts: Dictionary) -> void:
	super.setup(p_look,p_cfg,p_opts)
	if not opts.has("pose"):
		home()

func home() -> void:
	_set_view(Vector3(-382,BankPlan.layer_y(2)+26,427),25,0)

func _set_view(at: Vector3,heading: float,shift: float) -> void:
	pos=at
	yaw=-deg_to_rad(heading)
	pitch=0
	lens_shift=shift
	_apply()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not Sim.shot_mode:
		match event.physical_keycode:
			KEY_J:
				_set_view(Vector3(-48,BankPlan.entry_y()+12,137),0,0)
				return
			KEY_T:
				_set_view(Vector3(-118,BankPlan.temple_floor()+17,165),25,0)
				return
			KEY_B:
				_set_view(Vector3(105,BankPlan.dock_y()+6,14),-90,0)
				return
	super._unhandled_input(event)
