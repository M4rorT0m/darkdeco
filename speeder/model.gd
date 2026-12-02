extends RefCounted
## Twin-turbine roadster study. Nose -X, tail +X; a reusable assembly for later flight.
const Body = preload("res://speeder/body.gd")
const Nacelle = preload("res://speeder/engine.gd")
const Windscreen = preload("res://speeder/windscreen.gd")
const RearLights = preload("res://speeder/rear_lights.gd")
const DEEP := Color("#10181d")
const TRIM := Color("#6f8b93")


static func build(world, vehicle: Node3D) -> Node3D:
	var b = world.new_builder(vehicle, "speeder_body")
	b.light = 0.0
	Body.build(b)
	for side: float in [-1.0, 1.0]:
		Nacelle.build(b, side)
		_fender(b, side)
	_cockpit(b)
	_bumper(b)
	RearLights.housings(b)
	b.commit()
	Windscreen.build(world, vehicle)
	return RearLights.build(world, vehicle)


static func _cockpit(b) -> void:
	for z: float in [-0.55, 0.55]:
		# Broad, rounded seat backs and headrest fairings keep the cockpit legible.
		_pod(b, [Vector4(1.70, 1.40, 0.015, 0.015), Vector4(1.90, 1.45, 0.32, 0.33),
			Vector4(2.12, 1.45, 0.34, 0.35), Vector4(2.45, 1.38, 0.21, 0.29),
			Vector4(2.78, 1.26, 0.015, 0.015)], z, Body.paint)
		b.prism_z(PackedVector2Array([Vector2(0.65, 0.75), Vector2(1.64, 0.75),
			Vector2(1.64, 0.98), Vector2(0.76, 1.02), Vector2(0.65, 0.95)]),
			-z - 0.38, -z + 0.38, "#17262d")
		var back := PackedVector2Array([Vector2(1.48, 0.95), Vector2(1.55, 1.62),
			Vector2(1.66, 1.76), Vector2(1.82, 1.76), Vector2(1.91, 1.65), Vector2(1.83, 0.95)])
		b.prism_z(back, -z - 0.38, -z + 0.38, "#17262d")
		b.prism_z(PackedVector2Array([Vector2(1.476, 1.09), Vector2(1.54, 1.59),
			Vector2(1.62, 1.66), Vector2(1.65, 1.60), Vector2(1.58, 1.08)]),
			-z - 0.29, -z + 0.29, "#2c424a")
	# Recessed dash under the glass; one restrained instrument strip and a steering yoke.
	b.box(Vector3(0.12, 1.03, -0.94), Vector3(0.38, 1.27, 0.94), "#233740")
	b.box(Vector3(0.381, 1.16, 0.27), Vector3(0.39, 1.20, 0.75), "#8a633e")
	b.beam(Vector3(0.35, 1.16, 0.55), Vector3(0.64, 1.34, 0.55), 0.055, 0.055, DEEP)
	b.beam(Vector3(0.64, 1.34, 0.30), Vector3(0.64, 1.34, 0.80), 0.055, 0.055, TRIM)
	b.box(Vector3(0.54, 0.75, -0.10), Vector3(1.63, 1.05, 0.10), "#233740")
	# Two fine rear aerials, kept well below the scale of the surrounding city.
	for z: float in [-0.24, 0.24]:
		var shell_y := Body.point(2.55, z / Body.section(2.55).z, true).y
		var base := Vector3(2.55, shell_y - 0.01, z)
		b.beam(base, base + Vector3(0.15, 0.92 if z > 0 else 0.72, 0), 0.018, 0.018, "#263b45")


static func _fender(b, side: float) -> void:
	# Thin swept outriggers frame the hanging engines; they do not cover the turbines.
	var sections := [Vector4(-3.48, 0.69, 0.025, 0.035), Vector4(-3.10, 0.77, 0.065, 0.11),
		Vector4(-2.50, 0.88, 0.08, 0.13), Vector4(-1.75, 0.96, 0.10, 0.17),
		Vector4(-1.00, 0.88, 0.18, 0.23), Vector4(0.80, 0.70, 0.18, 0.18),
		Vector4(2.25, 0.75, 0.13, 0.10), Vector4(2.72, 0.79, 0.01, 0.01)]
	_pod(b, sections, side * 1.43, Body.paint)
	# Three broad streamlining grooves under the cockpit, laid into the flank.
	for y: float in [0.61, 0.70, 0.79]:
		b.beam(Vector3(-0.15, y, side * 1.506), Vector3(1.70, y + 0.015, side * 1.506),
			0.022, 0.027, "#1c3038")
	# A small lamp at each cowl shoulder, with a warm painted bezel.
	b.beam(Vector3(-1.48, 0.95, side * 1.35), Vector3(-1.48, 1.23, side * 1.35), 0.055, 0.055, DEEP)
	_pod(b, [Vector4(-1.65, 1.23, 0.155, 0.155), Vector4(-1.39, 1.23, 0.145, 0.145)], side * 1.35, "#243740")
	_pod(b, [Vector4(-1.671, 1.23, 0.134, 0.134), Vector4(-1.652, 1.23, 0.134, 0.134)], side * 1.35, "#8a633e")
	_pod(b, [Vector4(-1.677, 1.23, 0.103, 0.103), Vector4(-1.673, 1.23, 0.103, 0.103)], side * 1.35, "#f6c27a")


static func _bumper(b) -> void:
	var points := [Vector3(-3.28, 0.77, -1.48), Vector3(-3.51, 0.65, -1.28),
		Vector3(-3.54, 0.65, -0.35), Vector3(-3.62, 0.69, 0.0),
		Vector3(-3.54, 0.65, 0.35), Vector3(-3.51, 0.65, 1.28), Vector3(-3.28, 0.77, 1.48)]
	for i in points.size() - 1:
		b.beam(points[i], points[i + 1], 0.13, 0.085, "#263b45")
	_pod(b, [Vector4(-3.71, 0.72, 0.03, 0.22), Vector4(-3.60, 0.74, 0.11, 0.29),
		Vector4(-3.29, 0.77, 0.11, 0.24), Vector4(-3.14, 0.78, 0.02, 0.07)], 0.0, Body.paint)
	b.box(Vector3(-3.724, 0.706, -0.18), Vector3(-3.714, 0.74, 0.18), "#6f8b93")


## Closed longitudinal elliptical pod. No interior caps between connected rings.
static func _pod(b, sections: Array, z: float, shade) -> void:
	var rings: Array[PackedVector3Array] = []
	for section: Vector4 in sections:
		var ring := PackedVector3Array()
		for k in 48:
			var angle := TAU * float(k) / 48.0
			ring.append(Vector3(section.x, section.y + sin(angle) * section.z, z + cos(angle) * section.w))
		rings.append(ring)
	b.poly(rings[0], shade, Vector3.LEFT)
	b.poly(rings[-1], shade, Vector3.RIGHT)
	for i in rings.size() - 1:
		for k in 48:
			var j := (k + 1) % 48
			var a := rings[i][k]
			var c := rings[i + 1][k]
			var d := rings[i + 1][j]
			var e := rings[i][j]
			var n := (c - a).cross(e - a).normalized()
			b.quad(a, c, d, e, shade, n)
