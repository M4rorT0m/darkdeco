extends "res://backdrop/base.gd"
## Shared helpers of the power plant's regions (powerplant/regions/*.gd extend this file). On top
## of backdrop/base.gd (closed boxes / blocks / prisms, face frames, the stone colour functions,
## edge strips): the plant's own height gradient, SMOOTH surfaces of revolution (cooling towers,
## stacks, drums, the dome) whose facets take the colour of their true normal, tapered prisms,
## swept square tubes (cables, the gallery, ducts) and the painted light (point lamps and area
## sources that light the stone round them; no engine lights).
## Call begin_pp(b, seed) first in build(); register the lamps / sources BEFORE building the
## geometry they should light (the colour is computed while the faces are written).

const PP = preload("res://powerplant/plan.gd")
const Light = preload("res://tower/light.gd")
const Builder = preload("res://scripts/builder.gd")

var lamps: Array = []        ## point lamps: {"p": Vector3, "i": intensity, "r": reach}
var areas: Array = []        ## Light.area() sources


func begin_pp(p_b, seed_value: int) -> void:
	begin(p_b, PP.layer_y(7), seed_value)
	_lift = PP.stone_lift()
	cuts = []
	for s in _lift:
		cuts.append(float(s[0]))
	lamps = []
	areas = []


# -------------------------------------------------------------------------------------------
# painted light

func light_k(p: Vector3, n: Vector3) -> float:
	var k := 0.0
	if not areas.is_empty():
		k += Light.k_at(areas, p, n)
	for l: Dictionary in lamps:
		var d: Vector3 = l["p"] - p
		var dist := maxf(d.length(), 0.05)
		var r: float = l["r"]
		if dist > Light.CUT_B * r:
			continue
		var facing := clampf((n.dot(d / dist) + Light.WRAP) / (1.0 + Light.WRAP), 0.0, 1.0)
		var att := 1.0 / (1.0 + (dist / r) * (dist / r))
		att *= att * (1.0 - smoothstep(Light.CUT_A * r, Light.CUT_B * r, dist))
		k += float(l["i"]) * facing * att
	return k


func shine(col: Color, p: Vector3, n: Vector3) -> Color:
	if areas.is_empty() and lamps.is_empty():
		return col
	return Light.add(col, light_k(p, n))


func wall_col(p: Vector3, n: Vector3) -> Color:
	return shine(super(p, n), p, n)


func pier_col(p: Vector3, n: Vector3) -> Color:
	return shine(super(p, n), p, n)


func edge_col(p: Vector3, n: Vector3) -> Color:
	return shine(super(p, n), p, n)


func recess_col(p: Vector3, n: Vector3) -> Color:
	return shine(super(p, n), p, n)


func flute_col(p: Vector3, n: Vector3) -> Color:
	return shine(super(p, n), p, n)


## Curved stone (towers, stacks, drums, dome): smooth by the true normal (PP.curve_col).
func curve_sh(p: Vector3, n: Vector3) -> Color:
	return shine(PP.curve_col(p, n), p, n)


## Curved stone a step lighter (bands, ribs on round forms).
func curve_band_sh(p: Vector3, n: Vector3) -> Color:
	return shine(PP.curve_col(p, n, 0.6), p, n)


## The dark inside of an open top (the inner rim wall).
func inner_sh(p: Vector3, n: Vector3) -> Color:
	return PP.curve_col(p, n).lerp(PP.DEEP, 0.55)


## A small point lamp: a hot little block, a crossed halo, and a source that lights the stone
## round it (built afterwards). size = the block's half size.
func lamp(pos: Vector3, size: float, reach: float, intensity := 1.0, halo := 0.0) -> void:
	lamps.append({"p": pos, "i": intensity, "r": reach})
	var hot := {"all": PP.LIT_HOT, "fog": 0.3}
	box(pos.x - size, pos.x + size, pos.y - size, pos.y + size, -pos.z - size, -pos.z + size, hot)
	if halo > 0.0:
		cross_halo(pos, halo, PP.LIT, 0.55)


## A soft additive halo crossed in two planes, so it reads from every side (tower/regions/crown.gd).
func cross_halo(pos: Vector3, radius: float, col: Color, inten: float) -> void:
	b.glow(pos, radius, col, inten, 2.2, 0.6, 1.0, 1.0)
	var cc := col
	cc.a = 1.0
	var cu0 := Color(inten, 1.0, 2.2, 0.6)
	var right := Vector3(0, 0, radius)
	var up := Vector3(0, radius, 0)
	var qa := pos - right - up
	var qb := pos + right - up
	var qc := pos + right + up
	var qd := pos - right + up
	var n := Vector3(1, 0, 0)
	for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		b.glowbuf.add_vertex(t[0], n, cc, t[3], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[1], n, cc, t[4], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[2], n, cc, t[5], Vector2.ZERO, cu0)


# -------------------------------------------------------------------------------------------
# smooth triangles (per-vertex true normals, so facets of a round form do not show)

func _vtri(pa: Vector3, pb: Vector3, pc: Vector3, na: Vector3, nb: Vector3, nc: Vector3, sh: Callable, fn: Vector3) -> void:
	if (((pb - pa).cross(pc - pa)).dot(fn) > 0.0) == Builder.FRONT_CW:
		var tp := pb
		pb = pc
		pc = tp
		var tn := nb
		nb = nc
		nc = tn
	for v in [[pa, na], [pb, nb], [pc, nc]]:
		var col: Color = sh.call(v[0], v[1])
		col.a = b.fog
		b.target.add_vertex(v[0], v[1], col, Vector2.ZERO, Vector2(b.light, 0.0))


## A surface of revolution round plan centre cc (x, d) through the heights ys (ascending).
## prof.call(y) -> [r, nr, ny]: the radius and the meridian normal (outward, unit). sides facets.
## inward: normals point to the axis (the inside of an open top). Caps are DEEP discs.
func revolve(cc: Vector2, ys: Array, prof: Callable, sides: int, sh: Callable, top := true, bottom := true, inward := false) -> void:
	var rings: Array = []
	for y in ys:
		var pr: Array = prof.call(float(y))
		rings.append([float(y), float(pr[0]), float(pr[1]), float(pr[2])])
	var sg := -1.0 if inward else 1.0
	for i in rings.size() - 1:
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		for k in sides:
			var a0 := TAU * float(k) / float(sides)
			var a1 := TAU * float(k + 1) / float(sides)
			var p00 := _rp(cc, a0, r0)
			var p01 := _rp(cc, a1, r0)
			var p10 := _rp(cc, a0, r1)
			var p11 := _rp(cc, a1, r1)
			var n00 := _rn(a0, r0) * sg
			var n01 := _rn(a1, r0) * sg
			var n10 := _rn(a0, r1) * sg
			var n11 := _rn(a1, r1) * sg
			var fn := (n00 + n01 + n10 + n11).normalized()
			if float(r0[1]) > 0.01:
				_vtri(p00, p01, p11, n00, n01, n11, sh, fn)
			if float(r1[1]) > 0.01:
				_vtri(p00, p11, p10, n00, n11, n10, sh, fn)
	for cap in [[top, rings[rings.size() - 1], Kit.N_UP], [bottom, rings[0], Kit.N_DOWN]]:
		if not cap[0] or float(cap[1][1]) < 0.01:
			continue
		var ring := PackedVector3Array()
		for k in sides:
			ring.append(_rp(cc, TAU * float(k) / float(sides), cap[1]))
		b.poly(ring, PP.DEEP, cap[2] * sg)


## A flat annulus (a ring face looking up or down) between radii ra and rb at height y.
func annulus(cc: Vector2, y: float, ra: float, rb: float, sides: int, up: bool) -> void:
	var n: Vector3 = Kit.N_UP if up else Kit.N_DOWN
	for k in sides:
		var a0 := TAU * float(k) / float(sides)
		var a1 := TAU * float(k + 1) / float(sides)
		b.quad(_rp(cc, a0, [y, ra]), _rp(cc, a1, [y, ra]), _rp(cc, a1, [y, rb]), _rp(cc, a0, [y, rb]), PP.DEEP, n)


static func _rp(cc: Vector2, a: float, ring: Array) -> Vector3:
	var r: float = ring[1]
	return Vector3(cc.x + r * cos(a), float(ring[0]), -(cc.y + r * sin(a)))


static func _rn(a: float, ring: Array) -> Vector3:
	return Vector3(cos(a) * float(ring[2]), float(ring[3]), -sin(a) * float(ring[2])).normalized()


## The heights y0..y1 in about `steps` even steps, plus the gradient stops in between.
func heights(y0: float, y1: float, steps: int) -> Array:
	var ys: Array = []
	for i in steps + 1:
		ys.append(lerpf(y0, y1, float(i) / float(steps)))
	for s in cuts:
		if float(s) > y0 + 1.0 and float(s) < y1 - 1.0:
			ys.append(float(s))
	ys.sort()
	var out: Array = [ys[0]]
	for y in ys:
		if float(y) > float(out[out.size() - 1]) + 1.0:
			out.append(y)
	if float(out[out.size() - 1]) < y1:
		out[out.size() - 1] = y1
	return out


## A straight cylinder / frustum profile: radius r0 at y0 to r1 at y1.
static func cone(y0: float, r0: float, y1: float, r1: float) -> Callable:
	var slope := (r1 - r0) / maxf(y1 - y0, 1e-6)
	var nm := Vector2(1.0, -slope).normalized()
	return func(y: float) -> Array: return [lerpf(r0, r1, clampf((y - y0) / (y1 - y0), 0.0, 1.0)), nm.x, nm.y]


# -------------------------------------------------------------------------------------------
# tapered prisms and tubes (flat faces)

## A closed tapered prism: the convex footprint pts0 (plan points x, d relative to `c`) at y0
## turning into pts1 (same count, same order) at y1. Sides cut at the gradient stops.
func taper(pts0: Array, pts1: Array, y0: float, y1: float, sh, top := true, bottom := true) -> void:
	var n := pts0.size()
	var ys: Array = _ys(y0, y1)
	var mid := Vector2.ZERO
	for p in pts0:
		mid += p
	mid = mid / float(n) + c
	for k in ys.size() - 1:
		var ta := (float(ys[k]) - y0) / (y1 - y0)
		var tb := (float(ys[k + 1]) - y0) / (y1 - y0)
		for i in n:
			var j := (i + 1) % n
			var a0: Vector2 = (pts0[i] as Vector2).lerp(pts1[i], ta) + c
			var a1: Vector2 = (pts0[j] as Vector2).lerp(pts1[j], ta) + c
			var b0: Vector2 = (pts0[i] as Vector2).lerp(pts1[i], tb) + c
			var b1: Vector2 = (pts0[j] as Vector2).lerp(pts1[j], tb) + c
			var q := PackedVector3Array([Vector3(a0.x, ys[k], -a0.y), Vector3(a1.x, ys[k], -a1.y), Vector3(b1.x, ys[k + 1], -b1.y), Vector3(b0.x, ys[k + 1], -b0.y)])
			var nn := Builder.newell(q).normalized()
			var o := (a0 + a1) * 0.5 - mid
			if Vector2(nn.x, -nn.z).dot(o) < 0.0:
				nn = -nn
			b.quad(q[0], q[1], q[2], q[3], sh, nn)
	for cap in [[top, pts1, y1, Kit.N_UP], [bottom, pts0, y0, Kit.N_DOWN]]:
		if not cap[0]:
			continue
		var ring := PackedVector3Array()
		for p in cap[1]:
			ring.append(Vector3(p.x + c.x, cap[2], -(p.y + c.y)))
		b.poly(ring, PP.DEEP, cap[3])


## A closed square tube swept along a polyline of world points lying in one vertical plane
## (cables, the gallery, ducts): half width hw across the plane, half height hh up. Ends capped.
func tube(nodes: Array, hw: float, hh: float, sh) -> void:
	var n := nodes.size()
	var p0: Vector3 = nodes[0]
	var p1: Vector3 = nodes[n - 1]
	var dir := Vector3(p1.x - p0.x, 0.0, p1.z - p0.z).normalized()
	var s := Vector3(-dir.z, 0.0, dir.x)
	var u := Vector3.UP
	var rings: Array = []
	for p: Vector3 in nodes:
		rings.append([p - s * hw - u * hh, p + s * hw - u * hh, p + s * hw + u * hh, p - s * hw + u * hh])
	for i in n - 1:
		var ra: Array = rings[i]
		var rb: Array = rings[i + 1]
		var t: Vector3 = (nodes[i + 1] - nodes[i]).normalized()
		var nt := (u - t * u.dot(t)).normalized()
		var ns := [-nt, s, nt, -s]     # bottom, side +s, top, side -s
		for k in 4:
			var j := (k + 1) % 4
			b.quad(ra[k], ra[j], rb[j], rb[k], sh, ns[k])
	var t0: Vector3 = (nodes[1] - nodes[0]).normalized()
	var t1: Vector3 = (nodes[n - 1] - nodes[n - 2]).normalized()
	b.quad(rings[0][0], rings[0][1], rings[0][2], rings[0][3], sh, -t0)
	b.quad(rings[n - 1][0], rings[n - 1][1], rings[n - 1][2], rings[n - 1][3], sh, t1)
