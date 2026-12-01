extends "res://backdrop/buildings/twin.gd"
## Lineup wrapper: the building "twin" at its slot in the row (backdrop/plan.gd SLOTS). The
## building itself is backdrop/buildings/twin.gd, modelled round x 0; only the node moves.


func build(p_b) -> void:
	p_b.root.position.x = Plan.slot_x("twin")
	super.build(p_b)
