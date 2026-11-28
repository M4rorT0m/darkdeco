extends RefCounted
## FLOOR: the hall's polished floor, the plane y = 0, with its stone inlay, and the floor of
## the far left bay (under the left gallery, d 70..145).
##
## Base: dark blue-slate, darker toward the entry camera and toward the sides of the view
## (colors sampled on the concept between the reflections). NO reflections and no amber
## streaks are painted here: the mirrored floor is a separate layer (actors/reflection.gd),
## and the warm pool around the detective belongs to the left owner.
##
## Inlay (flat strips at y 0.004; the arch owner's far floor lies at 0.006, the reflection
## gloss at 0.008), traced from the concept and unprojected onto the floor (plan: x, depth d):
##   * the big arc low in the frame: a ring segment of a long oval medallion around
##     (-2.4, 14.1), half axes 4.70 x 10.55 (outer) and 3.96 x 9.78 (inner)
##   * long straight rays that fan out from the far end of the hall toward the camera:
##     L1, L2 (left), B1, B2 (toward the dais), R1, R2 (right of the dais)
##   * cross lines: T in front of the dais (d 41.9), X (d 35.2 -> 32.3, kinked at R1's foot), Y
## The inlay is a lighter, neutral stone (concept: #2f2f2e on the arc, #302c2b on L1), dimmer
## toward the edges of the view, and it catches the light: a warm grey-amber under the
## chandelier (the arc glows at u 950..1200) and in the lit middle of the hall. The two thin
## lines near the dais are brass (concept: 1 to 2 px, #5d3c27 .. #664330).

const K = preload("res://casino/regions/kit.gd")

const X0 := -45.0
const X1 := 40.0
const D_NEAR := -5.0      ## z = +5, behind the entry camera
const D_FAR := 70.0
const Y_INLAY := 0.004
## the far left bay (the arch owner's far floor starts at x -17.5)
const BAY_X1 := -17.5
const BAY_D1 := 145.0

const STONE := Color("#2e2d2d")      ## the inlay stone, unlit
const LIT := Color("#7a4d31")        ## the same stone in full warm light (concept (1000, 795) #74482e)
const STONE_R := Color("#3d3632")    ## the two rays right of the dais (seen: #373331 at (1262, 662))
const BRASS := Color("#8a5634")      ## the thin lines by the dais (seen: #664330 at (1200, 643))
const SEAM := Color("#10181f")       ## the dark joint along a band's edge

## the oval medallion of the arc (fitted to 19 edge points of the concept, rms 3 px)
const ARC_C := Vector2(-2.415, 14.07)
const ARC_OUT := Vector2(4.70, 10.55)
const ARC_IN := Vector2(3.96, 9.78)

## B1's center line in plan (x, d), from the concept: (420,940.5) (480,906.7) (534,873.3)
## (591.5,840) (700,778) (800,727) (880,685.5), then the junction with X at (905,678.8)
const B1 := [Vector2(-4.85, 6.0), Vector2(-4.095, 16.43), Vector2(-3.788, 20.67), Vector2(-3.478, 24.57),
	Vector2(-3.0, 29.1), Vector2(-2.474, 34.22), Vector2(-2.21, 35.23)]


func build(b) -> void:
	K.begin(b)
	_slab(b)
	_far_left_bay(b)
	_arc(b)
	_lines(b)


## entry-frame pixel of a floor point (clamped in front of the camera)
static func _px(p: Vector3) -> Vector2:
	var d: float = maxf(-p.z, 9.0)
	return Vector2(K.U0 + p.x * K.F / d, K.V0 + K.EYE * K.F / d)


## final floor color at a world point: a ramp over the entry-frame row of its depth, darker
## toward the left and right of the view low in the frame (where the dark walls stand over it)
static func floor_col(p: Vector3) -> Color:
	var q: Vector2 = _px(p)
	var c: Color = K.ramp(q.y, [[560.0, "#1c252b"], [650.0, "#1e262c"], [718.0, "#1b2329"], [800.0, "#192229"],
		[874.0, "#161f27"], [941.0, "#141d25"], [1150.0, "#10181f"]])
	var side: float = maxf(smoothstep(1300.0, 1560.0, q.x), 1.0 - smoothstep(160.0, 480.0, q.x))
	var near: float = smoothstep(650.0, 730.0, q.y)
	return c.lerp(Color("#0f1820"), 0.72 * side * near)


## how much warm light an inlay stone catches at entry-frame pixel q (0..1): the chandelier's
## light on the hall's axis, and the lit middle of the hall around the detective and at the
## foot of the stairs (the left owner's lanterns)
static func glow(q: Vector2) -> float:
	var low: float = 1.0 - smoothstep(880.0, 941.0, q.y)
	var g: float = exp(-pow((q.x - 1065.0) / 85.0, 2.0)) * low
	var sv: float = 60.0 if q.y < 750.0 else 45.0
	g += 0.5 * exp(-pow((q.x - 700.0) / 190.0, 2.0) - pow((q.y - 750.0) / sv, 2.0))
	g += 0.35 * exp(-pow((q.x - 390.0) / 150.0, 2.0) - pow((q.y - 678.0) / 32.0, 2.0))
	return clampf(g, 0.0, 1.0)


## final inlay color at a world point. k = strength (1 = the full material). tone = null: the
## stone, dimmer toward the edges of the view; else a fixed material color. lit: it catches
## the warm light (glow).
static func inlay_col(p: Vector3, k: float, tone = null, lit: bool = true) -> Color:
	var q: Vector2 = _px(p)
	var c: Color
	if tone == null:
		# dimmer toward the left and right edge of the view and toward the camera
		var edge: float = smoothstep(0.0, 150.0, q.x) * (1.0 - smoothstep(1150.0, 1450.0, q.x)) * (1.0 - 0.4 * smoothstep(880.0, 941.0, q.y))
		c = floor_col(p).lerp(STONE, (0.3 + 0.7 * edge) * k)
	else:
		c = floor_col(p).lerp(tone as Color, k)
	return c.lerp(LIT, glow(q) * k) if lit else c


func _slab(b) -> void:
	var shade := func(p: Vector3, _n: Vector3) -> Color: return floor_col(p)
	var xs: Array = [X0, -34.0, -26.0, -20.0]
	var x := -17.0
	while x <= 11.0:
		xs.append(x)
		x += 1.0
	xs.append_array([14.0, 20.0, 28.0, X1])
	var ds: Array = [D_NEAR, 4.0, 9.0, 12.0]
	var d := 14.0
	while d <= 44.0:
		ds.append(d)
		d += 2.0
	ds.append_array([48.0, 52.0, 57.0, 63.5, D_FAR])
	for j in range(ds.size() - 1):
		for i in range(xs.size() - 1):
			b.quad(Vector3(xs[i], 0.0, -ds[j]), Vector3(xs[i + 1], 0.0, -ds[j]), Vector3(xs[i + 1], 0.0, -ds[j + 1]), Vector3(xs[i], 0.0, -ds[j + 1]),
				shade, Vector3.UP)


## The floor of the far left bay, under the left gallery (x < -17.5, d 70..145; seen from the
## mid pose). It takes the lighter, hazier tone of the far zone: the same ramp as the arch
## owner's far floor at its left edge (arch.gd _far_floor_col), fading in from the hall floor.
func _far_left_bay(b) -> void:
	var shade := func(p: Vector3, _n: Vector3) -> Color:
		var d: float = -p.z
		var v: float = K.V0 + K.EYE * K.F / d
		var far: Color = Color("#242d33").lerp(Color("#2a363d"), 0.6 * clampf((v - 520.0) / 45.0, 0.0, 1.0))
		return Color("#1c252b").lerp(far, smoothstep(D_FAR, 77.0, d))
	var ds: Array = [D_FAR, 73.0, 77.0, 85.0, 95.0, 107.0, 119.0, 131.0, BAY_D1]
	var xs: Array = [X0, -34.0, -26.0, BAY_X1]
	for j in range(ds.size() - 1):
		for i in range(xs.size() - 1):
			b.quad(Vector3(xs[i], 0.0, -ds[j]), Vector3(xs[i + 1], 0.0, -ds[j]), Vector3(xs[i + 1], 0.0, -ds[j + 1]), Vector3(xs[i], 0.0, -ds[j + 1]),
				shade, Vector3.UP)


static func _w(q: Vector2) -> Vector3:
	return Vector3(q.x, Y_INLAY, -q.y)


## a straight strip in plan from a to c (x, depth), widths wa / wc (m), strength k0 at a ..
## k1 at c; fade (m) lets an end die away into the floor; off = sideways shift (m, to the
## right of a -> c); tone, lit: see inlay_col
func _strip(b, a: Vector2, c: Vector2, wa: float, wc: float, k0: float, k1: float, fade_a: float = 0.0, fade_c: float = 0.0, tone = null, off: float = 0.0, lit: bool = true) -> void:
	var length: float = a.distance_to(c)
	var dirv: Vector2 = (c - a) / length
	var nrm := Vector2(-dirv.y, dirv.x)
	if nrm.x < 0.0:
		nrm = -nrm
	a += nrm * off
	c += nrm * off
	var n: int = maxi(2, ceili(length / 0.5))
	var shade := func(p: Vector3, _n: Vector3) -> Color:
		var s: float = (Vector2(p.x, -p.z) - a).dot(dirv)
		var k: float = lerpf(k0, k1, clampf(s / length, 0.0, 1.0))
		if fade_a > 0.0:
			k *= smoothstep(0.0, fade_a, s)
		if fade_c > 0.0:
			k *= smoothstep(0.0, fade_c, length - s)
		return inlay_col(p, k, tone, lit)
	for i in n:
		var t0: float = float(i) / n
		var t1: float = float(i + 1) / n
		var p0: Vector2 = a.lerp(c, t0)
		var p1: Vector2 = a.lerp(c, t1)
		var h0: Vector2 = nrm * lerpf(wa, wc, t0) * 0.5
		var h1: Vector2 = nrm * lerpf(wa, wc, t1) * 0.5
		b.quad(_w(p0 - h0), _w(p0 + h0), _w(p1 + h1), _w(p1 - h1), shade, Vector3.UP)


## the ray B1: x of its center line at depth d
static func _b1_x(d: float) -> float:
	for i in range(B1.size() - 1):
		if d <= B1[i + 1].y or i == B1.size() - 2:
			return lerpf(B1[i].x, B1[i + 1].x, (d - B1[i].y) / (B1[i + 1].y - B1[i].y))
	return B1[B1.size() - 1].x


## The big arc: concept outer edge (730,775) (960,784) (1160,820) (1293,870) (1413,940),
## inner edge (860,793) (1047,813) (1160,850) (1287,940). It starts on the ray B1 and leaves
## the frame at the bottom; built on to the oval's widest point (never seen).
func _arc(b) -> void:
	var n := 72
	var t_end: float = deg_to_rad(108.0)
	var shade := func(p: Vector3, _n: Vector3) -> Color: return inlay_col(p, 1.0)
	for i in n:
		var t0: float = t_end * float(i) / n
		var t1: float = t_end * float(i + 1) / n
		var o0: Vector2 = _arc_pt(ARC_OUT, t0)
		var o1: Vector2 = _arc_pt(ARC_OUT, t1)
		var i0: Vector2 = _arc_pt(ARC_IN, t0)
		var i1: Vector2 = _arc_pt(ARC_IN, t1)
		b.quad(_w(i0), _w(o0), _w(o1), _w(i1), shade, Vector3.UP)


## point of an oval of the medallion at angle t (0 = its right flank, 90 deg = its far apex),
## cut off at the ray B1
static func _arc_pt(r: Vector2, t: float) -> Vector2:
	var q := Vector2(ARC_C.x + r.x * cos(t), ARC_C.y + r.y * sin(t))
	q.x = maxf(q.x, _b1_x(q.y))
	return q


func _lines(b) -> void:
	# --- rays on the left: wide bands that run toward the stairs' foot ---
	# L1: concept center (0,734.5) (100,719.5) (200,703.5) (300,687) (420,667); 9 px thick at
	# the frame's edge, 5 px from u 100 on (0.36 m)
	_strip(b, Vector2(-14.5, 18.3), Vector2(-11.33, 29.3), 0.62, 0.54, 1.0, 1.0)
	_strip(b, Vector2(-11.33, 29.3), Vector2(-10.75, 31.3), 0.54, 0.37, 1.0, 1.0)
	_strip(b, Vector2(-10.75, 31.3), Vector2(-7.95, 41.0), 0.37, 0.34, 1.0, 1.0, 0.0, 1.0)
	# L2: concept center (0,825) (100,799.5) (200,775.5) (240,766) (300,751) (467,712); 18 px
	# thick at the frame's edge, 12 px at u 240 (0.6 -> 0.48 m); it dies away past the detective
	_strip(b, Vector2(-10.29, 13.6), Vector2(-8.83, 21.49), 0.66, 0.60, 1.0, 1.0)
	_strip(b, Vector2(-8.83, 21.49), Vector2(-8.09, 25.5), 0.60, 0.48, 1.0, 1.0)
	_strip(b, Vector2(-8.09, 25.5), Vector2(-6.51, 34.0), 0.48, 0.40, 1.0, 0.9, 0.0, 3.0)
	# --- rays toward the dais ---
	# B1: 0.25 m wide near the camera, 0.21 further on, with a dark joint along its left edge
	for i in range(B1.size() - 1):
		var wa: float = 0.25 if B1[i].y < 19.0 else 0.215
		var wc: float = 0.25 if B1[i + 1].y < 19.0 else 0.215
		_strip(b, B1[i], B1[i + 1], wa, wc, 1.0, 1.0)
		_strip(b, B1[i], B1[i + 1], 0.035, 0.035, 0.75, 0.75, 0.0, 0.0, SEAM, -(wa + wc) * 0.25 - 0.017, false)
	# its thin, faint continuation up to the line in front of the dais: (905,679) -> (962,643)
	_strip(b, Vector2(-2.21, 35.23), Vector2(-1.70, 41.87), 0.12, 0.12, 0.3, 0.7)
	# B2: concept center (798,770) (845,740) (889,710) (927,681.5); from the arc to the cross line
	_strip(b, Vector2(-2.74, 23.6), Vector2(-1.80, 35.17), 0.19, 0.17, 1.0, 1.0)
	# --- right of the dais: two rays from the line T down to the cross line X ---
	# R1: concept center (1243,646) (1251,652) (1264,662) (1275,670) (1287,678), #373331
	_strip(b, Vector2(2.74, 41.87), Vector2(3.007, 34.54), 0.16, 0.19, 0.9, 0.9, 0.0, 0.0, STONE_R)
	# R2: concept center (1368,654) (1390,660) (1411,666) (1454,678) (1472,684), #36302d
	_strip(b, Vector2(4.17, 41.87), Vector2(5.43, 33.86), 0.22, 0.24, 0.85, 0.8, 0.0, 0.0, STONE_R)
	# --- thin lit cross lines: brass ---
	# T: in front of the dais, concept v 641..643 from u 860 to 1352: #5a3e30 .. #664330,
	# fading out toward both ends
	_strip(b, Vector2(-3.36, 41.87), Vector2(3.0, 41.87), 0.22, 0.22, 0.9, 0.9, 1.6, 0.0, BRASS)
	_strip(b, Vector2(3.0, 41.87), Vector2(4.58, 41.87), 0.22, 0.22, 0.9, 0.4, 0.0, 0.0, BRASS)
	# X: concept (905,678.8) #5d3c27, (1160,682.2), (1304,683.5) #40342b ...
	_strip(b, Vector2(-2.21, 35.23), Vector2(3.13, 34.52), 0.12, 0.12, 0.85, 0.65, 0.0, 0.0, BRASS)
	# ... then, as plain stone, (1504,687.2) (1660,693.5) #1b2124 and on to the bay wall
	_strip(b, Vector2(3.13, 34.52), Vector2(9.9, 32.34), 0.20, 0.26, 0.9, 0.8)
	# Y: concept (1484,688) -> (1672,702)
	_strip(b, Vector2(5.43, 33.86), Vector2(9.9, 29.3), 0.22, 0.22, 0.7, 0.6)
