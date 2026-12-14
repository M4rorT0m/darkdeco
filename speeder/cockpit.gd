extends RefCounted
## Human-scale two-seat cabin. Nose -X; controls face the occupants along +X.
const Yoke = preload("res://speeder/yoke.gd")
const FLOOR := 0.46
const SEAT_SHIFT := Vector3(0.10, -0.04, 0.0)
const BACK_SLOPE := 0.34
const DEEP := Color("#10181d")
const SEAT := Color("#21343d")
const PAD := Color("#2d4650")
const EDGE := Color("#526d77")


static func build(b, world, vehicle: Node3D, door_builders: Dictionary = {}) -> void:
	var seats := Node3D.new()
	seats.name = "Seats"
	seats.position = SEAT_SHIFT
	vehicle.add_child(seats)
	var seat_builder = world.new_builder(seats, "speeder_seats")
	seat_builder.light = 0.0
	for z: float in [-0.55, 0.55]:
		_seat(seat_builder, z)
		_footwell(b, z)
		# On hinged doors the armrest and pull travel with the door leaf.
		_side_trim(door_builders.get(signf(z), b), signf(z))
	seat_builder.commit()
	_dashboard(b)
	_console(b)
	_pedals(b)
	Yoke.build(b)


static func _seat(b, z: float) -> void:
	# Rails and a short pedestal support the cushion; the knees extend beyond its front.
	for dz: float in [-0.23, 0.23]:
		b.box(Vector3(1.13, FLOOR - SEAT_SHIFT.y, z + dz - 0.027),
			Vector3(1.68, 0.54 - SEAT_SHIFT.y, z + dz + 0.027), "#364d57")
	b.box(Vector3(1.19, 0.52 - SEAT_SHIFT.y, z - 0.28), Vector3(1.64, 0.79, z + 0.28), DEEP)
	b.prism_z(PackedVector2Array([Vector2(1.10, 0.78), Vector2(1.66, 0.78),
		Vector2(1.68, 0.93), Vector2(1.60, 0.96), Vector2(1.18, 0.94), Vector2(1.10, 0.89)]),
		-z - 0.36, -z + 0.36, SEAT)
	# A broad inset, two restrained seams and rolled side bolsters read as upholstery.
	b.prism_z(PackedVector2Array([Vector2(1.15, 0.89), Vector2(1.62, 0.92),
		Vector2(1.60, 0.968), Vector2(1.20, 0.947), Vector2(1.15, 0.923)]),
		-z - 0.26, -z + 0.26, PAD)
	for dz: float in [-0.30, 0.30]:
		b.prism_z(PackedVector2Array([Vector2(1.12, 0.86), Vector2(1.66, 0.90),
			Vector2(1.61, 1.01), Vector2(1.23, 0.985), Vector2(1.12, 0.92)]),
			-z - dz - 0.055, -z - dz + 0.055, "#29414a")
	for dz: float in [-0.13, 0.13]:
		b.beam(Vector3(1.20, 0.949, z + dz), Vector3(1.59, 0.970, z + dz), 0.008, 0.006, "#20343d")
	# Rounded shoulders, a reclined back and a separate inset head pad.
	_seat_back(b, 1.52, 0.12, z, 0.86, 1.78, 0.37, 0.10, SEAT)
	_seat_back(b, 1.527, 0.035, z, 1.02, 1.59, 0.29, 0.06, PAD)
	_seat_back(b, 1.655, 0.045, z, 1.62, 1.77, 0.23, 0.04, "#314b55")
	for dz: float in [-0.135, 0.135]:
		b.beam(_back_point(Vector3(1.535, 1.08, z + dz)),
			_back_point(Vector3(1.624, 1.55, z + dz)), 0.008, 0.008, "#20343d")
	# A buckle lies beside each cushion; belts stay tucked along the seat sides.
	var inward := -signf(z)
	b.box(Vector3(1.42, 0.83, z + inward * 0.36 - 0.028),
		Vector3(1.55, 0.96, z + inward * 0.36 + 0.028), DEEP)
	b.box(Vector3(1.44, 0.96, z + inward * 0.36 - 0.035),
		Vector3(1.52, 0.98, z + inward * 0.36 + 0.035), EDGE)


static func _back_point(p: Vector3) -> Vector3:
	# Preserve the inset depths while all backrest parts acquire the same extra recline.
	return p + Vector3((p.y - 0.86) * (BACK_SLOPE - 0.19), 0, 0)


static func _seat_back(b, x: float, depth: float, z: float, low: float, high: float,
		half_width: float, corner: float, colour) -> void:
	_panel(b, _back_point(Vector3(x, low, z)).x, depth, z, low, high,
		half_width, corner, BACK_SLOPE, colour)


static func _footwell(b, z: float) -> void:
	# Entire floor is 30 cm lower than the original. Each mat extends under the dash.
	b.box(Vector3(0.10, FLOOR, z - 0.31), Vector3(1.08, FLOOR + 0.012, z + 0.31), "#243a43")
	b.box(Vector3(0.13, FLOOR + 0.012, z - 0.285), Vector3(1.05, FLOOR + 0.018, z + 0.285), "#172a32")
	b.box(Vector3(0.69, FLOOR + 0.018, z - 0.23), Vector3(0.94, FLOOR + 0.024, z + 0.23), "#20343c")


static func _side_trim(b, side: float) -> void:
	# Pads and pulls attach to the actual inner well wall at z=+/-1.
	b.box(Vector3(0.83, 0.96, side * 0.97 - 0.055), Vector3(1.55, 1.10, side * 0.97 + 0.055), SEAT)
	b.box(Vector3(0.89, 1.10, side * 0.97 - 0.062), Vector3(1.49, 1.15, side * 0.97 + 0.062), PAD)
	for x: float in [0.98, 1.24]:
		b.beam(Vector3(x, 1.22, side), Vector3(x, 1.22, side * 0.945), 0.025, 0.025, EDGE)
	b.beam(Vector3(0.98, 1.22, side * 0.945), Vector3(1.24, 1.22, side * 0.945), 0.027, 0.027, EDGE)


static func _dashboard(b) -> void:
	# A suspended curved dash leaves all of the space underneath available to knees and feet.
	var profile := [Vector2(0.00, 1.19), Vector2(0.30, 1.15), Vector2(0.44, 1.24),
		Vector2(0.40, 1.45), Vector2(0.12, 1.48), Vector2(-0.06, 1.39)]
	var rings: Array[PackedVector3Array] = []
	for i in 25:
		var z := lerpf(-0.97, 0.97, float(i) / 24.0)
		var offset := 0.20 * pow(z / 0.97, 2.0)
		var ring := PackedVector3Array()
		for p: Vector2 in profile:
			ring.append(Vector3(p.x + offset, p.y, z))
		rings.append(ring)
	b.poly(rings[0], "#293f48", Vector3.FORWARD)
	b.poly(rings[-1], "#293f48", Vector3.BACK)
	for i in rings.size() - 1:
		b.loft(rings[i], rings[i + 1], {"all": "#2c444e", "top": "#233740", "bottom": "#17262d"}, false)
	# Three broad analog dials sit above the steering column, in one simple instrument pod.
	_panel(b, 0.665, -0.27, 0.55, 1.30, 1.62, 0.36, 0.055, -0.10, "#233942")
	_panel(b, 0.676, -0.018, 0.55, 1.33, 1.59, 0.335, 0.04, -0.10, DEEP)
	_dial(b, 0.55, 1.47, 0.095, 0.68)
	_dial(b, 0.30, 1.46, 0.063, -0.52)
	_dial(b, 0.80, 1.46, 0.063, 1.28)
	# Passenger glovebox and a solid grab handle, raised above the leg space.
	for i in 16:
		var z0 := lerpf(-0.84, -0.22, float(i) / 16.0)
		var z1 := lerpf(-0.84, -0.22, float(i + 1) / 16.0)
		var face := PackedVector3Array([_dash_face(1.24, z0), _dash_face(1.24, z1),
			_dash_face(1.39, z1), _dash_face(1.39, z0)])
		var back := PackedVector3Array()
		for p in face:
			back.append(p - Vector3(0.018, 0, 0))
		b.loft(face, back, "#192e37")
	for z: float in [-0.76, -0.32]:
		b.beam(_dash_face(1.31, z), Vector3(0.64, 1.31, z), 0.023, 0.023, EDGE)
	b.beam(Vector3(0.64, 1.31, -0.76), Vector3(0.64, 1.31, -0.32), 0.030, 0.030, EDGE)


static func _dash_face(y: float, z: float) -> Vector3:
	return Vector3(0.44 - (y - 1.24) * 0.04 / 0.21 + 0.20 * pow(z / 0.97, 2.0) + 0.004, y, z)


static func _dial(b, z: float, y: float, radius: float, needle_angle: float) -> void:
	_disk(b, Vector3(0.687, y, z), radius, 0.065, "#6b7778")
	_disk(b, Vector3(0.692, y, z), radius * 0.86, 0.009, "#142832")
	for i in 7:
		var angle := lerpf(-2.2, 2.2, float(i) / 6.0)
		var direction := Vector3(0, cos(angle), sin(angle))
		b.beam(Vector3(0.695, y, z) + direction * radius * 0.63,
			Vector3(0.695, y, z) + direction * radius * 0.77, 0.006, 0.006, "#9ba9a6")
	var tip := Vector3(0.696, y + cos(needle_angle) * radius * 0.62, z + sin(needle_angle) * radius * 0.62)
	b.beam(Vector3(0.696, y, z), tip, 0.008, 0.008, "#e6b778")
	_disk(b, Vector3(0.700, y, z), radius * 0.13, 0.012, "#8a633e")


static func _console(b) -> void:
	b.prism_z(PackedVector2Array([Vector2(0.39, FLOOR), Vector2(1.76, FLOOR),
		Vector2(1.76, 1.04), Vector2(1.18, 1.04), Vector2(0.55, 0.94), Vector2(0.39, 0.72)]),
		-0.125, 0.125, "#223942")
	b.box(Vector3(1.17, 1.04, -0.14), Vector3(1.72, 1.10, 0.14), PAD)
	# One clear throttle slot and a few large switches, not an array of tiny controls.
	b.prism_z(PackedVector2Array([Vector2(0.57, 0.938), Vector2(0.99, 1.005),
		Vector2(0.99, 1.017), Vector2(0.57, 0.950)]), -0.065, 0.065, DEEP)
	b.beam(Vector3(0.73, 0.96, 0), Vector3(0.82, 1.15, 0), 0.022, 0.022, EDGE)
	b.beam(Vector3(0.82, 1.15, -0.07), Vector3(0.82, 1.15, 0.07), 0.046, 0.046, "#15262e")
	for z: float in [-0.065, 0.065]:
		b.box(Vector3(1.00, 1.004, z - 0.022), Vector3(1.075, 1.028, z + 0.022), "#536f78")


static func _pedals(b) -> void:
	# Full-size shoes need their toe space after the whole vehicle is scaled down.
	var shift := Vector3(-0.22, 0, 0)
	for z: float in [0.43, 0.67]:
		b.beam(Vector3(0.82, FLOOR + 0.02, z) + shift, Vector3(0.78, 0.52, z) + shift, 0.035, 0.035, DEEP)
		b.prism_z(PackedVector2Array([Vector2(0.79 + shift.x, 0.49), Vector2(0.66 + shift.x, 0.68),
			Vector2(0.70 + shift.x, 0.71), Vector2(0.83 + shift.x, 0.52)]), -z - 0.075, -z + 0.075, "#526c75")
		for h: float in [0.55, 0.60, 0.65]:
			var x := lerpf(0.83, 0.70, (h - 0.52) / 0.19) + 0.004
			b.beam(Vector3(x, h, z - 0.057) + shift, Vector3(x, h, z + 0.057) + shift, 0.012, 0.012, "#233b44")


## Closed chamfered panel. Positive depth extends aft, negative depth toward the nose.
static func _panel(b, x: float, depth: float, z: float, low: float, high: float,
		half_width: float, corner: float, recline: float, colour) -> void:
	var outline := [Vector2(-half_width + corner, low), Vector2(half_width - corner, low),
		Vector2(half_width, low + corner), Vector2(half_width, high - corner),
		Vector2(half_width - corner, high), Vector2(-half_width + corner, high),
		Vector2(-half_width, high - corner), Vector2(-half_width, low + corner)]
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for p: Vector2 in outline:
		var point := Vector3(x + (p.y - low) * recline, p.y, z + p.x)
		front.append(point)
		back.append(point + Vector3(depth, 0, 0))
	b.loft(front, back, colour)


static func _disk(b, centre: Vector3, radius: float, depth: float, colour) -> void:
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for i in 32:
		var angle := TAU * float(i) / 32.0
		var p := centre + Vector3(0, sin(angle) * radius, cos(angle) * radius)
		front.append(p)
		back.append(p - Vector3(depth, 0, 0))
	b.loft(front, back, colour)
