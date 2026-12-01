extends "res://station/kit.gd"
## Part "body" of scene "station": body_y0() (just under the station at L1) .. top_y0() (L7), the
## department store's block (the store front itself is regions/store.gd, the station
## regions/station.gd, the mouths regions/portals.gd).
## Plan: station/plan.gd.
##
## FORM: a closed CORE at S.core() (RECESS behind the pier fronts at S.HALF) built as closed
##   boxes round the HOLLOW (S.hollow_boxes(): the tunnel along x at the deck and the hall behind
##   the colonnade). The hollow's floor, walls and ceiling are faces of these boxes, painted by
##   kit.gd's hall light. In front of the core on every face: square corner piers, three major
##   piers (t = 0, +-MAJOR_T) and between them calm bays: two broad raised flutes with one narrow
##   channel between them, in the channel a few tall narrow dark window runs (press/regions/body.gd
##   vocabulary, simpler). A base band and a head cornice close the body.
## LIGHT: at most backdrop/plan.gd LIT_MAX lit strips on the whole body (lit_run counts them),
##   in loose groups: LIT_PLAN below. Everything else is dark glass.
## KEEP-OUTS: the front leaves S.front_clear() to the station part (the colonnade) and
##   S.store_clears() to the store part; the west and east faces leave S.portal_clear() to the
##   portals part. Above the shop band the front keeps only its two outer bays (_zones()).
## Axes: x east, d north (world z = -d), y up. Faces 0 north, 1 south (front), 2 east, 3 west.

const CORNER_W := 7.0
const MAJOR_T := 27.0
const MAJOR_W := 4.5
const BASE_H := 6.0
const CORNICE_H := 8.0
const FLUTE_OUT := 0.7
const BAY_MARGIN := 1.0
const CHANNEL_W := 3.2
const RUN_W := 1.8
const RUN_LEN := Vector2(24.0, 52.0)
const RUN_GAP := Vector2(7.0, 12.0)

## The lit strips (at most 6, none on the front: the store front carries the front's light):
## [face, bay index 0..3, y0 above body_y0(), length].
const LIT_PLAN := [
	[0, 1, 330.0, 24.0], [0, 2, 372.0, 18.0],
	[2, 0, 420.0, 20.0], [2, 3, 230.0, 18.0],
	[3, 3, 150.0, 18.0], [3, 0, 396.0, 22.0],
]

var y_lo := 0.0
var y_hi := 0.0


func build(p_b) -> void:
	start(p_b, 3307)
	y_lo = S.body_y0()
	y_hi = S.top_y0()
	_core()
	_relief()


# -------------------------------------------------------------------------------------------
# the core round the hollow

func _core() -> void:
	var cc := S.core()
	var sh := Callable(self, "wall_col")
	var fl := Callable(self, "floor_col")
	var yd := S.deck_y()
	var yt := S.tunnel_top()
	var yh := S.hall_top()
	var hx := S.HALL_HX
	var d0 := S.tun_d0()
	var d1 := S.tun_d1()
	# below the deck (its top is the track bed and the hall floor)
	sbox(-cc, cc, y_lo, yd, -cc, cc, fl, 6.0)
	# above the hall (its underside is the hall's ceiling)
	sbox(-cc, cc, yh, y_hi, -cc, cc, sh, 6.0)
	# the band deck .. hall top round the hollow
	sbox(-cc, cc, yd, yh, S.HALL_N, cc, sh, 4.0)                 # behind the hall's back wall
	for sx in [-1.0, 1.0]:
		var xa: float = hx if sx > 0 else -cc
		var xb: float = cc if sx > 0 else -hx
		sbox(xa, xb, yt, yh, -cc, S.HALL_N, sh, 4.0)             # above the tunnel
		sbox(xa, xb, yd, yt, -cc, d0, sh, 4.0)                   # south of the tunnel
		sbox(xa, xb, yd, yt, d1, S.HALL_N, sh, 4.0)              # north of the tunnel
	# in front of the hall the colonnade (station part) closes the band


# -------------------------------------------------------------------------------------------
# relief

func _relief() -> void:
	var h := S.HALF
	var cc := S.core()
	var psh := Callable(self, "pier_col")
	c = Vector2.ZERO
	# corner piers, full height
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var x0: float = h - CORNER_W if sx > 0 else -h
			var d0: float = h - CORNER_W if sd > 0 else -h
			box(x0, x0 + CORNER_W, y_lo, y_hi, d0, d0 + CORNER_W, psh)
	corner_edges(h, h, y_lo, y_hi)
	# base band and head cornice
	block(h - 0.6, h - 0.6, y_lo, y_lo + BASE_H, Callable(self, "band_col"))
	block(h + 0.4, h + 0.4, y_hi - CORNICE_H, y_hi, Callable(self, "band_col"))
	var a0 := y_lo + BASE_H
	var a1 := y_hi - CORNICE_H
	for face in 4:
		for z in _zones(face, a0, a1):
			var za: float = z[0]
			var zb: float = z[1]
			for pr in z[2]:
				var t: float = pr[0]
				var w: float = pr[1]
				for sp in _cut_spans(face, t - w * 0.5, t + w * 0.5, za, zb):
					pier(face, t - w * 0.5, t + w * 0.5, cc, h, sp[0], sp[1])
			var bays: Array = z[3]
			for i in bays.size():
				var bt: Vector2 = bays[i]
				for sp in _cut_spans(face, bt.x, bt.y, za, zb):
					_bay(face, i, bt.x, bt.y, cc, sp[0], sp[1])


## The relief zones of a face: [y0, y1, piers [[t, width], ...], bays [Vector2(t0, t1), ...]].
## The front changes rhythm at the store: above the shop band's foot only the outer bays remain,
## beside the store's pylons, behind a narrow pier.
func _zones(face: int, a0: float, a1: float) -> Array:
	var std: Array = [[-MAJOR_T, MAJOR_W], [0.0, MAJOR_W], [MAJOR_T, MAJOR_W]]
	if face != 1:
		return [[a0, a1, std, _bays()]]
	var ys := S.shop_y0() - 1.0
	var pw := 2.0
	var pt: float = float(S.SPYLON_X[1]) + pw * 0.5
	var w := S.HALF - CORNER_W
	return [
		[a0, ys, std, _bays()],
		[ys, a1, [[-pt, pw], [pt, pw]], [Vector2(-w, -pt - pw * 0.5), Vector2(pt + pw * 0.5, w)]],
	]


func _bays() -> Array:
	var h := S.HALF
	var m := MAJOR_W * 0.5
	return [Vector2(-h + CORNER_W, -MAJOR_T - m), Vector2(-MAJOR_T + m, -m), Vector2(m, MAJOR_T - m), Vector2(MAJOR_T + m, h - CORNER_W)]


## The keep-outs of a face (other parts build there; the body leaves the plain core wall).
func _clears(face: int) -> Array:
	if face == 1:
		var r: Array = [S.front_clear()]
		r.append_array(S.store_clears())
		return r
	if face >= 2:
		return [S.portal_clear(face)]
	return []


## The y spans of t0..t1 on a face outside the face's keep-outs (spans under 4 m are dropped).
func _cut_spans(face: int, t0: float, t1: float, y0: float, y1: float) -> Array:
	var spans: Array = [[y0, y1]]
	for r: Rect2 in _clears(face):
		if t1 <= r.position.x or t0 >= r.end.x:
			continue
		var nxt: Array = []
		for sp in spans:
			var a: float = sp[0]
			var c2: float = sp[1]
			if c2 <= r.position.y or a >= r.end.y:
				nxt.append(sp)
				continue
			if r.position.y - a > 0.0:
				nxt.append([a, r.position.y])
			if c2 - r.end.y > 0.0:
				nxt.append([r.end.y, c2])
		spans = nxt
	var out: Array = []
	for sp in spans:
		if float(sp[1]) - float(sp[0]) > 4.0:
			out.append(sp)
	return out


## One bay t0..t1 (index bi) y0..y1: two flutes, the channel between them with its window runs.
func _bay(face: int, bi: int, t0: float, t1: float, cc: float, y0: float, y1: float) -> void:
	var tc := (t0 + t1) * 0.5
	var c0 := tc - CHANNEL_W * 0.5
	var c1 := tc + CHANNEL_W * 0.5
	var fsh := Callable(self, "flute_col")
	face_box(face, t0 + BAY_MARGIN, c0, cc - 0.2, cc + FLUTE_OUT, y0, y1, fsh)
	face_box(face, c1, t1 - BAY_MARGIN, cc - 0.2, cc + FLUTE_OUT, y0, y1, fsh)
	# the runs: tall narrow dark slots with stone between them; lit where LIT_PLAN says
	var y := y1 - rng.randf_range(3.0, 8.0)
	while y > y0 + 8.0:
		var ya := maxf(y - rng.randf_range(RUN_LEN.x, RUN_LEN.y), y0 + 3.0)
		if y - ya > 8.0:
			_run(face, bi, tc, cc, ya, y)
		y = ya - rng.randf_range(RUN_GAP.x, RUN_GAP.y)


func _run(face: int, bi: int, tc: float, cc: float, ya: float, yb: float) -> void:
	var lit := []
	for e in LIT_PLAN:
		if int(e[0]) != face or int(e[1]) != bi:
			continue
		var la: float = maxf(y_lo + float(e[2]), ya + 1.0)
		var lb: float = minf(y_lo + float(e[2]) + float(e[3]), yb - 1.0)
		if lb - la > 6.0:
			lit.append([la, lb])
	if lit.is_empty():
		dark_run(face, tc, cc, ya, yb, RUN_W)
		return
	var y := ya
	for l in lit:
		if float(l[0]) - y > 0.5:
			dark_run(face, tc, cc, y, l[0], RUN_W)
		lit_run(face, tc, cc, l[0], l[1], RUN_W)
		y = l[1]
	if yb - y > 0.5:
		dark_run(face, tc, cc, y, yb, RUN_W)
