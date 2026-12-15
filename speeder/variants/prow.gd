extends RefCounted
## The grille, hinged bonnet leaves and flared scuttle share the same sections.
## Model units, nose toward -X. Each station is x, crown, shoulder and half-width.
const Profile = preload("res://speeder/variants/profile.gd")
const SCUTTLE := Vector4(-0.12, 1.755, 1.550, 1.216)
const ATLAS := [
	Vector4(-3.92, 1.696, 1.463, 0.608), Vector4(-3.71, 1.713, 1.482, 0.632),
	Vector4(-2.87, 1.729, 1.505, 0.692), Vector4(-1.83, 1.736, 1.519, 0.768),
	Vector4(-1.18, 1.741, 1.528, 0.836), Vector4(-0.74, 1.746, 1.536, 0.939),
	Vector4(-0.37, 1.752, 1.545, 1.134), SCUTTLE]
const VELOUR := [
	Vector4(-3.81, 1.475, 1.180, 0.486), Vector4(-3.48, 1.566, 1.265, 0.554),
	Vector4(-2.84, 1.648, 1.329, 0.624), Vector4(-2.05, 1.684, 1.365, 0.706),
	Vector4(-1.33, 1.646, 1.348, 0.795), Vector4(-0.87, 1.577, 1.330, 0.888),
	Vector4(-0.48, 1.483, 1.318, 1.008), Vector4(-0.23, 1.43, 1.305, 1.09)]
const DEEP := Color("#0d191f")
const STEEL := Color("#53717c")
const SILVER := Color("#a6bdc0")
const STEPS := 16
const KEEL := 0.46

var stations: Array
var upright: bool
var rake: float
var enamel: Callable
var grille := "vertical"


static func build(b, tourer: bool) -> void:
	var prow := new()
	prow.stations = ATLAS if tourer else VELOUR
	prow.upright = tourer
	prow.rake = 0.025 if tourer else 0.205
	prow._body(b)
	prow._radiator(b)
	prow._trim(b)


func _point(s: Vector4, y: float, z: float) -> Vector3:
	# Only the very front of the roadster leans back with its radiator.
	var nose_end: float = stations[0].x + 0.62 if enamel.is_valid() else -3.15
	var lean := rake * (1.0 - smoothstep(stations[0].x, nose_end, s.x))
	return Vector3(s.x + lean * (y - 1.10), y, z)


func _lid(s: Vector4, side: float, t: float) -> Vector3:
	# A broad plateau rolls over late on Atlas. Velour's two leaves fall away
	# immediately from the central ridge, exposing a narrower domed cap.
	var q := 1.0 - t
	# The Atlas crown broadens into the windscreen plinth while the
	# longitudinal ridge and the shoulder both keep their gentle rise.
	var flare := smoothstep(-0.86, SCUTTLE.x, s.x)
	var w := lerpf(0.57, 0.84, flare) if upright else 0.42
	var drop := lerpf(0.21, 0.055, flare) if upright else 0.56
	var z := s.w * (3.0 * q * q * t * w + 3.0 * q * t * t + t * t * t)
	var y := lerpf(s.y, s.z, 3.0 * q * t * t * drop + t * t * t)
	y -= 0.018 * sin(PI * t) * q
	return _point(s, y, side * z)


static func cheek_width(s: Vector4, y: float, tourer: bool) -> float:
	var cut := (s.z - y) / (s.z - KEEL - 0.12)
	return s.w * (1.0 - (0.034 if tourer else 0.085) * cut * cut)


func _cheek(s: Vector4, side: float, y: float) -> Vector3:
	return _point(s, y, side * cheek_width(s, y, upright))


func _ring(s: Vector4) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for side: float in [1.0, -1.0]:
		var half := PackedVector3Array()
		for i in STEPS + 1:
			half.append(_lid(s, side, float(i) / STEPS))
		for i in range(1, 7):
			half.append(_cheek(s, side, lerpf(s.z, KEEL + 0.12, float(i) / 6.0)))
		var z := absf(half[-1].z) - 0.12
		for i in range(1, 7):
			var angle := PI * float(i) / 12.0
			half.append(_point(s, KEEL + 0.12 * (1.0 - sin(angle)), side * (z + 0.12 * cos(angle))))
		if side < 0:
			half.remove_at(0)
			half.reverse()
		pts.append_array(half)
	return pts


static func atlas_enamel(y: float) -> Color:
	return Color("#304954").lerp(Color("#789499"), smoothstep(0.42, 1.56, y))


func _paint(p: Vector3, n: Vector3) -> Color:
	if enamel.is_valid():
		return enamel.call(p, n)
	var colour := atlas_enamel(p.y) if upright else Color("#385664").lerp(Color("#9cb5b6"), smoothstep(0.42, 1.56, p.y))
	# Painted bands of sky along the rolled edges and shadow under the sill.
	var sky := maxf(n.y, 0.0)
	colour = colour.lerp(Color("#52707c") if upright else Color("#76969e"), sky * 0.68)
	var sheen := 1.0 - smoothstep(0.0, 0.32, absf(sky - 0.69))
	colour = colour.lerp(Color("#b3cbcc"), sheen * 0.45)
	return colour.lerp(DEEP, smoothstep(0.0, 0.87, -n.y))


func _body(b) -> void:
	var previous := _ring(stations[0])
	for i in range(1, 65):
		var x := lerpf(stations[0].x, stations[-1].x, float(i) / 64.0)
		var ring := _ring(Profile.sample(stations, x))
		b.loft(previous, ring, _paint, false)
		previous = ring
	b.poly(previous, _paint, Vector3.RIGHT)


func _face(y: float, z: float, depth: float) -> Vector3:
	return Vector3(stations[0].x - depth + rake * (y - 1.10), y, z)


func _rim(outline: PackedVector3Array, depth: float, scale: float) -> PackedVector3Array:
	var middle: float = (stations[0].y + KEEL) * 0.5
	var result := PackedVector3Array()
	for p in outline:
		result.append(_face(lerpf(middle, p.y, scale), p.z * scale, depth))
	return result


func _radiator(b) -> void:
	# Roll the actual bonnet section round the rim, then return it into a deep
	# recess. There is only one backplate, behind the flutes.
	var outline := _ring(stations[0])
	var bead := _rim(outline, 0.036, 1.014)
	var leading := _rim(outline, 0.112, 0.983)
	var lip := _rim(outline, 0.112, 0.918)
	var opening := _rim(outline, 0.097, 0.885)
	var back := _rim(outline, 0.024, 0.885)
	var normal := Vector3(-1, rake, 0).normalized()
	b.loft(bead, outline, STEEL, false)
	b.loft(leading, bead, _metal, false)
	for i in outline.size():
		var j := (i + 1) % outline.size()
		b.quad(leading[i], leading[j], lip[j], lip[i], _metal, normal)
		var inward := (opening[j] - opening[i]).cross(normal).normalized()
		b.quad(lip[i], lip[j], opening[j], opening[i], STEEL, (normal + inward).normalized())
		b.quad(opening[i], opening[j], back[j], back[i], "#192d36", inward)
	b.poly(back, DEEP, normal)
	# Clip the flute ends to the curved opening, including its bottom corners.
	if grille != "vertical":
		_bars(b, back)
	else:
		_flutes(b, back)
	_bumper(b)


func _bars(b, back: PackedVector3Array) -> void:
	# Intersect each rail with the recessed opening, retaining the crown and rake.
	var bottom := back[0].y
	var top := bottom
	for point in back:
		bottom = minf(bottom, point.y)
		top = maxf(top, point.y)
	var split := grille == "split"
	var count := 4 if split else 6
	for i in count:
		var y := lerpf(bottom, top, (i + 0.5) / count)
		var width := 0.0
		for j in back.size():
			var a := back[j - 1]
			var c := back[j]
			if minf(a.y, c.y) <= y and y < maxf(a.y, c.y):
				width = maxf(width, lerpf(a.z, c.z, (y - a.y) / (c.y - a.y)))
		for side: float in [-1.0, 1.0]:
			var start := _face(y, 0.0, 0.10 if split else 0.064)
			var end := _face(y, width * side, 0.052)
			b.beam(start, end, 0.042, 0.048 if split else 0.026, _metal)
	if split:
		b.beam(_face(bottom, 0.0, 0.093), _face(top, 0.0, 0.093), 0.09, 0.074, _metal)


func _flutes(b, back: PackedVector3Array) -> void:
	var count := 5 if upright else 4
	for i in range(-count, count + 1):
		var z: float = float(i) * stations[0].w * 0.772 / count
		var bottom := INF
		var top := -INF
		for j in back.size():
			var a := back[j]
			var c := back[(j + 1) % back.size()]
			if minf(a.z, c.z) <= z and z <= maxf(a.z, c.z) and absf(a.z - c.z) > 0.00001:
				var y := lerpf(a.y, c.y, (z - a.z) / (c.z - a.z))
				bottom = minf(bottom, y)
				top = maxf(top, y)
		# Keep the fins shallow and their returns dark so the radiator remains
		# legible from a front-quarter angle. Only the divider meets the rim.
		if i == 0:
			b.beam(_face(bottom, z, 0.064), _face(top, z, 0.064), 0.052, 0.095, _metal)
			b.beam(_face(bottom, z, 0.111), _face(top, z, 0.111), 0.027, 0.018, SILVER)
		else:
			b.beam(_face(bottom, z, 0.034), _face(top, z, 0.034), 0.022, 0.026, _flute)


func _bumper(b) -> void:
	# A short stepped blade below the grille stays between the air intakes.
	var width := 0.715 if upright else 0.645
	var centre := _face(0.495, 0.0, 0.175)
	for side: float in [-1.0, 1.0]:
		var knee := centre + Vector3(0.025, 0.0, side * width * 0.76)
		var end := _face(0.533, side * width, 0.042)
		b.beam(centre, knee, 0.10, 0.062, _metal)
		b.beam(knee, end, 0.10, 0.062, _metal)
		b.beam(knee, knee + Vector3(0.20, 0.045, 0), 0.061, 0.054, STEEL)


static func _metal(p: Vector3, n: Vector3) -> Color:
	var c := STEEL.lerp(SILVER, smoothstep(0.48, 1.64, p.y))
	return c.lerp(Color("#253d47"), clampf(-n.y * 0.78 + absf(n.z) * 0.45, 0.0, 1.0))


static func _flute(p: Vector3, n: Vector3) -> Color:
	if n.x > -0.8:
		return Color("#182b34")
	return Color("#55707b").lerp(Color("#9bb3b7"), smoothstep(0.54, 1.57, p.y))


func _moulding(b, a: Vector4, c: Vector4, side: float) -> void:
	b.beam(_lid(a, side, 1.0), _lid(c, side, 1.0), 0.025, 0.028, STEEL)
	b.beam(_lid(a, side, 0.97), _lid(c, side, 0.97), 0.019, 0.018, SILVER)


func _trim(b) -> void:
	var seam_x := -0.69 if upright else -0.56
	var previous: Vector4 = stations[0]
	for i in range(1, 49):
		var s := Profile.sample(stations, lerpf(stations[0].x, seam_x, float(i) / 48.0))
		var a := _lid(previous, 1, 0)
		var c := _lid(s, 1, 0)
		b.beam(a, c, 0.042, 0.018, STEEL)
		b.beam(a + Vector3.UP * 0.012, c + Vector3.UP * 0.012, 0.015, 0.015, SILVER)
		for side: float in [-1.0, 1.0]:
			_moulding(b, previous, s, side)
		previous = s
	for side: float in [-1.0, 1.0]:
		for i in STEPS:
			var a := _lid(previous, side, float(i) / STEPS)
			var c := _lid(previous, side, float(i + 1) / STEPS)
			b.beam(a, c, 0.021, 0.018, "#39545f")
		if upright:
			# Carry the bright waist moulding around the widening cowl.
			var last := previous
			for j in range(1, 13):
				var section := Profile.sample(stations, lerpf(seam_x, SCUTTLE.x, j / 12.0))
				_moulding(b, last, section, side)
				last = section
			_louvres(b, side)
		else:
			_streaks(b, side)
	# A low swept prow ornament, following the hinge line.
	var tip := _lid(Profile.sample(stations, stations[0].x + 0.105), 1.0, 0.0)
	var p := Vector2(tip.x, tip.y)
	b.prism_z(PackedVector2Array([p, p + Vector2(-0.052, 0.128), p + Vector2(0.22, 0.063),
		p + Vector2(0.089, 0.055), p + Vector2(0.15, 0.005)]), -0.017, 0.017, _metal)


func _louvres(b, side: float) -> void:
	# Keep one bank ahead of the three exhaust ports.
	for i in 8:
		var s := Profile.sample(stations, -3.075 + 0.121 * i)
		var upper := Profile.sample(stations, s.x + 0.088)
		var a := _cheek(s, side, 1.07 - 0.012 * i)
		var c := _cheek(upper, side, upper.z - 0.062)
		b.beam(a, c, 0.039, 0.066, DEEP)
		var edge := Vector3(-0.028, 0.0, side * 0.022)
		b.beam(a + edge, c + edge, 0.022, 0.017, SILVER)


func _streaks(b, side: float) -> void:
	# Three tapered recesses fan apart towards the scuttle. Each ribbon is
	# closed, with its own slim silver leading edge.
	for row in 3:
		var previous := PackedVector3Array()
		for i in 33:
			var t := float(i) / 32.0
			var x := lerpf(-3.04 + 0.385 * row, -0.74 - 0.065 * row, t)
			var s := Profile.sample(stations, x)
			var y := s.z - 0.072 - row * lerpf(0.093, 0.158, t)
			var upper := _cheek(s, side, y)
			var lower := _cheek(s, side, y - lerpf(0.018, 0.097, t))
			var offset := Vector3.BACK * side * 0.015
			var ring := PackedVector3Array([upper + offset, lower + offset, lower - offset, upper - offset])
			if i == 0:
				b.poly(ring, DEEP, Vector3.LEFT)
			else:
				b.loft(previous, ring, DEEP, false)
				b.beam(previous[0], ring[0], 0.018, 0.017, SILVER)
			previous = ring
		b.poly(previous, DEEP, Vector3.RIGHT)
