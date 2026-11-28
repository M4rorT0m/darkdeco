extends RefCounted
## Junction massing study: nine complete buildings, including roofs and reverse faces.
## Bank geometry is inherited from the original diagonal railway, not an invented street.
## All colours are final painted values; no lamp receptivity, procedural noise or PBR.
## Collision layer 2 = buildings, while the junction's floors use layer 1.

const BANK_SLOPE := 0.666061
const NEAR_BANK := 77.054
const FAR_BANK := 185.191
const BOTTOM := -220.0
var b
var buildings := 0


func build(builder) -> void:
	b = builder
	b.fog = 0.0
	b.light = 0.0
	# Two west-side buildings. The outer front is moved towards the viewer because the
	# diagonal bank already reaches d13.78 at x-95: a d15 front would invert that corner.
	_house("WestOuter", _near(-95, -53, -25), [72.0, 96.0, 119.0], 0,
		{"front": "#0e151b", "back": "#17242c", "left": "#11191f", "right": "#1b2931", "top": "#26353c"})
	_house("WestCorner", _near(-53, -14.45, 15), [89.0, 112.0, 133.0], 1,
		{"front": "#0f161c", "back": "#1a2932", "left": "#10171d", "right": "#18252d", "top": "#293940"})
	# The original facade remains at x-14.4, with the complete west body 5 cm behind it.
	# West face of EastCorner is x23.8;
	# its rear corner is (23.8, d92.906). The ground-level path can wrap around it.
	_house("EastCorner", _near(23.8, 62, 25), [83.0, 111.0, 138.0], 2,
		{"front": "#17242c", "back": "#1b2a32", "left": "#10171d", "right": "#16232b", "top": "#293940"})
	_house("EastMiddle", _near(62, 102, 30), [63.0, 88.0, 105.0], 3,
		{"front": "#15222a", "back": "#1c2d36", "left": "#121d23", "right": "#1a2932", "top": "#2a3a43"})
	_house("EastOuter", _near(102, 139, 35), [52.0, 69.0, 85.0], 4,
		{"front": "#18262e", "back": "#21333f", "left": "#15232b", "right": "#1c2d36", "top": "#2d414c"})
	# Four complete opposing buildings. Their bank-facing walls stay on w=61, so the
	# canyon is 90 metres wide normal to the railway. All extend farther away from it.
	_house("FarWest", _far(-100, -43, 43), [53.0, 70.0, 86.0], 5,
		{"front": "#2a3f4d", "back": "#233742", "left": "#233742", "right": "#324957", "top": "#3b5260"})
	_house("FarCrown", _far(-43, 15, 53), [78.0, 105.0, 131.0], 6,
		{"front": "#273b46", "back": "#21333f", "left": "#233742", "right": "#304654", "top": "#374f5d"})
	_house("FarMiddle", _far(15, 72, 38), [63.0, 81.0, 103.0], 7,
		{"front": "#2c424f", "back": "#253b47", "left": "#273b46", "right": "#324957", "top": "#3b5260"})
	_house("FarEast", _far(72, 130, 48), [83.0, 108.0, 136.0], 8,
		{"front": "#2a3f4d", "back": "#233742", "left": "#243a46", "right": "#344d5b", "top": "#3e5562"})
	print("[junction] %d complete buildings, roofs/back faces, building collision layer 2" % buildings)


static func _near(x0: float, x1: float, front_d: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, front_d), Vector2(x1, front_d),
		Vector2(x1, NEAR_BANK + BANK_SLOPE * x1), Vector2(x0, NEAR_BANK + BANK_SLOPE * x0)])


static func _far(x0: float, x1: float, depth_m: float) -> PackedVector2Array:
	var d0 := FAR_BANK + BANK_SLOPE * x0
	var d1 := FAR_BANK + BANK_SLOPE * x1
	return PackedVector2Array([Vector2(x0, d0), Vector2(x1, d1), Vector2(x1, d1 + depth_m), Vector2(x0, d0 + depth_m)])


func _house(label: String, footprint: PackedVector2Array, heights: Array, variant: int, colors: Dictionary) -> void:
	buildings += 1
	var shade := colors.duplicate()
	shade["all"] = colors["front"]
	shade["bottom"] = colors["front"]
	shade["fog"] = 0.0
	shade["light"] = 0.0
	if variant == 1:
		_west_corner_base(label, float(heights[0]), shade)
	elif variant == 2:
		_east_corner_base(label, footprint, float(heights[0]), shade)
	else:
		_mass(label, footprint, BOTTOM, float(heights[0]), shade)
	_decorate(footprint, 0.0, float(heights[0]), variant, variant >= 5)
	# Inset asymmetric crowns give a distinct skyline in every direction. Every tier
	# has a real roof, side faces and bottom; no ray-extruded or one-sided stage flats.
	var plan := footprint
	for tier in 2:
		plan = _inset(plan, 0.16 + float((variant + tier) % 3) * 0.035,
			Vector2(1.2 if variant % 2 == 0 else -1.2, 0.7 if variant % 3 == 0 else -0.7))
		_mass(label + "Crown%d" % tier, plan, float(heights[tier]) - 0.05, float(heights[tier + 1]), shade)
		_decorate(plan, float(heights[tier]), float(heights[tier + 1]), variant + tier + 10, variant >= 5)
	# A few strong piers are building masses, not repeated modelled ornaments.
	# Keep every projection above the walker: ground-level corners remain clear.
	for side in 4:
		if (variant == 2 and side == 3) or (variant == 1 and side == 1):
			continue # The original facades own both main-alley faces.
		if variant % 2 == 0 or side % 2 == 0:
			var a := _world(footprint[side])
			var c := _world(footprint[(side + 1) % 4])
			var dirv := (c - a).normalized()
			var outward := dirv.cross(Vector3.UP).normalized()
			for t in [0.23, 0.72]:
				var center: Vector3 = a.lerp(c, t)
				var half_width := 0.9 if variant < 5 else 1.3
				var front0 := center - dirv * half_width + outward * 0.65
				var front1 := center + dirv * half_width + outward * 0.65
				var back0 := center - dirv * half_width - outward * 0.05
				var back1 := center + dirv * half_width - outward * 0.05
				var fin := PackedVector2Array([_plan(back0), _plan(back1), _plan(front1), _plan(front0)])
				# All caps are explicit even when touching the larger body.
				var fin_shade := {"all": "#29353b" if variant < 5 else "#344d5b",
					"left": "#344248" if variant < 5 else "#3b5260", "top": "#35464e",
					"fog": 0.0, "light": 0.0}
				_mass(label + "Pier", fin, 6.2, float(heights[0]) - 2.5, fin_shade)


## The original stairs, landing and door occupy a real recess in this body:
## x23.8..35, d75.9..92, y-0.2..18. The doorway panel ends at x34.853/d91.
## Above the low original podium, the recess already starts at d61/y5.42; a tall
## wall in that strip would hide the original landing and doorway from the approach.
## Decompose the concave lower plan into THREE convex masses plus the low podium.
## A single convex collider around a notched outline would silently fill the recess.
func _east_corner_base(label: String, footprint: PackedVector2Array, high: float, shade: Dictionary) -> void:
	_mass(label + "Foundation", footprint, BOTTOM, -0.2, shade)
	# Shift the southern main-alley wall 3 cm into the building. The reused junction
	# podium is exactly x23.8 at d61..75.9, so it must remain the visible surface.
	var south := PackedVector2Array([Vector2(23.83, 25), Vector2(62, 25), Vector2(62, 61), Vector2(23.83, 61)])
	var core := PackedVector2Array([Vector2(35, 61), Vector2(62, 61), Vector2(62, 92), Vector2(35, 92)])
	var podium := PackedVector2Array([Vector2(23.83, 61), Vector2(35, 61), Vector2(35, 75.9), Vector2(23.83, 75.9)])
	var north := PackedVector2Array([Vector2(23.8, 92), Vector2(62, 92),
		Vector2(62, NEAR_BANK + BANK_SLOPE * 62), Vector2(23.8, NEAR_BANK + BANK_SLOPE * 23.8)])
	_mass(label + "RecessSouth", south, -0.2, 18.0, shade)
	_mass(label + "RecessCore", core, -0.2, 18.0, shade)
	_mass(label + "RecessNorth", north, -0.2, 18.0, shade)
	_mass(label + "BehindOriginalPodium", podium, -0.2, 5.40, shade)
	# A real ceiling closes the pocket above the original 14.2 m-high alcove frame.
	_mass(label + "AboveRecess", footprint, 18.0, high, shade)


## The original left tower is stepped in plan: its front is d53.44, its upper side
## x-15.333, and its wider base side x-14.366. A flat x-14.45 replacement in front
## of those planes hides the chamfer, the lower windows and the entire rear tower.
## Keep complete convex bodies behind those measured faces. The first setback is
## deliberately x-23.6 (rather than merely -18.05): this also clears the lower front
## at u90/d53.44. The base can widen only behind its chamfer, below its y3.58 edge.
func _west_corner_base(label: String, high: float, shade: Dictionary) -> void:
	_mass(label + "BehindNearFacades", _near(-53, -23.6, 15), BOTTOM, high, shade)
	var rear := PackedVector2Array([Vector2(-23.6, 53.5), Vector2(-15.78, 53.5), Vector2(-15.4, 53.88),
		Vector2(-15.4, NEAR_BANK + BANK_SLOPE * -15.4),
		Vector2(-23.6, NEAR_BANK + BANK_SLOPE * -23.6)])
	_mass(label + "BehindRearTower", rear, BOTTOM, high, shade)
	var base := PackedVector2Array([Vector2(-15.4, 54.04), Vector2(-14.45, 54.04),
		Vector2(-14.45, NEAR_BANK + BANK_SLOPE * -14.45),
		Vector2(-15.4, NEAR_BANK + BANK_SLOPE * -15.4)])
	_mass(label + "BehindOriginalBase", base, BOTTOM, 3.5, shade)


static func _inset(plan: PackedVector2Array, fraction: float, offset: Vector2) -> PackedVector2Array:
	var center := Vector2.ZERO
	for q in plan:
		center += q
	center /= plan.size()
	var result := PackedVector2Array()
	for q in plan:
		result.append(q.lerp(center, fraction) + offset)
	return result


static func _world(q: Vector2) -> Vector3:
	return Vector3(q.x, 0, -q.y)


static func _plan(q: Vector3) -> Vector2:
	return Vector2(q.x, -q.z)


func _mass(label: String, plan: PackedVector2Array, y0: float, y1: float, shade: Dictionary) -> void:
	if y0 < -35.0 and y1 > -35.0:
		# An explicit band boundary keeps all upper architecture a final flat colour.
		# Only the canyon feet lift into the measured teal; no distance/engine fog.
		var haze := func(q: Vector3, n: Vector3) -> Color:
			var base: Color = b._shade(shade, q, n)
			return base.lerp(Color("#3c5764"), clampf((-35.0 - q.y) / 185.0, 0.0, 1.0))
		b.prism_y(plan, y0, -35.0, haze, true)
		b.prism_y(plan, -35.0, y1, shade, true)
	else:
		b.prism_y(plan, y0, y1, shade, true)
	# Matching convex collider for each actual stepped mass. This also lets the orbit
	# camera test real walls/roofs rather than a phantom full-height bounding box.
	var points := PackedVector3Array()
	for q in plan:
		points.append(_world(q) + Vector3.UP * y0)
		points.append(_world(q) + Vector3.UP * y1)
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var cs := CollisionShape3D.new()
	cs.shape = shape
	var body := StaticBody3D.new()
	body.name = label
	body.collision_layer = 2
	body.collision_mask = 0
	body.add_child(cs)
	b.root.add_child(body)


## A handful of vertical window pairs on EVERY facade. Geometry is only paint: narrow
## coplanar quads with one transom, not tiny protruding window frames or square grids.
func _decorate(plan: PackedVector2Array, low: float, high: float, variant: int, far: bool) -> void:
	var span := high - low
	for side in 4:
		if (variant == 2 and side == 3) or (variant == 1 and side == 1):
			continue # Reused original facade supplies fins, windows and painted light here.
		var a := _world(plan[side])
		var c := _world(plan[(side + 1) % 4])
		var edge := c - a
		var direction := edge.normalized()
		var outward := direction.cross(Vector3.UP).normalized()
		var at := a.lerp(c, 0.46 + 0.08 * float((variant + side) % 3 - 1))
		var width := 0.48 if far else 0.56
		var gap := 0.38
		var height := minf(4.8, span * 0.2)
		var count := 3 if span > 50.0 else 2
		var bottom := low + (span * 0.34 if low > 0 else 12.0 + float((variant + side) % 4) * 4.5)
		for row in count:
			var y := bottom + row * (height + 1.8)
			if y + height > high - 2.0:
				continue
			for col in 2:
				var left := at + direction * ((col - 0.5) * (width + gap) - width * 0.5) + outward * 0.018
				var right := left + direction * width
				var color := "#697a84" if far else "#9f724f"
				_painted_face(left, right, y, y + height, outward, color)
				_painted_face(left + outward * 0.004, right + outward * 0.004,
					y + height * 0.48, y + height * 0.48 + 0.14, outward, "#26363f" if far else "#17242c")
		# A broad restrained facet gives every rear/side wall a composed value change.
		var strip0 := a.lerp(c, 0.06) + outward * 0.01
		var strip1 := a.lerp(c, 0.15) + outward * 0.01
		_painted_face(strip0, strip1, maxf(low, -60.0), high - 1.0, outward, "#324957" if far else "#223139")


func _painted_face(a: Vector3, c: Vector3, y0: float, y1: float, normal: Vector3, color: String) -> void:
	b.quad(a + Vector3.UP * y0, c + Vector3.UP * y0, c + Vector3.UP * y1,
		a + Vector3.UP * y1, color, normal)
