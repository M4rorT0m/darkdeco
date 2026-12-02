extends RefCounted
## Raised speedster rear deck: level behind the cabin, then a soft roll into the tail.
## Nose -X, tail +X. Smooth normals also drive the painted colour (no engine lighting).
const Light = preload("res://tower/light.gd")
const DEEP := Color("#10181d")
const FRONT := -1.85
const TAIL_START := 3.95
const TAIL_RADIUS := 0.60
const TAIL_WIDTH := 1.18
const TAIL_CENTER := 1.15
const TAIL_HEIGHT := 0.51
const REAR := TAIL_START + TAIL_RADIUS
const TOP := [[-1.35, 1.04], [-0.85, 1.32], [-0.25, 1.43], [0.5, 1.36],
	[1.45, 1.42], [1.85, 1.86], [2.08, 1.98], [2.70, 1.98],
	[3.15, 1.96], [3.55, 1.83], [TAIL_START, TAIL_CENTER + TAIL_HEIGHT]]
const BOTTOM := [[-1.35, 0.64], [-0.8, 0.40], [0.1, 0.30], [1.7, 0.32],
	[2.5, 0.35], [3.3, 0.48], [TAIL_START, TAIL_CENTER - TAIL_HEIGHT]]
const WIDTH := [[-1.35, 1.38], [-0.6, 1.48], [0.6, 1.52], [1.9, 1.50], [2.7, 1.47], [3.3, 1.36], [TAIL_START, TAIL_WIDTH]]
## x start/end, half-width, floor height. Front boundary follows the lower glass arc.
const WELLS := [Vector4(-0.43, 2.08, 1.00, 0.76)]
const CENTRE_WIDTH := 1.00
## Low twin ridges sit on the high continuous deck and stay almost level before the roll-down.
## Both lateral and longitudinal supports end before the body seams and rounded cap.
const HUMP_RISE := [[1.50, 0.0], [1.95, 0.14], [2.20, 0.17], [2.90, 0.17],
	[3.25, 0.13], [3.55, 0.055], [3.75, 0.012], [3.90, 0.0]]
const HUMP_WIDTH := [[1.50, 0.43], [2.20, 0.48], [2.7, 0.47], [3.3, 0.37], [3.90, 0.20]]


static func build(b) -> void:
	var xs: Array[float] = []
	for i in 129:
		xs.append(lerpf(FRONT, REAR, float(i) / 128.0))
	for i in 25:
		var angle := float(i) * PI * 0.5 / 24.0
		xs.append(-1.35 - 0.50 * cos(angle))
		xs.append(TAIL_START + TAIL_RADIUS * cos(angle))
	for well: Vector4 in WELLS:
		xs.append(well.x)
		xs.append(well.y)
	for stops: Array in [TOP, BOTTOM, WIDTH, HUMP_RISE, HUMP_WIDTH]:
		for p in stops:
			xs.append(float(p[0]))
	xs = _unique(xs)
	var zs: Array[float] = []
	# Fixed centre coordinates retain exact cockpit boundaries; outer columns follow the
	# shoulder curve, avoiding stretched triangles where a global grid meets the silhouette.
	for i in 41:
		zs.append(-CENTRE_WIDTH + float(i) * CENTRE_WIDTH * 2.0 / 40.0)
	for side: float in [-1.0, 1.0]:
		for i in range(1, 25):
			zs.append(side * (CENTRE_WIDTH + float(i) / 24.0))
	for well: Vector4 in WELLS:
		zs.append(-well.z)
		zs.append(well.z)
	zs = _unique(zs)
	for upper: bool in [true, false]:
		var rows: Array[PackedVector3Array] = []
		var normals: Array[PackedVector3Array] = []
		for x in xs:
			var ps := PackedVector3Array()
			var ns := PackedVector3Array()
			for column in zs:
				var sx := _surface_x(x, column) if upper else x
				var w := section(sx).z
				var z := _column_z(column, w)
				var t := clampf(z / maxf(w, 0.00001), -1.0, 1.0)
				ps.append(point(sx, t, upper))
				ns.append(normal(sx, t, upper))
			rows.append(ps)
			normals.append(ns)
		for i in xs.size() - 1:
			for j in zs.size() - 1:
				var mid := Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5)
				if upper and _in_well(mid):
					continue
				quad(b, PackedVector3Array([rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]]),
					PackedVector3Array([normals[i][j], normals[i + 1][j], normals[i + 1][j + 1], normals[i][j + 1]]), paint, upper)
	for well: Vector4 in WELLS:
		_well(b, well, xs, zs)


## Bend the cockpit boundary around the low swept windscreen, with a solid cowl beneath.
static func _surface_x(x: float, column: float) -> float:
	var cockpit: Vector4 = WELLS[0]
	if x <= -1.1 or x >= cockpit.y:
		return x
	var z := minf(absf(column), cockpit.z)
	var glass_x := 1.10 - 1.60 * sqrt(maxf(0.0, 1.0 - pow(z / 1.16, 2.0)))
	var delta := maxf(0.0, glass_x + 0.07 - cockpit.x)
	var along := (x + 1.1) / (cockpit.x + 1.1) if x < cockpit.x else (cockpit.y - x) / (cockpit.y - cockpit.x)
	var across := clampf(1.0 - maxf(0.0, absf(column) - cockpit.z), 0.0, 1.0)
	return x + delta * along * across


static func _well_top(x: float, z: float) -> Vector3:
	var sx := _surface_x(x, z)
	return point(sx, z / section(sx).z, true)


static func _column_z(column: float, width: float) -> float:
	var centre := minf(CENTRE_WIDTH, width * 0.88)
	if absf(column) <= CENTRE_WIDTH + 0.000001:
		return column / CENTRE_WIDTH * centre
	return signf(column) * (centre + (width - centre) * sin((absf(column) - CENTRE_WIDTH) * PI * 0.5))


static func _unique(values: Array[float]) -> Array[float]:
	values.sort()
	var result: Array[float] = []
	for v in values:
		if result.is_empty() or v - result[-1] > 0.00001:
			result.append(v)
	return result


static func _in_well(p: Vector2) -> bool:
	for w: Vector4 in WELLS:
		if p.x > w.x and p.x < w.y and absf(p.y) < w.z:
			return true
	return false


## (vertical centre, half-height, half-width). Rounded end caps close at one pole each.
static func section(x: float) -> Vector3:
	if x < -1.35:
		var q := clampf((-1.35 - x) / 0.50, 0.0, 1.0)
		var k := sqrt(maxf(0.0, 1.0 - q * q))
		return Vector3(0.84, 0.20 * k, 1.38 * k)
	if x > TAIL_START:
		var q := clampf((x - TAIL_START) / TAIL_RADIUS, 0.0, 1.0)
		var k := sqrt(maxf(0.0, 1.0 - q * q))
		return Vector3(TAIL_CENTER, TAIL_HEIGHT * k, TAIL_WIDTH * k)
	var high := _sample(TOP, x)
	var low := _sample(BOTTOM, x)
	return Vector3((high + low) * 0.5, (high - low) * 0.5, _sample(WIDTH, x))


static func point(x: float, t: float, upper: bool) -> Vector3:
	var s := section(x)
	var bulge := pow(maxf(0.0, 1.0 - pow(absf(t), 3.0)), 1.0 / 3.0)
	var p := Vector3(x, s.x + s.y * bulge * (1.0 if upper else -1.0), s.z * t)
	if upper:
		p.y += _headrest_rise(x, p.z)
	return p


static func _headrest_rise(x: float, z: float) -> float:
	if x <= 1.50 or x >= 3.90:
		return 0.0
	var width := _sample(HUMP_WIDTH, x)
	var q := absf(absf(z) - 0.55) / width
	if q >= 1.0:
		return 0.0
	# Broad rounded shoulders; height and slope reach zero at each flank.
	return _sample(HUMP_RISE, x) * pow(1.0 - pow(q, 4.0), 2.0)


static func normal(x: float, t: float, upper: bool) -> Vector3:
	if x <= FRONT + 0.00001:
		return Vector3.LEFT
	if x >= REAR - 0.00001:
		return Vector3.RIGHT
	var dx := point(minf(x + 0.002, REAR), t, upper) - point(maxf(x - 0.002, FRONT), t, upper)
	if absf(t) > 0.99999:
		return Vector3(-dx.z * signf(t), 0.0, dx.x * signf(t)).normalized()
	var dt := point(x, minf(t + 0.002, 1.0), upper) - point(x, maxf(t - 0.002, -1.0), upper)
	return dt.cross(dx).normalized() * (1.0 if upper else -1.0)


static func paint(p: Vector3, n: Vector3) -> Color:
	var c := Color("#2b424b").lerp(Color("#52717a"), clampf(p.y / 1.5, 0.0, 1.0))
	c = Light.stone(c, n, p.y, [[0.0, -0.10], [1.8, 0.08]], 1.0, 0.16)
	c = c.lerp(Color("#344e58"), smoothstep(0.12, 0.98, n.y) * 0.65)
	return c.lerp(DEEP, smoothstep(0.12, 0.85, -n.y))


static func _well(b, w: Vector4, xs: Array[float], zs: Array[float]) -> void:
	var inner := func(p: Vector3, _n: Vector3) -> Color:
		return DEEP.lerp(Color("#263c46"), clampf((p.y - w.w) / 0.9, 0.0, 1.0) * 0.55)
	for side: float in [-1.0, 1.0]:
		for i in xs.size() - 1:
			if xs[i] < w.x - 0.00001 or xs[i + 1] > w.y + 0.00001:
				continue
			var a := _well_top(xs[i], side * w.z)
			var c := _well_top(xs[i + 1], side * w.z)
			b.quad(a, c, Vector3(c.x, w.w, c.z), Vector3(a.x, w.w, a.z), inner, Vector3(0, 0, -side))
	for end in [w.x, w.y]:
		for j in zs.size() - 1:
			if zs[j] < -w.z - 0.00001 or zs[j + 1] > w.z + 0.00001:
				continue
			var a := _well_top(end, zs[j])
			var c := _well_top(end, zs[j + 1])
			var tangent := c - a
			var n := Vector3(tangent.z, 0, -tangent.x).normalized() * (1.0 if is_equal_approx(end, w.x) else -1.0)
			b.quad(a, c, Vector3(c.x, w.w, c.z), Vector3(a.x, w.w, a.z), inner, n)
	# Match every wall vertex at the floor edge; no T-junctions in the closed well.
	for i in xs.size() - 1:
		if xs[i] < w.x - 0.00001 or xs[i + 1] > w.y + 0.00001:
			continue
		for j in zs.size() - 1:
			if zs[j] < -w.z - 0.00001 or zs[j + 1] > w.z + 0.00001:
				continue
			b.quad(Vector3(_surface_x(xs[i], zs[j]), w.w, zs[j]), Vector3(_surface_x(xs[i + 1], zs[j]), w.w, zs[j]),
				Vector3(_surface_x(xs[i + 1], zs[j + 1]), w.w, zs[j + 1]), Vector3(_surface_x(xs[i], zs[j + 1]), w.w, zs[j + 1]), DEEP, Vector3.UP)


## The curved rear cap at a chosen (height, width); used to seat the rear lenses on the skin.
static func tail_x(y: float, z: float) -> float:
	var r := pow(absf((y - TAIL_CENTER) / TAIL_HEIGHT), 3.0) + pow(absf(z / TAIL_WIDTH), 3.0)
	return TAIL_START + TAIL_RADIUS * sqrt(maxf(0.0, 1.0 - pow(r, 2.0 / 3.0)))


## Continuous vertex normals / vertex paint, with Godot's clockwise winding.
static func quad(b, ps: PackedVector3Array, ns: PackedVector3Array, shade: Callable, upper: bool) -> void:
	_tri(b, [ps[0], ps[1], ps[2]], [ns[0], ns[1], ns[2]], shade, upper)
	_tri(b, [ps[0], ps[2], ps[3]], [ns[0], ns[2], ns[3]], shade, upper)


static func _tri(b, ps: Array, ns: Array, shade: Callable, upper: bool) -> void:
	var cross: Vector3 = (ps[1] - ps[0]).cross(ps[2] - ps[0])
	if cross.length_squared() < 1e-16:
		return
	# The X/Z surface grid has a known orientation even at tight scoop bends, where
	# an averaged shading normal can point across a chord and must not flip a face.
	var order := [0, 1, 2] if upper else [0, 2, 1]
	var face_normal := cross.normalized() * (-1.0 if upper else 1.0)
	for i in order:
		var n: Vector3 = ns[i] if ns[i].dot(face_normal) > 0.0 else face_normal
		var col: Color = shade.call(ps[i], n)
		col.a = 1.0
		b.target.add_vertex(ps[i], n, col, Vector2.ZERO, Vector2.ZERO)


static func _sample(stops: Array, x: float) -> float:
	if x <= float(stops[0][0]):
		return float(stops[0][1])
	for i in stops.size() - 1:
		if x <= float(stops[i + 1][0]):
			var span := float(stops[i + 1][0]) - float(stops[i][0])
			var t := (x - float(stops[i][0])) / span
			var t2 := t * t
			var t3 := t2 * t
			return (2.0 * t3 - 3.0 * t2 + 1.0) * float(stops[i][1]) \
				+ (t3 - 2.0 * t2 + t) * span * _tangent(stops, i) \
				+ (-2.0 * t3 + 3.0 * t2) * float(stops[i + 1][1]) \
				+ (t3 - t2) * span * _tangent(stops, i + 1)
	return float(stops[-1][1])


static func _tangent(stops: Array, i: int) -> float:
	if i == 0 or i == stops.size() - 1:
		return 0.0
	var a := (float(stops[i][1]) - float(stops[i - 1][1])) / (float(stops[i][0]) - float(stops[i - 1][0]))
	var c := (float(stops[i + 1][1]) - float(stops[i][1])) / (float(stops[i + 1][0]) - float(stops[i][0]))
	if a * c <= 0.0:
		return 0.0
	return signf(a) * minf(absf((a + c) * 0.5), 3.0 * minf(absf(a), absf(c)))
