extends "res://backdrop/base.gd"
## ZIGGURAT: a square tower that steps in four times, the top step a little above L6.
## MASSING ONLY so far.


func build(p_b) -> void:
	var y6 := Plan.layer_y(5)
	begin(p_b, y6, 505)
	var wall := Callable(self, "wall_col")
	var tiers := [
		[Plan.ground_y(), Plan.layer_y(1), 54.0],
		[Plan.layer_y(1), Plan.layer_y(3), 47.0],
		[Plan.layer_y(3), Plan.layer_y(4), 40.0],
		[Plan.layer_y(4), y6, 32.0],
		[y6, y6 + 44.0, 23.0],
		[y6 + 44.0, y6 + 70.0, 13.0],
	]
	for t in tiers:
		block(t[2], t[2], t[0], t[1], wall)
		corner_edges(t[2], t[2], t[0], t[1])
