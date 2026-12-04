extends "res://tower/fly_cam.gd"
## Fly camera of scene "mailyard": the tower scene's fly camera (keys, HUD, style lens,
## --pose=x,y,z,yaw[,pitch], --free; F or --tw-fog=1 previews the city haze), with the Mail Yard's
## home pose: high in the south-east, looking north-west across the whole complex. H returns there.

const MPlan = preload("res://mailyard/plan.gd")

const HOME_DIST_MY := 1500.0     ## m from the complex's centre, toward the south-east
const HOME_YAW_DEG := -45.0      ## looking north-west (degrees right of north)
const HOME_UP := 750.0           ## m above L2
const HOME_PITCH_DEG := 24.0     ## degrees down (a lens shift in the style lens)


static func home_pos_my() -> Vector3:
	var a := deg_to_rad(HOME_YAW_DEG)
	var fwd := Vector3(sin(a), 0.0, -cos(a))
	var right := Vector3(cos(a), 0.0, sin(a))
	# the style lens' principal point sits left of the frame's middle: slide so the centre is mid-frame
	var side := (1672.0 * 0.5 - 530.0) * HOME_DIST_MY / 1000.0
	return Vector3(0.0, MPlan.deck_y() + HOME_UP, 0.0) - fwd * HOME_DIST_MY - right * side


func setup(p_look, p_cfg, p_opts: Dictionary) -> void:
	super.setup(p_look, p_cfg, p_opts)
	if not opts.has("pose"):
		_start_pos = home_pos_my()
		home()


func home() -> void:
	pos = home_pos_my()
	yaw = -deg_to_rad(HOME_YAW_DEG)
	pitch = 0.0
	lens_shift = _pitch_to_shift(-deg_to_rad(HOME_PITCH_DEG))
	_apply()
