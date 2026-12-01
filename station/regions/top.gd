extends "res://station/kit.gd"
## Part "top" of scene "station": from the eaves (top_y0(), L6) up: MERIDIAN's old-school head.
## Plan: station/plan.gd (ROOF_*, TOWER_*, LIGHT_COL, TOWER_CAP, PAV_*, GABLE).
##
## FORM (references: Wertheim's and KaDeWe's heavy roofs, Karstadt's towers ending in light
##   columns):
##   roof        one steep dark HIPPED roof over the main block, from just inside the cornice up
##               ROOF_H to a ridge plateau ROOF_IN in from the eaves: four sloped faces near DEEP,
##               so it reads as one dark silhouette; no dormers, no detail.
##   towers      the two front towers' shafts (body) rise above the eaves in TOWER_STEPS, then a
##               LIGHT COLUMN (a dark core with lit glass on all four sides) under a stone cap.
##   gable       on the centre pavilion's head (regions/store.gd) a stepped GABLE, the tallest
##               thing on the front between the towers, ending in its plain top step (nothing on
##               it: the globe that stood there was removed at the user's request).
## LIGHT: the light columns (their glow painted on the cap's underside and the ledge).
## Axes: x east, d north (world z = -d), y up.

const ROOF_BASE_IN := 0.5      ## the roof starts this far inside the pier fronts (the cornice shows)

var y_e := 0.0


func build(p_b) -> void:
	y_e = S.top_y0()
	start(p_b, 9901, [y_e + float(S.TOWER_STEPS[0][1])])
	c = Vector2.ZERO
	_roof()
	for sx in [-1.0, 1.0]:
		_tower(sx)
	_gable()


# -------------------------------------------------------------------------------------------
# the roof

func _roof() -> void:
	var rx := S.HALF_X - ROOF_BASE_IN
	var rd := S.HALF_D - ROOF_BASE_IN
	var tx := rx - S.ROOF_IN
	var td := rd - S.ROOF_IN
	var y1 := y_e + S.ROOF_H
	hexa([Vector3(-rx, y_e, rd), Vector3(rx, y_e, rd), Vector3(rx, y_e, -rd), Vector3(-rx, y_e, -rd),
		Vector3(-tx, y1, td), Vector3(tx, y1, td), Vector3(tx, y1, -td), Vector3(-tx, y1, -td)],
		Callable(self, "roof_col"))


## The roof: near DEEP, a touch lighter high on the slopes, the plateau and underside DEEP.
func roof_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.9:
		return Plan.DEEP
	var f := clampf((p.y - y_e) / S.ROOF_H, 0.0, 1.0)
	var base: Color = Plan.WALL_X if absf(n.x) > absf(n.z) else Plan.WALL
	return Plan.DEEP.lerp(base, 0.22 + 0.18 * f)


# -------------------------------------------------------------------------------------------
# the towers' heads

func _tower(sx: float) -> void:
	var tb: Array = S.tower_box(sx)
	var psh := Callable(self, "pier_col")
	var y := y_e
	for st in S.TOWER_STEPS:
		var ins: float = st[0]
		var h: float = st[1]
		box(float(tb[0]) + ins, float(tb[1]) - ins, y, y + h, float(tb[2]) + ins, float(tb[3]) - ins, psh)
		y += h
	# the light column
	var li: float = S.LIGHT_COL[0]
	var lh: float = S.LIGHT_COL[1]
	var x0: float = float(tb[0]) + li
	var x1: float = float(tb[1]) - li
	var d0: float = float(tb[2]) + li
	var d1: float = float(tb[3]) - li
	box(x0, x1, y, y + lh, d0, d1, Plan.DEEP)
	_column_glass(x0, x1, d0, d1, y, y + lh)
	# the cap, its underside warm from the column
	var ci: float = S.TOWER_CAP[0]
	box(float(tb[0]) + ci, float(tb[1]) - ci, y + lh, y + lh + float(S.TOWER_CAP[1]), float(tb[2]) + ci, float(tb[3]) - ci,
		Callable(self, "cap_col"))
	# the ledge of the second step round the column takes a little of its light
	_ledge_glow(x0, x1, d0, d1, y)


func _column_glass(x0: float, x1: float, d0: float, d1: float, y0: float, y1: float) -> void:
	var st := {"color": Plan.LIT_HOT, "cols": 1, "rows": 3, "bar": 0.012, "intensity": 0.95,
		"bottom_boost": 0.25, "top_dim": 0.15, "mullion": 0.2, "fog": 0.0}
	var e := 0.05
	var m := 0.8
	# south, north (world z = -d)
	for side in [[-d0 + e, 1.0], [-d1 - e, -1.0]]:
		var z: float = side[0]
		b.view_origin = Vector3((x0 + x1) * 0.5, y0, z + float(side[1]) * 1000.0)
		b.window(Vector3(x0 + m, y0, z), Vector3(x1 - m, y0, z), Vector3(x1 - m, y1, z), Vector3(x0 + m, y1, z), st)
	# east, west
	for side in [[x1 + e, 1.0], [x0 - e, -1.0]]:
		var x: float = side[0]
		b.view_origin = Vector3(x + float(side[1]) * 1000.0, y0, -(d0 + d1) * 0.5)
		b.window(Vector3(x, y0, -d0 - m), Vector3(x, y0, -d1 + m), Vector3(x, y1, -d1 + m), Vector3(x, y1, -d0 - m), st)


func cap_col(p: Vector3, n: Vector3) -> Color:
	if n.y < -0.5:
		return Light.add(Plan.DEEP, 0.55)
	return pier_col(p, n)


## A soft warm falloff on the second step's top round the column's foot (alpha overlay).
func _ledge_glow(x0: float, x1: float, d0: float, d1: float, y: float) -> void:
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.35)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var m := 2.0
	var yy := y + 0.04
	b.view_origin = Vector3((x0 + x1) * 0.5, y + 1000.0, -(d0 + d1) * 0.5)
	var inner := [Vector3(x0, yy, -d0), Vector3(x1, yy, -d0), Vector3(x1, yy, -d1), Vector3(x0, yy, -d1)]
	var outer := [Vector3(x0 - m, yy, -d0 + m), Vector3(x1 + m, yy, -d0 + m), Vector3(x1 + m, yy, -d1 - m), Vector3(x0 - m, yy, -d1 - m)]
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)


# -------------------------------------------------------------------------------------------
# the gable

## The stepped gable on the pavilion's head; its top step is the finished top (a closed box).
func _gable() -> void:
	var psh := Callable(self, "pier_col")
	var y := S.pav_top()
	var back := 40.0
	var front := S.PAV_FRONT
	for st in S.GABLE:
		var hw: float = st[0]
		var h: float = st[1]
		front -= 1.2
		box(-hw, hw, y, y + h, -front, -back, psh)
		pier_edges(1, -hw, hw, front, y, y + h)
		y += h
