extends "res://mailyard/kit.gd"
## TERRITORY tubes: the Tube Exchange building, every pneumatic trunk (plan trunks()) all the way into
## the faces it enters, its pylons and relay boxes, and the rail: rail head platforms with canopies,
## track bed and rails, the run through the rail gate, the rail viaduct with its piers. Numbers:
## mailyard/plan.gd (the few shapes only this file uses are the constants below).
##
## THE EXCHANGE: a broad lower body (L2 .. L3 + 30, piers, a roof slab) and a raised HEADER tier
## (L3 + 30 .. L3 + 70, flat top). Every trunk leaves the header HORIZONTALLY at P.tube_y() through
## a tall portal slot, one slot per trunk, with giant fins flanking the slots (the manifold wall).
## On the west and north terraces of the lower roof an ordered "organ" of big 8-sided stub tubes
## rises into a lower overhanging slab of the header. South face: the entrance (lit door with a
## lit column above it) in a giant stepped reveal, under the HQ trunk's slot.
## TRUNKS: P.TUBE_COUNT 8-sided tubes side by side at ONE height, mitred bends, a thin lighter top
## edge; a relay box at every bend and stub end; slightly tapered pylons with a flat cradle and a
## collar ring round the bundle; where a trunk enters another building it ends at that wall plane
## inside a plain square collar.
## Debug: game arg --mailyard-link=<m> sets the main link length (the open world's is 2500) for a
## render of the long viaduct / trunk A (it sets the Engine meta P.LINK_MAIN_META).

# the exchange
const HDR := [274.0, 444.0, 340.0, 456.0]   ## the header tier's footprint (inside P.EXCHANGE)
const HDR_RECESS := 4.0                     ## slot depth into the header faces
const SLOT_HW := 6.0                        ## slot half width (a trunk is 9.8 m wide)
const SLOT_Y := [-7.0, 15.0]                ## slot bottom / top relative to P.tube_y()
const FIN_T := 3.0                          ## header fins: thickness ...
const FIN_OUT := 4.0                        ## ... and how far they stand proud
const BODY_IN := 3.0                        ## lower body: the wall face lies this far inside the footprint
const ROOF_T := 8.0                         ## lower body: the roof slab (its band on the faces)
const ORGAN_D := 4.0                        ## organ stub tubes: across flats
const ORGAN_STEP := 16.0
const OVER_DOWN := 10.0                     ## the overhang slabs: top this far below the header top ...
const OVER_T := 8.0                         ## ... this thick ...
const OVER_N := 8.0                         ## ... reaching this far past the header's north face
# the rail
const TRACK_S := -136.0                     ## south track centre in the rail head
const TRACK_N := -112.0                     ## north track centre (runs straight through the gate)
const TRACK_V := -118.0                     ## the south track's line on the viaduct
const GAUGE := 1.5
const CANOPY_Y := 11.0                      ## canopy underside above the platform top
const CANOPY_T := 2.5
const RPIER_XS := [140.0, 177.0, 214.0, 251.0, 288.0, 325.0, 362.0, 399.0]
const LAMP_XS := [246.5, 357.5]   ## each 4.5 m west of a canopy pier
const PARAPET_H := 1.3
const PARAPET_T := 0.6
# trunks
const STEP := 90.0                          ## pylon spacing target
const PLINTH_CLEAR := 60.0                  ## no ground pylon this close outside the deck (the plinth)

var tube_sh: Callable
var edge_sh: Callable
var _placed: Array = []                     ## plan points of the pylons placed so far


func build(p_b) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mailyard-link="):
			Engine.set_meta(P.LINK_MAIN_META, float(a.get_slice("=", 1)))
	begin_my(p_b, 16)
	tube_sh = Callable(self, "tube_col")
	edge_sh = Callable(self, "edge_col")
	_placed = []
	_exchange()
	_rail()
	_trunks()


# -------------------------------------------------------------------------------------------
# colours

## Tubes: stone sides, a lighter thin top edge, dark undersides.
func tube_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.92:
		return pier_col(p, Vector3(0, 0, 1)).lerp(Plan.EDGE, 0.42)
	if n.y < -0.3:
		return Plan.DEEP
	var h := Vector3(n.x, 0.0, n.z)
	if h.length() < 0.01:
		return Plan.DEEP
	return pier_col(p, h.normalized())


# -------------------------------------------------------------------------------------------
# helpers

static func _left(t: Vector2) -> Vector2:
	return Vector2(-t.y, t.x)


static func _w(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, -p.y)


## A closed tapered block oriented along unit plan direction t, centred on plan point p: half
## sizes (along, across) ha0 x hw0 at y0 and ha1 x hw1 at y1. Sides cut at the gradient stops.
func _ofr(p: Vector2, t: Vector2, ha0: float, hw0: float, ha1: float, hw1: float, y0: float, y1: float, sh, cap = null) -> void:
	var l := _left(t)
	var lo := [p - t * ha0 - l * hw0, p + t * ha0 - l * hw0, p + t * ha0 + l * hw0, p - t * ha0 + l * hw0]
	var hi := [p - t * ha1 - l * hw1, p + t * ha1 - l * hw1, p + t * ha1 + l * hw1, p - t * ha1 + l * hw1]
	var ys: Array = _ys(y0, y1)
	for i in 4:
		var j := (i + 1) % 4
		var mid2: Vector2 = (lo[i] + lo[j]) * 0.5 - p
		for k in ys.size() - 1:
			var ya: float = ys[k]
			var yb: float = ys[k + 1]
			var fa := (ya - y0) / (y1 - y0)
			var fb := (yb - y0) / (y1 - y0)
			var q := PackedVector3Array([_w(lo[i].lerp(hi[i], fa), ya), _w(lo[j].lerp(hi[j], fa), ya),
				_w(lo[j].lerp(hi[j], fb), yb), _w(lo[i].lerp(hi[i], fb), yb)])
			var n: Vector3 = Builder.newell(q).normalized()
			if Vector2(n.x, -n.z).dot(mid2) < 0.0:
				n = -n
			b.quad(q[0], q[1], q[2], q[3], sh, n)
	var top := PackedVector3Array()
	var bot := PackedVector3Array()
	for k in 4:
		top.append(_w(hi[k], y1))
		bot.append(_w(lo[k], y0))
	b.poly(top, Plan.DEEP if cap == null else cap, Kit.N_UP)
	b.poly(bot, Plan.DEEP, Kit.N_DOWN)


## A straight oriented beam from plan point a to plan point c, half width hw, y0..y1.
func _beam(a: Vector2, c2: Vector2, hw: float, y0: float, y1: float, sh, cap = null) -> void:
	var t := (c2 - a).normalized()
	var ha := a.distance_to(c2) * 0.5
	_ofr((a + c2) * 0.5, t, ha, hw, ha, hw, y0, y1, sh, cap)


## An 8-sided vertical stub tube across flats `dia`, centred on plan point p.
func _oct_post(p: Vector2, dia: float, y0: float, y1: float, sh) -> void:
	var keep := c
	c = p
	prism(chamfered(dia * 0.5, dia * 0.5 * (1.0 - 0.41421356)), y0, y1, sh)
	c = keep


## A soft warm fan painted on a plane: centre `o` (world), unit axes u, v in the plane, radii ru, rv,
## strength a at the centre fading to clear. `n` is the side it is seen from.
func _fan(o: Vector3, u: Vector3, v: Vector3, ru: float, rv: float, a: float, n: Vector3) -> void:
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, a)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	b.view_origin = o + n * 1000.0
	for k in 16:
		var a0 := TAU * float(k) / 16.0
		var a1 := TAU * float(k + 1) / 16.0
		var p0 := o + u * (cos(a0) * ru) + v * (sin(a0) * rv)
		var p1 := o + u * (cos(a1) * ru) + v * (sin(a1) * rv)
		b.overlay_poly(PackedVector3Array([o, p0, p1]), [warm, clear, clear], 1.0, 0.0)


## A warm quad fading from edge a0-a1 (strength s) to edge b1-b0 (clear).
func _spill(a0: Vector3, a1: Vector3, b1: Vector3, b0: Vector3, s: float, n: Vector3) -> void:
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, s)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	b.view_origin = (a0 + b1) * 0.5 + n * 1000.0
	b.overlay_poly(PackedVector3Array([a0, a1, b1, b0]), [warm, warm, clear, clear], 1.0, 0.0)


# -------------------------------------------------------------------------------------------
# 13  the Tube Exchange

func _exchange() -> void:
	_body()
	_entrance()
	_header()
	_organ()


## The lower body: a wall core inset BODY_IN, broad piers out to the footprint, a roof slab.
func _body() -> void:
	var e: Array = P.EXCHANGE
	var y := P.deck_y()
	var s := P.SINK
	var yr := P.layer_y(P.L3) + P.EXCHANGE_H          # the lower roof
	var yb := yr - ROOF_T                             # roof slab bottom = pier tops
	var x0: float = e[0] + BODY_IN
	var x1: float = e[1] - BODY_IN
	var d0: float = e[2] + BODY_IN
	var d1: float = e[3] - BODY_IN
	# core: its south face lies 12 m in (the stepped entrance layers stand in front of it)
	box(x0, x1, y - s, yb + s, d0 + 9.0, d1, wall)
	# roof slab over the whole footprint (the flat top band on every face)
	rbox(e, yb, yr, wall)
	# piers (8 m) and corner piers (14 m), from the deck to the roof slab
	var cw := 14.0
	for sx in [0, 1]:
		for sd in [0, 1]:
			var px0: float = e[0] if sx == 0 else e[1] - cw
			var pd0: float = e[2] if sd == 0 else e[3] - cw
			box(px0, px0 + cw, y - s, yb, pd0, pd0 + cw, pier_sh)
			_corner_strip(e[0] if sx == 0 else e[1], e[2] if sd == 0 else e[3], y, yb)
	for x in [300.0, 340.0, 420.0]:                       # south (the entrance zone 344..416 between)
		_pier_ns(x, e[2], d0 + s, -1.0, y - s, yb)
	for x in [290.0, 320.0, 350.0, 380.0, 410.0]:         # north
		_pier_ns(x, d1 - s, e[3], 1.0, y - s, yb)
	for d in [387.0, 419.0]:                              # east and west
		_pier_ew(d, x1 - s, e[1], 1.0, y - s, yb)
		_pier_ew(d, e[0], x0 + s, -1.0, y - s, yb)
	# window strips: tall, narrow, most dark; one lit on the north face
	var wy0 := y + 16.0
	var wy1 := yb - 8.0
	c = Vector2((e[0] + e[1]) * 0.5, (e[2] + e[3]) * 0.5)
	var ho := (d1 - d0) * 0.5
	var hx := (x1 - x0) * 0.5
	for x in [275.0, 305.0, 365.0, 425.0]:
		dark_run(0, x - c.x, ho, wy0, wy1, 2.4)
	lit_run(0, 335.0 - c.x, ho, wy0 + 6.0, wy1, 2.4)
	for x in [280.0, 320.0]:
		dark_run(1, c.x - x, ho, wy0, wy1, 2.4)                 # on the first entrance layer's plane
	for d in [370.0, 440.0]:
		dark_run(2, c.y - d, hx, wy0, wy1, 2.4)
	dark_run(3, 403.0 - c.y, hx, wy0, wy1, 2.4)


func _pier_ns(xc: float, da: float, db: float, side: float, y0: float, y1: float) -> void:
	box(xc - 4.0, xc + 4.0, y0, y1, da, db, pier_sh)
	var df: float = db if side > 0.0 else da
	var o := 0.06 * side
	for xe in [xc - 4.0, xc + 4.0 - EDGE_W]:
		box(xe, xe + EDGE_W, y0 + 1.0, y1, minf(df - 0.5 * side, df + o), maxf(df - 0.5 * side, df + o), edge_sh)


func _pier_ew(dc: float, xa: float, xb: float, side: float, y0: float, y1: float) -> void:
	box(xa, xb, y0, y1, dc - 4.0, dc + 4.0, pier_sh)
	var xf: float = xb if side > 0.0 else xa
	var o := 0.06 * side
	for de in [dc - 4.0, dc + 4.0 - EDGE_W]:
		box(minf(xf - 0.5 * side, xf + o), maxf(xf - 0.5 * side, xf + o), y0 + 1.0, y1, de, de + EDGE_W, edge_sh)


## A lighter strip on a vertical outer corner of the exchange footprint.
func _corner_strip(x: float, d: float, y0: float, y1: float) -> void:
	var sx := 1.0 if x > 350.0 else -1.0
	var sd := 1.0 if d > 405.0 else -1.0
	var xa := x - sx * EDGE_W
	var xb := x + sx * 0.06
	var da := d - sd * EDGE_W
	var db := d + sd * 0.06
	box(minf(xa, xb), maxf(xa, xb), y0 + 1.0, y1, minf(da, db), maxf(da, db), edge_sh)


## The south entrance: three stepped layers (each 3 m deeper, narrower and lower) in front of the
## core, a lit door on the core face and a lit column above it, warm spill on the floor and jambs.
func _entrance() -> void:
	var e: Array = P.EXCHANGE
	var y := P.deck_y()
	var s := P.SINK
	var yb := P.layer_y(P.L3) + P.EXCHANGE_H - ROOF_T
	var xc := 380.0
	var x0: float = e[0] + BODY_IN
	var x1: float = e[1] - BODY_IN
	var hw := [24.0, 18.0, 12.0]
	var hh := [70.0, 60.0, 50.0]
	for k in 3:
		var da: float = e[2] + BODY_IN + 3.0 * k
		var db := da + 3.0 + s
		box(x0, xc - hw[k], y - s, yb + s, da, db, wall)
		box(xc + hw[k], x1, y - s, yb + s, da, db, wall)
		box(xc - hw[k] - s, xc + hw[k] + s, y + hh[k], yb + s, da, db, wall)
		# lighter edges on the outer reveal's jambs
		if k == 0:
			for xe in [xc - hw[k] - EDGE_W, xc + hw[k]]:
				box(xe, xe + EDGE_W, y, y + hh[k], da - 0.06, da + 0.5, edge_sh)
	# the door and the lit column on the core face (d = e[2] + 12)
	var dcore: float = e[2] + BODY_IN + 9.0
	c = Vector2(350.0, 405.0)
	var o := c.y - dcore
	lit_run(1, c.x - xc, o, y, y + 6.0, 4.0, true)
	lit_run(1, c.x - xc, o, y + 10.0, y + 46.0, 2.4)
	# warm spill: floor in front of the door, the innermost jambs, the lintel soffit
	var fy := y + 0.05
	_spill(_w(Vector2(xc - 2.2, dcore - 0.1), fy), _w(Vector2(xc + 2.2, dcore - 0.1), fy),
		_w(Vector2(xc + 11.0, dcore - 26.0), fy), _w(Vector2(xc - 11.0, dcore - 26.0), fy), 0.55, Vector3.UP)
	for sx in [-1.0, 1.0]:
		var xj: float = xc + sx * (hw[2] - 0.05)
		var nj := Vector3(-sx, 0, 0)
		_fan(_w(Vector2(xj, dcore - 0.1), y + 0.1), Vector3(0, 0, 1), Vector3.UP, 3.0, 10.0, 0.25, nj)
	_fan(_w(Vector2(xc, dcore - 0.08), y + 6.0), Vector3.RIGHT, Vector3.UP, 7.0, 5.0, 0.35, Vector3(0, 0, 1))


## The header tier: a core inset HDR_RECESS, a skin on each face cut by the slots, fins flanking
## the slots on the east and west faces, lower overhang slabs over the west and north terraces.
func _header() -> void:
	var y0 := P.layer_y(P.L3) + P.EXCHANGE_H - P.SINK
	var y1 := P.layer_y(P.L3) + 70.0
	var yc := P.tube_y()
	var sy0 := yc + float(SLOT_Y[0])
	var sy1 := yc + float(SLOT_Y[1])
	var s := P.SINK
	c = Vector2((HDR[0] + HDR[1]) * 0.5, (HDR[2] + HDR[3]) * 0.5)
	var hx: float = (HDR[1] - HDR[0]) * 0.5
	var hd: float = (HDR[3] - HDR[2]) * 0.5
	block(hx - HDR_RECESS, hd - HDR_RECESS, y0, y1, wall)
	var slots := _slots()
	for f in 4:
		var ho := half_o(f, hx, hd)
		var ht := half_t(f, hx, hd)
		var ts: Array = slots[f]
		ts.sort()
		var ta := -ht
		for tc in ts:
			face_box(f, ta, tc - SLOT_HW, ho - HDR_RECESS - s, ho, y0, y1, wall)
			face_box(f, tc - SLOT_HW - s, tc + SLOT_HW + s, ho - HDR_RECESS - s, ho, sy1, y1, wall)
			face_box(f, tc - SLOT_HW - s, tc + SLOT_HW + s, ho - HDR_RECESS - s, ho, y0, sy0, wall)
			face_quad(f, tc - SLOT_HW, tc + SLOT_HW, ho - HDR_RECESS + 0.05, sy0, sy1, Plan.DEEP)
			ta = tc + SLOT_HW
		face_box(f, ta, ht, ho - HDR_RECESS - s, ho, y0, y1, wall)
		if f == 2 or f == 3:
			var fins: Array = []
			for tc in ts:
				fins.append(tc - SLOT_HW - FIN_T)
				fins.append(tc + SLOT_HW)
			if f == 2:
				for k in ts.size() - 1:                   # one more fin in each wide gap
					var g0: float = ts[k] + SLOT_HW + FIN_T
					var g1: float = ts[k + 1] - SLOT_HW - FIN_T
					if g1 - g0 > 16.0:
						fins.append((g0 + g1) * 0.5 - FIN_T * 0.5)
			for ft in fins:
				var fa: float = clampf(ft, -ht, ht - FIN_T)
				pier(f, fa, fa + FIN_T, ho, ho + FIN_OUT, y0, y1)
	# lighter edges on the header's four corners
	corner_edges(hx, hd, y0 + 1.0, y1)
	# the lower overhang slabs over the west and north terraces (the organ rises into them)
	var e: Array = P.EXCHANGE
	var oy0 := y1 - OVER_DOWN - OVER_T
	var oy1 := y1 - OVER_DOWN
	box(e[0] + 6.0, HDR[0] + s, oy0, oy1, HDR[2] + 22.0, HDR[3] + OVER_N, wall)
	box(e[0] + 6.0, HDR[1] - 4.0, oy0, oy1, HDR[3] - s, HDR[3] + OVER_N, wall)


## The slot positions per face (face frame t), from where each trunk leaves the header.
func _slots() -> Array:
	var r: Array = [[], [], [], []]
	var tr: Dictionary = P.trunks()
	for key in tr:
		var pts: Array = tr[key]
		var t0: Vector2 = (pts[1] - pts[0]).normalized()
		var p0: Vector2 = pts[0]
		if t0.x > 0.5:
			r[2].append(c.y - p0.y)
		elif t0.x < -0.5:
			r[3].append(p0.y - c.y)
		elif t0.y < -0.5:
			r[1].append(c.x - p0.x)
		else:
			r[0].append(p0.x - c.x)
	return r


## The organ: rows of big 8-sided stub tubes on the west and north terraces, from the lower roof
## up into the overhang slabs.
func _organ() -> void:
	var y0 := P.layer_y(P.L3) + P.EXCHANGE_H - P.SINK
	var y1 := P.layer_y(P.L3) + 70.0 - OVER_DOWN - OVER_T + P.SINK
	var e: Array = P.EXCHANGE
	for x in [e[0] + 10.0, e[0] + 18.0]:
		var d := HDR[2] + 30.0
		while d < HDR[3] + 2.0:
			_oct_post(Vector2(x, d), ORGAN_D, y0, y1, pier_sh)
			d += ORGAN_STEP
	var x := HDR[0] + 8.0
	while x < HDR[1] - 8.0:
		_oct_post(Vector2(x, HDR[3] + 4.0), ORGAN_D, y0, y1, pier_sh)
		x += ORGAN_STEP


# -------------------------------------------------------------------------------------------
# 10  rail head, the run to the rail gate, the viaduct

func _rail() -> void:
	var y := P.deck_y()
	var s := P.SINK
	var yp := y + P.PLATFORM_H
	var g0: float = P.RAIL_GATE_D - P.RAIL_W * 0.5
	var g1: float = P.RAIL_GATE_D + P.RAIL_W * 0.5
	var xe := P.viaduct_x1()
	var rh: Array = P.RAIL_HEAD
	# platforms with a lighter painted edge strip (no railing at a platform edge)
	var plats: Array = P.PLATFORMS
	for r in plats:
		rbox(r, y - s, yp)
	var strip := Plan.PIER.lerp(Plan.EDGE, 0.5)
	_beam(Vector2(rh[0], plats[0][3] - 0.22), Vector2(rh[1], plats[0][3] - 0.22), 0.25, yp - 0.3, yp + 0.03, strip, strip)
	_beam(Vector2(rh[0], plats[1][2] + 0.22), Vector2(rh[1], plats[1][2] + 0.22), 0.25, yp - 0.3, yp + 0.03, strip, strip)
	# track bed: the rail head, the throat where the south track swings north, the run out
	rbox(P.TRACK_BED, y - s, y + P.TRACK_BED_H, pier_sh)
	box(rh[1] - s, 505.0, y - s, y + P.TRACK_BED_H, TRACK_S - 3.0, TRACK_N + 4.0, pier_sh)
	box(504.0, xe, y - s, y + P.TRACK_BED_H, TRACK_V - 3.5, TRACK_N + 4.0, pier_sh)
	# rails: thin lighter lines
	var rail := Plan.PIER.lerp(Plan.EDGE, 0.55)
	var yr0 := y + P.TRACK_BED_H - 0.1
	var yr1 := y + P.TRACK_BED_H + 0.22
	for side in [-1.0, 1.0]:
		var o: float = side * GAUGE * 0.5
		_beam(Vector2(rh[0] + 4.0, TRACK_N + o), Vector2(xe - 1.0, TRACK_N + o), 0.12, yr0, yr1, rail, rail)
		var path := [Vector2(rh[0] + 4.0, TRACK_S + o), Vector2(430.0, TRACK_S + o), Vector2(500.0, TRACK_V + o), Vector2(xe - 1.0, TRACK_V + o)]
		for k in path.size() - 1:
			var a: Vector2 = path[k]
			var c2: Vector2 = path[k + 1]
			var t := (c2 - a).normalized()
			_beam(a - t * 0.15, c2 + t * 0.15, 0.12, yr0, yr1, rail, rail)
	# buffer blocks at the west end of each track
	for d in [TRACK_S, TRACK_N]:
		box(rh[0], rh[0] + 8.0, y - s, y + 4.0, d - 3.0, d + 3.0, pier_sh)
		box(rh[0], rh[0] + 4.0, y + 4.0 - s, y + 5.5, d - 3.0, d + 3.0, pier_sh)
		box(rh[0] + 8.0, rh[0] + 8.06, y + 1.2, y + 3.6, d - 2.6, d + 2.6, edge_sh)
	# canopies: a flat slab over each platform on a single row of giant plain piers
	var yc0 := yp + CANOPY_Y
	var yc1 := yc0 + CANOPY_T
	var canopies := [[rh[0], rh[1], plats[0][2], plats[0][3] + 3.0], [rh[0], rh[1], plats[1][2] - 3.0, plats[1][3]]]
	for k in 2:
		var cr: Array = canopies[k]
		rbox(cr, yc0, yc1, wall)
		var pr: Array = plats[k]
		var dm: float = (pr[2] + pr[3]) * 0.5
		for x in RPIER_XS:
			box(x - 2.0, x + 2.0, yp - s, yc0 + s, dm - 3.0, dm + 3.0, pier_sh)
		# lamps under the canopy on the track side, their light on the canopy, pier and platform
		var dl: float = pr[3] - 2.0 if k == 0 else pr[2] + 2.0
		for x in LAMP_XS:
			lit_box(x - 0.7, x + 0.7, yc0 - 1.3, yc0 + 0.1, dl - 0.7, dl + 0.7)
			_fan(Vector3(x, yc0 - 0.04, -dl), Vector3.RIGHT, Vector3(0, 0, 1), 15.0, 4.9, 0.42, Vector3.DOWN)
			var dfl: float = dl - 3.0 if k == 0 else dl + 3.0
			_fan(Vector3(x, yp + 0.06, -dfl), Vector3.RIGHT, Vector3(0, 0, 1), 11.0, 4.9, 0.3, Vector3.UP)
			var xp: float = x + 2.5                       # the pier just east of the lamp: its west face
			_fan(Vector3(xp - 0.05, yc0 - 6.0, -dm), Vector3(0, 0, 1), Vector3.UP, 2.9, 6.0, 0.45, Vector3.LEFT)
	# the viaduct: slab from inside the gate out to the end, battered piers with flat caps,
	# a low solid side wall on both edges, an end wall at a short stub
	var ys := y - P.VIADUCT_T
	box(P.X1 - 10.0, xe, ys, y, g0, g1, wall)
	var xs: Array = P.link_pier_xs(xe)
	var last: float = P.X1 if xs.is_empty() else float(xs[xs.size() - 1])
	if xe - last > 60.0:
		xs.append(xe - 12.0)
	for x in xs:
		_viaduct_pier(x, g0, g1, ys)
		_placed.append(Vector2(x, P.RAIL_GATE_D))      # keeps trunk A's pylons clear of the piers
	for d in [g0 - 0.05, g1 - PARAPET_T + 0.05]:
		box(P.X1, xe, y - s, y + PARAPET_H, d, d + PARAPET_T, wall)
	if P.link_main_len() <= P.LINK_LEN + 1.0:
		box(xe - 2.0, xe + 0.5, ys - 1.0, y + 4.0, g0 - 0.5, g1 + 0.5, wall)


func _viaduct_pier(x: float, g0: float, g1: float, ys: float) -> void:
	var yc := ys - 4.0
	box(x - 9.0, x + 9.0, yc, ys + P.SINK, g0 + 0.5, g1 - 0.5, pier_sh)
	var h := yc - P.ground_y()
	var bat := h * 0.03
	var hd := (g1 - g0) * 0.5 - 2.5
	_ofr(Vector2(x, (g0 + g1) * 0.5), Vector2(1, 0), 7.0 + bat, hd + bat, 7.0, hd, P.ground_y(), yc + P.SINK, pier_sh)


# -------------------------------------------------------------------------------------------
# trunks

func _trunks() -> void:
	var tr: Dictionary = P.trunks()
	var yc := P.tube_y()
	var hw := (P.TUBE_COUNT * P.TUBE_W + (P.TUBE_COUNT - 1) * P.TUBE_GAP) * 0.5
	var routes: Dictionary = {}
	for key in tr:
		routes[key] = _route(key, tr[key])
	# fixed supports first: bends (relay boxes), stub ends, wall crossings
	for key in routes:
		var pts: Array = routes[key]
		var n := pts.size()
		for i in range(1, n - 1):
			_relay(pts[i], (pts[i] - pts[i - 1]).normalized(), (pts[i + 1] - pts[i]).normalized(), hw)
		if key in ["A", "B", "C"]:
			var te: Vector2 = (pts[n - 1] - pts[n - 2]).normalized()
			var pe: Vector2 = pts[n - 1] - te * 3.0
			_ofr(pe, te, 3.5, hw + 1.2, 3.5, hw + 1.2, yc - 2.6, yc + 2.6, pier_sh)
			_try_pylon(pe, te, true)
		for i in n - 1:
			var a: Vector2 = pts[i]
			var c2: Vector2 = pts[i + 1]
			var xw := P.X1 - P.WALL_T * 0.5
			if (a.x - xw) * (c2.x - xw) < 0.0:
				var p := a.lerp(c2, (xw - a.x) / (c2.x - a.x))
				_pylon(p, (c2 - a).normalized(), P.deck_y() + P.WALL_H - 2.0, false)
		var tl: Vector2 = (pts[n - 1] - pts[n - 2]).normalized()
		if key == "HQ" or key == "HALL":
			var f: Vector2 = pts[n - 1] - tl * 3.0        # the face it enters
			_ofr(f - tl * 0.25, tl, 1.25, hw + 1.4, 1.25, hw + 1.4, yc - 2.4, yc + 2.4, pier_sh)
	# the tubes and the pylons along the runs
	for key in routes:
		var pts: Array = routes[key]
		for k in P.TUBE_COUNT:
			var off := (float(k) - (P.TUBE_COUNT - 1) * 0.5) * (P.TUBE_W + P.TUBE_GAP)
			_tube(pts, off)
		_run_pylons(key, pts)


## The route as built: the start moved into the header (behind its slot), the end of a trunk
## that enters a building moved 3 m behind that building's face (the collar sits on the face).
func _route(key: String, src: Array) -> Array:
	var pts: Array = src.duplicate()
	var t0: Vector2 = (pts[1] - pts[0]).normalized()
	var p0: Vector2 = pts[0]
	var inn := HDR_RECESS + 2.0
	if t0.x > 0.5:
		p0.x = HDR[1] - inn
	elif t0.x < -0.5:
		p0.x = HDR[0] + inn
	elif t0.y < -0.5:
		p0.y = HDR[2] + inn
	else:
		p0.y = HDR[3] - inn
	pts[0] = p0
	var n := pts.size()
	var pe: Vector2 = pts[n - 1]
	if key == "HQ":
		pe.y = _keep_north(P.tube_y()) - 3.0      # the face is at pe.y + 3
	elif key == "HALL":
		pe.y = P.HALL[3] - 3.0
	pts[n - 1] = pe
	return pts


## The HQ keep's battered north face (plan d) at height y. hq.gd keeps its core in a constant CORE
## [x0, x1, d0, d1] battered by HQ_BATTER from L2 - SINK to L4; read from there so the trunk ends on
## the real face (falls back to the plan footprint if hq.gd has no CORE).
static func _keep_north(y: float) -> float:
	var y0 := P.deck_y() - P.SINK
	var y1 := P.layer_y(P.L4)
	var d1: float = P.HQ_KEEP[3]
	var hq = load("res://mailyard/regions/hq.gd")
	if hq != null:
		var cm: Dictionary = hq.get_script_constant_map()
		if cm.has("CORE") and cm["CORE"] is Array and (cm["CORE"] as Array).size() == 4:
			d1 = float(cm["CORE"][3])
	return d1 - P.HQ_BATTER * (y - y0) / (y1 - y0)


## The plan point of offset `o` at polyline vertex i (mitred at the bends).
static func _at(pts: Array, i: int, o: float) -> Vector2:
	var n := pts.size()
	var p: Vector2 = pts[i]
	if i == 0:
		return p + _left((pts[1] - pts[0]).normalized()) * o
	if i == n - 1:
		return p + _left((pts[n - 1] - pts[n - 2]).normalized()) * o
	var na := _left((pts[i] - pts[i - 1]).normalized())
	var nb := _left((pts[i + 1] - pts[i]).normalized())
	var m := (na + nb).normalized()
	return p + m * (o / m.dot(nb))


## One closed 8-sided tube (TUBE_W across flats) along the polyline at lateral offset `off`.
func _tube(pts: Array, off: float) -> void:
	var h := P.TUBE_W * 0.5
	var r := h / cos(deg_to_rad(22.5))
	var yc := P.tube_y()
	var ring: Array = []
	for k in 8:
		var ang := deg_to_rad(22.5 + 45.0 * k)
		ring.append(Vector2(cos(ang) * r, sin(ang) * r))
	var secs: Array = []
	for i in pts.size():
		var sec: Array = []
		for q in ring:
			sec.append(_w(_at(pts, i, off + q.x), yc + q.y))
		secs.append(sec)
	for i in pts.size() - 1:
		var sa: Array = secs[i]
		var sb: Array = secs[i + 1]
		var mid := Vector3.ZERO
		for v in sa + sb:
			mid += v
		mid /= 16.0
		for e in 8:
			var j := (e + 1) % 8
			var q := PackedVector3Array([sa[e], sa[j], sb[j], sb[e]])
			var n := Builder.newell(q).normalized()
			if n.dot((q[0] + q[1] + q[2] + q[3]) * 0.25 - mid) < 0.0:
				n = -n
			b.quad(q[0], q[1], q[2], q[3], tube_sh, n)
	var last := pts.size() - 1
	var t0: Vector2 = (pts[1] - pts[0]).normalized()
	var t1: Vector2 = (pts[last] - pts[last - 1]).normalized()
	b.poly(PackedVector3Array(secs[0]), Plan.DEEP, -_w(t0, 0.0))
	b.poly(PackedVector3Array(secs[last]), Plan.DEEP, _w(t1, 0.0))


## A relay box at a bend: square to the run at a right-angle bend, else across the mitre.
func _relay(p: Vector2, ta: Vector2, tb: Vector2, hw: float) -> void:
	var yc := P.tube_y()
	var cosang := ta.dot(tb)
	if cosang < 0.35:
		_ofr(p, ta, hw + 1.6, hw + 1.6, hw + 1.6, hw + 1.6, yc - 2.6, yc + 2.6, pier_sh)
		_try_pylon(p, ta, true)
		return
	var bis := (ta + tb).normalized()
	var half := acos(clampf(cosang, -1.0, 1.0)) * 0.5
	_ofr(p, bis, 3.5, hw / cos(half) + 1.4, 3.5, hw / cos(half) + 1.4, yc - 2.6, yc + 2.6, pier_sh)
	_try_pylon(p, bis, true)


## Pylons along each run: evenly about STEP apart between the fixed supports, slid along the run
## off anything they must not stand on. Trunk A outside the wall: midway between viaduct piers.
func _run_pylons(key: String, pts: Array) -> void:
	var n := pts.size()
	for i in n - 1:
		var a: Vector2 = pts[i]
		var c2: Vector2 = pts[i + 1]
		var t := (c2 - a).normalized()
		var L := a.distance_to(c2)
		var s0 := 25.0
		if i == 0:
			s0 = _exit_s(a, t) + 15.0
		var s1 := L - (15.0 if (i == n - 2 and (key == "HQ" or key == "HALL")) else 25.0)
		if s1 - s0 < 30.0:
			continue
		var targets: Array = []
		if key == "A" and i == n - 2 and a.x >= P.X1 - P.WALL_T:
			var x := P.X1 + P.LINK_PIER_STEP * 0.5
			while x < c2.x - 20.0:
				targets.append(x - a.x)
				x += P.LINK_PIER_STEP
		else:
			var m := maxi(1, int(ceil((s1 - s0) / STEP)))
			for k in range(1, m):
				targets.append(s0 + (s1 - s0) * float(k) / float(m))
		for st in targets:
			for dv in [0.0, 8.0, -8.0, 16.0, -16.0, 24.0, -24.0, 32.0, -32.0, 40.0, -40.0]:
				var sv: float = st + dv
				if sv < s0 - 10.0 or sv > s1 + 10.0:
					continue
				if _try_pylon(a + t * sv, t, false):
					break


## Where a run starting inside the exchange leaves its footprint (distance along t).
static func _exit_s(a: Vector2, t: Vector2) -> float:
	var e: Array = P.EXCHANGE
	if t.x > 0.5:
		return e[1] - a.x
	if t.x < -0.5:
		return a.x - e[0]
	if t.y < -0.5:
		return a.y - e[2]
	return e[3] - a.y


## Place a pylon at plan point p if something can carry it there; false if blocked.
func _try_pylon(p: Vector2, t: Vector2, heavy: bool) -> bool:
	for q in _placed:
		if p.distance_to(q) < 35.0:
			return false
	var yb := _base_y(p, 6.0)
	if is_nan(yb):
		return false
	_pylon(p, t, yb, heavy)
	return true


## What a pylon at p stands on: a shed roof, the deck, the ground outside the plinth; NAN where
## it must not stand (buildings, the pad, door lanes, the rail, the plinth's slope).
func _base_y(p: Vector2, r: float) -> float:
	for x0 in P.SHED_X0S:
		if p.x > x0 + 4.0 and p.x < x0 + P.SHED_W - 4.0 and p.y > P.SHED_D[0] + 4.0 and p.y < P.SHED_D[1] - 4.0:
			return P.layer_y(P.L3) - 2.0
	var blocks: Array = P.footprints()
	var gc: Array = P.GATE_COURT
	blocks.append([P.HQ_KEEP[1] - 2.0, P.CUSTOMS[0] + 2.0, P.CUSTOMS[2] - 12.0, P.CUSTOMS[3] + 12.0])   # the keep / customs alley
	blocks.append([gc[0], P.X1, P.GATE_D[0] - 4.0, P.GATE_D[1] + 4.0])                                  # the gate lane
	blocks.append([P.RAIL_HEAD[0], P.X1, P.D_QUAY, P.RAIL_GATE_D + P.RAIL_W * 0.5 + 3.0])             # rail head and track
	for rr in blocks:
		if p.x > rr[0] - r and p.x < rr[1] + r and p.y > rr[2] - r and p.y < rr[3] + r:
			return NAN
	var dk: Array = P.DECK
	if p.x > dk[0] and p.x < dk[1] and p.y > dk[2] and p.y < dk[3]:
		return P.deck_y() - P.SINK
	var dx := maxf(maxf(dk[0] - p.x, p.x - dk[1]), 0.0)
	var dd := maxf(maxf(dk[2] - p.y, p.y - dk[3]), 0.0)
	if Vector2(dx, dd).length() < PLINTH_CLEAR:
		return NAN
	return P.ground_y()


## A slightly tapered pylon from y_base: light ones carry a flat cradle and a collar ring round the
## bundle, heavy ones (under relay boxes and stub ends) carry the box directly.
func _pylon(p: Vector2, t: Vector2, y_base: float, heavy: bool) -> void:
	_placed.append(p)
	var yc := P.tube_y()
	var hw := (P.TUBE_COUNT * P.TUBE_W + (P.TUBE_COUNT - 1) * P.TUBE_GAP) * 0.5
	var y_cr := yc - P.TUBE_W * 0.5                   # bundle underside
	var top := 3.0 if heavy else P.TUBE_PYLON_W * 0.5
	var y_top := (yc - 2.6 if heavy else y_cr - 3.5) + P.SINK
	var base := top + (y_top - y_base) * 0.012
	_ofr(p, t, base, base, top, top, y_base, y_top, pier_sh)
	if heavy:
		return
	_ofr(p, t, 3.0, P.TUBE_PYLON_HEAD * 0.5, 3.0, P.TUBE_PYLON_HEAD * 0.5, y_cr - 3.5, y_cr + 0.3, pier_sh)
	_ofr(p, t, 1.0, hw + 0.6, 1.0, hw + 0.6, y_cr - 0.6, yc + P.TUBE_W * 0.5 + 0.6, pier_sh)
