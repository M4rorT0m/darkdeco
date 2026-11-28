extends RefCounted
## Corner test, territory "west": the LEFT BUILDING as closed solids (plan.gd: x <= X_CANYON_W).
##
## Scene 1 (regions/left_building.gd) drew only the faces its fixed camera saw, at three unrelated
## depths (buttress 22 m, main mass 24.75 m, rear tower 53.44 m), in front of a dark backing card.
## Here it is ONE stepped tower. The lit side bands of the painting are read as what they show:
## each set-back wall ends exactly where the next front face begins (pillar u 62-113 | front
## 113-167 | band 167-201.5 | front 201.5-236 | chamfer and wall to 271). With the rear tower kept
## at d 53.44 (its canyon wall is plan.gd X_CANYON_W) that fixes the other two fronts:
##   L  pier        x <= -20.15, d 43.07 .. 48.32, 45 deg lit shoulder falling toward the canyon
##   A  main mass   x <= -17.55, d 48.32 .. 53.44, corbelled out over the raking beam
##   B  tower       x <= -15.33, d 53.44 .. 59.13 (upper stage to 60.35, cornice on the north face)
##   D  base skirt  x <= -14.37, d 53.44 .. 59.13, lit weathered top at y 2.4 .. 3.4
## L and A are scene 1's faces scaled about the scene 1 camera (x 1.958 / 1.952), so from that
## camera they land on the same pixels; from anywhere else they are one building.
## North of the tower (never seen by scene 1): the podium with the quay (y 0, the level of the
## left bridge deck; the bridge NPC walks on it behind the tower) and its canyon wall, and the
## set-back north wing. Everything runs down to plan.gd Y_DEEP and west to x -60.
##
## Colors are scene 1's sampled face colors, used as TARGETS: every vertex is un-fogged for the
## scene 1 camera (B.unfog), so the faces render as sampled from there and take real haze when
## the camera travels. Faces scene 1 never saw follow the painter's rule: toward the canyon the
## building's lighter tones, everything else its darker tone.

const B = preload("res://scripts/builder.gd")
const Plan = preload("res://cornertest/plan.gd")

# ---- plan (x east, d north) -------------------------------------------------------------------
const YD := -600.0        # plan.gd Y_DEEP
const X_W := -60.0        # west end of every mass
const D_L := 43.07        # pier front (scene 1: 22.0)
const D_A := 48.32        # main mass front = pier back (scene 1: 24.75)
const D_S := 47.90        # raking beam front (0.42 m proud of A)
const D_B := 53.44        # tower / base front = main mass back
const D_N := 59.13        # north face of the tower and the base
const D_N2 := 60.35       # north face of the tower's upper stage
const D_CORN := 61.70     # cornice nose
const X_L := -20.148      # pier canyon wall      (u 62.2 @ D_L)
const X_A := -17.552      # main mass canyon wall (u 166.75 @ D_A)
const X_BF := -15.733     # tower front, right edge (u 235.6 @ D_B)
const X_B := -15.333      # tower canyon wall, from d 53.84
const D_BC := 53.840
const X_DF := -14.934     # base front, right edge (u 250.55 @ D_B)
const X_D := -14.366      # base canyon wall = plan.gd X_CANYON_W (+0.03), from d 54.008
const D_DC := 54.008
const Y_LE := 7.392       # pier shoulder: eave height at its canyon wall
const S_L := 0.9415       # ... and its slope (rises to the west)
const X_LS := -32.0       # the shoulder ends here, flat beyond
const Y_A_TOP := 44.0
const Y_B_STEP := 25.55   # tower: upper stage begins (cornice top)
const Y_B_TOP := 58.0
const Y_D_OUT := 2.4      # base skirt: outer top edge
const Y_D_IN := 3.367     # ... where its 45 deg weathering meets the tower wall
# the podium, the quay and the north wing
const D_PN := 88.0        # north end of the podium
const X_WG := -23.0       # north wing, canyon-side wall (hidden behind the tower from scene 1's camera)
const X_WGW := -36.0
const D_WGN := 86.0
const Y_WG := 16.0

# ---- palette: scene 1's samples (regions/left_building.gd) ------------------------------------
const FRONT := "#0f161c"
const FRONT_B := "#0e151b"
const PILLAR := "#16232b"
const ROOF_L := "#223138"
const STRUT := "#203139"
const SIDE_B := "#131c23"
const BUMP := "#172128"
const TRI := "#24333a"
const WIN_FRAME := "#170b03"
# the darker tone for what scene 1 never saw: north / west faces, tops, undersides
const NORTH := "#0e151b"
const TOP := "#10181e"
const UNDER := "#0d1419"
const DECK_TOP := "#5e5e5b"     # regions/left_bridge.gd: the bridge deck, continued to the wing
const KERB := "#161d21"         # ... and its far kerb
const PAVING := "#23313a"       # the quay: scene 1's plaza floor away from the lamps (600, 520)
const D_KERB := 62.35
const RAIL := "#11171b"
const HAZE := "#34505d"

# horizontal cut lines (world y): every face is sliced here so colors and the un-fogging are
# evaluated often enough, and neighbouring faces share their vertices along vertical edges
const YCUTS := [-600.0, -300.0, -150.0, -80.0, -45.0, -28.0, -18.0, -10.0, -4.0, 0.0, 4.0, 8.0, 12.0, 16.0,
	20.0, 23.0, 25.0, 25.5, 26.0, 26.5, 27.0, 27.5, 28.0, 28.1, 28.5, 29.0, 30.0, 32.0, 35.0, 38.0, 44.0, 58.0]

var b


func build(builder) -> void:
	b = builder
	b.fog = 1.0
	b.light = 0.0   # no lamp reaches this building
	_pier_L()
	_mass_A()
	_beam()
	_tower_B()
	_base_D()
	_corner_pier()
	_podium()
	_wing()
	_quay_railing()
	_windows()


# =============================================================================================
# painting
# =============================================================================================

static func yramp(stops: Array, y: float) -> Color:
	if y <= float(stops[0][0]):
		return Color(String(stops[0][1]))
	for i in range(1, stops.size()):
		if y <= float(stops[i][0]):
			var k: float = (y - float(stops[i - 1][0])) / maxf(float(stops[i][0]) - float(stops[i - 1][0]), 1e-6)
			return Color(String(stops[i - 1][1])).lerp(Color(String(stops[i][1])), k)
	return Color(String(stops[stops.size() - 1][1]))


## world height of concept row v at depth d (scene 1 camera)
static func vy(v: float, d: float) -> float:
	return B.CAM.y - (v - B.V0) * d / B.F


static func xu(u: float, d: float) -> float:
	return (u - B.U0) * d / B.F


## The un-fog reference: the point itself inside the volume scene 1's frame shows; outside it
## the base color stays what it is at the border (so the material does not change off-frame).
static func ref(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -30.0, 20.0), clampf(p.y, -40.0, 45.0), clampf(p.z, -95.0, -20.0))


## Target color of `col` at p: "#hex" | [[y, "#hex"], ...] (ascending world y) | Callable(p) -> Color
func tgt(col, p: Vector3) -> Color:
	if col is Callable:
		return (col as Callable).call(p)
	if col is Array:
		return yramp(col, p.y)
	return B.C(col)


func sh(col) -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color: return B.unfog(tgt(col, p), ref(p))


## Painted haze for the parts north of the tower (scene 1 has no sample there): a face fades
## toward the haze teal with depth, as every farther layer of the painting does.
func hz(col) -> Callable:
	return func(p: Vector3) -> Color:
		var k: float = clampf((-p.z - 59.0) / 75.0, 0.0, 0.42)
		return tgt(col, p).lerp(Color(HAZE), k)


# =============================================================================================
# geometry helpers: every face goes through emit()
# =============================================================================================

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


static func _bands(cuts: Array) -> Array:
	var out: Array = []
	var lo: float = -INF
	for c in cuts:
		out.append([lo, float(c)])
		lo = float(c)
	out.append([lo, INF])
	return out


## One planar face (outward normal n) painted with target `col` (null = face not built: it lies
## inside a neighbouring solid). Sliced at YCUTS and, for faces that fade with depth, at zc.
func emit(pts: Array, n: Vector3, col, zc: Array = []) -> void:
	if col == null:
		return
	var shade: Callable = sh(col)
	var flat := true
	for p in pts:
		if absf((p as Vector3).y - (pts[0] as Vector3).y) > 1e-6:
			flat = false
	var yb: Array = [[-INF, INF]] if flat else _bands(YCUTS)
	var zb: Array = [[-INF, INF]] if zc.is_empty() else _bands(zc)
	for y in yb:
		var a: Array = _half(_half(pts, 1, y[0], true), 1, y[1], false)
		if a.size() < 3:
			continue
		for z in zb:
			var c: Array = _clean(_half(_half(a, 2, z[0], true), 2, z[1], false))
			if c.size() >= 3:
				b.poly(PackedVector3Array(c), shade, n)


static func _area2(poly: Array) -> float:
	var s := 0.0
	for i in poly.size():
		var a: Vector2 = poly[i]
		var c: Vector2 = poly[(i + 1) % poly.size()]
		s += a.x * c.y - c.x * a.y
	return s


## Front profile (x, y) extruded along depth d0 (south) .. d1 (north). ecols[i] paints the side
## that grows out of profile edge i -> i+1.
func prism_front(prof: Array, d0: float, d1: float, ecols: Array, c_south, c_north) -> void:
	var s: float = 1.0 if _area2(prof) > 0.0 else -1.0
	var fs: Array = []
	var fn: Array = []
	for q in prof:
		fs.append(Vector3(q.x, q.y, -d0))
		fn.append(Vector3(q.x, q.y, -d1))
	emit(fs, Vector3(0, 0, 1), c_south)
	emit(fn, Vector3(0, 0, -1), c_north)
	for i in prof.size():
		var a: Vector2 = prof[i]
		var c: Vector2 = prof[(i + 1) % prof.size()]
		var n := Vector3((c.y - a.y) * s, -(c.x - a.x) * s, 0.0).normalized()
		emit([Vector3(a.x, a.y, -d0), Vector3(c.x, c.y, -d0), Vector3(c.x, c.y, -d1), Vector3(a.x, a.y, -d1)], n, ecols[i])


## Plan polygon (x, d) extruded from y0 up to y1. ecols[i] paints the wall on plan edge i -> i+1.
func prism_plan(plan: Array, y0: float, y1: float, ecols: Array, c_top, c_bot, zc: Array = []) -> void:
	var s: float = 1.0 if _area2(plan) > 0.0 else -1.0
	var top: Array = []
	var bot: Array = []
	for q in plan:
		top.append(Vector3(q.x, y1, -q.y))
		bot.append(Vector3(q.x, y0, -q.y))
	emit(top, Vector3.UP, c_top, zc)
	emit(bot, Vector3.DOWN, c_bot)
	for i in plan.size():
		var a: Vector2 = plan[i]
		var c: Vector2 = plan[(i + 1) % plan.size()]
		var n := Vector3((c.y - a.y) * s, 0.0, (c.x - a.x) * s).normalized()
		emit([Vector3(a.x, y0, -a.y), Vector3(c.x, y0, -c.y), Vector3(c.x, y1, -c.y), Vector3(a.x, y1, -a.y)], n, ecols[i], zc)


## Side profile (d, y) extruded along x from x0 (west) to x1 (east).
func prism_side(prof: Array, x0: float, x1: float, ecols: Array, c_west, c_east) -> void:
	var s: float = 1.0 if _area2(prof) > 0.0 else -1.0
	var fw: Array = []
	var fe: Array = []
	for q in prof:
		fw.append(Vector3(x0, q.y, -q.x))
		fe.append(Vector3(x1, q.y, -q.x))
	emit(fw, Vector3(-1, 0, 0), c_west)
	emit(fe, Vector3(1, 0, 0), c_east)
	for i in prof.size():
		var a: Vector2 = prof[i]
		var c: Vector2 = prof[(i + 1) % prof.size()]
		var n := Vector3(0.0, -(c.x - a.x) * s, -(c.y - a.y) * s).normalized()
		emit([Vector3(x0, a.y, -a.x), Vector3(x0, c.y, -c.x), Vector3(x1, c.y, -c.x), Vector3(x1, a.y, -a.x)], n, ecols[i])


## Box. c = {"s", "e", "n", "w", "t", "b"} (a missing key = that face is not built).
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, c: Dictionary, zc: Array = []) -> void:
	prism_plan([Vector2(x0, d0), Vector2(x1, d0), Vector2(x1, d1), Vector2(x0, d1)], y0, y1,
		[c.get("s"), c.get("e"), c.get("n"), c.get("w")], c.get("t"), c.get("b"), zc)


static func all(col) -> Dictionary:
	return {"s": col, "e": col, "n": col, "w": col, "t": col, "b": col}


# =============================================================================================
# L - the pier in front (scene 1: "buttress"): dark front u < 62, lit canyon wall u 62-113,
# 45 deg lit shoulder (0,288)-(113,396)
# =============================================================================================
func _pier_L() -> void:
	var y_flat: float = Y_LE + S_L * (X_L - X_LS)
	var prof := [Vector2(X_W, YD), Vector2(X_L, YD), Vector2(X_L, Y_LE), Vector2(X_LS, y_flat), Vector2(X_W, y_flat)]
	# edges: bottom, canyon wall, shoulder, flat top, west
	prism_front(prof, D_L, D_A, [UNDER, PILLAR, ROOF_L, TOP, NORTH], FRONT, NORTH)


# =============================================================================================
# A - the main mass: front u 113-166.75, lit canyon wall u 166.75-201.55. It is corbelled out
# over the raking beam; under the beam its wall stands back in line with the pier (in shadow).
# =============================================================================================
func _beam_pts() -> Array:
	# scene 1's "strut" (100,700.1)-(201.2,592.4)-(224,608.2)-(100,785.9), on the beam's front plane
	var out: Array = []
	for q in [Vector2(100, 700.1), Vector2(201.2, 592.4), Vector2(224.0, 608.2), Vector2(100, 785.9)]:
		out.append(Vector2(xu(q.x, D_S), vy(q.y, D_S)))
	return out


## height of the beam's upper edge at x
func _beam_top(x: float) -> float:
	var p: Array = _beam_pts()
	return p[0].y + (p[1].y - p[0].y) * (x - p[0].x) / (p[1].x - p[0].x)


func _mass_A() -> void:
	var side_a := [[vy(500.0, 50.9), "#18252d"], [vy(50.0, 50.9), "#17242c"]]
	var prof := [Vector2(X_W, YD), Vector2(X_L, YD), Vector2(X_L, _beam_top(X_L)), Vector2(X_A, _beam_top(X_A)),
		Vector2(X_A, Y_A_TOP), Vector2(X_W, Y_A_TOP)]
	# edges: bottom, wall under the beam (shadow), corbel soffit on the beam, lit canyon wall, top, west
	prism_front(prof, D_A, D_B, [UNDER, FRONT_B, UNDER, side_a, TOP, NORTH], FRONT, NORTH)


# =============================================================================================
# the raking beam under A (scene 1: a flat "strut" card): from the pier up to the tower's
# corner, through A's whole depth, so A really rests on it
# =============================================================================================
func _beam() -> void:
	# edges: upper face (away from the canyon), end face, underside, west end (inside the pier)
	prism_front(_beam_pts(), D_S, D_B, ["#141d24", "#111a20", UNDER, UNDER], STRUT, NORTH)


# =============================================================================================
# B - the tower: front u 201.5-235.6 with the warm up-light under its crown, 45 deg chamfer,
# canyon wall; the upper stage steps out to the north over a corbelled cornice
# =============================================================================================
func _tower_B() -> void:
	var chamf := [[vy(450.0, 53.6), "#1a272e"], [vy(300.0, 53.6), "#19252b"], [vy(64.5, 53.6), "#19252b"],
		[vy(63.5, 53.6), "#181f26"]]
	var plan := [Vector2(X_W, D_B), Vector2(X_BF, D_B), Vector2(X_B, D_BC), Vector2(X_B, D_N), Vector2(X_W, D_N)]
	# edges: south (painted below), chamfer, canyon wall, north, west
	prism_plan(plan, YD, Y_B_STEP, [null, chamf, SIDE_B, NORTH, NORTH], null, UNDER)
	var plan2 := [Vector2(X_W, D_B), Vector2(X_BF, D_B), Vector2(X_B, D_BC), Vector2(X_B, D_N2), Vector2(X_W, D_N2)]
	prism_plan(plan2, Y_B_STEP, Y_B_TOP, [null, chamf, SIDE_B, NORTH, NORTH], TOP, UNDER)
	# cornice on the north face (scene 1: the bump on the silhouette, v 103-142)
	var corn := [Vector2(D_N, vy(142.5, 59.2)), Vector2(D_CORN, vy(133.5, 61.7)), Vector2(D_CORN, Y_B_STEP), Vector2(D_N, Y_B_STEP)]
	prism_side(corn, X_W, X_B, [UNDER, NORTH, TOP, null], NORTH, BUMP)
	# set-back cap
	box(X_W, -17.6, Y_B_TOP, Y_B_TOP + 5.0, D_B + 1.6, D_N2 - 1.6, {"s": FRONT_B, "e": SIDE_B, "n": NORTH, "w": NORTH, "t": TOP})
	_tower_front()


## The tower's south face. Left of u 195 it is plain. Right of it the painting shows the warm
## up-light of the crown above a sill line that falls toward the canyon (v = 15.4 + 1.206 (u - 201.5)),
## between dark fins: scene 1's strips with their sampled ramps, fading out above the frame.
func _tower_front() -> void:
	var z: float = -D_B
	var x0: float = xu(195.0, D_B)
	emit([Vector3(X_W, YD, z), Vector3(x0, YD, z), Vector3(x0, Y_B_TOP, z), Vector3(X_W, Y_B_TOP, z)], Vector3(0, 0, 1), FRONT_B)
	var y_out := 38.0
	var strips := [
		[195.0, 212.6, [[24.0, "#4c4844"], [12.0, "#44403e"], [0.0, "#383a3c"]]],
		[212.6, 217.2, [[30.0, "#1a1d22"], [0.0, "#161e27"]]],                      # fin in shadow
		[217.2, 224.6, [[42.0, "#554c45"], [33.0, "#514843"], [15.0, "#403d3a"], [0.0, "#353a38"]]],
		[224.6, 229.6, [[45.0, "#4b4641"], [30.0, "#3e3e3a"], [12.6, "#343738"], [10.9, "#1a2427"]]],  # notch above v 12
		[229.6, 235.6, [[58.0, "#58534d"], [48.0, "#4f4b42"], [30.0, "#40413c"], [0.0, "#303637"]]],
	]
	for st in strips:
		var xa: float = xu(st[0], D_B)
		var xb: float = xu(st[1], D_B)
		var ya: float = vy(15.4 + 1.206 * (float(st[0]) - 201.5), D_B)
		var yb: float = vy(15.4 + 1.206 * (float(st[1]) - 201.5), D_B)
		var stops: Array = []
		for s in st[2]:
			stops.append([vy(float(s[0]), D_B), s[1]])
		stops.append([y_out, FRONT_B])
		emit([Vector3(xa, YD, z), Vector3(xb, YD, z), Vector3(xb, yb, z), Vector3(xa, ya, z)], Vector3(0, 0, 1), FRONT_B)
		emit([Vector3(xa, ya, z), Vector3(xb, yb, z), Vector3(xb, Y_B_TOP, z), Vector3(xa, Y_B_TOP, z)], Vector3(0, 0, 1), stops)


# =============================================================================================
# D - the base skirt round the tower's foot: front u 235.6-250.55, chamfer, canyon wall
# x = -14.37, and a lit 45 deg weathering on top (scene 1: the small lit facet at v 482-519)
# =============================================================================================
func _base_D() -> void:
	var chamf := [[vy(900.0, 53.7), "#1d2b34"], [vy(800.0, 53.7), "#18262e"], [vy(600.0, 53.7), "#17252c"]]
	var side := [[vy(760.0, 56.5), "#141f27"], [vy(600.0, 56.5), "#131d23"]]
	var zs: float = -D_B
	var zn: float = -D_N
	# south strip, flush with the tower front
	emit([Vector3(X_BF, YD, zs), Vector3(X_DF, YD, zs), Vector3(X_DF, Y_D_OUT, zs), Vector3(X_BF, Y_D_IN, zs)], Vector3(0, 0, 1), FRONT_B)
	# chamfer and canyon wall
	var nc := Vector3(1, 0, 1).normalized()
	emit([Vector3(X_DF, YD, zs), Vector3(X_D, YD, -D_DC), Vector3(X_D, Y_D_OUT, -D_DC), Vector3(X_DF, Y_D_OUT, zs)], nc, chamf)
	emit([Vector3(X_D, YD, -D_DC), Vector3(X_D, YD, zn), Vector3(X_D, Y_D_OUT, zn), Vector3(X_D, Y_D_OUT, -D_DC)], Vector3(1, 0, 0), side)
	# north end
	emit([Vector3(X_D, YD, zn), Vector3(X_B, YD, zn), Vector3(X_B, Y_D_IN, zn), Vector3(X_D, Y_D_OUT, zn)], Vector3(0, 0, -1), NORTH)
	# lit weathering: over the canyon wall and round the chamfer
	emit([Vector3(X_D, Y_D_OUT, -D_DC), Vector3(X_D, Y_D_OUT, zn), Vector3(X_B, Y_D_IN, zn), Vector3(X_B, Y_D_IN, -D_BC)],
		Vector3(1, 1, 0).normalized(), TRI)
	var a := Vector3(X_BF, Y_D_IN, zs)
	var c := Vector3(X_DF, Y_D_OUT, zs)
	var e := Vector3(X_D, Y_D_OUT, -D_DC)
	var f := Vector3(X_B, Y_D_IN, -D_BC)
	var nt: Vector3 = (c - a).cross(f - a).normalized()
	if nt.y < 0.0:
		nt = -nt
	emit([a, c, e, f], nt, TRI)
	emit([Vector3(X_BF, YD, zs), Vector3(X_DF, YD, zs), Vector3(X_D, YD, -D_DC), Vector3(X_D, YD, zn), Vector3(X_B, YD, zn),
		Vector3(X_B, YD, -D_BC)], Vector3.DOWN, UNDER)


# =============================================================================================
# the lit pier at the base's corner, far below (scene 1: the cap at u 251-273, v 865-941)
# =============================================================================================
func _corner_pier() -> void:
	var lit := [[-40.0, "#1f2d36"], [-19.5, "#1f2d36"], [-17.5, "#1c2a33"]]
	var y_top: float = vy(866.0, D_B - 0.3)
	box(-15.0, -14.1, YD, y_top, D_B - 0.3, D_DC + 0.4, {"s": lit, "e": lit, "n": NORTH, "w": NORTH, "t": TRI, "b": UNDER})


# =============================================================================================
# the podium north of the tower: the quay (y 0, the bridge deck's level) and the canyon wall
# x = -14.37 running on north with the building's pilasters and tall lit windows
# =============================================================================================
const PIL_D := [64.6, 71.6, 78.6, 86.4]    # pilasters on the canyon wall: south edge of each, 1.6 m wide
const WALL_ZC := [-66.0, -73.0, -80.0]

func _podium() -> void:
	var side := hz([[vy(760.0, 56.5), "#141f27"], [vy(600.0, 56.5), "#131d23"]])
	var xm: float = X_D - 0.234      # the bridge's slab reaches in to here
	# plan: its north-west corner is cut off parallel to the train viaduct, which passes there.
	# edges: south (against the tower and the base, not built), canyon wall, north, north-west, west
	var plan := [Vector2(X_W, D_N), Vector2(X_D, D_N), Vector2(X_D, D_PN), Vector2(X_WGW, D_PN), Vector2(X_W, 70.0)]
	prism_plan(plan, YD, 0.0, [null, side, hz(NORTH), hz(NORTH), NORTH], null, UNDER, WALL_ZC)
	# top: the bridge deck's paving runs on along the tower's north face to the wing, with the
	# bridge's far kerb; the quay behind the kerb is unlit paving (scene 1's plaza away from the lamps)
	var y := 0.0
	emit([Vector3(X_WG, y, -D_N), Vector3(xm, y, -D_N), Vector3(xm, y, -D_KERB), Vector3(X_WG, y, -D_KERB)], Vector3.UP, DECK_TOP)
	box(X_WG, xm, 0.0, 0.093, D_KERB, D_KERB + 0.2, {"s": KERB, "n": KERB, "t": KERB})
	emit([Vector3(X_W, y, -D_N), Vector3(X_WG, y, -D_N), Vector3(X_WG, y, -(D_KERB + 0.2)), Vector3(xm, y, -(D_KERB + 0.2)),
		Vector3(X_D, y, -(D_KERB + 0.2)), Vector3(X_D, y, -D_PN), Vector3(X_WGW, y, -D_PN), Vector3(X_W, y, -70.0)],
		Vector3.UP, hz(PAVING), WALL_ZC)
	var front := hz([[-19.5, "#1d2b34"], [-14.0, "#18262e"], [-3.4, "#17252c"]])
	for d0 in PIL_D:
		box(X_D, X_D + 0.26, YD, -0.9, d0, d0 + 1.6, {"s": hz(FRONT_B), "e": front, "n": hz(NORTH), "t": hz(TRI), "b": UNDER})


# =============================================================================================
# the north wing: set back behind the quay, hidden behind the tower from scene 1's camera, it
# turns into view as the camera travels north
# =============================================================================================
const WING_PIL_D := [63.5, 70.5, 77.5, 84.5]

func _wing() -> void:
	var wall := hz(SIDE_B)
	# plan: like the podium, cut off parallel to the viaduct. edges: south (against the tower, not
	# built), toward the quay, north, north-west, west. No bottom: it stands on the podium.
	var plan := [Vector2(X_W, D_N), Vector2(X_WG, D_N), Vector2(X_WG, D_WGN), Vector2(X_WGW, D_WGN), Vector2(X_W, 68.0)]
	prism_plan(plan, 0.0, Y_WG, [null, wall, hz(NORTH), hz(NORTH), NORTH], hz(TOP), null, WALL_ZC)
	# set-back attic, the building's stepped silhouette
	var attic := [Vector2(X_W, D_N), Vector2(X_WG - 1.4, D_N), Vector2(X_WG - 1.4, D_WGN - 1.4), Vector2(X_WGW - 0.5, D_WGN - 1.4),
		Vector2(X_W, 66.2)]
	prism_plan(attic, Y_WG, Y_WG + 3.4, [null, wall, hz(NORTH), hz(NORTH), NORTH], hz(TOP), null, WALL_ZC)
	var front := hz("#18252d")
	for d0 in WING_PIL_D:
		box(X_WG, X_WG + 0.35, 0.0, Y_WG, d0, d0 + 1.5, {"s": hz(FRONT_B), "e": front, "n": hz(NORTH), "t": hz(TOP)})


# =============================================================================================
# railing along the quay's canyon edge and round its north end: the bridge railing's design
# (regions/left_bridge.gd: top rail 1.23 m, mid rail 0.79 m, posts every 2.13 m)
# =============================================================================================
func _quay_railing() -> void:
	var rc := all(hz(RAIL))
	var x: float = X_D - 0.13
	var d0 := 62.45
	var d1: float = D_PN - 0.13
	box(x - 0.03, x + 0.03, 1.152, 1.2325, d0, d1, rc)
	box(x - 0.025, x + 0.025, 0.755, 0.83, d0, d1, rc)
	var n: int = int(round((d1 - d0) / 2.13))
	for i in n + 1:
		var d: float = d0 + (d1 - d0) * i / n
		box(x - 0.04, x + 0.04, 0.0, 1.221, d - 0.05, d + 0.05, rc)
	var x1: float = X_WGW + 0.1
	box(x1, x, 1.152, 1.2325, d1 - 0.03, d1 + 0.03, rc)
	box(x1, x, 0.755, 0.83, d1 - 0.025, d1 + 0.025, rc)
	var m: int = int(round((x - x1) / 2.13))
	for i in range(1, m + 1):
		var px: float = x - (x - x1) * i / m
		box(px - 0.05, px + 0.05, 0.0, 1.221, d1 - 0.04, d1 + 0.04, rc)


# =============================================================================================
# windows
# =============================================================================================

# Scene 1's three windows: two narrow panes each, split by dark diagonal bars, measured in concept
# px on the wall's own plane. Section = [quad [tl, tr, br, bl], ramp stops (t: 0 top .. 1 bottom),
# rim left, rim right, sill]. Here each pane column sits on a real frame box.
const WIN_A := [
	[
		[[Vector2(83.3, -10), Vector2(94.8, -10), Vector2(95.0, 93.77), Vector2(83.4, 78.26)],
			[[0.0, "#875836"], [0.25, "#99663e"], [0.5, "#9c6539"], [1.0, "#97643f"]], "#86644b", "#8f6a4d", "#8a6548"],
		[[Vector2(83.8, 87.48), Vector2(95.1, 101.7), Vector2(95.7, 175.06), Vector2(84.1, 162.28)],
			[[0.0, "#a26942"], [0.5, "#a56a3f"], [0.53, "#d08b4d"], [1.0, "#d48e50"]], "#c49a72", "#cf9a64", "#cc9f75"],
	],
	[
		[[Vector2(103.6, -7.2), Vector2(112.2, 7.4), Vector2(112.4, 50.13), Vector2(103.6, 34.09)],
			[[0.0, "#7f563a"], [0.5, "#905e38"], [1.0, "#97663b"]], "#86654c", "#8b6446", "#8c674d"],
		[[Vector2(103.6, 42.13), Vector2(112.9, 58.13), Vector2(113.6, 119.26), Vector2(103.7, 105.25)],
			[[0.0, "#986440"], [0.4, "#a46a3c"], [1.0, "#a06b41"]], "#956f54", "#9e7055", "#8a7063"],
		[[Vector2(103.8, 113.27), Vector2(113.6, 126.48), Vector2(113.9, 196.32), Vector2(103.9, 184.72)],
			[[0.0, "#a66b3c"], [0.46, "#aa6c3e"], [0.49, "#d18b4c"], [1.0, "#d39159"]], "#c39469", "#d6996b", "#cfa27a"],
	],
]

const WIN_B := [
	[
		[[Vector2(113.1, 327.03), Vector2(122.8, 335.08), Vector2(122.8, 393.3), Vector2(113.1, 389.6)],
			[[0.0, "#8a5c38"], [0.12, "#8f5f3a"], [0.16, "#ce8446"], [0.5, "#d18548"], [0.75, "#c37e44"], [1.0, "#b2733d"]], "#b07a4c", "#cd915f", "#ac7c56"],
		[[Vector2(113.1, 397.28), Vector2(122.8, 400.57), Vector2(122.85, 524.35), Vector2(113.1, 527.73)],
			[[0.0, "#5a452a"], [0.025, "#a06a35"], [0.04, "#c78447"], [0.3, "#d5904a"], [0.5, "#dd914e"], [1.0, "#d48d4a"]], "#dc9c62", "#e3a46e", "#c09670"],
	],
	[
		[[Vector2(131.4, 342.8), Vector2(140.2, 349.5), Vector2(140.4, 400.76), Vector2(131.4, 397.32)],
			[[0.0, "#895c3b"], [0.12, "#8f603d"], [0.17, "#ca8548"], [0.5, "#cc8b4b"], [0.62, "#b8793f"], [1.0, "#ab7240"]], "#b88858", "#c39064", "#a87c56"],
		[[Vector2(131.45, 405.17), Vector2(140.7, 408.06), Vector2(140.55, 518.4), Vector2(131.5, 521.19)],
			[[0.0, "#6e5747"], [0.03, "#835c42"], [0.045, "#b47e55"], [0.06, "#c88750"], [0.3, "#d09151"], [0.5, "#d69154"], [1.0, "#d29054"]], "#d6a773", "#d1a26e", "#c39a72"],
	],
]

const WIN_C := [
	[
		[[Vector2(201.9, 737.9), Vector2(210.35, 719.2), Vector2(210.4, 787.66), Vector2(202.0, 809.17)],
			[[0.0, "#936542"], [0.3, "#a06a3f"], [1.0, "#9e6741"]], "#9b7a5b", "#9d7154", "#8f6e52"],
		[[Vector2(202.1, 820.13), Vector2(210.35, 797.94), Vector2(210.5, 887.07), Vector2(202.4, 914.44)],
			[[0.0, "#9c6a43"], [0.37, "#a7704a"], [0.40, "#cd8f50"], [1.0, "#d39359"]], "#937251", "#a9815e", "#cda280"],
	],
	[
		[[Vector2(217.4, 702.5), Vector2(223.7, 689.5), Vector2(223.2, 760.72), Vector2(217.45, 774.86)],
			[[0.0, "#825836"], [0.4, "#8f5f39"], [0.7, "#a76e42"], [1.0, "#a46e45"]], "#a67554", "", "#916f54"],
		[[Vector2(217.4, 786.67), Vector2(223.8, 768.94), Vector2(222.6, 850.72), Vector2(217.45, 868.34)],
			[[0.0, "#966640"], [0.4, "#a26a3e"], [0.7, "#b87b4b"], [1.0, "#c28958"]], "#ae815a", "", "#bb9777"],
	],
]


func _windows() -> void:
	# scene 1's windows, on the walls they belong to (frame widths left, right, top, bottom in px)
	_px_window(WIN_A, D_A, 0.06, Vector4(1.5, 2.0, 1.2, 2.0))
	_px_window(WIN_B, D_A, 0.30, Vector4(1.6, 2.2, 1.2, 2.0))   # a shallow bay beside the pier, as painted
	_px_window(WIN_C, D_B, 0.06, Vector4(1.0, 1.2, 1.0, 1.5))
	# the same window on the faces scene 1 never saw
	var e := Vector3(1, 0, 0)
	var north := Vector3(0, 0, -1)
	var r_e := Vector3(0, 0, -1)    # "right" on a wall facing east, seen from the canyon
	var r_n := Vector3(-1, 0, 0)    # ... on a wall facing north
	# canyon wall of the podium, below the quay
	for d in [75.4, 82.5]:
		_tall_window(Vector3(X_D, -15.5, -d), r_e, e, 2.0, 9.5, true)
	# north wing, toward the quay
	for d in [66.8, 80.8]:
		_tall_window(Vector3(X_WG, 3.2, -d), r_e, e, 2.0, 9.4, true)
	# the tower's north face: over the quay, and high on the upper stage
	_tall_window(Vector3(-17.2, 3.4, -D_N), r_n, north, 2.0, 8.6, false)
	_tall_window(Vector3(-19.0, 31.0, -D_N2), r_n, north, 2.0, 11.0, false)
	_tall_window(Vector3(-27.0, 31.0, -D_N2), r_n, north, 2.0, 11.0, false)
	# pilasters on the tower's north face above the wing (clear of the quay walk)
	for x in [-24.0, -33.0, -42.0, -51.0]:
		box(x - 1.5, x, Y_WG, vy(142.5, 59.2) - 0.6, D_N, D_N + 0.3, {"e": "#111a20", "n": "#121b22", "w": NORTH, "t": TOP, "b": UNDER})


## One of scene 1's px windows on the south face at depth d_wall: a frame box `proud` m deep
## under each pane column, the panes with their ramps, rims and sills on its front.
func _px_window(columns: Array, d_wall: float, proud: float, grow: Vector4) -> void:
	var d: float = d_wall - proud
	for col in columns:
		var first: Array = col[0][0]
		var last: Array = col[col.size() - 1][0]
		var hull := [first[0] + Vector2(-grow.x, -grow.z), first[1] + Vector2(grow.y, -grow.z),
			last[2] + Vector2(grow.y, grow.w), last[3] + Vector2(-grow.x, grow.w)]
		var prof: Array = []
		for q in hull:
			prof.append(Vector2(xu(q.x, d), vy(q.y, d)))
		prism_front(prof, d, d_wall, [FRONT, FRONT, FRONT, FRONT], WIN_FRAME, null)
		for sec in col:
			_pane(sec[0], d - 0.012, sec[1], sec[2], sec[3], sec[4])


func _pane(quad: Array, d: float, stops: Array, rim_l: String, rim_r: String, sill: String) -> void:
	var tl: Vector2 = quad[0]
	var tr: Vector2 = quad[1]
	var br: Vector2 = quad[2]
	var bl: Vector2 = quad[3]
	var ts: Array = [0.0]
	for st in stops:
		if float(st[0]) > ts[ts.size() - 1] + 1e-4 and float(st[0]) < 1.0:
			ts.append(float(st[0]))
	ts.append(1.0)
	for i in range(ts.size() - 1):
		var a0: Vector2 = tl.lerp(bl, ts[i])
		var b0: Vector2 = tr.lerp(br, ts[i])
		var a1: Vector2 = tl.lerp(bl, ts[i + 1])
		var b1: Vector2 = tr.lerp(br, ts[i + 1])
		_grad_quad([B.P(a0.x, a0.y, d), B.P(b0.x, b0.y, d), B.P(b1.x, b1.y, d), B.P(a1.x, a1.y, d)],
			_tramp(stops, ts[i]), _tramp(stops, ts[i + 1]), Vector3(0, 0, 1))
	var dr: float = d - 0.006
	var ox := Vector2(1.0, 0.0)
	if rim_l != "":
		_px_quad([tl, tl + ox, bl + ox, bl], dr, rim_l)
	if rim_r != "":
		_px_quad([tr - ox, tr, br, br - ox], dr, rim_r)
	if sill != "":
		var ed: Vector2 = (br - bl).normalized()
		var nin := Vector2(ed.y, -ed.x) * 1.4
		_px_quad([bl + nin, br + nin, br, bl], dr - 0.003, sill)


static func _tramp(stops: Array, t: float) -> Color:
	if t <= float(stops[0][0]):
		return Color(String(stops[0][1]))
	for i in range(1, stops.size()):
		if t <= float(stops[i][0]):
			var k: float = (t - float(stops[i - 1][0])) / maxf(float(stops[i][0]) - float(stops[i - 1][0]), 1e-6)
			return Color(String(stops[i - 1][1])).lerp(Color(String(stops[i][1])), k)
	return Color(String(stops[stops.size() - 1][1]))


## Quad p0 p1 (top edge, color c_top) p2 p3 (bottom edge, color c_bot), un-fogged per vertex.
func _grad_quad(p: Array, c_top: Color, c_bot: Color, n: Vector3) -> void:
	var p0: Vector3 = p[0]
	var p1: Vector3 = p[1]
	var shade := func(q: Vector3, _n: Vector3) -> Color:
		var top: bool = q.distance_squared_to(p0) < 1e-9 or q.distance_squared_to(p1) < 1e-9
		return B.unfog(c_top if top else c_bot, ref(q))
	b.quad(p[0], p[1], p[2], p[3], shade, n)


func _px_quad(px: Array, d: float, color: String) -> void:
	b.quad(B.P(px[0].x, px[0].y, d), B.P(px[1].x, px[1].y, d), B.P(px[2].x, px[2].y, d), B.P(px[3].x, px[3].y, d),
		sh(color), Vector3(0, 0, 1))


## The building's window on any wall: origin o = its lower left corner seen from outside, r =
## "right" along the wall, n = the wall's outward normal. A dark frame box 0.1 m proud carries
## two narrow panes, each split by a diagonal bar, lit like scene 1's (dim above the bar, bright
## amber below, brightest at the foot). hazed = the wall stands north of the tower.
func _tall_window(o: Vector3, r: Vector3, n: Vector3, w: float, h: float, hazed: bool) -> void:
	var up := Vector3.UP
	var proud := 0.10
	var m := 0.14
	var fr := func(a: float, y: float, k: float) -> Vector3: return o + r * a + up * y + n * k
	var cf = hz(WIN_FRAME) if hazed else WIN_FRAME
	var cs = hz(FRONT_B) if hazed else FRONT_B
	# frame box: front and four sides
	var q := [fr.call(-m, -m, proud), fr.call(w + m, -m, proud), fr.call(w + m, h + m, proud), fr.call(-m, h + m, proud)]
	var k := [fr.call(-m, -m, 0.0), fr.call(w + m, -m, 0.0), fr.call(w + m, h + m, 0.0), fr.call(-m, h + m, 0.0)]
	b.quad(q[0], q[1], q[2], q[3], sh(cf), n)
	b.quad(k[0], k[1], q[1], q[0], sh(cs), Vector3.DOWN)
	b.quad(k[3], k[2], q[2], q[3], sh(cs), Vector3.UP)
	b.quad(k[0], k[3], q[3], q[0], sh(cs), -r)
	b.quad(k[1], k[2], q[2], q[1], sh(cs), r)
	# panes: [a0, a1, split height at a0, split height at a1]
	var pw: float = w * 0.41
	var slant: float = pw * 1.25
	var gap := 0.16
	var cols := [[0.0, pw, h * 0.47, h * 0.47 - slant], [w - pw, w, h * 0.60, h * 0.60 - slant]]
	var kp: float = proud + 0.012
	for c in cols:
		var a0: float = c[0]
		var a1: float = c[1]
		_lit_quad([fr.call(a0, h, kp), fr.call(a1, h, kp), fr.call(a1, c[3] + gap, kp), fr.call(a0, c[2] + gap, kp)],
			"#875836", "#99663e", n, hazed)
		var ym0: float = c[2] * 0.48
		var ym1: float = c[3] * 0.48
		_lit_quad([fr.call(a0, c[2], kp), fr.call(a1, c[3], kp), fr.call(a1, ym1, kp), fr.call(a0, ym0, kp)],
			"#a26942", "#a56a3f", n, hazed)
		_lit_quad([fr.call(a0, ym0, kp), fr.call(a1, ym1, kp), fr.call(a1, 0.0, kp), fr.call(a0, 0.0, kp)],
			"#d08b4d", "#d48e50", n, hazed)


func _lit_quad(p: Array, c_top: String, c_bot: String, n: Vector3, hazed: bool) -> void:
	var ct := Color(c_top)
	var cb := Color(c_bot)
	if hazed:
		var k: float = clampf((-(p[0] as Vector3).z - 59.0) / 75.0, 0.0, 0.42) * 0.6
		ct = ct.lerp(Color(HAZE), k)
		cb = cb.lerp(Color(HAZE), k)
	_grad_quad(p, ct, cb, n)
