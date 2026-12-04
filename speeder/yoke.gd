extends RefCounted
## Open aircraft-style control yoke. Front -X, driver at +X and z=+0.55.
## Closed swept tubes form one continuous two-horn frame; grips are rounded sleeves.
const Z := 0.55
const SIDES := 16
const METAL := Color("#526c76")
const DARK := Color("#14232b")


static func build(b) -> void:
	# A short stepped column comes out of the suspended dashboard above the knees.
	_sweep(b, PackedVector3Array([Vector3(0.28, 1.32, Z), Vector3(0.85, 1.37, Z)]),
		PackedFloat32Array([0.026, 0.026]), _metal, false)
	_sweep(b, PackedVector3Array([Vector3(0.65, 1.352, Z), Vector3(0.73, 1.359, Z)]),
		PackedFloat32Array([0.058, 0.048]), _hub_paint, false)
	_sweep(b, PackedVector3Array([Vector3(0.75, 1.361, Z), Vector3(0.82, 1.368, Z)]),
		PackedFloat32Array([0.037, 0.037]), _metal, false)

	var path := PackedVector3Array([
		Vector3(0.96, 1.60, Z - 0.25), Vector3(0.955, 1.56, Z - 0.270),
		Vector3(0.94, 1.48, Z - 0.275), Vector3(0.91, 1.405, Z - 0.255),
		Vector3(0.88, 1.36, Z - 0.205), Vector3(0.855, 1.335, Z - 0.11),
		Vector3(0.85, 1.335, Z),
		Vector3(0.855, 1.335, Z + 0.11), Vector3(0.88, 1.36, Z + 0.205),
		Vector3(0.91, 1.405, Z + 0.255), Vector3(0.94, 1.48, Z + 0.275),
		Vector3(0.955, 1.56, Z + 0.270), Vector3(0.96, 1.60, Z + 0.25),
	])
	var radii := PackedFloat32Array()
	for _i in path.size():
		radii.append(0.025)
	_sweep(b, path, radii, _metal)

	for side: float in [-1.0, 1.0]:
		var grip := PackedVector3Array([
			Vector3(0.906, 1.397, Z + side * 0.248),
			Vector3(0.925, 1.435, Z + side * 0.268),
			Vector3(0.94, 1.48, Z + side * 0.275),
			Vector3(0.955, 1.56, Z + side * 0.270),
			Vector3(0.96, 1.60, Z + side * 0.25),
			Vector3(0.961, 1.618, Z + side * 0.238),
		])
		_sweep(b, grip, PackedFloat32Array([0.026, 0.037, 0.041, 0.041, 0.034, 0.006]), _grip_paint)
		# One small thumb control on each grip, seated into its rear-facing surface.
		var thumb := Vector3(0.988, 1.565, Z + side * 0.264)
		b.loft(_octagon(thumb, 0.017, 0.012), _octagon(thumb + Vector3(0.012, 0, 0), 0.014, 0.010), "#69858d")

	# The compact hub covers the continuous frame's middle and meets the column.
	b.loft(_octagon(Vector3(0.80, 1.36, Z), 0.078, 0.102),
		_octagon(Vector3(0.93, 1.36, Z), 0.066, 0.090), _hub_paint)
	b.loft(_octagon(Vector3(0.927, 1.36, Z), 0.052, 0.070),
		_octagon(Vector3(0.938, 1.36, Z), 0.052, 0.070), "#192c35")
	# A simple stepped deco emblem, readable without lettering or tiny fasteners.
	for i in 3:
		var half_h := 0.026 if i == 1 else 0.018
		var z := Z + float(i - 1) * 0.023
		b.box(Vector3(0.936, 1.36 - half_h, z - 0.004),
			Vector3(0.942, 1.36 + half_h, z + 0.004), "#78929a")


static func _octagon(centre: Vector3, half_h: float, half_w: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for i in 8:
		var a := TAU * float(i) / 8.0 + PI / 8.0
		ring.append(centre + Vector3(0, sin(a) * half_h, cos(a) * half_w))
	return ring


## A closed tube with a stable X-oriented frame, rounded bends and explicit end caps.
static func _sweep(b, controls: PackedVector3Array, control_radii: PackedFloat32Array,
		shade: Callable, smooth: bool = true) -> void:
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var steps := 5 if smooth else 1
	for i in controls.size() - 1:
		var p0 := controls[maxi(i - 1, 0)]
		var p1 := controls[i]
		var p2 := controls[i + 1]
		var p3 := controls[mini(i + 2, controls.size() - 1)]
		for j in steps:
			var t := float(j) / float(steps)
			path.append(p1.cubic_interpolate(p2, p0, p3, t) if smooth else p1.lerp(p2, t))
			radii.append(lerpf(control_radii[i], control_radii[i + 1], t))
	path.append(controls[-1])
	radii.append(control_radii[-1])
	var rings: Array[PackedVector3Array] = []
	var tangents := PackedVector3Array()
	for i in path.size():
		var tangent := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var hint := Vector3.RIGHT if absf(tangent.x) < 0.8 else Vector3.UP
		var u := (hint - tangent * hint.dot(tangent)).normalized()
		var v := tangent.cross(u).normalized()
		var ring := PackedVector3Array()
		for k in SIDES:
			var angle := TAU * float(k) / float(SIDES)
			ring.append(path[i] + radii[i] * (u * cos(angle) + v * sin(angle)))
		rings.append(ring)
		tangents.append(tangent)
	b.poly(rings[0], shade, -tangents[0])
	b.poly(rings[-1], shade, tangents[-1])
	for i in rings.size() - 1:
		for k in SIDES:
			var j := (k + 1) % SIDES
			var n := ((rings[i][k] + rings[i][j]) * 0.5 - path[i]).normalized()
			b.quad(rings[i][k], rings[i + 1][k], rings[i + 1][j], rings[i][j], shade, n)


static func _metal(p: Vector3, n: Vector3) -> Color:
	return Color("#314a56").lerp(METAL, clampf((p.y - 1.30) / 0.30, 0.0, 1.0) * 0.55 + maxf(n.y, 0.0) * 0.25)


static func _hub_paint(_p: Vector3, n: Vector3) -> Color:
	return Color("#263c48").lerp(Color("#496672"), maxf(0.0, n.y) * 0.50 + maxf(0.0, n.x) * 0.20)


static func _grip_paint(p: Vector3, n: Vector3) -> Color:
	return DARK.lerp(Color("#304752"), clampf((p.y - 1.40) / 0.22, 0.0, 1.0) * 0.45 + maxf(0.0, n.x) * 0.16)
