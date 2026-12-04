extends RefCounted
## EAST GRAND ENTRY of the casino tower: the main way in from the city, on the EAST face at street
## level L4 (Plan.entry_y()), facing the plaza in lot E3 across the D|E canyon. Plan: the section
## "EAST GRAND ENTRY" at the end of tower/plan.gd. The shaft (tower/regions/shaft.gd) keeps
## Plan.entry_clear() free: the outer ring's central piers stop in this block's plinth.
##
## FORM (the casino's own vocabulary: tower/regions/portal.gd's nested arch, shaft.gd's rounded
## pier heads), all closed solids:
##   block   a round-headed portal block of the outer pier ring's depth: x ENTRY_BACK .. 60,
##           d +-ENTRY_HW, from entry_block_y0() (a plinth under the floor) up to entry_top(); a
##           giant pier with the arch cut out of it, standing in front of ring 1's tall piers.
##   arch    N_RINGS nested round-arch reveals stepping in and back from the 30 x 74 m outer arch
##           to the glass (9 x 30 m) on the back plane; a thin lighter line on each step's arris
##           and one warm brass inlay line round the outer arch.
##   glass   a column of warm glass, brightest at its foot, a sunburst of thin mullions above the
##           transom, verticals and the doors below it.
##   sign    CASINO in lit block capitals (press/letters.gd) on the band above the arch, over a
##           shallow ledge that hides its uplight (the band is washed warm from the foot).
##   head    a flat half-disc medallion and fan in the round head (giant ornament, unlit).
##   pylons  a lantern pylon on each side (on the outer ring's third piers): a tall lit lantern
##           of glass near its top, its light falling down its front.
##   stub    THE DOORSTEP STUB (contract): x 60 .. 66, d -8 .. 8, floor at entry_y(), slab 2 m on
##           a stepped corbel back to the plinth; solid parapets 1.25 m high, 0.7 m thick (inner
##           faces at d +-7.3) with a lighter cap strip, each joined at its west end into a short
##           parapet along the arch's open front edge (x 59.3 .. 60) that runs into the jamb;
##           the EAST END (x 66) is OPEN for the plaza's bridge.
## LIGHT: painted only (tower/light.gd): the glass and the doors light the reveals, the recess
## floor, the stub and the parapets' inner faces; the lanterns light the pylons; the sign's ledge
## washes the band. No engine lights, no pools, no windows.
## Axes: x east, d north (world z = -d), y up. The face frame of portal.gd's helpers (face 2,
## e = 0): s = d, o = x.

const Plan = preload("res://tower/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")
const Portal = preload("res://tower/regions/portal.gd")
const Letters = preload("res://press/letters.gd")

const N_RINGS := 7
const RING_D := 1.25          ## each reveal ring steps back this much
const RING_GROW := 1.5        ## ring sizes grow as u^RING_GROW from the glass out (as portal.gd)
const ARC_SEGS := 40
const GLASS_O := 0.06
const MULL_O := 0.1
const MULL_W := 0.16
const TRANSOM := 7.0          ## transom height above the floor (the sunburst's centre)
const DOOR_H := 4.6
const DOOR_HW := 3.2
const EDGE_W := 0.16          ## the lighter line along each step's inner arris
const EDGE_LIFT := 1.1
const BRASS_W := 0.32         ## the brass inlay round the outer arch
const SIGN_TEXT := "CASINO"
const SIGN_MAX_W := 32.0
const SIGN_MAX_H := 7.0
const LEDGE_OUT := 1.6        ## the sign's ledge: how far it stands out ...
const LEDGE_H := 0.9          ## ... and its height
const LANTERN := [36.0, 48.0] ## the pylon lantern's glass: y above the floor
const LANTERN_HW := 1.9
const LANTERN_REACH := 12.0
const LANTERN_S := 2.0
const PAR_CAP := 0.16         ## parapet cap strip height ...
const PAR_CAP_O := 0.05       ## ... and how far it stands proud of the wall on both sides
const LIGHT_FOG := 0.45       ## fog weight of painted light (as portal.gd)
const FLOOR_GAIN := 0.38      ## the floor takes less of the glass than the stone (it lies flat)

## the sky gradient of the shaft (shaft.gd AMB_KNOTS, then x1 at portal_y0()), so the block's
## stone meets the piers round it
const AMB_KNOTS := [[-220.0, 0.58], [-60.0, 0.62], [60.0, 0.7], [150.0, 0.8], [250.0, 0.9]]

var PIER_X: Color = Plan.PIER.lightened(0.05)   ## east fronts (shaft.gd PIER_X_HI)
var PIER_NS: Color = Plan.PIER                   ## faces looking north / south
const INTRADOS := Plan.DEEP
const FLOOR := Color("#1c262a")                   ## portal.gd FLOOR
const CAP := Color("#4d6168")                     ## the parapets' lighter cap strip
const LIP := Color("#6a5a46")                     ## portal.gd FASCIA_LIP: the stub's bronze nosing
const BRASS := Color("#b47a42")
const MULLION := Color("#2a1f15")
const GLASS_HOT := Color("#ffcd7c")
const GLASS_MID := Color("#eb9a44")
const GLASS_LOW := Color("#a8662e")
const GLASS_TOP := Color("#6a4426")
const SIGN_COL := Color("#f6c27a")
const SIGN_SIDE := Color("#7a5632")
const MEDAL := Color("#24343b")

var b
var P   ## a portal.gd instance: its face-frame prism / box helpers (_prism, _wq, _strip)
var YF := 244.0
var A: Array = []
var YS: Array = []
var RO: Array = []
var srcs: Array = []    ## tower/light.gd area sources: glass, doors, the sign's uplight
var psrcs: Array = []   ## tower/paint.gd segment sources: the two lanterns


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	b.light = 0.0
	P = Portal.new()
	P.b = b
	_layout()
	_block()
	_rings()
	_glass()
	_sign()
	_medallion()
	for sg in [-1.0, 1.0]:
		_pylon(sg)
	_stub()
	P.b = null
	P = null


# =====================================================================================
# layout and light
# =====================================================================================

func _layout() -> void:
	YF = Plan.entry_y()
	A.clear()
	YS.clear()
	RO.clear()
	for k in N_RINGS + 1:
		var u := pow(1.0 - float(k) / float(N_RINGS), RING_GROW)
		var a := lerpf(Plan.ENTRY_GLASS_HW, Plan.ENTRY_ARCH_HW, u)
		var crown := lerpf(Plan.ENTRY_GLASS_H, Plan.ENTRY_ARCH_H, u)
		A.append(a)
		YS.append(YF + crown - a)
	for k in N_RINGS:
		RO.append(Plan.ENTRY_FRONT - float(k + 1) * RING_D)
	_sources()


## The painted sources: the glass, the doors, the sign's uplight, the two lanterns.
func _sources() -> void:
	srcs.clear()
	var a: float = A[N_RINGS]
	var gh := Plan.ENTRY_GLASS_H
	var gx := Plan.ENTRY_BACK + GLASS_O
	srcs.append(Light.area(Vector3(gx, YF + gh * 0.4, 0.0), Kit.N_EAST, Vector3(0, 0, a), Vector3(0, gh * 0.4, 0), 1.3, 8.5))
	srcs.append(Light.area(Vector3(gx, YF + DOOR_H * 0.5, 0.0), Kit.N_EAST, Vector3(0, 0, DOOR_HW), Vector3(0, DOOR_H * 0.5, 0), 0.8, 4.0))
	# the sign's uplight: a trough on the ledge, shining up the band
	var ly := _ledge_y() + LEDGE_H
	srcs.append(Light.area(Vector3(Plan.ENTRY_FRONT + LEDGE_OUT * 0.5, ly + 0.05, 0.0), Vector3.UP, Vector3(0, 0, 15.5), Vector3(LEDGE_OUT * 0.4, 0, 0), 1.2, 3.2, Vector2(1.0, 1.0)))
	# the lanterns: segment sources a little in front of their glass (tower/paint.gd), so they
	# light the pylon's own front below and beside them
	psrcs.clear()
	for sg in [-1.0, 1.0]:
		var dm: float = (float(Plan.ENTRY_PYLON_D[0]) + float(Plan.ENTRY_PYLON_D[1])) * 0.5 * sg
		var lx := Plan.ENTRY_PYLON_X + 0.9
		psrcs.append(Paint.segment(W(lx, YF + LANTERN[0] + 0.5, dm), W(lx, YF + LANTERN[1] - 1.0, dm), LANTERN_REACH, LANTERN_S, Plan.LIT))


## The light sources, for figures (actors) standing in this light.
func light_sources() -> Array:
	_layout()
	return srcs


func _amb(y: float) -> float:
	var ks: Array = AMB_KNOTS.duplicate()
	ks.append([Plan.portal_y0(), 1.0])
	if y <= float(ks[0][0]):
		return float(ks[0][1])
	for i in range(1, ks.size()):
		var y1: float = ks[i][0]
		if y <= y1:
			var y0: float = ks[i - 1][0]
			return lerpf(float(ks[i - 1][1]), float(ks[i][1]), (y - y0) / maxf(y1 - y0, 1e-3))
	return 1.0


## Stone: base by facing (east fronts, north / south sides), x the shaft's sky gradient, faces
## looking up or down DEEP, then the warm light of the sources. gain scales the light.
func stone(p: Vector3, n: Vector3, front := Color(0, 0, 0, 0), gain := 1.0) -> Color:
	var base: Color
	if absf(n.y) > 0.6:
		base = Plan.DEEP
	elif front.a > 0.0 and n.x > 0.7:
		base = front
	else:
		base = PIER_X if absf(n.x) > absf(n.z) else PIER_NS
	var c := Paint.shade(base, _amb(p.y), psrcs, p, n)
	return Light.lit(c, p, n, srcs, gain)


func _st(front := Color(0, 0, 0, 0), gain := 1.0) -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		return stone(p, n, front, gain)


func _lit(base: Color, gain := 1.0, nf := Vector3.ZERO) -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		return Light.lit(base, p, n if nf == Vector3.ZERO else nf, srcs, gain)


static func W(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d)


# =====================================================================================
# the block: plinth, slab with the outer arch and the round head, back plate
# =====================================================================================

func _ledge_y() -> float:
	return YF + Plan.ENTRY_ARCH_H + 1.6


func _head_line(hw: float, hs: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, ARC_SEGS + 1):
		var th := PI * float(i) / float(ARC_SEGS)
		out.append(Vector2(hw * cos(th), hs + hw * sin(th)))
	return out


## Arch outline (s, y) from (-a, YF) up, over the half circle, down to (a, YF) (or reversed).
func _arch_line(a: float, ys: float, left_to_right: bool) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(-a, YF), Vector2(-a, ys)])
	for i in range(1, ARC_SEGS):
		var th := PI - PI * float(i) / float(ARC_SEGS)
		out.append(Vector2(a * cos(th), ys + a * sin(th)))
	out.append(Vector2(a, ys))
	out.append(Vector2(a, YF))
	if not left_to_right:
		out.reverse()
	return out


func _block() -> void:
	var hw := Plan.ENTRY_HW
	var x0 := Plan.ENTRY_BACK
	var x1 := Plan.ENTRY_FRONT
	var y0 := Plan.entry_block_y0()
	var hs := Plan.entry_head_y()
	var st := _st()
	# plinth under the floor: front (a step darker, so the stub and its corbel read in front of
	# it), sides, bottom (its top is the floor, drawn below)
	P._wq(W(x1, y0, hw), W(x1, y0, -hw), W(x1, YF, -hw), W(x1, YF, hw), _st(PIER_X.lerp(Plan.DEEP, 0.4)), Kit.N_EAST, 2.0)
	P._wq(W(x0, y0, hw), W(x1, y0, hw), W(x1, YF, hw), W(x0, YF, hw), st, Kit.N_NORTH, 2.0)
	P._wq(W(x0, y0, -hw), W(x1, y0, -hw), W(x1, YF, -hw), W(x0, YF, -hw), st, Kit.N_SOUTH, 2.0)
	b.quad(W(x0, y0, -hw), W(x1, y0, -hw), W(x1, y0, hw), W(x0, y0, hw), Plan.DEEP, Kit.N_DOWN)
	# the floor: in the arch opening a fine grid (the glass' light), under the slab plain
	var a0: float = A[0]
	var fl := _lit(FLOOR, FLOOR_GAIN, Vector3.UP)
	b.fog = LIGHT_FOG
	P._wq(W(x0, YF, -a0), W(x1, YF, -a0), W(x1, YF, a0), W(x0, YF, a0), fl, Kit.N_UP, 1.0)
	b.fog = 1.0
	for sg in [-1.0, 1.0]:
		b.quad(W(x0, YF, sg * a0), W(x1, YF, sg * a0), W(x1, YF, sg * hw), W(x0, YF, sg * hw), Plan.DEEP, Kit.N_UP)
	# the slab: the outline with the outer arch cut out of it, x0 .. x1
	var slab := PackedVector2Array([Vector2(-hw, YF)])
	slab.append_array(_arch_line(A[0], YS[0], true))
	slab.append(Vector2(hw, YF))
	slab.append_array(_head_line(hw, hs))
	var slab_col := func(n2: Vector2, m: Vector2):
		if n2.y < -0.7 and absf(m.y - YF) < 0.01:
			return null   # sits on the plinth
		var outer := absf(m.x) > hw - 0.01 or (m.y > hs and Vector2(m.x, m.y - hs).length() > hw - 0.5)
		if outer:
			return st
		return _st(INTRADOS)
	P._prism(2, 0.0, slab, x0, x1, st, slab_col)
	# the back plate behind the whole outline (closes the block; it faces ring 1's piers)
	var back := PackedVector3Array()
	var outline := PackedVector2Array([Vector2(-hw, y0), Vector2(hw, y0)])
	outline.append_array(_head_line(hw, hs))
	for q in outline:
		back.append(W(x0, q.y, q.x))
	b.poly(back, Plan.DEEP, Kit.N_WEST)
	# the brass inlay round the outer arch, and the lighter arris line
	_arch_strip(A[0], YS[0], x1 + 0.03, BRASS_W, _lit(BRASS, 0.6, Kit.N_EAST), true)


## A strip of width w just outside the arch line (a, ys) on the plane x, from the floor round.
func _arch_strip(a: float, ys: float, x: float, w: float, sh, warm := false) -> void:
	var line := _arch_line(a, ys, true)
	if warm:
		b.fog = LIGHT_FOG
	for j in line.size() - 1:
		var p0: Vector2 = line[j]
		var p1: Vector2 = line[j + 1]
		if absf(p0.y - YF) < 0.01 and absf(p1.y - YF) < 0.01:
			continue
		var q0 := _out_of(p0, a, ys, w)
		var q1 := _out_of(p1, a, ys, w)
		var segs := maxi(1, int(ceil(p0.distance_to(p1) / 2.0)))
		for i in segs:
			var t0 := float(i) / segs
			var t1 := float(i + 1) / segs
			var a0 := p0.lerp(p1, t0)
			var a1 := p0.lerp(p1, t1)
			var b0 := q0.lerp(q1, t0)
			var b1 := q0.lerp(q1, t1)
			b.quad(W(x, a0.y, a0.x), W(x, a1.y, a1.x), W(x, b1.y, b1.x), W(x, b0.y, b0.x), sh, Kit.N_EAST)
	b.fog = 1.0


static func _out_of(p: Vector2, a: float, ys: float, w: float) -> Vector2:
	if p.y <= ys + 0.001:
		return Vector2(p.x + signf(p.x) * w, p.y)
	var d := Vector2(p.x, p.y - ys)
	return Vector2(0.0, ys) + d * ((a + w) / maxf(d.length(), 1e-4))


# =====================================================================================
# the reveal rings
# =====================================================================================

## Front tone of ring k: PIER outside to DEEP at the glass, every other step a shade darker.
func _ring_front(k: int) -> Color:
	var t := float(k) / float(N_RINGS - 1)
	var c: Color = PIER_X.lerp(Plan.DEEP, pow(t, 0.8))
	if k % 2 == 1:
		c = c.lerp(Plan.DEEP, 0.3)
	return c


func _rings() -> void:
	for k in N_RINGS:
		var ring := _arch_line(A[k], YS[k], true)
		ring.append_array(_arch_line(A[k + 1], YS[k + 1], false))
		var ak: float = A[k]
		var ysk: float = YS[k]
		var intr := _st(INTRADOS)
		var ring_col := func(n2: Vector2, m: Vector2):
			if n2.y < -0.7 and absf(m.y - YF) < 0.01:
				return null
			# the outer boundary lies against the slab's / the outer ring's intrados: not drawn
			var r_out := absf(m.x) if m.y <= ysk else Vector2(m.x, m.y - ysk).length()
			if r_out > ak - 0.05 and (n2.x * m.x > 0.0 or (m.y > ysk and n2.dot(Vector2(m.x, m.y - ysk)) > 0.0)):
				return null
			return intr
		var front := _ring_front(k)
		P._prism(2, 0.0, ring, Plan.ENTRY_BACK, RO[k], _st(front), ring_col)
		# the lighter line along the step's inner arris (it catches the glass' light)
		var l := front.srgb_to_linear()
		var lifted := Color(l.r * (1.0 + EDGE_LIFT), l.g * (1.0 + EDGE_LIFT), l.b * (1.0 + EDGE_LIFT)).linear_to_srgb()
		_arch_strip(A[k + 1], YS[k + 1], float(RO[k]) + 0.025, EDGE_W, _st(lifted), false)


# =====================================================================================
# glass: painted gradient + flat mullions, the doors at its foot
# =====================================================================================

func _in_glass(s: float, y: float) -> bool:
	var a: float = A[N_RINGS]
	var ys: float = YS[N_RINGS]
	if absf(s) > a or y < YF:
		return false
	if y <= ys:
		return true
	return s * s + (y - ys) * (y - ys) <= a * a


func _ray_len(c: Vector2, dir: Vector2) -> float:
	var t := 0.0
	while t < 60.0 and _in_glass(c.x + dir.x * (t + 0.05), c.y + dir.y * (t + 0.05)):
		t += 0.05
	return t


func _glass() -> void:
	var a: float = A[N_RINGS]
	var ys: float = YS[N_RINGS]
	var gh := ys + a - YF
	var e := Plan.ENTRY_BACK
	var outline := _arch_line(a, ys, true)
	var base := Vector2(0.0, YF)
	var col := func(q: Vector3, _n: Vector3) -> Color:
		var s := -q.z
		var u := Vector2(s / (a * 1.6), (q.y - YF) / gh).length()
		if u < 0.3:
			return GLASS_HOT.lerp(GLASS_MID, u / 0.3)
		if u < 0.65:
			return GLASS_MID.lerp(GLASS_LOW, (u - 0.3) / 0.35)
		return GLASS_LOW.lerp(GLASS_TOP, clampf((u - 0.65) / 0.35, 0.0, 1.0))
	b.fog = LIGHT_FOG
	var rings := [0.0, 0.1, 0.2, 0.32, 0.46, 0.62, 0.8, 1.0]
	for j in outline.size() - 1:
		var p0: Vector2 = outline[j]
		var p1: Vector2 = outline[j + 1]
		for r in rings.size() - 1:
			var u0: float = rings[r]
			var u1: float = rings[r + 1]
			var q00 := base.lerp(p0, u0)
			var q01 := base.lerp(p1, u0)
			var q10 := base.lerp(p0, u1)
			var q11 := base.lerp(p1, u1)
			var w00 := W(e + GLASS_O, q00.y, q00.x)
			var w01 := W(e + GLASS_O, q01.y, q01.x)
			var w10 := W(e + GLASS_O, q10.y, q10.x)
			var w11 := W(e + GLASS_O, q11.y, q11.x)
			if r == 0:
				b.tri(w00, w10, w11, col, Kit.N_EAST)
			else:
				b.quad(w00, w10, w11, w01, col, Kit.N_EAST)
	b.fog = 1.0
	# mullions: frame, transom, sunburst rays and two arcs above it, verticals and doors below
	var yt := YF + TRANSOM
	var c := Vector2(0.0, yt)
	for j in outline.size() - 1:
		P._strip(2, e, outline[j], outline[j + 1], MULL_W * 1.8)
	P._strip(2, e, Vector2(-a, yt), Vector2(a, yt), MULL_W * 1.3)
	var n_rays := 12
	for i in range(1, n_rays):
		var th := PI * float(i) / float(n_rays)
		var dir := Vector2(cos(th), sin(th))
		P._strip(2, e, c + dir * 1.2, c + dir * _ray_len(c, dir), MULL_W)
	for rr in [1.2, 0.42 * (ys + a - yt), 0.72 * (ys + a - yt)]:
		var prev := Vector2.ZERO
		for i in 33:
			var th := PI * float(i) / 32.0
			var dir := Vector2(cos(th), sin(th))
			var q: Vector2 = c + dir * minf(rr, _ray_len(c, dir))
			if i > 0:
				P._strip(2, e, prev, q, MULL_W)
			prev = q
	for sv in [-a * 0.82, a * 0.82]:
		P._strip(2, e, Vector2(sv, YF), Vector2(sv, yt), MULL_W)
	for sv in [-DOOR_HW, -DOOR_HW * 0.5, 0.0, DOOR_HW * 0.5, DOOR_HW]:
		P._strip(2, e, Vector2(sv, YF), Vector2(sv, YF + DOOR_H), MULL_W * 1.4)
	P._strip(2, e, Vector2(-DOOR_HW, YF + DOOR_H), Vector2(DOOR_HW, YF + DOOR_H), MULL_W * 1.4)


# =====================================================================================
# the sign: CASINO in lit capitals on the band above the arch, a ledge with its uplight
# =====================================================================================

func _sign() -> void:
	var x1 := Plan.ENTRY_FRONT
	var ly := _ledge_y()
	var lhw := Plan.ENTRY_HW - 2.5
	# the ledge: a closed box standing out of the band (its back sits in the slab)
	var st := _st()
	var lx := x1 + LEDGE_OUT
	b.quad(W(lx, ly, lhw), W(lx, ly, -lhw), W(lx, ly + LEDGE_H, -lhw), W(lx, ly + LEDGE_H, lhw), _lit(LIP, 1.6, Kit.N_EAST), Kit.N_EAST)
	b.quad(W(x1, ly, lhw), W(lx, ly, lhw), W(lx, ly + LEDGE_H, lhw), W(x1, ly + LEDGE_H, lhw), st, Kit.N_NORTH)
	b.quad(W(x1, ly, -lhw), W(lx, ly, -lhw), W(lx, ly + LEDGE_H, -lhw), W(x1, ly + LEDGE_H, -lhw), st, Kit.N_SOUTH)
	b.quad(W(x1, ly + LEDGE_H, -lhw), W(lx, ly + LEDGE_H, -lhw), W(lx, ly + LEDGE_H, lhw), W(x1, ly + LEDGE_H, lhw), Plan.DEEP, Kit.N_UP)
	b.quad(W(x1, ly, -lhw), W(lx, ly, -lhw), W(lx, ly, lhw), W(x1, ly, lhw), Plan.DEEP, Kit.N_DOWN)
	# the letters: sized to the band, standing a little proud, lit
	var h := minf(SIGN_MAX_H, SIGN_MAX_W / maxf(Letters.width(SIGN_TEXT, 1.0), 0.01))
	var base_y := ly + LEDGE_H + 1.2
	b.fog = LIGHT_FOG
	Letters.emit(b, SIGN_TEXT, W(x1 + 0.02, base_y, 0.0), Kit.N_EAST, h, SIGN_COL, {"depth": 0.35, "side": SIGN_SIDE})
	b.fog = 1.0


# =====================================================================================
# the head: a flat half-disc medallion with a fan of broad flutes (giant ornament, unlit stone)
# =====================================================================================

func _medallion() -> void:
	var hs := Plan.entry_head_y()
	var r0 := Plan.ENTRY_HW - 4.0
	var x := Plan.ENTRY_FRONT
	# a raised half disc (0.5 proud) and, on it, five broad fan blades (0.5 more), each a closed
	# prism through portal.gd's helper; the blade gaps show the disc
	var pd := _closed_ccw(_head_line(r0, hs + 0.8))
	var st := _st(MEDAL)
	P._prism(2, 0.0, pd, x - 0.3, x + 0.5, st, func(_n2, _m): return st)
	var n_bl := 5
	var gap := deg_to_rad(5.0)
	for i in n_bl:
		var a0 := PI * float(i) / n_bl + gap * 0.5
		var a1 := PI * float(i + 1) / n_bl - gap * 0.5
		var blade := PackedVector2Array([Vector2(0.0, hs + 0.8) + Vector2(cos(a0), sin(a0)) * 2.4])
		for k in 9:
			var a := lerpf(a0, a1, float(k) / 8.0)
			blade.append(Vector2(0.0, hs + 0.8) + Vector2(cos(a), sin(a)) * (r0 - 1.6))
		blade.append(Vector2(0.0, hs + 0.8) + Vector2(cos(a1), sin(a1)) * 2.4)
		blade = _closed_ccw(blade)
		P._prism(2, 0.0, blade, x + 0.4, x + 1.0, _st(), func(_n2, _m): return _st())


static func _closed_ccw(poly: PackedVector2Array) -> PackedVector2Array:
	var area := 0.0
	for i in poly.size():
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % poly.size()]
		area += p0.x * p1.y - p1.x * p0.y
	if area < 0.0:
		poly.reverse()
	return poly


# =====================================================================================
# the lantern pylons
# =====================================================================================

func _pylon(sg: float) -> void:
	var da: float = float(Plan.ENTRY_PYLON_D[0]) * sg
	var db: float = float(Plan.ENTRY_PYLON_D[1]) * sg
	var d0 := minf(da, db)
	var d1 := maxf(da, db)
	var x0 := Plan.HALF_SHAFT_B + 0.6
	var x1 := Plan.ENTRY_PYLON_X
	var y0 := YF - 8.0
	var y1 := YF + Plan.ENTRY_PYLON_H
	_box(x0, x1, y0, y1, d0, d1, _st(), true)
	# two blunt setbacks
	_box(x0 + 0.8, x1 - 0.9, y1, y1 + 2.6, d0 + 0.7, d1 - 0.7, _st(), false)
	_box(x0 + 1.6, x1 - 1.8, y1 + 2.6, y1 + 4.4, d0 + 1.4, d1 - 1.4, _st(), false)
	# the lantern: a tall pane of warm glass in the front, a few bars
	var dm := (d0 + d1) * 0.5
	var bl := W(x1 + GLASS_O, YF + LANTERN[0], dm - LANTERN_HW)
	var br := W(x1 + GLASS_O, YF + LANTERN[0], dm + LANTERN_HW)
	var up := Vector3(0, LANTERN[1] - LANTERN[0], 0)
	b.view_origin = bl + Kit.N_EAST * 1000.0
	b.window(bl, br, br + up, bl + up, {"color": Plan.LIT, "cols": 2, "rows": 5, "bar": 0.012,
		"intensity": 1.0, "bottom_boost": 0.35, "top_dim": 0.3, "mullion": 0.2, "fog": 0.0})


## Closed axis-aligned box with faces cut into ~1 m cells (smooth painted light); bottom optional.
func _box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, bottom: bool) -> void:
	P._wq(W(x1, y0, d0), W(x1, y0, d1), W(x1, y1, d1), W(x1, y1, d0), sh, Kit.N_EAST, 1.0)
	P._wq(W(x0, y0, d1), W(x0, y0, d0), W(x0, y1, d0), W(x0, y1, d1), sh, Kit.N_WEST, 4.0)
	P._wq(W(x0, y0, d1), W(x1, y0, d1), W(x1, y1, d1), W(x0, y1, d1), sh, Kit.N_NORTH, 1.5)
	P._wq(W(x0, y0, d0), W(x1, y0, d0), W(x1, y1, d0), W(x0, y1, d0), sh, Kit.N_SOUTH, 1.5)
	b.quad(W(x0, y1, d0), W(x1, y1, d0), W(x1, y1, d1), W(x0, y1, d1), Plan.DEEP, Kit.N_UP)
	if bottom:
		b.quad(W(x0, y0, d0), W(x1, y0, d0), W(x1, y0, d1), W(x0, y0, d1), Plan.DEEP, Kit.N_DOWN)


# =====================================================================================
# THE DOORSTEP STUB (contract): slab, stepped corbel, parapets
# =====================================================================================

func _stub() -> void:
	var x0 := Plan.STUB_X0
	var x1 := Plan.STUB_X1
	var hw := Plan.STUB_HW
	var ys := YF - Plan.STUB_SLAB
	var st := _st()
	# the slab: floor (lit grid), sides, the open end's face with a bronze nosing, soffit
	b.fog = LIGHT_FOG
	P._wq(W(x0, YF, -hw), W(x1, YF, -hw), W(x1, YF, hw), W(x0, YF, hw), _lit(FLOOR, FLOOR_GAIN, Vector3.UP), Kit.N_UP, 1.0)
	b.fog = 1.0
	P._wq(W(x0, ys, hw), W(x1, ys, hw), W(x1, YF, hw), W(x0, YF, hw), st, Kit.N_NORTH, 1.0)
	P._wq(W(x0, ys, -hw), W(x1, ys, -hw), W(x1, YF, -hw), W(x0, YF, -hw), st, Kit.N_SOUTH, 1.0)
	b.quad(W(x1, ys, -hw), W(x1, ys, hw), W(x1, YF - 0.2, hw), W(x1, YF - 0.2, -hw), st, Kit.N_EAST)
	b.quad(W(x1, YF - 0.2, -hw), W(x1, YF - 0.2, hw), W(x1, YF, hw), W(x1, YF, -hw), _lit(LIP, 1.6, Kit.N_EAST), Kit.N_EAST)
	b.quad(W(x0, ys, -hw), W(x1, ys, -hw), W(x1, ys, hw), W(x0, ys, hw), Plan.DEEP, Kit.N_DOWN)
	# the stepped corbel back to the plinth: three steps, each shorter, narrower and lower
	var steps := [[4.6, 0.6, 3.2], [3.1, 1.3, 3.6], [1.6, 2.0, 4.2]]   # [out, inset, height]
	var yt := ys
	for s in steps:
		var hh: float = s[2]
		_box(x0, x0 + float(s[0]), yt - hh, yt, -hw + float(s[1]), hw - float(s[1]), st, true)
		yt -= hh
	# the parapets: along the stub (x 59.3 .. 66, inner faces at d +-7.3), joined at the west end
	# into a run along the arch's open front edge (x 59.3 .. 60) that ends in the outer jamb
	var t := Plan.STUB_PARAPET_T
	var a0: float = A[0]
	for sg in [-1.0, 1.0]:
		var di: float = sg * (hw - t)
		var dout: float = sg * hw
		var dj: float = sg * a0
		_parapet(x0 - t, x1, minf(di, dout), maxf(di, dout), true)
		_parapet(x0 - t, x0, minf(dout, dj), maxf(dout, dj), false)


## A solid parapet run x0..x1, d0..d1 on the floor: a wall with a thin lighter cap strip a little
## proud on both long sides (flush at the open east end and at the jamb). along_x: the run's long
## axis is x (else d).
func _parapet(x0: float, x1: float, d0: float, d1: float, along_x: bool) -> void:
	var h := Plan.STUB_PARAPET_H
	var yb := YF + h - PAR_CAP
	var sh := _st(Color(0, 0, 0, 0), 1.0)
	_box(x0, x1, YF, yb, d0, d1, sh, false)
	var co := PAR_CAP_O
	var cap := _lit(CAP, 0.8)
	if along_x:
		_cap_box(x0 - co, x1, yb, YF + h, d0 - co, d1 + co, cap)
	else:
		_cap_box(x0 - co, x1 + co, yb, YF + h, d0, d1, cap)


func _cap_box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh) -> void:
	P._wq(W(x1, y0, d0), W(x1, y0, d1), W(x1, y1, d1), W(x1, y1, d0), sh, Kit.N_EAST, 1.0)
	P._wq(W(x0, y0, d1), W(x0, y0, d0), W(x0, y1, d0), W(x0, y1, d1), sh, Kit.N_WEST, 1.0)
	P._wq(W(x0, y0, d1), W(x1, y0, d1), W(x1, y1, d1), W(x0, y1, d1), sh, Kit.N_NORTH, 1.0)
	P._wq(W(x0, y0, d0), W(x1, y0, d0), W(x1, y1, d0), W(x0, y1, d0), sh, Kit.N_SOUTH, 1.0)
	P._wq(W(x0, y1, d0), W(x1, y1, d0), W(x1, y1, d1), W(x0, y1, d1), sh, Kit.N_UP, 1.0)
	b.quad(W(x0, y0, d0), W(x1, y0, d0), W(x1, y0, d1), W(x0, y0, d1), Plan.DEEP, Kit.N_DOWN)
