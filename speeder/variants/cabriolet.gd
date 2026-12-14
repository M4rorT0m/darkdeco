extends Node3D
## Atlas in model coordinates, nose toward -X. Only the hinges and fabric
## transforms move. All panels, window frames and bows are built once.
const ROOF_SECONDS := 3.25
const DOOR_SECONDS := 0.82
const SWING := deg_to_rad(72.0)
const ROOT := Vector3(4.20, 1.56, 0.0)
const LINK := 0.918
const HALF := 1.12
const INK := Color("#101d26")
const CLOTH := Color("#253e4a")
const SKY := Color("#44606a")
const PIPING := Color("#67828b")
const STEEL := Color("#a5bdc0")
const Profile = preload("res://speeder/variants/profile.gd")

var roof_amount := 0.0
var door_amount := 0.0
var roof_closed := false
var doors_open := false

var _left: Node3D
var _right: Node3D
var _leaves: Array[Node3D] = []
var _skins: Array[Node3D] = []
var _bows: Array[Node3D] = []
var _cover: Node3D
var _screen: Node3D
var _apron: Node3D
var _rear_sail: Node3D
var _side_sail: Node3D
var _arms: Node3D


func setup(world, geometry: Node3D) -> void:
	name = "FoldingTop"
	geometry.add_child(self)
	_left = geometry.get_node("DriverDoor")
	_right = geometry.get_node("PassengerDoor")
	for i in 4:
		_leaves.append(_leaf(world, i))
	for i in 5:
		_bows.append(_bow(world, i))
	_cover = _headliner(world)
	_make_back(world)
	_make_arms(world)
	set_pose(0.0, 0.0)


func set_pose(roof: float, doors: float) -> void:
	roof_amount = clampf(roof, 0.0, 1.0)
	door_amount = clampf(doors, 0.0, 1.0)
	roof_closed = roof_amount >= 0.5
	doors_open = door_amount >= 0.5
	_pose_roof()
	_pose_doors()


func door_moving() -> bool:
	return door_amount != (1.0 if doors_open else 0.0)


func advance(delta: float) -> void:
	var target := 1.0 if roof_closed else 0.0
	if roof_amount != target:
		roof_amount = move_toward(roof_amount, target, delta / ROOF_SECONDS)
		_pose_roof()
	target = 1.0 if doors_open else 0.0
	if door_amount != target:
		door_amount = move_toward(door_amount, target, delta / DOOR_SECONDS)
		_pose_doors()


func _pose_doors() -> void:
	var angle := SWING * smoothstep(0.0, 1.0, door_amount)
	_left.rotation.y = -angle
	_right.rotation.y = angle


static func _direction(angle: float) -> Vector3:
	return Vector3(cos(angle), sin(angle), 0.0)


func _pose_roof() -> void:
	var t := roof_amount
	# Unfold the two opposing pairs in sequence, then raise the main bow.
	# The header passes above the hat and drops onto the screen only at the end.
	var lift := smoothstep(0.40, 0.97, t)
	var arm := lerpf(0.094, 1.962, lift)
	var heel := Vector3(lerpf(4.24, 4.525, lift), 1.505, 0.0)
	var base := Vector3(lerpf(4.11, 2.69, lift), heel.y, 0.0)
	var rear := ROOT + 0.90 * _direction(arm)
	var angles := [
		PI - 0.08,
		lerpf(0.043, PI - 0.015, smoothstep(0.185, 0.755, t)),
		lerpf(PI - 0.043, PI + 0.045, smoothstep(0.40, 0.96, t)),
		lerpf(0.043, PI + 0.04, smoothstep(0.0, 0.47, t)) + 0.03 * smoothstep(0.84, 1.0, t)
	]
	var point := rear
	var tension := smoothstep(0.58, 0.93, t)
	for i in 4:
		var step := LINK * _direction(angles[i])
		var panel := _leaves[i]
		# Compress only the cloth crown when folded. The side links keep their
		# length and each adjacent pair shares an actual transverse pivot.
		panel.position = point + step
		panel.rotation.z = angles[i] - PI
		_skins[i].scale.y = lerpf(0.32, 1.0, tension)
		_bows[i].position = point
		_bows[i].get_node("Crown").scale.y = _skins[i].scale.y
		point += step
	_bows[4].position = point
	_bows[4].get_node("Crown").scale.y = _skins[3].scale.y
	_cover.scale.y = lerpf(1.0, 0.28, smoothstep(0.0, 0.28, t))
	_arms.position = ROOT
	_arms.rotation.z = arm

	# A rigid rear light pivots with the last bow. Only the fabric below it
	# takes up the slack as the hem slides across the rear deck.
	var down := (heel - rear).normalized()
	var back_frame := Basis(down, Vector3(-down.y, down.x, 0.0), Vector3.BACK)
	_screen.transform = Transform3D(back_frame, rear)
	_apron.transform = Transform3D(back_frame, rear + down * 0.62)
	_apron.scale.x = rear.distance_to(heel) - 0.62
	# The side curtain reaches the next bow. Its front hem slides back
	# behind the bench as the two cuts fold along their shared diagonal.
	var corner := _bows[1].position
	_rear_sail.transform = Transform3D(Basis(base - rear, heel - rear, Vector3.BACK), rear)
	_side_sail.transform = Transform3D(Basis(corner - rear, base - rear, Vector3.BACK), rear)


func _part(label: String) -> Node3D:
	var part := Node3D.new()
	part.name = label
	add_child(part)
	return part


func _builder(world, part: Node3D):
	var b = world.new_builder(part, "atlas_top")
	b.light = 0.0
	b.fog = 0.0
	return b


# Transverse fabric stations, from the valance to the crown. The underside
# has its own dark lining, so the cockpit stays readable with the top up.
static func _arch(x: float, sag: float, bow: bool) -> PackedVector3Array:
	var points := PackedVector3Array()
	var w := HALF + (0.008 if bow else 0.0)
	for i in 21:
		var t := float(i - 10) / 10.0
		var h := 0.036 + (0.10 - sag) * (1.0 - t * t) + 0.009 * (1.0 - pow(t, 8))
		points.append(Vector3(x, h + (0.009 if bow else 0.0), t * w))
	for i in 21:
		var t := float(10 - i) / 10.0
		var h := 0.086 * (1.0 - t * t) - 0.03 - 0.016 * pow(t, 8)
		points.append(Vector3(x, h - (0.01 if bow else 0.0), t * w))
	return points


static func _canvas(p: Vector3, n: Vector3) -> Color:
	if n.y < -0.5:
		return INK
	var z := absf(p.z) / HALF
	var shade := CLOTH.lerp(SKY, 0.45 * (1.0 - z * z))
	var raised := 1.0 - smoothstep(0.0, 0.20, minf(p.x, LINK - p.x))
	return shade.lerp(SKY, 0.38 * raised).lerp(INK, smoothstep(0.91, 1.0, z) * 0.55)


func _leaf(world, i: int) -> Node3D:
	var part := _part("Canvas%d" % i)
	var skin := Node3D.new()
	skin.name = "Fabric"
	part.add_child(skin)
	_skins.append(skin)
	var b = _builder(world, skin)
	var prev := PackedVector3Array()
	for k in 7:
		var f := float(k) / 6.0
		var ring := _arch(LINK * f, 0.016 * sin(PI * f), false)
		if k == 0:
			b.poly(ring, CLOTH, Vector3.LEFT)
		else:
			b.loft(prev, ring, _canvas, false)
		prev = ring
	b.poly(prev, CLOTH, Vector3.RIGHT)
	b.commit()
	# The padded side rails keep their thickness in the stack. Alternating
	# knuckles lie on different sides of each pin so they can fold past it.
	b = _builder(world, part)
	for s: float in [-1.0, 1.0]:
		var edge := Vector3(0, 0.0, s * (HALF + 0.01 * (i % 2)))
		b.beam(edge, edge + Vector3.RIGHT * LINK, 0.064, 0.088, INK)
		edge.z += s * 0.029
		b.beam(edge, edge + Vector3.RIGHT * LINK, 0.025, 0.031, "#4e6b76")
		edge += Vector3(0.0, 0.007, s * 0.014)
		b.beam(edge, edge + Vector3.RIGHT * LINK, 0.014, 0.009, "#94b1b8")
	b.commit()
	return part


func _headliner(world) -> Node3D:
	# The padded underside of the header rolls over the bundle when stowed.
	var part := Node3D.new()
	part.name = "HeaderRoll"
	_leaves[3].add_child(part)
	var b = _builder(world, part)
	Profile.sweep(b, [Vector4(-0.034, -0.025, 0.03, 1.045),
		Vector4(0.064, -0.052, 0.082, 1.123), Vector4(0.45, -0.055, 0.09, 1.139),
		Vector4(0.836, -0.05, 0.08, 1.11), Vector4(0.97, -0.022, 0.032, 1.035)],
		0.0, _padding, 4.0)
	for s: float in [-1.0, 1.0]:
		var prev := Vector3(-0.038, 0.0, s * 0.76)
		for p: Vector2 in [Vector2(-0.031, -0.067), Vector2(0.066, -0.134),
			Vector2(0.45, -0.143), Vector2(0.83, -0.128), Vector2(0.96, -0.062), Vector2(0.97, 0.0)]:
			var next := Vector3(p.x, p.y, s * 0.76)
			b.beam(prev, next, 0.06, 0.018, "#526d79")
			prev = next
	b.commit()
	return part


static func _padding(p: Vector3, n: Vector3) -> Color:
	return INK.lerp(CLOTH, clampf(-n.y * 0.84 + 0.16 * absf(p.z), 0.0, 1.0))


func _bow(world, i: int) -> Node3D:
	var part := _part("Header" if i == 4 else "Bow%d" % i)
	var crown := Node3D.new()
	crown.name = "Crown"
	part.add_child(crown)
	var b = _builder(world, crown)
	var r := 0.041 if i in [0, 4] else 0.023
	b.loft(_arch(-r, 0.0, true), _arch(r, 0.0, true), "#39535f")
	if i in [0, 4]:
		b.beam(Vector3(0, 0.034, -HALF), Vector3(0, 0.034, HALF), 0.069, 0.109, CLOTH)
	b.commit()
	b = _builder(world, part)
	for side: float in [-1.0, 1.0]:
		_pin(b, Vector3(0, 0, side * (HALF + 0.045)), 0.035)
	if i == 4:
		b.beam(Vector3(0, -0.01, -HALF), Vector3(0, -0.01, HALF), 0.094, 0.056, INK)
		b.beam(Vector3(-0.049, 0.009, -HALF), Vector3(-0.049, 0.009, HALF), 0.016, 0.024, PIPING)
	b.commit()
	return part


static func _pin(b, center: Vector3, radius: float) -> void:
	var ring := PackedVector3Array()
	var cap := PackedVector3Array()
	for j in 12:
		var point := center + radius * _direction(TAU * j / 12.0)
		ring.append(point - Vector3.BACK * 0.021)
		cap.append(point + Vector3.BACK * 0.021)
	b.loft(ring, cap, STEEL)


func _make_arms(world) -> void:
	_arms = _part("LandauIrons")
	var b = _builder(world, _arms)
	for s: float in [-1.0, 1.0]:
		var offset := Vector3(0, 0, s * 1.166)
		var knee := offset + Vector3(0.45, 0.064, 0)
		var end := offset + Vector3.RIGHT * 0.90
		for p: Vector3 in [offset, end]:
			b.beam(p, knee, 0.036, 0.043, PIPING)
			b.beam(p + Vector3.BACK * s * 0.016, knee + Vector3.BACK * s * 0.016, 0.023, 0.018, STEEL)
			_pin(b, p, 0.052)
		_pin(b, knee, 0.035)
	b.commit()


func _make_back(world) -> void:
	_screen = _part("RearWindow")
	var b = _builder(world, _screen)
	# Window surround in local coordinates, X running down the sloping back.
	b.box(Vector3(-0.02, -0.024, -HALF), Vector3(0.157, 0.024, HALF), CLOTH)
	b.box(Vector3(0.52, -0.024, -HALF), Vector3(0.625, 0.024, HALF), CLOTH)
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(0.15, -0.024, 0.90 * s - 0.22), Vector3(0.53, 0.024, 0.90 * s + 0.22), CLOTH)
		b.beam(Vector3(0.15, 0.005, s * 0.68), Vector3(0.53, 0.005, s * 0.68), 0.035, 0.069, INK)
	for x: float in [0.15, 0.53]:
		b.beam(Vector3(x, 0.005, -0.698), Vector3(x, 0.005, 0.698), 0.036, 0.069, INK)
		b.beam(Vector3(x, 0.041, -0.697), Vector3(x, 0.041, 0.697), 0.013, 0.008, PIPING)
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color("#84a7b055")
	b.target = b.custom_buffer(glass)
	b.box(Vector3(0.15, -0.006, -0.68), Vector3(0.53, 0.006, 0.68), "#95b5bd")
	b.commit()

	_apron = _part("RearApron")
	b = _builder(world, _apron)
	b.box(Vector3(0, -0.023, -HALF), Vector3(1.0, 0.023, HALF), CLOTH)
	b.box(Vector3(0.87, 0.015, -HALF), Vector3(0.91, 0.032, HALF), PIPING)
	b.commit()
	_rear_sail = _sail(world, "RearQuarter")
	_side_sail = _sail(world, "SideQuarter", true)


static func _sail_paint(p: Vector3, n: Vector3, side: bool) -> Color:
	if p.z * n.z <= 0.0:
		return INK
	# Match the falloff at the shared diagonal, from the bow to the belt.
	var drop := p.y if side else p.x + p.y
	return CLOTH.lerp(INK, 0.42 * drop)


func _sail(world, label: String, side := false) -> Node3D:
	var part := _part(label)
	var b = _builder(world, part)
	# Unit coordinates follow the two moving edges of each panel. Cut
	# the opening and its narrow binding together so they fold as one.
	var cut := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN])
	var binding := PackedVector2Array()
	if side:
		cut.resize(1)
		for i in 17:
			var p := Vector2.RIGHT.bezier_interpolate(Vector2(0.635, 0.018),
				Vector2(0.475, 0.465), Vector2.DOWN, float(i) / 16.0)
			cut.append(p)
			binding.append(p * 0.992)
		for i in range(cut.size() - 1, 0, -1):
			binding.append(cut[i] * 0.972)
	for s: float in [-1.0, 1.0]:
		b.prism_z(cut, -s * 1.081, -s * 1.113, _sail_paint.bind(side))
		if side:
			b.prism_z(binding, -s * 1.109, -s * 1.12, PIPING)
	b.commit()
	return part
