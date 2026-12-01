extends "res://backdrop/buildings/ziggurat.gd"
## Lineup wrapper: the building "ziggurat" at its slot in the row (backdrop/plan.gd SLOTS). The
## building itself is backdrop/buildings/ziggurat.gd, modelled round x 0; only the node moves.


func build(p_b) -> void:
	p_b.root.position.x = Plan.slot_x("ziggurat")
	super.build(p_b)
