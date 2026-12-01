extends "res://backdrop/buildings/works.gd"
## Lineup wrapper: the building "works" at its slot in the row (backdrop/plan.gd SLOTS). The
## building itself is backdrop/buildings/works.gd, modelled round x 0; only the node moves.


func build(p_b) -> void:
	p_b.root.position.x = Plan.slot_x("works")
	super.build(p_b)
