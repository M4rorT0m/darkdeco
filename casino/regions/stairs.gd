extends RefCounted
## STAIRS: the grand staircase on the left, its three balustrades, the two lanterns on their
## plinths, and the painted light they throw. Owner: left. Notes: casino/notes/left.md.
##
## Solved on the concept with the casino lens (K.*): the first riser meets the floor on the
## line (310, 660) .. (665, 613), which is 11.7 m long and runs INTO depth (17.4 deg off the
## hall axis). So the flight climbs to the LEFT, toward the door wall, and the camera looks
## across it: the far balustrade shows its inner face, the near one its outer face, and the
## lowest eight steps flare out toward the camera along a low ribbed balustrade.
##
## Everything here lives in the STAIR FRAME: r = meters up the flight (0 = first riser),
## w = meters across it toward the camera (0 = inner face of the far balustrade), y = height.
## left_wall.gd uses the same frame (the door wall is the plane r = R_WALL).

const K = preload("res://casino/regions/kit.gd")

# ---- the stair frame ----
const TX := 0.29908           ## tread direction (x, depth) = (TX, TD): deeper and to the right
const TD := 0.95423
const F0X := -7.664           ## far end of the first riser on the floor: concept (665, 613)
const F0D := 49.448
const NF := Vector3(0.95423, 0.0, 0.29908)    ## a riser's normal (faces down the flight)
const NT := Vector3(-0.29908, 0.0, 0.95423)   ## normal of the faces that look at the camera

# ---- the flight: 23 steps of 0.152 x 0.2365 m, landing at y 3.5 ----
const N := 23
const RISE := 0.152
const RUN := 0.2365
const NOSE := 0.045           ## lit nosing line at the top of each riser (about 2.5 px)
const R_TOP := 5.203          ## the last riser
const Y_TOP := 3.496          ## the landing
const R_WALL := 6.2           ## the door wall (left_wall.gd)
const W_FOOT := 11.7          ## near end of the first riser: concept u 310
const R_C := 1.858            ## the corner where the flare meets the upper balustrade:
const W_C := 6.358            ## concept (397, 500)
const BAL := 0.2              ## thickness of the near balustrade (its lit top is the rail)
const BAL_F := 0.12           ## the far one is a thinner line in the concept
const W_IN := 6.158           ## inner face of the upper near balustrade (W_C - BAL)

# ---- rails (top edges, solved from the concept's lit lines) ----
const FAR_Y0 := 0.914         ## far rail top at r = 0, rising FAR_K per meter up to FAR_R1
const FAR_K := 0.6178
const FAR_R1 := 5.2
const NEAR_Y0 := 2.12         ## near rail top at the corner (r = R_C), rising NEAR_K
const NEAR_K := 0.6855
const NEAR_R1 := 5.45
const FLARE_Y0 := 1.23        ## flare rail top at the plinth
const FLARE_Y1 := 2.19        ## and at the corner

# ---- painted light on the floor in front of the stairs ----
const POOL_X := -5.0          ## middle of the warm wash: concept (610, 740)
const POOL_D := 28.2
const WALKER_SHADOW := false  ## off (lead): paint stays behind when he walks; the player actor gets a moving one

# ---- lanterns on plinths: [r0, r1, w0, w1] footprints and heights ----
const PL_L := [0.05, 1.0, 11.6, 12.55]        ## left plinth, concept u 218..310
const PL_L_Y := [1.57, 1.76, 1.89, 3.24, 3.3]   ## body top, slab top, base top, panes top, cap top
const PL_R := [0.0, 0.62, -0.64, 0.0]          ## right plinth, concept u 640..680
const PL_R_Y := [1.293, 1.464, 1.56, 2.64, 2.69]


func build(b) -> void:
	K.begin(b)
	_steps(b)
	_far_balustrade(b)
	_near_balustrade(b)
	_flare(b)
	_lantern(b, PL_L, PL_L_Y, 0.265, 0.13, 0.0,
		["#0e171d", "#292b2d", "#11181d", "#3e322a", "#181e23", "#3b2d23"], "#b9713a", "#f3a556")
	_lantern(b, PL_R, PL_R_Y, 0.15, 0.07, 0.05,
		["#24282b", "#353332", "#2a2c2c", "#352f2a", "#22272a", "#3a2f27"], "#cc7c3b", "#f4a758")
	_light(b)


# ---- frame math (static: left_wall.gd uses it too) ----

## world point of stair-frame (r, w) at height y
static func sp(r: float, w: float, y: float = 0.0) -> Vector3:
	return Vector3(F0X - TD * r - TX * w, y, -(F0D + TX * r - TD * w))


## plan point (x, depth) of stair-frame (r, w), for b.prism_y
static func xd(r: float, w: float) -> Vector2:
	return Vector2(F0X - TD * r - TX * w, F0D + TX * r - TD * w)


## w where concept column u meets the vertical plane r
static func w_at(u: float, r: float) -> float:
	var k: float = (u - K.U0) / K.F
	return (k * (F0D + TX * r) - (F0X - TD * r)) / (k * TD - TX)


## r where concept column u meets the vertical plane w
static func r_at(u: float, w: float) -> float:
	var k: float = (u - K.U0) / K.F
	return (k * (F0D - TD * w) - (F0X - TX * w)) / (-TD - k * TX)


## world point where the ray of concept pixel (u, v) meets the vertical plane r
static func on_r(u: float, v: float, r: float) -> Vector3:
	var p: Vector3 = sp(r, w_at(u, r))
	p.y = K.yv(v, -p.z)
	return p


## height at which concept row v is seen on the plane r at column u
static func y_on_r(u: float, v: float, r: float) -> float:
	return on_r(u, v, r).y


## a flat color per facing of a stair-frame box: fr = faces down the flight (the lit side),
## nr = faces the camera (the dark side), top, and everything else
static func faces(fr, nr, top = null, other = null) -> Callable:
	var c_fr := Color(fr)
	var c_nr := Color(nr)
	var c_top: Color = Color(top) if top != null else c_fr
	var c_oth: Color = Color(other) if other != null else c_nr
	return func(_p: Vector3, n: Vector3) -> Color:
		if n.y > 0.5:
			return c_top
		if n.y < -0.5:
			return c_oth
		if n.dot(NF) > 0.7:
			return c_fr
		if n.dot(NT) > 0.7:
			return c_nr
		return c_oth


## stair-frame box r0..r1, w0..w1, y0..y1 (closed)
static func obox(b, r0: float, r1: float, w0: float, w1: float, y0: float, y1: float, shade) -> void:
	b.prism_y(PackedVector2Array([xd(r0, w0), xd(r0, w1), xd(r1, w1), xd(r1, w0)]), y0, y1, shade)


## a vertical slab between two plan lines a0 -> a1 and b0 -> b1 (stair-frame (r, w) pairs);
## prof = its side profile as Vector2(t along the line 0..1, y)
static func fin(b, a0: Vector2, a1: Vector2, b0: Vector2, b1: Vector2, prof: Array, shade) -> void:
	var ca := PackedVector3Array()
	var cb := PackedVector3Array()
	for q in prof:
		var m: Vector2 = a0.lerp(a1, q.x)
		var m2: Vector2 = b0.lerp(b1, q.x)
		ca.append(sp(m.x, m.y, q.y))
		cb.append(sp(m2.x, m2.y, q.y))
	b.loft(ca, cb, shade)


# ---- colors as seen in the entry frame (concept px) ----

## risers: cool grey over most of the flight; warm only where the light of the hall reaches
## them, low down between concept columns 480 and 640 (sampled column by column)
static func riser_col(u: float, v: float) -> Color:
	var c: Color = K.ramp(v, [[430.0, "#2c3034"], [470.0, "#323435"], [500.0, "#393735"],
		[540.0, "#403a36"], [580.0, "#443b37"], [620.0, "#433a35"], [650.0, "#403b38"]])
	var ku: float = K.ramp(u, [[400.0, Color(0, 0, 0)], [480.0, Color(0.35, 0, 0)], [540.0, Color(1, 0, 0)],
		[600.0, Color(1, 0, 0)], [640.0, Color(0.5, 0, 0)], [670.0, Color(0.3, 0, 0)]]).r
	var k: float = ku * clampf((v - 470.0) / 90.0, 0.0, 1.0)
	return c.lerp(Color("#7c5137"), k)


## the lit edge of each tread: a thin amber line, faint at the top of the flight, glowing in
## its lower third (brightest around concept u 460..620)
static func tread_col(u: float, v: float) -> Color:
	var c: Color = K.ramp(v, [[440.0, "#353535"], [470.0, "#413b36"], [495.0, "#553f33"], [516.0, "#704932"],
		[545.0, "#744c34"], [560.0, "#8c5c37"], [600.0, "#9d5f38"], [635.0, "#a9663a"], [655.0, "#8a5a39"]])
	var ku: float = K.ramp(u, [[430.0, Color(0, 0, 0)], [480.0, Color(1, 0, 0)], [600.0, Color(1, 0, 0)],
		[650.0, Color(0.6, 0, 0)], [670.0, Color(0.4, 0, 0)]]).r
	var k: float = ku * clampf((v - 500.0) / 60.0, 0.0, 1.0)
	return c.lerp(Color("#c8783c"), 0.9 * k)


## near end of a step: on the flare below the corner, at the upper balustrade above it
static func w_near(r: float) -> float:
	if r >= R_C:
		return W_IN
	return lerpf(W_FOOT, W_C, r / R_C)


# ---- the flight ----

func _steps(b) -> void:
	var sh := func(p: Vector3, n: Vector3) -> Color:
		var q: Vector2 = K.proj(p)
		if n.y > 0.5:
			return tread_col(q.x, q.y)
		return riser_col(q.x, q.y)
	var nose: Callable = K.field(tread_col)
	var face: Callable = K.field(riser_col)
	# a tread's top is quieter than its lit edge (from above the flight is a dark mass with
	# amber lines, not an amber slab)
	var top: Callable = K.field(func(u: float, v: float) -> Color: return riser_col(u, v).lerp(tread_col(u, v), 0.3))
	for k in N:
		var r: float = RUN * k
		var wn: float = w_near(r)
		var plan := PackedVector2Array()
		plan.append(xd(r, 0.0))
		plan.append(xd(r, wn))
		if r < R_C:
			plan.append(xd(R_C, W_C))
			plan.append(xd(R_C, W_IN))
		plan.append(xd(R_WALL, W_IN))
		plan.append(xd(R_WALL, 0.0))
		# each step is a slab from its riser back to the wall: together a solid flight
		b.prism_y(plan, RISE * k, RISE * (k + 1), sh)
		# the riser's painted face and its lit nosing line, cut along the step so the color
		# fields (warm only in the middle of the flight) read as soft gradients
		var y0: float = RISE * k
		var y1: float = RISE * (k + 1)
		var nh: float = NOSE if k > 7 else NOSE + 0.012
		var nseg := 12
		for i in nseg:
			var wa: float = wn * float(i) / nseg
			var wb: float = wn * float(i + 1) / nseg
			b.quad(sp(r - 0.002, wa, y0), sp(r - 0.002, wb, y0), sp(r - 0.002, wb, y1 - nh),
				sp(r - 0.002, wa, y1 - nh), face, NF)
			b.quad(sp(r - 0.002, wa, y1 - nh), sp(r - 0.002, wb, y1 - nh), sp(r - 0.002, wb, y1),
				sp(r - 0.002, wa, y1), nose, NF)
		# the tread's painted top (seen from above and from the head of the flight), cut the
		# same way; its near end follows the flare
		var r1: float = r + RUN if k < N - 1 else R_WALL
		var wn1: float = w_near(r1)
		for i in nseg:
			var fa: float = float(i) / nseg
			var fb: float = float(i + 1) / nseg
			b.quad(sp(r, wn * fa, y1 + 0.002), sp(r, wn * fb, y1 + 0.002), sp(r1, wn1 * fb, y1 + 0.002),
				sp(r1, wn1 * fa, y1 + 0.002), top, Vector3.UP)


## far side: we see its inner face (a dark band between the step ends and the lit rail)
func _far_balustrade(b) -> void:
	var t0: float = 0.6 / R_WALL
	var t1: float = FAR_R1 / R_WALL
	var ya: float = FAR_Y0 + FAR_K * 0.6
	var yb: float = FAR_Y0 + FAR_K * FAR_R1
	fin(b, Vector2(0.0, 0.0), Vector2(R_WALL, 0.0), Vector2(0.0, -BAL_F), Vector2(R_WALL, -BAL_F),
		[Vector2(t0, 0.0), Vector2(t0, ya - 0.015), Vector2(t1, yb - 0.015), Vector2(1.0, yb - 0.015), Vector2(1.0, 0.0)],
		K.SG("#1a2128", "#25292c", 4.0, 0.8))
	# the rail: a slim cap that catches the light, dimmer toward the top
	var h := 0.025
	fin(b, Vector2(0.0, 0.01), Vector2(R_WALL, 0.01), Vector2(0.0, -BAL_F - 0.01), Vector2(R_WALL, -BAL_F - 0.01),
		[Vector2(t0, ya - h), Vector2(t0, ya), Vector2(t1, yb), Vector2(1.0, yb), Vector2(1.0, yb - h), Vector2(t1, yb - h)],
		K.SG("#553e2e", "#9a6036", 4.1, 1.3))


## near side above the corner: we see its outer face, one big dark shape down to the floor
func _near_balustrade(b) -> void:
	var t1: float = (NEAR_R1 - R_C) / (R_WALL - R_C)
	var yb: float = NEAR_Y0 + NEAR_K * (NEAR_R1 - R_C)
	fin(b, Vector2(R_C, W_C), Vector2(R_WALL, W_C), Vector2(R_C, W_IN), Vector2(R_WALL, W_IN),
		[Vector2(0.0, 0.0), Vector2(0.0, NEAR_Y0 - 0.015), Vector2(t1, yb - 0.015), Vector2(1.0, yb - 0.015), Vector2(1.0, 0.0)],
		K.SG("#141c22", "#1b2228", 4.5, 0.5))
	var h := 0.03
	fin(b, Vector2(R_C - 0.01, W_C + 0.01), Vector2(R_WALL, W_C + 0.01), Vector2(R_C - 0.01, W_IN - 0.01), Vector2(R_WALL, W_IN - 0.01),
		[Vector2(0.0, NEAR_Y0 - h), Vector2(0.0, NEAR_Y0), Vector2(t1, yb), Vector2(1.0, yb), Vector2(1.0, yb - h), Vector2(t1, yb - h)],
		K.SG("#4a382b", "#764d33", yb - 0.005, yb - 0.04))


## the flare: a thin low balustrade from the corner out to the left plinth; we see its inner
## face (a ribbed panel) and the lit top of its rail
func _flare(b) -> void:
	var a := Vector2(0.0, W_FOOT)
	var c := Vector2(R_C, W_C)
	var dirv: Vector2 = (c - a).normalized()
	var out := Vector2(-dirv.y, dirv.x)
	if out.y < 0.0:
		out = -out
	var th := 0.14
	fin(b, a, c, a + out * th, c + out * th,
		[Vector2(0.0, 0.0), Vector2(0.0, FLARE_Y0 - 0.02), Vector2(1.0, FLARE_Y1 - 0.02), Vector2(1.0, 0.0)],
		K.SG("#27292b", "#181e23", 2.2, 0.4))
	# ribs: thin dark vertical lines on the panel
	var inn: Vector2 = -out
	for i in 7:
		var t: float = 0.1 + 0.125 * i
		var m: Vector2 = a.lerp(c, t) + inn * 0.004
		var m2: Vector2 = a.lerp(c, t + 0.012) + inn * 0.004
		var y0: float = RISE * floorf(m.x / RUN + 1.0)
		var y1: float = lerpf(FLARE_Y0, FLARE_Y1, t) - 0.08
		b.quad(sp(m.x, m.y, y0), sp(m2.x, m2.y, y0), sp(m2.x, m2.y, y1), sp(m.x, m.y, y1), K.S("#10171c"))
	# the rail: lit top, dimmer side
	var h := 0.045
	var cap: Callable = func(_p: Vector3, n: Vector3) -> Color:
		return Color("#c0753c") if n.y > 0.5 else Color("#8f5935")
	fin(b, a + inn * 0.02, c + inn * 0.02, a + out * (th + 0.02), c + out * (th + 0.02),
		[Vector2(0.0, FLARE_Y0 - h), Vector2(0.0, FLARE_Y0), Vector2(1.0, FLARE_Y1), Vector2(1.0, FLARE_Y1 - h)], cap)


## a square lantern on a plinth, aligned with the stairs (so two faces show, as in the concept):
## plinth body, a smaller slab, the dark base, the amber panes in a dark frame, a dark cap.
## cols = [body dark, body lit, slab dark, slab lit, base dark, base lit]
func _lantern(b, fp: Array, ys: Array, inset: float, slab_in: float, dr: float, cols: Array, c_top: String, c_bot: String) -> void:
	var r0: float = fp[0]
	var r1: float = fp[1]
	var w0: float = fp[2]
	var w1: float = fp[3]
	obox(b, r0, r1, w0, w1, 0.0, ys[0], faces(cols[1], cols[0], cols[3]))
	obox(b, r0 + slab_in, r1 - slab_in, w0 + slab_in, w1 - slab_in, ys[0], ys[1], faces(cols[3], cols[2], cols[3]))
	# the lit face's inset panel: a thin darker outline
	var side: float = w1 - w0
	var pa: float = w0 + side * 0.24
	var pb: float = w1 - side * 0.24
	var py0: float = ys[0] * 0.09
	var py1: float = ys[0] * 0.89
	var ln := 0.016
	b.quad(sp(r0 - 0.002, pa, py0), sp(r0 - 0.002, pb, py0), sp(r0 - 0.002, pb, py1), sp(r0 - 0.002, pa, py1), K.S(Color(cols[1]).darkened(0.22)), NF)
	b.quad(sp(r0 - 0.004, pa + ln, py0 + ln), sp(r0 - 0.004, pb - ln, py0 + ln), sp(r0 - 0.004, pb - ln, py1 - ln), sp(r0 - 0.004, pa + ln, py1 - ln), K.S(cols[1]), NF)
	# thin lit edges of the two caps, on the side that faces the hall
	var lit := K.S("#7e4a28")
	b.quad(sp(r0 - 0.003, w0, ys[0] - 0.018), sp(r0 - 0.003, w1, ys[0] - 0.018), sp(r0 - 0.003, w1, ys[0]), sp(r0 - 0.003, w0, ys[0]), lit, NF)
	var rs: float = r0 + slab_in - 0.003
	b.quad(sp(rs, w0 + slab_in, ys[1] - 0.018), sp(rs, w1 - slab_in, ys[1] - 0.018), sp(rs, w1 - slab_in, ys[1]), sp(rs, w0 + slab_in, ys[1]), lit, NF)
	# the lantern
	var a0: float = r0 + inset + dr
	var a1: float = r1 - inset + dr
	var c0: float = w0 + inset
	var c1: float = w1 - inset
	var frame := "#12181d"
	obox(b, a0 - 0.02, a1 + 0.02, c0 - 0.02, c1 + 0.02, ys[1], ys[2], faces(cols[5], cols[4]))
	obox(b, a0, a1, c0, c1, ys[2], ys[3], faces(frame, frame))
	obox(b, a0 - 0.015, a1 + 0.015, c0 - 0.015, c1 + 0.015, ys[3], ys[4], faces("#1a1d1f", "#10161b", "#10161b", "#2a2420"))
	# panes: dimmer at the top, full amber from the middle down
	var yp0: float = ys[2] + 0.02
	var yp1: float = ys[3] - 0.02
	var glass: Dictionary = K.SG(c_top, c_bot, yp1, lerpf(yp0, yp1, 0.55))
	var m := 0.025
	var e := 0.006
	# the face toward the camera (w = c1): wide pane, a mullion, a narrow pane on the left
	var span: float = a1 - a0
	var cut: float = a1 - span * 0.2
	b.quad(sp(a0 + m, c1 + e, yp0), sp(cut - m * 0.5, c1 + e, yp0), sp(cut - m * 0.5, c1 + e, yp1), sp(a0 + m, c1 + e, yp1), glass, NT)
	b.quad(sp(cut + m * 0.5, c1 + e, yp0), sp(a1 - m, c1 + e, yp0), sp(a1 - m, c1 + e, yp1), sp(cut + m * 0.5, c1 + e, yp1), glass, NT)
	# the face down the flight (r = a0): wide pane, a mullion, a narrow pane on the right
	var span2: float = c1 - c0
	var cut2: float = c0 + span2 * 0.2
	b.quad(sp(a0 - e, c1 - m, yp0), sp(a0 - e, cut2 + m * 0.5, yp0), sp(a0 - e, cut2 + m * 0.5, yp1), sp(a0 - e, c1 - m, yp1), glass, NF)
	b.quad(sp(a0 - e, cut2 - m * 0.5, yp0), sp(a0 - e, c0 + m, yp0), sp(a0 - e, c0 + m, yp1), sp(a0 - e, cut2 - m * 0.5, yp1), glass, NF)
	# the two faces the entry camera never sees (the table view looks back at them): same panes
	b.quad(sp(a0 + m, c0 - e, yp0), sp(cut - m * 0.5, c0 - e, yp0), sp(cut - m * 0.5, c0 - e, yp1), sp(a0 + m, c0 - e, yp1), glass, -NT)
	b.quad(sp(cut + m * 0.5, c0 - e, yp0), sp(a1 - m, c0 - e, yp0), sp(a1 - m, c0 - e, yp1), sp(cut + m * 0.5, c0 - e, yp1), glass, -NT)
	b.quad(sp(a1 + e, c1 - m, yp0), sp(a1 + e, cut2 + m * 0.5, yp0), sp(a1 + e, cut2 + m * 0.5, yp1), sp(a1 + e, c1 - m, yp1), glass, -NF)
	b.quad(sp(a1 + e, cut2 - m * 0.5, yp0), sp(a1 + e, c0 + m, yp0), sp(a1 + e, c0 + m, yp1), sp(a1 + e, cut2 - m * 0.5, yp1), glass, -NF)


## painted light: a tight halo around each lantern, a warm wash on the floor at the foot
func _light(b) -> void:
	var cl: Vector3 = sp(0.8, 11.85, 2.55)
	b.glow(cl, 1.05, "#d2813f", 0.11, 2.2, 0.0, 1.0, 1.1)
	var cr: Vector3 = sp(0.55, -0.45, 2.1)
	b.glow(cr, 0.8, "#d2813f", 0.14, 2.2, 0.0, 1.0, 1.1)
	# the warm light on the floor in front of the stairs, where the detective stands: the
	# concept's brightest floor (about u 480..700, v 660..800, peak near (620, 740)). A long
	# soft shape, narrow across and stretched along the view like a sheen on polished stone.
	# The mirrored floor's gloss sits at y 0.008; this lies above it.
	_soft_floor(b, Vector3(POOL_X, 0.016, -POOL_D), 2.0, 11.0, Color("#d08040"), 0.72)
	if WALKER_SHADOW:
		# The mirrored floor's gloss layers are drawn AFTER the builder's overlays (material
		# priority 3 and 4 in casino/actors/reflection.gd, whatever the heights), so a shadow
		# in the overlay buffer gets the stairs' bright reflection mixed over it. The shadow
		# therefore goes into a buffer of its own: the same overlay shader, drawn last.
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/deco_overlay.gdshader")
		mat.render_priority = 6
		var keep = b.over
		b.over = b.custom_buffer(mat)
		_walker_shadow(b)
		b.over = keep


## a soft elliptical wash on the floor: full strength at the middle, gone at the rim
func _soft_floor(b, c: Vector3, rx: float, rz: float, col: Color, peak: float) -> void:
	var rings := [0.0, 0.14, 0.28, 0.42, 0.58, 0.78, 1.0]
	var seg := 40
	for j in range(rings.size() - 1):
		var t0: float = rings[j]
		var t1: float = rings[j + 1]
		var a0: float = peak * exp(-pow(t0 / 0.45, 2.0))
		var a1: float = peak * exp(-pow(t1 / 0.45, 2.0)) if t1 < 1.0 else 0.0
		for i in seg:
			var g0: float = TAU * float(i) / seg
			var g1: float = TAU * float(i + 1) / seg
			var p00 := c + Vector3(cos(g0) * rx * t0, 0.0, sin(g0) * rz * t0)
			var p01 := c + Vector3(cos(g1) * rx * t0, 0.0, sin(g1) * rz * t0)
			var p10 := c + Vector3(cos(g0) * rx * t1, 0.0, sin(g0) * rz * t1)
			var p11 := c + Vector3(cos(g1) * rx * t1, 0.0, sin(g1) * rz * t1)
			if j == 0:
				b.overlay_poly(PackedVector3Array([c, p10, p11]), [Color(col, a0), Color(col, a1), Color(col, a1)], 1.0, 0.0)
			else:
				b.overlay_poly(PackedVector3Array([p00, p10, p11, p01]), [Color(col, a0), Color(col, a1), Color(col, a1), Color(col, a0)], 1.0, 0.0)


## The detective's long shadow at his starting place (K.WALKER), thrown by the chandelier
## toward the lower left as in the concept: from his feet (562, 752) toward (300, 840).
## NOTE: this is paint on the floor, so it stays there when he walks away. It belongs on the
## player actor; WALKER_SHADOW = false removes it here.
func _walker_shadow(b) -> void:
	var p0: Vector3 = K.WALKER + Vector3(0.06, 0.02, 0.2)
	var dirv := Vector3(-0.15, 0.0, 0.989)
	var side := Vector3(0.989, 0.0, 0.15)
	var prof := [[0.0, 0.1, 0.86], [0.9, 0.3, 0.84], [2.4, 0.42, 0.8], [4.4, 0.47, 0.72], [6.5, 0.5, 0.6]]
	var dark := Color("#141b21")
	for i in range(prof.size() - 1):
		var a: Array = prof[i]
		var c: Array = prof[i + 1]
		var ca: Vector3 = p0 + dirv * float(a[0])
		var cc: Vector3 = p0 + dirv * float(c[0])
		b.overlay_poly(PackedVector3Array([ca - side * float(a[1]), ca + side * float(a[1]), cc + side * float(c[1]), cc - side * float(c[1])]),
			[Color(dark, a[2]), Color(dark, a[2]), Color(dark, c[2]), Color(dark, c[2])], 1.0, 0.0)
