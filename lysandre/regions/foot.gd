extends RefCounted
## LYSANDRE, ground to L4. The two fluted residential wings bear on bundled
## piers with a dark slot down the middle of each. The deep trunk carries on
## below the lamps. A much smaller version of the twin piers frames the valet
## doors on L2. The air plant mounts on the outer piers and below the dock.
## The square roof belongs to this part. Everything on it belongs to the entry.

const Plan = preload("res://lysandre/plan.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")
const Plant = preload("res://lysandre/plant.gd")

const CORE := Plan.CORE
const DOCK := 11.0
const NOSE := 59.6
const SLOT := 51.5
const DOOR := CORE + 0.5
const EDGE := Color("#405760")
const INK := Color("#0c1419")


func build(b) -> void:
	b.fog = 1.0
	var ground := Plan.ground_y()
	var low := Plan.layer_y(0)
	var top := Plan.entry_y()
	var h := Plan.FOOT
	for span in [Vector2(ground, low), Vector2(low, top - 4.0)]:
		b.box_d(-CORE, CORE, span.x, span.y, -CORE, CORE, _wall)
	for n in [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]:
		for sign_x in [-1.0, 1.0]:
			_bearing(b, n, sign_x, ground, low, top)
		if n != Vector3.BACK:
			_intake(b, n, low, top)
	# The ribs disappear into the stepped underside of the arrival floor.
	b.box_d(1.0 - h, h - 1.0, top - 6.0, top - 3.2, 1.0 - h, h - 1.0, _wall)
	b.box_d(-h, h, top - 3.2, top - 1.1, -h, h, _pier)
	b.box_d(0.35 - h, h - 0.35, top - 1.1, top - 0.65, 0.35 - h, h - 0.35, INK)
	b.box_d(-h, h, top - 0.65, top, -h, h, _wall)
	_valet(b, Plan.layer_y(1))
	Plant.new().build(b)


func _wall(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n)


func _pier(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.PIER, p, n)


## Face coordinates t (right as seen from outside), o (out from tower axis).
func _rib(b, n: Vector3, t: float, hw: float, back: float, front: float, y0: float, y1: float, shade) -> void:
	var u := Vector3.UP.cross(n)
	b.box(u * (t - hw) + Vector3.UP * y0 + n * back, u * (t + hw) + Vector3.UP * y1 + n * front, shade)


## A rectangular section with both outer corners clipped back to catch the sky.
func _flute(b, n: Vector3, t: float, hw: float, o: float, cut: float, y0: float, y1: float) -> void:
	var u := Vector3.UP.cross(n)
	var profile := PackedVector2Array()
	for q in [Vector2(-hw, CORE - 0.5), Vector2(-hw, o - cut), Vector2(cut - hw, o),
			Vector2(hw - cut, o), Vector2(hw, o - cut), Vector2(hw, CORE - 0.5)]:
		var pt: Vector3 = u * (t + q.x) + n * q.y
		profile.append(Vector2(pt.x, -pt.z))
	b.prism_y(profile, y0, y1, func(p: Vector3, normal: Vector3) -> Color:
		var f := normal.dot(n)
		if f < 0.4:
			return _wall(p, normal)
		return Plan.stone_col(Plan.PIER if f > 0.9 else Plan.PIER.lerp(EDGE, 0.45), p, normal))


func _bearing(b, n: Vector3, side: float, ground: float, low: float, top: float) -> void:
	var t := side * Plan.AXIS
	var to := top - 5.0
	for span in [Vector2(ground, low), Vector2(low, to)]:
		_flute(b, n, t, 10.5, SLOT, 2.5, span.x, span.y)
		_flute(b, n, side * 16.0, 4.5, 50.0, 1.4, span.x, span.y)
		_rib(b, n, side * 16.0, 1.4, 49.5, 50.6, span.x, span.y, _pier)
		for offset in [-4.3, 4.3]:
			_flute(b, n, t + offset, 2.45, 54.4, 0.95, span.x, span.y)
	# A dark window run between two deep reveals. The only drawn panes are
	# where someone has left a light on in the back of the house.
	_rib(b, n, t, 1.85, SLOT - 0.3, SLOT + 0.1, low + 9.0, to - 9.0, INK)
	_rib(b, n, t + side * 5.4, 0.18, 54.0, 54.47, low, to, EDGE)
	_rib(b, n, t, 7.4, SLOT - 1.0, 54.9, low - 4.0, low + 2.0, _wall)
	_rib(b, n, t, 6.9, SLOT - 1.0, 54.8, to - 5.0, to, _pier)
	if n == Vector3.BACK or (n == Vector3.FORWARD and side > 0.0):
		return
	var floor_y := Plan.layer_y(1) if side > 0.0 else Plan.layer_y(2) + n.x * 17.0
	# The window and the long point of the fan casing share this flute.
	var y := minf(floor_y, Plan.fan_y(n) - 44.0)
	var u := Vector3.UP.cross(n)
	var p := u * t + Vector3.UP * y + n * (SLOT + 0.14)
	var size := Vector3.UP * 14.0
	_glass(b, p, n, 1.42, 14.0, 1, 4, Plan.LIT)
	var light := [Paint.segment(p + n, p + size + n, 8.0, 0.85, Plan.LIT)]
	for s in [-1.0, 1.0]:
		Paint.spill(b, p + u * s * 1.85 - Vector3.UP * 7.0, n * 1.75, size * 2.0, 3, 14, -u * s, light)
	_rib(b, n, t, 1.9, SLOT, SLOT + 2.05, y - 0.55, y, _pier)
	Paint.spill(b, p - u * 1.85, u * 3.7, n * 1.9, 6, 3, Vector3.UP, light)


## Set a hooded intake between two tall ducts. The central intake on the
## north is higher, keeping the three service elevations distinct in orbit.
func _intake(b, n: Vector3, low: float, top: float) -> void:
	var y := Plan.layer_y(2) if n == Vector3.FORWARD else Plan.layer_y(1) + n.x * 12.0
	for s in [-1.0, 1.0]:
		_flute(b, n, s * 8.3, 2.2, 52.0, 1.6, Plan.ground_y(), low)
		_flute(b, n, s * 8.3, 2.2, 52.0, 1.6, low, y + 26.0)
		_rib(b, n, s * 8.3, 2.6, CORE - 0.2, 52.5, y + 24.0, y + 27.0, _wall)
	_rib(b, n, 0.0, 6.3, CORE - 0.5, CORE + 1.0, y - 1.0, y + 24.0, INK)
	for i in 7:
		var h := y + 3.4 * i
		_rib(b, n, 0.0, 6.2, CORE + 0.5, CORE + 3.5, h, h + 1.05, _pier)
	_rib(b, n, 0.0, 6.35, CORE - 0.5, 52.5, y + 22.0, y + 24.0, _wall)
	_flute(b, n, 0.0, 4.6, 50.0, 1.2, y + 24.0, top - 5.0)


func _glass(b, p: Vector3, n: Vector3, hw: float, h: float, cols: int, rows: int, col: Color) -> void:
	var u := Vector3.UP.cross(n) * hw
	var v := Vector3.UP * h
	b.view_origin = p + n * 1000.0
	b.window(p - u, p + u, p + u + v, p - u + v, {"color": col, "cols": cols, "rows": rows,
		"bar": 0.018, "bottom_boost": 0.3, "top_dim": 0.35, "mullion": 0.1})


## One little landing in the shadow of the two shafts. Two swept corbels
## carry its nose. The rail and blockers follow its three exposed edges.
func _landing(b, y: float) -> void:
	b.box_d(-DOCK, DOCK, y - 1.5, y, -NOSE, 0.2 - CORE, _pier)
	b.box_d(0.6 - DOCK, DOCK - 0.6, y - 2.2, y - 1.5, 0.7 - NOSE, 0.2 - CORE, _wall)
	var shape := PackedVector2Array([Vector2(0.15 - CORE, y - 2.2), Vector2(1.15 - NOSE, y - 2.2)])
	for i in 9:
		var a := PI * 0.5 * i / 8.0
		shape.append(Vector2(1.15 - NOSE + 10.7 * sin(a), y - 3.3 - 15.0 * (1.0 - cos(a))))
	shape.append(Vector2(0.15 - CORE, y - 18.3))
	for x in [-7.2, 7.2]:
		b.prism_x(shape, x - 1.15, x + 1.15, _wall)
	var w := DOCK - 0.12
	var z := NOSE - 0.12
	var path := PackedVector3Array([Vector3(-w, y, CORE), Vector3(-w, y, z), Vector3(w, y, z), Vector3(w, y, CORE)])
	b.railing(path, INK, {"height": 1.12, "spacing": 2.6, "post_w": 0.095, "rail_w": 0.11, "rail_h": 0.08})
	for i in path.size() - 1:
		var a := path[i]
		var c := path[i + 1]
		b.solid_box((a + c) * 0.5 + Vector3.UP * 0.58, (a - c).abs() + Vector3(0.11, 1.16, 0.11))


func _valet(b, y: float) -> void:
	_landing(b, y)
	var south := Vector3.BACK
	var door := Vector3(0.0, y, DOOR)
	var sources := [Light.area(door + Vector3.UP * 2.3, south, Vector3.RIGHT * 1.8, Vector3.UP * 2.3, 1.7, 5.0),
			Light.area(door + Vector3.UP * 9.5, south, Vector3.RIGHT * 1.6, Vector3.UP * 4.0, 0.85, 3.0)]
	var lit := func(p: Vector3, n: Vector3) -> Color:
		return Light.lit(_pier(p, n), p, n, sources)
	# The stepped transom tapers into a long stone pendant on the axis.
	var a := y + 16.0
	var h := Plan.entry_y() - 5.0
	b.prism_z([Vector2(-7.0, h), Vector2(7.0, h), Vector2(7.0, a + 15.0),
			Vector2(0.0, a), Vector2(-7.0, a + 15.0)], -48.2, 0.2 - CORE, _wall)
	b.prism_z([Vector2(-3.2, h), Vector2(3.2, h), Vector2(3.2, a + 34.0),
			Vector2(0.0, a + 26.0), Vector2(-3.2, a + 34.0)], -50.0, -48.0, _pier)
	b.box_d(-2.2, 2.2, y, a, 0.03 - DOOR, 0.1 - CORE, INK)
	_glass(b, door, south, 1.8, 4.6, 2, 1, Plan.LIT_HOT)
	for i in range(-2, 3):
		var strip := door + Vector3(i * 0.81, 5.55, 0.0)
		_glass(b, strip, south, 0.35, 9.5 - absf(i) * 2.6, 1, 1, Plan.LIT)
	# Cuts at the door, lintel and fanlight let the two sources fade
	# independently along the flanks of the stepped reveals.
	for s in [-1.0, 1.0]:
		for reveal in [Vector4(2.34, 0.32, 47.15, 1.3), Vector4(3.15, 0.49, 48.0, 4.8),
				Vector4(4.8, 1.15, 48.9, 9.9)]:
			var last := y
			for stop in [y + 2.3, y + 4.6, y + 5.55, y + 9.5, y + 13.5, a + reveal.w]:
				_rib(b, south, s * reveal.x, reveal.y, CORE - 0.1, reveal.z, last, stop, lit)
				last = stop
		_rib(b, south, s * 0.22, 0.04, DOOR - 0.05, DOOR + 0.15, y + 0.78, y + 1.74, INK)
	# A shallow canopy with a luminous reveal, a thin cornice and two returns.
	b.box_d(-4.2, 4.2, y + 4.7, y + 5.4, -51.0, 0.1 - CORE, lit)
	b.box_d(-4.35, 4.35, y + 5.4, y + 5.54, -51.14, 0.1 - CORE, _wall)
	b.box_d(-4.04, 4.04, y + 4.91, y + 5.0, -51.04, -50.92, Plan.LIT_HOT)
	var line := Vector3(0.0, y + 4.945, 51.14)
	Paint.spill(b, Vector3(-4.2, y + 4.7, 51.0), Vector3.RIGHT * 8.4, Vector3.UP * 0.7, 8, 6, south,
		[Paint.segment(line - Vector3.RIGHT * 4.0, line + Vector3.RIGHT * 4.0, 1.1, 0.62, Plan.LIT)], 0.015)
	var lamp := Paint.segment(door + Vector3(-1.6, 2.0, 0.5), door + Vector3(1.6, 2.0, 0.5), 14.0, 2.25, Plan.LIT_HOT)
	lamp.d0 = 2.8
	Paint.spill(b, Vector3(-DOCK, y, CORE), Vector3.RIGHT * DOCK * 2.0, south * (NOSE - CORE), 22, 14, Vector3.UP, [lamp], 0.02)
	Paint.spill(b, Vector3(-4.2, y + 4.7, CORE), Vector3.RIGHT * 8.4, south * 5.0, 12, 6, Vector3.DOWN, [lamp], 0.02)
	b.glow(door + Vector3(0, 2.6, 0.24), 4.5, Plan.LIT, 0.24)
