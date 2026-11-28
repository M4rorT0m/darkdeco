extends Node3D
## A tiny noir pedestrian: long coat, fedora, trousers, shoes, bare hands and face.
##
## LOCAL FRAME: origin on the ground between the feet, +Y up, the figure FACES +Z
## (its right side is -X). Model units are meters for a figure 1.84 m tall to the hat top
## (measured on the concept's walker: 53 px at depth 34.7). Scale the node for other sizes.
##
## Every rigid body part is its own Node3D (hierarchy pelvis -> torso -> neck / shoulders,
## pelvis -> hips -> knees -> ankles) whose mesh is built ONCE with DecoBuilder primitives
## (deco_surface material: flat sRGB color + lamp receptivity in UV2.x). The coat skirt is
## the only deforming part: it is re-lofted every pose update between a fixed waist ring and
## a hem ring that is pushed out by the legs (cheap, ~70 vertices).
##
## Poses:  pose_walk(phase, amount, speed01)   phase 0..1 = one full stride (two steps);
##                                             phase 0 = right leg planted in front.
##         pose_sit(t)                         seated at a counter, tiny idle motion.
##  cfg "mocap": true drives pose_walk from motion capture (scripts/actors/gait_clips.gd: a
##  CMU walk + run cycle, blended by amount 1 -> 1.3) instead of the procedural cycle.

const Builder = preload("res://scripts/builder.gd")
const Gait = preload("res://scripts/actors/gait_clips.gd")

# ---- skeleton (model meters) ---------------------------------------------------------
const THIGH := 0.45
const SHIN := 0.415
const ANKLE_H := 0.065          # ankle joint above the sole
const BALL := 0.13              # ankle -> ball of the foot (toe-off pivot)
const HIP_Y := ANKLE_H + THIGH + SHIN - 0.006   # standing hip height (~0.924)
const HIP_X := 0.085            # half distance between the hip joints
const SHOULDER := Vector3(0.195, 0.50, 0.015)   # pelvis local; the right shoulder has -x
const UPPER_ARM := 0.30
const FOREARM := 0.255
const NECK := Vector3(0.0, 0.625, 0.035)        # pelvis local
const WAIST_Y := 0.07           # torso pivot + skirt top ring (pelvis local)
const HEM_Y := -0.545           # coat hem below the hip joint (concept: hem at ~0.39 m)
const SKIRT_N := 16

## Coat profile (pelvis-local heights). Each ring: [y, cz, rx, z_front, z_back].
## Fitted to the concept walker's side silhouette at its stride pose (feet centre px 1086.5,
## 0.0347 m/px): back edge px 1084.5 / 1082.2 / 1081.3 at rows 546 / 552 / 560, front edge
## px 1090.5 / 1091.5 / 1092 -> z -0.07 / -0.15 / -0.18 and +0.14 / +0.17 / +0.19.
const TORSO_RINGS := [
	[0.035, -0.005, 0.172, 0.165, 0.165],
	[0.150, -0.002, 0.182, 0.170, 0.170],
	[0.290, 0.000, 0.192, 0.160, 0.165],
	[0.420, 0.005, 0.204, 0.145, 0.150],
	# padded coat shoulders: wide enough to cover the sleeve tops (shoulder joint x 0.195),
	# then one smooth slope up to the collar, so the arms hang out from under them
	[0.490, 0.010, 0.240, 0.130, 0.140],
	[0.538, 0.015, 0.236, 0.118, 0.126],
	[0.575, 0.018, 0.198, 0.104, 0.112],
	[0.612, 0.022, 0.138, 0.088, 0.096],
	[0.662, 0.030, 0.080, 0.068, 0.072],
]

var world
var cfg: Dictionary = {}

var pelvis: Node3D
var torso: Node3D
var neck: Node3D
var shoulders: Array = []   # [right, left]
var elbows: Array = []
var hips: Array = []
var knees: Array = []
var ankles: Array = []
var knee_caps: Array = []    # mitre pieces at the knees (turned by half the bend)

var skirt_mi: MeshInstance3D
var skirt_mesh: ArrayMesh
var _skirt_top := PackedVector3Array()
var _coat_col := Color.BLACK
var _coat_rx := 0.1
var _coat_fog := 1.0

# last leg solution (pelvis-local y,z of knee and ankle) for the skirt
var _leg_k: Array = [Vector2.ZERO, Vector2.ZERO]
var _leg_a: Array = [Vector2.ZERO, Vector2.ZERO]
var _hip_z: Array = [0.0, 0.0]


## cfg keys (all optional):
##   coat, hat, skin, hand, hair, trousers, shoes : sRGB colors (before fog; hand = skin)
##   legs_w (1 = wide 1930s trousers, 0 = slim legs), hair_y (hairline, neck local)
##   sweater (+ shirt, tie): sRGB; when set, the coat hangs open at the chest over a V-neck
##   sweater, shirt collar and tie
##   rx_coat, rx_hat, rx_skin, rx_legs      : lamp receptivity per material group
##   fog                                    : fog weight (default 1)
##   stride (1.0 m per cycle), arm_swing (deg), arm_bias (deg), lean (deg),
##   hem_front, hem_back, hem_side (rest hem extents), coat_flare
func setup(p_world, p_cfg: Dictionary) -> void:
	world = p_world
	cfg = p_cfg
	_coat_col = Builder.C(cfg.get("coat", "#16191c"))
	_coat_rx = float(cfg.get("rx_coat", 0.12))
	_coat_fog = float(cfg.get("fog", 1.0))
	_build_skeleton()
	_build_meshes()
	pose_walk(0.0, 0.0, 0.0)


# =====================================================================================
# Skeleton
# =====================================================================================

func _joint(parent: Node3D, nm: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = nm
	n.position = pos
	parent.add_child(n)
	return n


func _build_skeleton() -> void:
	pelvis = _joint(self, "pelvis", Vector3(0, HIP_Y, 0))
	torso = _joint(pelvis, "torso", Vector3(0, WAIST_Y, 0))
	# neck_dy / neck_dz: hunch (head sunk between the shoulders) for a particular figure
	neck = _joint(torso, "neck", NECK - Vector3(0, WAIST_Y, 0) + Vector3(0, float(cfg.get("neck_dy", 0.0)), float(cfg.get("neck_dz", 0.0))))
	for side in [-1.0, 1.0]:   # right (-x) first, then left (+x)
		var sh := _joint(torso, "shoulder", Vector3(SHOULDER.x * side * float(cfg.get("torso_w", 1.0)), SHOULDER.y - WAIST_Y, SHOULDER.z))
		var el := _joint(sh, "elbow", Vector3(0, -UPPER_ARM, 0))
		shoulders.append(sh)
		elbows.append(el)
		var hp := _joint(pelvis, "hip", Vector3(HIP_X * side, 0, 0))
		var kn := _joint(hp, "knee", Vector3(0, -THIGH, 0))
		var an := _joint(kn, "ankle", Vector3(0, -SHIN, 0))
		hips.append(hp)
		knees.append(kn)
		ankles.append(an)


# =====================================================================================
# Meshes (built once, local space of each joint)
# =====================================================================================

func _builder(node: Node3D):
	var b = world.new_builder(node, "person")
	b.view_origin = Vector3(0, 2, 1000)
	b.fog = _coat_fog
	return b


## Elliptic ring at height y: x = rx sin(a), z = cz + (zf | zb) cos(a); a = 0 is the front.
static func ring(y: float, cz: float, rx: float, zf: float, zb: float, n: int = 10, cx: float = 0.0) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in n:
		var a: float = TAU * float(i) / float(n)
		var c: float = cos(a)
		pts.append(Vector3(cx + rx * sin(a), y, cz + (zf if c >= 0.0 else zb) * c))
	return pts


## Loft a stack of rings (bottom to top) into a closed solid.
static func stack(b, rings: Array, shade) -> void:
	for i in range(rings.size() - 1):
		b.loft(rings[i], rings[i + 1], shade, false)
	b.poly(rings[0], shade, Vector3(0, -1, 0))
	b.poly(rings[rings.size() - 1], shade, Vector3(0, 1, 0))


## Front of the torso at pelvis-local height y and x: the coat ring surface (z), for
## laying flat panels onto the chest.
func _chest_z(y: float, x: float, tf: float, tdz: float, tw: float) -> float:
	var r0: Array = TORSO_RINGS[0]
	var r1: Array = TORSO_RINGS[0]
	for k in range(TORSO_RINGS.size() - 1):
		if y >= float(TORSO_RINGS[k][0]) and y <= float(TORSO_RINGS[k + 1][0]):
			r0 = TORSO_RINGS[k]
			r1 = TORSO_RINGS[k + 1]
	var t: float = clampf((y - float(r0[0])) / maxf(float(r1[0]) - float(r0[0]), 1e-4), 0.0, 1.0)
	var cz: float = lerpf(float(r0[1]), float(r1[1]), t) + tdz
	var rx: float = lerpf(float(r0[2]), float(r1[2]), t) * tw
	var zf: float = lerpf(float(r0[3]), float(r1[3]), t) * tf
	return cz + zf * sqrt(maxf(1.0 - (x / rx) * (x / rx), 0.0))


## a V panel on the chest: half width w0 at y0 (top) narrowing to 0 at y1, lifted dz off
## the coat, built as a curved grid so it follows the chest
func _v_panel(b, y0: float, y1: float, w0: float, dz: float, col: Color, tf: float, tdz: float, tw: float) -> void:
	var rows := 6
	var cols := 6
	for r in rows:
		var ya: float = lerpf(y0, y1, float(r) / rows)
		var yb: float = lerpf(y0, y1, float(r + 1) / rows)
		var wa: float = w0 * (1.0 - float(r) / rows)
		var wb: float = w0 * (1.0 - float(r + 1) / rows)
		for c in cols:
			var ua: float = lerpf(-1.0, 1.0, float(c) / cols)
			var ub: float = lerpf(-1.0, 1.0, float(c + 1) / cols)
			var q := PackedVector3Array()
			for pt in [Vector2(ua * wa, ya), Vector2(ub * wa, ya), Vector2(ub * wb, yb), Vector2(ua * wb, yb)]:
				q.append(Vector3(pt.x, pt.y - WAIST_Y, _chest_z(pt.y, pt.x, tf, tdz, tw) + dz))
			b.poly(q, col, Vector3(0, 0, 1))


## open coat front: a dark V-neck sweater, the shirt above it and a tie whose knot shows
## at the collar and which disappears under the sweater
func _build_front(b, tf: float, tdz: float, tw: float) -> void:
	var sweater := _col("sweater", "#2a1f22")
	var shirt := _col("shirt", "#7d7a74")
	var tie := _col("tie", "#4d1b1d")
	var top := 0.655
	_v_panel(b, top, 0.36, 0.085, 0.004, sweater, tf, tdz, tw)      # coat opening -> sweater
	_v_panel(b, top, 0.50, 0.05, 0.007, shirt, tf, tdz, tw)         # sweater V-neck -> shirt
	_v_panel(b, top, 0.505, 0.012, 0.010, tie, tf, tdz, tw)         # tie, into the sweater
	_v_panel(b, top, 0.625, 0.018, 0.011, tie, tf, tdz, tw)         # knot
	# shirt collar standing up around the front of the neck (reads in profile too)
	var cy0: float = top - WAIST_Y - 0.01
	var cy1: float = top - WAIST_Y + 0.035
	var n := 9
	for k in n:
		var a0: float = lerpf(-1.7, 1.7, float(k) / n)
		var a1: float = lerpf(-1.7, 1.7, float(k + 1) / n)
		var p0 := Vector3(0.062 * sin(a0), cy0, 0.035 + 0.066 * cos(a0))
		var p1 := Vector3(0.062 * sin(a1), cy0, 0.035 + 0.066 * cos(a1))
		var p2 := Vector3(0.056 * sin(a1), cy1, 0.035 + 0.060 * cos(a1))
		var p3 := Vector3(0.056 * sin(a0), cy1, 0.035 + 0.060 * cos(a0))
		b.poly(PackedVector3Array([p0, p1, p2, p3]), shirt)


## Trouser cross-section at height y: 6 flat facets, a sharp crease at the front and a
## flatter back (pressed wool, not a tube). k = 0 gives a softer 8-sided slim leg.
## brk > 0 drops the back of the ring (the hem breaks over the shoe at the front).
static func trouser_ring(y: float, rx: float, zf: float, zb: float, k: float = 1.0, brk: float = 0.0) -> PackedVector3Array:
	if k <= 0.01:
		return ring(y, 0.0, rx, zf, zb, 8)
	var pts := PackedVector3Array()
	pts.append(Vector3(0.0, y + brk, zf))                 # front crease
	pts.append(Vector3(rx, y + brk * 0.5, zf * 0.35))
	pts.append(Vector3(rx, y - brk * 0.5, -zb * 0.55))
	pts.append(Vector3(rx * 0.45, y - brk, -zb))
	pts.append(Vector3(-rx * 0.45, y - brk, -zb))
	pts.append(Vector3(-rx, y - brk * 0.5, -zb * 0.55))
	pts.append(Vector3(-rx, y + brk * 0.5, zf * 0.35))
	return pts


## Polished oxford: a full rounded upper (not flat), a rounded toe, a separate heel block and a
## raised arch; the toe cap catches a little light. Ankle-local, toes toward +z.
func _dress_shoe(b, col: Color) -> void:
	var hi := col.lerp(Color("#3a3f44"), 0.35)
	var shade := func(p: Vector3, n: Vector3) -> Color:
		return hi if (n.y > 0.4 and p.z > 0.1) else col
	var sole: float = -ANKLE_H
	# [z, half width, top y, bottom y]
	var secs := [
		[-0.055, 0.036, 0.012, sole],
		[-0.025, 0.042, 0.022, sole],
		[0.015, 0.045, 0.012, sole + 0.006],
		[0.055, 0.047, 0.006, sole + 0.012],
		[0.100, 0.047, -0.004, sole + 0.002],
		[0.145, 0.043, -0.012, sole],
		[0.178, 0.034, -0.020, sole],
		[0.200, 0.020, -0.030, sole + 0.004],
	]
	var rings: Array = []
	for q in secs:
		var z: float = q[0]
		var w: float = q[1]
		var t: float = q[2]
		var bo: float = q[3]
		rings.append(PackedVector3Array([Vector3(-w, bo, z), Vector3(w, bo, z), Vector3(w, t - 0.012, z),
			Vector3(w * 0.55, t, z), Vector3(-w * 0.55, t, z), Vector3(-w, t - 0.012, z)]))
	for i in range(rings.size() - 1):
		b.loft(rings[i], rings[i + 1], shade, false)
	b.poly(rings[0], col, Vector3(0, 0, -1))
	b.poly(rings[rings.size() - 1], col, Vector3(0, 0, 1))
	b.poly(PackedVector3Array([rings[0][0], rings[0][1], rings[rings.size() - 1][1], rings[rings.size() - 1][0]]), col, Vector3(0, -1, 0))


func _col(key: String, dflt: String) -> Color:
	return Builder.C(cfg.get(key, dflt))


func _build_meshes() -> void:
	var coat := _col("coat", "#16191c")
	var hat := _col("hat", "#1b1610")
	var skin := _col("skin", "#4a4038")
	var hand := Builder.C(cfg.get("hand", cfg.get("skin", "#4a4038")))
	var hair := _col("hair", "#141210")
	var trousers := _col("trousers", "#15171a")
	var shoes := _col("shoes", "#0f0f10")
	var rx_coat: float = _coat_rx
	var rx_hat: float = float(cfg.get("rx_hat", 0.12))
	var rx_skin: float = float(cfg.get("rx_skin", 0.7))
	var rx_legs: float = float(cfg.get("rx_legs", 0.25))

	# --- torso (coat upper body, collar) --------------------------------------------
	var b = _builder(torso)
	b.light = rx_coat
	# per-figure build: torso_f / torso_b scale the chest / back depth, torso_dz shifts it
	var tf: float = float(cfg.get("torso_f", 1.0))
	var tb: float = float(cfg.get("torso_b", 1.0))
	var tdz: float = float(cfg.get("torso_dz", 0.0))
	var tw: float = float(cfg.get("torso_w", 1.0))
	var rings: Array = []
	for r in TORSO_RINGS:
		rings.append(ring(float(r[0]) - WAIST_Y, float(r[1]) + tdz, float(r[2]) * tw, float(r[3]) * tf, float(r[4]) * tb, 12))
	stack(b, rings, coat)
	if cfg.has("sweater"):
		_build_front(b, tf, tdz, tw)
	b.commit()

	# --- head + fedora ---------------------------------------------------------------
	b = _builder(neck)
	b.light = rx_skin
	# short 1930s cut: hair only above ear level on the sides and back (tapered nape), the
	# face, ears and neck below it are skin. hair_y (cfg) moves the hairline (neck local).
	var hair_y: float = float(cfg.get("hair_y", 0.118))
	var face_shade := func(p: Vector3, n: Vector3) -> Color:
		if n.z > 0.25 and p.y < 0.165:
			return skin
		# one hairline all round, just above the ear (no hair down the back of the neck)
		return hair if p.y >= hair_y else skin
	stack(b, [
		ring(-0.02, 0.030, 0.048, 0.050, 0.045, 10),
		ring(0.035, 0.055, 0.066, 0.070, 0.066, 10),
		ring(0.068, 0.057, 0.072, 0.074, 0.075, 10),
		ring(0.11, 0.058, 0.078, 0.078, 0.084, 10),
		ring(0.12, 0.058, 0.078, 0.078, 0.085, 10),
		ring(0.185, 0.056, 0.076, 0.076, 0.086, 10),
		ring(0.225, 0.056, 0.055, 0.060, 0.065, 10),
	], face_shade)
	b.light = rx_hat
	# brim (world y ~1.735): an ellipse 0.28 x 0.30 m, slightly turned down at the front
	var hs: float = float(cfg.get("brim_scale", 1.0))
	var brim_lo := ring(0.168, 0.055, 0.135 * hs, 0.140 * hs, 0.145 * hs, 16)
	var brim_hi := ring(0.184, 0.055, 0.135 * hs, 0.140 * hs, 0.145 * hs, 16)
	for i in brim_lo.size():
		var dz: float = brim_lo[i].z - 0.06
		var droop: float = 0.018 * clampf(dz / 0.158, 0.0, 1.0)
		var lo: Vector3 = brim_lo[i]
		var hi: Vector3 = brim_hi[i]
		lo.y -= droop
		hi.y -= droop
		brim_lo[i] = lo
		brim_hi[i] = hi
	b.loft(brim_lo, brim_hi, hat, true)
	# crown up to world 1.845 with the fedora pinch on top
	stack(b, [
		ring(0.176, 0.062, 0.084, 0.096, 0.092, 12),
		ring(0.255, 0.062, 0.078, 0.088, 0.086, 12),
		ring(0.282, 0.062, 0.066, 0.072, 0.070, 12),
		ring(0.290, 0.065, 0.040, 0.050, 0.048, 12),
	], hat)
	b.commit()

	# --- arms ------------------------------------------------------------------------
	for i in 2:
		b = _builder(shoulders[i])
		b.light = rx_coat
		# the sleeve top stays inside the padded shoulder (no knob on top of it)
		stack(b, [
			ring(-UPPER_ARM - 0.02, 0.0, 0.054, 0.056, 0.056, 8),
			ring(-0.10, 0.0, 0.058, 0.062, 0.060, 8),
			ring(-0.005, 0.0, 0.058, 0.064, 0.062, 8),
			ring(0.025, 0.0, 0.040, 0.046, 0.046, 8),
		], coat)
		b.commit()
		b = _builder(elbows[i])
		b.light = rx_coat
		stack(b, [
			ring(-FOREARM, 0.0, 0.050, 0.052, 0.050, 8),
			ring(0.02, 0.0, 0.054, 0.056, 0.055, 8),
		], coat)
		b.light = rx_skin
		stack(b, [
			ring(-FOREARM - 0.095, 0.012, 0.026, 0.040, 0.030, 8),
			ring(-FOREARM - 0.03, 0.005, 0.032, 0.046, 0.040, 8),
			ring(-FOREARM + 0.005, 0.0, 0.030, 0.040, 0.036, 8),
		], hand)
		b.commit()

	# --- legs ------------------------------------------------------------------------
	# 1930s wide-leg trousers: flat-sided (6 facets, a front crease), straight and wide
	# below the coat, a slight break over the shoe at the front. legs_w (cfg): 1 = wide
	# trousers (default), 0 = the old slim legs (stockings etc.)
	var lw: float = float(cfg.get("legs_w", 1.0))
	for i in 2:
		b = _builder(hips[i])
		b.light = rx_legs
		# thighs stay inside the coat: kept slim so a trailing leg never pokes through it
		stack(b, [
			trouser_ring(-THIGH, lerpf(0.06, 0.072, lw), lerpf(0.064, 0.076, lw), lerpf(0.062, 0.072, lw), lw),
			trouser_ring(0.04, lerpf(0.062, 0.068, lw), lerpf(0.064, 0.07, lw), lerpf(0.060, 0.066, lw), lw),
		], trousers)
		b.commit()
		b = _builder(knees[i])
		b.light = rx_legs
		# knee: the thigh ends and the shin starts exactly at the joint with the same
		# section; a short mitre piece turned by half the bend (_set_leg) fills the
		# wedge in front, so a bent knee is one clean angled fold
		var kn_rx: float = lerpf(0.06, 0.072, lw)
		var kn_zf: float = lerpf(0.064, 0.076, lw)
		var kn_zb: float = lerpf(0.062, 0.072, lw)
		var cap := Node3D.new()
		cap.name = "kneecap"
		knees[i].add_child(cap)
		knee_caps.append(cap)
		var bc = _builder(cap)
		bc.light = rx_legs
		stack(bc, [trouser_ring(-1.0, kn_rx, kn_zf, kn_zb, lw), trouser_ring(1.0, kn_rx, kn_zf, kn_zb, lw)], trousers)
		bc.commit()
		var hem_lo: float = lerpf(-SHIN + 0.02, -SHIN + 0.005, lw)
		stack(b, [
			trouser_ring(hem_lo, lerpf(0.052, 0.080, lw), lerpf(0.056, 0.084, lw), lerpf(0.054, 0.080, lw), lw, lerpf(0.0, 0.012, lw)),
			trouser_ring(0.0, lerpf(0.06, 0.072, lw), lerpf(0.064, 0.076, lw), lerpf(0.062, 0.072, lw), lw),
		], trousers)
		b.commit()
		b = _builder(ankles[i])
		b.light = rx_legs
		_dress_shoe(b, shoes)
		b.commit()

	# --- coat skirt (dynamic) ----------------------------------------------------------
	_skirt_top = ring(WAIST_Y + 0.02, -0.005, 0.168, 0.156, 0.166, SKIRT_N)
	skirt_mesh = ArrayMesh.new()
	skirt_mi = MeshInstance3D.new()
	skirt_mi.name = "skirt"
	skirt_mi.mesh = skirt_mesh
	skirt_mi.material_override = world.mats.get("surface")
	skirt_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pelvis.add_child(skirt_mi)


# =====================================================================================
# Coat skirt (re-lofted per pose)
# =====================================================================================

## hem: Array of SKIRT_N Vector3 (pelvis local), same angular order as _skirt_top.
func _update_skirt(hem: PackedVector3Array) -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uv2 := PackedVector2Array()
	var col := _coat_col
	col.a = _coat_fog
	var lw := Vector2(_coat_rx, 0.0)
	var n: int = SKIRT_N
	var center := Vector3.ZERO
	for p in hem:
		center += p
	center /= float(n)
	for i in n:
		var j: int = (i + 1) % n
		var a: Vector3 = _skirt_top[i]
		var b: Vector3 = _skirt_top[j]
		var c: Vector3 = hem[j]
		var d: Vector3 = hem[i]
		var nrm: Vector3 = (b - a).cross(d - a)
		if nrm.length_squared() < 1e-12:
			nrm = (c - d).cross(a - d)
		nrm = nrm.normalized()
		var mid: Vector3 = (a + b + c + d) * 0.25
		if nrm.dot(mid - Vector3(0, mid.y, center.z)) < 0.0:
			nrm = -nrm
		_tri(verts, norms, cols, uv2, a, b, c, nrm, col, lw)
		_tri(verts, norms, cols, uv2, a, c, d, nrm, col, lw)
	# bottom cap (fan), faces down
	for i in n:
		var j: int = (i + 1) % n
		_tri(verts, norms, cols, uv2, center, hem[i], hem[j], Vector3(0, -1, 0), col, lw)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	skirt_mesh.clear_surfaces()
	skirt_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


## Godot front faces are clockwise seen from the normal side (same rule as DecoBuilder).
static func _tri(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, uv2: PackedVector2Array,
		a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, lw: Vector2) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t: Vector3 = b
		b = c
		c = t
	for p in [a, b, c]:
		verts.append(p)
		norms.append(n)
		cols.append(col)
		uv2.append(lw)


# =====================================================================================
# Poses
# =====================================================================================

## 2-bone leg IK in the sagittal plane. Target = ankle relative to the hip joint as
## (y, z) with y < 0. Returns [thigh_fwd_angle, knee_flex] (radians).
static func leg_ik(ty: float, tz: float) -> Vector2:
	var dist: float = clampf(sqrt(ty * ty + tz * tz), absf(THIGH - SHIN) + 0.01, THIGH + SHIN - 0.0005)
	var alpha: float = atan2(tz, -ty)      # direction to the ankle, from straight down, + = forward
	var cos_b: float = clampf((THIGH * THIGH + dist * dist - SHIN * SHIN) / (2.0 * THIGH * dist), -1.0, 1.0)
	var beta: float = acos(cos_b)
	var cos_k: float = clampf((THIGH * THIGH + SHIN * SHIN - dist * dist) / (2.0 * THIGH * SHIN), -1.0, 1.0)
	var knee: float = PI - acos(cos_k)
	return Vector2(alpha + beta, knee)


func _set_leg(i: int, thigh_fwd: float, knee_flex: float, foot_pitch: float) -> void:
	# positive rotation.x swings a hanging limb BACKWARD, so forward = negative
	hips[i].rotation = Vector3(-thigh_fwd, 0, 0)
	knees[i].rotation = Vector3(knee_flex, 0, 0)
	if i < knee_caps.size():
		# half way back toward the thigh; its length covers the open wedge in front
		knee_caps[i].rotation = Vector3(-knee_flex * 0.5, 0, 0)
		knee_caps[i].scale = Vector3(1.0, 0.076 * tan(clampf(absf(knee_flex), 0.0, 2.6) * 0.5) + 0.001, 1.0)
	ankles[i].rotation = Vector3(thigh_fwd - knee_flex + foot_pitch, 0, 0)
	var k := Vector2(-THIGH * cos(thigh_fwd), THIGH * sin(thigh_fwd))
	var sa: float = thigh_fwd - knee_flex
	_leg_k[i] = k
	_leg_a[i] = k + Vector2(-SHIN * cos(sa), SHIN * sin(sa))


func _set_arm(i: int, swing_fwd: float, elbow_fwd: float, abduct: float = 0.0) -> void:
	var side: float = -1.0 if i == 0 else 1.0
	shoulders[i].rotation = Vector3(-swing_fwd, 0, abduct * side)
	elbows[i].rotation = Vector3(-elbow_fwd, 0, 0)


## Pelvis-local z of leg i where it crosses height y (on the shin or thigh).
func _leg_z_at(i: int, y: float) -> float:
	return float(_hip_z[i]) + _leg_z_rel(i, y)


func _leg_z_rel(i: int, y: float) -> float:
	var hip := Vector2(0, 0)
	var k: Vector2 = _leg_k[i]
	var a: Vector2 = _leg_a[i]
	if y >= k.x:
		var t: float = clampf((y - hip.x) / minf(k.x - hip.x, -1e-4), 0.0, 1.0)
		return lerpf(hip.y, k.y, t)
	var t2: float = clampf((y - k.x) / minf(a.x - k.x, -1e-4), 0.0, 1.0)
	return lerpf(k.y, a.y, t2)


## Walk cycle. phase: 0..1 per stride (right leg planted in front at 0), amount: 0 = stand
## still .. 1 = full stride, speed01: 0..1 drives extra coat flare.
## extra (optional, the player's physics): lean (deg, + = forward, into acceleration),
## bank (deg, + = toward the figure's left, into a turn), breath (-1..1, idle breathing),
## hem (Vector2 m: coat hem offset x = left, y = forward; secondary motion), arms (deg,
## + = swung forward; arm inertia)
func pose_walk(phase: float, amount: float, speed01: float = 1.0, extra: Dictionary = {}) -> void:
	if bool(cfg.get("mocap", false)):
		_pose_mocap(phase, amount, speed01, extra)
		return
	var stride: float = float(cfg.get("stride", 1.0)) * amount
	var lift: float = 0.075 * amount
	var reach: float = (THIGH + SHIN) * 0.992
	var zf := [0.0, 0.0]
	var yl := [0.0, 0.0]
	var pitch := [0.0, 0.0]
	var h: float = HIP_Y
	# hip spread (see below): fraction of the foot offset taken by the hip joint, front / back
	var spread_f: float = float(cfg.get("hip_spread_f", 0.15))
	var spread_b: float = float(cfg.get("hip_spread_b", 0.40))
	for i in 2:
		var ps: float = fposmod(phase + (0.0 if i == 0 else 0.5), 1.0)
		if ps < 0.5:
			# stance: the foot is planted, the hip passes over it
			zf[i] = stride * (0.25 - ps)
			var zr: float = float(zf[i]) * (1.0 - (spread_f if float(zf[i]) > 0.0 else spread_b))
			var hh: float = ANKLE_H + sqrt(maxf(reach * reach - zr * zr, 0.01))
			h = minf(h, hh)
			# heel rises at the end of stance
			pitch[i] = deg_to_rad(float(cfg.get("toe_off", 35.0))) * amount * smoothstep(0.3, 0.5, ps)
		else:
			# swing: ground speed eases 0 -> peak -> 0 while the body moves on
			var u: float = (ps - 0.5) / 0.5
			var e: float = u * u * (3.0 - 2.0 * u)
			zf[i] = -0.25 * stride + stride * e - 0.5 * stride * u
			yl[i] = lift * sin(PI * pow(u, 0.8))
			pitch[i] = deg_to_rad(float(cfg.get("toe_off", 35.0))) * amount * (1.0 - smoothstep(0.0, 0.3, u)) - deg_to_rad(10.0) * amount * smoothstep(0.55, 0.9, u) * (1.0 - smoothstep(0.9, 1.0, u))
	var sway: float = 0.012 * amount * cos(TAU * phase)
	pelvis.position = Vector3(sway, h, 0.0)
	var bank: float = deg_to_rad(float(extra.get("bank", 0.0)))
	var breath: float = float(extra.get("breath", 0.0))
	pelvis.position.y += 0.004 * breath
	pelvis.rotation = Vector3(0.0, deg_to_rad(4.0) * amount * cos(TAU * phase), deg_to_rad(1.5) * amount * sin(TAU * phase) - bank)
	for i in 2:
		# heel off: the foot pivots on the ball of the foot, lifting the ankle up and back
		var pt: float = maxf(float(pitch[i]), 0.0)
		var ay: float = ANKLE_H + float(yl[i]) + BALL * sin(pt)
		var az: float = float(zf[i]) - BALL * (1.0 - cos(pt))
		# stylised like the painting: the hip joint slides with its leg (hidden in the coat),
		# so the visible shins stay nearly parallel instead of meeting under the pelvis
		var hz: float = (spread_f if float(zf[i]) > 0.0 else spread_b) * float(zf[i])
		hips[i].position.z = hz
		_hip_z[i] = hz
		var ik := leg_ik(-(h - ay), az - hz)
		_set_leg(i, ik.x, ik.y, pitch[i])
	# torso: slight forward lean, counter twist
	var lean: float = deg_to_rad(float(cfg.get("lean", 1.0)) + 1.0 * amount + float(extra.get("lean", 0.0)) + 0.6 * breath)
	torso.rotation = Vector3(lean, -deg_to_rad(5.0) * amount * cos(TAU * phase), 0.0)
	neck.rotation = Vector3(-lean * 0.6 + deg_to_rad(float(cfg.get("head_pitch", 0.0))), deg_to_rad(3.0) * amount * cos(TAU * phase), 0.0)
	# arms swing opposite to the same-side leg
	var amp: float = deg_to_rad(float(cfg.get("arm_swing", 20.0))) * amount
	var bias: float = deg_to_rad(float(cfg.get("arm_bias", 0.0)))
	for i in 2:
		var s: float = -cos(TAU * phase) if i == 0 else cos(TAU * phase)
		var sw: float = amp * s + bias * amount + deg_to_rad(float(extra.get("arms", 0.0)))
		# the shoulder hangs off the leaning torso: add the lean back so the arm hangs free
		_set_arm(i, sw + lean, deg_to_rad(float(cfg.get("elbow", 8.0))) + maxf(sw, 0.0) * 0.6, deg_to_rad(4.0))
	_skirt_walk(amount, speed01, extra.get("hem", Vector2.ZERO))


# =====================================================================================
# Motion-capture gait
# =====================================================================================

const LEG := THIGH + SHIN
const C_RZ := 0
const C_HIP := 10

## world meters per gait cycle at gait amount (walk 1 .. run 1.3)
func stride_m(amount: float) -> float:
	var b: float = clampf((amount - 1.0) / 0.3, 0.0, 1.0)
	return lerpf(Gait.WALK_STRIDE, Gait.RUN_STRIDE, b) * LEG * float(cfg.get("mocap_stride", 1.0))


static func _sample(tab: Array, phase: float) -> PackedFloat32Array:
	var f: float = fposmod(phase, 1.0) * Gait.N
	var i0: int = int(floor(f)) % Gait.N
	var i1: int = (i0 + 1) % Gait.N
	var t: float = f - floor(f)
	var a: Array = tab[i0]
	var c: Array = tab[i1]
	var out := PackedFloat32Array()
	out.resize(a.size())
	for k in a.size():
		out[k] = lerpf(float(a[k]), float(c[k]), t)
	return out


static var _means := {}

static func _mean(tab: Array, col: int) -> float:
	var key := "%d_%d" % [tab.size() * 1000 + int(float(tab[0][col]) * 100.0), col]
	if _means.has(key):
		return _means[key]
	var m := 0.0
	for r in tab:
		m += float(r[col])
	m /= float(tab.size())
	_means[key] = m
	return m


## the clips blended: walk (amount <= 1) .. run (amount 1.3); returns the sample with the
## angle columns made relative to each clip's mean (except arms: absolute) and the foot
## pitch relative to the flat foot at mid stance
func _gait_row(phase: float, amount: float) -> PackedFloat32Array:
	var b: float = clampf((amount - 1.0) / 0.3, 0.0, 1.0)
	var w := _clip_row(Gait.WALK, phase)
	if b <= 0.0:
		return w
	var r := _clip_row(Gait.RUN, phase)
	for k in w.size():
		w[k] = lerpf(w[k], r[k], b)
	return w


func _clip_row(tab: Array, phase: float) -> PackedFloat32Array:
	var v := _sample(tab, phase)
	# flat foot = each foot's pitch at its mid stance (right 0.25, left 0.75)
	v[2] -= float(_sample(tab, 0.25)[2])
	v[5] -= float(_sample(tab, 0.75)[5])
	for col in [11, 12, 13, 14, 15]:
		v[col] -= _mean(tab, col)
	return v


func _pose_mocap(phase: float, amount: float, speed01: float, extra: Dictionary) -> void:
	var g: float = clampf(amount, 0.0, 1.0)
	var row := _gait_row(phase, maxf(amount, 1.0))
	var k_stride: float = float(cfg.get("mocap_stride", 1.0))
	# pelvis height: the clip's bob around the standing height (scaled in with amount)
	var h: float = lerpf(HIP_Y, ANKLE_H + row[10] * LEG, g)
	var breath: float = float(extra.get("breath", 0.0))
	var bank: float = deg_to_rad(float(extra.get("bank", 0.0)))
	var sway: float = 0.008 * g * cos(TAU * phase)
	pelvis.position = Vector3(sway, h + 0.004 * breath, 0.0)
	# hips drop and turn a little each step; the spine cancels it above the waist (below)
	var p_yaw: float = deg_to_rad(row[11]) * g * 0.6
	var p_roll: float = deg_to_rad(row[12]) * g * 0.35
	pelvis.rotation = Vector3(0.0, p_yaw, p_roll - bank)
	var spread_f: float = float(cfg.get("hip_spread_f", 0.15))
	var spread_b: float = float(cfg.get("hip_spread_b", 0.40))
	for i in 2:
		var o: int = 0 if i == 0 else 3
		# ankle relative to the hip joint; at amount 0 both feet stand under the hips
		var az: float = row[o] * LEG * k_stride * g
		var stand_y: float = -(HIP_Y - ANKLE_H)
		var ay: float = lerpf(stand_y, row[o + 1] * LEG, g)
		# keep the planted foot on the ground: the ankle never sinks below ANKLE_H
		ay = maxf(ay, ANKLE_H - h)
		# a trailing foot stays below the coat hem (the run's heel kick would pierce it)
		if az < 0.0:
			ay = minf(ay, -0.80 * LEG)
		var pitch: float = deg_to_rad(minf(row[o + 2], 70.0)) * g
		# the painting's hip slide, capped: on a long running stride it would push the top
		# of the trailing thigh out through the back of the coat
		var hz: float = clampf((spread_f if az > 0.0 else spread_b) * az, -0.06, 0.05)
		hips[i].position.z = hz
		_hip_z[i] = hz
		var ik := leg_ik(ay, az - hz)
		_set_leg(i, ik.x, ik.y, pitch)
	# trunk: the clip's pitch and counter-twist on top of the figure's own lean
	var lean: float = deg_to_rad(float(cfg.get("lean", 1.0)) + float(extra.get("lean", 0.0)) + 0.6 * breath + row[13] * g)
	# chest stays upright (counter-roll) with a gentle shoulder counter-twist; the head
	# looks straight ahead (cancels every turn below it), so nothing rocks left/right
	var t_yaw: float = deg_to_rad(row[14]) * g * 0.45 - p_yaw
	torso.rotation = Vector3(lean, t_yaw, -p_roll)
	neck.rotation = Vector3(-lean * 0.6 + deg_to_rad(float(cfg.get("head_pitch", 0.0))), -(p_yaw + t_yaw), 0.0)
	# arms: the clip's swing and elbow bend, blended from hanging at rest
	var arms_k: float = float(cfg.get("mocap_arms", 0.85))
	var lag: float = deg_to_rad(float(extra.get("arms", 0.0)))
	for i in 2:
		var o2: int = 6 if i == 0 else 8
		# running: the bent elbow swinging far back pokes out behind the coat; keep it close
		var sw_deg: float = row[o2]
		if sw_deg < 0.0:
			sw_deg *= lerpf(1.0, 0.45, clampf((amount - 1.0) / 0.3, 0.0, 1.0))
		var sw: float = deg_to_rad(sw_deg) * arms_k * g + lag
		var el: float = lerpf(deg_to_rad(float(cfg.get("elbow", 8.0))), deg_to_rad(maxf(row[o2 + 1], 0.0)), g)
		_set_arm(i, sw + lean, el, deg_to_rad(4.0 + 4.0 * clampf(amount - 1.0, 0.0, 0.3) / 0.3))
	_skirt_walk(amount, speed01, extra.get("hem", Vector2.ZERO))


func _skirt_walk(amount: float, speed01: float, swing: Vector2 = Vector2.ZERO) -> void:
	var y_hem: float = HEM_Y
	var zl: float = _leg_z_at(0, y_hem)
	var zr: float = _leg_z_at(1, y_hem)
	# concept walker: hem front +0.27 / back -0.30 with the legs at +0.20 / -0.20 there
	var f_rest: float = float(cfg.get("hem_front", 0.19))
	var b_rest: float = float(cfg.get("hem_back", 0.22))
	var side: float = float(cfg.get("hem_side", 0.245))
	var flare: float = float(cfg.get("coat_flare", 0.04)) * clampf(speed01, 0.0, 1.0) * amount
	var front: float = maxf(f_rest, maxf(zl, zr) + float(cfg.get("hem_margin_f", 0.07)))
	var back: float = maxf(b_rest, -minf(zl, zr) + float(cfg.get("hem_margin_b", 0.07))) + flare
	var hem := PackedVector3Array()
	for i in SKIRT_N:
		var a: float = TAU * float(i) / float(SKIRT_N)
		var c: float = cos(a)
		var s: float = sin(a)
		var z: float = (front if c >= 0.0 else back) * c - 0.01 + float(cfg.get("hem_dz", 0.0)) + swing.y
		# the front edge never swings back into the legs
		if c > 0.3:
			z = maxf(z, (maxf(zl, zr) + 0.03) * c)
		# the trailing back flap lifts slightly
		var y: float = y_hem + (0.03 * flare / maxf(float(cfg.get("coat_flare", 0.05)), 0.001) * maxf(-c, 0.0) if flare > 0.0 else 0.0)
		# swinging out lifts the hem a little (a pendulum)
		y += 0.25 * swing.length()
		hem.append(Vector3(side * s + swing.x, y, z))
	_update_skirt(hem)


## Seated at a counter (the shop customer). t drives a tiny idle motion (breathing,
## a slow head nod, the near hand lifting a cup now and then).
func pose_sit(t: float) -> void:
	var seat_h: float = float(cfg.get("seat_h", 0.62))
	var breath: float = sin(TAU * t / 4.2)
	pelvis.position = Vector3(0.0, seat_h + 0.07, 0.0)
	pelvis.rotation = Vector3.ZERO
	var lean: float = deg_to_rad(float(cfg.get("lean", 24.0)) + 0.8 * breath)
	torso.rotation = Vector3(lean, 0.0, 0.0)
	var nod: float = deg_to_rad(float(cfg.get("head_pitch", 8.0)) + 2.0 * sin(TAU * t / 7.3))
	var look: float = deg_to_rad(float(cfg.get("head_yaw", 0.0)) + 4.0 * sin(TAU * t / 11.0))
	neck.rotation = Vector3(-lean * 0.55 + nod, look, 0.0)
	# thighs forward over the seat, shins down to the foot rest
	var knee_up: float = deg_to_rad(float(cfg.get("thigh_fwd", 80.0)))
	for i in 2:
		hips[i].position.z = 0.0
		_hip_z[i] = 0.0
		_set_leg(i, knee_up, deg_to_rad(float(cfg.get("knee_flex", 95.0))), 0.0)
	# arms forward onto the counter; the near (right) hand lifts a cup every ~9 s
	var sip: float = smoothstep(0.0, 0.25, fposmod(t, 9.0) / 9.0) * (1.0 - smoothstep(0.35, 0.6, fposmod(t, 9.0) / 9.0))
	var arm_fwd: float = deg_to_rad(float(cfg.get("arm_fwd", 55.0)))
	var el: float = deg_to_rad(float(cfg.get("elbow", 35.0)))
	_set_arm(0, arm_fwd + lean + 0.35 * sip, el + 0.9 * sip, deg_to_rad(6.0))
	_set_arm(1, arm_fwd + lean + deg_to_rad(5.0), el, deg_to_rad(6.0))
	# coat drapes over the seat: long at the back, over the thighs at the front
	var hem := PackedVector3Array()
	var front: float = float(cfg.get("hem_front", 0.42))
	var back: float = float(cfg.get("hem_back", 0.22))
	var side: float = float(cfg.get("hem_side", 0.26))
	for i in SKIRT_N:
		var a: float = TAU * float(i) / float(SKIRT_N)
		var c: float = cos(a)
		var s: float = sin(a)
		var z: float = (front if c >= 0.0 else back) * c
		var y: float = lerpf(-0.42, -0.10, clampf(c, 0.0, 1.0))
		hem.append(Vector3(side * s, y, z))
	_update_skirt(hem)
