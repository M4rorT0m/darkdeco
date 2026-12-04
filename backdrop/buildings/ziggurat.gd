extends "res://backdrop/base.gd"
## ZIGGURAT: THE HALL OF RECORDS, the city's archive and registry.
##
## CONCEPT
## Every deed, file and police record of the city is kept here. Paper is heavy and the stacks are
## deep, so this is the broadest, heaviest block of its district: a 112 m square that fills its lot
## from the ground up. Floor after floor of closed file stacks need no daylight, so the great faces
## are plain stone; the only windows are the reading rooms and registry counters on the few floors
## just above each foot (the public registry hall at L1, reading rooms above each setback), where
## a late clerk keeps a handful of strips lit. Each stage up holds older, rarer, fewer records, so
## the building steps back by one rule: each setback is 2 m narrower than the one below (12, 10, 8 m
## per side: 112 / 88 / 68 / 52 m wide), every stage is seven tenths as tall as it is wide (L1..L2
## 80 m, then 62, 48, 36 m: broad, lying oblongs, never towers), and the window channels halve each
## stage (4, 2, 1 per face). The rule ends at the top in the VAULT of the oldest and sealed records:
## 0 channels, no piers, a closed windowless block 52 m square and 36 m tall, flush and blunt under
## the heaviest band (very top L4 - 18); it is the last stage, not an ornament.
## FORM: a clear base course at L1; per stage a core wall, broad corner piers, one centre pier on
## the two lower stages, flute-framed channels and a plain head band (the setback's one straight
## edge). Upper stages stand straight on the roof below. Below L1 the block and its piers continue
## plain. No points, no teeth, no slopes.
## LIGHT: 5 lit strips (LIT), all in the reading-room zones at the foot of a stage; the north face
## and the vault are fully dark; above each reading-room zone the channels are blind stone.

const RECESS := 1.8          ## core wall behind the pier fronts
const PIER_D := 4.5          ## pier depth (behind its front)
const BAND_BACK := 0.6       ## base bands stand this far behind the pier fronts
const BAND_OUT := 0.15       ## head bands stand this far proud of the pier fronts
const BASE_H := 3.0
const FLUTE_OUT := 0.7       ## the flutes framing a channel stand this far proud of the core
const FLUTE_W := 2.4
const CHANNEL_W := 3.0
const RUN_W := 2.0
const SINK := 0.3            ## parts sink this far into the part under them
const COURSE_H := 8.0        ## the base course at L1 (half below, half above)
const COURSE_OUT := 0.45
const ZONE := 0.45           ## the reading-room zone: this share of a stage's relief height
const TALL := 0.7            ## stages above L2: height = TALL x width (as L1..L2 on 112 m: 80 m)
const VAULT_OUT := 0.6       ## the vault's crown band stands this far proud of its walls

## stages: [half width, corner pier width, centre pier width (0: none), channels per face,
##          head band height]; the last entry is the vault (no channels)
const STAGES := [
	[56.0, 9.0, 8.0, 4, 5.0],
	[44.0, 8.0, 7.0, 2, 5.0],
	[34.0, 7.0, 0.0, 1, 5.0],
	[26.0, 6.0, 0.0, 0, 7.0],
]

## lit pieces: [stage, face, channel index on the face, fraction up the run, length]
const LIT := [
	[0, 1, 1, 0.35, 14.0],    # registry hall at L1, south, left of centre
	[0, 2, 3, 0.45, 12.0],    # registry hall at L1, east, far right
	[1, 1, 1, 0.40, 12.0],    # reading room over L2, south, right of centre
	[1, 3, 0, 0.50, 11.0],    # reading room over L2, west
	[2, 2, 0, 0.40, 10.0],    # the upper reading room, east, the single channel
]

var ys: Array = []           ## stage bottoms and tops: ys[i] .. ys[i + 1]


func build(p_b) -> void:
	var g := Plan.ground_y()
	var l1 := Plan.layer_y(0)
	var y2 := Plan.layer_y(1)
	ys = [g, y2]
	for i in range(1, STAGES.size()):
		ys.append(float(ys[ys.size() - 1]) + snappedf(TALL * 2.0 * float(STAGES[i][0]), 1.0))
	var top: float = ys[ys.size() - 1]
	begin(p_b, top, 505, ys.slice(1, ys.size() - 1))
	for si in STAGES.size():
		_stage(si, l1)
	# the base course at L1: one clear plinth line the stage-1 piers stand on
	c = Vector2.ZERO
	var hc: float = float(STAGES[0][0]) + COURSE_OUT
	block(hc, hc, l1 - COURSE_H * 0.5, l1 + COURSE_H * 0.5, Callable(self, "band_col"))


## The face piers (without the corners): a centre pier of width w, or none.
func _piers(w: float) -> Array:
	return [] if w <= 0.0 else [[-w * 0.5, w * 0.5]]


func _stage(si: int, l1: float) -> void:
	var s: Array = STAGES[si]
	var h: float = s[0]
	var cw: float = s[1]
	var head: float = s[4]
	var y0: float = float(ys[si]) - (SINK if si > 0 else 0.0)
	var y1: float = ys[si + 1]
	var yp := y1 - head + SINK     # piers end flush under the head band
	var core := h - RECESS
	var below := si > 0            # stages above the first stand on a roof: no bottom caps
	c = Vector2.ZERO
	var wall := Callable(self, "wall_col")
	var psh := Callable(self, "pier_col")
	var bsh := Callable(self, "band_col")
	if si == STAGES.size() - 1:
		# THE VAULT: one sealed block, flush, under the heaviest band; nothing else
		block(h, h, y0, y1 - head + SINK, wall, true, false)
		corner_edges(h, h, y0, y1 - head + SINK)
		block(h + VAULT_OUT, h + VAULT_OUT, y1 - head, y1, bsh)
		return
	block(core, core, y0, y1, wall, true, not below)
	# corner piers (square) with their lighter edges
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var x0: float = h - cw if sx > 0 else -h
			var d0: float = h - cw if sd > 0 else -h
			box(x0, x0 + cw, y0, yp, d0, d0 + cw, psh, true, not below)
	corner_edges(h, h, y0, yp)
	# the head band: the setback's one straight edge
	block(h + BAND_OUT, h + BAND_OUT, y1 - head, y1, bsh)
	# relief starts at L1 (stage 1: on the base course) or on a base band at the stage's foot
	var r0: float
	if si == 0:
		r0 = l1 + COURSE_H * 0.5
		block(h - BAND_BACK - 0.6, h - BAND_BACK - 0.6, y0, l1, wall, false, true)
	else:
		r0 = float(ys[si]) + BASE_H
	var piers := _piers(float(s[2]))
	var n: int = s[3]
	for face in 4:
		for p in piers:
			face_box(face, p[0], p[1], h - PIER_D, h, y0, yp, psh, true, not below)
			pier_edges(face, p[0], p[1], h, r0, yp)
		if n == 0:
			continue
		# channels: evenly in the bays between the piers
		var edges: Array = [-h + cw]
		for p in piers:
			edges.append(p[0])
			edges.append(p[1])
		edges.append(h - cw)
		var nb: int = edges.size() >> 1
		var per: int = int(float(n) / float(nb))
		var ci := 0
		for bi in nb:
			var t0: float = edges[bi * 2]
			var t1: float = edges[bi * 2 + 1]
			for k in per:
				var tc := t0 + (t1 - t0) * float(k + 1) / float(per + 1)
				_channel(si, face, ci, tc, core, r0, y1 - head)
				ci += 1


## One channel at tc: two flutes framing it, the reading-room glass low down, blind stone above.
func _channel(si: int, face: int, ci: int, tc: float, core: float, y0: float, y1: float) -> void:
	var c0 := tc - CHANNEL_W * 0.5
	var c1 := tc + CHANNEL_W * 0.5
	var fsh := Callable(self, "flute_col")
	face_box(face, c0 - FLUTE_W, c0, core - 0.2, core + FLUTE_OUT, y0, y1, fsh, false, false)
	face_box(face, c1, c1 + FLUTE_W, core - 0.2, core + FLUTE_OUT, y0, y1, fsh, false, false)
	# the channel floor in shadow over its whole height
	face_quad(face, c0, c1, core + 0.04, y0, y1, Callable(self, "recess_col"))
	# the reading-room run: the lower ZONE of the stage
	var a := y0 + 3.0
	var e := y0 + (y1 - y0) * ZONE
	for L in LIT:
		if int(L[0]) == si and int(L[1]) == face and int(L[2]) == ci:
			var ln: float = minf(float(L[4]), e - a - 7.0)
			var ly0: float = a + 3.5 + (e - a - 7.0 - ln) * float(L[3])
			var ly1: float = ly0 + ln
			# dark glass below, a stone gap, the lit piece, a stone gap, dark glass above
			dark_run(face, tc, core + 0.02, a, ly0 - 2.0, RUN_W)
			lit_run(face, tc, core, ly0, ly1, RUN_W)
			dark_run(face, tc, core + 0.02, ly1 + 2.0, e, RUN_W)
			return
	dark_run(face, tc, core + 0.02, a, e, RUN_W)
