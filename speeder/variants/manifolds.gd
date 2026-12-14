extends RefCounted
## Atlas side pipes. Each bank leaves the bonnet sideways, rolls aft into
## a flattened collector and turns down into the outer roll of the step.
const Prow = preload("res://speeder/variants/prow.gd")
const Profile = preload("res://speeder/variants/profile.gd")
const SEGMENTS := 24
const INK := Color("#12232d")
const RIM := Color("#aac2c4")
const PIPE_RADIUS := 0.077
const PORTS := [-1.905, -1.49, -1.075]

# x, height, outside offset and vertical radius. The collector flattens
# into one round tube below the sill, then sinks into the rear nacelle.
const RUN := [
	Vector4(-0.45, 0.668, 1.419, 0.236), Vector4(-0.40, 0.647, 1.434, 0.237),
	Vector4(-0.30, 0.600, 1.46, 0.212), Vector4(-0.16, 0.507, 1.492, 0.171),
	Vector4(-0.04, 0.412, 1.51, 0.129), Vector4(0.08, 0.347, 1.517, 0.101),
	Vector4(0.20, 0.328, 1.52, 0.093), Vector4(0.32, 0.328, 1.52, 0.093),
	Vector4(1.26, 0.328, 1.52, 0.093), Vector4(1.38, 0.328, 1.52, 0.093),
	Vector4(1.51, 0.332, 1.517, 0.098), Vector4(1.68, 0.355, 1.494, 0.124),
	Vector4(1.88, 0.39, 1.44, 0.137)]


static func build(world, geometry: Node3D) -> void:
	var node := Node3D.new()
	node.name = "AtlasManifolds"
	geometry.add_child(node)
	var b = world.new_builder(node, "atlas_manifolds")
	b.light = 0.0
	b.fog = 0.0
	for side: float in [-1.0, 1.0]:
		for i in PORTS.size():
			_header(b, side, i)
		_collector(b, side)
	b.commit()


# A band of sky sweeps over the metal. The lower return picks up the
# darker blue of the wing. Both sides use the same painted reflections.
static func _metal(_p: Vector3, n: Vector3) -> Color:
	var h := n.y - 0.19 * n.x
	var colour := Color("#263e4d").lerp(Color("#9fb8bb"), smoothstep(-0.35, 0.55, h))
	colour = colour.lerp(Color("#ddeded"), 1.0 - smoothstep(0.0, 0.30, absf(h - 0.48)))
	colour = colour.lerp(Color("#577481"), smoothstep(0.63, 1.02, h))
	return colour.lerp(Color("#79949b"), 0.68 * (1.0 - smoothstep(0.0, 0.26, absf(h + 0.58))))


static func _ring(centre: Vector3, u: Vector3, v: Vector3, colours = null) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in SEGMENTS:
		var angle := TAU * float(i) / SEGMENTS
		var p := centre + u * cos(angle) + v * sin(angle)
		pts.append(p)
		# Use the radial direction at the vertex for a continuous highlight
		# across adjacent faces, including where the tube changes direction.
		if colours != null:
			colours[p] = _metal(p, (p - centre).normalized())
	return pts


static func _collar(b, centre: Vector3, axis: Vector3, radius: float, length: float, shade) -> void:
	var up := Vector3.UP * radius
	var across := axis.cross(up)
	var offset := 0.5 * length * axis
	b.loft(_ring(centre - offset, up, across), _ring(centre + offset, up, across), shade)


static func _header(b, side: float, i: int) -> void:
	var s := Profile.sample(Prow.ATLAS, PORTS[i])
	var y := s.z - 0.217
	var port := Vector3(s.x, y, side * Prow.cheek_width(s, y, true))
	var out := Vector3.BACK * side
	_collar(b, port, out, 0.14, 0.095, INK)
	_collar(b, port + out * 0.055, out, 0.125, 0.027, _metal)
	_collar(b, port + out * 0.087, out, 0.104, 0.052, INK)
	_collar(b, port + out * 0.116, out, 0.10, 0.026, RIM)

	# Two tangent-matched bends. The forward port takes the longest,
	# lowest path so the three branches never cross on the way aft.
	var start := port + out * 0.098
	var bend := Vector3(s.x + 0.19 - 0.033 * i, y - 0.31 + 0.065 * i, side * 1.32)
	var tangent := Vector3(0.166 - 0.043 * i, -0.23 + 0.045 * i, side * 0.063)
	var end := Vector3(-0.395, 0.506 + 0.144 * i, side * 1.434)
	var lead := Vector3(0.53 - 0.16 * i, -0.08 - 0.025 * i, side * 0.043)
	var colours := {}
	var paint := func(p: Vector3, _n: Vector3) -> Color: return colours[p]
	var previous := PackedVector3Array()
	var u := Vector3.UP
	for j in 29:
		var t := float(j) / 12.0 if j <= 12 else float(j - 12) / 16.0
		var a := start if j <= 12 else bend
		var c1 := start + out * 0.295 if j <= 12 else bend + tangent
		var c2 := bend - tangent if j <= 12 else end - lead
		var d := bend if j <= 12 else end
		var p := a.bezier_interpolate(c1, c2, d, t)
		var axis := a.bezier_derivative(c1, c2, d, t).normalized()
		# Transport the section along the curve without twisting at the elbow.
		u = u.slide(axis).normalized()
		var radius := PIPE_RADIUS - 0.016 * smoothstep(-0.80, -0.43, p.x)
		var ring := _ring(p, u * radius, axis.cross(u) * radius, colours)
		if j == 0:
			b.poly(ring, INK, -axis)
		else:
			b.loft(previous, ring, paint, false)
		previous = ring
	b.poly(previous, INK, lead.normalized())


static func _collector(b, side: float) -> void:
	var colours := {}
	var paint := func(p: Vector3, _n: Vector3) -> Color: return colours[p]
	var previous := PackedVector3Array()
	for i in range(1, RUN.size()):
		var steps := 1 if RUN[i].x - RUN[i - 1].x > 0.8 else 4
		for j in range(0 if i == 1 else 1, steps + 1):
			var x := lerpf(RUN[i - 1].x, RUN[i].x, float(j) / steps)
			var s := Profile.sample(RUN, x)
			var width := lerpf(0.145, 0.093, smoothstep(-0.45, 0.20, x)) if x < 0.20 else s.w
			var ring := _ring(Vector3(x, s.y, side * s.z), Vector3.UP * s.w,
				Vector3.BACK * width, colours)
			if previous.is_empty():
				b.poly(ring, INK, Vector3.LEFT)
			elif i == 1:
				b.loft(previous, ring, INK, false)
			else:
				b.loft(previous, ring, paint, false)
			previous = ring
	b.poly(previous, INK, Vector3.RIGHT)
	for x: float in [0.23, 1.365]:
		var centre := Vector3(x, 0.328, side * 1.52)
		_collar(b, centre, Vector3.RIGHT, 0.111, 0.107, INK)
		_collar(b, centre, Vector3.RIGHT, 0.117, 0.058, _metal)
