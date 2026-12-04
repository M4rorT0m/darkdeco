extends RefCounted
## Scene "police", part "front": THE DOOR: everything inside Plan.entry_clear() on the front
## wing's end face, and the doorstep.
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
	var y := Plan.entry_y()
	var d := -Plan.WING_OUT
	k.box(-Plan.DOORSTEP_W * 0.5, Plan.DOORSTEP_W * 0.5, y - 3.0, y, d - Plan.DOORSTEP_OUT, d, k.pier())
	k.box(-Plan.WING_HALF_W, Plan.WING_HALF_W, y + Plan.CANOPY_Y, y + Plan.CANOPY_Y + 3.0, d - Plan.CANOPY_OUT, d, k.pier())
