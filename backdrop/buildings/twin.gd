extends "res://backdrop/base.gd"
## TWIN (THE GATE): two broad shafts on one shared lower block, joined at the top by one heavy
## lintel, so a tall opening runs right through the building from south to north with the sky
## in it. A stepped corbel head under the lintel, a broad flat set-back bar on top. From 600 m:
## two legs and a bar, sky through the middle.
##
## FORM
##   the shared block   BASE_HX x BASE_HD, ground .. L2. A closed core RECESS behind broad square
##                      corner piers and three (north / south: under the opening's edges and the
##                      middle) or one (east / west) intermediate piers; ground .. L1 only core and
##                      piers, L1 up each bay holds two broad flutes with one channel of tall dark
##                      runs. A plain heavy band closes it at L2; its closed DEEP top is the
##                      opening's floor.
##   two shafts         SHAFT_HX x SHAFT_HD at x -+SHAFT_X, L2 .. L5, OPEN_HX apart from the middle.
##                      Square corner piers, a plain plinth band. The outer face and the north and
##                      south faces one channel each; the inner face (the opening's side wall) a
##                      plain panel with one line of dark runs. Shallow (2 x SHAFT_HD), so the sky
##                      shows through the opening from the corners too.
##   the opening        2 x OPEN_HX wide, L2 .. L4 (the apex), the full depth of the shafts. Its
##                      head: two plain corbel blocks stepping in from each shaft (CORBEL_STEP
##                      each), then the lintel's beam band; every underside DEEP.
##   the lintel         between the shafts' inner panels, L4 .. L5: a beam band at its foot, a
##                      recessed core with two flutes and a channel of dark runs north and south.
##                      One plain head band runs across shafts and lintel at the top.
##   the roof           one broad low set-back block on the head band, flat: a wide flat bar.
## LIGHT: four lit strips in all (Plan.LIT_MAX is the ceiling): one on the east shaft's inner
##   panel (seen through the opening from the south-west), one short channel piece on the west
##   shaft's west face, one on the east shaft's south face, one on the lintel's north face.
##   Every east-looking outer face stays fully dark.

const BASE_HX := 59.0
const BASE_HD := 22.0
const BASE_CW := 9.0           ## the shared block's corner piers (square)
const SHAFT_HX := 17.0
const SHAFT_HD := 13.0
const SHAFT_X := 41.0
const SHAFT_CW := 6.0          ## the shafts' corner piers (square)
const OPEN_HX := SHAFT_X - SHAFT_HX   ## half the opening's width (pier front to pier front)

const RECESS := 1.6            ## core wall behind the pier fronts
const PANEL_BACK := 0.6        ## plain panels and bands stand this far behind the pier fronts
const FLUTE_OUT := 0.7
const BAY_MARGIN := 1.0
const CHANNEL_W := 3.2
const RUN_W := 2.0
const RUN_LEN := Vector2(24.0, 52.0)
const RUN_GAP := Vector2(6.0, 11.0)
const SINK := 0.3              ## parts reach this far into their neighbours (no shared faces)

const BAND_H := 10.0           ## the plain band on the shared block, where the shafts start
const PLINTH_H := 6.0          ## the shafts' plain foot band
const HEAD_H := 7.0            ## the plain head band across shafts and lintel
const BEAM_H := 10.0           ## the lintel's beam band, the opening's soffit
const CORBEL_STEP := Vector2(6.0, 12.0)   ## each corbel step: reach into the opening, height
const CORBEL_HD := 12.0        ## corbels stand a little behind the beam band's faces

## Lit pieces: "part:face:bay" -> [y0, y1] (filled in build()).
var _lit_plan := {}


func build(p_b) -> void:
	var y0 := Plan.ground_y()
	var y1 := Plan.layer_y(0)
	var yb := Plan.layer_y(1)          # the shared block's top, the opening's floor
	var ya := Plan.layer_y(3)          # the opening's apex (the lintel's underside)
	var yt := Plan.layer_y(4)          # the main roof (head band top)
	begin(p_b, yt, 404, [yb, ya])
	_lit_plan = {
		"w:3:0": [yt - 92.0, yt - 76.0],   # west shaft, west face, southern channel
		"e:1:0": [yt - 150.0, yt - 134.0], # east shaft, south face
		"e:in": [yb + 52.0, yb + 70.0],    # east shaft, inner panel (the opening's east wall)
		"l:0:0": [ya + 22.0, ya + 36.0],   # lintel, north face
	}

	# ---- the shared block: piers ground .. L2, bays L1 .. band, the band and its top (the floor)
	c = Vector2.ZERO
	var e := OPEN_HX
	var base_inter := {0: [[-e - 6.0, -e], [-3.0, 3.0], [e, e + 6.0]], 1: [[-e - 6.0, -e], [-3.0, 3.0], [e, e + 6.0]], 2: [[-3.0, 3.0]], 3: [[-3.0, 3.0]]}
	_relief("b", BASE_HX, BASE_HD, BASE_CW, y0, yb - 0.5, y1, yb - BAND_H, -1, base_inter)
	box(-BASE_HX - 0.3, BASE_HX + 0.3, yb - BAND_H, yb, -BASE_HD - 0.3, BASE_HD + 0.3, Callable(self, "band_col"))

	# ---- the two shafts (inner face: the opening's side wall)
	var shaft_inter := {}
	var bsh := Callable(self, "band_col")
	for s in [["w", -SHAFT_X, 2], ["e", SHAFT_X, 3]]:
		var key := String(s[0])
		var inner: int = s[2]
		c = Vector2(float(s[1]), 0.0)
		_relief(key, SHAFT_HX, SHAFT_HD, SHAFT_CW, yb - 0.5, yt, yb + PLINTH_H, yt - HEAD_H, inner, shaft_inter)
		block(SHAFT_HX - PANEL_BACK, SHAFT_HD - PANEL_BACK, yb - 0.5, yb + PLINTH_H, bsh)
		# one line of dark runs on the inner panel, below the corbels
		_runs(key + ":in", inner, 0.0, SHAFT_HX - PANEL_BACK, yb + PLINTH_H, ya - 2.0 * CORBEL_STEP.y - 3.0)

	# ---- the lintel between the inner panels, L4 .. roof
	c = Vector2.ZERO
	var lx := OPEN_HX + PANEL_BACK + SINK        # reaches SINK into the inner panels
	var lcore := SHAFT_HD - RECESS
	box(-lx, lx, ya + 1.0, yt - HEAD_H + SINK, -lcore, lcore, Callable(self, "wall_col"))
	box(-lx, lx, ya, ya + BEAM_H, -(SHAFT_HD - PANEL_BACK), SHAFT_HD - PANEL_BACK, bsh)
	for face in [0, 1]:
		_bay("l", face, 0, -OPEN_HX, OPEN_HX, lcore, ya + BEAM_H, yt - HEAD_H)

	# ---- the corbel head: two plain steps in from each shaft, the upper one reaching further
	for sx in [-1.0, 1.0]:
		for k in 2:
			var reach := CORBEL_STEP.x * float(2 - k)       # k 0: the upper step
			var top := ya - CORBEL_STEP.y * float(k) + SINK
			var bot := ya - CORBEL_STEP.y * float(k + 1)
			var xa: float = sx * lx
			var xb: float = sx * (OPEN_HX - reach)
			box(minf(xa, xb), maxf(xa, xb), bot, top, -CORBEL_HD, CORBEL_HD, bsh)

	# ---- one head band across shafts and lintel
	var hx := SHAFT_X + SHAFT_HX - PANEL_BACK
	box(-hx, hx, yt - HEAD_H, yt, -(SHAFT_HD - PANEL_BACK), SHAFT_HD - PANEL_BACK, bsh)

	# ---- the roof: one broad low flat set-back bar
	block(hx - 7.0, SHAFT_HD - 5.0, yt - 0.5, yt + 12.0, Callable(self, "wall_col"))
	corner_edges(hx - 7.0, SHAFT_HD - 5.0, yt, yt + 12.0)
	c = Vector2.ZERO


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
