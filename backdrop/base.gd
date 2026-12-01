extends RefCounted
## Shared helpers of the five background buildings (backdrop/buildings/*.gd extend this file).
## A building sets y_top (its main roof, for the stone gradient) and `cuts`, then builds closed
## solids with the helpers below. Everything is modelled round x 0, d 0.
##
## FACE FRAMES: a face is 0 north, 1 south (the front), 2 east, 3 west. On a face, t runs along
## it and o points out from the block's centre `c` (x, d); a block with half width hx (along x)
## and half depth hd (along d) has its north / south faces at o = hd (t in -hx..hx) and its
## east / west faces at o = hx (t in -hd..hd): half_o() / half_t().
##
## LIGHT: lit_run() is the only source of warm light and counts against Plan.LIT_MAX; calls
## past the budget draw dark glass instead (and print one line), so a building cannot sparkle.

const Plan = preload("res://backdrop/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")

const EDGE_W := 0.5          ## lighter edge strips: width on the face (m)
const EDGE_O := 0.06         ## how far they stand proud
const EDGE_MIX := 0.28       ## how far their colour leans toward Plan.EDGE
const FLOOR_H := 4.2         ## transom spacing in lit glass

var b
var rng := RandomNumberGenerator.new()
var y_top := 0.0             ## the main roof (stone gradient reference)
var cuts: Array = []         ## y levels where tall faces are cut, so the gradient is exact
var c := Vector2.ZERO        ## centre (x, d) of the block the face helpers work on
var lit_count := 0
var _lift: Array = []


## Call first in build(): sets the builder, the gradient and the cut levels.
func begin(p_b, p_y_top: float, seed_value: int, extra_cuts: Array = []) -> void:
	b = p_b
	b.fog = 1.0              # the open world fogs it like every building; the design scene has no fog
	y_top = p_y_top
	rng.seed = seed_value
	lit_count = 0
	c = Vector2.ZERO
	_lift = Plan.stone_lift(y_top)
	cuts = []
	for s in _lift:
		cuts.append(float(s[0]))
	for y in extra_cuts:
		cuts.append(float(y))


# -------------------------------------------------------------------------------------------
# face frames

func _xd(face: int, t: float, o: float) -> Vector2:
	match face:
		0: return c + Vector2(t, o)
		1: return c + Vector2(-t, -o)
		2: return c + Vector2(o, -t)
		_: return c + Vector2(-o, t)


func _w3(face: int, t: float, o: float, y: float) -> Vector3:
	var p := _xd(face, t, o)
	return Vector3(p.x, y, -p.y)


static func _n3(face: int) -> Vector3:
	var o: Vector2 = [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)][face]
	return Vector3(o.x, 0.0, -o.y)


## Outward distance of a face of a block hx x hd, and the half length along it.
static func half_o(face: int, hx: float, hd: float) -> float:
	return hd if face < 2 else hx


static func half_t(face: int, hx: float, hd: float) -> float:
	return hx if face < 2 else hd


# -------------------------------------------------------------------------------------------
# colour (no fog in the design scene: these are the colours on screen)

func wall_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n, _lift)


func pier_col(p: Vector3, n: Vector3) -> Color:
	var base: Color = Plan.PIER.lightened(0.04) if absf(n.x) > absf(n.z) else Plan.PIER
	return Plan.stone_col(base, p, n, _lift)


## Bands and cornices: like piers, dark where they look up or down.
func band_col(p: Vector3, n: Vector3) -> Color:
	return pier_col(p, n)


## Flutes and shallow ribs: between wall and pier in value.
func flute_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return wall_col(p, n).lerp(pier_col(p, n), 0.55)


## Recessed wall (channel floors, the wall behind piers): a step darker than the wall.
func recess_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return wall_col(p, n).lerp(Plan.DEEP, 0.3)


func edge_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return pier_col(p, n).lerp(Plan.EDGE, EDGE_MIX)


func glass_col(p: Vector3, n: Vector3) -> Color:
	return Plan.GLASS.lerp(wall_col(p, n), 0.35)


# -------------------------------------------------------------------------------------------
# solids (all closed; faces looking up / down come out DEEP through the colour functions)

## Closed box x0..x1, y0..y1, d0..d1 in WORLD plan coordinates (not relative to `c`), its sides
## cut at the y levels in `cuts`.
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true, bottom := true) -> void:
	var z0 := -d0
	var z1 := -d1
	var ys: Array = _ys(y0, y1)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		b.quad(Vector3(x0, ya, z1), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x0, yb, z1), sh, Kit.N_NORTH)
		b.quad(Vector3(x0, ya, z0), Vector3(x1, ya, z0), Vector3(x1, yb, z0), Vector3(x0, yb, z0), sh, Kit.N_SOUTH)
		b.quad(Vector3(x1, ya, z0), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x1, yb, z0), sh, Kit.N_EAST)
		b.quad(Vector3(x0, ya, z0), Vector3(x0, ya, z1), Vector3(x0, yb, z1), Vector3(x0, yb, z0), sh, Kit.N_WEST)
	if top:
		b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Plan.DEEP, Kit.N_UP)
	if bottom:
		b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Plan.DEEP, Kit.N_DOWN)


## A block hx x hd round `c`, y0..y1.
func block(hx: float, hd: float, y0: float, y1: float, sh, top := true, bottom := true) -> void:
	box(c.x - hx, c.x + hx, y0, y1, c.y - hd, c.y + hd, sh, top, bottom)


## A box in a face's frame: t0..t1 along, o0..o1 out.
func face_box(face: int, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, sh, top := true, bottom := true) -> void:
	var p := _xd(face, t0, o0)
	var q := _xd(face, t1, o1)
	box(minf(p.x, q.x), maxf(p.x, q.x), y0, y1, minf(p.y, q.y), maxf(p.y, q.y), sh, top, bottom)


## A flat quad on a face's plane o (t0..t1, y0..y1), facing out. Lay it at least 0.04 m in front
## of the surface behind it.
func face_quad(face: int, t0: float, t1: float, o: float, y0: float, y1: float, sh) -> void:
	var ys: Array = _ys(y0, y1)
	for i in ys.size() - 1:
		b.quad(_w3(face, t0, o, ys[i]), _w3(face, t1, o, ys[i]), _w3(face, t1, o, ys[i + 1]), _w3(face, t0, o, ys[i + 1]), sh, _n3(face))


## A closed prism over a CONVEX footprint given as plan points (x, d) relative to `c`, in either
## winding (an octagon, a chamfered square, a wedge), y0..y1.
func prism(pts: Array, y0: float, y1: float, sh, top := true, bottom := true) -> void:
	var n := pts.size()
	var mid := Vector2.ZERO
	for p in pts:
		mid += p
	mid /= float(n)
	var ys: Array = _ys(y0, y1)
	for i in n:
		var p0: Vector2 = pts[i] + c
		var p1: Vector2 = pts[(i + 1) % n] + c
		var e := p1 - p0
		var out := Vector2(e.y, -e.x).normalized()
		if out.dot((p0 + p1) * 0.5 - (mid + c)) < 0.0:
			out = -out
		var n3 := Vector3(out.x, 0.0, -out.y)
		for k in ys.size() - 1:
			b.quad(Vector3(p0.x, ys[k], -p0.y), Vector3(p1.x, ys[k], -p1.y), Vector3(p1.x, ys[k + 1], -p1.y), Vector3(p0.x, ys[k + 1], -p0.y), sh, n3)
	for cap in [[top, y1, Kit.N_UP], [bottom, y0, Kit.N_DOWN]]:
		if not cap[0]:
			continue
		var ring := PackedVector3Array()
		for p in pts:
			ring.append(Vector3(p.x + c.x, cap[1], -(p.y + c.y)))
		b.poly(ring, Plan.DEEP, cap[2])


## A square with chamfered corners: half width h, chamfer ch (plan points for prism()).
static func chamfered(h: float, ch: float) -> Array:
	return [Vector2(-h + ch, -h), Vector2(h - ch, -h), Vector2(h, -h + ch), Vector2(h, h - ch),
		Vector2(h - ch, h), Vector2(-h + ch, h), Vector2(-h, h - ch), Vector2(-h, -h + ch)]


func _ys(y0: float, y1: float) -> Array:
	var ys: Array = [y0]
	var cs: Array = cuts.duplicate()
	cs.sort()
	for y in cs:
		if y > float(ys[ys.size() - 1]) + 0.05 and y < y1 - 0.05:
			ys.append(y)
	ys.append(y1)
	return ys


# -------------------------------------------------------------------------------------------
# relief

## The lighter strips on the four vertical corners of a block hx x hd round `c`.
func corner_edges(hx: float, hd: float, y0: float, y1: float) -> void:
	var sh := Callable(self, "edge_col")
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var xa: float = c.x + sx * (hx - EDGE_W)
			var xb: float = c.x + sx * (hx + EDGE_O)
			var da: float = c.y + sd * (hd - EDGE_W)
			var db: float = c.y + sd * (hd + EDGE_O)
			box(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), sh)


## Two lighter strips on the outer edges of a pier front t0..t1 standing at o.
func pier_edges(face: int, t0: float, t1: float, o: float, y0: float, y1: float) -> void:
	var sh := Callable(self, "edge_col")
	face_quad(face, t0, t0 + EDGE_W, o + 0.04, y0, y1, sh)
	face_quad(face, t1 - EDGE_W, t1, o + 0.04, y0, y1, sh)


## A pier on a face: t0..t1, from the wall at o_wall out to o_front, with edge strips.
func pier(face: int, t0: float, t1: float, o_wall: float, o_front: float, y0: float, y1: float, edges := true) -> void:
	face_box(face, t0, t1, o_wall - 0.2, o_front, y0, y1, Callable(self, "pier_col"))
	if edges:
		pier_edges(face, t0, t1, o_front, y0, y1)


# -------------------------------------------------------------------------------------------
# windows

## A dark window run: a tall slot of unlit glass on a face's plane o, width w round tc.
func dark_run(face: int, tc: float, o: float, y0: float, y1: float, w := 2.0) -> void:
	face_quad(face, tc - w * 0.5, tc + w * 0.5, o + 0.05, y0, y1, Callable(self, "glass_col"))


## A lit strip: tall narrow glass with floor transoms and a small painted warm falloff on the
## wall round it. Counts against Plan.LIT_MAX; past the budget it becomes a dark run.
## Returns true if it was lit.
func lit_run(face: int, tc: float, o: float, y0: float, y1: float, w := 2.0, hot := false) -> bool:
	if lit_count >= Plan.LIT_MAX:
		print("[backdrop] light budget (%d strips) used up: strip left dark" % Plan.LIT_MAX)
		dark_run(face, tc, o, y0, y1, w)
		return false
	lit_count += 1
	var wa := tc - w * 0.5
	var wb := tc + w * 0.5
	b.view_origin = _w3(face, tc, o + 1000.0, (y0 + y1) * 0.5)
	var bl := _w3(face, wa, o + 0.1, y0)
	var br := _w3(face, wb, o + 0.1, y0)
	var up := Vector3(0, y1 - y0, 0)
	b.window(bl, br, br + up, bl + up, {
		"color": Plan.LIT_HOT if hot else Plan.LIT, "cols": 1,
		"rows": maxi(1, int(round((y1 - y0) / FLOOR_H))), "bar": 0.2 / maxf(y1 - y0, 1.0),
		"intensity": 0.9, "bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.25, "fog": 0.0})
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.4)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var oo := o + 0.07
	var m := w * 0.6
	var inner := [_w3(face, wa, oo, y0), _w3(face, wb, oo, y0), _w3(face, wb, oo, y1), _w3(face, wa, oo, y1)]
	var outer := [_w3(face, wa - m, oo, y0 - 2.5), _w3(face, wb + m, oo, y0 - 2.5), _w3(face, wb + m, oo, y1 + 1.2), _w3(face, wa - m, oo, y1 + 1.2)]
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)
	return true
