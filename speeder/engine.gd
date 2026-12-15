extends RefCounted
## Two exposed forward turbines, nose -X. The intake is a recessed closed cavity,
## with broad swept vanes and a dark bullet; the aft housing nests into the cowl.
const HEIGHT := 0.76
const SIDE_OFFSET := 0.78
const FAN_CENTER := Vector3(-3.185, HEIGHT, SIDE_OFFSET)
const SEGMENTS := 64
const VANES := 14
const DEEP := Color("#10181d")


static func build(b, side: float) -> void:
	var z := side * SIDE_OFFSET
	# Rounded intake lip, tapered shoulder and one quiet cylindrical casing.
	var sections := [[-3.38, 0.50], [-3.34, 0.54], [-3.20, 0.54], [-3.12, 0.47],
		[-2.90, 0.43], [-1.28, 0.43], [-1.05, 0.39]]
	for i in sections.size() - 1:
		b.loft(_ring(float(sections[i][0]), z, float(sections[i][1])),
			_ring(float(sections[i + 1][0]), z, float(sections[i + 1][1])), _paint, false)
	b.poly(_ring(-1.05, z, 0.39), DEEP, Vector3.RIGHT)
	# The lip joins the inner throat, which ends at a dark fan backplate. This is
	# one closed shell; no front disk obscures the fan or leaves an open back.
	_annulus(b, -3.38, z, 0.445, 0.50, _bezel, Vector3.LEFT)
	_inner_throat(b, z, -3.38, 0.445, -3.10, 0.405)
	b.poly(_ring(-3.10, z, 0.405), DEEP, Vector3.LEFT)
	_bullet(b, z)
	# Three broad collars and four long ribs give readable engine structure,
	# without the pipes, bolts or fine mechanical noise of the references.
	for x: float in [-2.83, -2.16, -1.47]:
		_collar(b, z, x - 0.055, x + 0.055, 0.423, 0.463)
	for i in 4:
		_rib(b, z, PI * 0.5 * float(i))


static func _ring(x: float, z: float, radius: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in SEGMENTS:
		pts.append(_radial(x, z, radius, TAU * float(i) / float(SEGMENTS)))
	return pts


static func _radial(x: float, z: float, radius: float, angle: float) -> Vector3:
	return Vector3(x, HEIGHT + sin(angle) * radius, z + cos(angle) * radius)


static func _annulus(b, x: float, z: float, inner: float, outer: float,
		shade, n: Vector3) -> void:
	for i in SEGMENTS:
		var a := TAU * float(i) / float(SEGMENTS)
		var c := TAU * float(i + 1) / float(SEGMENTS)
		b.quad(_radial(x, z, inner, a), _radial(x, z, outer, a),
			_radial(x, z, outer, c), _radial(x, z, inner, c), shade, n)


static func _inner_throat(b, z: float, x0: float, r0: float, x1: float, r1: float) -> void:
	for i in SEGMENTS:
		var a := TAU * float(i) / float(SEGMENTS)
		var c := TAU * float(i + 1) / float(SEGMENTS)
		var mid := (a + c) * 0.5
		var n := Vector3((r1 - r0) / (x1 - x0), -sin(mid), -cos(mid)).normalized()
		b.quad(_radial(x0, z, r0, a), _radial(x1, z, r1, a),
			_radial(x1, z, r1, c), _radial(x0, z, r0, c), _throat_paint, n)


static func fan(b, side: float) -> void:
	var step := TAU / float(VANES)
	for i in VANES:
		var a := step * float(i)
		# Each vane is a solid swept quadrilateral. Its broad face remains legible
		# from a distance, while the gaps expose the recessed dark backplate.
		var front := PackedVector3Array()
		for polar: Vector2 in [Vector2(0.135, 0.20), Vector2(0.398, 0.0),
				Vector2(0.398, step * 0.75), Vector2(0.135, 0.20 + step * 0.72)]:
			front.append(fan_point(polar, a, side))
		var back := PackedVector3Array()
		for p in front:
			back.append(p + Vector3(0.085, 0, 0))
		b.loft(front, back, _vane_paint)


## Blade positions relative to the hub. Mirror the sweep on the opposite shaft.
static func fan_point(polar: Vector2, angle: float, side: float) -> Vector3:
	return Vector3(0, sin(angle + polar.y) * polar.x, side * cos(angle + polar.y) * polar.x)


static func _bullet(b, z: float) -> void:
	var sections := [[-3.30, 0.018], [-3.285, 0.065], [-3.25, 0.108],
		[-3.20, 0.138], [-3.10, 0.145]]
	for i in sections.size() - 1:
		b.loft(_ring(float(sections[i][0]), z, float(sections[i][1])),
			_ring(float(sections[i + 1][0]), z, float(sections[i + 1][1])), _bullet_paint, false)
	b.poly(_ring(-3.30, z, 0.018), _bullet_paint, Vector3.LEFT)
	b.poly(_ring(-3.10, z, 0.145), DEEP, Vector3.RIGHT)


static func _collar(b, z: float, x0: float, x1: float, inner: float, outer: float) -> void:
	b.loft(_ring(x0, z, outer), _ring(x1, z, outer), _bezel, false)
	_inner_throat(b, z, x0, inner, x1, inner)
	_annulus(b, x0, z, inner, outer, _bezel, Vector3.LEFT)
	_annulus(b, x1, z, inner, outer, _bezel, Vector3.RIGHT)


static func _rib(b, z: float, angle: float) -> void:
	var normal := Vector3(0, sin(angle), cos(angle))
	var tangent := Vector3(0, cos(angle), -sin(angle)) * 0.045
	var centre := Vector3(-2.70, HEIGHT, z)
	var front := PackedVector3Array([centre + normal * 0.425 - tangent,
		centre + normal * 0.474 - tangent, centre + normal * 0.474 + tangent,
		centre + normal * 0.425 + tangent])
	var back := PackedVector3Array()
	for p in front:
		back.append(p + Vector3(1.38, 0, 0))
	b.loft(front, back, _paint)


static func _paint(p: Vector3, n: Vector3) -> Color:
	var c := Color("#17242b").lerp(Color("#314650"), clampf((p.y - HEIGHT + 0.54) / 1.08, 0.0, 1.0) * 0.68)
	return c.lerp(DEEP, maxf(0.0, -n.y) * 0.65)


static func _bezel(p: Vector3, n: Vector3) -> Color:
	var c := Color("#334a54").lerp(Color("#6b858c"), clampf((p.y - HEIGHT + 0.54) / 1.08, 0.0, 1.0) * 0.54)
	return c.lerp(Color("#263a43"), maxf(0.0, -n.y) * 0.45)


static func _throat_paint(p: Vector3, _n: Vector3) -> Color:
	return DEEP.lerp(Color("#2b424c"), clampf((-p.x - 3.10) / 0.28, 0.0, 1.0) * 0.60)


static func _vane_paint(p: Vector3, n: Vector3) -> Color:
	var c := Color("#304650").lerp(Color("#526a74"), clampf((p.y + 0.40) / 0.80, 0.0, 1.0) * 0.72)
	return c.lerp(DEEP, 0.55 if n.x > -0.5 else 0.0)


static func _bullet_paint(p: Vector3, _n: Vector3) -> Color:
	return DEEP.lerp(Color("#2c424a"), clampf((p.y - HEIGHT) / 0.145, 0.0, 1.0) * 0.70)
