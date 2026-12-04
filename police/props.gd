extends RefCounted
## Shared props of scene "police" (owner: the depot_w agent; the other parts only CALL these).
## Plain placeholders until the real flying speeder is on main: blunt closed hulls of a few boxes,
## near-black, no wheels, no wings, no fins. Signatures are stable:
##   Props.cruiser(b, k, at, yaw)   a parked patrol cruiser, 6.7 x 2.6 x about 1.6 m
##   Props.wagon(b, k, at, yaw)     a prisoner transport, about 11 x 3.2 x 3.4 m, blind box with a cab
## b = the builder, k = a PKit instance (police/kit.gd), at = the centre of the hull's FOOTPRINT
## on the floor (world coordinates: x east, y up, z = -d), yaw = degrees right of north: 0 = the
## nose points north (+d, world -z), 90 = east (+x), 180 = south, 270 = west.
## Every part is a closed box with explicit outward normals; tops and bottoms are DEEP.
## Use: `const Props = preload("res://police/props.gd")`, then `Props.cruiser(b, k, Vector3(x, y, -d), 90.0)`.

const Plan = preload("res://police/plan.gd")

## A parked patrol cruiser. Nose toward yaw. Four to six boxes: a low body, a cabin block set back
## with a dark glass band, two short blunt side pods, one unlit lamp block on the roof.
static func cruiser(b, k, at: Vector3, yaw: float) -> void:
	var l: float = Plan.CRUISER_L
	var w: float = Plan.CRUISER_W
	var hull := Props_hull.new()          # kept alive for the whole call (a Callable does not hold it)
	var hs := Callable(hull, "col")
	# the body: low and long, lifted a little off the floor (it hovers when parked: a dark gap)
	_obox(b, at, yaw, -l * 0.5, l * 0.5, 0.25, 0.95, -w * 0.5 + 0.15, w * 0.5 - 0.15, hs)
	# the two side pods (the drive housings): short blunt boxes along the flanks, a bit lower
	for s in [-1.0, 1.0]:
		var c: float = s * (w * 0.5 - 0.22)
		_obox(b, at, yaw, -l * 0.30, l * 0.22, 0.15, 0.80, c - 0.22, c + 0.22, hs)
	# the cabin block, set back from the nose
	_obox(b, at, yaw, -l * 0.30, l * 0.12, 0.95, 1.55, -w * 0.5 + 0.35, w * 0.5 - 0.35, hs)
	# the dark glass band round the cabin (a thin box just proud of it, its top and bottom hidden)
	_obox(b, at, yaw, -l * 0.30 - 0.02, l * 0.12 + 0.02, 1.08, 1.40, -w * 0.5 + 0.33, w * 0.5 - 0.33, Plan.GLASS_DARK)
	# the unlit lamp block on the roof
	_obox(b, at, yaw, -l * 0.16, -l * 0.02, 1.55, 1.75, -0.45, 0.45, k.pier())


## A prisoner transport. Nose toward yaw. A blind box body and a lower cab at the nose with a dark
## glass band; one blunt lamp block on the cab roof; a dark shadow plinth (it hovers).
static func wagon(b, k, at: Vector3, yaw: float) -> void:
	var l := 11.0
	var w := 3.2
	var hull := Props_hull.new()          # kept alive for the whole call (a Callable does not hold it)
	var hs := Callable(hull, "col")
	# the blind body (the cell box), the rear 8 m, full height
	_obox(b, at, yaw, -l * 0.5, l * 0.5 - 3.0, 0.35, 3.4, -w * 0.5, w * 0.5, hs)
	# the cab: lower, at the nose
	_obox(b, at, yaw, l * 0.5 - 3.0, l * 0.5, 0.35, 2.7, -w * 0.5 + 0.1, w * 0.5 - 0.1, hs)
	# the cab's dark glass band (front and sides)
	_obox(b, at, yaw, l * 0.5 - 2.6, l * 0.5 + 0.02, 1.6, 2.3, -w * 0.5 + 0.08, w * 0.5 - 0.08, Plan.GLASS_DARK)
	# the drive skid under it (narrower: the hover gap shows as a dark shadow)
	_obox(b, at, yaw, -l * 0.5 + 0.6, l * 0.5 - 0.6, 0.0, 0.35, -w * 0.5 + 0.5, w * 0.5 - 0.5, Plan.DEEP)
	# the unlit lamp block on the cab roof
	_obox(b, at, yaw, l * 0.5 - 2.2, l * 0.5 - 1.2, 2.7, 2.95, -0.6, 0.6, k.pier())


## A closed box in the prop's own frame: f = forward (toward yaw) f0..f1, y0..y1 above at.y,
## s = to the prop's right s0..s1. sh is a Color or a Callable(p, n) -> Color. Tops / bottoms DEEP.
static func _obox(b, at: Vector3, yaw: float, f0: float, f1: float, y0: float, y1: float, s0: float, s1: float, sh) -> void:
	var t := deg_to_rad(yaw)
	var fw := Vector3(sin(t), 0.0, -cos(t))      # forward in world (yaw 0 = north = -z)
	var rt := Vector3(cos(t), 0.0, sin(t))       # right in world (yaw 0 = east)
	var p := func(f: float, y: float, s: float) -> Vector3:
		return at + fw * f + rt * s + Vector3.UP * y
	for e in [[y0, y1]]:
		var ya: float = e[0]
		var yb: float = e[1]
		b.quad(p.call(f1, ya, s0), p.call(f1, ya, s1), p.call(f1, yb, s1), p.call(f1, yb, s0), sh, fw)
		b.quad(p.call(f0, ya, s1), p.call(f0, ya, s0), p.call(f0, yb, s0), p.call(f0, yb, s1), sh, -fw)
		b.quad(p.call(f1, ya, s1), p.call(f0, ya, s1), p.call(f0, yb, s1), p.call(f1, yb, s1), sh, rt)
		b.quad(p.call(f0, ya, s0), p.call(f1, ya, s0), p.call(f1, yb, s0), p.call(f0, yb, s0), sh, -rt)
	b.quad(p.call(f0, y1, s0), p.call(f1, y1, s0), p.call(f1, y1, s1), p.call(f0, y1, s1), Plan.DEEP, Vector3.UP)
	b.quad(p.call(f0, y0, s0), p.call(f0, y0, s1), p.call(f1, y0, s1), p.call(f1, y0, s0), Plan.DEEP, Vector3.DOWN)


## The hull's shade: the stone's DEEP gradient, a step darker, so it reads near-black on any wall.
class Props_hull:
	const P = preload("res://police/plan.gd")

	func col(p: Vector3, n: Vector3) -> Color:
		if absf(n.y) > 0.5:
			return P.DEEP
		var c: Color = P.stone_col(P.DEEP, p, n)
		return Color(c.r * 0.82, c.g * 0.82, c.b * 0.82, 1.0)
