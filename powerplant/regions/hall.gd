extends "res://powerplant/kit.gd"
## THE HALL (powerplant/plan.gd BOILER, TURBINE): the tall boiler house and the long turbine hall
## east of it, two plain slabs from the ground.
##
## FORM (closed solids; faces 0 north, 1 south, 2 east, 3 west):
##   each block: a plain core, giant BUTTRESS PIERS at an even rhythm on every face (square ones
##   on the corners) that step back twice on the way up, a heavy plain CORNICE band, and in a few
##   bays one tall dark SLIT. The boiler house carries a setback crown block on its roof.
## LIGHT (step 4): two furnace slits low on the boiler house's south face, one control-room strip
##   on the turbine hall's south face. Nothing else is lit.

const BAY := 84.0            ## the pier rhythm (m, pier centre to pier centre, about)
const SLIT_W := 9.0
const CORNICE_H := 34.0
const CORNICE_P := 4.0       ## the cornice stands this far proud of the core
const CORNER := 34.0         ## corner piers: square, this wide

const FURNACE_Y0 := 14.0     ## the furnace slits, above the ground
const FURNACE_Y1 := 150.0
const FURNACE_I := 2.2
const FURNACE_REACH := 48.0

var _y0 := 0.0


func build(p_b) -> void:
	begin_pp(p_b, 401)
	_y0 = PP.ground_y()
	_furnace()
	_block(PP.BOILER, PP.boiler_y1(), [1, 2], 0)
	areas = []
	_control()
	_block(PP.TURBINE, PP.turbine_y1(), [1, 2], 1)
	areas = []
	# the boiler house's crown: a setback block on the roof
	var bo: Array = PP.BOILER
	c = Vector2((bo[0] + bo[1]) * 0.5, (bo[2] + bo[3]) * 0.5 + 10.0)
	var y1 := PP.boiler_y1()
	block(118.0, 70.0, y1, y1 + 56.0, Callable(self, "wall_col"), true, false)
	corner_edges(118.0, 70.0, y1, y1 + 56.0)
	block(122.0, 74.0, y1 + 56.0, y1 + 68.0, Callable(self, "band_col"))
	c = Vector2.ZERO


## One block [x0, x1, d0, d1, ...] from the ground to y1. slit_bays: which bays of the south face
## get a tall dark slit; kind 0 boiler, 1 turbine.
func _block(r: Array, y1: float, slit_bays: Array, kind: int) -> void:
	var hx: float = (r[1] - r[0]) * 0.5
	var hd: float = (r[3] - r[2]) * 0.5
	c = Vector2((r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5)
	var wall := Callable(self, "wall_col")
	var pier_sh := Callable(self, "pier_col")
	var band := Callable(self, "band_col")
	var corn0 := y1 - CORNICE_H
	var h := corn0 - _y0
	var stages: Array = [_y0, _y0 + h * 0.46, _y0 + h * 0.78, corn0 + 1.0]
	# the core and the cornice
	block(hx, hd, _y0, corn0 + 1.0, wall, false, true)
	block(hx + CORNICE_P, hd + CORNICE_P, corn0, y1, band)
	corner_edges(hx + CORNICE_P, hd + CORNICE_P, corn0, y1)
	for face in 4:
		var ht := half_t(face, hx, hd)
		var ho := half_o(face, hx, hd)
		var lay := _layout(ht)
		for k in 3:
			var proj: float = PP.PIER_P * float(PP.PIER_STEPS[k])
			var ya: float = stages[k]
			var yb: float = stages[k + 1]
			for pt in lay[0]:
				face_box(face, pt[0], pt[1], ho - 0.5, ho + proj, ya, yb, pier_sh, true, k == 0)
				pier_edges(face, pt[0], pt[1], ho + proj, ya, yb)
			# the corner piers: square, on both faces of the corner (built from faces 0 and 1)
			if face < 2:
				for s in [-1.0, 1.0]:
					var t0: float = s * (ht + proj)
					var t1: float = s * (ht - CORNER)
					face_box(face, minf(t0, t1), maxf(t0, t1), ho - CORNER, ho + proj, ya, yb, pier_sh, true, k == 0)
			var esh := Callable(self, "edge_col")
			face_quad(face, -ht + CORNER - EDGE_W * 2.0, -ht + CORNER, ho + proj + 0.05, ya, yb, esh)
			face_quad(face, ht - CORNER, ht - CORNER + EDGE_W * 2.0, ho + proj + 0.05, ya, yb, esh)
		# tall dark slits: the south face in the given bays, one bay on the north face
		var bays: Array = lay[1]
		var want: Array = slit_bays if face == 1 else ([int(bays.size() * 0.5)] if face == 0 else [])
		for i in want:
			if i < bays.size():
				var tc: float = (float(bays[i][0]) + float(bays[i][1])) * 0.5
				var s0 := _y0 + h * (0.34 if kind == 0 else 0.3)
				dark_run(face, tc, ho, s0, corn0 - 40.0, SLIT_W)
	c = Vector2.ZERO


## [piers between the corners [[t0, t1], ...], bays [[t0, t1], ...]] along a face of half length ht.
func _layout(ht: float) -> Array:
	var inner := 2.0 * (ht - CORNER)
	var n := maxi(2, int(round(inner / BAY)))
	var bay := (inner - float(n - 1) * PP.PIER_W) / float(n)
	var piers: Array = []
	var bays: Array = []
	for i in n:
		var ta := -ht + CORNER + float(i) * (bay + PP.PIER_W)
		bays.append([ta, ta + bay])
		if i > 0:
			piers.append([ta - PP.PIER_W, ta])
	return [piers, bays]


## The furnace glow: two tall slits low in the middle bays of the boiler house's south face,
## glowing (brighter at the bottom), each throwing warm light onto the flanking piers (area
## sources, registered before the block is built) and a painted warm falloff on the ground in front.
func _furnace() -> void:
	var r: Array = PP.BOILER
	var hx: float = (r[1] - r[0]) * 0.5
	var hd: float = (r[3] - r[2]) * 0.5
	c = Vector2((r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5)
	var bays: Array = _layout(hx)[1]
	var zf: float = -(c.y - hd)
	for i in [1, 2]:
		var tc: float = (float(bays[i][0]) + float(bays[i][1])) * 0.5
		var y0 := _y0 + FURNACE_Y0
		var y1 := _y0 + FURNACE_Y1
		var x := c.x - tc            # face 1 (south): t runs toward -x
		areas.append(Light.area(Vector3(x, (y0 + y1) * 0.5, zf + 0.5), Vector3(0, 0, 1), Vector3(SLIT_W * 0.5, 0, 0), Vector3(0, (y1 - y0) * 0.5, 0), FURNACE_I, FURNACE_REACH, Vector2(0.0, 0.85), 0.35))
		_glow_slit(tc, hd, y0, y1, SLIT_W)
		# the warm falloff on the ground in front: a fan from the slit's foot, fading out
		var gy := _y0 + 0.3
		var w := SLIT_W * 0.5
		var warm := Color(PP.LIT.r, PP.LIT.g, PP.LIT.b, 0.3)
		var clear := Color(PP.LIT.r, PP.LIT.g, PP.LIT.b, 0.0)
		var near := [Vector3(x - w - 14.0, gy, zf + 0.2), Vector3(x + w + 14.0, gy, zf + 0.2)]
		var far := [Vector3(x + w + 22.0, gy, zf + 80.0), Vector3(x - w - 22.0, gy, zf + 80.0)]
		b.overlay_poly(PackedVector3Array([near[0], near[1], far[0], far[1]]), [warm, warm, clear, clear], 1.0, 0.0)
	c = Vector2.ZERO


## One furnace slit on the south face (face 1): a glowing pane, hot at the bottom and dimming
## upward, with three thin bars, and a warm overlay fading out on the wall round it.
func _glow_slit(tc: float, o: float, y0: float, y1: float, w: float) -> void:
	b.view_origin = _w3(1, tc, o + 1000.0, (y0 + y1) * 0.5)
	var bl := _w3(1, tc - w * 0.5, o + 0.1, y0)
	var br := _w3(1, tc + w * 0.5, o + 0.1, y0)
	var up := Vector3(0, y1 - y0, 0)
	b.window(bl, br, br + up, bl + up, {"color": PP.LIT, "cols": 1, "rows": 4, "bar": 0.006,
		"intensity": 1.0, "bottom_boost": 0.8, "top_dim": 0.55, "mullion": 0.2, "fog": 0.0})
	var warm := Color(PP.LIT.r, PP.LIT.g, PP.LIT.b, 0.45)
	var clear := Color(PP.LIT.r, PP.LIT.g, PP.LIT.b, 0.0)
	var oo := o + 0.07
	var m := w * 1.2
	var inner := [_w3(1, tc - w * 0.5, oo, y0), _w3(1, tc + w * 0.5, oo, y0), _w3(1, tc + w * 0.5, oo, y1), _w3(1, tc - w * 0.5, oo, y1)]
	var outer := [_w3(1, tc - w * 0.5 - m, oo, y0), _w3(1, tc + w * 0.5 + m, oo, y0), _w3(1, tc + w * 0.5 + m, oo, y1 + 8.0), _w3(1, tc - w * 0.5 - m, oo, y1 + 8.0)]
	for k in [1, 2, 3]:
		var j: int = (k + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[k], inner[j], outer[j], outer[k]]), [warm, warm, clear, clear], 1.0, 0.0)


## The one control-room strip: a short lit strip high in one bay of the turbine hall's south face,
## with a weak source for the piers beside it.
func _control() -> void:
	var r: Array = PP.TURBINE
	var hx: float = (r[1] - r[0]) * 0.5
	var hd: float = (r[3] - r[2]) * 0.5
	c = Vector2((r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5)
	var bays: Array = _layout(hx)[1]
	var last: Array = bays[bays.size() - 1]
	var tc: float = (float(last[0]) + float(last[1])) * 0.5
	var y1 := PP.turbine_y1() - CORNICE_H - 46.0
	var y0 := y1 - 30.0
	areas.append(Light.area(Vector3(c.x - tc, (y0 + y1) * 0.5, -(c.y - hd) + 0.5), Vector3(0, 0, 1), Vector3(7, 0, 0), Vector3(0, 15, 0), 0.7, 18.0, Vector2(0.0, 0.5), 0.4))
	lit_run(1, tc, hd, y0, y1, 14.0)
	c = Vector2.ZERO


func glass_col(p: Vector3, n: Vector3) -> Color:
	return PP.GLASS.lerp(super(p, n), 0.1)
