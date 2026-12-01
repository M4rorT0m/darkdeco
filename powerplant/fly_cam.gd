extends "res://tower/fly_cam.gd"
## Fly camera of scene "powerplant": the tower scene's fly camera (keys, HUD, style lens,
## --pose=x,y,z,yaw[,pitch], --free; F or --tw-fog=1 previews the city haze), with the plant's
## home pose: far south, at about L3 height, looking north at the whole plant. H returns there.

const PPlan = preload("res://powerplant/plan.gd")

const HOME_DIST_PP := 3300.0     ## m south of the plant's centre
const HOME_TARGET_X := 420.0     ## the plant's middle in x (towers west .. pylons east)


## The style lens' principal point sits left of the frame's middle (scripts/builder.gd U0), so
## the camera slides west to put the target in the middle of the frame.
static func home_pos_pp() -> Vector3:
	var side := (1672.0 * 0.5 - 530.0) * HOME_DIST_PP / 1000.0
	return Vector3(HOME_TARGET_X - side, PPlan.layer_y(2) + Plan.EYE, HOME_DIST_PP)


func setup(p_look, p_cfg, p_opts: Dictionary) -> void:
	super.setup(p_look, p_cfg, p_opts)
	if not opts.has("pose"):
		_start_pos = home_pos_pp()
		home()


func home() -> void:
	pos = home_pos_pp()
	yaw = 0.0
	pitch = 0.0
	lens_shift = 0.0
	_apply()
