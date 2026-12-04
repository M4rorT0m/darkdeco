extends RefCounted
## VALMONT, part "works": the industrial dressing of the ROOT (ground_y() .. entry_y()), the
## machinery under the party (think Metropolis): heavy, dark, working. Closed solids standing on
## the root's four faces (base.gd's trunk, buttresses and corner blocks are not touched), at most
## 4 m proud; two named add-ons reach further: the service dock on the east face (9 m) and the two
## exhaust stacks off the north face (9.5 m).
##
## FORM (all giant and blunt: no thin pipes, no stairs, no rails, no bolts)
##   ducts     square ducts with chamfered fronts (half octagons in plan), 3.5-4.5 m wide, in
##             bundles of different heights like organ pipes, with broad two-step collars every
##             ~40 m and blunt heads: a stepped cap, an elbow turning into the wall, or a louvred
##             head (two dark slots)
##   manifold  one deep plain band per face (8 m tall, 4 m proud) the bundles stand on
##   fan drums round housings (r 8.5-11 m) on a stepped square plate, a heavy ring, eight broad
##             swept blades round a hub: the building's deco fans and sunbursts, as machines
##   louvres   recessed panels (16-20 m x 30-40 m) in a two-step frame, filled with deep slats
##   tanks     ribbed boiler drums (half octagons, 16 m wide) hung on stepped brackets
##   dock      EAST face at L1 (layer_y(0)): a slab on a stepped corbel, a solid parapet on its
##             three open edges (joined corners, joined to the wall), a lift door in a stepped
##             surround, one service lamp (Plan.WORKS_DOCK, WORKS_DOCK_LAMP)
##   stacks    NORTH: two blunt exhaust stacks standing off the face, tied back to it, rising to
##             entry_y() + 20 (no smoke)
## COMPOSITION, one big arrangement per face (s runs along the face, see fp()):
##   south  symmetric: a great GLOWING fan drum on the axis flanked by two duct bundles standing
##          on the manifold, a dark louvre under the manifold, a ribbed boiler below; a tall duct
##          in each side bay. The top 40 m between x -26 and 26 stay clear (the doorstep).
##   east   symmetric about the dock: a GLOWING louvre over the dock, a bundle of four ducts on
##          each side, the manifold below, two dark fan drums and a louvre under it
##   north  the two stacks framing a GLOWING fan drum, a tie band, two dark louvres
##   west   weighted: a five-pipe organ on the south half, a fan drum over a GLOWING louvre on
##          the north half, a boiler under the manifold
##   Below y -170 it thins out into a few long plain duct runs down to the ground.
## COLOUR AND LIGHT: the plan's stone through Plan.stone_col (fronts PIER, sides the face's wall
##   colour, up / down DEEP), thin lighter strips on the ducts' big vertical edges. Light: two
##   glowing drums and two glowing louvres (a dim furnace glow, brighter low, at most Plan.LIT,
##   warming the slats, blades and reveals: _inner_k, plus a short Light.area spill out of the
##   opening) and the dock lamp (tower/paint.gd point; it lights the door, surround, parapet and
##   the floor through an additive spill grid).
## Axes: x east, d north (world z = -d), y up. Face frame: f 0 north, 1 south, 2 east, 3 west;
## s along the face (x on N / S, d on E / W), o out from the root's face, y up.

const Plan = preload("res://valmont/plan.gd")
const Solid = preload("res://valmont/solid.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")

const NORTH := 0
const SOUTH := 1
const EAST := 2
const WEST := 3
const IN := -0.3             ## how far a solid reaches back into the wall (its back is not drawn)
const WALLC := Color(0, 0, 0, 0)     ## shade sentinel: the wall colour of the face (Plan.wall_base)
const FINE := 2.5            ## cell size of faces near a light (the falloff must show)
const EDGE_W := 0.5          ## the lighter strips on the ducts' front edges ...
const EDGE_MIX := 0.22       ## ... and how far they lean toward Plan.EDGE (quieter than Solid's)
const LIGHT_FOG := 0.55

const SLAT := Color("#162126")
const BLADE := Color("#1b282e")
const DOOR := Color("#1a2326")
const CAP := Color("#3f555c")
const FURNACE_LO := Color("#9a6238")   ## the glow behind a louvre / fan, at its foot ...
const FURNACE_HI := Color("#5a3a26")   ## ... and at its top (never hot)
const LAMP_HOT := Color("#ffd99a")

var b
var YF := 80.0
var Y0 := 0.0                ## layer_y(0): L1, the dock's floor
var G := -450.0
var srcs: Array = []         ## Light.area spills out of the glowing openings
var lamps: Array = []        ## tower/paint.gd sources: the dock lamp
var inner: Array = []        ## the glowing openings, for _inner_k
var hot: Array = []          ## [centre, radius]: faces near these are cut fine


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	YF = Plan.entry_y()
	Y0 = Plan.layer_y(Plan.DOCK_LAYER)
	G = Plan.ground_y()
	_lights()
	_south()
	_east()
	_north()
	_west()
	_dock()
	b.fog = 1.0


# =====================================================================================
# face frame
# =====================================================================================

const HALF := 56.0           ## = Plan.FP_ROOT (square)


static func fp(f: int, s: float, o: float, y: float) -> Vector3:
	match f:
		NORTH: return Vector3(s, y, -(HALF + o))
		SOUTH: return Vector3(s, y, HALF + o)
		EAST: return Vector3(HALF + o, y, -s)
	return Vector3(-HALF - o, y, -s)


static func sdir(f: int) -> Vector3:
	return Vector3(1, 0, 0) if f <= 1 else Vector3(0, 0, -1)


static func odir(f: int) -> Vector3:
	match f:
		NORTH: return Kit.N_NORTH
		SOUTH: return Kit.N_SOUTH
		EAST: return Kit.N_EAST
	return Kit.N_WEST


# =====================================================================================
# light
# =====================================================================================

## Registers the glows (drums and louvres call _glow) and the dock lamp before anything is built,
## so every face is shaded with all of them.
func _lights() -> void:
	srcs.clear()
	lamps.clear()
	inner.clear()
	hot.clear()
	var L: Vector3 = Plan.WORKS_DOCK_LAMP
	var bulb := Vector3(L.x, Y0 + L.y, -L.z)
	var lp := Paint.point(bulb, 13.0, 1.5, Plan.LIT, 0.3)
	lp.up = 0.35
	lp.d0 = 2.2
	lamps.append(lp)
	hot.append([bulb, 15.0])
	for g in GLOWS:
		var f: int = g[0]
		if g[1] == "drum":
			var sc: float = g[2]
			var yc: float = _gy(g[3])
			var r: float = g[4]
			var ri := r - RING_W
			inner.append({"f": f, "round": true, "sc": sc, "yc": yc, "r": ri, "o1": RING_O1, "g": float(g[5])})
			srcs.append(Light.area(fp(f, sc, RING_O1, yc), odir(f), sdir(f) * ri * 0.7, Vector3(0, ri * 0.7, 0), 0.35 * float(g[5]), 4.0))
			hot.append([fp(f, sc, 1.0, yc), r + 9.0])
		else:
			var s0: float = g[2]
			var s1: float = g[3]
			var y0: float = _gy(g[4])
			var y1: float = _gy(g[5])
			var a0 := s0 + LV_FW
			var a1 := s1 - LV_FW
			var c0 := y0 + LV_FW
			var c1 := y1 - LV_FW
			inner.append({"f": f, "round": false, "s0": a0, "s1": a1, "y0": c0, "y1": c1, "o1": LV_OD, "g": float(g[6])})
			srcs.append(Light.area(fp(f, (a0 + a1) * 0.5, LV_OD, (c0 + c1) * 0.5), odir(f), sdir(f) * (a1 - a0) * 0.5, Vector3(0, (c1 - c0) * 0.5, 0), 0.3 * float(g[6]), 4.0, Vector2(1.0, 1.0)))
			hot.append([fp(f, (s0 + s1) * 0.5, 1.0, (y0 + y1) * 0.5), maxf(s1 - s0, y1 - y0) * 0.5 + 8.0])


## A height in the composition tables: relative to entry_y() (the tables are drawn for the
## default stack, L1 = 0, L2 = 80, and keep their distance below L2 when the gap changes).
func _gy(v: float) -> float:
	return YF - 80.0 + v


func _sh(base: Color, gain := 1.0) -> Callable:
	return Callable(self, "_shade").bind(base, gain)


func _shade(p: Vector3, n: Vector3, base: Color, gain: float) -> Color:
	var bc := Plan.wall_base(n) if base.a < 0.5 else base
	var c := Plan.stone_col(bc, p, n)
	return _light(c, p, n, gain)


func _light(c: Color, p: Vector3, n: Vector3, gain := 1.0) -> Color:
	if gain <= 0.0:
		return c
	if not srcs.is_empty():
		c = Light.lit(c, p, n, srcs, gain)
	var k := _inner_k(p, n)
	if k > 0.0:
		c = Light.add(c, k * gain, Plan.LIT)
	return _lamp(c, p, n, gain)


func _edge_shade(p: Vector3, n: Vector3) -> Color:
	return _light(Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, EDGE_MIX), p, n)


func _lamp(c: Color, p: Vector3, n: Vector3, gain: float) -> Color:
	var w := Paint.warm(lamps, p, n)
	if w.r + w.g + w.b < 1e-5:
		return c
	var l := c.srgb_to_linear()
	var o := Color(minf(l.r + w.r * gain, 1.0), minf(l.g + w.g * gain, 1.0), minf(l.b + w.b * gain, 1.0)).linear_to_srgb()
	o.a = c.a
	return o


## The furnace light INSIDE a glowing opening (behind the slats / blades): warmest deep in and
## low down; undersides take it fully, the reveals most, tops less, faces looking out little.
func _inner_k(p: Vector3, n: Vector3) -> float:
	var k := 0.0
	for g: Dictionary in inner:
		var f: int = g["f"]
		var rel := p - fp(f, 0.0, 0.0, 0.0)
		var o := rel.dot(odir(f))
		var o1: float = g["o1"]
		if o > o1 + 0.03 or o < -0.5:
			continue
		var s := rel.dot(sdir(f))
		var low := 1.0
		if g["round"]:
			var r: float = g["r"]
			if Vector2(s - float(g["sc"]), p.y - float(g["yc"])).length() > r + 0.06:
				continue
			low = 1.0 - 0.45 * clampf((p.y - (float(g["yc"]) - r)) / (2.0 * r), 0.0, 1.0)
		else:
			if s < float(g["s0"]) - 0.06 or s > float(g["s1"]) + 0.06 or p.y < float(g["y0"]) - 0.06 or p.y > float(g["y1"]) + 0.06:
				continue
			low = 1.0 - 0.5 * clampf((p.y - float(g["y0"])) / (float(g["y1"]) - float(g["y0"])), 0.0, 1.0)
		var fac := 0.8
		if n.dot(odir(f)) > 0.5:
			fac = 0.1
		elif n.y < -0.5:
			fac = 1.0
		elif n.y > 0.5:
			fac = 0.4
		k += float(g["g"]) * 0.75 * (1.0 - 0.55 * clampf(o / o1, 0.0, 1.0)) * low * fac
	return k


func _furnace_col(p: Vector3, _n: Vector3, y0: float, y1: float) -> Color:
	var t := clampf((p.y - y0) / maxf(y1 - y0, 0.1), 0.0, 1.0)
	return FURNACE_LO.lerp(FURNACE_HI, pow(t, 0.8))


# =====================================================================================
# primitives in the face frame
# =====================================================================================

static func _cuts(a0: float, a1: float, step: float) -> Array:
	var lo := minf(a0, a1)
	var hi := maxf(a0, a1)
	var out: Array = [lo]
	var g := ceilf(lo / step + 1e-4) * step
	while g < hi - 1e-4:
		out.append(g)
		g += step
	out.append(hi)
	return out


func _hot(lo: Vector3, hi: Vector3) -> bool:
	for h in hot:
		var c: Vector3 = h[0]
		var q := Vector3(clampf(c.x, lo.x, hi.x), clampf(c.y, lo.y, hi.y), clampf(c.z, lo.z, hi.z))
		if q.distance_to(c) < float(h[1]):
			return true
	return false


## Fractions 0..1 along a side of length l: only the ends, or cells of FINE; plus the fractions
## where the side crosses a stop of the stone gradient (dy: the side's rise, y0 its start).
func _fr(l: float, fine: bool, y0: float, dy: float) -> Array:
	var out: Array = [0.0, 1.0]
	if fine and l > FINE:
		out = []
		for c in _cuts(0.0, l, FINE):
			out.append(float(c) / l)
	if absf(dy) > 0.01:
		for st in Plan.stone_lift():
			var t := (float(st[0]) - y0) / dy
			if t > 0.01 and t < 0.99:
				out.append(t)
	out.sort()
	var res: Array = []
	for t in out:
		if res.is_empty() or float(t) - float(res[res.size() - 1]) > 0.004:
			res.append(t)
	if float(res[res.size() - 1]) < 0.999:
		res.append(1.0)
	else:
		res[res.size() - 1] = 1.0
	return res


## A parallelogram p0 + du * [0..1] + dv * [0..1], cut fine near the lights and at the stops.
func _pgram(p0: Vector3, du: Vector3, dv: Vector3, shade, n: Vector3) -> void:
	var lo := p0
	var hi := p0
	for q in [p0 + du, p0 + dv, p0 + du + dv]:
		lo = Vector3(minf(lo.x, q.x), minf(lo.y, q.y), minf(lo.z, q.z))
		hi = Vector3(maxf(hi.x, q.x), maxf(hi.y, q.y), maxf(hi.z, q.z))
	var fine := _hot(lo, hi)
	var cu := _fr(du.length(), fine, p0.y, du.y)
	var cv := _fr(dv.length(), fine, p0.y, dv.y)
	for i in cu.size() - 1:
		for j in cv.size() - 1:
			var u0: float = cu[i]
			var u1: float = cu[i + 1]
			var v0: float = cv[j]
			var v1: float = cv[j + 1]
			b.quad(p0 + du * u0 + dv * v0, p0 + du * u1 + dv * v0, p0 + du * u1 + dv * v1, p0 + du * u0 + dv * v1, shade, n)


static func _area(pts: Array) -> float:
	var a := 0.0
	for i in pts.size():
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[(i + 1) % pts.size()]
		a += p0.x * p1.y - p1.x * p0.y
	return a * 0.5


## A vertical prism of the plan polygon pts (s, o) from y0 to y1. Sides lying in the wall
## (o <= IN) are skipped; the side looking straight out takes `front`, the others `side` (WALLC:
## the face's wall colour). Caps are DEEP. edges: lighter strips on the front's two edges.
func _vprism(f: int, pts: Array, y0: float, y1: float, front: Color, side := WALLC, top := true, bottom := true, edges := false) -> void:
	var n := pts.size()
	var ar := _area(pts)
	for i in n:
		var a: Vector2 = pts[i]
		var c: Vector2 = pts[(i + 1) % n]
		if a.y <= IN + 0.01 and c.y <= IN + 0.01:
			continue
		var dv := c - a
		if dv.length() < 1e-4:
			continue
		var n2 := (Vector2(dv.y, -dv.x) if ar > 0.0 else Vector2(-dv.y, dv.x)).normalized()
		var nw := (sdir(f) * n2.x + odir(f) * n2.y).normalized()
		var base := front if n2.y > 0.9 else side
		var pa := fp(f, a.x, a.y, y0)
		_pgram(pa, fp(f, c.x, c.y, y0) - pa, Vector3(0, y1 - y0, 0), _sh(base), nw)
		if edges and n2.y > 0.9 and dv.length() > 2.5 * EDGE_W:
			var dd := dv.normalized() * EDGE_W
			var es := Callable(self, "_edge_shade")
			for q in [[a, dd], [c - dd, dd]]:
				var qa: Vector2 = q[0]
				var qd: Vector2 = q[1]
				var e0 := fp(f, qa.x, qa.y + 0.04, y0)
				_pgram(e0, fp(f, qa.x + qd.x, qa.y + 0.04, y0) - e0, Vector3(0, y1 - y0, 0), es, nw)
	if top:
		_cap(f, pts, y1, Kit.N_UP)
	if bottom:
		_cap(f, pts, y0, Kit.N_DOWN)


func _cap(f: int, pts: Array, y: float, n: Vector3) -> void:
	var arr := PackedVector3Array()
	for p: Vector2 in pts:
		arr.append(fp(f, p.x, p.y, y))
	b.poly(arr, _sh(Plan.DEEP), n)


func _box(f: int, s0: float, s1: float, o0: float, o1: float, y0: float, y1: float, front: Color, side := WALLC, top := true, bottom := true, edges := false) -> void:
	_vprism(f, [Vector2(s0, o0), Vector2(s1, o0), Vector2(s1, o1), Vector2(s0, o1)], y0, y1, front, side, top, bottom, edges)


## The plan of a duct: a box s0..s1, o0..o1 with its front corners chamfered (and the back ones
## too when it stands free of the wall).
static func _oct_pts(s0: float, s1: float, o0: float, o1: float, ch: float) -> Array:
	var c := minf(s1 - s0, o1 - o0) * ch
	if o0 <= IN + 0.01:
		return [Vector2(s0, o0), Vector2(s1, o0), Vector2(s1, o1 - c), Vector2(s1 - c, o1), Vector2(s0 + c, o1), Vector2(s0, o1 - c)]
	return [Vector2(s0 + c, o0), Vector2(s1 - c, o0), Vector2(s1, o0 + c), Vector2(s1, o1 - c), Vector2(s1 - c, o1), Vector2(s0 + c, o1), Vector2(s0, o1 - c), Vector2(s0, o0 + c)]


func _oct(f: int, s0: float, s1: float, o0: float, o1: float, y0: float, y1: float, front: Color, top := true, bottom := true, edges := false, ch := 0.28) -> void:
	_vprism(f, _oct_pts(s0, s1, o0, o1, ch), y0, y1, front, WALLC, top, bottom, edges)


## A profile polygon pts (o, y) extruded along s from s0 to s1 (corbels, elbows): sides on the
## wall skipped, the end caps in the face's wall colour.
func _sprism(f: int, pts: Array, s0: float, s1: float, front: Color) -> void:
	var n := pts.size()
	var ar := _area(pts)
	for i in n:
		var a: Vector2 = pts[i]
		var c: Vector2 = pts[(i + 1) % n]
		if a.x <= IN + 0.01 and c.x <= IN + 0.01:
			continue
		var dv := c - a
		if dv.length() < 1e-4:
			continue
		var n2 := (Vector2(dv.y, -dv.x) if ar > 0.0 else Vector2(-dv.y, dv.x)).normalized()
		var nw := (odir(f) * n2.x + Vector3.UP * n2.y).normalized()
		var base := front if n2.x > 0.9 else WALLC
		var pa := fp(f, s0, a.x, a.y)
		_pgram(pa, sdir(f) * (s1 - s0), fp(f, s0, c.x, c.y) - pa, _sh(base), nw)
	for e in [[s0, -1.0], [s1, 1.0]]:
		var arr := PackedVector3Array()
		for p: Vector2 in pts:
			arr.append(fp(f, float(e[0]), p.x, p.y))
		b.poly(arr, _sh(WALLC), sdir(f) * float(e[1]))


## A prism of the polygon pts (s, y) in the face plane, from o0 to o1 (blades, hubs): the front
## cap at o1, the sides; no back (it stands on something).
func _fprism(f: int, pts: Array, o0: float, o1: float, front: Color, side := WALLC) -> void:
	var n := pts.size()
	var ar := _area(pts)
	for i in n:
		var a: Vector2 = pts[i]
		var c: Vector2 = pts[(i + 1) % n]
		var dv := c - a
		if dv.length() < 1e-4:
			continue
		var n2 := (Vector2(dv.y, -dv.x) if ar > 0.0 else Vector2(-dv.y, dv.x)).normalized()
		var nw := (sdir(f) * n2.x + Vector3.UP * n2.y).normalized()
		var pa := fp(f, a.x, o0, a.y)
		_pgram(pa, fp(f, c.x, o0, c.y) - pa, odir(f) * (o1 - o0), _sh(side), nw)
	var arr := PackedVector3Array()
	for p: Vector2 in pts:
		arr.append(fp(f, p.x, o1, p.y))
	b.poly(arr, _sh(front), odir(f))


# =====================================================================================
# the vocabulary
# =====================================================================================

const DUCT_DP := 3.2         ## how far a duct stands out
const LOW_BAND := -170.0     ## the lower manifold's top (table height): the work zone's floor
const COLLAR := [0.6, 2.6, 0.3, 1.1]   ## lower step [grow, height], upper step [grow, height]
const HEAD_BLUNT := 0
const HEAD_ELBOW := 1
const HEAD_LOUVRE := 2


## A duct s0..s1 from y0 to y1: collars every `pitch`, a head. foot: a stepped corbel under it
## (when it does not stand on the ground or on a band).
func _duct(f: int, s0: float, s1: float, y0: float, y1: float, head: int, foot := false, pitch := 42.0, dp := DUCT_DP) -> void:
	var on_ground := y0 <= G + 0.01
	_oct(f, s0, s1, IN, dp, y0, y1, Plan.PIER, head != HEAD_ELBOW and head != HEAD_BLUNT and head != HEAD_LOUVRE, not on_ground and not foot, true)
	var y := y0 + pitch * 0.55
	while y < y1 - 14.0:
		_collar(f, s0, s1, dp, y)
		y += pitch
	if foot:
		_foot(f, s0, s1, dp, y0)
	match head:
		HEAD_ELBOW:
			_collar(f, s0, s1, dp, y1 - 5.0)
			var h := (s1 - s0) * 1.15
			_sprism(f, [Vector2(IN, y1), Vector2(dp, y1), Vector2(dp, y1 + h * 0.3), Vector2(dp * 0.3, y1 + h), Vector2(IN, y1 + h)], s0, s1, Plan.PIER)
		HEAD_LOUVRE:
			_oct(f, s0 - 0.7, s1 + 0.7, IN, dp + 0.7, y1, y1 + 6.0, Plan.PIER, true, true)
			_oct(f, s0 - 0.3, s1 + 0.3, IN, dp + 0.3, y1 + 6.0, y1 + 7.2, Plan.PIER, true, false)
			for k in 2:
				var ys := y1 + 1.4 + float(k) * 2.2
				var e0 := fp(f, s0 - 0.1, dp + 0.73, ys)
				_pgram(e0, sdir(f) * (s1 - s0 + 0.2), Vector3(0, 0.9, 0), Plan.DEEP, odir(f))
		_:
			_oct(f, s0 - 0.8, s1 + 0.8, IN, dp + 0.8, y1, y1 + 3.5, Plan.PIER, true, true)
			_oct(f, s0 - 0.3, s1 + 0.3, IN, dp + 0.35, y1 + 3.5, y1 + 4.8, Plan.PIER, true, false)


func _collar(f: int, s0: float, s1: float, dp: float, y: float) -> void:
	var g0: float = COLLAR[0]
	var g1: float = COLLAR[2]
	_oct(f, s0 - g0, s1 + g0, IN, dp + g0, y, y + float(COLLAR[1]), Plan.PIER)
	_oct(f, s0 - g1, s1 + g1, IN, dp + g1, y + float(COLLAR[1]), y + float(COLLAR[1]) + float(COLLAR[3]), Plan.PIER)


## A stepped corbel under something standing out dp from the wall, its top at y0.
func _foot(f: int, s0: float, s1: float, dp: float, y0: float) -> void:
	_sprism(f, [Vector2(IN, y0), Vector2(dp, y0), Vector2(dp, y0 - 1.6), Vector2(dp * 0.62, y0 - 1.6), Vector2(dp * 0.62, y0 - 3.8),
		Vector2(dp * 0.3, y0 - 3.8), Vector2(dp * 0.3, y0 - 6.2), Vector2(IN, y0 - 6.2)], s0, s1, Plan.PIER)


## The manifold: a deep plain band with a stepped soffit.
func _band(f: int, s0: float, s1: float, y0: float, y1: float) -> void:
	_box(f, s0, s1, IN, 4.0, y0 + 1.6, y1, Plan.PIER, WALLC, true, true)
	_box(f, s0 + 0.01, s1 - 0.01, IN, 3.3, y0, y0 + 1.6, Plan.PIER, WALLC, false, true)


## A ribbed boiler drum s0..s1, y0..y1, hung on a stepped bracket, a stepped blunt top.
func _tank(f: int, s0: float, s1: float, y0: float, y1: float) -> void:
	var dp := 3.4
	_oct(f, s0, s1, IN, dp, y0, y1, Plan.PIER, true, false, false, 0.38)
	var y := y0 + 9.0
	while y < y1 - 8.0:
		_oct(f, s0 - 0.6, s1 + 0.6, IN, dp + 0.6, y, y + 2.4, Plan.PIER, true, true, false, 0.38)
		y += 17.0
	_oct(f, s0 + 1.5, s1 - 1.5, IN, dp - 0.6, y1, y1 + 2.2, Plan.PIER, true, false, false, 0.38)
	_oct(f, s0 - 0.6, s1 + 0.6, IN, dp + 0.6, y0 - 1.4, y0, Plan.PIER, true, true, false, 0.38)
	for sc in [s0 + 2.5, s1 - 2.5]:
		_foot(f, sc - 1.6, sc + 1.6, dp + 0.6, y0 - 1.4)


const RING_W := 1.7          ## the drum's ring width
const RING_O0 := 1.1
const RING_O1 := 3.4
const DISK_O := 1.15
const BLADES := 8
const SEG := 40


## A fan drum: a stepped square plate, a heavy ring, eight broad swept blades round a hub, a
## dark recess or (glow > 0) the furnace behind the blades.
func _drum(f: int, sc: float, yc: float, r: float, glow: float) -> void:
	var pl := r + 2.2
	_box(f, sc - pl, sc + pl, IN, 0.6, yc - pl, yc + pl, WALLC, WALLC, true, true, true)
	_box(f, sc - pl + 1.2, sc + pl - 1.2, IN, RING_O0, yc - pl + 1.2, yc + pl - 1.2, Plan.WALL if f <= 1 else Plan.WALL_X)
	var ri := r - RING_W
	var c0 := fp(f, sc, 0.0, yc)
	var sd := sdir(f)
	var od := odir(f)
	# the recess behind the blades
	var radii := [0.0, ri * 0.35, ri * 0.7, ri]
	var dk = Plan.DEEP
	if glow > 0.0:
		b.fog = LIGHT_FOG
		dk = Callable(self, "_furnace_col").bind(yc - ri, yc + ri)
	for i in SEG:
		var a0 := TAU * float(i) / float(SEG)
		var a1 := TAU * float(i + 1) / float(SEG)
		var e0 := sd * cos(a0) + Vector3.UP * sin(a0)
		var e1 := sd * cos(a1) + Vector3.UP * sin(a1)
		var cd := c0 + od * DISK_O
		for k in 3:
			var ra: float = radii[k]
			var rb: float = radii[k + 1]
			if k == 0:
				b.tri(cd, cd + e0 * rb, cd + e1 * rb, dk, od)
			else:
				b.quad(cd + e0 * ra, cd + e1 * ra, cd + e1 * rb, cd + e0 * rb, dk, od)
	b.fog = 1.0
	# the ring: front, outer rim, inner rim (the inner one takes the furnace light)
	var front := _sh(Plan.PIER)
	var rim := _sh(WALLC)
	for i in SEG:
		var a0 := TAU * float(i) / float(SEG)
		var a1 := TAU * float(i + 1) / float(SEG)
		var e0 := sd * cos(a0) + Vector3.UP * sin(a0)
		var e1 := sd * cos(a1) + Vector3.UP * sin(a1)
		var em := (e0 + e1).normalized()
		var p0 := c0 + od * RING_O0
		var p1 := c0 + od * RING_O1
		b.quad(p1 + e0 * ri, p1 + e1 * ri, p1 + e1 * r, p1 + e0 * r, front, od)
		b.quad(p0 + e0 * r, p0 + e1 * r, p1 + e1 * r, p1 + e0 * r, rim, em)
		b.quad(p0 + e0 * ri, p0 + e1 * ri, p1 + e1 * ri, p1 + e0 * ri, rim, -em)
	# a thin lighter lip round the ring's outer edge (reads the circle against the plate)
	var lip := Callable(self, "_edge_shade")
	for i in SEG:
		var a0 := TAU * float(i) / float(SEG)
		var a1 := TAU * float(i + 1) / float(SEG)
		var e0 := sd * cos(a0) + Vector3.UP * sin(a0)
		var e1 := sd * cos(a1) + Vector3.UP * sin(a1)
		var p1 := c0 + od * (RING_O1 + 0.03)
		b.quad(p1 + e0 * (r - 0.45), p1 + e1 * (r - 0.45), p1 + e1 * r, p1 + e0 * r, lip, od)
	# the blades: broad, swept, a sunburst turned machine
	var r0 := 2.6
	var r1 := ri - 0.3
	for i in BLADES:
		var th := TAU * float(i) / float(BLADES) + TAU / float(BLADES * 2)
		var sw := 0.16
		var pts: Array = [_pol(sc, yc, r0, th - 0.17), _pol(sc, yc, r1, th - 0.25 + sw), _pol(sc, yc, r1, th + sw), _pol(sc, yc, r1, th + 0.25 + sw), _pol(sc, yc, r0, th + 0.17)]
		_fprism(f, pts, DISK_O + 0.02, 2.3, BLADE, WALLC)
	# the hub: a 12-sided boss and a smaller cap
	for hb in [[2.9, DISK_O + 0.02, 2.9], [1.5, 2.9, 3.5]]:
		var hp: Array = []
		for k in 12:
			hp.append(_pol(sc, yc, float(hb[0]), TAU * float(k) / 12.0))
		_fprism(f, hp, float(hb[1]), float(hb[2]), Plan.PIER)


static func _pol(sc: float, yc: float, r: float, th: float) -> Vector2:
	return Vector2(sc + r * cos(th), yc + r * sin(th))


const LV_FW := 1.8           ## the louvre's inner frame width ...
const LV_OD := 2.8           ## ... and depth
const LV_STEP := 1.2         ## the outer step round it
const SLAT_PITCH := 3.4
const SLAT_H := 1.4


## A louvre: a recessed panel in a two-step frame, filled with deep horizontal slats; dark, or
## (glow > 0) the furnace behind them.
func _louvre(f: int, s0: float, s1: float, y0: float, y1: float, glow: float) -> void:
	var st := LV_STEP
	# the outer step
	_box(f, s0 - st, s0, IN, 1.0, y0 - st, y1 + st, WALLC)
	_box(f, s1, s1 + st, IN, 1.0, y0 - st, y1 + st, WALLC)
	_box(f, s0, s1, IN, 1.0, y1, y1 + st, WALLC)
	_box(f, s0, s1, IN, 1.0, y0 - st, y0, WALLC)
	# the frame
	var fw := LV_FW
	_box(f, s0, s0 + fw, IN, LV_OD, y0, y1, Plan.PIER, WALLC, true, true, true)
	_box(f, s1 - fw, s1, IN, LV_OD, y0, y1, Plan.PIER, WALLC, true, true, true)
	_box(f, s0 + fw, s1 - fw, IN, LV_OD, y1 - fw, y1, Plan.PIER)
	_box(f, s0 + fw, s1 - fw, IN, LV_OD + 0.4, y0, y0 + fw, Plan.PIER)
	# the back panel
	var a0 := s0 + fw
	var a1 := s1 - fw
	var c0 := y0 + fw
	var c1 := y1 - fw
	var bp := fp(f, a0, 0.05, c0)
	if glow > 0.0:
		b.fog = LIGHT_FOG
		_pgram(bp, sdir(f) * (a1 - a0), Vector3(0, c1 - c0, 0), Callable(self, "_furnace_col").bind(c0, c1), odir(f))
		b.fog = 1.0
	else:
		_pgram(bp, sdir(f) * (a1 - a0), Vector3(0, c1 - c0, 0), Plan.DEEP, odir(f))
	# the slats (their ends run 0.2 m into the jambs)
	var y := c0 + 1.0
	while y + SLAT_H <= c1 - 0.8:
		_box(f, a0 - 0.2, a1 + 0.2, 0.35, LV_OD - 0.5, y, y + SLAT_H, SLAT, SLAT)
		y += SLAT_PITCH


# =====================================================================================
# the four faces (heights in the tables are for the default stack: entry_y() = 80, see _gy)
# =====================================================================================

## The glowing openings: [face, "drum", s centre, y centre, r, glow] or
## [face, "louvre", s0, s1, y0, y1, glow]. Built by the faces, registered first by _lights.
const GLOWS := [
	[SOUTH, "drum", 0.0, 16.0, 13.0, 1.0],
	[NORTH, "drum", 0.0, 28.0, 12.0, 0.85],
	[EAST, "louvre", -9.0, 9.0, 16.0, 50.0, 0.7],
	[WEST, "louvre", 12.0, 30.0, 4.0, 38.0, 0.7],
]


func _glow_of(f: int, kind: String) -> Array:
	for g in GLOWS:
		if int(g[0]) == f and g[1] == kind:
			return g
	return []


## SOUTH: the glowing fan drum on the axis flanked by two bundles; the upper manifold under the
## drum, a dark louvre and a ribbed boiler below it, the lower manifold the bundles stand on; a tall
## duct in each side bay. Symmetric.
func _south() -> void:
	var f := SOUTH
	var g := _glow_of(f, "drum")
	_drum(f, g[2], _gy(g[3]), g[4], g[5])
	_band(f, -27.0, 27.0, _gy(-15.0), _gy(-7.0))
	_band(f, -27.0, 27.0, _gy(LOW_BAND - 8.0), _gy(LOW_BAND))
	for sg in [-1.0, 1.0]:
		# [s0, s1, y0 (-450: the ground), y1, head]
		for d in [[16.0, 21.0, LOW_BAND, 26.0, HEAD_ELBOW], [21.5, 26.4, -450.0, 32.0, HEAD_LOUVRE]]:
			var ya: float = G if float(d[2]) <= -449.0 else _gy(d[2])
			var a: float = float(d[0]) * sg
			var c: float = float(d[1]) * sg
			_duct(f, minf(a, c), maxf(a, c), ya, _gy(d[3]), d[4])
		# the side bay's tall duct, ground to just under L2
		var s0: float = 37.0 if sg > 0 else -43.0
		_duct(f, s0, s0 + 6.0, G, _gy(52.0), HEAD_BLUNT, false, 46.0)
	_louvre(f, -14.0, 14.0, _gy(-70.0), _gy(-23.0), 0.0)
	_tank(f, -12.0, 12.0, _gy(-158.0), _gy(-90.0))


## EAST: the glowing louvre over the dock, a bundle of four ducts on each side (the inner two on
## the upper manifold, the third on the lower one, the outer from the ground), two dark fan drums
## under the upper manifold, a great dark louvre under them.
func _east() -> void:
	var f := EAST
	var g := _glow_of(f, "louvre")
	_louvre(f, g[2], g[3], _gy(g[4]), _gy(g[5]), g[6])
	var yb := _gy(-24.0)
	_band(f, -34.0, 34.0, _gy(-32.0), yb)
	_band(f, -34.0, 34.0, _gy(LOW_BAND - 8.0), _gy(LOW_BAND))
	for sg in [-1.0, 1.0]:
		for d in [[11.2, 15.4, -24.0, 30.0, HEAD_BLUNT], [16.0, 20.8, -24.0, 48.0, HEAD_ELBOW], [21.4, 26.2, LOW_BAND, 64.0, HEAD_LOUVRE], [26.8, 31.0, -450.0, 42.0, HEAD_BLUNT]]:
			var a: float = float(d[0]) * sg
			var c: float = float(d[1]) * sg
			var ya: float = G if float(d[2]) <= -449.0 else _gy(d[2])
			_duct(f, minf(a, c), maxf(a, c), ya, _gy(d[3]), d[4])
		_drum(f, sg * 10.8, _gy(-56.0), 8.4, 0.0)
	_louvre(f, -19.0, 19.0, _gy(-150.0), _gy(-86.0), 0.0)


## NORTH: two exhaust stacks standing off the face framing the glowing fan drum, the tie band,
## two dark louvres, a great dark fan drum below, the lower manifold, two long runs to the ground.
func _north() -> void:
	var f := NORTH
	var g := _glow_of(f, "drum")
	_drum(f, g[2], _gy(g[3]), g[4], g[5])
	var yb := _gy(-12.0)
	_band(f, -34.0, 34.0, _gy(-20.0), yb)
	_band(f, -34.0, 34.0, _gy(LOW_BAND - 8.0), _gy(LOW_BAND))
	_drum(f, 0.0, _gy(-122.0), 12.0, 0.0)
	for sg in [-1.0, 1.0]:
		var s0: float = 15.5 if sg > 0 else -22.0
		_stack(f, s0, s0 + 6.5)
		var l0: float = 1.6 if sg > 0 else -14.6
		_louvre(f, l0, l0 + 13.0, _gy(-72.0), _gy(-29.0), 0.0)
		var d0: float = 26.0 if sg > 0 else -30.0
		_duct(f, d0, d0 + 4.0, G, _gy(-20.0), HEAD_BLUNT, false, 48.0)


## An exhaust stack standing off the north face: a chamfered square shaft from y -170 (on a
## stepped corbel) to entry_y() + 20, collars, stepped ties back to the wall, a blunt stepped top.
func _stack(f: int, s0: float, s1: float) -> void:
	var o0 := 2.6
	var o1 := 9.1
	var y0 := _gy(-170.0)
	var y1 := YF + 20.0
	_oct(f, s0, s1, o0, o1, y0, y1 - 4.5, Plan.PIER, false, false, true, 0.22)
	_sprism(f, [Vector2(IN, y0), Vector2(o1, y0), Vector2(o1, y0 - 2.0), Vector2(o1 - 2.5, y0 - 2.0), Vector2(o1 - 2.5, y0 - 5.0),
		Vector2(o1 - 5.0, y0 - 5.0), Vector2(o1 - 5.0, y0 - 8.5), Vector2(IN, y0 - 8.5)], s0, s1, Plan.PIER)
	var y := y0 + 30.0
	while y < y1 - 20.0:
		_oct(f, s0 - 0.7, s1 + 0.7, o0 - 0.7, o1 + 0.7, y, y + 3.0, Plan.PIER, true, true, false, 0.22)
		y += 40.0
	# ties back to the wall (above L2 the podium's face is 2 m further in)
	for ty in [y0 + 62.0, y0 + 142.0, YF + 3.0]:
		var back := IN - (2.0 if ty > YF else 0.0)
		_box(f, s0 + 1.4, s1 - 1.4, back, o0 + 0.1, ty, ty + 4.0, Plan.PIER)
	# the head: a broad stepped collar, a blunt flat top
	_oct(f, s0 - 0.9, s1 + 0.9, o0 - 0.9, o1 + 0.9, y1 - 4.5, y1 - 1.2, Plan.PIER, true, true, false, 0.22)
	_oct(f, s0 - 0.4, s1 + 0.4, o0 - 0.4, o1 + 0.4, y1 - 1.2, y1, Plan.PIER, true, false, false, 0.22)


## WEST: weighted. A five-pipe organ on the south half (s < 0) rising from the lower manifold
## through the upper one, a fan drum over the glowing louvre on the north half, a ribbed boiler
## under the upper manifold, a long run to the ground.
func _west() -> void:
	var f := WEST
	var g := _glow_of(f, "louvre")
	_louvre(f, g[2], g[3], _gy(g[4]), _gy(g[5]), g[6])
	_drum(f, 21.0, _gy(57.0), 10.0, 0.0)
	_band(f, -34.0, 34.0, _gy(-22.0), _gy(-14.0))
	_band(f, -34.0, 34.0, _gy(LOW_BAND - 8.0), _gy(LOW_BAND))
	for d in [[-33.2, -29.0, 30.0, HEAD_BLUNT], [-28.4, -23.6, 52.0, HEAD_ELBOW], [-23.0, -18.2, 68.0, HEAD_LOUVRE], [-17.6, -13.4, 46.0, HEAD_BLUNT], [-12.8, -9.0, 24.0, HEAD_ELBOW]]:
		_duct(f, d[0], d[1], _gy(LOW_BAND), _gy(d[2]), d[3])
	_tank(f, 9.0, 27.0, _gy(-122.0), _gy(-40.0))
	_duct(f, 29.4, 33.6, G, _gy(-22.0), HEAD_BLUNT, false, 48.0)


# =====================================================================================
# the service dock (east face, L1)
# =====================================================================================

const DOCK_SLAB := 1.6


func _dock() -> void:
	var f := EAST
	var D: Array = Plan.WORKS_DOCK
	var pt: float = Plan.PARAPET_T
	var ph: float = Plan.PARAPET_H
	var out: float = float(D[1]) - HALF + pt      # 9.0: the slab's outer edge
	var hw: float = float(D[3]) + pt              # 7.0: half its length along the face
	var Y := Y0
	# the slab and the stepped corbel under it
	_box(f, -hw, hw, IN, out, Y - DOCK_SLAB, Y, Plan.PIER)
	var yb := Y - DOCK_SLAB
	_sprism(f, [Vector2(IN, yb), Vector2(out - 0.6, yb), Vector2(out - 0.6, yb - 2.0), Vector2(out - 3.0, yb - 2.0), Vector2(out - 3.0, yb - 5.0),
		Vector2(out - 5.6, yb - 5.0), Vector2(out - 5.6, yb - 8.5), Vector2(out - 7.6, yb - 8.5), Vector2(out - 7.6, yb - 12.0), Vector2(IN, yb - 12.0)], -hw + 0.8, hw - 0.8, Plan.PIER)
	# the solid parapet on the three open edges: side runs from the wall to the outer edge, the
	# front run between them (joined corners)
	for sg in [-1.0, 1.0]:
		var a: float = sg * (hw - pt)
		var c: float = sg * hw
		_box(f, minf(a, c), maxf(a, c), IN, out, Y, Y + ph, WALLC, WALLC, true, false)
	_box(f, -hw + pt, hw - pt, out - pt, out, Y, Y + ph, WALLC, WALLC, true, false)
	# the lighter cap strip along the parapet's faces (outer and inner)
	var cap := _sh(CAP)
	var cy := Y + ph - 0.16
	var hh := Vector3(0, 0.16, 0)
	var e0 := fp(f, -hw, out + 0.02, cy)
	_pgram(e0, sdir(f) * (2.0 * hw), hh, cap, odir(f))
	e0 = fp(f, -hw + pt, out - pt - 0.02, cy)
	_pgram(e0, sdir(f) * (2.0 * (hw - pt)), hh, cap, -odir(f))
	for sg in [-1.0, 1.0]:
		var so: float = sg * (hw + 0.02)
		e0 = fp(f, so, 0.0, cy)
		_pgram(e0, odir(f) * out, hh, cap, sdir(f) * sg)
		var si: float = sg * (hw - pt - 0.02)
		e0 = fp(f, si, 0.0, cy)
		_pgram(e0, odir(f) * (out - pt), hh, cap, -sdir(f) * sg)
	_door(f, Y)
	_dock_lamp(f, Y)
	# the lamp's light on the floor and on the wall round the door (additive spill grids)
	var fo := fp(f, -hw + pt, 0.0, Y)
	Paint.spill(b, fo, sdir(f) * (2.0 * (hw - pt)), odir(f) * (out - pt), 20, 14, Kit.N_UP, lamps, 0.04, LIGHT_FOG)
	var wo := fp(f, -hw, 0.0, Y)
	Paint.spill(b, wo, sdir(f) * (2.0 * hw), Vector3(0, 13.0, 0), 20, 16, odir(f), lamps, 0.03, LIGHT_FOG)


## The lift door in a stepped surround: an outer frame (1.2 proud) with a stepped crest, an inner
## frame (0.7 proud), the two dark steel leaves with a meeting line.
func _door(f: int, Y: float) -> void:
	var dw := 2.0
	var dh := 4.6
	# outer frame and crest
	for sg in [-1.0, 1.0]:
		var a: float = sg * 2.8
		var c: float = sg * 4.6
		_box(f, minf(a, c), maxf(a, c), IN, 1.2, Y, Y + 7.4, Plan.PIER, WALLC, true, false)
	_box(f, -2.8, 2.8, IN, 1.2, Y + 6.0, Y + 7.4, Plan.PIER, WALLC, true, true)
	_box(f, -3.4, 3.4, IN, 1.0, Y + 7.4, Y + 8.6, Plan.PIER)
	_box(f, -2.0, 2.0, IN, 0.8, Y + 8.6, Y + 9.8, Plan.PIER)
	# inner frame
	for sg in [-1.0, 1.0]:
		var a: float = sg * dw
		var c: float = sg * 2.8
		_box(f, minf(a, c), maxf(a, c), IN, 0.7, Y, Y + 6.0, Plan.WALL_X, WALLC, false, false)
	_box(f, -dw, dw, IN, 0.7, Y + dh, Y + 6.0, Plan.WALL_X, WALLC, false, true)
	# the leaves
	var lv := _sh(DOOR)
	var p0 := fp(f, -dw, 0.05, Y)
	_pgram(p0, sdir(f) * (2.0 * dw), Vector3(0, dh, 0), lv, odir(f))
	var m0 := fp(f, -0.06, 0.08, Y)
	_pgram(m0, sdir(f) * 0.12, Vector3(0, dh, 0), Plan.DEEP, odir(f))


## The service lamp over the door: a blunt arm out of the crest, a box shade, a lit underside and a
## small crossed halo; its light is the Paint source in lamps (_lights).
func _dock_lamp(f: int, Y: float) -> void:
	var L: Vector3 = Plan.WORKS_DOCK_LAMP
	var lo: float = L.x - HALF
	var ly: float = Y + L.y
	_box(f, -0.35, 0.35, 0.8, lo - 0.4, ly + 0.6, ly + 1.1, Plan.PIER, WALLC, true, true)
	_box(f, -0.8, 0.8, lo - 0.7, lo + 0.7, ly + 0.15, ly + 0.9, Plan.DEEP, Plan.DEEP, true, true)
	b.fog = LIGHT_FOG
	var u0 := fp(f, -0.7, lo - 0.6, ly + 0.13)
	b.quad(u0, u0 + sdir(f) * 1.4, u0 + sdir(f) * 1.4 + odir(f) * 1.2, u0 + odir(f) * 1.2, LAMP_HOT, Kit.N_DOWN)
	var bulb := Vector3(L.x, ly, -L.z)
	b.glow(bulb, 2.2, Plan.LIT, 0.55, 2.2, LIGHT_FOG)
	b.fog = 1.0
