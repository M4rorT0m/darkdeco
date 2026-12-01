extends "res://openworld/fly_cam.gd"
## Fly camera of scene "tower": the open world's fly camera (openworld/fly_cam.gd: keys, HUD,
## style lens as the default, --pose=x,y,z,yaw[,pitch], --free, --hud), with this scene's home
## pose (south of the tower, looking north at the front face at terrace height) and its own sky
## and fog (tower/haze.gd: no fog by default). F toggles the preview of the open world's city haze
## (game arg --tw-fog=1 starts with it on). There is no city here, so the city-only keys (K decor,
## L names, rebuilds after a layer-gap / seed / depth change) do nothing.

const TowerPlan = preload("res://tower/plan.gd")
const TowerHaze = preload("res://tower/haze.gd")

const HOME_DIST := 170.0   ## m in front of the casino tier's front face


static func home_pos() -> Vector3:
	return Vector3(0.0, TowerPlan.terrace_y() + Plan.EYE, TowerPlan.HALF_CASINO + HOME_DIST)


func setup(p_look, p_cfg, p_opts: Dictionary) -> void:
	super.setup(p_look, p_cfg, p_opts)
	TowerHaze.init_from_args(opts)
	if not opts.has("pose"):
		_start_pos = home_pos()
		_start_yaw = 0.0
		_start_pitch = 0.0
		pos = _start_pos
		yaw = 0.0
		pitch = 0.0
		lens_shift = 0.0
		_apply()
	_apply_haze()


func _unhandled_input(event: InputEvent) -> void:
	if camera != null and not Sim.shot_mode and event is InputEventKey and event.pressed \
			and not event.echo and event.physical_keycode == KEY_F:
		toggle_fog()
		return
	super._unhandled_input(event)


## City-haze preview on / off (key F).
func toggle_fog() -> void:
	TowerHaze.fog_on = not TowerHaze.fog_on
	_apply_haze()
	print("[tower] city haze preview %s" % ("on" if TowerHaze.fog_on else "off"))


func _apply_haze() -> void:
	TowerHaze.apply(self, opts)


func home() -> void:
	pos = home_pos()
	yaw = 0.0
	pitch = 0.0
	lens_shift = 0.0
	_apply()
