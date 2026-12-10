extends RefCounted
## A long-bonnet two-seat hover roadster: painted coachwork, swept nacelles, boat tail.
## Model coordinates match the original cockpit, nose -X. Parent applies scale 0.8.
const Cockpit = preload("res://speeder/cockpit.gd")
const Turbines = preload("res://speeder/variants/turbines.gd")
const Light = preload("res://tower/light.gd")
const DEEP := Color("#10181d")
const EDGE := Color("#83999d")
const FENDER := [Vector4(-4.08, 1.04, 0.055, 0.24), Vector4(-3.80, 1.10, 0.08, 0.31),
		Vector4(-3.15, 1.21, 0.13, 0.37), Vector4(-2.40, 1.10, 0.14, 0.35),
		Vector4(-1.35, 0.68, 0.19, 0.29), Vector4(0.10, 0.57, 0.13, 0.23),
		Vector4(1.15, 0.62, 0.17, 0.25), Vector4(2.20, 1.17, 0.12, 0.35),
		Vector4(2.95, 1.20, 0.13, 0.35), Vector4(3.65, 0.94, 0.12, 0.28),
		Vector4(4.16, 0.65, 0.045, 0.06)]
const HOOD := [
	Vector4(-3.85, 1.07, 0.49, 0.56), Vector4(-3.45, 1.08, 0.51, 0.64),
	Vector4(-2.70, 1.07, 0.55, 0.74), Vector4(-1.60, 1.03, 0.55, 0.85),
	Vector4(-0.65, 0.99, 0.51, 1.00), Vector4(-0.23, 0.96, 0.47, 1.09)]


static func fender_section(x: float) -> Vector4:
	return _sample(FENDER, x)


static func build(world, geometry: Node3D) -> Node3D:
	var b = world.new_builder(geometry, "streamliner_coachwork")
	b.light = 0.0
	# A closed floor joins the hood, cabin sidewalls and separate tapering tail.
	_sweep(b, [Vector4(-3.8, 0.45, 0.13, 0.55), Vector4(-2.7, 0.42, 0.16, 1.08),
		Vector4(-0.3, 0.39, 0.15, 1.18), Vector4(2.2, 0.39, 0.15, 1.19),
		Vector4(3.75, 0.48, 0.13, 0.72), Vector4(4.37, 0.61, 0.055, 0.08)], 0.0, _dark)
	_sweep(b, HOOD, 0.0, _paint, 3.1)
	# This deck starts behind both seat backs; the open cockpit has no hidden roof.
	_sweep(b, [Vector4(2.10, 0.98, 0.63, 1.10), Vector4(2.35, 1.02, 0.67, 1.18),
		Vector4(2.80, 1.00, 0.63, 1.15), Vector4(3.35, 0.91, 0.51, 0.99),
		Vector4(3.95, 0.73, 0.28, 0.64), Vector4(4.40, 0.61, 0.055, 0.12)], 0.0, _paint, 2.8)
	b.box(Vector3(-0.24, 0.34, -1.02), Vector3(2.15, Cockpit.FLOOR, 1.02), DEEP)
	for side: float in [-1.0, 1.0]:
		_side(b, side)
		_headlamp(b, side)
		_vents(b, side)
	Cockpit.build(b, world, geometry)
	_grille(b)
	# One fine centre crease, the long hood's characteristic coachbuilt line.
	for i in 56:
		var x0: float = lerpf(-3.72, -0.24, float(i) / 56.0)
		var x1: float = lerpf(-3.72, -0.24, float(i + 1) / 56.0)
		var s0: Vector4 = _sample(HOOD, x0)
		var s1: Vector4 = _sample(HOOD, x1)
		b.beam(Vector3(x0, s0.y + s0.z + 0.004, 0), Vector3(x1, s1.y + s1.z + 0.004, 0),
			0.014, 0.012, EDGE)
	# Rear housings remain visible when the thin amber bar is switched off.
	b.box(Vector3(4.17, 0.68, -0.36), Vector3(4.29, 0.79, 0.36), DEEP)
	b.commit()
	_screen(world, geometry)
	Turbines.build(world, geometry, fender_section, 1.20)
	var lamps := Node3D.new()
	lamps.name = "RearLights"
	geometry.add_child(lamps)
	var rear = world.new_builder(lamps, "streamliner_tail_light")
	rear.light = 0.0
	rear.box(Vector3(4.284, 0.686, -0.345), Vector3(4.295, 0.784, 0.345), "#805d3e")
	rear.box(Vector3(4.295, 0.713, -0.325), Vector3(4.301, 0.757, 0.325), "#f6c27a")
	rear.commit()
	return lamps


static func _side(b, side: float) -> void:
	# The dark nacelle is a continuous flowing fender rather than a wheel arch.
	_sweep(b, FENDER, side * 1.20, _dark)
	# Pale shoulders flow down into the running boards and rise again behind the seats.
	var ribbon := [Vector4(-4.00, 1.04, 0.035, 0.22), Vector4(-3.18, 1.31, 0.06, 0.32),
		Vector4(-2.42, 1.24, 0.06, 0.33), Vector4(-1.32, 0.86, 0.055, 0.28),
		Vector4(0.10, 0.70, 0.055, 0.24), Vector4(1.14, 0.79, 0.055, 0.25),
		Vector4(2.23, 1.28, 0.055, 0.33), Vector4(2.95, 1.31, 0.055, 0.30),
		Vector4(3.66, 1.03, 0.045, 0.21), Vector4(4.16, 0.70, 0.025, 0.055)]
	_sweep(b, ribbon, side * 1.20, _paint)
	# Side sill: an enclosed cabin with a gently scalloped upper door line.
	_sweep(b, [Vector4(-0.26, 0.90, 0.48, 0.13), Vector4(0.30, 0.85, 0.43, 0.14),
		Vector4(1.08, 0.83, 0.41, 0.14), Vector4(1.65, 0.92, 0.49, 0.14),
		Vector4(2.20, 1.03, 0.59, 0.16)], side * 1.12, _paint, 3.0)
	# Restrained door seam and handle, both inset into the actual flank.
	var seam := [Vector3(0.22, 1.27, side * 1.255), Vector3(0.28, 0.86, side * 1.255),
		Vector3(0.47, 0.66, side * 1.245), Vector3(1.45, 0.66, side * 1.245),
		Vector3(1.78, 0.84, side * 1.25), Vector3(1.88, 1.44, side * 1.26)]
	for i in seam.size() - 1:
		b.beam(seam[i], seam[i + 1], 0.011, 0.011, "#29434a")
	b.beam(Vector3(1.55, 1.29, side * 1.278), Vector3(1.79, 1.33, side * 1.278), 0.032, 0.035, EDGE)


static func _headlamp(b, side: float) -> void:
	var z: float = side * 0.91
	b.beam(Vector3(-3.26, 1.19, z), Vector3(-3.26, 1.45, z), 0.045, 0.045, DEEP)
	_sweep(b, [Vector4(-3.49, 1.46, 0.18, 0.18), Vector4(-3.23, 1.46, 0.16, 0.16),
		Vector4(-3.12, 1.46, 0.05, 0.05)], z, _dark)
	_sweep(b, [Vector4(-3.505, 1.46, 0.171, 0.171), Vector4(-3.487, 1.46, 0.171, 0.171)], z, "#8a633e")
	_sweep(b, [Vector4(-3.511, 1.46, 0.137, 0.137), Vector4(-3.505, 1.46, 0.137, 0.137)], z, "#f6c27a")


static func _grille(b) -> void:
	# Rounded, narrow radiator face and a fine centre spine evoke the reference.
	Cockpit._panel(b, -3.878, 0.07, 0.0, 0.58, 1.59, 0.57, 0.18, 0.0, EDGE)
	Cockpit._panel(b, -3.89, 0.045, 0.0, 0.65, 1.53, 0.49, 0.14, 0.0, DEEP)
	for i in 13:
		var z: float = lerpf(-0.42, 0.42, float(i) / 12.0)
		var low: float = 0.69 + 0.08 * pow(absf(z) / 0.42, 4.0)
		var high: float = 1.49 - 0.07 * pow(absf(z) / 0.42, 4.0)
		b.beam(Vector3(-3.899, low, z), Vector3(-3.899, high, z), 0.015, 0.018, "#526c75")
	b.beam(Vector3(-3.912, 0.65, 0), Vector3(-3.912, 1.54, 0), 0.030, 0.032, EDGE)
	# A plain Art Deco fin badge, deliberately no historical brand or insignia.
	b.prism_z(PackedVector2Array([Vector2(-3.58, 1.59), Vector2(-3.49, 1.78),
		Vector2(-3.28, 1.64)]), -0.018, 0.018, EDGE)
	b.beam(Vector3(-3.96, 0.54, -1.32), Vector3(-3.96, 0.54, 1.32), 0.07, 0.065, "#5d757e")


static func _vents(b, side: float) -> void:
	# Three broad horizontal vents sit flush on the tapering hood flanks.
	for y: float in [1.01, 1.16, 1.31]:
		for i in 32:
			var x0: float = lerpf(-2.92, -0.67, float(i) / 32.0)
			var x1: float = lerpf(-2.92, -0.67, float(i + 1) / 32.0)
			var a: Vector3 = _hood_flank(x0, y, side)
			var c: Vector3 = _hood_flank(x1, y, side)
			b.beam(a, c, 0.035, 0.039, DEEP)


static func _hood_flank(x: float, y: float, side: float) -> Vector3:
	var s: Vector4 = _sample(HOOD, x)
	var r: float = clampf(absf((y - s.y) / s.z), 0.0, 1.0)
	var width: float = s.w * pow(maxf(0.0, 1.0 - pow(r, 3.1)), 1.0 / 3.1)
	return Vector3(x, y, side * (width + 0.004))


static func _screen(world, geometry: Node3D) -> void:
	var node := Node3D.new()
	node.name = "Windscreen"
	geometry.add_child(node)
	var b = world.new_builder(node, "streamliner_glass")
	b.light = 0.0
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.vertex_color_use_as_albedo = true
	glass.albedo_color = Color(1, 1, 1, 0.28)
	glass.roughness = 1.0
	b.target = b.custom_buffer(glass)
	var thickness := Vector3(0.012, 0, 0)
	for i in 48:
		var a0: float = lerpf(-PI * 0.5, PI * 0.5, float(i) / 48.0)
		var a1: float = lerpf(-PI * 0.5, PI * 0.5, float(i + 1) / 48.0)
		var a: Vector3 = _glass(a0, 0)
		var c: Vector3 = _glass(a1, 0)
		var d: Vector3 = _glass(a1, 1)
		var e: Vector3 = _glass(a0, 1)
		var normal: Vector3 = (c - a).cross(e - a).normalized()
		b.quad(a, c, d, e, "#77959e", normal)
		b.quad(a + thickness, c + thickness, d + thickness, e + thickness, "#77959e", -normal)
		# Only the true outline is capped; adjoining panes share their edges.
		b.quad(a, c, c + thickness, a + thickness, "#77959e", Vector3.DOWN)
		b.quad(e, d, d + thickness, e + thickness, "#77959e", Vector3.UP)
		if i == 0:
			b.quad(a, e, e + thickness, a + thickness, "#77959e", Vector3.FORWARD)
		if i == 47:
			b.quad(c, d, d + thickness, c + thickness, "#77959e", Vector3.BACK)
	b.target = b.surf
	for edge: float in [0.0, 1.0]:
		for i in 48:
			var a0: float = lerpf(-PI * 0.5, PI * 0.5, float(i) / 48.0)
			var a1: float = lerpf(-PI * 0.5, PI * 0.5, float(i + 1) / 48.0)
			b.beam(_glass(a0, edge), _glass(a1, edge), 0.028, 0.025, EDGE)
	for a: float in [-PI * 0.5, 0.0, PI * 0.5]:
		b.beam(_glass(a, 0), _glass(a, 1), 0.026, 0.026, EDGE)
	b.commit()


static func _glass(a: float, t: float) -> Vector3:
	var s: float = sin(a)
	var bottom := Vector3(0.30 - 0.55 * cos(a), 1.35 + 0.08 * cos(a), 1.075 * s)
	var top := bottom + Vector3(0.33 * cos(a), 0.59 - 0.18 * absf(s), -0.055 * s)
	return bottom.lerp(top, t)


## Closed smoothly interpolated super-ellipse sweep, section = x, y, radiusY, radiusZ.
static func _sweep(b, stops: Array, z: float, shade, power := 2.0) -> void:
	var rings: Array[PackedVector3Array] = []
	var count: int = maxi(1, (stops.size() - 1) * 10)
	for i in count + 1:
		var x: float = lerpf(stops[0].x, stops[-1].x, float(i) / count)
		var s: Vector4 = _sample(stops, x)
		var ring := PackedVector3Array()
		for j in 40:
			var a: float = TAU * float(j) / 40.0
			var cy: float = signf(sin(a)) * pow(absf(sin(a)), 2.0 / power)
			var cz: float = signf(cos(a)) * pow(absf(cos(a)), 2.0 / power)
			ring.append(Vector3(x, s.y + s.z * cy, z + s.w * cz))
		rings.append(ring)
	b.poly(rings[0], shade, Vector3.LEFT)
	b.poly(rings[-1], shade, Vector3.RIGHT)
	for i in rings.size() - 1:
		b.loft(rings[i], rings[i + 1], shade, false)


static func _sample(stops: Array, x: float) -> Vector4:
	for i in stops.size() - 1:
		var a: Vector4 = stops[i]
		var c: Vector4 = stops[i + 1]
		if x <= c.x:
			var t: float = clampf((x - a.x) / (c.x - a.x), 0.0, 1.0)
			# Cubic Hermite with shared tangents keeps the silhouette flowing through stops.
			var before: Vector4 = stops[maxi(0, i - 1)]
			var after: Vector4 = stops[mini(stops.size() - 1, i + 2)]
			var ma: Vector4 = (c - before) / (c.x - before.x) * (c.x - a.x)
			var mc: Vector4 = (after - a) / (after.x - a.x) * (c.x - a.x)
			var t2: float = t * t
			var t3: float = t2 * t
			return a * (2 * t3 - 3 * t2 + 1) + ma * (t3 - 2 * t2 + t) + c * (-2 * t3 + 3 * t2) + mc * (t3 - t2)
	return stops[-1]


static func _paint(p: Vector3, n: Vector3) -> Color:
	var c: Color = Color("#3d5962").lerp(Color("#9aadae"), clampf((p.y - 0.35) / 1.45, 0.0, 1.0))
	c = Light.stone(c, n, p.y, [[0.0, -0.07], [1.8, 0.04]], 1.0, 0.13)
	return c.lerp(DEEP, smoothstep(0.05, 0.90, -n.y))


static func _dark(p: Vector3, n: Vector3) -> Color:
	var c: Color = Color("#111e26").lerp(Color("#344e5b"), clampf((p.y - 0.3) / 1.2, 0.0, 1.0))
	return c.lerp(DEEP, smoothstep(0.0, 0.85, -n.y))
