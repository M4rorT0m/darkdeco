extends Node
## Camera rig for the fixed painted view: follow drift, mouse parallax and lens zoom.
##
## The camera never rotates. It only slides by a small offset (a "shift lens" move), so the
## frame keeps the painting's flat frontal look while near and far layers move against each
## other (parallax):
##  - follow drift: the camera trails the walker by FOLLOW_GAIN x their displacement from
##    PLAYER_HOME, so with the walker at their start pose the frame is exactly the composition.
##  - mouse parallax: the mouse position nudges the camera by up to PARALLAX meters
##    (mouse right = camera right), as if leaning to look around the near buildings.
##  - zoom (mouse wheel, + / -, middle mouse resets): a narrower off-axis frustum aimed at the
##    walker, clamped to the full frame.
## The total offset is clamped to DRIFT_MIN .. DRIFT_MAX, the range tested to render without
## holes (docs/SCENES.md). F1 / F2 compare modes return the camera to the exact concept pose.
## All values come from the active scene config.

const Builder = preload("res://scripts/builder.gd")
const Sim = preload("res://scripts/sim.gd")

const ZOOM_MIN := 1.0
const ZOOM_MAX := 5.0
const ZOOM_STEP := 1.2         ## zoom factor per wheel notch
const ZOOM_SMOOTH := 9.0       ## 1/s, how fast the zoom eases to its target
const PAN_SMOOTH := 5.0        ## 1/s, how fast the zoomed view follows the walker
const DRIFT_SMOOTH := 1.6      ## 1/s, how lazily the camera trails the walker
const PARALLAX_SMOOTH := 3.0   ## 1/s, how softly the camera follows the mouse
const AIM_HEIGHT := 1.0        ## meters above the walker's feet to center the zoom on

var camera: Camera3D
var look                       ## scripts/look.gd (post material, compare mode)
var home := Vector3.ZERO       ## camera rest position
var player_home := Vector3.ZERO
var follow_gain := Vector3.ZERO
var parallax_amp := Vector2.ZERO
var drift_min := Vector3.ZERO
var drift_max := Vector3.ZERO
var debug_shift := Vector3.ZERO   ## --cam-shift=x,y,z: fixed extra offset for tests (unclamped)

var zoom := 1.0
var target_zoom := 1.0
var center := Vector2(Builder.W * 0.5, Builder.H * 0.5)   ## zoom window center, camera px
var follow := Vector3.ZERO      ## smoothed follow offset
var parallax := Vector3.ZERO    ## smoothed parallax offset
var _mouse_in := true
var _s := 0.0                   ## near-plane meters per px


func setup(p_look, cfg: GDScript, opts: Dictionary) -> void:
	look = p_look
	camera = look.camera
	home = camera.position
	_s = camera.near / Builder.F
	player_home = cfg.PLAYER_HOME
	follow_gain = cfg.FOLLOW_GAIN
	parallax_amp = cfg.PARALLAX
	drift_min = cfg.DRIFT_MIN
	drift_max = cfg.DRIFT_MAX
	# a scene entered at its start pose (no spawn point) is home by definition: offset 0
	var pl := _player()
	if pl != null and Sim.spawn == "":
		player_home = pl.global_position
	if opts.has("cam-shift"):
		var c: Array = Array(String(opts["cam-shift"]).split(",")).map(func(s): return float(s))
		debug_shift = Vector3(c[0], c[1], c[2])
	target_zoom = clampf(float(opts.get("zoom", "1")), ZOOM_MIN, ZOOM_MAX)
	zoom = target_zoom
	follow = _follow_target()
	_apply_position()
	center = _target_center(zoom)
	_apply_lens()


## Current camera offset from its rest position (without the debug shift).
func offset() -> Vector3:
	return _clamp_box(follow + parallax)


func _unhandled_input(event: InputEvent) -> void:
	if Sim.shot_mode:
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				target_zoom = minf(target_zoom * ZOOM_STEP, ZOOM_MAX)
			MOUSE_BUTTON_WHEEL_DOWN:
				target_zoom = maxf(target_zoom / ZOOM_STEP, ZOOM_MIN)
			MOUSE_BUTTON_MIDDLE:
				target_zoom = ZOOM_MIN
	elif event is InputEventKey and event.pressed:
		match event.physical_keycode:
			KEY_EQUAL, KEY_KP_ADD:
				target_zoom = minf(target_zoom * ZOOM_STEP, ZOOM_MAX)
			KEY_MINUS, KEY_KP_SUBTRACT:
				target_zoom = maxf(target_zoom / ZOOM_STEP, ZOOM_MIN)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_mouse_in = false
	elif what == NOTIFICATION_WM_MOUSE_ENTER or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_mouse_in = true


func _process(delta: float) -> void:
	if camera == null:
		return
	var snap: bool = Sim.shot_mode
	var comparing: bool = look != null and look.compare_mode != 0
	# zoom, eased in log space so every wheel notch feels the same
	var kz: float = 1.0 if snap else 1.0 - exp(-ZOOM_SMOOTH * delta)
	zoom = exp(lerpf(log(zoom), log(target_zoom), kz))
	if absf(zoom - target_zoom) < 0.0005:
		zoom = target_zoom
	# drift + parallax (the compare overlays need the exact concept pose)
	var ft: Vector3 = Vector3.ZERO if comparing else _follow_target()
	var pt: Vector3 = Vector3.ZERO if (comparing or snap) else _parallax_target()
	if snap or comparing:
		follow = ft
		parallax = pt
	else:
		follow = follow.lerp(ft, 1.0 - exp(-DRIFT_SMOOTH * delta))
		parallax = parallax.lerp(pt, 1.0 - exp(-PARALLAX_SMOOTH * delta))
	_apply_position()
	# the zoom window follows the walker, measured in the moved camera's own frame
	var kp: float = 1.0 if snap else 1.0 - exp(-PAN_SMOOTH * delta)
	center = _clamp_center(center.lerp(_target_center(zoom), kp), zoom)
	_apply_lens()


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D


func _follow_target() -> Vector3:
	var pl := _player()
	if pl == null:
		return Vector3.ZERO
	return _clamp_box((pl.global_position - player_home) * follow_gain)


func _parallax_target() -> Vector3:
	if not _mouse_in:
		return Vector3.ZERO
	var vp := get_viewport()
	var size: Vector2 = vp.get_visible_rect().size
	var mp: Vector2 = vp.get_mouse_position()
	if not Rect2(Vector2.ZERO, size).has_point(mp):
		return Vector3.ZERO
	var m: Vector2 = (mp / size * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
	return Vector3(m.x * parallax_amp.x, -m.y * parallax_amp.y, 0.0)


func _clamp_box(o: Vector3) -> Vector3:
	return Vector3(clampf(o.x, drift_min.x, drift_max.x), clampf(o.y, drift_min.y, drift_max.y), clampf(o.z, drift_min.z, drift_max.z))


func _apply_position() -> void:
	camera.position = home + offset() + debug_shift


## The walker's aim point in the moved camera's pixel frame (same lens, camera not rotated).
func _player_px() -> Vector2:
	var pl := _player()
	if pl == null:
		return Vector2(Builder.W * 0.5, Builder.H * 0.5)
	var p: Vector3 = pl.global_position + Vector3(0, AIM_HEIGHT, 0)
	var c: Vector3 = camera.global_position
	var d: float = c.z - p.z
	if d < 0.5:
		return center
	return Vector2(Builder.U0 + (p.x - c.x) * Builder.F / d, Builder.V0 - (p.y - c.y) * Builder.F / d)


func _target_center(z: float) -> Vector2:
	return _clamp_center(_player_px(), z)


## Keep the zoomed window (W/z x H/z px) inside the full frame.
func _clamp_center(c: Vector2, z: float) -> Vector2:
	var hw: float = Builder.W * 0.5 / z
	var hh: float = Builder.H * 0.5 / z
	return Vector2(clampf(c.x, hw, Builder.W - hw), clampf(c.y, hh, Builder.H - hh))


func _apply_lens() -> void:
	camera.size = Builder.H * _s / zoom
	camera.frustum_offset = Vector2((center.x - Builder.U0) * _s, (Builder.V0 - center.y) * _s)
	if look and look.post_mat:
		# keep the F1/F2 concept overlay aligned with the zoomed view
		var w: float = 1.0 / zoom
		look.post_mat.set_shader_parameter("concept_rect", Vector4(center.x / Builder.W - w * 0.5, center.y / Builder.H - w * 0.5, w, w))
