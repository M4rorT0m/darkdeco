extends RefCounted
## A long-bonnet two-seat hover roadster: painted coachwork, swept nacelles, boat tail.
## Model coordinates match the original cockpit, nose -X. Parent applies scale 0.8.
const Profile = preload("res://speeder/variants/profile.gd")
const Cockpit = preload("res://speeder/cockpit.gd")
const Turbines = preload("res://speeder/variants/turbines.gd")
const DEEP := Color("#10181d")
const EDGE := Color("#a5bdc0")
const Prow = preload("res://speeder/variants/prow.gd")
const SIDE := [Vector4(-0.26, 0.90, 0.48, 0.085), Vector4(0.20, 0.91, 0.49, 0.137),
	Vector4(0.82, 0.845, 0.425, 0.14), Vector4(1.25, 0.86, 0.44, 0.143),
	Vector4(1.74, 0.95, 0.53, 0.145), Vector4(2.26, 1.015, 0.60, 0.135),
	Vector4(2.48, 1.01, 0.51, 0.045)]
const DECK := [Vector4(2.10, 0.98, 0.63, 1.10), Vector4(2.35, 1.02, 0.67, 1.21),
	Vector4(2.80, 1.00, 0.63, 1.18), Vector4(3.35, 0.91, 0.51, 1.07),
	Vector4(3.95, 0.77, 0.32, 0.85), Vector4(4.29, 0.70, 0.18, 0.61),
	Vector4(4.40, 0.67, 0.10, 0.28)]


static func build(world, geometry: Node3D) -> Node3D:
	var b = world.new_builder(geometry, "streamliner_coachwork")
	b.light = 0.0
	b.fog = 0.0
	# A closed floor joins the hood, cabin sidewalls and separate tapering tail.
	Profile.sweep(b, [Vector4(-3.8, 0.45, 0.13, 0.55), Vector4(-2.7, 0.42, 0.16, 1.08),
		Vector4(-0.3, 0.39, 0.15, 1.18), Vector4(2.2, 0.39, 0.15, 1.19),
		Vector4(3.75, 0.48, 0.13, 0.72), Vector4(4.37, 0.61, 0.055, 0.08)], 0.0, _dark)
	Prow.build(b, false)
	# This deck starts behind both seat backs; the open cockpit has no hidden roof.
	Profile.sweep(b, DECK, 0.0, _paint, 2.8)
	var prev := Vector3.ZERO
	for i in 41:
		var s := Profile.sample(DECK, lerpf(2.11, 4.39, float(i) / 40.0))
		var crest := Vector3(s.x, s.y + s.z + 0.004, 0.0)
		if i > 0:
			b.beam(prev, crest, 0.034, 0.022, EDGE)
		prev = crest
	b.box(Vector3(-0.24, 0.34, -1.02), Vector3(2.15, Cockpit.FLOOR, 1.02), DEEP)
	for side: float in [-1.0, 1.0]:
		_side(b, side)
	Cockpit.build(b, world, geometry)
	b.commit()
	_screen(world, geometry)
	Turbines.build(world, geometry, false)
	var lamps := Node3D.new()
	lamps.name = "RearLights"
	geometry.add_child(lamps)
	var rear = world.new_builder(lamps, "streamliner_tail_light")
	rear.light = 0.0
	rear.fog = 0.0
	for i in 24:
		var a := _tail_point(float(i) / 12.0 - 1.0)
		var c := _tail_point(float(i + 1) / 12.0 - 1.0)
		rear.beam(a, c, 0.13, 0.124, DEEP)
		rear.beam(a + Vector3.RIGHT * 0.056, c + Vector3.RIGHT * 0.056, 0.045, 0.082, "#986639")
		rear.beam(a + Vector3.RIGHT * 0.076, c + Vector3.RIGHT * 0.076, 0.029, 0.04, "#f7ba6f")
	rear.commit()
	return lamps


static func _tail_point(t: float) -> Vector3:
	return Vector3(4.409 - 0.145 * pow(t, 4), 0.703 + 0.038 * t * t, 0.64 * t)


static func _door_point(x: float, y: float, side: float) -> Vector3:
	return Profile.cheek(SIDE, x, y, side * 1.12, 3.0)


static func _side(b, side: float) -> void:
	Profile.sweep(b, SIDE, side * 1.12, _paint, 3.0)
	# Follow the changing door section all the way around the scallop.
	var prev := Vector3.ZERO
	for i in 49:
		var x := lerpf(-0.19, 2.35, float(i) / 48.0)
		var s := Profile.sample(SIDE, x)
		var edge := _door_point(x, s.y + s.z - 0.032, side)
		if i > 0:
			b.beam(prev, edge, 0.032, 0.031, EDGE)
		prev = edge
	var seam := [Vector2(0.22, 1.36), Vector2(0.26, 0.92), Vector2(0.32, 0.76),
		Vector2(0.44, 0.66), Vector2(0.62, 0.63), Vector2(1.30, 0.66),
		Vector2(1.50, 0.74), Vector2(1.69, 0.92), Vector2(1.79, 1.46)]
	for i in seam.size() - 1:
		for j in 8:
			var a: Vector2 = seam[i].lerp(seam[i + 1], j / 8.0)
			var c: Vector2 = seam[i].lerp(seam[i + 1], (j + 1) / 8.0)
			b.beam(_door_point(a.x, a.y, side), _door_point(c.x, c.y, side), 0.014, 0.014, "#37535c")
	b.beam(_door_point(1.44, 1.21, side), _door_point(1.68, 1.27, side), 0.053, 0.039, EDGE)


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
	glass.albedo_color = Color(1, 1, 1, 0.19)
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
	b.fog = 0.0
	# A solid crescent bridges the flat end of the bonnet and the curved screen.
	var prev := PackedVector3Array()
	for i in 49:
		var angle := lerpf(-PI * 0.5, PI * 0.5, float(i) / 48.0)
		var foot := _glass(angle, 0)
		var ring := PackedVector3Array([Vector3(-0.274, 1.21, foot.z),
			Vector3(-0.274, foot.y - 0.012, foot.z), foot + Vector3(0.033, 0.0, 0.0),
			Vector3(foot.x + 0.065, 1.21, foot.z)])
		if i == 0:
			b.poly(ring, _paint, Vector3.FORWARD)
		else:
			b.loft(prev, ring, _paint, false)
		prev = ring
	b.poly(prev, _paint, Vector3.BACK)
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


static func _paint(p: Vector3, n: Vector3) -> Color:
	var c := Color("#385664").lerp(Color("#9cb5b6"), smoothstep(0.42, 1.56, p.y))
	c = c.lerp(Color("#76969e"), maxf(n.y, 0.0) * 0.68)
	c = c.lerp(Color("#b3cbcc"), 0.32 * (1.0 - smoothstep(0.0, 0.32, absf(n.y - 0.69))))
	return c.lerp(DEEP, smoothstep(0.05, 0.90, -n.y))


static func _dark(p: Vector3, n: Vector3) -> Color:
	var c: Color = Color("#111e26").lerp(Color("#344e5b"), clampf((p.y - 0.3) / 1.2, 0.0, 1.0))
	return c.lerp(DEEP, smoothstep(0.0, 0.85, -n.y))
