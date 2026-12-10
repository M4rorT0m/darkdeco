extends RefCounted
## Conformal turbine inserts: their upper surface follows the actual fender profile.
## The original open throat, fan and bullet remain, inside a rounded integrated housing.
const Nacelle = preload("res://speeder/engine.gd")
const SOURCE_FRONT := -3.38
const SOURCE_REAR := -1.05
const OUTER := [Vector2(-3.38, 0.50), Vector2(-3.34, 0.54), Vector2(-3.20, 0.54),
	Vector2(-3.12, 0.47), Vector2(-2.90, 0.43), Vector2(-1.28, 0.43), Vector2(-1.05, 0.39)]


static func build(world, geometry: Node3D, profile: Callable, side_offset: float, tourer := false) -> void:
	for side: float in [-1.0, 1.0]:
		for aft: bool in [false, true]:
			var engine := Node3D.new()
			engine.name = "%sTurbine%s" % ["Rear" if aft else "Front", "Right" if side > 0 else "Left"]
			geometry.add_child(engine)
			var b = world.new_builder(engine, "fitted_turbine")
			b.light = 0.0
			b.fog = 0.0
			var fitted := FittedBuilder.new()
			fitted.target = b
			fitted.profile = profile
			fitted.radius = _outer_radius
			fitted.side = side * side_offset
			fitted.aft = aft
			# Intake stays behind the fender tip. A longer rear insert fills the tourer's
			# former tandem-wheel arch, then tapers into the rounded tail.
			fitted.span = Vector2(2.28, 5.07) if tourer and aft else (
				Vector2(1.95, 4.00) if aft else Vector2(-3.74, -1.43))
			_build_insert(fitted)
			b.commit()


static func _outer_radius(x: float) -> float:
	for i in OUTER.size() - 1:
		if x <= OUTER[i + 1].x:
			return lerpf(OUTER[i].y, OUTER[i + 1].y,
				clampf((x - OUTER[i].x) / (OUTER[i + 1].x - OUTER[i].x), 0.0, 1.0))
	return OUTER[-1].y


static func _build_insert(b) -> void:
	# Dense longitudinal rings follow the fender's curve, including its rear return.
	# The original engine's long straight casing spans would bridge across that curve.
	var xs: Array[float] = []
	for i in 97:
		xs.append(lerpf(SOURCE_FRONT, SOURCE_REAR, float(i) / 96.0))
	for stop: Vector2 in OUTER:
		xs.append(stop.x)
	xs.sort()
	for i in xs.size() - 1:
		if xs[i + 1] - xs[i] < 0.00001:
			continue
		b.loft(Nacelle._ring(xs[i], 0.0, _outer_radius(xs[i])),
			Nacelle._ring(xs[i + 1], 0.0, _outer_radius(xs[i + 1])), _case_paint, false)
	b.poly(Nacelle._ring(SOURCE_REAR, 0.0, _outer_radius(SOURCE_REAR)), "#10181d", Vector3.RIGHT)
	# All parts receive the same deformation, so the lip, throat and fan stay joined.
	Nacelle._annulus(b, SOURCE_FRONT, 0.0, 0.445, 0.50, Nacelle._bezel, Vector3.LEFT)
	Nacelle._inner_throat(b, 0.0, SOURCE_FRONT, 0.445, -3.10, 0.405)
	b.poly(Nacelle._ring(-3.10, 0.0, 0.405), "#10181d", Vector3.LEFT)
	Nacelle._fan(b, 0.0)
	Nacelle._bullet(b, 0.0)
	# A restrained parting line distinguishes the insert from its painted cover.
	# No hanging struts or broad barrel bands interrupt the continuous silhouette.
	var x0 := -2.91
	var x1 := -2.88
	b.loft(Nacelle._ring(x0, 0.0, _outer_radius(x0) * 1.004),
		Nacelle._ring(x1, 0.0, _outer_radius(x1) * 1.004), "#263e48", false)
	Nacelle._annulus(b, x0, 0.0, _outer_radius(x0), _outer_radius(x0) * 1.004, "#263e48", Vector3.LEFT)
	Nacelle._annulus(b, x1, 0.0, _outer_radius(x1), _outer_radius(x1) * 1.004, "#263e48", Vector3.RIGHT)


static func _case_paint(p: Vector3, n: Vector3) -> Color:
	var c := Color("#172a34").lerp(Color("#38515b"), clampf((p.y - 0.18) / 1.05, 0.0, 1.0))
	return c.lerp(Color("#10181d"), maxf(0.0, -n.y) * 0.65)


class FittedBuilder extends RefCounted:
	var target
	var profile: Callable
	var radius: Callable
	var span: Vector2
	var side := 0.0
	var aft := false

	func point(p: Vector3) -> Vector3:
		var t := clampf((p.x - SOURCE_FRONT) / (SOURCE_REAR - SOURCE_FRONT), 0.0, 1.0)
		var x := lerpf(span.x, span.y, t)
		var f: Vector4 = profile.call(x)
		var normalized := Vector2(p.y - Nacelle.HEIGHT, p.z) / float(radius.call(p.x))
		var taper := lerpf(1.0, 0.14, smoothstep(0.78, 1.0, t))
		# The full upper half sits just inside the curved cover, with matching width.
		# The visible lower half is round and deeper on the long rear engine.
		var centre := f.y - f.z * 0.38
		var upper := maxf(0.015, f.y + f.z - 0.018 - centre)
		var bottom := 0.32 - (0.13 if aft else 0.095) * sin(PI * t)
		var lower := maxf(0.04, centre - bottom)
		var rise := upper if normalized.x >= 0.0 else lower
		return Vector3(x, centre + normalized.x * rise * taper,
			side + normalized.y * f.w * 0.92 * taper)

	func ring(source: PackedVector3Array) -> PackedVector3Array:
		var result := PackedVector3Array()
		for p in source:
			result.append(point(p))
		return result

	func loft(a: PackedVector3Array, c: PackedVector3Array, shade, caps := true) -> void:
		# Rebuild face normals after deformation; the builder paints the final surfaces.
		target.loft(ring(a), ring(c), shade, caps)

	func poly(points: PackedVector3Array, shade, normal: Vector3) -> void:
		target.poly(ring(points), shade, normal)

	func quad(a: Vector3, c: Vector3, d: Vector3, e: Vector3, shade, normal: Vector3) -> void:
		var pa := point(a)
		var pc := point(c)
		var pd := point(d)
		var pe := point(e)
		var mapped := (pc - pa).cross(pd - pa).normalized()
		if (c - a).cross(d - a).dot(normal) < 0.0:
			mapped = -mapped
		target.quad(pa, pc, pd, pe, shade, mapped)
