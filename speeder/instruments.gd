extends RefCounted
## Analogue flight instruments. All markings and trim share the cockpit mesh.
## Only the balanced hand turns, on its own spindle in model space.
const Dynamics = preload("res://speeder/flight_dynamics.gd")
const CENTRE := Vector3(0.688, 1.538, 0.55)
const IVORY := Color("#dce4d9")
const NICKEL := Color("#86a4a8")
const INK := Color("#0c171e")
const AMBER := Color("#ffb75e")
const TIP := Color("#ffecae")
const TEAL := Color("#7dbeb9")
const AXIS := Vector3.RIGHT

# Engraved single-line numerals and units, laid out on a four-by-six grid.
# Each pair of digits is one (right, down) point. A space lifts the pen.
const LETTERS := {
	"0": "103041453616050110", "1": "01102026 0646",
	"2": "0110304142030646", "3": "003041423313 3344453606",
	"5": "4000033344453606", "K": "0006 4004 1346", "M": "0600234046",
	"/": "0640", "H": "0006 0343 4046", "E": "40000646 0333",
	"F": "400006 0333", "C": "401001051646",
}


static func speedometer_angle(kmh: float) -> float:
	# Keep the cruise graduations fixed and continue the same scale into
	# the three amber dive marks beyond the last numbered graduation.
	var fraction := minf(absf(kmh), Dynamics.DIVE_SPEED_KMH) / Dynamics.MAX_SPEED_KMH
	return deg_to_rad(lerpf(128.0, -128.0, fraction))


static func build(b, world, model: Node3D) -> void:
	_face(b, CENTRE, 0.134)
	for speed in range(0, int(Dynamics.DIVE_SPEED_KMH) + 1, 10):
		var direction := _radial(speedometer_angle(speed))
		var major := speed % 50 == 0
		var shade := AMBER if speed > 300 else (IVORY if major else NICKEL)
		_mark(b, CENTRE + direction * (0.098 if major else 0.108),
			CENTRE + direction * 0.116, 0.005 if major else 0.0026, shade)
		if major:
			var point := CENTRE + direction * 0.076
			# Leave breathing room between the two labels above the spindle.
			if direction.y > 0.9:
				point.z += signf(direction.z) * 0.004
			elif direction.y < -0.5:
				# Keep both end labels readable with the hand against either stop.
				point.y -= 0.022
				point.z -= signf(direction.z) * 0.007
			_label(b, point, str(speed), 0.016, IVORY)
	_label(b, CENTRE - Vector3.UP * 0.048, "KM/H", 0.013, TEAL)
	_wings(b, CENTRE - Vector3.UP * 0.085, 0.033)
	_auxiliary(b, Vector3(0.683, 1.515, 0.791), true)
	_auxiliary(b, Vector3(0.683, 1.515, 0.309), false)
	_clock(b, Vector3(0.474, 1.395, -0.045))

	var needle := Node3D.new()
	needle.name = "SpeedometerNeedle"
	needle.position = CENTRE + AXIS * 0.005
	needle.rotation_order = EULER_ORDER_XYZ
	needle.rotation.x = speedometer_angle(0.0)
	model.add_child(needle)
	var hand = world.new_builder(needle, "speedometer_needle")
	hand.light = 0.0
	hand.fog = 0.0
	hand.beam(Vector3.DOWN * 0.032, Vector3.UP * 0.049, 0.004, 0.006, AMBER)
	hand.beam(Vector3.UP * 0.049, Vector3.UP * 0.106, 0.003, 0.003, AMBER)
	hand.beam(Vector3.UP * 0.092, Vector3.UP * 0.113, 0.006, 0.007, TIP)
	_disk(hand, AXIS * 0.005, 0.015, 0.010, NICKEL, 20)
	_disk(hand, AXIS * 0.007, 0.011, 0.003, INK, 20)
	_disk(hand, AXIS * 0.009, 0.006, 0.003, TIP, 16)
	hand.commit()


static func _auxiliary(b, p: Vector3, fuel: bool) -> void:
	_face(b, p, 0.080)
	for i in 13:
		var dir := _radial(lerpf(1.75, -1.75, float(i) / 12.0))
		var danger := i <= 1 if fuel else i >= 11
		var shade := AMBER if danger else NICKEL
		_mark(b, p + dir * (0.049 if i % 3 == 0 else 0.058), p + dir * 0.066, 0.004, shade)
	_label(b, p + Vector3(0, -0.023, 0.043), "E" if fuel else "C", 0.014, IVORY)
	_label(b, p + Vector3(0, -0.023, -0.043), "F" if fuel else "H", 0.014, IVORY)
	_mark(b, p, p + _radial(-0.88 if fuel else 0.39) * 0.056, 0.005, TIP)
	_disk(b, p + AXIS * 0.003, 0.009, 0.004, NICKEL, 16)
	# Recessed annunciator lights under the fuel and temperature arcs.
	for i in 5:
		var lamp := p + Vector3(0, -0.041, 0.012 * (2 - i))
		_mark(b, lamp, lamp + Vector3.UP * 0.010, 0.007,
			TEAL if i < (4 if fuel else 2) else Color("#38525c"))
	# Rotary selector below each gauge with a pale index on the cap.
	var knob := p + Vector3(0.012, -0.127, 0.0)
	_disk(b, knob - AXIS * 0.022, 0.029, 0.012, NICKEL, 24)
	_disk(b, knob, 0.024, 0.023, "#314b55", 16)
	_disk(b, knob + AXIS * 0.002, 0.021, 0.004, INK, 16)
	var index := _radial(0.65 if fuel else -0.65)
	_mark(b, knob + AXIS * 0.002, knob + AXIS * 0.002 + index * 0.020, 0.004, IVORY)


static func _clock(b, p: Vector3) -> void:
	# A winged clock between the seats, above the throttle.
	_wings(b, p - AXIS * 0.033 + Vector3.UP * 0.017, 0.150)
	_face(b, p, 0.093)
	for i in 12:
		var dir := _radial(TAU * i / 12.0)
		_mark(b, p + dir * (0.059 if i % 3 == 0 else 0.068), p + dir * 0.079, 0.005, IVORY)
	_mark(b, p, p + _radial(0.96) * 0.043, 0.007, IVORY)
	_mark(b, p, p + _radial(-1.04) * 0.061, 0.005, IVORY)
	_disk(b, p + AXIS * 0.003, 0.008, 0.004, AMBER, 16)


static func _wings(b, p: Vector3, span: float) -> void:
	for i in 3:
		var centre := p - Vector3.UP * (0.10 * i * span)
		var offset := Vector3.BACK * (1.0 - 0.14 * i) * span
		b.beam(centre - offset, centre + offset, 0.10 * span, 0.050 * span, NICKEL)


static func _radial(angle: float) -> Vector3:
	return Vector3(0, cos(angle), sin(angle))


static func _disk(b, p: Vector3, radius: float, depth: float, shade, steps: int = 48) -> void:
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for i in steps:
		var pt := p + _radial(TAU * i / steps) * radius
		front.append(pt)
		back.append(pt - AXIS * depth)
	b.loft(front, back, shade)


static func _face(b, p: Vector3, radius: float) -> void:
	# Inset enamel inside a nickel lip with the sky painted into its upper edge.
	_disk(b, p - AXIS * 0.010, radius, 0.065, "#334952")
	_disk(b, p - AXIS * 0.006, radius * 0.971, 0.006, func(pt: Vector3, _n: Vector3) -> Color:
		return Color("#516978").lerp(Color("#b8caca"), 0.5 + 0.5 * (pt.y - p.y) / radius))
	_disk(b, p - AXIS * 0.003, radius * 0.915, 0.005, INK)
	_disk(b, p, radius * 0.895, 0.004, func(pt: Vector3, _n: Vector3) -> Color:
		return Color("#203940").lerp(INK, 0.5 + 0.5 * (pt.y - p.y) / radius))


# Flat enamel print just above the face, independent of resolution and font imports.
static func _mark(b, a: Vector3, end: Vector3, width: float, ink: Color) -> void:
	var side := (end - a).cross(AXIS).normalized() * (width * 0.5)
	var lift := AXIS * 0.0007
	b.quad(a + lift - side, a + lift + side, end + lift + side, end + lift - side, ink, AXIS)


static func _label(b, p: Vector3, text: String, height: float, ink: Color) -> void:
	var unit := height / 6.0
	for i in text.length():
		var origin := p + Vector3(0, 3.0, 2.0 + 6.0 * (0.5 * (text.length() - 1) - i)) * unit
		for stroke in LETTERS[text[i]].split(" "):
			var prev: Vector3
			for j in range(0, stroke.length(), 2):
				var pt := origin - Vector3(0, int(stroke[j + 1]), int(stroke[j])) * unit
				if j > 0:
					var overlap := (pt - prev).normalized() * 0.3 * unit
					_mark(b, prev - overlap, pt + overlap, 0.85 * unit, ink)
				prev = pt
