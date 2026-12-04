extends RefCounted
## Scene "police", part "decks": everything standing ON the four wing roofs (hangar hoods and
## mouths, canopies, numerals, parapets, lamps).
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
	for side in Plan.SIDES:
		var v: Vector2 = Plan.side_dir(side)
		var y: float = Plan.deck_y(side)
		# a plain hood in front of the core wall where the hangar mouth will be
		var a0 := -Plan.HANGAR_W * 0.5 - 2.0
		var a1 := Plan.HANGAR_W * 0.5 + 2.0
		var o0 := Plan.HALF_CORE
		var o1 := Plan.HALF_CORE + 4.0
		if v.x == 0.0:
			k.box(a0, a1, y + Plan.HANGAR_H, y + Plan.HANGAR_H + 4.0, minf(v.y * o0, v.y * o1), maxf(v.y * o0, v.y * o1), k.pier())
		else:
			k.box(minf(v.x * o0, v.x * o1), maxf(v.x * o0, v.x * o1), y + Plan.HANGAR_H, y + Plan.HANGAR_H + 4.0, a0, a1, k.pier())
