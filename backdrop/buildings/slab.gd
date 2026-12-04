extends "res://backdrop/base.gd"
## SLAB: THE CENTRAL EXCHANGE, the city's telephone and telegraph exchange.
##
## CONCEPT
##   What it is: floor after floor of switch rooms, the city's calls and telegrams sorted in the
##   dark. Switch gear needs no daylight, so the long faces are almost windowless stone; the
##   ribs on them are the cable risers, a rib every 3 m, the whole height.
##   Why so thin: every rack wants a short cable run to a riser on a long face, so the block is
##   110 m wide and only 26 m deep; the end walls are blank riser shafts (one deep channel each).
##   Where people are: three operators' halls, one per bay, the only window runs (a short group
##   of three tall runs in the middle of each bay). They climb with the roof: the local exchange
##   low in the west bay (L2-L3), the trunk exchange in the middle (L3-L4), the long-distance
##   board in the east bay (L4-L5). Operators work the night shift, so a few runs are lit.
##   Why the roof climbs: each step is a taller rank of equipment lofts, each higher than the
##   last, toward the east end where the long-distance relay sits; the climb ends in the reason
##   for it, THE RELAY PYLON: the east end wall's two piers, unbroken from the base to the very
##   top, closed by one head band, with the riser channel running up between them and a thin
##   lit slot high in it, the air beacon for the flying cars.
##   Composition: three equal bays, three equal rises (36 m) between plain head bands; the pylon
##   is as thick as the west end's piers and rises 60 m (5 : 3 of a step) over the last step.
##
## FORM
##   Body: three SEGMENT cores side by side (west to east), each rising to its own head band;
##   the higher one owns the broad STEP PIER at the joint, so the step's wall is that pier's
##   side and the head band wraps it. WEST END: two corner piers (END_W thick) and the riser
##   channel between them, up to the low head band. LONG FACES: from the BASE COURSE at L1
##   (one plain proud band round the whole foot) slim ribs stand at PITCH up to each bay's
##   head band. Below L1 only cores and piers. THE PYLON (x CORNER_IN..HX): BLADE_OUT proud of
##   the long faces, read as two piers from every side: on the long faces a shallow groove
##   splits it, on the ends the riser channel (open to the east the whole height, to the west
##   above the last step); one head band closes all of it. No other parts.
## LIGHT (6 = Plan.LIT_MAX): two strips in the local exchange hall (south face, west bay), one
##   in the long-distance hall (north face, east bay), and the air beacon: one hot slot at the
##   same height in the pylon's south groove and in its east and west channels, so it reads as
##   one lantern from three sides. The west end wall and all other runs stay dark.

const HX := 55.0             ## half width
const HD := 13.0             ## half depth (pier fronts)
const CORE_D := 11.6         ## long faces' recessed wall
const END_BACK := 2.5        ## the end channels stand this far behind the end piers
const CH := 5.0              ## half width of the end channels
const END_W := 10.5          ## west end piers and the pylon: thickness along x
const CORNER_IN := HX - END_W   ## 44.5: inner edge of the end piers / the pylon
const BAYS := [[-44.5, -17.5], [-13.5, 13.5], [17.5, 44.5]]   ## rib bays (x), one per segment
const STEP_PIERS := [[-17.5, -13.5, 1], [13.5, 17.5, 2]]   ## [x0, x1, segment that owns it]
const SEG_X := [[-52.5, -17.0], [-17.5, 14.0], [13.5, 47.5]]   ## segment cores (x)
const SEG_UP := [12.0, 48.0, 84.0]   ## segment tops above L5 (equal 36 m rises)
const PITCH := 3.0           ## rib rhythm (9 recesses per bay)
const FIN_W := 0.8
const FIN_FRONT := 12.6      ## rib fronts (0.4 behind the pier fronts)
const RUN_W := 1.4
const HALL_SLOTS := [3, 4, 5]   ## recesses with window runs: the middle three of each bay
const HEAD_H := 6.0
const BAND_OUT := 0.3        ## head bands stand this far proud of what they cap
const BASE_OUT := 0.5        ## the base course at L1
const BASE_H := 4.0          ## its half height round L1
const BLADE_OUT := 1.0       ## the pylon stands this far proud of the long faces
const BLADE_UP := 48.0       ## the pylon's top above L6
const GROOVE_H := 1.1        ## half width of the groove between the pylon's two piers (long faces)
const GROOVE_D := 0.6        ## its depth

## [face, bay, recess, layer, metres above it, length]: the lit strips of the halls.
const LIT_SPEC := [
	[1, 0, 3, 1, 32.0, 20.0],
	[1, 0, 5, 1, 24.0, 16.0],
	[0, 2, 4, 3, 38.0, 18.0],
]

var _tops: Array = []        ## segment tops
var _heads: Array = []       ## segment head band bottoms
var _halls: Array = []       ## [y0, y1] of each bay's operators' hall


func build(p_b) -> void:
	var yg := Plan.ground_y()
	var y1 := Plan.layer_y(0)
	_tops = []
	_heads = []
	for u in SEG_UP:
		_tops.append(Plan.layer_y(4) + float(u))
		_heads.append(Plan.layer_y(4) + float(u) - HEAD_H)
	_halls = [
		[Plan.layer_y(1) + 10.0, Plan.layer_y(2) - 6.0],
		[Plan.layer_y(2) + 10.0, Plan.layer_y(3) - 10.0],
		[Plan.layer_y(3) + 14.0, Plan.layer_y(4) - 8.0],
	]
	var bt := Plan.layer_y(5) + BLADE_UP
	begin(p_b, _tops[2], 202)
	var psh := Callable(self, "pier_col")
	var bsh := Callable(self, "band_col")
	var fsh := Callable(self, "fin_col")
	var esh := Callable(self, "edge_col")
	var base0 := y1 - BASE_H
	var base1 := y1 + BASE_H

	# ---- the three segment cores, each closed by its head band
	for i in 3:
		var sx: Array = SEG_X[i]
		box(float(sx[0]), float(sx[1]), yg, _heads[i], -CORE_D, CORE_D, Callable(self, "core_col"), false, true)
		var b0: float = -(HX + BAND_OUT) if i == 0 else float(sx[0]) - BAND_OUT
		box(b0, float(sx[1]), _heads[i], _tops[i], -(HD + BAND_OUT), HD + BAND_OUT, bsh)

	# ---- the base course at L1, round the body and round the pylon
	box(-(HX + BASE_OUT), CORNER_IN, base0, base1, -(HD + BASE_OUT), HD + BASE_OUT, bsh)
	var bo := HD + BLADE_OUT + BASE_OUT
	box(CORNER_IN - BASE_OUT, HX + BASE_OUT, base0, base1, -bo, bo, bsh)

	# ---- west end: two corner piers, the riser channel between them
	for sd in [-1.0, 1.0]:
		_sbox(-1.0, CORNER_IN, HX, sd, CH, HD, yg, _heads[0], psh, false, true)
	_corners(-HX, yg, _heads[0])
	for s in [-1.0, 1.0]:
		var t0: float = s * CH
		face_quad(3, minf(t0, t0 + s * EDGE_W), maxf(t0, t0 + s * EDGE_W), HX + 0.04, yg, _heads[0], esh)

	# ---- long faces: step piers, ribs, the operators' halls
	for face in [0, 1]:
		for pr in STEP_PIERS:
			var yh: float = _heads[int(pr[2])]
			var ta := _t(face, float(pr[0]))
			var tb := _t(face, float(pr[1]))
			face_box(face, minf(ta, tb), maxf(ta, tb), CORE_D - 0.2, HD, yg, yh, psh, false, true)
			pier_edges(face, minf(ta, tb), maxf(ta, tb), HD, yg, yh)
		var e0: float = _t(face, -CORNER_IN)
		var e1: float = _t(face, -(CORNER_IN - EDGE_W))
		face_quad(face, minf(e0, e1), maxf(e0, e1), HD + 0.04, yg, _heads[0], esh)
		for bi in BAYS.size():
			var g: Array = BAYS[bi]
			var n := _count(bi)
			for k in range(1, n):
				var t := _t(face, float(g[0]) + PITCH * k)
				face_box(face, t - FIN_W * 0.5, t + FIN_W * 0.5, CORE_D - 0.2, FIN_FRONT, base1 - 0.5, float(_heads[bi]) + 0.5, fsh, false, false)
			for ri in HALL_SLOTS:
				_hall_run(face, bi, int(ri))

	# ---- the relay pylon: the east end's two piers, the channel, one head band
	c = Vector2(HX - END_W * 0.5, 0.0)
	var hb := END_W * 0.5
	var od := HD + BLADE_OUT
	var yb := bt - HEAD_H
	var rsh := Callable(self, "recess_col")
	for sd in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			var xa: float = c.x + sx * GROOVE_H
			var xb: float = c.x + sx * hb
			box(minf(xa, xb), maxf(xa, xb), yg, yb, minf(sd * CH, sd * od), maxf(sd * CH, sd * od), psh, false, true)
	box(CORNER_IN + END_BACK, HX - END_BACK, yg, yb, -(CH + 0.2), CH + 0.2, rsh, false, true)
	box(c.x - GROOVE_H - 0.2, c.x + GROOVE_H + 0.2, yg, yb, -(od - GROOVE_D), od - GROOVE_D, rsh, false, true)
	box(CORNER_IN - BAND_OUT, HX + BAND_OUT, yb, bt, -(od + BAND_OUT), od + BAND_OUT, bsh)
	corner_edges(hb, od, yg, yb)
	for face in [0, 1, 2, 3]:
		var ya: float = float(_tops[2]) if face == 3 else yg
		var ch: float = CH if face >= 2 else GROOVE_H
		var o: float = hb if face >= 2 else od
		for s in [-1.0, 1.0]:
			var t0: float = s * ch
			face_quad(face, minf(t0, t0 + s * EDGE_W), maxf(t0, t0 + s * EDGE_W), o + 0.04, ya, yb, esh)
	# the air beacon: one slot high in the pylon, shown to the south, east and west
	lit_run(1, 0.0, od - GROOVE_D, yb - 30.0, yb - 4.0, 1.2, true)
	lit_run(2, 0.0, hb - END_BACK, yb - 30.0, yb - 4.0, 1.2, true)
	lit_run(3, 0.0, hb - END_BACK, yb - 30.0, yb - 4.0, 1.2, true)
	c = Vector2.ZERO


## t on a long face for a plan x (the south face runs west along t).
static func _t(face: int, x: float) -> float:
	return x if face == 0 else -x


## Edge strips on the two vertical corners of an end at plan x = xc (both long faces).
func _corners(xc: float, y0: float, y1: float) -> void:
	var sx := signf(xc)
	var xa := xc - sx * EDGE_W
	var xb := xc + sx * EDGE_O
	for sd in [-1.0, 1.0]:
		var da: float = sd * (HD - EDGE_W)
		var db: float = sd * (HD + EDGE_O)
		box(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), Callable(self, "edge_col"))


## A box mirrored by sx (x) and sd (d): x in a..b, d in c0..c1 (positive side), y0..y1.
func _sbox(sx: float, xa: float, xb: float, sd: float, da: float, db: float, y0: float, y1: float, sh, top: bool, bottom: bool) -> void:
	box(minf(sx * xa, sx * xb), maxf(sx * xa, sx * xb), y0, y1, minf(sd * da, sd * db), maxf(sd * da, sd * db), sh, top, bottom)


# -------------------------------------------------------------------------------------------
# colour

## The core: wall on the long faces and the step walls, a step darker in the west channel.
func core_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.x) > absf(n.z) and absf(p.x) > HX - END_BACK - 0.5:
		return recess_col(p, n)
	return wall_col(p, n)


## Ribs: fronts between wall and pier, sides (looking along the face) a step darker.
func fin_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	if absf(n.x) > absf(n.z):
		return wall_col(p, Vector3(0, 0, n.x)).lerp(Plan.DEEP, 0.22)
	return flute_col(p, n)


# -------------------------------------------------------------------------------------------
# the operators' halls

## Recesses (= rib pitches) in bay bi.
func _count(bi: int) -> int:
	var g: Array = BAYS[bi]
	return int(round((float(g[1]) - float(g[0])) / PITCH))


## Recess ri of bay bi (counted from its west end): its centre x.
func _recess_x(bi: int, ri: int) -> float:
	var g: Array = BAYS[bi]
	var n := _count(bi)
	var a := float(g[0]) + PITCH * ri + (FIN_W * 0.5 if ri > 0 else 0.0)
	var bb := (float(g[0]) + PITCH * (ri + 1) - FIN_W * 0.5) if ri < n - 1 else float(g[1])
	return (a + bb) * 0.5


## One tall window run of bay bi's hall in recess ri: dark glass, or a lit strip (LIT_SPEC)
## with a short stone spandrel above and below it.
func _hall_run(face: int, bi: int, ri: int) -> void:
	var hall: Array = _halls[bi]
	var y0: float = hall[0]
	var y1: float = hall[1]
	var tc := _t(face, _recess_x(bi, ri))
	b.view_origin = _w3(face, tc, 2000.0, 0.0)
	for s in LIT_SPEC:
		if int(s[0]) != face or int(s[1]) != bi or int(s[2]) != ri:
			continue
		var ly: float = Plan.layer_y(int(s[3])) + float(s[4])
		var la := maxf(ly - float(s[5]) * 0.5, y0)
		var lb := minf(ly + float(s[5]) * 0.5, y1)
		if lb + 2.0 < y1 - 3.0:
			dark_run(face, tc, CORE_D, lb + 2.0, y1, RUN_W)
		if la - 2.0 > y0 + 3.0:
			dark_run(face, tc, CORE_D, y0, la - 2.0, RUN_W)
		lit_run(face, tc, CORE_D, la, lb, RUN_W)
		_fin_glow(face, tc, la, lb)
		return
	dark_run(face, tc, CORE_D, y0, y1, RUN_W)


## Warm falloff on the two rib sides flanking a lit strip: warm at the back, fading forward.
func _fin_glow(face: int, tc: float, y0: float, y1: float) -> void:
	var half := (PITCH - FIN_W) * 0.5
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.45)
	var faint := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.08)
	var t3 := _w3(face, 1.0, 0.0, 0.0) - _w3(face, 0.0, 0.0, 0.0)
	for s in [-1.0, 1.0]:
		var t: float = tc + s * (half - 0.04)
		var ba := _w3(face, t, CORE_D, y0 - 1.5)
		var bb := _w3(face, t, CORE_D, y1 + 1.0)
		var fa := _w3(face, t, FIN_FRONT, y0 - 1.5)
		var fb := _w3(face, t, FIN_FRONT, y1 + 1.0)
		b.view_origin = (ba + bb) * 0.5 - t3 * s * 100.0
		b.overlay_poly(PackedVector3Array([ba, bb, fb, fa]), [warm, warm, faint, faint], 1.0, 0.0)
