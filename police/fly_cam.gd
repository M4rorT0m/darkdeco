extends "res://tower/fly_cam.gd"
## Fly camera of scene "police": the tower scene's fly camera reused (tower/fly_cam.gd, itself the
## open world's openworld/fly_cam.gd: keys, HUD, style lens, --pose=x,y,z,yaw[,pitch], --free,
## --hud; F or --tw-fog=1 previews the city haze), with this building's own home pose: south of
## the front, looking north at the body from HOME_DIST m. H returns there.
## In a copied building change only the preload path and, if you like, the home pose.

const BldPlan = preload("res://police/plan.gd")

const HOME_DIST_POLICE := 520.0   ## m in front of the body's lowest tier


static func home_pos_police() -> Vector3:
	return Vector3(0.0, BldPlan.layer_y(3) + Plan.EYE, BldPlan.WING_OUT + HOME_DIST_POLICE)


func setup(p_look, p_cfg, p_opts: Dictionary) -> void:
	super.setup(p_look, p_cfg, p_opts)
	if not opts.has("pose"):
		_start_pos = home_pos_police()
		home()


func home() -> void:
	pos = home_pos_police()
	yaw = 0.0
	pitch = 0.0
	lens_shift = 0.0
	_apply()
