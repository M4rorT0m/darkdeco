extends Node3D
## PLAYERS at the poker table: five seated figures, all the game's own rig
## (scripts/actors/person_rig.gd) at its true scale, in pose_sit on the centerpiece's chairs
## (casino/regions/centerpiece.gd: CHAIRS, chair_xform). The cast is the second concept's
## (casino/reference/concept_table.png), told apart by silhouette and a few flat tones:
##   lady     a woman with dark hair up, an evening dress  near side, left of the detective
##   silver   a white-haired man in a dark suit            far side, left
##   trench   a man in a light trench coat                 far side, the middle
##   specs    a man in a dark blue-slate suit              far side, right
##   dinner   a man in a pale dinner jacket                near side, right (his back to the hall)
## They sit where the centerpiece deals a hand (CP.HANDS); the detective's chair is
## CP.PLAYER_CHAIR (casino/actors/seat.gd). Seen from the hall the order is the concept's.
##
## Nobody wears a hat at the table: the rig's brim is drawn in until it is inside the head, the
## crown takes the hair's color (cfg brim_scale, hat = hair) and is pressed down to a head of
## hair (relight, `hair`; the lady's stays high and sits back: hair worn up).
## Light: no engine lights. Every part has two flat tones (relight): a cool dark one, and a
## warm one on the faces that look at the table's middle and up, where the chandelier hangs.
## Idle (from Sim.t, so a shot at --time T is exact): breathing, a head turn now and then, one
## hand that lifts to the chin, or goes out to the whisky glass at the seat (CP.GLASSES), every
## so often. Forearms rest on the table's padded rail, elbows out.

const Sim = preload("res://scripts/sim.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const K = preload("res://casino/regions/kit.gd")
const CP = preload("res://casino/regions/centerpiece.gd")

# ---- how a figure of the rig sits on a centerpiece chair (meters, chair frame) ----
const SEAT_TOP := 0.48          ## centerpiece.gd SEAT_Y: top of the seat block above the platform
const HIP_UP := 0.09            ## hip joint above the seat (half a thigh and the coat under it)
const HIP_BACK := 0.06          ## hip joint behind the middle of the seat
const RAIL_TOP := CP.FELT_Y + CP.RAIL_H - CP.PLAT   ## crown of the table's padded rail above the platform (0.89)
const HAND_IN := 0.14           ## a resting hand lies this far inside the table's edge: on the rail
const HAND_X := 0.11            ## ... and this far beside the figure's middle
const HAND_UP := 0.055          ## ... its palm's middle this far above the rail's crown
const PALM := 0.05              ## the palm's middle beyond the wrist (the reach target)
const ELBOW_OUT := 65.0         ## deg: a forearm on the rail has its elbow out to the side, not hanging
## pose_sit cfg: thighs a little below level so the feet stand flat, an easy lean to the table
const SIT := {
	"thigh_fwd": 78.0, "knee_flex": 75.0, "lean": 7.0, "head_pitch": 7.0,
	"hem_front": 0.40, "hem_back": 0.17, "hem_side": 0.235,
	"rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0, "fog": 0.0,
	"brim_scale": 0.5,
}
## the direction (joint local: +Z is the figure's front) from which a part counts as lit
const LIT_DIR := Vector3(0.0, 0.5, 0.866)
const LIT_MIN := 0.22
const CROWN_Y := 0.176          ## person_rig.gd: where the hat's crown starts (neck local)

## The cast. chair: index into CP.CHAIRS. cfg: the SHADOW tone of every part; lit: its tone in
## the chandelier's light. idle: gesture (chin: hand h, 0 = right, 1 = left, up at the chin;
## glass: the hand on the glass's side goes out to it; none), every `every` s for `hold` s,
## shifted by `at`; the head turns up to `turn` deg about every `look` s; `yaw` is where it rests.
const CAST := [
	{"name": "Lady", "chair": 3, "scale": 0.95,
		"cfg": {"coat": "#14212a", "hat": "#100d0c", "hair": "#100d0d", "skin": "#3e322e", "hand": "#3e332e",
			"sweater": "#3f322e", "shirt": "#3f332e", "tie": "#3e322f", "trousers": "#2a2220", "shoes": "#0d1216",
			"legs_w": 0.0, "hair_y": 0.04, "torso_w": 0.84, "torso_f": 0.92, "torso_b": 0.9, "brim_scale": 0.56, "lean": 5.0},
		"hair": [0.5, 0.02],
		"lit": {"coat": "#2f4a55", "hat": "#33241c", "hair": "#33241c", "skin": "#c4946a", "hand": "#b98a62",
			"sweater": "#c4946a", "shirt": "#c4946a", "tie": "#c4946a"},
		"idle": {"gesture": "glass", "h": 1, "every": 31.0, "hold": 5.0, "at": 12.0, "look": 9.5, "turn": 24.0, "yaw": 8.0}},
	{"name": "Silver", "chair": 5, "scale": 1.0,
		"cfg": {"coat": "#12181d", "hat": "#6a6966", "hair": "#6a6967", "skin": "#3a2e2a", "hand": "#3a2f2a",
			"sweater": "#151a1f", "shirt": "#6e675f", "tie": "#1a1214", "trousers": "#10161a", "shoes": "#0c1114",
			"lean": 9.0, "head_pitch": 10.0},
		"lit": {"coat": "#2b2624", "hat": "#cbb596", "hair": "#cbb596", "skin": "#b98558", "hand": "#ad7c52",
			"sweater": "#2f2826", "shirt": "#c9b494", "tie": "#3b2420"},
		"idle": {"gesture": "chin", "h": 1, "every": 27.0, "hold": 12.0, "at": 5.0, "look": 11.0, "turn": 16.0, "yaw": 6.0}},
	{"name": "Trench", "chair": 7, "scale": 1.02,
		"cfg": {"coat": "#4a4239", "hat": "#17110e", "hair": "#17110f", "skin": "#3b2f2a", "hand": "#3b302a",
			"sweater": "#1b1d20", "shirt": "#6d675f", "tie": "#141a1f", "trousers": "#2b2723", "shoes": "#0c1114",
			"torso_w": 1.04, "hem_side": 0.25, "lean": 10.0},
		"lit": {"coat": "#a98c66", "hat": "#3d2a1e", "hair": "#3d2a1e", "skin": "#b68257", "hand": "#aa7950",
			"sweater": "#332b28", "shirt": "#c4ae8e", "tie": "#262b30"},
		"idle": {"gesture": "chin", "h": 0, "every": 19.0, "hold": 6.0, "at": 2.5, "look": 8.0, "turn": 22.0, "yaw": -6.0}},
	{"name": "Specs", "chair": 8, "scale": 0.99,
		"cfg": {"coat": "#0f161c", "hat": "#0d1114", "hair": "#0d1115", "skin": "#392e2a", "hand": "#392f2a",
			"sweater": "#10181e", "shirt": "#6c675f", "tie": "#3a2415", "trousers": "#0e1419", "shoes": "#0b1013",
			"torso_w": 1.07, "torso_f": 1.06, "lean": 4.0, "head_pitch": 12.0},
		"lit": {"coat": "#25303a", "hat": "#2a2623", "hair": "#2a2623", "skin": "#b17e55", "hand": "#a6764f",
			"sweater": "#27323b", "shirt": "#c2ad8f", "tie": "#7b4a26"},
		"idle": {"gesture": "glass", "h": 0, "every": 23.0, "hold": 4.0, "at": 16.0, "look": 6.5, "turn": 28.0, "yaw": 10.0}},
	{"name": "Dinner", "chair": 0, "scale": 1.0,
		"cfg": {"coat": "#5a5650", "hat": "#14100d", "hair": "#14100e", "skin": "#3c302b", "hand": "#3c312b",
			"sweater": "#5b5650", "shirt": "#6f675f", "tie": "#0e1216", "trousers": "#11161a", "shoes": "#0c1114",
			"lean": 8.0},
		"lit": {"coat": "#bda482", "hat": "#3a2a20", "hair": "#3a2a20", "skin": "#b48158", "hand": "#a87850",
			"sweater": "#bfa684", "shirt": "#cbb696", "tie": "#1e1c1c"},
		"idle": {"gesture": "none", "h": 0, "every": 40.0, "hold": 0.0, "at": 0.0, "look": 10.0, "turn": 20.0, "yaw": -8.0}},
]

var world
var figures: Array = []         ## [{rig, idle, scale, edge, seed}, ...]


func setup(p_world, _opts: Dictionary) -> void:
	world = p_world
	for i in CAST.size():
		_make(CAST[i], i)
	_pose_all(Sim.t)


func _process(_delta: float) -> void:
	_pose_all(Sim.t)


func _make(who: Dictionary, idx: int) -> void:
	var scl: float = who["scale"]
	var cfg: Dictionary = sit_cfg(who["cfg"], scl)
	var rig: Node3D = PersonRig.new()
	rig.name = "Rig"
	rig.setup(world, cfg)
	rig.scale = Vector3.ONE * scl
	relight(rig, cfg, who["lit"], who.get("hair", [0.45, 0.0]))
	var holder := Node3D.new()
	holder.name = String(who["name"])
	holder.transform = sit_xform(int(who["chair"]))
	holder.add_child(rig)
	add_child(holder)
	var chair: int = who["chair"]
	figures.append({"rig": rig, "idle": who["idle"], "scale": scl, "edge": edge_dist(chair), "seed": idx * 37 + 11,
		"glass": glass_at(chair) if CP.GLASSES.has(chair) else Vector3.INF})


func _pose_all(t: float) -> void:
	for f in figures:
		_pose(f, t)


# =====================================================================================
# shared with casino/actors/seat.gd (the detective sits the same way)
# =====================================================================================

## A rig cfg for sitting on a centerpiece chair: the figure's own colors and build over SIT,
## the seat height fitted to the figure's scale.
static func sit_cfg(own: Dictionary, scl: float = 1.0) -> Dictionary:
	var cfg: Dictionary = SIT.duplicate()
	for k in own:
		cfg[k] = own[k]
	cfg["seat_h"] = (SEAT_TOP + HIP_UP * scl) / scl - 0.07      # pose_sit: pelvis at seat_h + 0.07
	return cfg


## Where a figure on chair i has its rig: the ground point under the hips, on the platform,
## facing the table (the rig looks along its +Z; the chair's -Z looks at the table). slide =
## how far the chair is pulled out from its place (m).
static func sit_xform(i: int, slide: float = 0.0) -> Transform3D:
	return CP.chair_xform(i) * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, HIP_BACK + slide))


## how far in front of chair i's origin the table's edge is (m, along the chair's facing)
static func edge_dist(i: int) -> float:
	var t: Transform3D = CP.chair_xform(i)
	var o := Vector2(t.origin.x - CP.CX, t.origin.z + CP.CD)
	var f := Vector2(-t.basis.z.x, -t.basis.z.z)
	# |(o + f s) / (rx, rz)| = 1, the nearer root
	var a: float = f.x * f.x / (CP.T_RX * CP.T_RX) + f.y * f.y / (CP.T_RZ * CP.T_RZ)
	var b: float = 2.0 * (o.x * f.x / (CP.T_RX * CP.T_RX) + o.y * f.y / (CP.T_RZ * CP.T_RZ))
	var c: float = o.x * o.x / (CP.T_RX * CP.T_RX) + o.y * o.y / (CP.T_RZ * CP.T_RZ) - 1.0
	var disc: float = b * b - 4.0 * a * c
	if disc <= 0.0:
		return CP.CHAIR_OFF
	return (-b - sqrt(disc)) / (2.0 * a)


## The coat's hem of a seated figure (pelvis local, for rig._update_skirt): it lies on the
## seat behind and beside the hips and over the thighs in front. The rig's pose_sit hangs it
## 0.4 m down at the back, which is right on a bar stool but goes through a chair's seat.
static func seat_hem(cfg: Dictionary) -> PackedVector3Array:
	var hem := PackedVector3Array()
	var front: float = float(cfg.get("hem_front", 0.40))
	var back: float = float(cfg.get("hem_back", 0.17))
	var side: float = float(cfg.get("hem_side", 0.235))
	var n: int = PersonRig.SKIRT_N
	for i in n:
		var a: float = TAU * float(i) / float(n)
		var c: float = cos(a)
		hem.append(Vector3(side * sin(a), lerpf(0.008 - HIP_UP, -0.01, smoothstep(0.0, 1.0, c)), (front if c >= 0.0 else back) * c))
	return hem


## Seat a rig: its pose_sit at time t, with the hem laid on the chair.
static func sit(rig: Node3D, t: float) -> void:
	rig.pose_sit(t)
	rig._update_skirt(seat_hem(rig.cfg))


## where hand i (0 = right, 1 = left) rests on the table, in the frame of sit_xform (meters):
## edge = edge_dist of the chair, slide = how far the chair is pulled out
static func hand_rest(i: int, edge: float, slide: float = 0.0) -> Vector3:
	return Vector3(-HAND_X if i == 0 else HAND_X, RAIL_TOP + HAND_UP, HIP_BACK + slide + edge + HAND_IN)


## the whisky glass at chair i (centerpiece.gd _dressing puts it on the side away from the
## detective's place), in the frame of sit_xform: the point a hand holds it at
static func glass_at(i: int) -> Vector3:
	var t: Transform3D = CP.chair_xform(i)
	var away: float = -1.0 if (CP.chair_xform(CP.PLAYER_CHAIR).origin - t.origin).dot(t.basis.x) > 0.0 else 1.0
	# chair frame: the sitter's right is +X, the table is toward -Z; the rig's frame is turned by PI
	return Vector3(-0.34 * away, CP.FELT_Y - CP.PLAT + 0.07, HIP_BACK + CP.CHAIR_OFF + CP.RAIL_W + 0.17)


## Put the palm of arm i (0 = right, 1 = left) on `target` (the rig's own frame, model
## meters). Two-bone IK in the vertical plane through the shoulder and the target, the elbow
## hanging down; elbow_out (deg) then swings the elbow out to the side around the line from
## the shoulder to the target. Call it after the torso is posed. Out of reach = the arm
## stretched toward it.
static func reach(rig: Node3D, i: int, target: Vector3, elbow_out: float = 0.0) -> void:
	var l1: float = PersonRig.UPPER_ARM
	var l2: float = PersonRig.FOREARM + PALM
	var frame: Transform3D = rig.pelvis.transform * rig.torso.transform
	var d: Vector3 = frame.affine_inverse() * target - (rig.shoulders[i] as Node3D).position
	var h: float = Vector2(d.x, d.z).length()
	var dist: float = clampf(d.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.002)
	var alpha: float = atan2(h, -d.y)                 # from hanging straight down
	var beta: float = acos(clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0))
	var flex: float = PI - acos(clampf((l1 * l1 + l2 * l2 - dist * dist) / (2.0 * l1 * l2), -1.0, 1.0))
	var turn: float = atan2(d.x, d.z) if h > 0.01 else 0.0
	var sh: Node3D = rig.shoulders[i]
	sh.rotation = Vector3(-(alpha - beta), turn, 0.0)
	if elbow_out != 0.0 and d.length() > 0.01:
		sh.basis = Basis(d.normalized(), deg_to_rad(elbow_out) * (-1.0 if i == 0 else 1.0)) * sh.basis
	(rig.elbows[i] as Node3D).rotation = Vector3(-flex, 0.0, 0.0)


## Repaint a rig's meshes in two flat tones. cfg holds the shadow tone of every part (the
## colors the rig was built with), lit the tone of the same part in the light. A face is lit
## when it looks to the figure's front and up (LIT_DIR, in its own joint's frame: an arm laid
## on the table has its lit side up). The coat's skirt is re-lofted by the rig at every pose
## and stays in the shadow tone: on a chair it is in the table's shadow.
## hair = [height, back]: the hat's crown (the parts in cfg "hat" color above the brim) is
## scaled to that share of its height and pushed back by up to `back` m at its top.
static func relight(rig: Node3D, cfg: Dictionary, lit: Dictionary, hair: Array = [1.0, 0.0]) -> void:
	var hat: int = Color(String(cfg.get("hat", "#000000"))).to_rgba32() >> 8
	var from: Array = []
	var to: Array = []
	for part in lit:
		if cfg.has(part):
			from.append(Color(String(cfg[part])).to_rgba32() >> 8)
			to.append(Color(String(lit[part])))
	var todo: Array = [rig]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		for c in n.get_children():
			todo.append(c)
		var mi := n as MeshInstance3D
		if mi == null or mi == rig.skirt_mi or mi.mesh == null or mi.mesh.get_surface_count() != 1:
			continue
		var arrays: Array = mi.mesh.surface_get_arrays(0)
		var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var nrm: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var changed := false
		if n == rig.neck and (float(hair[0]) != 1.0 or float(hair[1]) != 0.0):
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for v in verts.size():
				if verts[v].y > CROWN_Y and (cols[v].to_rgba32() >> 8) == hat:
					var up: float = verts[v].y - CROWN_Y
					verts[v] = Vector3(verts[v].x, CROWN_Y + up * float(hair[0]), verts[v].z - float(hair[1]) * up / 0.114)
			arrays[Mesh.ARRAY_VERTEX] = verts
			changed = true
		for v in cols.size():
			if nrm[v].dot(LIT_DIR) < LIT_MIN:
				continue
			var at: int = from.find(cols[v].to_rgba32() >> 8)
			if at >= 0:
				var c2: Color = to[at]
				c2.a = cols[v].a
				cols[v] = c2
				changed = true
		if not changed:
			continue
		arrays[Mesh.ARRAY_COLOR] = cols
		var fmt: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, fmt)
		mi.mesh = m


## a value in 0..1 from an integer (the same every run)
static func hash01(n: int) -> float:
	return fposmod(sin(float(n) * 127.1 + 311.7) * 43758.5453, 1.0)


## A head turn now and then: a new resting angle about every `period` s (often straight
## ahead, sometimes to one side by up to `amp` deg), reached in a second. Degrees.
static func head_turn(t: float, period: float, amp: float, seed: int) -> float:
	var k: int = int(floor(t / period))
	var u: float = t - float(k) * period
	return lerpf(_turn_at(k - 1, amp, seed), _turn_at(k, amp, seed), smoothstep(0.0, 1.1, u))


static func _turn_at(k: int, amp: float, seed: int) -> float:
	var h: float = hash01(k * 13 + seed)
	if h < 0.4:
		return 0.0
	return amp * (0.55 + 0.45 * hash01(k * 29 + seed + 5)) * (1.0 if h < 0.7 else -1.0)


## where the chin is, in the rig's frame (after the torso and the neck are posed)
static func chin(rig: Node3D) -> Vector3:
	return rig.pelvis.transform * (rig.torso.transform * (rig.neck.transform * Vector3(0.0, 0.0, 0.125)))


# =====================================================================================
# the idle
# =====================================================================================

func _pose(f: Dictionary, t: float) -> void:
	var rig: Node3D = f["rig"]
	var idle: Dictionary = f["idle"]
	var scl: float = f["scale"]
	var sd: int = f["seed"]
	var tt: float = t + float(sd) * 0.37            # nobody breathes in step
	sit(rig, tt)
	# the gesture: 0 = both hands on the rail, 1 = the hand is up at the chin / out at the glass
	var g := 0.0
	var kind := String(idle["gesture"])
	var glass: Vector3 = f["glass"]
	if kind == "glass" and not glass.is_finite():
		kind = "none"
	if kind != "none":
		var u: float = fposmod(t + float(idle["at"]), float(idle["every"]))
		var hold: float = idle["hold"]
		g = smoothstep(0.0, 1.3, u) * (1.0 - smoothstep(hold - 1.3, hold, u))
	# leaning on the hand, or out to the glass, brings the body forward; the head stays level
	var lean: float = rig.torso.rotation.x + deg_to_rad(6.0 if kind == "chin" else 13.0) * g
	rig.torso.rotation = Vector3(lean, 0.0, 0.0)
	var yaw: float = float(idle["yaw"]) * (1.0 - 0.7 * g) + head_turn(t, float(idle["look"]), float(idle["turn"]), sd) * (1.0 - 0.8 * g)
	var pitch: float = deg_to_rad(float(rig.cfg.get("head_pitch", 8.0)) + 2.0 * sin(TAU * tt / 7.3) + (6.0 * g if kind == "glass" else 0.0))
	rig.neck.rotation = Vector3(-lean * 0.55 + pitch, deg_to_rad(yaw), 0.0)
	# the hands: on the rail, one of them up at the chin or out at the glass for a while
	var hand: int = idle["h"]
	if kind == "glass":
		hand = 0 if glass.x < 0.0 else 1
	for i in 2:
		var p: Vector3 = hand_rest(i, float(f["edge"])) / scl
		var out: float = ELBOW_OUT
		if i == hand and g > 0.0:
			var side: float = -1.0 if i == 0 else 1.0
			var up: Vector3 = (chin(rig) + Vector3(0.03 * side, -0.065, 0.02)) if kind == "chin" else glass / scl
			# the hand moves in an arc, clear of the rail
			p = p.lerp(up, g) + Vector3(0.0, 0.05, -0.03 if kind == "chin" else 0.0) * sin(PI * g)
			out = lerpf(ELBOW_OUT, 25.0, g)
		reach(rig, i, p, out)
