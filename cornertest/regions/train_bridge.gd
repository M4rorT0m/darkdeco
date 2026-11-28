extends RefCounted
## Corner test, territory "canyon": the train viaduct as one closed arcade.
##
## Scene 1 (regions/train_bridge.gd) built the arcade between the left building and the right
## building only (concept u 270-640) and let it stop in mid-air. Here it is one solid that runs
## diagonally north-east through the whole plan: 19 openings / 20 piers, s -280 .. +307 m
## (s 0 = the deck edge at concept u 275), with deck, soffits, front and back face, piers down to
## plan.gd Y_DEEP, the fence on the far side, and the same pier facings on the back.
## Both ends run into the terminal towers that cornertest/regions/chasm.gd builds.
##
## What scene 1 shows keeps scene 1's measured numbers: the frame, the two visible openings, the
## central pier with its facings B / C / D, the plain pier left of it, every sampled color.
## What it never showed, and what is now one consistent shape instead of a fit to the painting:
##   * the rhythm goes on as it is seen: plain pier, faced pier, plain pier ... (pier 0 at
##     u 270-295 is plain, pier 1 at u 483-553 carries the facings)
##   * every opening has the same barrel: one corner radius right through the wall (scene 1
##     fitted a different splayed corner to each visible arc of the painting)
##   * colors outside the visible stretch are the visible stretch's own base colors (the unfog
##     reference is clamped to s S_REF0..S_REF1 and y >= Y_REF_MIN), so the material does not
##     change along the viaduct
##   * the back face repeats the front in the building's darker tones
##
## LOCAL FRAME (shared with scripts/actors/train.gd, which loads the same static helpers from
## the old region; they are identical here)
##   s = metres along the viaduct (to the right / away), w = metres across it (0 = front face,
##   + = away from the scene 1 camera), y = world height.  frame() -> {o, dir, e}.

const B = preload("res://scripts/builder.gd")
const Plan = preload("res://cornertest/plan.gd")

const Y_DECK := 18.4              ## deck top = rail bed
const EDGE_A := Vector2(275.0, 302.0)   ## concept px on the deck's front-top edge (light line)
const EDGE_B := Vector2(625.0, 329.5)
const W_WALL := 4.6               ## arcade wall / deck thickness (front face -> back face)
const FENCE_W := 4.45             ## fence line (far side of the deck)
const FENCE_H := 1.66             ## top rail height above the deck (fits v 292.5 @ u 275)
const MID_H := 1.08               ## mid rail height (v ~ 303.5 @ u 340)
const ARCH_R := Vector2(4.5, 4.0)   ## corner radius of the arch openings (m): along s, vertical
const I_MIN := -9                 ## first / last opening (0 and 1 are the ones scene 1 shows)
const I_MAX := 9
const Y_REF_MIN := -60.0          ## below this the base color stays what it is here

var f: Dictionary = {}
var o: Vector3
var dir: Vector3
var e: Vector3
var b                              # DecoBuilder
var s_ref0 := 0.0                  ## the stretch scene 1 shows (u 262 .. 650): colors are measured here
var s_ref1 := 0.0


# =====================================================================================
# Frame helpers (static: also used by the train actor) -- identical to scene 1
# =====================================================================================

static func frame() -> Dictionary:
	var a: Vector3 = B.on_y(EDGE_A.x, EDGE_A.y, Y_DECK)
	var c: Vector3 = B.on_y(EDGE_B.x, EDGE_B.y, Y_DECK)
	var d: Vector3 = Vector3(c.x - a.x, 0.0, c.z - a.z).normalized()   # along, to the right/away
	var ee: Vector3 = Vector3(d.z, 0.0, -d.x)                          # across, away from camera
	return {"o": Vector3(a.x, 0.0, a.z), "dir": d, "e": ee}


## World point at (s, y, w) in the viaduct frame.
static func fpos(fr: Dictionary, s: float, y: float, w: float) -> Vector3:
	return fr["o"] + fr["dir"] * s + fr["e"] * w + Vector3(0.0, y, 0.0)


## s of the vertical line of plane w that renders at concept column u.
static func fs_at_u(fr: Dictionary, u: float, w: float = 0.0) -> float:
	var ox: float = fr["o"].x + fr["e"].x * w
	var oz: float = fr["o"].z + fr["e"].z * w
	var dx: float = fr["dir"].x
	var dz: float = fr["dir"].z
	var k: float = u - B.U0
	# 1000*x = k*depth, depth = -z
	return (-k * oz - B.F * ox) / (B.F * dx + k * dz)


## height y of the point (s, ., w) that renders at concept row v.
static func fy_at_v(fr: Dictionary, v: float, s: float, w: float = 0.0) -> float:
	var p: Vector3 = fpos(fr, s, 0.0, w)
	return B.CAM.y + (B.V0 - v) * (-p.z) / B.F


func V(s: float, y: float, w: float) -> Vector3:
	return o + dir * s + e * w + Vector3(0.0, y, 0.0)


func s_at(u: float, w: float = 0.0) -> float:
	return fs_at_u(f, u, w)


func y_at(v: float, s: float, w: float = 0.0) -> float:
	return fy_at_v(f, v, s, w)


# =====================================================================================
# Painting: every face gets a TARGET concept colour (sampled), unfogged per vertex.
# spec = {"front": c, "left": c, "right": c, "bottom": c, "top": c, "back": c}
#   c = "#rrggbb"  |  Array of [y, "#rrggbb"] stops (vertical gradient, ascending y)
#   |  Callable(p: Vector3) -> Color (target colour)
# The target is looked up and unfogged at the vertex's REFERENCE point: the vertex itself on
# the stretch scene 1 shows, the nearest point of that stretch everywhere else.
# =====================================================================================

func _facing(n: Vector3) -> String:
	var best := "front"
	var bd := -2.0
	for kv in [["front", -e], ["back", e], ["left", -dir], ["right", dir], ["top", Vector3.UP], ["bottom", Vector3.DOWN]]:
		var dd: float = n.dot(kv[1])
		if dd > bd:
			bd = dd
			best = kv[0]
	return best


static func _stops(stops: Array, y: float) -> Color:
	if y <= float(stops[0][0]):
		return Color(String(stops[0][1]))
	for i in range(1, stops.size()):
		if y <= float(stops[i][0]):
			var t: float = (y - float(stops[i - 1][0])) / (float(stops[i][0]) - float(stops[i - 1][0]))
			return Color(String(stops[i - 1][1])).lerp(Color(String(stops[i][1])), t)
	return Color(String(stops[stops.size() - 1][1]))


func _target(c, p: Vector3) -> Color:
	if c is Callable:
		return (c as Callable).call(p)
	if c is Array:
		return _stops(c, p.y)
	return Color(String(c))


## The point whose measured color a vertex takes.
func _ref(p: Vector3) -> Vector3:
	var r: Vector3 = p - o
	var s: float = r.dot(dir)
	var w: float = r.dot(e)
	return V(clampf(s, s_ref0, s_ref1), maxf(p.y, Y_REF_MIN), w)


func paint(spec: Dictionary) -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		var key: String = _facing(n)
		var c = spec.get(key, spec.get("all", spec.get("front")))
		var pr: Vector3 = _ref(p)
		return B.unfog(_target(c, pr), pr)


## Solid prism: profile in the (s, y) plane, extruded across the viaduct from w0 to w1.
func prism_sw(profile: Array, w0: float, w1: float, shade) -> void:
	var fa := PackedVector3Array()
	var fb := PackedVector3Array()
	for q in profile:
		fa.append(V(q.x, q.y, w0))
		fb.append(V(q.x, q.y, w1))
	b.loft(fa, fb, shade)


## Axis-aligned box in the viaduct frame.
func box_sw(s0: float, s1: float, y0: float, y1: float, w0: float, w1: float, shade) -> void:
	prism_sw([Vector2(s0, y0), Vector2(s1, y0), Vector2(s1, y1), Vector2(s0, y1)], w0, w1, shade)


# =====================================================================================
# Build
# =====================================================================================

func build(builder) -> void:
	b = builder
	f = frame()
	o = f["o"]
	dir = f["dir"]
	e = f["e"]
	s_ref0 = s_at(262.0)
	s_ref1 = s_at(650.0)
	b.anchor("viaduct_frame", f)
	b.anchor("viaduct_deck_y", Y_DECK)

	var lay: Dictionary = layout()
	b.anchor("viaduct_s_range", Vector2(lay["s_l"], lay["s_r"]))
	build_deck(lay)
	build_piers(lay)
	build_arch_corners(lay)
	build_fence(lay)


## Arcade layout along s (front plane w = 0), from the concept:
##   left pier front face ends at u 295 (left jamb of the left opening)
##   central pier front face u 503..552 (its left face shows as the dark strip u 483..503)
func layout() -> Dictionary:
	var s_o1a: float = s_at(295.0)           # left opening, left jamb (front edge)
	var s_p1a: float = s_at(503.0)           # central pier front-left edge
	var s_p1b: float = s_at(553.5)           # central pier front-right edge (= right opening jamb)
	var span: float = s_p1a - s_o1a          # opening width (m)
	var pier: float = s_p1b - s_p1a          # pier width (m)
	# arch top: the visible (back) edge of the soffit of the left opening is at v 337 @ u 340
	var y_arch: float = y_at(337.0, s_at(340.0, W_WALL), W_WALL)
	# openings as [s0, s1, left corner radii, right corner radii] in one regular rhythm.
	# Corner radii are [front (rs, ry), back (rs, ry)]. Scene 1 fitted a different, splayed
	# corner to each visible arc of the painting (front 6.0x4.5 / 5.0x3.0 / 1x1, back 1x1 /
	# 4.5x4.0); a real arcade has one barrel, so every corner is the same quarter ellipse right
	# through the wall. 4.5 x 4.0 is the radius the painting shows on the largest part of the
	# visible arcs (the back edge of the left opening's right corner).
	var rad: Array = [ARCH_R, ARCH_R]
	var openings: Array = []
	for i in range(I_MIN, I_MAX + 1):
		var a0: float = s_o1a + i * (span + pier)
		openings.append([a0, a0 + span, rad, rad])
	return {
		"s_l": s_o1a + I_MIN * (span + pier) - pier,
		"s_r": s_o1a + I_MAX * (span + pier) + span + pier,
		"y_arch": y_arch, "span": span, "pier": pier,
		"openings": openings, "s_p1a": s_p1a, "s_p1b": s_p1b, "s_o1a": s_o1a,
	}


## Cut points along s: 3 m steps on the stretch scene 1 shows (the per-vertex color ramp follows
## the perspective there), one piece on either side of it (the base color is constant there).
func cuts(s0: float, s1: float) -> Array:
	var a: float = s_ref0 - 6.0
	var c: float = s_ref1 + 6.0
	var out: Array = [s0]
	var n: int = int(ceil((c - a) / 3.0))
	for i in n + 1:
		out.append(a + (c - a) * i / n)
	out.append(s1)
	return out


# -------------------------------------------------------------------------------------
# Deck slab + fascia + cornice line
# -------------------------------------------------------------------------------------

## Fascia colour ramp along the viaduct (concept): #1c2c36 @ u 280-430, #1e303a @ u 470,
## #1f313d @ u 560-628 (atmospheric lightening with distance).
func fascia_col(p: Vector3) -> Color:
	var u: float = B.proj(p).x
	if u < 430.0:
		return Color("#1c2c36")
	if u < 480.0:
		return Color("#1c2c36").lerp(Color("#1e303a"), (u - 430.0) / 50.0)
	if u < 560.0:
		return Color("#1e303a").lerp(Color("#1f313d"), (u - 480.0) / 80.0)
	return Color("#1f313d")


func build_deck(lay: Dictionary) -> void:
	var y_arch: float = lay["y_arch"]
	# the back face and the rail bed take the fascia's darker tone
	var sh := paint({"front": fascia_col, "bottom": fascia_col, "left": fascia_col, "right": fascia_col,
		"top": "#1c2c36", "back": "#1c2c36"})
	var cs: Array = cuts(lay["s_l"], lay["s_r"])
	for i in cs.size() - 1:
		box_sw(cs[i], cs[i + 1], y_arch, Y_DECK - 0.16, 0.0, W_WALL, sh)
	# cornice: thin lighter band at the very top of the fascia (the light line, 1-2 px); the back
	# edge carries the same band in the dark tone
	var cor := paint({"front": cornice_col, "top": "#1e2e38", "all": "#26343c"})
	for i in cs.size() - 1:
		box_sw(cs[i], cs[i + 1], Y_DECK - 0.16, Y_DECK, -0.06, W_WALL + 0.06, cor)


## Light line colour: #4a5862 left of the train (u < 410), #36444d under the train.
func cornice_col(p: Vector3) -> Color:
	var u: float = B.proj(p).x
	return Color("#4a5a64").lerp(Color("#36444d"), clampf((u - 400.0) / 40.0, 0.0, 1.0))


# -------------------------------------------------------------------------------------
# Piers (down into the deep fog)
# -------------------------------------------------------------------------------------

## Vertical colour stops sampled from the concept (y in metres, at the pier depth ~ 110 m:
## y = 5.2 + (440 - v)*0.111).  The column keeps going below the left bridge (v > 555) and
## slowly dissolves into the haze toward the frame bottom (v 941 ~ y -50).
const A_STOPS := [[-90.0, "#3c5462"], [-49.7, "#354c5a"], [-45.9, "#324a56"], [-40.3, "#2e4652"], [-34.8, "#2d4350"],
	[-29.2, "#2b414c"], [-23.7, "#293d48"], [-18.1, "#273b46"], [-12.6, "#253944"], [-8.1, "#233742"],
	[-0.35, "#223540"], [3.0, "#20333e"], [11.9, "#1d303b"], [15.7, "#1d2f39"]]
const B_STOPS := [[-90.0, "#36505e"], [-50.0, "#30485a"], [-23.7, "#2e424d"], [-18.1, "#2d414c"], [-12.6, "#2c404b"],
	[-8.1, "#2a3e48"], [-0.35, "#2b3d48"], [3.0, "#2b3d47"], [9.6, "#273943"], [16.0, "#273943"]]
const C_STOPS := [[-90.0, "#36505e"], [-50.0, "#30485a"], [-23.7, "#2e424d"], [-18.1, "#2e424d"], [-12.6, "#2c404b"],
	[-8.1, "#2b3f48"], [-2.0, "#2d3f49"], [0.8, "#2c3e48"], [3.0, "#2b3d47"], [9.6, "#2a3c46"], [15.0, "#273943"], [18.4, "#273943"]]
const D_STOPS := [[-90.0, "#2d4555"], [-50.0, "#253944"], [-23.7, "#223541"], [-18.1, "#243843"], [-12.6, "#233742"],
	[-8.1, "#223440"], [3.0, "#233540"], [9.6, "#223440"], [16.5, "#243640"], [18.4, "#253741"]]
## plain pier front (u 270-295): #1c2c36 under the deck -> #22343f at the left bridge
const P0_STOPS := [[-60.0, "#2a3e4a"], [-1.0, "#22343f"], [1.4, "#20343d"], [4.0, "#1e313b"], [9.0, "#1e303a"],
	[13.0, "#1d2e38"], [17.0, "#1c2c36"]]
## dark core of the faced pier (shows only above the B chamfer, u 503-516, v 343-378)
const CORE_STOPS := [[-60.0, "#2c4250"], [0.0, "#21343f"], [10.0, "#1f313b"], [16.0, "#1f313b"]]


## y levels used to subdivide tall faces so the per-vertex colour stops (and the unfog)
## follow the height closely.
static func levels(y0: float, y1: float) -> Array:
	var out: Array = [y0]
	for y in [-200.0, -120.0, -90.0, -70.0, -60.0]:
		if y > y0 + 0.01 and y < y1 - 0.01:
			out.append(y)
	var y: float = -50.0
	while y < y1 - 0.5:
		if y > y0 + 0.5:
			out.append(y)
		y += 3.0
	out.append(y1)
	return out


## Boxes stacked between successive y levels (same s/w extent).
func stack_sw(s0: float, s1: float, y0: float, y1: float, w0: float, w1: float, shade) -> void:
	var ys: Array = levels(y0, y1)
	for i in ys.size() - 1:
		box_sw(s0, s1, ys[i], ys[i + 1], w0, w1, shade)


func build_piers(lay: Dictionary) -> void:
	var y_arch: float = lay["y_arch"]
	var ops: Array = lay["openings"]
	# plain piers: front P0 (measured on pier 0, u 270-295), jamb faces A (measured on the
	# central pier's left face), back = the front's tone
	var pier_sh := paint({"front": P0_STOPS, "left": A_STOPS, "right": A_STOPS, "back": P0_STOPS, "all": "#1d2f39"})
	var edges: Array = [lay["s_l"]]
	for op in ops:
		edges.append(op[0])
		edges.append(op[1])
	edges.append(lay["s_r"])
	# pier k stands left of opening I_MIN + k; the central pier is the one left of opening 1
	for k in range(0, edges.size() / 2):
		var a: float = edges[2 * k]
		var c: float = edges[2 * k + 1]
		var idx: int = I_MIN + k
		if posmod(idx, 2) == 1:
			build_faced_pier(lay, a)
		else:
			stack_sw(a, c, Plan.Y_DEEP, y_arch, 0.0, W_WALL, pier_sh)


## Faced pier (measured on the central one, concept u 483-552). Front face bands at v ~ 400:
##   B u 503-512 #273943 (its top is a 45 deg chamfer from (502,366) to (514,378)),
##   dark gap u 513-516 (= left face of the pilaster), C pilaster u 517-530 #2a3c46 (runs up
##   to the deck edge), D u 531-552 #223440 (also up to the deck edge, #253741 in the band).
##   Left face (u 483-503) #1d2f39 -> #20333e lower; the column fades into haze far below.
## s_a = the pier's left edge. The facings are measured as offsets from the central pier's left
## edge and repeated on every faced pier; the back face carries them point-mirrored in the
## darker tones (D for the slabs, B for the pilaster).
func build_faced_pier(lay: Dictionary, s_a: float) -> void:
	var y_arch: float = lay["y_arch"]
	var s0: float = lay["s_p1a"]
	var s_b: float = s_a + float(lay["pier"])
	var s_bm: float = s_a + s_at(513.0) - s0
	var s_c0: float = s_a + s_at(517.0) - s0
	var s_c1: float = s_a + s_at(530.5) - s0
	var y_top: float = Y_DECK - 0.16
	# core (its left face is the dark strip u 483-503 seen inside the left opening)
	stack_sw(s_a, s_b, Plan.Y_DEEP, y_arch, 0.0, W_WALL, paint({"front": CORE_STOPS, "left": A_STOPS, "right": A_STOPS,
		"back": CORE_STOPS, "all": "#1d2f39"}))
	# B facing slab with the 45 deg chamfered top (heights measured on the central pier)
	var bb := paint({"front": B_STOPS, "all": "#1d2f39"})
	var y_b_left: float = y_at(366.0, s0, -0.04)
	var y_b_right: float = y_at(378.0, s_at(513.0), -0.04)
	var y_b_low: float = minf(y_b_left, y_b_right)
	stack_sw(s_a, s_bm, Plan.Y_DEEP, y_b_low, -0.04, 0.2, bb)
	prism_sw([Vector2(s_a, y_b_low), Vector2(s_bm, y_b_low), Vector2(s_bm, y_b_right), Vector2(s_a, y_b_left)], -0.04, 0.2, bb)
	# C pilaster: projects 0.45 m, full height up to the deck edge
	stack_sw(s_c0, s_c1, Plan.Y_DEEP, y_top, -0.45, 0.2, paint({"front": C_STOPS, "left": "#212f37", "all": "#1f2f39"}))
	# D facing slab, full height up to the deck edge
	stack_sw(s_c1, s_b, Plan.Y_DEEP, y_top, -0.03, 0.2, paint({"front": D_STOPS, "all": "#1f2f39"}))
	# the back face: the same three facings, point-mirrored (seen from the north-west the
	# chamfered slab is on the left again)
	var m: float = s_a + s_b
	var wb: float = W_WALL
	var kb := paint({"back": D_STOPS, "all": "#1d2f39"})
	stack_sw(m - s_bm, s_b, Plan.Y_DEEP, y_b_low, wb - 0.2, wb + 0.04, kb)
	prism_sw([Vector2(m - s_bm, y_b_low), Vector2(s_b, y_b_low), Vector2(s_b, y_b_left), Vector2(m - s_bm, y_b_right)], wb - 0.2, wb + 0.04, kb)
	stack_sw(m - s_c1, m - s_c0, Plan.Y_DEEP, y_top, wb - 0.2, wb + 0.45, paint({"back": B_STOPS, "right": "#212f37", "all": "#1f2f39"}))
	stack_sw(s_a, m - s_c1, Plan.Y_DEEP, y_top, wb - 0.2, wb + 0.03, paint({"back": D_STOPS, "all": "#1f2f39"}))


# -------------------------------------------------------------------------------------
# Rounded top corners of the openings (solid fillets through the wall)
# -------------------------------------------------------------------------------------

func build_arch_corners(lay: Dictionary) -> void:
	var y_arch: float = lay["y_arch"]
	var sh := paint({"front": fascia_col, "bottom": fascia_col, "left": "#1d2f39", "right": fascia_col, "back": "#1c2c36", "all": fascia_col})
	for op in lay["openings"]:
		corner(op[0], y_arch, 1.0, op[2][0], op[2][1], sh)    # top-left corner
		corner(op[1], y_arch, -1.0, op[3][0], op[3][1], sh)   # top-right corner


## Fillet between the jamb at s_j, the soffit at y_top and a quarter ellipse; the ellipse
## radii (rs along s, ry vertical) go from rf on the front face to rb on the back face.
## side = +1: the jamb is on the left of the opening, -1: on the right.
func corner(s_j: float, y_top: float, side: float, rf: Vector2, rb: Vector2, sh) -> void:
	var n: int = 12
	var fa := PackedVector3Array()
	var fb := PackedVector3Array()
	for cap in 2:
		var r: Vector2 = rf if cap == 0 else rb
		var w: float = 0.0 if cap == 0 else W_WALL
		var pts := PackedVector3Array()
		pts.append(V(s_j, y_top, w))
		var cs: float = s_j + side * r.x      # ellipse centre
		var cy: float = y_top - r.y
		for i in n + 1:
			var a: float = PI * 0.5 * float(i) / float(n)
			# from the jamb (bottom of the arc) up to the soffit
			pts.append(V(cs - side * r.x * cos(a), cy + r.y * sin(a), w))
		if cap == 0:
			fa = pts
		else:
			fb = pts
	b.loft(fa, fb, sh)


# -------------------------------------------------------------------------------------
# Fence on the far side of the deck (posts where the concept shows them).
# The near side has none: scene 1 shows the train and the far fence unobstructed above the
# light line, a near fence would cross both. The cornice band is the near edge's kerb.
# -------------------------------------------------------------------------------------

func build_fence(lay: Dictionary) -> void:
	var sh := paint({"all": "#0b1720"})
	var w: float = FENCE_W
	var s0: float = lay["s_l"]
	var s1: float = lay["s_r"]
	# rails
	beam_s(s0, s1, Y_DECK + FENCE_H - 0.16, Y_DECK + FENCE_H, w, 0.1, sh)
	beam_s(s0, s1, Y_DECK + MID_H - 0.1, Y_DECK + MID_H, w, 0.08, sh)
	# posts at the concept columns (on the fence line), then every ~3.2 m outside them
	var post_u: Array = [282.0, 316.0, 339.0, 368.0, 380.0, 397.5]
	var ss: Array = []
	for u in post_u:
		ss.append(s_at(u, w))
	var s_first: float = ss[0]
	var s_last: float = ss[ss.size() - 1]
	var k: float = s_first - 3.2
	while k > s0:
		ss.append(k)
		k -= 3.2
	k = s_last + 3.2
	while k < s1:
		ss.append(k)
		k += 3.2
	for sp in ss:
		beam_s(sp - 0.07, sp + 0.07, Y_DECK - 0.2, Y_DECK + FENCE_H, w, 0.1, sh)


## Bar along s at cross position w (thickness t across).
func beam_s(s0: float, s1: float, y0: float, y1: float, w: float, t: float, sh) -> void:
	box_sw(s0, s1, y0, y1, w - t * 0.5, w + t * 0.5, sh)
