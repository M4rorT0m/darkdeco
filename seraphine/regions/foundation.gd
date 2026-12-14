extends RefCounted
## SERAPHINE, ground to the L4 arrival terrace.
## FORM: two fluted buttresses and two corner piers per face. The shoulders of the
## inner pair carry the house's winged diamond in low relief under the terrace.
## LIGHT: long shadowed channels with an occasional lit strip. The only big window
## below the terrace is the service lift lobby on the east face at L2.
## KEEP-OUTS: the terrace owns everything above the square cap, including its parapet.

const Plan = preload("res://seraphine/plan.gd")
const Paint = preload("res://tower/paint.gd")

const CAP := Plan.BASE
const CORE := CAP - 4.0
const CORNER := CAP - 10.0
const GLASS := Color("#121c22")

var b
var normal: Vector3
var across: Vector3
var ground: float
var street: float
var head: float


func build(builder) -> void:
	b = builder
	b.fog = 1.0
	ground = Plan.ground_y()
	street = Plan.layer_y(0)
	head = Plan.entry_y() - 3.5
	# The solid corners continue down to the ground, one per face on its right.
	for interval in [[ground, street], [street, head]]:
		b.box_d(-CORE, CORE, interval[0], interval[1], -CORE, CORE, _wall)
	b.box_d(-CAP, CAP, head, Plan.entry_y(), -CAP, CAP, _stone.bind(Plan.PIER))
	for side in [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]:
		normal = side
		across = Vector3.UP.cross(normal)
		_panel(CORNER, CAP, ground, head, CAP, Plan.PIER, CORNER)
		_buttress()
		_face()


func _face() -> void:
	var l2 := Plan.layer_y(1)
	var l3 := Plan.layer_y(2)
	var wall := Plan.wall_base(normal)
	var rim := Plan.PIER.lerp(Plan.EDGE, 0.26)
	for s: float in [-1.0, 1.0]:
		# The shoulders end at different heights below street level. Let the
		# long flutes recede into the uninterrupted, much darker lower trunk.
		_panel(s * 19.0, s * 33.0, ground, head, CAP - 1.15, wall)
		_panel(s * 21.0, s * 31.0, ground, head, CAP - 0.12, Plan.PIER)
		_panel(s * 13.0, s * 18.0, lerpf(ground, street, 0.46), head, CAP - 2.4, wall)
		_panel(s * 40.0, s * 45.0, lerpf(ground, street, 0.28), head, CAP - 2.0, wall)
		_panel(s * 24.7, s * 27.3, lerpf(ground, street, 0.75), head, CAP, wall)
		_panel(s * 21.4, s * 22.0, street, head, CAP, rim)
		_panel(s * 53.8, s * 54.45, street, head, CAP + 0.08, rim)

		# Opposite diagonals of the tower share a lighting pattern.
		var high := s * (normal.z - normal.x) > 0.0
		var y := l3 + 4.0 if high else street + 7.0
		var mid := 36.5 * s
		_panel(mid - 2.6, mid + 2.6, street - 58.0, head - 11.0, CORE + 0.15, GLASS)
		_pane(mid, y, 2.6, 18.0 if high else 12.0, 1, 4 if high else 3, 0.6)
		if high:
			_pane(mid, y + 22.0, 2.6, 8.0, 1, 2, 0.44)

	_spine()
	_crest()
	if normal == Vector3.RIGHT:
		_lobby(l2)


## A splayed boot wraps the bottom of each corner, rising into the narrower
## pier in two facets. The broad chamfer catches a little of the sky.
func _buttress() -> void:
	var lower := PackedVector3Array()
	for stop in [[0.0, 3.8, 41.0], [0.58, 3.8, 41.0], [0.65, 1.8, 43.0], [0.7, -0.3, 46.5]]:
		var y := lerpf(ground, street, stop[0])
		var outer: float = CAP + stop[1]
		var inner: float = stop[2]
		var upper := PackedVector3Array([_p(inner, y, inner), _p(inner, y, outer),
			_p(outer - 4.0, y, outer), _p(outer, y, outer - 4.0), _p(outer, y, inner)])
		if not lower.is_empty():
			b.loft(upper, lower, _stone.bind(Plan.WALL_X))
		lower = upper


## Carved lift shaft. The chisel tips stop below the diamond's wings. Its
## unbroken lines cross L1, tying the deep, unlit root to the houses above it.
func _spine() -> void:
	var top := head - 50.0
	var toe := lerpf(ground, street, 0.66)
	_panel(-12.0, 12.0, toe, head, CORE + 0.25, Plan.DEEP)
	for s: float in [-1.0, 1.0]:
		_relief([Vector2(9.4 * s, toe), Vector2(11.9 * s, toe - 22.0),
			Vector2(11.9 * s, top + 8.0), Vector2(9.4 * s, top)],
			CORE + 1.4, Plan.wall_base(normal))
	# A broad dart rises from the foundation toward the service floor.
	var apex := Plan.layer_y(1) - 15.0
	_relief([Vector2(-7.0, ground), Vector2(7.0, ground),
			Vector2(7.0, apex - 38.0), Vector2(0, apex), Vector2(-7.0, apex - 38.0)],
			CORE + 2.8, Plan.WALL)
	_relief([Vector2(-3.0, ground), Vector2(3.0, ground),
			Vector2(3.0, apex - 56.0), Vector2(0, apex - 32.0), Vector2(-3.0, apex - 56.0)],
			CORE + 3.4, Plan.DEEP)


## Broad, swept stone feathers taper into the central pendant. The diamond is
## stepped forward in three planes so it also casts a narrow dark edge in profile.
func _crest() -> void:
	var y := head - 20.0
	var rim := Plan.PIER.lerp(Plan.EDGE, 0.34)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var start := y - 2.3 - 6.0 * i
			var reach := s * (22.0 - 2.7 * i)
			var tip := start + absf(reach) * 0.98
			_relief([Vector2(0, start - 3.5), Vector2(reach, tip - 4.6),
					Vector2(reach, tip), Vector2(0, start)], CAP + 0.16, Plan.PIER)
			_relief([Vector2(0, start - 0.85), Vector2(reach, tip - 0.75),
					Vector2(reach, tip), Vector2(0, start)], CAP + 0.24, rim)
	for i in 3:
		var h := 18.0 - 4.0 * i
		var w := 5.4 - 1.3 * i
		_relief([Vector2(0, y - h * 1.65), Vector2(w, y), Vector2(0, y + h),
				Vector2(-w, y)], CAP + 0.42 + i * 0.18, [rim, Plan.DEEP, Plan.PIER][i])


## The glazing sits at the back of a stepped recess. The long shadow above it
## and the matching finials below it mark a single lift shaft through the trunk.
func _lobby(y: float) -> void:
	var low := y + 1.0
	var high := low + 12.0
	for s: float in [-1.0, 1.0]:
		_panel(s * 4.0, s * 5.5, low - 3.5, high + 3.5, CORE + 1.5, Plan.WALL_X)
		_panel(s * 5.5, s * 7.5, low - 9.0, high + 9.0, CORE + 2.5, Plan.PIER)
		_panel(s * 7.5, s * 9.0, low - 5.0, high + 5.0, CORE + 1.5, Plan.WALL_X)
		var a := s * 5.5
		for i in 2:
			var h := high + 2.8 + i * 2.4
			_relief([Vector2(0, h + 1.9), Vector2(a, h), Vector2(a, h + 0.7),
					Vector2(0, h + 2.8)], CORE + 1.7, Plan.PIER)
	_panel(-5.5, 5.5, low - 2.0, low, CORE + 1.9, Plan.PIER)
	_panel(-5.5, 5.5, high, high + 2.0, CORE + 1.9, Plan.PIER)
	_pane(0.0, low, 8.0, high - low, 3, 2, 0.83)


## Project a strip of light along the recess and onto its actual side returns.
## A second, softer strip lights the lintel and sill of the service window.
func _pane(t: float, y: float, w: float, h: float, cols: int, rows: int, strength: float) -> void:
	var lobby := cols > 1
	var face := CORE + (0.25 if lobby else 0.15)
	var start := _p(t, y, face + 0.08)
	var u := across * w
	var v := Vector3.UP * h
	var a := start - u * 0.5
	b.view_origin = a + normal * 1000.0
	b.window(a, a + u, a + u + v, a + v, {"color": Plan.LIT, "cols": cols, "rows": rows,
		"bar": 0.013, "intensity": strength, "bottom_boost": 0.44, "top_dim": 0.35,
		"mullion": 0.06, "fog": 0.85})
	var source := start + normal * 0.18
	var slot := Paint.segment(source, source + v, 9.0, strength, Plan.LIT)
	slot.sb = 0.42 * strength
	var lights := [slot]
	if lobby:
		for offset: float in [-3.6, 3.6]:
			var side := source + across * offset
			lights.append(Paint.segment(side, side + v, 6.0, 0.6, Plan.LIT))
			var sign_x := signf(offset)
			var lip := _p(sign_x * 4.0, y, CORE + 1.8)
			var glow := Paint.segment(lip, lip + v, 5.0, 0.24, Plan.LIT)
			glow.sb = 0.09
			Paint.spill(b, _p(sign_x * 4.0, y - 2.8, CORE + 1.5),
					across * sign_x * 1.5, v + Vector3.UP * 5.6, 4, 10, normal, [glow])
		for dy: float in [0.0, h]:
			var end := source + Vector3.UP * dy
			var n := Vector3.UP if dy == 0.0 else Vector3.DOWN
			var line := Paint.segment(end - u * 0.5 + n, end + u * 0.5 + n, 5.0, 0.55, Plan.LIT)
			Paint.spill(b, _p(t - w * 0.5, y + dy, face), u, normal * 1.65, 8, 4, n, [line])
			var lip := _p(t - w * 0.5, y + dy, CORE + 2.3)
			var glow := Paint.segment(lip, lip + u, 4.0, 0.30 if dy == 0.0 else 0.12, Plan.LIT)
			Paint.spill(b, _p(t - 5.5, y + dy, CORE + 1.9), across * 11.0, -n * 2.0, 12, 4, normal, [glow])
	else:
		Paint.spill(b, _p(t - 2.6, y - 7.0, face), across * 5.2, v + Vector3.UP * 14.0,
				10, 14, normal, lights)
	for s: float in [-1.0, 1.0]:
		var depth := 1.25 if lobby else (2.70 if t * s < 0.0 else 1.85)
		var origin := _p(t + s * (4.0 if lobby else 3.5), y, face)
		Paint.spill(b, origin, normal * depth, v, 4, 6, -s * across, lights)


func _p(t: float, y: float, out: float) -> Vector3:
	return across * t + Vector3.UP * y + normal * out


func _wall(p: Vector3, n: Vector3) -> Color:
	return _stone(p, n, Plan.wall_base(n).lerp(Plan.DEEP, 0.42))


func _stone(p: Vector3, n: Vector3, base: Color) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	var c := Plan.stone_col(base, p, n)
	return c.darkened(0.4 * (1.0 - clampf(inverse_lerp(ground, head, p.y), 0.0, 1.0)))


## Break the long faces at street height to pick up the lower stone gradient.
func _panel(a: float, z: float, y0: float, y1: float, out: float, col: Color, back := CORE - 0.2) -> void:
	var shader := _stone.bind(col)
	if y0 < street and street < y1:
		b.box(_p(a, y0, back), _p(z, street, out), shader)
		y0 = street
	b.box(_p(a, y0, back), _p(z, y1, out), shader)


func _relief(profile: Array, out: float, col: Color) -> void:
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for v: Vector2 in profile:
		front.append(_p(v.x, v.y, out))
		back.append(_p(v.x, v.y, CORE - 0.2))
	b.loft(front, back, _relief_col.bind(col))


func _relief_col(p: Vector3, n: Vector3, base: Color) -> Color:
	return _stone(p, n, base if normal.dot(n) > 0.9 else Plan.DEEP)
