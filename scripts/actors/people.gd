extends Node3D
## PEOPLE: the player-controlled walker, two NPC walkers and the seated shop customer.
## Loaded by scripts/actors/actors.gd -> setup(world, opts).
##
## Concept pose (Sim.t = 0) - every figure is a dark silhouette seen in profile walking
## screen-right (we see its right side, the near arm swings forward = left leg in front):
##   player    feet (1088,590) -> world (19.36, 0, -34.7), hat top v 537.5 (53 px = 1.84 m)
##   NPC 1     left bridge, feet (365,527) -> d 59.8, x -9.9, hat top v 488 (38.5 px -> 2.3 m:
##             the painting draws him 1.25x too big for his depth, so his rig is scaled 1.25)
##   NPC 2     junction gallery ("upper walkway"), feet (697,481) -> d ~81, hat top v 448
##             (33 px -> 2.67 m: scaled ~1.45 like NPC 1, see _make_npc_upper)
##   customer  in the shop at the counter, hat top v 555.5, hunched over the counter
##
## Extra command line options (after `--`):
##   --player-test=SCRIPT   drive the player in shot mode, e.g. "right:1.5,forward+run:2"
##   --people-debug         add big copies of the model near the camera (model check)
##   --people-mask          draw every figure flat white (exact silhouettes for comparisons)

const Sim = preload("res://scripts/sim.gd")
const Builder = preload("res://scripts/builder.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const NpcWalker = preload("res://scripts/actors/npc_walker.gd")
const PlayerScript = preload("res://scripts/actors/player.gd")

## Concept placements (world meters; d = depth in front of the camera).
## feet midpoint px (1086.5, 590) at floor y 0 -> d = 5200 / 150 = 34.667
const PLAYER_FEET := Vector3(19.293, 0.0, -34.667)
const PLAYER_SCALE := 1.01
## gait phase at t = 0: just after the left heel strike, right heel lifting
const PLAYER_PHASE := 0.5
const NPC1_FEET := Vector3(-9.9, 0.0, -59.8)
const NPC1_SCALE := 1.25
## coat back at concept u 1324 (x/d 0.794), hat at u 1338, hand on the counter edge (1343,575)
const CUSTOMER_FEET := Vector3(24.97, 0.0, -31.2)
const CUSTOMER_YAW := 1.7453           # 100 deg: faces the counter (+X), angled a little inward
const CUSTOMER_SEAT := 0.64             # bar stool
const NPC2_FEET_PX := Vector2(697.0, 481.0)
const NPC2_HEIGHT_PX := 34.0
const NPC2_YAW := 0.367                 # 21 deg: heading toward the camera-right at t = 0
## junction gallery corners (regions/junction.gd "upper_walkway_quad") if the anchor is missing
const NPC2_QUAD_FALLBACK := [Vector3(12.126, 1.091, -64.5), Vector3(16.356, 1.691, -87.0),
	Vector3(4.437, 4.147, -87.0), Vector3(3.774, 3.505, -74.0)]

var world
var player: CharacterBody3D
var npcs: Array = []
var customer: Node3D
var customer_rig: Node3D
var _mask := false          ## --people-mask: draw every figure flat white (silhouette checks)
var _tune := {}             ## --tune=who.key=value,... dev overrides (who: player npc1 npc2 cust)


func setup(p_world, opts: Dictionary) -> void:
	world = p_world
	_mask = opts.has("people-mask")
	_parse_tune(String(opts.get("tune", "")))
	var anchors: Dictionary = world.registry.get("anchors", {})
	_make_player(String(opts.get("player-test", "")))
	_make_npc_bridge()
	_make_npc_upper(anchors)
	_make_customer(anchors)
	if opts.has("people-debug"):
		_make_debug_models()


func _process(_delta: float) -> void:
	if customer_rig:
		customer_rig.pose_sit(Sim.t)


# =====================================================================================
# helpers
# =====================================================================================

## Dev tool: --tune=cust.seat_h=0.66,player.arm_swing=8 overrides cfg values per figure
## (numbers or #colors), so parameter sweeps need no file edits.
func _parse_tune(src: String) -> void:
	for item in src.split(",", false):
		var kv := item.split("=")
		var wk := kv[0].split(".")
		if kv.size() != 2 or wk.size() != 2:
			continue
		if not _tune.has(wk[0]):
			_tune[wk[0]] = {}
		_tune[wk[0]][wk[1]] = kv[1] if kv[1].begins_with("#") else float(kv[1])


func _tuned(who: String, cfg: Dictionary) -> Dictionary:
	if _tune.has(who):
		for k in _tune[who]:
			cfg[k] = _tune[who][k]
	return cfg


func _tv(who: String, key: String, dflt: float) -> float:
	return float(_tune.get(who, {}).get(key, dflt))


## Colors are authored "as seen in the concept at the concept position": unfog them there.
static func _cfg_colors(cfg: Dictionary, at: Vector3) -> Dictionary:
	for k in ["coat", "hat", "skin", "hand", "hair", "trousers", "shoes", "sweater", "shirt", "tie"]:
		if cfg.has(k):
			cfg[k] = Builder.unfog(cfg[k], at)
	return cfg


func _new_rig(cfg: Dictionary, scl: float) -> Node3D:
	if _mask:
		for k in ["coat", "hat", "skin", "hand", "hair", "trousers", "shoes", "sweater", "shirt", "tie"]:
			cfg[k] = Color.WHITE
		for k in ["rx_coat", "rx_hat", "rx_skin", "rx_legs", "fog"]:
			cfg[k] = 0.0
		cfg["detail"] = 0     # a silhouette mask: no painted light or layers
	var r: Node3D = PersonRig.new()
	r.name = "Rig"
	r.setup(world, cfg)
	r.scale = Vector3.ONE * scl
	return r


## Yaw (rad, model faces +Z) that shows the figure in exact profile, facing screen-right,
## when it stands at world point p.
static func profile_yaw(p: Vector3) -> float:
	var view := Vector3(p.x - Builder.CAM.x, 0.0, p.z - Builder.CAM.z).normalized()
	var right := Vector3(-view.z, 0.0, view.x)   # view rotated -90 deg about Y: screen right
	if right.x < 0.0:
		right = -right
	return atan2(right.x, right.z)


# =====================================================================================
# player (main walkway)
# =====================================================================================

func _make_player(test_script: String) -> void:
	var at := PLAYER_FEET + Vector3(0, 1.1, 0)
	var cfg := PersonRig.detective_look(_cfg_colors(_tuned("player", {
		# coat #16191c (dark core px 1080-1091 / 546-578), face #7f756c (1091,543) lit by the
		# gooseneck lamp: baked, since the lamp's orange cannot give the painting's grey-beige
		"coat": "#16191c", "hat": "#18140f", "skin": "#8a8076", "hand": "#4b4140", "hair": "#16120e",
		"sweater": "#35242a", "shirt": "#7d7a74", "tie": "#4d1b1d",
		"trousers": "#1a1512", "shoes": "#120d0a",
		"rx_coat": 0.03, "rx_hat": 0.04, "rx_skin": 0.12, "rx_legs": 0.10,
		"stride": 0.92, "arm_swing": 9.0, "lean": 1.0, "toe_off": 20.0,
		# painted light from the gooseneck lamp over the walkway (to his right, above)
		"key": Vector3(0.7, 0.55, 0.3),
	}), at))
	var rig := _new_rig(cfg, PLAYER_SCALE)
	player = PlayerScript.new()
	player.name = "Player"
	player.add_to_group("player")
	add_child(player)
	player.stride_world = 0.92 * PLAYER_SCALE
	var yaw: float = profile_yaw(PLAYER_FEET) + deg_to_rad(_tv("player", "yaw_off", 0.0))
	player.setup_player(rig, {"pos": PLAYER_FEET, "yaw": yaw, "phase": _tv("player", "phase", PLAYER_PHASE)}, test_script)


# =====================================================================================
# NPC 1 - left bridge, walking right at t = 0
# =====================================================================================

func _make_npc_bridge() -> void:
	var at := NPC1_FEET + Vector3(0, 1.2, 0)
	var cfg := _cfg_colors(_tuned("npc1", {
		"coat": "#101920", "hat": "#0e1821", "skin": "#1c2228", "hair": "#0e1418",
		"trousers": "#10171c", "shoes": "#0c1014",
		"rx_coat": 0.03, "rx_hat": 0.03, "rx_skin": 0.1, "rx_legs": 0.05,
		"stride": 1.12, "arm_swing": 24.0, "lean": 1.0,
		# concept: chest ~1 px deeper, coat hem ~1.5 px further forward than the base build
		"torso_f": 1.3, "torso_b": 1.12, "torso_dz": 0.02, "hem_dz": 0.06, "hem_back": 0.18,
	}), at)
	var rig := _new_rig(cfg, NPC1_SCALE)
	var w: Node3D = NpcWalker.new()
	w.name = "NpcBridge"
	add_child(w)
	# from behind the left building (u < 283 at this depth) to just short of the junction
	var path := PackedVector3Array([Vector3(-17.5, 0.0, NPC1_FEET.z), Vector3(11.0, 0.0, NPC1_FEET.z)])
	w.setup_walker(rig, path, NPC1_FEET.x - path[0].x, 1.0, {
		"speed": 1.35, "stride": 1.12 * NPC1_SCALE, "phase0": 0.5,
		"pause_end": 4.0, "pause_start": 6.0, "turn_sign": -1.0,
	})
	npcs.append(w)


# =====================================================================================
# NPC 2 - upper walkway (geometry by the junction author)
# =====================================================================================

func _make_npc_upper(anchors: Dictionary) -> void:
	# regions/junction.gd: the "upper walkway" is a raised gallery ramp (near edge d 64.5 .. 74,
	# back edge d 87, rising ~11 deg toward the far left), published as the bilinear patch
	# "upper_walkway_quad" = [near@u718, back@u718, back@u581, near@u581]. NPC 2's feet
	# (697, 481) land on it at d ~81 where the painted 33 px figure is 2.67 m tall: like the
	# bridge NPC he is drawn too big for his depth, so his rig is scaled (forced perspective).
	# He strolls the gallery: at t = 0 walking down toward the junction (screen right).
	var quad: PackedVector3Array = anchors.get("upper_walkway_quad", PackedVector3Array())
	if quad.size() != 4:
		quad = PackedVector3Array(NPC2_QUAD_FALLBACK)
	var hit: Array = floor_at_px(quad, NPC2_FEET_PX.x, NPC2_FEET_PX.y)
	var feet: Vector3 = hit[0]
	var across: float = hit[1]
	var d: float = Builder.depth(feet)
	var scl: float = Builder.m_at(NPC2_HEIGHT_PX, d) / 1.84
	var at := feet + Vector3(0, 1.0 * scl, 0)
	var cfg := _cfg_colors(_tuned("npc2", {
		# coat #11171d (core px 692-701 / 455-476), hat #161a20, face #434449..#474a51 (697,450)
		"coat": "#11171d", "hat": "#161a20", "skin": "#474a50", "hair": "#101418",
		"trousers": "#11161b", "shoes": "#0d1014",
		"rx_coat": 0.03, "rx_hat": 0.03, "rx_skin": 0.1, "rx_legs": 0.05,
		"stride": 0.6, "arm_swing": 10.0, "lean": 1.0, "toe_off": 20.0,
		# concept: a boxy column ~8 px wide from the shoulders down, hardly any hem flare
		"hem_back": 0.18, "hem_front": 0.17, "coat_flare": 0.0, "hem_margin_b": 0.03, "hem_margin_f": 0.04,
		"torso_f": 1.1, "torso_b": 1.1, "torso_w": 1.12,
	}), at)
	var rig := _new_rig(cfg, scl)
	var w: Node3D = NpcWalker.new()
	w.name = "NpcUpper"
	add_child(w)
	# The painted figure reads 3/4 front (boxy ~8 px column, head centred, feet side by side):
	# at t = 0 he heads down the gallery toward its near end above the junction, yaw ~21 deg
	# (toward the camera and right). Path: far end (u 606, mid-line) -> corner C -> concept
	# point -> E (just short of the near end edge, overlooking the stairs), and back.
	var dirv := Vector3(sin(NPC2_YAW), 0.0, cos(NPC2_YAW))
	var r0: Vector3 = seg_at_u(quad[0], quad[3], 606.0)
	var b0: Vector3 = seg_at_u(quad[1], quad[2], 606.0)
	var far: Vector3 = r0.lerp(b0, across)
	var c: Vector3 = _on_plane(quad, feet - dirv * 1.6)
	var e: Vector3 = _on_plane(quad, feet + dirv * _dist_to_edge(feet, dirv, quad[0], quad[1], 0.6))
	var path := PackedVector3Array([far, c, feet, e])
	var s0: float = far.distance_to(c) + c.distance_to(feet)
	w.setup_walker(rig, path, s0, 1.0, {
		"speed": 1.1, "stride": 0.6 * scl, "phase0": 0.5,
		"pause_end": 7.0, "pause_start": 4.0, "turn_sign": 1.0,
	})
	npcs.append(w)


## p moved vertically onto the plane through the quad's corners 0, 1, 3 (gallery floor).
static func _on_plane(quad: PackedVector3Array, p: Vector3) -> Vector3:
	var n: Vector3 = (quad[1] - quad[0]).cross(quad[3] - quad[0])
	if absf(n.y) < 1e-6:
		return p
	var y: float = quad[0].y - (n.x * (p.x - quad[0].x) + n.z * (p.z - quad[0].z)) / n.y
	return Vector3(p.x, y, p.z)


## Horizontal distance from p along dirv to the plan line a-c, minus a margin.
static func _dist_to_edge(p: Vector3, dirv: Vector3, a: Vector3, c: Vector3, margin: float) -> float:
	var e := Vector2(c.x - a.x, c.z - a.z)
	var dv := Vector2(dirv.x, dirv.z)
	var den: float = dv.x * e.y - dv.y * e.x
	if absf(den) < 1e-6:
		return 2.0
	var w := Vector2(a.x - p.x, a.z - p.z)
	var s: float = (w.x * e.y - w.y * e.x) / den
	return maxf(s - margin, 0.5)


## Point on the segment a -> c (world) that projects onto concept column u.
static func seg_at_u(a: Vector3, c: Vector3, u: float) -> Vector3:
	var k: float = (u - Builder.U0) / Builder.F
	var da: float = Builder.depth(a)
	var dd: float = Builder.depth(c) - da
	var t: float = (k * da - a.x) / ((c.x - a.x) - k * dd)
	return a.lerp(c, t)


## Floor point of a bilinear walkway patch [near0, back0, back1, near1] seen at concept px
## (u, v). Returns [point, fraction across from the near edge to the back edge].
static func floor_at_px(quad: PackedVector3Array, u: float, v: float) -> Array:
	var r: Vector3 = seg_at_u(quad[0], quad[3], u)
	var w: Vector3 = seg_at_u(quad[1], quad[2], u)
	var m: float = (v - Builder.V0) / Builder.F
	var dr: float = Builder.depth(r)
	var t: float = (Builder.CAM.y - r.y - m * dr) / ((w.y - r.y) + m * (Builder.depth(w) - dr))
	return [r.lerp(w, t), t]


# =====================================================================================
# seated customer (inside the shop, behind the glass)
# =====================================================================================

func _make_customer(_anchors: Dictionary) -> void:
	# The shop front lies in the wall plane x = 23 (regions/shop.gd); the bar counter's front
	# face is x = 25.4, top y = 0.967. The customer's hand rests on the counter edge at concept
	# px (1342, 575) -> d = 25.4 / 0.812 = 31.3, so he sits on a bar stool just in front of the
	# counter facing it (+X). The window sill (y 1.0 at x 23) hides everything below px ~586.
	var feet := Vector3(_tv("cust", "x", CUSTOMER_FEET.x), 0.0, -_tv("cust", "d", -CUSTOMER_FEET.z))
	var at := feet + Vector3(0, 1.2, 0)
	var cfg := _cfg_colors(_tuned("cust", {
		# body #362b21 (rect 1326-1336 / 566-584), hat #341a09, face #8c6544 (1340,562):
		# backlit by the warm interior, the shop has no real light inside -> baked colors
		"coat": "#30231a", "hat": "#33190a", "skin": "#8c6544", "hand": "#5e4527", "hair": "#2a1a0e",
		"trousers": "#2a2018", "shoes": "#1a120c",
		"rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0,
		"seat_h": CUSTOMER_SEAT, "lean": 12.0, "head_pitch": 22.0, "neck_dz": -0.03, "torso_w": 0.85,
		# head turned toward the window: the painting shows his lit face under the brim
		"head_yaw": -20.0, "brim_scale": 1.15,
		"thigh_fwd": 80.0, "knee_flex": 85.0, "arm_fwd": 25.0, "elbow": 50.0,
		"hem_front": 0.40, "hem_back": 0.20,
	}), at)
	customer_rig = _new_rig(cfg, 1.0)
	customer = Node3D.new()
	customer.name = "Customer"
	customer.add_child(customer_rig)
	customer.position = feet
	customer.rotation = Vector3(0.0, deg_to_rad(_tv("cust", "yaw", rad_to_deg(CUSTOMER_YAW))), 0.0)
	add_child(customer)
	customer_rig.pose_sit(Sim.t)


# =====================================================================================
# debug: big copies of the model close to the camera
# =====================================================================================

func _make_debug_models() -> void:
	# top row: one walk cycle in profile (8 phases); bottom row: other yaws, idle and sitting
	var d := 9.0
	for i in 12:
		var cfg := {"coat": "#3a4550", "hat": "#5a4030", "skin": "#c09070", "hair": "#302018",
			"trousers": "#304050", "shoes": "#202020", "fog": 0.0, "stride": 0.92, "arm_swing": 14.0, "toe_off": 20.0}
		var r := _new_rig(cfg, 1.0)
		var holder := Node3D.new()
		holder.add_child(r)
		var row: int = 0 if i < 8 else 1
		var col: int = i if i < 8 else i - 8
		var feet: Vector3 = Builder.P(120.0 + 190.0 * col + (95.0 if row == 1 else 0.0), 560.0 + 300.0 * row, d)
		holder.position = feet
		holder.rotation = Vector3(0, PI * 0.5, 0)
		if row == 0:
			r.pose_walk(float(col) / 8.0, 1.0, 1.0)
		elif col == 0:
			holder.rotation = Vector3(0, 0.0, 0)
			r.pose_walk(0.25, 1.0, 1.0)
		elif col == 1:
			holder.rotation = Vector3(0, PI, 0)
			r.pose_walk(0.25, 1.0, 1.0)
		elif col == 2:
			r.pose_walk(0.0, 0.0, 0.0)
		else:
			r.pose_sit(0.0)
		add_child(holder)
