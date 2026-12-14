extends RefCounted
## A long, open coachbuilt touring speeder: high bonnet, two rows and swept hover skirts.
## Model coordinates: nose -X, tail +X. The standard cockpit/driver fit is retained.
const Profile = preload("res://speeder/variants/profile.gd")
const Cockpit = preload("res://speeder/cockpit.gd")
const Model = preload("res://speeder/model.gd")
const Turbines = preload("res://speeder/variants/turbines.gd")
const DEEP := Color("#10181d")
const EDGE := Color("#a3bbbd")
const SIDE := [Vector4(-0.18, 0.93, 0.55, 0.089), Vector4(0.35, 0.93, 0.55, 0.14),
	Vector4(1.7, 0.93, 0.55, 0.15), Vector4(2.7, 0.97, 0.59, 0.15),
	Vector4(3.8, 1.00, 0.62, 0.15), Vector4(4.2, 1.00, 0.61, 0.137),
	Vector4(4.54, 0.98, 0.59, 0.055)]
const Prow = preload("res://speeder/variants/prow.gd")


static func build(world, geometry: Node3D) -> Node3D:
	var b = world.new_builder(geometry, "tourer_coachwork")
	b.light = 0.0
	b.fog = 0.0
	Prow.build(b, true)
	# Run the keel under the bonnet and both rows of seats. Its shoulders
	# bridge the low point of the running boards just ahead of the doors.
	Profile.sweep(b, [Vector4(-3.90, 0.49, 0.075, 0.53), Vector4(-3.38, 0.42, 0.14, 0.92),
		Vector4(-1.65, 0.395, 0.17, 1.15), Vector4(-0.48, 0.375, 0.145, 1.205),
		Vector4(0.10, 0.34, 0.12, 1.22), Vector4(0.7, 0.34, 0.12, 1.22),
		Vector4(3.9, 0.34, 0.12, 1.22), Vector4(4.55, 0.42, 0.12, 1.05)], 0.0, _dark, 4.0)
	b.box(Vector3(-0.12, 0.40, -1.02), Vector3(4.45, 0.46, 1.02), DEEP)
	for side: float in [-1.0, 1.0]:
		_side(b, side)
	# Tall rounded rear quarter closes the cabin and carries the folded hood.
	Profile.sweep(b, [Vector4(4.12, 0.98, 0.62, 1.23), Vector4(4.45, 0.98, 0.62, 1.22),
		Vector4(4.85, 0.95, 0.58, 1.10), Vector4(5.12, 0.89, 0.43, 0.80),
		Vector4(5.21, 0.87, 0.24, 0.24)], 0.0, _paint, 3.0)
	Cockpit.build(b, world, geometry)
	_rear_bench(b)
	_folded_top(b)
	_bumpers(b)
	b.commit()
	_windscreen(world, geometry)
	Turbines.build(world, geometry, true)
	return _rear_lights(world, geometry)


static func _paint(p: Vector3, n: Vector3) -> Color:
	var colour := Color("#3d555e").lerp(Color("#789195"), clampf((p.y - 0.3) / 1.4, 0.0, 1.0))
	colour = colour.lerp(Color("#4d6770"), maxf(0.0, n.y) * 0.40)
	return colour.lerp(DEEP, maxf(0.0, -n.y) * 0.86)


static func _dark(p: Vector3, n: Vector3) -> Color:
	var colour := DEEP.lerp(Color("#29414b"), clampf(p.y / 1.5, 0.0, 1.0) * 0.85)
	return colour.lerp(Color("#0c161d"), maxf(0.0, -n.y) * 0.75)


static func _side(b, side: float) -> void:
	Profile.sweep(b, SIDE, side * 1.13, _paint, 4.0)
	# Carry the line below the bonnet hinge over both doors and into the roof pivot.
	var prev := Vector3.ZERO
	for i in 49:
		var x := lerpf(-0.175, 4.47, float(i) / 48.0)
		var s := Profile.sample(SIDE, x)
		var bead := Profile.cheek(SIDE, x, s.y + s.z - 0.076, side * 1.13, 4.0)
		if i > 0:
			b.beam(prev, bead, 0.023, 0.047, "#334d57")
			var offset := Vector3(0, 0.01, side * 0.013)
			b.beam(prev + offset, bead + offset, 0.015, 0.021, EDGE)
		prev = bead
	for span: Vector2 in [Vector2(0.18, 1.97), Vector2(2.21, 4.06)]:
		var s := Profile.sample(SIDE, span.x)
		var e := Profile.sample(SIDE, span.y)
		var line := [Vector2(span.x, s.y + s.z - 0.092), Vector2(span.x, 0.70),
			Vector2(span.x + 0.05, 0.61), Vector2(span.x + 0.16, 0.566),
			Vector2(span.y - 0.14, 0.566), Vector2(span.y - 0.035, 0.62),
			Vector2(span.y, 0.70), Vector2(span.y, e.y + e.z - 0.092)]
		for i in line.size() - 1:
			for j in 6:
				var a: Vector2 = line[i].lerp(line[i + 1], j / 6.0)
				var c: Vector2 = line[i].lerp(line[i + 1], (j + 1) / 6.0)
				b.beam(Profile.cheek(SIDE, a.x, a.y, side * 1.13, 4.0),
					Profile.cheek(SIDE, c.x, c.y, side * 1.13, 4.0), 0.012, 0.012, "#344c55")
		var grip := Profile.cheek(SIDE, span.y - 0.34, e.y + e.z - 0.212, side * 1.13, 4.0)
		b.beam(grip - Vector3.RIGHT * 0.13, grip + Vector3.RIGHT * 0.13, 0.054, 0.065, "#334d57")
		grip.z += side * 0.033
		b.beam(grip - Vector3.RIGHT * 0.10, grip + Vector3.RIGHT * 0.12, 0.025, 0.033, EDGE)
	# Inside padded armrests at the second row, with the same leg room as the first.
	b.box(Vector3(3.00, 1.04, side * 1.00 - 0.05), Vector3(3.85, 1.16, side * 1.00 + 0.05), "#253e48")


static func _rear_bench(b) -> void:
	# Second row leaves a full metre of footwell behind the front seat backs.
	b.box(Vector3(3.35, 0.46, -0.91), Vector3(4.08, 0.78, 0.91), DEEP)
	Profile.sweep(b, [Vector4(3.28, 0.85, 0.05, 0.85), Vector4(3.38, 0.90, 0.11, 0.91),
		Vector4(3.97, 0.92, 0.10, 0.91), Vector4(4.09, 0.91, 0.06, 0.85)], 0.0, "#29424c", 4.0)
	Cockpit._panel(b, 3.95, 0.19, 0.0, 0.91, 1.72, 0.92, 0.15, 0.23, "#213640")
	Cockpit._panel(b, 3.936, 0.035, 0.0, 1.05, 1.66, 0.84, 0.10, 0.23, "#304a54")
	for z: float in [-0.55, -0.28, 0.0, 0.28, 0.55]:
		b.beam(Vector3(3.975, 1.07, z), Vector3(4.10, 1.62, z), 0.012, 0.012, "#253b45")
	b.box(Vector3(2.28, 0.46, -0.84), Vector3(3.34, 0.478, 0.84), "#172a32")
	# Passenger grab rail is high enough to leave the shared footwell open below.
	for z: float in [-0.84, 0.84]:
		b.beam(Vector3(2.19, 0.54, z), Vector3(2.19, 1.23, z), 0.036, 0.036, "#344c56")
	b.beam(Vector3(2.19, 1.23, -0.84), Vector3(2.19, 1.23, 0.84), 0.04, 0.04, EDGE)


static func _folded_top(b) -> void:
	# A compact soft-top stack sits behind the rear passengers, kept below the windscreen.
	Profile.sweep(b, [Vector4(4.43, 1.585, 0.085, 0.97), Vector4(4.56, 1.62, 0.18, 1.00),
		Vector4(4.84, 1.53, 0.20, 0.89), Vector4(4.95, 1.48, 0.11, 0.76)], 0.0, "#1c3039", 4.0)
	# Straps wrap around the folds and buckle into the rear deck.
	for side: float in [-1.0, 1.0]:
		var z := side * 0.66
		_path(b, [Vector3(4.42, 1.58, z), Vector3(4.46, 1.70, z), Vector3(4.56, 1.795, z),
			Vector3(4.82, 1.72, z), Vector3(4.94, 1.58, z), Vector3(4.94, 1.44, z)], 0.042, "#405963")
		var pivot := Vector3(4.15, 1.545, side * 1.218)
		var end := Vector3(4.71, 1.65, side * 0.92)
		_path(b, [pivot, Vector3(4.46, 1.67, side * 1.072), end], 0.031, EDGE)
		b.beam(pivot, Vector3(4.74, 1.587, side * 0.91), 0.031, 0.029, "#79939a")


static func _bumpers(b) -> void:
	_path(b, [Vector3(4.91, 0.50, -1.12), Vector3(5.20, 0.53, -0.76),
		Vector3(5.20, 0.53, 0.76), Vector3(4.91, 0.50, 1.12)], 0.055, "#405c67")


static func _windscreen(world, geometry: Node3D) -> void:
	var node := Node3D.new()
	node.name = "TourerWindscreen"
	geometry.add_child(node)
	var b = world.new_builder(node, "tourer_glass")
	b.light = 0.0
	b.fog = 0.0
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.vertex_color_use_as_albedo = true
	glass.albedo_color = Color(1.0, 1.0, 1.0, 0.24)
	glass.roughness = 1.0
	b.target = b.custom_buffer(glass)
	# StandardMaterial uses vertex alpha as opacity; painted buffers use it for fog.
	b.fog = 1.0
	var front := PackedVector3Array([Vector3(-0.10, 1.47, -1.08), Vector3(-0.10, 1.47, 1.08),
		Vector3(0.20, 2.26, 1.04), Vector3(0.20, 2.26, -1.04)])
	var back := PackedVector3Array()
	for p in front:
		back.append(p + Vector3(0.016, 0, 0))
	b.loft(front, back, "#97b6bd")
	b.target = b.surf
	b.fog = 0.0
	b.beam(Vector3(-0.12, 1.432, -1.14), Vector3(-0.12, 1.432, 1.14), 0.085, 0.074, "#618088")
	for i in 4:
		b.beam(front[i], front[(i + 1) % 4], 0.032, 0.032, EDGE)
	b.beam(Vector3(-0.10, 1.47, 0), Vector3(0.20, 2.26, 0), 0.018, 0.018, "#6e8992")
	for side: float in [-1.0, 1.0]:
		b.beam(Vector3(-0.05, 1.61, side * 1.09), Vector3(-0.21, 1.80, side * 1.28), 0.025, 0.025, "#58757e")
		Model._pod(b, [Vector4(-0.23, 1.83, 0.09, 0.065), Vector4(-0.20, 1.83, 0.09, 0.065)], side * 1.28, "#73929b")
	b.commit()


static func _rear_lights(world, geometry: Node3D) -> Node3D:
	var node := Node3D.new()
	node.name = "RearLights"
	geometry.add_child(node)
	var b = world.new_builder(node, "tourer_tail_lamps")
	b.light = 0.0
	b.fog = 0.0
	# Recess the trim into the tail, leaving just the amber line proud.
	for i in 24:
		var a := _tail_point(float(i) / 12.0 - 1.0)
		var c := _tail_point(float(i + 1) / 12.0 - 1.0)
		b.beam(a, c, 0.126, 0.11, DEEP)
		b.beam(a + Vector3.RIGHT * 0.057, c + Vector3.RIGHT * 0.057, 0.031, 0.073, "#7e6043")
		b.beam(a + Vector3.RIGHT * 0.071, c + Vector3.RIGHT * 0.071, 0.026, 0.04, "#f6c27a")
	b.commit()
	return node


static func _tail_point(t: float) -> Vector3:
	return Vector3(5.196 - 0.079 * pow(t, 4), 0.95 + 0.022 * t * t, 0.785 * t)


static func _path(b, points: Array, width: float, shade) -> void:
	for i in points.size() - 1:
		b.beam(points[i], points[i + 1], width, width, shade)
