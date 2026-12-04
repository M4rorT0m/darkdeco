extends RefCounted
## Scene "police", part "foot": ground_y() .. podium_y(): root, custody block, forensics block,
## the podium roof.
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
	k.box_edged(-Plan.HALF_ROOT, Plan.HALF_ROOT, Plan.ground_y(), Plan.custody_y(), -Plan.HALF_ROOT, Plan.HALF_ROOT)
	k.box_edged(-Plan.HALF_CUSTODY, Plan.HALF_CUSTODY, Plan.custody_y(), Plan.lab_y(), -Plan.HALF_CUSTODY, Plan.HALF_CUSTODY)
	k.box_edged(-Plan.HALF_LAB, Plan.HALF_LAB, Plan.lab_y(), Plan.podium_y(), -Plan.HALF_LAB, Plan.HALF_LAB)
