extends RefCounted
## PORTAL band of scene "tower": the casino tier, Plan.portal_y0() .. Plan.crown_y0(), all four
## faces. Reference: tower/reference/concept_exterior.png, its LEFT half (the casino entrance with
## the terrace, seen close).
##
## Built as closed flat-coloured solids (one colour per face, no lights, no textures):
##   core        a square block of half width HALF_CASINO - REVEAL (the plane the glass sits on);
##   face slabs  one per face, REVEAL deep, from the terrace floor to crown_y0, with the round
##               arch opening cut out of it (N/S slabs run the full width, E/W ones between them);
##   reveals     N_RINGS nested round-arch rings stepping inward and back (each a flat step);
##   glass       the round-arched window in the innermost arch: a painted warm gradient, brightest
##               at the bottom centre, with a sunburst of thin flat mullions (rays + two arcs) above
##               the transom, verticals and the doors below it;
##   plinth      the band below the terrace floor (portal_y0 .. terrace_y), full width;
##   piers       tall piers beside the arch on every face, one lit vertical recess strip (front);
##   terrace     (front only) a half-round balcony on a half-round cove corbel that sweeps down and
##               back into a half-round pier standing on the shaft's setback at portal_y0; painted
##               light wedges on its floor; a rail of two flat rails on slim posts round the open
##               edge, ending in the piers on both sides (no rail across the doors);
##   palm        one flat potted palm silhouette beside the door.
## Figures: tower/actors/terrace_people.gd (the game's rig, static).
##
## Face frame (as openworld/gen/place_kit.gd): f 0 north, 1 south (the front), 2 east, 3 west;
## e = the signed wall plane (d for N/S, x for E/W), s along the face, o out from it, y up.

const Plan = preload("res://tower/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")

# ---- local dimensions (m) -------------------------------------------------------------------
const REVEAL := 8.0          ## depth of the face slab in front of the core (= the giant arch's total depth)
const N_RINGS := 8           ## nested reveal rings between the giant outer arch and the glass
const RING_D := 0.85         ## each ring steps back this much
const RING_GROW := 1.5       ## ring sizes grow as u^RING_GROW from the window out: small steps near the
                             ## window (human scale), big steps outside (the giant order)
const GLASS_O := 0.06        ## glass plane in front of the core
const MULL_O := 0.1          ## mullion plane in front of the core
const MULL_W := 0.11         ## mullion width
const TRANSOM_K := 0.36      ## transom height as a fraction of GLASS_H (the sunburst's centre)
const DOOR_H := 3.0
const DOOR_HW := 1.45
const SLAB_T := 1.5          ## terrace slab thickness (fascia height)
const LIP_H := 0.14          ## lit lip at the top of the fascia
const PIER_R := 4.0          ## the square pier under the corbel: half width and projection (flush with the shaft)
const CORBEL_H := 9.0        ## the corbel's height under the slab (two coves, the second nested inside)
const RAIL_H := 1.05
const RAIL_MID := 0.55
const RAIL_T := 0.06         ## rail strip height
const RAIL_W := 0.05         ## rail strip thickness
const POST_W := 0.06
const POST_GAP := 2.0
const RAIL_IN := 0.35        ## rail line inside the terrace edge
## organ-pipe piers outside the giant arch: [s0, s1, top below crown_y0, proud], stepping down
## and back toward the corners; a warm slot in the first gap
const PIPES := [[26.0, 29.0, 3.0, 3.0], [29.8, 32.8, 16.0, 2.2], [33.6, 35.9, 30.0, 1.4]]
const ARC_SEGS := 40
const REV_SEGS := 48         ## half-round terrace / corbel segments

# ---- colours: FINAL values on screen (the tower scene has no fog), sampled from the reference
# (python tools/sample.py with DECO_CONCEPT=tower/reference/concept_exterior.png) ------------------
const WALL := Plan.WALL               # faces looking N/S (shared with the shaft / crown bands)
const WALL_X := Plan.WALL_X           # faces looking E/W
const ROOF := Plan.DEEP
const INTRADOS_COLD := Plan.DEEP
const INTRADOS_WARM := Color("#8a5a30")   # the inner reveals catch the window (ref's lit strips)
const FLOOR := Color("#1c262a")
const FASCIA := Plan.WALL
const FASCIA_LIP := Color("#6a5a46")
const SOFFIT := Plan.DEEP
const CORBEL_TOP := Color("#1a272c")
const CORBEL_BOT := Plan.PIER
const PIER_FRONT := Plan.PIER
const PIER_SIDE := Color("#172328")
const MULLION := Color("#2a1f15")
const RAIL := Color("#5a4c3a")
const PALM := Color("#0c100f")
const POT := Color("#10161a")
# warm light (ref glass #f4b05a at the foot, #d08b3e, #a36834, #785331 high up)
const GLASS_HOT := Color("#ffcd7c")   # behind the doors: yellow-amber (ref #e4933f .. #f0b060)
const GLASS_MID := Color("#eb9a44")
const GLASS_LOW := Color("#a8662e")
const GLASS_TOP := Color("#6a4426")   # high in the fan (ref #6f4727)
const SLOT_BOT := Plan.LIT
const SLOT_TOP := Color("#5a4632")
const WASH_HOT := Color("#e9a45c")
const WASH_MID := Color("#9a6c40")
const WASH_FAR := Color("#40382e")
const WASH_SHADOW := Color("#26282a")
const LIGHT_FOG := 0.45      ## fog weight of painted light (it keeps its warmth with distance)

# ---- painted light (tower/light.gd): the sources and the stone's own tone ----------------------
## sources per face: the glass (front full, the other three faces weaker), the doors (front), the
## lit slots between the first two organ pipes. [intensity, reach m]
const SRC_GLASS := [1.15, 6.0]
const SRC_GLASS_SIDE := 0.6       ## the three other faces' glass, relative to the front
const SRC_DOOR := [0.7, 2.6]
const SRC_SLOT := [1.25, 2.2]
## the unlit stone: extra linear brightness by height above the terrace floor (darker below the
## floor, lighter up the arch), faded out toward both seams (portal_y0, crown_y0)
const LIFT := [[-34.0, -0.1], [-4.0, 0.0], [10.0, 0.3], [50.0, 0.75]]
const SEAM_FADE_LO := 16.0        ## m above portal_y0 over which the stone tone fades in
const SEAM_FADE_HI := 22.0        ## m below crown_y0 over which it fades out
const EDGE_W := 0.14              ## the thin lighter line along each arch step's inner arris
const EDGE_LIFT := 1.25           ## its extra linear brightness over the step's front
const SUB := 2.0                  ## max edge length (m) of subdivided faces (smooth gradients)
const CELL := Vector2(4.0, 2.5)   ## grid (s, y) the flat caps are cut into
const LIP_GAIN := 2.2            ## the terrace's bronze nosing and rail: polished, they catch more
const BOUNCE := 0.07              ## the warm bounce on the corbel's upper lip
const WEDGE_DARK := 0.1           ## light left in the mullions' shadow bands on the floor
const SLOT_HOT := Color("#ffcf86")
const SLOT_MID := Color("#e49a4c")
const SLOT_HIGH := Color("#8e5a30")

var b
var H := 36.0     # tier half width
var E := 31.2     # core half width
var Y0 := 440.0
var YF := 480.0   # terrace floor = sill of every arch
var Y1 := 568.0
var A: Array = []    # arch half widths, outer (0) .. glass (N_RINGS)
var YS: Array = []   # arch spring heights (absolute y), same order
var RO: Array = []   # ring k front o (k 0..N_RINGS-1)
var srcs: Array = [] # painted light sources (tower/light.gd)
var _lift: Array = []
var _rc = RAIL       # the rail's shade (set in _rail)


func build(p_b) -> void:
	b = p_b
	b.light = 0.0
	b.fog = 1.0
	_layout()
	# core block (its N/S faces are hidden by the slabs except inside the arches)
	_box(-E, E, Y0, Y1, -E, E, _st(WALL), _st(WALL_X), ROOF, true)
	for f in 4:
		_face(f)
	_terrace()
	_floor_light()
	_rail()
	_palm()
	# _rc is a closure over self: drop it, or self -> _rc -> self never frees (and holds b)
	_rc = RAIL


# =====================================================================================
# layout
# =====================================================================================

func _layout() -> void:
	H = Plan.HALF_CASINO
	E = H - REVEAL
	Y0 = Plan.portal_y0()
	YF = Plan.terrace_y()
	Y1 = Plan.crown_y0()
	_arches()
	_sources()


## The tier's painted light sources (tower/light.gd) without building anything: for the figures
## (tower/actors/terrace_people.gd), so they stand in the same light as the stone.
func light_sources() -> Array:
	_layout()
	return srcs


func _arches() -> void:
	A.clear()
	YS.clear()
	RO.clear()
	var a_out := Plan.ARCH_OUTER_W * 0.5
	var a_in := Plan.GLASS_W * 0.5
	for k in N_RINGS + 1:
		var u := pow(1.0 - float(k) / float(N_RINGS), RING_GROW)
		var a := lerpf(a_in, a_out, u)
		var crown := lerpf(Plan.GLASS_H, Plan.ARCH_OUTER_H, u)
		A.append(a)
		YS.append(YF + crown - a)
	for k in N_RINGS:
		RO.append(REVEAL - float(k + 1) * RING_D)
	_lift.clear()
	for st in LIFT:
		_lift.append([YF + float(st[0]), float(st[1])])


# =====================================================================================
# painted light: the sources and the shade callables built on tower/light.gd
# =====================================================================================

## The warm sources of the tier: each face's glass (full on the front, weaker on the other three),
## the front doors, and the lit slots beside the giant arch (both sides on the front, one side on
## the others, as _pipes() paints them).
func _sources() -> void:
	srcs.clear()
	var a: float = A[N_RINGS]
	var gh: float = YS[N_RINGS] + a - YF
	for f in 4:
		var e := _e(f)
		var front := f == 1
		var gi: float = float(SRC_GLASS[0]) * (1.0 if front else SRC_GLASS_SIDE)
		srcs.append(Light.area(fp(f, e, 0.0, GLASS_O, YF + gh * 0.45), odir(f), sdir(f) * a, Vector3.UP * gh * 0.45, gi, float(SRC_GLASS[1])))
		if front:
			srcs.append(Light.area(fp(f, e, 0.0, GLASS_O, YF + DOOR_H * 0.5), odir(f), sdir(f) * DOOR_HW, Vector3.UP * DOOR_H * 0.5, float(SRC_DOOR[0]), float(SRC_DOOR[1])))
		for sl in _slots(f):
			var sa: float = sl[0]
			var sb: float = sl[1]
			var ya: float = sl[2]
			var yb: float = sl[3]
			var si: float = float(SRC_SLOT[0]) * (1.0 if front else SRC_GLASS_SIDE)
			# the source plane is the recess' back (the pipes start 0.3 in front of the slab face)
			srcs.append(Light.area(fp(f, e, (sa + sb) * 0.5, REVEAL - 0.35, (ya + yb) * 0.5), odir(f), sdir(f) * absf(sb - sa) * 0.5, Vector3.UP * (yb - ya) * 0.5, si, float(SRC_SLOT[1]), Vector2(0.0, 1.0), 0.3))


## The lit slots of face f as [s0, s1, y0, y1]: the tall recess between the giant arch and the
## first organ pipe (the reference's glowing shaft right of the arch) and the slot between the
## first and second pipe. Both sides on the front, the +s side on the other faces.
func _slots(f: int) -> Array:
	var out: Array = []
	for sg in [-1.0, 1.0]:
		if sg < 0.0 and f != 1:
			continue
		var r0: float = float(A[0]) + EDGE_W + 0.02
		out.append([r0 * sg, float(PIPES[0][0]) * sg, YF + 0.3, Y1 - float(PIPES[0][2]) - 10.0])
		out.append([float(PIPES[0][1]) * sg, float(PIPES[1][0]) * sg, YF + 2.0, Y1 - float(PIPES[1][2]) - 6.0])
	return out


## Seam weight of the stone tone: 0 at portal_y0 and crown_y0, 1 inside the band.
func _band_w(y: float) -> float:
	return smoothstep(Y0, Y0 + SEAM_FADE_LO, y) * (1.0 - smoothstep(Y1 - SEAM_FADE_HI, Y1, y))


## The stone colour at (p, n): its own soft tone, then the sources' light. gain scales the light.
func _stone_at(base: Color, p: Vector3, n: Vector3, gain := 1.0) -> Color:
	var c := Light.stone(base, n, p.y, _lift, _band_w(p.y))
	return Light.lit(c, p, n, srcs, gain)


## Shade callable: stone tone + light.
func _st(base: Color, gain := 1.0) -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		return _stone_at(base, p, n, gain)


## Shade callable: light only (metal, plants: no stone tone), lit as if facing nf when nf is set.
func _lt(base: Color, gain := 1.0, nf := Vector3.ZERO) -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		return Light.lit(base, p, n if nf == Vector3.ZERO else nf, srcs, gain)


## The signed wall plane of face f (core plane).
func _e(f: int) -> float:
	return E if (f == 0 or f == 2) else -E


static func fp(f: int, e: float, s: float, o: float, y: float) -> Vector3:
	match f:
		0: return Vector3(s, y, -(e + o))
		1: return Vector3(s, y, -(e - o))
		2: return Vector3(e + o, y, -s)
	return Vector3(e - o, y, -s)


static func sdir(f: int) -> Vector3:
	return Vector3(1, 0, 0) if f <= 1 else Vector3(0, 0, -1)


static func odir(f: int) -> Vector3:
	match f:
		0: return Kit.N_NORTH
		1: return Kit.N_SOUTH
		2: return Kit.N_EAST
	return Kit.N_WEST


# =====================================================================================
# one face: slab with the arch, reveal rings, glass, piers
# =====================================================================================

func _face(f: int) -> void:
	var e := _e(f)
	var ns := f <= 1
	var front := WALL if ns else WALL_X
	var side := WALL_X if ns else WALL
	var W := H if ns else E
	# plinth below the floor: full width, REVEAL deep (its top is the recess floor)
	_fbox(f, e, -W, W, 0.0, REVEAL, Y0, YF, _st(front), _st(side), _st(FLOOR), true)
	# face slab above the floor, the outer arch cut out of it
	var slab := PackedVector2Array([Vector2(-W, YF)])
	slab.append_array(_arch_line(A[0], YS[0], true))
	slab.append(Vector2(W, YF))
	slab.append(Vector2(W, Y1))
	slab.append(Vector2(-W, Y1))
	var slab_col := func(n2: Vector2, m: Vector2):
		if n2.y > 0.7:
			return ROOF
		if n2.y < -0.7 and absf(m.y - YF) < 0.01:
			return null   # the bottom edge sits on the plinth
		if absf(n2.x) > 0.999 and absf(m.x) > W - 0.01:
			return _st(side)
		return _st(INTRADOS_COLD)
	_prism(f, e, slab, 0.0, REVEAL, _st(front), slab_col)
	_edge_line(f, e, A[0], YS[0], REVEAL, front)
	# reveal rings
	for k in N_RINGS:
		var ring := _arch_line(A[k], YS[k], true)
		var inner := _arch_line(A[k + 1], YS[k + 1], false)
		ring.append_array(inner)
		# the reveals' sides and soffits: the stone tone + the glass' light (tower/light.gd)
		var intr := _st(INTRADOS_COLD)
		var ak: float = A[k]
		var ysk: float = YS[k]
		var ring_col := func(n2: Vector2, m: Vector2):
			if n2.y < -0.7 and absf(m.y - YF) < 0.01:
				return null
			# the outer boundary lies back to back on the slab's / the outer ring's intrados:
			# hidden, and coplanar with it, so it is not drawn
			var r_out := absf(m.x) if m.y <= ysk else Vector2(m.x, m.y - ysk).length()
			if r_out > ak - 0.05 and (n2.x * m.x > 0.0 or (m.y > ysk and n2.dot(Vector2(m.x, m.y - ysk)) > 0.0)):
				return null
			return intr
		_prism(f, e, ring, 0.0, RO[k], _st(_ring_front(k)), ring_col)
		_edge_line(f, e, A[k + 1], YS[k + 1], RO[k], _ring_front(k))
	_glass(f, e, f == 1)
	_pipes(f, e)


## A thin lighter line on a step's front along its inner arris (the arch line a, ys), as in the
## reference: the step's front tone lifted, plus the light it catches there.
func _edge_line(f: int, e: float, a: float, ys: float, o: float, base: Color) -> void:
	var inner := _arch_line(a, ys, true)
	var l := base.srgb_to_linear()
	var lifted := Color(l.r * (1.0 + EDGE_LIFT), l.g * (1.0 + EDGE_LIFT), l.b * (1.0 + EDGE_LIFT)).linear_to_srgb()
	var od := odir(f)
	var oo := o + 0.025
	# offset outward from the opening: along -n2 of the arch line (jambs: away from the axis)
	for j in inner.size() - 1:
		var p0: Vector2 = inner[j]
		var p1: Vector2 = inner[j + 1]
		if absf(p0.y - YF) < 0.01 and absf(p1.y - YF) < 0.01:
			continue
		var q0 := _out_of_arch(p0, a, ys)
		var q1 := _out_of_arch(p1, a, ys)
		# light as seen by the arris: half front, half reveal (it faces both ways)
		var cb := func(q: Vector3, _n: Vector3) -> Color:
			var nn := (od + _arris_n(f, q, ys)).normalized()
			return _stone_at(lifted, q, nn, 1.0)
		var segs := maxi(1, int(ceil(p0.distance_to(p1) / SUB)))
		for i in segs:
			var t0 := float(i) / float(segs)
			var t1 := float(i + 1) / float(segs)
			var a0 := p0.lerp(p1, t0)
			var a1 := p0.lerp(p1, t1)
			var b0 := q0.lerp(q1, t0)
			var b1 := q0.lerp(q1, t1)
			b.quad(fp(f, e, a0.x, oo, a0.y), fp(f, e, a1.x, oo, a1.y), fp(f, e, b1.x, oo, b1.y), fp(f, e, b0.x, oo, b0.y), cb, od)


## The point EDGE_W outside the arch line (a, ys) from p (jambs: sideways; arc: radially).
func _out_of_arch(p: Vector2, a: float, ys: float) -> Vector2:
	if p.y <= ys + 0.001:
		return Vector2(p.x + signf(p.x) * EDGE_W, p.y)
	var d := Vector2(p.x, p.y - ys)
	return Vector2(0.0, ys) + d * ((a + EDGE_W) / maxf(d.length(), 1e-4))


## World normal of the reveal surface next to an arris point q (toward the arch's axis).
func _arris_n(f: int, q: Vector3, ys: float) -> Vector3:
	var s := q.dot(sdir(f))
	var d := Vector2(-s, 0.0) if q.y <= ys else Vector2(-s, ys - q.y)
	d = d.normalized()
	return (sdir(f) * d.x + Vector3.UP * d.y).normalized()


## Front tone of ring k (0 = the giant outer ring): PIER outside to DEEP at the window, every
## other step a shade darker so each step reads as its own flat tone.
func _ring_front(k: int) -> Color:
	var t := float(k) / float(N_RINGS - 1)
	var c: Color = Plan.PIER.lerp(Plan.DEEP, pow(t, 0.8))
	if k % 2 == 1:
		c = c.lerp(Plan.DEEP, 0.3)
	return c


## Arch outline from (-a, YF) up, over the half circle, down to (a, YF) (or the reverse).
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


## Organ-pipe piers outside the giant arch on both sides: round-topped, each a step lower and
## less proud toward the corner; a warm slot on the slab face in the first gap.
func _pipes(f: int, e: float) -> void:
	for sg in [-1.0, 1.0]:
		for pp in PIPES:
			var s0: float = pp[0]
			var s1: float = pp[1]
			var top: float = Y1 - float(pp[2])
			var hw := (s1 - s0) * 0.5
			var sc: float = (s0 + s1) * 0.5 * float(sg)
			var poly := PackedVector2Array([Vector2(sc - hw, Y0), Vector2(sc + hw, Y0), Vector2(sc + hw, top - hw)])
			for i in range(1, 16):
				var th := PI * float(i) / 16.0
				poly.append(Vector2(sc + hw * cos(th), top - hw + hw * sin(th)))
			poly.append(Vector2(sc - hw, top - hw))
			var pcol := func(n2: Vector2, _m: Vector2):
				if n2.y < -0.7:
					return _st(SOFFIT)
				return _st(PIER_SIDE)
			_prism(f, e, poly, REVEAL - 0.3, REVEAL + float(pp[3]), _st(PIER_FRONT), pcol)
	# the lit slots (_slots): glowing shafts on the slab face, light sources (see _sources)
	for sl in _slots(f):
		var sa: float = minf(sl[0], sl[1])
		var sb: float = maxf(sl[0], sl[1])
		var ya: float = sl[2]
		var yb: float = sl[3]
		var o := REVEAL + 0.02
		# a glowing shaft (it is a light source, see _sources): hottest at the foot
		var dim := 1.0 if f == 1 else 0.75
		var cb := func(q: Vector3, _n: Vector3) -> Color:
			var t := clampf((q.y - ya) / (yb - ya), 0.0, 1.0)
			var c: Color = SLOT_HOT.lerp(SLOT_MID, smoothstep(0.0, 0.3, t)).lerp(SLOT_HIGH, smoothstep(0.3, 1.0, t))
			return c.lerp(Plan.LIT, 1.0 - dim)
		b.fog = LIGHT_FOG
		var ny := int(ceil((yb - ya) / SUB))
		for i in ny:
			var y0 := lerpf(ya, yb, float(i) / ny)
			var y1 := lerpf(ya, yb, float(i + 1) / ny)
			b.quad(fp(f, e, sa, o, y0), fp(f, e, sb, o, y0), fp(f, e, sb, o, y1), fp(f, e, sa, o, y1), cb, odir(f))
		b.fog = 1.0


# =====================================================================================
# glass: painted gradient + flat mullions
# =====================================================================================

func _in_glass(s: float, y: float) -> bool:
	var a: float = A[N_RINGS]
	var ys: float = YS[N_RINGS]
	if absf(s) > a or y < YF:
		return false
	if y <= ys:
		return true
	return s * s + (y - ys) * (y - ys) <= a * a


func _glass(f: int, e: float, doors: bool) -> void:
	var a: float = A[N_RINGS]
	var ys: float = YS[N_RINGS]
	var gh := ys + a - YF
	var od := odir(f)
	var outline := _arch_line(a, ys, true)
	var base := Vector2(0.0, YF)
	var col := func(q: Vector3, _n: Vector3) -> Color:
		# local (s, y): distance from the bottom centre, normalised by the glass height
		var s := q.dot(sdir(f))
		var u := Vector2(s / (a * 1.6), (q.y - YF) / gh).length()
		if u < 0.35:
			return GLASS_HOT.lerp(GLASS_MID, u / 0.35)
		if u < 0.7:
			return GLASS_MID.lerp(GLASS_LOW, (u - 0.35) / 0.35)
		return GLASS_LOW.lerp(GLASS_TOP, clampf((u - 0.7) / 0.3, 0.0, 1.0))
	b.fog = LIGHT_FOG
	var rings := [0.0, 0.15, 0.3, 0.5, 0.7, 1.0]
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
			var w00 := fp(f, e, q00.x, GLASS_O, q00.y)
			var w01 := fp(f, e, q01.x, GLASS_O, q01.y)
			var w10 := fp(f, e, q10.x, GLASS_O, q10.y)
			var w11 := fp(f, e, q11.x, GLASS_O, q11.y)
			if r == 0:
				b.tri(w00, w10, w11, col, od)
			else:
				b.quad(w00, w10, w11, w01, col, od)
	b.fog = 1.0
	# mullions: frame, transom, sunburst rays and arcs above it, verticals and doors below
	var yt := YF + Plan.GLASS_H * TRANSOM_K
	var c := Vector2(0.0, yt)
	for j in outline.size() - 1:
		_strip(f, e, outline[j], outline[j + 1], MULL_W * 1.6)
	_strip(f, e, Vector2(-a, yt), Vector2(a, yt), MULL_W)
	var n_rays := 10
	for i in range(1, n_rays):
		var th := PI * float(i) / float(n_rays)
		var dir := Vector2(cos(th), sin(th))
		_strip(f, e, c + dir * 0.55, c + dir * _ray_len(c, dir), MULL_W)
	for rr in [0.55, 0.62 * (ys + a - yt)]:
		var prev := Vector2.ZERO
		for i in 25:
			var th := PI * float(i) / 24.0
			var q: Vector2 = c + Vector2(cos(th), sin(th)) * rr
			if not _in_glass(q.x, q.y):
				q = c + Vector2(cos(th), sin(th)) * minf(rr, _ray_len(c, Vector2(cos(th), sin(th))))
			if i > 0:
				_strip(f, e, prev, q, MULL_W)
			prev = q
	for sv in [-a * 0.62, a * 0.62]:
		_strip(f, e, Vector2(sv, YF), Vector2(sv, yt), MULL_W)
	if doors:
		var dh := minf(DOOR_H, yt - YF - 0.3)
		for sv in [-DOOR_HW, 0.0, DOOR_HW]:
			_strip(f, e, Vector2(sv, YF), Vector2(sv, YF + dh), MULL_W * 1.3)
		_strip(f, e, Vector2(-DOOR_HW, YF + dh), Vector2(DOOR_HW, YF + dh), MULL_W * 1.3)
	else:
		_strip(f, e, Vector2(0.0, YF), Vector2(0.0, yt), MULL_W)


func _ray_len(c: Vector2, dir: Vector2) -> float:
	var t := 0.0
	while t < 40.0 and _in_glass(c.x + dir.x * (t + 0.05), c.y + dir.y * (t + 0.05)):
		t += 0.05
	return t


## A flat mullion strip from p to q (face-frame s, y) of width w, on the mullion plane.
func _strip(f: int, e: float, p: Vector2, q: Vector2, w: float) -> void:
	var d := q - p
	if d.length() < 0.001:
		return
	var nrm := Vector2(-d.y, d.x).normalized() * w * 0.5
	var ext := d.normalized() * w * 0.5
	var a0 := p - ext + nrm
	var a1 := q + ext + nrm
	var a2 := q + ext - nrm
	var a3 := p - ext - nrm
	b.quad(fp(f, e, a0.x, MULL_O, a0.y), fp(f, e, a1.x, MULL_O, a1.y), fp(f, e, a2.x, MULL_O, a2.y), fp(f, e, a3.x, MULL_O, a3.y), MULLION, odir(f))


# =====================================================================================
# terrace: half-round slab, cove corbel, half-round pier (front face)
# =====================================================================================

## World point on the front face's half-round system: angle phi from +x toward the south, radius
## r from the axis (x 0, on the face plane d -H), height y.
func _tp(phi: float, r: float, y: float) -> Vector3:
	return Vector3(r * cos(phi), y, H + r * sin(phi))


func _terrace() -> void:
	var tr := Plan.TERRACE_R
	var ytop := YF
	var ybot := YF - SLAB_T
	var n := REV_SEGS
	var lip := _lt(FASCIA_LIP, LIP_GAIN, Vector3.UP)
	var fascia := _st(FASCIA)
	var floor_c := _st(FLOOR)
	var soffit := _st(SOFFIT)
	# slab: fascia (lip + band), top (floor), bottom (soffit); back edge embedded 0.3 in the wall
	for i in n:
		var p0 := PI * float(i) / float(n)
		var p1 := PI * float(i + 1) / float(n)
		var nm := Vector3(cos((p0 + p1) * 0.5), 0.0, sin((p0 + p1) * 0.5))
		b.quad(_tp(p0, tr, ytop - LIP_H), _tp(p1, tr, ytop - LIP_H), _tp(p1, tr, ytop), _tp(p0, tr, ytop), lip, nm)
		b.quad(_tp(p0, tr, ybot), _tp(p1, tr, ybot), _tp(p1, tr, ytop - LIP_H), _tp(p0, tr, ytop - LIP_H), fascia, nm)
		var c0 := Vector3(0.0, ytop, H - 0.3)
		b.tri(c0, _tp(p0, tr, ytop), _tp(p1, tr, ytop), floor_c, Vector3.UP)
		b.tri(Vector3(0.0, ybot, H - 0.3), _tp(p0, tr, ybot), _tp(p1, tr, ybot), soffit, Vector3.DOWN)
	# the strip behind the axis (embedding) so the half disk closes against the wall
	b.quad(Vector3(-tr, ytop, H - 0.3), Vector3(tr, ytop, H - 0.3), _tp(0.0, tr, ytop), _tp(PI, tr, ytop), floor_c, Vector3.UP)
	# square pier of the giant order under the terrace: PIER_R half wide and proud, portal_y0 up to
	# the corbel's foot
	var y_c := ybot - CORBEL_H
	_box(-PIER_R, PIER_R, Y0, y_c, -(H + PIER_R), -(H - 0.3), _st(PIER_FRONT), _st(PIER_SIDE), ROOF, true, true)
	# corbel: a revolved profile (r, y): a short drop under the fascia, a big cove in, a short
	# upright step, a second smaller cove nested inside down onto the pier
	var r0 := tr - 0.4
	var r1 := lerpf(PIER_R, r0, 0.45)
	var y_a := ybot
	var y_b := ybot - 0.6
	var y_m := ybot - CORBEL_H * 0.55
	var y_n := y_m - 0.7
	var prof: Array = [Vector2(r0, y_a), Vector2(r0, y_b)]
	var cs := 16
	for i in range(1, cs + 1):
		var t := float(i) / float(cs) * PI * 0.5
		# quarter ellipse, centre (r0, y_m): the empty side is outside and below (a cove)
		prof.append(Vector2(r0 + (r1 - r0) * sin(t), y_m + (y_b - y_m) * cos(t)))
	prof.append(Vector2(r1, y_n))
	for i in range(1, cs + 1):
		var t := float(i) / float(cs) * PI * 0.5
		prof.append(Vector2(r1 + (PIER_R - r1) * sin(t), y_c + (y_n - y_c) * cos(t)))
	# the stone tone, plus a faint warm bounce on the upper lip: the lit floor's light spilling
	# over the slab edge, strongest in front of the doors (phi 90 deg), gone a few m down
	var col := func(q: Vector3, nn: Vector3) -> Color:
		var c: Color = _stone_at(CORBEL_TOP.lerp(CORBEL_BOT, clampf((y_a - q.y) / (y_a - y_c), 0.0, 1.0)), q, nn)
		var ph := atan2(q.z - H, q.x)
		var kb := BOUNCE * (1.0 - smoothstep(0.0, 3.2, y_a - q.y)) * pow(maxf(0.0, sin(ph)), 1.5)
		return Light.add(c, kb * clampf(0.4 + 0.6 * nn.y + 0.3, 0.0, 1.0))
	for i in n:
		var p0 := PI * float(i) / float(n)
		var p1 := PI * float(i + 1) / float(n)
		var pm := (p0 + p1) * 0.5
		for j in prof.size() - 1:
			var a: Vector2 = prof[j]
			var c: Vector2 = prof[j + 1]
			var dv := c - a
			if dv.length_squared() < 1e-8:
				continue
			# outward normal of the profile edge (r out, y up)
			var n2 := Vector2(-dv.y, dv.x).normalized()
			if n2.x < 0.0:
				n2 = -n2
			var nw := Vector3(cos(pm) * n2.x, n2.y, sin(pm) * n2.x).normalized()
			b.quad(_tp(p0, a.x, a.y), _tp(p1, a.x, a.y), _tp(p1, c.x, c.y), _tp(p0, c.x, c.y), col, nw)


# =====================================================================================
# painted light on the terrace floor and the recess floor: wedges from the glass' foot
# =====================================================================================

func _open_half(o: float) -> float:
	if o >= REVEAL:
		return INF
	var k := clampi(int(floor((REVEAL - o) / RING_D)), 0, N_RINGS)
	return A[k]


func _in_floor(s: float, o: float) -> bool:
	if o < GLASS_O + 0.02:
		return false
	if o >= REVEAL:
		var tr := Plan.TERRACE_R - 0.05
		return s * s + (o - REVEAL) * (o - REVEAL) <= tr * tr
	return absf(s) <= _open_half(o) - 0.02


func _floor_light() -> void:
	var f := 1
	var e := _e(f)
	var src := Vector2(0.0, GLASS_O + 0.03)
	var nr := 220
	var ys := YF + 0.03
	var lens: Array = []
	for i in nr + 1:
		var th := PI * float(i) / float(nr)
		var dir := Vector2(cos(th), sin(th))
		var t := 0.0
		while t < 30.0 and _in_floor(src.x + dir.x * (t + 0.04), src.y + dir.y * (t + 0.04)):
			t += 0.04
		lens.append(t)
	# lit wedges: the panes between the door mullions and the lower verticals throw bands of light;
	# angles (deg from +s) of the dark bands (mullion shadows)
	var dark := [[0.0, 14.0], [36.0, 41.0], [62.0, 66.0], [88.0, 92.0], [114.0, 118.0], [139.0, 144.0], [166.0, 180.0]]
	b.fog = LIGHT_FOG
	var od := Vector3.UP
	var radii := [0.0, 1.5, 3.5, 6.0, 9.0, 13.0, 18.0]
	for i in nr:
		var th0 := PI * float(i) / float(nr)
		var th1 := PI * float(i + 1) / float(nr)
		var deg := rad_to_deg((th0 + th1) * 0.5)
		var lit := true
		for dk in dark:
			if deg >= float(dk[0]) and deg <= float(dk[1]):
				lit = false
		var l0: float = lens[i]
		var l1: float = lens[i + 1]
		var gain := 1.0 if lit else WEDGE_DARK
		var cf := func(q: Vector3, _n: Vector3) -> Color:
			return Light.lit(FLOOR, q, Vector3.UP, srcs, gain)
		# each ray keeps its own length (a smooth outer edge; overshoot only runs under solids)
		var pr0 := 0.0
		var pr1 := 0.0
		for rk in range(1, radii.size()):
			var r0: float = minf(radii[rk], l0)
			var r1: float = minf(radii[rk], l1)
			if r0 <= pr0 + 0.001 and r1 <= pr1 + 0.001:
				break
			var a0 := src + Vector2(cos(th0), sin(th0)) * pr0
			var a1 := src + Vector2(cos(th1), sin(th1)) * pr1
			var c0 := src + Vector2(cos(th0), sin(th0)) * r0
			var c1 := src + Vector2(cos(th1), sin(th1)) * r1
			if pr0 < 0.001 and pr1 < 0.001:
				b.tri(fp(f, e, src.x, src.y, ys), fp(f, e, c0.x, c0.y, ys), fp(f, e, c1.x, c1.y, ys), cf, od)
			else:
				b.quad(fp(f, e, a0.x, a0.y, ys), fp(f, e, a1.x, a1.y, ys), fp(f, e, c1.x, c1.y, ys), fp(f, e, c0.x, c0.y, ys), cf, od)
			pr0 = r0
			pr1 = r1
	b.fog = 1.0


# =====================================================================================
# rail: two flat rails on slim posts round the open edge, ending in the piers
# =====================================================================================

func _rail() -> void:
	# the walkable edge: the ledge in front of the giant arch's outer ring (o' 0 .. -RING_D behind
	# the face plane) from wall to wall, and the half-round terrace; the rail runs 0.3 m inside it
	var r := Plan.TERRACE_R - RAIL_IN
	var ol := -0.3
	var a0: float = A[0]
	var pts: Array = [Vector2(-a0 - 0.1, ol), Vector2(-r, ol)]
	var n := 48
	for i in n + 1:
		var ph := PI - PI * float(i) / float(n)
		pts.append(Vector2(r * cos(ph), r * sin(ph)))
	pts.append(Vector2(r, ol))
	pts.append(Vector2(a0 + 0.1, ol))
	var y := YF
	var w: Array = []
	for q: Vector2 in pts:
		w.append(Vector3(q.x, y, H + q.y))
	_rc = _lt(RAIL, LIP_GAIN)
	for h in [RAIL_H, RAIL_MID]:
		for i in w.size() - 1:
			# cut long runs so the light along them is smooth
			var p: Vector3 = w[i]
			var q: Vector3 = w[i + 1]
			var m := maxi(1, int(ceil(p.distance_to(q) / 1.2)))
			for k in m:
				_bar(p.lerp(q, float(k) / m), p.lerp(q, float(k + 1) / m), y + h - RAIL_T, y + h)
	# posts: at the corners of the run and about every POST_GAP along it
	var feet: Array = [w[1], w[w.size() - 2]]
	for i in w.size() - 1:
		var p: Vector3 = w[i]
		var q: Vector3 = w[i + 1]
		var m := int(floor(p.distance_to(q) / POST_GAP))
		for k in range(1, m + 1):
			feet.append(p.lerp(q, float(k) / float(m + 1)))
	var arc := PI * r
	var na := int(round(arc / POST_GAP))
	for k in range(1, na):
		var ph := PI - PI * float(k) / float(na)
		feet.append(Vector3(r * cos(ph), y, H + r * sin(ph)))
	for c: Vector3 in feet:
		_box(c.x - POST_W * 0.5, c.x + POST_W * 0.5, y, y + RAIL_H - RAIL_T, -c.z - POST_W * 0.5, -c.z + POST_W * 0.5, _rc, _rc, _rc, false)


## A thin straight rail bar from p to q (horizontal), heights ya..yb, closed (ends capped).
func _bar(p: Vector3, q: Vector3, ya: float, yb: float) -> void:
	var d := Vector3(q.x - p.x, 0.0, q.z - p.z)
	if d.length() < 0.001:
		return
	d = d.normalized()
	var nn := Vector3(-d.z, 0.0, d.x) * (RAIL_W * 0.5)
	var ext := d * (RAIL_W * 0.5)
	var a := Vector3(p.x, 0.0, p.z) - ext
	var c := Vector3(q.x, 0.0, q.z) + ext
	var up := Vector3.UP
	var P := [a + nn, c + nn, c - nn, a - nn]
	var nd := nn.normalized()
	b.quad(P[0] + up * ya, P[1] + up * ya, P[1] + up * yb, P[0] + up * yb, _rc, nd)
	b.quad(P[3] + up * ya, P[2] + up * ya, P[2] + up * yb, P[3] + up * yb, _rc, -nd)
	b.quad(P[0] + up * yb, P[1] + up * yb, P[2] + up * yb, P[3] + up * yb, _rc, Vector3.UP)
	b.quad(P[0] + up * ya, P[1] + up * ya, P[2] + up * ya, P[3] + up * ya, _rc, Vector3.DOWN)
	b.quad(P[1] + up * ya, P[2] + up * ya, P[2] + up * yb, P[1] + up * yb, _rc, d)
	b.quad(P[0] + up * ya, P[3] + up * ya, P[3] + up * yb, P[0] + up * yb, _rc, -d)


# =====================================================================================
# potted palm: a pot and flat fronds in two crossed planes (both sides drawn)
# =====================================================================================

func _palm() -> void:
	var f := 1
	var e := _e(f)
	var ps := -2.75    # beside the door, in front of the glass' left part
	var po := 0.75
	var base := fp(f, e, ps, po, YF)
	# pot: a tapered square tub
	var top_hw := 0.5
	var bot_hw := 0.36
	var ph := 1.15
	var bl := [Vector3(-bot_hw, 0, -bot_hw), Vector3(bot_hw, 0, -bot_hw), Vector3(bot_hw, 0, bot_hw), Vector3(-bot_hw, 0, bot_hw)]
	var tl := [Vector3(-top_hw, ph, -top_hw), Vector3(top_hw, ph, -top_hw), Vector3(top_hw, ph, top_hw), Vector3(-top_hw, ph, top_hw)]
	for i in 4:
		var j := (i + 1) % 4
		var a: Vector3 = base + bl[i]
		var c: Vector3 = base + bl[j]
		var d: Vector3 = base + tl[j]
		var g: Vector3 = base + tl[i]
		var mid: Vector3 = (a + c + d + g) * 0.25 - (base + Vector3(0, ph * 0.5, 0))
		b.quad(a, c, d, g, _lt(POT), Vector3(mid.x, 0.15, mid.z).normalized())
	b.quad(base + tl[0], base + tl[1], base + tl[2], base + tl[3], POT, Vector3.UP)
	# fronds: arched blades from the pot's top, fanned in two vertical planes
	var top := base + Vector3(0, ph, 0)
	var planes := [Vector3(1, 0, 0), Vector3(0, 0, 1)]
	var angs := [-75.0, -55.0, -35.0, -15.0, 5.0, 25.0, 45.0, 65.0, 80.0]
	for pl in planes:
		var side: Vector3 = pl
		var nrm: Vector3 = side.cross(Vector3.UP).normalized()
		for k in angs.size():
			var ang := deg_to_rad(float(angs[k]))
			var ln := 2.5 - 0.7 * absf(float(angs[k])) / 80.0
			var pts := PackedVector3Array()
			var back := PackedVector3Array()
			var segs := 6
			for i in segs + 1:
				var t := float(i) / float(segs)
				# a blade that rises and droops: angle from vertical grows along it
				var a2 := ang * (1.0 + 0.9 * t)
				var along := Vector3(0, 0, 0)
				along = side * sin(a2) * ln * t + Vector3.UP * cos(a2) * ln * t * 0.95
				var w := 0.16 * sin(PI * clampf(t * 1.1, 0.0, 1.0)) + 0.01
				pts.append(top + along + side * w * cos(a2) - Vector3.UP * w * sin(a2) * 0.5)
				back.append(top + along - side * w * cos(a2) + Vector3.UP * w * sin(a2) * 0.5)
			back.reverse()
			pts.append_array(back)
			b.poly(pts, PALM, nrm)
			var rp := pts.duplicate()
			rp.reverse()
			b.poly(rp, PALM, -nrm)


# =====================================================================================
# solids
# =====================================================================================

## Closed axis-aligned box (x, y, d; z = -d). ns = +-d faces, ew = +-x faces. sub: cut the faces
## into about SUB m quads (for painted gradients).
func _box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, ns, ew, top, bottom := true, sub := false) -> void:
	var z0 := -d0
	var z1 := -d1
	var st := SUB if sub else 1e9
	_wq(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), ns, Kit.N_NORTH, st)
	_wq(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), ns, Kit.N_SOUTH, st)
	_wq(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), ew, Kit.N_EAST, st)
	_wq(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), ew, Kit.N_WEST, st)
	_wq(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), top, Kit.N_UP, st)
	if bottom:
		b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), ROOF, Kit.N_DOWN)


## Quad a-b-c-d cut into an even grid of at most `step` m cells (bilinear).
func _wq(a: Vector3, bb: Vector3, c: Vector3, d: Vector3, shade, n: Vector3, step: float) -> void:
	var nu := maxi(1, int(ceil(a.distance_to(bb) / step)))
	var nv := maxi(1, int(ceil(a.distance_to(d) / step)))
	for i in nu:
		for j in nv:
			var u0 := float(i) / nu
			var u1 := float(i + 1) / nu
			var v0 := float(j) / nv
			var v1 := float(j + 1) / nv
			b.quad(_bl(a, bb, c, d, u0, v0), _bl(a, bb, c, d, u1, v0), _bl(a, bb, c, d, u1, v1), _bl(a, bb, c, d, u0, v1), shade, n)


static func _bl(a: Vector3, bb: Vector3, c: Vector3, d: Vector3, u: float, v: float) -> Vector3:
	return a.lerp(bb, u).lerp(d.lerp(c, u), v)


## Box in the face frame: s0..s1 along, o0..o1 out, y0..y1 (no back face: it sits in the wall).
## Its faces are cut on the face grid (_frect), so they meet the prisms' grid without T-joints.
func _fbox(f: int, e: float, s0: float, s1: float, o0: float, o1: float, y0: float, y1: float, front, side, top, bottom := false) -> void:
	var sa := minf(s0, s1)
	var sb := maxf(s0, s1)
	var sd := sdir(f)
	var od := odir(f)
	_frect(f, e, Vector2(sa, sb), Vector2(o1, o1), Vector2(y0, y1), front, od)
	_frect(f, e, Vector2(sa, sa), Vector2(o0, o1), Vector2(y0, y1), side, -sd)
	_frect(f, e, Vector2(sb, sb), Vector2(o0, o1), Vector2(y0, y1), side, sd)
	_frect(f, e, Vector2(sa, sb), Vector2(o0, o1), Vector2(y1, y1), top, Kit.N_UP)
	if bottom:
		b.quad(fp(f, e, sa, o0, y0), fp(f, e, sb, o0, y0), fp(f, e, sb, o1, y0), fp(f, e, sa, o1, y0), ROOF, Kit.N_DOWN)


## The cut points of [a0, a1] (sorted): its ends and every multiple of step between them.
static func _cuts(a0: float, a1: float, step: float) -> Array:
	var lo := minf(a0, a1)
	var hi := maxf(a0, a1)
	var out: Array = [lo]
	var g := ceilf(lo / step + 1e-4) * step
	while g < hi - 1e-4:
		out.append(g)
		g += step
	out.append(hi)
	return out


## A face-frame rectangle: two of the ranges s, o, y span it, the third is a single value (x = y).
## Cut on the face grid: s at multiples of CELL.x, y at multiples of CELL.y, o every SUB.
func _frect(f: int, e: float, sr: Vector2, orr: Vector2, yr: Vector2, shade, n: Vector3) -> void:
	var cs: Array = _cuts(sr.x, sr.y, CELL.x) if sr.x != sr.y else [sr.x]
	var co: Array = _cuts(orr.x, orr.y, SUB) if orr.x != orr.y else [orr.x]
	var cy: Array = _cuts(yr.x, yr.y, CELL.y) if yr.x != yr.y else [yr.x]
	var cut: Array = [cs, co, cy]
	var axes: Array = []
	for ax in 3:
		if (cut[ax] as Array).size() > 1:
			axes.append(ax)
	if axes.size() != 2:
		return
	var cu: Array = cut[axes[0]]
	var cv: Array = cut[axes[1]]
	for i in cu.size() - 1:
		for j in cv.size() - 1:
			var q: Array = []
			for uv in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var v3: Array = [cs[0], co[0], cy[0]]
				v3[axes[0]] = cu[uv[0]]
				v3[axes[1]] = cv[uv[1]]
				q.append(fp(f, e, float(v3[0]), float(v3[1]), float(v3[2])))
			b.quad(q[0], q[1], q[2], q[3], shade, n)


## The polygon with extra points: where its edges cross the face grid (s multiples of CELL.x,
## y multiples of CELL.y) and every SUB m along slanted edges.
func _refine(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := poly.size()
	for i in n:
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		out.append(p0)
		var d := p1 - p0
		var ts: Array = []
		for ax in 2:
			var a0: float = p0[ax]
			var a1: float = p1[ax]
			if absf(a1 - a0) < 1e-6:
				continue
			for g in _cuts(a0, a1, CELL[ax]):
				var t := (float(g) - a0) / (a1 - a0)
				if t > 1e-4 and t < 1.0 - 1e-4:
					ts.append(t)
		if absf(d.x) > 1e-6 and absf(d.y) > 1e-6:
			var m := int(ceil(d.length() / SUB))
			for k in range(1, m):
				ts.append(float(k) / float(m))
		ts.sort()
		var last := 0.0
		for t in ts:
			if float(t) - last > 1e-3:
				out.append(p0 + d * float(t))
				last = float(t)
	return out


## Prism of a polygon in the face plane (s, y), from o0 to o1 out. Front cap at o1 (shade
## front); each edge's face gets edge_col.call(n2, mid) -> shade, or null to skip it (n2 = the
## edge's outward normal in (s, y), mid = its midpoint). No back cap (it sits in the wall).
## The outline is refined on the face grid and the cap cut into grid cells, so painted gradients
## stay smooth on the big faces (and the cap and side faces share their edge points).
func _prism(f: int, e: float, poly_in: PackedVector2Array, o0: float, o1: float, front, edge_col: Callable) -> void:
	var poly := _refine(poly_in)
	var n := poly.size()
	var area := 0.0
	for i in n:
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		area += p0.x * p1.y - p1.x * p0.y
	var ccw := area > 0.0
	var sd := sdir(f)
	var ocuts := _cuts(o0, o1, SUB)
	for i in n:
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		var dv := p1 - p0
		if dv.length_squared() < 1e-8:
			continue
		var n2 := Vector2(dv.y, -dv.x).normalized() if ccw else Vector2(-dv.y, dv.x).normalized()
		var c = edge_col.call(n2, (p0 + p1) * 0.5)
		if c == null:
			continue
		var nw := (sd * n2.x + Vector3.UP * n2.y).normalized()
		for j in ocuts.size() - 1:
			var oa: float = ocuts[j]
			var ob: float = ocuts[j + 1]
			b.quad(fp(f, e, p0.x, oa, p0.y), fp(f, e, p1.x, oa, p1.y), fp(f, e, p1.x, ob, p1.y), fp(f, e, p0.x, ob, p0.y), c, nw)
	# front cap, cell by cell
	var od := odir(f)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in poly:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var xs := _cuts(lo.x, hi.x, CELL.x)
	var ys := _cuts(lo.y, hi.y, CELL.y)
	var fails := 0
	for i in xs.size() - 1:
		for j in ys.size() - 1:
			var x0: float = xs[i]
			var x1: float = xs[i + 1]
			var y0: float = ys[j]
			var y1: float = ys[j + 1]
			var cell := PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(poly, cell):
				var idx := Geometry2D.triangulate_polygon(part)
				if idx.is_empty():
					fails += 1
					continue
				for k in range(0, idx.size(), 3):
					var a: Vector2 = part[idx[k]]
					var c2: Vector2 = part[idx[k + 1]]
					var d: Vector2 = part[idx[k + 2]]
					b.tri(fp(f, e, a.x, o1, a.y), fp(f, e, c2.x, o1, c2.y), fp(f, e, d.x, o1, d.y), front, od)
	if fails > 0:
		push_warning("[portal] prism cap: %d cell triangulations failed" % fails)
