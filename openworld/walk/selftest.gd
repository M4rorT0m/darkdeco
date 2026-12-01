extends Node
## --walk-selftest[=FILE|builtin]: drives the REAL walker (scripts/actors/player.gd) with synthetic
## input along waypoints and reports, then quits (exit code 0 = PASS, 1 = FAIL). Created by
## openworld/walk/rig.gd; the tool is openworld/tools/walk_check.py (hidden desktop).
##
## Input path: the move actions (move_left / right / forward / back, run) are pressed through
## Input.action_press with analog strengths, the same actions the keyboard feeds, so the walker
## uses the same controller, acceleration, camera-relative turning and collisions as in play: no
## teleporting. Each physics frame the direction to the next waypoint is turned into the camera's
## frame (the walk camera turns, player.gd rotates the input by its yaw).
##
## Waypoints: FILE[,FILE...] (one "x d" pair per line, world plan coordinates; # comments; the
## files joined in order), default openworld/walk/guide.txt (the whole way: start -> MERIDIAN -> THE
## COURIER's doorstep -> back to the plaza); "builtin" = the Kreuzung part only: scene 6's route
## (cornertest/camera_rail.gd ROUTE: walkway, junction plaza, stair foot, stair top, landing, the
## street) moved into the world.
##
## --walk-fall-test=x,y,z (test only, no walk): once he stands on a floor (put him there with
## --walk-at), he is moved to x,y,z (e.g. above THE OPENING of the bridge) and must fall and be put
## back by the rig's fall guard at the floor position where he last stood. One PASS / FAIL line.
##
## First a key test (unless --walk-keys=0), with synthetic key / mouse events through
## Input.parse_input_event: F to fly and back, only the active mode moves, wheel, right-drag orbit,
## Q, R, Tab, F3. One "[walk-test] PASS|FAIL ..." line per check.
##
## Per waypoint one line: reached or not, time, position, on floor. Final: "WALK PASS" or
## "WALK FAIL <reason>" (stuck = no progress toward the waypoint for STUCK_S, fell = the rig's fall
## guard fired, off route = farther than OFF_ROUTE from the segment, timeout).
## Options: --walk-run=0 (walk instead of run), --walk-shots=DIR (a frame at every waypoint, no HUD;
## with --walk-shots-every=T also one every T s of walking, DIR/t_NNNN.png),
## --walk-reach=m (default REACH), --walk-gap-test (key test: change the layer gap +5 m and back with
## two real city rebuilds; the walker must keep his height above the walkway layer and his floor).

const Sim = preload("res://scripts/sim.gd")
const Handbuilt = preload("res://openworld/lots/handbuilt.gd")
const KreuzungRail = preload("res://cornertest/camera_rail.gd")
const Plan = preload("res://openworld/plan.gd")

const Follow = preload("res://openworld/walk/follow_cam.gd")

const DEFAULT_FILE := Follow.GUIDE_FILE
const START_WAIT := 1.5
const REACH := 0.8
const STUCK_S := 5.0
const STUCK_GAIN := 0.3
const OFF_ROUTE := 6.0
const MOVES := ["move_left", "move_right", "move_forward", "move_back", "run"]

var rig: Node
var player: CharacterBody3D
var opts: Dictionary = {}
var wps: PackedVector2Array = PackedVector2Array()   ## world (x, z)
var src := ""
var _i := 0
var _t := 0.0
var _phase := "wait"   ## wait, keys, walk, done
var _best := INF
var _best_t := 0.0
var _falls0 := 0
var _run := true
var _reach := REACH
var _shots := ""
var _every := 0.0      ## --walk-shots-every=T: also a frame every T s of walking
var _every_t := 0.0
var _every_n := 0
var _shot_q: Array = []
var _shooting := false
var _fail := ""
var _timeout := 0.0
var _keys_ok := true


func setup(p_rig: Node, p_opts: Dictionary) -> void:
	rig = p_rig
	player = rig.player
	opts = p_opts
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run = String(opts.get("walk-run", "1")) != "0"
	_reach = float(opts.get("walk-reach", str(REACH)))
	_shots = String(opts.get("walk-shots", ""))
	_every = float(opts.get("walk-shots-every", "0"))
	if _shots != "":
		DirAccess.make_dir_recursive_absolute(_shots)
		if rig.fly.hud != null:
			rig.fly.hud.visible = false
	var arg := String(opts["walk-selftest"])
	if arg == "1":
		arg = DEFAULT_FILE
	if arg == "builtin":
		src = "builtin (scene 6's route in the Kreuzung)"
		var o := Vector3(Handbuilt.DROP_X, 0.0, -Handbuilt.DROP_D)
		for p in KreuzungRail.ROUTE:
			var w: Vector3 = (p as Vector3) + o
			wps.append(Vector2(w.x, w.z))
	else:
		src = arg
		wps = Follow.load_points(arg.split(",", false))
		if wps.is_empty():
			_fail = "no waypoints read from %s" % arg
	var total := 0.0
	for i in range(1, wps.size()):
		total += wps[i].distance_to(wps[i - 1])
	_timeout = total / (2.0 if _run else 0.8) + 40.0
	print("[walk-test] %d waypoints, %.0f m, from %s, %s" % [wps.size(), total, src, "running" if _run else "walking"])


func _physics_process(delta: float) -> void:
	if _phase == "done":
		return
	_t += delta
	if _phase == "wait":
		if _t >= START_WAIT:
			if _fail != "" or wps.is_empty():
				_finish(_fail if _fail != "" else "no waypoints")
				return
			if opts.has("walk-fall-test"):
				_phase = "keys"
				_fall_test()
			elif String(opts.get("walk-keys", "1")) != "0":
				_phase = "keys"
				_key_test()
			else:
				_start_walk()
		return
	if _phase != "walk":
		return
	var p := player.global_position
	var h := Vector2(p.x, p.z)
	if rig.falls > _falls0:
		_finish("fell (the fall guard put him back) before waypoint %d" % _i)
		return
	if _t > _timeout:
		_finish("timeout after %.0f s at waypoint %d" % [_t, _i])
		return
	var tgt := wps[_i]
	var dist := h.distance_to(tgt)
	if dist < _reach:
		_report(_i, true)
		_queue_shot(_i)
		_i += 1
		_best = INF
		_best_t = _t
		if _i >= wps.size():
			_finish("")
			return
		tgt = wps[_i]
		dist = h.distance_to(tgt)
	if _i > 0:
		var off := _seg_dist(h, wps[_i - 1], tgt)
		if off > OFF_ROUTE:
			_finish("off route: %.1f m from the segment to waypoint %d" % [off, _i])
			return
	if dist < _best - STUCK_GAIN:
		_best = dist
		_best_t = _t
	elif _t - _best_t > STUCK_S:
		_finish("stuck: no progress toward waypoint %d for %.0f s (%.1f m left)" % [_i, STUCK_S, dist])
		return
	_steer(tgt - h)
	if _every > 0.0 and _shots != "":
		_every_t += delta
		if _every_t >= _every:
			_every_t = 0.0
			_every_n += 1
			_shot_q.append(_shots.path_join("t_%04d.png" % _every_n))
			if not _shooting:
				_shoot()


## World direction (x, z) -> the move actions in the camera's frame (player.gd turns them back).
func _steer(to: Vector2) -> void:
	var cam := get_viewport().get_camera_3d()
	var d := Vector3(to.x, 0.0, to.y).normalized()
	if cam != null and cam.has_meta("walk_yaw"):
		d = d.rotated(Vector3.UP, -cam.global_rotation.y)
	_press("move_right", maxf(d.x, 0.0))
	_press("move_left", maxf(-d.x, 0.0))
	_press("move_back", maxf(d.z, 0.0))
	_press("move_forward", maxf(-d.z, 0.0))
	_press("run", 1.0 if _run else 0.0)


func _press(action: String, strength: float) -> void:
	if strength > 0.001:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func _release_all() -> void:
	for a in MOVES:
		Input.action_release(a)


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _start_walk() -> void:
	_phase = "walk"
	_t = 0.0
	_best = INF
	_best_t = 0.0
	_falls0 = rig.falls
	if not player._active:
		_finish("the walker is not active (no floor at the start?)")


func _report(i: int, reached: bool) -> void:
	var p := player.global_position
	print("[walk-test] waypoint %2d/%d %s  t=%6.1f s  pos=(%.2f, %.2f, %.2f)  plan x %.1f d %.1f  target x %.1f d %.1f  on_floor=%s" % [
		i, wps.size() - 1, "reached    " if reached else "NOT reached", _t, p.x, p.y, p.z, p.x, -p.z,
		wps[i].x, -wps[i].y, str(player.is_on_floor())])


func _finish(reason: String) -> void:
	_phase = "done"
	_release_all()
	for j in range(_i, wps.size()):
		if reason != "":
			_report(j, false)
	var ok := reason == "" and _keys_ok
	if ok:
		print("[walk-test] WALK PASS: %d waypoints in %.1f s, falls %d" % [wps.size(), _t, rig.falls])
	else:
		print("[walk-test] WALK FAIL: %s" % (reason if reason != "" else "key test failed"))
	_quit.call_deferred(0 if ok else 1)


func _quit(code: int) -> void:
	while _shooting or not _shot_q.is_empty():
		await get_tree().process_frame
	for k in 3:
		await get_tree().process_frame
	get_tree().quit(code)


# =====================================================================================
# frames along the way (--walk-shots=DIR)
# =====================================================================================

func _queue_shot(i: int) -> void:
	if _shots == "":
		return
	_shot_q.append(_shots.path_join("wp_%02d.png" % i))
	if not _shooting:
		_shoot()


func _shoot() -> void:
	_shooting = true
	while not _shot_q.is_empty():
		await RenderingServer.frame_post_draw
		var path: String = _shot_q.pop_front()
		var img := get_viewport().get_texture().get_image()
		print("[walk-test] frame %s err=%d" % [path, img.save_png(path)])
	_shooting = false


# =====================================================================================
# key test (synthetic events through the normal input path)
# =====================================================================================

func _check(ok: bool, what: String) -> void:
	print("[walk-test] %s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_keys_ok = false


func _key(code: int, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)


func _mouse_button(button: int, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = Vector2(400, 300)
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _frames(n: int) -> void:
	for k in n:
		await get_tree().physics_frame


func _key_test() -> void:
	var follow: Node = rig.follow
	var cam: Camera3D = rig.camera
	_check(rig.walking, "starts in walk mode")
	_check(player._active and cam.has_meta("walk_yaw"), "walker active, camera marked walk_yaw")
	var walker0 := player.global_position
	await _frames(2)
	# F: fly at the current view
	var cam0 := cam.global_position
	_tap(KEY_F)
	await _frames(2)
	_check(not rig.walking and rig.fly.active and not player._active, "F switches to fly (walker frozen)")
	_check(cam.global_position.distance_to(cam0) < 0.05, "fly starts at the current view (moved %.3f m)" % cam.global_position.distance_to(cam0))
	# only fly reads W now
	_key(KEY_W, true)
	await _frames(15)
	_key(KEY_W, false)
	await _frames(1)
	_check(cam.global_position.distance_to(cam0) > 1.0, "W flies the camera (%.1f m)" % cam.global_position.distance_to(cam0))
	_check(player.global_position.distance_to(walker0) < 0.01, "W does not move the walker in fly mode")
	# F back: behind the walker
	_tap(KEY_F)
	await _frames(3)
	var pivot: Vector3 = player.global_position + Vector3.UP * 1.2
	_check(rig.walking and follow.active and player._active and not rig.fly.active, "F switches back to walk")
	_check(absf(cam.global_position.distance_to(pivot) - float(follow._arm_length)) < 0.5 and not follow.is_manual(),
		"camera back behind the walker (arm %.1f m, auto view)" % float(follow._arm_length))
	# wheel
	var d0: float = follow._walk_distance
	_mouse_button(MOUSE_BUTTON_WHEEL_UP, true)
	_mouse_button(MOUSE_BUTTON_WHEEL_UP, false)
	await _frames(1)
	_check(float(follow._walk_distance) < d0 - 0.5, "wheel up: closer (%.1f -> %.1f m)" % [d0, float(follow._walk_distance)])
	# right-drag orbit
	var y0: float = follow._walk_yaw
	_mouse_button(MOUSE_BUTTON_RIGHT, true)
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(120, 0)
	mm.position = Vector2(520, 300)
	Input.parse_input_event(mm)
	Input.flush_buffered_events()
	_mouse_button(MOUSE_BUTTON_RIGHT, false)
	await _frames(1)
	_check(follow.is_manual() and absf(wrapf(float(follow._walk_yaw) - y0, -PI, PI)) > 0.3,
		"right-drag orbits (yaw %+.1f deg)" % rad_to_deg(wrapf(float(follow._walk_yaw) - y0, -PI, PI)))
	# Q held
	var y1: float = follow._walk_yaw
	_key(KEY_Q, true)
	await _frames(20)
	_key(KEY_Q, false)
	_check(wrapf(float(follow._walk_yaw) - y1, -PI, PI) > 0.1, "Q turns (yaw %+.1f deg)" % rad_to_deg(wrapf(float(follow._walk_yaw) - y1, -PI, PI)))
	# R
	_tap(KEY_R)
	await _frames(2)
	_check(not follow.is_manual() and is_equal_approx(float(follow._zoom_factor), 1.0), "R: back to the auto view")
	# Tab
	_tap(KEY_TAB)
	await _frames(2)
	_check(follow.overview and cam.projection == Camera3D.PROJECTION_PERSPECTIVE, "Tab: overview")
	_tap(KEY_TAB)
	await _frames(2)
	_check(not follow.overview and cam.projection == Camera3D.PROJECTION_FRUSTUM, "Tab again: walk view (shift lens)")
	# F3
	var hv: bool = rig.fly.hud.visible
	_tap(KEY_F3)
	await _frames(1)
	_check(rig.fly.hud.visible != hv, "F3 toggles the hint")
	_tap(KEY_F3)
	_check(player.global_position.distance_to(walker0) < 0.05, "the walker stayed where he was during the key test")
	if opts.has("walk-gap-test"):
		await _gap_test()
	_tap(KEY_R)
	await _frames(30)   # let him settle
	_start_walk()


func _fall_test() -> void:
	var c: Array = Array(String(opts["walk-fall-test"]).split(",")).map(func(v): return float(v))
	await _frames(20)
	if not player.is_on_floor() or c.size() < 3:
		_check(false, "fall test: he must stand on a floor first (--walk-at) and x,y,z must be given")
		_phase = "done"
		_quit.call_deferred(1)
		return
	var stood := player.global_position
	var f0: int = rig.falls
	print("[walk-test] fall test: standing at %s, moved (test only) to %s" % [stood, Vector3(c[0], c[1], c[2])])
	player.global_position = Vector3(c[0], c[1], c[2])
	player.velocity = Vector3.ZERO
	var t := 0.0
	while rig.falls == f0 and t < 12.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	var fell: bool = rig.falls > f0
	await _frames(30)
	var back := player.global_position
	_check(fell, "fall test: the fall guard fired after %.1f s" % t)
	_check(fell and back.distance_to(stood) < 0.6 and player.is_on_floor(),
		"fall test: back at the last floor %s (now %s, %.2f m off), on floor %s" % [stood, back, back.distance_to(stood), str(player.is_on_floor())])
	_phase = "done"
	print("[walk-test] WALK %s: fall test" % ("PASS" if _keys_ok else "FAIL"))
	_quit.call_deferred(0 if _keys_ok else 1)


func _gap_test() -> void:
	var fly: Node = rig.fly
	for dir in [1, -1]:
		var h0 := player.global_position.y - Plan.layer_y(Plan.SPAWN_LAYER)
		var g0 := float(Plan.tune["layer_gap"])
		fly.sel = fly._tune_index("layer_gap")
		fly.tune_step(dir)
		fly._rebuild_now()
		await _frames(30)
		var h1 := player.global_position.y - Plan.layer_y(Plan.SPAWN_LAYER)
		_check(absf(h1 - h0) < 0.1 and player.is_on_floor() and rig.falls == 0,
			"layer gap %d -> %d m (rebuilt): walker %.2f -> %.2f m above the walkway layer, on floor %s" % [
			int(g0), int(Plan.tune["layer_gap"]), h0, h1, str(player.is_on_floor())])
		_check(absf(rig.camera.global_position.y - player.global_position.y) < 30.0, "camera stays with him (dy %.1f m)" % (rig.camera.global_position.y - player.global_position.y))
