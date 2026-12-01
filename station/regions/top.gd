extends "res://station/kit.gd"
## Part "top" of scene "station": from the eaves (top_y0(), L6) up: MERIDIAN's old-school head.
## Plan: station/plan.gd (ROOF_*, TOWER_*, LIGHT_COL, TOWER_CAP, GARG_LEN).
##
## FORM (references: Wertheim's and KaDeWe's heavy roofs, Karstadt's towers ending in light
##   columns, the Chrysler Building's gargoyles):
##   roof        one steep dark HIPPED roof over the main block, from just inside the cornice up
##               ROOF_H to a ridge plateau ROOF_IN in from the eaves: four sloped faces near DEEP,
##               so it reads as one dark silhouette; no dormers, no detail.
##   towers      the two front towers' shafts (body) rise above the eaves in TOWER_STEPS, then a
##               LIGHT COLUMN (a dark core with lit glass on all four sides) under a stone cap.
##   gargoyles   on each tower's first setback three big faceted WATERSPOUTS (GARG_LEN out of the
##               step's face): one diagonal from the outer front corner, one south from the inner
##               front corner, one outward from the back of the outer face. Each a long tapering
##               neck and a blunt head of a few closed prisms (diamond sections: lighter upper
##               facets, dark lower ones) on a wedge corbel. No faces, no small detail.
## LIGHT: only the light columns; their glow is painted on the cap's underside and the ledge.
## Axes: x east, d north (world z = -d), y up.

const ROOF_BASE_IN := 0.5      ## the roof starts this far inside the pier fronts (the cornice shows)

## The gargoyle's sections along its axis: [s (m from the face), half width, half height, rise].
const GARG_SECTIONS := [[-1.5, 2.2, 2.5, 0.0], [1.5, 2.0, 2.3, 0.1], [5.6, 1.1, 1.3, 1.0],
	[6.4, 1.7, 1.8, 1.1], [9.0, 1.4, 1.4, 0.5]]

var y_e := 0.0


func build(p_b) -> void:
	y_e = S.top_y0()
	start(p_b, 9901, [y_e + float(S.TOWER_STEPS[0][1])])
	c = Vector2.ZERO
	_roof()
	for sx in [-1.0, 1.0]:
		_tower(sx)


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
	var steps: Array = S.TOWER_STEPS
	for st in steps:
		var ins: float = st[0]
		var h: float = st[1]
		box(float(tb[0]) + ins, float(tb[1]) - ins, y, y + h, float(tb[2]) + ins, float(tb[3]) - ins, psh)
		y += h
	var y_step1 := y_e + float(steps[0][1])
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
	# the gargoyles at the top of the second step, under the light column
	var ins2: float = steps[1][0]
	var gx_out: float = sx * (absf(float(tb[0]) if sx < 0 else float(tb[1])) - ins2)
	var gx_in: float = sx * (S.TOWER_X + ins2)
	var gd_front: float = float(tb[2]) + ins2
	var gd_back: float = float(tb[3]) - ins2
	var yg := y_step1 + float(steps[1][1]) - 2.6
	_gargoyle(Vector3(gx_out, yg, -gd_front), Vector3(sx * 0.7071, 0, 0.7071))
	_gargoyle(Vector3(gx_in + sx * 1.8, yg, -gd_front), Vector3(0, 0, 1))
	_gargoyle(Vector3(gx_out, yg, -(gd_back - 2.0)), Vector3(sx, 0, 0))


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
	var m := 2.4
	var yy := y + 0.04
	b.view_origin = Vector3((x0 + x1) * 0.5, y + 1000.0, -(d0 + d1) * 0.5)
	var inner := [Vector3(x0, yy, -d0), Vector3(x1, yy, -d0), Vector3(x1, yy, -d1), Vector3(x0, yy, -d1)]
	var outer := [Vector3(x0 - m, yy, -d0 + m), Vector3(x1 + m, yy, -d0 + m), Vector3(x1 + m, yy, -d1 - m), Vector3(x0 - m, yy, -d1 - m)]
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)


# -------------------------------------------------------------------------------------------
# the gargoyles

## One gargoyle rooted at `root` (on a tower face, world coordinates) reaching out along the
## horizontal unit vector u (world): a wedge corbel, then the lofted diamond sections.
func _gargoyle(root: Vector3, u: Vector3) -> void:
	var v := Vector3(-u.z, 0, u.x)       # horizontal, across
	var up := Vector3.UP
	var sh := Callable(self, "garg_col")
	var k := S.GARG_LEN / 9.0
	var rings: Array = []
	for sc in GARG_SECTIONS:
		var cen: Vector3 = root + u * (float(sc[0]) * k) + up * float(sc[3])
		var a: float = sc[1]
		var hb: float = sc[2]
		rings.append([cen + v * a, cen + up * hb, cen - v * a, cen - up * hb])
	for i in rings.size() - 1:
		var ra: Array = rings[i]
		var rb: Array = rings[i + 1]
		hexa([ra[0], ra[1], ra[2], ra[3], rb[0], rb[1], rb[2], rb[3]], sh)
	# the wedge corbel under the neck
	var s0 := root - u * 1.5
	var s1 := root + u * 2.2
	var w := 1.0
	hexa([s0 - v * w - up * 4.5, s0 + v * w - up * 4.5, s0 + v * w - up * 0.8, s0 - v * w - up * 0.8,
		s1 - v * w - up * 1.3, s1 + v * w - up * 1.3, s1 + v * w - up * 0.8, s1 - v * w - up * 0.8], Callable(self, "pier_col"))


## Faceted stone: the upper facets catch the sky (a lighter edge), the lower ones are dark.
func garg_col(p: Vector3, n: Vector3) -> Color:
	var base := pier_col(p, n)
	if n.y > 0.3:
		return base.lerp(Plan.EDGE, 0.38)
	if n.y < -0.3:
		return Plan.DEEP.lerp(Plan.PIER, 0.35)
	return base
