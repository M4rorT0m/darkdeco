extends Node3D
## scripts/actors/train.gd — the art-deco streamliner on the viaduct (owner: "train").
##
## A rigid 3D train (bullet-nosed locomotive + 4 coaches) built once in its own local frame and
## moved along the viaduct's track. The pose is a pure function of Sim.t; t = 0 is the
## concept pose (nose at u ≈ 415, headlight at (427, 282), coach windows u 532-600).
##
## Local frame of the "Body" node: +X = forward (direction of travel, toward −s of the
## viaduct = screen-left), +Y = up (y = 0 on the rail top), +Z = across the viaduct away from
## the camera (so the visible side of the train is −Z). The nose tip is at x = 0, the train
## extends to negative x.
##
## Loop: enters from behind the right building mass (u > 630), runs left at SPEED, disappears
## behind the left building (u < 270), stays hidden, and re-enters. Period PERIOD.

const Sim = preload("res://scripts/sim.gd")
const B = preload("res://scripts/builder.gd")
const Via = preload("res://regions/train_bridge.gd")

const SPEED := 12.5            ## m/s toward the left (−s)
const PERIOD := 32.0           ## s
const W_C := 2.6               ## train centre line: metres behind the deck's front edge
const RAIL := 0.25             ## rail top above the deck surface
const HW := 1.6                ## half width of the body
const S_TIP_IN := 48.0         ## nose s when it starts to show from behind the right building
const S_TAIL_OUT := -4.0       ## tail s when the whole train is hidden behind the left building

## Concept anchors (pixels) used to place the t = 0 pose and the coach features. Car features
## are converted with the viaduct frame onto the near side plane of the train (w = W_C − HW).
const NOSE_TIP_U := 415.0      ## the nose's lowest front point (centre line) at t = 0
const GAP1_U := 503.5          ## loco | coach 1 gangway (near side), dark line u 502-504
const C1_END_U := 603.0        ## coach 1 rear end
const C2_START_U := 606.0      ## coach 2 front end
const WIN_U := [[532.0, 545.0], [547.0, 559.0], [561.0, 573.0], [575.0, 587.0], [589.0, 600.0]]
## median glass colour of each concept window (the far ones are hazier)
const WIN_COL := ["#9a6949", "#9a664a", "#8a634c", "#7e5c49", "#83644e"]
const WIN2_COL := "#83644e"
const WIN2_U := [619.5, 627.5] ## first window of coach 2
const N_COACHES := 4

var fr: Dictionary
var body: Node3D
var glow_node: Node3D
var spot: SpotLight3D
var s_tip0: float = 0.0
var length: float = 60.0       ## nose tip → tail (m), set while building
var xf0: Transform3D           ## body transform at t = 0 (local → world)
var b                          ## DecoBuilder (only while building)


func setup(world, _opts) -> void:
	fr = Via.frame()
	s_tip0 = Via.fs_at_u(fr, NOSE_TIP_U, W_C)
	xf0 = pose_xf(s_tip0)
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	body.transform = xf0
	b = world.new_builder(body, "train")
	b.view_origin = xf0.affine_inverse() * B.CAM
	build_train()
	b.commit()
	b = null
	build_headlight(world)
	_update()


func _process(_delta: float) -> void:
	_update()


# =====================================================================================
# Motion (pure function of Sim.t)
# =====================================================================================

func pose_xf(s_tip: float) -> Transform3D:
	var dir: Vector3 = fr["dir"]
	var bas := Basis(-dir, Vector3.UP, fr["e"])
	return Transform3D(bas, Via.fpos(fr, s_tip, Via.Y_DECK + RAIL, W_C))


## Nose position along the viaduct at time t, or NAN while the train is hidden.
func s_tip_at(t: float) -> float:
	var s_out: float = S_TAIL_OUT - length
	var t_move: float = (S_TIP_IN - s_out) / SPEED
	var tau0: float = (S_TIP_IN - s_tip0) / SPEED     # phase of the concept pose
	var tau: float = fposmod(t + tau0, PERIOD)
	if tau > t_move:
		return NAN
	return S_TIP_IN - SPEED * tau


func _update() -> void:
	if body == null:
		return
	var s: float = s_tip_at(Sim.t)
	var vis: bool = not is_nan(s)
	body.visible = vis
	if vis:
		body.transform = pose_xf(s)


# =====================================================================================
# Painting helpers
# =====================================================================================

## Shade callable: renders as `target` (concept sample) at the t = 0 pose. `target` is a
## colour (flat) or a Callable(p_local) -> Color (smooth per-vertex painting).
func col(target) -> Callable:
	if target is Callable:
		var f: Callable = target
		return func(p: Vector3, _n: Vector3) -> Color:
			return B.unfog(f.call(p), xf0 * p)
	var c: Color = B.C(target)
	return func(p: Vector3, _n: Vector3) -> Color:
		return B.unfog(c, xf0 * p)


## Emit one quad (local coords) with the outward normal n.
func q(a: Vector3, bb: Vector3, c: Vector3, d: Vector3, target, n: Vector3) -> void:
	b.quad(a, bb, c, d, col(target), n)


# =====================================================================================
# Hull: a car body = stacked rows (height, half width). Each row is an outline in plan from
# the front centre line around the near side to the rear centre line (mirrored for the far
# side). The front can be a bullet nose (x_front varies with the height).
# Each quad is painted flat with paint_fn.call(y_centre, x_centre, on_front_rounding).
# =====================================================================================

const NF := 9          # points on the front rounding
const NR := 3          # points on the rear rounding
const MZ := Vector3(1, 1, -1)

func hull(x0: float, x1: float, rows: Array, xbreaks: Array, paint_fn: Callable, nose: Dictionary = {}, end_r: float = 0.35, warp: Callable = Callable()) -> void:
	var grid: Array = []
	var raw: Array = []
	for r in rows:
		var y: float = r[0]
		var hw: float = r[1]
		var xf: float = x0
		var lp: float = end_r
		if not nose.is_empty():
			xf = nose_x(nose, y)
			lp = nose["lp"]
		var pts := PackedVector3Array()
		for j in NF + 1:
			var th: float = PI * 0.5 * float(j) / float(NF)
			pts.append(Vector3(xf - lp * (1.0 - cos(th)), y, -hw * sin(th)))
		var xs: float = xf - lp
		var xr: float = x1 + end_r
		for xb in xbreaks:
			pts.append(Vector3(clampf(xb, xr, xs), y, -hw))
		pts.append(Vector3(xr, y, -hw))
		for j in range(1, NR + 1):
			var th2: float = PI * 0.5 * float(j) / float(NR)
			pts.append(Vector3(x1 + end_r * (1.0 - sin(th2)), y, -hw * cos(th2)))
		raw.append(pts.duplicate())
		if warp.is_valid():
			for k in pts.size():
				pts[k] = warp.call(pts[k])
		grid.append(pts)
	var ncol: int = (grid[0] as PackedVector3Array).size()
	for i in grid.size() - 1:
		var lo: PackedVector3Array = grid[i]
		var hi: PackedVector3Array = grid[i + 1]
		var lo_raw: PackedVector3Array = raw[i]      # unwarped (paint by design heights)
		var hi_raw: PackedVector3Array = raw[i + 1]
		for j in ncol - 1:
			var a: Vector3 = lo[j]
			var bb: Vector3 = lo[j + 1]
			var c: Vector3 = hi[j + 1]
			var d: Vector3 = hi[j]
			if a.distance_to(bb) < 1e-4 and d.distance_to(c) < 1e-4:
				continue
			var nn: Vector3 = B.newell(PackedVector3Array([a, bb, c, d]))
			if nn == Vector3.ZERO:
				continue
			var cen: Vector3 = (lo_raw[j] + lo_raw[j + 1] + hi_raw[j + 1] + hi_raw[j]) * 0.25
			var target = paint_fn.call(cen.y, cen.x, j < NF)
			q(a, bb, c, d, target, nn)
			q(a * MZ, bb * MZ, c * MZ, d * MZ, target, nn * MZ)   # far side
	# bottom cap (outline of the lowest row, both sides)
	var bot: PackedVector3Array = grid[0]
	var cap := PackedVector3Array()
	for p in bot:
		if cap.is_empty() or cap[cap.size() - 1].distance_to(p) > 1e-4:
			cap.append(p)
	for k in range(bot.size() - 2, 0, -1):
		var pm: Vector3 = bot[k] * MZ
		if cap[cap.size() - 1].distance_to(pm) > 1e-4:
			cap.append(pm)
	b.poly(cap, col(paint_fn.call(-99.0, 0.0, false)), Vector3.DOWN)


## Front x of the bullet nose at height y (centre line), from the nose profile table.
func nose_x(nose: Dictionary, y: float) -> float:
	var prof: Array = nose["prof"]
	if y <= float(prof[0].y):
		return prof[0].x
	for i in range(1, prof.size()):
		if y <= float(prof[i].y):
			var t: float = (y - prof[i - 1].y) / (prof[i].y - prof[i - 1].y)
			return lerpf(prof[i - 1].x, prof[i].x, t)
	return prof[prof.size() - 1].x


# =====================================================================================
# The train
# =====================================================================================

## x (local) of a concept column u on the near side of the train at the t = 0 pose.
func x_of_u(u: float) -> float:
	return s_tip0 - Via.fs_at_u(fr, u, W_C - HW)


func build_train() -> void:
	var x_gap1: float = x_of_u(GAP1_U)
	var x_c1e: float = x_of_u(C1_END_U)
	var x_c2s: float = x_of_u(C2_START_U)
	var c1_front: float = x_gap1 - 0.55
	var c_len: float = c1_front - x_c1e          # coach length (m)
	var gap: float = x_c1e - x_c2s               # gangway length between coaches (m)
	build_loco(0.0, x_gap1)
	gangway(x_gap1, c1_front)
	# coach 1: windows exactly where the concept shows them
	var x: float = c1_front
	var wins1: Array = []
	for w in WIN_U:
		wins1.append([x_of_u(w[0]), x_of_u(w[1])])
	build_coach(x, x - c_len, wins1, 0.0, WIN_COL)
	x -= c_len
	# coaches 2..: same window rhythm, first window at u 619-627 for coach 2; these coaches
	# have a slightly lower roof line (the concept's coach 2 sits ~0.15 m lower)
	var off: float = x_c2s - x_of_u(WIN2_U[0])  # coach front → first window front
	var ww: float = x_of_u(WIN2_U[0]) - x_of_u(WIN2_U[1])
	var pitch: float = wins1[1][0] - wins1[0][0]  # negative (toward the rear)
	for k in N_COACHES - 1:
		gangway(x, x - gap)
		x -= gap
		var wins: Array = []
		for m in 6:
			var xa: float = x - off + m * pitch
			wins.append([xa, xa - ww])
		build_coach(x, x - c_len, wins, COACH2_DY, [WIN2_COL])
		x -= c_len
	length = -x
	undercarriage(0.0, x)


# ---------------------------------------------------------------- locomotive

## Heights (above the rail top) of the chin rows: the speed whiskers are the light strips
## (concept, nose front at u ≈ 420: light rows v 288, 291, 293, 296, 299-301).
const WHISKER_Y := [1.05, 1.25, 1.62, 1.85, 2.0, 2.2, 2.33, 2.45, 2.57, 2.72, 2.85, 2.95]
const LOCO_UPPER := [[3.05, HW], [3.35, HW], [3.65, HW], [3.95, HW], [4.2, HW], [4.45, HW],
	[4.6, HW], [5.25, HW], [5.45, HW], [5.6, HW - 0.1], [5.67, HW - 0.4], [5.7, 0.0]]
## Bullet nose: centre-line front profile (x, y) and plan rounding, FITTED (ray casting,
## scratch tool nose_fit3.py) to the concept silhouette: chin u 415-418 (v 303-288),
## dome (423,276) (426,272) (430,268) and the cowl top (434,265) (438,263.5) (442,262.6).
const NOSE := {
	"lp": 2.1,
	"prof": [Vector2(0.0, 1.05), Vector2(-0.264, 1.8), Vector2(-0.369, 2.5), Vector2(-0.525, 3.1),
		Vector2(-0.819, 3.7), Vector2(-1.2, 4.3), Vector2(-1.637, 4.85), Vector2(-2.031, 5.2),
		Vector2(-2.394, 5.45), Vector2(-2.75, 5.67)],
}

const ROOF_PEAK_X := -4.2     ## the loco roof is highest here and sweeps down behind it
const ROOF_SLOPE := 0.05      ## m of drop per m toward the rear (at the roof line)

func build_loco(x0: float, x1: float) -> void:
	var rows: Array = []
	for y in WHISKER_Y:
		rows.append([y, HW])
	rows.append_array(LOCO_UPPER)
	# the roof sweeps down from the cab (5.67 at u ≈ 450) toward the rear (≈ 5.4 at u 503):
	# concept highlight v 262.5 @ 448, 265 @ 470, 268.5 @ 490, 270 @ 503
	var x_cab_end: float = x_of_u(486.0)
	var paint_fn := func(y: float, x: float, front: bool):
		return loco_color(y, x, front, x_cab_end, -999.0)
	var warp := func(p: Vector3) -> Vector3:
		if p.y <= 4.45 or p.x > ROOF_PEAK_X:
			return p
		var k: float = clampf((p.y - 4.45) / (5.7 - 4.45), 0.0, 1.0)
		return Vector3(p.x, p.y - (ROOF_PEAK_X - p.x) * ROOF_SLOPE * k, p.z)
	hull(x0, x1, rows, [-3.0, -3.6, -4.2, ROOF_PEAK_X - 0.01, -6.0, -7.5, x_cab_end, -9.0], paint_fn, NOSE, 0.25, warp)


## Concept colours of the locomotive (sampled at u 455-500 and on the nose).
func loco_color(y: float, x: float, front: bool, x_cab_end: float, x_step: float):
	if y < 0.0:
		return Color("#15232c")                       # underside
	var nose: bool = front or x > -2.6
	if y < 2.95:                                      # chin: speed whiskers wrap the nose
		if x < -3.6:
			return Color("#1b2934")
		var k: int = 0
		for i in WHISKER_Y.size():
			if y > WHISKER_Y[i]:
				k = i
		var fade: float = clampf((-x - 0.5) / 3.0, 0.0, 1.0)  # 0 at the front, 1 on the side
		if k == 0:
			return Color("#77736c").lerp(Color("#1b2528"), clampf(-x / 1.2, 0.0, 1.0))
		if k % 2 == 1:
			return Color("#7a7268").lerp(Color("#3e4749"), fade)
		return Color("#2c2721").lerp(Color("#1b2528"), fade)
	if nose and y < 4.45:
		return dome_color                             # smooth, per vertex
	if nose and y < 4.6:
		return Color("#1a2329")                       # dome | windshield seam
	if nose and y < 5.25:
		# windshield: frame bars on the front-left, dark glass behind (u 448-462)
		return Color("#33434d") if x > -2.05 else Color("#0e1b24")
	if nose:
		return Color("#4d5e68")                       # rim of the cowl / roof front
	if y < 3.05:
		return Color("#162731")                       # seam
	if y < 4.2:
		return Color("#1e2d37")
	if y < 4.45:
		return Color("#273540")                       # light stripe
	if y < 5.25:
		return Color("#0f1c25") if x > x_cab_end else Color("#1c2a35")   # cab windows
	if x < x_step:                                    # engine-room roof (lower)
		return Color("#4a5a64") if y < 5.42 else Color("#2a3a44")
	if y < 5.45:
		return Color("#2c3a44")
	if y < 5.6:
		return Color("#56676f")                       # cab roof shoulder highlight
	return Color("#2a3a44")


## The dome is chrome-like, brightest just right of the headlight (concept u 435-438:
## L ≈ 100-125) and fading to the slate body toward u 450 (L ≈ 57).
func dome_color(p: Vector3) -> Color:
	var dd: float = Vector2(p.x + 1.35, (p.y - 3.45) * 1.25).length()
	var t: float = clampf((dd - 0.25) / 1.35, 0.0, 1.0)
	return Color("#77736b").lerp(Color("#2a3840"), t * t * (3.0 - 2.0 * t))


# ---------------------------------------------------------------- coaches

## Coach rows (height above the rail, half width) and the concept colours of the strips:
## lower body, window band, upper body, light stripe, upper body, gutter (dark line),
## shoulder highlight ×2, roof ×2.
## (concept, coach 1 around u 545-575: thin roof highlight at the very top, a dark gutter
## 2 px below it, the light stripe 2 px lower, then the window band)
const COACH_ROWS := [[0.62, HW], [2.17, HW], [3.5, HW], [4.36, HW], [4.5, HW], [4.6, HW],
	[4.84, HW - 0.03], [5.12, HW - 0.08], [5.3, HW - 0.25], [5.34, HW - 0.6], [5.36, 0.0]]
const COACH_COLS := ["#1c2a33", "#1c2b35", "#1e2f39", "#31414b", "#1d2d37", "#0c1922",
	"#202e38", "#56676f", "#3a4a55", "#2a3a44"]

const COACH2_DY := -0.15

func build_coach(x0: float, x1: float, wins: Array, dy: float, wcols: Array) -> void:
	var rows: Array = []
	var ys: Array = []
	for r in COACH_ROWS:
		var y: float = r[0] + (dy if r[0] > 1.0 else 0.0)
		rows.append([y, r[1]])
		ys.append(y)
	var paint_fn := func(y: float, _x: float, _front: bool) -> Color:
		if y < 0.0:
			return Color("#15232c")
		for i in range(ys.size() - 1):
			if y < ys[i + 1]:
				return Color(COACH_COLS[i])
		return Color(COACH_COLS[COACH_COLS.size() - 1])
	hull(x0, x1, rows, [], paint_fn, {}, 0.45)
	# lit windows (warm, brighter at the bottom) on the near side, in dark frames
	var y0: float = 2.17 + dy + 0.02
	var y1: float = 3.5 + dy - 0.02
	var z: float = -HW - 0.015
	for k in wins.size():
		var w: Array = wins[k]
		if w[0] > x0 - 0.3 or w[1] < x1 + 0.3:
			continue
		q(Vector3(w[0] + 0.12, y0 - 0.1, z + 0.005), Vector3(w[1] - 0.12, y0 - 0.1, z + 0.005),
			Vector3(w[1] - 0.12, y1 + 0.1, z + 0.005), Vector3(w[0] + 0.12, y1 + 0.1, z + 0.005), "#1a1610", Vector3(0, 0, -1))
		b.window(Vector3(w[0], y0, z), Vector3(w[1], y0, z), Vector3(w[1], y1, z), Vector3(w[0], y1, z),
			{"color": wcols[mini(k, wcols.size() - 1)], "bottom_boost": 0.3, "top_dim": 0.32, "fog": 0.0, "intensity": 1.0})


## Dark connection between two cars.
func gangway(x0: float, x1: float) -> void:
	var c := "#121e26"
	var hw: float = HW - 0.3
	var y0: float = 0.9
	var y1: float = 4.6
	q(Vector3(x0, y0, -hw), Vector3(x1, y0, -hw), Vector3(x1, y1, -hw), Vector3(x0, y1, -hw), c, Vector3(0, 0, -1))
	q(Vector3(x0, y1, -hw), Vector3(x1, y1, -hw), Vector3(x1, y1, hw), Vector3(x0, y1, hw), c, Vector3(0, 1, 0))
	q(Vector3(x0, y0, hw), Vector3(x1, y0, hw), Vector3(x1, y1, hw), Vector3(x0, y1, hw), c, Vector3(0, 0, 1))


## Bogies and skirt shadow under the whole train (rail top .. body bottom).
func undercarriage(x0: float, x1: float) -> void:
	var c := "#111d25"
	var hw: float = HW - 0.25
	var y1: float = 1.0
	var xa: float = x0 - 0.6
	q(Vector3(xa, 0.0, -hw), Vector3(x1, 0.0, -hw), Vector3(x1, y1, -hw), Vector3(xa, y1, -hw), c, Vector3(0, 0, -1))
	q(Vector3(xa, 0.0, hw), Vector3(x1, 0.0, hw), Vector3(x1, y1, hw), Vector3(xa, y1, hw), c, Vector3(0, 0, 1))
	q(Vector3(xa, 0.0, -hw), Vector3(xa, 0.0, hw), Vector3(xa, y1, hw), Vector3(xa, y1, -hw), c, Vector3(1, 0, 0))
	q(Vector3(x1, 0.0, -hw), Vector3(x1, 0.0, hw), Vector3(x1, y1, hw), Vector3(x1, y1, -hw), c, Vector3(-1, 0, 0))


# =====================================================================================
# Headlight: bright lens + halo, camera-facing (in a world-aligned child node), + soft beam
# =====================================================================================

## lamp centre (local): the point of the fitted dome that renders at the concept's
## headlight (427.5, 282) — it sits a little off the centre line, toward the camera side
const LAMP := Vector3(-0.99, 3.33, -0.96)

func build_headlight(world) -> void:
	glow_node = Node3D.new()
	glow_node.name = "Headlight"
	body.add_child(glow_node)
	# world-aligned basis (the body only translates after setup, so this stays camera-facing);
	# it sits 1.2 m toward the camera along the view ray so the dome never clips it
	var lamp_w: Vector3 = xf0 * LAMP
	var toward: Vector3 = (B.CAM - lamp_w).normalized() * 1.2
	glow_node.transform = Transform3D(xf0.basis.inverse(), LAMP + xf0.basis.inverse() * toward)
	var g = world.new_builder(glow_node, "train_headlight")
	g.view_origin = B.CAM - (lamp_w + toward)
	# lens: a vertical ellipse ~5 x 8 px, warm white (#ffebbf core in the concept)
	var lens := PackedVector3Array()
	for i in 20:
		var a: float = TAU * float(i) / 20.0
		lens.append(Vector3(cos(a) * 0.31, sin(a) * 0.47, 0.0))
	g.poly(lens, {"all": "#ffe7bd", "fog": 0.0, "light": 0.0}, Vector3(0, 0, 1))
	# halo
	g.glow(Vector3.ZERO, 1.0, "#ffcf8f", 0.5, 2.4, 0.5, 0.9, 1.05)
	g.glow(Vector3.ZERO, 0.5, "#fff0d0", 0.9, 1.6, 0.3, 0.8, 1.1)
	g.commit()
	spot = SpotLight3D.new()
	spot.name = "Beam"
	spot.light_color = Color("#ffcf8a")
	spot.light_energy = 1.0
	spot.spot_range = 45.0
	spot.spot_angle = 16.0
	spot.spot_attenuation = 1.2
	spot.light_specular = 0.0
	spot.shadow_enabled = false
	body.add_child(spot)
	# a SpotLight shines along its local −Z: aim it forward (+X) and slightly down
	spot.transform = Transform3D(Basis.looking_at(Vector3(1, -0.08, 0), Vector3.UP), LAMP + Vector3(0.3, 0, 0))
