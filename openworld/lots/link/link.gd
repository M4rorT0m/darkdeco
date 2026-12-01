extends RefCounted
## THE LINK (open world): the walkable way from the Kreuzung's lower deck (cornertest/regions/
## east_street.gd, its east end at x 105.2, y 2.85) to MERIDIAN's west stub head (station/, lot F4;
## its open end edge at world x 150, d -64.5 .. -50.5, at L4). Built by openworld/lots/handbuilt.gd
## with the Kreuzung's builder, under the Kreuzung's node, so it follows the layer gap with it.
##
## Coordinates: the Kreuzung's local frame (x east = world x, d north = world d + 137, y up from
## L4 = Plan.layer_y(3)). The stub head lies at y 0 in this frame, the lower deck at y 2.85.
##
## FORM (from the deck's end eastward, on one axis d 79.5, the stub head's full width d 72.5 .. 86.5)
##   TERRACE   x 105.2 .. 129.6 at y 2.85: the lower deck runs on over the empty east end of lot E4,
##             its south edge past block D's end face (x 112) out to the stub's line d 72.5; it is
##             the roof of a plain near-black ABUTMENT mass (x 105.25 .. 135) that falls into the
##             haze, with three broad shallow pilasters on its long faces.
##   STAIR     x 129.6 .. 135 (the lot's edge): ONE short straight flight, 18 risers down 2.85 m,
##             the full width, between closed parapets that slope with it (the east stairs' design).
##   BRIDGE    x 135 .. 150 at y 0: a thin dark band across the west half of the side canyon, 1.8 m
##             deep with a shallow girder under its middle (MERIDIAN's bridge), landing on the stub
##             head's open end edge.
##   FLOOR     dark, MERIDIAN's calm paving: 6 m squares, thin lighter joints, two long joints
##             either side of the axis; near the deck it starts in the deck's own floor colour.
##   KERBS     a slim lighter kerb on every open edge; the railings stand on it.
##   RAILINGS  both open sides, one line each: north d 86.35 from the corner post of the deck's
##             east railing (x 104.9) to the stair parapet, on from the parapet's foot to MERIDIAN's
##             corner post (x 150.15); south d 72.65 from block D's end face (x 112) likewise. No
##             rail across the route; the deck's east railing is opened by east_street.gd
##             (open_east, set by handbuilt.gd).
##   LIGHT     two of MERIDIAN's lanterns flank the stair head; painted pools light the terrace,
##             the top steps, the parapets and the kerbs near them. No engine lights.
## Colours: MERIDIAN's stone as the open-world installer tones it (building.gd TONE 0.7), so the
## link reads as one with the stub head; painted with fog weight 1 like every surface.

const B = preload("res://scripts/builder.gd")
const Light = preload("res://tower/light.gd")
const Street = preload("res://cornertest/regions/east_street.gd")

# --- plan (Kreuzung-local x, d; y relative to L4) -----------------------------------------
const X_DECK := 105.2        ## the lower deck's east end (east_street.gd X_LO_E)
const X_MASS := 105.25       ## the abutment's west face (5 cm off the deck's end: no coplanar faces)
const X_BD := 112.0          ## block D's east face (east_street.gd _block_d)
const X_HEAD := 129.6        ## the stair head
const X_FOOT := 135.0        ## the stair foot = the bridge's west end = lot E4's east edge
const X_END := 150.0         ## the stub head's open end edge (world x 150)
const D_S := 72.5            ## south edge = the stub head's (world d -64.5)
const D_N := 86.5            ## north edge = the stub head's (world d -50.5)
const D_AX := 79.5           ## the axis
const D_BLOCK := 76.0        ## block D's north face (the deck's south wall)
const Y_T := 2.85            ## terrace = the lower deck (east_street.gd Y_LO)
const Y_B := 0.0             ## bridge = the stub head = L4
const SLAB := 0.6            ## the terrace slab's depth (as the deck's)
const BRIDGE_T := 2.0        ## the bridge deck's depth = the stub head slab's (y -2 .. 0), so the band runs on flush
const GIRDER := [4.5, 2.2]   ## under the bridge: half width, depth below the deck
const RISERS := 18
const PARAPET := 0.3         ## parapet thickness (d), inside the edge
const R_IN := 0.15           ## railing centre line inside the edge (as MERIDIAN's)
const RAIL_N := D_N - R_IN   ## 86.35
const RAIL_S := D_S + R_IN   ## 72.65
const X_RAIL_DECK := 104.9   ## the deck's east railing (east_street.gd: X_LO_E - 0.3)
const X_RAIL_STUB := 150.15  ## MERIDIAN's corner posts
const KERB := [0.45, 0.08, 0.12]   ## kerb: inside the edge, outside it, above the floor
const PAVE := 6.0
const JOINT_W := 0.16
const LANTERN_X := 127.6
const LANTERN_D := [73.75, 85.25]
const LANTERN_H := 5.8
const PILASTERS := [[109.0, 112.0], [118.5, 121.5], [126.0, 129.0]]   ## on the long faces (x ranges)
const Y_DEEP := -600.0

# --- colours (sRGB; MERIDIAN's stone toned by 0.7 in linear light) -----------------------
const C_FLOOR := Color("#10191d")
const C_JOINT := Color("#1a262c")
const C_DEEP := Color("#0c1317")
const C_WALL := Color("#182429")     ## faces north / south
const C_WALL_X := Color("#1b292e")   ## faces east / west
const C_PIER := Color("#212e35")
const C_KERB := Color("#32434a")
const C_RAIL := Color("#11181c")
const C_SHAFT := Color("#10161a")
const C_HOT := Color("#f6c27a")
const C_DECK := Color("#2c3439")     ## east_street.gd _lower_deck floor (seen from its CAMREF)
const RAIL_OPTS := {"height": 1.1, "spacing": 1.6, "post_w": 0.09, "rail_w": 0.1, "rail_h": 0.08, "mid": true, "mid_frac": 0.5}

var b
var _srcs: Array = []


func build(builder) -> void:
	b = builder
	var prev_light: float = b.light
	b.light = 0.0
	for d in LANTERN_D:
		# under each lantern head: a soft pool (stronger than MERIDIAN's plaza: here they are the only light)
		_srcs.append(Light.area(W(LANTERN_X, Y_T + 2.3, d), Vector3.DOWN, Vector3(0.3, 0, 0), Vector3(0, 0, 0.3), 0.55, 2.4,
			Vector2.ZERO, 0.5))
	_abutment()
	_terrace()
	_stair()
	_bridge()
	_kerbs()
	_paving()
	_railings()
	for d in LANTERN_D:
		_lantern(LANTERN_X, d)
	b.light = prev_light
	b.anchor("link", {"x_deck": X_DECK, "x_bd": X_BD, "x_head": X_HEAD, "x_foot": X_FOOT, "x_end": X_END,
		"d_s": D_S, "d_n": D_N, "y_t": Y_T, "y_b": Y_B, "rail_s": RAIL_S, "rail_n": RAIL_N})


# =====================================================================================
# helpers
# =====================================================================================

static func W(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d)


## warm painted light from the lanterns on any surface near them
func lit(base: Color, p: Vector3, n: Vector3) -> Color:
	var k: float = Light.k_at(_srcs, p, n)
	if n.y > 0.5:
		k *= 0.75
	return Light.add(base, k) if k > 0.0005 else base


## stone: north / south faces WALL, east / west WALL_X, up / down DEEP; a soft height ramp
## (darker low, a little lighter at the top), lit by the lanterns
func stone(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return lit(C_DEEP, p, n)
	var c: Color = C_WALL_X if absf(n.x) > absf(n.z) else C_WALL
	var t: float = clampf((p.y + 40.0) / 44.0, 0.0, 1.0)
	c = c.darkened(0.25 * (1.0 - t))
	return lit(c, p, n)


func pier(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return lit(C_DEEP, p, n)
	var c: Color = C_PIER.lightened(0.03) if absf(n.x) > absf(n.z) else C_PIER
	var t: float = clampf((p.y + 40.0) / 44.0, 0.0, 1.0)
	return lit(c.darkened(0.25 * (1.0 - t)), p, n)


## the walking surface: MERIDIAN's dark floor; near the deck (x < 113) it starts in the deck's colour
func floor_col(p: Vector3, n: Vector3) -> Color:
	if n.y < 0.5:
		return stone(p, n)
	var c: Color = C_FLOOR
	if p.x < 113.0:
		var deck: Color = Street.uf(C_DECK, p)
		c = deck.lerp(C_FLOOR, smoothstep(X_DECK, 113.0, p.x))
	return lit(c, p, n)


func kerb_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return lit(C_DEEP, p, n)
	return lit(C_KERB, p, n)


func joint_col(p: Vector3, n: Vector3) -> Color:
	return lit(C_JOINT, p, n)


func rail_col(p: Vector3, n: Vector3) -> Color:
	return lit(C_RAIL, p, n)


func shaft_col(p: Vector3, n: Vector3) -> Color:
	return lit(C_SHAFT, p, n)


func hot_col(_p: Vector3, _n: Vector3) -> Color:
	return C_HOT


static func _cuts(a: float, c: float, step: float, extra: Array = []) -> Array:
	var r: Array = [a]
	var n: int = maxi(1, int(ceil((c - a) / step)))
	for i in range(1, n):
		r.append(a + (c - a) * float(i) / float(n))
	for e in extra:
		if float(e) > a + 0.05 and float(e) < c - 0.05:
			r.append(float(e))
	r.append(c)
	r.sort()
	return r


## Closed box x0..x1, y0..y1, d0..d1, every face cut into cells of about `step` m (the vertical
## faces also at the heights in `ys`). skip: faces left out ("w", "e", "n", "s", "t", "b") where
## another solid closes them exactly.
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh: Callable, step: float = 4.0,
		skip: Array = [], ys: Array = []) -> void:
	var xs: Array = _cuts(x0, x1, step)
	var dz: Array = _cuts(d0, d1, step)
	var yy: Array = _cuts(y0, y1, maxf(step, (y1 - y0) / 24.0), ys)
	if not skip.has("n"):
		_grid(func(u, v): return W(u, v, d1), xs, yy, sh, Vector3(0, 0, -1))
	if not skip.has("s"):
		_grid(func(u, v): return W(u, v, d0), xs, yy, sh, Vector3(0, 0, 1))
	if not skip.has("e"):
		_grid(func(u, v): return W(x1, v, u), dz, yy, sh, Vector3(1, 0, 0))
	if not skip.has("w"):
		_grid(func(u, v): return W(x0, v, u), dz, yy, sh, Vector3(-1, 0, 0))
	if not skip.has("t"):
		_grid(func(u, v): return W(u, y1, v), xs, dz, sh, Vector3.UP)
	if not skip.has("b"):
		_grid(func(u, v): return W(u, y0, v), xs, dz, sh, Vector3.DOWN)


func _grid(f: Callable, us: Array, vs: Array, sh: Callable, n: Vector3) -> void:
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.quad(f.call(us[i], vs[j]), f.call(us[i + 1], vs[j]), f.call(us[i + 1], vs[j + 1]), f.call(us[i], vs[j + 1]), sh, n)


## the heights where tall faces get a ring of vertices (the height ramp, the fog)
const LEVELS := [-320.0, -170.0, -90.0, -45.0, -18.0, -8.0, -4.0, -2.0]


# =====================================================================================
# the abutment, the terrace, the stair, the bridge
# =====================================================================================

func _abutment() -> void:
	var st := Callable(self, "stone")
	# the mass under terrace and stair, into the haze; its top under the stair is the stair's skirt
	box(X_MASS, X_FOOT, Y_DEEP, -0.3, D_S, D_N, st, 6.0, [], LEVELS)
	# under the terrace slab up to its soffit
	box(X_MASS, X_HEAD, -0.3, Y_T - SLAB, D_S, D_N, st, 3.0, ["b", "t"])
	# three broad shallow pilasters on the north and south faces (the south ones only east of block D)
	var pr := Callable(self, "pier")
	for a in PILASTERS:
		var x0: float = float(a[0])
		var x1: float = float(a[1])
		var top: float = Y_T - SLAB - 0.4 if x1 <= X_HEAD else -0.7
		box(x0, x1, Y_DEEP, top, D_N - 0.3, D_N + 0.35, pr, 6.0, [], LEVELS)
		if x0 >= X_BD + 0.5:
			box(x0, x1, Y_DEEP, top, D_S - 0.35, D_S + 0.3, pr, 6.0, [], LEVELS)
	# and two on the east face, either side of the bridge's girder
	for dd in [[D_S + 0.5, D_S + 2.1], [D_N - 2.1, D_N - 0.5]]:
		box(X_FOOT - 0.3, X_FOOT + 0.35, Y_DEEP, -BRIDGE_T - 0.4, float(dd[0]), float(dd[1]), pr, 6.0, [], LEVELS)


func _terrace() -> void:
	# the slab, its top the walking floor; the west face is closed by the deck's end (x 105.2,
	# the same slab depth) and, south of d 76, lies inside block D
	box(X_DECK, X_HEAD, Y_T - SLAB, Y_T, D_S, D_N, Callable(self, "floor_col"), 1.0, ["w"])


func _stair() -> void:
	var rise: float = (Y_T - Y_B) / RISERS
	var run: float = (X_FOOT - X_HEAD) / RISERS
	var d0: float = D_S + PARAPET
	var d1: float = D_N - PARAPET
	var tread := func(p: Vector3, n: Vector3) -> Color:
		if n.y > 0.5:
			return lit(C_FLOOR, p, n)
		if n.x > 0.5:
			return lit(C_PIER, p, n)        # the risers, toward the bridge: a step lighter
		return stone(p, n)
	b.stairs(W(X_FOOT, Y_B, d0), Vector3(-1, 0, 0), Vector3(0, 0, -(d1 - d0)), RISERS, rise, run, tread, 0.3)
	# closed parapets on both sides, sloping with the flight, running 0.3 m onto the bridge and the terrace
	var psh := func(p: Vector3, n: Vector3) -> Color:
		if n.y > 0.3:
			return lit(C_KERB.darkened(0.25), p, n)   # the sloping coping: a lighter line
		if n.y < -0.5:
			return lit(C_DEEP, p, n)
		return pier(p, n)
	for dd in [[D_S, D_S + PARAPET], [D_N - PARAPET, D_N]]:
		var a := PackedVector3Array()
		var c := PackedVector3Array()
		for q in [Vector2(X_HEAD - 0.3, Y_B - 0.3), Vector2(X_FOOT + 0.3, Y_B - 0.3), Vector2(X_FOOT + 0.3, Y_B + 0.95),
				Vector2(X_HEAD, Y_T + 0.95), Vector2(X_HEAD - 0.3, Y_T + 0.95)]:
			a.append(W(q.x, q.y, float(dd[0])))
			c.append(W(q.x, q.y, float(dd[1])))
		b.loft(a, c, psh)


func _bridge() -> void:
	# the deck: its west end is closed by the abutment / the first riser, its east end by the
	# stub head's end face (x 150, the same depth band 0 .. -2)
	box(X_FOOT, X_END, Y_B - BRIDGE_T, Y_B, D_S, D_N, Callable(self, "floor_col"), 1.5, ["w"])
	var gw: float = GIRDER[0]
	box(X_FOOT, X_END - 1.0, Y_B - BRIDGE_T - float(GIRDER[1]), Y_B - BRIDGE_T, D_AX - gw, D_AX + gw, Callable(self, "pier"), 3.0, ["w"])


## slim lighter kerbs on the open edges (not where the parapets stand)
func _kerbs() -> void:
	var ks := Callable(self, "kerb_col")
	var ki: float = KERB[0]
	var ko: float = KERB[1]
	var kh: float = KERB[2]
	# terrace: north from the deck's end, south from block D's end face, both to the stair head
	box(X_DECK, X_HEAD, Y_T - 0.3, Y_T + kh, D_N - ki, D_N + ko, ks, 1.0)
	box(X_BD, X_HEAD, Y_T - 0.3, Y_T + kh, D_S - ko, D_S + ki, ks, 1.0)
	# bridge: from the parapets' feet to the stub head
	box(X_FOOT + 0.3, X_END, Y_B - 0.3, Y_B + kh, D_N - ki, D_N + ko, ks, 1.0)
	box(X_FOOT + 0.3, X_END, Y_B - 0.3, Y_B + kh, D_S - ko, D_S + ki, ks, 1.0)


## MERIDIAN's paving: two long joints either side of the axis, cross joints every PAVE m
func _paving() -> void:
	var js := Callable(self, "joint_col")
	var jw: float = JOINT_W * 0.5
	var y1: float = 0.015
	var ki: float = KERB[0] + 0.05
	for dj in [D_AX - PAVE * 0.5, D_AX + PAVE * 0.5]:
		box(X_DECK + 0.4, X_HEAD - 0.05, Y_T, Y_T + y1, dj - jw, dj + jw, js, 1.0)
		box(X_FOOT + 0.35, X_END - 0.1, Y_B, Y_B + y1, dj - jw, dj + jw, js, 1.0)
	var x: float = X_HEAD - PAVE
	while x > X_DECK + 1.0:
		var d0: float = (D_S + ki) if x > X_BD + 0.2 else D_BLOCK + 0.05
		box(x - jw, x + jw, Y_T, Y_T + y1, d0, D_N - ki, js, 1.0)
		x -= PAVE
	x = X_FOOT + PAVE
	while x < X_END - 1.0:
		box(x - jw, x + jw, Y_B, Y_B + y1, D_S + ki, D_N - ki, js, 1.0)
		x += PAVE


## A railing as builder.railing, but the first / last post can be left out where the run
## joins a post that is already there (the deck's corner post, MERIDIAN's corner posts).
func rail_run(path: PackedVector3Array, first_post: bool, last_post: bool, mid_frac: float = 0.5) -> void:
	var sh := Callable(self, "rail_col")
	var o: Dictionary = RAIL_OPTS.duplicate()
	o["mid_frac"] = mid_frac
	var h: float = o["height"]
	for i in range(path.size() - 1):
		var a: Vector3 = path[i]
		var c: Vector3 = path[i + 1]
		b.beam(a + Vector3(0, h, 0), c + Vector3(0, h, 0), o["rail_w"], o["rail_h"], sh)
		b.beam(a + Vector3(0, h * float(o["mid_frac"]), 0), c + Vector3(0, h * float(o["mid_frac"]), 0),
			float(o["rail_w"]) * 0.6, float(o["rail_h"]) * 0.6, sh)
		var nseg: int = maxi(1, int(round(a.distance_to(c) / float(o["spacing"]))))
		var last: bool = i == path.size() - 2
		for k in range(nseg + (1 if last else 0)):
			if k == 0 and i == 0 and not first_post:
				continue
			if last and k == nseg and not last_post:
				continue
			b.post(a.lerp(c, float(k) / float(nseg)), h, o["post_w"], sh)


func _railings() -> void:
	# terrace: north from the deck railing's corner post, south from block D's end face; both end
	# at the stair head's parapet
	# (mid rail at the deck railing's height, 0.52)
	rail_run(PackedVector3Array([W(X_RAIL_DECK, Y_T, RAIL_N), W(X_HEAD, Y_T, RAIL_N)]), false, true, 0.52)
	rail_run(PackedVector3Array([W(X_BD, Y_T, RAIL_S), W(X_HEAD, Y_T, RAIL_S)]), true, true)
	# bridge: from the parapets' feet to MERIDIAN's corner posts
	for d in [RAIL_N, RAIL_S]:
		rail_run(PackedVector3Array([W(X_FOOT + 0.3, Y_B, d), W(X_RAIL_STUB, Y_B, d)]), true, false)


## MERIDIAN's lantern (station/regions/plaza.gd _lantern): stepped plinth, slim shaft, a lit head
## under a dark cap.
func _lantern(x: float, d: float) -> void:
	var ps := Callable(self, "pier")
	var ss := Callable(self, "shaft_col")
	var y: float = Y_T
	var h: float = LANTERN_H
	box(x - 0.55, x + 0.55, y, y + 0.8, d - 0.55, d + 0.55, ps, 50.0)
	box(x - 0.4, x + 0.4, y + 0.8, y + 1.25, d - 0.4, d + 0.4, ps, 50.0)
	box(x - 0.13, x + 0.13, y + 1.25, y + h - 1.45, d - 0.13, d + 0.13, ss, 50.0)
	box(x - 0.24, x + 0.24, y + h - 1.45, y + h - 1.3, d - 0.24, d + 0.24, ss, 50.0)
	box(x - 0.26, x + 0.26, y + h - 1.3, y + h - 0.42, d - 0.26, d + 0.26, Callable(self, "hot_col"), 50.0)
	box(x - 0.38, x + 0.38, y + h - 0.42, y + h - 0.2, d - 0.38, d + 0.38, ss, 50.0)
	box(x - 0.1, x + 0.1, y + h - 0.2, y + h, d - 0.1, d + 0.1, ss, 50.0)
