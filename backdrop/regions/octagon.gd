extends "res://backdrop/buildings/octagon.gd"
## Lineup wrapper: the building "octagon" at its slot in the row (backdrop/plan.gd SLOTS). The
## building itself is backdrop/buildings/octagon.gd, modelled round x 0; only the node moves.


func build(p_b) -> void:
	p_b.root.position.x = Plan.slot_x("octagon")
	super.build(p_b)
