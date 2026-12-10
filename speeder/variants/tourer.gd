extends RefCounted
## A long, open coachbuilt touring speeder: high bonnet, two rows and swept hover skirts.
## Model coordinates: nose -X, tail +X. The standard cockpit/driver fit is retained.
const Cockpit = preload("res://speeder/cockpit.gd")
const Model = preload("res://speeder/model.gd")
const Turbines = preload("res://speeder/variants/turbines.gd")
const DEEP := Color("#10181d")
const EDGE := Color("#789397")
const SLATE := Color("#607a80")
const FENDER := [Vector4(-4.10, 0.64, 0.07, 0.10), Vector4(-3.65, 0.89, 0.14, 0.28),
		Vector4(-2.85, 1.04, 0.20, 0.34), Vector4(-1.9, 0.81, 0.19, 0.34),
		Vector4(-0.85, 0.47, 0.095, 0.29), Vector4(0.8, 0.44, 0.085, 0.29),
		Vector4(2.05, 0.57, 0.14, 0.30), Vector4(2.9, 0.93, 0.23, 0.34),
		Vector4(4.14, 1.04, 0.22, 0.34), Vector4(4.82, 0.80, 0.13, 0.24),
		Vector4(5.14, 0.61, 0.045, 0.06)]


static func fender_section(x: float) -> Vector4:
	# The same Catmull-Rom section used by the closed fender skin.
	for i in FENDER.size() - 1:
		var a: Vector4 = FENDER[i]
		var c: Vector4 = FENDER[i + 1]
		if x <= c.x:
			var before: Vector4 = FENDER[maxi(0, i - 1)]
			var after: Vector4 = FENDER[mini(FENDER.size() - 1, i + 2)]
			var t := clampf((x - a.x) / (c.x - a.x), 0.0, 1.0)
			var section: Vector4 = 0.5 * ((2.0 * a) + (-before + c) * t +
				(2.0 * before - 5.0 * a + 4.0 * c - after) * t * t +
				(-before + 3.0 * a - 3.0 * c + after) * t * t * t)
			section.x = x
			return section
	return FENDER[-1]


static func build(world, geometry: Node3D) -> Node3D:
	var b = world.new_builder(geometry, "tourer_coachwork")
	b.light = 0.0
	b.fog = 0.0
	# The long bonnet is a full rounded solid, tapering to the tall radiator face.
	_solid(b, [Vector4(-3.92, 1.10, 0.61, 0.64), Vector4(-3.76, 1.11, 0.65, 0.73),
		Vector4(-2.95, 1.09, 0.64, 0.80), Vector4(-1.65, 1.02, 0.62, 0.94),
		Vector4(-0.65, 0.95, 0.58, 1.14), Vector4(-0.12, 0.94, 0.54, 1.22)], 0.0, _paint, 3.2)
	# A low closed keel forms the floor of both cabins, without filling their footwells.
	_solid(b, [Vector4(-0.25, 0.34, 0.10, 1.13), Vector4(0.7, 0.34, 0.12, 1.22),
		Vector4(3.9, 0.34, 0.12, 1.22), Vector4(4.55, 0.42, 0.12, 1.05)], 0.0, _dark, 4.0)
	b.box(Vector3(-0.12, 0.40, -1.02), Vector3(4.45, 0.46, 1.02), DEEP)
	for side: float in [-1.0, 1.0]:
		_side(b, side)
		_fender(b, side)
		_hood_details(b, side)
		_headlamp(b, side)
	# Tall rounded rear quarter closes the cabin and carries the folded hood.
	_solid(b, [Vector4(4.12, 0.98, 0.62, 1.23), Vector4(4.45, 0.98, 0.62, 1.22),
		Vector4(4.85, 0.95, 0.58, 1.10), Vector4(5.12, 0.89, 0.43, 0.80),
		Vector4(5.21, 0.87, 0.24, 0.24)], 0.0, _paint, 3.0)
	Cockpit.build(b, world, geometry)
	_rear_bench(b)
	_folded_top(b)
	_grille(b)
	_bumpers(b)
	b.commit()
	_windscreen(world, geometry)
	Turbines.build(world, geometry, fender_section, 1.23, true)
	return _rear_lights(world, geometry)


static func _paint(p: Vector3, n: Vector3) -> Color:
	var colour := Color("#3d555e").lerp(Color("#789195"), clampf((p.y - 0.3) / 1.4, 0.0, 1.0))
	colour = colour.lerp(Color("#4d6770"), maxf(0.0, n.y) * 0.40)
	return colour.lerp(DEEP, maxf(0.0, -n.y) * 0.86)


static func _dark(p: Vector3, n: Vector3) -> Color:
	var colour := DEEP.lerp(Color("#29414b"), clampf(p.y / 1.5, 0.0, 1.0) * 0.85)
	return colour.lerp(Color("#0c161d"), maxf(0.0, -n.y) * 0.75)


static func _side(b, side: float) -> void:
	# A narrow closed side wall leaves a true empty passenger well all the way aft.
	_solid(b, [Vector4(-0.18, 0.93, 0.55, 0.15), Vector4(0.6, 0.93, 0.55, 0.15),
		Vector4(1.7, 0.93, 0.55, 0.15), Vector4(2.7, 0.97, 0.59, 0.15),
		Vector4(3.8, 1.00, 0.62, 0.15), Vector4(4.45, 1.00, 0.61, 0.15)], side * 1.13, _paint, 4.0)
	# One continuous belt line follows the rising rear cabin, ending in the folded hood.
	var rail := [Vector3(-0.12, 1.485, side * 1.15), Vector3(0.8, 1.485, side * 1.15),
		Vector3(1.7, 1.485, side * 1.15), Vector3(2.7, 1.565, side * 1.15),
		Vector3(3.8, 1.625, side * 1.15), Vector3(4.43, 1.615, side * 1.15)]
	_path(b, rail, 0.032, EDGE)
	# Door divisions and handles are broad readable strokes rather than panel noise.
	for span: Vector2 in [Vector2(0.18, 1.97), Vector2(2.21, 4.06)]:
		var z: float = side * 1.283
		_path(b, [Vector3(span.x, 1.39, z), Vector3(span.x, 0.68, z),
			Vector3(span.x + 0.14, 0.56, z), Vector3(span.y - 0.12, 0.56, z),
			Vector3(span.y, 0.68, z), Vector3(span.y, 1.44, z)], 0.012, "#344c55")
		b.beam(Vector3(span.y - 0.42, 1.28, z), Vector3(span.y - 0.18, 1.28, z), 0.035, 0.045, EDGE)
	# Inside padded armrests at the second row, with the same leg room as the first.
	b.box(Vector3(3.00, 1.04, side * 1.00 - 0.05), Vector3(3.85, 1.16, side * 1.00 + 0.05), "#253e48")


static func _fender(b, side: float) -> void:
	# The pre-war fender sweep becomes a continuous hovering skirt, not a wheel arch.
	_solid(b, FENDER, side * 1.23, _dark, 2.5)
	# A single pale piping line keeps the long sculptural sweep readable.
	var points: Array = []
	for p: Vector2 in [Vector2(-3.98, 0.73), Vector2(-3.55, 1.02), Vector2(-2.85, 1.22),
		Vector2(-2.05, 1.01), Vector2(-0.85, 0.56), Vector2(0.8, 0.525),
		Vector2(2.1, 0.72), Vector2(2.95, 1.15), Vector2(4.12, 1.25),
		Vector2(4.75, 0.91), Vector2(5.05, 0.68)]:
		points.append(Vector3(p.x, p.y, side * 1.30))
	_path(b, points, 0.018, "#49616b")
	# The original speeder's smaller open turbines are attached separately beneath these skirts.
	# Running board, a narrow horizontal shelf joining the two repulsor clusters.
	_solid(b, [Vector4(-1.3, 0.38, 0.045, 0.26), Vector4(-0.8, 0.36, 0.055, 0.31),
		Vector4(1.7, 0.36, 0.055, 0.31), Vector4(2.25, 0.43, 0.045, 0.20)], side * 1.21, "#213640", 4.0)


static func _hood_details(b, side: float) -> void:
	# Three broad side breathing slots instead of a car's radiator slit texture.
	for i in 3:
		var x: float = -2.95 + float(i) * 0.57
		var z: float = side * lerpf(0.806, 0.928, float(i) / 2.0)
		b.beam(Vector3(x, 1.18, z), Vector3(x + 0.36, 1.18, z + side * 0.045), 0.065, 0.22, DEEP)
	# The restrained bonnet spine gives a strong forward axis.
	if side > 0.0:
		b.beam(Vector3(-3.65, 1.764, 0), Vector3(-1.62, 1.647, 0), 0.024, 0.025, EDGE)


static func _headlamp(b, side: float) -> void:
	var z: float = side * 1.13
	b.beam(Vector3(-3.23, 0.99, z), Vector3(-3.23, 1.43, z), 0.055, 0.055, DEEP)
	Model._pod(b, [Vector4(-3.42, 1.42, 0.235, 0.235), Vector4(-3.31, 1.42, 0.25, 0.25),
		Vector4(-3.10, 1.42, 0.15, 0.15)], z, _dark)
	Model._pod(b, [Vector4(-3.438, 1.42, 0.213, 0.213), Vector4(-3.42, 1.42, 0.213, 0.213)], z, "#8a6a4d")
	Model._pod(b, [Vector4(-3.448, 1.42, 0.175, 0.175), Vector4(-3.44, 1.42, 0.175, 0.175)], z, "#f6c27a")


static func _grille(b) -> void:
	# The upright prow uses a broad shield-like radiator outline with large vertical flutes.
	var outline := PackedVector2Array([Vector2(-0.56, 0.67), Vector2(0.56, 0.67),
		Vector2(0.63, 1.39), Vector2(0.48, 1.65), Vector2(0, 1.75),
		Vector2(-0.48, 1.65), Vector2(-0.63, 1.39)])
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for p: Vector2 in outline:
		front.append(Vector3(-3.954, p.y, p.x))
		back.append(Vector3(-3.90, p.y, p.x))
	b.loft(front, back, EDGE)
	for i in outline.size():
		outline[i] = Vector2(outline[i].x * 0.89, 1.2 + (outline[i].y - 1.2) * 0.88)
	front.clear()
	back.clear()
	for p: Vector2 in outline:
		front.append(Vector3(-3.965, p.y, p.x))
		back.append(Vector3(-3.951, p.y, p.x))
	b.loft(front, back, DEEP)
	for z: float in [-0.40, -0.27, -0.135, 0.0, 0.135, 0.27, 0.40]:
		b.beam(Vector3(-3.978, 0.79, z), Vector3(-3.978, 1.57 - absf(z) * 0.13, z), 0.024, 0.028, "#49636c")
	# A tiny geometric fin, rather than a real-world badge.
	b.prism_z(PackedVector2Array([Vector2(-3.72, 1.76), Vector2(-3.45, 1.78),
		Vector2(-3.58, 1.91)]), -0.02, 0.02, EDGE)


static func _rear_bench(b) -> void:
	# Second row leaves a full metre of footwell behind the front seat backs.
	b.box(Vector3(3.35, 0.46, -0.91), Vector3(4.08, 0.78, 0.91), DEEP)
	_solid(b, [Vector4(3.28, 0.85, 0.05, 0.85), Vector4(3.38, 0.90, 0.11, 0.91),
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
	_solid(b, [Vector4(4.43, 1.61, 0.06, 0.97), Vector4(4.56, 1.68, 0.12, 1.00),
		Vector4(4.84, 1.62, 0.11, 0.89), Vector4(4.95, 1.55, 0.04, 0.76)], 0.0, "#1c3039", 4.0)
	for x: float in [4.57, 4.72]:
		b.beam(Vector3(x, 1.776, -0.79), Vector3(x, 1.776, 0.79), 0.014, 0.014, "#344d57")
	for side: float in [-1.0, 1.0]:
		_path(b, [Vector3(3.95, 1.64, side * 1.17), Vector3(4.5, 1.80, side * 1.04),
			Vector3(4.82, 1.68, side * 0.97)], 0.025, "#5c7881")


static func _bumpers(b) -> void:
	_path(b, [Vector3(-3.88, 0.53, -1.40), Vector3(-4.12, 0.54, -1.1),
		Vector3(-4.16, 0.54, 1.1), Vector3(-3.88, 0.53, 1.40)], 0.065, "#506e78")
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
	# A slim light bar follows the outside of the rounded tail rather than hiding in it.
	var points := [Vector3(5.16, 0.95, -0.75), Vector3(5.255, 0.95, -0.38),
		Vector3(5.265, 0.95, 0.0), Vector3(5.255, 0.95, 0.38), Vector3(5.16, 0.95, 0.75)]
	for i in points.size() - 1:
		b.beam(points[i], points[i + 1], 0.085, 0.085, "#7e6043")
		b.beam(points[i] + Vector3(0.035, 0, 0), points[i + 1] + Vector3(0.035, 0, 0), 0.04, 0.04, "#f6c27a")
	b.commit()
	return node


static func _path(b, points: Array, width: float, shade) -> void:
	for i in points.size() - 1:
		b.beam(points[i], points[i + 1], width, width, shade)


## Smooth closed superellipse loft; every individual component has both end caps.
static func _solid(b, knots: Array, z: float, shade, exponent := 2.8) -> void:
	var rings: Array[PackedVector3Array] = []
	for i in knots.size() - 1:
		var before: Vector4 = knots[maxi(0, i - 1)]
		var a: Vector4 = knots[i]
		var c: Vector4 = knots[i + 1]
		var after: Vector4 = knots[mini(knots.size() - 1, i + 2)]
		for step in 8:
			var t := float(step) / 8.0
			var s: Vector4 = 0.5 * ((2.0 * a) + (-before + c) * t +
				(2.0 * before - 5.0 * a + 4.0 * c - after) * t * t +
				(-before + 3.0 * a - 3.0 * c + after) * t * t * t)
			s.x = lerpf(a.x, c.x, t)
			rings.append(_ring(s, z, exponent))
	rings.append(_ring(knots[-1], z, exponent))
	b.poly(rings[0], shade, Vector3.LEFT)
	b.poly(rings[-1], shade, Vector3.RIGHT)
	for i in rings.size() - 1:
		b.loft(rings[i], rings[i + 1], shade, false)


static func _ring(s: Vector4, z: float, exponent: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in 40:
		var angle := TAU * float(i) / 40.0
		var v := sin(angle)
		var u := cos(angle)
		points.append(Vector3(s.x, s.y + signf(v) * pow(absf(v), 2.0 / exponent) * maxf(0.002, s.z),
			z + signf(u) * pow(absf(u), 2.0 / exponent) * maxf(0.002, s.w)))
	return points
