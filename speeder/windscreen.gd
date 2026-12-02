extends RefCounted
## One curved screen, swept around the front and both sides of the open cockpit.
## Nose -X, tail +X. The glass is a single thin closed shell, with no internal caps.
const Body = preload("res://speeder/body.gd")
const ARC := 100.0 * PI / 180.0
const ROUND_START := 80.0 * PI / 180.0
const ARC_STEPS := 96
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
	var angles := _angles()
	for i in angles.size() - 1:
		var a := angles[i]
		var c := angles[i + 1]
		for j in RISE_STEPS:
			var v0 := float(j) / RISE_STEPS
			var v1 := float(j + 1) / RISE_STEPS
			var middle := (a + c) * 0.5
			var span := _span(middle)
			var n := _normal(middle, lerpf(span.x, span.y, (v0 + v1) * 0.5))
			_quad(b, _skin(a, v0, 1), _skin(c, v0, 1), _skin(c, v1, 1), _skin(a, v1, 1), n)
			_quad(b, _skin(a, v0, -1), _skin(c, v0, -1), _skin(c, v1, -1), _skin(a, v1, -1), -n)
		# Only the true top and bottom boundary edges are closed, never segment dividers.
		for v: float in [0.0, 1.0]:
			var edge_n := _rise_tangent((a + c) * 0.5, v).normalized() * (-1.0 if v == 0.0 else 1.0)
			_quad(b, _skin(a, v, 1), _skin(c, v, 1), _skin(c, v, -1), _skin(a, v, -1), edge_n)
	b.target = b.surf
	# A single closed rim rounds the low side tips; there are no upright end pillars
	# or butt joints where top, side and lower frames would otherwise meet.
	var path := PackedVector3Array()
	var heights := PackedFloat32Array()
	var directions := PackedVector3Array()
	var radii := PackedFloat32Array()
	for a in angles:
		var v := _span(a).x
		path.append(_point(a, v))
		heights.append(v)
		directions.append(_normal(a, v))
		radii.append(_rim_radius(a, v))
	for i in range(angles.size() - 2, 0, -1):
		var a := angles[i]
		var v := _span(a).y
		path.append(_point(a, v))
		heights.append(v)
		directions.append(_normal(a, v))
		radii.append(_rim_radius(a, v))
	_rim(b, path, heights, directions, radii)
	b.commit()


static func _angles() -> Array[float]:
	var result: Array[float] = []
	# Concentrate samples at the rounded tips, where the outline turns back on itself.
	for i in ARC_STEPS + 1:
		result.append(ARC * sin(lerpf(-PI * 0.5, PI * 0.5, float(i) / ARC_STEPS)))
	result.append(-ROUND_START)
	result.append(ROUND_START)
	result.sort()
	return result


static func _span(a: float) -> Vector2:
	var angle := absf(a)
	if angle <= ROUND_START:
		return Vector2(0.0, lerpf(1.0, 0.40, smoothstep(50.0 * PI / 180.0, ROUND_START, angle)))
	# An elliptical return joins the upper and lower outlines with matching tangents.
	# The low tips curve around continuously, instead of ending in a vertical cut.
	var t := clampf((angle - ROUND_START) / (ARC - ROUND_START), 0.0, 1.0)
	var radius := 0.20 * sqrt(maxf(0.0, 1.0 - t * t))
	return Vector2(0.20 - radius, 0.20 + radius)


static func _point(a: float, v: float) -> Vector3:
	var s := sin(a)
	var lower := Vector3(-0.25 - 1.55 * cos(a), 1.43 - 0.28 * s * s, 0.90 * s)
	# Seat the lower rim in the actual curved shoulder instead of a separate height arc.
	lower.y = Body.point(lower.x, lower.z / Body.section(lower.x).z, true).y + 0.01
	var upper := Vector3(-0.10 - 0.85 * cos(a), 2.06 - 0.30 * s * s, 0.87 * s)
	upper = lower.lerp(upper, 0.75)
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
	var span := _span(a)
	var height := lerpf(span.x, span.y, v)
	return _point(a, height) + _normal(a, height) * HALF_THICKNESS * side


static func _quad(b, a: Vector3, c: Vector3, d: Vector3, e: Vector3, n: Vector3) -> void:
	# Each rounded tip has one shared vertex per skin; skip only its collapsed fan faces.
	if (c - a).cross(d - a).length_squared() > 1e-16:
		b.tri(a, c, d, _tint, n)
	if (d - a).cross(e - a).length_squared() > 1e-16:
		b.tri(a, d, e, _tint, n)


static func _tint(p: Vector3, _n: Vector3) -> Color:
	# A restrained painted tint, not a reflection map or specular highlight.
	return Color("#405f6a").lerp(Color("#76929b"), clampf((p.y - 1.10) / 1.05, 0.0, 1.0) * 0.48)


static func _rim_radius(a: float, v: float) -> float:
	# The small return curves need a slimmer rim than the broad lower cowl edge.
	return lerpf(0.019, 0.013, v) * lerpf(1.0, 0.42, smoothstep(ROUND_START, ARC, absf(a)))


static func _rim(b, path: PackedVector3Array, heights: PackedFloat32Array,
		directions: PackedVector3Array, radii: PackedFloat32Array) -> void:
	var rings: Array[PackedVector3Array] = []
	for i in path.size():
		var tangent := (path[(i + 1) % path.size()] - path[posmod(i - 1, path.size())]).normalized()
		# The glass normal is a continuous frame, including where the rim turns vertical.
		var u := (directions[i] - tangent * directions[i].dot(tangent)).normalized()
		var v := tangent.cross(u).normalized()
		var radius := radii[i]
		var ring := PackedVector3Array()
		for k in 8:
			var angle := TAU * float(k) / 8.0
			ring.append(path[i] + radius * (u * cos(angle) + v * sin(angle)))
		rings.append(ring)
	for i in path.size():
		var next := (i + 1) % path.size()
		var colour := Color("#354c57").lerp(Color("#526c76"), (heights[i] + heights[next]) * 0.5)
		for k in 8:
			var j := (k + 1) % 8
			var n := ((rings[i][k] + rings[i][j]) * 0.5 - path[i]).normalized()
			b.quad(rings[i][k], rings[next][k], rings[next][j], rings[i][j], colour, n)
