extends Node
## Free-fly camera rig of the open world (the scene's CAMERA_RIG), with a HUD (openworld/hud.gd)
## and live tuning of the level gap, haze banks and seed.
##
## Keys: mouse looks (captured; Tab or the right mouse button toggles capture), W A S D move
## along the view, E / Q up / down, Shift x3, mouse wheel steps the speed presets
## (1.3 walk / 3.4 run / 10 / 30 car / 80 / 250 m/s). T / G / B jump to the top / mid / ground
## level at eye height (x and d kept, pitch reset). H back to the spawn pose. V free lens /
## style lens (the game's shift lens, pitch locked). L lot names. Arrow up / down pick a tuning
## value, left / right change it (auto-repeat). R resets the tuning. F3 toggles the HUD.
## Esc, F1, F2, F12 and the digits belong to scripts/main.gd.
##
## Game args: --pose=x,y,z,yaw[,pitch] (yaw degrees to the right, pitch degrees down),
## --style (start in the style lens), --hud (show the HUD in a shot), --no-hud,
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
const REBUILD_DELAY := 0.35
const REPEAT_DELAY := 0.35
const REPEAT_EVERY := 0.08

## tuning items: [tune key, HUD label]
const TUNE := [
	["gap", "level gap"],
	["bank_density", "bank density"],
	["bank_half", "bank half-thick"],
	["bank_soft", "bank soft ramp"],
	["base_density", "base density"],
	["seed", "seed"],
	["cloud_cover", "cloud cover"],
	["cloud_height", "cloud height"],
	["cloud_scale", "cloud scale"],
	["cloud_density", "cloud opacity"],
]

## tune values at process start (static: survives the scene reload, so R is a true reset)
static var _defaults := {}

var look
var camera: Camera3D
var opts: Dictionary = {}
var hud: CanvasLayer
var pos := Vector3.ZERO
var yaw := 0.0       ## camera.rotation.y (rad, positive = to the left)
var pitch := 0.0     ## camera.rotation.x (rad, positive = up)
var speed_idx := START_SPEED
var style := false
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
	if _defaults.is_empty():
		for it in TUNE:
			_defaults[it[0]] = Plan.tune[it[0]]
	_selftest = opts.has("fly-selftest")

	_start_pos = Vector3(Plan.SPAWN_X, Plan.level_y(1) + Plan.EYE, -Plan.SPAWN_D)
	_start_yaw = -PI * 0.5   # forward = +x (east), along the main canyon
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
	set_style(opts.has("style"))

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
	if camera == null or Sim.shot_mode:
		return
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			yaw -= event.relative.x * SENS
			if not style:
				pitch = clampf(pitch - event.relative.y * SENS, -PITCH_MAX, PITCH_MAX)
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
		KEY_T: to_level(2)
		KEY_G: to_level(1)
		KEY_B: to_level(0)
		KEY_H: home()
		KEY_V: set_style(not style)
		KEY_L: toggle_labels()
		KEY_R: reset_tune()
		KEY_F3: hud.visible = not hud.visible


func _process(delta: float) -> void:
	if camera == null:
		return
	_frame += 1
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
	camera.global_position = pos
	camera.rotation = Vector3(pitch, yaw, 0.0)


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


## Jump to level i at eye height, keeping x and d; pitch level.
func to_level(i: int) -> void:
	pos.y = Plan.level_y(i) + Plan.EYE
	pitch = 0.0
	_apply()


func home() -> void:
	pos = Vector3(Plan.SPAWN_X, Plan.level_y(1) + Plan.EYE, -Plan.SPAWN_D)
	yaw = -PI * 0.5
	pitch = 0.0
	_apply()


## Style lens = scripts/look.gd make_camera() exactly (shift lens, verticals stay vertical).
func set_style(on: bool) -> void:
	style = on
	if on:
		camera.projection = Camera3D.PROJECTION_FRUSTUM
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		var s: float = camera.near / Builder.F
		camera.size = Builder.H * s
		camera.frustum_offset = Vector2((Builder.W * 0.5 - Builder.U0) * s, (Builder.V0 - Builder.H * 0.5) * s)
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
	sel = posmod(sel + dir, TUNE.size())


## Change the selected tuning value one step in direction dir (+1 / -1).
func tune_step(dir: int) -> void:
	var key: String = TUNE[sel][0]
	var t: Dictionary = Plan.tune
	match key:
		"gap":
			_set_gap(clampf(float(t["gap"]) + 10.0 * dir, 100.0, 500.0))
		"bank_density", "base_density", "cloud_density":
			t[key] = float(t[key]) * pow(1.15, dir)
		"bank_half":
			t["bank_half"] = clampf(float(t["bank_half"]) + 5.0 * dir, 10.0, 120.0)
			t["bank_soft"] = minf(float(t["bank_soft"]), float(t["bank_half"]))
		"bank_soft":
			t["bank_soft"] = clampf(float(t["bank_soft"]) + 5.0 * dir, 5.0, float(t["bank_half"]))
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


## New level gap; the camera keeps its height above its nearest level (stays on its deck).
func _set_gap(g: float) -> void:
	if is_equal_approx(g, float(Plan.tune["gap"])):
		return
	var li := Plan.level_at(pos.y)
	var off := pos.y - Plan.level_y(li)
	Plan.tune["gap"] = g
	pos.y = Plan.level_y(li) + off
	_apply()
	_schedule_rebuild()


func reset_tune() -> void:
	var regen := false
	for k in _defaults:
		if k == "gap":
			continue
		if Plan.tune[k] != _defaults[k]:
			if k == "seed":
				regen = true
			Plan.tune[k] = _defaults[k]
	if not is_equal_approx(float(Plan.tune["gap"]), float(_defaults["gap"])):
		_set_gap(float(_defaults["gap"]))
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
	for it in TUNE:
		items.append([it[1], _fmt(it[0])])
	var c := city()
	hud.refresh({
		"pos": pos, "speed": float(SPEEDS[speed_idx]),
		"speed_label": SPEED_NAMES[speed_idx],
		"fast": not Sim.shot_mode and Input.is_physical_key_pressed(KEY_SHIFT),
		"style": style, "sel": sel, "items": items,
		"rebuilding": _rebuilding,
		"build_ms": int(c.last_build_ms()) if c != null and c.has_method("last_build_ms") else 0,
		"labels": bool(Plan.tune["labels"]),
	})


static func _fmt(key: String) -> String:
	var v = Plan.tune[key]
	match key:
		"gap": return "%d m" % int(v)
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

func _run_selftest() -> void:
	var fails: PackedStringArray = PackedStringArray()
	var t: Dictionary = Plan.tune
	var before := {}
	for it in TUNE:
		before[it[0]] = t[it[0]]

	# speed presets
	var s0 := speed_idx
	step_speed(1)
	if speed_idx != mini(s0 + 1, SPEEDS.size() - 1): fails.append("speed up")
	step_speed(-1)
	if speed_idx != s0: fails.append("speed down")

	# teleports
	for i in [2, 0, 1]:
		pitch = 0.3
		to_level(i)
		if not is_equal_approx(pos.y, Plan.level_y(i) + Plan.EYE) or pitch != 0.0:
			fails.append("to_level %d" % i)
	pos.x = 100.0
	to_level(2)
	if pos.x != 100.0: fails.append("to_level keeps x")

	# lens
	set_style(true)
	if camera.projection != Camera3D.PROJECTION_FRUSTUM or pitch != 0.0: fails.append("style lens")
	set_style(false)
	if camera.projection != Camera3D.PROJECTION_PERSPECTIVE or not is_equal_approx(camera.fov, FREE_FOV): fails.append("free lens")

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
	to_level(2)
	for i in TUNE.size():
		sel = i
		var key: String = TUNE[i][0]
		var v0 = t[key]
		tune_step(1)
		if not (float(t[key]) > float(v0)): fails.append("%s up (%s -> %s)" % [key, str(v0), str(t[key])])
		if key == "gap" and not is_equal_approx(pos.y, Plan.level_y(2) + Plan.EYE):
			fails.append("gap keeps deck height (y %.2f, top %.2f)" % [pos.y, Plan.level_y(2)])
		tune_step(-1)
		if not is_equal_approx(float(t[key]), float(v0)): fails.append("%s down (%s -> %s)" % [key, str(v0), str(t[key])])
	sel = 0
	select(1)
	if sel != 1: fails.append("select down")
	select(-2)
	if sel != TUNE.size() - 1: fails.append("select wraps")
	sel = 0

	# reset after real changes, then a (forced) rebuild must report back
	sel = 0
	tune_step(1)
	sel = 5
	tune_step(1)
	sel = 1
	tune_step(1)
	if not _rebuilding: fails.append("gap/seed change schedules a rebuild")
	reset_tune()
	for k in before:
		if not is_equal_approx(float(t[k]), float(_defaults[k])):
			fails.append("reset %s" % k)
	if not is_equal_approx(pos.y, Plan.level_y(2) + Plan.EYE): fails.append("reset keeps deck height")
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
	if not pos.is_equal_approx(Vector3(Plan.SPAWN_X, Plan.level_y(1) + Plan.EYE, -Plan.SPAWN_D)): fails.append("home")

	# back to the start pose and lens, so the shot shows the normal view
	pos = _start_pos
	yaw = _start_yaw
	pitch = _start_pitch
	sel = 0
	set_style(opts.has("style"))
	if fails.is_empty():
		print("[flycam] selftest ok")
	else:
		print("[flycam] selftest FAILED: ", ", ".join(fails))
