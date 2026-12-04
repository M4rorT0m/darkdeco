extends RefCounted
## THE PLAZA's necks at L4 (plaza/plan.gd, the contract): a thin dark band 16 m wide, slab 2 m
## deep (deck_y() - 2 .. deck_y()), a shallow girder under its middle, a solid parapet with a
## lighter cap strip inside both open edges. The parapets run on PARAPET_T onto the flight deck,
## where they meet the ends of the deck's own parapets (closed corners, garage.gd); at the far end
## they stop flat at the neck's end, where the neighbour's doorstep takes over (the casino's stub
## parapets, VALMONT's gate newels). The top carries the deck's dark paving.
## Subclasses (regions/neck_w.gd, neck_n.gd) give the axis ("x": runs west-east, "d": south-north)
## and the extent a0 .. a1 along it; the axis line is the plan's crossing axis (0).

const Plan = preload("res://plaza/plan.gd")
const Solid = preload("res://plaza/solid.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")
const Kit = preload("res://openworld/gen/kit.gd")

var b
var Y := 244.0
var srcs: Array = []


## Overridden: [axis, a0, a1, the end on the plaza (a0 or a1)].
func extent() -> Array:
	return ["x", -84.0, -58.0, -58.0]


## (along, across, y) to local (x, y, z).
func P(axis: String, al: float, ac: float, y: float) -> Vector3:
	return Vector3(al, y, -ac) if axis == "x" else Vector3(ac, y, -al)


## A box given in (along, across) coordinates.
func bx(axis: String, a0: float, a1: float, c0: float, c1: float, y0: float, y1: float, sh, top := true, bottom := true, sv := 0.0, shh := 0.0) -> void:
	if axis == "x":
		Solid.box(b, a0, a1, y0, y1, c0, c1, sh, top, bottom, sv, shh)
	else:
		Solid.box(b, c0, c1, y0, y1, a0, a1, sh, top, bottom, sv, shh)


func wall_sh(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(Plan.stone_col(Plan.wall_base(n), p, n), 1.0, srcs, p, n)


func cap_sh(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Paint.shade(Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.42), 1.0, srcs, p, n)


func edge_sh(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.25)


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	b.light = 0.0
	Y = Plan.deck_y()
	var e := extent()
	var ax: String = e[0]
	var a0: float = e[1]
	var a1: float = e[2]
	var a_plaza: float = e[3]
	var hw: float = Plan.NECK_HALF
	var t: float = Plan.PARAPET_T
	srcs = []     # unlit: the necks are plain dark bands
	# the slab (its two long faces a little lighter: the band's edge) and the girder
	var sl: float = Plan.NECK_SLAB
	bx(ax, a0, a1, -hw, hw, Y - sl, Y, Callable(self, "edge_sh"), true, true, 0.0, 4.0)
	var gw: float = Plan.GIRDER[0]
	var gd: float = Plan.GIRDER[1]
	bx(ax, a0, a1, -gw, gw, Y - sl - gd, Y - sl, Callable(Solid, "wall_col"), false, true, 0.0, 4.0)
	# the paving on the deck (the floor's dark colour, a hair above the slab's DEEP top)
	var y := Y + 0.01
	var c0 := P(ax, a0, -hw, y)
	var c1 := P(ax, a1, -hw, y)
	var c2 := P(ax, a1, hw, y)
	var c3 := P(ax, a0, hw, y)
	b.quad(c0, c1, c2, c3, Plan.FLOOR, Kit.N_UP)
	# the parapets: inside both edges, running on into the square by PARAPET_T at the plaza end
	var pa0 := a0
	var pa1 := a1
	if is_equal_approx(a_plaza, a1):
		pa1 = a1 + t
	else:
		pa0 = a0 - t
	var y1: float = Y + Plan.PARAPET_H
	var ct: float = Plan.CAP_T
	for s in [-1.0, 1.0]:
		var ca: float = s * (hw - t)
		var cb: float = s * hw
		bx(ax, pa0, pa1, minf(ca, cb), maxf(ca, cb), Y, y1 - ct, Callable(self, "wall_sh"), false, false, 0.0, 3.0)
		bx(ax, pa0, pa1, minf(ca, cb) - Plan.CAP_O, maxf(ca, cb) + Plan.CAP_O, y1 - ct, y1, Callable(self, "cap_sh"), true, true, 0.0, 3.0)
