extends RefCounted
## Lido, Flèche and Éclipse. The driver's station is shared. Each car routes
## its thrust differently, through the shoulders, outriggers or lower skirts.
const Profile = preload("res://speeder/variants/profile.gd")
const Turbines = preload("res://speeder/variants/turbines.gd")
const Prow = preload("res://speeder/variants/prow.gd")
const Letters = preload("res://press/letters.gd")
const INK := Color("#0c1a21")
const SILVER := Color("#aec7ca")
const TRIM := Color("#4c6a75")
const SIDES := [-1.0, 1.0]
const RACER := [Vector4(-3.90, 1.535, 1.275, 0.425), Vector4(-3.15, 1.585, 1.284, 0.484),
	Vector4(-1.48, 1.623, 1.299, 0.618), Vector4(-0.88, 1.61, 1.348, 0.793),
	Vector4(-0.46, 1.57, 1.407, 1.015), Vector4(-0.12, 1.55, 1.41, 1.143)]
const COUPE := [Vector4(-4.11, 1.42, 1.12, 0.497), Vector4(-3.77, 1.55, 1.247, 0.563),
	Vector4(-2.87, 1.657, 1.302, 0.626), Vector4(-1.32, 1.72, 1.407, 0.822),
	Vector4(-0.70, 1.71, 1.46, 1.011), Vector4(-0.13, 1.68, 1.49, 1.216)]


static func build(k, id: String) -> void:
	match id:
		"lido": _spyder(k)
		"fleche": _racer(k)
		"eclipse": _coupe(k)


# The bright edge follows the curve of the actual rolled section.
static func _bead(k, profile: Array, centre: float, power: float, v: float,
		width: float, colour, start := 0.0, end := 1.0) -> void:
	var points := []
	for i in 41:
		var x := lerpf(profile[0].x, profile[-1].x, lerpf(start, end, i / 40.0))
		var s := Profile.sample(profile, x)
		points.append(Profile.cheek(profile, x, s.y + v * s.z, centre, power))
	k.line(points, width, colour)


static func _well(k, height: float, rear: float, dip: float) -> void:
	var wall := [Vector4(-0.19, 0.936, 0.57, 0.095), Vector4(0.13, 0.958, height - 0.958, 0.13),
		Vector4(1.11, 0.899, height - dip - 0.899, 0.14), Vector4(1.69, 0.985, rear - 1.045, 0.142),
		Vector4(2.16, 0.994, rear - 0.994, 0.131), Vector4(2.32, 0.993, rear - 1.041, 0.09)]
	for side: float in SIDES:
		Profile.sweep(k.b, wall, side * 1.12, k.paint, 3.8)
		_bead(k, wall, side * 1.12, 3.8, 0.91, 0.026, SILVER)
		# A recessed sill rail makes the cockpit read as one piece with the keel.
		_bead(k, wall, side * 1.12, 3.8, -0.75, 0.043, TRIM, 0.10, 0.96)
	Profile.sweep(k.b, [Vector4(-0.29, 1.35, 0.12, 1.10), Vector4(-0.125, 1.39, 0.15, 1.15),
		Vector4(0.069, 1.40, 0.105, 1.12), Vector4(0.31, 1.387, 0.076, 0.97)], 0, "#273f4a", 5.0)


# Wide low intakes tucked into the nose. The outer shoulders flow all the way
# to the rear, with two distinct headrest fairings above the rear deck.
static func _spyder(k) -> void:
	k.finish("#3e626e", "#abc4c3", "#7396a0")
	var b = k.b
	k.keel(-2.52)
	_well(k, 1.435, 1.507, 0.12)
	Profile.sweep(b, [Vector4(-2.572, 0.81, 0.096, 0.415), Vector4(-2.49, 0.814, 0.292, 0.64),
		Vector4(-2.27, 0.879, 0.428, 0.847), Vector4(-2.08, 0.89, 0.44, 1.128), Vector4(-1.48, 0.914, 0.513, 1.26),
		Vector4(-0.82, 0.917, 0.538, 1.254), Vector4(-0.093, 0.929, 0.538, 1.154)], 0, k.paint, 2.64)
	# A shallow oval mouth below the bonnet instead of an upright radiator.
	Profile.sweep(b, [Vector4(-2.61, 0.771, 0.115, 0.509), Vector4(-2.556, 0.767, 0.154, 0.633),
		Vector4(-2.397, 0.757, 0.18, 0.71)], 0, k.metal)
	Profile.sweep(b, [Vector4(-2.616, 0.77, 0.091, 0.467), Vector4(-2.602, 0.77, 0.103, 0.502)], 0, INK)
	b.beam(Vector3(-2.617, 0.77, -0.498), Vector3(-2.617, 0.77, 0.498), 0.012, 0.022, SILVER)
	# Bring the cowl into the foot of the screen and keep the steering binnacle clear.
	Profile.sweep(b, [Vector4(-0.49, 1.369, 0.049, 0.947), Vector4(-0.312, 1.4, 0.126, 1.135),
		Vector4(-0.058, 1.389, 0.167, 1.154), Vector4(0.129, 1.363, 0.141, 1.148),
		Vector4(0.36, 1.353, 0.104, 1.111)], 0, k.paint, 5.0)
	var hub := Vector3(-2.464, 0.587, 1.265)
	k.fans(hub, 0.634)
	var sides := [Vector4(-2.422, 0.587, 0.36, 0.54), Vector4(-2.08, 0.701, 0.51, 0.625),
		Vector4(-1.512, 0.803, 0.686, 0.66), Vector4(-0.75, 0.785, 0.60, 0.569),
		Vector4(0.24, 0.755, 0.481, 0.33), Vector4(1.15, 0.733, 0.478, 0.307),
		Vector4(1.973, 0.773, 0.631, 0.514), Vector4(2.539, 0.779, 0.712, 0.56),
		Vector4(3.045, 0.76, 0.61, 0.487), Vector4(3.58, 0.729, 0.355, 0.306)]
	var deck := [Vector4(2.077, 0.966, 0.536, 1.144), Vector4(2.42, 0.941, 0.596, 1.229),
		Vector4(3.21, 0.866, 0.538, 1.278), Vector4(3.64, 0.848, 0.392, 1.152),
		Vector4(3.755, 0.835, 0.251, 0.911)]
	Profile.sweep(b, deck, 0, k.paint, 3.3)
	# Six louvers between the humps follow the crown of the engine cover.
	for i in 6:
		var s := Profile.sample(deck, 2.826 + 0.102 * i)
		var a := Vector3(s.x, s.y + s.z + 0.001, -0.216)
		var c := Vector3(s.x, a.y, 0.216)
		b.beam(a, c, 0.055, 0.019, INK)
		b.beam(a + Vector3.RIGHT * 0.026, c + Vector3.RIGHT * 0.026, 0.014, 0.022, SILVER)
	for side: float in SIDES:
		var z := side * hub.z
		k.intake(Vector3(hub.x, hub.y, z), 0.634, 1.49, 3.25)
		Profile.sweep(b, sides, z, k.paint, 2.51)
		_bead(k, sides, z, 2.51, -0.10, 0.04, k.metal, 0.018, 0.985)
		_bead(k, sides, z, 2.51, -0.19, 0.029, INK, 0.026, 0.973)
		k.headlight(Vector3(-2.147, 1.395, z), 0.218)
		# A swept lip shades the lamp base above the flush oval intake.
		Profile.sweep(b, [Vector4(-2.34, 1.016, 0.065, 0.359), Vector4(-2.13, 1.051, 0.166, 0.449),
			Vector4(-1.751, 1.16, 0.201, 0.402)], z, _brow, 2.5)
		# Recess the rear air scoops into the rising outer flanks.
		var groove := [Vector4(1.32, 0.943, 0.132, 0.081), Vector4(1.48, 0.995, 0.159, 0.127),
			Vector4(1.87, 1.047, 0.141, 0.199), Vector4(2.57, 1.12, 0.029, 0.164)]
		Profile.sweep(b, groove, side * 1.516, k.paint)
		Profile.sweep(b, [Vector4(1.306, 0.948, 0.111, 0.065),
			Vector4(1.339, 0.948, 0.119, 0.081)], side * 1.517, INK)
		Profile.sweep(b, [Vector4(1.972, 1.625, 0.283, 0.319), Vector4(2.165, 1.60, 0.341, 0.382),
			Vector4(2.619, 1.486, 0.298, 0.376), Vector4(3.444, 1.237, 0.085, 0.15)],
			side * 0.554, k.paint)
		Profile.sweep(b, [Vector4(1.938, 1.685, 0.152, 0.224),
			Vector4(1.994, 1.677, 0.191, 0.241)], side * 0.554, "#223440", 3.6)
		k.exhaust(Vector3(3.589, 0.683, z), 0.144, 0.339)
		k.tail_lamp(Vector3(3.766, 0.931, side * 0.721), 0.086, 0.153)
		k.line([Vector3(3.501, 0.585, side * 1.22), Vector3(3.754, 0.617, side * 0.85),
			Vector3(3.817, 0.605, 0)], 0.058, k.metal)
	# One curved pane. Close only the two ends of the run so the driver's
	# view is free of internal glass partitions.
	var previous := PackedVector3Array()
	var rake := Vector3(0.281, 0.412, 0)
	var thickness := Vector3.RIGHT * 0.012
	for i in 37:
		var a := PI * i / 36.0
		var base := Vector3(0.29 - 0.49 * sin(a), 1.466, 1.103 * cos(a))
		var section := PackedVector3Array([base, base + rake, base + rake + thickness, base + thickness])
		if i == 0:
			k.glass.poly(section, "#789aa7", Vector3.BACK)
		else:
			k.glass.loft(previous, section, "#789aa7", false)
			b.beam(previous[0], base, 0.044, 0.046, TRIM)
			b.beam(previous[1], base + rake, 0.02, 0.02, SILVER)
		if i == 0 or i == 36:
			b.beam(base, base + rake, 0.028, 0.028, SILVER)
		previous = section
	k.glass.poly(previous, "#789aa7", Vector3.FORWARD)


static func _brow(p: Vector3, n: Vector3) -> Color:
	var warm := 1.0 - smoothstep(0.02, 0.43, Vector2(p.x + 2.149, absf(p.z) - 1.265).length())
	return Color("#7396a0").lerp(Color("#e1b380"), maxf(n.y, 0) * warm * 0.57)


# A single staggered cockpit under a short aero screen. The passenger tonneau
# covers the unused seat. Both front engines hang from exposed wishbones.
static func _racer(k) -> void:
	k.finish("#193747", "#417386", "#25495c")
	k.keel(-4.14)
	k.bonnet(RACER, false, 0.063, "vertical")
	_well(k, 1.54, 1.73, 0.084)
	var b = k.b
	var hub := Vector3(-3.157, 0.846, 1.49)
	k.fans(hub, 0.762)
	var fore := [Vector4(-3.108, 0.846, 0.426, 0.426), Vector4(-2.836, 0.846, 0.496, 0.481),
		Vector4(-2.287, 0.842, 0.498, 0.468), Vector4(-1.541, 0.796, 0.362, 0.331),
		Vector4(-1.108, 0.717, 0.239, 0.217)]
	var deck := [Vector4(2.061, 1.014, 0.711, 1.141), Vector4(2.33, 1.021, 0.743, 1.194),
		Vector4(2.786, 1.041, 0.663, 1.116), Vector4(3.645, 1.059, 0.462, 0.776),
		Vector4(4.393, 1.046, 0.249, 0.437), Vector4(4.914, 1.016, 0.069, 0.084)]
	Profile.sweep(b, deck, 0.0, k.paint)
	var aft := [Vector4(1.425, 0.542, 0.128, 0.168), Vector4(1.876, 0.536, 0.360, 0.351),
		Vector4(2.377, 0.555, 0.507, 0.444), Vector4(2.961, 0.562, 0.471, 0.424),
		Vector4(3.549, 0.598, 0.28, 0.273)]
	for side: float in SIDES:
		var z := side * hub.z
		k.intake(Vector3(hub.x, hub.y, z), 0.762)
		Profile.sweep(b, fore, z, Turbines._enamel)
		k.exhaust(Vector3(-1.088, 0.717, z), 0.201, 0.185)
		_bead(k, fore, z, 2.0, 0.05, 0.04, SILVER, 0.052, 0.941)
		# Triangulated brackets with a pale leading edge and one lower tie.
		for support: float in [-2.84, -1.776]:
			var foot := Vector3(support, 0.761, side * 0.36)
			var joint := Vector3(support + 0.205, 0.86, z)
			b.beam(foot, joint, 0.227, 0.089, TRIM)
			b.beam(foot + Vector3.UP * 0.044, joint + Vector3.UP * 0.044, 0.086, 0.019, SILVER)
			b.beam(foot + Vector3(0.026, -0.371, 0), joint - Vector3.UP * 0.18, 0.085, 0.071, k.metal)
		b.beam(Vector3(-3.49, 1.042, side * 0.402), Vector3(-3.392, 1.037, side * 0.807), 0.092, 0.08, TRIM)
		k.headlight(Vector3(-3.515, 1.052, side * 0.787), 0.155)
		Profile.sweep(b, aft, z, k.paint)
		k.exhaust(Vector3(3.569, 0.598, z), 0.247, 0.241)
		_bead(k, aft, z, 2.0, -0.04, 0.033, SILVER, 0.038, 0.923)
		b.beam(Vector3(2.31, 0.52, side * 0.71), Vector3(2.652, 0.66, z), 0.326, 0.135, TRIM)
		# The small marker lights sit on the back of the outriggers.
		Profile.sweep(b, [Vector4(2.615, 0.982, 0.126, 0.15), Vector4(3.268, 0.983, 0.116, 0.119),
			Vector4(3.42, 0.979, 0.108, 0.11)], z, Turbines._enamel)
		k.tail_lamp(Vector3(3.451, 0.979, z), 0.098, 0.098)
		# Long cooling slots and a pair of steel bonnet catches.
		for i in 12:
			var x := -3.293 + i * 0.135
			var s := Profile.sample(RACER, x)
			var a := Vector3(x, 0.965, side * Prow.cheek_width(s, 0.965, false))
			var c := Vector3(x + 0.041, 1.235, side * (s.w + 0.002))
			b.beam(a, c, 0.05, 0.064, INK)
		for x: float in [-3.515, -1.63]:
			var s := Profile.sample(RACER, x)
			b.beam(Vector3(x, 0.697, side * (s.w - 0.03)), Vector3(x, 1.331, side * s.w), 0.056, 0.066, k.metal)
		# Contrasting racing number on an enamelled roundel.
		var disc := PackedVector3Array()
		for j in 40:
			var angle := TAU * j / 40.0
			disc.append(Vector3(0.776 + 0.311 * cos(angle), 0.978 + 0.311 * sin(angle), side * 1.265))
		b.loft(disc, Transform3D(Basis.IDENTITY, Vector3.FORWARD * side * 0.075) * disc, "#b3c9c9")
		Letters.emit(b, "8", Vector3(0.776, 0.781, side * 1.271), Vector3.BACK * side, 0.391, INK, {"depth": 0.009})
	# A padded cockpit cutout sits to starboard beside the faired passenger bay.
	Profile.sweep(b, [Vector4(-0.141, 1.454, 0.09, 0.41), Vector4(0.49, 1.431, 0.089, 0.423),
		Vector4(1.329, 1.551, 0.188, 0.496), Vector4(1.826, 1.622, 0.208, 0.519),
		Vector4(2.276, 1.615, 0.154, 0.518)], -0.652, k.paint, 3.8)
	Profile.sweep(b, [Vector4(1.995, 1.628, 0.235, 0.242), Vector4(2.219, 1.699, 0.305, 0.292),
		Vector4(2.744, 1.608, 0.234, 0.193), Vector4(3.911, 1.28, 0.043, 0.04)], 0.51, k.paint)
	k.pane([Vector3(-0.051, 1.448, 0.053), Vector3(-0.051, 1.448, 1.068),
		Vector3(0.174, 1.768, 0.951), Vector3(0.244, 1.867, 0.754),
		Vector3(0.244, 1.867, 0.259), Vector3(0.174, 1.768, 0.113)], Vector3.RIGHT * 0.014)
	# A short exhaust collector sweeps down behind each exposed engine.
	for side: float in SIDES:
		for i in 3:
			var x := -1.368 + i * 0.166
			var s := Profile.sample(RACER, x)
			var port := Vector3(x, 1.168, side * (s.w - 0.02))
			var elbow := Vector3(x + 0.105, 1.105, side * 0.998)
			k.line([port, port + Vector3(0.018, 0, side * 0.129), elbow,
				Vector3(-0.679, 0.721, side * 1.116)], 0.071, k.metal)
		k.line([Vector3(-0.704, 0.753, side * 1.109), Vector3(-0.428, 0.5, side * 1.263),
			Vector3(-0.181, 0.433, side * 1.273), Vector3(1.966, 0.433, side * 1.273)], 0.116, k.metal)
	var ridge := []
	for i in 39:
		var s := Profile.sample(deck, lerpf(2.257, 4.888, i / 38.0))
		ridge.append(Vector3(s.x, s.y + s.z, 0))
	k.line(ridge, 0.039, SILVER)


# Teardrop grand tourer. The fans face the sky in the crests of the wings.
# The bright ridge runs from the split windscreen across the roof to the keel.
static func _coupe(k) -> void:
	k.finish("#203645", "#577886", "#2d5061")
	k.keel(-4.37)
	k.bonnet(COUPE, false, 0.283, "vertical")
	_well(k, 1.585, 1.611, 0.026)
	var b = k.b
	var deck := [Vector4(2.074, 1.023, 0.59, 1.104), Vector4(2.427, 1.032, 0.657, 1.228),
		Vector4(3.038, 1.063, 0.677, 1.248), Vector4(3.705, 1.039, 0.643, 1.199),
		Vector4(4.493, 0.955, 0.51, 0.912), Vector4(5.085, 0.851, 0.281, 0.545),
		Vector4(5.33, 0.812, 0.127, 0.158)]
	Profile.sweep(b, deck, 0, k.paint, 3.1)
	var roof := [Vector4(0.487, 2.274, 0.055, 1.027), Vector4(0.715, 2.341, 0.094, 1.064),
		Vector4(1.462, 2.389, 0.126, 1.079), Vector4(2.062, 2.354, 0.134, 1.04),
		Vector4(2.46, 2.226, 0.136, 0.953), Vector4(2.592, 2.131, 0.08, 0.885)]
	Profile.sweep(b, roof, 0.0, k.paint, 4.3)
	var hub := Vector3(-2.847, 1.195, 1.36)
	k.fans(hub, 0.862, PI / 2)
	var wings := [Vector4(-3.951, 0.829, 0.141, 0.186), Vector4(-3.812, 0.78, 0.409, 0.442),
		Vector4(-3.448, 0.708, 0.524, 0.581), Vector4(-2.861, 0.603, 0.591, 0.645),
		Vector4(-2.219, 0.581, 0.57, 0.608), Vector4(-1.168, 0.585, 0.363, 0.413),
		Vector4(-0.233, 0.471, 0.216, 0.29), Vector4(0.883, 0.408, 0.146, 0.201),
		Vector4(1.56, 0.477, 0.26, 0.273), Vector4(2.41, 0.701, 0.533, 0.489),
		Vector4(3.258, 0.752, 0.704, 0.616), Vector4(3.94, 0.747, 0.638, 0.574),
		Vector4(4.71, 0.704, 0.363, 0.404), Vector4(5.008, 0.672, 0.212, 0.293)]
	for side: float in SIDES:
		var z := side * hub.z
		Profile.sweep(b, wings, z, Turbines._enamel, 2.67)
		# A shallow platform joins the intake drum to the curved crown.
		Profile.sweep(b, [Vector4(-3.581, 0.992, 0.145, 0.25), Vector4(-3.218, 1.02, 0.162, 0.545),
			Vector4(-2.85, 1.0, 0.185, 0.596), Vector4(-2.37, 0.965, 0.215, 0.504),
			Vector4(-1.64, 0.798, 0.141, 0.218)], z, k.paint, 3.5)
		k.intake(Vector3(hub.x, hub.y, z), 0.862, 1.0, 2.0, PI / 2)
		k.headlight(Vector3(-3.967, 0.889, z), 0.244)
		k.exhaust(Vector3(5.03, 0.68, z), 0.176, 0.257)
		_bead(k, wings, z, 2.67, 0.135, 0.049, SILVER, 0.019, 0.989)
		_bead(k, wings, z, 2.67, -0.035, 0.026, TRIM, 0.041, 0.97)
		# Diminishing rear fins are part of the swept exhaust covers.
		Profile.sweep(b, [Vector4(3.245, 1.278, 0.076, 0.096), Vector4(3.887, 1.306, 0.173, 0.148),
			Vector4(4.353, 1.23, 0.168, 0.141), Vector4(4.814, 1.037, 0.111, 0.115)], z, k.paint)
		k.tail_lamp(Vector3(4.847, 1.034, z), 0.108, 0.11)
		for j in 4:
			var x := -2.046 + 0.207 * j
			var a := Profile.sample(COUPE, x)
			var c := Profile.sample(COUPE, x + 0.156)
			var base := Vector3(x, 0.995, side * Prow.cheek_width(a, 0.995, false))
			var tip := Vector3(c.x, c.z - 0.053, side * c.w)
			b.beam(base, tip, 0.038, 0.091, INK)
			var offset := Vector3(0.042, 0, 0.014 * side)
			b.beam(base + offset, tip + offset, 0.025, 0.019, SILVER)
		_coupe_glass(k, side)
		b.beam(Vector3(1.547, 1.375, 1.251 * side), Vector3(1.804, 1.382, 1.257 * side), 0.047, 0.035, SILVER)
	var crest := [Vector3(-0.158, 1.68, 0), Vector3(0.507, 2.333, 0)]
	for i in 37:
		var s := Profile.sample(roof, lerpf(0.535, 2.587, i / 36.0))
		crest.append(Vector3(s.x, s.y + s.z + 0.012, 0))
	for i in 43:
		var s := Profile.sample(deck, lerpf(3.665, 5.326, i / 42.0))
		crest.append(Vector3(s.x, s.y + s.z + 0.012, 0))
	k.line(crest, 0.051, SILVER)


static func _coupe_glass(k, side: float) -> void:
	var b = k.b
	var foot := Vector3(-0.116, 1.555, 1.133 * side)
	var head := Vector3(0.518, 2.271, 1.008 * side)
	var rear := Vector3(3.741, 1.526, 0.981 * side)
	var crown := Vector3(2.528, 2.163, 0.888 * side)
	k.pane([Vector3(-0.158, 1.642, 0), foot, head, Vector3(0.505, 2.295, 0)], Vector3.RIGHT * 0.016)
	k.pane([Vector3(3.716, 1.615, 0), rear, crown, Vector3(2.509, 2.206, 0)], Vector3.LEFT * 0.013)
	var outline := [foot, head, Vector3(0.926, 2.295, 1.041 * side),
		Vector3(1.662, 2.305, 1.037 * side), Vector3(1.984, 2.23, 0.99 * side),
		Vector3(2.172, 2.039, 1.031 * side), Vector3(2.204, 1.582, 1.104 * side)]
	k.pane(outline, Vector3.FORWARD * side * 0.016)
	var pillar := PackedVector3Array([outline[3], outline[4], outline[5], outline[6],
		Vector3(2.68, 1.531, 1.135 * side), rear, crown, Vector3(2.235, 2.307, 0.951 * side)])
	b.loft(pillar, Transform3D(Basis.IDENTITY, Vector3.FORWARD * side * 0.193) * pillar, k.paint)
	# Roll the windshield base into the hood, bridging the rounded shoulders.
	Profile.sweep(b, [Vector4(-0.23, 1.467, 0.137, 0.111), Vector4(-0.098, 1.464, 0.124, 0.166),
		Vector4(0.245, 1.449, 0.111, 0.122)], side * 1.052, k.paint, 3.0)
