extends "res://mailyard/kit.gd"
## TERRITORY hall: the Great Depot Hall (plan HALL), a hollow shell with seven doors, its own floor
## and roof, the roof monitor, the cranes and the gallery inside. The conveyor branches that reach
## its north face belong to sheds; trunks entering it belong to tubes. Numbers: mailyard/plan.gd.
##
## DETAIL PASS 1 (everything stays inside the HALL footprint):
##   south face   six colossal piers on the footprint edge, the wall core 8 m behind them; each door
##                a nested reveal of three flat 4 m steps; a lit numeral 1..5 over each door with
##                its painted glow; a heavy two-course attic; a warm spill low in each door
##   end walls    10 m thick, the reveal cut INTO them (four layers, each opening 4 m wider), two
##                recessed channels each side, a stepped flat gable (two tiers above the parapet)
##   north face   broad piers and deep dark channels; a two-step dark opening round each conveyor
##                branch (the branches end in it); solid where the tube trunk enters
##   roof         the monitor as two hollow telescoping tiers (a lantern open to the hall), tall
##                narrow clerestory slots in loose groups, three lit groups per long face
##   inside       wall piers matching the outside, crane-rail ledges, deep plain roof beams, three
##                bridge cranes, a gallery along the north wall with a stair at each end, indoor
##                crate blocks, painted lanes, six hung lamps
## Light is painted (overlays with a falloff from an area source, _paint_*); no engine lights.
## FLIGHT LANES: nothing below L2 + 100 inside the 70 m corridor behind each south door (from the
## door to the long axis lane) and along the whole long axis (d 45..115, end door to end door).

const Letters = preload("res://press/letters.gd")

# ---- hall-only detail numbers (nothing here is shared with another territory) ----------------
const PROUD := 8.0              ## long faces: the wall core stands this far behind the footprint edge
const CORE := 6.0               ## wall core thickness
const END_T := 10.0             ## end walls: four layers (body 4 m, then three 2 m reveal steps)
const STEP := 4.0               ## a reveal step: width ...
const STEP_O := 2.0             ## ... and depth
const PARAPET := 8.0            ## south attic and end walls: top above the roof
const N_PARAPET := 4.0          ## north face: top above the roof
const MID_PIERS := [[-410.0, -380.0], [-270.0, -240.0], [-130.0, -100.0], [-3.0, 13.0]]
const SW_PIER_X1 := -506.0      ## the SW corner pier reaches the west door's outer reveal
const ATTIC := [[142.0, 158.0, 4.0], [158.0, 172.0, 2.0]]   ## [y0, y1 above L2, proud from the core]
const NUM_BASE := 107.0         ## numeral baseline above L2 (on the core between reveal and attic)
const NUM_H := 30.0
const SLIT := [3.0, 22.0, 138.0]   ## dark slits in the south bays: width, y0, y1 above L2
const N_CHANNELS := [-470.0, -380.0, -320.0, -260.0, -170.0, -110.0, -50.0, 30.0]
const CHANNEL_W := 6.0
const E_CHANNELS := [[4.0, 10.0], [22.0, 28.0], [132.0, 138.0], [150.0, 156.0]]
const BRANCH_OUT := [17.0, 7.0]  ## dark opening round a branch: half width, margin above / below
const BRANCH_IN := [13.0, 4.0]
const MON_OUT := 4.0            ## monitor tier A: MONITOR widened by this in d
const MON_A_H := 20.0           ## tier A walls above the roof
const MON_B := [20.0, 10.0]     ## tier B inset from tier A (x, d)
const MON_B_H := 30.0           ## tier B top above the roof
const MON_T := 6.0
const SLOT_GROUPS := [-455.0, -400.0, -318.0, -262.0, -180.0, -120.0, -52.0, 22.0]
const SLOT_LIT_S := [-400.0, -180.0, 22.0]
const SLOT_LIT_N := [-455.0, -262.0, -52.0]
const LEDGE_Y := [116.0, 124.0]   ## crane-rail ledges (above L2)
const BEAM_Y := 134.0             ## roof beams: underside above L2
const GALLERY_Y := 30.0
const GALLERY_D := 10.0
const LANDING_D := 23.0           ## the end landings reach this far from the north wall
const STAIR_STEPS := 60           ## 0.5 m x 1 m steps: 30 m up over 60 m
## Cranes: [x, crate centre d, crate size, crate bottom above L2] (uneven spacing; the low one
## stands clear of every lane, the one over the long axis hangs above L2 + 100)
const CRANES := [[-375.0, 22.0, 18.0, 32.0], [-130.0, 142.0, 12.0, 70.0], [40.0, 70.0, 6.0, 102.0]]
const LAMPS := [[-501.0, 140.0], [-395.0, 24.0], [-289.0, 140.0], [-149.0, 24.0], [-81.0, 140.0], [19.0, 24.0]]
const CRATE_IN := [[-426.0, -364.0], [-286.0, -224.0], [-146.0, -84.0], [-8.0, 10.0]]
const CRATE_ROWS := [118.0, 138.0]
const LANE_HALF := 21.0
const LANE_W := 1.5
const LANE_END := 144.0
const AXIS_D := 80.0
const CUT := 3.5                ## painted light ends at this many reaches

var h: Array
var s := 1.0
var yf := 0.0       # the floor (L2)
var y0 := 0.0       # bottoms (L2 - SINK)
var yr := 0.0       # roof underside
var yt := 0.0       # roof top (L4)
var ya := 0.0       # south attic / end wall top
var yd := 0.0       # door head
var hw := 30.0
var dc0 := 0.0      # south core, outer face
var dc1 := 0.0      # south core, inner face
var dn0 := 0.0      # north core, inner face
var dn1 := 0.0      # north core, outer face (fill to the footprint edge in front of it)
var xi0 := 0.0      # inside of the west wall
var xi1 := 0.0      # inside of the east wall
var edge_sh: Callable
var dark_sh: Callable
var crate_sh: Callable


func build(p_b) -> void:
	begin_my(p_b, 12)
	_setup()
	_roof()
	_south()
	_north()
	_end_wall(false)
	_end_wall(true)
	_monitor()
	_inside()
	_gallery()
	_cranes()
	_crates()
	_floor()
	_lamps()
	_south_light()


func _setup() -> void:
	h = P.HALL
	s = P.SINK
	yf = P.deck_y()
	y0 = yf - s
	yt = P.layer_y(P.L4)
	yr = yt - P.HALL_SHELL
	ya = yt + PARAPET
	yd = yf + P.HALL_DOOR_H
	hw = P.HALL_DOOR_W * 0.5
	dc0 = h[2] + PROUD
	dc1 = dc0 + CORE
	dn1 = h[3] - CORE
	dn0 = dn1 - CORE
	xi0 = h[0] + END_T
	xi1 = h[1] - END_T
	edge_sh = Callable(self, "edge_col")
	dark_sh = Callable(self, "_dark_col")
	crate_sh = Callable(self, "flute_col")


func _dark_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return wall_col(p, n).lerp(Plan.DEEP, 0.7)


static func _v(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d)


# -------------------------------------------------------------------------------------------
# the roof slab (open under the monitor) and the shell

func _roof() -> void:
	var o: Array = _mon_a()
	var ox0: float = o[0] + MON_T - 3.0
	var ox1: float = o[1] - MON_T + 3.0
	var od0: float = o[2] + MON_T - 3.0
	var od1: float = o[3] - MON_T + 3.0
	var x0 := xi0 - s
	var x1 := xi1 + s
	box(x0, x1, yr, yt, dc1 - s, od0, wall)
	box(x0, x1, yr, yt, od1, dn0 + s, wall)
	box(x0, ox0, yr, yt, od0 - s, od1 + s, wall)
	box(ox1, x1, yr, yt, od0 - s, od1 + s, wall)


## The south face: core, reveals, piers, attic, dark slits.
func _south() -> void:
	# the wall core in pieces between the doors, and over each door
	var edges: Array = [xi0 - s]
	for xc: float in P.HALL_DOORS_X:
		edges.append(xc - hw - 2.0)
		edges.append(xc + hw + 2.0)
	edges.append(xi1 + s)
	for i in range(0, edges.size(), 2):
		if float(edges[i + 1]) > float(edges[i]) + 0.5:
			box(edges[i], edges[i + 1], y0, ya, dc0, dc1, wall)
	for xc: float in P.HALL_DOORS_X:
		box(xc - hw - 3.0, minf(xc + hw + 3.0, xi1 + s), yd + 2.0, ya, dc0, dc1, wall)
		_reveal(xc)
	# the six piers: SW corner (the west wall's end plus a block), four between the doors; the
	# SE corner is the east wall's end
	box(xi0, SW_PIER_X1, y0, ya, h[2], dc0 + s, wall)
	_front_edges(h[0], SW_PIER_X1, h[2])
	for pr: Array in MID_PIERS:
		box(pr[0], pr[1], y0, ya, h[2], dc0 + s, pier_sh)
		_front_edges(pr[0], pr[1], h[2])
	_front_edges(xi1, h[1], h[2])
	# the attic: two flat courses, the lower one more proud
	for c: Array in ATTIC:
		box(xi0, xi1, yf + c[0] - (s if c[0] > ATTIC[0][0] else 0.0), yf + c[1], dc0 - c[2], dc0 + s, wall)
	# dark slits in the bays between reveals and piers
	var reach_o := hw + 3.0 * STEP
	var doors: Array = P.HALL_DOORS_X
	for i in doors.size() - 1:
		var a: float = doors[i] + reach_o
		var bb: float = doors[i + 1] - reach_o
		var pr: Array = MID_PIERS[i]
		for bay: Array in [[a, pr[0]], [pr[1], bb]]:
			if bay[1] - bay[0] >= 8.0:
				var mx: float = (bay[0] + bay[1]) * 0.5
				_pane(mx - SLIT[0] * 0.5, mx + SLIT[0] * 0.5, yf + SLIT[1], yf + SLIT[2], dc0 - 0.05, Vector3(0, 0, 1), false)


## One south door: a through cheek and lintel (step 0) and two more flat steps, each 4 m wider,
## 2 m prouder and 4 m higher. The last door's east side is the east wall.
func _reveal(xc: float) -> void:
	var east := xc + hw < xi1 - 0.1
	for k in 3:
		var a := hw + STEP * k
		var df := dc0 - STEP_O * (k + 1)
		var db := dc1 + 8.0 if k == 0 else dc0 + s
		var yh := yd + STEP * k
		box(xc - a - STEP, xc - a, y0, yh, df, db, pier_sh)
		if east:
			box(xc + a, xc + a + STEP, y0, yh, df, db, pier_sh)
		box(xc - a - STEP, xc + a + STEP if east else xi1 + s, yh, yh + STEP, df, db, pier_sh)


## Lighter strips on the two outer edges of a pier front at d (facing south).
func _front_edges(x0: float, x1: float, d: float) -> void:
	for xr: Array in [[x0, x0 + EDGE_W], [x1 - EDGE_W, x1]]:
		_strip(xr[0], xr[1], y0 + s, ya, d, -1.0)


## The north face: core, a fill to the footprint edge cut by deep channels, the branch openings.
func _north() -> void:
	var yn := yt + N_PARAPET
	box(xi0 - s, xi1 + s, y0, yn, dn0, dn1, wall)
	var cuts_x: Array = [xi0 - s]
	for cx: float in N_CHANNELS:
		cuts_x.append(cx - CHANNEL_W * 0.5)
		cuts_x.append(cx + CHANNEL_W * 0.5)
	cuts_x.append(xi1 + s)
	var yb0 := P.layer_y(P.L3)
	var yb1 := yb0 + P.SPINE_H
	for i in range(0, cuts_x.size(), 2):
		var a: float = cuts_x[i]
		var bb: float = cuts_x[i + 1]
		var hole := INF
		for bx: float in P.SPINE_HALL_BRANCH_XS:
			if bx - BRANCH_OUT[0] > a and bx + BRANCH_OUT[0] < bb:
				hole = bx
		if hole == INF:
			box(a, bb, y0, yn, dn1 - s, h[3], wall)
			continue
		_box_hole(a, bb, y0, yn, dn1 - s, h[3], hole - BRANCH_OUT[0], hole + BRANCH_OUT[0],
			yb0 - BRANCH_OUT[1], yb1 + BRANCH_OUT[1], wall)
		_box_hole(hole - BRANCH_OUT[0], hole + BRANCH_OUT[0], yb0 - BRANCH_OUT[1], yb1 + BRANCH_OUT[1],
			dn1 - s, h[3] - 2.0, hole - BRANCH_IN[0], hole + BRANCH_IN[0], yb0 - BRANCH_IN[1], yb1 + BRANCH_IN[1], pier_sh)
		_dark_back(hole - BRANCH_IN[0], hole + BRANCH_IN[0], yb0 - BRANCH_IN[1], yb1 + BRANCH_IN[1], dn1 + 0.05)
	for cx: float in N_CHANNELS:
		_dark_back(cx - CHANNEL_W * 0.5, cx + CHANNEL_W * 0.5, y0 + s, yn, dn1 + 0.05)
		for xr: Array in [[cx - CHANNEL_W * 0.5 - EDGE_W, cx - CHANNEL_W * 0.5], [cx + CHANNEL_W * 0.5, cx + CHANNEL_W * 0.5 + EDGE_W]]:
			_strip(xr[0], xr[1], y0 + s, yn, h[3], 1.0)


## A lighter edge strip x0..x1, y0..y1 on a face at d looking toward sgn (+1 north): a thin closed
## box standing 0.06 m proud, so no one-sided sliver shows from behind.
func _strip(x0: float, x1: float, ya_: float, yb_: float, d: float, sgn: float) -> void:
	box(x0, x1, ya_, yb_, minf(d, d + sgn * 0.06), maxf(d, d + sgn * 0.06), edge_sh)


## A dark back on a north-facing plane d (the floor of a channel or an opening).
func _dark_back(x0: float, x1: float, ya_: float, yb_: float, d: float) -> void:
	b.quad(_v(x0, ya_, d), _v(x1, ya_, d), _v(x1, yb_, d), _v(x0, yb_, d), dark_sh, Vector3(0, 0, -1))


## A box x0..x1, y0..y1, d0..d1 with a rectangular hole hx0..hx1, hy0..hy1 through it along d.
func _box_hole(x0: float, x1: float, ya_: float, yb_: float, d0: float, d1: float, hx0: float, hx1: float, hy0: float, hy1: float, sh) -> void:
	box(x0, hx0, ya_, yb_, d0, d1, sh)
	box(hx1, x1, ya_, yb_, d0, d1, sh)
	box(hx0, hx1, ya_, hy0, d0, d1, sh)
	box(hx0, hx1, hy1, yb_, d0, d1, sh)


## An end wall: four layers outward from the inside face, each with the door opening 4 m wider
## and 3 m higher than the one inside it (the reveal cut into the wall), two channels each side in
## the outer two layers, and a flat stepped gable above the parapet.
func _end_wall(east: bool) -> void:
	var dcen := P.HALL_END_DOOR_D
	var layers := [[0.0, 4.0], [4.0, 6.0], [6.0, 8.0], [8.0, 10.0]]
	for k in layers.size():
		var o0: float = layers[k][0]
		var o1: float = layers[k][1]
		var xa := xi1 + o0 if east else xi0 - o1
		var xb := xi1 + o1 if east else xi0 - o0
		var half := hw + STEP * k
		var ytop := yd + 3.0 * k
		var segs: Array = [[h[2], h[3]]]
		if k >= 2:
			segs = _cut(h[2], h[3], E_CHANNELS)
		for sg: Array in segs:
			var d0: float = sg[0]
			var d1: float = sg[1]
			if d0 < dcen - half and d1 > dcen + half:
				box(xa, xb, y0, ya, d0, dcen - half, wall)
				box(xa, xb, y0, ya, dcen + half, d1, wall)
				box(xa, xb, ytop, ya, dcen - half, dcen + half, wall)
			else:
				box(xa, xb, y0, ya, d0, d1, wall)
	# channel floors
	for ch: Array in E_CHANNELS:
		var xo := xi1 + 6.0 + 0.05 if east else xi0 - 6.0 - 0.05
		var n := Vector3(1, 0, 0) if east else Vector3(-1, 0, 0)
		b.quad(Vector3(xo, y0 + s, -ch[0]), Vector3(xo, y0 + s, -ch[1]), Vector3(xo, ya, -ch[1]), Vector3(xo, ya, -ch[0]), dark_sh, n)
	# the gable: two flat tiers, the upper narrower
	var gx0: float = xi1 if east else h[0]
	var gx1: float = h[1] if east else xi0
	box(gx0, gx1, ya - s, ya + 10.0, h[2] + 26.0, h[3] - 26.0, wall)
	box(gx0, gx1, ya + 10.0 - s, ya + 22.0, dcen - 44.0, dcen + 44.0, wall)


## [a, b] minus the given intervals.
static func _cut(a: float, bb: float, holes: Array) -> Array:
	var r: Array = []
	var x := a
	for hl: Array in holes:
		if hl[0] > x:
			r.append([x, hl[0]])
		x = maxf(x, hl[1])
	if bb > x:
		r.append([x, bb])
	return r


# -------------------------------------------------------------------------------------------
# the roof monitor: two hollow flat tiers over an opening in the roof, clerestory slots

func _mon_a() -> Array:
	var m: Array = P.MONITOR
	return [m[0], m[1], m[2] - MON_OUT, m[3] + MON_OUT]


func _monitor() -> void:
	var a: Array = _mon_a()
	var t := MON_T
	var ytop := yt + MON_A_H
	# tier A walls (from the roof's underside up)
	box(a[0], a[1], yr, ytop, a[2], a[2] + t, wall)
	box(a[0], a[1], yr, ytop, a[3] - t, a[3], wall)
	box(a[0], a[0] + t, yr, ytop, a[2] + t - s, a[3] - t + s, wall)
	box(a[1] - t, a[1], yr, ytop, a[2] + t - s, a[3] - t + s, wall)
	# tier B
	var bt: Array = [a[0] + MON_B[0], a[1] - MON_B[0], a[2] + MON_B[1], a[3] - MON_B[1]]
	var yring := ytop - t
	box(a[0] + t - s, a[1] - t + s, yring, ytop, a[2] + t - s, bt[2] + s, wall)
	box(a[0] + t - s, a[1] - t + s, yring, ytop, bt[3] - s, a[3] - t + s, wall)
	box(a[0] + t - s, bt[0] + s, yring, ytop, bt[2], bt[3], wall)
	box(bt[1] - s, a[1] - t + s, yring, ytop, bt[2], bt[3], wall)
	var yb := yt + MON_B_H
	box(bt[0], bt[1], yring, yb, bt[2], bt[2] + t, wall)
	box(bt[0], bt[1], yring, yb, bt[3] - t, bt[3], wall)
	box(bt[0], bt[0] + t, yring, yb, bt[2] + t - s, bt[3] - t + s, wall)
	box(bt[1] - t, bt[1], yring, yb, bt[2] + t - s, bt[3] - t + s, wall)
	box(bt[0], bt[1], yb - t, yb, bt[2], bt[3], wall)
	# clerestory slots in tier A's long faces, inside and out
	for face in 2:
		var d_out: float = a[2] if face == 0 else a[3]
		var d_in: float = a[2] + t if face == 0 else a[3] - t
		var sg := -1.0 if face == 0 else 1.0           # outward along d
		var n_out := Vector3(0, 0, -sg)
		var lit_list: Array = SLOT_LIT_S if face == 0 else SLOT_LIT_N
		for gx: float in SLOT_GROUPS:
			var lit := lit_list.has(gx)
			for k in [-1, 0, 1]:
				var sx: float = gx + 5.0 * k
				_pane(sx - 1.2, sx + 1.2, yt + 2.0, yt + 18.0, d_out + sg * 0.05, n_out, lit)
				_pane(sx - 1.2, sx + 1.2, yr + 5.0, yring - 0.5, d_in - sg * 0.05, -n_out, lit)
			if not lit:
				continue
			var src := _src(gx - 6.2, gx + 6.2, yt + 2.0, yt + 3.5, d_out, d_out)
			_paint_z(gx - 22.0, gx + 22.0, yt, ytop, d_out + sg * 0.07, src, 5.0, 0.5)
			var srcr := _src(gx - 6.2, gx + 6.2, yt + 2.0, yt + 3.0, d_out + sg * 0.5, d_out + sg * 0.5)
			_paint_y(gx - 24.0, gx + 24.0, minf(d_out, d_out + sg * 16.0), maxf(d_out, d_out + sg * 16.0), yt + 0.07, srcr, 6.0, 0.4)
			var srci := _src(gx - 6.2, gx + 6.2, yr + 5.0, yr + 6.5, d_in, d_in)
			_paint_z(gx - 24.0, gx + 24.0, yr, yring, d_in - sg * 0.07, srci, 6.0, 0.5)


# -------------------------------------------------------------------------------------------
# inside: wall piers, ledges, beams

## The x ranges of the inside wall piers (both long walls): one each side of every south door,
## one behind each mid pier.
func _pier_xs() -> Array:
	var r: Array = []
	for xc: float in P.HALL_DOORS_X:
		r.append([xc - hw - 10.0, xc - hw - 2.0])
		if xc + hw < xi1 - 0.1:
			r.append([xc + hw + 2.0, xc + hw + 10.0])
	for pr: Array in MID_PIERS:
		var pc: float = (pr[0] + pr[1]) * 0.5
		r.append([pc - 6.0, pc + 6.0])
	r.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	return r


func _inside() -> void:
	var ytop := yr + s
	var ds_front := dc1 + 9.0
	var dn_front := dn0 - 11.0
	var yg_lo := yf + GALLERY_Y - 3.0 + s
	var yg_hi := yf + GALLERY_Y + 10.0
	for pr: Array in _pier_xs():
		box(pr[0], pr[1], y0, ytop, dc1 - s, ds_front, pier_sh)
		# north: the gallery runs through a plain opening in each pier
		box(pr[0], pr[1], y0, yg_lo, dn_front, dn0 + s, pier_sh)
		box(pr[0], pr[1], yg_hi, ytop, dn_front, dn0 + s, pier_sh)
		for xr: Array in [[pr[0], pr[0] + EDGE_W], [pr[1] - EDGE_W, pr[1]]]:
			_strip(xr[0], xr[1], y0 + s, yf + LEDGE_Y[0], ds_front, 1.0)
			for yy: Array in [[y0 + s, yg_lo], [yg_hi, yf + LEDGE_Y[0]]]:
				_strip(xr[0], xr[1], yy[0], yy[1], dn_front, -1.0)
		# the roof beam across the span at this pier
		var pc: float = (pr[0] + pr[1]) * 0.5
		box(pc - 3.0, pc + 3.0, yf + BEAM_Y, ytop, dc1 - s, dn0 + s, pier_sh)
	# the crane-rail ledges, a lighter edge along their top
	var l0 := yf + LEDGE_Y[0]
	var l1 := yf + LEDGE_Y[1]
	box(xi0 - s, xi1 + s, l0, l1, dc1 - s, ds_front + 1.0, pier_sh)
	box(xi0 - s, xi1 + s, l0, l1, dn_front - 1.0, dn0 + s, pier_sh)
	_strip(xi0, xi1, l1 - 0.6, l1, ds_front + 1.0, 1.0)
	_strip(xi0, xi1, l1 - 0.6, l1, dn_front - 1.0, -1.0)


## The gallery along the north wall, a landing and a straight stair at each end, solid parapets.
func _gallery() -> void:
	var yg := yf + GALLERY_Y
	var df := dn0 - GALLERY_D           # the open edge
	var dl := dn0 - LANDING_D           # the landings' open edge
	box(xi0 - s, xi1 + s, yg - 3.0, yg, df, dn0 + s, wall)
	var run := float(STAIR_STEPS)
	var sw := df - 1.0 - dl             # stair width (it stops 1 m short of the gallery edge: the piers)
	for east in [false, true]:
		var xl0 := xi1 - 10.0 if east else xi0 - s
		var xl1 := xi1 + s if east else xi0 + 10.0
		box(xl0, xl1, yg - 3.0, yg, dl, df + s, wall)
		var xs_top := xi1 - 10.0 if east else xi0 + 10.0       # the stair's top end
		var dir := 1.0 if east else -1.0
		var xs_bot := xs_top - dir * run
		b.stairs(_v(xs_bot, yf, dl), Vector3(dir, 0, 0), Vector3(0, 0, -sw), STAIR_STEPS, GALLERY_Y / run, 1.0, wall, 1.0)
		# parapets: the landing's open edge and the stair's open side (sloped), joined
		box(xl0, xl1, yg - s, yg + 1.3, dl, dl + 0.6, pier_sh)
		var cap := PackedVector3Array([_v(xs_top, yg - 1.0, dl), _v(xs_top, yg + 1.3, dl), _v(xs_bot, yf + 1.3, dl), _v(xs_bot, y0, dl)])
		var cap2 := PackedVector3Array()
		for q in cap:
			cap2.append(q + Vector3(0, 0, -0.6))
		b.loft(cap, cap2, pier_sh)
	# the gallery's open edge
	box(xi0 + 10.0, xi1 - 10.0, yg - s, yg + 1.3, df, df + 0.6, pier_sh)
	# plain piers under the open edge, between the wall piers
	var ps: Array = _pier_xs()
	for i in ps.size() - 1:
		var g0: float = ps[i][1]
		var g1: float = ps[i + 1][0]
		if g1 - g0 > 24.0:
			var mx := (g0 + g1) * 0.5
			box(mx - 2.5, mx + 2.5, y0, yg - 3.0 + s, df + 0.5, df + 5.5, pier_sh)


# -------------------------------------------------------------------------------------------
# cranes, crates, floor, lamps

func _cranes() -> void:
	var l1 := yf + LEDGE_Y[1]
	var ds0 := dc1 + 9.0 + 1.0 - 6.0
	var dn0_ := dn0 - 11.0 - 1.0 + 6.0
	for cr: Array in CRANES:
		var x: float = cr[0]
		var dcr: float = cr[1]
		var sz: float = cr[2]
		var yb: float = yf + cr[3]
		var g0 := l1 - s
		var g1 := l1 + 8.0
		box(x - 5.0, x + 5.0, g0, g1, ds0, dn0_, pier_sh)                       # box girder
		box(x - 8.0, x + 8.0, g0, g1 - 2.0, ds0 - 1.0, ds0 + 9.0, pier_sh)      # end trucks
		box(x - 8.0, x + 8.0, g0, g1 - 2.0, dn0_ - 9.0, dn0_ + 1.0, pier_sh)
		var tr0 := g0 - 7.0
		box(x - 6.5, x + 6.5, tr0, g0 + s, dcr - 7.0, dcr + 7.0, pier_sh)       # trolley, underslung
		box(x - 0.9, x + 0.9, yb + sz - s, tr0 + s, dcr - 0.9, dcr + 0.9, pier_sh)   # the hanger
		_crate(x - sz * 0.5, x + sz * 0.5, yb, dcr - 9.0, dcr + 9.0, sz)


## One crate: a plain box with a lighter band round it.
func _crate(x0: float, x1: float, yb: float, d0: float, d1: float, sz: float) -> void:
	box(x0, x1, yb, yb + sz, d0, d1, crate_sh)
	var b0 := yb + sz * 0.62
	var bh := maxf(0.8, sz * 0.07)
	box(x0 - 0.15, x1 + 0.15, b0, b0 + bh, d0 - 0.15, d1 + 0.15, edge_sh)


func _crates() -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 1612
	var sizes: Array = P.CRATE_SIZES
	for blk: Array in CRATE_IN:
		for d0: float in CRATE_ROWS:
			var x: float = blk[0]
			while x < blk[1] - 5.0:
				var sz: float = sizes[rn.randi_range(0, sizes.size() - 1)]
				while x + sz > blk[1] and sz > sizes[0]:
					sz = sizes[sizes.find(sz) - 1]
				if x + sz > blk[1] + 0.1:
					break
				var n := rn.randi_range(1, 3)
				while n > 1 and sz * n > 36.0:
					n -= 1
				var yb := yf
				for k in n:
					_crate(x, x + sz, yb - (s if k == 0 else 0.0), d0, d0 + P.CRATE_ROW, sz + (s if k == 0 else 0.0))
					yb += sz
				x += sz + P.CRATE_GAP


func _floor() -> void:
	var col: Color = Plan.DEEP.lerp(Plan.EDGE, 0.2)
	var up := Kit.N_UP
	for xc: float in P.HALL_DOORS_X:
		for sx in [-1.0, 1.0]:
			var x: float = xc + sx * LANE_HALF
			var y := yf + 0.05
			b.quad(_v(x - LANE_W * 0.5, y, dc0), _v(x + LANE_W * 0.5, y, dc0), _v(x + LANE_W * 0.5, y, LANE_END), _v(x - LANE_W * 0.5, y, LANE_END), col, up)
	for sd in [-1.0, 1.0]:
		var d: float = AXIS_D + sd * LANE_HALF
		var y := yf + 0.07
		b.quad(_v(xi0, y, d - LANE_W * 0.5), _v(xi1, y, d - LANE_W * 0.5), _v(xi1, y, d + LANE_W * 0.5), _v(xi0, y, d + LANE_W * 0.5), col, up)


## Six plain lamp boxes under roof beams; their light painted on the beam, the ledge and the
## wall piers nearby (never on the floor).
func _lamps() -> void:
	var ly0 := yf + 112.0
	var ly1 := yf + 126.0
	var by := yf + BEAM_Y
	var ds_front := dc1 + 9.0
	var dn_front := dn0 - 11.0
	for lp: Array in LAMPS:
		var x: float = lp[0]
		var d: float = lp[1]
		lit_box(x - 5.0, x + 5.0, ly0, ly1, d - 5.0, d + 5.0)
		box(x - 1.2, x + 1.2, ly1 - s, by + s, d - 1.2, d + 1.2, pier_sh)
		var src := _src(x - 5.0, x + 5.0, ly0, ly1, d - 5.0, d + 5.0)
		# the beam above: underside and both sides
		_paint_y(x - 3.0, x + 3.0, d - 40.0, d + 40.0, by - 0.07, src, 10.0, 0.7)
		_paint_x(x - 3.07, d - 45.0, d + 45.0, by, yr, src, 11.0, 0.6)
		_paint_x(x + 3.07, d - 45.0, d + 45.0, by, yr, src, 11.0, 0.6)
		# the near wall: ledge front and underside, pier fronts, the core between them
		var south := d < AXIS_D
		var dl := ds_front + 1.0 + 0.07 if south else dn_front - 1.0 - 0.07
		var dp := ds_front + 0.07 if south else dn_front - 0.07
		var dw := dc1 + 0.07 if south else dn0 - 0.07
		var lo := yf + 60.0
		_paint_z(x - 60.0, x + 60.0, yf + LEDGE_Y[0], yf + LEDGE_Y[1], dl, src, 14.0, 0.5)
		_paint_y(x - 60.0, x + 60.0, minf(dw, dl), maxf(dw, dl), yf + LEDGE_Y[0] - 0.07, src, 14.0, 0.5)
		_paint_z(x - 60.0, x + 60.0, lo, yf + LEDGE_Y[0], dw, src, 14.0, 0.35)
		for pr: Array in _pier_xs():
			if pr[1] > x - 60.0 and pr[0] < x + 60.0:
				_paint_z(pr[0], pr[1], lo, yf + LEDGE_Y[0], dp, src, 14.0, 0.45)


## The numerals 1..5 over the south doors with their glow, and the warm spill low in each door.
func _south_light() -> void:
	var n := Vector3(0, 0, 1)
	var doors: Array = P.HALL_DOORS_X
	for i in doors.size():
		var xc: float = doors[i]
		var txt := str(i + 1)
		var yb := yf + NUM_BASE
		# the strokes are the light: a LIT rim round a LIT_HOT core, no panel behind them
		Letters.emit(b, txt, _v(xc, yb, dc0 + 0.1), n, NUM_H, Plan.LIT, {"depth": 0.6, "stroke": 0.23})
		Letters.emit(b, txt, _v(xc, yb, dc0 + 0.1), n, NUM_H, Plan.LIT_HOT, {"depth": 0.8, "side": Plan.LIT})
		var w := Letters.width(txt, NUM_H)
		var src := _glyph_src(txt, xc, yb, dc0 - 0.7)
		var east := xc + hw < xi1 - 0.1
		var gx0 := xc - w * 0.5 - 14.0
		var gx1 := minf(xc + w * 0.5 + 14.0, xi1)
		# a soft falloff that follows the strokes: on the core round them, strongest on the attic
		# soffit just above and the reveal head just below
		_paint_z(gx0, gx1, yd + 3.0 * STEP, yf + ATTIC[0][0], dc0 - 0.07, src, 2.5, 0.42, 64)
		_paint_y(gx0, gx1, dc0 - ATTIC[0][2], dc0, yf + ATTIC[0][0] - 0.07, src, 5.0, 0.75, 48)
		_paint_y(gx0, gx1, dc0 - 3.0 * STEP_O, dc0, yd + 3.0 * STEP + 0.07, src, 5.0, 0.75, 48)
		_paint_z(gx0, gx1, yd + 2.0 * STEP, yd + 3.0 * STEP, dc0 - 3.0 * STEP_O - 0.07, src, 5.0, 0.55, 48)
		# the spill: a low band just inside the door, on the floor either side of the threshold and
		# low on the reveals
		var sp := _src(xc - hw + 4.0, xc + hw - 4.0, yf, yf + 3.0, dc1 - 2.0, dc1 + 6.0)
		_paint_y(xc - hw - 8.0, xc + hw + 8.0 if east else xi1, h[2] - 16.0, dc1 + 16.0, yf + 0.09, sp, 5.0, 0.72)
		_paint_x(xc - hw + 0.07, dc0 - STEP_O, dc1 + 8.0, yf, yf + 14.0, sp, 3.5, 0.55)
		_paint_x((xc + hw - 0.07) if east else xi1 - 0.07, dc0 - STEP_O if east else h[2], dc1 + 8.0, yf, yf + 14.0, sp, 3.5, 0.55)
		for k in 3:
			var a := hw + STEP * k
			var df := dc0 - STEP_O * (k + 1) - 0.07
			_paint_z(xc - a - STEP, xc - a, yf, yf + 14.0, df, sp, 3.5, 0.45)
			if east:
				_paint_z(xc + a, xc + a + STEP, yf, yf + 14.0, df, sp, 3.5, 0.45)
			if k > 0:
				_paint_x(xc - a + 0.07, dc0 - STEP_O * (k + 1), dc0 - STEP_O * k, yf, yf + 14.0, sp, 3.5, 0.45)
				if east:
					_paint_x(xc + a - 0.07, dc0 - STEP_O * (k + 1), dc0 - STEP_O * k, yf, yf + 14.0, sp, 3.5, 0.45)


## A source shaped like a numeral's strokes on the plane d (world x, y polygons), for _fall().
func _glyph_src(txt: String, xc: float, yb: float, d: float) -> Array:
	var w := Letters.width(txt, NUM_H)
	var polys: Array = []
	for poly: PackedVector2Array in Letters.shapes(txt, NUM_H):
		var q := PackedVector2Array()
		for v in poly:
			q.append(Vector2(xc - w * 0.5 + v.x, yb + v.y))
		polys.append(q)
	return [Vector3(xc - w * 0.5, yb, -d), Vector3(xc + w * 0.5, yb + NUM_H, -d), polys, -d]


# -------------------------------------------------------------------------------------------
# glass and painted light

## A slot of glass on the plane d facing n (0, 0, +-1): lit (a window, brighter low) or dark.
func _pane(x0: float, x1: float, ya_: float, yb_: float, d: float, n: Vector3, lit: bool) -> void:
	var bl := _v(x0, ya_, d)
	var br := _v(x1, ya_, d)
	var tr := _v(x1, yb_, d)
	var tl := _v(x0, yb_, d)
	if not lit:
		b.quad(bl, br, tr, tl, Callable(self, "glass_col"), n)
		return
	var keep: Vector3 = b.view_origin
	b.view_origin = (bl + tr) * 0.5 + n * 1000.0
	b.window(bl, br, tr, tl, {"color": Plan.LIT, "cols": 1, "rows": 3, "bar": 0.02, "intensity": 0.9,
		"bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.25, "fog": 0.0})
	b.view_origin = keep


## An area source as [min, max] corners (world).
static func _src(x0: float, x1: float, ya_: float, yb_: float, d0: float, d1: float) -> Array:
	return [Vector3(x0, ya_, -d1), Vector3(x1, yb_, -d0)]


## Light at p from an area source: 1 / (1 + (dist / reach)^2)^2, ending at CUT reaches.
static func _fall(p: Vector3, src: Array, reach: float) -> float:
	var q := (p - p.clamp(src[0], src[1])).length() / reach
	if q >= CUT:
		return 0.0
	if src.size() > 2:
		var pt := Vector2(p.x, p.y)
		var dmin := INF
		for poly: PackedVector2Array in src[2]:
			if Geometry2D.is_point_in_polygon(pt, poly):
				dmin = 0.0
				break
			for i in poly.size():
				var c2 := Geometry2D.get_closest_point_to_segment(pt, poly[i], poly[(i + 1) % poly.size()])
				dmin = minf(dmin, pt.distance_to(c2))
		q = sqrt(dmin * dmin + pow(p.z - float(src[3]), 2.0)) / reach
		if q >= CUT:
			return 0.0
	return clampf(CUT - q, 0.0, 1.0) / pow(1.0 + q * q, 2.0)


## Paint warm light from src on the rectangle o + i u + j v (a grid of overlay quads).
func _paint(o: Vector3, u: Vector3, v: Vector3, src: Array, reach: float, a: float, cap := 24) -> void:
	var nu := clampi(int(ceil(u.length() / (reach * 0.5))), 1, cap)
	var nv := clampi(int(ceil(v.length() / (reach * 0.5))), 1, cap)
	var al: Array = []
	for i in nu + 1:
		var row: Array = []
		for j in nv + 1:
			row.append(a * _fall(o + u * (float(i) / nu) + v * (float(j) / nv), src, reach))
		al.append(row)
	for i in nu:
		for j in nv:
			var ks: Array = [al[i][j], al[i + 1][j], al[i + 1][j + 1], al[i][j + 1]]
			if maxf(maxf(ks[0], ks[1]), maxf(ks[2], ks[3])) < 0.004:
				continue
			var ps := PackedVector3Array([o + u * (float(i) / nu) + v * (float(j) / nv), o + u * (float(i + 1) / nu) + v * (float(j) / nv),
				o + u * (float(i + 1) / nu) + v * (float(j + 1) / nv), o + u * (float(i) / nu) + v * (float(j + 1) / nv)])
			var cols: Array = []
			for k: float in ks:
				cols.append(Color(P.LIT.r, P.LIT.g, P.LIT.b, minf(k, 0.85)))
			b.overlay_poly(ps, cols, 1.0, 0.0)


## On a vertical plane at d (x0..x1, y0..y1).
func _paint_z(x0: float, x1: float, ya_: float, yb_: float, d: float, src: Array, reach: float, a: float, cap := 24) -> void:
	_paint(_v(x0, ya_, d), Vector3(x1 - x0, 0, 0), Vector3(0, yb_ - ya_, 0), src, reach, a, cap)


## On a vertical plane at x (d0..d1, y0..y1).
func _paint_x(x: float, d0: float, d1: float, ya_: float, yb_: float, src: Array, reach: float, a: float, cap := 24) -> void:
	_paint(_v(x, ya_, d0), Vector3(0, 0, -(d1 - d0)), Vector3(0, yb_ - ya_, 0), src, reach, a, cap)


## On a horizontal plane at y (x0..x1, d0..d1).
func _paint_y(x0: float, x1: float, d0: float, d1: float, y: float, src: Array, reach: float, a: float, cap := 24) -> void:
	_paint(_v(x0, y, d0), Vector3(x1 - x0, 0, 0), Vector3(0, 0, -(d1 - d0)), src, reach, a, cap)
