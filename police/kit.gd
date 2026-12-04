extends RefCounted
## Shared helpers of scene "police": the stone box every part builds with, so all five parts cut
## their faces at the same gradient stops and paint the same stone (the seams never show).
## Use: `const PKit = preload("res://police/kit.gd")`, then in build(b): `var k = PKit.new(b)`.
## Owner: the lead. Parts may ADD a helper here only if two parts need it; never change one.
##
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://police/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")

const EDGE_W := 0.9          ## the lighter corner strips: width on each face (m) ...
const EDGE_O := 0.08         ## ... how far they stand proud of the faces ...
const EDGE_MIX := 0.45       ## ... and how far their colour leans toward Plan.EDGE

var b
var cuts: Array = []         ## y levels where tall faces are cut, so the gradient is exact


func _init(p_b) -> void:
	b = p_b
	for s in Plan.stone_lift():
		cuts.append(float(s[0]))


## The stone of the walls (the shared gradient, DEEP on faces looking up / down).
func wall_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n)


## Fin and rib fronts: a step lighter than the walls.
func pier_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.PIER, p, n)


## Recesses: the walls' gradient on the DEEP base (a slot's back and cheeks).
func deep_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.DEEP, p, n)


## The thin corner strips: the same stone leaning toward the lighter edge colour.
func edge_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, EDGE_MIX)


func wall() -> Callable:
	return Callable(self, "wall_col")


func pier() -> Callable:
	return Callable(self, "pier_col")


func deep() -> Callable:
	return Callable(self, "deep_col")


func edge() -> Callable:
	return Callable(self, "edge_col")


## Closed box x0..x1, y0..y1, d0..d1 with explicit outward normals; its sides are cut at the
## y levels in `cuts` so a vertical gradient follows the stops exactly. `sh` is a Color or a
## Callable(p, n) -> Color (default: the wall stone). Top and bottom faces are DEEP.
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh = null, top := true, bottom := true) -> void:
	if sh == null:
		sh = wall()
	var z0 := -d0
	var z1 := -d1
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.append(y1)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		b.quad(Vector3(x0, ya, z1), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x0, yb, z1), sh, Kit.N_NORTH)
		b.quad(Vector3(x0, ya, z0), Vector3(x1, ya, z0), Vector3(x1, yb, z0), Vector3(x0, yb, z0), sh, Kit.N_SOUTH)
		b.quad(Vector3(x1, ya, z0), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x1, yb, z0), sh, Kit.N_EAST)
		b.quad(Vector3(x0, ya, z0), Vector3(x0, ya, z1), Vector3(x0, yb, z1), Vector3(x0, yb, z0), sh, Kit.N_WEST)
	if top:
		b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Plan.DEEP, Kit.N_UP)
	if bottom:
		b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Plan.DEEP, Kit.N_DOWN)


## A box plus a lighter strip on each of its four vertical corners (the painted edge light).
func box_edged(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh = null) -> void:
	box(x0, x1, y0, y1, d0, d1, sh)
	for cx in [[x0, -1.0], [x1, 1.0]]:
		for cd in [[d0, -1.0], [d1, 1.0]]:
			var xa: float = cx[0] - cx[1] * EDGE_W
			var xb: float = cx[0] + cx[1] * EDGE_O
			var da: float = cd[0] - cd[1] * EDGE_W
			var db: float = cd[0] + cd[1] * EDGE_O
			box(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), edge())
