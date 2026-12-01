extends "res://backdrop/base.gd"
## SLAB: a broad thin slab block (100 m along x, 52 m along d), ground to L6, a ribbed wall.
##
## FORM
##   A recessed CORE (long faces CORE_D, ends END_CORE behind the corners) with four square-ish
##   CORNER blocks (x CORNER_IN..HX, d CH..HD) that carry the corners of all four faces.
##   The ends step in at L5: below it the corners reach HX, above it HX_UP; a plain cornice
##   caps the lower step. A plain head band runs round the top, a low stepped parapet block
##   sits in the middle of the roof.
##   LONG FACES (north, south): two broad PIERS split the face into three equal groups; in each
##   group slim FINS stand at an even PITCH from the base band at L1 up to the head band. Between
##   the fins the core wall is the recess; only some recesses (RUN_SLOTS) carry tall dark window
##   runs. Below L1 only the core, the corners and the broad piers (no fins, no windows).
##   END FACES (east, west): nearly blank, one broad recessed channel between the two corner
##   blocks (the plain piers), one slim dark slot up its middle.
## LIGHT: LIT_SPEC strips only (4): three in one loose group on the south face, one on the
##   north; the ends stay dark. Each strip warms the fin sides that flank it.

const HX := 50.0             ## half width below L5
const HX_UP := 46.0          ## half width above L5 (the ends step in)
const HD := 26.0             ## half depth
const CORE_D := 24.6         ## long faces' recessed wall
const END_BACK := 2.5        ## the end channel stands this far behind the end piers
const CH := 10.0             ## half width of the end channel
const CORNER_IN := 40.0      ## inner edge of the corner blocks on the long faces
const BROAD := [12.0, 16.0]  ## the broad piers on the long faces (t, both signs)
const GROUPS := [[-40.0, -16.0], [-12.0, 12.0], [16.0, 40.0]]
const PITCH := 3.0           ## fin rhythm
const FIN_W := 0.8
const FIN_FRONT := 25.6      ## fin fronts (0.4 behind the pier fronts)
const RUN_W := 1.4
const RUN_SLOTS := [[1, 3, 4, 6], [2, 5], [1, 3, 4, 6]]   ## recesses with window runs, per group
const HEAD_H := 6.0
const CORNICE_H := 5.0
const BAND_OUT := 0.3        ## bands stand this far proud of the faces they cap

## [face, group, recess, y centre, length]: the lit strips (well inside Plan.LIT_MAX).
const LIT_SPEC := [
	[1, 0, 3, 258.0, 22.0],
	[1, 0, 4, 252.0, 16.0],
	[1, 0, 6, 262.0, 18.0],
	[0, 2, 3, 338.0, 18.0],
]


func build(p_b) -> void:
	var yg := Plan.ground_y()
	var y1 := Plan.layer_y(0)
	var y5 := Plan.layer_y(4)
	var y6 := Plan.layer_y(5)
	var yh := y6 - HEAD_H
	begin(p_b, y6, 202)
	var core := Callable(self, "core_col")
	var psh := Callable(self, "pier_col")
	var bsh := Callable(self, "band_col")
	var fsh := Callable(self, "fin_col")

	# ---- core: lower to L5 (ends at HX - END_BACK), upper to the head band
	box(-(HX - END_BACK), HX - END_BACK, yg, y5, -CORE_D, CORE_D, core)
	box(-(HX_UP - END_BACK), HX_UP - END_BACK, y5, yh, -CORE_D, CORE_D, core, false, false)

	# ---- corner blocks (the end piers), stepping in at L5
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			_sbox(sx, CORNER_IN, HX, sd, CH, HD, yg, y5, psh, true, true)
			_sbox(sx, CORNER_IN, HX_UP, sd, CH, HD, y5, yh, psh, false, false)
		# the cornice on the lower step
		_sbox(sx, CORNER_IN, HX + BAND_OUT, 1.0, -(HD + BAND_OUT), HD + BAND_OUT, y5 - CORNICE_H, y5, bsh, true, true)

	# ---- head band round the top
	box(-(HX_UP + BAND_OUT), HX_UP + BAND_OUT, yh, y6, -(HD + BAND_OUT), HD + BAND_OUT, bsh)

	# ---- long faces: broad piers, base band, fins, window runs
	for face in [0, 1]:
		for s in [-1.0, 1.0]:
			face_box(face, s * BROAD[0], s * BROAD[1], CORE_D - 0.2, HD, yg, yh, psh, false, true)
			pier_edges(face, minf(s * BROAD[0], s * BROAD[1]), maxf(s * BROAD[0], s * BROAD[1]), HD, yg, yh)
			# inner edge strip of the corner block
			var e0: float = s * CORNER_IN
			face_quad(face, minf(e0, e0 + s * EDGE_W), maxf(e0, e0 + s * EDGE_W), HD + 0.04, yg, yh, Callable(self, "edge_col"))
		face_box(face, -CORNER_IN, CORNER_IN, CORE_D - 0.2, FIN_FRONT + 0.2, y1 - 3.0, y1 + 3.0, bsh, true, true)
		for gi in GROUPS.size():
			var g: Array = GROUPS[gi]
			var n := int(round((float(g[1]) - float(g[0])) / PITCH))
			for k in range(1, n):
				var t: float = float(g[0]) + PITCH * k
				face_box(face, t - FIN_W * 0.5, t + FIN_W * 0.5, CORE_D - 0.2, FIN_FRONT, y1 + 3.0, yh, fsh, false, false)
			for ri in RUN_SLOTS[gi]:
				_runs(face, gi, int(ri), y1 + 10.0, yh - 7.0)

	# ---- end faces: channel edges and one slim dark slot
	for face in [2, 3]:
		for sp in [[yg, y5 - CORNICE_H, HX], [y5, yh, HX_UP]]:
			var o: float = sp[2]
			for s in [-1.0, 1.0]:
				var t0: float = s * CH
				face_quad(face, minf(t0, t0 + s * EDGE_W), maxf(t0, t0 + s * EDGE_W), o + 0.04, sp[0], sp[1], Callable(self, "edge_col"))
		b.view_origin = _w3(face, 0.0, 2000.0, 0.0)
		dark_run(face, 0.0, HX - END_BACK, y1 + 20.0, y5 - CORNICE_H - 14.0, 1.6)
		dark_run(face, 0.0, HX_UP - END_BACK, y5 + 12.0, yh - 10.0, 1.6)
	corner_edges(HX, HD, yg, y5 - CORNICE_H)
	corner_edges(HX_UP, HD, y5, yh)

	# ---- the low stepped parapet block on the roof
	block(22.0, 12.0, y6, y6 + 12.0, Callable(self, "wall_col"), true, false)
	block(10.0, 7.0, y6 + 12.0, y6 + 24.0, Callable(self, "wall_col"), true, false)
	corner_edges(22.0, 12.0, y6, y6 + 12.0)


## A box mirrored by sx (x) and sd (d): x in a..b, d in c0..c1 (positive side), y0..y1.
func _sbox(sx: float, xa: float, xb: float, sd: float, da: float, db: float, y0: float, y1: float, sh, top: bool, bottom: bool) -> void:
	box(minf(sx * xa, sx * xb), maxf(sx * xa, sx * xb), y0, y1, minf(sd * da, sd * db), maxf(sd * da, sd * db), sh, top, bottom)


# -------------------------------------------------------------------------------------------
# colour

## The core: wall on the long faces, a step darker in the end channels.
func core_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.x) > absf(n.z):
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

## Recess ri of group gi: its centre t.
func _recess_t(gi: int, ri: int) -> float:
	var g: Array = GROUPS[gi]
	var n := int(round((float(g[1]) - float(g[0])) / PITCH))
	var a := float(g[0]) + PITCH * ri + (FIN_W * 0.5 if ri > 0 else 0.0)
	var bb := float(g[0]) + PITCH * (ri + 1) - (FIN_W * 0.5 if ri < n - 1 else 0.0)
	return (a + bb) * 0.5


## The tall window runs of one recess y0..y1: long dark slots with stone between, and the lit
## strip of LIT_SPEC where one is set.
func _runs(face: int, gi: int, ri: int, y0: float, y1: float) -> void:
	var tc := _recess_t(gi, ri)
	var lit: Array = []
	for s in LIT_SPEC:
		if int(s[0]) == face and int(s[1]) == gi and int(s[2]) == ri:
			lit = s
	b.view_origin = _w3(face, tc, 2000.0, 0.0)
	var y := y1 - rng.randf_range(0.0, 18.0)
	while y > y0 + 12.0:
		var ya := maxf(y - rng.randf_range(60.0, 120.0), y0)
		if y - ya > 10.0:
			if lit.size() > 0 and float(lit[3]) > ya + 4.0 and float(lit[3]) < y - 4.0:
				var la := maxf(float(lit[3]) - float(lit[4]) * 0.5, ya + 1.0)
				var lb := minf(float(lit[3]) + float(lit[4]) * 0.5, y - 1.0)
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
