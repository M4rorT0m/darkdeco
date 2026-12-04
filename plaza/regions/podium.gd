extends RefCounted
## THE PLAZA, part "podium": the low closed solid from the ground to the plaza's floor (L2,
## Plan.plaza_y()) that fills lot E3. Plan: plaza/plan.gd.
##
## FORM: the block x, d -HALF .. HALF; a blunt cornice band a little under the plaza's floor round
##   all four faces; lighter strips on the four vertical corners. ONE calm composition on the south
##   face (the main canyon side): a broad shallow panel of two stepped reveals on the axis from L1
##   up to the cornice. East, west and north faces plain.
## LIGHT: none of its own (unlit stone with the shared gradient).
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://plaza/plan.gd")
const Solid = preload("res://plaza/solid.gd")

const CORNER_W := 0.9
const CORNER_O := 0.08
const PANEL := [[14.0, 0.8], [10.0, 1.6]]   ## the south panel's reveals: [half width, depth]

var b
var Y := 80.0
var Y0 := -450.0


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	b.light = 0.0
	Y = Plan.plaza_y()
	Y0 = Plan.ground_y()
	var h := Plan.HALF
	var wall := Callable(Solid, "wall_col")
	var pier := Callable(Solid, "pier_col")
	var y_cor: float = Y - 1.4 - float(Plan.CORNICE[0])
	var y_pan := Plan.layer_y(0)
	# the core behind the panel and the south slabs either side of it
	var back: float = -h + float(PANEL[1][1])
	var w0: float = PANEL[0][0]
	Solid.box(b, -h, h, Y0, Y, back, h, wall, true, true, 0.0, 0.0, "new")
	Solid.box(b, -h, -w0, Y0, Y, -h, back, wall, true, true, 0.0, 0.0, "swe")
	Solid.box(b, w0, h, Y0, Y, -h, back, wall, true, true, 0.0, 0.0, "swe")
	# under and over the panel: full face
	Solid.box(b, -w0, w0, Y0, y_pan, -h, back, wall, false, true, 0.0, 0.0, "s")
	Solid.box(b, -w0, w0, y_cor, Y, -h, back, wall, true, false, 0.0, 0.0, "s")
	# the panel's two steps and its back
	var w1: float = PANEL[1][0]
	var d1: float = -h + float(PANEL[0][1])
	for s in [-1.0, 1.0]:
		Solid.box(b, minf(s * w0, s * w1), maxf(s * w0, s * w1), y_pan, y_cor, d1, back, pier, false, false, 0.0, 0.0,
			"s" + ("e" if s < 0.0 else "w"))
	Solid.box(b, -w1, w1, y_pan, y_cor, back, back + 0.5, wall, false, false, 0.0, 0.0, "s")
	# the panel's head and foot (a step's underside / top, DEEP)
	for yy in [y_pan, y_cor]:
		var nrm := Vector3.UP if yy == y_pan else Vector3.DOWN
		b.quad(Vector3(-w0, yy, h), Vector3(w0, yy, h), Vector3(w0, yy, -back), Vector3(-w0, yy, -back), Plan.DEEP, nrm)
	# the cornice
	var o: float = Plan.CORNICE[1]
	var y1 := Y - 1.4
	var y0: float = y_cor
	var esh := Callable(Solid, "edge_col")
	Solid.box(b, -h - o, h + o, y0, y1, h - 0.5, h + o, esh)
	Solid.box(b, -h - o, h + o, y0, y1, -h - o, -h + 0.5, esh)
	Solid.box(b, h - 0.5, h + o, y0, y1, -h + 0.5, h - 0.5, esh)
	Solid.box(b, -h - o, -h + 0.5, y0, y1, -h + 0.5, h - 0.5, esh)
	# the corner strips
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var xa: float = sx * (h - CORNER_W)
			var xb: float = sx * (h + CORNER_O)
			var da: float = sd * (h - CORNER_W)
			var db: float = sd * (h + CORNER_O)
			Solid.box(b, minf(xa, xb), maxf(xa, xb), Y0, y0, minf(da, db), maxf(da, db), esh)
