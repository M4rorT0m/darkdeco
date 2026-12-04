extends RefCounted
## Scene "police", part "body": podium_y() .. top_y0(): the core and the four wings with their
## roof slabs (the deck floors).
## FIRST MASSING ONLY (the lead's start file). The part's owner replaces this header with the
## part's design (FORM, LIGHT, KEEP-OUTS) and builds it out; see police/plan.gd PARTS.
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://police/plan.gd")
const PKit = preload("res://police/kit.gd")
const Kit = preload("res://openworld/gen/kit.gd")

var b
var k


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0              # the open world fogs it like every building; the design scene has no fog
	k = PKit.new(b)
	var c := Plan.HALF_CORE
	k.box_edged(-c, c, Plan.podium_y(), Plan.top_y0(), -c, c)
	for side in Plan.SIDES:
		var r: Array = Plan.wing_rect(side)
		k.box_edged(r[0], r[1], Plan.podium_y(), Plan.deck_y(side), r[2], r[3])
