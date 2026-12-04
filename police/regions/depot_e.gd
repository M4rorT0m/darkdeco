extends RefCounted
## Scene "police", part "depot_e": THE HOLDING HOUSE, the east flank of the depot (the big lock-up, the stores and the armoury, a walled yard on the roof).
## Plan: police/plan.gd (THE DEPOT block). STARTER MASSING ONLY (the lead's plain blocks): the
## flank's agent replaces everything below.
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://police/plan.gd")
const PKit = preload("res://police/kit.gd")

const SIDE := "e"
const HALL_X1 := 150.0
const HALL_HALF_D := 42.0

var b
var k


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	k = PKit.new(b)
	if not Plan.flank_on(SIDE):
		return
	var sx := Plan.flank_sx(SIDE)
	var x0: float = Plan.DEPOT_X0
	var x1: float = Plan.DEPOT_X1
	var h: float = Plan.DEPOT_HALF_D
	var y1 := Plan.layer_y(0)
	var y3 := Plan.podium_y()
	var y4 := Plan.depot_y()
	_xbox(sx, x0, x1, Plan.ground_y(), y1, -h, h, k.wall(), true)                 # root
	_xbox(sx, x0, x1, y1, y3, -h, h, k.wall(), true)                               # plinth
	_xbox(sx, Plan.HALF_LAB, x0, Plan.portal_y(), y3, -h, h, k.wall(), false)      # lid
	_xbox(sx, Plan.WING_OUT, HALL_X1, y3, y4, -HALL_HALF_D, HALL_HALF_D, k.wall(), true)   # upper house


## A box on this flank: xa..xb are distances from the axis.
func _xbox(sx: float, xa: float, xb: float, y0: float, y1: float, d0: float, d1: float, sh, edged: bool) -> void:
	var x0 := minf(sx * xa, sx * xb)
	var x1 := maxf(sx * xa, sx * xb)
	if edged:
		k.box_edged(x0, x1, y0, y1, d0, d1, sh)
	else:
		k.box(x0, x1, y0, y1, d0, d1, sh)
