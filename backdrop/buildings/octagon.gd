extends "res://backdrop/base.gd"
## OCTAGON: a slender tower with chamfered corners, the tallest of the five (roof at L8), with a
## small stepped cap and a short mast. MASSING ONLY so far.

const H := 30.0
const CH := 9.0


func build(p_b) -> void:
	var y0 := Plan.ground_y()
	var y1 := Plan.layer_y(7)
	begin(p_b, y1, 303)
	var wall := Callable(self, "wall_col")
	prism(chamfered(H, CH), y0, y1, wall)
	prism(chamfered(20.0, 6.0), y1, y1 + 26.0, wall)
	prism(chamfered(9.0, 3.0), y1 + 26.0, y1 + 46.0, wall)
	block(0.6, 0.6, y1 + 46.0, y1 + 76.0, wall)
