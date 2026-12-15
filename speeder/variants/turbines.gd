extends RefCounted
## Each running board is a single swept wing. The same section defines the
## shoulder of the engine underneath it. Model coordinates run from nose (-X)
## to tail (+X), with the two wings mirrored in Z.
const Profile = preload("res://speeder/variants/profile.gd")
const Model = preload("res://speeder/model.gd")
const Nacelle = preload("res://speeder/engine.gd")
const Rotors = preload("res://speeder/rotors.gd")
const INK := Color("#0c171e")
const METAL := Color("#8da8ad")
const MOUTH := -4.20
const AXIS := 1.36
const HUB_Y := 0.495

# x, height of the rolled outer edge, inboard and outboard edges.
# The tourer holds a broad level crown over the full tandem-length rear pod.
const ATLAS := [
	Vector4(-4.04, 1.008, 1.065, 1.64), Vector4(-3.93, 1.075, 0.84, 1.84),
	Vector4(-3.54, 1.155, 0.66, 1.93), Vector4(-2.95, 1.19, 0.67, 1.965),
	Vector4(-2.45, 1.09, 0.70, 1.94), Vector4(-1.68, 0.70, 0.76, 1.79),
	Vector4(-1.03, 0.46, 0.88, 1.60), Vector4(-0.49, 0.405, 1.04, 1.53),
	Vector4(1.02, 0.405, 1.04, 1.53), Vector4(1.65, 0.49, 1.04, 1.61),
	Vector4(2.17, 0.82, 1.03, 1.81), Vector4(2.78, 1.115, 1.02, 1.965),
	Vector4(3.42, 1.195, 1.01, 2.00), Vector4(4.21, 1.17, 0.98, 1.97),
	Vector4(4.70, 1.005, 0.86, 1.88), Vector4(5.04, 0.756, 0.70, 1.72),
	Vector4(5.23, 0.65, 0.66, 1.53)]
const VELOUR := [
	Vector4(-4.04, 1.008, 1.065, 1.64), Vector4(-3.93, 1.075, 0.79, 1.82),
	Vector4(-3.50, 1.163, 0.56, 1.93), Vector4(-2.98, 1.17, 0.59, 1.95),
	Vector4(-2.20, 1.005, 0.66, 1.92), Vector4(-1.40, 0.71, 0.72, 1.72),
	Vector4(-0.40, 0.455, 0.91, 1.53), Vector4(0.55, 0.42, 1.02, 1.50),
	Vector4(1.10, 0.56, 1.01, 1.56), Vector4(1.94, 1.035, 0.98, 1.86),
	Vector4(2.65, 1.20, 0.96, 1.97), Vector4(3.20, 1.11, 0.82, 1.93),
	Vector4(3.76, 0.852, 0.68, 1.81), Vector4(4.22, 0.652, 0.41, 1.56),
	Vector4(4.43, 0.59, 0.27, 1.23)]

# Engine sections: X, underside, centreline (absolute Z), half beam.
# Elliptical sections close at a narrow, recessed exit instead of ending in a point.
const FORE := [
	Vector4(-4.02, -0.102, AXIS, 0.597), Vector4(-3.68, -0.143, 1.363, 0.619),
	Vector4(-3.06, -0.173, 1.36, 0.65), Vector4(-2.53, -0.15, 1.345, 0.645),
	Vector4(-1.99, -0.056, 1.31, 0.58), Vector4(-1.56, 0.094, 1.26, 0.455),
	Vector4(-1.22, 0.183, 1.22, 0.328), Vector4(-0.99, 0.22, 1.22, 0.247)]
const REAR_ATLAS := [
	Vector4(1.43, 0.31, 1.22, 0.21), Vector4(1.74, 0.215, 1.25, 0.39),
	Vector4(2.21, -0.034, 1.32, 0.553), Vector4(2.88, -0.197, 1.355, 0.658),
	Vector4(3.66, -0.219, 1.36, 0.673), Vector4(4.32, -0.161, 1.355, 0.636),
	Vector4(4.86, -0.008, 1.32, 0.531), Vector4(5.19, 0.117, 1.262, 0.398)]
const REAR_VELOUR := [
	Vector4(0.94, 0.34, 1.16, 0.19), Vector4(1.31, 0.205, 1.225, 0.41),
	Vector4(1.88, -0.061, 1.315, 0.57), Vector4(2.58, -0.18, 1.338, 0.656),
	Vector4(3.13, -0.14, 1.319, 0.637), Vector4(3.71, 0.037, 1.266, 0.537),
	Vector4(4.114, 0.161, 1.181, 0.372)]


static func build(world, geometry: Node3D, tourer: bool) -> void:
	var wing := ATLAS if tourer else VELOUR
	var aft := REAR_ATLAS if tourer else REAR_VELOUR
	var lamp := Vector3(0.238, 1.04, 1.445) if tourer else Vector3(0.201, 1.07, 1.371)
	_assemble(world, geometry, geometry, wing, FORE, aft, tourer, 4.12 if tourer else 2.10, lamp)


## Work from the intake lip. The spinner, blades and rolled rim retain their
## full depth even on the shortest cars. Only reshape the panel stations.
static func fit(world, geometry: Node3D, front: float, tail: float, dark: bool, lamp: Vector3) -> void:
	var cradle := Node3D.new()
	cradle.name = "RunningGear"
	geometry.add_child(cradle)
	cradle.position.x = front - MOUTH
	var wing := ATLAS if dark else VELOUR
	var aft := REAR_ATLAS if dark else REAR_VELOUR
	var end: float = aft[-1].x + 0.065
	var offset := cradle.position.x
	var curves := []
	for source: Array in [wing, FORE, aft]:
		var adjusted := []
		for s: Vector4 in source:
			if s.x > -3.64 and s.x < 0.0:
				s.x = remap(s.x, -3.64, 0.0, -3.64, -offset)
			elif s.x >= 0.0:
				s.x = s.x * tail / end - offset
			adjusted.append(s)
		curves.append(adjusted)
	_assemble(world, geometry, cradle, curves[0], curves[1], curves[2], dark,
		minf(4.12 if dark else 2.10, tail - 0.45) - offset, lamp)


static func _assemble(world, geometry, cradle, wing: Array, fore: Array, aft: Array,
		tourer: bool, cabin_end: float, lamp: Vector3) -> void:
	var hub := Vector3(-4.064 + cradle.position.x, HUB_Y, AXIS)
	Rotors.new().setup(world, geometry, hub, _fan, 0.0)
	for side: float in [-1.0, 1.0]:
		var cover = world.new_builder(cradle, "swept_wing")
		cover.light = 0.0
		cover.fog = 0.0
		_wing(cover, wing, side, tourer)
		if lamp.x > 0.0:
			_lamp(cover, side, tourer, lamp)
		cover.commit()
		for rear: bool in [false, true]:
			var node := Node3D.new()
			node.name = "%sTurbine%s" % ["Rear" if rear else "Front", "Right" if side > 0 else "Left"]
			cradle.add_child(node)
			var b = world.new_builder(node, "aero_engine")
			b.light = 0.0
			b.fog = 0.0
			_housing(b, wing, aft if rear else fore, side, rear, cabin_end)
			b.commit()


# Rolled lip and undercut are part of the wing profile. The edge strip is an
# actual span of the loft, so it cannot detach from the changing silhouette.
const RIM := [
	Vector2(0, -0.04), Vector2(0.08, 0.013), Vector2(0.24, 0.065),
	Vector2(0.46, 0.089), Vector2(0.68, 0.078), Vector2(0.82, 0.047),
	Vector2(0.92, 0.005), Vector2(0.98, -0.045), Vector2(1, -0.095),
	Vector2(1, -0.122), Vector2(0.994, -0.145), Vector2(0.965, -0.174),
	Vector2(0.88, -0.185), Vector2(0.55, -0.133), Vector2(0.11, -0.116),
	Vector2(0, -0.095)]


static func _wing(b, curve: Array, side: float, tourer: bool) -> void:
	var dark := ["#142533", "#2c4857", "#375361", "#1a303d", "#10222d", "#17303f",
		"#375868", "#1c3542", "#0c1c26", "#89a6aa", "#203b47", "#101e27"]
	var light := ["#51717c", "#88a1a5", "#b0c5c6", "#96afb1", "#78999f", "#92b0b3",
		"#aec2c5", "#63818d", "#183342", "#b3c9c8", "#284550", "#101e27"]
	var palette := dark if tourer else light
	var last := PackedVector3Array()
	var steps := (curve.size() - 1) * 9
	for i in steps + 1:
		var f := Profile.sample(curve, lerpf(curve[0].x, curve[-1].x, float(i) / steps))
		var section := PackedVector3Array()
		var thick := lerpf(0.52, 1.0, smoothstep(0.50, 1.0, f.y))
		for p: Vector2 in RIM:
			# Thin the underside over the fan so the wing ends in the intake rim.
			var z := lerpf(f.z, f.w, p.x)
			var y := f.y + p.y * thick
			if f.x < -3.96:
				var lip := sqrt(maxf(0.0, 0.486 * 0.486 - (z - AXIS) * (z - AXIS)))
				y = maxf(y, HUB_Y + lip)
			section.append(Vector3(f.x, y, side * z))
		if i == 0:
			b.poly(section, palette[7], Vector3.LEFT)
		else:
			for j in RIM.size():
				var k := (j + 1) % RIM.size()
				var normal := (last[k] - last[j]).cross(section[j] - last[j]).normalized() * side
				var shade = palette[j] if j < palette.size() else INK
				if j < 8:
					shade = _wing_paint.bind(last[j], section[j], Color(palette[j]), Color(palette[k]))
				b.quad(last[j], section[j], section[k], last[k], shade, normal)
		last = section
	b.poly(last, INK, Vector3.RIGHT)


static func _wing_paint(p: Vector3, _n: Vector3, a: Vector3, c: Vector3, inner: Color, outer: Color) -> Color:
	# Both adjacent panels use the same paint at their shared edge.
	var colour := inner if p == a or p == c else outer
	var d := Vector2(p.x + 3.60, absf(p.z) - 1.04).length()
	return colour.lerp(Color("#d1a26d"), 0.42 * (1.0 - smoothstep(0.02, 0.52, d)))


# A pod section gives the centre height, vertical and lateral radii. Its upper
# pole sits inside the raised wing. The side beads use this very same ellipse.
static func _case_section(wing: Array, pod: Array, x: float) -> Vector4:
	var p := Profile.sample(pod, x)
	var top := Profile.sample(wing, x).y + 0.022
	if x < -3.64:
		top = lerpf(HUB_Y + 0.597, top, smoothstep(-4.02, -3.64, x))
	return Vector4((top + p.y) * 0.5, (top - p.y) * 0.5, p.z, p.w)


static func _ellipse(x: float, y: float, z: float, h: float, w: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for i in Nacelle.SEGMENTS:
		var angle := TAU * float(i) / Nacelle.SEGMENTS
		ring.append(Vector3(x, y + h * sin(angle), z + w * cos(angle)))
	return ring


static func _housing(b, wing: Array, pod: Array, side: float, rear: bool, cabin_end: float) -> void:
	var start: float = pod[0].x
	var end: float = pod[-1].x
	var last := PackedVector3Array()
	var steps := (pod.size() - 1) * 7
	for i in steps + 1:
		var x := lerpf(start, end, float(i) / steps)
		var s := _case_section(wing, pod, x)
		var ring := _ellipse(x, s.x, side * s.z, s.y, s.w)
		# Flatten the hidden inner cheek against the cabin wall to keep the
		# passenger well clear. Return to full width inside the closed tail.
		if rear and x < cabin_end + 0.42:
			var inner := lerpf(1.055, 0.0, smoothstep(cabin_end, cabin_end + 0.42, x))
			for j in ring.size():
				ring[j].z = side * maxf(inner, side * ring[j].z)
		if i == 0:
			if rear:
				b.poly(ring, INK, Vector3.LEFT)
			else:
				_intake(b, side * AXIS, ring)
		else:
			b.loft(last, ring, _enamel, false)
		last = ring
	var outlet := _case_section(wing, pod, end)
	_exhaust(b, end, outlet, side, last)
	# Slim unequal-length speed lines, swept into the outer cheek of the nacelle.
	# Follow the surface even at the contracting ends of the pods.
	for j in 3:
		var from := lerpf(start, end, (0.25 if rear else 0.09) + j * 0.036)
		var to := lerpf(start, end, (0.88 if rear else 0.74) - j * 0.088)
		var prev := PackedVector3Array()
		for i in 33:
			var u := float(i) / 32.0
			var x := lerpf(from, to, u)
			var s := _case_section(wing, pod, x)
			var h := 0.18 - j * 0.153 + 0.04 * u
			var z := s.z + s.w * sqrt(1.0 - h * h)
			var y := s.x + s.y * h
			var r := (0.024 if j == 0 else 0.015) * lerpf(1.0, 0.09, smoothstep(0.60, 1.0, u))
			var section := PackedVector3Array([Vector3(x, y - r, side * (z - 0.012)),
				Vector3(x, y - r * 0.4, side * (z + 0.016)), Vector3(x, y + r, side * (z + 0.014)),
				Vector3(x, y + r, side * (z - 0.012))])
			if i == 0:
				b.poly(section, METAL, Vector3.LEFT)
			else:
				b.loft(prev, section, _silver, false)
			prev = section
		b.poly(prev, METAL, Vector3.RIGHT)


static func _enamel(p: Vector3, n: Vector3) -> Color:
	var base := Color("#0d1b25").lerp(Color("#385768"), smoothstep(-0.15, 0.91, p.y))
	var sheen := exp(-pow((n.y - 0.36) / 0.20, 2.0))
	return base.lerp(Color("#597885"), sheen * 0.48).lerp(INK, maxf(-n.y, 0.0) * 0.8)


static func _silver(p: Vector3, n: Vector3) -> Color:
	var lift := clampf(0.32 + p.y * 0.29 + n.y * 0.52, 0.0, 1.0)
	return Color("#304958").lerp(Color("#c2d4d1"), lift)


# Walk a closed intake shell from the recessed fan backplate up the throat,
# across the bright turned lip and back to the full-diameter outer cowling.
static func _intake(b, z: float, outer: PackedVector3Array) -> void:
	var sections := [
		Vector2(-3.964, 0.460), Vector2(-4.108, 0.465), Vector2(-4.170, 0.480),
		Vector2(-4.195, 0.495), Vector2(MOUTH, 0.516), Vector2(MOUTH, 0.556),
		Vector2(-4.18, 0.583), Vector2(-4.147, 0.597), Vector2(-4.115, 0.60),
		Vector2(-4.090, 0.60), Vector2(-4.06, 0.597)]
	var shades := [INK, Color("#253e49"), Color("#48636e"), Color("#15292f"),
		_silver, Color("#b1c6c6"), _silver, Color("#314952"), INK, _silver, _enamel]
	var prev := PackedVector3Array()
	for i in sections.size():
		var p: Vector2 = sections[i]
		var ring := _ellipse(p.x, HUB_Y, z, p.y, p.y)
		if i == 0:
			b.poly(ring, INK, Vector3.LEFT)
		else:
			_join(b, prev, ring, shades[i - 1])
		prev = ring
	_join(b, prev, outer, shades[-1])
	Model._pod(b, [Vector4(-4.162, HUB_Y, 0.025, 0.025), Vector4(-4.154, HUB_Y, 0.066, 0.066),
		Vector4(-4.124, HUB_Y, 0.115, 0.115), Vector4(-4.068, HUB_Y, 0.15, 0.15),
		Vector4(-3.96, HUB_Y, 0.162, 0.162)], z, _enamel)
	Model._pod(b, [Vector4(-4.169, HUB_Y, 0.036, 0.036), Vector4(-4.14, HUB_Y, 0.065, 0.065)], z, _silver)


static func _fan(b, side: float) -> void:
	# Swept vanes have a broad painted face and a lighter leading bevel. Keeping
	# them close to the rim leaves the full fan visible at the front-quarter view.
	var pitch := TAU / Nacelle.VANES
	for i in Nacelle.VANES:
		var a := pitch * float(i)
		var face := PackedVector3Array()
		for polar: Vector2 in [Vector2(0.127, 0.39), Vector2(0.31, 0.17), Vector2(0.455, 0.0),
				Vector2(0.455, pitch * 0.76), Vector2(0.29, pitch * 0.76 + 0.16),
				Vector2(0.127, pitch * 0.86 + 0.39)]:
			face.append(Nacelle.fan_point(polar, a, side))
		var back := PackedVector3Array()
		for p in face:
			back.append(p + Vector3(0.086, 0.0, 0.0))
		b.loft(face, back, _blade)
		b.beam(face[1] + Vector3.LEFT * 0.002, face[2] + Vector3.LEFT * 0.002, 0.009, 0.009, METAL)


static func _blade(p: Vector3, n: Vector3) -> Color:
	if n.x > -0.5:
		return INK
	var h := clampf((p.y + 0.46) / 0.92, 0.0, 1.0)
	return Color("#304958").lerp(Color("#819ba2"), h)


static func _exhaust(b, x: float, s: Vector4, side: float, last: PackedVector3Array) -> void:
	var z := side * s.z
	var prev := last
	var colors := [_silver, Color("#213843"), Color("#66828c"), INK]
	var sections := [Vector2(0.038, 0.965), Vector2(0.065, 0.89),
		Vector2(0.065, 0.776), Vector2(-0.025, 0.70)]
	for i in sections.size():
		var p: Vector2 = sections[i]
		var ring := _ellipse(x + p.x, s.x, z, s.y * p.y, s.w * p.y)
		_join(b, prev, ring, colors[i])
		prev = ring
	b.poly(prev, INK, Vector3.RIGHT)
	for j in [-1, 0, 1]:
		var y: float = s.x + j * s.y * 0.29
		var half := s.w * (0.744 if j == 0 else 0.70)
		b.beam(Vector3(x + 0.02, y, z - half), Vector3(x + 0.02, y, z + half),
			0.04, s.y * 0.081, "#526d79")


# Unlike a general closed loft, a rolled edge can double back in X. Its winding
# then naturally points into the throat, including on the two annular faces.
static func _join(b, a: PackedVector3Array, c: PackedVector3Array, shade) -> void:
	for i in a.size():
		var k := (i + 1) % a.size()
		var n := (c[i] - a[i]).cross(a[k] - a[i]).normalized()
		b.quad(a[i], c[i], c[k], a[k], shade, n)


static func _lamp(b, side: float, tourer: bool, lamp: Vector3) -> void:
	var z := side * lamp.y
	var h := lamp.z
	var r := lamp.x
	var x := -3.69 if tourer else -3.66
	# A teardrop bucket is bedded in the wing. A thin stepped bezel catches
	# the amber edge light around the convex lens.
	b.beam(Vector3(x + 0.16, 1.09, z), Vector3(x + 0.16, h, z), 0.12, 0.115, _silver)
	Model._pod(b, [Vector4(x, h, r, r), Vector4(x + 0.085, h, r * 1.035, r * 1.035),
		Vector4(x + 0.22, h - 0.01, r * 0.89, r * 0.90),
		Vector4(x + 0.37, h - 0.05, r * 0.53, r * 0.61),
		Vector4(x + 0.49, h - 0.11, r * 0.10, r * 0.12)], z, _enamel)
	Model._pod(b, [Vector4(x - 0.045, h, r * 0.91, r * 0.91), Vector4(x - 0.025, h, r, r),
		Vector4(x + 0.018, h, r * 1.026, r * 1.026)], z, _silver)
	Model._pod(b, [Vector4(x - 0.054, h, r * 0.807, r * 0.807),
		Vector4(x - 0.03, h, r * 0.90, r * 0.90)], z, "#a77a4a")
	Model._pod(b, [Vector4(x - 0.088, h, r * 0.28, r * 0.28), Vector4(x - 0.074, h, r * 0.65, r * 0.65),
		Vector4(x - 0.046, h, r * 0.813, r * 0.813)], z, _lens)


static func _lens(_p: Vector3, n: Vector3) -> Color:
	return Color("#cc8847").lerp(Color("#ffdb9d"), pow(maxf(0.0, -n.x), 5.0))
