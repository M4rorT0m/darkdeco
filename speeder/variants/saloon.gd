extends RefCounted
## Three enclosed coach bodies. X runs from the radiator to the tail.
## Keep the driver's seat at the common anchor, including in the little two-seater.
const Gear = preload("res://speeder/variants/saloon_gear.gd")
const Profile = preload("res://speeder/variants/profile.gd")
const Model = preload("res://speeder/model.gd")
const Prow = preload("res://speeder/variants/prow.gd")
const Tourer = preload("res://speeder/variants/tourer.gd")
const INK := Color("#101d26")
const CLOTH := Color("#223b47")
const SILVER := Color("#aac3c5")
const STEEL := Color("#587883")
const SIDES := [-1.0, 1.0]
const BELT := 1.50
const WALL_Z := 1.13
const MOTTE := [
	Vector4(-2.20, 1.245, 1.03, 0.51), Vector4(-1.88, 1.400, 1.18, 0.62),
	Vector4(-1.10, 1.578, 1.344, 0.795), Vector4(-0.49, 1.615, 1.399, 1.05),
	Vector4(-0.12, 1.614, 1.486, 1.20)]
const REGENT := [
	Vector4(-4.43, 1.78, 1.598, 0.635), Vector4(-4.07, 1.79, 1.606, 0.65),
	Vector4(-2.38, 1.8, 1.608, 0.738), Vector4(-1.16, 1.78, 1.60, 0.87),
	Vector4(-0.58, 1.766, 1.598, 1.041), Vector4(-0.12, 1.75, 1.58, 1.223)]
const ORION := [
	Vector4(-3.20, 1.417, 1.15, 0.645), Vector4(-2.88, 1.529, 1.208, 0.73),
	Vector4(-2.10, 1.627, 1.292, 0.872), Vector4(-0.95, 1.682, 1.417, 1.035),
	Vector4(-0.12, 1.66, 1.526, 1.218)]


static func build(k, id: String) -> void:
	match id:
		"motte": _motte(k)
		"regent": _regent(k)
		"orion": _orion(k)


# Both sides use a lightly crowned wall. Trace the door reveals directly onto
# its changing section so even the bottom corners stay seated on the sill.
static func _tub(k, end: float, waist: float, long_body: bool) -> Array:
	var wall := [
		Vector4(-0.18, 0.965, 0.59, 0.084), Vector4(0.10, 0.97, waist - 0.97, 0.123),
		Vector4(1.11, 0.96, waist - 0.96, 0.145),
		Vector4(end - 0.28, 0.96, waist - 0.96, 0.141),
		Vector4(end, 0.97, waist - 0.97, 0.108)]
	var b = k.b
	# Close the cowl above the glovebox and below the glass.
	Profile.sweep(b, [Vector4(-0.20, 1.429, 0.143, 1.13),
		Vector4(-0.09, 1.427, waist - 1.418, 1.185),
		Vector4(0.08, 1.440, waist - 1.44, 1.15), Vector4(0.26, 1.453, 0.042, 0.93)],
		0.0, k.paint, 6.0)
	if long_body:
		Profile.sweep(b, [Vector4(1.97, 0.355, 0.12, 1.21),
			Vector4(3.21, 0.355, 0.121, 1.22), Vector4(end, 0.365, 0.115, 1.19)],
			0.0, INK, 5.0)
		b.box(Vector3(2.13, 0.386, -1.02), Vector3(end, 0.46, 1.02), INK)
		Tourer._rear_bench(b)
	for side: float in SIDES:
		Profile.sweep(b, wall, side * WALL_Z, k.paint, 4.0)
		var belt: Array = []
		for i in 33:
			var x := lerpf(-0.117, end, i / 32.0)
			belt.append(Profile.cheek(wall, x, waist - 0.097, side * WALL_Z, 4.0))
		k.line(belt, 0.031, k.metal)
	return wall


static func _door(k, wall: Array, side: float, start: float, end: float,
		low: float, high: float, reverse := false) -> void:
	var shape := [Vector2(start, high), Vector2(start + 0.035, low + 0.15),
		Vector2(start + 0.078, low + 0.053), Vector2(start + 0.195, low),
		Vector2(end - 0.36, low), Vector2(end - 0.22, low + 0.038),
		Vector2(end - 0.10, low + 0.158), Vector2(end, high)]
	var line: Array = []
	for i in shape.size() - 1:
		for j in 6:
			var p: Vector2 = shape[i].lerp(shape[i + 1], j / 6.0)
			line.append(Profile.cheek(wall, p.x, p.y, side * WALL_Z, 4.0))
	line.append(Profile.cheek(wall, end, high, side * WALL_Z, 4.0))
	k.line(line, 0.018, "#1c343f")
	var x := start + 0.26 if reverse else end - 0.276
	var p := Profile.cheek(wall, x, high - 0.17, side * WALL_Z, 4.0)
	k.b.beam(p - Vector3.RIGHT * 0.14, p + Vector3.RIGHT * 0.14, 0.045, 0.064, INK)
	p.z += side * 0.031
	k.b.beam(p - Vector3.RIGHT * 0.112, p + Vector3.RIGHT * 0.112, 0.038, 0.032, SILVER)


# A glasshouse is four sloping walls with real openings. Each aperture has
# a painted outside, a dark lining and a return around its bevelled corners.
static func _window(k, wall: Array, depth: Vector3, shade, margins: Vector4,
		bevel := 0.08, split := false) -> void:
	var b = k.b
	var corners: Array[Vector3] = []
	for uv: Vector2 in [Vector2(margins.x, margins.y), Vector2(1.0 - margins.z, margins.y),
			Vector2(1.0 - margins.z, 1.0 - margins.w), Vector2(margins.x, 1.0 - margins.w)]:
		var low: Vector3 = wall[0].lerp(wall[1], uv.x)
		var high: Vector3 = wall[3].lerp(wall[2], uv.x)
		corners.append(low.lerp(high, uv.y))
	var normal: Vector3 = (wall[1] - wall[0]).cross(wall[3] - wall[0]).normalized()
	if normal.dot(depth) > 0.0:
		normal = -normal
	var glass: Array = []
	for i in 4:
		var j := (i + 1) % 4
		var a: Vector3 = wall[i]
		var c: Vector3 = wall[j]
		var u := corners[i].lerp(corners[i - 1], bevel)
		var v := corners[i].lerp(corners[j], bevel)
		var w := corners[j].lerp(corners[i], bevel)
		glass.append(u + depth * 0.35)
		glass.append(v + depth * 0.35)
		b.tri(a, u, v, shade, normal)
		b.tri(a + depth, u + depth, v + depth, CLOTH, -normal)
		b.quad(a, c, w, v, shade, normal)
		b.quad(a + depth, c + depth, w + depth, v + depth, CLOTH, -normal)
		var rim := (a - c).cross(normal).normalized()
		if rim.dot(a - v) < 0:
			rim = -rim
		b.quad(a, c, c + depth, a + depth, shade, rim)
		b.quad(v, w, w + depth, v + depth, INK, -rim)
		b.quad(u, v, v + depth, u + depth, INK, ((u + v) * 0.5 - a).normalized())
	k.pane(glass, depth * 0.22, 0.023, "#769aa4")
	if split:
		var bottom := corners[0].lerp(corners[1], 0.5)
		var top := corners[3].lerp(corners[2], 0.5)
		b.beam(bottom, top, 0.056, 0.052, shade)
		b.beam(bottom - depth * 0.48, top - depth * 0.48, 0.018, 0.018, SILVER)


# Sides, screen and backlight all meet the same inward-sloping pillars.
static func _pillar(x: float, y: float, side: float) -> Vector3:
	return Vector3(x, y, side * (1.154 - (y - BELT) * 0.153))


static func _end_glass(k, foot: float, head: float, height: float,
		rear: bool, shade, margins: Vector4, split := false) -> void:
	var wall := [_pillar(foot, BELT, -1), _pillar(foot, BELT, 1),
		_pillar(head, height, 1), _pillar(head, height, -1)]
	_window(k, wall, Vector3.LEFT * 0.057 if rear else Vector3.RIGHT * 0.057,
		shade, margins, 0.09, split)


static func _side_glass(k, side: float, front: Vector2, rear: Vector2,
		height: float, shade, margins: Vector4, bevel := 0.08) -> void:
	var wall := [_pillar(front.x, BELT, side), _pillar(rear.x, BELT, side),
		_pillar(rear.y, height, side), _pillar(front.y, height, side)]
	_window(k, wall, Vector3.FORWARD * side * 0.059, shade, margins, bevel)


static func _motte(k) -> void:
	k.finish("#36555a", "#87acaa", "#557a82")
	Gear.motte(k)
	k.bonnet(MOTTE, false, 0.29, "vertical")
	var b = k.b
	var wall := _tub(k, 2.811, 1.592, false)
	Profile.sweep(b, [Vector4(2.10, 0.95, 0.575, 1.156),
		Vector4(2.41, 0.96, 0.632, 1.235), Vector4(2.75, 0.96, 0.642, 1.247),
		Vector4(2.99, 0.961, 0.659, 1.259), Vector4(3.25, 0.94, 0.522, 1.067),
		Vector4(3.395, 0.90, 0.378, 0.82), Vector4(3.442, 0.88, 0.29, 0.556)],
		0.0, k.paint, 5.55)
	# Short arched roof with a dark insert and the rolled edge of the canvas.
	_end_glass(k, -0.07, 0.355, 2.355, false, k.paint, Vector4(0.063, 0.165, 0.063, 0.072))
	_end_glass(k, 2.95, 2.352, 2.355, true, k.paint, Vector4(0.20, 0.22, 0.20, 0.154), true)
	Profile.sweep(b, [Vector4(0.265, 2.341, 0.047, 1.037),
		Vector4(0.43, 2.384, 0.074, 1.076), Vector4(0.965, 2.43, 0.13, 1.067),
		Vector4(1.64, 2.443, 0.134, 1.062), Vector4(2.12, 2.41, 0.115, 1.06),
		Vector4(2.41, 2.34, 0.064, 1.022)], 0.0, k.paint, 4.1)
	Profile.sweep(b, [Vector4(0.46, 2.443, 0.038, 0.76), Vector4(0.85, 2.52, 0.064, 0.796),
		Vector4(1.48, 2.554, 0.058, 0.803), Vector4(2.045, 2.503, 0.055, 0.785),
		Vector4(2.26, 2.422, 0.05, 0.75)], 0.0, CLOTH, 5.0)
	for side: float in SIDES:
		_side_glass(k, side, Vector2(-0.07, 0.355), Vector2(1.933, 1.882),
			2.355, k.paint, Vector4(0.056, 0.148, 0.042, 0.08), 0.084)
		_side_glass(k, side, Vector2(1.933, 1.882), Vector2(2.95, 2.352),
			2.355, k.paint, Vector4(0.058, 0.148, 0.22, 0.15), 0.226)
		_door(k, wall, side, 0.065, 1.93, 0.60, 1.54)
		# Three gills flare with the nose. Derive their depths from the bonnet.
		for i in 3:
			var gill: Array = []
			for j in 13:
				var station := Profile.sample(MOTTE, lerpf(-1.67 + 0.115 * i, -0.49, j / 12.0))
				var y := station.z - 0.073 - i * 0.098
				gill.append(Vector3(station.x, y, side * (Prow.cheek_width(station, y, false) + 0.004)))
			k.line(gill, 0.039, INK)
		k.line([Vector3(0.305, 2.34, side * 1.042), Vector3(1.5, 2.365, side * 1.058),
			Vector3(2.38, 2.34, side * 1.03)], 0.029, SILVER)
		# Peaked lamp cups, above the ends of the two short rear housings.
		var z := side * 0.796
		Profile.sweep(b, [Vector4(3.075, 1.174, 0.062, 0.078),
			Vector4(3.265, 1.094, 0.166, 0.161), Vector4(3.434, 1.00, 0.153, 0.144)],
			z, CLOTH)
		k.tail_lamp(Vector3(3.481, 1.00, z), 0.124, 0.123)
		k.line([Vector3(3.22, 0.594, side * 1.0), Vector3(3.443, 0.596, side * 0.65),
			Vector3(3.495, 0.60, 0.0)], 0.071, k.metal)
	# Small oval escutcheon and winged handle at the boot catch.
	Model._pod(b, [Vector4(3.426, 0.98, 0.093, 0.127), Vector4(3.461, 0.98, 0.079, 0.113)], 0.0, k.metal)
	Model._pod(b, [Vector4(3.455, 0.98, 0.059, 0.091), Vector4(3.47, 0.98, 0.05, 0.086)], 0.0, CLOTH)
	for side: float in SIDES:
		b.beam(Vector3(3.481, 0.98, 0), Vector3(3.451, 1.027, side * 0.336), 0.04, 0.036, SILVER)


static func _regent(k) -> void:
	k.finish("#122a33", "#416572", "#2c4a59")
	k.running_gear(-4.70, 5.84, true, 0.235, 1.07, 1.465)
	k.bonnet(REGENT, true, 0.025, "vertical")
	var b = k.b
	var wall := _tub(k, 4.85, 1.639, true)
	# The chauffeur sits in the open behind a tall, freestanding split screen.
	var foot := Vector3(-0.066, 1.734, 0.0)
	var top := Vector3(0.103, 2.384, 0.0)
	var lower := Vector3.BACK * 1.129
	var upper := Vector3.BACK * 1.064
	k.pane([foot - lower, foot + lower, top + upper, top - upper], Vector3.RIGHT * 0.015, 0.041)
	b.beam(foot, top, 0.026, 0.026, SILVER)
	Profile.sweep(b, [Vector4(-0.181, 1.604, 0.13, 1.154),
		Vector4(-0.075, 1.622, 0.126, 1.18), Vector4(0.05, 1.565, 0.105, 1.169),
		Vector4(0.217, 1.48, 0.036, 1.059)], 0.0, k.paint, 6.0)
	# A glazed partition separates the high passenger compartment.
	b.box(Vector3(2.17, 0.46, -1.11), Vector3(2.236, 1.561, 1.11), CLOTH)
	_end_glass(k, 2.188, 2.126, 2.64, false, k.paint, Vector4(0.116, 0.198, 0.116, 0.115), true)
	_end_glass(k, 4.96, 4.768, 2.64, true, k.paint, Vector4(0.17, 0.332, 0.17, 0.189))
	# Projecting visor with a rolled edge and a stepped upholstered crown.
	Profile.sweep(b, [Vector4(1.812, 2.613, 0.025, 0.907),
		Vector4(2.017, 2.638, 0.073, 1.128), Vector4(2.374, 2.682, 0.123, 1.157),
		Vector4(4.327, 2.69, 0.127, 1.153), Vector4(4.74, 2.654, 0.096, 1.119),
		Vector4(4.93, 2.612, 0.039, 1.016)], 0.0, _lacquer, 5.0)
	# Raised luggage case behind the cabin, carried by a lower rounded apron.
	Profile.sweep(b, [Vector4(4.38, 0.982, 0.61, 1.174),
		Vector4(4.82, 0.983, 0.66, 1.239), Vector4(5.054, 0.935, 0.598, 1.168),
		Vector4(5.453, 0.735, 0.386, 1.06), Vector4(5.77, 0.677, 0.235, 0.792)],
		0.0, k.paint, 5.0)
	Profile.sweep(b, [Vector4(4.875, 1.265, 0.526, 0.90),
		Vector4(5.022, 1.29, 0.555, 0.959), Vector4(5.498, 1.285, 0.554, 0.959),
		Vector4(5.626, 1.262, 0.491, 0.911)], 0.0, _lacquer, 7.0)
	# Swept winged crest above the radiator; the two leaves meet on its spine.
	for side: float in SIDES:
		b.loft(PackedVector3Array([Vector3(-4.34, 1.78, 0), Vector3(-4.45, 1.914, 0),
			Vector3(-4.03, 1.925, side * 0.26)]),
			PackedVector3Array([Vector3(-4.34, 1.755, 0), Vector3(-4.45, 1.889, 0),
			Vector3(-4.03, 1.90, side * 0.26)]), k.metal)
		_side_glass(k, side, Vector2(2.188, 2.126), Vector2(3.876, 3.876),
			2.64, k.paint, Vector4(0.078, 0.166, 0.052, 0.097))
		_side_glass(k, side, Vector2(3.876, 3.876), Vector2(4.96, 4.768),
			2.64, k.paint, Vector4(0.085, 0.166, 0.253, 0.097), 0.154)
		_door(k, wall, side, 0.18, 1.995, 0.59, 1.559)
		_door(k, wall, side, 2.232, 3.88, 0.748, 1.559, true)
		k.line([Vector3(1.94, 2.60, side * 1.087), Vector3(2.318, 2.608, side * 1.152),
			Vector3(4.39, 2.604, side * 1.154), Vector3(4.868, 2.602, side * 1.077)], 0.039, SILVER)
		b.beam(foot + lower * side, Vector3(0.05, 1.563, side * 1.185), 0.07, 0.07, k.metal)
		# Peaked mirrors on little outriggers sit above the waist moulding.
		var socket := Vector3(-0.02, 1.859, side * 1.111)
		var mirror := Vector3(-0.165, 1.934, side * 1.351)
		b.beam(socket, mirror, 0.025, 0.025, k.metal)
		Model._pod(b, [Vector4(mirror.x - 0.055, mirror.y, 0.068, 0.076),
			Vector4(mirror.x, mirror.y, 0.091, 0.101)], mirror.z, k.metal)
		Model._pod(b, [Vector4(mirror.x, mirror.y, 0.081, 0.091),
			Vector4(mirror.x + 0.009, mirror.y, 0.081, 0.091)], mirror.z, "#749198")
		# Two banks of long fluted bonnet shutters leave room for a catch.
		for i in 12:
			var x := -3.64 + i * 0.167 + (0.214 if i >= 6 else 0.0)
			var s := Profile.sample(REGENT, x)
			var a := Vector3(x, 1.277 - smoothstep(-3.64, -1.7, x) * 0.208, side * (s.w - 0.002))
			var c := Vector3(x + 0.034, s.z - 0.072, side * (s.w + 0.005))
			b.beam(a, c, 0.046, 0.097, INK)
			var offset := Vector3(-0.035, 0.0, side * 0.024)
			b.beam(a + offset, c + offset, 0.024, 0.025, SILVER)
		var catch_z := side * Profile.sample(REGENT, -2.612).w
		b.beam(Vector3(-2.611, 1.19, catch_z), Vector3(-2.611, 1.485, catch_z), 0.051, 0.062, k.metal)
		b.beam(Vector3(-2.68, 1.471, catch_z), Vector3(-2.542, 1.471, catch_z), 0.076, 0.04, SILVER)
		var z := side * 0.618
		k.line([Vector3(4.942, 1.802, z), Vector3(5.081, 1.84, z),
			Vector3(5.471, 1.839, z), Vector3(5.631, 1.751, z), Vector3(5.631, 0.808, z)],
			0.062, k.metal)
		b.beam(Vector3(5.651, 1.194, z), Vector3(5.651, 1.323, z), 0.06, 0.111, SILVER)
		# Upright coach lamps bookend the luggage rack.
		Profile.sweep(b, [Vector4(5.027, 1.227, 0.069, 0.085),
			Vector4(5.371, 1.116, 0.228, 0.147), Vector4(5.622, 1.004, 0.244, 0.139)],
			side * 1.194, _lacquer, 3.2)
		k.tail_lamp(Vector3(5.682, 1.004, side * 1.194), 0.208, 0.109)
		k.line([Vector3(5.49, 0.547, side * 1.087), Vector3(5.811, 0.578, side * 0.801),
			Vector3(5.854, 0.587, 0.0)], 0.076, k.metal)
	b.beam(Vector3(5.647, 1.488, -0.216), Vector3(5.647, 1.488, 0.216), 0.049, 0.067, SILVER)


static func _lacquer(p: Vector3, n: Vector3) -> Color:
	var c := INK.lerp(Color("#365260"), smoothstep(0.36, 1.79, p.y))
	return c.lerp(Color("#152b37"), absf(n.y) * 0.76)


static func _orion(k) -> void:
	k.finish("#2c4b60", "#819cac", "#4b687c")
	Gear.orion(k)
	k.bonnet(ORION, false, 0.20, "horizontal")
	var b = k.b
	var wall := _tub(k, 4.513, 1.606, true)
	# The third lamp is bedded into the centre of the domed bonnet.
	Model._pod(b, [Vector4(-3.345, 1.337, 0.195, 0.195),
		Vector4(-3.170, 1.341, 0.213, 0.213), Vector4(-2.732, 1.401, 0.136, 0.143)],
		0.0, k.paint)
	Model._pod(b, [Vector4(-3.385, 1.337, 0.188, 0.188),
		Vector4(-3.354, 1.337, 0.215, 0.215), Vector4(-3.307, 1.337, 0.21, 0.21)],
		0.0, k.metal)
	Model._pod(b, [Vector4(-3.43, 1.337, 0.071, 0.071),
		Vector4(-3.417, 1.337, 0.133, 0.133), Vector4(-3.38, 1.337, 0.173, 0.173)],
		0.0, _lens)
	_end_glass(k, -0.09, 0.698, 2.332, false, k.paint, Vector4(0.053, 0.199, 0.053, 0.07), true)
	_end_glass(k, 4.721, 3.262, 2.332, true, k.paint, Vector4(0.173, 0.171, 0.173, 0.113), true)
	Profile.sweep(b, [Vector4(0.566, 2.283, 0.047, 1.011),
		Vector4(0.832, 2.354, 0.085, 1.07), Vector4(1.524, 2.403, 0.12, 1.085),
		Vector4(2.454, 2.402, 0.124, 1.081), Vector4(3.156, 2.359, 0.085, 1.074),
		Vector4(3.482, 2.281, 0.041, 1.01)], 0.0, k.paint, 4.0)
	Profile.sweep(b, [Vector4(4.35, 0.967, 0.636, 1.208),
		Vector4(4.641, 0.963, 0.631, 1.264), Vector4(5.213, 0.948, 0.53, 1.12),
		Vector4(5.786, 0.858, 0.376, 0.835), Vector4(6.018, 0.797, 0.254, 0.525)],
		0.0, k.paint, 3.6)
	# The thin centre fin divides the backlight and rises above the long tail.
	var fin := [Vector4(2.677, 2.395, 0.069, 0.037), Vector4(3.112, 2.345, 0.144, 0.058),
		Vector4(3.938, 2.088, 0.307, 0.078), Vector4(4.716, 1.785, 0.392, 0.089),
		Vector4(5.268, 1.573, 0.331, 0.092), Vector4(5.736, 1.302, 0.235, 0.072),
		Vector4(5.98, 1.011, 0.089, 0.036)]
	Profile.sweep(b, fin, 0.0, _fin_paint, 2.6)
	var edge: Array = []
	for i in 41:
		var s := Profile.sample(fin, lerpf(fin[0].x, fin[-1].x, i / 40.0))
		edge.append(Vector3(s.x, s.y + s.z, 0))
	k.line(edge, 0.033, SILVER)
	for side: float in SIDES:
		_side_glass(k, side, Vector2(-0.09, 0.698), Vector2(2.026, 2.025),
			2.332, k.paint, Vector4(0.058, 0.154, 0.035, 0.067))
		_side_glass(k, side, Vector2(2.026, 2.025), Vector2(4.721, 3.262),
			2.332, k.paint, Vector4(0.032, 0.154, 0.162, 0.075), 0.118)
		_door(k, wall, side, 0.089, 2.026, 0.58, 1.536)
		_door(k, wall, side, 2.079, 3.668, 0.788, 1.536, true)
		# Narrow chevron pressing follows the flared cowl back to the door.
		for i in 2:
			var bead: Array = []
			for j in 17:
				var station := Profile.sample(ORION, lerpf(-2.337 + 0.39 * i, -0.479, j / 16.0))
				var y := station.z - 0.076 - i * lerpf(0.048, 0.135, j / 16.0)
				bead.append(Vector3(station.x, y, side * (Prow.cheek_width(station, y, false) + 0.005)))
			k.line(bead, 0.031 if i == 0 else 0.019, k.metal)
		var z := side * 1.349
		# Prominent rear air ears let the engine breathe above the swept wings.
		Profile.sweep(b, [Vector4(3.859, 1.652, 0.223, 0.208),
			Vector4(4.033, 1.637, 0.25, 0.237), Vector4(4.546, 1.538, 0.204, 0.213),
			Vector4(5.081, 1.33, 0.077, 0.106)], z, k.paint, 2.35)
		Model._pod(b, [Vector4(3.845, 1.652, 0.209, 0.196),
			Vector4(3.869, 1.652, 0.223, 0.208)], z, k.metal)
		Model._pod(b, [Vector4(3.834, 1.652, 0.183, 0.17),
			Vector4(3.846, 1.652, 0.19, 0.177)], z, INK)
		for j: int in [-1, 0, 1]:
			var h := 1.652 + 0.083 * j
			var width := 0.168 if j == 0 else 0.149
			b.beam(Vector3(3.827, h, z - width), Vector3(3.827, h, z + width), 0.02, 0.019, STEEL)
		# Thin paired horizon lamps flank the fin on the trailing edge.
		Profile.sweep(b, [Vector4(5.432, 0.968, 0.051, 0.215),
			Vector4(5.711, 0.922, 0.118, 0.357), Vector4(5.983, 0.869, 0.104, 0.375)],
			side * 0.699, _lacquer, 3.0)
		k.tail_lamp(Vector3(6.031, 0.869, side * 0.699), 0.083, 0.341)
		k.line([Vector3(5.684, 0.608, side * 1.033), Vector3(5.982, 0.589, side * 0.737),
			Vector3(6.064, 0.58, 0.0)], 0.057, k.metal)


static func _fin_paint(p: Vector3, n: Vector3) -> Color:
	var lift := smoothstep(1.86, 2.54, p.y + maxf(0.0, p.x - 3.30) * 0.288)
	var base := Color("#3d5969").lerp(Color("#92afbb"), lift)
	return base.lerp(Color("#294452"), maxf(0, -n.y))


static func _lens(_p: Vector3, n: Vector3) -> Color:
	return Color("#cc8847").lerp(Color("#ffdb9d"), pow(maxf(0.0, -n.x), 5.0))
