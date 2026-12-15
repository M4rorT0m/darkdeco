extends RefCounted
## The three heavy chassis share fans and bearings with the passenger cars.
## Their outer cases, mounts and ducts follow the load each one carries.
const Profile = preload("res://speeder/variants/profile.gd")
const INK := Color("#0c1921")
const BLUE := Color("#23404c")
const STEEL := Color("#587883")
const EDGE := Color("#b2cbcc")
const SIDES := [-1.0, 1.0]


# The postal van keeps the entry step free between low squared-off casings.
# Four short shutters discharge each aft motor through its own fluted plate.
const VAN_FRONT := [Vector4(-2.307, 0.398, 0.411, 0.446), Vector4(-2.161, 0.414, 0.478, 0.506),
	Vector4(-1.839, 0.448, 0.562, 0.567), Vector4(-1.13, 0.438, 0.564, 0.582),
	Vector4(-0.664, 0.411, 0.522, 0.521), Vector4(-0.301, 0.357, 0.382, 0.442),
	Vector4(-0.12, 0.33, 0.184, 0.33)]
const VAN_REAR := [Vector4(2.093, 0.302, 0.207, 0.309), Vector4(2.475, 0.352, 0.391, 0.475),
	Vector4(3.12, 0.452, 0.589, 0.564), Vector4(3.51, 0.461, 0.614, 0.586),
	Vector4(5.26, 0.467, 0.601, 0.583), Vector4(5.708, 0.497, 0.522, 0.534),
	Vector4(5.9, 0.487, 0.385, 0.475)]


static func courier(k) -> void:
	var b = k.b
	var hub := Vector3(-2.36, 0.398, 1.334)
	k.keel(-2.53)
	k.fans(hub, 0.736)
	for s: float in SIDES:
		var z := s * hub.z
		k.intake(Vector3(hub.x, hub.y, z), 0.736, 1.075, 4.5)
		for curve: Array in [VAN_FRONT, VAN_REAR]:
			Profile.sweep(b, curve, z, _enamel.bind(curve, false), 4.5)
			_stripe(b, curve, z, 4.5, curve[0].x + 0.096, curve[-1].x - 0.08, 0.653, 0.055, EDGE)
		# Shelves bridge the inner edge of the squared inlets to the radiator.
		Profile.sweep(b, [Vector4(-2.131, 0.937, 0.055, 0.414),
			Vector4(-1.779, 0.945, 0.092, 0.534), Vector4(-1.11, 0.939, 0.096, 0.465),
			Vector4(-0.48, 0.769, 0.045, 0.328)], 1.133 * s, _lit_shelf.bind(k, -2.104, 1.238), 4.0)
		k.headlight(Vector3(-2.14, 1.182, s * 1.238), 0.189)
		for x: float in [-1.862, -1.667, -1.472]:
			var foot := Profile.cheek(VAN_FRONT, x, 0.239, z, 4.5)
			var head := Profile.cheek(VAN_FRONT, x + 0.096, 0.617, z, 4.5)
			b.beam(foot, head, 0.054, 0.093, INK)
			var blade := Vector3(-0.03, 0.0, 0.024 * s)
			b.beam(foot + blade, head + blade, 0.028, 0.027, STEEL)
		# A dark recessed outlet between the two embossed longitudinal rails.
		_stripe(b, VAN_REAR, z, 4.5, 3.224, 5.688, 0.079, 0.269, INK)
		for i in 2:
			_stripe(b, VAN_REAR, z, 4.5, 3.326 + 0.108 * i, 5.648, 0.16 - i * 0.162, 0.044, STEEL, 0.031)
		Profile.sweep(b, [Vector4(5.887, 0.487, 0.342, 0.429),
			Vector4(5.937, 0.487, 0.313, 0.399)], z, k.metal, 4.5)
		Profile.sweep(b, [Vector4(5.933, 0.487, 0.282, 0.366),
			Vector4(5.952, 0.487, 0.271, 0.349)], z, INK, 4.5)
		for i in 4:
			var y := 0.318 + i * 0.112
			b.beam(Vector3(5.965, y, z - 0.337), Vector3(5.965, y, z + 0.337), 0.054, 0.047, STEEL)
		# A rolled nosing protects the edge of the wide loading step.
		b.box(Vector3(-0.306, 0.262, s * 0.991), Vector3(2.371, 0.359, s * 1.675), BLUE)
		b.beam(Vector3(-0.246, 0.313, s * 1.669), Vector3(2.322, 0.313, s * 1.669), 0.043, 0.054, EDGE)
		for step: float in [1.357, 1.483, 1.609]:
			b.beam(Vector3(-0.115, 0.364, s * step), Vector3(2.148, 0.364, s * step), 0.033, 0.019, STEEL)


# A serviceable pair of free front engines hung outboard on two spars.
# The return pipes run down each sill to a staggered pair of aft engines.
const TRACTOR := [Vector4(-3.689, 0.613, 0.592, 0.592), Vector4(-3.544, 0.613, 0.641, 0.641),
	Vector4(-3.055, 0.616, 0.655, 0.655), Vector4(-2.48, 0.607, 0.594, 0.594),
	Vector4(-1.983, 0.562, 0.433, 0.433), Vector4(-1.676, 0.535, 0.309, 0.309),
	Vector4(-1.445, 0.518, 0.257, 0.257)]
const LOW_MOTOR := [Vector4(1.606, 0.342, 0.082, 0.116), Vector4(1.876, 0.314, 0.262, 0.293),
	Vector4(2.736, 0.303, 0.445, 0.496), Vector4(4.278, 0.302, 0.458, 0.532),
	Vector4(5.754, 0.306, 0.435, 0.495), Vector4(6.455, 0.318, 0.341, 0.395)]
const HIGH_MOTOR := [Vector4(2.661, 1.025, 0.135, 0.139), Vector4(2.845, 1.021, 0.276, 0.284),
	Vector4(3.563, 1.033, 0.436, 0.451), Vector4(5.61, 1.07, 0.469, 0.478),
	Vector4(6.453, 1.056, 0.416, 0.426), Vector4(6.822, 1.037, 0.332, 0.347)]


static func cistern(k) -> void:
	var b = k.b
	var hub := Vector3(-3.76, 0.613, 1.448)
	k.keel(-3.727)
	k.fans(hub, 1.048)
	for s: float in SIDES:
		var z := s * hub.z
		k.intake(Vector3(hub.x, hub.y, z), 1.048)
		Profile.sweep(b, TRACTOR, z, _enamel.bind(TRACTOR, false))
		_collar(k, TRACTOR, z, -3.225, 0.08)
		_collar(k, TRACTOR, z, -1.593, 0.063)
		_stripe(b, TRACTOR, z, 2.0, -3.189, -1.632, 0.119, 0.038, EDGE)
		# The pipes seat in a solid reducer behind the fan, clear of the
		# four open exhaust grilles at the back of the tanker.
		Profile.sweep(b, [Vector4(-1.476, 0.518, 0.251, 0.251),
			Vector4(-1.382, 0.51, 0.262, 0.256), Vector4(-1.333, 0.496, 0.22, 0.243)], z, BLUE)
		for x: float in [-3.016, -2.059]:
			b.beam(Vector3(x, 0.774, s * 0.559), Vector3(x + 0.12, 0.655, z), 0.143, 0.151, BLUE)
			b.beam(Vector3(x, 0.851, s * 0.554), Vector3(x + 0.12, 0.732, z), 0.12, 0.026, STEEL)
		b.beam(Vector3(-3.081, 1.353, s * 0.567), Vector3(-3.081, 1.426, s * 1.296),
			0.094, 0.065, _lit_shelf.bind(k, -3.08, 1.179))
		k.headlight(Vector3(-3.196, 1.477, s * 1.179), 0.205)
		# Two external pipes enter the lower and upper engine fairings.
		for i in 2:
			var y := 0.329 + 0.139 * i
			var rail_z := s * (1.324 + 0.075 * i)
			Profile.sweep(b, [Vector4(-1.669, y + 0.107, 0.066, 0.066),
				Vector4(-1.326, y + 0.076, 0.081, 0.081),
				Vector4(-1.069, y, 0.077, 0.077), Vector4(-0.74, y, 0.077, 0.077),
				Vector4(1.68, y, 0.077, 0.077), Vector4(2.17, y, 0.077, 0.077),
				Vector4(2.501, y + 0.145 * i, 0.067, 0.067)], rail_z, k.metal)
			for x: float in [-0.316, 1.626]:
				Profile.sweep(b, [Vector4(x - 0.044, y, 0.086, 0.086),
					Vector4(x + 0.044, y, 0.086, 0.086)], rail_z, BLUE)
		for stations: Array in [LOW_MOTOR, HIGH_MOTOR]:
			var upper := stations == HIGH_MOTOR
			var axis := s * (1.578 if upper else 1.226)
			Profile.sweep(b, stations, axis, _enamel.bind(stations, upper))
			_collar(k, stations, axis, 6.552 if upper else 6.111, 0.088)
			_collar(k, stations, axis, 3.046 if upper else 2.485, 0.056)
			_stripe(b, stations, axis, 2.0, 3.096 if upper else 2.538,
				6.488 if upper else 6.046, 0.05, 0.06, BLUE if upper else STEEL)
			var last: Vector4 = stations[-1]
			k.exhaust(Vector3(last.x + 0.048, last.y, axis), last.z, last.w)


static func _collar(k, stations: Array, z: float, x: float, width: float) -> void:
	var ring := []
	for offset: Vector2 in [Vector2(-0.73, 0.007), Vector2(-0.5, 0.029),
			Vector2(0.5, 0.029), Vector2(0.73, 0.007)]:
		var a := Profile.sample(stations, x + width * offset.x)
		ring.append(a + Vector4(0, 0, offset.y, offset.y))
	Profile.sweep(k.b, ring, z, k.metal)


# One uninterrupted clad duct per side. It dives under the access door
# and rises to a full-length, fluted passenger skirt with a narrow exit.
const SKIRT := [Vector4(-1.902, 0.548, 0.348, 0.512), Vector4(-1.782, 0.546, 0.423, 0.556),
	Vector4(-1.379, 0.552, 0.544, 0.575), Vector4(-0.917, 0.531, 0.574, 0.58),
	Vector4(-0.312, 0.419, 0.502, 0.484), Vector4(0.187, 0.288, 0.389, 0.40),
	Vector4(0.88, 0.226, 0.333, 0.379), Vector4(1.626, 0.255, 0.371, 0.396),
	Vector4(2.473, 0.432, 0.556, 0.51), Vector4(3.455, 0.544, 0.676, 0.568),
	Vector4(5.758, 0.553, 0.668, 0.561), Vector4(6.376, 0.552, 0.565, 0.509),
	Vector4(6.687, 0.529, 0.336, 0.447), Vector4(6.759, 0.528, 0.246, 0.395)]


static func aerobus(k) -> void:
	var b = k.b
	var hub := Vector3(-1.945, 0.548, 1.398)
	k.keel(-2.023)
	k.fans(hub, 0.597)
	for s: float in SIDES:
		var z := s * hub.z
		k.intake(Vector3(hub.x, hub.y, z), 0.597, 1.467, 3.6)
		Profile.sweep(b, SKIRT, z, _enamel.bind(SKIRT, true), 3.1)
		# Fill the low shoulder between the swept bonnet and the headlight.
		Profile.sweep(b, [Vector4(-1.74, 0.95, 0.092, 0.327), Vector4(-1.416, 1.003, 0.181, 0.434),
			Vector4(-1.136, 1.046, 0.203, 0.464), Vector4(-0.85, 1.05, 0.154, 0.382),
			Vector4(-0.487, 0.931, 0.037, 0.337)], s * 1.033, _lit_shelf.bind(k, -1.636, 1.256), 3.2)
		k.headlight(Vector3(-1.636, 1.231, s * 1.256), 0.191)
		_stripe(b, SKIRT, z, 3.1, -1.837, 6.673, -0.472, 0.052, EDGE)
		_stripe(b, SKIRT, z, 3.1, -1.723, 6.519, -0.602, 0.032, STEEL)
		_stripe(b, SKIRT, z, 3.1, 2.671, 6.193, 0.106, 0.457, BLUE)
		_stripe(b, SKIRT, z, 3.1, 2.749, 6.12, 0.106, 0.374, INK, 0.015)
		for i in 7:
			var x := 2.857 + i * 0.461
			var a := Profile.sample(SKIRT, x)
			var c := Profile.sample(SKIRT, x + 0.293)
			var foot := Profile.cheek(SKIRT, a.x, a.y + a.z * 0.106 - 0.175, z, 3.1)
			var head := Profile.cheek(SKIRT, c.x, c.y + c.z * 0.106 + 0.175, z, 3.1)
			var offset := Vector3.BACK * 0.032 * s
			b.beam(foot + offset, head + offset, 0.073, 0.076, STEEL)
			offset += Vector3(-0.021, 0.016, s * 0.037)
			b.beam(foot + offset, head + offset, 0.019, 0.019, EDGE)
		k.exhaust(Vector3(6.808, 0.528, z), 0.246, 0.397)


# Paint the rolled highlight by angular position, avoiding facets between
# adjacent panels. Darken the return below the waist of the duct.
static func _enamel(p: Vector3, n: Vector3, curve: Array, light: bool) -> Color:
	# The leading cap is the dark backing behind the rotating impeller.
	if n.x < -0.999 and is_equal_approx(p.x, curve[0].x):
		return INK
	var a := Profile.sample(curve, p.x)
	var h := (p.y - a.y) / a.z
	var base := Color("#395565") if light else Color("#1b303f")
	var sky := Color("#809fa6") if light else Color("#3d626e")
	var rim := Color("#b5cccc") if light else Color("#7597a2")
	var colour := INK.lerp(base, smoothstep(-1.0, 0.2, h))
	colour = colour.lerp(sky, smoothstep(0.23, 0.78, h))
	colour = colour.lerp(rim, 0.88 * exp(-pow((h - 0.69) / 0.169, 2)))
	return colour.lerp(BLUE, smoothstep(0.86, 1.13, h))


static func _lit_shelf(p: Vector3, n: Vector3, k, x: float, z: float) -> Color:
	var d := Vector2(p.x - x, absf(p.z) - z).length()
	var base: Color = k.paint(p, n)
	return base.lerp(Color("#cd965c"), 0.55 * (1.0 - smoothstep(0.057, 0.424, d)))


# Each stripe is a single closed ribbon inset in the actual curved side.
static func _stripe(b, curve: Array, z: float, power: float, start: float, end: float,
		height: float, width: float, shade, proud := 0.0) -> void:
	var prev := PackedVector3Array()
	var steps := ceili((end - start) * 11.0)
	for i in steps + 1:
		var s := Profile.sample(curve, lerpf(start, end, float(i) / steps))
		var y := s.y + s.z * height
		var upper := Profile.cheek(curve, s.x, y + width * 0.5, z, power)
		var lower := Profile.cheek(curve, s.x, y - width * 0.5, z, power)
		var lift := Vector3.BACK * signf(z) * (0.014 + proud)
		var inner := Vector3.BACK * signf(z) * 0.014
		var ring := PackedVector3Array([upper + lift, lower + lift, lower - inner, upper - inner])
		if i == 0:
			b.poly(ring, shade, Vector3.LEFT)
		else:
			b.loft(prev, ring, shade, false)
		prev = ring
	b.poly(prev, shade, Vector3.RIGHT)
