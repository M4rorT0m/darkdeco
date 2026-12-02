extends RefCounted
## Two continuous rear lamps, wrapped from each side over the rounded rear corners.
## The dark housings are permanent; build() returns the amber faces and painted spill
## together as RearLights, so the existing vehicle light switch controls them as one unit.
const Body = preload("res://speeder/body.gd")
const DEEP := Color("#10181d")
const HOT := Color("#f6c27a")
const SPILL := Color("#8a633e")
const SIDE_START := Body.TAIL_START - 0.40
const REAR_INNER_Z := 0.40
const LOW := Body.TAIL_CENTER - 0.05
const HIGH := Body.TAIL_CENTER + 0.11
const SIDE_STEPS := 12
const CORNER_STEPS := 32
const HEIGHT_STEPS := 8


static func housings(b) -> void:
	for side: float in [-1.0, 1.0]:
		_panel(b, side, 0.035, 0.010, 0.022, DEEP)


static func build(world, vehicle: Node3D) -> Node3D:
	var node := Node3D.new()
	node.name = "RearLights"
	vehicle.add_child(node)
	var b = world.new_builder(node, "speeder_rear_lights")
	b.light = 0.0
	for side: float in [-1.0, 1.0]:
		# A narrow warm bezel paints the adjacent housing; no real engine lights.
		_panel(b, side, 0.030, 0.019, 0.012, SPILL)
		_panel(b, side, 0.0, 0.031, 0.014, HOT)
	b.commit()
	return node


## One closed curved shell. The side and rear share their seam vertices; there are
## no internal divider caps. All offsets follow the body normal, including the corners.
static func _panel(b, side: float, padding: float, offset: float, thickness: float, colour: Color) -> void:
	var front: Array[PackedVector3Array] = []
	var back: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	var count := SIDE_STEPS + CORNER_STEPS
	for i in HEIGHT_STEPS + 1:
		var fs := PackedVector3Array()
		var bs := PackedVector3Array()
		var ns := PackedVector3Array()
		var y := lerpf(LOW - padding, HIGH + padding, float(i) / HEIGHT_STEPS)
		for j in count + 1:
			var p := _surface(y, j, side, padding)
			var section := Body.section(p.x)
			var n := Body.normal(p.x, p.z / section.z, y >= section.x)
			fs.append(p + n * offset)
			bs.append(p + n * (offset - thickness))
			ns.append(n)
		front.append(fs)
		back.append(bs)
		normals.append(ns)
	for i in HEIGHT_STEPS:
		for j in count:
			var n := (normals[i][j] + normals[i + 1][j] + normals[i + 1][j + 1] + normals[i][j + 1]).normalized()
			_quad(b, front[i][j], front[i + 1][j], front[i + 1][j + 1], front[i][j + 1], n, colour)
			_quad(b, back[i][j], back[i + 1][j], back[i + 1][j + 1], back[i][j + 1], -n, colour)
	for j in count:
		_quad(b, front[0][j], front[0][j + 1], back[0][j + 1], back[0][j], Vector3.DOWN, colour)
		_quad(b, front[HEIGHT_STEPS][j], front[HEIGHT_STEPS][j + 1], back[HEIGHT_STEPS][j + 1], back[HEIGHT_STEPS][j], Vector3.UP, colour)
	for i in HEIGHT_STEPS:
		_quad(b, front[i][0], front[i + 1][0], back[i + 1][0], back[i][0], Vector3.LEFT, colour)
		_quad(b, front[i][count], front[i + 1][count], back[i + 1][count], back[i][count], Vector3(1, 0, -side), colour)


static func _surface(y: float, step: int, side: float, padding: float) -> Vector3:
	if step <= SIDE_STEPS:
		var x := lerpf(SIDE_START - padding, Body.TAIL_START, float(step) / SIDE_STEPS)
		return Vector3(x, y, side * _side_z(x, y))
	var t := float(step - SIDE_STEPS) / CORNER_STEPS
	# Quadratic departure from the widest point compensates for the rear cap's
	# square-root profile, keeping samples dense around the visible side/rear turn.
	var blend := pow(sin(t * PI * 0.5), 2.0)
	var z := lerpf(_side_z(Body.TAIL_START, y), REAR_INNER_Z - padding, blend)
	return Vector3(Body.tail_x(y, z), y, side * z)


static func _side_z(x: float, y: float) -> float:
	var s := Body.section(x)
	var vertical := absf((y - s.x) / s.y)
	return s.z * pow(maxf(0.0, 1.0 - pow(vertical, 3.0)), 1.0 / 3.0)


static func _quad(b, a: Vector3, c: Vector3, d: Vector3, e: Vector3, outward: Vector3, colour: Color) -> void:
	var n := (c - a).cross(d - a).normalized()
	if n.dot(outward) < 0.0:
		n = -n
	b.quad(a, c, d, e, colour, n)
