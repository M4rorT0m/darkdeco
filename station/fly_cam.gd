extends "res://tower/fly_cam.gd"
## Fly camera of scene "station": the tower scene's fly camera reused (tower/fly_cam.gd, itself the
## open world's openworld/fly_cam.gd: keys, HUD, style lens, --pose=x,y,z,yaw[,pitch], --free,
## --hud; F or --tw-fog=1 previews the city haze), with this building's home pose: south of the
## front at the store's entrance level, looking north at the store front from HOME_DIST_ST m.
## H returns there.

const BldPlan = preload("res://station/plan.gd")

const HOME_DIST_ST := 320.0   ## m in front of the store front


static func home_pos_st() -> Vector3:
	return Vector3(0.0, BldPlan.store_y() + 40.0, -BldPlan.FRONT_OUT + HOME_DIST_ST)


func setup(p_look, p_cfg, p_opts: Dictionary) -> void:
	super.setup(p_look, p_cfg, p_opts)
	if not opts.has("pose"):
		_start_pos = home_pos_st()
		home()


func home() -> void:
	pos = home_pos_st()
	yaw = 0.0
	pitch = 0.0
	lens_shift = 0.0
	_apply()
