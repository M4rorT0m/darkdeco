extends "res://backdrop/base.gd"
## SLAB: a thin, wide slab block (110 m along x, 26 m along d), a ribbed wall, with a LOPSIDED
## top: the roofline climbs in three big steps from the west end to the east end, and the east
## end finishes in one tall thin blade FIN.
##
## FORM
##   Three SEGMENTS side by side along x (SEG_X), each a recessed CORE (long faces CORE_D behind
##   the face, the ends END_BACK behind the corners) rising to its own top (SEG_UP above L5:
##   west lowest, east highest, about 32 m per step); the cores overlap a little, so the higher
##   one's side wall shows above the lower one as the step. Each segment has a plain head band.
##   Four CORNER blocks (x CORNER_IN..HX, d CH..HD) carry the corners up to the top of their end.
##   LONG FACES (north, south): two broad PIERS stand at the two steps (each belongs to the higher
##   segment and rises with it) and split the face into three groups (GROUPS = the segments); in
##   each group slim FINS stand at an even PITCH from the base band at L1 up to that segment's
##   head band. Between the fins the core wall is the recess; only some recesses (RUN_SLOTS)
##   carry tall dark window runs. Below L1 only the core, the corners and the broad piers.
##   END FACES (east, west): nearly blank, one broad recessed channel between the two corner
##   blocks (the plain piers), two slim dark slots up its middle.
##   THE BLADE: a plain closed slab FIN_T thick in the plane of the east end, a little proud of
##   both long faces, rising FIN_UP above the highest step, with lighter edge strips.
## LIGHT: LIT_SPEC strips only (4): three in one loose group on the south face of the low west
##   segment, one on the north face of the east one; the ends stay dark. Each strip warms the
##   fin sides that flank it.

const HX := 55.0             ## half width
const HD := 13.0             ## half depth
const CORE_D := 11.6         ## long faces' recessed wall
const END_BACK := 2.5        ## the end channel stands this far behind the end piers
const CH := 5.0              ## half width of the end channel
const CORNER_IN := 44.4      ## inner edge of the corner blocks on the long faces
const SEG_X := [[-55.0, -20.0], [-20.0, 15.0], [15.0, 55.0]]   ## segments west to east (x)
const SEG_UP := [24.0, 56.0, 90.0]   ## their tops above L5
const PIERS := [[-20.4, -15.0, 1], [14.6, 20.0, 2]]   ## broad piers [x0, x1, segment]
const GROUPS := [[-44.4, -20.4], [-15.0, 14.6], [20.0, 44.4]]   ## fin groups (x), per segment
const PITCH := 3.0           ## fin rhythm
const FIN_W := 0.8
const FIN_FRONT := 12.6      ## fin fronts (0.4 behind the pier fronts)
const RUN_W := 1.4
const RUN_SLOTS := [[1, 3, 4, 6], [2, 5, 7], [1, 3, 4, 6]]   ## recesses with window runs, per group
const HEAD_H := 6.0
const BAND_OUT := 0.3        ## bands stand this far proud of the faces they cap
const FIN_T := 9.5           ## the blade: thickness (x)
const FIN_OUT := 1.0         ## how far it stands proud of the long faces
const FIN_DOWN := 26.0       ## it starts this far below the highest top
const FIN_UP := 54.0         ## and rises this far above it

## [face, group, recess (from the group's west end), layer, metres above it, length]: the lit
## strips (well inside Plan.LIT_MAX).
const LIT_SPEC := [
	[1, 0, 3, 3, 14.0, 22.0],
	[1, 0, 4, 3, 8.0, 16.0],
	[1, 0, 6, 3, 18.0, 18.0],
	[0, 2, 3, 4, 22.0, 18.0],
]

var _tops: Array = []        ## segment tops
var _heads: Array = []       ## segment head band bottoms


func build(p_b) -> void:
	var yg := Plan.ground_y()
	var y1 := Plan.layer_y(0)
	var y4 := Plan.layer_y(3)
	_tops = []
	_heads = []
	for u in SEG_UP:
		_tops.append(Plan.layer_y(4) + float(u))
		_heads.append(Plan.layer_y(4) + float(u) - HEAD_H)
	var ytop: float = _tops[2]
	begin(p_b, ytop, 202)
	var core := Callable(self, "core_col")
	var psh := Callable(self, "pier_col")
	var bsh := Callable(self, "band_col")
	var fsh := Callable(self, "fin_col")
	var esh := Callable(self, "edge_col")
	var xe := HX - END_BACK

	# ---- the three cores, overlapping a little, each with its head band
	for i in 3:
		var sx: Array = SEG_X[i]
		var x0: float = -xe if i == 0 else float(sx[0])
		var x1: float = xe if i == 2 else float(sx[1]) + 1.0
		box(x0, x1, yg, _heads[i], -CORE_D, CORE_D, core, false, true)
		var b0: float = -(HX + BAND_OUT) if i == 0 else float(sx[0]) - 0.7
		var b1: float = HX + BAND_OUT if i == 2 else float(sx[1]) + 1.0
		box(b0, b1, _heads[i], _tops[i], -(HD + BAND_OUT), HD + BAND_OUT, bsh)

	# ---- corner blocks (the end piers), to the top of their end
	for sx in [-1.0, 1.0]:
		var yh: float = _heads[0] if sx < 0.0 else _heads[2]
		for sd in [-1.0, 1.0]:
			_sbox(sx, CORNER_IN, HX, sd, CH, HD, yg, yh, psh, false, true)
		_corners(sx * HX, yg, yh)

	# ---- long faces: broad piers, base band, fins, window runs
	for face in [0, 1]:
		for pr in PIERS:
			var yh: float = _heads[int(pr[2])]
			var ta := _t(face, float(pr[0]))
			var tb := _t(face, float(pr[1]))
			face_box(face, minf(ta, tb), maxf(ta, tb), CORE_D - 0.2, HD, yg, yh, psh, false, true)
			pier_edges(face, minf(ta, tb), maxf(ta, tb), HD, yg, yh)
		# inner edge strips of the corner blocks
		for sx in [-1.0, 1.0]:
			var yh: float = _heads[0] if sx < 0.0 else _heads[2]
			var e0: float = _t(face, sx * CORNER_IN)
			var e1: float = _t(face, sx * (CORNER_IN - EDGE_W))
			face_quad(face, minf(e0, e1), maxf(e0, e1), HD + 0.04, yg, yh, esh)
		face_box(face, -CORNER_IN, CORNER_IN, CORE_D - 0.2, FIN_FRONT + 0.2, y1 - 3.0, y1 + 3.0, bsh, true, true)
		for gi in GROUPS.size():
			var g: Array = GROUPS[gi]
			var n := _count(gi)
			for k in range(1, n):
				var t := _t(face, float(g[0]) + PITCH * k)
				face_box(face, t - FIN_W * 0.5, t + FIN_W * 0.5, CORE_D - 0.2, FIN_FRONT, y1 + 3.0, _heads[gi], fsh, false, false)
			for ri in RUN_SLOTS[gi]:
				_runs(face, gi, int(ri), y1 + 10.0, float(_heads[gi]) - 7.0)

	# ---- end faces: channel edges and two slim dark slots
	for face in [2, 3]:
		var yh: float = _heads[2] if face == 2 else _heads[0]
		for s in [-1.0, 1.0]:
			var t0: float = s * CH
			face_quad(face, minf(t0, t0 + s * EDGE_W), maxf(t0, t0 + s * EDGE_W), HX + 0.04, yg, yh, esh)
		b.view_origin = _w3(face, 0.0, 2000.0, 0.0)
		dark_run(face, 0.0, xe, y1 + 20.0, y4 - 10.0, 1.6)
		dark_run(face, 0.0, xe, y4 + 12.0, yh - 10.0, 1.6)

	# ---- the blade fin at the east end
	c = Vector2(HX + 0.3 - FIN_T * 0.5, 0.0)
	block(FIN_T * 0.5, HD + FIN_OUT, ytop - FIN_DOWN, ytop + FIN_UP, Callable(self, "wall_col"))
	corner_edges(FIN_T * 0.5, HD + FIN_OUT, ytop - FIN_DOWN, ytop + FIN_UP)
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

## The core: wall on the long faces and the step walls, a step darker in the end channels.
func core_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.x) > absf(n.z) and absf(p.x) > HX - END_BACK - 0.5:
		return recess_col(p, n)
	return wall_col(p, n)


## Fins: fronts between wall and pier, sides (looking along the face) a step darker.
func fin_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	if absf(n.x) > absf(n.z):
		return wall_col(p, Vector3(0, 0, n.x)).lerp(Plan.DEEP, 0.22)
	return flute_col(p, n)


# -------------------------------------------------------------------------------------------
# window runs

## Recesses (= fin pitches) in group gi.
func _count(gi: int) -> int:
	var g: Array = GROUPS[gi]
	return int(round((float(g[1]) - float(g[0])) / PITCH))


## Recess ri of group gi (counted from its west end): its centre x.
func _recess_x(gi: int, ri: int) -> float:
	var g: Array = GROUPS[gi]
	var n := _count(gi)
	var a := float(g[0]) + PITCH * ri + (FIN_W * 0.5 if ri > 0 else 0.0)
	var bb := (float(g[0]) + PITCH * (ri + 1) - FIN_W * 0.5) if ri < n - 1 else float(g[1])
	return (a + bb) * 0.5


## The tall window runs of one recess y0..y1: long dark slots with stone between, and the lit
## strip of LIT_SPEC where one is set.
func _runs(face: int, gi: int, ri: int, y0: float, y1: float) -> void:
	var tc := _t(face, _recess_x(gi, ri))
	var lit: Array = []
	var ly := 0.0
	for s in LIT_SPEC:
		if int(s[0]) == face and int(s[1]) == gi and int(s[2]) == ri:
			lit = s
			ly = Plan.layer_y(int(s[3])) + float(s[4])
	b.view_origin = _w3(face, tc, 2000.0, 0.0)
	var y := y1 - rng.randf_range(0.0, 18.0)
	while y > y0 + 12.0:
		var ya := maxf(y - rng.randf_range(60.0, 120.0), y0)
		if y - ya > 10.0:
			if lit.size() > 0 and ly > ya + 4.0 and ly < y - 4.0:
				var la := maxf(ly - float(lit[5]) * 0.5, ya + 1.0)
				var lb := minf(ly + float(lit[5]) * 0.5, y - 1.0)
				if lb + 3.0 < y - 4.0:
					dark_run(face, tc, CORE_D, lb + 3.0, y, RUN_W)
				if la - 4.0 > ya + 4.0:
					dark_run(face, tc, CORE_D, ya, la - 4.0, RUN_W)
				lit_run(face, tc, CORE_D, la, lb, RUN_W)
				_fin_glow(face, tc, la, lb)
				b.view_origin = _w3(face, tc, 2000.0, 0.0)
			else:
				dark_run(face, tc, CORE_D, ya, y, RUN_W)
		y = ya - rng.randf_range(8.0, 14.0)


## Warm falloff on the two fin sides flanking a lit strip: warm at the back, fading forward.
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
