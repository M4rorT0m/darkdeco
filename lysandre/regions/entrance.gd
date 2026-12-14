extends "res://lysandre/kit.gd"
## FORM   A fan of glass above five pairs of leaves. Tall folded stone blades
##        gather around a cut-glass pendant above the round arch.
## LIGHT  The deep arch picks up the shape of the fanlight. The canopy has a
##        luminous soffit, with two standing lamps marking the arrival lane.
## CLEAR  The wings start at |x| 14.7. Leave both outer bays open for arrivals.
const Letters = preload("res://press/letters.gd")
const SPRING := 23.0
const R := 9.0
const PORT := 6.0
const REACH := 14.2
const LAMP_X := 11.6

var o: Vector3
var lights := []


func build(builder) -> void:
	start(builder)
	o = Vector3(0, P.entry_y(), P.HOUSE_Z)
	lights = [
		P.Light.area(o + U * 2.7 + Z * 0.75, Z, X * 6.3, U * 2.6, 1.15, 6, Vector2(0.65, 0.2), 0.24),
		P.Light.area(o + U * 17 + Z * 0.44, Z, X * 8.9, U * 10.4, 1.0, 5, Vector2(0.8, 0.8), 0.18)]
	_screen(P.garden_y() - P.entry_y() - 17)
	_fan()
	_leaves()
	_marquee()
	_arrival()


func _lit(p: Vector3, n: Vector3) -> Color:
	var base := P.Light.lit(P.stone_col(P.PIER, p, n), p, n, lights)
	# Bounce from the facing reveal. Distance follows the circular head.
	var run := Vector2(p.x, maxf(0, p.y - o.y - SPRING)).length() - R
	var fade := 1.0 - smoothstep(0, 5.3, run)
	return P.Light.add(base, fade * fade * (0.14 if n.z > 0.8 else 0.26))


func _screen(h: float) -> void:
	# A broad pointed recess filled with narrow, progressively taller blades.
	relief(o, Z, [[-14, 0], [14, 0], [14, h - 36], [0, h], [-14, h - 36]], -0.2, 0.13, stone(P.DEEP))
	for i in range(-4, 5):
		var x := i * 3.0
		var height := h - 9.5 * absi(i) - 3
		var foot := 46.0 + absf(x) * 1.6
		# With short city layers the outer blades can run out of wall.
		var room := height - 6 - foot
		if room <= 0.01:
			continue
		var reach := 1.7 + 0.52 * absi(i)
		var pos := o + X * x
		relief(pos, Z, [[-1.28, foot], [0, foot - 8], [1.28, foot], [1.28, height - 6],
			[0, height], [-1.28, height - 6]], 0.1, reach, stone(P.PIER if i % 2 == 0 else P.WALL_X))
		if i % 2 == 0 and room > 5:
			var lamp := minf(23 - absf(i) * 2.1, room - 3)
			strip(pos + Z * reach + U * (foot + 2), Z, 1.5, lamp, 0.85 - absf(i) * 0.1, 3)
	# Pendant on the long axis. It hangs from the serrated lower edge of the screen.
	relief(o, Z, [[-4.3, 45], [0, 37.5], [4.3, 45], [0, 57]], 0.1, 4.4, stone(TRIM))
	relief(o, Z, [[-3.6, 45], [0, 38.2], [3.6, 45], [0, 55]], 4.3, 4.55, stone(INK))
	crystal(o + U * 46 + Z * 4.6, 2.45, 15, 1.2)
	b.glow(o + U * 46 + Z * 7.1, 11, P.LIT, 0.32, 2, 1, 0.82, 1.6)


## Elliptical ribs round the glass, made of extruded returns. The long
## reveals have cuts at every transom to keep the sill light local.
func _fan() -> void:
	glass(o + U * 7.6 + Z * 0.48, Z, 2 * R, SPRING - 7.6, 6, 1, 0.86, P.LIT, 0.007)
	var pivot := o + U * SPRING
	var fan := []
	for i in 33:
		fan.append([R * cos(PI * i / 32), R * sin(PI * i / 32)])
	var sh := func(p: Vector3, _n: Vector3) -> Color:
		return P.LIT.lerp(Color("#875533"), clampf((p.y - pivot.y) / R, 0, 1))
	relief(pivot, Z, fan, 0.12, 0.48, sh)
	slab(o, Z, -R, R, SPRING - 0.18, SPRING + 0.15, 0.44, 0.78, INK)
	# The ribs meet at the central lozenge of the fanlight.
	for i in range(1, 12):
		var a := PI * i / 12
		var u := Vector2(cos(a), sin(a))
		var t := u.orthogonal() * 0.10
		relief(pivot, Z, [u * 0.32 - t, u * R - t, u * R + t, u * 0.32 + t], 0.44, 0.79, INK)
	relief(pivot, Z, [[-0.94, 0], [0, -2.2], [0.94, 0], [0, 2.2]], 0.53, 0.86, INK)
	crystal(pivot + Z * 0.92, 0.57, 2.7, 1.35)
	for k in 4:
		var r := R + k * 1.35
		var extent := 1.6 + k * 1.38
		var ring := []
		for i in 33:
			ring.append([r * cos(PI * i / 32), r * sin(PI * i / 32)])
		for i in range(32, -1, -1):
			ring.append([(r + 1.35) * cos(PI * i / 32), (r + 1.35) * sin(PI * i / 32)])
		relief(pivot, Z, ring, 0.06, extent, _lit)
		for s in SIGNS:
			var last := 0.0
			for y in [2.4, 5.9, 8.0, 12.5, 18.0, SPRING]:
				slab(o, Z, s * r, s * (r + 1.35), last, y, 0.05, extent, _lit)
				last = y
			# Narrow edge on the front of each rib.
			slab(o, Z, s * r, s * (r + 0.14), 0, SPRING, extent - 0.1, extent + 0.06, _lit)
	# Cut stone petals following the arch round to the vertical folds above it.
	for side in SIGNS:
		for i in 4:
			var x: float = side * (4.7 + 2.7 * i)
			var lo := SPRING + sqrt(14.4 * 14.4 - pow(absf(x) + 1.2, 2)) - 0.3
			relief(o + X * x, Z, [[-1.2, lo], [1.2, lo], [1.2, 42 + i * 5], [0, 50 + i * 5], [-1.2, 42 + i * 5]],
					0.04, 2.1 + i * 0.63, _petal)


func _petal(p: Vector3, n: Vector3) -> Color:
	var d := Vector2(p.x, p.y - o.y - SPRING).length()
	var k := 1.0 - smoothstep(14, 32, d)
	return P.Light.add(_stone(p, n, P.PIER), k * k * 0.21)


func _leaves() -> void:
	slab(o, Z, -9, 9, 0, 7.6, 0.07, 0.4, INK)
	for i in range(-2, 3):
		var pos := o + X * i * 3.32
		glass(pos + Z * 0.8 + U * 0.14, Z, 3.02, 5.84, 2, 1, 1.06, P.LIT_HOT, 0.021)
		slab(pos, Z, -1.55, 1.55, 4.2, 4.34, 0.73, 0.96, INK)
		slab(pos, Z, -1.52, 1.52, 0, 0.17, 0.36, 0.92, TRIM)
		for s in SIGNS:
			slab(pos, Z, 0.14 * s, 0.21 * s, 0.84, 1.85, 0.74, 1.06, INK)
			slab(pos, Z, 1.53 * s, 1.66 * s, 0, 6, 0.35, 1.06, stone(P.PIER))
		var pos2 := pos + U * 4.3
		relief(pos2, Z, [[-0.55, 0], [0, -0.87], [0.55, 0], [0, 0.87]], 0.78, 1.0, INK)
		crystal(pos2 + Z * 1.07, 0.32, 1.08, 1.1)
	for s in SIGNS:
		slab(o, Z, s * 8.3, s * 9, 0, 6, 0.3, 1.3, _lit)


func _marquee() -> void:
	# Clipped corners, a shadow course and the lit reveal beneath the sign.
	for row in [[0, 0.17, 10.15, REACH - 0.2, TRIM], [0.17, 1.42, 10.3, REACH, INK],
			[1.42, 1.6, 10.55, REACH + 0.25, TRIM]]:
		var depth: float = row[3]
		block(0, o.z + depth / 2, row[2], depth / 2, 2.5, o.y + PORT + row[0], o.y + PORT + row[1], stone(row[4]))
	var fascia := o + U * (PORT + 0.31) + Z * REACH
	Letters.emit(b, P.NAME, fascia + Z * 0.04, Z, 0.92, P.LIT_HOT, {"stroke":0.095,"track":0.46,"depth":0.06})
	var src := Paint.segment(fascia - X * 4.2 + U * 0.5 + Z * 0.16, fascia + X * 4.2 + U * 0.5 + Z * 0.16, 2, 0.33, P.LIT)
	Paint.spill(b, fascia - X * 7.7 - U * 0.14, X * 15.4, U * 1.25, 24, 6, Z, [src], 0.016)
	for s in SIGNS:
		var x: float = 7.65 * s
		var z := o.z + 11.5
		drum(x, z, o.y, o.y + 0.65, 0.7, 0.65, stone(P.PIER), 8)
		drum(x, z, o.y + 0.65, o.y + 5.4, 0.42, 0.42, stone(INK), 8)
		drum(x, z, o.y + 5.4, o.y + 6, 0.43, 0.88, Color("#8c613b"), 8)
		# Reflected light on the ribs and capitals of the portico.
		var pos := Vector3(x, o.y + 5.26, z)
		drum(x, z, pos.y, pos.y + 0.12, 0.45, 0.45, Color("#bf8a51"), 8)
		for j in 3:
			slab(o, Z, s * (1.9 + j * 1.35), s * (2.03 + j * 1.35), 5.87, 6.04, 1.1, 12.7, TRIM)
		slab(o, Z, s * 4.6, s * 7.3, 6.73, 6.8, REACH - 0.1, REACH + 0.05, P.LIT)
		slab(o, Z, s * 6.7, s * 7.0, 5.9, 6.01, 2.3, 12.3, P.LIT_HOT)
		var down := Paint.segment(o + Vector3(s * 6.8, 5.75, 2.4), o + Vector3(s * 6.8, 5.75, 12.2), 5, 0.7, P.LIT)
		Paint.spill(b, o + U * 6 + X * s * 2.2, X * s * 7.6, Z * 11.3, 12, 16, -U, [down], 0.025)


func _arrival() -> void:
	var main := Paint.segment(o + Vector3(-6, 2.5, 1.1), o + Vector3(6, 2.5, 1.1), 22, 1.75, P.LIT_HOT)
	main.d0 = 5.4
	var srcs := [main]
	for s in SIGNS:
		cypress(s * 15.8, o.y, o.z + 9.1, 9.4)
		cypress(s * 18.6, o.y, o.z + 15.2, 6.3)
		var p := o + Vector3(s * LAMP_X, 0, 16.3)
		var lamp := Paint.segment(p + U * 2.0, p + U * 5.2, 11, 1.8, P.LIT)
		lamp.d0 = 2.7
		srcs.append(lamp)
		var sh := func(q: Vector3, n: Vector3) -> Color:
			return Paint.shade(P.stone_col(P.PIER, q, n), 1, [lamp], q, n)
		block(p.x, p.z, 1.04, 1.04, 0.45, p.y, p.y + 0.49, stone(P.PIER))
		drum(p.x, p.z, p.y + 0.49, p.y + 2.1, 0.82, 0.64, sh, 8)
		drum(p.x, p.z, p.y + 2.1, p.y + 5.2, 0.48, 0.48, P.LIT_HOT, 8)
		drum(p.x, p.z, p.y + 5.2, p.y + 5.6, 0.84, 0.46, sh, 8)
		crystal(p + U * 6.36, 0.41, 1.65, 0.95)
		for dx in SIGNS:
			slab(p, Z, dx * 0.39, dx * 0.49, 2.1, 5.2, -0.32, 0.32, INK)
		b.glow(p + U * 3.7 + Z * 0.5, 4.8, P.LIT, 0.28)
		# Two long inlaid lines lead to the centre doors.
		slab(o, Z, s * 4.8, s * 4.92, 0, 0.018, 1, 21.5, TRIM)
		slab(o, Z, s * 5.1, s * 5.4, 0, 0.018, 1, 21.5, P.PIER)
	Paint.spill(b, o - X * 23, X * 46, Z * (P.FOOT - P.HOUSE_Z), 42, 25, U, srcs, 0.03)
