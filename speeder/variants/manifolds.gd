extends RefCounted
## Three swept headers meet above the wing. One downpipe turns under the
## running board and enters the rear turbine housing on each side.
const Prow = preload("res://speeder/variants/prow.gd")
const Profile = preload("res://speeder/variants/profile.gd")
const Turbines = preload("res://speeder/variants/turbines.gd")
const SEGMENTS := 24
const INK := Color("#12232d")
const RIM := Color("#819ba2")
const UNDER_STEP := Color("#263e4a")
const PIPE_RADIUS := 0.055
const PORTS := [-1.905, -1.49, -1.075]
const PIPE_Z := 1.29
const MERGE := Vector3(-1.045, 1.0, PIPE_Z)
const FLOW := Vector3(0.6, -0.8, 0)
const ACROSS := Vector3(0.8, 0.6, 0)
const SPACING := 0.114
const DOWN_RADIUS := 0.09


static func build(world, geometry: Node3D) -> void:
	var node := Node3D.new()
	node.name = "AtlasManifolds"
	geometry.add_child(node)
	var b = world.new_builder(node, "atlas_manifolds")
	b.light = 0.0
	b.fog = 0.0
	for side: float in [-1.0, 1.0]:
		var joint := Vector3(MERGE.x, MERGE.y, side * MERGE.z)
		for i in PORTS.size():
			_header(b, side, i, joint + ACROSS * ((i - 1) * SPACING))
		_collector(b, joint)
	b.commit()


# A band of sky sweeps over the metal. The lower return picks up the
# darker blue of the wing. Both sides use the same painted reflections.
static func _metal(p: Vector3, n: Vector3) -> Color:
	var h := n.y - 0.19 * n.x
	var colour := Color("#213843").lerp(Color("#6d8993"), smoothstep(-0.35, 0.55, h))
	colour = colour.lerp(Color("#abc1c3"), 1.0 - smoothstep(0.0, 0.25, absf(h - 0.48)))
	colour = colour.lerp(Color("#577481"), smoothstep(0.63, 1.02, h))
	colour = colour.lerp(Color("#79949b"), 0.68 * (1.0 - smoothstep(0.0, 0.26, absf(h + 0.58))))
	return UNDER_STEP.lerp(colour, smoothstep(0.35, 0.49, p.y))


static func _ring(centre: Vector3, u: Vector3, v: Vector3, colours = null, span := 0.0) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in SEGMENTS:
		var angle := TAU * float(i) / SEGMENTS
		var radial := u * cos(angle) + v * sin(angle)
		var p := centre + radial
		if span > 0.0:
			# The collector mouth is a rounded slot enclosing all three tubes.
			p += u.normalized() * span * clampf(cos(angle) * 4.0, -1.0, 1.0)
		pts.append(p)
		# Use the radial direction at the vertex for a continuous highlight
		# across adjacent faces, including where the tube changes direction.
		if colours != null:
			colours[p] = _metal(p, radial.normalized())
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


static func _socket(b, point: Vector3) -> void:
	# One raked opening, flush with the sloping crown of the wing.
	var top := Vector3(point.x, Profile.sample(Turbines.ATLAS, point.x).y + 0.061, point.z)
	var rise := Profile.sample(Turbines.ATLAS, point.x + 0.14).y - Profile.sample(Turbines.ATLAS, point.x - 0.14).y
	var u := Vector3(0.14, 0.5 * rise, 0)
	var v := Vector3.BACK * 0.114
	b.loft(_ring(top - Vector3.UP * 0.065, u, v), _ring(top, u, v), INK)


static func _header(b, side: float, i: int, mouth: Vector3) -> void:
	var s := Profile.sample(Prow.ATLAS, PORTS[i])
	var y := s.z - 0.217
	var port := Vector3(s.x, y, side * Prow.cheek_width(s, y, true))
	var out := Vector3.BACK * side
	_collar(b, port, out, 0.105, 0.074, INK)
	_collar(b, port + out * 0.044, out, 0.092, 0.02, RIM)
	_collar(b, port + out * 0.069, out, 0.072, 0.038, INK)
	var start := port + out * 0.075
	# All three ends share the collector tangent and run inside its lip.
	var end := mouth + FLOW * 0.022
	var c1 := start + out * 0.285
	var c2 := end - FLOW * (0.28 - 0.076 * i)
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
	b.poly(previous, INK, FLOW)


static func _collector(b, joint: Vector3) -> void:
	var colours := {}
	var paint := func(p: Vector3, _n: Vector3) -> Color: return colours[p]
	var previous := PackedVector3Array()
	# Swage the three-wide mouth to a round section before the bend.
	var neck := joint + FLOW * 0.162
	for i in 11:
		var t := float(i) / 10.0
		var blend := smoothstep(0.0, 1.0, t)
		var r := lerpf(0.065, DOWN_RADIUS, blend)
		var ring := _ring(joint.lerp(neck, t), ACROSS * r, Vector3.BACK * r, colours, SPACING * (1.0 - blend))
		if i == 0:
			b.poly(ring, INK, -FLOW)
		else:
			b.loft(previous, ring, RIM if i == 1 else paint, false)
		previous = ring
	var side := signf(joint.z)
	var foot := _pipe_axis(-0.49, side)
	var c1 := neck + FLOW * 0.27
	var c2 := foot - Vector3.RIGHT * 0.265
	var above := true
	for i in range(1, 25):
		var t := float(i) / 24.0
		var p := neck.bezier_interpolate(c1, c2, foot, t)
		var tangent := neck.bezier_derivative(c1, c2, foot, t).normalized()
		if above and p.y <= Profile.sample(Turbines.ATLAS, p.x).y + 0.061:
			_socket(b, p)
			above = false
		var across := Vector3.BACK.cross(tangent)
		# Flatten the hidden bend to meet the oval pipe beneath the step.
		var flat := smoothstep(0.67, 1.0, t)
		var ring := _ring(p, across * lerpf(DOWN_RADIUS, 0.073, flat),
			Vector3.BACK * lerpf(DOWN_RADIUS, 0.094, flat), colours)
		b.loft(previous, ring, paint, false)
		previous = ring
	for i in range(1, 33):
		var x := lerpf(foot.x, 1.88, float(i) / 32.0)
		var ring := _ring(_pipe_axis(x, side), Vector3.UP * 0.073, Vector3.BACK * 0.094)
		b.loft(previous, ring, UNDER_STEP, false)
		previous = ring
	b.poly(previous, INK, Vector3.RIGHT)
