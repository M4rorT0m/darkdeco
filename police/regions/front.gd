extends RefCounted
## Scene "police", part "front": THE DOOR, the one public entrance of CENTRAL, on walkable layer
## L4 (Plan.entry_y()) at the foot of the slot that runs up the front (south) wing's end face.
##
## FORM (a FRONTISPIECE standing in front of the body's plain wall at d = -WING_OUT; it covers the
## whole of Plan.entry_clear() and never cuts the body):
##   piers     two blind slabs, x 6..22 either side, PIER_OUT proud of the wing face, from the
##             bracket's foot to the top of entry_clear(). Between them the central RECESS, as wide
##             as the body's slot above (Plan.SLOT_W) and on the same axis, its back a dark panel
##             just in front of the wing face: the eye runs from the door up into the slot.
##   doors     at the back of the recess: one clean glowing glass plane DOOR_HW*2 x DOOR_H, a few
##             thin vertical bars, brighter at the bottom.
##   column    above the canopy, in the recess: one tall lit glass column COL_HW*2 wide up to the
##             top of entry_clear(), a few thin horizontal bars, dimming upward into the body's
##             dark slot.
##   doorstep  the ledge (DOORSTEP_W x the pier depth + DOORSTEP_OUT) at entry_y(), on one splayed
##             bracket below it (inside ENTRY_BELOW). A solid 1.1 m parapet along its front edge
##             between the pylons; both ENDS open (east and west) between the piers and the pylons,
##             where the city's walkways arrive.
##   canopy    one thick blunt slab CANOPY_Y above the doorstep, CANOPY_OUT beyond the piers,
##             CANOPY_HW*2 wide (wider than the wing), cut free of the pylons by a dark gap; the
##             house name CENTRAL in lit capitals on its front edge.
##   pylons    two tall blunt slabs on the doorstep's front corners (PYLON_H), rising through the
##             canopy's gaps, each ending in ONE glowing lamp block under a flat stone cap.
## LIGHT (painted, tower/light.gd area sources in the shade callables; additive washes): the doors
##   light the doorstep floor (a warm trapezoid fading outward), the recess cheeks, the canopy
##   soffit and the pylons' inner faces; the column lights the cheeks above the canopy; the lamps
##   light their pylon heads, the canopy's top round them and the pier faces behind; the letters
##   carry a soft warm wash on the fascia.
## KEEP-OUTS: front builds only inside entry_clear() on the face plane and in front of it out to
##   d >= -(WING_OUT + 16) (12 m beyond the lot edge). No colliders yet.
## Axes: x east, d north (world z = -d), y up. o = out from the wing's end face (world z = WING_OUT + o).

const Plan = preload("res://police/plan.gd")
const PKit = preload("res://police/kit.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")
const Letters = preload("res://press/letters.gd")

const LIGHT_ON := true

const PIER_OUT := 4.0          ## the piers stand this far proud of the wing face (to the lot edge)
const STEP_T := 2.0            ## the doorstep slab
const DOOR_HW := 5.0
const DOOR_H := 7.0
const COL_HW := 2.5            ## the glass column's half width
const CANOPY_HW := 24.0
const CANOPY_T := 6.5          ## the canopy slab's thickness (its front edge carries the name)
const NAME_H := 4.6
const SPLAY_H := 8.0           ## the piers' tops lean back into the wing face over this height
const PYLON_X := [13.0, 18.0]  ## |x| range of a pylon (the doorstep's ends)
const PYLON_O := [4.0, 7.0]    ## its o range: against the piers' fronts; the ends open in front
const LAMP_H := 5.5            ## the lamp block under the cap
const CAP_H := 1.0
const GAP := 0.6               ## the dark gap between canopy and pylon
const PARAPET_T := 0.6
## round 2: the piers grow out of the wall through a shadow joint, with a blind recess in front
const JOINT_O := 0.8           ## the joint's depth (o 0..JOINT_O) ...
const JOINT_IN := 0.6          ## ... and how far it is set in on each side
const BLIND_X := 19.5          ## |x| of the blind recess in each pier's front (clear of the pylon)
const BLIND_HW := 0.8
const BLIND_D := 1.0
## the house railing on the parapet (detail pass brief)
const RAIL_GAP := 0.4          ## shadow slot between the parapet's top and the rail
const RAIL_T := 0.25
const RAIL_W := 0.35
const RAIL_BLOCK := 0.5        ## block length, every RAIL_STEP
const RAIL_STEP := 4.0
const POST := 0.6              ## the post blocks / lamp standards at the openings
const STD_H := 3.2             ## lamp standard: post height, then the lit block and a cap
const STD_LAMP := 0.8
## furniture on the doorstep (x, o as everywhere here; the axis x -5..5 stays clear)
const SENTRY := [-8.3, -6.5]               ## x range, against the west pier beside the recess
const CALLBOX := [-15.7, -14.3, 9.9]       ## x0, x1, o0 (1.4 m square), by the west opening
const NOTICE := [7.0, 11.0]                ## x range, against the east pier
const KIOSK := [8.4, 11.4, 9.4, 11.3]      ## x0, x1, o0, o1, against the parapet near the east end
const BOLLARDS := [-6.0, -3.0, 0.0, 3.0, 6.0]
const BOLLARD_O := 9.6
const SOFFIT_SLOTS := [[-12.0, -7.0], [-2.5, 2.5], [7.0, 12.0]]   ## x ranges of the downlight slots
const SLOT_O := [10.2, 10.8]

var b
var k
var Y := 244.0
var Z0 := 56.0
var srcs: Array = []
var lamp_srcs: Array = []


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0              # the open world fogs it like every building; the design scene has no fog
	b.light = 0.0
	k = PKit.new(b)
	Y = Plan.entry_y()
	Z0 = Plan.WING_OUT
	if LIGHT_ON:
		_sources()
	_piers()
	_recess()
	_doorstep()
	_canopy()
	_pylons()


## Point at x, y, o (out from the wing face).
func P(x: float, y: float, o: float) -> Vector3:
	return Vector3(x, y, Z0 + o)


# =====================================================================================
# light
# =====================================================================================

func _y_top() -> float:
	return Plan.entry_clear()[3]


func _sources() -> void:
	var dc := P(0.0, Y + DOOR_H * 0.5, 0.3)
	srcs.append(Light.area(dc, Vector3(0, 0, 1), Vector3(DOOR_HW, 0, 0), Vector3(0, DOOR_H * 0.5, 0), 2.6, 9.0))
	# the canopy's lit soffit sends a soft light down onto the doorstep and the pylons
	var so := (PIER_OUT + Plan.CANOPY_OUT) * 0.45
	srcs.append(Light.area(P(0.0, Y + Plan.CANOPY_Y - 0.05, so), Vector3(0, -1, 0), Vector3(9.0, 0, 0), Vector3(0, 0, so * 0.8), 0.35, 9.0, Vector2.ZERO, 0.3))
	var c0 := Y + Plan.CANOPY_Y + CANOPY_T + 1.0
	var c1 := _y_top()
	srcs.append(Light.area(P(0.0, (c0 + c1) * 0.5, 0.3), Vector3(0, 0, 1), Vector3(COL_HW, 0, 0), Vector3(0, (c1 - c0) * 0.5, 0), 0.9, 4.5, Vector2(0.0, 1.0)))
	for sg in [-1.0, 1.0]:
		var x0: float = PYLON_X[0]
		var x1: float = PYLON_X[1]
		var cx: float = sg * (x0 + x1) * 0.5
		var hx: float = (x1 - x0) * 0.5
		var co: float = (PYLON_O[0] + PYLON_O[1]) * 0.5
		var ho: float = (PYLON_O[1] - PYLON_O[0]) * 0.5
		var ly0 := _lamp_y0()
		var cy := ly0 + LAMP_H * 0.5
		var hy := LAMP_H * 0.5
		lamp_srcs.append(Light.area(P(cx, cy, PYLON_O[1]), Vector3(0, 0, 1), Vector3(hx, 0, 0), Vector3(0, hy, 0), 1.2, 4.0))
		lamp_srcs.append(Light.area(P(cx, cy, PYLON_O[0]), Vector3(0, 0, -1), Vector3(hx, 0, 0), Vector3(0, hy, 0), 1.4, 4.5))
		lamp_srcs.append(Light.area(P(sg * x0, cy, co), Vector3(-sg, 0, 0), Vector3(0, 0, ho), Vector3(0, hy, 0), 1.2, 4.0))
		lamp_srcs.append(Light.area(P(sg * x1, cy, co), Vector3(sg, 0, 0), Vector3(0, 0, ho), Vector3(0, hy, 0), 1.0, 3.5))
		lamp_srcs.append(Light.area(P(cx, ly0, co), Vector3(0, -1, 0), Vector3(hx, 0, 0), Vector3(0, 0, ho), 1.3, 3.5, Vector2.ZERO, 0.3))
	srcs.append_array(lamp_srcs)
	# round 2: the small lights of the doorstep (each lights only the floor round it)
	var dn := Vector3(0, -1, 0)
	for sg in [-1.0, 1.0]:
		var sx: float = sg * (Plan.DOORSTEP_W * 0.5 - POST * 0.5)
		srcs.append(Light.area(P(sx, Y + STD_H, _step_out() - PARAPET_T * 0.5), dn, Vector3(0.4, 0, 0), Vector3(0, 0, 0.4), 1.1, 2.4, Vector2.ZERO, 0.3))
	var cbx: float = (float(CALLBOX[0]) + float(CALLBOX[1])) * 0.5
	srcs.append(Light.area(P(cbx, Y + 3.0, float(CALLBOX[2]) + 0.7), dn, Vector3(0.35, 0, 0), Vector3(0, 0, 0.35), 0.7, 2.2, Vector2.ZERO, 0.3))
	var nx: float = (float(NOTICE[0]) + float(NOTICE[1])) * 0.5
	srcs.append(Light.area(P(nx, Y + 1.9, PIER_OUT + 0.5), Vector3(0, 0, 1), Vector3(1.9, 0, 0), Vector3(0, 1.1, 0), 0.8, 2.2))
	srcs.append(Light.area(P(float(KIOSK[0]) - 0.05, Y + 1.55, (float(KIOSK[2]) + float(KIOSK[3])) * 0.5), Vector3(-1, 0, 0), Vector3(0, 0, 0.65), Vector3(0, 0.6, 0), 0.8, 2.2))
	for s in SOFFIT_SLOTS:
		var mx := (float(s[0]) + float(s[1])) * 0.5
		var hx := (float(s[1]) - float(s[0])) * 0.5
		srcs.append(Light.area(P(mx, Y + Plan.CANOPY_Y - 0.05, (float(SLOT_O[0]) + float(SLOT_O[1])) * 0.5), dn, Vector3(hx, 0, 0), Vector3(0, 0, 0.3), 0.35, 3.5, Vector2.ZERO, 0.3))


func _lamp_y0() -> float:
	return Y + Plan.PYLON_H - CAP_H - LAMP_H


## A stone shade: kind "wall" (WALL / WALL_X by facing), "pier" (PIER on faces looking out, south),
## "deep" (the recess); plus the warm light of the sources. gain scales the light.
func _sh(kind: String, gain := 1.0) -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		var base: Color
		if kind == "deep":
			base = Plan.DEEP
		elif kind == "pier" and n.z > 0.5:
			base = Plan.PIER
		elif kind == "edge":
			if absf(n.y) > 0.5:
				base = Plan.DEEP
			else:
				var e := Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, PKit.EDGE_MIX)
				return Light.lit(e, p, n, srcs, gain)
		else:
			base = Plan.wall_base(n)
		var c := Plan.stone_col(base, p, n)
		return Light.lit(c, p, n, srcs, gain)


# =====================================================================================
# geometry helpers (closed boxes with subdivided faces so the painted light has vertices)
# =====================================================================================

## One face: origin + u * (0..1) + v * (0..1), subdivided into cells of about `cell` m.
func _face(o: Vector3, u: Vector3, v: Vector3, n: Vector3, sh, cell: float) -> void:
	var nu := maxi(1, int(ceil(u.length() / cell)))
	var nv := maxi(1, int(ceil(v.length() / cell)))
	for i in nu:
		for j in nv:
			var a := o + u * (float(i) / nu) + v * (float(j) / nv)
			var bb := o + u * (float(i + 1) / nu) + v * (float(j) / nv)
			var c := o + u * (float(i + 1) / nu) + v * (float(j + 1) / nv)
			var d := o + u * (float(i) / nu) + v * (float(j + 1) / nv)
			b.quad(a, bb, c, d, sh, n)


## Closed box in x, y, o with subdivided faces. faces: which to draw (default all six).
func _sbox(x0: float, x1: float, y0: float, y1: float, o0: float, o1: float, sh, cell := 1.5, faces := "nsewtb") -> void:
	var dx := Vector3(x1 - x0, 0, 0)
	var dy := Vector3(0, y1 - y0, 0)
	var dz := Vector3(0, 0, o1 - o0)
	if "s" in faces:   # out (world +z)
		_face(P(x0, y0, o1), dx, dy, Kit.N_SOUTH, sh, cell)
	if "n" in faces:
		_face(P(x0, y0, o0), dx, dy, Kit.N_NORTH, sh, cell)
	if "e" in faces:
		_face(P(x1, y0, o0), dz, dy, Kit.N_EAST, sh, cell)
	if "w" in faces:
		_face(P(x0, y0, o0), dz, dy, Kit.N_WEST, sh, cell)
	if "t" in faces:
		_face(P(x0, y1, o0), dx, dz, Kit.N_UP, sh, cell)
	if "b" in faces:
		_face(P(x0, y0, o0), dx, dz, Kit.N_DOWN, sh, cell)


static func _smooth(x: float) -> float:
	var t := clampf(x, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## Additive warm wash over a rectangle on a plane (origin + u * s + v * t), alpha per vertex from
## kf.call(point) (0..1).
func _wash(origin: Vector3, u: Vector3, v: Vector3, nu: int, nv: int, col: Color, kf: Callable, inten := 1.0) -> void:
	var grid: Array = []
	for j in nv + 1:
		var row: Array = []
		for i in nu + 1:
			var p := origin + u * (float(i) / nu) + v * (float(j) / nv)
			row.append([p, clampf(float(kf.call(p)), 0.0, 1.0)])
		grid.append(row)
	for j in nv:
		for i in nu:
			var q := [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
			var mx := 0.0
			for e in q:
				mx = maxf(mx, float(e[1]))
			if mx < 0.004:
				continue
			var pts := PackedVector3Array()
			var cs: Array = []
			for e in q:
				pts.append(e[0])
				cs.append(Color(col.r, col.g, col.b, float(e[1])))
			b.glow_poly(pts, cs, inten, 0.0)


# =====================================================================================
# the frontispiece: two blind piers and the recess between them
# =====================================================================================

func _piers() -> void:
	var ec: Array = Plan.entry_clear()
	var y0: float = ec[2]
	var y1: float = ec[3]
	var hw := Plan.SLOT_W * 0.5
	var ew := PKit.EDGE_W
	var eo := PKit.EDGE_O
	var ys := y1 - SPLAY_H
	var jo := JOINT_O
	for sg in [-1.0, 1.0]:
		var xa: float = minf(sg * hw, sg * Plan.WING_HALF_W)
		var xb: float = maxf(sg * hw, sg * Plan.WING_HALF_W)
		# the neck: the slab grows out of the wing face through a deep shadow joint on both sides
		_sbox(_mx(sg, hw + JOINT_IN, Plan.WING_HALF_W - JOINT_IN)[0], _mx(sg, hw + JOINT_IN, Plan.WING_HALF_W - JOINT_IN)[1], y0, y1, 0.0, jo, _sh("deep"), 1.5, "ewtb")
		# the slab, with one tall narrow blind recess in its front (a shadow line echoing the slot)
		var r0: float = BLIND_X - BLIND_HW
		var r1: float = BLIND_X + BLIND_HW
		var pa: Array = _mx(sg, hw, r0)
		var pb: Array = _mx(sg, r1, Plan.WING_HALF_W)
		var pc: Array = _mx(sg, r0, r1)
		_sbox(pa[0], pa[1], y0, ys, jo, PIER_OUT, _sh("pier"), 1.5, "nsewb")
		_sbox(pb[0], pb[1], y0, ys, jo, PIER_OUT, _sh("pier"), 1.5, "nsewb")
		_sbox(pc[0], pc[1], y0, ys, jo, PIER_OUT - BLIND_D, _sh("deep"), 1.5, "nsb")
		# the wing's shadow joint at L4 runs on across the slab's outer front (ties it to the wall)
		var jy0 := Y - 0.15
		var jy1 := Y + 0.15
		for seg in [_mx(sg, Plan.DOORSTEP_W * 0.5, r0), _mx(sg, r1, Plan.WING_HALF_W)]:
			b.quad(P(seg[0], jy0, PIER_OUT + 0.02), P(seg[1], jy0, PIER_OUT + 0.02), P(seg[1], jy1, PIER_OUT + 0.02), P(seg[0], jy1, PIER_OUT + 0.02), Plan.DEEP, Kit.N_SOUTH)
		# the top leans back into the wing face (a steep splay): no ledge where the slot goes on
		_prism_x([Vector2(jo, ys), Vector2(PIER_OUT, ys), Vector2(jo, y1)], xa, xb, _sh("pier"), 1.5)
		# the lighter edge strips on the two front corners
		for xe in [xa, xb]:
			var s := 1.0 if xe == xb else -1.0
			var ex0: float = minf(xe - s * ew, xe + s * eo)
			var ex1: float = maxf(xe - s * ew, xe + s * eo)
			_sbox(ex0, ex1, y0, ys, PIER_OUT - ew, PIER_OUT + eo, _sh("edge"), 1.5)


## [min, max] of the |x| range a0..a1 on side sg.
func _mx(sg: float, a0: float, a1: float) -> Array:
	return [minf(sg * a0, sg * a1), maxf(sg * a0, sg * a1)]


## A prism along x (x0..x1) of a profile in (o, y) (any winding); faces lying on the wing face
## (o = 0) are skipped (the body's wall closes them).
func _prism_x(prof: Array, x0: float, x1: float, sh, cell: float) -> void:
	var cen := Vector2.ZERO
	for v: Vector2 in prof:
		cen += v
	cen /= float(prof.size())
	for i in prof.size():
		var a: Vector2 = prof[i]
		var c: Vector2 = prof[(i + 1) % prof.size()]
		if a.x <= 0.01 and c.x <= 0.01:
			continue
		var e := c - a
		var nn := Vector2(e.y, -e.x).normalized()
		if nn.dot((a + c) * 0.5 - cen) < 0.0:
			nn = -nn
		_face(P(x0, a.y, a.x), Vector3(x1 - x0, 0, 0), P(0, c.y, c.x) - P(0, a.y, a.x), Vector3(0, nn.y, nn.x), sh, cell)
	for sx in [[x0, -1.0], [x1, 1.0]]:
		var pts := PackedVector3Array()
		for v: Vector2 in prof:
			pts.append(P(float(sx[0]), v.y, v.x))
		b.poly(pts, sh, Vector3(float(sx[1]), 0, 0))


func _recess() -> void:
	var ec: Array = Plan.entry_clear()
	var y1: float = ec[3]
	var hw := Plan.SLOT_W * 0.5
	var y0 := Y - STEP_T
	# the recess back: a dark panel just in front of the wing face
	_sbox(-hw, hw, y0, y1, -0.1, 0.4, _sh("deep"), 1.0, "sewtb")
	# doors: one glowing glass plane, brighter at the bottom, a few thin vertical bars
	var gy0 := Y
	var gy1 := Y + DOOR_H
	var glass := func(p: Vector3, _n: Vector3) -> Color:
		var t := clampf((p.y - gy0) / (gy1 - gy0), 0.0, 1.0)
		if t < 0.4:
			return Plan.LIT_HOT.lerp(Color("#e8a85e"), t / 0.4)
		return Color("#e8a85e").lerp(Color("#b8783e"), (t - 0.4) / 0.6)
	_face(P(-DOOR_HW, gy0, 0.45), Vector3(DOOR_HW * 2.0, 0, 0), Vector3(0, gy1 - gy0, 0), Kit.N_SOUTH, glass, 1.0)
	var bar := Color("#3a2716")
	for x in [-DOOR_HW, -DOOR_HW * 0.5, 0.0, DOOR_HW * 0.5, DOOR_HW]:
		var w := 0.28 if absf(absf(x) - DOOR_HW) < 0.01 else 0.12
		b.quad(P(x - w, gy0, 0.5), P(x + w, gy0, 0.5), P(x + w, gy1, 0.5), P(x - w, gy1, 0.5), bar, Kit.N_SOUTH)
	b.quad(P(-DOOR_HW, gy1 - 0.25, 0.5), P(DOOR_HW, gy1 - 0.25, 0.5), P(DOOR_HW, gy1, 0.5), P(-DOOR_HW, gy1, 0.5), bar, Kit.N_SOUTH)
	b.quad(P(-DOOR_HW, gy1 - 2.1, 0.5), P(DOOR_HW, gy1 - 2.1, 0.5), P(DOOR_HW, gy1 - 1.98, 0.5), P(-DOOR_HW, gy1 - 1.98, 0.5), bar, Kit.N_SOUTH)
	# the glass column above the canopy, dimming upward
	var cy0 := Y + Plan.CANOPY_Y + CANOPY_T + 1.0
	var cy1 := y1
	var col := func(p: Vector3, _n: Vector3) -> Color:
		var t := clampf((p.y - cy0) / (cy1 - cy0), 0.0, 1.0)
		# each pane a little brighter at its bottom
		var f := fposmod(p.y - cy0, 3.6) / 3.6
		var c := Color("#e9a65c").lerp(Color("#5a3a22"), pow(t, 0.8))
		return c.lerp(Plan.LIT_HOT, (1.0 - f) * 0.25 * (1.0 - t))
	_face(P(-COL_HW, cy0, 0.45), Vector3(COL_HW * 2.0, 0, 0), Vector3(0, cy1 - cy0, 0), Kit.N_SOUTH, col, 0.6)
	var yb := cy0 + 3.6
	while yb < cy1 - 0.5:
		b.quad(P(-COL_HW, yb - 0.1, 0.5), P(COL_HW, yb - 0.1, 0.5), P(COL_HW, yb + 0.1, 0.5), P(-COL_HW, yb + 0.1, 0.5), bar, Kit.N_SOUTH)
		yb += 3.6
	for x in [-COL_HW, COL_HW]:
		b.quad(P(x - 0.25, cy0, 0.5), P(x + 0.25, cy0, 0.5), P(x + 0.25, cy1, 0.5), P(x - 0.25, cy1, 0.5), bar, Kit.N_SOUTH)
	b.quad(P(-0.08, cy0, 0.5), P(0.08, cy0, 0.5), P(0.08, cy1, 0.5), P(-0.08, cy1, 0.5), bar, Kit.N_SOUTH)
	if LIGHT_ON:
		# a warm halo on the dark recess back round the doors and the column
		var kf := func(p: Vector3) -> float:
			var dx := maxf(absf(p.x) - DOOR_HW, 0.0)
			var dy := maxf(p.y - gy1, 0.0)
			var door := 0.85 * _smooth(1.0 - Vector2(dx, dy).length() / 5.0)
			var cx := maxf(absf(p.x) - COL_HW, 0.0)
			var cyd := maxf(cy0 - p.y, 0.0)
			var t := clampf((p.y - cy0) / (cy1 - cy0), 0.0, 1.0)
			var colk := 0.6 * (1.0 - 0.7 * t) * _smooth(1.0 - Vector2(cx, cyd).length() / 3.0)
			return maxf(door, colk)
		_wash(P(-hw, Y, 0.43), Vector3(hw * 2.0, 0, 0), Vector3(0, y1 - Y, 0), 24, 54, Plan.LIT, kf, 0.7)


# =====================================================================================
# the doorstep, its bracket and parapet
# =====================================================================================

func _step_out() -> float:
	return PIER_OUT + Plan.DOORSTEP_OUT


func _doorstep() -> void:
	var hw := Plan.DOORSTEP_W * 0.5
	var out := _step_out()
	var y0 := Y - STEP_T
	_sbox(-hw, hw, y0, Y, 0.0, out, _sh("pier"), 0.5, "sewtb")
	# the splayed bracket under it: from the slab's front edge down to the piers' foot
	var yb: float = Plan.entry_clear()[2]
	_prism_x([Vector2(0.0, yb), Vector2(PIER_OUT, yb), Vector2(out, y0), Vector2(0.0, y0)], -hw, hw, _sh("wall"), 1.5)
	_railing()
	_furniture()


# =====================================================================================
# the house railing: the parapet, a shadow slot, a light rail on blocks; post blocks / lamp
# standards on both sides of the two end openings
# =====================================================================================

func _railing() -> void:
	var hw := Plan.DOORSTEP_W * 0.5
	var out := _step_out()
	var o0 := out - PARAPET_T
	var px := hw - POST                       # the parapet runs between the two lamp standards
	var ph := Y + Plan.PARAPET_H
	_sbox(-px, px, Y, ph, o0, out, _sh("pier"), 0.6, "nstb")
	# one shallow shadow joint along its outer face
	b.quad(P(-px, Y + 0.45, out + 0.02), P(px, Y + 0.45, out + 0.02), P(px, Y + 0.65, out + 0.02), P(-px, Y + 0.65, out + 0.02), Plan.DEEP, Kit.N_SOUTH)
	# the rail on blocks, centred on the parapet
	var oc := out - PARAPET_T * 0.5
	var r0 := oc - RAIL_W * 0.5
	var r1 := oc + RAIL_W * 0.5
	var ry0 := ph + RAIL_GAP
	var n := int(ceil(px * 2.0 / RAIL_STEP))
	for i in range(1, n):
		var xc := -px + px * 2.0 * float(i) / float(n)
		_sbox(xc - RAIL_BLOCK * 0.5, xc + RAIL_BLOCK * 0.5, ph, ry0, r0, r1, _sh("pier"), 0.5, "nsew")
	_sbox(-px, px, ry0, ry0 + RAIL_T, r0, r1, _sh("edge"), 0.6, "nstb")
	# both ends: a lamp standard at the parapet's corner, a post block against the pylon
	var top := ry0 + RAIL_T
	for sg in [-1.0, 1.0]:
		var sx: Array = _mx(sg, hw - POST, hw)
		_std(sx[0], sx[1], o0, out)
		_sbox(sx[0], sx[1], Y, top, PYLON_O[1], PYLON_O[1] + POST, _sh("pier"), 0.5, "nsewt")


## A lamp standard: a blunt post, one lit block, a flat cap.
func _std(x0: float, x1: float, o0: float, o1: float) -> void:
	var y1 := Y + STD_H
	_sbox(x0, x1, Y, y1, o0, o1, _sh("pier"), 0.5, "nsewt")
	var cx := (x0 + x1) * 0.5
	var co := (o0 + o1) * 0.5
	var h := STD_LAMP * 0.5
	_sbox(cx - h, cx + h, y1, y1 + STD_LAMP, co - h, co + h, _lamp_col(Vector3(cx, y1 + h, Z0 + co), h), 0.4, "nsewtb")
	_sbox(cx - h - 0.1, cx + h + 0.1, y1 + STD_LAMP, y1 + STD_LAMP + 0.25, co - h - 0.1, co + h + 0.1, _sh("pier"), 0.5)


## A small glowing block: hottest in its middle.
func _lamp_col(c: Vector3, h: float) -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color:
		var r := clampf((p - c).length() / (h * 1.7), 0.0, 1.0)
		return Plan.LIT_HOT.lerp(Plan.LIT, r)


# =====================================================================================
# furniture on the doorstep (plain closed boxes; heavier toward the ends, the axis kept clear)
# =====================================================================================

func _furniture() -> void:
	var sh := _sh("pier")
	# west: the sentry box beside the doors, a bench against the pier, the call box by the opening
	_sentry()
	_bench(-12.8, -8.9)
	_callbox()
	# east: the notice case against the pier, a bench against the pylon, the news kiosk
	_notices()
	_sbox(12.3, 13.0, Y, Y + 0.35, 4.4, 4.9, sh, 0.5)
	_sbox(12.3, 13.0, Y, Y + 0.35, 6.3, 6.8, sh, 0.5)
	_sbox(12.2, 13.0, Y + 0.35, Y + 0.55, 4.2, 6.9, sh, 0.5)
	_kiosk()
	# a row of bollards across the front of the axis
	for x in BOLLARDS:
		_sbox(float(x) - 0.3, float(x) + 0.3, Y, Y + 0.9, BOLLARD_O - 0.3, BOLLARD_O + 0.3, sh, 0.5, "nsewt")


## A bench against the pier fronts (o = PIER_OUT), x0..x1: two blocks and a seat slab.
func _bench(x0: float, x1: float) -> void:
	var sh := _sh("pier")
	var o0 := PIER_OUT
	_sbox(x0 + 0.3, x0 + 0.8, Y, Y + 0.35, o0 + 0.1, o0 + 0.6, sh, 0.5)
	_sbox(x1 - 0.8, x1 - 0.3, Y, Y + 0.35, o0 + 0.1, o0 + 0.6, sh, 0.5)
	_sbox(x0, x1, Y + 0.35, Y + 0.55, o0, o0 + 0.7, sh, 0.5)


func _sentry() -> void:
	var x0: float = SENTRY[0]
	var x1: float = SENTRY[1]
	var o0 := PIER_OUT
	var o1 := PIER_OUT + 1.8
	var h := 2.8
	_sbox(x0, x1, Y, Y + h, o0, o1, _sh("pier"), 0.5, "sewt")
	# its open front: a dark doorway, the cabin's roof slab overhanging
	b.quad(P(x0 + 0.35, Y, o1 + 0.02), P(x1 - 0.35, Y, o1 + 0.02), P(x1 - 0.35, Y + 2.2, o1 + 0.02), P(x0 + 0.35, Y + 2.2, o1 + 0.02), Plan.DEEP, Kit.N_SOUTH)
	_sbox(x0 - 0.2, x1 + 0.2, Y + h, Y + h + 0.3, o0, o1 + 0.3, _sh("pier"), 0.5)


func _callbox() -> void:
	var x0: float = CALLBOX[0]
	var x1: float = CALLBOX[1]
	var o0: float = CALLBOX[2]
	var o1 := o0 + 1.4
	var h := 3.0
	_sbox(x0, x1, Y, Y + h, o0, o1, _sh("pier"), 0.5, "nsewt")
	# one small lit pane on the side toward the doors and on the street side
	var pane := func(p: Vector3, _n: Vector3) -> Color:
		return Plan.LIT_HOT.lerp(Plan.LIT, clampf((p.y - Y - 1.9) / 0.6, 0.0, 1.0))
	b.quad(P(x0 + 0.4, Y + 1.9, o0 - 0.02), P(x1 - 0.4, Y + 1.9, o0 - 0.02), P(x1 - 0.4, Y + 2.5, o0 - 0.02), P(x0 + 0.4, Y + 2.5, o0 - 0.02), pane, Kit.N_NORTH)
	b.quad(P(x0 + 0.4, Y + 1.9, o1 + 0.02), P(x1 - 0.4, Y + 1.9, o1 + 0.02), P(x1 - 0.4, Y + 2.5, o1 + 0.02), P(x0 + 0.4, Y + 2.5, o1 + 0.02), pane, Kit.N_SOUTH)
	# the lamp block on top under a cap
	var cx := (x0 + x1) * 0.5
	var co := (o0 + o1) * 0.5
	_sbox(cx - 0.35, cx + 0.35, Y + h, Y + h + 0.6, co - 0.35, co + 0.35, _lamp_col(P(cx, Y + h + 0.3, co), 0.35), 0.4, "nsewb")
	_sbox(cx - 0.55, cx + 0.55, Y + h + 0.6, Y + h + 0.85, co - 0.55, co + 0.55, _sh("pier"), 0.5)


func _notices() -> void:
	var x0: float = NOTICE[0]
	var x1: float = NOTICE[1]
	var o0 := PIER_OUT
	var o1 := PIER_OUT + 0.45
	var g0 := Y + 0.8
	var g1 := g0 + 2.2
	var sh := _sh("pier")
	# two legs, the case, its hood
	_sbox(x0 + 0.3, x0 + 0.6, Y, g0, o0, o1 - 0.05, sh, 0.5)
	_sbox(x1 - 0.6, x1 - 0.3, Y, g0, o0, o1 - 0.05, sh, 0.5)
	_sbox(x0, x1, g0 - 0.2, g1 + 0.2, o0, o1, sh, 0.5, "sewtb")
	_sbox(x0 - 0.25, x1 + 0.25, g1 + 0.2, g1 + 0.45, o0, o1 + 0.5, sh, 0.5)
	# clean warm glass, brighter at the bottom, and the few posted bills on it (flat, dark)
	var gl := func(p: Vector3, _n: Vector3) -> Color:
		var t := clampf((p.y - g0) / (g1 - g0), 0.0, 1.0)
		return Color("#e8a85e").lerp(Color("#a86a36"), t)
	_face(P(x0 + 0.15, g0, o1 + 0.02), Vector3(x1 - x0 - 0.3, 0, 0), Vector3(0, g1 - g0, 0), Kit.N_SOUTH, gl, 0.6)
	var bill := Color("#4a3522")
	for r in [[0.35, 1.3, 0.35, 1.9], [1.55, 2.45, 0.25, 1.35], [1.55, 2.45, 1.5, 2.0], [2.75, 3.65, 0.45, 1.85]]:
		var a := x0 + float(r[0])
		var c := x0 + float(r[1])
		b.quad(P(a, g0 + float(r[2]), o1 + 0.04), P(c, g0 + float(r[2]), o1 + 0.04), P(c, g0 + float(r[3]), o1 + 0.04), P(a, g0 + float(r[3]), o1 + 0.04), bill, Kit.N_SOUTH)
	b.quad(P(x0 + 0.15, g0 + 1.05, o1 + 0.05), P(x1 - 0.15, g0 + 1.05, o1 + 0.05), P(x1 - 0.15, g0 + 1.17, o1 + 0.05), P(x0 + 0.15, g0 + 1.17, o1 + 0.05), Color("#3a2716"), Kit.N_SOUTH)


## The news kiosk against the parapet near the east opening: a closed cabin, a roof slab, its lit
## serving front toward the doors (west) with a counter, NEWS in small lit letters.
func _kiosk() -> void:
	var x0: float = KIOSK[0]
	var x1: float = KIOSK[1]
	var o0: float = KIOSK[2]
	var o1: float = KIOSK[3]
	var h := 2.5
	var sh := _sh("pier")
	_sbox(x0, x1, Y, Y + h, o0, o1, sh, 0.5, "nsewt")
	_sbox(x0 - 0.45, x1 + 0.3, Y + h, Y + h + 0.3, o0 - 0.4, o1 + 0.05, sh, 0.5)
	_sbox(x0 + 0.2, x1 - 0.2, Y + h + 0.3, Y + h + 0.95, o0, o1 - 0.3, _sh("deep"), 0.5, "nsewt")
	Letters.emit(b, "NEWS", P((x0 + x1) * 0.5, Y + h + 0.42, o0 - 0.03), Vector3(0, 0, -1), 0.42, Plan.LIT_HOT, {"wide": 1.1})
	Letters.emit(b, "NEWS", Vector3(x0 + 0.18, Y + h + 0.42, Z0 + (o0 + o1) * 0.5), Vector3(-1, 0, 0), 0.42, Plan.LIT_HOT, {"wide": 1.1})
	# the lit opening on the west side, and a counter ledge under it
	var ya := Y + 0.95
	var yb := Y + 2.15
	var hot := func(p: Vector3, _n: Vector3) -> Color:
		return Plan.LIT_HOT.lerp(Color("#d8944c"), clampf((p.y - ya) / (yb - ya), 0.0, 1.0))
	b.quad(Vector3(x0 - 0.02, ya, Z0 + o0 + 0.3), Vector3(x0 - 0.02, ya, Z0 + o1 - 0.3), Vector3(x0 - 0.02, yb, Z0 + o1 - 0.3), Vector3(x0 - 0.02, yb, Z0 + o0 + 0.3), hot, Kit.N_WEST)
	_sbox(x0 - 0.45, x0, ya - 0.18, ya, o0 + 0.2, o1 - 0.2, sh, 0.5)


# =====================================================================================
# the canopy
# =====================================================================================

func _canopy() -> void:
	var y0 := Y + Plan.CANOPY_Y
	var y1 := y0 + CANOPY_T
	var out := PIER_OUT + Plan.CANOPY_OUT
	var cw := CANOPY_HW
	var nx0: float = PYLON_X[0] - GAP
	var nx1: float = PYLON_X[1] + GAP
	var no0: float = PYLON_O[0] - GAP
	var no1: float = PYLON_O[1] + GAP
	var sh := _sh("pier")
	_sbox(-nx0, nx0, y0, y1, 0.0, out, sh, 1.2, "stb")
	for sg in [-1.0, 1.0]:
		var xa: float = minf(sg * nx0, sg * nx1)
		var xb: float = maxf(sg * nx0, sg * nx1)
		_sbox(xa, xb, y0, y1, 0.0, no0, sh, 1.2, "nsewtb")
		_sbox(xa, xb, y0, y1, no1, out, sh, 1.2, "nsewtb")
		var xc: float = minf(sg * nx1, sg * cw)
		var xd: float = maxf(sg * nx1, sg * cw)
		_sbox(xc, xd, y0, y1, 0.0, out, sh, 1.2, "nsewtb")
		# the middle piece's flank faces into the notch
		var xf: float = sg * nx0
		_face(P(xf, y0, no0), Vector3(0, 0, no1 - no0), Vector3(0, y1 - y0, 0), Vector3(sg, 0, 0), sh, 1.2)
	# one thin shadow joint along the front edge, under the letters
	b.quad(P(-cw, y0 + 0.3, out + 0.02), P(cw, y0 + 0.3, out + 0.02), P(cw, y0 + 0.55, out + 0.02), P(-cw, y0 + 0.55, out + 0.02), Plan.DEEP, Kit.N_SOUTH)
	# recessed downlight slots in the soffit: a dark frame, the lit slot, a warm falloff round it
	var sa: float = SLOT_O[0]
	var sb: float = SLOT_O[1]
	for s in SOFFIT_SLOTS:
		var xa := float(s[0])
		var xb := float(s[1])
		b.quad(P(xa - 0.2, y0 - 0.01, sa - 0.2), P(xb + 0.2, y0 - 0.01, sa - 0.2), P(xb + 0.2, y0 - 0.01, sb + 0.2), P(xa - 0.2, y0 - 0.01, sb + 0.2), Plan.DEEP, Kit.N_DOWN)
		b.quad(P(xa, y0 - 0.02, sa), P(xb, y0 - 0.02, sa), P(xb, y0 - 0.02, sb), P(xa, y0 - 0.02, sb), Plan.LIT_HOT, Kit.N_DOWN)
	if LIGHT_ON:
		var sk := func(p: Vector3) -> float:
			var v := 0.0
			for s in SOFFIT_SLOTS:
				var dx := maxf(maxf(float(s[0]) - p.x, p.x - float(s[1])), 0.0)
				var dz := maxf(maxf(Z0 + sa - p.z, p.z - Z0 - sb), 0.0)
				var d := Vector2(dx, dz).length()
				if d > 0.2:
					v = maxf(v, 0.45 * _smooth(1.0 - (d - 0.2) / 2.2))
			return v
		_wash(P(-14.0, y0 - 0.03, sa - 3.0), Vector3(28.0, 0, 0), Vector3(0, 0, sb - sa + 6.0), 56, 14, Plan.LIT, sk, 0.6)
	# the house name on the front edge: lit strokes, a soft wash round them on the stone
	var base_y := y0 + (CANOPY_T - NAME_H) * 0.5
	var opts := {"wide": 1.12, "track": 0.28}
	Letters.emit(b, Plan.NAME_HOUSE, P(0.0, base_y, out + 0.04), Vector3(0, 0, 1), NAME_H, Plan.LIT_HOT, opts)
	if LIGHT_ON:
		var wid := Letters.width(Plan.NAME_HOUSE, NAME_H, opts) * 0.5
		var kf := func(p: Vector3) -> float:
			var dx := maxf(absf(p.x) - wid, 0.0)
			var dy := absf(p.y - (base_y + NAME_H * 0.5))
			return 0.2 * _smooth(1.0 - dx / 2.0) * _smooth(1.0 - (dy - NAME_H * 0.3) / 1.4)
		_wash(P(-cw, y0, out + 0.02), Vector3(cw * 2.0, 0, 0), Vector3(0, CANOPY_T, 0), 48, 8, Plan.LIT, kf, 0.6)


# =====================================================================================
# the two lamp pylons
# =====================================================================================

func _pylons() -> void:
	var ly0 := _lamp_y0()
	var ly1 := ly0 + LAMP_H
	var top := Y + Plan.PYLON_H
	var o0: float = PYLON_O[0]
	var o1: float = PYLON_O[1]
	for sg in [-1.0, 1.0]:
		var xa: float = minf(sg * PYLON_X[0], sg * PYLON_X[1])
		var xb: float = maxf(sg * PYLON_X[0], sg * PYLON_X[1])
		_sbox(xa, xb, Y, ly0, o0, o1, _sh("pier"), 1.0, "nsewtb")
		# the lamp block: a plain glowing box, hottest in its middle
		var cx := (xa + xb) * 0.5
		var cy := (ly0 + ly1) * 0.5
		var lamp := func(p: Vector3, n: Vector3) -> Color:
			var u := absf(p.y - cy) / (LAMP_H * 0.5)
			var w := absf(p.x - cx) / ((xb - xa) * 0.5) if absf(n.z) > 0.5 else absf(p.z - Z0 - (o0 + o1) * 0.5) / ((o1 - o0) * 0.5)
			var r := clampf(maxf(u, w), 0.0, 1.0)
			var c := Plan.LIT_HOT.lerp(Plan.LIT, _smooth((r - 0.35) / 0.65))
			return c.lerp(Plan.LIT_HOT, 0.25 * clampf((cy - p.y) / (LAMP_H * 0.5), 0.0, 1.0))
		var ins := 0.15
		_sbox(xa + ins, xb - ins, ly0, ly1, o0 + ins, o1 - ins, lamp if LIGHT_ON else _sh("pier"), 0.7, "nsewtb")
		# the flat stone cap
		_sbox(xa - 0.2, xb + 0.2, ly1, top, o0 - 0.2, o1 + 0.2, _sh("pier"), 0.8, "nsewtb")
