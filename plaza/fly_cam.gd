extends "res://tower/fly_cam.gd"
## Fly camera of scene "plaza": the tower scene's fly camera reused (tower/fly_cam.gd, itself the
## open world's openworld/fly_cam.gd: keys, HUD, style lens, --pose=x,y,z,yaw[,pitch], --free,
## --hud; F or --tw-fog=1 previews the city haze), with this building's own home pose: south of
## the front, looking north at the body from HOME_DIST m. H returns there.
## In a copied building change only the preload path and, if you like, the home pose.

const BldPlan = preload("res://plaza/plan.gd")

const HOME_DIST_PLAZA := 260.0   ## m in front of the podium's south face


static func home_pos_plaza() -> Vector3:
	return Vector3(0.0, BldPlan.plaza_y() + 30.0, BldPlan.HALF + HOME_DIST_PLAZA)


func setup(p_look, p_cfg, p_opts: Dictionary) -> void:
	super.setup(p_look, p_cfg, p_opts)
	if not opts.has("pose"):
		_start_pos = home_pos_plaza()
		home()


func home() -> void:
	pos = home_pos_plaza()
	yaw = 0.0
	pitch = 0.0
	lens_shift = 0.0
	_apply()
