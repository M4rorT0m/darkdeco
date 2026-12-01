extends Node
## Free-fly camera rig of the open world (the scene's CAMERA_RIG), with a HUD (openworld/hud.gd)
## and live tuning of the layer gap, depth, haze banks, clouds and seed.
##
## Keys: mouse looks (captured; Tab or the right mouse button toggles capture), W A S D move
## along the view, E / Q up / down, Shift x3, mouse wheel steps the speed presets
## (1.3 walk / 3.4 run / 10 / 30 car / 80 / 250 m/s). T / B jump to the top / lowest walkable
## layer, G to the ground, Page Up / Page Down one layer up / down (all at eye height, x and d
## kept, pitch reset). H back to the start pose (Plan.START_*: scene 1's place, looking north). V style lens (the default: the game's shift lens,
## verticals stay vertical; mouse up / down shifts the lens up / down instead of pitching) /
## free lens (debugging). L lot names. K cycles the decoration buildings (show / hide / highlight).
## Arrow up / down pick a tuning value, left / right change it (auto-repeat). R resets the
## tuning. F3 toggles the HUD. F (openworld/walk/rig.gd) back to walking.
## Esc, F1, F2, F12 and the digits belong to scripts/main.gd, M to the scene menu (scripts/scene_menu.gd).
## Owned by openworld/walk/rig.gd (the scene's CAMERA_RIG), which switches walk / fly with F: while
## not active (walk mode) this camera reads no input, moves nothing and only ticks pending rebuilds.
##
## Game args: --pose=x,y,z,yaw[,pitch] (yaw degrees to the right, pitch degrees down; in the style
## lens the pitch becomes the equivalent lens shift), --free (start in the free lens),
## --hud (show the HUD in a shot), --no-hud,
## --fly-selftest (runs every action once a few frames after start and prints the result).
## In shot mode: start pose and lens only, no mouse capture, no input.

const Sim = preload("res://scripts/sim.gd")
const Builder = preload("res://scripts/builder.gd")
const Plan = preload("res://openworld/plan.gd")
const Haze = preload("res://openworld/gen/haze.gd")
const Hud = preload("res://openworld/hud.gd")

const SPEEDS := [1.3, 3.4, 10.0, 30.0, 80.0, 250.0]
const SPEED_NAMES := ["walk", "run", "bike", "car", "express", "plane"]
const START_SPEED := 3
const FAST := 3.0
const SENS := 0.0022
const PITCH_MAX := 1.55
const FREE_FOV := 55.0
const LENS_MAX := 1.3      ## style lens: max vertical shift, in frame heights
const REBUILD_DELAY := 0.35
const REPEAT_DELAY := 0.35
const REPEAT_EVERY := 0.08

## tuning items: [tune key, HUD label]
const TUNE := [
	["layer_gap", "layer gap"],
	["depth", "depth"],
	["veil_up", "veil height"],
	["bank_density", "bank density"],
	["bank_half", "bank half-thick"],
	["bank_soft", "bank soft ramp"],
	["base_density", "base density"],
	["seed", "seed"],
]
## cloud tuning, listed only while the clouds are on (--ow-clouds=1; off by default for now)
const CLOUD_TUNE := [
	["cloud_cover", "cloud cover"],
	["cloud_height", "cloud height"],
	["cloud_scale", "cloud scale"],
	["cloud_density", "cloud opacity"],
]

## tune values at process start (static: survives the scene reload, so R is a true reset)
static var _defaults := {}
var _items: Array = []   ## TUNE (+ CLOUD_TUNE while the clouds are on)

var look
var camera: Camera3D
var opts: Dictionary = {}
var hud: CanvasLayer
var active := true   ## openworld/walk/rig.gd: false in walk mode
var pos := Vector3.ZERO
var yaw := 0.0       ## camera.rotation.y (rad, positive = to the left)
var pitch := 0.0     ## camera.rotation.x (rad, positive = up)
var speed_idx := START_SPEED
var style := true
var lens_shift := 0.0  ## style lens: vertical shift of the principal point, in frame heights (+ = up)
var _base_off := Vector2.ZERO
var sel := 0
var _start_pos := Vector3.ZERO
var _start_yaw := 0.0
var _start_pitch := 0.0
var _rebuild_wait := -1.0     ## seconds until the debounced rebuild, < 0 = none pending
var _rebuild_frames := -1     ## frames to wait (so "rebuilding" is drawn) before rebuilding
var _rebuilding := false
var _rep_dir := 0
var _rep_t := 0.0
var _frame := 0
var _selftest := false
var _rebuilt_count := 0
var _city_conn: Node


func setup(p_look, _cfg, p_opts: Dictionary) -> void:
	look = p_look
	opts = p_opts
	camera = look.camera
	Plan.init_once()
	_items = TUNE.duplicate()
	if bool(Plan.tune["clouds"]):
		_items.append_array(CLOUD_TUNE)
	if _defaults.is_empty():
		for it in TUNE + CLOUD_TUNE:
			_defaults[it[0]] = Plan.tune[it[0]]
	_selftest = opts.has("fly-selftest")

	_start_pos = _spawn_pos()
	_start_yaw = _home_yaw()   # scene 1's view, north up the D|E canyon (Plan.START_YAW)
	_start_pitch = 0.0
	if opts.has("pose"):
		var c: Array = Array(String(opts["pose"]).split(",")).map(func(v): return float(v))
		if c.size() >= 4:
			_start_pos = Vector3(c[0], c[1], c[2])
			_start_yaw = -deg_to_rad(c[3])
			_start_pitch = -deg_to_rad(c[4]) if c.size() > 4 else 0.0
		else:
			push_error("[flycam] --pose needs x,y,z,yaw[,pitch]")
	pos = _start_pos
	yaw = _start_yaw
	pitch = _start_pitch
	set_style(not opts.has("free"))
	if style:
		lens_shift = _pitch_to_shift(_start_pitch)
		_apply()

	hud = Hud.new()
	add_child(hud)
	hud.visible = not opts.has("no-hud") and (not Sim.shot_mode or opts.has("hud"))

	_connect_city()
	_apply_labels()
	_apply()
	_refresh_hud()
	if not Sim.shot_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	if not Sim.shot_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func city() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("openworld_city")


func _connect_city() -> void:
	var c := city()
	if c == null or c == _city_conn:
		return
	_city_conn = c
	if c.has_signal("rebuilt") and not c.is_connected("rebuilt", _on_rebuilt):
		c.connect("rebuilt", _on_rebuilt)


func _on_rebuilt() -> void:
	_rebuilt_count += 1
	_rebuilding = false
	_apply_labels()


# =====================================================================================
# input
# =====================================================================================

func _unhandled_input(event: InputEvent) -> void:
	if camera == null or Sim.shot_mode or not active:
		return
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			yaw -= event.relative.x * SENS
			look_vertical(event.relative.y)
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_RIGHT: toggle_mouse()
			MOUSE_BUTTON_WHEEL_UP: step_speed(1)
			MOUSE_BUTTON_WHEEL_DOWN: step_speed(-1)
		return
	if not (event is InputEventKey and event.pressed):
		return
	var k: int = event.physical_keycode
	# up / down may auto-repeat (echo); every other key acts once per press
	if k == KEY_UP:
		select(-1)
		return
	if k == KEY_DOWN:
		select(1)
		return
	if event.echo:
		return
	match k:
		KEY_TAB: toggle_mouse()
		KEY_T: to_layer(Plan.LAYER_COUNT - 1)
		KEY_B: to_layer(0)
		KEY_G: to_ground()
		KEY_PAGEUP: step_layer(1)
		KEY_PAGEDOWN: step_layer(-1)
		KEY_K: cycle_decor()
		KEY_H: home()
		KEY_V: set_style(not style)
		KEY_L: toggle_labels()
		KEY_R: reset_tune()
		KEY_F3: hud.visible = not hud.visible


func _process(delta: float) -> void:
	if camera == null:
		return
	_frame += 1
	if not active:
		_tick_rebuild(delta)
		return
	if _selftest and _frame == 3:
		_run_selftest()
	if not Sim.shot_mode:
		_fly(delta)
		_repeat_tune(delta)
	_tick_rebuild(delta)
	_apply()
	_refresh_hud()


func _fly(delta: float) -> void:
	var basis := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var move := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): move -= basis.z
	if Input.is_physical_key_pressed(KEY_S): move += basis.z
	if Input.is_physical_key_pressed(KEY_A): move -= basis.x
	if Input.is_physical_key_pressed(KEY_D): move += basis.x
	if Input.is_physical_key_pressed(KEY_E): move += Vector3.UP
	if Input.is_physical_key_pressed(KEY_Q): move -= Vector3.UP
	if move.length() > 0.01:
		pos += move.normalized() * _speed() * delta


func _speed() -> float:
	var v: float = SPEEDS[speed_idx]
	if not Sim.shot_mode and Input.is_physical_key_pressed(KEY_SHIFT):
		v *= FAST
	return v


## Left / right change the selected tuning value: once on press, then auto-repeat while held.
func _repeat_tune(delta: float) -> void:
	var dir := 0
	if Input.is_physical_key_pressed(KEY_RIGHT): dir += 1
	if Input.is_physical_key_pressed(KEY_LEFT): dir -= 1
	if dir == 0:
		_rep_dir = 0
		return
	if dir != _rep_dir:
		_rep_dir = dir
		_rep_t = REPEAT_DELAY
		tune_step(dir)
		return
	_rep_t -= delta
	if _rep_t <= 0.0:
		_rep_t = REPEAT_EVERY
		tune_step(dir)


func _apply() -> void:
	if style:
		pitch = 0.0
		camera.frustum_offset = _base_off + Vector2(0.0, lens_shift * camera.size)
	camera.global_position = pos
	camera.rotation = Vector3(pitch, yaw, 0.0)


## Mouse up / down (dy pixels, + = down): pitch in the free lens, a vertical lens shift in the
## style lens (verticals stay vertical), with the same feel per pixel near the centre.
func look_vertical(dy: float) -> void:
	if style:
		lens_shift = clampf(lens_shift - dy * SENS * camera.near / maxf(camera.size, 1e-6), -LENS_MAX, LENS_MAX)
	else:
		pitch = clampf(pitch - dy * SENS, -PITCH_MAX, PITCH_MAX)
	_apply()


## Lens shift (frame heights) that centres the view where pitch p (rad, + = up) would.
func _pitch_to_shift(p: float) -> float:
	return clampf(tan(p) * camera.near / maxf(camera.size, 1e-6), -LENS_MAX, LENS_MAX)


# =====================================================================================
# actions (keys call these; the selftest too)
# =====================================================================================

func toggle_mouse() -> void:
	if Sim.shot_mode:
		return
	var cap := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if cap else Input.MOUSE_MODE_CAPTURED


func step_speed(dir: int) -> void:
	speed_idx = clampi(speed_idx + dir, 0, SPEEDS.size() - 1)


## The start / home pose (Plan.START_*, user decision 2026-12-01: scene 1's camera in its place).
static func _spawn_pos() -> Vector3:
	return Vector3(Plan.START_X, Plan.layer_y(Plan.START_LAYER) + Plan.START_EYE, -Plan.START_D)


static func _home_yaw() -> float:
	return -deg_to_rad(Plan.START_YAW)


## Jump to walkable layer i at eye height, keeping x and d; pitch level.
func to_layer(i: int) -> void:
	pos.y = Plan.layer_y(clampi(i, 0, Plan.LAYER_COUNT - 1)) + Plan.EYE
	pitch = 0.0
	_apply()


func to_ground() -> void:
	pos.y = Plan.ground_y() + Plan.EYE
	pitch = 0.0
	_apply()


## One layer up (+1) or down (-1) from the nearest layer; from below the stack Page Up goes to
## the lowest layer, from above it Page Down to the top one.
func step_layer(dir: int) -> void:
	var li := Plan.layer_at(pos.y)
	if dir > 0 and pos.y < Plan.layer_y(0) - 5.0:
		li = 0
	elif dir < 0 and pos.y > Plan.top_y() + Plan.EYE + 5.0:
		li = Plan.LAYER_COUNT - 1
	else:
		li += dir
	to_layer(li)


## Decoration-only buildings: show / hide / highlight (the city node keeps the mode).
func cycle_decor() -> void:
	var c := city()
	if c != null and c.has_method("set_decor_mode"):
		c.set_decor_mode((int(c.decor_mode()) + 1) % 3)


func _decor_mode() -> int:
	var c := city()
	if c != null and c.has_method("decor_mode"):
		return int(c.decor_mode())
	return int(Plan.tune.get("decor", 0))


## openworld/walk/rig.gd: on = fly mode. from_view: start at the camera's current view (its position,
## yaw, and its pitch / lens shift as this lens's shift), else keep the pose set up at start.
func set_active(on: bool, from_view := true) -> void:
	active = on
	if not on:
		return
	if from_view:
		var p := camera.global_rotation.x
		var sh := 0.0
		if camera.projection == Camera3D.PROJECTION_FRUSTUM:
			sh = (camera.frustum_offset.y - _base_off.y) / maxf(camera.size, 1e-6)
		pos = camera.global_position
		yaw = camera.global_rotation.y
		pitch = 0.0 if style else p
		lens_shift = clampf(sh + _pitch_to_shift(p), -LENS_MAX, LENS_MAX) if style else 0.0
	set_style(style)
	_apply()
	if not Sim.shot_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func home() -> void:
	pos = _spawn_pos()
	yaw = _home_yaw()
	pitch = 0.0
	lens_shift = 0.0
	_apply()


## Style lens = scripts/look.gd make_camera() exactly (shift lens, verticals stay vertical).
func set_style(on: bool) -> void:
	style = on
	if on:
		camera.projection = Camera3D.PROJECTION_FRUSTUM
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		var s: float = camera.near / Builder.F
		camera.size = Builder.H * s
		_base_off = Vector2((Builder.W * 0.5 - Builder.U0) * s, (Builder.V0 - Builder.H * 0.5) * s)
		camera.frustum_offset = _base_off + Vector2(0.0, lens_shift * camera.size)
		pitch = 0.0
	else:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = FREE_FOV
		camera.frustum_offset = Vector2.ZERO
	_apply()


func toggle_labels() -> void:
	Plan.tune["labels"] = not bool(Plan.tune["labels"])
	_apply_labels()


func _apply_labels() -> void:
	if not is_inside_tree():
		return
	var on := bool(Plan.tune["labels"])
	for n in get_tree().get_nodes_in_group("openworld_labels"):
		if "visible" in n:
			n.visible = on


func select(dir: int) -> void:
	sel = posmod(sel + dir, _items.size())


## Change the selected tuning value one step in direction dir (+1 / -1).
func tune_step(dir: int) -> void:
	var key: String = _items[sel][0]
	var t: Dictionary = Plan.tune
	match key:
		"layer_gap":
			_set_layer_gap(clampf(float(t["layer_gap"]) + 5.0 * dir, 30.0, 200.0))
		"depth":
			var dv := clampf(float(t["depth"]) + 25.0 * dir, 100.0, 1200.0)
			if not is_equal_approx(dv, float(t["depth"])):
				t["depth"] = dv
				_schedule_rebuild()
		"veil_up":
			t["veil_up"] = clampf(float(t["veil_up"]) + 10.0 * dir, 20.0, 800.0)
		"bank_density", "base_density", "cloud_density":
			t[key] = float(t[key]) * pow(1.15, dir)
		"bank_half":
			t["bank_half"] = clampf(float(t["bank_half"]) + 10.0 * dir, 10.0, 400.0)
			t["bank_soft"] = minf(float(t["bank_soft"]), float(t["bank_half"]))
		"bank_soft":
			t["bank_soft"] = clampf(float(t["bank_soft"]) + 10.0 * dir, 5.0, float(t["bank_half"]))
		"seed":
			t["seed"] = maxi(0, int(t["seed"]) + dir)
			_schedule_rebuild()
		"cloud_cover":
			t[key] = clampf(float(t[key]) + 0.05 * dir, 0.05, 1.0)
		"cloud_height":
			t[key] = clampf(float(t[key]) + 5.0 * dir, 10.0, 200.0)
		"cloud_scale":
			t[key] = clampf(float(t[key]) * pow(1.1, dir), 60.0, 1500.0)
	_apply_haze()


## New layer gap; the camera keeps its height above its nearest layer (stays on its deck).
func _set_layer_gap(g: float) -> void:
	if is_equal_approx(g, float(Plan.tune["layer_gap"])):
		return
	var li := Plan.layer_at(pos.y)
	var off := pos.y - Plan.layer_y(li)
	Plan.tune["layer_gap"] = g
	pos.y = Plan.layer_y(li) + off
	_apply()
	_schedule_rebuild()


func reset_tune() -> void:
	var regen := false
	for k in _defaults:
		if k == "layer_gap":
			continue
		if Plan.tune[k] != _defaults[k]:
			if k == "seed" or k == "depth":
				regen = true
			Plan.tune[k] = _defaults[k]
	if not is_equal_approx(float(Plan.tune["layer_gap"]), float(_defaults["layer_gap"])):
		_set_layer_gap(float(_defaults["layer_gap"]))
	if regen:
		_schedule_rebuild()
	_apply_haze()


func _apply_haze() -> void:
	var c := city()
	Haze.apply(c if c != null else self, opts)


func _schedule_rebuild() -> void:
	_rebuild_wait = REBUILD_DELAY
	_rebuilding = true


func _tick_rebuild(delta: float) -> void:
	if _rebuild_wait >= 0.0:
		_rebuild_wait -= delta
		if _rebuild_wait < 0.0:
			_rebuild_frames = 2   # let the HUD draw "rebuilding" first
	elif _rebuild_frames > 0:
		_rebuild_frames -= 1
		if _rebuild_frames == 0:
			_rebuild_frames = -1
			_rebuild_now()


func _rebuild_now() -> void:
	_rebuild_wait = -1.0
	_rebuild_frames = -1
	var c := city()
	if c == null or not c.has_method("rebuild"):
		_rebuilding = false
		return
	_connect_city()
	c.rebuild()


func _refresh_hud() -> void:
	if hud == null or not hud.visible:
		return
	var items: Array = []
	for it in _items:
		items.append([it[1], _fmt(it[0])])
	var c := city()
	hud.refresh({
		"pos": pos, "speed": float(SPEEDS[speed_idx]),
		"speed_label": SPEED_NAMES[speed_idx],
		"fast": not Sim.shot_mode and Input.is_physical_key_pressed(KEY_SHIFT),
		"style": style, "lens_shift": lens_shift, "sel": sel, "items": items,
		"rebuilding": _rebuilding,
		"build_ms": int(c.last_build_ms()) if c != null and c.has_method("last_build_ms") else 0,
		"labels": bool(Plan.tune["labels"]),
		"decor": _decor_mode(),
	})


static func _fmt(key: String) -> String:
	var v = Plan.tune[key]
	match key:
		"layer_gap", "depth", "veil_up": return "%d m" % int(v)
		"bank_density": return "%.4f /m" % float(v)
		"base_density": return "%.5f /m" % float(v)
		"bank_half", "bank_soft": return "%d m" % int(v)
		"seed": return str(int(v))
		"cloud_cover": return "%.2f" % float(v)
		"cloud_density": return "%.4f /m" % float(v)
		"cloud_height", "cloud_scale": return "%d m" % int(round(float(v)))
	return str(v)


# =====================================================================================
# selftest (--fly-selftest): every action once, programmatically
# =====================================================================================

func _tune_index(key: String) -> int:
	for i in _items.size():
		if _items[i][0] == key:
			return i
	return 0


func _run_selftest() -> void:
	var fails: PackedStringArray = PackedStringArray()
	var t: Dictionary = Plan.tune
	var before := {}
	for it in _items:
		before[it[0]] = t[it[0]]
	var top := Plan.LAYER_COUNT - 1

	# speed presets
	var s0 := speed_idx
	step_speed(1)
	if speed_idx != mini(s0 + 1, SPEEDS.size() - 1): fails.append("speed up")
	step_speed(-1)
	if speed_idx != s0: fails.append("speed down")

	# teleports
	for i in [top, 0, Plan.SPAWN_LAYER]:
		pitch = 0.3
		to_layer(i)
		if not is_equal_approx(pos.y, Plan.layer_y(i) + Plan.EYE) or pitch != 0.0:
			fails.append("to_layer %d" % i)
	to_ground()
	if not is_equal_approx(pos.y, Plan.ground_y() + Plan.EYE): fails.append("to_ground")
	step_layer(1)
	if not is_equal_approx(pos.y, Plan.layer_y(0) + Plan.EYE): fails.append("page up from the ground")
	to_layer(Plan.SPAWN_LAYER)
	step_layer(1)
	if not is_equal_approx(pos.y, Plan.layer_y(Plan.SPAWN_LAYER + 1) + Plan.EYE): fails.append("page up")
	step_layer(-1)
	step_layer(-1)
	if not is_equal_approx(pos.y, Plan.layer_y(Plan.SPAWN_LAYER - 1) + Plan.EYE): fails.append("page down")
	to_layer(top)
	step_layer(1)
	if not is_equal_approx(pos.y, Plan.top_y() + Plan.EYE): fails.append("page up stops at the top")
	pos.y = Plan.top_y() + 300.0
	step_layer(-1)
	if not is_equal_approx(pos.y, Plan.top_y() + Plan.EYE): fails.append("page down from above")
	pos.x = 100.0
	to_layer(top)
	if pos.x != 100.0: fails.append("to_layer keeps x")

	# decoration mode: three presses come back round
	var dm0 := _decor_mode()
	if city() == null:
		fails.append("decor: no city")
	for k in 3:
		cycle_decor()
		if _decor_mode() != (dm0 + k + 1) % 3: fails.append("decor cycle %d" % k)

	# lens: the style lens is the default; mouse up / down shifts it, never pitches it
	if not opts.has("free") and not style: fails.append("style lens is the default")
	set_style(true)
	if camera.projection != Camera3D.PROJECTION_FRUSTUM or pitch != 0.0: fails.append("style lens")
	lens_shift = 0.0
	var off0 := camera.frustum_offset
	look_vertical(-100.0)   # mouse up
	if not (lens_shift > 0.0) or pitch != 0.0 or not (camera.frustum_offset.y > off0.y): fails.append("style lens shift up")
	look_vertical(100000.0)
	if not is_equal_approx(lens_shift, -LENS_MAX): fails.append("style lens shift clamp")
	lens_shift = 0.0
	set_style(false)
	if camera.projection != Camera3D.PROJECTION_PERSPECTIVE or not is_equal_approx(camera.fov, FREE_FOV): fails.append("free lens")
	look_vertical(-100.0)
	if not (pitch > 0.0): fails.append("free lens pitches")
	pitch = 0.0
	set_style(true)

	# labels
	var l0 := bool(t["labels"])
	toggle_labels()
	if bool(t["labels"]) == l0: fails.append("labels toggle")
	for n in get_tree().get_nodes_in_group("openworld_labels"):
		if "visible" in n and n.visible != bool(t["labels"]):
			fails.append("label node visibility")
			break
	toggle_labels()
	if bool(t["labels"]) != l0: fails.append("labels toggle back")

	# tuning: every item one step up and one step down (camera on the top deck)
	to_layer(top)
	for i in _items.size():
		sel = i
		var key: String = _items[i][0]
		var v0 = t[key]
		tune_step(1)
		if not (float(t[key]) > float(v0)): fails.append("%s up (%s -> %s)" % [key, str(v0), str(t[key])])
		if key == "layer_gap" and not is_equal_approx(pos.y, Plan.top_y() + Plan.EYE):
			fails.append("layer gap keeps deck height (y %.2f, top %.2f)" % [pos.y, Plan.top_y()])
		tune_step(-1)
		if not is_equal_approx(float(t[key]), float(v0)): fails.append("%s down (%s -> %s)" % [key, str(v0), str(t[key])])
	sel = 0
	select(1)
	if sel != 1: fails.append("select down")
	select(-2)
	if sel != _items.size() - 1: fails.append("select wraps")
	sel = 0

	# reset after real changes, then a (forced) rebuild must report back
	sel = _tune_index("layer_gap")
	tune_step(1)
	sel = _tune_index("seed")
	tune_step(1)
	sel = _tune_index("depth")
	tune_step(1)
	sel = _tune_index("bank_density")
	tune_step(1)
	if not _rebuilding: fails.append("layer gap / seed / depth change schedules a rebuild")
	reset_tune()
	for k in before:
		if not is_equal_approx(float(t[k]), float(_defaults[k])):
			fails.append("reset %s" % k)
	if not is_equal_approx(pos.y, Plan.top_y() + Plan.EYE): fails.append("reset keeps deck height")
	var c := city()
	if c != null:
		var n0 := _rebuilt_count
		_rebuild_now()
		if _rebuilt_count != n0 + 1: fails.append("rebuilt signal")
		if _rebuilding: fails.append("rebuilding flag cleared")
	else:
		fails.append("no openworld_city node")

	# home
	pos = Vector3(1, 2, 3)
	home()
	if not pos.is_equal_approx(_spawn_pos()): fails.append("home")
	if not is_equal_approx(yaw, _home_yaw()): fails.append("home yaw")

	# back to the start pose and lens, so the shot shows the normal view
	pos = _start_pos
	yaw = _start_yaw
	pitch = _start_pitch
	sel = 0
	set_style(not opts.has("free"))
	lens_shift = _pitch_to_shift(_start_pitch) if style else 0.0
	_apply()
	if fails.is_empty():
		print("[flycam] selftest ok")
	else:
		print("[flycam] selftest FAILED: ", ", ".join(fails))
