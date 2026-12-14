extends "res://lysandre/kit.gd"
## FORM   A bowed salon held by two sweeping stone brackets. The roof steps
##        into a faceted skylight. A three-tier chandelier hangs from the hub.
## LIGHT  The glow is concentrated at the centre of each curved window and
##        reflected in the gilded reveals and underside of the drum.
## CLEAR  The low point of the pendant stays well above the flight passage.


func build(builder) -> void:
	start(builder)
	var y := P.salon_y()
	var r := P.SALON_R
	# Both sides of the arch return into the stone of the residential wings.
	for s in SIGNS:
		var profile := [[20 * s, 0], [20 * s, -44], [17 * s, -44]]
		for i in range(1, 13):
			var a := i * PI / 24
			profile.append([17 * s * cos(a), -44 + 36 * sin(a)])
		profile.append([0, 0])
		relief(U * y, Z, profile, -12, 12, stone(P.PIER))
		var bevel := []
		for i in 13:
			var a := i * PI / 24
			bevel.append([17 * s * cos(a), -44 + 36 * sin(a)])
		for i in range(12, -1, -1):
			var a := i * PI / 24
			bevel.append([19 * s * cos(a), -44 + 38 * sin(a)])
		relief(U * y, Z, bevel, -12.35, 12.35, stone(TRIM))
	drum(0, 0, y - 15, y - 4, 8, r + 1.5, _soffit, 32)
	drum(0, 0, y - 4, y - 2, r + 1.5, r + 1.5, stone(P.PIER), 32)
	drum(0, 0, y - 2, y, r + 2.2, r + 2.2, stone(TRIM), 32)
	drum(0, 0, y, y + 23, r, r, stone(INK), 32)
	for s in SIGNS:
		_gallery(y, s)
	drum(0, 0, y + 23, y + 25, r + 2.2, r + 2.2, stone(TRIM), 32)
	drum(0, 0, y + 25, y + 29, r + 1.5, r + 1.5, stone(P.PIER), 32)
	drum(0, 0, y + 29, y + 31, r + 1.0, r + 1.0, stone(P.WALL), 32)
	for i in 4:
		var w := 17.5 - 3 * i
		drum(0, 0, y + 31 + i * 2, y + 33 + i * 2, w, w - 1.6, stone(P.PIER), 16)
	drum(0, 0, y + 39, y + 41, 5, 5, Color("#946337"), 12)
	drum(0, 0, y + 41, y + 42, 5.5, 5.5, stone(TRIM), 12)
	_chandelier(y - 15)


func _soffit(p: Vector3, n: Vector3) -> Color:
	var d := Vector2(p.x, p.z).length()
	return P.Light.add(P.stone_col(P.WALL_X, p, n), 0.45 * (1.0 - smoothstep(7, 18, d)))


func _gallery(y: float, s: float) -> void:
	var r := P.SALON_R
	var a := PI / 32
	# Glass lies on the chords of the drum. The arrises carry projecting ribs.
	for i in range(-5, 6):
		var n := Vector3(sin(i * 2 * a), 0, cos(i * 2 * a) * s)
		var c := U * y + n * (r * cos(a))
		var power := 0.19 + 0.59 * (1.0 - smoothstep(0, 4, abs(i)))
		var lit := P.Light.add(P.PIER, power * 0.24)
		slab(c, n, -2.02, 2.02, 0, 3.2, -0.5, 0.68, lit)
		slab(c, n, -2.02, 2.02, 19.8, 23, -0.5, 0.68, lit)
		glass(c + U * 3.2 + n * 0.07, n, 3.62, 16.6, 1, 3, power, P.LIT_HOT, 0.009)
		var k := P.Light.add(P.WALL, power * 0.4)
		var shade := func(_p: Vector3, normal: Vector3) -> Color:
			return P.PIER if normal.dot(n) > 0.8 else k
		for side in SIGNS:
			slab(c, n, side * 1.76, side * 2.08, 0, 23, -0.38, 1.18, shade)
		if i % 2 == 0:
			slab(c, n, -0.15, 0.15, 3.2, 19.8, 0, 0.34, P.DEEP)
	# A projecting lozenge closes the cornice over the centre window.
	var front := Z * s
	relief(U * (y + 26) + front * r, front, [[-3, 0], [0, -5], [3, 0], [0, 5]], -0.4, 2.25, stone(TRIM))
	crystal(U * (y + 26) + front * (r + 2.35), 1.25, 6.5, 0.88)
	b.glow(U * (y + 26) + front * (r + 3.6), 7, P.LIT, 0.25)


func _chandelier(y: float) -> void:
	drum(0, 0, y - 2, y, 7.8, 8.6, Color("#9b6b42"))
	drum(0, 0, y - 8, y - 2, 1.3, 1.8, stone(P.PIER), 12)
	drum(0, 0, y - 32, y - 6, 0.56, 0.56, Color("#a07146"), 8)
	for tier in 3:
		var r := 9.0 - tier * 2.8
		var h := y - 8.0 - tier * 8.0
		var count := 16 - tier * 4
		drum(0, 0, h, h + 1.2, r, r + 0.25, P.Light.add(P.PIER, 0.37), count)
		drum(0, 0, h + 1.2, h + 2, r + 0.25, r - 1.0, P.Light.add(P.PIER, 0.1), count)
		for i in count:
			var theta := TAU * (i + 0.5) / count
			var x := sin(theta) * (r - 0.44)
			var z := cos(theta) * (r - 0.44)
			var len := 7.8 if i % 2 == 0 else 5.3
			if tier == 0 and i % 2 == 0:
				drum(x, z, h + 1.2, y + 2, 0.14, 0.14, TRIM, 6)
			drum(x, z, h - 1.5, h, 0.17, 0.17, TRIM, 6)
			crystal(Vector3(x, h - 0.9 - len / 2, z), 0.77, len, 1.22)
		b.glow(Vector3(0, h - 2, r), r + 5, P.LIT, 0.27)
		b.glow(Vector3(0, h - 2, -r), r + 5, P.LIT, 0.27)
	crystal(Vector3(0, y - 35, 0), 1.65, 10, 1.6)
