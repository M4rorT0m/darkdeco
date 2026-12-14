extends RefCounted
## A long, open coachbuilt touring speeder: high bonnet, two rows and swept hover skirts.
## Model coordinates: nose -X, tail +X. The standard cockpit/driver fit is retained.
const Profile = preload("res://speeder/variants/profile.gd")
const Cockpit = preload("res://speeder/cockpit.gd")
const Model = preload("res://speeder/model.gd")
const Turbines = preload("res://speeder/variants/turbines.gd")
const Manifolds = preload("res://speeder/variants/manifolds.gd")
const DEEP := Color("#10181d")
const EDGE := Color("#a3bbbd")
const SIDE := [Vector4(-0.13, 1.007, 0.627, 0.087), Vector4(0.18, 1.002, 0.622, 0.134),
	Vector4(0.86, 0.974, 0.594, 0.146), Vector4(1.7, 0.952, 0.572, 0.15),
	Vector4(2.7, 0.97, 0.59, 0.15),
	Vector4(3.8, 1.00, 0.62, 0.15), Vector4(4.2, 1.00, 0.61, 0.137),
	Vector4(4.54, 0.98, 0.59, 0.055)]
const Prow = preload("res://speeder/variants/prow.gd")
const HINGE_X := 0.18
const HINGE_Z := 1.293
const LATCH_X := 1.97
const TAIL_LAMP_Z := 1.262 # align each lamp with its turbine outlet
const TAIL_LAMP_Y := 0.965
# Bottom of the leaf and top of the sill share these stations. The rise at
# the rear clears the fender even as the bottom edge sweeps out over it.
const SILL := [
	Vector2(HINGE_X, 0.745), Vector2(0.194, 0.671), Vector2(0.231, 0.612),
	Vector2(0.288, 0.575), Vector2(0.36, 0.563), Vector2(0.67, 0.563),
	Vector2(1.02, 0.563), Vector2(1.26, 0.571), Vector2(1.42, 0.603),
	Vector2(1.58, 0.653), Vector2(1.73, 0.726), Vector2(1.86, 0.808),
	Vector2(1.92, 0.861), Vector2(1.956, 0.917), Vector2(LATCH_X, 0.985)]


static func build(world, geometry: Node3D) -> Node3D:
	var b = world.new_builder(geometry, "tourer_coachwork")
	b.light = 0.0
	b.fog = 0.0
	Prow.build(b, true)
	# Roll the screen base back over the dashboard. Its underside overlaps
	# the original dash so the gauges and the driver's eyeline stay put.
	var level := Prow.SCUTTLE.y
	Profile.sweep(b, [Vector4(-0.17, 1.535, 0.166, 1.062),
		Vector4(-0.102, 1.54, level - 1.54, 1.174),
		Vector4(-0.025, 1.527, level - 1.553, 1.163),
		Vector4(0.115, 1.514, 0.133, 1.022), Vector4(0.195, 1.495, 0.099, 0.95),
		Vector4(0.31, 1.46, 0.051, 0.94)], 0.0, _coaming, 7.0)
	# Run the keel under the bonnet and both rows of seats. Its shoulders
	# bridge the low point of the running boards just ahead of the doors.
	Profile.sweep(b, [Vector4(-3.90, 0.49, 0.075, 0.53), Vector4(-3.38, 0.42, 0.14, 0.92),
		Vector4(-1.65, 0.395, 0.17, 1.15), Vector4(-0.48, 0.375, 0.145, 1.205),
		Vector4(0.10, 0.34, 0.12, 1.22), Vector4(0.7, 0.34, 0.12, 1.22),
		Vector4(3.9, 0.34, 0.12, 1.22), Vector4(4.55, 0.42, 0.12, 1.05)], 0.0, _dark, 4.0)
	b.box(Vector3(-0.12, 0.40, -1.02), Vector3(4.45, 0.46, 1.02), DEEP)
	var doors := {}
	for side: float in [-1.0, 1.0]:
		doors[side] = _side(b, world, geometry, side)
	# Tall rounded rear quarter and a broad shelf for the sliding rear hem.
	Profile.sweep(b, [Vector4(4.12, 0.98, 0.62, 1.23), Vector4(4.45, 0.98, 0.62, 1.22),
		Vector4(4.85, 0.95, 0.58, 1.10), Vector4(5.12, 0.89, 0.43, 0.80),
		Vector4(5.21, 0.87, 0.24, 0.24)], 0.0, _paint, 3.0)
	Profile.sweep(b, [Vector4(4.16, 1.43, 0.165, 1.185), Vector4(4.48, 1.415, 0.17, 1.19),
		Vector4(4.58, 1.39, 0.17, 1.165), Vector4(4.73, 1.36, 0.13, 1.045)],
		0.0, _paint, 7.0)
	# The seat pads stay in the cabin. The elbow pads and pulls ride on the leaves.
	Cockpit.build(b, world, geometry, doors)
	for door in doors.values():
		door.commit()
	_rear_bench(b)
	_bumpers(b)
	_lamp_housings(b)
	b.commit()
	_windscreen(world, geometry)
	Turbines.build(world, geometry, true)
	Manifolds.build(world, geometry)
	return _rear_lights(world, geometry)


static func _paint(p: Vector3, n: Vector3) -> Color:
	var colour := Color("#3d555e").lerp(Color("#789195"), clampf((p.y - 0.3) / 1.4, 0.0, 1.0))
	if p.x < HINGE_X:
		colour = Prow.atlas_enamel(p.y).lerp(colour, smoothstep(Prow.SCUTTLE.x, HINGE_X, p.x))
	colour = colour.lerp(Color("#4d6770"), maxf(0.0, n.y) * 0.40)
	return colour.lerp(DEEP, maxf(0.0, -n.y) * 0.86)


static func _dark(p: Vector3, n: Vector3) -> Color:
	var colour := DEEP.lerp(Color("#29414b"), clampf(p.y / 1.5, 0.0, 1.0) * 0.85)
	return colour.lerp(Color("#0c161d"), maxf(0.0, -n.y) * 0.75)


static func _coaming(p: Vector3, n: Vector3) -> Color:
	# Painted returns under the pillars turn into a padded dashboard inside.
	var inner := Color("#213641").lerp(Color("#405b64"), smoothstep(1.47, 1.74, p.y))
	var outside := smoothstep(0.93, 1.10, absf(p.z))
	return inner.lerp(_paint(p, n), outside)


static func _side(b, world, geometry: Node3D, side: float):
	var hinge := Node3D.new()
	hinge.name = "DriverDoor" if side > 0 else "PassengerDoor"
	hinge.position = Vector3(HINGE_X, 0.0, side * HINGE_Z)
	geometry.add_child(hinge)
	# Build in model space so the door, quarter and shared cockpit trim
	# meet exactly. All door surfaces then rotate about the hinge axis.
	var leaf := Node3D.new()
	leaf.name = "Leaf"
	leaf.position = -hinge.position
	hinge.add_child(leaf)
	var door = world.new_builder(leaf, "tourer_door")
	door.light = 0.0
	door.fog = 0.0
	_wall(b, side, SIDE[0].x, HINGE_X, 5)
	_wall(b, side, LATCH_X, 4.54, 32)
	_opening(b, door, side)
	_belt(b, side, Prow.SCUTTLE.x, HINGE_X)
	_belt(door, side, HINGE_X, LATCH_X)
	_belt(b, side, LATCH_X, 4.47)
	_door_trim(door, side)
	for y: float in [0.85, 1.30]:
		b.beam(Vector3(HINGE_X - 0.06, y, side * 1.257), Vector3(HINGE_X, y, side * HINGE_Z),
			0.035, 0.04, "#4b6873")
		b.beam(hinge.position + Vector3.UP * (y - 0.042), hinge.position + Vector3.UP * (y + 0.042),
			0.028, 0.028, EDGE)
	# Inside padded armrests at the second row, with the same leg room as the first.
	b.box(Vector3(3.00, 1.04, side * 1.00 - 0.05), Vector3(3.85, 1.16, side * 1.00 + 0.05), "#253e48")
	return door


# The bevel across the thickness of the latch edge clears the fixed quarter
# as the inner face of the door swings aft through the first few degrees.
static func _bevel(p: Vector3) -> Vector3:
	p.x -= 0.20 * (HINGE_Z - absf(p.z)) * smoothstep(1.03, 1.38, p.x)
	return p


static func _section(x: float, side: float, low := 0.0, high := 2.0) -> PackedVector3Array:
	var s := Profile.sample(SIDE, x)
	var bottom := maxf(low, s.y - s.z)
	var top := minf(high, s.y + s.z)
	var ring := PackedVector3Array()
	var inner := PackedVector3Array()
	for i in 21:
		var y := lerpf(bottom, top, 0.5 - 0.5 * cos(PI * i / 20.0))
		var w := s.w * pow(maxf(0.0, 1.0 - pow((y - s.y) / s.z, 4)), 0.25)
		if (i == 0 and low <= s.y - s.z) or (i == 20 and high >= s.y + s.z):
			w = 0.0
		ring.append(_bevel(Vector3(x, y, side * (1.13 + w))))
		if w > 0.0:
			inner.append(_bevel(Vector3(x, y, side * (1.13 - w))))
	inner.reverse()
	ring.append_array(inner)
	return ring


# Fan the convex jambs from their centre. The almost-flat runs near the
# middle of the superellipse would otherwise produce very thin triangles.
static func _cap(b, ring: PackedVector3Array, outward: Vector3, jamb := true) -> void:
	var centre := Vector3.ZERO
	for p in ring:
		centre += p
	centre /= ring.size()
	for i in ring.size():
		b.tri(centre, ring[i - 1], ring[i], _dark if jamb else _paint, outward)


static func _wall(b, side: float, start: float, end: float, steps: int) -> void:
	var prev := _section(start, side)
	_cap(b, prev, Vector3.LEFT, start == LATCH_X)
	for i in steps:
		var ring := _section(lerpf(start, end, (i + 1.0) / steps), side)
		b.loft(prev, ring, _paint, false)
		prev = ring
	_cap(b, prev, Vector3.RIGHT, end == HINGE_X)


static func _opening(b, door, side: float) -> void:
	var sill := PackedVector3Array()
	var panel := PackedVector3Array()
	var seal := [Vector2(HINGE_X, _belt_height(HINGE_X)), Vector2(HINGE_X, 1.15), Vector2(HINGE_X, 0.92)]
	for cut: Vector2 in SILL:
		var lower := _section(cut.x, side, 0.0, cut.y)
		var upper := _section(cut.x, side, cut.y)
		if sill.is_empty():
			_cap(b, lower, Vector3.LEFT)
			_cap(door, upper, Vector3.LEFT)
		else:
			b.loft(sill, lower, _paint, false)
			door.loft(panel, upper, _paint, false)
		sill = lower
		panel = upper
		seal.append(cut)
	_cap(b, sill, Vector3.RIGHT)
	_cap(door, panel, Vector3.RIGHT)
	seal.append_array([Vector2(LATCH_X, 1.16), Vector2(LATCH_X, 1.31), Vector2(LATCH_X, _belt_height(LATCH_X))])
	var points := []
	for p: Vector2 in seal:
		points.append(_bevel(Profile.cheek(SIDE, p.x, p.y, side * 1.13, 4.0)))
	_path(door, points, 0.015, "#304851")
	b.beam(Vector3(0.4, 0.558, side * 1.105), Vector3(1.04, 0.558, side * 1.105),
		0.093, 0.012, "#6e8b94")


static func _belt_height(x: float) -> float:
	var s := Profile.sample(SIDE, x)
	return s.y + s.z - 0.076


static func _belt(b, side: float, start: float, end: float) -> void:
	var prev := Vector3.ZERO
	var steps := ceili((end - start) * 11.0)
	for i in steps + 1:
		var x := lerpf(start, end, float(i) / steps)
		var bead := _bevel(Profile.cheek(SIDE, x, _belt_height(x), side * 1.13, 4.0))
		if i > 0:
			b.beam(prev, bead, 0.023, 0.047, "#334d57")
			var offset := Vector3(0, 0.01, side * 0.013)
			b.beam(prev + offset, bead + offset, 0.015, 0.021, EDGE)
		prev = bead


static func _door_trim(door, side: float) -> void:
	var grip := Profile.cheek(SIDE, 1.63, 1.278, side * 1.13, 4.0)
	door.beam(grip - Vector3.RIGHT * 0.13, grip + Vector3.RIGHT * 0.13, 0.054, 0.065, "#334d57")
	grip.z += side * 0.033
	door.beam(grip - Vector3.RIGHT * 0.10, grip + Vector3.RIGHT * 0.12, 0.025, 0.033, EDGE)
	# Recessed upholstered card behind the armrest and pull.
	var card := PackedVector2Array([Vector2(0.34, 0.83), Vector2(0.40, 0.746),
		Vector2(1.34, 0.746), Vector2(1.69, 0.884), Vector2(1.77, 0.996),
		Vector2(1.77, 1.295), Vector2(1.68, 1.36), Vector2(0.40, 1.36), Vector2(0.34, 1.30)])
	door.prism_z(card, -side * 1.046, -side * 0.976, "#243b45")
	door.beam(Vector3(0.47, 1.30, side * 0.976), Vector3(1.66, 1.30, side * 0.976),
		0.014, 0.018, "#78969e")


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
	var foot := Vector3(-0.075, Prow.SCUTTLE.y, 0.0)
	var header := Vector3(0.19, 2.35, 0.0)
	var bottom := Vector3.BACK * 1.08
	var top := Vector3.BACK * 1.04
	var front := PackedVector3Array([foot - bottom, foot + bottom, header + top, header - top])
	var back := PackedVector3Array()
	for p in front:
		back.append(p + Vector3(0.016, 0, 0))
	b.loft(front, back, "#97b6bd")
	b.target = b.surf
	b.fog = 0.0
	var socket := foot - Vector3.UP * 0.034
	b.beam(socket - bottom, socket + bottom, 0.084, 0.072, "#618088")
	for i in 4:
		b.beam(front[i], front[(i + 1) % 4], 0.032, 0.032, EDGE)
	b.beam(foot, header, 0.018, 0.018, "#6e8992")
	for side: float in [-1.0, 1.0]:
		var mount := (foot + side * bottom).lerp(header + side * top, 0.12)
		b.beam(mount, Vector3(-0.21, 1.933, side * 1.28), 0.025, 0.025, "#58757e")
		Model._pod(b, [Vector4(-0.23, 1.96, 0.09, 0.065), Vector4(-0.20, 1.96, 0.09, 0.065)], side * 1.28, "#73929b")
	b.commit()


# Bed the torpedo-shaped buckets into the descending wings. The turned
# bezels and smoked lenses stay on the car when the lights are off.
static func _lamp_housings(b) -> void:
	var y := TAIL_LAMP_Y
	for side: float in [-1.0, 1.0]:
		var z := side * TAIL_LAMP_Z
		Model._pod(b, [Vector4(4.39, 1.12, 0.034, 0.044),
			Vector4(4.60, 1.073, 0.114, 0.092), Vector4(4.83, 1.011, 0.149, 0.14),
			Vector4(4.98, 0.976, 0.16, 0.16), Vector4(5.051, y, 0.152, 0.152)], z, _dark)
		Model._pod(b, [Vector4(5.022, y, 0.156, 0.156), Vector4(5.052, y, 0.16, 0.16),
			Vector4(5.073, y, 0.142, 0.142)], z, Turbines._silver)
		Model._pod(b, [Vector4(5.068, y, 0.133, 0.133), Vector4(5.087, y, 0.127, 0.127)], z, DEEP)
		Model._pod(b, [Vector4(5.085, y, 0.112, 0.112), Vector4(5.103, y, 0.074, 0.074)], z, "#364a52")


static func _rear_lights(world, geometry: Node3D) -> Node3D:
	var node := Node3D.new()
	node.name = "RearLights"
	geometry.add_child(node)
	var b = world.new_builder(node, "tourer_tail_lamps")
	b.light = 0.0
	b.fog = 0.0
	var y := TAIL_LAMP_Y
	for side: float in [-1.0, 1.0]:
		var z := side * TAIL_LAMP_Z
		# The amber reflection touches the inner lip of the housing.
		Model._pod(b, [Vector4(5.082, y, 0.13, 0.13), Vector4(5.091, y, 0.124, 0.124)], z, "#95603a")
		Model._pod(b, [Vector4(5.089, y, 0.113, 0.113), Vector4(5.107, y, 0.097, 0.097),
			Vector4(5.119, y, 0.066, 0.066), Vector4(5.123, y, 0.03, 0.03)], z, _lens)
	b.commit()
	return node


static func _lens(_p: Vector3, n: Vector3) -> Color:
	return Color("#cc8348").lerp(Color("#ffd694"), pow(maxf(0.0, n.x), 5.0))


static func _path(b, points: Array, width: float, shade) -> void:
	for i in points.size() - 1:
		b.beam(points[i], points[i + 1], width, width, shade)
