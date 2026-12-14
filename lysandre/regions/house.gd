extends "res://lysandre/kit.gd"
## FORM  A chamfered plinth with the same triplets of fins as the two wings.
## LIGHT The end bays catch low streaks of light. The rear music room has
##       its own tall organ screen. The front is reserved for the entrance.
const Letters = preload("res://press/letters.gd")


func build(builder) -> void:
	start(builder)
	var y := P.entry_y()
	var roof := P.garden_y()
	var h := roof - y
	block(0, 0, P.HOUSE_X, P.HOUSE_Z, P.CUT, y, roof, stone())
	var f := P.FOOT
	parapet([Vector2(-f, f), Vector2(f, f), Vector2(f, -f), Vector2(-f, -f)], y)
	parapet(outline(0, 0, P.HOUSE_X, P.HOUSE_Z, P.CUT), roof)
	for s in SIGNS:
		var o := Vector3(0, y, P.HOUSE_Z * s)
		for side in SIGNS:
			_bank(o + X * P.AXIS * side, Z * s, h, int(side * s))
		_end(Vector3(P.HOUSE_X * s, y, 0), X * s, h, int(s))
		# The broad garden cornice carries the name on the long sides.
		slab(o, Z * s, -42, 42, h - 16, h - 2, -1, 1.4, stone(P.DEEP))
		slab(o, Z * s, -42.4, 42.4, h - 2, h - 0.5, -0.6, 2.2, stone(P.PIER))
		var pos: Vector3 = o + U * (h - 13) + Z * s * 1.46
		Letters.emit(b, P.NAME, pos, Z * s, 8.3, P.LIT_HOT,
			{"stroke": 0.09, "track": 0.35, "depth": 0.23, "side": Color("#855f3f")})
		var light := Paint.segment(pos - X * 29 + U * 4 + Z * s, pos + X * 29 + U * 4 + Z * s, 11, 0.23, P.LIT)
		light.d0 = 4
		Paint.spill(b, pos - X * 41 - U * 2.8, X * 82, U * 13.4, 24, 10, Z * s, [light])
	_music(Vector3(0, y, -P.HOUSE_Z), h)


func _bank(o: Vector3, n: Vector3, h: float, side: int) -> void:
	var t := U.cross(n)
	slab(o, n, -10, 10, 0, h - 16, -0.3, 0.3, stone(INK))
	for s in SIGNS:
		fin(o + t * s * 8, n, 3.8, h - 17, 3.9, 6.5)
		fin(o + t * s * 2.7, n, 2.25, h - 21, 2.8, 4.5)
		strip(o + n * 0.29 + t * s * 5.0 + U * (h * (0.39 if s * side > 0 else 0.72)), n, 1.8, 14)
	strip(o + n * 0.28 + U * 2.0, n, 2.2, 17, 0.62, 3)
	fin(o - t * side * 13, n, 5.1, h - 17, 4.6, 12)
	fin(o - t * side * 17, n, 2.6, h - 22, 3, 7.5)


func _end(o: Vector3, n: Vector3, h: float, side: int) -> void:
	var t := U.cross(n)
	slab(o, n, -23.8, 23.8, 0, h - 6, -0.4, 0.25, stone(P.DEEP))
	for s in SIGNS:
		fin(o + t * 21 * s, n, 6.6, h - 5, 2.6, 11)
		fin(o + t * 12 * s, n, 4.4, h - 10, 2.1, 8)
		fin(o + t * 5 * s, n, 3.55, h - 18, 1.5, 6)
		strip(o + n * 0.24 + t * s * 16 + U * (h * (0.15 if s * side > 0 else 0.63)), n, 2, 16)
		strip(o + n * 0.24 + t * s * 8.4 + U * (h * (0.55 if s * side > 0 else 0.36)), n, 1.6, 11)
	strip(o + n * 0.23 + U * h * 0.7, n, 4, 23, 0.66, 5)
	fin(o, n, 4.7, h * 0.65, 2.7, 15)


func _music(o: Vector3, h: float) -> void:
	slab(o, -Z, -13.6, 13.6, 0, h - 17, -0.6, 0.22, stone(P.DEEP))
	for i in range(-3, 4):
		var height := h * 0.67 - 9 * absi(i)
		var pos := o + X * i * 3.8
		fin(pos, -Z, 3.2, height, 2.75, 4)
		strip(pos + U * height - Z * 0.21, -Z, 1.7, 18, 0.8 - 0.18 * absi(i))
