extends RefCounted
## One curved screen, swept around the front and both sides of the open cockpit.
## Nose -X, tail +X. The glass is a single thin closed shell, with no internal caps.
const Body = preload("res://speeder/body.gd")
const ARC := 100.0 * PI / 180.0
const ARC_STEPS := 64
const RISE_STEPS := 8
const HALF_THICKNESS := 0.012


static func build(world, vehicle: Node3D) -> void:
	var node := Node3D.new()
	node.name = "Windscreen"
	vehicle.add_child(node)
	var b = world.new_builder(node, "speeder_wrap_glass")
	b.light = 0.0
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.vertex_color_use_as_albedo = true
	glass.albedo_color = Color(1.0, 1.0, 1.0, 0.40)
	glass.roughness = 1.0
	b.target = b.custom_buffer(glass)
	for i in ARC_STEPS:
		var a := lerpf(-ARC, ARC, float(i) / ARC_STEPS)
		var c := lerpf(-ARC, ARC, float(i + 1) / ARC_STEPS)
		for j in RISE_STEPS:
			var v0 := float(j) / RISE_STEPS
			var v1 := float(j + 1) / RISE_STEPS
			var n := _normal((a + c) * 0.5, (v0 + v1) * 0.5)
			b.quad(_skin(a, v0, 1), _skin(c, v0, 1), _skin(c, v1, 1), _skin(a, v1, 1), _tint, n)
			b.quad(_skin(a, v0, -1), _skin(c, v0, -1), _skin(c, v1, -1), _skin(a, v1, -1), _tint, -n)
		# Only the true top and bottom boundary edges are closed, never segment dividers.
		for v: float in [0.0, 1.0]:
			var edge_n := _rise_tangent((a + c) * 0.5, v).normalized() * (-1.0 if v == 0.0 else 1.0)
			b.quad(_skin(a, v, 1), _skin(c, v, 1), _skin(c, v, -1), _skin(a, v, -1), _tint, edge_n)
	for a: float in [-ARC, ARC]:
		for j in RISE_STEPS:
			var v0 := float(j) / RISE_STEPS
			var v1 := float(j + 1) / RISE_STEPS
			var edge_n := _arc_tangent(a, (v0 + v1) * 0.5).normalized() * signf(a)
			b.quad(_skin(a, v0, 1), _skin(a, v1, 1), _skin(a, v1, -1), _skin(a, v0, -1), _tint, edge_n)
	b.target = b.surf
	# Slender physical rims follow the same curves; no straight A-pillars cut off the sides.
	for v: float in [0.0, 1.0]:
		var path := PackedVector3Array()
		for i in ARC_STEPS + 1:
			path.append(_point(lerpf(-ARC, ARC, float(i) / ARC_STEPS), v))
		_tube(b, path, 0.023 if v == 0.0 else 0.015, Color("#354c57") if v == 0.0 else Color("#526c76"))
	for a: float in [-ARC, ARC]:
		var path := PackedVector3Array()
		for j in RISE_STEPS + 1:
			path.append(_point(a, float(j) / RISE_STEPS))
		_tube(b, path, 0.013, Color("#415b66"))
	b.commit()


static func _point(a: float, v: float) -> Vector3:
	var s := sin(a)
	var lower := Vector3(-0.25 - 1.55 * cos(a), 1.43 - 0.28 * s * s, 0.90 * s)
	# Seat the lower rim in the actual curved shoulder instead of a separate height arc.
	lower.y = Body.point(lower.x, lower.z / Body.section(lower.x).z, true).y + 0.01
	var upper := Vector3(-0.10 - 0.85 * cos(a), 2.06 - 0.30 * s * s, 0.87 * s)
	# A small outward bow gives the pane curvature vertically as well as around the cockpit.
	var bow := Vector3(-cos(a), 0.0, s) * (0.035 * sin(PI * v))
	return lower.lerp(upper, v) + bow


static func _arc_tangent(a: float, v: float) -> Vector3:
	return _point(a + 0.0001, v) - _point(a - 0.0001, v)


static func _rise_tangent(a: float, v: float) -> Vector3:
	return _point(a, v + 0.0001) - _point(a, v - 0.0001)


static func _normal(a: float, v: float) -> Vector3:
	return _arc_tangent(a, v).cross(_rise_tangent(a, v)).normalized()


static func _skin(a: float, v: float, side: float) -> Vector3:
	return _point(a, v) + _normal(a, v) * HALF_THICKNESS * side


static func _tint(p: Vector3, _n: Vector3) -> Color:
	# A restrained painted tint, not a reflection map or specular highlight.
	return Color("#405f6a").lerp(Color("#76929b"), clampf((p.y - 1.10) / 1.05, 0.0, 1.0) * 0.48)


static func _tube(b, path: PackedVector3Array, radius: float, colour: Color) -> void:
	var rings: Array[PackedVector3Array] = []
	var tangents: Array[Vector3] = []
	for i in path.size():
		var tangent := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var u := tangent.cross(Vector3.UP if absf(tangent.y) < 0.9 else Vector3.RIGHT).normalized()
		var v := tangent.cross(u).normalized()
		var ring := PackedVector3Array()
		for k in 8:
			var angle := TAU * float(k) / 8.0
			ring.append(path[i] + radius * (u * cos(angle) + v * sin(angle)))
		rings.append(ring)
		tangents.append(tangent)
	for i in path.size() - 1:
		for k in 8:
			var j := (k + 1) % 8
			var n := ((rings[i][k] + rings[i][j]) * 0.5 - path[i]).normalized()
			b.quad(rings[i][k], rings[i + 1][k], rings[i + 1][j], rings[i][j], colour, n)
	b.poly(rings[0], colour, -tangents[0])
	b.poly(rings[-1], colour, tangents[-1])
