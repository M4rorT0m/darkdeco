extends "res://mailyard/kit.gd"
## TERRITORY hq: the HQ (battered keep with its portal and roof terrace, the fluted tower, the
## control head on stepped corbels), the gate court with the visitor pad and the lamp standards,
## the gatehouse with its gate, the customs house, the gate bridge stub and its piers.
## Numbers shared with other territories: mailyard/plan.gd. Helpers: mailyard/kit.gd.
## Numbers below are hq's own shaping (inside the plan's footprints; the portal's steps and
## frontispiece stand in the gate court in front of the keep's south face).
##
## LIGHT (painted, tower/paint.gd): every lit thing is listed once in _sources() as a warm source;
## stone near a source is cut in small cells (sbox / tbox) and each vertex takes the source's warm
## falloff by distance and facing; floors that belong to base get an additive spill grid. No
## engine lights. Light budget (detail brief): portal door + glass column + 2 pylon lamps, 5 tower
## strips, 14 head slots, 2 guard slots, customs door + 1 strip, 6 court standards, 4 pad blocks.

const Paint = preload("res://tower/paint.gd")

const WARM := Color("#f2a04e")         ## the painted light's colour (tower/light.gd lamp amber)
const HOT := Color("#f6c27a")
const PAVE := Color("#3a4e57")         ## light stone tops: paving lines, pad and roof markings
const FAR_CELL := 40.0                 ## faces far from every source: coarse cells (gradient only)
const PAR_H := 1.3                     ## parapets
const PAR_T := 0.6

## Face normals in this file's order: south, east, north, west.
const NN := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]

# the keep
const CORE := [306.0, 454.0, 156.0, 304.0]     ## core at the deck; battered by HQ_BATTER to the roof
const BUTT := 40.0                     ## corner buttress square at the deck
const BUTT_Y := [112.0, 146.0]         ## buttress tier tops above the deck
const BUTT_STEP := 3.0                 ## the upper tier's extra inset on the outer faces
const SIDE_PIER_W := 12.0
const SIDE_PIER_PROUD := 4.0
const SIDE_PIER_TOP := 150.0
# the portal on the keep's south face (axis x PX)
const PX := 380.0
const FRONT_X := [344.0, 416.0]        ## frontispiece
const REV_D := [136.0, 140.0, 144.0, 148.0, 152.0]   ## layer fronts; the back wall's face is the last
const REV_HW := [28.0, 22.0, 16.0, 10.0]             ## opening half widths, outer to inner
const REV_TOP := [126.0, 116.0, 106.0, 96.0]         ## opening tops above the deck
const FRAME_TOP := [140.0, 146.0, 152.0, 158.0]      ## layer tops (telescoping)
const LAND_H := 4.5                    ## the landing: one flight of 15 risers
const FLIGHT := [368.0, 392.0, 108.0, 122.0]         ## x0, x1, d foot, d head
const TERRACE := [349.0, 411.0]        ## the landing terrace's x
const DOOR := Vector2(6.0, 8.0)
const GLASS_COL := [7.0, 18.0, 90.0]   ## width, bottom, top above the deck
const PYLONS_X := [[357.0, 367.0], [393.0, 403.0]]   ## flanking the flight's foot
const PYLON_D := [98.0, 109.0]
const PYLON_H := 30.0
const PYLON_LAMP := [8.0, 12.0]        ## the lamp set in each pylon's south face (above the deck)
# the tower, the control head and its cap
const TOWER_C := Vector2(380.0, 230.0)
const TOWER_CORE := 26.0               ## core half width (the corner piers reach the plan's 30)
const RIBS := [-14.0, -4.75, 4.75, 14.0]
const STRIPS_T := [-9.4, 0.0, 9.4]
const STRIP_Y := [274.0, 356.0]
const TOWER_LIT := [[0, -9.4, 300.0, 344.0], [0, 0.0, 318.0, 356.0], [0, 9.4, 334.0, 356.0],
	[1, 0.0, 296.0, 330.0], [1, 9.4, 312.0, 352.0]]    ## face, t, y0, y1
const HEAD_HALF := 50.0
const HEAD_SLOTS := [[-31.0, -24.0, -17.0, 21.0], [-12.0, -5.0, 2.0, 30.0], [-20.0, -13.0, 26.0], [-28.0, 14.0, 21.0]]
const SLOT_W := 3.2
const SLOT_Y := [6.0, 34.0]            ## above L6
const CORBEL_T := [-9.0, 9.0]          ## the middle corbel under each face (t)
# the court
const WAY_X := [368.0, 392.0]          ## the processional way's paving lines
const WAY_D := [-51.0, 108.5]
const LINE_W := 0.9
const LINE_H := 0.12
const GATE_LINES_D := [18.0, 42.0]
const PAD_LINES_D := [-26.0, -14.0]
const STANDARDS_X := [358.0, 402.0]
const STANDARDS_D := [-5.0, 40.0, 85.0]
const STANDARD_H := 18.0
# the gatehouse (court face reveal layers, then the main body to the east)
const GH_LAYERS := [[535.0, 541.5, 3.0, 57.0, 48.0, 88.0], [541.0, 547.5, 9.0, 51.0, 39.0, 94.0]]
const GH_BODY_X := [547.0, 588.0]      ## to 3 m proud of the east wall's outer face
const GH_BELOW := 24.0                 ## the proud east part hangs this far below the deck
const GUARD_D := [-7.5, 67.5]
const GUARD_Y := [40.0, 80.0]
# the customs house
const CUST_CORE := [482.5, 566.0, 152.5, 240.0]
const CUST_TOP := 72.0
const CUST_DOOR_D := 195.0
const CUST_LIT_X := 529.0


var yd := 0.0
var srcs: Array = []
var cur: Array = []
var flight_src = null                  ## the door's light down the flight (see sh_step)


func build(p_b) -> void:
	begin_my(p_b, 15)
	yd = P.deck_y()
	srcs = _sources()
	_keep()
	_portal()
	_tower()
	_head()
	_court()
	_pad()
	_gatehouse()
	_bridge()
	_customs()


# -------------------------------------------------------------------------------------------
# painted light: the sources (every lit thing, once)

func _sources() -> Array:
	var r: Array = []
	var y6 := P.layer_y(P.L6)
	# portal: the door, the glass column, the two pylon lamps
	var zb := -(REV_D[4] - 1.0)
	r.append(Paint.segment(Vector3(PX - 2.5, yd + LAND_H + 3.0, zb), Vector3(PX + 2.5, yd + LAND_H + 3.0, zb), 70.0, 2.6, WARM))
	r.append(Paint.segment(Vector3(PX, yd + GLASS_COL[1] + 6.0, zb), Vector3(PX, yd + GLASS_COL[2] - 6.0, zb), 46.0, 1.5, WARM))
	for px in PYLONS_X:
		var cx: float = (px[0] + px[1]) * 0.5
		r.append(Paint.point(Vector3(cx, yd + (PYLON_LAMP[0] + PYLON_LAMP[1]) * 0.5, -(PYLON_D[0] - 3.5)), 24.0, 1.3, WARM))
	# (no lit thing of its own: the door's light pouring out over the terrace and down the flight)
	flight_src = Paint.segment(Vector3(FLIGHT[0] + 2.0, yd + LAND_H + 2.5, -(FLIGHT[3] + 1.5)), Vector3(FLIGHT[1] - 2.0, yd + LAND_H + 2.5, -(FLIGHT[3] + 1.5)), 24.0, 2.6, WARM)
	r.append(flight_src)
	# tower strips
	for e in TOWER_LIT:
		var nn: Vector3 = NN[e[0]]
		r.append(Paint.segment(_fp(TOWER_C, nn, TOWER_CORE + 1.0, e[1], e[2] + 3.0), _fp(TOWER_C, nn, TOWER_CORE + 1.0, e[1], e[3] - 3.0), 14.0, 1.6, WARM))
	# head slots
	for f in 4:
		var nn: Vector3 = NN[f]
		for t in HEAD_SLOTS[f]:
			r.append(Paint.segment(_fp(TOWER_C, nn, HEAD_HALF + 2.0, t, y6 + SLOT_Y[0] + 3.0), _fp(TOWER_C, nn, HEAD_HALF + 2.0, t, y6 + SLOT_Y[1] - 4.0), 18.0, 2.4, WARM))
	# court standards
	for x in STANDARDS_X:
		for d in STANDARDS_D:
			r.append(Paint.point(Vector3(x, yd + STANDARD_H - 2.0, -d), 16.0, 1.4, WARM))
	# gatehouse guard slots (east face)
	for d in GUARD_D:
		r.append(Paint.segment(Vector3(GH_BODY_X[1] + 1.5, yd + GUARD_Y[0] + 4.0, -d), Vector3(GH_BODY_X[1] + 1.5, yd + GUARD_Y[1] - 4.0, -d), 30.0, 2.2, WARM))
	# customs: the door (west face) and one strip (south face)
	r.append(Paint.segment(Vector3(CUST_CORE[0] - 4.5, yd + 4.0, -(CUST_DOOR_D - 2.5)), Vector3(CUST_CORE[0] - 4.5, yd + 4.0, -(CUST_DOOR_D + 2.5)), 26.0, 2.0, WARM))
	r.append(Paint.segment(Vector3(CUST_LIT_X, yd + 26.0, -(CUST_CORE[2] - 1.0)), Vector3(CUST_LIT_X, yd + 58.0, -(CUST_CORE[2] - 1.0)), 16.0, 1.5, WARM))
	return r


## The shaders read `cur`, the sources near the solid being built (set by _near()).
func sh_wall(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(wall_col(p, n), 1.0, cur, p, n)


## The steps: as wall, plus the door's light down the flight on treads AND risers (no facing
## term: painted so the way up reads from the pad), strongest at the top, fading down.
func sh_step(p: Vector3, n: Vector3) -> Color:
	var c0 := Paint.shade(wall_col(p, n), 1.0, cur, p, n)
	var w := Paint.warm([flight_src], p, Vector3.ZERO)
	var l := c0.srgb_to_linear()
	var g := 0.35 if n.y < 0.5 else 0.6
	return Color(minf(l.r + w.r * g, 1.0), minf(l.g + w.g * g, 1.0), minf(l.b + w.b * g, 1.0)).linear_to_srgb()


func sh_pier(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(pier_col(p, n), 1.0, cur, p, n)


func sh_recess(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(recess_col(p, n), 1.0, cur, p, n)


func sh_glass(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(glass_col(p, n), 1.0, cur, p, n)


## Light stone: paving lines and markings (their tops lighter than the deck, sides as edges).
func sh_pave(p: Vector3, n: Vector3) -> Color:
	var base: Color = PAVE if n.y > 0.5 else edge_col(p, n)
	return Paint.shade(base, 1.0, cur, p, n)


func sh_slab(p: Vector3, n: Vector3) -> Color:   ## the raised gate slab: near black
	return Paint.shade(Plan.DEEP.lerp(Plan.GLASS, 0.5), 1.0, cur, p, n)


# -------------------------------------------------------------------------------------------
# geometry helpers (closed solids; faces near a source are cut in cells so the light shows)

## The sources that can reach the box lo..hi (world corners) become `cur` (the shaders read only
## those); true if there is any.
func _near(lo: Vector3, hi: Vector3) -> bool:
	cur = []
	for s in srcs:
		var q := Vector3(clampf(s.mid.x, lo.x, hi.x), clampf(s.mid.y, lo.y, hi.y), clampf(s.mid.z, lo.z, hi.z))
		if (q - s.mid).length_squared() < s.reach2:
			cur.append(s)
	return not cur.is_empty()


## A quad a-b-c-d (a-b the bottom edge, d-c the top) cut into cells of about `cell` m.
func _gq(a: Vector3, bb: Vector3, cc: Vector3, dd: Vector3, n: Vector3, sh, cell: float) -> void:
	var nu := maxi(1, int(ceil(maxf(a.distance_to(bb), dd.distance_to(cc)) / cell)))
	var nv := maxi(1, int(ceil(maxf(a.distance_to(dd), bb.distance_to(cc)) / cell)))
	for j in nv:
		var v0 := float(j) / nv
		var v1 := float(j + 1) / nv
		var l0 := a.lerp(dd, v0)
		var r0 := bb.lerp(cc, v0)
		var l1 := a.lerp(dd, v1)
		var r1 := bb.lerp(cc, v1)
		for i in nu:
			var u0 := float(i) / nu
			var u1 := float(i + 1) / nu
			b.quad(l0.lerp(r0, u0), l0.lerp(r0, u1), l1.lerp(r1, u1), l1.lerp(r1, u0), sh, n)


## Closed box x0..x1, y0..y1, d0..d1 (plan), every face shaded by sh, cut in cells near light.
func sbox(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh: Callable, cell := 3.0) -> void:
	var z0 := -d0
	var z1 := -d1
	var cl := cell if _near(Vector3(x0, y0, z1), Vector3(x1, y1, z0)) else FAR_CELL
	_gq(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Kit.N_NORTH, sh, cl)
	_gq(Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), Kit.N_SOUTH, sh, cl)
	_gq(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Kit.N_EAST, sh, cl)
	_gq(Vector3(x0, y0, z1), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x0, y1, z1), Kit.N_WEST, sh, cl)
	_gq(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Kit.N_UP, sh, cl)
	_gq(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x0, y0, z0), Kit.N_DOWN, sh, cl)


func srbox(r: Array, y0: float, y1: float, sh: Callable, cell := 3.0) -> void:
	sbox(r[0], r[1], y0, y1, r[2], r[3], sh, cell)


## A closed tapered block from plan rect r0 [x0, x1, d0, d1] at y0 to r1 at y1 (battered faces).
func tbox(r0: Array, r1: Array, y0: float, y1: float, sh: Callable, cell := 3.0) -> void:
	var lo := [Vector2(r0[0], r0[2]), Vector2(r0[1], r0[2]), Vector2(r0[1], r0[3]), Vector2(r0[0], r0[3])]
	var hi := [Vector2(r1[0], r1[2]), Vector2(r1[1], r1[2]), Vector2(r1[1], r1[3]), Vector2(r1[0], r1[3])]
	var mid := Vector2((r0[0] + r0[1]) * 0.5, (r0[2] + r0[3]) * 0.5)
	var near := _near(Vector3(minf(r0[0], r1[0]), y0, -maxf(r0[3], r1[3])), Vector3(maxf(r0[1], r1[1]), y1, -minf(r0[2], r1[2])))
	var cl := cell if near else FAR_CELL
	for i in 4:
		var j := (i + 1) % 4
		var a := Vector3(lo[i].x, y0, -lo[i].y)
		var bb := Vector3(lo[j].x, y0, -lo[j].y)
		var cc := Vector3(hi[j].x, y1, -hi[j].y)
		var dd := Vector3(hi[i].x, y1, -hi[i].y)
		var n: Vector3 = Builder.newell(PackedVector3Array([a, bb, cc, dd])).normalized()
		var o: Vector2 = (lo[i] + lo[j]) * 0.5 - mid
		if Vector2(n.x, -n.z).dot(o) < 0.0:
			n = -n
		_gq(a, bb, cc, dd, n, sh, cl)
	_gq(Vector3(hi[0].x, y1, -hi[0].y), Vector3(hi[1].x, y1, -hi[1].y), Vector3(hi[2].x, y1, -hi[2].y), Vector3(hi[3].x, y1, -hi[3].y), Kit.N_UP, sh, cl)
	_gq(Vector3(lo[0].x, y0, -lo[0].y), Vector3(lo[1].x, y0, -lo[1].y), Vector3(lo[2].x, y0, -lo[2].y), Vector3(lo[3].x, y0, -lo[3].y), Kit.N_DOWN, sh, cl)


## A point on a block's face: centre cxd (plan), outward normal nn, `o` out from the centre,
## `t` along the face (to the right seen from outside), height yy.
static func _fp(cxd: Vector2, nn: Vector3, o: float, t: float, yy: float) -> Vector3:
	var tt := Vector3.UP.cross(nn)
	return Vector3(cxd.x, yy, -cxd.y) + nn * o + tt * t


## A box in a face frame: t0..t1 along, o0..o1 out (see _fp).
func fbox(cxd: Vector2, nn: Vector3, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, sh: Callable, cell := 3.0) -> void:
	var p := _fp(cxd, nn, o0, t0, 0.0)
	var q := _fp(cxd, nn, o1, t1, 0.0)
	sbox(minf(p.x, q.x), maxf(p.x, q.x), y0, y1, minf(-p.z, -q.z), maxf(-p.z, -q.z), sh, cell)


## Lit glass: a glowing pane (bottom-centre p on the face, outward nn), brighter at the bottom,
## a few thin bars, and a warm rim fading out over m round it.
func _win(p: Vector3, nn: Vector3, w: float, h: float, col: Color, inten: float, rows: int, cols := 1, m := 1.5) -> void:
	var tt := Vector3.UP.cross(nn)
	var up := Vector3(0, h, 0)
	var bl := p - tt * w * 0.5 + nn * 0.1
	var br := p + tt * w * 0.5 + nn * 0.1
	b.view_origin = p + up * 0.5 + nn * 1000.0
	b.window(bl, br, br + up, bl + up, {
		"color": col, "cols": cols, "rows": rows, "bar": 0.2 / maxf(maxf(h, w), 1.0),
		"intensity": inten, "bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.25, "fog": 0.0})
	var warm := Color(WARM.r, WARM.g, WARM.b, 0.45)
	var clear := Color(WARM.r, WARM.g, WARM.b, 0.0)
	var oo := nn * 0.07
	var inner := [bl - nn * 0.03, br - nn * 0.03, br + up - nn * 0.03, bl + up - nn * 0.03]
	var outer := [p - tt * (w * 0.5 + m) + oo + Vector3(0, -m * 1.6, 0), p + tt * (w * 0.5 + m) + oo + Vector3(0, -m * 1.6, 0),
		p + tt * (w * 0.5 + m) + oo + up + Vector3(0, m * 0.8, 0), p - tt * (w * 0.5 + m) + oo + up + Vector3(0, m * 0.8, 0)]
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)


## Dark glass: an unlit strip (bottom-centre p on the face, outward nn).
func _dark(p: Vector3, nn: Vector3, w: float, h: float) -> void:
	var tt := Vector3.UP.cross(nn)
	var up := Vector3(0, h, 0)
	var bl := p - tt * w * 0.5 + nn * 0.05
	var br := p + tt * w * 0.5 + nn * 0.05
	_near(bl.min(br), (br + up).max(bl + up))
	_gq(bl, br, br + up, bl + up, nn, Callable(self, "sh_glass"), 3.0 if not cur.is_empty() else FAR_CELL)


## A soft additive halo facing nn (so a light reads from far away); crossed planes are not needed
## because each halo lies parallel to its own face.
func _halo(pos: Vector3, r: float, inten: float, nn: Vector3) -> void:
	if absf(nn.z) > 0.5:
		b.glow(pos, r, WARM, inten, 2.2, 0.6)
		return
	var col := WARM
	col.a = 1.0
	var cu0 := Color(inten, 1.0, 2.2, 0.6)
	var right := Vector3(0, 0, r)
	var up := Vector3(0, r, 0)
	var qa := pos - right - up
	var qb := pos + right - up
	var qc := pos + right + up
	var qd := pos - right + up
	for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		b.glowbuf.add_vertex(t[0], nn, col, t[3], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[1], nn, col, t[4], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[2], nn, col, t[5], Vector2.ZERO, cu0)


## Additive painted light on a floor that is not ours (the deck): rect [x0, x1, d0, d1].
func _floor_spill(r: Array, cell := 2.0, gain := 1.0) -> void:
	var nu := maxi(1, int(ceil((r[1] - r[0]) / cell)))
	var nv := maxi(1, int(ceil((r[3] - r[2]) / cell)))
	Paint.spill(b, Vector3(r[0], yd, -r[2]), Vector3(r[1] - r[0], 0, 0), Vector3(0, 0, -(r[3] - r[2])), nu, nv, Vector3.UP, srcs, 0.08, 1.0, gain)


## A solid low parapet along a plan segment (axis-aligned), PAR_T thick on the side `side`
## (+1 / -1: toward +x / +d of the line), from floor y0.
## Parapets stand PAR_IN inside the edge and their ends, so no face lies in the plane of the
## floor's edge face below them.
const PAR_IN := 0.03


func _parapet_x(x0: float, x1: float, d: float, side: float, y0: float) -> void:
	var da := d + PAR_IN if side > 0.0 else d - PAR_T - PAR_IN
	sbox(x0 + PAR_IN, x1 - PAR_IN, y0 - P.SINK, y0 + PAR_H, da, da + PAR_T, Callable(self, "sh_pier"), 1.5)


func _parapet_d(d0: float, d1: float, x: float, side: float, y0: float) -> void:
	var xa := x + PAR_IN if side > 0.0 else x - PAR_T - PAR_IN
	sbox(xa, xa + PAR_T, y0 - P.SINK, y0 + PAR_H, d0 + PAR_IN, d1 - PAR_IN, Callable(self, "sh_pier"), 1.5)


# -------------------------------------------------------------------------------------------
# 12  the keep: battered core, corner buttresses, broad piers, a few dark slits, the roof

func _keep() -> void:
	var s := P.SINK
	var y4 := P.layer_y(P.L4)
	var wl := Callable(self, "sh_wall")
	var pr := Callable(self, "sh_pier")
	var bt := P.HQ_BATTER
	var rate := bt / (y4 - (yd - s))          # inset per metre of height
	var top := [CORE[0] + bt, CORE[1] - bt, CORE[2] + bt, CORE[3] - bt]
	tbox(CORE, top, yd - s, y4, wl, 4.0)
	# the corner buttresses: two battered tiers, outer faces only, dying into the wall below the roof
	var k: Array = P.HQ_KEEP
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var xo: float = k[0] if sx < 0.0 else k[1]
			var dout: float = k[2] if sd < 0.0 else k[3]
			var xi: float = xo - sx * BUTT
			var di: float = dout - sd * BUTT
			var ya := yd - s
			var inset := 0.0
			for i in BUTT_Y.size():
				var yb: float = yd + BUTT_Y[i]
				var in0 := inset + (BUTT_STEP if i > 0 else 0.0)
				var in1 := in0 + rate * (yb - ya)
				var r0 := _rect(xo - sx * in0, xi, dout - sd * in0, di)
				var r1 := _rect(xo - sx * in1, xi, dout - sd * in1, di)
				tbox(r0, r1, ya, yb, pr, 4.0)
				inset = in1
				ya = yb - s
	# broad piers on the east, west and north faces (the north pair clear of the HQ trunk at x 380)
	var yt := yd + SIDE_PIER_TOP
	var sh_t := rate * (yt - (yd - s))
	var hw := SIDE_PIER_W * 0.5
	for d in [210.0, 250.0]:
		tbox([CORE[1] - 1.0, CORE[1] + SIDE_PIER_PROUD, d - hw, d + hw], [CORE[1] - 1.0 - sh_t, CORE[1] + SIDE_PIER_PROUD - sh_t, d - hw, d + hw], yd - s, yt, pr)
		tbox([CORE[0] - SIDE_PIER_PROUD, CORE[0] + 1.0, d - hw, d + hw], [CORE[0] - SIDE_PIER_PROUD + sh_t, CORE[0] + 1.0 + sh_t, d - hw, d + hw], yd - s, yt, pr)
	for x in [345.0, 415.0]:
		tbox([x - hw, x + hw, CORE[3] - 1.0, CORE[3] + SIDE_PIER_PROUD], [x - hw, x + hw, CORE[3] - 1.0 - sh_t, CORE[3] + SIDE_PIER_PROUD - sh_t], yd - s, yt, pr)
	# a few tall dark slits on the battered east and west faces, between the broad piers
	for e in [[1.0, CORE[1]], [-1.0, CORE[0]]]:
		var sgn: float = e[0]
		var x_at := func(yy: float) -> float: return float(e[1]) - sgn * rate * (yy - (yd - s)) + sgn * 0.06
		for d in [224.0, 236.0]:
			var y0 := yd + 46.0
			var y1 := yd + 128.0
			var a := Vector3(x_at.call(y0), y0, -(d - 1.4))
			var bb := Vector3(x_at.call(y0), y0, -(d + 1.4))
			var cc := Vector3(x_at.call(y1), y1, -(d + 1.4))
			var dd := Vector3(x_at.call(y1), y1, -(d - 1.4))
			cur = []
			b.quad(a, bb, cc, dd, Callable(self, "sh_glass"), Vector3(sgn, rate, 0.0).normalized())
	# the roof terrace: a solid parapet round the core's top edge, the speeder pad marking
	var t: Array = top
	_parapet_x(t[0], t[1], t[2], 1.0, y4)
	_parapet_x(t[0], t[1], t[3], -1.0, y4)
	_parapet_d(t[2], t[3], t[0], 1.0, y4)
	_parapet_d(t[2], t[3], t[1], -1.0, y4)
	var pv := Callable(self, "sh_pave")
	var lw := 0.8
	var m := [365.0, 395.0, 172.0, 192.0]   # 30 x 20 m, clear of the tower (d 200) and the parapet
	sbox(m[0], m[1], y4 - s, y4 + 0.08, m[2], m[2] + lw, pv, 6.0)
	sbox(m[0], m[1], y4 - s, y4 + 0.08, m[3] - lw, m[3], pv, 6.0)
	sbox(m[0], m[0] + lw, y4 - s, y4 + 0.08, m[2] + 0.2, m[3] - 0.2, pv, 6.0)
	sbox(m[1] - lw, m[1], y4 - s, y4 + 0.08, m[2] + 0.2, m[3] - 0.2, pv, 6.0)
	sbox(PX - 8.0, PX + 8.0, y4 - s, y4 + 0.08, 181.6, 182.4, pv, 6.0)
	sbox(PX - 0.4, PX + 0.4, y4 - s, y4 + 0.07, 176.0, 188.0, pv, 6.0)


static func _rect(xa: float, xb: float, da: float, db: float) -> Array:
	return [minf(xa, xb), maxf(xa, xb), minf(da, db), maxf(da, db)]


# -------------------------------------------------------------------------------------------
# 12  the portal: nested stepped reveals, door, glass column, terrace and one flight, pylons

func _portal() -> void:
	var s := P.SINK
	var wl := Callable(self, "sh_wall")
	var pr := Callable(self, "sh_pier")
	var rc := Callable(self, "sh_recess")
	var fx0: float = FRONT_X[0]
	var fx1: float = FRONT_X[1]
	# the nested frames, outer (lowest) to inner (tallest)
	# (each deeper layer 0.6 m narrower outside, so no two layers share a side plane)
	for i in REV_HW.size():
		var d0: float = REV_D[i] - (s if i > 0 else 0.0)
		var d1: float = REV_D[i + 1] + 0.5
		var hw: float = REV_HW[i]
		var ft: float = yd + FRAME_TOP[i]
		var sh: Callable = pr if i % 2 == 0 else wl
		var xa := fx0 + 0.6 * i
		var xb := fx1 - 0.6 * i
		sbox(xa, PX - hw, yd - s, ft, d0, d1, sh, 2.5)
		sbox(PX + hw, xb, yd - s, ft, d0, d1, sh, 2.5)
		sbox(PX - hw - s, PX + hw + s, yd + REV_TOP[i], ft, d0, d1, sh, 2.5)
	# the back wall of the innermost reveal, run into the battered keep face
	sbox(fx0 + 2.4, fx1 - 2.4, yd - s, yd + FRAME_TOP[3] - 0.5, REV_D[4], REV_D[4] + 16.0, rc, 2.0)
	# the door and the tall column of glass above it, on the back wall
	var nn: Vector3 = NN[0]
	var zf := -REV_D[4]
	_win(Vector3(PX, yd + LAND_H, zf), nn, DOOR.x, DOOR.y, HOT, 1.0, 1, 2, 1.2)
	var gh: float = GLASS_COL[2] - GLASS_COL[1]
	_win(Vector3(PX, yd + GLASS_COL[1], zf), nn, GLASS_COL[0], gh, Plan.LIT, 0.7, int(round(gh / 6.0)), 2, 2.5)
	# the terrace in front of the door at LAND_H, the flight up to it, the parapets
	var yl := yd + LAND_H
	var tx0: float = TERRACE[0]
	var tx1: float = TERRACE[1]
	var fl: Array = FLIGHT
	sbox(tx0, tx1, yd - s, yl, fl[3], REV_D[4] + 0.5, wl, 2.0)
	sbox(tx0, fl[0], yd - s, yl, fl[2], fl[3] + 0.5, wl, 2.0)
	sbox(fl[1], tx1, yd - s, yl, fl[2], fl[3] + 0.5, wl, 2.0)
	var n_steps := 15
	var run: float = (fl[3] - fl[2]) / n_steps
	# each step runs only 0.5 m under the next, so its tread is its own cells (the light shows)
	for i in n_steps - 1:
		var top := yd + LAND_H * float(i + 1) / n_steps
		var d_back: float = fl[3] + 0.5 if i == n_steps - 2 else fl[2] + run * (i + 1) + 0.5
		sbox(fl[0] - 0.5, fl[1] + 0.5, yd - s, top, fl[2] + run * i, d_back, Callable(self, "sh_step"), 1.0)
	# parapets: round each side block's open edges and up the terrace sides to the frontispiece
	_parapet_x(tx0, fl[0], fl[2], 1.0, yl)
	_parapet_x(fl[1], tx1, fl[2], 1.0, yl)
	_parapet_d(fl[2], fl[3] + 1.0, fl[0], -1.0, yl)
	_parapet_d(fl[2], fl[3] + 1.0, fl[1], 1.0, yl)
	_parapet_d(fl[2], REV_D[0] + 0.5, tx0, 1.0, yl)
	_parapet_d(fl[2], REV_D[0] + 0.5, tx1, -1.0, yl)
	# the two pylons flanking the flight's foot (they run into the side blocks), a stepped flat top,
	# one lamp set in each south face
	for px in PYLONS_X:
		var x0: float = px[0]
		var x1: float = px[1]
		var cx := (x0 + x1) * 0.5
		var pd0: float = PYLON_D[0]
		var pd1: float = PYLON_D[1]
		sbox(x0, x1, yd - s, yd + PYLON_H - 4.0, pd0, pd1, pr, 1.5)
		sbox(x0 + 1.2, x1 - 1.2, yd + PYLON_H - 4.0 - s, yd + PYLON_H, pd0 + 1.2, pd1 - 1.2, pr, 1.5)
		var la: float = PYLON_LAMP[0]
		var lb: float = PYLON_LAMP[1]
		sbox(cx - 2.6, cx + 2.6, yd + lb, yd + lb + 0.8, pd0 - 1.6, pd0 + s, pr, 1.0)    # a hood over it
		lit_box(cx - 1.6, cx + 1.6, yd + la, yd + lb, pd0 - 1.0, pd0 + 0.5)
		_halo(Vector3(cx, yd + (la + lb) * 0.5, -(pd0 - 1.6)), 4.5, 0.45, NN[0])
	# the warm light the portal throws onto the court floor in front of it
	_floor_spill([FRONT_X[0] - 10.0, FRONT_X[1] + 10.0, 66.0, fl[2]], 2.0, 0.8)


# -------------------------------------------------------------------------------------------
# 12  the tower: fluted shaft with corner piers, three window channels per face, five lit runs

func _tower() -> void:
	var s := P.SINK
	var y4 := P.layer_y(P.L4)
	var y6 := P.layer_y(P.L6)
	var c2 := TOWER_C
	var wl := Callable(self, "sh_wall")
	var pr := Callable(self, "sh_pier")
	var fl := Callable(self, "sh_pier")
	var hc := TOWER_CORE
	sbox(c2.x - hc, c2.x + hc, y4 - s, y6 + 2.0, c2.y - hc, c2.y + hc, wl, 3.0)
	# corner piers (9 m) and the ribs on each face
	var tw: float = 30.0
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var xa: float = c2.x + sx * tw
			var xb: float = c2.x + sx * (tw - 9.0)
			var da: float = c2.y + sd * tw
			var db: float = c2.y + sd * (tw - 9.0)
			sbox(minf(xa, xb), maxf(xa, xb), y4 - s, y6 + 2.0, minf(da, db), maxf(da, db), pr, 3.0)
	for f in 4:
		var nn: Vector3 = NN[f]
		for t in RIBS:
			fbox(c2, nn, t - 1.5, t + 1.5, hc - s, hc + 1.6, y4 - s, y6 + 2.0, fl, 3.0)
		for t in STRIPS_T:
			var lit: Array = []
			for e in TOWER_LIT:
				if int(e[0]) == f and absf(float(e[1]) - t) < 0.01:
					lit = e
			var ya: float = STRIP_Y[0]
			var yb: float = STRIP_Y[1]
			if lit.is_empty():
				_dark(_fp(c2, nn, hc, t, ya), nn, 2.2, yb - ya)
				continue
			var l0: float = lit[2]
			var l1: float = lit[3]
			if l0 > ya + 0.5:
				_dark(_fp(c2, nn, hc, t, ya), nn, 2.2, l0 - ya)
			_win(_fp(c2, nn, hc, t, l0), nn, 2.2, l1 - l0, Plan.LIT, 0.9, int(round((l1 - l0) / 4.2)), 1, 1.4)
			if l1 < yb - 0.5:
				_dark(_fp(c2, nn, hc, t, l1), nn, 2.2, yb - l1)


# -------------------------------------------------------------------------------------------
# 12  the control head on stepped corbels, its slots, the flat stepped cap and beacon block

func _head() -> void:
	var s := P.SINK
	var y6 := P.layer_y(P.L6)
	var y7 := P.layer_y(P.L7)
	var c2 := TOWER_C
	var wl := Callable(self, "sh_wall")
	var pr := Callable(self, "sh_pier")
	var h: float = HEAD_HALF
	var hh: float = P.HQ_HEAD_H
	# corbels: the four corner piers flare out in two big steps, and one broad corbel under the
	# middle of each face; a lower tier under the head takes them all
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			for st in [[34.0, y6 - 40.0], [42.0, y6 - 22.0]]:
				var o: float = st[0]
				var xa: float = c2.x + sx * 21.5
				var xb: float = c2.x + sx * o
				var da: float = c2.y + sd * 21.5
				var db: float = c2.y + sd * o
				sbox(minf(xa, xb), maxf(xa, xb), st[1], y6 - 9.0, minf(da, db), maxf(da, db), pr, 3.0)
	for f in 4:
		var nn: Vector3 = NN[f]
		fbox(c2, nn, CORBEL_T[0], CORBEL_T[1], 25.0, 35.0, y6 - 34.0, y6 - 9.0, pr, 3.0)
	sbox(c2.x - 43.0, c2.x + 43.0, y6 - 10.0, y6 + s, c2.y - 43.0, c2.y + 43.0, pr, 3.0)
	# the head itself
	sbox(c2.x - h, c2.x + h, y6, y6 + hh, c2.y - h, c2.y + h, wl, 2.5)
	c = c2
	corner_edges(h, h, y6, y6 + hh)
	c = Vector2.ZERO
	# the slots: three or four per face in a loose group, glow on the stone round them
	for f in 4:
		var nn: Vector3 = NN[f]
		for t in HEAD_SLOTS[f]:
			var p := _fp(c2, nn, h, t, y6 + SLOT_Y[0])
			var sh_h: float = SLOT_Y[1] - SLOT_Y[0]
			_win(p, nn, SLOT_W, sh_h, HOT if int(t) % 2 == 0 else Plan.LIT, 1.0, 6, 1, 2.6)
			_halo(_fp(c2, nn, h + 4.0, t, y6 + SLOT_Y[0] + sh_h * 0.45), 13.0, 0.45, nn)
	# the flat stepped cap and the short blunt beacon block
	sbox(c2.x - 44.0, c2.x + 44.0, y6 + hh - s, y6 + hh + 6.0, c2.y - 44.0, c2.y + 44.0, pr, 4.0)
	sbox(c2.x - 34.0, c2.x + 34.0, y6 + hh + 6.0 - s, y7 - 10.0, c2.y - 34.0, c2.y + 34.0, wl, 4.0)
	sbox(c2.x - 24.0, c2.x + 24.0, y7 - 10.0 - s, y7, c2.y - 24.0, c2.y + 24.0, pr, 4.0)
	sbox(c2.x - 10.0, c2.x + 10.0, y7 - s, y7 + 12.0, c2.y - 10.0, c2.y + 10.0, wl, 4.0)


# -------------------------------------------------------------------------------------------
# 11  the gate court: paving lines to the portal, lamp standards

func _court() -> void:
	var s := P.SINK
	var pv := Callable(self, "sh_pave")
	# (each family of lines at its own small height, so no two tops share a plane where they cross)
	var yt := yd + LINE_H
	# the processional way: two lines on the portal axis, closed at the south end
	for x in WAY_X:
		sbox(x - LINE_W * 0.5, x + LINE_W * 0.5, yd - s, yt, WAY_D[0], WAY_D[1], pv, 3.0)
	sbox(WAY_X[0] - LINE_W * 0.5, WAY_X[1] + LINE_W * 0.5, yd - s, yt, WAY_D[0], WAY_D[0] + LINE_W, pv, 3.0)
	# from the gate (through the passage to the deck's edge) and from the pad, to the way
	var w2 := 0.7
	for d in GATE_LINES_D:
		sbox(WAY_X[1], P.X1 - 0.5, yd - s, yd + 0.10, d - w2 * 0.5, d + w2 * 0.5, pv, 3.0)
	for d in PAD_LINES_D:
		sbox(WAY_X[1], P.PAD_C.x - P.PAD_R + 0.5, yd - s, yd + 0.10, d - w2 * 0.5, d + w2 * 0.5, pv, 3.0)
	# a border inset round the court, open at the portal terrace and at the gate
	var gc: Array = P.GATE_COURT
	var bx0: float = gc[0] + 3.0
	var bx1: float = gc[1] - 2.0
	var bd0: float = gc[2] + 3.0
	var bd1: float = gc[3] - 3.0
	var yb := yd + 0.09
	sbox(bx0, bx1, yd - s, yb, bd0, bd0 + w2, pv, 3.0)
	sbox(bx0, TERRACE[0] - 3.0, yd - s, yb, bd1 - w2, bd1, pv, 3.0)
	sbox(TERRACE[1] + 3.0, bx1, yd - s, yb, bd1 - w2, bd1, pv, 3.0)
	sbox(bx0, bx0 + w2, yd - s, yb, bd0 + 0.2, bd1 - 0.2, pv, 3.0)
	sbox(bx1 - w2, bx1, yd - s, yb, bd0 + 0.2, GH_LAYERS[0][2] - 2.0, pv, 3.0)
	sbox(bx1 - w2, bx1, yd - s, yb, GH_LAYERS[0][3] + 2.0, bd1 - 0.2, pv, 3.0)
	# a sparse large grid in the open quarters: north-south lines, and two east-west lines that
	# stop at the processional way
	var w3 := 0.45
	for x in [320.0, 440.0, 505.0]:
		sbox(x - w3 * 0.5, x + w3 * 0.5, yd - s, yd + 0.05, bd0 + 0.5, bd1 - 0.5, pv, 3.0)
	for d in [-45.0, 80.0]:
		sbox(bx0 + 0.5, WAY_X[0] - LINE_W * 0.5 + 0.2, yd - s, yd + 0.06, d - w3 * 0.5, d + w3 * 0.5, pv, 3.0)
		sbox(WAY_X[1] + LINE_W * 0.5 - 0.2, bx1 - 0.5, yd - s, yd + 0.06, d - w3 * 0.5, d + w3 * 0.5, pv, 3.0)
	# six lamp standards in two rows leading to the portal (the family of MERIDIAN's lantern)
	for x in STANDARDS_X:
		for d in STANDARDS_D:
			_standard(x, d)


func _standard(x: float, d: float) -> void:
	var s := P.SINK
	var pr := Callable(self, "sh_pier")
	var h := STANDARD_H
	sbox(x - 1.6, x + 1.6, yd - s, yd + 1.2, d - 1.6, d + 1.6, pr, 1.0)
	sbox(x - 1.1, x + 1.1, yd + 1.2 - s * 0.1, yd + 2.6, d - 1.1, d + 1.1, pr, 1.0)
	sbox(x - 0.6, x + 0.6, yd + 2.6 - s * 0.1, yd + h - 3.4, d - 0.6, d + 0.6, pr, 1.0)
	sbox(x - 1.1, x + 1.1, yd + h - 3.4, yd + h - 2.9, d - 1.1, d + 1.1, pr, 1.0)
	lit_box(x - 0.8, x + 0.8, yd + h - 2.9, yd + h - 1.0, d - 0.8, d + 0.8)
	sbox(x - 1.3, x + 1.3, yd + h - 1.0, yd + h - 0.4, d - 1.3, d + 1.3, pr, 1.0)
	sbox(x - 0.5, x + 0.5, yd + h - 0.4 - s * 0.1, yd + h + 0.6, d - 0.5, d + 0.5, pr, 1.0)
	b.glow(Vector3(x, yd + h - 2.0, -d), 2.6, WARM, 0.45, 2.2, 0.6)
	_floor_spill([x - 9.0, x + 9.0, d - 9.0, d + 9.0], 1.5, 0.35)


# -------------------------------------------------------------------------------------------
# 11  the visitor pad: a low octagon, a painted ring and cross, four low lamp blocks

func _pad() -> void:
	var s := P.SINK
	var r := P.PAD_R
	var yp := yd + P.PAD_H
	c = P.PAD_C
	_near(Vector3(c.x - r - 3.0, yd - 2.0, -(c.y + r + 3.0)), Vector3(c.x + r + 3.0, yd + 2.0, -(c.y - r - 3.0)))
	prism(chamfered(r, r * (2.0 - sqrt(2.0))), yd - s, yp, Callable(self, "sh_wall"))
	# a fine marking: a thin octagonal ring (eight trapezoids, apothems 14.5 .. 15) and a cross of
	# four short strokes that stop well short of the centre (the speeder parks there)
	var k := 1.0 / cos(PI / 8.0)
	for i in 8:
		var a0 := PI / 8.0 + i * PI / 4.0
		var a1 := a0 + PI / 4.0
		_mark([Vector2(cos(a0), sin(a0)) * 14.5 * k, Vector2(cos(a0), sin(a0)) * 15.0 * k,
			Vector2(cos(a1), sin(a1)) * 15.0 * k, Vector2(cos(a1), sin(a1)) * 14.5 * k], yp - 0.1, yp + 0.04)
	var hw := 0.3
	for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var side := Vector2(-dir.y, dir.x) * hw
		var p0: Vector2 = dir * 8.5
		var p1: Vector2 = dir * 12.5
		_mark([p0 - side, p1 - side, p1 + side, p0 + side], yp - 0.1, yp + 0.04)
	c = Vector2.ZERO
	# four low plain lamp blocks off the diagonal faces (their light on their own faces only)
	var o := (r + 2.2) / sqrt(2.0)
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var x: float = P.PAD_C.x + sx * o
			var d: float = P.PAD_C.y + sd * o
			box(x - 1.1, x + 1.1, yd - s, yd + 0.5, d - 1.1, d + 1.1, pier_sh)
			lit_box(x - 0.8, x + 0.8, yd + 0.5, yd + 1.1, d - 0.8, d + 0.8)
			box(x - 1.0, x + 1.0, yd + 1.1, yd + 1.35, d - 1.0, d + 1.0, pier_sh)


## A marking in light stone: a closed prism over plan points round `c`, its top in PAVE.
func _mark(pts: Array, y0: float, y1: float) -> void:
	var pv := Callable(self, "sh_pave")
	prism(pts, y0, y1, pv, false, true)
	var ring := PackedVector3Array()
	for p in pts:
		ring.append(Vector3(p.x + c.x, y1, -(p.y + c.y)))
	b.poly(ring, pv, Kit.N_UP)


# -------------------------------------------------------------------------------------------
# 11  the gatehouse: two giant pylons, a stepped reveal to the court, a heavy lintel, the raised
#     gate slab, two lit guard slots facing the bridge, a flat stepped top

func _gatehouse() -> void:
	var s := P.SINK
	var gh: Array = P.GATEHOUSE
	var g0: float = P.GATE_D[0]
	var g1: float = P.GATE_D[1]
	var wl := Callable(self, "sh_wall")
	var pr := Callable(self, "sh_pier")
	var top := yd + P.GATEHOUSE_H
	# the court face: two reveal layers, each a U round the gate
	for L in GH_LAYERS:
		var x0: float = L[0]
		var x1: float = L[1]
		sbox(x0, x1, yd - s, yd + L[5], gh[2] + 0.5, L[2], pr, 3.0)
		sbox(x0, x1, yd - s, yd + L[5], L[3], gh[3] - 0.5, pr, 3.0)
		sbox(x0, x1, yd + L[4], yd + L[5], L[2] - s, L[3] + s, pr, 3.0)
	# the body: the two pylons, proud of the wall's outer face and hanging below the deck there
	var bx0: float = GH_BODY_X[0]
	var bx1: float = GH_BODY_X[1]
	var yb := yd - GH_BELOW
	sbox(bx0, bx1, yb, top, gh[2], g0, wl, 3.0)
	sbox(bx0, bx1, yb, top, g1, gh[3], wl, 3.0)
	sbox(bx0, bx1, yd + P.GATE_H, top, g0 - s, g1 + s, wl, 3.0)
	# the outer jambs: the bridge's parapets run into them
	sbox(P.X1 - 1.0, bx1, yb, yd + P.GATE_H + s, g0 - s, g0 + PAR_T + 0.2, wl, 3.0)
	sbox(P.X1 - 1.0, bx1, yb, yd + P.GATE_H + s, g1 - PAR_T - 0.2, g1 + s, wl, 3.0)
	# a heavy brow over the gate on the bridge side
	sbox(bx1 - s, bx1 + 4.0, yd + P.GATE_H - 0.4, yd + P.GATE_H + 12.0, g0 - 8.0, g1 + 8.0, pr, 3.0)
	# heavy flat lintel block on the court face, over the outer reveal
	sbox(529.0, GH_LAYERS[0][0] + 1.0, yd + GH_LAYERS[0][4] - 0.5, yd + 60.0, GH_LAYERS[0][2] - 6.0, GH_LAYERS[0][3] + 6.0, pr, 3.0)
	# the raised gate slab: its lower edge shows at the top of the opening
	sbox(562.0, 566.0, yd + P.GATE_H - 6.0, yd + P.GATE_H + s, g0 - s, g1 + s, Callable(self, "sh_slab"), 3.0)
	# the flat stepped top: a lower setback tier on the body
	sbox(bx0 + 6.0, bx1 - 6.0, top - s, top + 6.0, gh[2] + 6.0, gh[3] - 6.0, pr, 3.0)
	# east face: broad piers framing each guard slot, the slots themselves
	var nn: Vector3 = NN[1]
	for d in GUARD_D:
		for off in [-12.0, 12.0]:
			var pd: float = d + off
			sbox(bx1 - s, bx1 + 2.0, yb, top - 4.0, pd - 3.0, pd + 3.0, pr, 2.0)
		_win(Vector3(bx1, yd + GUARD_Y[0], -d), nn, 2.4, GUARD_Y[1] - GUARD_Y[0], Plan.LIT, 1.0, 9, 1, 1.8)
		_halo(Vector3(bx1 + 3.0, yd + (GUARD_Y[0] + GUARD_Y[1]) * 0.5, -d), 9.0, 0.22, nn)
	c = Vector2((bx0 + bx1) * 0.5, (gh[2] + gh[3]) * 0.5)
	corner_edges((bx1 - bx0) * 0.5, (gh[3] - gh[2]) * 0.5, yd, top)
	c = Vector2.ZERO


# -------------------------------------------------------------------------------------------
# 11  the gate bridge stub: slab, parapets both sides joined to the gatehouse, end wall, piers

func _bridge() -> void:
	var s := P.SINK
	var g0: float = P.GATE_D[0]
	var g1: float = P.GATE_D[1]
	var x1 := P.gate_bridge_x1()
	var wl := Callable(self, "sh_wall")
	var pr := Callable(self, "sh_pier")
	var yu := yd - P.GATE_BRIDGE_T
	sbox(P.X1, x1, yu, yd, g0, g1, wl, 3.0)
	_parapet_x(GH_BODY_X[1] - 0.5, x1 - 1.5, g0, 1.0, yd)
	_parapet_x(GH_BODY_X[1] - 0.5, x1 - 1.5, g1, -1.0, yd)
	sbox(x1 - 2.0, x1 + 1.0, yu - 1.0, yd + 4.0, g0 - 0.5, g1 + 0.5, pr, 3.0)   # the plain end wall
	for x in P.link_pier_xs(x1):
		tbox([x - 16.0, x + 16.0, g0 - 14.0, g1 + 14.0], [x - 7.0, x + 7.0, g0 + 1.0, g1 - 1.0], P.ground_y(), yu - 4.0 + s, pr)
		sbox(x - 9.0, x + 9.0, yu - 4.0, yu + s, g0 - 1.0, g1 + 1.0, pr, 3.0)


# -------------------------------------------------------------------------------------------
# 13  the customs house: a plain block with a pier rhythm, a canopy over its west door

func _customs() -> void:
	var s := P.SINK
	var cc: Array = CUST_CORE
	var wl := Callable(self, "sh_wall")
	var pr := Callable(self, "sh_pier")
	var yt := yd + CUST_TOP
	sbox(cc[0], cc[1], yd - s, yt, cc[2], cc[3], wl, 3.0)
	sbox(cc[0] + 6.0, cc[1], yt - s, yd + P.CUSTOMS_H, cc[2] + 6.0, cc[3] - 6.0, pr, 3.0)
	var ph := yt - 2.0
	# piers on the south face (x) and the west face (d), the door bay left open
	for x in [487.0, 499.0, 511.0, 523.0, 535.0, 547.0, 559.0]:
		sbox(x - 1.5, x + 1.5, yd - s, ph, P.CUSTOMS[2], cc[2] + s, pr, 2.5)
	for d in [157.0, 169.0, 181.0, 209.0, 221.0, 233.0]:
		sbox(P.CUSTOMS[0], cc[0] + s, yd - s, ph, d - 1.5, d + 1.5, pr, 2.5)
	# window strips: dark, one lit on the south face
	for x in [505.0, 517.0, 541.0]:
		_dark(Vector3(x, yd + 20.0, -cc[2]), NN[0], 2.4, 44.0)
	_win(Vector3(CUST_LIT_X, yd + 20.0, -cc[2]), NN[0], 2.4, 44.0, Plan.LIT, 0.9, 10, 1, 1.6)
	for d in [175.0, 215.0]:
		_dark(Vector3(cc[0], yd + 20.0, -d), NN[3], 2.4, 44.0)
	for x in [505.0, 541.0]:
		_dark(Vector3(x, yd + 20.0, -cc[3]), NN[2], 2.4, 44.0)
	# the west door: a proud surround, the lit door, a flat canopy slab
	var dd := CUST_DOOR_D
	sbox(cc[0] - 3.5, cc[0] + s, yd - s, yd + 12.5, dd - 7.0, dd + 7.0, pr, 1.5)
	_win(Vector3(cc[0] - 3.5, yd, -dd), NN[3], 6.0, 8.0, HOT, 0.95, 1, 2, 1.0)
	sbox(cc[0] - 10.0, cc[0] + s, yd + 12.0, yd + 13.2, dd - 9.0, dd + 9.0, pr, 1.5)
	_floor_spill([cc[0] - 20.0, cc[0] - 3.5, dd - 14.0, dd + 14.0], 1.5, 0.8)
