extends RefCounted
## First shape study from the user's side sketch. Nose -X, tail +X, width along Z.
## Metres: about 7 long including intakes, 2.3 wide, 2.17 high. One movable vehicle root.
const Light = preload("res://tower/light.gd")
const BODY := Color("#3c5764")
const DEEP := Color("#10181d")
const EDGE := Color("#6f8b93")
const AMBER := Color("#d08e4d")
const HOT := Color("#f6c27a")

## Clockwise side outline: raised screen, cockpit dip, long cargo shoulder, rounded tail;
## below, two large cutaways expose the ends of each continuous engine.
const PROFILE := [
	Vector2(-3.40, 1.02), Vector2(-3.30, 1.15), Vector2(-1.78, 1.43),
	Vector2(-1.30, 1.88), Vector2(-0.98, 2.00), Vector2(-0.66, 2.04),
	Vector2(-0.60, 1.55), Vector2(-0.45, 1.23), Vector2(-0.22, 1.15),
	Vector2(0.18, 1.15), Vector2(0.36, 1.28), Vector2(0.47, 2.10),
	Vector2(0.70, 2.17), Vector2(1.65, 2.05), Vector2(2.60, 1.90),
	Vector2(3.15, 1.72), Vector2(3.40, 1.51), Vector2(3.40, 1.22),
	Vector2(3.17, 1.07), Vector2(2.87, 0.94), Vector2(2.45, 1.00),
	Vector2(2.06, 0.89), Vector2(1.57, 0.57), Vector2(1.19, 0.22),
	Vector2(1.11, 0.04), Vector2(-0.91, 0.04), Vector2(-1.03, 0.30),
	Vector2(-1.27, 0.53), Vector2(-1.75, 0.75), Vector2(-2.10, 0.83),
	Vector2(-3.30, 0.99),
]


static func build(world, vehicle: Node3D) -> Node3D:
	var b = world.new_builder(vehicle, "speeder_body")
	b.light = 0.0
	# Fog weights stay enabled so the same model can later live in the city.
	for side: float in [-1.0, 1.0]:
		_side_shell(b, side)
		_engine(b, side)
	_belly(b)
	_cargo(b)
	_cockpit(b)
	_rear_housings(b)
	b.commit()
	_windscreen(world, vehicle)
	return _rear_lights(world, vehicle)


static func _paint(p: Vector3, n: Vector3) -> Color:
	if n.y < -0.5:
		return DEEP
	if n.y > 0.6:
		return Color("#223238")
	var c := Color("#263b45").lerp(BODY, clampf(p.y / 2.1, 0.0, 1.0))
	return Light.stone(c, n, p.y, [[0.0, -0.10], [2.2, 0.10]], 1.0, 0.12)


static func _engine_paint(_p: Vector3, n: Vector3) -> Color:
	return Color("#152128").lerp(Color("#30464f"), maxf(0.0, n.y) * 0.60)


static func _half_width(x: float) -> float:
	# A car-like plan: broad middle, rounded/tapered nose and tail, no outriggers.
	if x < -2.80:
		return lerpf(0.78, 1.04, clampf((x + 3.40) / 0.60, 0.0, 1.0))
	if x > 2.80:
		return lerpf(1.04, 0.80, clampf((x - 2.80) / 0.60, 0.0, 1.0))
	return 1.04


static func _side_shell(b, side: float) -> void:
	var profile := PackedVector2Array(PROFILE)
	var indices := Geometry2D.triangulate_polygon(profile)
	var outside := PackedVector3Array()
	var inside := PackedVector3Array()
	for p in profile:
		outside.append(Vector3(p.x, p.y, side * _half_width(p.x)))
		inside.append(Vector3(p.x, p.y, side * (_half_width(p.x) - 0.16)))
	# Triangulate each skin explicitly: the width varies, so these are not planar caps.
	for i in range(0, indices.size(), 3):
		var a: int = indices[i]
		var c: int = indices[i + 1]
		var d: int = indices[i + 2]
		var n := (outside[c] - outside[a]).cross(outside[d] - outside[a]).normalized()
		if n.z * side < 0.0:
			n = -n
		b.tri(outside[a], outside[c], outside[d], _paint, n)
		b.tri(inside[a], inside[c], inside[d], DEEP, -n)
	for i in profile.size():
		var j := (i + 1) % profile.size()
		var edge := profile[j] - profile[i]
		var n := Vector3(-edge.y, edge.x, 0).normalized()
		b.quad(outside[i], outside[j], inside[j], inside[i], _paint, n)


static func _belly(b) -> void:
	# Closed centre hull; the side fairings carry the deeper silhouette.
	b.prism_z(PackedVector2Array([
		Vector2(-3.36, 1.02), Vector2(-3.27, 1.14), Vector2(-1.78, 1.42),
		Vector2(-1.27, 1.10), Vector2(1.28, 1.10), Vector2(3.35, 1.24),
		Vector2(3.17, 1.07), Vector2(2.87, 0.94), Vector2(2.45, 1.00),
		Vector2(2.06, 0.89), Vector2(1.57, 0.57), Vector2(1.19, 0.22),
		Vector2(1.11, 0.04), Vector2(-0.91, 0.04), Vector2(-1.03, 0.30),
		Vector2(-1.27, 0.53), Vector2(-1.75, 0.75), Vector2(-2.10, 0.83),
		Vector2(-3.30, 0.99),
	]), -0.74, 0.74, _paint)
	# Broad front deck between the fairings, sloping gently up to the screen.
	b.loft(_deck_section(-3.32, 1.09, 0.72), _deck_section(-1.78, 1.42, 0.89), _paint)


static func _deck_section(x: float, y: float, width: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(x, y - 0.13, -width), Vector3(x, y, -width),
		Vector3(x, y, width), Vector3(x, y - 0.13, width)])


static func _cargo(b) -> void:
	# An empty OPEN tray, running from the cockpit bulkhead to the tail.
	b.box(Vector3(0.46, 1.10, -0.89), Vector3(3.17, 1.27, 0.89), DEEP)
	b.prism_z(PackedVector2Array([Vector2(0.34, 1.10), Vector2(0.47, 2.10),
		Vector2(0.70, 2.17), Vector2(0.70, 1.10)]), -0.89, 0.89, _paint)
	b.loft(_deck_section(3.14, 1.72, 0.90), _deck_section(3.40, 1.51, 0.80), _paint)
	b.box(Vector3(3.17, 1.15, -0.79), Vector3(3.40, 1.51, 0.79), _paint)
	# One slim sill at either edge, following the long rear slope.
	for side: float in [-1.0, 1.0]:
		for i in range(12, 16):
			var a: Vector2 = PROFILE[i]
			var c: Vector2 = PROFILE[i + 1]
			b.beam(Vector3(a.x, a.y, side * (_half_width(a.x) - 0.08)),
				Vector3(c.x, c.y, side * (_half_width(c.x) - 0.08)), 0.035, 0.025, "#526c76")


static func _cockpit(b) -> void:
	b.box(Vector3(-1.28, 1.06, -0.88), Vector3(0.35, 1.13, 0.88), DEEP)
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
	for i in 12:
		var angle := TAU * float(i) / 12.0
		pts.append(Vector3(x, y + sin(angle) * radius, z + cos(angle) * radius))
	return pts


static func _windscreen(world, vehicle: Node3D) -> void:
	var node := Node3D.new()
	node.name = "Windscreen"
	vehicle.add_child(node)
	var b = world.new_builder(node, "speeder_glass")
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.36, 0.56, 0.62, 0.46)
	glass.roughness = 1.0
	b.target = b.custom_buffer(glass)
	var pane := PackedVector3Array([Vector3(-1.80, 1.45, -0.87), Vector3(-0.75, 2.04, -0.87),
		Vector3(-0.75, 2.04, 0.87), Vector3(-1.80, 1.45, 0.87)])
	var back := PackedVector3Array()
	for p in pane:
		back.append(p + Vector3(0.025, -0.04, 0))
	b.loft(pane, back, Color.WHITE)
	b.target = b.surf
	for side: float in [-1.0, 1.0]:
		b.beam(Vector3(-1.80, 1.44, side * 0.89), Vector3(-0.72, 2.04, side * 0.89), 0.035, 0.035, EDGE)
	b.beam(Vector3(-0.72, 2.04, -0.89), Vector3(-0.72, 2.04, 0.89), 0.035, 0.035, "#526c76")
	b.commit()


static func _rear_lights(world, vehicle: Node3D) -> Node3D:
	var node := Node3D.new()
	node.name = "RearLights"
	vehicle.add_child(node)
	var b = world.new_builder(node, "speeder_rear_lights")
	b.light = 0.0
	for side: float in [-1.0, 1.0]:
		var z := side * 0.57
		# Small rectangular lens in the tail; the lit state can be toggled as a unit.
		b.box(Vector3(3.402, 1.27, z - 0.17), Vector3(3.424, 1.48, z + 0.17), HOT)
		# Warm painted bezel spill, rather than an engine point light.
		b.box(Vector3(3.401, 1.235, z - 0.205), Vector3(3.411, 1.515, z + 0.205), "#8a633e")
		# Side marker at the very end reproduces the rectangle in the side sketch.
		var lens := _side_lens(side, 0.012)
		var back := PackedVector3Array()
		for p in lens:
			back.append(p - Vector3(0, 0, side * 0.02))
		b.loft(lens, back, AMBER)
	b.commit()
	return node


static func _rear_housings(b) -> void:
	# Physical lenses remain when the emissive face and its warm spill are switched off.
	for side: float in [-1.0, 1.0]:
		var z := side * 0.57
		b.box(Vector3(3.399, 1.235, z - 0.205), Vector3(3.410, 1.515, z + 0.205), DEEP)
		var lens := _side_lens(side, 0.006)
		var back := PackedVector3Array()
		for p in lens:
			back.append(p - Vector3(0, 0, side * 0.015))
		b.loft(lens, back, "#18262d")


static func _side_lens(side: float, offset: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(3.14, 1.27, side * (_half_width(3.14) + offset)),
		Vector3(3.40, 1.27, side * (_half_width(3.40) + offset)),
		Vector3(3.40, 1.49, side * (_half_width(3.40) + offset)),
		Vector3(3.14, 1.49, side * (_half_width(3.14) + offset))])
