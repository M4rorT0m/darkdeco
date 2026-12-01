extends RefCounted
## PAINTED LIGHT of the casino tower's dock, crown and shaft (tower/regions/dock.gd, crown.gd,
## shaft.gd). No engine lights: every lit value is a vertex colour or an additive glow, computed
## here from a list of warm SOURCES, so all three regions follow one light model:
##
##   colour = base x ambient(y)  +  sum over sources of  warm x k(p, n)
##
##   ambient  the cool sky light: a soft vertical gradient per region (lighter up, darker down),
##            given by the caller as a multiplier on the base colour.
##   k        a source is a point or a segment with a core d0, a reach r and a strength s:
##            k = s / (1 + (d / d0)^2) x (1 - (d / r)^2)^2 x facing (inverse square, faded out
##            to 0 at r), d = the distance to the nearest point of the source,
##            facing = (n.l + wrap) / (1 + wrap), clamped (l = the direction to that point), so a
##            face turned toward the light takes it fully, a face seen edge-on a little, a face
##            turned away none.
## The warm term is added in LINEAR light (the glow shader adds in linear too), so a vertex lit
## by k looks the same as a flat face under an additive spill grid with alpha k.
## Two ways to apply it, from the same k: shade() on vertices (faces subdivided where a gradient
## must show), spill() as an additive grid laid just in front of a big flat face.

class Src:
	var a: Vector3
	var b: Vector3
	var r: float
	var s: float
	var col: Color
	var wrap: float
	var up := 1.0      ## k for points well above the source (a shade over a lamp: < 1)
	var d0: float      ## core distance: k = s / 2 at d0
	var sb := -1.0     ## a segment's strength at its b end (< 0: = s); s at a, linear between
	var mid: Vector3   ## (quick reject) the segment's middle and the squared radius of the
	var reach2: float  ## sphere round it that holds its whole reach r (r is fixed at _init)

	func _init(p_a: Vector3, p_b: Vector3, p_r: float, p_s: float, p_col: Color, p_wrap := 0.35) -> void:
		a = p_a
		b = p_b
		r = p_r
		s = p_s
		col = p_col
		wrap = p_wrap
		d0 = p_r * 0.15
		mid = (p_a + p_b) * 0.5
		var rc := p_r + (p_b - p_a).length() * 0.5
		reach2 = rc * rc


static func point(p: Vector3, r: float, s: float, col: Color, wrap := 0.35) -> Src:
	return Src.new(p, p, r, s, col, wrap)


static func segment(a: Vector3, b: Vector3, r: float, s: float, col: Color, wrap := 0.35) -> Src:
	return Src.new(a, b, r, s, col, wrap)


## The nearest point of a source to p.
static func nearest(src: Src, p: Vector3) -> Vector3:
	var ab := src.b - src.a
	var l2 := ab.length_squared()
	if l2 < 1e-8:
		return src.a
	return src.a + ab * clampf((p - src.a).dot(ab) / l2, 0.0, 1.0)


## k of one source at p on a face with normal n (n = ZERO: no facing term).
static func k(src: Src, p: Vector3, n: Vector3) -> float:
	# quick reject: outside the sphere round the segment that holds its whole reach
	if (p - src.mid).length_squared() >= src.reach2:
		return 0.0
	var ab := src.b - src.a
	var l2 := ab.length_squared()
	var tt := 0.0
	if l2 > 1e-8:
		tt = clampf((p - src.a).dot(ab) / l2, 0.0, 1.0)
	var v := src.a + ab * tt - p
	var d := v.length()
	if d >= src.r:
		return 0.0
	var q2 := d / src.d0
	var w := 1.0 - (d / src.r) * (d / src.r)
	var st := src.s if src.sb < 0.0 else lerpf(src.s, src.sb, tt)
	var kk := st / (1.0 + q2 * q2) * w * w
	if src.up < 1.0 and p.y > src.a.y:
		kk *= lerpf(1.0, src.up, clampf((p.y - src.a.y) / 1.5, 0.0, 1.0))
	if n != Vector3.ZERO and d > 1e-4:
		kk *= clampf((n.dot(v / d) + src.wrap) / (1.0 + src.wrap), 0.0, 1.0)
	return kk


## The summed warm light at p (linear rgb, not clamped).
static func warm(srcs: Array, p: Vector3, n: Vector3) -> Color:
	var acc := Color(0, 0, 0, 0)
	for src in srcs:
		var kk := k(src, p, n)
		if kk > 0.0:
			var c: Color = (src as Src).col.srgb_to_linear()
			acc += Color(c.r * kk, c.g * kk, c.b * kk, 0.0)
	return acc


## base (sRGB) x amb, plus the warm light of the sources; returns sRGB, alpha kept from base.
static func shade(base: Color, amb: float, srcs: Array, p: Vector3, n: Vector3) -> Color:
	var l := base.srgb_to_linear()
	var w := warm(srcs, p, n)
	var m := amb * amb   # amb is meant on the sRGB value: ~ squared in linear
	var o := Color(minf(l.r * m + w.r, 1.0), minf(l.g * m + w.g, 1.0), minf(l.b * m + w.b, 1.0)).linear_to_srgb()
	return Color(o.r, o.g, o.b, base.a)


## Additive spill grid on a flat face: origin + u * [0..1] + v * [0..1], nu x nv cells, laid
## `lift` m in front of the face (normal n). Each vertex carries the warm light of srcs there.
## fog_att: how much the city fog dims it (the glow shader's 4th parameter).
static func spill(b, origin: Vector3, u: Vector3, v: Vector3, nu: int, nv: int, n: Vector3, srcs: Array, lift := 0.06, fog_att := 1.0, gain := 1.0) -> void:
	var o := origin + n * lift
	var cu0 := Color(1.0, 0.0, 1.0, fog_att)
	var grid: Array = []
	var any := false
	for j in nv + 1:
		var row: Array = []
		for i in nu + 1:
			var p := o + u * (float(i) / nu) + v * (float(j) / nv)
			var w := warm(srcs, p - n * lift, n)
			# the glow adds srgb2lin(rgb) x alpha: carry the hue in rgb, the amount in alpha
			var mx := maxf(w.r, maxf(w.g, w.b))
			var c := Color(0, 0, 0, 0)
			if mx > 1e-4:
				var hue := Color(w.r / mx, w.g / mx, w.b / mx).linear_to_srgb()
				c = Color(hue.r, hue.g, hue.b, clampf(mx * gain, 0.0, 1.0))
				any = true
			row.append([p, c])
		grid.append(row)
	if not any:
		return
	for j in nv:
		for i in nu:
			var q00: Array = grid[j][i]
			var q10: Array = grid[j][i + 1]
			var q11: Array = grid[j + 1][i + 1]
			var q01: Array = grid[j + 1][i]
			if (q00[1] as Color).a + (q10[1] as Color).a + (q11[1] as Color).a + (q01[1] as Color).a < 1e-4:
				continue
			for t in [[q00, q10, q11], [q00, q11, q01]]:
				for vv in t:
					b.glowbuf.add_vertex(vv[0], n, vv[1], Vector2.ZERO, Vector2.ZERO, cu0)
