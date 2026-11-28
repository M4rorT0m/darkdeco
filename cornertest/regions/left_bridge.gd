extends RefCounted
## Corner test, territory "west": the LEFT BRIDGE as one closed solid (plan.gd: x X_CANYON_W ..
## X_CANYON_E, d D_BRIDGE_N .. D_BRIDGE_F, with everything under its deck).
##
## Scene 1 (regions/left_bridge.gd) built the near face, the deck top, a kerb and two lofted
## bands for the arch sides; the right band ran 11 m deep under a 5 m deck. Here:
##   deck slab     y -1.43 .. 0, d 57.42 .. 62.55, from inside the left building's canyon wall to
##                 inside the plaza edge; the kerb on its far edge
##   arch          ONE straight barrel through the whole depth: the near opening's measured
##                 outline (flat soffit, rounded haunches, the corbel on the building's wall)
##                 extruded to the far face, which carries the same fascia, spandrels and pier
##   right pier    x 12.47 .. plaza edge; below y -7.6 a plinth (x 11.5 .., 0.5 m back on both
##                 faces) runs down to plan.gd Y_DEEP
##   railings      scene 1's near railing (posts where the painting has them, both rails now run
##                 on to the plaza edge), and the same railing on the far kerb
## Colors: scene 1's samples as targets, un-fogged per vertex for the scene 1 camera. The far
## side, the soffit and the undersides take the bridge's darker tones.

const B = preload("res://scripts/builder.gd")
const Plan = preload("res://cornertest/plan.gd")

const D0 := 57.42         # near face (plan.gd D_BRIDGE_N)
const D_KERB := 62.35     # far kerb, front
const D1 := 62.55         # far face (plan.gd D_BRIDGE_F)
const KERB_H := 0.093
const X0 := -14.6         # west end: 0.23 m inside the left building's canyon wall (x -14.37)
const X1 := 15.0          # east end: 0.2 m inside the plaza edge (plan.gd X_CANYON_E)
const X_WALL := -14.366   # the left building's canyon wall
const YD := -600.0        # plan.gd Y_DEEP
const Y_PIER := -7.6      # the right pier steps back below this (scene 1: v 661-672)
const PIER_IN := 0.5
const X_PLINTH := 11.5    # ... and out toward the canyon (scene 1: its left edge at u 714)

# ---- palette: scene 1's samples (regions/left_bridge.gd) --------------------------------------
const DECK_TOP := "#5e5e5b"
const DECK_EDGE := "#7d7872"
const DECK_FAR := "#646766"
const KERB := "#161d21"
const FASCIA := "#1a252b"
const SPANDREL := "#1a272d"
const CORBEL := "#15222a"
const BAND_R := "#10171d"
const BAND_L := "#0f1a21"
const RAIL := "#11171b"
# the darker tone for what scene 1 never saw
const NORTH := "#131d24"
const NORTH_FASCIA := "#10191f"
const SOFFIT := "#0e161b"

# near opening outline in concept px on the near face (top -> down), measured for scene 1
const R_OUT := [Vector2(681, 555.5), Vector2(684.8, 557), Vector2(692.7, 559), Vector2(699.2, 561), Vector2(703.9, 563), Vector2(708.2, 565), Vector2(711.7, 567), Vector2(714.9, 569), Vector2(718.1, 571), Vector2(720.9, 573), Vector2(724.1, 575), Vector2(727, 577), Vector2(729.6, 579), Vector2(731.8, 581), Vector2(733.9, 583), Vector2(735.9, 585), Vector2(737.8, 587), Vector2(739.4, 589), Vector2(740.9, 591), Vector2(742, 593), Vector2(742.9, 595), Vector2(743.8, 597), Vector2(744.6, 599), Vector2(745.4, 601), Vector2(746, 603), Vector2(746.5, 605), Vector2(747, 607), Vector2(747.2, 609)]
const L_OUT := [Vector2(341, 555.5), Vector2(339, 557), Vector2(335.4, 559), Vector2(331.5, 561), Vector2(327, 563), Vector2(322.8, 565), Vector2(319.4, 567), Vector2(315.8, 569), Vector2(312.8, 571), Vector2(309.9, 573), Vector2(307.4, 575), Vector2(304.8, 577), Vector2(302.8, 579), Vector2(300.4, 581), Vector2(298.8, 583), Vector2(296.5, 585), Vector2(295, 587), Vector2(293.8, 589), Vector2(292.3, 591), Vector2(291.1, 593), Vector2(283.5, 595), Vector2(283.5, 627.5)]
const POSTS_U := [306.5, 343.9, 390.0, 428.1, 465.7, 503.0, 539.7, 575.7, 611.5, 646.9, 681.9, 718.5]

const YCUTS := [-600.0, -300.0, -150.0, -80.0, -45.0, -28.0, -18.0, -12.0, -7.6, -5.6, -4.5, -3.6, -2.8, -2.1, -1.432, -0.404, -0.312, -0.169, -0.083, -0.025, 0.0]

var b
var y_sof := 0.0     # soffit = underside of the deck slab (v 555.5 on the near face)
var x_pier := 0.0    # the right pier's inner face
var y_corb := 0.0    # underside of the corbel


func build(builder) -> void:
	b = builder
	b.fog = 1.0
	b.light = 0.0
	y_sof = vy(555.5)
	x_pier = xu(747.2)
	y_corb = vy(628.0)
	_deck()
	_faces()
	_vault()
	_pier()
	_railing(D0 + 0.08, 0.0)
	_railing(D1 - 0.10, KERB_H)
	# walkable deck for gameplay (nav / people): y 0, x x0..x1 at depth d0 (near) .. d1 (far)
	b.anchor("left_bridge_deck", {"y": 0.0, "x0": X_WALL, "x1": Plan.X_CANYON_E, "d0": D0, "d1": D_KERB,
		"rail_d": D0 + 0.08, "rail_top": 1.2325})


# =============================================================================================
# painting + geometry helpers (the same as in left_building.gd)
# =============================================================================================

static func vy(v: float) -> float:
	return B.CAM.y - (v - B.V0) * D0 / B.F


static func xu(u: float) -> float:
	return (u - B.U0) * D0 / B.F


static func yramp(stops: Array, y: float) -> Color:
	if y <= float(stops[0][0]):
		return Color(String(stops[0][1]))
	for i in range(1, stops.size()):
		if y <= float(stops[i][0]):
			var k: float = (y - float(stops[i - 1][0])) / maxf(float(stops[i][0]) - float(stops[i - 1][0]), 1e-6)
			return Color(String(stops[i - 1][1])).lerp(Color(String(stops[i][1])), k)
	return Color(String(stops[stops.size() - 1][1]))


static func ref(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -30.0, 20.0), clampf(p.y, -40.0, 45.0), clampf(p.z, -95.0, -20.0))


func tgt(col, p: Vector3) -> Color:
	if col is Callable:
		return (col as Callable).call(p)
	if col is Array:
		return yramp(col, p.y)
	return B.C(col)


func sh(col) -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color: return B.unfog(tgt(col, p), ref(p))


func _half(poly: Array, axis: int, c: float, keep_ge: bool) -> Array:
	if is_inf(c) or poly.size() < 3:
		return poly
	var out: Array = []
	var n: int = poly.size()
	for i in n:
		var a: Vector3 = poly[i]
		var d: Vector3 = poly[(i + 1) % n]
		var ain: bool = (a[axis] >= c) if keep_ge else (a[axis] <= c)
		var din: bool = (d[axis] >= c) if keep_ge else (d[axis] <= c)
		if ain:
			out.append(a)
		if ain != din:
			var q: Vector3 = a.lerp(d, (c - a[axis]) / (d[axis] - a[axis]))
			q[axis] = c
			out.append(q)
	return out


func _clean(poly: Array) -> Array:
	var out: Array = []
	for p in poly:
		if out.is_empty() or (out[out.size() - 1] as Vector3).distance_squared_to(p) > 1e-10:
			out.append(p)
	if out.size() > 1 and (out[0] as Vector3).distance_squared_to(out[out.size() - 1]) <= 1e-10:
		out.pop_back()
	if out.size() < 3:
		return []
	var acc := Vector3.ZERO
	for i in out.size():
		acc += (out[i] as Vector3).cross(out[(i + 1) % out.size()])
	if acc.length() < 1e-6:
		return []
	return out


## One planar face (outward normal n) painted with target `col`, sliced at YCUTS.
func emit(pts: Array, n: Vector3, col) -> void:
	if col == null:
		return
	var shade: Callable = sh(col)
	var flat := true
	for p in pts:
		if absf((p as Vector3).y - (pts[0] as Vector3).y) > 1e-6:
			flat = false
	if flat:
		b.poly(PackedVector3Array(pts), shade, n)
		return
	var lo: float = -INF
	for i in YCUTS.size() + 1:
		var hi: float = float(YCUTS[i]) if i < YCUTS.size() else INF
		var c: Array = _clean(_half(_half(pts, 1, lo, true), 1, hi, false))
		if c.size() >= 3:
			b.poly(PackedVector3Array(c), shade, n)
		lo = hi


## Box. c = {"s", "e", "n", "w", "t", "b"} (a missing key = that face is not built).
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, c: Dictionary) -> void:
	var p := [Vector3(x0, y0, -d0), Vector3(x1, y0, -d0), Vector3(x1, y0, -d1), Vector3(x0, y0, -d1),
		Vector3(x0, y1, -d0), Vector3(x1, y1, -d0), Vector3(x1, y1, -d1), Vector3(x0, y1, -d1)]
	emit([p[0], p[1], p[5], p[4]], Vector3(0, 0, 1), c.get("s"))
	emit([p[1], p[2], p[6], p[5]], Vector3(1, 0, 0), c.get("e"))
	emit([p[2], p[3], p[7], p[6]], Vector3(0, 0, -1), c.get("n"))
	emit([p[3], p[0], p[4], p[7]], Vector3(-1, 0, 0), c.get("w"))
	emit([p[4], p[5], p[6], p[7]], Vector3.UP, c.get("t"))
	emit([p[0], p[1], p[2], p[3]], Vector3.DOWN, c.get("b"))


static func all(col) -> Dictionary:
	return {"s": col, "e": col, "n": col, "w": col, "t": col, "b": col}


func _at(q: Vector2, d: float) -> Vector3:
	return Vector3(q.x, q.y, -d)


# =============================================================================================
# deck: the walkable top (scene 1's three bands, v 522-530) and the kerb on the far edge
# =============================================================================================
func _deck() -> void:
	var d_edge: float = B.depth_for_row(529.15, 0.0)   # light near-edge strip
	var d_far: float = B.depth_for_row(524.5, 0.0)     # faint light line in front of the kerb
	var cuts := [D0, d_edge, d_far, D_KERB, D1]
	var cols := [DECK_EDGE, DECK_TOP, DECK_FAR, KERB]
	for i in 4:
		emit([Vector3(X0, 0, -cuts[i]), Vector3(X1, 0, -cuts[i]), Vector3(X1, 0, -cuts[i + 1]), Vector3(X0, 0, -cuts[i + 1])],
			Vector3.UP, cols[i] if i < 3 else null)
	box(X0, X1, 0.0, KERB_H, D_KERB, D1, {"s": KERB, "n": NORTH, "t": KERB, "e": KERB, "w": KERB})
	# the slab's two ends (inside the building / inside the plaza edge)
	emit([Vector3(X0, y_corb, -D0), Vector3(X0, y_corb, -D1), Vector3(X0, 0, -D1), Vector3(X0, 0, -D0)], Vector3(-1, 0, 0), NORTH)
	emit([Vector3(X1, Y_PIER, -D0), Vector3(X1, Y_PIER, -D1), Vector3(X1, 0, -D1), Vector3(X1, 0, -D0)], Vector3(1, 0, 0), NORTH)


# =============================================================================================
# the two faces: fascia (deck edge down to the soffit), spandrels, corbel, upper pier
# =============================================================================================

## the opening's outline on a face, as world (x, y): west side (corbel foot -> soffit) and east
## side (soffit -> where the pier steps back)
func _left_side() -> Array:
	var out: Array = [Vector2(xu(283.5), y_corb)]
	for i in range(L_OUT.size() - 1, -1, -1):
		out.append(Vector2(xu(L_OUT[i].x), vy(L_OUT[i].y)))
	return out


func _right_side() -> Array:
	var out: Array = []
	for q in R_OUT:
		out.append(Vector2(xu(q.x), vy(q.y)))
	out.append(Vector2(x_pier, Y_PIER))
	return out


func _faces() -> void:
	var ls: Array = _left_side()
	var rs: Array = _right_side()
	var xl: float = ls[ls.size() - 1].x      # soffit, west end
	var xr: float = rs[0].x                  # soffit, east end
	# shadowed slab edge under the deck lip (scene 1: rows 531-537.6), then the fascia
	var fascia := [[y_sof, FASCIA], [vy(537.6), FASCIA], [vy(536.0), "#121d23"], [vy(533.5), "#141e25"],
		[vy(532.0), "#0f171b"], [vy(531.0), "#1a1e21"]]
	for face in [[D0, Vector3(0, 0, 1), fascia, SPANDREL, CORBEL], [D1, Vector3(0, 0, -1), NORTH_FASCIA, NORTH, NORTH]]:
		var d: float = face[0]
		var n: Vector3 = face[1]
		emit([Vector3(X0, 0, -d), Vector3(X0, y_sof, -d), Vector3(xl, y_sof, -d), Vector3(xr, y_sof, -d), Vector3(X1, y_sof, -d),
			Vector3(X1, 0, -d)], n, face[2])
		# west spandrel with the corbel against the building
		var west: Array = [Vector3(X0, y_sof, -d), Vector3(X0, y_corb, -d)]
		for q in ls:
			west.append(_at(q, d))
		emit(west, n, face[3])
		# east spandrel and the upper pier
		var east: Array = []
		for q in rs:
			east.append(_at(q, d))
		east.append(Vector3(X1, Y_PIER, -d))
		east.append(Vector3(X1, y_sof, -d))
		emit(east, n, face[3])


# =============================================================================================
# the barrel: the outline's surfaces straight through from the near face to the far face
# =============================================================================================
func _vault() -> void:
	var ls: Array = _left_side()
	var rs: Array = _right_side()
	var line: Array = ls.duplicate()
	line.append_array(rs)
	var y_shoulder: float = vy(594.0)
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i + 1]
		var n := Vector3(c.y - a.y, -(c.x - a.x), 0.0).normalized()
		var col = BAND_R
		if i == ls.size() - 1:
			col = SOFFIT
		elif i < ls.size() - 1:
			col = CORBEL if maxf(a.y, c.y) < y_shoulder + 0.02 else BAND_L
		emit([_at(a, D0), _at(c, D0), _at(c, D1), _at(a, D1)], n, col)
	# underside of the corbel
	emit([Vector3(X0, y_corb, -D0), Vector3(ls[0].x, y_corb, -D0), Vector3(ls[0].x, y_corb, -D1), Vector3(X0, y_corb, -D1)],
		Vector3.DOWN, SOFFIT)


# =============================================================================================
# the right pier below the step: 0.5 m back on both faces, down into the deep
# (scene 1: the recessed lower pier, u 714-769, v 661-941)
# =============================================================================================
func _pier() -> void:
	var low := [[vy(900.0), "#131e24"], [vy(800.0), "#131c23"], [vy(680.0), "#111820"]]
	var da: float = D0 + PIER_IN
	var dc: float = D1 - PIER_IN
	box(X_PLINTH, X1, YD, Y_PIER, da, dc, {"s": low, "w": low, "n": NORTH, "e": NORTH, "t": BAND_R, "b": SOFFIT})
	# undersides of the upper pier's two overhangs
	emit([Vector3(x_pier, Y_PIER, -D0), Vector3(X1, Y_PIER, -D0), Vector3(X1, Y_PIER, -da), Vector3(x_pier, Y_PIER, -da)], Vector3.DOWN, SOFFIT)
	emit([Vector3(x_pier, Y_PIER, -dc), Vector3(X1, Y_PIER, -dc), Vector3(X1, Y_PIER, -D1), Vector3(x_pier, Y_PIER, -D1)], Vector3.DOWN, SOFFIT)


# =============================================================================================
# railing: top rail (v 509-510.4), mid rail (v 516-517.3), posts where the painting has them
# =============================================================================================
func _railing(d: float, y0: float) -> void:
	var rc := all(RAIL)
	var xa: float = X_WALL - 0.13
	var xb: float = Plan.X_CANYON_E - 0.08
	box(xa, xb, y0 + 1.152, y0 + 1.2325, d - 0.03, d + 0.03, rc)
	box(xa, xb, y0 + 0.755, y0 + 0.83, d - 0.025, d + 0.025, rc)
	var xs: Array = []
	for u in POSTS_U:
		xs.append((float(u) - B.U0) * (D0 + 0.08) / B.F)
	xs.append(xs[xs.size() - 1] + 2.13)
	for x in xs:
		box(x - 0.05, x + 0.05, y0, y0 + 1.221, d - 0.04, d + 0.04, rc)
