extends RefCounted
## Three short branches per side dive into the front wing. Their collector
## runs on the underside of the step, then enters the rear turbine housing.
const Prow = preload("res://speeder/variants/prow.gd")
const Profile = preload("res://speeder/variants/profile.gd")
const Turbines = preload("res://speeder/variants/turbines.gd")
const SEGMENTS := 24
const INK := Color("#12232d")
const RIM := Color("#819ba2")
const PIPE_RADIUS := 0.055
const PORTS := [-1.905, -1.49, -1.075]
const ELBOW := 0.37
const PIPE_Z := 1.29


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
	var colour := Color("#213843").lerp(Color("#6d8993"), smoothstep(-0.35, 0.55, h))
	colour = colour.lerp(Color("#abc1c3"), 1.0 - smoothstep(0.0, 0.25, absf(h - 0.48)))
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


static func _pipe_axis(x: float, side: float) -> Vector3:
	var wing := Profile.sample(Turbines.ATLAS, x)
	# Stop rising after entering the rear pod, below the door sweep.
	var y := wing.y - 0.13
	return Vector3(x, minf(y, 0.40) if x > 0.0 else y, side * PIPE_Z)


static func _socket(b, end: Vector3) -> void:
	# Follow the fender's slope where each branch disappears through it.
	var wing := Profile.sample(Turbines.ATLAS, end.x)
	var rise := Profile.sample(Turbines.ATLAS, end.x + 0.08).y - Profile.sample(Turbines.ATLAS, end.x - 0.08).y
	var top := Vector3(end.x - 0.01, wing.y + 0.059, end.z)
	var u := Vector3(0.086, rise * 0.54, 0.0)
	var v := Vector3.BACK * 0.079
	b.loft(_ring(top - Vector3.UP * 0.06, u, v), _ring(top, u, v), INK)


static func _header(b, side: float, i: int) -> void:
	var s := Profile.sample(Prow.ATLAS, PORTS[i])
	var y := s.z - 0.217
	var port := Vector3(s.x, y, side * Prow.cheek_width(s, y, true))
	var out := Vector3.BACK * side
	_collar(b, port, out, 0.105, 0.074, INK)
	_collar(b, port + out * 0.044, out, 0.092, 0.02, RIM)
	_collar(b, port + out * 0.069, out, 0.072, 0.038, INK)
	var start := port + out * 0.075
	var end := _pipe_axis(s.x + ELBOW, side)
	var c1 := start + out * 0.32 + Vector3.RIGHT * 0.085
	var c2 := end + Vector3.UP * 0.52
	_socket(b, end)
	var colours := {}
	var paint := func(p: Vector3, _n: Vector3) -> Color: return colours[p]
	var previous := PackedVector3Array()
	var u := Vector3.UP
	for j in 21:
		var t := float(j) / 20.0
		var p := start.bezier_interpolate(c1, c2, end, t)
		var axis := start.bezier_derivative(c1, c2, end, t).normalized()
		# Transport the section along the curve without twisting at the elbow.
		u = u.slide(axis).normalized()
		var ring := _ring(p, u * PIPE_RADIUS, axis.cross(u) * PIPE_RADIUS, colours)
		if j == 0:
			b.poly(ring, INK, -axis)
		else:
			b.loft(previous, ring, paint, false)
		previous = ring
	b.poly(previous, INK, Vector3.DOWN)


static func _collector(b, side: float) -> void:
	var previous := PackedVector3Array()
	for i in 41:
		var x := lerpf(PORTS[0] + ELBOW - 0.08, 1.88, float(i) / 40.0)
		var ring := _ring(_pipe_axis(x, side), Vector3.UP * 0.073, Vector3.BACK * 0.094)
		if previous.is_empty():
			b.poly(ring, INK, Vector3.LEFT)
		else:
			b.loft(previous, ring, "#263e4a", false)
		previous = ring
	b.poly(previous, INK, Vector3.RIGHT)
