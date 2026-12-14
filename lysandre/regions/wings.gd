extends "res://lysandre/kit.gd"
## FORM   Twin fluted wings. On each, the centre blade of a bay rises past
##        its neighbours and folds into a lantern with a cut glass top.
## LIGHT  Sparse apartment lights and two warm garden doors below the salon.
## CLEAR  The inner walls are flush at the salon crossing and garden gates.


func build(builder) -> void:
	start(builder)
	var y := P.garden_y()
	var h := P.salon_y() + 40.0 - y
	for s in SIGNS:
		var x: float = P.AXIS * s
		block(x, 0, P.WING_X, P.WING_Z, P.CORNER, y, y + h, stone())
		for face in SIGNS:
			_bay(Vector3(x, y, P.WING_Z * face), Z * face, h, int(s * face))
		_side(Vector3(x + P.WING_X * s, y, 0), X * s, h, int(s))
		_inward(Vector3(x - P.WING_X * s, y, 0), -X * s, h)
		_lantern(x, y + h)


func _bay(o: Vector3, n: Vector3, h: float, side: int) -> void:
	var t := U.cross(n)
	slab(o, n, -9.9, 9.9, 0, h - 1, -0.5, 0.3, stone(INK))
	for s in SIGNS:
		fin(o + t * (8.1 * s), n, 3.8, h - 7, 1.65, 5)
		fin(o + t * (2.85 * s), n, 2.45, h + 6, 2.9, 5)
		slab(o, n, 4.1 * s, 6.2 * s, 0.2, h - 10, 0.2, 0.37, stone(P.DEEP))
	var light: float = 5.15 * side
	strip(o + t * light + U * h * 0.61 + n * 0.34, n, 1.65, 17)
	strip(o - t * light + U * h * (0.14 if side > 0 else 0.32) + n * 0.34, n, 1.65, 11)
	# Recessed pendant over a row of dark two-storey loggias.
	for level in [0.07, 0.28, 0.49, 0.70]:
		var sill := h * float(level)
		slab(o, n, -1.6, 1.6, sill, sill + 1.6, 0.2, 2.25, stone(P.PIER))
		slab(o, n, -1.6, 1.6, sill + 1.6, sill + 2, 0.2, 2.32, stone(TRIM))
	strip(o + U * (h - 27) + n * 0.31, n, 2.28, 19, 0.88, 3)
	relief(o, n, [[-3, h + 1], [0, h - 8], [3, h + 1], [0, h + 8]], 0.24, 3.2, stone(TRIM))
	relief(o, n, [[-2, h + 1], [0, h - 5], [2, h + 1], [0, h + 6]], 3.1, 3.36, stone(P.WALL))


func _side(o: Vector3, n: Vector3, h: float, side: int) -> void:
	var t := U.cross(n)
	slab(o, n, -19.9, 19.9, 0, h - 6, -0.5, 0.16, stone(P.DEEP))
	for s in SIGNS:
		fin(o + t * 17.6 * s, n, 4.7, h - 10, 5, 13)
		fin(o + t * 10.2 * s, n, 5.3, h + 1, 4, 8)
		fin(o + t * 4.4 * s, n, 2.4, h + 5, 3.5, 5)
		strip(o + t * 14 * s + n * 0.14 + U * h * (0.31 if s * side > 0 else 0.76), n, 1.65, 15, 0.74)
		strip(o + t * 6.6 * s + n * 0.14 + U * h * (0.65 if s * side > 0 else 0.09), n, 1.45, 20, 0.56)
	fin(o, n, 5.6, h + 12, 5.5, 8)
	# One long illuminated lift slit under the blade's spearhead.
	strip(o + n * 5.56 + U * (h - 27), n, 1.65, 26, 0.9, 6)


func _inward(o: Vector3, n: Vector3, h: float) -> void:
	var t := U.cross(n)
	for s in SIGNS:
		for u in [8, 15, 19]:
			var stop := h - 88 if u == 8 else h - 1
			fin(o + t * u * s, n, 1.8, stop, 1.4, 3.0)
		strip(o + t * 11.5 * s + U * 39, n, 2.0, 15, 0.44)
	# Garden gates, cut from the same five-part screen as the upper salon.
	slab(o, n, -4.5, 4.5, 0, 19, -0.3, 0.18, INK)
	glass(o + n * 0.25, n, 6, 9.6, 4, 2, 0.91, P.LIT_HOT, 0.019)
	var src := Paint.segment(o + U * 2 + n, o + U * 9 + n, 14, 1.8, P.LIT)
	src.d0 = 3.1
	var sh := func(p: Vector3, normal: Vector3) -> Color:
		return Paint.shade(P.stone_col(P.PIER, p, normal), 1.0, [src], p, normal)
	for s in SIGNS:
		for i in 3:
			var u: float = (3.0 + i * 0.85) * s
			slab(o, n, u, u + s * 0.84, 0, 14 - i * 2.7, -0.25, 1.1 + i * 0.45, sh)
		slab(o, n, 0.12 * s, 0.21 * s, 1, 2.7, 0.23, 0.46, TRIM)
	slab(o, n, -3, 3, 4.7, 5.0, 0.21, 0.5, INK)
	slab(o, n, -3, 3, 9.6, 10.1, 0.12, 1.1, sh)
	crystal(o + U * 13.4 + n * 0.6, 1.1, 6.0, 0.8)
	Paint.spill(b, o - t * 5 + n * 0.3 + U * 9.5, t * 10, U * 10, 8, 8, n, [src])
	Paint.spill(b, o - t * 7, t * 14, n * 10, 14, 12, U, [src], 0.03)


func _lantern(x: float, y: float) -> void:
	block(x, 0, 12, 19, 5, y, y + 19, stone())
	# Successive folded leaves spring out of the setback to meet the
	# lantern. Their deep, unlit flutes are the negative of its glass.
	for n in [Z, -Z, X, -X]:
		var across := U.cross(n)
		var width := 19.0 if n.z else 12.0
		for i in range(-2, 3):
			var w := 2.45
			var base := Vector3(x, y, 0) + across * (2.62 * i)
			fin(base + n * width, n, w, 29 - 5 * absi(i), 2.6 - 0.42 * absi(i), 7)
			if i == 0:
				relief(base, n, [[-0.66, 1], [0.66, 1], [0.66, 20], [0, 25], [-0.66, 20]],
					width + 2.55, width + 2.75, stone(TRIM))
	block(x, 0, 9, 12, 5, y + 19, y + 36, stone(P.DEEP))
	drum(x, 0, y + 35, y + 39, 9, 7.6, Color("#785339"))
	var glass_light := func(p: Vector3, normal: Vector3) -> Color:
		var k := (p.y - y - 39.0) / 14
		return P.Light.add(P.DEEP, (1.22 - 0.77 * k) * (0.9 + 0.21 * normal.dot(P.Light.SKY)))
	drum(x, 0, y + 39, y + 53, 6.1, 5.2, glass_light, 12)
	# Each leaf catches more light as it rises to the glowing drum.
	var sh := func(p: Vector3, normal: Vector3) -> Color:
		var k := smoothstep(y + 27, y + 48, p.y)
		return P.Light.add(P.stone_col(P.PIER, p, normal), 0.37 * k * k)
	for i in 8:
		var angle := TAU * i / 8
		var n := Vector3(sin(angle), 0, cos(angle))
		var p := Vector3(x, y, 0)
		var reach := 14.5 if i % 4 == 0 else 11.7
		relief(p, n, [[-2.2, 0], [2.2, 0], [2.2, 31], [0, 38], [-2.2, 31]], 6, reach, sh)
		relief(p, n, [[-0.8, 35], [0.8, 35], [0.65, 54], [0, 57], [-0.65, 54]], 4.9, 6.4, sh)
	drum(x, 0, y + 53, y + 55, 6.8, 6.8, Color("#745334"), 12)
	drum(x, 0, y + 55, y + 61, 6.5, 3.2, stone(P.PIER), 12)
	drum(x, 0, y + 61, y + 72, 2.4, 1.1, stone(P.PIER), 8)
	crystal(Vector3(x, y + 71, 0), 1.42, 6, 1.3)
	for s in SIGNS:
		b.glow(Vector3(x, y + 45, 6.5 * s), 18, P.LIT, 0.26)
		var p := Vector3(x + 6.5 * s, y + 45, 0)
		var core := Color(P.LIT, 0.19)
		var clear := Color(P.LIT, 0)
		for j in 12:
			var a := TAU * j / 12
			var c := TAU * (j + 1) / 12
			b.glow_poly([p, p + Z * cos(a) * 15 + U * sin(a) * 18, p + Z * cos(c) * 15 + U * sin(c) * 18], [core, clear, clear])
