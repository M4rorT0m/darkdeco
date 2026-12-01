extends "res://tower/fly_cam.gd"
## Fly camera of scene "backdrop": the tower scene's fly camera (keys, HUD, style lens,
## --pose=x,y,z,yaw[,pitch], --free; F or --tw-fog=1 previews the city haze), with its home pose
## south of the row, looking north at all five from L4 height. H returns there.

const BackPlan = preload("res://backdrop/plan.gd")

const HOME_DIST_ROW := 700.0


static func home_pos_row() -> Vector3:
	return Vector3(-55.0, BackPlan.layer_y(3) + Plan.EYE, HOME_DIST_ROW)


func setup(p_look, p_cfg, p_opts: Dictionary) -> void:
	super.setup(p_look, p_cfg, p_opts)
	if not opts.has("pose"):
		_start_pos = home_pos_row()
		home()


func home() -> void:
	pos = home_pos_row()
	yaw = 0.0
	pitch = 0.0
	lens_shift = 0.0
	_apply()
