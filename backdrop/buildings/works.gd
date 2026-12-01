extends "res://backdrop/base.gd"
## WORKS: a squat, heavy works block, the lowest of the five (roof at L5). MASSING ONLY so far.

const HX := 52.0
const HD := 42.0


func build(p_b) -> void:
	var y0 := Plan.ground_y()
	var y1 := Plan.layer_y(4)
	begin(p_b, y1, 101)
	var wall := Callable(self, "wall_col")
	block(HX, HD, y0, y1, wall)
	corner_edges(HX, HD, y0, y1)
	# roof: a low penthouse and two tanks
	block(30.0, 22.0, y1, y1 + 14.0, wall)
	for sx in [-1.0, 1.0]:
		c = Vector2(sx * 40.0, 24.0)
		prism(chamfered(6.0, 2.0), y1, y1 + 22.0, wall)
	c = Vector2.ZERO
