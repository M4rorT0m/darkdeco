extends "res://backdrop/base.gd"
## TWIN: two slim shafts of unequal height (L7 and a little above L6) on a shared lower block
## (to L4), with one link band between them. MASSING ONLY so far.

const BASE_HX := 48.0
const BASE_HD := 30.0
const SHAFT_HX := 17.0
const SHAFT_HD := 24.0
const SHAFT_X := 28.0


func build(p_b) -> void:
	var y0 := Plan.ground_y()
	var yb := Plan.layer_y(3)
	var yw := Plan.layer_y(6)
	var ye := Plan.layer_y(5) + 30.0
	begin(p_b, yw, 404, [yb])
	var wall := Callable(self, "wall_col")
	block(BASE_HX, BASE_HD, y0, yb, wall)
	corner_edges(BASE_HX, BASE_HD, y0, yb)
	for s in [[-SHAFT_X, yw], [SHAFT_X, ye]]:
		c = Vector2(s[0], 0.0)
		block(SHAFT_HX, SHAFT_HD, yb, s[1], wall)
		corner_edges(SHAFT_HX, SHAFT_HD, yb, s[1])
		block(SHAFT_HX - 6.0, SHAFT_HD - 6.0, s[1], s[1] + 12.0, wall)
	c = Vector2.ZERO
	# the link band between the shafts
	var yl := Plan.layer_y(4)
	box(-SHAFT_X + SHAFT_HX, SHAFT_X - SHAFT_HX, yl, yl + 16.0, -8.0, 8.0, Callable(self, "band_col"))
