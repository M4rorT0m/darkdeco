extends RefCounted
## North is -Z. M13 stays centred on the world origin, even as the city grows.
## This region is built after the street and has no walk or flight bodies.
const D = preload("res://lantern/plan.gd")
const Letters = preload("res://press/letters.gd")
const COUNT := 25
const STEP := 25.0
const EDGE := COUNT * STEP * 0.5
const BRASS := Color("#b09262")
const TEAL := Color("#709299")
const NORTH := Vector2.UP
var b


static func cell(p: Vector2) -> Vector2i:
	return Vector2i(((p + Vector2.ONE * EDGE) / STEP).floor())


static func centre(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2.ONE * 0.5) * STEP - Vector2.ONE * EDGE


static func code(c: Vector2i) -> String:
	if not Rect2i(0, 0, COUNT, COUNT).has_point(c):
		return "–"
	return String.chr(65 + c.x) + str(c.y + 1)


func build(builder) -> void:
	b = builder
	b.light = 0.0
	b.fog = 0.28
	b.root.add_to_group("lantern_grid")
	# Cells on the canyon floor continue through the gaps between buildings.
	var y := D.FLOOR + 0.04
	for i in COUNT + 1:
		var x := i * STEP - EDGE
		var ink := Color("#829896") if i % 5 == 0 else Color("#55747d")
		var w := 0.46 if i % 5 == 0 else 0.27
		_line(Vector2(x, -EDGE), Vector2(x, EDGE), y, w, ink)
		_line(Vector2(-EDGE, x), Vector2(EDGE, x), y, w, ink)
	for row in COUNT:
		for col in COUNT:
			var c := Vector2i(col, row)
			_text(code(c), centre(c), y, 4.6, Color("#93afad"))
	b.fog = 0.78
	for deck: AABB in b.registry.get("lantern_decks", []):
		_deck(Rect2(deck.position.x, deck.position.z, deck.size.x, deck.size.z), deck.end.y + 0.018)
	_rose(Vector2(-6.5, 4.5), 0.02)


func _deck(area: Rect2, y: float) -> void:
	var first := cell(area.position)
	var last := cell(area.end)
	for i in range(first.x + 1, last.x + 1):
		var x := i * STEP - EDGE
		_line(Vector2(x, area.position.y), Vector2(x, area.end.y), y, 0.052, TEAL)
	for i in range(first.y + 1, last.y + 1):
		var z := i * STEP - EDGE
		_line(Vector2(area.position.x, z), Vector2(area.end.x, z), y, 0.052, TEAL)
	for row in range(first.y, last.y + 1):
		for col in range(first.x, last.x + 1):
			var c := Vector2i(col, row)
			var box := area.intersection(Rect2(centre(c) - Vector2.ONE * STEP * 0.5, Vector2.ONE * STEP))
			if minf(box.size.x, box.size.y) < 3.0:
				continue
			var p := box.get_center()
			# Leave the parking bays and the café interior clear.
			if box.has_point(Vector2(D.ATLAS.x, D.ATLAS.z)):
				p = Vector2(-6.5, 8)
			elif box.has_point(Vector2(D.CAFE.x, D.CAFE.z)):
				p.x = -13.9
			_text(code(c), p, y, 0.62, BRASS)


func _rose(p: Vector2, y: float) -> void:
	for i in 64:
		var a := NORTH.rotated(i * TAU / 64)
		var d := NORTH.rotated((i + 1) * TAU / 64)
		_line(p + a * 1.53, p + d * 1.53, y, 0.032, BRASS)
		if i % 2 == 0:
			_line(p + a * 1.40, p + a * 1.52, y, 0.026, TEAL)
	for i in 8:
		var axis := NORTH.rotated(i * TAU / 8)
		var side := axis.orthogonal() * 0.16
		var tip := p + axis * (1.35 if i % 2 == 0 else 0.78)
		var root := p + axis * 0.39
		b.tri(_v(p, y), _v(root + side, y), _v(tip, y), BRASS, Vector3.UP)
		b.tri(_v(p, y), _v(root - side, y), _v(tip, y), TEAL, Vector3.UP)
	for i in 4:
		var axis := NORTH.rotated(i * PI / 2)
		_text(["N", "O", "S", "W"][i], p + axis * 1.98, y, 0.47, BRASS)


func _text(s: String, p: Vector2, y: float, h: float, ink: Color) -> void:
	Letters.emit(b, s, _v(p - NORTH * h * 0.5, y), Vector3.UP, h, ink,
		{"up": Vector3.FORWARD, "stroke": 0.12, "track": 0.24})


func _line(a: Vector2, c: Vector2, y: float, w: float, ink: Color) -> void:
	var side := (c - a).normalized().orthogonal() * w * 0.5
	b.quad(_v(a - side, y), _v(c - side, y), _v(c + side, y), _v(a + side, y), ink, Vector3.UP)


func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)
