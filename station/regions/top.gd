extends "res://station/kit.gd"
## Part "top" of scene "station": from the eaves (top_y0(), L6) up: MERIDIAN's old-school head.
## Plan: station/plan.gd (ROOF_*, TOWER_*, LIGHT_COL, TOWER_CAP, PAV_*, GABLE, GLOBE_*).
##
## FORM (references: Wertheim's and KaDeWe's heavy roofs, Karstadt's towers ending in light
##   columns, Tietz's globe on the roof):
##   roof        one steep dark HIPPED roof over the main block, from just inside the cornice up
##               ROOF_H to a ridge plateau ROOF_IN in from the eaves: four sloped faces near DEEP,
##               so it reads as one dark silhouette; no dormers, no detail.
##   towers      the two front towers' shafts (body) rise above the eaves in TOWER_STEPS, then a
##               LIGHT COLUMN (a dark core with lit glass on all four sides) under a stone cap.
##   gable       on the centre pavilion's head (regions/store.gd) a stepped GABLE, the tallest
##               thing on the front between the towers;
##   globe       on it the store's emblem: a big plain GLOBE (a many-sided closed solid coloured
##               by its true normal, so no facets show) on a low plinth, with a few thin lit
##               meridians and the equator, and a soft warm halo round it. Not rotating.
## LIGHT: the light columns (their glow painted on the cap's underside and the ledge) and the
##   globe's lines and halo.
## Axes: x east, d north (world z = -d), y up.

const ROOF_BASE_IN := 0.5      ## the roof starts this far inside the pier fronts (the cornice shows)
const GLOBE_LON := 32
const GLOBE_LAT := 16
const LINE_W := 0.22           ## half width of a lit meridian

var y_e := 0.0
var gc := Vector3.ZERO         ## the globe's centre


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
# the gable and the globe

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
	# the plinth and the globe over the top step
	var pw: float = S.GLOBE_PLINTH[0]
	var ph: float = S.GLOBE_PLINTH[1]
	var om := front - pw - 1.0
	box(-pw, pw, y, y + ph, -(om + pw), -(om - pw), psh)
	gc = Vector3(0.0, y + ph + S.GLOBE_R - 0.4, om)
	_globe()


func _globe() -> void:
	var r := S.GLOBE_R
	var sh := Callable(self, "globe_col")
	for j in GLOBE_LAT:
		var t0 := PI * float(j) / float(GLOBE_LAT)
		var t1 := PI * float(j + 1) / float(GLOBE_LAT)
		for i in GLOBE_LON:
			var f0 := TAU * float(i) / float(GLOBE_LON)
			var f1 := TAU * float(i + 1) / float(GLOBE_LON)
			var a := _sph(t0, f0, r)
			var bb := _sph(t0, f1, r)
			var cq := _sph(t1, f1, r)
			var d := _sph(t1, f0, r)
			var n := ((a + bb + cq + d) * 0.25 - gc).normalized()
			b.quad(a, bb, cq, d, sh, n)
	# the lit lines: four meridians and the equator, just proud of the surface
	var rl := r + 0.06
	for k in 4:
		var phi := PI * 0.25 * float(k) + 0.3
		var side := Vector3(-sin(phi), 0.0, cos(phi)) * LINE_W
		for i in GLOBE_LON * 2:
			var ta := TAU * float(i) / float(GLOBE_LON * 2)
			var tb := TAU * float(i + 1) / float(GLOBE_LON * 2)
			var pa := gc + Vector3(sin(ta) * cos(phi), cos(ta), sin(ta) * sin(phi)) * rl
			var pb := gc + Vector3(sin(tb) * cos(phi), cos(tb), sin(tb) * sin(phi)) * rl
			_line_seg(pa, pb, side)
	for i in GLOBE_LON * 2:
		var fa := TAU * float(i) / float(GLOBE_LON * 2)
		var fb := TAU * float(i + 1) / float(GLOBE_LON * 2)
		var pa := gc + Vector3(cos(fa), 0.0, sin(fa)) * rl
		var pb := gc + Vector3(cos(fb), 0.0, sin(fb)) * rl
		_line_seg(pa, pb, Vector3(0, LINE_W, 0))
	# the soft warm halo round it, in four planes so it shows from every side
	for nrm in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		_halo_ring(nrm, r + 0.2, r + 6.0, 0.32)


func _sph(t: float, f: float, r: float) -> Vector3:
	return gc + Vector3(sin(t) * cos(f), cos(t), sin(t) * sin(f)) * r


func _line_seg(pa: Vector3, pb: Vector3, side: Vector3) -> void:
	var mid := (pa + pb) * 0.5
	b.view_origin = gc + (mid - gc).normalized() * 1000.0
	b.window(pa - side, pb - side, pb + side, pa + side, {"color": Plan.LIT_HOT, "cols": 1, "rows": 1,
		"bar": 0.0, "intensity": 0.9, "bottom_boost": 0.0, "top_dim": 0.0, "mullion": 0.0, "fog": 0.0})


## An annulus r0..r1 round the globe's centre in the plane through it with normal nrm (alpha
## overlay, warm to clear outward).
func _halo_ring(nrm: Vector3, r0: float, r1: float, alpha: float) -> void:
	var u := Vector3.UP
	var v := nrm.cross(u).normalized()
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, alpha)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	b.view_origin = gc + nrm * 1000.0
	var n := 32
	for i in n:
		var a0 := TAU * float(i) / float(n)
		var a1 := TAU * float(i + 1) / float(n)
		var d0 := u * cos(a0) + v * sin(a0)
		var d1 := u * cos(a1) + v * sin(a1)
		b.overlay_poly(PackedVector3Array([gc + d0 * r0, gc + d1 * r0, gc + d1 * r1, gc + d0 * r1]), [warm, warm, clear, clear], 1.0, 0.0)


## The globe's stone, by its TRUE normal (not the facet's): dark below, lighter toward the sky
## side above.
func globe_col(p: Vector3, _n: Vector3) -> Color:
	var nn := (p - gc).normalized()
	var t := 0.5 + 0.5 * nn.y
	var sky := clampf(nn.dot(Vector3(-0.35, 0.55, 0.75).normalized()), 0.0, 1.0)
	return Plan.DEEP.lerp(Plan.PIER, 0.3 + 0.7 * t).lerp(Plan.EDGE, 0.3 * sky)
