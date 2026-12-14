extends "res://lysandre/kit.gd"
## FORM   Air plant below the arrival cornice. The two fan casings pick up the
##        flutes and long pendant cut of the residential wings. The return
##        pipes move out to the corners, leaving the central landing clear.
## LIGHT  A few ducts have a low glow behind their vanes. The rest catch sky.
## LIMIT  59.4 m from the axis. The first central fan sits below both corbels.

const RUBBER := Color("#080f14")
const IRON := Color("#152228")
const STEEL := Color("#354c56")
const SEGMENTS := 32


func build(builder) -> void:
	start(builder)
	var sill := minf(P.layer_y(1) * 0.41, P.layer_y(1) - 34.0)
	for n in [Z, X, -Z, -X]:
		var t := U.cross(n)
		var head := P.fan_y(n)
		for s in SIGNS:
			var axis: Vector3 = t * P.AXIS * s
			if n == Z or s > 0.0:
				_turbine(axis + U * head, n, s, 0.31 if n == Z else 0.0)
			else:
				_grille(axis + U * head, n)
			_feed(n, t * s, head, sill)
			# The two south flutes have no windows. On the other faces put
			# the narrow outlets in the gap between the service lights.
			var level: float = P.layer_y(1) + (45 if s > 0 else -9)
			if n != Z:
				level = P.layer_y(1) + (65 if s > 0 else -6)
			if level < head - 40 and level > 52:
				_exchanger(axis + U * level, n, t * s, n == Z and s < 0)
				if n == Z or s > 0:
					_hoses(n, t * s, level - 22)
		if n == Z and head > P.layer_y(1) + 71:
			_canopy_vent(U * (P.entry_y() - 6))
		if n == Z or n == -Z:
			_turbine(U * sill, n, -1.0, 0.13 if n == Z else 0.0)
		else:
			_grille(U * sill, n)
		_basement(n, sill)


## A cornice vent above the valet entry. Each folded slat narrows towards
## the pendant. Below it the centre line is unbroken down to the fanlight.
func _canopy_vent(o: Vector3) -> void:
	relief(o, Z, [[-10, 0.1], [10, 0.1], [10, -21], [0, -46], [-10, -21]],
			45.6, 51, stone(P.PIER))
	relief(o, Z, [[-8.5, 0.1], [8.5, 0.1], [8.5, -20], [0, -39], [-8.5, -20]],
			50.8, 51.6, INK)
	for i in 8:
		var y := -3.2 - i * 3.28
		var w := 8.44 - maxf(0, -y - 19) * 0.54
		relief(o + U * y, Z, [[-w, 0], [0, -6.4], [w, 0], [w, -1.65],
				[0, -8.05], [-w, -1.65]], 51.4, 53.2, stone(STEEL))
	relief(o, Z, [[-1.1, 0.12], [1.1, 0.12], [1.1, -39], [0, -49], [-1.1, -39]],
			49.8, 53.56, stone(P.PIER))
	slab(o, Z, -10.3, 10.3, -2.6, 0.1, 50.8, 54.2, stone(P.WALL))


## This clipped escutcheon closes the slot between the flutes. A long centre
## rib and two half-length ribs run out below it like the drops over the doors.
func _seat(o: Vector3, n: Vector3) -> void:
	relief(o, n, [[-11, 9], [-8, 12], [8, 12], [11, 9], [11, -7],
			[4, -14], [0, -21], [-4, -14], [-11, -7]], P.CORE - 0.2, 55.1, stone(P.WALL))
	relief(o, n, [[-10.2, 6], [-6, 10.2], [6, 10.2], [10.2, 6],
			[10.2, -6], [0, -16.2], [-10.2, -6]], 54.9, 55.6, stone(INK))
	for i in range(-1, 2):
		var length := 28 - 9 * absi(i)
		var root := o + U.cross(n) * i * 2.45
		relief(root, n, [[-0.98, -8], [0.98, -8], [0.98, 3 - length], [0, -length],
				[-0.98, 3 - length]], 51.0, 55.84, stone(STEEL if i == 0 else P.PIER))


func _grille(o: Vector3, n: Vector3) -> void:
	_seat(o, n)
	for i in 8:
		var y := 8.2 - i * 2.32
		var w := 8.5 - maxf(0, absf(y) - 5)
		slab(o, n, -w, w, y - 1.18, y, 55.4, 57.4, stone(P.PIER))
		slab(o, n, -w, w, y - 0.27, y, 57.3, 57.55, stone(TRIM))
	for s in SIGNS:
		slab(o, n, s * 1.1, s * 1.58, -9.65, 9.84, 55.55, 57.8, stone(P.WALL))


## A slimmer, two-part outlet straddles the slot in a pier. A pair of
## bypasses leave the head, sweep round the slats and return to the sill.
func _exchanger(o: Vector3, n: Vector3, t: Vector3, lit: bool) -> void:
	relief(o, n, [[-5, 6], [0, 11], [5, 6], [5, -24], [0, -33], [-5, -24]],
			51.4, 55.12, stone(P.WALL))
	slab(o, n, -3.86, 3.86, -22, 6, 55, 55.4, INK)
	if lit:
		var glow := func(p: Vector3, _norm: Vector3) -> Color:
			return P.Light.add(INK, 0.32 * clampf((p.y - o.y + 21) / 24, 0, 1))
		slab(o, n, -3.45, 3.45, -20.5, 2, 55.25, 55.46, glow)
	for i in 8:
		var y := 2.0 - i * 2.96
		var tint := P.Light.add(P.PIER, 0.046 * (1 - i / 8.0) if lit else 0)
		slab(o, n, -3.83, 3.83, y - 1.66, y, 55.35, 56.7, stone(tint))
	for y in [4.1, -22.1]:
		slab(o, n, -5.32, 5.32, y - 1.86, y + 1.86, 54.45, 57.25, stone(P.PIER))
		slab(o, n, -5.32, 5.32, y + 1.25, y + 1.65, 57.15, 57.4, stone(TRIM))
	for sign_x in SIGNS:
		_pipe(n, t * sign_x, 56.0, 0.86, stone(INK), 8.68,
				Vector2(4.85, 4.1), Vector2(4.85, -22.1), 3.4, o)
		slab(o, n, sign_x * 5.75, sign_x * 7.85, -10.5, -8.7, 51, 56.65, stone(P.PIER))
		var collar: Vector3 = o + t * sign_x * 8.68 + n * 56
		drum(collar.x, collar.z, o.y - 10.65, o.y - 8.55, 1.23, 1.23, stone(STEEL), 8)


## Section of a turned, hollow casing, from the throat to the outer wall.
## Each pair is (radius, projection). Sweep a closed profile, including its
## underside, so the recess is visible from a grazing angle in flight.
func _rim(o: Vector3, n: Vector3, heat: float) -> void:
	var profile := [Vector2(7.7, 55.65), Vector2(7.7, 58.55), Vector2(8.15, 59.0),
			Vector2(9.12, 59.0), Vector2(9.45, 59.26), Vector2(9.82, 59.26),
			Vector2(9.82, 55.65)]
	var t := U.cross(n)
	var throat := func(p: Vector3, norm: Vector3) -> Color:
		var fade := clampf((58.9 - p.dot(n)) / 2.6, 0, 1)
		return P.Light.add(_stone(p, norm, IRON), heat * fade * 0.44)
	var shades := [throat, stone(TRIM), stone(P.PIER), stone(IRON),
			stone(STEEL), stone(P.WALL), stone(INK)]
	var a := t
	for i in SEGMENTS:
		var c := t.rotated(n, TAU * (i + 1) / SEGMENTS)
		var ray := (a + c).normalized()
		for j in profile.size():
			var p: Vector2 = profile[j]
			var q: Vector2 = profile[(j + 1) % profile.size()]
			var norm := (ray * (p.y - q.y) + n * (q.x - p.x)).normalized()
			b.quad(o + a * p.x + n * p.y, o + c * p.x + n * p.y,
					o + c * q.x + n * q.y, o + a * q.x + n * q.y, shades[j], norm)
		a = c


func _disc(o: Vector3, n: Vector3, r: float, back: float, front: float, shade, steps := 12) -> void:
	var profile := []
	for i in steps:
		var a := TAU * i / steps
		profile.append([r * cos(a), r * sin(a)])
	relief(o, n, profile, back, front, shade)


func _turbine(o: Vector3, n: Vector3, turn: float, heat: float) -> void:
	_seat(o, n)
	_rim(o, n, heat)
	var cavity := func(p: Vector3, _norm: Vector3) -> Color:
		return P.Light.add(RUBBER, heat * lerpf(1, 0.095, clampf((p.y - o.y + 8) / 16, 0, 1)))
	_disc(o, n, 8.3, 55.4, 56.0, cavity, SEGMENTS)
	var vane := func(p: Vector3, norm: Vector3) -> Color:
		if norm.dot(n) > 0.9:
			return _stone(p, norm, IRON if heat > 0 else STEEL)
		return P.Light.add(INK, heat * 0.32 * maxf(0, -norm.y))
	# A broad swept tip, a narrow root under the boss. The two wings have
	# opposite pitches. The motor cap and the vane tips sit behind the lip.
	for i in 9:
		var profile := []
		for pt in [Vector2(1.25, -0.21), Vector2(4.5, -0.08), Vector2(7.05, 0.23),
				Vector2(7.32, 0.54), Vector2(7.13, 0.71), Vector2(4.2, 0.37), Vector2(1.25, 0.26)]:
			var a: float = TAU * i / 9 + turn * pt.y
			profile.append([pt.x * cos(a), pt.x * sin(a)])
		relief(o, n, profile, 55.93, 57.41, vane)
	_disc(o, n, 2.13, 55.95, 57.65, stone(INK))
	_disc(o, n, 1.84, 57.61, 58.45, stone(STEEL))
	_disc(o, n, 1.37, 58.4, 58.77, stone(P.WALL))


## A pair of quarter bends joined by a vertical run. Work in a single plane
## parallel to the façade, so the cross section cannot flip at an elbow.
## Both ends enter solid housings. Only the two end rings need caps.
func _pipe(n: Vector3, t: Vector3, depth: float, radius: float, shade,
		x: float, high: Vector2, low: Vector2, bend: float, origin := Vector3.ZERO) -> void:
	var centers := PackedVector2Array([high])
	for end in [high, low]:
		var sign_x := signf(end.x - x)
		var sign_y := 1.0 if end == high else -1.0
		var pivot: Vector2 = end + Vector2(x - end.x + sign_x * bend, -sign_y * bend)
		for j in 5:
			var a := PI * 0.125 * (j if end == high else 4 - j)
			var radial := Vector2(-sign_x * sin(a), sign_y * cos(a))
			centers.append(pivot + radial * bend)
	centers.append(low)
	_sweep(origin + n * depth, n, t, centers, radius, shade)


## Two flexible lines hang from the bottom of the narrow outlet to a socket
## on the corner main. Give the smaller return a little more slack.
func _hoses(n: Vector3, t: Vector3, y: float) -> void:
	var o := U * y + n * 56
	slab(o + t * 46.5, n, -2.35, 2.35, -4.5, -1.6, -2.4, 2.35, stone(P.PIER))
	for i in 2:
		var a := Vector2(P.AXIS + 2.8 - i * 1.7, -1.4)
		var c := Vector2(44.6, -2.35 - i * 1.38)
		var centers := PackedVector2Array()
		for j in 17:
			centers.append(a.bezier_interpolate(a + Vector2(0, -13 - i * 4),
					c + Vector2(-4, -11 - i * 3), c, j / 16.0))
		_sweep(o, n, t, centers, 0.39 - i * 0.14, RUBBER)


func _sweep(o: Vector3, n: Vector3, t: Vector3, centers: PackedVector2Array,
		radius: float, shade) -> void:
	var previous := PackedVector3Array()
	var steps := 8 if radius > 0.65 else 6
	for i in centers.size():
		var p := o + t * centers[i].x + U * centers[i].y
		var a := centers[i] - centers[maxi(0, i - 1)]
		var c := centers[mini(centers.size() - 1, i + 1)] - centers[i]
		var tangent := (a.normalized() + c.normalized()).normalized()
		var v := t * tangent.y - U * tangent.x
		var ring := PackedVector3Array()
		for j in steps:
			var theta := TAU * (j + 0.5) / steps
			ring.append(p + (n * cos(theta) + v * sin(theta)) * radius)
		if i == 0:
			b.poly(ring, shade, -t * tangent.x - U * tangent.y)
		else:
			b.loft(ring, previous, shade, false)
		if i == centers.size() - 1:
			b.poly(ring, shade, t * tangent.x + U * tangent.y)
		previous = ring


## Outer main and smaller returns. Pipe saddles are sunk into the stone,
## with a dark strap either side of the joint. No pipes cross a window.
func _feed(n: Vector3, t: Vector3, head: float, sill: float) -> void:
	var foot := P.ground_y()
	var lead := t.x + t.z > 0
	var join := foot * (0.24 if lead else 0.34)
	var base := maxf(foot + 70, foot * (0.74 if lead else 0.82))
	var outer := 46.5
	var pipe := func(p: Vector3, norm: Vector3) -> Color:
		var glint := maxf(0, norm.dot((n - t).normalized()))
		return _stone(p, norm, IRON.lerp(TRIM, pow(glint, 6) * 0.83))
	var mount := t * P.AXIS
	var spans := [Vector2(head, base)]
	if join - base > 60:
		_grille(mount + U * join, n)
		spans = [Vector2(head, join + 3.3), Vector2(join - 3.3, base)]
	if lead:
		_turbine(mount + U * base, n, -1.0, 0)
	else:
		_grille(mount + U * base, n)
	for span in spans:
		_pipe(n, t, 55.8, 2.12, pipe, outer, Vector2(41, span.x), Vector2(41, span.y), 4.65)
		for end in [span.x, span.y]:
			slab(t * (P.AXIS + 10.5) + U * end, n, -0.78, 0.78, -2.6, 2.6, 53, 58.2, stone(P.PIER))
		var count := maxi(2, ceili((span.x - span.y) / 59.0))
		for i in count:
			var y := lerpf(span.x - 9, span.y + 9, float(i) / (count - 1))
			var o := t * outer + U * y + n * 55.8
			slab(o, n, -2.35, 2.35, -1.33, 1.33, -10.6, -0.75, stone(P.WALL))
			drum(o.x, o.z, y - 1.13, y + 1.13, 2.64, 2.64, stone(P.PIER), 8)
			drum(o.x, o.z, y + 0.94, y + 1.25, 2.76, 2.76, stone(STEEL), 8)
	# The lighter supply and two rubber returns sweep into the central plenum.
	_pipe(n, t, 52.3, 1.28, pipe, 16, Vector2(25, head + 4.7), Vector2(9, sill + 6), 5.3)
	for i in 2:
		var x := 18.75 + 1.63 * i
		_pipe(n, t, 53.0, 0.52 - i * 0.13, RUBBER, x,
				Vector2(24, head + 1.4 - i * 2.45), Vector2(8, sill + 3.3 - i * 2.12), 3.1)
	for y in [head - 12, lerpf(head, sill, 0.48), sill + 12]:
		slab(t * 18 + U * y, n, -4, 4, -0.83, 0.83, 49.7, 53.84, stone(P.WALL))
		slab(t * 18 + U * y, n, -4, 4, 0.4, 0.78, 53.8, 54, stone(STEEL))
	# Short crown ducts tie the fan casings back into the arrival floor.
	var top := P.entry_y() - 5.0
	for i in [-1, 0, 1]:
		var o: Vector3 = mount + t * (i * 3.15) + n * 53.6
		var r := 1.95 if i == 0 else 1.05
		drum(o.x, o.z, head + 11, top, r, r, pipe, 8)
	slab(mount, n, -6.5, 6.5, head + 11, head + 13.5, 51, 56.15, stone(P.PIER))


func _basement(n: Vector3, sill: float) -> void:
	var ground := P.ground_y()
	var middle := ground * (0.48 if n.x == 0 else 0.59)
	var lower := ground + 30.0
	_grille(U * lower, n)
	var spans := [Vector2(sill, lower)]
	if middle - lower > 55:
		_turbine(U * middle, n, 1.0, 0.0)
		spans = [Vector2(sill, middle), Vector2(middle, lower)]
	for s in SIGNS:
		var t: Vector3 = U.cross(n) * s
		for span in spans:
			_pipe(n, t, 53.7, 2.35, stone(IRON), 15.1, Vector2(8, span.x - 2.65), Vector2(9, span.y + 2.6), 5)
			_pipe(n, t, 53.9, 0.8, RUBBER, 19.3, Vector2(8, span.x - 7), Vector2(9, span.y + 7), 7)
			var count := maxi(2, ceili((span.x - span.y) / 68.0))
			for i in count:
				var h := lerpf(span.x - 17, span.y + 17, float(i) / (count - 1))
				slab(t * 16.3 + U * h, n, -5, 5, -1.7, 1.7, 49.6, 56.3, stone(P.PIER))
				slab(t * 16.3 + U * h, n, -5, 5, 0.8, 1.3, 56.2, 56.45, stone(STEEL))
		var pier := t * P.AXIS
		slab(pier, n, -11.2, 11.2, ground, lower + 11, 45, 55.6, stone(P.WALL))
		slab(pier, n, -12, 12, lower + 7, lower + 11, 45, 56.5, stone(P.PIER))
		slab(pier, n, -6.4, 6.4, ground, lower + 5, 55.5, 57, stone(P.PIER))
