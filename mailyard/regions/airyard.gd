extends "res://mailyard/kit.gd"
## TERRITORY airyard: the harbour face of the Mail Yard. The five finger piers with their battered
## fin walls, the five gantry cranes (the signature silhouette against the red sky), the beacon
## pylons at the pier heads with their lamps and numerals 1..5, the crate yard and the quay road.
## Numbers of the layout: mailyard/plan.gd. Detail numbers used only here: the constants below.
##
## Light (budget: 5 cab windows, 5 beacon lamps, 5 numerals, at most 4 yard lamps): every lit
## thing paints a warm falloff on the stone next to it (overlays, or tower/light.gd in the crate
## shade). No engine lights.

const Letters = preload("res://press/letters.gd")
const Light = preload("res://tower/light.gd")

const HALO := Color("#e8a865")
const PAINT_EDGE := Color("#34464e")   ## the lighter painted edge strip on a berth / quay edge
const PAINT_LANE := Color("#223138")   ## painted lane strips (quieter than the edge)
const PAINT_H := 0.12                  ## paint stands this far above the deck top

# --- cranes (u = x - pier centre, heights above the deck) -----------------------------------
const CR_LEG_IN := 28.0                ## inner face of a leg (vertical): the portal opening
const CR_LEG_OUT := [44.0, 37.0]       ## outer face at the foot / at the top (the taper)
const CR_LEG_D := [11.0, 7.0]          ## half depth (along d) at the foot / at the top
const CR_BOOM_DEEP := 18.0             ## box girder depth over the portal (|u| <= 40) ...
const CR_BOOM_TIP := 9.0               ## ... tapering to this at the tips (|u| = 75)
const CR_TROLLEY_U := [-58.0, -8.0, 12.0, 58.0, -14.0]
const CR_CRATE_Y := [-8.0, 44.0, 94.0, 28.0, 64.0]   ## bottom of the hanging crate above the deck
const CR_RAISED := [0, 1, 0, -1, 0]    ## parked cranes: 1 = east end of the boom raised, -1 = west
const CR_RAISE_DEG := [0.0, 22.0, 0.0, 17.0, 0.0]
const CR_HOUSE_U := [-26.0, -32.0, 28.0, 30.0, -20.0] ## machine house centre (40 m long)
const CR_CAB := Vector3(10.0, 9.0, 12.0)
const CR_TOP_VAR := [0.0, -15.0, 13.0, -8.0, 15.0]  ## boom top round the plan's CRANE_TOP
## Boom overhang west / east of the pier centre (plan CRANE_BOOM_L 150 = 75 / 75); a raised end
## ignores its own value (the fixed part stops at 46, the tilted slab carries on).
const CR_BOOM_ENDS := [[75.0, 62.0], [60.0, 75.0], [70.0, 75.0], [75.0, 66.0], [56.0, 72.0]]

# --- beacons (tiers above the deck: half width, top) -----------------------------------------
const BC_TIERS := [[13.0, 34.0], [10.0, 50.0]]        ## then the top tier (7 m) to L3
const BC_SHAFT_TOP := 4.0
const BC_NUM_H := 20.0
const BC_NUM_Y := 8.0

# --- crate yard ---------------------------------------------------------------------------------
## Blocks between the 60 m lanes in front of the hall doors (and pier 5): x0, x1.
const YARD_BLOCKS := [[-525.0, -496.0], [-434.0, -356.0], [-294.0, -216.0], [-154.0, -76.0], [-14.0, 24.0]]
const YARD_ROWS := [[-150.0, -122.0], [-114.0, -86.0], [-78.0, -50.0]]   ## 8 m alleys between
const YARD_ALLEY := 8.0
const YARD_GAP := 1.5
## crate sizes: width (x), height, depth (d); max levels
const CRATES := [[6.0, 6.0, 8.0, 6], [9.0, 8.0, 12.0, 5], [12.0, 10.0, 26.0, 4]]
const YARD_LAMPS := [Vector2(-395.0, -118.0), Vector2(-255.0, -82.0), Vector2(-115.0, -118.0)]
const YARD_LAMP_H := 24.0

var _yard_srcs: Array = []


func build(p_b) -> void:
	begin_my(p_b, 13)
	var y := P.deck_y()
	for k in range(1, 8):
		cuts.append(y + 6.0 * k)     # vertices on the crate faces for the yard lamps' light
	_crate_yard()
	_quay()
	for i in P.FINGER_XS.size():
		_finger(i)
		_crane(i)
		_beacon(i)


# ===============================================================================================
# helpers

func _crate_col(p: Vector3, n: Vector3, tone: int) -> Color:
	var base: Color = Plan.wall_base(n)
	match tone:
		1: base = base.lerp(Plan.PIER, 0.45)
		2: base = base.lerp(Plan.DEEP, 0.22)
	var c := Plan.stone_col(base, p, n, _lift)
	if absf(n.y) > 0.5:
		return c
	return Light.lit(c, p, n, _yard_srcs)


func _band_col(p: Vector3, n: Vector3, tone: int) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	var c := _crate_col(p, n, tone)
	return c.lerp(Plan.EDGE, 0.2)


## Paint on a top surface at height y: a thin closed slab, its top in colour col.
func _paint(x0: float, x1: float, d0: float, d1: float, y: float, col: Color) -> void:
	var yt := y + PAINT_H
	box(x0, x1, y - 0.5, yt, d0, d1, Plan.DEEP, false, true)
	b.quad(Vector3(x0, yt, -d0), Vector3(x1, yt, -d0), Vector3(x1, yt, -d1), Vector3(x0, yt, -d1), col, Kit.N_UP)


## A closed tapered block (footprint r0 at y0 to r1 at y1), sides cut at the gradient levels.
func _taper(r0: Array, r1: Array, y0: float, y1: float, sh) -> void:
	var ys: Array = _ys(y0, y1)
	var mid := Vector2((r0[0] + r0[1]) * 0.5, (r0[2] + r0[3]) * 0.5)
	for k in ys.size() - 1:
		var ya: float = ys[k]
		var yb: float = ys[k + 1]
		var ta := (ya - y0) / (y1 - y0)
		var tb := (yb - y0) / (y1 - y0)
		var lo := _rect_pts(r0, r1, ta)
		var hi := _rect_pts(r0, r1, tb)
		for i in 4:
			var j := (i + 1) % 4
			var q := PackedVector3Array([Vector3(lo[i].x, ya, -lo[i].y), Vector3(lo[j].x, ya, -lo[j].y),
				Vector3(hi[j].x, yb, -hi[j].y), Vector3(hi[i].x, yb, -hi[i].y)])
			var nn: Vector3 = Builder.newell(q).normalized()
			var o: Vector2 = (lo[i] + lo[j]) * 0.5 - mid
			if Vector2(nn.x, -nn.z).dot(o) < 0.0:
				nn = -nn
			b.quad(q[0], q[1], q[2], q[3], sh, nn)
	var top := PackedVector3Array()
	var bot := PackedVector3Array()
	for p in _rect_pts(r0, r1, 1.0):
		top.append(Vector3(p.x, y1, -p.y))
	for p in _rect_pts(r0, r1, 0.0):
		bot.append(Vector3(p.x, y0, -p.y))
	b.poly(top, Plan.DEEP, Kit.N_UP)
	b.poly(bot, Plan.DEEP, Kit.N_DOWN)


func _rect_pts(r0: Array, r1: Array, t: float) -> Array:
	var x0 := lerpf(r0[0], r1[0], t)
	var x1 := lerpf(r0[1], r1[1], t)
	var d0 := lerpf(r0[2], r1[2], t)
	var d1 := lerpf(r0[3], r1[3], t)
	return [Vector2(x0, d0), Vector2(x1, d0), Vector2(x1, d1), Vector2(x0, d1)]


## A closed prism whose CONVEX profile lies in the x-y plane (points (x, y)), run along d0..d1.
func _xprism(pts: Array, d0: float, d1: float, sh) -> void:
	var n := pts.size()
	var mid := Vector2.ZERO
	for p in pts:
		mid += p
	mid /= float(n)
	for i in n:
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[(i + 1) % n]
		var e := p1 - p0
		var out := Vector2(e.y, -e.x).normalized()
		if out.dot((p0 + p1) * 0.5 - mid) < 0.0:
			out = -out
		b.quad(Vector3(p0.x, p0.y, -d0), Vector3(p1.x, p1.y, -d0), Vector3(p1.x, p1.y, -d1), Vector3(p0.x, p0.y, -d1),
			sh, Vector3(out.x, out.y, 0.0))
	var s := PackedVector3Array()
	var nn := PackedVector3Array()
	for p in pts:
		s.append(Vector3(p.x, p.y, -d0))
		nn.append(Vector3(p.x, p.y, -d1))
	b.poly(s, sh, Kit.N_SOUTH)
	b.poly(nn, sh, Kit.N_NORTH)


## A warm falloff painted round a lit rectangle on a vertical plane: the plane's outward normal
## nrm (horizontal), the rectangle's centre, half width hw, half height hv, margin m, alpha a.
func _spill(cen: Vector3, nrm: Vector3, hw: float, hv: float, m: float, a: float, fill := 0.0) -> void:
	var warm := Color(P.LIT.r, P.LIT.g, P.LIT.b, a)
	var clear := Color(P.LIT.r, P.LIT.g, P.LIT.b, 0.0)
	var r := Vector3.UP.cross(nrm).normalized()
	var u := Vector3.UP
	b.view_origin = cen + nrm * 1000.0
	var inner := [cen - r * hw - u * hv, cen + r * hw - u * hv, cen + r * hw + u * hv, cen - r * hw + u * hv]
	var outer := [cen - r * (hw + m) - u * (hv + m * 0.6), cen + r * (hw + m) - u * (hv + m * 0.6),
		cen + r * (hw + m) + u * (hv + m), cen - r * (hw + m) + u * (hv + m)]
	if fill > 0.0:
		var f := Color(P.LIT.r, P.LIT.g, P.LIT.b, fill)
		b.overlay_poly(PackedVector3Array(inner), [f, f, f, f], 1.0, 0.0)
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)


## A halo crossed in two planes so it shows from the side (tower/regions/crown.gd _halo).
func _halo(pos: Vector3, radius: float, col: Color, inten: float) -> void:
	b.glow(pos, radius, col, inten, 2.2, 0.6, 1.0, 1.0)
	var cc := col
	cc.a = 1.0
	var cu0 := Color(inten, 1.0, 2.2, 0.6)
	var right := Vector3(0, 0, radius)
	var up := Vector3(0, radius, 0)
	var qa := pos - right - up
	var qb := pos + right - up
	var qc := pos + right + up
	var qd := pos - right + up
	var n := Vector3(1, 0, 0)
	for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		b.glowbuf.add_vertex(t[0], n, cc, t[3], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[1], n, cc, t[4], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[2], n, cc, t[5], Vector2.ZERO, cu0)


func _edge_sh() -> Callable:
	return Callable(self, "edge_col")


# ===============================================================================================
# 4  the crate yard: ordered blocks of stacks between the lanes, 8 m alleys inside the blocks

func _crate_yard() -> void:
	var y := P.deck_y()
	_yard_srcs = []
	for lp: Vector2 in YARD_LAMPS:
		_yard_srcs.append(Light.area(Vector3(lp.x, y + YARD_LAMP_H - 0.6, -lp.y), Vector3(0, -1, 0),
			Vector3(1.2, 0, 0), Vector3(0, 0, 1.2), 1.15, 9.0, Vector2.ZERO, 0.3))
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = P.CRATE_SEED
	for bi in YARD_BLOCKS.size():
		var blk: Array = YARD_BLOCKS[bi]
		var cols: Array = [[blk[0], blk[1]]]
		if blk[1] - blk[0] > 60.0:
			var xm: float = (blk[0] + blk[1]) * 0.5
			cols = [[blk[0], xm - YARD_ALLEY * 0.5], [xm + YARD_ALLEY * 0.5, blk[1]]]
		for ci in cols.size():
			for ri in YARD_ROWS.size():
				_cell(cols[ci], YARD_ROWS[ri], bi, ci, ri, cols.size(), rng2)
	for lp: Vector2 in YARD_LAMPS:
		_yard_lamp(lp)


## One cell of stacks: one crate size, stacks in a grid, heights stepped (lower toward the lanes,
## lower toward the quay, the tall ones at the back of the middle blocks).
func _cell(cx: Array, rd: Array, bi: int, ci: int, ri: int, ncols: int, rng2: RandomNumberGenerator) -> void:
	var y := P.deck_y()
	var size_i: int = [0, 1, 2][ri] if (bi + ci) % 2 == 0 else [1, 0, 2][ri]
	if ri == 2 and bi == 0:
		size_i = 1
	var cr: Array = CRATES[size_i]
	var w: float = cr[0]
	var h: float = cr[1]
	var dd: float = cr[2]
	var max_lv: int = cr[3]
	# the cell's target height (m)
	var target: float = [10.0, 18.0, 26.0][ri]
	var middle: bool = bi >= 1 and bi <= 3
	if ri == 2 and middle and ((bi + ci) % 2 == 1):
		target = 40.0
	elif ri == 1 and middle and ci == ncols - 1 and bi == 2:
		target = 30.0
	if bi == 0 or bi == 4:
		target = minf(target, 20.0)
	var lv_top := clampi(int(round(target / h)), 1, max_lv)
	var cw: float = cx[1] - cx[0]
	var cd: float = rd[1] - rd[0]
	var nx := maxi(1, int(floor((cw + YARD_GAP) / (w + YARD_GAP))))
	var nd := maxi(1, int(floor((cd + YARD_GAP) / (dd + YARD_GAP))))
	var x0: float = cx[0] + (cw - (nx * w + (nx - 1) * YARD_GAP)) * 0.5
	var d0: float = rd[0] + (cd - (nd * dd + (nd - 1) * YARD_GAP)) * 0.5
	for ix in nx:
		var edge := ix == 0 or ix == nx - 1
		for id in nd:
			var lv := lv_top
			if edge and nx > 2:
				lv -= 1
			if id == 0 and ri == 0:
				lv -= 1
			lv = clampi(lv + (1 if rng2.randf() < 0.12 else 0) - (1 if rng2.randf() < 0.12 else 0), 1, max_lv)
			var tone := rng2.randi_range(0, 2)
			var xa := x0 + ix * (w + YARD_GAP)
			var da := d0 + id * (dd + YARD_GAP)
			_stack(xa, xa + w, da, da + dd, y, h, lv, tone)


func _stack(x0: float, x1: float, d0: float, d1: float, y: float, h: float, lv: int, tone: int) -> void:
	box(x0, x1, y - P.SINK, y + h * lv, d0, d1, Callable(self, "_crate_col").bind(tone))
	var bsh := Callable(self, "_band_col").bind(tone)
	for k in lv:
		var yb := y + h * k + h * 0.6
		box(x0 - 0.06, x1 + 0.06, yb, yb + 0.7, d0 - 0.06, d1 + 0.06, bsh)


## A tall plain lamp mast in an alley crossing; its light is painted on the crate faces round it.
func _yard_lamp(lp: Vector2) -> void:
	var y := P.deck_y()
	var yt := y + YARD_LAMP_H
	box(lp.x - 0.6, lp.x + 0.6, y - P.SINK, yt + 0.4, lp.y - 0.6, lp.y + 0.6, pier_sh)
	box(lp.x - 1.6, lp.x + 1.6, yt, yt + 0.9, lp.y - 1.6, lp.y + 1.6, pier_sh)
	lit_box(lp.x - 1.3, lp.x + 1.3, yt - 0.3, yt + 0.05, lp.y - 1.3, lp.y + 1.3)
	_halo(Vector3(lp.x, yt - 0.6, -lp.y), 4.0, HALO, 0.35)


# ===============================================================================================
# quay road (d -180 .. -160): lane strips, the lighter edge strip, a few mooring blocks

func _quay() -> void:
	var y := P.deck_y()
	var xa := -534.0
	var xb := 130.0
	for d in [-174.0, -166.0]:
		_paint(xa, xb, d - 0.25, d + 0.25, y, PAINT_LANE)
	# the edge strip between the piers
	var gaps: Array = []
	var x := xa
	for xc in P.FINGER_XS:
		gaps.append([x, float(xc) - P.FINGER_W * 0.5])
		x = float(xc) + P.FINGER_W * 0.5
	if x < xb:
		gaps.append([x, xb])
	for g in gaps:
		if g[1] - g[0] < 2.0:
			continue
		_paint(g[0], g[1], P.D_QUAY + 0.05, P.D_QUAY + 0.55, y, PAINT_EDGE)
		if g[1] - g[0] > 60.0:
			_mooring((g[0] + g[1]) * 0.5, P.D_QUAY + 2.5)


func _mooring(x: float, d: float) -> void:
	var y := P.deck_y()
	c = Vector2(x, d)
	prism(chamfered(1.5, 0.5), y - P.SINK, y + 2.2, pier_sh)
	prism(chamfered(1.1, 0.4), y + 2.0, y + 2.8, pier_sh)
	c = Vector2.ZERO


# ===============================================================================================
# 5  a finger pier: slab, berth edges, lane strips, mooring blocks, corbel, battered fin wall

func _finger(i: int) -> void:
	var y := P.deck_y()
	var yb := y - P.FINGER_T
	var xc: float = P.FINGER_XS[i]
	var hw := P.FINGER_W * 0.5
	var d_head: float = P.FINGER_D[0]
	var d_root: float = P.FINGER_D[1]
	box(xc - hw, xc + hw, yb, y, d_head + 1.0, d_root + 5.0, wall)   # 5 m into the deck
	# the lighter edge on the slab's berth faces (fascia) and on the deck along the berth edges
	var es := _edge_sh()
	for sx in [-1.0, 1.0]:
		var xf: float = xc + sx * hw
		box(minf(xf - sx * 0.5, xf + sx * 0.06), maxf(xf - sx * 0.5, xf + sx * 0.06), y - 0.8, y - 0.2, P.BEACON_D[1], d_root, es)
		var xi: float = xc + sx * (hw - 0.55)
		_paint(minf(xi, xf - sx * 0.05), maxf(xi, xf - sx * 0.05), P.BEACON_D[1] + 0.5, d_root, y, PAINT_EDGE)
	# lane strips down the middle
	for sx in [-1.0, 1.0]:
		var xl: float = xc + sx * 5.0
		_paint(xl - 0.25, xl + 0.25, P.BEACON_D[1] + 4.0, d_root - 1.0, y, PAINT_LANE)
	# mooring blocks: three a side, staggered per pier
	var off: float = [0.0, 18.0, -12.0, 9.0, -20.0][i]
	for sx in [-1.0, 1.0]:
		for dm in [-372.0, -296.0, -222.0]:
			_mooring(xc + sx * (hw - 2.6), dm + off + (6.0 if sx > 0 else 0.0))
	# stepped corbel under the slab
	var cd0 := d_head + 2.0
	var cd1 := d_root + 5.0
	box(xc - 16.0, xc + 16.0, yb - 4.0, yb + P.SINK, cd0, cd1, pier_sh)
	box(xc - 13.0, xc + 13.0, yb - 9.0, yb - 4.0 + P.SINK, cd0, cd1, wall)
	# the fin wall: battered, with broad pilasters (the channels between them)
	var ft := P.PIER_FIN_T * 0.5
	var fb := ft + P.PIER_FIN_BATTER
	var gy := P.ground_y()
	var wtop := yb - 9.0 + P.SINK
	_taper([xc - fb, xc + fb, cd0, cd1], [xc - ft, xc + ft, cd0, cd1], gy, wtop, wall)
	for pd in [[-392.0, -368.0], [-334.0, -310.0], [-276.0, -252.0], [-218.0, -194.0]]:
		_taper([xc - fb - 4.0, xc + fb + 4.0, pd[0], pd[1]], [xc - ft - 4.0, xc + ft + 4.0, pd[0], pd[1]], gy - P.SINK, wtop - 0.5, pier_sh)


# ===============================================================================================
# 6  a gantry crane: tapering portal legs, a deep box-girder boom, machine house, trolley, hoist,
#    one hanging crate, a cab with one lit window

## The boom's underside at u: deep over the portal, rising toward the tip at |u| = tip.
func _boom_bottom(u: float, top: float, tip: float) -> float:
	var a := absf(u)
	if a <= 40.0:
		return top - CR_BOOM_DEEP
	return top - lerpf(CR_BOOM_DEEP, CR_BOOM_TIP, clampf((a - 40.0) / maxf(tip - 40.0, 1.0), 0.0, 1.0))


func _crane(i: int) -> void:
	var y := P.deck_y()
	var yb := y - P.FINGER_T
	var xc: float = P.FINGER_XS[i]
	var dc: float = P.CRANE_DS[i]
	var top: float = y + P.CRANE_TOP + CR_TOP_VAR[i]
	var hwest: float = CR_BOOM_ENDS[i][0]   # overhang west / east of the pier centre
	var heast: float = CR_BOOM_ENDS[i][1]
	var bot := top - CR_BOOM_DEEP
	var sill0 := yb - P.CRANE_SILL_H
	var bd := P.CRANE_BOOM_D * 0.5
	# legs: inner face vertical (the portal opening), outer face and depth tapering upward
	for sx in [-1.0, 1.0]:
		var xin: float = xc + sx * CR_LEG_IN
		var xo0: float = xc + sx * CR_LEG_OUT[0]
		var xo1: float = xc + sx * CR_LEG_OUT[1]
		_taper([minf(xin, xo0), maxf(xin, xo0), dc - CR_LEG_D[0], dc + CR_LEG_D[0]],
			[minf(xin, xo1), maxf(xin, xo1), dc - CR_LEG_D[1], dc + CR_LEG_D[1]], sill0, bot + P.SINK, pier_sh)
		# a plain foot block where the leg meets the sill
		box(minf(xin, xo0) - 1.0, maxf(xin, xo0) + 1.0, sill0 - 3.0, sill0 + 6.0, dc - CR_LEG_D[0] - 1.0, dc + CR_LEG_D[0] + 1.0, pier_sh)
	# the sill under the slab joining the legs
	box(xc - 40.0, xc + 40.0, sill0, yb + P.SINK, dc - 7.0, dc + 7.0, pier_sh)
	# the boom
	var raised: int = CR_RAISED[i]
	var pts: Array
	if raised == 0:
		pts = [Vector2(xc - hwest, top), Vector2(xc + heast, top), Vector2(xc + heast, top - CR_BOOM_TIP),
			Vector2(xc + 40.0, bot), Vector2(xc - 40.0, bot), Vector2(xc - hwest, top - CR_BOOM_TIP)]
	else:
		var s := float(raised)
		var e := 46.0
		var far: float = hwest if raised > 0 else heast
		pts = [Vector2(xc - s * far, top), Vector2(xc + s * e, top), Vector2(xc + s * e, _boom_bottom(e, top, 75.0)),
			Vector2(xc + s * 40.0, bot), Vector2(xc - s * 40.0, bot), Vector2(xc - s * far, top - CR_BOOM_TIP)]
		# the raised end: a flat tilted slab from a hinge over the leg
		var a := deg_to_rad(CR_RAISE_DEG[i])
		var dir := Vector2(s * cos(a), sin(a))
		var nrm := Vector2(-s * sin(a), cos(a))
		var hinge := Vector2(xc + s * 38.0, top - 12.0)
		var ln := 39.0
		var th := 11.0
		_xprism([hinge, hinge + dir * ln, hinge + dir * ln + nrm * th, hinge + nrm * th], dc - bd + 0.5, dc + bd - 0.5, pier_sh)
	_xprism(pts, dc - bd, dc + bd, pier_sh)
	# thin lighter strip along the boom's top edge, both long faces
	var ux0: float = xc - hwest if raised >= 0 else xc - 46.0
	var ux1: float = xc + heast if raised <= 0 else xc + 46.0
	var es := _edge_sh()
	box(ux0 + 0.5, ux1 - 0.5, top - 0.9, top - 0.3, dc - bd - 0.06, dc - bd + 0.4, es)
	box(ux0 + 0.5, ux1 - 0.5, top - 0.9, top - 0.3, dc + bd - 0.4, dc + bd + 0.06, es)
	# machine house on top: a flat block and a lower step
	var hu: float = xc + CR_HOUSE_U[i]
	box(hu - 20.0, hu + 20.0, top - P.SINK, top + 13.0, dc - bd + 1.5, dc + bd - 1.5, wall)
	box(hu - 12.0, hu + 12.0, top + 12.0, top + 16.0, dc - bd + 3.0, dc + bd - 3.0, pier_sh)
	# trolley, hanger, hoist block, crate
	var tu: float = CR_TROLLEY_U[i]
	var tx: float = xc + tu
	var tb := _boom_bottom(tu, top, hwest if tu < 0.0 else heast)
	box(tx - 5.0, tx + 5.0, tb - 4.0, tb + 3.0, dc - 6.0, dc + 6.0, pier_sh)
	var cb: float = y + CR_CRATE_Y[i]
	var ct := cb + 12.0
	var hy0 := ct + 3.5
	box(tx - 1.1, tx + 1.1, hy0 - P.SINK * 0.5, tb - 4.0 + 0.5, dc - 1.1, dc + 1.1, pier_sh)
	box(tx - 3.5, tx + 3.5, ct - 0.5, hy0, dc - 3.0, dc + 3.0, pier_sh)
	var tone := i % 3
	box(tx - 7.0, tx + 7.0, cb, ct, dc - 8.0, dc + 8.0, Callable(self, "_crate_col").bind(tone))
	box(tx - 7.06, tx + 7.06, cb + 7.0, cb + 7.8, dc - 8.06, dc + 8.06, Callable(self, "_band_col").bind(tone))
	# the cab under the boom, its one lit window on the south face
	var cx: float = xc + P.CRANE_CAB_X
	var hx := CR_CAB.x * 0.5
	var hz := CR_CAB.z * 0.5
	var cy0 := bot - CR_CAB.y
	box(cx - hx, cx + hx, cy0, bot + P.SINK, dc - hz, dc + hz, wall)
	var wz := -(dc - hz) + 0.1
	var wy0 := cy0 + 2.4
	var wy1 := cy0 + 6.2
	b.view_origin = Vector3(cx, wy0, wz + 1000.0)
	b.window(Vector3(cx - 3.0, wy0, wz), Vector3(cx + 3.0, wy0, wz), Vector3(cx + 3.0, wy1, wz), Vector3(cx - 3.0, wy1, wz), {
		"color": P.LIT, "cols": 2, "rows": 1, "bar": 0.04, "intensity": 0.95, "bottom_boost": 0.3,
		"top_dim": 0.2, "mullion": 0.12, "fog": 0.0})
	_spill(Vector3(cx, (wy0 + wy1) * 0.5, wz - 0.03), Vector3(0, 0, 1), 3.0, (wy1 - wy0) * 0.5, 3.0, 0.4)
	# light on the leg next to the cab (its inner face) and on the cab's underside
	var lx: float = xc + CR_LEG_IN - 0.07
	_spill(Vector3(lx, cy0 + 3.0, -dc), Vector3(-1, 0, 0), 3.0, 3.5, 3.5, 0.3, 0.12)
	var warm := Color(P.LIT.r, P.LIT.g, P.LIT.b, 0.35)
	var clear := Color(P.LIT.r, P.LIT.g, P.LIT.b, 0.0)
	var uy := cy0 - 0.06
	b.view_origin = Vector3(cx, uy - 1000.0, -dc)
	b.overlay_poly(PackedVector3Array([Vector3(cx - hx, uy, -(dc - hz)), Vector3(cx + hx, uy, -(dc - hz)),
		Vector3(cx + hx, uy, -(dc + hz)), Vector3(cx - hx, uy, -(dc + hz))]), [warm, warm, clear, clear], 1.0, 0.0)


# ===============================================================================================
# 6  a beacon pylon: a solid shaft from the ground, telescoping flat tiers, one lamp, a numeral

func _beacon(i: int) -> void:
	var y := P.deck_y()
	var xc: float = P.FINGER_XS[i]
	var dc: float = (P.BEACON_D[0] + P.BEACON_D[1]) * 0.5
	var bh := P.BEACON * 0.5
	var y3 := P.layer_y(P.L3)
	var y0 := y + BC_SHAFT_TOP
	box(xc - bh, xc + bh, P.ground_y(), y0, dc - bh, dc + bh, wall)
	c = Vector2(xc, dc)
	corner_edges(bh, bh, P.ground_y(), y0)
	var yy := y0
	for t in BC_TIERS:
		var hh: float = t[0]
		block(hh, hh, yy - P.SINK, y + float(t[1]), wall if hh > 11.0 else pier_sh)
		corner_edges(hh, hh, yy, y + float(t[1]))
		yy = y + float(t[1])
	block(7.0, 7.0, yy - P.SINK, y3, wall)
	corner_edges(7.0, 7.0, yy, y3)
	c = Vector2.ZERO
	# the lamp: one lit block on the flat top, a tight crossed halo
	lit_box(xc - 2.0, xc + 2.0, y3 - 0.2, y3 + 3.0, dc - 2.0, dc + 2.0)
	box(xc - 3.2, xc + 3.2, y3 + 2.8, y3 + 4.0, dc - 3.2, dc + 3.2, pier_sh)
	_halo(Vector3(xc, y3 + 1.5, -dc), 9.0, HALO, 0.5)
	_halo(Vector3(xc, y3 + 1.0, -dc), 22.0, HALO, 0.14)
	# a little of the lamp's warm light falls over the top tier's edges (fading down 5 m)
	var warm := Color(P.LIT.r, P.LIT.g, P.LIT.b, 0.2)
	var clear := Color(P.LIT.r, P.LIT.g, P.LIT.b, 0.0)
	for f in 4:
		var nn: Vector3 = [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0)][f]
		var r := Vector3.UP.cross(nn).normalized()
		var cen := Vector3(xc, y3, -dc) + nn * 7.07
		b.view_origin = cen + nn * 1000.0
		b.overlay_poly(PackedVector3Array([cen - r * 6.5, cen + r * 6.5, cen + r * 6.5 + Vector3(0, -5.0, 0), cen - r * 6.5 + Vector3(0, -5.0, 0)]),
			[warm, warm, clear, clear], 1.0, 0.0)
	# the numeral on the south face of the first tier, toward the arriving pilot: plain light
	# stone (painted wayfinding), unlit, read by value alone
	var h1: float = BC_TIERS[0][0]
	var zf := -(dc - h1)
	Letters.emit(b, str(i + 1), Vector3(xc, y + BC_NUM_Y, zf), Vector3(0, 0, 1), BC_NUM_H,
		Callable(self, "_numeral_col"), {"depth": 0.12, "o": 0.04})


## The beacon numerals: the lighter edge-strip stone, a good step further toward EDGE.
func _numeral_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return pier_col(p, n).lerp(Plan.EDGE, 0.5)
