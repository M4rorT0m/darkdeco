extends "res://backdrop/base.gd"
## TWIN (THE GATE): THE TRANSIT AUTHORITY.
##
## CONCEPT
##   The offices that run the city's air lanes and elevated lines, built astride an air lane at
##   L2 .. L4: the authority's own flying cars pass right THROUGH the building. The opening is
##   the reason for the building, so every part frames it.
##   Housed: ground .. L2 the shared block (records, power, the lane's machinery under the lane
##   floor); L2 .. L5 the two legs (clerks and ticket offices, their side walls look into the
##   lane); L4 .. L5 the lintel = the great DISPATCH HALL, a bridge hall spanning the lane, the
##   heart of the building, so its tall windows carry the light; the roof is the authority's
##   landing deck, with a lift head over each leg.
##   The architect's reasoning: the lane is framed like a city gate. The legs' inner corner piers
##   are drawn out into a deep FRAME that runs from the ground to the deck on both faces and
##   turns into the opening's reveals; the head of the opening is a three-step corbel arch that
##   stands proud like a carved lintel; the hall above is a calm rank of five tall windows between
##   piers. The roof stays flat and wide because cars land there: one plain parapet band round a
##   clear deck, two low lift heads at the ends, nothing in between. Silhouette from 600 m: a
##   broad flat-topped gate with a stepped arch of sky through it.
##
## FORM
##   foot            ground .. L2 the shared block BASE_HX x BASE_HD (piers, flutes, channels);
##                   a plain base course at L1, a heavy band at L2 whose DEEP top is the lane floor.
##   legs            SHAFT_HX x SHAFT_HD at x -+SHAFT_X, L2 .. head band; outer faces one channel
##                   each, the inner face (the lane's side wall) a plain panel with one run line.
##   frame           at each inner corner one broad frame pier, proud of the face and of the
##                   reveal (FRAME_OUT), L2 .. head band; under it on the block the same pier line.
##   corbel head     three full-depth steps (CORBEL_STEP), the top one reaching furthest, standing
##                   between the frame and the hall; every underside DEEP.
##   dispatch hall   the lintel L4 .. head band: a beam band (the soffit), then five tall window
##                   bays between four hall piers, north and south.
##   roof deck       one head band across all (a slight cornice), a low continuous parapet band on
##                   its edge, two low lift heads over the legs; the middle stays clear.
## LIGHT: five lit strips (Plan.LIT_MAX is 6): the dispatch hall first, two adjacent windows on
##   the south (lower half lit), one on the north; one on the east leg's inner panel (a ticket
##   office seen through the lane); one on the west leg's south face. Everything else dark.

const BASE_HX := 59.0
const BASE_HD := 22.0
const BASE_CW := 9.0           ## the shared block's corner piers (square)
const SHAFT_HX := 17.0
const SHAFT_HD := 13.0
const SHAFT_X := 41.0
const SHAFT_CW := 6.0          ## the legs' corner piers (square)
const OPEN_HX := SHAFT_X - SHAFT_HX   ## half the opening at the legs' pier fronts (24)

const RECESS := 1.6            ## core wall behind the pier fronts
const PANEL_BACK := 0.6        ## plain panels and bands stand this far behind the pier fronts
const FLUTE_OUT := 0.7
const BAY_MARGIN := 1.0
const CHANNEL_W := 3.2
const RUN_W := 2.0
const RUN_LEN := Vector2(24.0, 52.0)
const RUN_GAP := Vector2(6.0, 11.0)
const SINK := 0.3              ## parts reach this far into their neighbours (no shared faces)

const FRAME_W := 6.0           ## the frame piers' width along the face (= the corner pier)
const FRAME_OUT := 1.2         ## how far the frame stands proud of the face and of the reveal
const COURSE := Vector2(-3.0, 5.0)   ## the base course round L1 (below, above)
const BAND_H := 10.0           ## the heavy band on the shared block (the lane floor)
const BAND_OUT := 1.5          ## the bands stand this far proud of the block's pier fronts
const HEAD_H := 7.0            ## the head band across legs and hall (the deck's edge)
const HEAD_OUT := 1.6          ## the head band's cornice beyond the legs' faces
const BEAM_H := 8.0            ## the hall's beam band, the opening's soffit
const CORBEL_STEP := Vector2(5.5, 12.0)   ## each step of the corbel arch: reach, height
const CORBEL_N := 3
const CORBEL_HD := SHAFT_HD + 0.6        ## the arch stands proud of the legs, behind the frame
const HALL_BAYS := 5
const HALL_PIER := 2.4
const HALL_WIN := 3.4
const PARAPET := Vector2(2.4, 1.2)       ## parapet band: height, thickness
const LIFT := Vector3(8.0, 8.0, 12.0)    ## lift heads: half x, half d, height

## Lit pieces: "part:face:bay" -> [y0, y1] (filled in build()).
var _lit_plan := {}


func build(p_b) -> void:
	var y0 := Plan.ground_y()
	var y1 := Plan.layer_y(0)
	var yb := Plan.layer_y(1)          # the shared block's top, the lane floor (L2)
	var ya := Plan.layer_y(3)          # the opening's apex, the hall's floor (L4)
	var yt := Plan.layer_y(4)          # the deck (head band top, L5)
	var yh := yt - HEAD_H              # the head band's foot
	begin(p_b, yt, 404, [yb, ya, yh])
	var hall_lo := ya + BEAM_H + 3.0
	_lit_plan = {
		"w:1:0": [yb + 98.0, yb + 110.0],  # west leg, south face
		"e:in": [yb + 46.0, yb + 62.0],    # east leg, inner panel (the lane's east wall)
		"h:1:1": [hall_lo, hall_lo + 14.0],  # dispatch hall, south, two windows together
		"h:1:2": [hall_lo, hall_lo + 14.0],
		"h:0:3": [hall_lo, hall_lo + 14.0],  # dispatch hall, north
	}
	var bsh := Callable(self, "band_col")
	var rv := OPEN_HX - FRAME_OUT      # the reveal: the opening's clear half width at the frame

	# ---- the shared block: piers ground .. L2, bays L1 .. band, the base course and the band
	c = Vector2.ZERO
	var e := OPEN_HX
	var base_inter := {0: [[-e - FRAME_W, -e], [-3.0, 3.0], [e, e + FRAME_W]], 1: [[-e - FRAME_W, -e], [-3.0, 3.0], [e, e + FRAME_W]], 2: [[-3.0, 3.0]], 3: [[-3.0, 3.0]]}
	_relief("b", BASE_HX, BASE_HD, BASE_CW, y0, yb - 0.5, y1 + COURSE.y, yb - BAND_H, -1, base_inter)
	var bx := BASE_HX + 0.6
	var bd := BASE_HD + BAND_OUT
	box(-bx, bx, y1 + COURSE.x, y1 + COURSE.y, -bd, bd, bsh)
	box(-bx, bx, yb - BAND_H, yb, -bd, bd, bsh)
	# the frame's pier line on the block (under the legs' frame piers), north and south
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			_frame_box(sx * e, sx * (e + FRAME_W), sd * (BASE_HD - 0.2), sd * (BASE_HD + FRAME_OUT), y0, yb - BAND_H + SINK)

	# ---- the two legs (inner face: the lane's side wall)
	var shaft_inter := {}
	for s in [["w", -SHAFT_X, 2], ["e", SHAFT_X, 3]]:
		var key := String(s[0])
		var inner: int = s[2]
		c = Vector2(float(s[1]), 0.0)
		_relief(key, SHAFT_HX, SHAFT_HD, SHAFT_CW, yb - 0.5, yh + SINK, yb + 6.0, yh, inner, shaft_inter)
		# one line of dark runs on the inner panel, below the corbel arch
		_runs(key + ":in", inner, 0.0, SHAFT_HX - PANEL_BACK, yb + 6.0, ya - CORBEL_STEP.y * CORBEL_N - 3.0)
	c = Vector2.ZERO

	# ---- the frame: one broad pier at each inner corner, proud of the face and of the reveal
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			_frame_box(sx * rv, sx * (e + FRAME_W), sd * (SHAFT_HD - FRAME_W), sd * (SHAFT_HD + FRAME_OUT), yb - 0.5, yh + SINK)

	# ---- the dispatch hall (the lintel) between the inner panels, L4 .. head band
	var lx := OPEN_HX + PANEL_BACK + SINK        # reaches SINK into the inner panels
	var lcore := SHAFT_HD - RECESS
	box(-lx, lx, ya + 1.0, yh + SINK, -lcore, lcore, Callable(self, "wall_col"))
	box(-lx, lx, ya, ya + BEAM_H, -(lcore + 1.4), lcore + 1.4, bsh)
	var pitch := 2.0 * rv / float(HALL_BAYS)
	for face in [0, 1]:
		for i in range(1, HALL_BAYS):
			var tp := -rv + pitch * float(i)
			pier(face, tp - HALL_PIER * 0.5, tp + HALL_PIER * 0.5, lcore, lcore + 1.2, ya + BEAM_H - SINK, yh + SINK)
		for j in HALL_BAYS:
			var tc := -rv + pitch * (float(j) + 0.5)
			var lit: Array = _lit_plan.get("h:%d:%d" % [face, j], [])
			var wa := ya + BEAM_H + 3.0
			var wz := yh - 5.0
			if lit.size() == 2:
				lit_run(face, tc, lcore, float(lit[0]), float(lit[1]), HALL_WIN - 1.0)
				dark_run(face, tc, lcore, float(lit[1]) + 2.0, wz, HALL_WIN)
			else:
				dark_run(face, tc, lcore, wa, wz, HALL_WIN)

	# ---- the corbel arch: three full-depth steps, the top one reaching furthest
	for sx in [-1.0, 1.0]:
		for k in CORBEL_N:
			var reach := CORBEL_STEP.x * float(CORBEL_N - k)   # k 0: the top step
			var top := ya - CORBEL_STEP.y * float(k) + SINK
			var bot := ya - CORBEL_STEP.y * float(k + 1)
			var xa: float = sx * lx
			var xb: float = sx * (rv - reach)
			box(minf(xa, xb), maxf(xa, xb), bot, top, -CORBEL_HD, CORBEL_HD, bsh)
			# a lighter edge on each step's leading corner, north and south
			var ex: float = sx * (rv - reach)
			var ex0: float = ex - 0.06 if sx > 0 else ex - EDGE_W
			var ex1: float = ex + EDGE_W if sx > 0 else ex + 0.06
			for sd in [-1.0, 1.0]:
				var da: float = sd * (CORBEL_HD - EDGE_W)
				var db: float = sd * (CORBEL_HD + EDGE_O)
				box(ex0, ex1, bot, top - SINK, minf(da, db), maxf(da, db), Callable(self, "edge_col"))

	# ---- the deck: one head band across all (a slight cornice), a low parapet band on its edge
	var hx := SHAFT_X + SHAFT_HX + 0.6
	var hd := SHAFT_HD + HEAD_OUT
	box(-hx, hx, yh, yt, -hd, hd, bsh)
	var pt := PARAPET.y
	var pz := yt + PARAPET.x
	var px := hx - 0.15                 # a hair inside the band's faces (no shared faces)
	var pd := hd - 0.15
	box(-px, px, yt - SINK, pz, pd - pt, pd, bsh)
	box(-px, px, yt - SINK, pz, -pd, -pd + pt, bsh)
	box(-px, -px + pt, yt - SINK, pz, -pd + pt - SINK, pd - pt + SINK, bsh)
	box(px - pt, px, yt - SINK, pz, -pd + pt - SINK, pd - pt + SINK, bsh)
	# two low lift heads over the legs; the deck between them stays clear
	for sx in [-1.0, 1.0]:
		c = Vector2(sx * SHAFT_X, 0.0)
		block(LIFT.x, LIFT.y, yt - SINK, yt + LIFT.z, Callable(self, "wall_col"))
		corner_edges(LIFT.x, LIFT.y, yt, yt + LIFT.z)
	c = Vector2.ZERO


## A frame pier box in world plan coordinates (any order), with lighter edges on its outer
## vertical corners.
func _frame_box(xa: float, xb: float, da: float, db: float, ya: float, yz: float) -> void:
	var x0 := minf(xa, xb)
	var x1 := maxf(xa, xb)
	var d0 := minf(da, db)
	var d1 := maxf(da, db)
	box(x0, x1, ya, yz, d0, d1, Callable(self, "pier_col"))
	var cc := c
	c = Vector2((x0 + x1) * 0.5, (d0 + d1) * 0.5)
	corner_edges((x1 - x0) * 0.5, (d1 - d0) * 0.5, ya, yz)
	c = cc


## The relief of one block hx x hd round `c`: closed core, square corner piers with edge strips
## and intermediate piers (inter: face -> [[t0, t1], ...]) from yp0 to yp1; bays (flutes and a
## channel of window runs) from ya to yz. inner: the face that gets a plain panel instead.
func _relief(key: String, hx: float, hd: float, cw: float, yp0: float, yp1: float, ya: float, yz: float, inner: int, inter: Dictionary) -> void:
	block(hx - RECESS, hd - RECESS, yp0, yp1, Callable(self, "wall_col"))
	var psh := Callable(self, "pier_col")
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var xa: float = c.x + sx * (hx - cw)
			var xb: float = c.x + sx * hx
			var da: float = c.y + sd * (hd - cw)
			var db: float = c.y + sd * hd
			box(minf(xa, xb), maxf(xa, xb), yp0, yp1, minf(da, db), maxf(da, db), psh)
	corner_edges(hx, hd, yp0, yp1)
	for face in 4:
		var of := half_o(face, hx, hd)
		var core := of - RECESS
		var ht := half_t(face, hx, hd)
		if face == inner:
			face_box(face, -ht + cw - SINK, ht - cw + SINK, core - 0.2, of - PANEL_BACK, yp0, yp1, Callable(self, "wall_col"))
			continue
		var edges: Array = [-ht + cw]
		for p in inter.get(face, []):
			pier(face, float(p[0]), float(p[1]), core, of, yp0, yp1)
			edges.append(float(p[0]))
			edges.append(float(p[1]))
		edges.append(ht - cw)
		for i in edges.size() / 2:
			_bay(key, face, i, float(edges[2 * i]), float(edges[2 * i + 1]), core, ya, yz)


## One bay t0..t1: two broad flutes, the channel between them with tall dark runs, and the lit
## piece of _lit_plan if this bay has one.
func _bay(key: String, face: int, i: int, t0: float, t1: float, core: float, ya: float, yz: float) -> void:
	var tc := (t0 + t1) * 0.5
	var fsh := Callable(self, "flute_col")
	face_box(face, t0 + BAY_MARGIN, tc - CHANNEL_W * 0.5, core - 0.2, core + FLUTE_OUT, ya - SINK, yz + SINK, fsh)
	face_box(face, tc + CHANNEL_W * 0.5, t1 - BAY_MARGIN, core - 0.2, core + FLUTE_OUT, ya - SINK, yz + SINK, fsh)
	_runs("%s:%d:%d" % [key, face, i], face, tc, core, ya, yz)


## A line of tall dark runs at tc on the plane o from ya to yz, with the lit piece of
## _lit_plan[lkey] (if any) cut into it.
func _runs(lkey: String, face: int, tc: float, o: float, ya: float, yz: float) -> void:
	var lit: Array = _lit_plan.get(lkey, [])
	var y := yz - rng.randf_range(2.5, 7.0)
	while y > ya + 8.0:
		var lo := maxf(y - rng.randf_range(RUN_LEN.x, RUN_LEN.y), ya + 2.5)
		if y - lo > 6.0:
			_dark(face, tc, o, lo, y, lit)
		y = lo - rng.randf_range(RUN_GAP.x, RUN_GAP.y)
	if lit.size() == 2:
		lit_run(face, tc, o, float(lit[0]), float(lit[1]), RUN_W)


## A dark run lo..hi with the lit piece (if any) cut out of it.
func _dark(face: int, tc: float, o: float, lo: float, hi: float, lit: Array) -> void:
	if lit.size() != 2 or hi <= float(lit[0]) or lo >= float(lit[1]):
		dark_run(face, tc, o, lo, hi, RUN_W)
		return
	if float(lit[0]) - lo > 1.5:
		dark_run(face, tc, o, lo, float(lit[0]), RUN_W)
	if hi - float(lit[1]) > 1.5:
		dark_run(face, tc, o, float(lit[1]), hi, RUN_W)
