extends RefCounted
## Common chassis for coachbuilt models. The cockpit and eye point stay in the
## same place as on Atlas even when both sets of nacelles move by metres.
const Profile = preload("res://speeder/variants/profile.gd")
const Tourer = preload("res://speeder/variants/tourer.gd")
const Rotors = preload("res://speeder/rotors.gd")
const Prow = preload("res://speeder/variants/prow.gd")
const Turbines = preload("res://speeder/variants/turbines.gd")
const Model = preload("res://speeder/model.gd")
const Cockpit = preload("res://speeder/cockpit.gd")
const INK := Color("#0d1a22")
const EDGE := Color("#adc4c6")

var id: String
var b
var glass
var lamps
var _world
var _geometry: Node3D
var _low: Color
var _high: Color
var _top: Color


func _init(model: String) -> void:
	id = model


func build(world, geometry: Node3D) -> Node3D:
	_world = world
	_geometry = geometry
	b = _builder(geometry, id + "_coachwork")
	var light_node := Node3D.new()
	light_node.name = "RearLights"
	geometry.add_child(light_node)
	lamps = _builder(light_node, id + "_lamps")
	glass = _builder(geometry, id + "_glass")
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(1, 1, 1, 0.26)
	glass.target = glass.custom_buffer(material)
	glass.fog = 1.0  # StandardMaterial reads this vertex channel as opacity.
	match id:
		"lido", "fleche", "eclipse":
			load("res://speeder/variants/sport.gd").build(self, id)
		"motte", "regent", "orion":
			load("res://speeder/variants/saloon.gd").build(self, id)
		"porter", "courier", "cistern", "aerobus":
			load("res://speeder/variants/utility.gd").build(self, id)
		_:
			push_error("Unknown coachwork " + id)
	Cockpit.build(b, world, geometry)
	b.commit()
	glass.commit()
	lamps.commit()
	return light_node


func _builder(node: Node3D, label: String):
	var result = _world.new_builder(node, label)
	result.light = 0.0
	result.fog = 0.0
	return result


func finish(low_hex: String, high_hex: String, top_hex: String) -> void:
	_low = Color(low_hex)
	_high = Color(high_hex)
	_top = Color(top_hex)


func paint(p: Vector3, n: Vector3) -> Color:
	var base := _low.lerp(_high, smoothstep(0.35, 1.65, p.y))
	base = base.lerp(_top, smoothstep(0.36, 1.0, n.y))
	# A narrow sky reflection rolls over the shoulder and disappears underneath.
	var sheen := 1.0 - smoothstep(0.0, 0.31, absf(n.y - 0.66))
	return base.lerp(EDGE, 0.37 * sheen).lerp(INK, smoothstep(0.03, 0.9, -n.y))


func metal(p: Vector3, n: Vector3) -> Color:
	return Turbines._silver(p, n)


func running_gear(front: float, tail: float, dark: bool, lamp_radius := 0.21,
		lamp_z := 1.08, lamp_y := 1.40) -> void:
	Turbines.fit(_world, _geometry, front, tail, dark, Vector3(lamp_radius, lamp_z, lamp_y))
	keel(front)


func keel(front: float) -> void:
	Profile.sweep(b, [Vector4(front + 0.33, 0.49, 0.067, 0.40),
		Vector4(front * 0.68, 0.418, 0.147, 0.81), Vector4(-0.2, 0.351, 0.124, 1.19),
		Vector4(0.6, 0.338, 0.111, 1.21), Vector4(2.21, 0.36, 0.121, 1.16)],
		0.0, Turbines._enamel, 4.0)
	b.box(Vector3(-0.16, 0.345, -1.02), Vector3(2.16, Cockpit.FLOOR, 1.02), INK)


func bonnet(stations: Array, upright: bool, rake: float, grille: String) -> void:
	var prow := Prow.new()
	prow.stations = stations
	prow.upright = upright
	prow.rake = rake
	prow.grille = grille
	prow.enamel = paint
	prow._body(b)
	prow._radiator(b)
	var prev: Vector4 = stations[0]
	for i in range(1, 41):
		var s := Profile.sample(stations, lerpf(stations[0].x, stations[-1].x, i / 40.0))
		b.beam(prow._lid(prev, 1, 0), prow._lid(s, 1, 0), 0.029, 0.019, EDGE)
		for side: float in [-1, 1]:
			prow._moulding(b, prev, s, side)
		prev = s


func pane(points: Array, thickness: Vector3, trim := 0.032, tint := "#789aa7") -> void:
	var outer := PackedVector3Array(points)
	var inner := PackedVector3Array()
	for i in outer.size():
		inner.append(outer[i] + thickness)
		if trim > 0.0:
			b.beam(outer[i - 1], outer[i], trim, trim, EDGE)
	glass.loft(outer, inner, tint)


func line(points: Array, width: float, shade) -> void:
	for i in range(1, points.size()):
		var overlap: Vector3 = (points[i] - points[i - 1]).normalized() * width * 0.12
		b.beam(points[i - 1] - overlap, points[i] + overlap, width, width, shade)


func tail_lamp(p: Vector3, ry: float, rz: float) -> void:
	# Leave the bezel and smoked lens in place when L extinguishes the light.
	Model._pod(b, [Vector4(p.x - 0.09, p.y, ry * 0.86, rz * 0.86),
		Vector4(p.x - 0.034, p.y, ry, rz), Vector4(p.x, p.y, ry * 0.97, rz * 0.97)], p.z, metal)
	Model._pod(b, [Vector4(p.x - 0.012, p.y, ry * 0.86, rz * 0.86),
		Vector4(p.x + 0.018, p.y, ry * 0.72, rz * 0.72)], p.z, "#233945")
	Model._pod(lamps, [Vector4(p.x + 0.001, p.y, ry * 0.876, rz * 0.876),
		Vector4(p.x + 0.023, p.y, ry * 0.736, rz * 0.736),
		Vector4(p.x + 0.04, p.y, ry * 0.4, rz * 0.4)], p.z, Tourer._lens)


func fans(centre: Vector3, size: float, lift := 0.0) -> void:
	var rotors := Rotors.new()
	rotors.setup(_world, _geometry, centre, Turbines._fan, 0.0)
	# Tilt both shafts together while keeping the hubs anchored in model space.
	rotors.rotation.z = -lift
	rotors.position = centre - rotors.basis * centre
	for pivot in rotors.get_children():
		pivot.scale = Vector3.ONE * size


## Keep a circular fan behind the lip. The duct can open into a wide oval or
## a rounded rectangle. The rolled edge returns all the way to a closed back.
func intake(centre: Vector3, size: float, width_factor := 1.0, power := 2.0, lift := 0.0) -> void:
	var node := Node3D.new()
	node.name = "FrontTurbineRight" if centre.z > 0 else "FrontTurbineLeft"
	_geometry.add_child(node)
	node.rotation.z = -lift
	node.position = centre - node.basis * centre
	var shell = _builder(node, "intake")
	var last := PackedVector3Array()
	var shades := [INK, INK, "#334f5e", "#6f8e98", INK, metal, EDGE, metal, _low, INK]
	var sections := [Vector2(0.051, 0.462), Vector2(-0.02, 0.468),
		Vector2(-0.084, 0.474), Vector2(-0.12, 0.493), Vector2(-0.13, 0.508),
		Vector2(-0.136, 0.54), Vector2(-0.121, 0.574), Vector2(-0.08, 0.598),
		Vector2(0.06, 0.60), Vector2(0.125, 0.564)]
	for i in sections.size():
		var pair: Vector2 = sections[i]
		var ring := PackedVector3Array()
		for j in 48:
			var a := TAU * j / 48.0
			var y := signf(sin(a)) * pow(absf(sin(a)), 2.0 / power)
			var z := signf(cos(a)) * pow(absf(cos(a)), 2.0 / power)
			ring.append(centre + size * Vector3(pair.x, pair.y * y, pair.y * z * width_factor))
		if i == 0:
			shell.poly(ring, INK, Vector3.LEFT)
		else:
			Turbines._join(shell, last, ring, shades[i])
		last = ring
	shell.poly(last, INK, Vector3.RIGHT)
	var spinner := []
	for p: Vector2 in [Vector2(-0.11, 0.038), Vector2(-0.093, 0.079), Vector2(-0.039, 0.132),
			Vector2(0.035, 0.15), Vector2(0.109, 0.15)]:
		spinner.append(Vector4(centre.x + size * p.x, centre.y, size * p.y, size * p.y))
	Model._pod(shell, spinner, centre.z, Turbines._enamel)
	Model._pod(shell, [Vector4(centre.x - size * 0.117, centre.y, size * 0.043, size * 0.043),
		Vector4(centre.x - size * 0.091, centre.y, size * 0.079, size * 0.079)], centre.z, metal)
	shell.commit()


func headlight(p: Vector3, r: float) -> void:
	Model._pod(b, [Vector4(p.x, p.y, r, r), Vector4(p.x + r * 0.51, p.y, r, r),
		Vector4(p.x + r * 1.39, p.y - r * 0.06, r * 0.73, r * 0.73),
		Vector4(p.x + r * 1.9, p.y - r * 0.18, r * 0.24, r * 0.24)], p.z, paint)
	Model._pod(b, [Vector4(p.x - r * 0.099, p.y, r * 0.88, r * 0.88),
		Vector4(p.x, p.y, r * 1.036, r * 1.036),
		Vector4(p.x + r * 0.16, p.y, r * 1.026, r * 1.026)], p.z, metal)
	Model._pod(b, [Vector4(p.x - r * 0.12, p.y, r * 0.805, r * 0.805),
		Vector4(p.x - r * 0.086, p.y, r * 0.899, r * 0.899)], p.z, "#ac7744")
	Model._pod(b, [Vector4(p.x - r * 0.18, p.y, r * 0.41, r * 0.41),
		Vector4(p.x - r * 0.16, p.y, r * 0.70, r * 0.70),
		Vector4(p.x - r * 0.11, p.y, r * 0.815, r * 0.815)], p.z, Turbines._lens)


func exhaust(p: Vector3, ry: float, rz: float) -> void:
	var last := PackedVector3Array()
	var tones := [INK, metal, "#7896a0"]
	for section: Vector2 in [Vector2(-0.095, 0.90), Vector2(-0.027, 1.0),
			Vector2(0.014, 0.922), Vector2(0.014, 0.78)]:
		var ring := Turbines._ellipse(p.x + section.x, p.y, p.z, ry * section.y, rz * section.y)
		if last.is_empty():
			b.poly(ring, INK, Vector3.LEFT)
		else:
			Turbines._join(b, last, ring, tones.pop_front())
		last = ring
	b.poly(last, INK, Vector3.RIGHT)
	for j in [-1, 0, 1]:
		var y: float = p.y + j * ry * 0.31
		var span := rz * (0.778 if j == 0 else 0.708)
		b.beam(Vector3(p.x + 0.015, y, p.z - span), Vector3(p.x + 0.015, y, p.z + span),
			0.02, ry * 0.095, "#54717d")
