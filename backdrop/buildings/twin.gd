extends "res://backdrop/base.gd"
## TWIN: two slim shafts of unequal height on one shared lower block, a clean slot of sky
## between them, crossed once by a plain closed link band at L5.
##
## FORM
##   the shared block   BASE_HX x BASE_HD, ground .. L4. A closed core RECESS behind broad square
##                      corner piers and two (north / south) or one (east / west) broad
##                      intermediate piers; ground .. L1 only core and piers (no windows), L1 up
##                      each bay holds two broad flutes with one channel of tall dark runs. A plain
##                      heavy band closes it at L4; its top is the closed DEEP roof round the shafts.
##   two shafts         SHAFT_HX x SHAFT_HD at x -+SHAFT_X: west to L7, east 30 m above L6. Square
##                      corner piers, a plain plinth band on the block, a plain head band. The outer
##                      broad face (west of the west shaft, east of the east one) has a centre pier
##                      and two channels, north and south one channel each, the inner face (into
##                      the slot) a plain panel. Each ends in one small plain set-back block; the
##                      west one taller and narrower, the east one lower and broader.
##   the link           one closed band between the inner faces at L5, LINK_H tall, three dark
##                      slots on each long face (the middle south one lit). Nothing else in the slot.
## LIGHT: four lit strips in all (Plan.LIT_MAX is the ceiling): the link's middle south slot,
##   one short channel piece on the west shaft's west face, one on its north face, one on the
##   east shaft's south face. Every east-looking face stays fully dark.

const BASE_HX := 48.0
const BASE_HD := 30.0
const BASE_CW := 9.0           ## the shared block's corner piers (square)
const SHAFT_HX := 17.0
const SHAFT_HD := 24.0
const SHAFT_X := 28.0
const SHAFT_CW := 6.0          ## the shafts' corner piers (square)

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
const HEAD_H := 7.0            ## the shafts' plain head band
const LINK_H := 12.0
const LINK_HD := 10.0

## Lit pieces: "shaft:face:bay" -> [y0, y1] (filled in build()).
var _lit_plan := {}


func build(p_b) -> void:
	var y0 := Plan.ground_y()
	var y1 := Plan.layer_y(0)
	var yb := Plan.layer_y(3)
	var yl := Plan.layer_y(4)
	var yw := Plan.layer_y(6)
	var ye := Plan.layer_y(5) + 30.0
	begin(p_b, yw, 404, [yb])
	_lit_plan = {
		"w:3:0": [yw - 80.0, yw - 64.0],   # west shaft, west face, southern channel, high
		"w:0:0": [yl - 24.0, yl - 10.0],   # west shaft, north face, below the link
		"e:1:0": [ye - 68.0, ye - 52.0],   # east shaft, south face
	}

	# ---- the shared block: piers ground .. L4, bays L1 .. band, the band and roof
	c = Vector2.ZERO
	var base_inter := {0: [[-19.0, -13.0], [13.0, 19.0]], 1: [[-19.0, -13.0], [13.0, 19.0]], 2: [[-3.0, 3.0]], 3: [[-3.0, 3.0]]}
	_relief("b", BASE_HX, BASE_HD, BASE_CW, y0, yb - 0.5, y1, yb - BAND_H, -1, base_inter)
	box(-BASE_HX - 0.3, BASE_HX + 0.3, yb - BAND_H, yb, -BASE_HD - 0.3, BASE_HD + 0.3, Callable(self, "band_col"))

	# ---- the two shafts
	var shaft_inter := {2: [[-2.5, 2.5]], 3: [[-2.5, 2.5]]}
	for s in [["w", -SHAFT_X, yw, 2], ["e", SHAFT_X, ye, 3]]:
		var top: float = s[2]
		c = Vector2(float(s[1]), 0.0)
		_relief(String(s[0]), SHAFT_HX, SHAFT_HD, SHAFT_CW, yb - 0.5, top, yb + PLINTH_H, top - HEAD_H, int(s[3]), shaft_inter)
		var bsh := Callable(self, "band_col")
		block(SHAFT_HX - PANEL_BACK, SHAFT_HD - PANEL_BACK, yb - 0.5, yb + PLINTH_H, bsh)
		block(SHAFT_HX - PANEL_BACK, SHAFT_HD - PANEL_BACK, top - HEAD_H, top, bsh)

	# ---- the set-back tops (they differ: west taller and narrower, east lower and broader)
	c = Vector2(-SHAFT_X, 0.0)
	block(SHAFT_HX - 6.0, SHAFT_HD - 5.0, yw - 0.5, yw + 12.0, Callable(self, "wall_col"))
	corner_edges(SHAFT_HX - 6.0, SHAFT_HD - 5.0, yw, yw + 12.0)
	c = Vector2(SHAFT_X, 0.0)
	block(SHAFT_HX - 3.5, SHAFT_HD - 9.0, ye - 0.5, ye + 8.0, Callable(self, "wall_col"))
	corner_edges(SHAFT_HX - 3.5, SHAFT_HD - 9.0, ye, ye + 8.0)

	# ---- the link band at L5, ends sunk into the inner panels
	c = Vector2.ZERO
	var inner := SHAFT_X - SHAFT_HX + PANEL_BACK + SINK
	box(-inner, inner, yl, yl + LINK_H, -LINK_HD, LINK_HD, Callable(self, "band_col"))
	for face in [0, 1]:
		for t in [-5.5, 0.0, 5.5]:
			if face == 1 and t == 0.0:
				lit_run(face, t, LINK_HD, yl + 3.0, yl + 9.0, 2.0)
			else:
				dark_run(face, t, LINK_HD, yl + 3.0, yl + 9.0, 2.0)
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
	var lit: Array = _lit_plan.get("%s:%d:%d" % [key, face, i], [])
	var y := yz - rng.randf_range(2.5, 7.0)
	while y > ya + 8.0:
		var lo := maxf(y - rng.randf_range(RUN_LEN.x, RUN_LEN.y), ya + 2.5)
		if y - lo > 6.0:
			_dark(face, tc, core, lo, y, lit)
		y = lo - rng.randf_range(RUN_GAP.x, RUN_GAP.y)
	if lit.size() == 2:
		lit_run(face, tc, core, float(lit[0]), float(lit[1]), RUN_W)


## A dark run lo..hi with the lit piece (if any) cut out of it.
func _dark(face: int, tc: float, o: float, lo: float, hi: float, lit: Array) -> void:
	if lit.size() != 2 or hi <= float(lit[0]) or lo >= float(lit[1]):
		dark_run(face, tc, o, lo, hi, RUN_W)
		return
	if float(lit[0]) - lo > 1.5:
		dark_run(face, tc, o, lo, float(lit[0]), RUN_W)
	if hi - float(lit[1]) > 1.5:
		dark_run(face, tc, o, float(lit[1]), hi, RUN_W)
