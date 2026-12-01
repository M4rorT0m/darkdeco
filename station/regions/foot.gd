extends "res://station/kit.gd"
## Part "foot" of scene "station": ground_y() .. body_y0() (just under the station at L1), the root down into the clouds.
## Dark, plain and heavy: a chamfered plinth, a core with square corner piers and three buttress
## piers per face (under the body's major piers), and a string course under the body. No light.
## Axes: x east, d north (world z = -d), y up. Faces 0 north, 1 south (front), 2 east, 3 west.

const CORE_F := 57.6
const PIER_F := 59.2
const PLINTH_H := 70.0
const COURSE_H := 6.0
const BUTTRESS_T := [-27.0, 0.0, 27.0]
const BUTTRESS_W := 5.0
const CORNER_W := 7.0


func build(p_b) -> void:
	start(p_b, 7101)
	var g := S.ground_y()
	var y1 := S.body_y0()
	var wsh := Callable(self, "wall_col")
	var psh := Callable(self, "pier_col")
	# the plinth: chamfered, a step wider than everything above
	prism(chamfered(S.HALF_FOOT, 6.0), g, g + PLINTH_H, wsh)
	# the core and its corner piers
	block(CORE_F, CORE_F, g + PLINTH_H - 0.5, y1 - COURSE_H, wsh)
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var x0: float = PIER_F - CORNER_W if sx > 0 else -PIER_F
			var d0: float = PIER_F - CORNER_W if sd > 0 else -PIER_F
			box(x0, x0 + CORNER_W, g + PLINTH_H - 0.5, y1 - COURSE_H, d0, d0 + CORNER_W, psh)
	c = Vector2.ZERO
	for face in 4:
		for t in BUTTRESS_T:
			pier(face, t - BUTTRESS_W * 0.5, t + BUTTRESS_W * 0.5, CORE_F, PIER_F, g + PLINTH_H - 0.5, y1 - COURSE_H)
	corner_edges(PIER_F, PIER_F, g + PLINTH_H, y1 - COURSE_H)
	# the string course the body stands on (its top is the seam plane)
	block(S.HALF + 1.2, S.HALF + 1.2, y1 - COURSE_H, y1, Callable(self, "band_col"))
