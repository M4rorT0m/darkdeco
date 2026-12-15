extends RefCounted
## Coachbuilt commercial vehicles. Nose is -X, the common two-seat cab sits
## between x = -0.12 and 2.12 and the freight bodies start behind its backs.
const Profile = preload("res://speeder/variants/profile.gd")
const Prow = preload("res://speeder/variants/prow.gd")
const Cockpit = preload("res://speeder/cockpit.gd")
const Letters = preload("res://press/letters.gd")
const Gear = preload("res://speeder/variants/utility_gear.gd")
const INK := Color("#0f2029")
const BLUE := Color("#28444f")
const STEEL := Color("#577681")
const EDGE := Color("#aac2c4")
const SIDES := [-1.0, 1.0]
const SILL := 1.58
const GLASS_Z := 1.145

# x, crown, shoulder and half beam. Each grille has a different section
# and the last station meets the bottom of the common split windscreen.
const PICKUP := [Vector4(-3.06, 1.63, 1.46, 0.62), Vector4(-2.87, 1.67, 1.49, 0.67),
	Vector4(-1.72, 1.68, 1.50, 0.76), Vector4(-0.88, 1.67, 1.51, 0.88),
	Vector4(-0.43, 1.66, 1.51, 1.085), Vector4(-0.12, 1.65, 1.50, 1.205)]
const VAN := [Vector4(-2.25, 1.55, 1.355, 0.73), Vector4(-2.08, 1.606, 1.42, 0.785),
	Vector4(-1.15, 1.643, 1.48, 0.92), Vector4(-0.52, 1.655, 1.505, 1.16),
	Vector4(-0.12, 1.65, 1.50, 1.205)]
const TRUCK := [Vector4(-3.32, 1.45, 1.18, 0.544), Vector4(-3.02, 1.616, 1.31, 0.65),
	Vector4(-2.23, 1.71, 1.37, 0.765), Vector4(-1.33, 1.73, 1.43, 0.84),
	Vector4(-0.63, 1.70, 1.49, 1.056), Vector4(-0.12, 1.65, 1.50, 1.205)]
const BUS := [Vector4(-1.84, 1.42, 1.12, 0.659), Vector4(-1.58, 1.57, 1.31, 0.784),
	Vector4(-1.05, 1.64, 1.43, 0.95), Vector4(-0.56, 1.66, 1.48, 1.15),
	Vector4(-0.12, 1.65, 1.50, 1.205)]


static func build(k, id: String) -> void:
	match id:
		"porter":
			k.finish("#28434a", "#719692", "#43676c")
			k.running_gear(-3.32, 5.65, true, 0.216, 1.045, 1.42)
			k.bonnet(PICKUP, true, 0.045, "vertical")
			_louvres(k, PICKUP, -2.38, 7)
			_cab(k, id, 0.046, 2.412)
			_pickup(k)
		"courier":
			k.finish("#1c3446", "#3b6373", "#29495a")
			Gear.courier(k)
			k.bonnet(VAN, true, 0.064, "horizontal")
			_louvres(k, VAN, -1.72, 5)
			_cab(k, id, 0.033, 2.518)
			_van(k)
		"cistern":
			k.finish("#213943", "#62838c", "#345563")
			Gear.cistern(k)
			k.bonnet(TRUCK, false, 0.285, "split")
			_speedlines(k, TRUCK, -2.65)
			_cab(k, id, 0.32, 2.385)
			_tanker(k)
		"aerobus":
			k.finish("#355161", "#90adae", "#6a8892")
			Gear.aerobus(k)
			k.bonnet(BUS, false, 0.23, "horizontal")
			_speedlines(k, BUS, -1.34)
			_cab(k, id, 0.165, 2.505)
			_shuttle(k)


static func _louvres(k, hood: Array, first: float, count: int) -> void:
	for side: float in SIDES:
		for i in count:
			var a := Profile.sample(hood, first + i * 0.136)
			var c := Profile.sample(hood, a.x + 0.057)
			var low := 1.115 - i * 0.028
			var foot := Vector3(a.x, low, side * Prow.cheek_width(a, low, true))
			var head := Vector3(c.x, c.z - 0.052, side * c.w)
			k.b.beam(foot, head, 0.052, 0.068, INK)
			var lip := Vector3(-0.025, 0, side * 0.025)
			k.b.beam(foot + lip, head + lip, 0.024, 0.022, EDGE)


static func _speedlines(k, hood: Array, start: float) -> void:
	for side: float in SIDES:
		for j in 3:
			var last := Vector3.ZERO
			for i in 17:
				var s := Profile.sample(hood, lerpf(start + j * 0.106, -0.46 - 0.107 * j, i / 16.0))
				var y := s.z - 0.061 - 0.093 * j
				var p := Vector3(s.x, y, side * Prow.cheek_width(s, y, false))
				if i > 0:
					k.b.beam(last, p, 0.042, 0.054, INK)
					var lip := Vector3(0, 0.025, side * 0.021)
					k.b.beam(last + lip, p + lip, 0.022, 0.021, EDGE)
				last = p


# Side curtains and windscreens share the same pillars. The bus roof runs
# all the way to its last passenger bay and has no partition behind the cab.
static func _cab(k, id: String, rake: float, header: float) -> void:
	var b = k.b
	var bus := id == "aerobus"
	var pickup := id == "porter"
	Profile.sweep(b, [Vector4(-0.155, 1.505, 0.135, 1.19), Vector4(-0.034, 1.53, 0.116, 1.206),
		Vector4(0.126, 1.48, 0.106, 1.085), Vector4(0.272, 1.436, 0.049, 0.946)], 0.0, BLUE, 6.0)
	var foot := Vector3(-0.075, 1.64, 0)
	var head := Vector3(rake, header, 0)
	var w := Vector3.BACK * GLASS_Z
	k.pane([foot - w, foot + w, head + w, head - w], Vector3.RIGHT * 0.014)
	b.beam(foot, head, 0.032, 0.044, k.metal)
	b.beam(foot - w, foot + w, 0.094, 0.058, k.metal)
	b.beam(head - w, head + w, 0.13, 0.11, BLUE)
	for side: float in SIDES:
		_cab_side(k, side, foot + side * w, head + side * w, bus)
	if bus:
		return
	if pickup:
		# A genuine view through the back light into the empty bed.
		_rear_window(k, 2.12, 1.83, 2.26, 0.746, header, 1.194)
	else:
		Profile.sweep(b, [Vector4(2.114, 1.439, 1.04, 1.172),
			Vector4(2.223, 1.443, 1.045, 1.205), Vector4(2.315, 1.442, 1.007, 1.099)], 0.0, k.paint, 8.0)
	# Roll the front and back edges into a broad pressed crown. The small
	# pickup has an extended tin visor above its almost vertical screen.
	var brow := rake - 0.09
	var crown := [Vector4(brow, header + 0.028, 0.072, 1.16),
		Vector4(rake + 0.095, header + 0.067, 0.121, 1.239),
		Vector4(1.002, header + 0.11, 0.161, 1.247),
		Vector4(1.888, header + 0.096, 0.154, 1.242),
		Vector4(2.193, header + 0.053, 0.126, 1.205),
		Vector4(2.308, header + 0.013, 0.075, 1.117)]
	Profile.sweep(b, crown, 0, _roof if pickup else k.paint, 4.8)
	for side: float in SIDES:
		var trim := []
		for i in 33:
			var x := lerpf(brow, 2.273, i / 32.0)
			var p := Profile.cheek(crown, x, header + 0.032, side, 4.8)
			p.z -= side
			trim.append(p)
		k.line(trim, 0.028, EDGE)
	if pickup:
		Profile.sweep(b, [Vector4(-0.393, 2.408, 0.024, 1.127),
			Vector4(-0.272, 2.44, 0.037, 1.204), Vector4(0.11, 2.495, 0.047, 1.192)], 0.0, BLUE, 4.0)
		b.beam(Vector3(-0.393, 2.409, -1.121), Vector3(-0.393, 2.409, 1.121), 0.023, 0.034, EDGE)


static func _roof(p: Vector3, n: Vector3) -> Color:
	return BLUE.lerp(STEEL, smoothstep(2.37, 2.62, p.y) * 0.8).lerp(INK, absf(n.y) * 0.57)


static func _cab_side(k, side: float, foot: Vector3, head: Vector3, bus: bool) -> void:
	var b = k.b
	var wall := [Vector4(-0.156, 1.002, 0.621, 0.089), Vector4(0.175, 0.996, 0.617, 0.139),
		Vector4(1.78, 0.988, 0.612, 0.145), Vector4(2.14, 0.988, 0.613, 0.14),
		Vector4(2.265, 1.001, 0.595, 0.109)]
	Profile.sweep(b, wall, side * 1.13, k.paint, 4.5)
	var points := []
	for p: Vector2 in [Vector2(0.182, 1.51), Vector2(0.182, 0.823),
			Vector2(0.212, 0.695), Vector2(0.284, 0.623), Vector2(0.45, 0.594),
			Vector2(1.22, 0.594), Vector2(1.482, 0.648), Vector2(1.798, 0.82),
			Vector2(1.942, 0.967), Vector2(1.942, 1.51)]:
		points.append(Profile.cheek(wall, p.x, p.y, side * 1.13, 4.5))
	k.line(points, 0.021, BLUE if bus else INK)
	var handle := Profile.cheek(wall, 1.655, 1.318, side * 1.13, 4.5)
	b.beam(handle - Vector3.RIGHT * 0.143, handle + Vector3.RIGHT * 0.143, 0.048, 0.079, BLUE)
	handle.z += 0.036 * side
	b.beam(handle - Vector3.RIGHT * 0.104, handle + Vector3.RIGHT * 0.126, 0.038, 0.037, EDGE)
	# One belt bridges the little change in sill height at the scuttle.
	var z := foot.z
	b.beam(Vector3(-0.073, 1.571, z), Vector3(2.189, 1.571, z), 0.17, 0.074, k.paint)
	b.beam(Vector3(-0.092, 1.529, side * 1.229), Vector3(2.186, 1.529, side * 1.245), 0.076, 0.064, BLUE)
	b.beam(Vector3(-0.092, 1.545, side * 1.267), Vector3(2.186, 1.545, side * 1.281), 0.021, 0.028, EDGE)
	var low := Vector3(foot.x, SILL, z)
	var rear := Vector3(2.074, SILL, z)
	var top := Vector3(2.074, head.y, z)
	k.pane([low, rear, top, head], Vector3.BACK * side * 0.013, 0.02)
	b.beam(low, head, 0.135, 0.115, k.paint)
	b.beam(rear, top, 0.174, 0.127, k.paint)
	b.beam(head, top, 0.156, 0.095, k.paint)
	# Split vent light and a closed rear-view mirror on a short stalk.
	var pivot := head.x + 0.28
	b.beam(Vector3(pivot, SILL, z), Vector3(pivot, head.y, z), 0.025, 0.032, k.metal)
	b.beam(foot.lerp(head, 0.19), Vector3(-0.176, 1.936, side * 1.425), 0.033, 0.033, k.metal)
	Profile.sweep(b, [Vector4(-0.222, 1.963, 0.093, 0.059), Vector4(-0.188, 1.963, 0.145, 0.09),
		Vector4(-0.161, 1.963, 0.136, 0.088)], side * 1.425, k.metal, 3.0)


static func _rear_window(k, x: float, low: float, high: float, w: float, top: float, half: float) -> void:
	var b = k.b
	b.box(Vector3(x, 0.382, -half), Vector3(x + 0.134, low, half), k.paint)
	b.box(Vector3(x, high, -half), Vector3(x + 0.134, top, half), k.paint)
	for s: float in SIDES:
		b.box(Vector3(x, low, s * w), Vector3(x + 0.134, high, s * half), k.paint)
	k.pane([Vector3(x + 0.115, low, -w), Vector3(x + 0.115, low, w),
		Vector3(x + 0.115, high, w), Vector3(x + 0.115, high, -w)], Vector3.RIGHT * 0.014, 0.047)


# The inboard faces of the turbine casings sit outboard of the bed side.
# Pressed floor ribs and a two-hinge tailgate read from the chase camera.
static func _pickup(k) -> void:
	var b = k.b
	Profile.sweep(b, [Vector4(2.13, 0.503, 0.221, 1.176), Vector4(2.433, 0.528, 0.245, 1.204),
		Vector4(5.363, 0.53, 0.245, 1.111), Vector4(5.525, 0.575, 0.201, 1.068)], 0, BLUE, 5.0)
	b.box(Vector3(2.241, 0.672, -1.08), Vector3(5.484, 0.831, 1.08), "#203841")
	for i in range(-4, 5):
		var z := i * 0.206
		b.beam(Vector3(2.29, 0.837, z), Vector3(5.38, 0.837, z), 0.048, 0.027, STEEL)
	for s: float in SIDES:
		var z := s * 1.123
		Profile.sweep(b, [Vector4(2.253, 1.074, 0.516, 0.126), Vector4(2.413, 1.068, 0.514, 0.16),
			Vector4(5.324, 1.073, 0.508, 0.161), Vector4(5.502, 1.096, 0.482, 0.149)], z, k.paint, 5.0)
		Profile.sweep(b, [Vector4(2.234, 1.572, 0.049, 0.119), Vector4(2.361, 1.572, 0.062, 0.165),
			Vector4(5.486, 1.572, 0.062, 0.165), Vector4(5.554, 1.572, 0.049, 0.109)], z, k.metal, 3.0)
		b.beam(Vector3(2.26, 1.431, z + s * 0.15), Vector3(5.475, 1.431, z + s * 0.15), 0.05, 0.048, BLUE)
		for x: float in [2.41, 3.92, 5.35]:
			b.beam(Vector3(x, 0.779, s * 0.961), Vector3(x, 1.553, s * 0.961), 0.061, 0.06, BLUE)
		var pin := s * 0.714
		b.beam(Vector3(5.57, 0.848, pin - 0.121), Vector3(5.57, 0.848, pin + 0.121), 0.09, 0.085, k.metal)
		b.beam(Vector3(5.485, 1.52, z), Vector3(5.485, 1.226, z), 0.097, 0.115, BLUE)
		k.tail_lamp(Vector3(5.57, 1.134, z), 0.114, 0.114)
	Cockpit._panel(b, 5.401, 0.145, 0, 0.729, 1.573, 1.034, 0.053, 0, k.paint)
	Cockpit._panel(b, 5.539, 0.022, 0, 0.905, 1.427, 0.87, 0.115, 0, BLUE)
	Cockpit._panel(b, 5.553, 0.016, 0, 0.941, 1.391, 0.833, 0.103, 0, k.paint)
	Letters.emit(b, "PORTER", Vector3(5.568, 1.07, 0), Vector3.RIGHT, 0.19, EDGE, {"depth": 0.011})
	b.beam(Vector3(5.492, 1.565, -1.085), Vector3(5.492, 1.565, 1.085), 0.151, 0.085, k.metal)
	_bumper(k, 5.618, 0.642, 0.805)


# The high post body rolls over a narrow cab. Broad pressed ribs on the
# sliding side doors leave the central enamel panel clear for the mail wings.
static func _van(k) -> void:
	var b = k.b
	Profile.sweep(b, [Vector4(2.093, 1.55, 1.124, 1.166), Vector4(2.266, 1.596, 1.252, 1.251),
		Vector4(2.549, 1.604, 1.274, 1.332), Vector4(3.017, 1.604, 1.274, 1.332),
		Vector4(5.408, 1.604, 1.274, 1.332), Vector4(5.72, 1.604, 1.274, 1.322),
		Vector4(5.875, 1.62, 1.241, 1.253)], 0.0, k.paint, 7.0)
	Profile.sweep(b, [Vector4(2.002, 2.67, 0.057, 1.056), Vector4(2.242, 2.75, 0.131, 1.18),
		Vector4(2.7, 2.843, 0.166, 1.234), Vector4(5.507, 2.843, 0.166, 1.234),
		Vector4(5.836, 2.823, 0.118, 1.196), Vector4(5.929, 2.788, 0.052, 1.052)], 0, STEEL, 3.4)
	for s: float in SIDES:
		# Keep all applied detail on the flat door skin, clear of the rolled roof.
		var outline := PackedVector2Array([Vector2(2.396, 1.267), Vector2(5.708, 1.267),
			Vector2(5.708, 2.57), Vector2(5.626, 2.652), Vector2(2.518, 2.652), Vector2(2.396, 2.536)])
		b.prism_z(outline, -s * 1.206, -s * 1.356, k.paint)
		for y: float in [1.32, 1.414, 1.508, 2.527, 2.618]:
			b.beam(Vector3(2.535, y, s * 1.356), Vector3(5.59, y, s * 1.356), 0.042, 0.042, BLUE)
			b.beam(Vector3(2.535, y + 0.018, s * 1.376), Vector3(5.59, y + 0.018, s * 1.376), 0.017, 0.018, STEEL)
		b.beam(Vector3(2.435, 1.31, s * 1.355), Vector3(2.435, 2.49, s * 1.355), 0.028, 0.03, INK)
		b.beam(Vector3(2.487, 1.629, s * 1.37), Vector3(2.487, 1.88, s * 1.37), 0.035, 0.046, EDGE)
		_mail_wings(k, s)
		var z := s * 0.533
		# The smoked ovals are the inset panels of the two closed rear doors.
		Cockpit._panel(b, 5.856, 0.04, z, 0.667, 2.634, 0.527, 0.113, 0.0, INK)
		Cockpit._panel(b, 5.887, 0.032, z, 0.698, 2.607, 0.501, 0.107, 0.0, k.paint)
		Cockpit._panel(b, 5.913, 0.024, z, 1.85, 2.434, 0.388, 0.136, 0.0, STEEL)
		Cockpit._panel(b, 5.931, 0.021, z, 1.89, 2.394, 0.35, 0.113, 0.0, INK)
		for y: float in [0.92, 1.03, 1.14, 1.25]:
			b.beam(Vector3(5.92, y, z - 0.38), Vector3(5.92, y, z + 0.38), 0.036, 0.035, BLUE)
		for y: float in [1.462, 2.377]:
			b.beam(Vector3(5.907, y, s * 0.941), Vector3(5.907, y, s * 1.138), 0.072, 0.066, k.metal)
		k.tail_lamp(Vector3(5.936, 1.076, s * 1.158), 0.175, 0.076)
	b.beam(Vector3(5.942, 1.614, -0.159), Vector3(5.942, 1.614, 0.159), 0.091, 0.057, EDGE)
	_bumper(k, 5.999, 0.565, 0.794)


static func _mail_wings(k, s: float) -> void:
	var b = k.b
	var z := s * 1.367
	var outline := [Vector3(3.712, 2.033, z), Vector3(4.41, 2.033, z),
		Vector3(4.41, 2.406, z), Vector3(3.712, 2.406, z)]
	k.line([outline[0], outline[1], outline[2], outline[3], outline[0]], 0.037, EDGE)
	k.line([outline[3], Vector3(4.061, 2.177, z), outline[2]], 0.036, EDGE)
	for sign_x: float in SIDES:
		for i in 3:
			var p := Vector3(4.061 + 0.414 * sign_x, 2.363 - i * 0.107, z)
			b.beam(p, p + Vector3(sign_x * (0.778 - 0.166 * i), 0, 0), 0.029, 0.046, EDGE)
	Letters.emit(b, "AIR MAIL", Vector3(4.061, 1.63, s * 1.355), Vector3.BACK * s, 0.263,
		EDGE, {"track": 0.36, "depth": 0.013})


# The cistern is a closed oval rather than a rectangular cargo body. Both
# metal hoops and the tapering waist trim sample the same changing section.
const TANK := [Vector4(2.263, 1.527, 0.513, 0.675), Vector4(2.434, 1.533, 0.902, 1.051),
	Vector4(2.835, 1.551, 1.063, 1.301), Vector4(3.262, 1.552, 1.109, 1.374),
	Vector4(5.26, 1.552, 1.109, 1.374), Vector4(5.88, 1.538, 1.067, 1.294),
	Vector4(6.305, 1.471, 0.961, 1.119), Vector4(6.546, 1.445, 0.799, 0.885),
	Vector4(6.668, 1.42, 0.508, 0.553)]
const TANK_ROUND := 2.3


static func _nickel(p: Vector3, _n: Vector3) -> Color:
	var base := Color("#273f4d").lerp(Color("#86a0aa"), smoothstep(0.61, 2.308, p.y))
	var section := Profile.sample(TANK, p.x)
	var h := (p.y - section.y) / section.z
	var shine := exp(-pow((h - 0.587) / 0.201, 2)) * smoothstep(0.58, 1.081, section.z)
	return base.lerp(Color("#bfd1d1"), 0.77 * shine).lerp(BLUE, smoothstep(0.73, 1.18, h))


static func _tanker(k) -> void:
	var b = k.b
	Profile.sweep(b, [Vector4(2.107, 0.539, 0.241, 1.145), Vector4(2.606, 0.646, 0.392, 1.201),
		Vector4(5.377, 0.692, 0.433, 1.167), Vector4(6.327, 0.667, 0.359, 1.013),
		Vector4(6.554, 0.726, 0.278, 0.891)], 0.0, k.paint, 5.0)
	Profile.sweep(b, TANK, 0.0, _nickel, TANK_ROUND)
	for centre: float in [3.048, 5.635]:
		var sections := []
		for edge: Vector2 in [Vector2(-0.109, 0.009), Vector2(-0.087, 0.039),
				Vector2(0.087, 0.039), Vector2(0.109, 0.009)]:
			var section := Profile.sample(TANK, centre + edge.x)
			section.z += edge.y
			section.w += edge.y
			sections.append(section)
		Profile.sweep(b, sections, 0.0, BLUE, TANK_ROUND)
		var a := Profile.sample(TANK, centre - 0.022)
		var c := Profile.sample(TANK, centre + 0.022)
		var lip := Vector4(0, 0, 0.047, 0.047)
		Profile.sweep(b, [a + lip, c + lip], 0.0, k.metal, TANK_ROUND)
	for x: float in [3.612, 4.93]:
		# Seating collars and a single low hatch on each compartment.
		Profile.sweep(b, [Vector4(x - 0.332, 2.588, 0.105, 0.159),
			Vector4(x, 2.622, 0.094, 0.363), Vector4(x + 0.332, 2.588, 0.105, 0.159)], 0.0, BLUE, 5.0)
		Profile.sweep(b, [Vector4(x - 0.236, 2.714, 0.027, 0.14),
			Vector4(x, 2.721, 0.039, 0.277), Vector4(x + 0.236, 2.714, 0.027, 0.14)], 0.0, k.metal, 4.0)
	for s: float in SIDES:
		for i in 2:
			var last := Vector3.ZERO
			for j in 49:
				var p := Profile.sample(TANK, lerpf(2.526 + i * 0.09, 6.629 - i * 0.061, j / 48.0))
				var height := p.y + p.z * (0.075 - i * 0.124)
				var point := Profile.cheek(TANK, p.x, height, s, TANK_ROUND)
				point.z -= s
				if j > 0:
					b.beam(last, point, 0.031, 0.084 if i == 0 else 0.032, BLUE if i == 0 else EDGE)
				last = point
		Profile.sweep(b, [Vector4(6.21, 1.17, 0.178, 0.11), Vector4(6.409, 1.082, 0.201, 0.186),
			Vector4(6.575, 1.031, 0.161, 0.156)], s * 0.784, k.paint)
		k.tail_lamp(Vector3(6.641, 1.034, s * 0.784), 0.126, 0.126)
	# The circular access plate and locking dog are framed by the twin lamps.
	Profile.sweep(b, [Vector4(6.65, 1.42, 0.477, 0.477), Vector4(6.699, 1.42, 0.439, 0.439)], 0, BLUE)
	Profile.sweep(b, [Vector4(6.695, 1.42, 0.359, 0.359), Vector4(6.728, 1.42, 0.327, 0.327)], 0, k.metal)
	Profile.sweep(b, [Vector4(6.725, 1.42, 0.286, 0.286), Vector4(6.759, 1.42, 0.243, 0.243)], 0, k.paint)
	b.beam(Vector3(6.765, 1.42, -0.236), Vector3(6.765, 1.42, 0.236), 0.063, 0.08, EDGE)
	_bumper(k, 6.676, 0.661, 0.689)


# Four rows under one continuous roof, with a clear sight line through
# the split screen and the passenger windows to the back of the coach.
const BAYS := [2.105, 3.506, 4.882, 6.222]


static func _shuttle(k) -> void:
	var b = k.b
	Profile.sweep(b, [Vector4(2.07, 0.417, 0.115, 1.14),
		Vector4(2.46, 0.438, 0.149, 1.207), Vector4(6.133, 0.451, 0.159, 1.226),
		Vector4(6.612, 0.536, 0.144, 1.071)], 0.0, BLUE, 5.0)
	b.box(Vector3(2.126, 0.481, -1.032), Vector3(6.547, 0.623, 1.032), INK)
	for s: float in SIDES:
		Profile.sweep(b, [Vector4(2.145, 1.01, 0.585, 0.144), Vector4(2.505, 1.004, 0.596, 0.17),
			Vector4(6.17, 1.004, 0.596, 0.17), Vector4(6.51, 1.021, 0.574, 0.111)], s * 1.129, k.paint, 5.0)
		b.beam(Vector3(2.106, 1.55, s * GLASS_Z), Vector3(6.472, 1.55, s * GLASS_Z), 0.205, 0.134, BLUE)
		b.beam(Vector3(2.104, 2.466, s * GLASS_Z), Vector3(6.477, 2.466, s * GLASS_Z), 0.177, 0.116, BLUE)
		for i in BAYS.size() - 1:
			_saloon_bay(k, BAYS[i], BAYS[i + 1], s)
		b.beam(Vector3(6.349, 1.584, s * GLASS_Z), Vector3(6.349, 2.493, s * GLASS_Z), 0.36, 0.182, k.paint)
		for j in 3:
			var p := Vector3(2.133 + j * 0.266, 1.496 - 0.084 * j, s * 1.296)
			var q := Vector3(6.135 - j * 0.105, p.y, p.z)
			b.beam(p, q, 0.066, 0.058, STEEL)
			p += Vector3(0, 0.014, s * 0.03)
			q += Vector3(0, 0.014, s * 0.03)
			b.beam(p, q, 0.019, 0.024, EDGE)
	# Carry the roof down into the tall rear corners and the destination box.
	Profile.sweep(b, [Vector4(0.054, 2.567, 0.101, 1.106), Vector4(0.237, 2.59, 0.167, 1.242),
		Vector4(0.794, 2.645, 0.222, 1.271), Vector4(1.562, 2.663, 0.232, 1.278),
		Vector4(5.77, 2.663, 0.232, 1.278), Vector4(6.29, 2.62, 0.193, 1.258),
		Vector4(6.59, 2.529, 0.113, 1.16)], 0.0, k.paint, 4.5)
	Cockpit._panel(b, 0.417, -0.417, 0, 2.423, 2.83, 0.953, 0.094, 0.119, BLUE)
	Cockpit._panel(b, 0.034, -0.056, 0, 2.455, 2.793, 0.921, 0.076, 0.0, k.metal)
	Cockpit._panel(b, -0.017, -0.02, 0, 2.474, 2.774, 0.891, 0.065, 0.0, INK)
	Letters.emit(b, "MERIDIAN", Vector3(-0.035, 2.521, 0), Vector3.LEFT, 0.205,
		"#f7c37a", {"depth": 0.016, "track": 0.29, "side": "#916344"})
	_rear_window(k, 6.44, 1.676, 2.388, 0.977, 2.492, 1.173)
	b.beam(Vector3(6.56, 1.671, 0), Vector3(6.56, 2.4, 0), 0.057, 0.069, k.metal)
	Cockpit._panel(b, 6.537, 0.107, 0, 0.726, 1.512, 0.817, 0.171, 0, STEEL)
	Cockpit._panel(b, 6.632, 0.03, 0, 0.769, 1.472, 0.773, 0.153, 0, INK)
	for i in range(-2, 3):
		var y := 1.124 + i * 0.121
		var width := 0.779 - 0.029 * absi(i)
		b.beam(Vector3(6.667, y, -width), Vector3(6.667, y, width), 0.073, 0.042, k.metal)
	for s: float in SIDES:
		Cockpit._panel(b, 6.502, 0.126, s * 1.016, 0.856, 1.535, 0.139, 0.107, 0, BLUE)
		for y: float in [1.052, 1.341]:
			k.tail_lamp(Vector3(6.703, y, s * 1.016), 0.108, 0.108)
	_bumper(k, 6.857, 0.61, 0.787)


static func _saloon_bay(k, start: float, end: float, s: float) -> void:
	var b = k.b
	var z := s * GLASS_Z
	var jamb := Vector3(start, 1.527, z)
	if start != BAYS[0]:
		b.beam(jamb, Vector3(start, 2.461, z), 0.143, 0.137, k.paint)
	k.pane([Vector3(start, 1.6, z), Vector3(end, 1.6, z),
		Vector3(end, 2.436, z), Vector3(start, 2.436, z)], Vector3.BACK * 0.015 * s, 0.023, "#668d9a")
	b.beam(Vector3(start, 2.277, z), Vector3(end, 2.277, z), 0.039, 0.028, k.metal)
	var seat := s * 0.554
	b.box(Vector3(end - 0.729, 0.61, seat - 0.318), Vector3(end - 0.146, 0.97, seat + 0.318), BLUE)
	Cockpit._panel(b, end - 0.306, 0.161, seat, 0.934, 1.947, 0.402, 0.104, 0.147, INK)
	Cockpit._panel(b, end - 0.227, 0.209, seat, 1.673, 1.97, 0.328, 0.078, 0.147, STEEL)


static func _bumper(k, x: float, y: float, width: float) -> void:
	# Rolled returns stop short of the hot exhaust outlets.
	k.b.beam(Vector3(x, y, -width), Vector3(x, y, width), 0.088, 0.092, k.metal)
	for s: float in SIDES:
		k.line([Vector3(x, y, width * s), Vector3(x - 0.029, y, (width + 0.057) * s),
			Vector3(x - 0.093, y, (width + 0.085) * s), Vector3(x - 0.318, y, (width + 0.085) * s)],
			0.089, k.metal)
		var foot := Vector3(x, y, s * (width - 0.137))
		k.b.beam(foot, foot + Vector3.LEFT * 0.397, 0.104, 0.082, BLUE)
