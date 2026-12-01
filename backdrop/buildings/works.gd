extends "res://backdrop/base.gd"
## WORKS: a squat, heavy works block, the lowest and broadest of the five (roof at L5).
##
## FORM (all closed solids, modelled round x 0, d 0; faces 0 north, 1 south, 2 east, 3 west):
##   A plain block from the ground up to L1 (no relief, no windows below L1). Above L1 the wall
##   stands BUT behind the half width; broad BUTTRESSES at an even rhythm stand in front of it
##   (square ones on the four corners, BW wide ones between: three on the long faces, two on the
##   short ones). They rise from the ground and step back twice near the top (STEPS: the
##   projection of each stage), a battered, fortress-like outline, and die into the cornice.
##   Between the buttresses each BAY is a pair of broad flutes with one recessed channel, and in
##   the channel ONE tall dark window slot (big industrial glass with a few thin stone bars).
##   A tall plain BASE BAND at L1, a heavy plain CORNICE with a slightly proud cap at the roof.
##   On the roof two big simple forms: a long low penthouse slab and one broad octagonal tank.
## LIGHT: three lit strips (Plan.LIT_MAX is the ceiling), one loose low group round the
##   south-west corner (two on the south face, one on the west face); north and east fully dark.

const HX := 52.0             ## half width (x) at the buttress fronts
const HD := 42.0             ## half depth (d)
const BUT := 6.0             ## the wall (flute fronts) stands this far behind the half width
const RECESS := 1.4          ## the window channels: this far behind the wall
const STEPS := [6.0, 3.4, 1.4]   ## buttress projection in front of the wall, per stage
const CORNER := 11.0         ## corner buttresses: square, this far in from the half width
const BW := 9.0              ## the buttresses between
const BAND_IN := 1.6         ## base band: this far behind the half width
const CORNICE_IN := 2.2      ## cornice: this far behind the half width
const CAP_IN := 1.6          ## the cornice's cap
const CH := 6.0              ## channel width in a bay
const WIN_W := 4.0           ## the window slot
const BASE_H := 32.0
const CORNICE_H := 22.0
const CAP_H := 4.0
const BAR_EVERY := 30.0      ## thin stone bars across the dark glass
const BAR_H := 0.6

var _y1 := 0.0
var _roof := 0.0


func build(p_b) -> void:
	var yg := Plan.ground_y()
	_y1 = Plan.layer_y(0)
	_roof = Plan.layer_y(4)
	begin(p_b, _roof, 101)
	var base_top := _y1 + BASE_H
	var corn0 := _roof - CORNICE_H
	var s1 := Plan.layer_y(3) - 20.0
	var s2 := Plan.layer_y(3) + 20.0
	var win0 := base_top + 12.0
	var win1 := Plan.layer_y(3) - 6.0
	var stages: Array = [yg, s1, s2, corn0 + 1.0]

	var wall := Callable(self, "wall_col")
	var band := Callable(self, "band_col")
	var recess := Callable(self, "recess_col")
	var pier_sh := Callable(self, "pier_col")
	c = Vector2.ZERO

	# ---- the masses: plain lower block, the recessed core above L1, bands
	block(HX - BUT, HD - BUT, yg, _y1, wall, false, true)
	block(HX - BUT - RECESS, HD - BUT - RECESS, _y1, corn0 + 1.0, recess, false, false)
	block(HX - BAND_IN, HD - BAND_IN, _y1, base_top, band)
	block(HX - CORNICE_IN, HD - CORNICE_IN, corn0, _roof - CAP_H, band, false, true)
	block(HX - CAP_IN, HD - CAP_IN, _roof - CAP_H, _roof, band)

	# ---- corner buttresses, stepping back twice
	for k in 3:
		var inset: float = BUT - float(STEPS[k])
		var ya: float = stages[k]
		var yb: float = stages[k + 1]
		for sx in [-1.0, 1.0]:
			for sd in [-1.0, 1.0]:
				var xa: float = sx * (HX - CORNER)
				var xb: float = sx * (HX - inset)
				var da: float = sd * (HD - CORNER)
				var db: float = sd * (HD - inset)
				box(minf(xa, xb), maxf(xa, xb), ya, yb, minf(da, db), maxf(da, db), pier_sh, true, k > 0)
		if yb > _y1:
			corner_edges(HX - inset, HD - inset, maxf(ya, _y1), yb)

	# ---- per face: the buttresses between, edge strips, the bays
	for face in 4:
		var ht := half_t(face, HX, HD)
		var ho := half_o(face, HX, HD)
		var wo := ho - BUT
		var co := wo - RECESS
		var lay := _layout(face)
		for k in 3:
			var proj: float = STEPS[k]
			var ya: float = stages[k]
			var yb: float = stages[k + 1]
			for bt in lay[0]:
				face_box(face, bt[0], bt[1], co - 0.2, wo + proj, ya, yb, pier_sh, true, k > 0)
				if yb > _y1:
					pier_edges(face, bt[0], bt[1], wo + proj, maxf(ya, _y1), yb)
			if yb > _y1:
				# the inner edges of the two corner buttresses on this face
				var e0 := maxf(ya, _y1)
				var esh := Callable(self, "edge_col")
				face_quad(face, -ht + CORNER - EDGE_W, -ht + CORNER, wo + proj + 0.04, e0, yb, esh)
				face_quad(face, ht - CORNER, ht - CORNER + EDGE_W, wo + proj + 0.04, e0, yb, esh)
		for bay in lay[1]:
			_bay(face, bay[0], bay[1], wo, co, base_top - 1.0, corn0 + 1.0, win0, win1)

	# ---- light: one loose low group round the south-west corner
	var south: Array = _layout(1)[1]
	var west: Array = _layout(3)[1]
	var co_s := HD - BUT - RECESS
	var co_w := HX - BUT - RECESS
	_lit(1, south[3], co_s, win0 + 2.0, win0 + 28.0)
	_lit(1, south[2], co_s, win0 + 12.0, win0 + 32.0)
	_lit(3, west[0], co_w, win0 + 6.0, win0 + 28.0)

	# ---- the roof: a long low penthouse slab and one broad tank
	c = Vector2(-12.0, 4.0)
	block(24.0, 15.0, _roof, _roof + 12.0, wall, true, false)
	corner_edges(24.0, 15.0, _roof, _roof + 12.0)
	block(24.6, 15.6, _roof + 12.0, _roof + 14.5, band)
	c = Vector2(30.0, -18.0)
	prism(chamfered(10.0, 3.2), _roof, _roof + 18.0, wall, false, false)
	prism(chamfered(10.6, 3.4), _roof + 17.0, _roof + 21.0, band)
	prism(chamfered(7.0, 2.2), _roof + 21.0, _roof + 24.0, wall, true, false)
	c = Vector2.ZERO


## Dark glass: a clear step darker than the channel floor, so the one tall slot per bay reads.
func glass_col(p: Vector3, n: Vector3) -> Color:
	return Plan.GLASS.lerp(wall_col(p, n), 0.12)


## [buttresses between the corners [[t0, t1], ...], bays [[t0, t1], ...]] of a face.
func _layout(face: int) -> Array:
	var ht := half_t(face, HX, HD)
	var n := 4 if face < 2 else 3
	var t_in := -ht + CORNER
	var bay := (2.0 * (ht - CORNER) - float(n - 1) * BW) / float(n)
	var buts: Array = []
	var bays: Array = []
	for i in n:
		var ta := t_in + float(i) * (bay + BW)
		bays.append([ta, ta + bay])
		if i > 0:
			buts.append([ta - BW, ta])
	return [buts, bays]


## One bay t0..t1: two broad flutes at the wall plane wo, the channel between them (its floor
## is the core at co) with one tall dark window slot crossed by a few thin stone bars.
func _bay(face: int, t0: float, t1: float, wo: float, co: float, y0: float, y1: float, win0: float, win1: float) -> void:
	var tc := (t0 + t1) * 0.5
	var fsh := Callable(self, "flute_col")
	face_box(face, t0, tc - CH * 0.5, co - 0.2, wo, y0, y1, fsh, false, false)
	face_box(face, tc + CH * 0.5, t1, co - 0.2, wo, y0, y1, fsh, false, false)
	b.view_origin = _w3(face, tc, co + 1000.0, (win0 + win1) * 0.5)
	dark_run(face, tc, co, win0, win1, WIN_W)
	var y := win0 + BAR_EVERY
	while y < win1 - 10.0:
		face_quad(face, tc - WIN_W * 0.5, tc + WIN_W * 0.5, co + 0.1, y, y + BAR_H, fsh)
		y += BAR_EVERY


## A lit stretch of a bay's window slot (in front of the dark glass and its bars).
func _lit(face: int, bay: Array, co: float, y0: float, y1: float) -> void:
	var tc: float = (float(bay[0]) + float(bay[1])) * 0.5
	lit_run(face, tc, co + 0.06, y0, y1, WIN_W)
