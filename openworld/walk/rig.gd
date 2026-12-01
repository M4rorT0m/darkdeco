extends Node
## The open world's camera rig (openworld/scene.gd CAMERA_RIG): WALK mode (the default) and FLY mode.
##
## Nodes: this rig owns
##   Fly     openworld/fly_cam.gd     the free-fly debug camera with its HUD and live tuning (unchanged
##                                    behaviour; inactive in walk mode, it then only ticks rebuilds)
##   Follow  openworld/walk/follow_cam.gd  the walk camera (scene 6's camera, ported)
##   WalkSelfTest  openworld/walk/selftest.gd  only with --walk-selftest
## The walker is NOT made here: it is scene 1's detective that the Kreuzung place already builds
## (openworld/lots/kreuzung/people_static.gd: scripts/actors/player.gd through cornertest/actors/
## people.gd, floor_max_angle 66 degrees for the stairs), which stands frozen in its concept pose at
## the start. Walk mode switches its physics on (same controller, input, acceleration and collisions
## as in scene 6); fly mode freezes it where it is. Being a child of the place, it moves with the
## place when the layer gap changes (handbuilt.gd on_city_rebuilt), so it keeps its floor.
##
## Keys (walk mode): W A S D / arrows walk, Shift runs (player.gd), Q / E or right-drag orbit, wheel
## distance, Tab overview, R auto view (follow_cam.gd), F fly / walk, F3 key hint on / off.
## Fly mode: openworld/fly_cam.gd's keys, F back to walking. M (scene menu), Esc, F1, F2, F12 and the
## digits belong to scripts/main.gd.
##
## Start mode: walk, unless --pose, --fly, --free or --fly-selftest is given (then fly, exactly as
## before: the walker stays frozen, nothing of walk mode touches the frame), or there is no walker
## (--dropin=0, --dropin-actors=0). Shot mode (--shot): static frame, the walker in his pose.
## Game args: --fly (start flying), --walk-at=x,y,z[,yaw] (put the walker there, world coordinates,
## yaw degrees right of north), --walk-selftest[=FILE|builtin] (openworld/walk/selftest.gd), plus
## follow_cam.gd's --walk-orbit / --walk-distance / --walk-guide / --walk-log.
##
## Lot name labels (gen/emit_labels.gd, group "openworld_labels"): hidden in walk mode; fly mode
## shows them as its L key / Plan.tune["labels"] say (fly_cam.gd _apply_labels), also after rebuilds.
##
## Robustness: a walker that falls more than FALL_LIMIT m below the last floor he stood on is put
## back there (one line printed); without any floor (colliders missing) he is put back at his start
## and stands still.

const Sim = preload("res://scripts/sim.gd")
const Plan = preload("res://openworld/plan.gd")
const FlyCam = preload("res://openworld/fly_cam.gd")
const Follow = preload("res://openworld/walk/follow_cam.gd")
const SelfTest = preload("res://openworld/walk/selftest.gd")

const TOGGLE_KEY := KEY_F
const FALL_LIMIT := 15.0
const HINT := "WASD / arrows walk   Shift run   Q E / right-drag turn   wheel distance   Tab overview   R auto view   F fly   F3 hint   M scenes"

var look
var camera: Camera3D
var opts: Dictionary = {}
var fly: Node
var follow: Node
var player: CharacterBody3D
var walking := false
var falls := 0                      ## times the fall guard put him back (selftest reads it)
var s_cam: float = 0.0:             ## people_static.gd (scene 1's NPC scaling) reads this
	get:
		return float(follow.s_cam) if follow != null and walking else _s_keep
var _s_keep := 0.0
var _last_floor := Vector3.ZERO     ## player.position (local to its parent) where he last stood
var _had_floor := false
var _start_local := Vector3.ZERO
var _stopped := false               ## no floor ever: he stands still
var _l4 := 0.0
var _city_conn: Node


func setup(p_look, cfg, p_opts: Dictionary) -> void:
	look = p_look
	camera = look.camera
	opts = p_opts
	fly = FlyCam.new()
	fly.name = "Fly"
	add_child(fly)
	fly.setup(look, cfg, opts)
	var want_walk := not (opts.has("pose") or opts.has("fly") or opts.has("free") or opts.has("fly-selftest"))
	player = _find_player()
	if player == null:
		if want_walk:
			print("[walk] no walker in the Kreuzung place (--dropin=0 / --dropin-actors=0?): fly mode only")
		want_walk = false
	else:
		_adopt()
	follow = Follow.new()
	follow.name = "Follow"
	add_child(follow)
	follow.setup(look, opts, player)
	_l4 = Plan.layer_y(Plan.SPAWN_LAYER)
	_connect_city()
	set_walking(want_walk, true)
	if opts.has("walk-selftest") and player != null:
		var t: Node = SelfTest.new()
		t.name = "WalkSelfTest"
		add_child(t)
		t.setup(self, opts)


## The detective of the Kreuzung place (openworld/lots/kreuzung/people_static.gd), or null.
func _find_player() -> CharacterBody3D:
	var city := get_tree().get_first_node_in_group("openworld_city")
	if city == null:
		return null
	var hb := city.get_node_or_null("handbuilt")
	if hb == null or not ("place" in hb) or hb.place == null or not is_instance_valid(hb.place):
		return null
	var n: Node = (hb.place as Node).find_child("Player", true, false)
	return n as CharacterBody3D


func _adopt() -> void:
	if not player.is_in_group("player"):
		player.add_to_group("player")
	if opts.has("walk-at"):
		var c: Array = Array(String(opts["walk-at"]).split(",")).map(func(v): return float(v))
		if c.size() >= 3:
			player.global_position = Vector3(c[0], c[1], c[2])
			if c.size() > 3:
				var a := deg_to_rad(float(c[3]))
				player.yaw = atan2(sin(a), -cos(a))
			player.velocity = Vector3.ZERO
			player._apply_pose(0.0)
		else:
			push_error("[walk] --walk-at needs x,y,z[,yaw]")
	_start_local = player.position


## initial: at setup (the fly camera keeps the pose it was set up with, so --pose frames are unchanged);
## otherwise the fly camera starts at the current view.
func set_walking(on: bool, initial := false) -> void:
	if on and player == null:
		return
	if not on and follow != null:
		if walking:
			_s_keep = float(follow.s_cam)
	walking = on
	if player != null:
		player._active = on and not Sim.shot_mode and not _stopped
		player.set_physics_process(on)
		if on:
			player.velocity = Vector3.ZERO
	follow.set_active(on)
	fly.set_active(not on, not initial)
	_apply_labels()
	if fly.hud != null:
		if on:
			fly.hud.show_hint(HINT)
		else:
			fly._refresh_hud()
	if not Sim.shot_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	print("[walk] mode: %s" % ("walk" if on else "fly"))


func _unhandled_input(event: InputEvent) -> void:
	if Sim.shot_mode or not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.physical_keycode
	if k == TOGGLE_KEY and player != null:
		set_walking(not walking)
		get_viewport().set_input_as_handled()
	elif k == KEY_F3 and walking and fly.hud != null:
		fly.hud.visible = not fly.hud.visible
		if fly.hud.visible:
			fly.hud.show_hint(HINT)
		get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	if not walking or player == null or Sim.shot_mode or not player._active:
		return
	_connect_city()
	if player.is_on_floor():
		_last_floor = player.position
		_had_floor = true
		return
	var ref := _last_floor if _had_floor else _start_local
	var parent := player.get_parent() as Node3D
	var ref_y: float = parent.to_global(ref).y if parent != null else ref.y
	if player.global_position.y < ref_y - FALL_LIMIT:
		falls += 1
		print("[walk] fell from %s: back to the %s at %s" % [player.global_position,
			"last floor" if _had_floor else "start (never stood on a floor)", parent.to_global(ref) if parent else ref])
		player.position = ref
		player.velocity = Vector3.ZERO
		player._vel_v = Vector3.ZERO
		if not _had_floor:
			_stopped = true
			player._active = false
			print("[walk] no floor under the walker (colliders missing? --dropin-nav=1): he stands still")
		follow.snap()


# =====================================================================================
# the city's live rebuild (layer gap)
# =====================================================================================

func _connect_city() -> void:
	var c := get_tree().get_first_node_in_group("openworld_city")
	if c == null or c == _city_conn:
		return
	_city_conn = c
	if c.has_signal("rebuilt") and not c.is_connected("rebuilt", _on_rebuilt):
		c.connect("rebuilt", _on_rebuilt)


## Walk mode: every lot label hidden; fly mode: fly_cam.gd's own setting.
func _apply_labels() -> void:
	if walking:
		for n in get_tree().get_nodes_in_group("openworld_labels"):
			if "visible" in n:
				n.visible = false
	else:
		fly._apply_labels()


## The place (and the walker under it) moved with the layer gap; a walker elsewhere is shifted by
## the walkway layer's change. The camera snaps behind him.
func _on_rebuilt() -> void:
	_apply_labels()   # the city made new labels (fly_cam.gd showed them just before)
	var l4 := Plan.layer_y(Plan.SPAWN_LAYER)
	var dy := l4 - _l4
	_l4 = l4
	if player == null or absf(dy) < 1e-4:
		return
	var hb := _city_conn.get_node_or_null("handbuilt") if _city_conn != null else null
	var under_place: bool = hb != null and "place" in hb and hb.place != null and (hb.place as Node).is_ancestor_of(player)
	if not under_place:
		player.global_position.y += dy
	player.velocity = Vector3.ZERO
	print("[walk] layer gap changed: walkway layer %+.1f m, walker at %s" % [dy, player.global_position])
	if walking:
		follow.snap()
