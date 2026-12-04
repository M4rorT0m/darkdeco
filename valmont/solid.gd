extends RefCounted
## Shared solid helpers of scene "valmont": closed boxes whose sides are cut at the stone
## gradient's stops, a footprint tier with lighter corner strips, a closed ring. Statics only;
## every call takes the DecoBuilder `b` and a shade (a Color, or a Callable(p, n) -> Color).
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://valmont/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")

const EDGE_W := 0.9          ## the lighter corner strips: width on each face (m) ...
const EDGE_O := 0.08         ## ... how far they stand proud of the faces ...
const EDGE_MIX := 0.45       ## ... and how far their colour leans toward Plan.EDGE


## The stone of the walls (the shared gradient, DEEP on faces looking up / down).
static func wall_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n)


## Pier and rib fronts.
static func pier_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.PIER, p, n)


## The thin corner strips: the same stone leaning toward the lighter edge colour.
static func edge_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, EDGE_MIX)


## Closed box x0..x1, y0..y1, d0..d1 with explicit outward normals; its sides are cut at the
## stone gradient's stops so the vertical gradient is exact.
static func box(b, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true, bottom := true) -> void:
	var z0 := -d0
	var z1 := -d1
	var ys: Array = [y0]
	for s in Plan.stone_lift():
		var c: float = s[0]
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.append(y1)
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


## One tier [y0, y1, footprint [x0, x1, d0, d1]]: a closed box plus a lighter strip on every corner.
static func tier(b, t: Array, wall_sh, edge_sh, edges := true) -> void:
	var y0: float = t[0]
	var y1: float = t[1]
	var f: Array = t[2]
	box(b, f[0], f[1], y0, y1, f[2], f[3], wall_sh)
	if not edges:
		return
	for ix in 2:
		for id in 2:
			var sx: float = 1.0 if ix == 1 else -1.0
			var sd: float = 1.0 if id == 1 else -1.0
			var cx: float = f[ix]
			var cd: float = f[2 + id]
			var xa: float = cx - sx * EDGE_W
			var xb: float = cx + sx * EDGE_O
			var da: float = cd - sd * EDGE_W
			var db: float = cd + sd * EDGE_O
			box(b, minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), edge_sh)


## A closed flat ring (a band between radii r0 < r1, thickness t) round world point c, standing in
## the plane spanned by the horizontal unit vector u and up; w = u x up's horizontal normal.
## face_sh paints the two flat faces and the outer rim, inner_sh the inner rim (the lit one).
static func ring(b, c: Vector3, u: Vector3, r0: float, r1: float, t: float, face_sh, inner_sh, seg := 64) -> void:
	var w: Vector3 = u.cross(Vector3.UP).normalized()
	var h: Vector3 = w * (t * 0.5)
	for i in seg:
		var a0: float = TAU * float(i) / float(seg)
		var a1: float = TAU * float(i + 1) / float(seg)
		var e0: Vector3 = u * cos(a0) + Vector3.UP * sin(a0)
		var e1: Vector3 = u * cos(a1) + Vector3.UP * sin(a1)
		var em: Vector3 = (e0 + e1).normalized()
		var i0: Vector3 = c + e0 * r0
		var i1: Vector3 = c + e1 * r0
		var o0: Vector3 = c + e0 * r1
		var o1: Vector3 = c + e1 * r1
		b.quad(i0 + h, i1 + h, o1 + h, o0 + h, face_sh, w)
		b.quad(i0 - h, i1 - h, o1 - h, o0 - h, face_sh, -w)
		b.quad(o0 - h, o1 - h, o1 + h, o0 + h, face_sh, em)
		b.quad(i0 - h, i1 - h, i1 + h, i0 + h, inner_sh, -em)
