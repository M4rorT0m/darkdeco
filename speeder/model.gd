extends RefCounted
## Rounded speeder from the user's side sketch. Nose -X, tail +X; one reusable vehicle root.
const Body = preload("res://speeder/body.gd")
const Windscreen = preload("res://speeder/windscreen.gd")
const DEEP := Color("#10181d")
const AMBER := Color("#d08e4d")
const HOT := Color("#f6c27a")


static func build(world, vehicle: Node3D) -> Node3D:
	var b = world.new_builder(vehicle, "speeder_body")
	b.light = 0.0
	Body.build(b)
	for side: float in [-1.0, 1.0]:
		_engine(b, side)
	_cockpit(b)
	for side: float in [-1.0, 1.0]:
		_tail_panel(b, side, 0.035, 0.007, DEEP)
	b.commit()
	Windscreen.build(world, vehicle)
	return _rear_lights(world, vehicle)


static func _engine_paint(_p: Vector3, n: Vector3) -> Color:
	return Color("#152128").lerp(Color("#30464f"), maxf(0.0, n.y) * 0.60)


static func _cockpit(b) -> void:
	# Two plain seats, no character or new character rig.
	for z in [-0.44, 0.44]:
		b.box(Vector3(-0.48, 1.13, z - 0.31), Vector3(0.12, 1.29, z + 0.31), "#16232b")
		b.prism_z(PackedVector2Array([Vector2(0.04, 1.24), Vector2(0.15, 1.83),
			Vector2(0.31, 1.83), Vector2(0.22, 1.24)]), -z - 0.31, -z + 0.31, "#1c2d35")
	b.box(Vector3(-0.95, 1.30, -0.84), Vector3(-0.81, 1.52, 0.84), "#233740")
	# A simple dark steering yoke makes the front of the cockpit readable.
	b.beam(Vector3(-0.86, 1.43, 0.44), Vector3(-0.61, 1.57, 0.44), 0.05, 0.05, DEEP)
	b.beam(Vector3(-0.61, 1.57, 0.22), Vector3(-0.61, 1.57, 0.66), 0.045, 0.045, "#526c76")


static func _engine(b, side: float) -> void:
	var z := side * 0.70
	# One uninterrupted nacelle on each side, tucked into the body's lower cutaways.
	var sections := [[-3.52, 0.34], [-3.35, 0.43], [-2.90, 0.43], [-2.67, 0.33],
		[2.62, 0.33], [3.04, 0.27]]
	for i in sections.size() - 1:
		b.loft(_ring(float(sections[i][0]), 0.47, z, float(sections[i][1])),
			_ring(float(sections[i + 1][0]), 0.47, z, float(sections[i + 1][1])), _engine_paint)
	for x in [-3.35, -2.93, -2.67]:
		var radius := 0.445 if x < -2.8 else 0.35
		b.loft(_ring(x - 0.035, 0.47, z, radius), _ring(x + 0.035, 0.47, z, radius), "#344c57")
	# Dark front intake and a small recessed amber exhaust at the rear.
	b.loft(_ring(-3.535, 0.47, z, 0.275), _ring(-3.51, 0.47, z, 0.275), DEEP)
	b.loft(_ring(3.045, 0.47, z, 0.20), _ring(3.065, 0.47, z, 0.20), "#815934")
	b.loft(_ring(3.068, 0.47, z, 0.12), _ring(3.078, 0.47, z, 0.12), AMBER)


static func _ring(x: float, y: float, z: float, radius: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in 48:
		var angle := TAU * float(i) / 48.0
		pts.append(Vector3(x, y + sin(angle) * radius, z + cos(angle) * radius))
	return pts


static func _rear_lights(world, vehicle: Node3D) -> Node3D:
	var node := Node3D.new()
	node.name = "RearLights"
	vehicle.add_child(node)
	var b = world.new_builder(node, "speeder_rear_lights")
	b.light = 0.0
	for side: float in [-1.0, 1.0]:
		_tail_panel(b, side, 0.035, 0.015, Color("#8a633e"))
		_tail_panel(b, side, 0.0, 0.027, HOT)
	b.commit()
	return node


static func _tail_panel(b, side: float, padding: float, offset: float, colour: Color) -> void:
	# Follow the rounded tail instead of attaching flat floating rectangles to it.
	var z0 := side * 0.57 - 0.17 - padding
	var z1 := side * 0.57 + 0.17 + padding
	var y0 := 1.27 - padding
	var y1 := 1.48 + padding
	var front: Array[PackedVector3Array] = []
	var back: Array[PackedVector3Array] = []
	for i in 9:
		var f := PackedVector3Array()
		var bk := PackedVector3Array()
		var y := lerpf(y0, y1, float(i) / 8.0)
		for j in 13:
			var z := lerpf(z0, z1, float(j) / 12.0)
			var p := Vector3(Body.tail_x(y, z) + offset, y, z)
			f.append(p)
			bk.append(p - Vector3(0.018, 0, 0))
		front.append(f)
		back.append(bk)
	for i in 8:
		for j in 12:
			b.quad(front[i][j], front[i + 1][j], front[i + 1][j + 1], front[i][j + 1], colour, Vector3.RIGHT)
			b.quad(back[i][j], back[i + 1][j], back[i + 1][j + 1], back[i][j + 1], colour, Vector3.LEFT)
	for j in 12:
		b.quad(front[0][j], front[0][j + 1], back[0][j + 1], back[0][j], colour, Vector3.DOWN)
		b.quad(front[8][j], front[8][j + 1], back[8][j + 1], back[8][j], colour, Vector3.UP)
	for i in 8:
		b.quad(front[i][0], front[i + 1][0], back[i + 1][0], back[i][0], colour, Vector3.FORWARD)
		b.quad(front[i][12], front[i + 1][12], back[i + 1][12], back[i][12], colour, Vector3.BACK)
