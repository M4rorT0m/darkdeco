extends "res://backdrop/base.gd"
## ZIGGURAT: the biggest mass of the five, a broad terraced stone mountain with a flat stone
## slab on top. A square block that fills the lot (112 m) and steps in only twice in big heavy
## stages (half widths 56 / 43 / 30, setbacks at L2 and L3 + 16, main roof at L4); on the main
## roof one plain low set-back terrace and one broad plain STELE slab standing across the top.
## Everything flat-topped, no points, no teeth.
##
## Each stage: a closed CORE standing RECESS behind the stage's half width; square CORNER piers
## and broad face PIERS (fronts at the half width) that end flush under the stage's HEAD band;
## between them BAYS with two broad flutes and a channel holding tall dark window runs (fewer and
## narrower higher up). The head band runs the full outline a hair proud of the pier fronts, so
## each setback has one clean straight edge; a base band on each roof's foot. Below L1 the block
## and its piers simply continue, plain.
## TOP: a plain TERRACE (TERRACE_H high, TERRACE_IN in from the top stage) and the STELE
## (STELE_W x STELE_D in plan, long side facing south / north, STELE_H high), both plain walls
## with lighter corner edge strips, tops DEEP.
## LIGHT: LIT pieces (see below), 5 short lit strips on different stages and faces; the north
## face stays fully dark. Faces looking up or down are DEEP (the helpers).

const RECESS := 1.8          ## core wall behind the pier fronts
const PIER_D := 4.5          ## pier depth (behind its front)
const CORNER_W := 7.0
const BAND_BACK := 0.6       ## bands stand this far behind the pier fronts
const HEAD_H := 5.0
const BASE_H := 3.0
const FLUTE_OUT := 0.7
const BAY_MARGIN := 1.0
const CHANNEL_W := 3.2

## [y0, y1, half width, intermediate piers (centre, quarters), pier width, (unused: 0),
##  run width, runs per channel (max)]
var tiers: Array = []

const STAGE_UP := 16.0       ## the second setback sits this far above L3
const BAND_OUT := 0.15       ## the head band stands this far proud of the pier fronts
const SINK := 0.3            ## parts sink this far into the part under them
const TERRACE_IN := 10.0     ## the terrace on the main roof, in from the top stage per side
const TERRACE_H := 22.0
const STELE_W := 26.0        ## the stele: along x (faces south / north)
const STELE_D := 10.0        ## along d
const STELE_H := 34.0

## lit pieces: [tier, face, bay index, run index, fraction up the run, length]
const LIT := [
	[0, 1, 1, 1, 0.4, 14.0],    # tier 1, south, left of centre, middle run
	[0, 2, 3, 1, 0.5, 12.0],    # tier 1, east, far right, upper run
	[1, 3, 0, 0, 0.55, 12.0],   # tier 2, west, lower run
	[1, 1, 2, 1, 0.4, 11.0],    # tier 2, south, right of centre, upper run
	[2, 2, 0, 0, 0.45, 10.0],   # tier 3, east (one run per channel)
]


func build(p_b) -> void:
	var g := Plan.ground_y()
	var l1 := Plan.layer_y(0)
	var y2 := Plan.layer_y(1)
	var ym := Plan.layer_y(2) + STAGE_UP
	var y5 := Plan.layer_y(3)        # the main roof: L4
	begin(p_b, y5, 505, [y2, ym])
	tiers = [
		[g, y2, 56.0, 3, 7.5, 10.0, 2.2, 2],
		[y2, ym, 43.0, 3, 7.0, 9.0, 2.0, 2],
		[ym, y5, 30.0, 1, 7.0, 0.0, 1.8, 2],
	]
	for ti in tiers.size():
		_tier(ti, l1)
	# the top: a plain terrace on the main roof and the stele across it
	c = Vector2.ZERO
	var ht: float = float(tiers[tiers.size() - 1][2]) - TERRACE_IN
	var yt := y5 + TERRACE_H
	var wall := Callable(self, "wall_col")
	block(ht, ht, y5 - SINK, yt, wall, true, true)
	corner_edges(ht, ht, y5, yt)
	block(STELE_W * 0.5, STELE_D * 0.5, yt - SINK, yt + STELE_H, wall, true, true)
	corner_edges(STELE_W * 0.5, STELE_D * 0.5, yt, yt + STELE_H)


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
	var yp := y1 - HEAD_H + SINK    # piers end flush under the head band
	var core := h - RECESS
	c = Vector2.ZERO
	var wall := Callable(self, "wall_col")
	var psh := Callable(self, "pier_col")
	var bsh := Callable(self, "band_col")
	var below := ti > 0     # tiers above the first stand on a roof: no bottom caps
	block(core, core, y0, y1, Callable(self, "recess_col"), true, not below)
	# corner piers (square) with their lighter edges, ending under the head band
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var x0: float = h - CORNER_W if sx > 0 else -h
			var d0: float = h - CORNER_W if sd > 0 else -h
			box(x0, x0 + CORNER_W, y0, yp, d0, d0 + CORNER_W, psh, true, not below)
	corner_edges(h, h, y0, yp)
	# relief starts at L1; below it the block is plain
	var r0 := maxf(y0, l1)
	# head band under the roof and a base band on the foot of the relief
	block(h + BAND_OUT, h + BAND_OUT, y1 - HEAD_H, y1, bsh)
	block(h - BAND_BACK, h - BAND_BACK, r0, r0 + BASE_H, bsh, true, not below and r0 > y0 + 0.1)
	if r0 > y0 + 0.1:
		# the plain lower block: a flat wall between the piers (y0 .. L1)
		block(h - BAND_BACK - 0.6, h - BAND_BACK - 0.6, y0, r0, wall, false, true)
	var piers := _piers(h, int(t[3]), float(t[4]))
	for face in 4:
		for p in piers:
			face_box(face, p[0], p[1], h - PIER_D, h, y0, yp, psh, true, not below)
			if absf(p[0] + p[1]) < 0.1:    # lighter edges on the centre pier only
				pier_edges(face, p[0], p[1], h, r0, yp)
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
