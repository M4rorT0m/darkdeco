extends RefCounted
## FORM: one broad entablature and a closed triangular roof, with a large stone
## sunrise relief on each pediment. No tiles, tiny capitals or glowing roof edges.
## LIGHT: AUREL BANK alone glows on the south frieze, with a local painted wash.
## KEEP-OUTS: columns end at cap_y(); every roof part stays above that seam.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")
const Paint = preload("res://tower/paint.gd")
const Letters = preload("res://press/letters.gd")


func build(b) -> void:
	b.fog = 1.0
	var cap := Plan.cap_y()
	var eave := Plan.eave_y()
	var ridge := Plan.ridge_y()
	# Three broad courses, not a row of small dentils. Roof and soffit stay dark.
	Kit.box(b, -57, 57, cap, eave, -38, 40, Kit.pier, 3.0)
	Kit.box(b, -58, 58, cap, cap + 0.9, -39, 41, Kit.edge)
	Kit.box(b, -58, 58, eave - 0.9, eave, -39, 41, Kit.edge)
	b.solid_box(Vector3(0, (cap + eave) * 0.5, 1), Vector3(114, eave - cap, 78))
	b.solid_box(Vector3(0, cap + 0.45, 1), Vector3(116, 0.9, 80))
	b.solid_box(Vector3(0, eave - 0.45, 1), Vector3(116, 0.9, 80))
	var profile := PackedVector2Array([
		Vector2(-58, eave), Vector2(58, eave), Vector2(0, ridge)
	])
	_profile(b, profile, -39, 41, Kit.stone)
	# The same triangular profile carries the roof collider for future city landings.
	var roof_points := PackedVector3Array()
	for p in profile:
		roof_points.append(Vector3(p.x, p.y, -39))
		roof_points.append(Vector3(p.x, p.y, 41))
	Kit.convex(b, roof_points)
	for z in [-39.1, 41.1]:
		# Narrow stone cornice following the triangle; the slopes are never lights.
		Kit.beam(b, Vector3(-58, eave, z), Vector3(0, ridge, z), 0.65, 0.65, Kit.edge)
		Kit.beam(b, Vector3(0, ridge, z), Vector3(58, eave, z), 0.65, 0.65, Kit.edge)
	_sunrise(b, eave, 41.04, 41.55)
	_sunrise(b, eave, -39.45, -39.04)

	Letters.emit(b, "AUREL BANK", Vector3(0, cap + 1.35, 40.12), Vector3.BACK,
		7.3, Plan.LIT_HOT, {"depth": 0.22, "side": Plan.DEEP, "track": 0.24})
	var source := Paint.segment(Vector3(-29, cap + 5.0, 40.5),
		Vector3(29, cap + 5.0, 40.5), 7.0, 0.34, Plan.LIT)
	Kit.spill(b, Vector3(-42, cap + 0.95, 40.04), Vector3(84, 0, 0),
		Vector3(0, 8.1, 0), Vector3.BACK, [source])


## A single graphic sunrise: seven broad tapered rays, one low central half-disc.
## These are shallow CLOSED stone reliefs, with no amber or emissive colouring.
func _sunrise(b, eave: float, z0: float, z1: float) -> void:
	var centre := Vector2(0, eave + 2.4)
	for i in 7:
		var a := deg_to_rad(5.0 + float(i) * 25.0)
		var c := deg_to_rad(25.0 + float(i) * 25.0)
		var pts := PackedVector2Array([
			centre + Vector2(cos(a) * 6.8, sin(a) * 3.3),
			centre + Vector2(cos(a) * 25.5, sin(a) * 10.5),
			centre + Vector2(cos(c) * 25.5, sin(c) * 10.5),
			centre + Vector2(cos(c) * 6.8, sin(c) * 3.3)
		])
		_profile(b, pts, z0, z1, Callable(self, "relief_col"))
	var sun := PackedVector2Array([centre + Vector2(-5.4, 0), centre + Vector2(5.4, 0)])
	for i in range(1, 13):
		var a := PI * float(i) / 12.0
		sun.append(centre + Vector2(cos(a) * 5.4, sin(a) * 2.5))
	_profile(b, sun, z0, z1 + 0.04, Callable(self, "relief_col"))


func relief_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.z) < 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.18)


## Extrude a counterclockwise XY profile through world z; every normal is explicit.
func _profile(b, pts: PackedVector2Array, z0: float, z1: float, shade) -> void:
	var south := PackedVector3Array()
	var north := PackedVector3Array()
	for p in pts:
		south.append(Vector3(p.x, p.y, z1))
		north.append(Vector3(p.x, p.y, z0))
	b.poly(south, shade, Vector3.BACK)
	b.poly(north, shade, Vector3.FORWARD)
	for i in pts.size():
		var j := (i + 1) % pts.size()
		var delta := pts[j] - pts[i]
		var n := Vector3(delta.y, -delta.x, 0).normalized()
		b.quad(north[i], north[j], south[j], south[i], shade, n)
