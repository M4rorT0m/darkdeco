extends "res://backdrop/base.gd"
## ZIGGURAT: the classic set-back deco tower, kept plain. A square tower that steps in five
## times (half widths 54 / 47 / 40 / 32 / 23) and ends in a plain top block (13).
##
## Each tier: a closed CORE standing RECESS behind the tier's half width; square CORNER piers and
## broad face PIERS (fronts at the half width) that run STUB metres past the tier's roof as plain
## stubs (a row of a few strong verticals at each setback, no parapet); between them BAYS with
## two broad flutes and a channel holding tall dark window runs (fewer and narrower higher up);
## a head band under each roof and a base band on each roof's foot. Below L1 the block and its
## piers simply continue, plain. The top block is plain with one recessed slit per face.
## LIGHT: LIT pieces (see below), at most 5 short lit strips on different tiers and faces; the
## north face stays fully dark. Faces looking up or down are DEEP (the helpers).

const RECESS := 1.8          ## core wall behind the pier fronts
const PIER_D := 4.5          ## pier depth (behind its front), so the stubs read as solid blocks
const CORNER_W := 7.0
const BAND_BACK := 0.6       ## bands stand this far behind the pier fronts
const HEAD_H := 5.0
const BASE_H := 3.0
const FLUTE_OUT := 0.7
const BAY_MARGIN := 1.0
const CHANNEL_W := 3.2

## [y0, y1, half width, intermediate piers (centre, quarters), pier width, stub height,
##  run width, runs per channel (max)]
var tiers: Array = []

## lit pieces: [tier, face, bay index, run index, fraction up the run, length]
const LIT := [
	[1, 1, 1, 1, 0.35, 14.0],   # tier 2, south, left of centre, middle run
	[1, 2, 3, 0, 0.5, 12.0],    # tier 2, east, far right, lowest run
	[2, 3, 0, 0, 0.55, 12.0],   # tier 3, west (one run per channel)
	[3, 1, 1, 0, 0.4, 10.0],    # tier 4, south, lower run
	[4, 2, 0, 0, 0.45, 9.0],    # tier 5, east
]


func build(p_b) -> void:
	var g := Plan.ground_y()
	var l1 := Plan.layer_y(0)
	var y6 := Plan.layer_y(5)
	begin(p_b, y6, 505, [Plan.layer_y(1), Plan.layer_y(3), Plan.layer_y(4)])
	tiers = [
		[g, Plan.layer_y(1), 54.0, 3, 7.0, 10.0, 2.2, 2],
		[Plan.layer_y(1), Plan.layer_y(3), 47.0, 3, 7.0, 9.0, 2.2, 3],
		[Plan.layer_y(3), Plan.layer_y(4), 40.0, 1, 7.5, 8.0, 1.8, 2],
		[Plan.layer_y(4), y6, 32.0, 1, 6.5, 7.0, 1.5, 2],
		[y6, y6 + 44.0, 23.0, 1, 5.5, 5.0, 1.2, 1],
	]
	for ti in tiers.size():
		_tier(ti, l1)
	_top(y6 + 44.0, y6 + 70.0, 13.0)


## The piers of a face of half width h: [[t0, t1], ...] without the corners.
func _piers(h: float, n: int, w: float) -> Array:
	if n == 1:
		return [[-w * 0.5, w * 0.5]]
	var q := (h - CORNER_W + w * 0.5) * 0.5
	var qw := w * 0.8
	return [[-q - qw * 0.5, -q + qw * 0.5], [-w * 0.5, w * 0.5], [q - qw * 0.5, q + qw * 0.5]]


func _tier(ti: int, l1: float) -> void:
	var t: Array = tiers[ti]
	var y0: float = t[0]
	var y1: float = t[1]
	var h: float = t[2]
	var stub: float = t[5]
	var core := h - RECESS
	c = Vector2.ZERO
	var wall := Callable(self, "wall_col")
	var psh := Callable(self, "pier_col")
	var bsh := Callable(self, "band_col")
	var below := ti > 0     # tiers above the first stand on a roof: no bottom caps
	block(core, core, y0, y1, Callable(self, "recess_col"), true, not below)
	# corner piers (square) with their lighter edges, running past the roof as stubs
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var x0: float = h - CORNER_W if sx > 0 else -h
			var d0: float = h - CORNER_W if sd > 0 else -h
			box(x0, x0 + CORNER_W, y0, y1 + stub, d0, d0 + CORNER_W, psh, true, not below)
	corner_edges(h, h, y0, y1 + stub)
	# relief starts at L1; below it the block is plain
	var r0 := maxf(y0, l1)
	# head band under the roof and a base band on the foot of the relief
	block(h - BAND_BACK, h - BAND_BACK, y1 - HEAD_H, y1, bsh)
	block(h - BAND_BACK, h - BAND_BACK, r0, r0 + BASE_H, bsh, true, not below and r0 > y0 + 0.1)
	if r0 > y0 + 0.1:
		# the plain lower block: a flat wall between the piers (y0 .. L1)
		block(h - BAND_BACK - 0.6, h - BAND_BACK - 0.6, y0, r0, wall, false, true)
	var piers := _piers(h, int(t[3]), float(t[4]))
	for face in 4:
		for p in piers:
			face_box(face, p[0], p[1], h - PIER_D, h, y0, y1 + stub, psh, true, not below)
			if absf(p[0] + p[1]) < 0.1:    # lighter edges on the centre pier only
				pier_edges(face, p[0], p[1], h, r0, y1 + stub)
		# bays between corner piers and face piers
		var edges: Array = [-h + CORNER_W]
		for p in piers:
			edges.append(p[0])
			edges.append(p[1])
		edges.append(h - CORNER_W)
		for i in edges.size() >> 1:
			_bay(ti, face, i, edges[i * 2], edges[i * 2 + 1], core, r0 + BASE_H, y1 - HEAD_H)


## One bay t0..t1: two broad flutes and the channel between them with its window runs.
func _bay(ti: int, face: int, bi: int, t0: float, t1: float, core: float, y0: float, y1: float) -> void:
	var t: Array = tiers[ti]
	var tc := (t0 + t1) * 0.5
	var cw: float = CHANNEL_W if t[6] >= 1.8 else float(t[6]) + 1.2
	var c0 := tc - cw * 0.5
	var c1 := tc + cw * 0.5
	var fsh := Callable(self, "flute_col")
	face_box(face, t0 + BAY_MARGIN, c0, core - 0.2, core + FLUTE_OUT, y0, y1, fsh, false, false)
	face_box(face, c1, t1 - BAY_MARGIN, core - 0.2, core + FLUTE_OUT, y0, y1, fsh, false, false)
	# the run area, split into a few tall runs with stone between them
	var w: float = t[6]
	var ya := y0 + 4.0
	var yb := y1 - 4.0
	var lit: Array = []
	for L in LIT:
		if int(L[0]) == ti and int(L[1]) == face and int(L[2]) == bi:
			lit = L
	var runs: Array = []
	var n: int = t[7]
	if (yb - ya) < 60.0:
		n = 1
	var seg := (yb - ya) / float(n)
	for k in n:
		var a := ya + seg * k + (3.0 if k > 0 else 0.0)
		var e := ya + seg * (k + 1) - (3.0 if k < n - 1 else 0.0)
		runs.append([a, e])
	for ri in runs.size():
		var a: float = runs[ri][0]
		var e: float = runs[ri][1]
		if lit.size() > 0 and int(lit[3]) == ri:
			var ln: float = minf(float(lit[5]), e - a - 12.0)
			var ly0: float = clampf(a + (e - a) * float(lit[4]), a + 5.0, e - 4.0 - ln)
			var ly1: float = ly0 + ln
			if ln > 4.0:
				# dark below, a stone gap, the lit piece, a stone gap, dark above
				dark_run(face, tc, core, a, ly0 - 3.5, w)
				lit_run(face, tc, core, ly0, ly1, w)
				dark_run(face, tc, core, ly1 + 2.0, e, w)
				lit = []
				continue
		dark_run(face, tc, core, a, e, w)


## The plain top block: a core with one recessed slit per face (walls in front of the core on
## either side of the slit, closed over and under it).
func _top(y0: float, y1: float, h: float) -> void:
	c = Vector2.ZERO
	var core := h - 1.2
	var slit := 1.6
	var wall := Callable(self, "wall_col")
	block(core, core, y0, y1, Callable(self, "recess_col"), true, false)
	for face in 4:
		face_box(face, -h, -slit, core - 0.2, h, y0, y1, wall, true, false)
		face_box(face, slit, h, core - 0.2, h, y0, y1, wall, true, false)
		face_box(face, -slit, slit, core - 0.2, h, y1 - 5.0, y1, wall, true, true)
		face_box(face, -slit, slit, core - 0.2, h, y0, y0 + 4.0, wall, true, false)
		dark_run(face, 0.0, core, y0 + 6.0, y1 - 7.0, 1.0)
	corner_edges(h, h, y0, y1)
