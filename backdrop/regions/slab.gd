extends "res://backdrop/buildings/slab.gd"
## Lineup wrapper: the building "slab" at its slot in the row (backdrop/plan.gd SLOTS). The
## building itself is backdrop/buildings/slab.gd, modelled round x 0; only the node moves.


func build(p_b) -> void:
	p_b.root.position.x = Plan.slot_x("slab")
	super.build(p_b)
