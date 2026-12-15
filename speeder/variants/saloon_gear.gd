extends RefCounted
## Motte carries four independent pods on running boards. Orion has continuous
## wing tanks from the recessed oval intakes to paired letterbox exhausts.
const Profile = preload("res://speeder/variants/profile.gd")
const DEEP := Color("#0d1d27")
const SILVER := Color("#acc5c8")
const SIDES := [-1.0, 1.0]

# Pod stations hold X, height, vertical radius and half-width.
const FORE := [
	Vector4(-2.01, 0.461, 0.436, 0.436), Vector4(-1.82, 0.467, 0.546, 0.536),
	Vector4(-1.48, 0.487, 0.622, 0.592), Vector4(-1.12, 0.483, 0.592, 0.566),
	Vector4(-0.74, 0.437, 0.384, 0.421), Vector4(-0.46, 0.316, 0.141, 0.183)]
const AFT := [
	Vector4(1.42, 0.416, 0.127, 0.148), Vector4(1.68, 0.449, 0.408, 0.395),
	Vector4(2.011, 0.468, 0.596, 0.552), Vector4(2.397, 0.476, 0.638, 0.602),
	Vector4(2.782, 0.472, 0.575, 0.561), Vector4(3.164, 0.455, 0.347, 0.363)]
# Visors run up over the pod, with a bright turned lip. Each station gives
# X, crown, inner and outer Z. The low ends meet the running board.
const FORE_CAP := [
	Vector4(-2.136, 0.973, 0.672, 1.835), Vector4(-1.836, 1.109, 0.564, 1.967),
	Vector4(-1.453, 1.174, 0.581, 2.013), Vector4(-1.049, 1.123, 0.672, 1.979),
	Vector4(-0.734, 0.953, 0.796, 1.883), Vector4(-0.504, 0.663, 0.936, 1.766),
	Vector4(-0.333, 0.413, 0.964, 1.622)]
const AFT_CAP := [
	Vector4(1.27, 0.413, 0.991, 1.621), Vector4(1.461, 0.621, 0.974, 1.745),
	Vector4(1.723, 0.918, 0.983, 1.887), Vector4(2.084, 1.129, 1.008, 1.989),
	Vector4(2.457, 1.178, 1.005, 2.018), Vector4(2.847, 1.105, 0.977, 1.987),
	Vector4(3.206, 0.898, 0.977, 1.83)]
const PONTOON := [
	Vector4(-2.672, 0.516, 0.396, 0.489), Vector4(-2.457, 0.535, 0.56, 0.616),
	Vector4(-1.841, 0.591, 0.759, 0.679), Vector4(-1.189, 0.597, 0.692, 0.663),
	Vector4(-0.463, 0.514, 0.545, 0.566), Vector4(0.214, 0.424, 0.364, 0.41),
	Vector4(1.102, 0.398, 0.329, 0.351), Vector4(1.812, 0.489, 0.443, 0.471),
	Vector4(2.487, 0.575, 0.671, 0.612), Vector4(3.476, 0.634, 0.807, 0.679),
	Vector4(4.576, 0.625, 0.781, 0.66), Vector4(5.411, 0.606, 0.594, 0.574),
	Vector4(5.864, 0.545, 0.381, 0.46), Vector4(6.042, 0.512, 0.217, 0.345)]


static func motte(k) -> void:
	k.keel(-2.45)
	k.fans(Vector3(-2.061, 0.461, 1.416), 0.78)
	for side: float in SIDES:
		var z := side * 1.416
		k.intake(Vector3(-2.061, 0.461, z), 0.78)
		_shell(k.b, FORE, z, 2.0, _lacquer)
		_shell(k.b, AFT, z, 2.0, _lacquer)
		k.exhaust(Vector3(3.225, 0.455, z), 0.326, 0.349)
		# Stepped bright bands and a long spear echo the two lamps on the boot.
		for section: Array in [FORE, AFT]:
			var front := section == FORE
			var x := -1.757 if front else 2.832
			var ridge: Array = []
			for dx: float in [-0.033, -0.024, 0.019, 0.029]:
				var s := Profile.sample(section, x + dx)
				var lift := 0.022 if absf(dx) < 0.026 else 0.006
				ridge.append(Vector4(s.x, s.y, s.z + lift, s.w + lift))
			_shell(k.b, ridge, z, 2.0, k.metal)
			_spear(k, section, z, 2.0, -1.786 if front else 1.714,
				-0.739 if front else 2.86, 0.024, 0.042)
		_visor(k, side, FORE_CAP, true)
		_visor(k, side, AFT_CAP, false)
		# Keep the middle of the entry open above a low double-edged step.
		var step := [Vector4(-0.673, 0.333, 0.067, 0.224),
			Vector4(-0.303, 0.326, 0.081, 0.347), Vector4(1.197, 0.326, 0.081, 0.347),
			Vector4(1.641, 0.331, 0.065, 0.257)]
		Profile.sweep(k.b, step, side * 1.287, _lacquer, 4.5)
		var bead: Array = []
		for i in 17:
			var x := lerpf(-0.343, 1.283, i / 16.0)
			bead.append(Profile.cheek(step, x, 0.363, side * 1.287, 4.5))
		k.line(bead, 0.032, SILVER)
		k.b.beam(Vector3(-1.742, 1.035, side * 1.179), Vector3(-1.742, 1.299, side * 1.179),
			0.117, 0.131, k.metal)
		k.headlight(Vector3(-1.901, 1.358, side * 1.179), 0.222)


static func _visor(k, side: float, curve: Array, front: bool) -> void:
	var last := PackedVector3Array()
	var piping: Array = []
	for i in 37:
		var s := Profile.sample(curve, lerpf(curve[0].x, curve[-1].x, i / 36.0))
		var ring := PackedVector3Array()
		var height := smoothstep(0.32, 0.926, s.y)
		for j in 17:
			var u := j / 16.0
			var y := s.y - height * (0.25 * pow(absf(u - 0.508) * 1.89, 2.6))
			ring.append(Vector3(s.x, y, side * lerpf(s.z, s.w, u)))
		piping.append(ring[-1] - Vector3.UP * 0.036)
		for j in range(16, -1, -1):
			ring.append(ring[j] - Vector3.UP * 0.077)
		if i == 0:
			k.b.poly(ring, DEEP, Vector3.LEFT)
		else:
			k.b.loft(last, ring, _cap_paint.bind(k, front), false)
		last = ring
	k.b.poly(last, DEEP, Vector3.RIGHT)
	k.line(piping, 0.033, SILVER)


static func _cap_paint(p: Vector3, n: Vector3, k, front: bool) -> Color:
	# Paint the transverse highlight continuously over the loft seams.
	if n.y < -0.02:
		return DEEP
	var s := Profile.sample(FORE_CAP if front else AFT_CAP, p.x)
	var u := inverse_lerp(s.z, s.w, absf(p.z))
	var sky := 1.0 - smoothstep(0.0, 0.275, absf(u - 0.80))
	var base: Color = k.paint(p, Vector3.UP).lerp(SILVER, 0.54 * sky)
	if not front:
		return base
	var distance := Vector2(p.x + 1.89, absf(p.z) - 1.179).length()
	return base.lerp(Color("#daa86d"), maxf(n.y, 0.0) * 0.42 * (1.0 - smoothstep(0.05, 0.42, distance)))


static func orion(k) -> void:
	k.keel(-3.45)
	k.fans(Vector3(-2.718, 0.516, 1.349), 0.71)
	for side: float in SIDES:
		var z := side * 1.349
		k.intake(Vector3(-2.718, 0.516, z), 0.71, 1.236, 2.8)
		_shell(k.b, PONTOON, z, 2.8, _pontoon_paint)
		# A projecting brow shades the recessed opening. Its lower edge stays
		# above the fan at every angle, with a second cooling slot in the lip.
		Profile.sweep(k.b, [Vector4(-2.938, 1.011, 0.076, 0.377),
			Vector4(-2.81, 1.034, 0.119, 0.508), Vector4(-2.41, 1.057, 0.22, 0.585),
			Vector4(-1.952, 1.079, 0.302, 0.597), Vector4(-1.368, 1.05, 0.272, 0.497),
			Vector4(-0.947, 0.969, 0.201, 0.347)], z, _brow_paint.bind(k), 3.2)
		Profile.sweep(k.b, [Vector4(-2.945, 1.012, 0.033, 0.317),
			Vector4(-2.93, 1.012, 0.039, 0.324)], z, DEEP, 3.0)
		k.b.beam(Vector3(-2.949, 1.012, z - 0.321), Vector3(-2.949, 1.012, z + 0.321),
			0.017, 0.014, SILVER)
		k.headlight(Vector3(-2.589, 1.43, z), 0.204)
		k.exhaust(Vector3(6.095, 0.512, z), 0.192, 0.349)
		_spear(k, PONTOON, z, 2.8, -2.482, 5.812, 0.194, 0.027)
		_spear(k, PONTOON, z, 2.8, 2.487, 5.636, -0.015, 0.016)
		# The shoulders carry the ram air ducts into swept trailing fins.
		Profile.sweep(k.b, [Vector4(4.089, 1.357, 0.094, 0.048),
			Vector4(4.653, 1.42, 0.282, 0.069), Vector4(5.125, 1.353, 0.315, 0.082),
			Vector4(5.638, 1.139, 0.318, 0.064), Vector4(5.938, 0.854, 0.193, 0.038)],
			z, _fin_paint, 2.7)


static func _brow_paint(p: Vector3, n: Vector3, k) -> Color:
	var base: Color = k.paint(p, n)
	var distance := Vector2(p.x + 2.589, absf(p.z) - 1.349).length()
	return base.lerp(Color("#dda86b"), maxf(n.y, 0.0) * 0.47 * (1.0 - smoothstep(0.035, 0.49, distance)))


static func _fin_paint(p: Vector3, n: Vector3) -> Color:
	var c := Color("#385463").lerp(Color("#92b0bc"), smoothstep(1.14, 1.75, p.y))
	return c.lerp(DEEP, maxf(-n.y, 0.0))


static func _pontoon_paint(p: Vector3, n: Vector3) -> Color:
	var lift := smoothstep(-0.16, 1.33, p.y)
	var c := Color("#132832").lerp(Color("#547787"), lift)
	c = c.lerp(Color("#95afbc"), 0.48 * (1.0 - smoothstep(0.0, 0.28, absf(n.y - 0.57))))
	return c.lerp(DEEP, maxf(-n.y, 0.0) * 0.81)


static func _lacquer(p: Vector3, n: Vector3) -> Color:
	var c := DEEP.lerp(Color("#426275"), smoothstep(-0.09, 1.073, p.y))
	return c.lerp(Color("#89a5ac"), 0.34 * (1.0 - smoothstep(0.0, 0.30, absf(n.y - 0.335))))


# Clip the inner cheeks to the side of the footwell. The ends round out to
# the full superellipse ahead of the firewall and behind the last seat.
static func _shell(b, curve: Array, z: float, power: float, shade) -> void:
	var last := PackedVector3Array()
	var count := (curve.size() - 1) * 9
	for i in count + 1:
		var x := lerpf(curve[0].x, curve[-1].x, float(i) / count)
		var s := Profile.sample(curve, x)
		var limit := 1.048 * smoothstep(-0.55, -0.114, x) * (1.0 - smoothstep(4.397, 4.924, x))
		var ring := PackedVector3Array()
		for j in 40:
			var a := TAU * j / 40.0
			var h := signf(sin(a)) * pow(absf(sin(a)), 2.0 / power)
			var w := signf(cos(a)) * pow(absf(cos(a)), 2.0 / power)
			var width := maxf(limit, absf(z) + s.w * w)
			ring.append(Vector3(s.x, s.y + s.z * h, signf(z) * width))
		if i == 0:
			b.poly(ring, shade, Vector3.LEFT)
		else:
			b.loft(last, ring, shade, false)
		last = ring
	b.poly(last, shade, Vector3.RIGHT)


# Thin bright spears follow the same section and taper to a point.
static func _spear(k, curve: Array, z: float, power: float, start: float,
		end: float, lift: float, thickness: float) -> void:
	var last := PackedVector3Array()
	for i in 49:
		var t := i / 48.0
		var s := Profile.sample(curve, lerpf(start, end, t))
		var y := s.y + s.z * (lift + 0.088 * t)
		var p := Profile.cheek(curve, s.x, y, z, power)
		var r := thickness * (1.0 - 0.92 * smoothstep(0.41, 1.0, t))
		var dz := Vector3.BACK * signf(z) * 0.019
		var ring := PackedVector3Array([p - dz - Vector3.UP * r, p + dz - Vector3.UP * r * 0.33,
			p + dz + Vector3.UP * r * 0.33, p - dz + Vector3.UP * r])
		if i == 0:
			k.b.poly(ring, SILVER, Vector3.LEFT)
		else:
			k.b.loft(last, ring, k.metal, false)
		last = ring
	k.b.poly(last, SILVER, Vector3.RIGHT)
