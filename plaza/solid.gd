extends RefCounted
## Shared solid helpers of scene "plaza": closed boxes with explicit outward normals, their sides
## cut at the stone gradient's stops and (optionally) into finer cells so painted light shows; a
## round prism; the shades of the plain stone. Statics only; every call takes the DecoBuilder `b`.
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://plaza/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")

const EDGE_MIX := 0.45


static func wall_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n)


static func pier_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.PIER, p, n)


static func edge_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, EDGE_MIX)


## The y levels a face from y0 to y1 is cut at: the gradient's stops, plus every step_v m.
static func _ys(y0: float, y1: float, step_v: float) -> Array:
	var ys: Array = [y0]
	var cuts: Array = []
	for s in Plan.stone_lift():
		cuts.append(float(s[0]))
	if step_v > 0.0:
		var n := int(ceil((y1 - y0) / step_v))
		for i in range(1, n):
			cuts.append(lerpf(y0, y1, float(i) / n))
	cuts.sort()
	for c in cuts:
		if c > float(ys[ys.size() - 1]) + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.append(y1)
	return ys


static func _splits(a: float, c: float, step: float) -> Array:
	var n := 1 if step <= 0.0 else maxi(1, int(ceil((c - a) / step)))
	var out: Array = []
	for i in n + 1:
		out.append(lerpf(a, c, float(i) / n))
	return out


## Closed box x0..x1, y0..y1, d0..d1. step_v / step_h > 0 cut the sides into cells (painted light).
## faces: which sides to build ("n", "s", "e", "w"); top / bottom: DEEP lids.
static func box(b, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true, bottom := true,
		step_v := 0.0, step_h := 0.0, faces := "nsew") -> void:
	var z0 := -d0
	var z1 := -d1
	var ys := _ys(y0, y1, step_v)
	var xs := _splits(x0, x1, step_h)
	var ds := _splits(d0, d1, step_h)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		for k in xs.size() - 1:
			var xa: float = xs[k]
			var xb: float = xs[k + 1]
			if faces.contains("n"):
				b.quad(Vector3(xa, ya, z1), Vector3(xb, ya, z1), Vector3(xb, yb, z1), Vector3(xa, yb, z1), sh, Kit.N_NORTH)
			if faces.contains("s"):
				b.quad(Vector3(xa, ya, z0), Vector3(xb, ya, z0), Vector3(xb, yb, z0), Vector3(xa, yb, z0), sh, Kit.N_SOUTH)
		for k in ds.size() - 1:
			var za: float = -float(ds[k])
			var zb: float = -float(ds[k + 1])
			if faces.contains("e"):
				b.quad(Vector3(x1, ya, za), Vector3(x1, ya, zb), Vector3(x1, yb, zb), Vector3(x1, yb, za), sh, Kit.N_EAST)
			if faces.contains("w"):
				b.quad(Vector3(x0, ya, za), Vector3(x0, ya, zb), Vector3(x0, yb, zb), Vector3(x0, yb, za), sh, Kit.N_WEST)
	if top:
		b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Plan.DEEP, Kit.N_UP)
	if bottom:
		b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Plan.DEEP, Kit.N_DOWN)


## A closed round prism (r0 = 0: a drum; else a ring between r0 and r1) round (cx, cd), y0..y1.
static func drum(b, cx: float, cd: float, r0: float, r1: float, y0: float, y1: float, side_sh, inner_sh = null,
		top := true, bottom := true, seg := 40) -> void:
	var c := Vector3(cx, 0.0, -cd)
	if inner_sh == null:
		inner_sh = side_sh
	for i in seg:
		var a0 := TAU * float(i) / seg
		var a1 := TAU * float(i + 1) / seg
		var e0 := Vector3(cos(a0), 0, sin(a0))
		var e1 := Vector3(cos(a1), 0, sin(a1))
		var em := (e0 + e1).normalized()
		var o0 := c + e0 * r1
		var o1 := c + e1 * r1
		var i0 := c + e0 * r0
		var i1 := c + e1 * r0
		var lo := Vector3(0, y0, 0)
		var hi := Vector3(0, y1, 0)
		b.quad(o0 + lo, o1 + lo, o1 + hi, o0 + hi, side_sh, em)
		if r0 > 0.0:
			b.quad(i1 + lo, i0 + lo, i0 + hi, i1 + hi, inner_sh, -em)
		if top:
			if r0 > 0.0:
				b.quad(i0 + hi, i1 + hi, o1 + hi, o0 + hi, Plan.DEEP, Vector3.UP)
			else:
				b.tri(c + hi, o0 + hi, o1 + hi, Plan.DEEP, Vector3.UP)
		if bottom:
			if r0 > 0.0:
				b.quad(i0 + lo, i1 + lo, o1 + lo, o0 + lo, Plan.DEEP, Vector3.DOWN)
			else:
				b.tri(c + lo, o0 + lo, o1 + lo, Plan.DEEP, Vector3.DOWN)
