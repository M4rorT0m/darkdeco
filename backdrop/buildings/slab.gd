extends "res://backdrop/base.gd"
## SLAB: a broad thin slab (wide along x, shallow in d), roof at L6, stepped parapet. MASSING ONLY so far.

const HX := 50.0
const HD := 26.0


func build(p_b) -> void:
	var y0 := Plan.ground_y()
	var y1 := Plan.layer_y(5)
	begin(p_b, y1, 202)
	var wall := Callable(self, "wall_col")
	block(HX, HD, y0, y1, wall)
	corner_edges(HX, HD, y0, y1)
	block(30.0, 20.0, y1, y1 + 14.0, wall)
	block(14.0, 14.0, y1 + 14.0, y1 + 26.0, wall)
