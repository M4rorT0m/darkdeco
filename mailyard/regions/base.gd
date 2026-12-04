extends "res://mailyard/kit.gd"
## TERRITORY base: the deck slab, what carries it (plinth or stilts, plan UNDER), the outer wall
## with the rail gate frame, the four corner pylons, the deck's paving and its lamp standards.
## Numbers shared with other territories: mailyard/plan.gd. Helpers: mailyard/kit.gd.
##
## Detail pass 1:
##   plinth   four battered steps; on the upper three a monumental order of battered buttress
##            piers in groups (pairs, triples) with DEEP recesses between the piers of a group and
##            plain bays between groups; one heavy flat ledge at the top of every step
##   wall     battered outer face with battered buttresses on a 60 m order (aligned with the
##            plinth's piers), a plain inner face with broad shallow pilasters, a flat coping slab
##            and a wall-walk with straight stone parapets on both edges
##   gate     the rail gate framed by two giant flanking piers and a stepped flat lintel
##   pylons   three telescoping flat tiers with corner piers; one tall lit slot high on each of
##            the two outward faces, its warm falloff painted on reveals, sill and stone below
##   deck     a calm 30 m joint grid and broader lane strips for the main routes (stone-light)
##   lamps    six lamp standards on the open deck east of the hall (light on their own shaft)
##
## FACE FRAMES (as backdrop/base.gd): face 0 north, 1 south, 2 east, 3 west of a plan rect r;
## t runs along the face in plan units (x for north / south, d for east / west), o points out
## of the face (o = 0 on the face, negative inside the rect).

# --- the plinth's order (t centres of the piers; a group = piers joined by DEEP recesses) -----
const ORDER_N := [[-450.0, -390.0, -330.0], [-210.0, -150.0], [-30.0, 30.0], [150.0, 210.0], [330.0, 390.0, 450.0]]
## south: pairs between the finger piers (whose fin walls are the big verticals there), then
## a triple and a pair under the rail head
const ORDER_S := [[-420.0, -370.0], [-280.0, -230.0], [-140.0, -90.0], [0.0, 50.0], [170.0, 230.0, 290.0], [410.0, 470.0]]
## east: the pair under the rail gate's flanking piers, a triple under the gatehouse, two pairs
const ORDER_E := [[-131.5, -88.5], [-50.0, 10.0, 70.0], [190.0, 250.0], [370.0, 430.0]]
const ORDER_W := [[-110.0, -50.0], [70.0, 130.0, 190.0, 250.0], [370.0, 430.0]]
const PIER_HW0 := 9.0                  ## plinth pier half width at its foot ...
const PIER_HW1 := 7.0                  ## ... and under the ledge
const LEDGE_H := 9.0                   ## the flat ledge at the top of each lower step
const LEDGE_P := 8.0                   ## how far it stands out of the step face
const EDGE_LEDGE_H := 12.0             ## the ledge round the deck's edge (top of step 0) ...
const EDGE_LEDGE_P := 7.0              ## ... which also carries the wall buttresses

# --- the outer wall -----------------------------------------------------------------------------
const WALL_GRID_N := [-510.0, -450.0, -390.0, -330.0, -270.0, -210.0, -150.0, -90.0, -30.0,
	30.0, 90.0, 150.0, 210.0, 270.0, 330.0, 390.0, 450.0, 510.0]
const WALL_GRID_W := [-110.0, -50.0, 10.0, 70.0, 130.0, 190.0, 250.0, 310.0, 370.0, 430.0]
const WALL_GRID_E := [-50.0, 130.0, 190.0, 250.0, 310.0, 370.0, 430.0]   ## not at the gate / gatehouse
const WALL_BATTER := 4.0               ## the outer face leans in this much from foot to top
const COPING_H := 3.0
const COPING_P := 1.5                  ## coping stands out of both faces
const PARAPET_H := 1.3
const PARAPET_T := 0.6
const BUTTRESS_HW := 8.0
const PILASTER_HW := 7.0
const PILASTER_P := 1.2

# --- the rail gate frame --------------------------------------------------------------------------
const GATE_REVEAL := 1.5               ## the frame stands back this far from the opening's edges
const GATE_PIER_W := 16.0
const GATE_FRAME_H := 33.0             ## the frame's opening is this tall (the wall's is RAIL_GATE_H)

# --- the corner pylons ----------------------------------------------------------------------------
const PYLON_TIERS := [[0.0, 60.0, 0.0], [60.0, 84.0, 6.0], [84.0, 100.0, 11.0]]   ## [y0, y1 above L2, inset]
const PYLON_CORNER := 7.0              ## corner pier size on each face
const SLOT_HW := 1.5
const SLOT_Y := [32.0, 54.0]           ## the lit slot, above L2
const SLOT_FIN := 4.0
const SLOT_FIN_P := 2.5

# --- the deck surface -----------------------------------------------------------------------------
const GRID := 30.0
const JOINT_W := 0.45
const PAVE_UP := 0.025                 ## lines lie this far above the deck top
const QUAY_ROAD := [-585.0, 585.0, -180.0, -160.0]   ## airyard's (blueprint: 20 m along the quay)
const LANE_EDGE := 0.6
const JOINT_COL := Color("#223037")
const LANE_COL := Color("#19252b")
const LANE_EDGE_COL := Color("#34474f")

# --- lamp standards ------------------------------------------------------------------------------
const LAMPS := [Vector2(127.0, 48.0), Vector2(195.0, 46.0), Vector2(272.0, 46.0),
	Vector2(127.0, 14.0), Vector2(255.0, -80.0), Vector2(281.0, -80.0)]
const LAMP_H := 15.0

var deep_sh: Callable
var edge_sh: Callable
var lit_things := 0


func build(p_b) -> void:
	begin_my(p_b, 11)
	deep_sh = Callable(self, "_deep_col")
	edge_sh = Callable(self, "edge_col")
	lit_things = 0
	_deck()
	_walls()
	_gate()
	for k in P.CORNERS.size():
		_pylon(P.CORNERS[k], [[0, 3], [0, 2], [1, 3], [1, 2]][k])
	_walk_doors()
	_paving()
	for l in LAMPS:
		_lamp(l.x, l.y)


func _deep_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.DEEP.lerp(wall_col(p, n), 0.16)


# -------------------------------------------------------------------------------------------
# face-frame helpers

func _fx(f: int, r: Array, t: float, o: float) -> Vector2:
	match f:
		0: return Vector2(t, r[3] + o)
		1: return Vector2(t, r[2] - o)
		2: return Vector2(r[1] + o, t)
		_: return Vector2(r[0] - o, t)


func _fw(f: int, r: Array, t: float, o: float, y: float) -> Vector3:
	var p := _fx(f, r, t, o)
	return Vector3(p.x, y, -p.y)


func _frect(f: int, r: Array, t0: float, t1: float, o0: float, o1: float) -> Array:
	var p := _fx(f, r, t0, o0)
	var q := _fx(f, r, t1, o1)
	return [minf(p.x, q.x), maxf(p.x, q.x), minf(p.y, q.y), maxf(p.y, q.y)]


func _fbox(f: int, r: Array, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, sh) -> void:
	rbox(_frect(f, r, t0, t1, o0, o1), y0, y1, sh)


## A closed tapered block from plan rect r0 at y0 to r1 at y1, its sides cut at the gradient
## levels (so the stone ramp stays exact on tall piers).
func _taper(r0: Array, r1: Array, y0: float, y1: float, sh) -> void:
	var ys: Array = _ys(y0, y1)
	var mid := Vector2((r0[0] + r0[1]) * 0.5, (r0[2] + r0[3]) * 0.5)
	for k in ys.size() - 1:
		var ya: float = ys[k]
		var yb: float = ys[k + 1]
		var ra := _lerp_rect(r0, r1, (ya - y0) / (y1 - y0))
		var rb := _lerp_rect(r0, r1, (yb - y0) / (y1 - y0))
		var lo := [Vector2(ra[0], ra[2]), Vector2(ra[1], ra[2]), Vector2(ra[1], ra[3]), Vector2(ra[0], ra[3])]
		var hi := [Vector2(rb[0], rb[2]), Vector2(rb[1], rb[2]), Vector2(rb[1], rb[3]), Vector2(rb[0], rb[3])]
		for i in 4:
			var j := (i + 1) % 4
			var q := PackedVector3Array([Vector3(lo[i].x, ya, -lo[i].y), Vector3(lo[j].x, ya, -lo[j].y),
				Vector3(hi[j].x, yb, -hi[j].y), Vector3(hi[i].x, yb, -hi[i].y)])
			var n: Vector3 = Builder.newell(q).normalized()
			var o: Vector2 = (lo[i] + lo[j]) * 0.5 - mid
			if Vector2(n.x, -n.z).dot(o) < 0.0:
				n = -n
			b.quad(q[0], q[1], q[2], q[3], sh, n)
	var top := PackedVector3Array()
	var bot := PackedVector3Array()
	for p in [Vector2(r1[0], r1[2]), Vector2(r1[1], r1[2]), Vector2(r1[1], r1[3]), Vector2(r1[0], r1[3])]:
		top.append(Vector3(p.x, y1, -p.y))
	for p in [Vector2(r0[0], r0[2]), Vector2(r0[1], r0[2]), Vector2(r0[1], r0[3]), Vector2(r0[0], r0[3])]:
		bot.append(Vector3(p.x, y0, -p.y))
	b.poly(top, Plan.DEEP, Kit.N_UP)
	b.poly(bot, Plan.DEEP, Kit.N_DOWN)


static func _lerp_rect(a: Array, c2: Array, k: float) -> Array:
	return [lerpf(a[0], c2[0], k), lerpf(a[1], c2[1], k), lerpf(a[2], c2[2], k), lerpf(a[3], c2[3], k)]


## A battered pier on face f of r: t0..t1 / o_in..ob at y0, tt0..tt1 / o_in..ot at y1, with
## lighter strips on the two long edges of its leaning front.
func _bpier(f: int, r: Array, tb: Array, tt: Array, o_in: float, ob: float, ot: float, y0: float, y1: float, edges := true) -> void:
	_taper(_frect(f, r, tb[0], tb[1], o_in, ob), _frect(f, r, tt[0], tt[1], o_in, ot), y0, y1, pier_sh)
	if not edges:
		return
	var out := _n3(f)
	var n := (out * (y1 - y0) + Vector3.UP * (ob - ot)).normalized()
	var lift := n * 0.06
	for s in [0, 1]:
		var ab: float = tb[s]
		var at: float = tt[s]
		var sg := 1.0 if s == 0 else -1.0
		var q0 := _fw(f, r, ab, ob, y0) + lift
		var q1 := _fw(f, r, ab + sg * EDGE_W, ob, y0) + lift
		var q2 := _fw(f, r, at + sg * EDGE_W, ot, y1) + lift
		var q3 := _fw(f, r, at, ot, y1) + lift
		b.quad(q0, q1, q2, q3, edge_sh, n)


## A flat quad on face f's plane o (t0..t1, y0..y1), facing out, cut at the gradient levels.
func _fquad(f: int, r: Array, t0: float, t1: float, o: float, y0: float, y1: float, sh) -> void:
	var ys: Array = _ys(y0, y1)
	for i in ys.size() - 1:
		b.quad(_fw(f, r, t0, o, ys[i]), _fw(f, r, t1, o, ys[i]), _fw(f, r, t1, o, ys[i + 1]), _fw(f, r, t0, o, ys[i + 1]), sh, _n3(f))


## A painted overlay (warm falloff) on a plane, seen from the side `out` points to.
func _over(pts: Array, cols: Array, out: Vector3) -> void:
	var pv := PackedVector3Array(pts)
	b.view_origin = Builder.centroid(pv) + out * 200.0
	b.overlay_poly(pv, cols, 1.0, 0.0)


static func _warm(a: float) -> Color:
	return Color(P.LIT.r, P.LIT.g, P.LIT.b, a)


# -------------------------------------------------------------------------------------------
# 2  the deck, its edge ledge and what carries it

func _deck() -> void:
	var y := P.deck_y()
	rbox(P.DECK, y - P.DECK_T, y)
	_edge_ledge()
	if P.UNDER == "stilts":
		for x in P.PIER_XS:
			for d in P.PIER_DS:
				support(x, d, P.PIER_W, y - P.DECK_T)
		return
	_plinth()


## The heavy ledge round the deck's edge: on the walled sides at the top (it carries the wall's
## buttresses); on the quay side under the slab (the quay road keeps its edge), except below the
## two south pylons where it stays high and wraps the corners.
func _edge_ledge() -> void:
	var dk: Array = P.DECK
	var y := P.deck_y()
	var s := P.SINK
	var hi := [y - EDGE_LEDGE_H, y - 0.3]
	var lo := [y - P.DECK_T - 10.0, y - P.DECK_T + 0.5]
	var lp := EDGE_LEDGE_P
	_fbox(0, dk, dk[0] - lp, dk[1] + lp, -s, lp, hi[0], hi[1], pier_sh)
	# east / west: inside the north ledge's end, a hair lower so no faces share a plane
	for f in [2, 3]:
		_fbox(f, dk, dk[2] - lp + 0.6, dk[3] + lp - 0.6, -s, lp - 0.3, hi[0] + 0.2, hi[1] - 0.2, pier_sh)
	var cw := P.CORNER_W
	_fbox(1, dk, dk[0] - lp + 0.6, dk[0] + cw, -s, lp - 0.3, hi[0] + 0.2, hi[1] - 0.2, pier_sh)
	_fbox(1, dk, dk[1] - cw, dk[1] + lp - 0.6, -s, lp - 0.3, hi[0] + 0.2, hi[1] - 0.2, pier_sh)
	_fbox(1, dk, dk[0] + cw - s, dk[1] - cw + s, -s, lp - 0.5, lo[0], lo[1], pier_sh)


func _plinth() -> void:
	var y := P.deck_y()
	var top := y - P.DECK_T + P.SINK
	var h := top - P.ground_y()
	var ya := top
	var dk: Array = P.DECK
	var orders := [ORDER_N, ORDER_S, ORDER_E, ORDER_W]
	for i in P.PLINTH_FRACS.size():
		var yb: float = top - h * float(P.PLINTH_FRACS[i])
		# the top step stands 0.2 m inside the slab's edge (no shared side planes)
		var w := P.PLINTH_STEP * i if i > 0 else -0.2
		var r := [dk[0] - w, dk[1] + w, dk[2] - w, dk[3] + w]
		var ytop := ya + (P.SINK if i > 0 else 0.0)   # each step runs 1 m up into the one above
		rbox(r, yb, ytop)
		if i > 0:
			_step_ledge(r, ytop - LEDGE_H, ytop + 0.5)
		if i < P.PLINTH_FRACS.size() - 1:
			for f in 4:
				var yt: float
				if i == 0:
					yt = (y - P.DECK_T - 10.0 if f == 1 else y - EDGE_LEDGE_H) + P.SINK
				else:
					yt = ytop - LEDGE_H + P.SINK
				var ob := 10.0 if i == 0 else 11.0
				var ot := 5.0 if i == 0 else 6.0
				_order(f, r, orders[f], yb, yt, ob, ot)
		ya = yb


## The flat ledge round a lower step, all four faces (corners joined, no shared planes).
func _step_ledge(r: Array, y0: float, y1: float) -> void:
	var lp := LEDGE_P
	var s := P.SINK
	for f in [0, 1]:
		_fbox(f, r, r[0] - lp, r[1] + lp, -s, lp, y0, y1, pier_sh)
	for f in [2, 3]:
		_fbox(f, r, r[2] - lp + 0.6, r[3] + lp - 0.6, -s, lp - 0.3, y0 + 0.2, y1 - 0.2, pier_sh)


## The order on one face of one step: battered piers in groups, a DEEP recess between the piers
## of a group (the face between groups stays plain stone).
func _order(f: int, r: Array, groups: Array, y0: float, y1: float, ob: float, ot: float) -> void:
	for g in groups:
		for k in g.size():
			var tc: float = g[k]
			_bpier(f, r, [tc - PIER_HW0, tc + PIER_HW0], [tc - PIER_HW1, tc + PIER_HW1], -P.SINK, ob, ot, y0, y1)
			if k < g.size() - 1:
				var tn: float = g[k + 1]
				_fquad(f, r, tc + PIER_HW1, tn - PIER_HW1, 0.05, y0, y1, deep_sh)


# -------------------------------------------------------------------------------------------
# 1  the outer wall

## Outer face of the wall at height y (o, 0 at the deck's edge, leaning in).
func _wo(y: float) -> float:
	return -WALL_BATTER * (y - P.deck_y()) / P.WALL_H


func _walls() -> void:
	var dk: Array = P.DECK
	var s := P.SINK
	var cw := P.CORNER_W
	var y := P.deck_y()
	var y1 := y + P.WALL_H
	var g0: float = P.RAIL_GATE_D - P.RAIL_W * 0.5
	var g1: float = P.RAIL_GATE_D + P.RAIL_W * 0.5
	var gh: Array = P.GATEHOUSE
	var runs := {
		0: [[dk[0] + cw - s, dk[1] - cw + s]],
		3: [[dk[2] + cw - s, dk[3] - cw + s]],
		2: [[dk[2] + cw - s, gh[2] + s], [gh[3] - s, dk[3] - cw + s]],
	}
	for f in runs:
		for run in runs[f]:
			_wall_top(f, run[0], run[1])
	# the wall body: north and west whole; east round the rail gate (a lintel above it)
	_wall_body(0, dk[0] + cw - s, dk[1] - cw + s, y - s)
	_wall_body(3, dk[2] + cw - s, dk[3] - cw + s, y - s)
	_wall_body(2, dk[2] + cw - s, g0, y - s)
	_wall_body(2, g1, gh[2] + s, y - s)
	_wall_body(2, gh[3] - s, dk[3] - cw + s, y - s)
	_wall_body(2, g0 - s, g1 + s, y + P.RAIL_GATE_H)
	# buttresses only over the plinth's piers (pairs and triples, plain bays between), so wall and
	# rock read as one order; the inner pilasters keep the even 60 m grid
	for f in [0, 3, 2]:
		var groups: Array = [ORDER_N, [], ORDER_E, ORDER_W][f]
		for g in groups:
			for tc in g:
				if f == 2 and (absf(tc - P.RAIL_GATE_D) < 30.0 or (tc > gh[2] - 10.0 and tc < gh[3] + 10.0)):
					continue   # the gate frame's own piers / the gatehouse (hq's)
				_bpier(f, dk, [tc - BUTTRESS_HW, tc + BUTTRESS_HW], [tc - BUTTRESS_HW, tc + BUTTRESS_HW],
					-9.0, 6.0, -3.0, y - s, y1 - COPING_H + s)
	for f in [0, 3, 2]:
		var grid: Array = [WALL_GRID_N, [], WALL_GRID_E, WALL_GRID_W][f]
		for tc in grid:
			_fbox(f, dk, tc - PILASTER_HW, tc + PILASTER_HW, -P.WALL_T + 1.0, -P.WALL_T - PILASTER_P,
				y - s, y1 - COPING_H + s, pier_sh)


## A run of wall body: plain inner face, battered outer face, up into the coping.
func _wall_body(f: int, t0: float, t1: float, y0: float) -> void:
	var dk: Array = P.DECK
	var yt := P.deck_y() + P.WALL_H - COPING_H + P.SINK
	_taper(_frect(f, dk, t0, t1, -P.WALL_T, _wo(y0)), _frect(f, dk, t0, t1, -P.WALL_T, _wo(yt)), y0, yt, wall)


## The coping slab and the wall-walk's two parapets (one straight top line, no teeth).
func _wall_top(f: int, t0: float, t1: float) -> void:
	var dk: Array = P.DECK
	var y1 := P.deck_y() + P.WALL_H
	var oo := _wo(y1) + COPING_P              # coping's outer edge
	var oi := -P.WALL_T - COPING_P            # and its inner edge
	_fbox(f, dk, t0, t1, oi, oo, y1 - COPING_H, y1, pier_sh)
	_fbox(f, dk, t0, t1, oo - 0.3 - PARAPET_T, oo - 0.3, y1 - P.SINK, y1 + PARAPET_H, wall)
	_fbox(f, dk, t0, t1, oi + 0.3, oi + 0.3 + PARAPET_T, y1 - P.SINK, y1 + PARAPET_H, wall)


## A dark door from the wall-walk into each corner pylon, where the walk meets it.
func _walk_doors() -> void:
	var y1 := P.deck_y() + P.WALL_H
	var cw := P.CORNER_W
	var dk: Array = P.DECK
	var mid := (_wo(y1) - P.WALL_T) * 0.5   # the walk's centre line, o
	var hw := 1.6
	# [face of the wall, t of the pylon face, which way the pylon face looks along t]
	var ends := [[0, dk[0] + cw, 1.0], [0, dk[1] - cw, -1.0], [3, dk[2] + cw, 1.0], [3, dk[3] - cw, -1.0],
		[2, dk[2] + cw, 1.0], [2, dk[3] - cw, -1.0]]
	for e in ends:
		var f: int = e[0]
		var t: float = e[1] + e[2] * 0.05
		var a := _fw(f, dk, t, mid - hw, y1)
		var c2 := _fw(f, dk, t, mid + hw, y1)
		var up := Vector3(0, 4.6, 0)
		var along: Vector3 = (_fw(f, dk, t + 1.0, mid, y1) - _fw(f, dk, t, mid, y1)) * e[2]
		b.quad(a, c2, c2 + up, a + up, Plan.DEEP, along.normalized())


# -------------------------------------------------------------------------------------------
# the rail gate frame (east wall)

func _gate() -> void:
	var dk: Array = P.DECK
	var s := P.SINK
	var y := P.deck_y()
	var g0: float = P.RAIL_GATE_D - P.RAIL_W * 0.5 - GATE_REVEAL
	var g1: float = P.RAIL_GATE_D + P.RAIL_W * 0.5 + GATE_REVEAL
	var yp := y + 45.0
	# the two flanking piers, battered
	_bpier(2, dk, [g0 - GATE_PIER_W, g0], [g0 - GATE_PIER_W, g0], -6.0, 8.0, 4.0, y - s, yp)
	_bpier(2, dk, [g1, g1 + GATE_PIER_W], [g1, g1 + GATE_PIER_W], -6.0, 8.0, 4.0, y - s, yp)
	# the stepped flat lintel: a recessed beam between the piers, a broad slab over everything,
	# a narrower slab on top
	_fbox(2, dk, g0 - s, g1 + s, -6.0, 3.0, y + GATE_FRAME_H, yp, pier_sh)
	_fbox(2, dk, g0 - GATE_PIER_W - 2.0, g1 + GATE_PIER_W + 2.0, -6.0, 6.0, yp - s, y + 53.0, wall)
	_fbox(2, dk, g0 - 4.0, g1 + 4.0, -6.0 + 0.3, 4.5, y + 53.0 - s, y + 59.0, pier_sh)
	# on the yard side a flat frame of the same opening: two broad piers and a lintel under the
	# coping
	var wi := -P.WALL_T
	var yi := y + P.WALL_H - COPING_H + s
	_fbox(2, dk, g0 - 12.0, g0, wi + 1.0, wi - 3.0, y - s, yi, pier_sh)
	_fbox(2, dk, g1, g1 + 12.0, wi + 1.0, wi - 3.0, y - s, yi, pier_sh)
	_fbox(2, dk, g0 - s, g1 + s, wi + 1.0, wi - 2.4, y + GATE_FRAME_H, yi - 0.4, pier_sh)


# -------------------------------------------------------------------------------------------
# 18  the corner pylons

func _pylon(r: Array, outward: Array) -> void:
	var y := P.deck_y()
	var s := P.SINK
	# a base course on the deck (and on the edge ledge outside)
	rbox([r[0] - 1.5, r[1] + 1.5, r[2] - 1.5, r[3] + 1.5], y - s, y + 6.0, pier_sh)
	for k in PYLON_TIERS.size():
		var tier: Array = PYLON_TIERS[k]
		var ins: float = tier[2]
		var ya: float = y + float(tier[0]) + (5.0 if k == 0 else -s)
		var yb: float = y + float(tier[1])
		var rt := [r[0] + ins, r[1] - ins, r[2] + ins, r[3] - ins]
		rbox(rt, ya, yb - COPING_H + s)
		# the cap: a flat slab standing out of every face
		rbox([rt[0] - 1.5, rt[1] + 1.5, rt[2] - 1.5, rt[3] + 1.5], yb - COPING_H, yb, pier_sh)
		# corner piers, wrapping each vertical corner, up into the cap
		var cp := PYLON_CORNER
		for sx in [0, 1]:
			for sd in [0, 1]:
				var x0: float = rt[0] - 1.0 if sx == 0 else rt[1] - cp
				var d0: float = rt[2] - 1.0 if sd == 0 else rt[3] - cp
				box(x0, x0 + cp + 1.0, ya, yb - COPING_H + s, d0, d0 + cp + 1.0, pier_sh)
	for f in outward:
		var tc: float = (r[0] + r[1]) * 0.5 if f < 2 else (r[2] + r[3]) * 0.5
		_slot(f, r, tc)


## One tall narrow lit slot on a pylon face: glass between two reveal fins, a sill, and the warm
## falloff painted on the reveals, the fin fronts, the sill and the stone below.
func _slot(f: int, r: Array, tc: float) -> void:
	lit_things += 1
	var y := P.deck_y()
	var s := P.SINK
	var hw := SLOT_HW
	var g0 := y + float(SLOT_Y[0])
	var g1 := y + float(SLOT_Y[1])
	var fy0 := g0 - 6.0
	var fy1 := y + float(PYLON_TIERS[0][1]) - COPING_H + s
	for sg in [-1.0, 1.0]:
		_fbox(f, r, tc + sg * hw, tc + sg * (hw + SLOT_FIN), -s, SLOT_FIN_P, fy0, fy1, pier_sh)
	var sill_y := g0 - 3.5
	_fbox(f, r, tc - hw - s, tc + hw + s, -s, 1.2, sill_y, g0, pier_sh)
	# the glass
	var out := _n3(f)
	b.view_origin = _fw(f, r, tc, 1000.0, (g0 + g1) * 0.5)
	var bl := _fw(f, r, tc - hw, 0.06, g0)
	var br := _fw(f, r, tc + hw, 0.06, g0)
	var up := Vector3(0, g1 - g0, 0)
	b.window(bl, br, br + up, bl + up, {"color": Plan.LIT, "cols": 1, "rows": 4, "bar": 0.012,
		"intensity": 0.95, "bottom_boost": 0.35, "top_dim": 0.25, "mullion": 0.25, "fog": 0.0})
	# the reveals (inner faces of the fins): warm at the back, fading to the front
	for sg in [-1.0, 1.0]:
		var t: float = tc + sg * (hw - 0.04)
		var tside: Vector3 = (_fw(f, r, tc, 0.0, 0.0) - _fw(f, r, t, 0.0, 0.0)).normalized()
		_over([_fw(f, r, t, 0.05, g0 - 1.0), _fw(f, r, t, 0.05, g1 + 0.5), _fw(f, r, t, SLOT_FIN_P, g1 + 0.5), _fw(f, r, t, SLOT_FIN_P, g0 - 1.0)],
			[_warm(0.62), _warm(0.5), _warm(0.1), _warm(0.14)], tside)
		# fin fronts next to the slot
		var ta: float = tc + sg * hw
		var tb: float = tc + sg * (hw + SLOT_FIN)
		var o := SLOT_FIN_P + 0.04
		_over([_fw(f, r, ta, o, g0 - 4.0), _fw(f, r, ta, o, g1 + 1.0), _fw(f, r, tb, o, g1 + 1.0), _fw(f, r, tb, o, g0 - 4.0)],
			[_warm(0.3), _warm(0.22), _warm(0.0), _warm(0.0)], out)
	# the sill's front and the stone below it, then the face below the fins
	_over([_fw(f, r, tc - hw, 1.24, sill_y), _fw(f, r, tc + hw, 1.24, sill_y), _fw(f, r, tc + hw, 1.24, g0), _fw(f, r, tc - hw, 1.24, g0)],
		[_warm(0.12), _warm(0.12), _warm(0.34), _warm(0.34)], out)
	_over([_fw(f, r, tc - hw, 0.04, fy0), _fw(f, r, tc + hw, 0.04, fy0), _fw(f, r, tc + hw, 0.04, sill_y), _fw(f, r, tc - hw, 0.04, sill_y)],
		[_warm(0.04), _warm(0.04), _warm(0.14), _warm(0.14)], out)
	var wb := hw + SLOT_FIN
	_over([_fw(f, r, tc - wb, 0.04, fy0 - 10.0), _fw(f, r, tc + wb, 0.04, fy0 - 10.0), _fw(f, r, tc + wb, 0.04, fy0), _fw(f, r, tc - wb, 0.04, fy0)],
		[_warm(0.0), _warm(0.0), _warm(0.07), _warm(0.07)], out)


# -------------------------------------------------------------------------------------------
# the deck surface: joint grid and lane strips

## Rects [x0, x1, d0, d1] the paving keeps out of.
func _keep_out() -> Array:
	var r: Array = P.footprints().duplicate()
	r.append(P.RAIL_HEAD)
	r.append(QUAY_ROAD)
	r.append(P.GATE_COURT)                                                       # hq paves the court
	r.append([P.GATEHOUSE[0], P.X1 + 1.0, P.GATE_D[0], P.GATE_D[1]])             # and the gate passage
	r.append([420.0, P.X1, P.RAIL_GATE_D - P.RAIL_W * 0.5 - 2.0, P.RAIL_GATE_D + P.RAIL_W * 0.5 + 2.0])   # the track run to the gate
	for cb in P.CRATE_BLOCKS:
		r.append([cb[0], cb[1], P.CRATE_D0, P.CRATE_D1])
	return r


## The main routes, as rects: gate to the hall's east door and on to the spine, the spur to the
## rail head, one lane from each south door of the hall to the quay road.
func _lanes() -> Array:
	# order matters: a lane's body is clipped by the lanes before it, its edge lines by all others
	var r: Array = [
		[97.0, 121.0, 24.0, 245.4],                 # north past the hall's east door to the spine
		[109.0, P.GATE_COURT[0] - LANE_EDGE, 24.0, 36.0],   # from the gate court west along the gate's axis
		[P.HALL[1] + 0.5, 109.0, 74.0, 86.0],       # the turn into the east door
		[-519.0, 109.0, 234.0, 246.0],              # along the spine, between it and the sheds
		[262.0, 274.0, P.RAIL_HEAD[3], 35.4],       # the spur to the rail head (west of the court)
	]
	for xc in P.HALL_DOORS_X:
		r.append([xc - 6.0, xc + 6.0, QUAY_ROAD[3], P.HALL[2] - 0.5])
	return r


func _paving() -> void:
	var y := P.deck_y() + PAVE_UP
	var keep := _keep_out()
	var lanes := _lanes()
	var gc: Array = P.GATE_COURT
	var no := keep + lanes + [[gc[0] - LANE_EDGE, gc[0], 24.0, 36.0]]
	var x_in := [P.X0 + P.WALL_T, P.X1 - P.WALL_T]
	var d_in := [QUAY_ROAD[3], P.D_NORTH - P.WALL_T]
	var hw := JOINT_W * 0.5
	# joints along x (at d = k * GRID) and along d (at x = k * GRID)
	var d := ceilf(d_in[0] / GRID) * GRID
	while d < d_in[1]:
		for seg in _free(x_in[0], x_in[1], d - hw, d + hw, no, true):
			_flat(seg[0], seg[1], d - hw, d + hw, y, JOINT_COL)
		d += GRID
	var x := ceilf(x_in[0] / GRID) * GRID
	while x < x_in[1]:
		for seg in _free(d_in[0], d_in[1], x - hw, x + hw, no, false):
			_flat(x - hw, x + hw, seg[0], seg[1], y, JOINT_COL)
		x += GRID
	# lanes: a body and two lighter edge lines along the run, clipped to the free deck
	for i in lanes.size():
		var ln: Array = lanes[i]
		var body_no: Array = keep + lanes.slice(0, i)
		var edge_no: Array = keep + lanes.slice(0, i) + lanes.slice(i + 1)
		var y2 := y + 0.005
		var e := LANE_EDGE
		if (ln[1] - ln[0]) >= (ln[3] - ln[2]):
			for seg in _free(ln[0], ln[1], ln[2] + e, ln[3] - e, body_no, true):
				_flat(seg[0], seg[1], ln[2] + e, ln[3] - e, y2, LANE_COL)
			for c in [[ln[2], ln[2] + e], [ln[3] - e, ln[3]]]:
				for seg in _free(ln[0], ln[1], c[0], c[1], edge_no, true):
					_flat(seg[0], seg[1], c[0], c[1], y2, LANE_EDGE_COL)
		else:
			for seg in _free(ln[2], ln[3], ln[0] + e, ln[1] - e, body_no, false):
				_flat(ln[0] + e, ln[1] - e, seg[0], seg[1], y2, LANE_COL)
			for c in [[ln[0], ln[0] + e], [ln[1] - e, ln[1]]]:
				for seg in _free(ln[2], ln[3], c[0], c[1], edge_no, false):
					_flat(c[0], c[1], seg[0], seg[1], y2, LANE_EDGE_COL)
	_court_stops(y + 0.005)


## A clean stop line where a lane meets the gate court's edge.
func _court_stops(y: float) -> void:
	var gc: Array = P.GATE_COURT
	_flat(gc[0] - LANE_EDGE, gc[0], 24.0, 36.0, y, LANE_EDGE_COL)


## The parts of the run a0..a1 (along x if along_x, else along d) of a band c0..c1 across it
## that stay clear of every rect in `no`.
func _free(a0: float, a1: float, c0: float, c1: float, no: Array, along_x: bool) -> Array:
	var segs: Array = [[a0, a1]]
	for rr in no:
		var ra0: float = rr[0] if along_x else rr[2]
		var ra1: float = rr[1] if along_x else rr[3]
		var rc0: float = rr[2] if along_x else rr[0]
		var rc1: float = rr[3] if along_x else rr[1]
		if rc1 <= c0 or rc0 >= c1:
			continue
		var nxt: Array = []
		for sgm in segs:
			if ra1 <= sgm[0] or ra0 >= sgm[1]:
				nxt.append(sgm)
				continue
			if ra0 > sgm[0]:
				nxt.append([sgm[0], ra0])
			if ra1 < sgm[1]:
				nxt.append([ra1, sgm[1]])
		segs = nxt
	var out: Array = []
	for sgm in segs:
		if sgm[1] - sgm[0] > 0.5:
			out.append(sgm)
	return out


func _flat(x0: float, x1: float, d0: float, d1: float, y: float, col: Color) -> void:
	b.quad(Vector3(x0, y, -d0), Vector3(x1, y, -d0), Vector3(x1, y, -d1), Vector3(x0, y, -d1), col, Kit.N_UP)


# -------------------------------------------------------------------------------------------
# lamp standards

## A tall plain mast with a lit box under a flat hood; its light falls on its own mast and hood.
func _lamp(x: float, d: float) -> void:
	lit_things += 1
	var y := P.deck_y()
	var s := P.SINK
	box(x - 1.3, x + 1.3, y - s, y + 1.4, d - 1.3, d + 1.3, pier_sh)
	box(x - 0.6, x + 0.6, y + 1.0, y + LAMP_H + 0.3, d - 0.6, d + 0.6, pier_sh)
	var ly0 := y + LAMP_H
	var ly1 := ly0 + 2.4
	lit_box(x - 1.0, x + 1.0, ly0, ly1, d - 1.0, d + 1.0)
	box(x - 1.5, x + 1.5, ly1 - 0.1, ly1 + 0.7, d - 1.5, d + 1.5, pier_sh)
	# the warm fall on the mast below the lamp, all four sides
	var o := 0.64
	var yt := ly0
	var yb := ly0 - 6.5
	var sides := [[Vector3(-o, 0, o), Vector3(o, 0, o), Kit.N_SOUTH], [Vector3(o, 0, -o), Vector3(-o, 0, -o), Kit.N_NORTH],
		[Vector3(o, 0, o), Vector3(o, 0, -o), Kit.N_EAST], [Vector3(-o, 0, -o), Vector3(-o, 0, o), Kit.N_WEST]]
	var c3 := Vector3(x, 0.0, -d)
	for sd in sides:
		var a: Vector3 = c3 + sd[0]
		var e: Vector3 = c3 + sd[1]
		_over([a + Vector3(0, yb, 0), e + Vector3(0, yb, 0), e + Vector3(0, yt, 0), a + Vector3(0, yt, 0)],
			[_warm(0.0), _warm(0.0), _warm(0.45), _warm(0.45)], sd[2])
	# the hood's underside
	var hu := ly1 - 0.14
	_over([Vector3(x - 1.46, hu, -d + 1.46), Vector3(x + 1.46, hu, -d + 1.46), Vector3(x + 1.46, hu, -d - 1.46), Vector3(x - 1.46, hu, -d - 1.46)],
		[_warm(0.55)], Kit.N_DOWN)
	_halo(Vector3(x, (ly0 + ly1) * 0.5, -d), 5.0, P.LIT, 0.35)


## A tight additive halo, crossed in two planes so it shows from every side (tower/regions/crown.gd).
func _halo(pos: Vector3, radius: float, col: Color, inten: float) -> void:
	b.glow(pos, radius, col, inten, 2.2, 0.6, 1.0, 1.0)
	var c2 := col
	c2.a = 1.0
	var cu0 := Color(inten, 1.0, 2.2, 0.6)
	var right := Vector3(0, 0, radius)
	var up := Vector3(0, radius, 0)
	var qa := pos - right - up
	var qb := pos + right - up
	var qc := pos + right + up
	var qd := pos - right + up
	var n := Vector3(1, 0, 0)
	for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		b.glowbuf.add_vertex(t[0], n, c2, t[3], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[1], n, c2, t[4], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[2], n, c2, t[5], Vector2.ZERO, cu0)
