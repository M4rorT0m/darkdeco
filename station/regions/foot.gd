extends "res://station/kit.gd"
## Part "foot" of scene "station": ground_y() .. body_y0() (just under the station at L1), the root
## down into the clouds. Dark, plain and heavy: a chamfered plinth, a core with square corner
## piers and buttress piers on every face (under the body's major piers), and a string course under
## the body. No light. It follows the body's broad plan (HALF_X x HALF_D).
## Axes: x east, d north (world z = -d), y up. Faces 0 north, 1 south (front), 2 east, 3 west.

const PLINTH_H := 70.0
const COURSE_H := 6.0
const BUTTRESS_W := 5.0
const CORNER_W := 7.0
const CHAMFER := 6.0


func build(p_b) -> void:
	start(p_b, 7101)
	var g := S.ground_y()
	var y1 := S.body_y0()
	var wsh := Callable(self, "wall_col")
	var psh := Callable(self, "pier_col")
	var fx := S.HALF_X + 0.6          # the core's and the piers' fronts
	var fd := S.HALF_D + 0.6
	var px := fx + 1.6
	var pd := fd + 1.6
	c = Vector2.ZERO
	# the plinth: chamfered, a step wider than everything above
	var hx := S.HALF_X + S.FOOT_OUT
	var hd := S.HALF_D + S.FOOT_OUT
	prism([Vector2(-hx + CHAMFER, -hd), Vector2(hx - CHAMFER, -hd), Vector2(hx, -hd + CHAMFER), Vector2(hx, hd - CHAMFER),
		Vector2(hx - CHAMFER, hd), Vector2(-hx + CHAMFER, hd), Vector2(-hx, hd - CHAMFER), Vector2(-hx, -hd + CHAMFER)],
		g, g + PLINTH_H, wsh)
	# the core and its corner piers
	block(fx, fd, g + PLINTH_H - 0.5, y1 - COURSE_H, wsh)
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var x0: float = px - CORNER_W if sx > 0 else -px
			var d0: float = pd - CORNER_W if sd > 0 else -pd
			box(x0, x0 + CORNER_W, g + PLINTH_H - 0.5, y1 - COURSE_H, d0, d0 + CORNER_W, psh)
	for face in 4:
		var o_wall := fd if face < 2 else fx
		var o_pier := pd if face < 2 else px
		for t in _buttress_t(face):
			pier(face, t - BUTTRESS_W * 0.5, t + BUTTRESS_W * 0.5, o_wall, o_pier, g + PLINTH_H - 0.5, y1 - COURSE_H)
	corner_edges(px, pd, g + PLINTH_H, y1 - COURSE_H)
	# the string course the body stands on (its top is the seam plane)
	block(S.HALF_X + 1.2, S.HALF_D + 1.2, y1 - COURSE_H, y1, Callable(self, "band_col"))


## The buttresses under the body's major piers: every 50 m on the long faces, 27 m on the sides.
func _buttress_t(face: int) -> Array:
	if face < 2:
		return [-100.0, -50.0, 0.0, 50.0, 100.0]
	return [-27.0, 0.0, 27.0]
