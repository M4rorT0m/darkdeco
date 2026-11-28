extends RefCounted
## JUNCTION (corner test): what stands on the plaza and in the recess of the right building,
## rebuilt as closed solids at one consistent position each. Colors, proportions and painted
## light are scene 1's (regions/junction.gd); the shapes are real.
##
## Plan (meters; x = east, d = depth north of the scene 1 camera, world z = -d, y up):
##   STAIRS    x 17.1 .. 24.3, d 75.9 .. 90: 16 level steps (rise 0.366, run 0.48) up to the
##             landing at y 5.85. Near side: a closed stringer wall (d 75.45 .. 75.9) from riser 2
##             on, with a handrail; the two lowest steps run full width in front of its end.
##             Far side: a parapet wall (d 90 .. 90.47) with a light coping, which runs on
##             level along the landing's back wall as a string course to x 27.2.
##   LANDING   x 24.3 .. 36, d 75.75 .. 90, y 5.85: the top of a solid mass that goes down to the
##             ground. Railing on its south edge above the podium. Seam with the street: x = 36.
##   WALL      x 24.3 .. 36, d 90 .. 93.3, up to y 14.2: the landing's back wall, a block with the
##             doorway alcove (x 29.34 .. 35, 1 m deep), the door (recessed 0.12 m) and the
##             gooseneck lamp above it.
##   PODIUM    x 23.8 .. 36, d 60.8 .. 76.1, top y 5.42: the terrace between the plaza and the
##             right building's north face, one step below the landing.
##   GALLERY   the "upper walkway": a plain ramp that continues the stair-base strip north along
##             the foot of the building. Its canyon edge leaves the plaza edge (x 14.8) at d 82.25
##             and heads 12.7 deg west of north (the direction the painted railing lines give for
##             a 1.0 m railing); the floor is level (y 0) to the north face of the stair parapet
##             (d 90.47) and then rises 9 % to a closed lookout end at d 114.5 (y 2.16). 7.75 m
##             wide, 1.0 m railing, 0.3 m kerb on the building side. It is the top of a wedge
##             block whose underside is level at y -4.4, carried by the bank under the stairs and
##             by one pier under the lookout that falls into the canyon.
##   GROUND    the bank under stairs, landing, wall and podium, down into the fog.
## Painted light: every lit surface is painted by its world position (steps by height and depth,
## landing by distance from the door, gallery floor by distance along and across the ramp).
## There are no engine lights.

const Plan = preload("res://cornertest/plan.gd")

# ------------------------------------------------------------------------------ layout
const DN := 75.9            # stairs near face / landing front
const DF := 90.0            # stairs far side / landing back wall
const X0 := 17.1            # first riser
const NR := 16              # risers
const X_TOP := 24.3         # last riser = landing nosing
const RUN := (X_TOP - X0) / (NR - 1)
const H_LAND := 5.85        # Plan.Y_LANDING
const RISE := H_LAND / NR
const ST_W := 0.45          # near stringer thickness
const D_SO := DN - ST_W     # near stringer, face toward the plaza (its inner face is DN)
const D_LF := DN - 0.15     # landing front edge
const X_STR := X0 + 2.0 * RUN   # the stringer starts at riser 2
const KERB := 0.08          # stringer top above the nosing line
const PAR_IN := DF          # far parapet, face toward the steps
const PAR_OUT := DF + 0.47  # far parapet, face toward the gallery
const PAR_H := 1.48         # coping top above the nosing line
const PAR_FLAT := H_LAND + 1.38   # coping top along the landing
const COPE := 0.14          # coping height
const X_DADO := 27.23       # the parapet ends here as a plinth of the back wall
const HAND_H := 0.95        # handrail / landing railing height
const X_E := 36.0           # Plan.X_STREET_W
const XW := 23.8            # podium wall along the plaza
const PODIUM_Y := 5.42
const D_POD_S := 60.8       # 0.2 m into the right building's north face (Plan.D_BANK_N)
const WALL_TOP := 14.2
const D_WALL_N := 93.3
const D_ALC := 91.0         # alcove back panel
const ALC_X0 := 29.34
const ALC_X1 := 35.0
const ALC_Y1 := 12.67
const DOOR_X0 := 32.45
const DOOR_X1 := 34.05
const DOOR_Y1 := 10.2
const DOOR_IN := 0.12
const LAMP := Vector3(32.54, 10.26, -90.4)   # centre of the shade's rim

# gallery ramp
const G_K := Vector2(14.8, 82.25)     # the railing line leaves the plaza edge here (x, d)
const G_DIR := -0.2253                 # dx per meter of depth along the ramp (12.7 deg west of north)
const G_D0 := 90.47                    # the ramp starts rising here
const G_D1 := 114.5                    # closed lookout end
const G_SLOPE := 0.09
const G_XE := 21.0                     # building side of the ramp at d 90
const G_BOT := -4.4                    # underside of the ramp block
const G_RAIL := 1.0
const D_SEAM := 77.0                   # Plan.D_PLAZA_F: the plaza slab ends here

# ------------------------------------------------------------------------------ colors (scene 1 samples)
const C_STRINGER := "#141d24"
const C_STRINGER_END := "#242d34"
const C_HANDRAIL_N := "#080605"
const C_HANDRAIL_F := "#3a4147"
const C_PARAPET := "#181f25"
const C_BACKWALL := "#121b22"
const C_LAMP := "#221b16"
const C_DARK := "#111a21"         # deep shadow walls (scene 1's recess wall / lower wall)
const C_DARKER := "#10171d"

var b


func build(builder) -> void:
	b = builder
	b.light = 0.0
	b.fog = 1.0
	_stairs()
	_near_stringer()
	_far_parapet()
	_landing()
	_landing_railing()
	_wall_block()
	_alcove()
	_lamp()
	_podium()
	_ground()
	_gallery()
	_gallery_railing()
	_gallery_pier()
	_publish()


# =====================================================================================
# helpers
# =====================================================================================

## piecewise linear color ramp
static func ramp(xs: Array, cs: Array, x: float) -> Color:
	if x <= float(xs[0]):
		return Color(cs[0])
	for i in range(1, xs.size()):
		if x <= float(xs[i]):
			var t: float = (x - float(xs[i - 1])) / (float(xs[i]) - float(xs[i - 1]))
			return Color(cs[i - 1]).lerp(Color(cs[i]), t)
	return Color(cs[cs.size() - 1])


static func mul(c: Color, m: float) -> Color:
	return Color(c.r * m, c.g * m, c.b * m)


## flat final color (the fog between the scene 1 camera and the surface is compensated)
func T(col) -> Callable:
	var c: Color = Color(col) if col is String else col
	return func(p: Vector3, _n: Vector3) -> Color:
		return b.unfog(c, p)


## painted: fn(p, n) -> final color
func PT(fn: Callable) -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		return b.unfog(fn.call(p, n), p)


func W(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d)


## quad a-bq-c-dq as a grid with cells of at most `cell` meters (per-vertex paint needs vertices)
func gq(a: Vector3, bq: Vector3, c: Vector3, dq: Vector3, shade, n: Vector3, cell: float = 2.5) -> void:
	var nu: int = clampi(int(ceil(maxf(a.distance_to(bq), dq.distance_to(c)) / cell)), 1, 80)
	var nv: int = clampi(int(ceil(maxf(a.distance_to(dq), bq.distance_to(c)) / cell)), 1, 80)
	for i in nu:
		var s0: float = float(i) / nu
		var s1: float = float(i + 1) / nu
		for j in nv:
			var t0: float = float(j) / nv
			var t1: float = float(j + 1) / nv
			b.quad(a.lerp(bq, s0).lerp(dq.lerp(c, s0), t0), a.lerp(bq, s1).lerp(dq.lerp(c, s1), t0),
				a.lerp(bq, s1).lerp(dq.lerp(c, s1), t1), a.lerp(bq, s0).lerp(dq.lerp(c, s0), t1), shade, n)


## Closed axis-aligned box. sh: {"all": shade} plus optional "s" (south, faces the scene 1
## camera), "n", "w", "e", "t", "u" (underside); a face set to null is left out (it lies inside
## another solid of this region).
func solid(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh: Dictionary, cell: float = 3.0) -> void:
	var all = sh.get("all")
	var f = sh["s"] if sh.has("s") else all
	if f != null:
		gq(W(x0, y0, d0), W(x1, y0, d0), W(x1, y1, d0), W(x0, y1, d0), f, Vector3(0, 0, 1), cell)
	f = sh["n"] if sh.has("n") else all
	if f != null:
		gq(W(x0, y0, d1), W(x1, y0, d1), W(x1, y1, d1), W(x0, y1, d1), f, Vector3(0, 0, -1), cell)
	f = sh["w"] if sh.has("w") else all
	if f != null:
		gq(W(x0, y0, d0), W(x0, y0, d1), W(x0, y1, d1), W(x0, y1, d0), f, Vector3(-1, 0, 0), cell)
	f = sh["e"] if sh.has("e") else all
	if f != null:
		gq(W(x1, y0, d0), W(x1, y0, d1), W(x1, y1, d1), W(x1, y1, d0), f, Vector3(1, 0, 0), cell)
	f = sh["t"] if sh.has("t") else all
	if f != null:
		gq(W(x0, y1, d0), W(x1, y1, d0), W(x1, y1, d1), W(x0, y1, d1), f, Vector3.UP, cell)
	f = sh["u"] if sh.has("u") else all
	if f != null:
		gq(W(x0, y0, d0), W(x1, y0, d0), W(x1, y0, d1), W(x0, y0, d1), f, Vector3.DOWN, cell)


## Final color for the thin dark metalwork (rails, posts, lamp). These are sampled colors of
## small lamp-lit details; compensating the fog on such dark warm tones would push them to a
## saturated red when the camera comes close, so the fog leaves them alone instead.
func F(col) -> Dictionary:
	return {"all": col, "fog": 0.0, "light": 0.0}


## bar with a rectangular section between two points (rails), flat color
func bar(a: Vector3, c: Vector3, w: float, h: float, col) -> void:
	b.beam(a, c, w, h, F(col))


## vertical post with a square section
func post(x: float, d: float, y0: float, y1: float, w: float, col) -> void:
	b.box_d(x - w * 0.5, x + w * 0.5, y0, y1, d - w * 0.5, d + w * 0.5, F(col))


# =====================================================================================
# stairs
# =====================================================================================

## Scene 1's painted steps: bright nosing lines on darker steps, warm at the foot (the pool of
## light at the stair base) and at the top (the door lamp), a quarter brighter toward the near side.
const NOSE_W := 0.07
const NOSE_H := 0.10
const STEP_Y := [0.3, 0.9, 1.6, 2.4, 3.2, 4.0, 4.8, 5.3, 5.8]


static func _dmul(d: float, near: float, far: float) -> float:
	return lerpf(near, far, clampf((d - DN) / (DF - DN), 0.0, 1.0))


static func nosing_color(y: float, d: float) -> Color:
	return mul(ramp(STEP_Y, ["#a48a76", "#9a8876", "#8c8174", "#767068", "#686866", "#636567", "#626365", "#7a726d", "#b09079"], y),
		_dmul(d, 1.14, 0.86))


static func tread_color(y: float, d: float) -> Color:
	return mul(ramp(STEP_Y, ["#86664e", "#58463a", "#4c4036", "#3f3b37", "#363536", "#333537", "#323335", "#3a3431", "#5a4a3c"], y),
		_dmul(d, 1.12, 0.84))


static func riser_color(y: float, d: float) -> Color:
	return mul(ramp(STEP_Y, ["#86664e", "#4a3a2c", "#433730", "#38342f", "#303032", "#2d2f31", "#2c2d2f", "#34302d", "#3a2e25"], y),
		_dmul(d, 1.08, 0.86))


## height of the nosing line at x
static func nose_y(x: float) -> float:
	return RISE + (x - X0) * RISE / RUN


func _stairs() -> void:
	var sh_t: Callable = PT(func(p: Vector3, _n: Vector3) -> Color: return tread_color(p.y, b.depth(p)))
	var sh_r: Callable = PT(func(p: Vector3, _n: Vector3) -> Color: return riser_color(p.y, b.depth(p)))
	var sh_n: Callable = PT(func(p: Vector3, _n: Vector3) -> Color: return nosing_color(p.y, b.depth(p)))
	var left := Vector3(-1, 0, 0)
	for k in NR:
		var x: float = X0 + k * RUN
		var y0: float = k * RISE
		var y1: float = (k + 1) * RISE
		var dn: float = D_SO if k < 2 else DN
		# riser: body + lit top strip
		gq(W(x, y0, dn), W(x, y1 - NOSE_H, dn), W(x, y1 - NOSE_H, PAR_IN), W(x, y0, PAR_IN), sh_r, left)
		gq(W(x, y1 - NOSE_H, dn), W(x, y1, dn), W(x, y1, PAR_IN), W(x, y1 - NOSE_H, PAR_IN), sh_n, left)
		if k < NR - 1:
			# tread: lit nosing strip + body
			gq(W(x, y1, dn), W(x + NOSE_W, y1, dn), W(x + NOSE_W, y1, PAR_IN), W(x, y1, PAR_IN), sh_n, Vector3.UP)
			gq(W(x + NOSE_W, y1, dn), W(x + RUN, y1, dn), W(x + RUN, y1, PAR_IN), W(x + NOSE_W, y1, PAR_IN), sh_t, Vector3.UP)
		if k < 2:
			# the open south ends of the two lowest steps, lit like the stair base
			var cap: Callable = PT(func(p: Vector3, _n: Vector3) -> Color:
				return Color("#5d5046").lerp(Color("#8e7d6c"), clampf((p.y - y1 + 0.15) / 0.15, 0.0, 1.0)))
			b.quad(W(x, -0.2, D_SO), W(x + RUN, -0.2, D_SO), W(x + RUN, y1 - 0.15, D_SO), W(x, y1 - 0.15, D_SO), cap, Vector3(0, 0, 1))
			b.quad(W(x, y1 - 0.15, D_SO), W(x + RUN, y1 - 0.15, D_SO), W(x + RUN, y1, D_SO), W(x, y1, D_SO), cap, Vector3(0, 0, 1))


## near stringer: closed wall d D_SO .. DN whose top runs KERB above the nosings
func _near_stringer() -> void:
	var ya: float = nose_y(X_STR) + KERB
	var yb: float = nose_y(X_TOP) + KERB
	# face toward the plaza
	b.poly(PackedVector3Array([W(X_STR, -0.2, D_SO), W(X_TOP, -0.2, D_SO), W(X_TOP, yb, D_SO), W(X_STR, ya, D_SO)]), T(C_STRINGER), Vector3(0, 0, 1))
	# lit end toward the canyon (above the second step)
	b.quad(W(X_STR, 2.0 * RISE, D_SO), W(X_STR, 2.0 * RISE, DN), W(X_STR, ya, DN), W(X_STR, ya, D_SO), T(C_STRINGER_END), Vector3(-1, 0, 0))
	# sloped top
	var top: Callable = PT(func(p: Vector3, _n: Vector3) -> Color: return mul(tread_color(p.y, DN), 0.8))
	gq(W(X_STR, ya, D_SO), W(X_TOP, yb, D_SO), W(X_TOP, yb, DN), W(X_STR, ya, DN), top, Vector3(-RISE / RUN, 1, 0).normalized(), 1.0)
	# end at the landing: it stands 0.3 m proud of the landing's front
	b.quad(W(X_TOP, PODIUM_Y - 0.2, D_SO), W(X_TOP, PODIUM_Y - 0.2, D_LF), W(X_TOP, yb, D_LF), W(X_TOP, yb, D_SO), T(C_STRINGER), Vector3(1, 0, 0))
	b.quad(W(X_TOP, H_LAND, D_LF), W(X_TOP, H_LAND, DN), W(X_TOP, yb, DN), W(X_TOP, yb, D_LF), T(C_STRINGER), Vector3(1, 0, 0))
	# face toward the steps: what shows above each tread
	var inner: Callable = PT(func(p: Vector3, _n: Vector3) -> Color: return mul(riser_color(p.y, DN), 0.7))
	for k in range(2, NR - 1):
		var x: float = X0 + k * RUN
		var yt: float = (k + 1) * RISE
		b.quad(W(x, yt, DN), W(x + RUN, yt, DN), W(x + RUN, yt + RISE + KERB, DN), W(x, yt + KERB, DN), inner, Vector3(0, 0, -1))
	# handrail on the stringer, newel at its foot
	var dh: float = DN - ST_W * 0.5
	var xa: float = X_STR + 0.1
	bar(W(xa, nose_y(xa) + HAND_H - 0.08, dh), W(X_TOP, H_LAND + HAND_H - 0.08, dh), 0.08, 0.16, C_HANDRAIL_N)
	post(xa, dh, nose_y(xa) + KERB - 0.05, nose_y(xa) + HAND_H - 0.08, 0.14, C_HANDRAIL_N)


# =====================================================================================
# far parapet
# =====================================================================================

## top of the parapet's coping at x: parallel to the stairs, then level along the landing
static func cope_y(x: float) -> float:
	return minf(nose_y(x) + PAR_H, PAR_FLAT)


## the landing part of the parapet catches the door lamp: warm toward the door and the floor
static func dado_color(x: float, y: float) -> Color:
	var t: float = clampf((x - 24.03) / 3.15, 0.0, 1.0)
	var c: Color = Color("#1b2326").lerp(Color("#3d352d"), t * t)
	var low: float = clampf((6.64 - y) / 0.72, 0.0, 1.0)
	return c.lerp(Color("#4a3c2e"), low * t * 0.6)


func _far_parapet() -> void:
	var xa: float = X0 - 0.13
	var xk: float = X0 + (PAR_FLAT - PAR_H - RISE) * RUN / RISE     # the coping turns level here
	var xb: float = X_TOP + 0.05
	var wa: float = cope_y(xa) - COPE
	var wf: float = PAR_FLAT - COPE
	var slope_n := Vector3(-RISE / RUN, 1, 0).normalized()
	# wall along the stairs
	var prof := [Vector2(xa, -0.2), Vector2(xb, -0.2), Vector2(xb, wf), Vector2(xk, wf), Vector2(xa, wa)]
	var south := PackedVector3Array()
	var north := PackedVector3Array()
	for q in prof:
		south.append(W(q.x, q.y, PAR_IN))
		north.append(W(q.x, q.y, PAR_OUT))
	b.poly(south, T(C_PARAPET), Vector3(0, 0, 1))
	b.poly(north, T("#141c22"), Vector3(0, 0, -1))
	b.quad(W(xa, -0.2, PAR_IN), W(xa, -0.2, PAR_OUT), W(xa, wa, PAR_OUT), W(xa, wa, PAR_IN), T(C_STRINGER_END), Vector3(-1, 0, 0))
	# coping: light band, 0.04 m proud of the wall on both sides
	var c0: float = PAR_IN - 0.04
	var c1: float = PAR_OUT + 0.04
	var cs := PackedVector3Array()
	var cn := PackedVector3Array()
	for q in [Vector2(xa - 0.04, wa - 0.03), Vector2(xk, wf), Vector2(xb, wf), Vector2(xb, PAR_FLAT), Vector2(xk, PAR_FLAT), Vector2(xa - 0.04, wa + COPE - 0.03)]:
		cs.append(W(q.x, q.y, c0))
		cn.append(W(q.x, q.y, c1))
	var lite: Callable = T(C_HANDRAIL_F)
	var dim: Callable = T("#2b3336")
	b.poly(cs, lite, Vector3(0, 0, 1))
	b.poly(cn, dim, Vector3(0, 0, -1))
	b.quad(cs[5], cs[4], cn[4], cn[5], lite, slope_n)                 # sloped top
	b.quad(cs[4], cs[3], cn[3], cn[4], lite, Vector3.UP)              # level top
	b.quad(cs[0], cs[1], cn[1], cn[0], dim, -slope_n)                 # undersides (the overhang shows)
	b.quad(cs[1], cs[2], cn[2], cn[1], dim, Vector3.DOWN)
	b.quad(cs[0], cn[0], cn[5], cs[5], lite, Vector3(-1, 0, 0))       # end toward the canyon
	# the coping runs on along the back wall as a string course, to the end of the lit dado
	solid(xb, X_DADO, wf, PAR_FLAT, c0, DF + 0.05, {"all": dim, "t": T("#2f3639"), "w": null, "n": null})


# =====================================================================================
# landing
# =====================================================================================

## Painted light on the landing floor. Seen from above it is a floor like the walkway's: cool
## slate (scene 1's unlit floor #3b3f42). The light is painted on it by world position: the
## pool the door lamp throws in front of the door (strongest at the threshold, gone 2.4 m to
## either side and 6 m out), and the steps' warm wash where the flight arrives (gone 3 m in).
## At the seam with the street (x 36) the floor is the plain slate for every d.
static func landing_color(x: float, d: float) -> Color:
	var c: Color = Color("#3b3f42").lerp(Color("#34383b"), clampf((d - DN) / (DF - DN), 0.0, 1.0))
	var wash: float = 1.0 - smoothstep(X_TOP, X_TOP + 3.0, x)
	c = c.lerp(mul(Color("#5a4a3c"), _dmul(d, 1.12, 0.84)), 0.9 * wash)
	var r: float = Vector2((x - 33.25) / 2.4, (D_ALC + DOOR_IN - d) / 6.0).length()
	var g: float = pow(1.0 - smoothstep(0.0, 1.0, r), 1.6)
	return c.lerp(Color("#b98a5c"), 0.85 * g)


## the lit front edge of the landing (scene 1: u 848 .. 913)
static func edge_color(x: float) -> Color:
	return ramp([24.14, 24.9, 25.5, 26.4, 27.3, 28.5, 36.0],
		["#b09a82", "#b29a80", "#b4a08b", "#b49e8c", "#b29985", "#a89180", "#8f7a68"], x)


func _landing() -> void:
	var floor_sh: Callable = PT(func(p: Vector3, _n: Vector3) -> Color: return landing_color(p.x, b.depth(p)))
	# lit strip along the top step
	gq(W(X_TOP, H_LAND, DN), W(X_TOP + NOSE_W, H_LAND, DN), W(X_TOP + NOSE_W, H_LAND, DF), W(X_TOP, H_LAND, DF),
		PT(func(p: Vector3, _n: Vector3) -> Color: return nosing_color(H_LAND, b.depth(p))), Vector3.UP)
	gq(W(X_TOP, H_LAND, D_LF), W(X_TOP + NOSE_W, H_LAND, D_LF), W(X_TOP + NOSE_W, H_LAND, DN), W(X_TOP, H_LAND, DN), floor_sh, Vector3.UP)
	gq(W(X_TOP + NOSE_W, H_LAND, D_LF), W(X_E, H_LAND, D_LF), W(X_E, H_LAND, DF), W(X_TOP + NOSE_W, H_LAND, DF), floor_sh, Vector3.UP, 0.6)
	# south face above the podium: dark slab with the lit edge on top
	var edge: Callable = PT(func(p: Vector3, _n: Vector3) -> Color: return edge_color(p.x))
	gq(W(X_TOP, H_LAND - 0.16, D_LF), W(X_E, H_LAND - 0.16, D_LF), W(X_E, H_LAND, D_LF), W(X_TOP, H_LAND, D_LF), edge, Vector3(0, 0, 1), 0.6)
	b.quad(W(X_TOP, PODIUM_Y - 0.2, D_LF), W(X_E, PODIUM_Y - 0.2, D_LF), W(X_E, H_LAND - 0.16, D_LF), W(X_TOP, H_LAND - 0.16, D_LF), T("#2a2420"), Vector3(0, 0, 1))
	# end at the seam with the street
	gq(W(X_E, -0.2, D_LF), W(X_E, -0.2, DF), W(X_E, H_LAND, DF), W(X_E, H_LAND, D_LF), T(C_DARK), Vector3(1, 0, 0), 8.0)


## railing on the landing's south edge: dark top rail with a lamp-lit cap, kick rail, posts
func _landing_railing() -> void:
	var d: float = D_LF + 0.08
	var yt: float = H_LAND + HAND_H
	bar(W(X_TOP, yt - 0.13, d), W(X_E, yt - 0.13, d), 0.09, 0.14, "#24170e")
	bar(W(X_TOP, yt - 0.03, d), W(X_E, yt - 0.03, d), 0.11, 0.06, "#5d5248")
	bar(W(X_TOP, H_LAND + 0.18, d), W(X_E, H_LAND + 0.18, d), 0.06, 0.07, "#3a2a1c")
	post(X_TOP + 0.06, d, H_LAND, yt - 0.2, 0.12, "#22160d")
	var x: float = 24.8
	while x < X_E - 0.3:
		post(x, d, H_LAND, yt - 0.2, 0.12, "#22160d")
		x += 1.0


# =====================================================================================
# back wall block, alcove, door, lamp
# =====================================================================================

func _wall_block() -> void:
	var dark: Callable = T(C_BACKWALL)
	var s := Vector3(0, 0, 1)
	var y0: float = H_LAND - 0.2
	# south face around the alcove
	var wf: float = PAR_FLAT - COPE
	var dado: Callable = PT(func(p: Vector3, _n: Vector3) -> Color: return dado_color(p.x, p.y))
	gq(W(X_TOP, y0, DF), W(X_DADO, y0, DF), W(X_DADO, wf, DF), W(X_TOP, wf, DF), dado, s, 0.3)     # lit by the lamp, under the string course
	gq(W(X_TOP, wf, DF), W(X_DADO, wf, DF), W(X_DADO, WALL_TOP, DF), W(X_TOP, WALL_TOP, DF), dark, s)
	gq(W(X_DADO, y0, DF), W(ALC_X0, y0, DF), W(ALC_X0, WALL_TOP, DF), W(X_DADO, WALL_TOP, DF), dark, s)
	gq(W(ALC_X0, ALC_Y1, DF), W(ALC_X1, ALC_Y1, DF), W(ALC_X1, WALL_TOP, DF), W(ALC_X0, WALL_TOP, DF), dark, s)
	gq(W(ALC_X1, y0, DF), W(X_E, y0, DF), W(X_E, WALL_TOP, DF), W(ALC_X1, WALL_TOP, DF), dark, s)
	# west face (toward the canyon: the lighter tone), north, east, top
	var west: Callable = PT(func(p: Vector3, _n: Vector3) -> Color:
		return ramp([0.0, 5.0, 9.0, 14.2], ["#2a3438", "#243238", "#1c2a31", "#16222a"], p.y))
	gq(W(X_TOP, -0.3, DF), W(X_TOP, -0.3, D_WALL_N), W(X_TOP, WALL_TOP, D_WALL_N), W(X_TOP, WALL_TOP, DF), west, Vector3(-1, 0, 0))
	gq(W(X_TOP, -0.3, D_WALL_N), W(X_E, -0.3, D_WALL_N), W(X_E, WALL_TOP, D_WALL_N), W(X_TOP, WALL_TOP, D_WALL_N), T(C_DARKER), Vector3(0, 0, -1), 6.0)
	gq(W(X_E, -0.3, DF), W(X_E, -0.3, D_WALL_N), W(X_E, WALL_TOP, D_WALL_N), W(X_E, WALL_TOP, DF), T(C_DARKER), Vector3(1, 0, 0), 6.0)
	gq(W(X_TOP, WALL_TOP, DF), W(X_E, WALL_TOP, DF), W(X_E, WALL_TOP, D_WALL_N), W(X_TOP, WALL_TOP, D_WALL_N), T("#0f171c"), Vector3.UP, 6.0)


## Scene 1's alcove back panel: a coarse grid of concept samples (dark cool top left, the lamp's
## warm wash bottom right, the door frame, the bright pool on the door, the dim right part).
## Columns are the concept columns u, rows the concept rows v, both measured at d 91.
const ALC_U := [858.5, 864.5, 870.5, 876.5, 880.5, 884.5, 888.5, 892.5, 896.5, 900.5, 903.5, 906.5, 909.5, 912.0]
const ALC_V := [359.0, 364.5, 370.5, 376.5, 381.5, 386.5, 391.5, 397.5, 404.5, 411.5, 417.5, 425.5, 430.5]
const ALC_C := [
	["#152026", "#1a232a", "#1a232a", "#1a232a", "#182128", "#151e22", "#262e30", "#2f3433", "#2f3332", "#2f3332", "#2f3334", "#2b3334", "#2b3134", "#252f31"],
	["#1b282e", "#1c252c", "#1e272e", "#1f282f", "#20292d", "#1b2223", "#343635", "#373634", "#383732", "#383734", "#363733", "#343532", "#303230", "#2b3131"],
	["#1d282e", "#1b2830", "#1c292f", "#222b2d", "#242b2e", "#212526", "#3e3d3a", "#3c3933", "#423b35", "#3f3a34", "#3e3b36", "#383733", "#343330", "#313131"],
	["#1e292f", "#202b2f", "#222c2e", "#272d2d", "#272b2c", "#262626", "#3b3734", "#473d39", "#4b4137", "#423930", "#443d35", "#3d3934", "#3a3732", "#353434"],
	["#202a2f", "#222b2f", "#252c2d", "#2c302e", "#2e302d", "#282725", "#4a4138", "#4a4138", "#4a4138", "#4a4138", "#40362c", "#423b35", "#413a34", "#3b393c"],
	["#212a2f", "#222c2e", "#252d2e", "#2d302e", "#353220", "#412f17", "#ac814c", "#cc9554", "#be8753", "#a57449", "#886444", "#554230", "#4a4339", "#423f39"],
	["#222b30", "#232d2f", "#292e2e", "#383732", "#423c34", "#4c3e2e", "#a9794e", "#c6844e", "#cf884e", "#c4834a", "#b67f51", "#795837", "#6b5037", "#4b4135"],
	["#242d32", "#263032", "#313432", "#433c32", "#574638", "#60432f", "#ae7b4a", "#bb7e47", "#bf814b", "#ba7d4b", "#b27c4f", "#815936", "#7a583a", "#64513c"],
	["#283032", "#2b312d", "#393832", "#564636", "#5e4836", "#563a27", "#a6764b", "#b37745", "#b47846", "#b07745", "#aa774b", "#7b5433", "#785638", "#69543d"],
	["#2a3030", "#343431", "#4b3f35", "#5a4834", "#5d4a39", "#583f30", "#9e724b", "#a57141", "#a36f43", "#a26f44", "#9d6f48", "#785133", "#745337", "#67533d"],
	["#31322a", "#443b2f", "#534338", "#5c4b3b", "#5d4a3c", "#4d3927", "#8c6946", "#916c48", "#8f6a4c", "#946847", "#90694a", "#6c513a", "#6e533e", "#67513f"],
	["#3d3d3a", "#4a4236", "#4e4139", "#524233", "#4c3e30", "#45372c", "#866245", "#8d643f", "#8e6642", "#906845", "#956d4a", "#73543e", "#6e5443", "#54463b"],
	["#3d3630", "#4a3f30", "#4e3e34", "#504031", "#49392a", "#42362e", "#826047", "#93663d", "#91653f", "#8f6642", "#90633d", "#684930", "#5c4839", "#4b3e35"],
]


static func table_color(us: Array, vs: Array, cs: Array, u: float, v: float) -> Color:
	var i: int = 0
	while i < us.size() - 2 and u > float(us[i + 1]):
		i += 1
	var j: int = 0
	while j < vs.size() - 2 and v > float(vs[j + 1]):
		j += 1
	var tu: float = clampf((u - float(us[i])) / (float(us[i + 1]) - float(us[i])), 0.0, 1.0)
	var tv: float = clampf((v - float(vs[j])) / (float(vs[j + 1]) - float(vs[j])), 0.0, 1.0)
	var c0: Color = Color(cs[j][i]).lerp(Color(cs[j][i + 1]), tu)
	var c1: Color = Color(cs[j + 1][i]).lerp(Color(cs[j + 1][i + 1]), tu)
	return c0.lerp(c1, tv)


## painted color of the alcove's back panel at the world position (x, y) on it
static func alcove_color(x: float, y: float) -> Color:
	return table_color(ALC_U, ALC_V, ALC_C, 530.0 + x * 1000.0 / D_ALC, 440.0 - (y - 5.2) * 1000.0 / D_ALC)


func _alcove() -> void:
	var panel: Callable = PT(func(p: Vector3, _n: Vector3) -> Color: return alcove_color(p.x, p.y))
	var s := Vector3(0, 0, 1)
	var cell := 0.1
	var dd: float = D_ALC + DOOR_IN
	# back panel around the door, and the door leaf a little deeper
	gq(W(ALC_X0, H_LAND, D_ALC), W(DOOR_X0, H_LAND, D_ALC), W(DOOR_X0, ALC_Y1, D_ALC), W(ALC_X0, ALC_Y1, D_ALC), panel, s, cell)
	gq(W(DOOR_X1, H_LAND, D_ALC), W(ALC_X1, H_LAND, D_ALC), W(ALC_X1, ALC_Y1, D_ALC), W(DOOR_X1, ALC_Y1, D_ALC), panel, s, cell)
	gq(W(DOOR_X0, DOOR_Y1, D_ALC), W(DOOR_X1, DOOR_Y1, D_ALC), W(DOOR_X1, ALC_Y1, D_ALC), W(DOOR_X0, ALC_Y1, D_ALC), panel, s, cell)
	gq(W(DOOR_X0, H_LAND, dd), W(DOOR_X1, H_LAND, dd), W(DOOR_X1, DOOR_Y1, dd), W(DOOR_X0, DOOR_Y1, dd), panel, s, cell)
	# door reveals: the left one lies in the frame's shadow, the right one catches the light
	var rv_l: Callable = PT(func(p: Vector3, _n: Vector3) -> Color: return mul(alcove_color(DOOR_X0 - 0.15, p.y), 0.85))
	var rv_r: Callable = PT(func(p: Vector3, _n: Vector3) -> Color: return alcove_color(DOOR_X1 + 0.25, p.y))
	gq(W(DOOR_X0, H_LAND, D_ALC), W(DOOR_X0, H_LAND, dd), W(DOOR_X0, DOOR_Y1, dd), W(DOOR_X0, DOOR_Y1, D_ALC), rv_l, Vector3(1, 0, 0), 0.3)
	gq(W(DOOR_X1, H_LAND, D_ALC), W(DOOR_X1, H_LAND, dd), W(DOOR_X1, DOOR_Y1, dd), W(DOOR_X1, DOOR_Y1, D_ALC), rv_r, Vector3(-1, 0, 0), 0.3)
	b.quad(W(DOOR_X0, DOOR_Y1, D_ALC), W(DOOR_X1, DOOR_Y1, D_ALC), W(DOOR_X1, DOOR_Y1, dd), W(DOOR_X0, DOOR_Y1, dd), T("#2a241e"), Vector3.DOWN)
	# jambs of the alcove, its ceiling and its floor
	# jambs: the panel's edge colors as one soft vertical gradient each (cool above, the lamp's warmth below)
	var jl: Callable = PT(func(p: Vector3, _n: Vector3) -> Color:
		return ramp([H_LAND, 7.6, 9.6, ALC_Y1], ["#4c4034", "#3d3a33", "#252d2e", "#1b252b"], p.y))
	var jr: Callable = PT(func(p: Vector3, _n: Vector3) -> Color:
		return ramp([H_LAND, 7.6, 9.6, ALC_Y1], ["#54463b", "#5f4d3b", "#3a3836", "#283032"], p.y))
	gq(W(ALC_X0, H_LAND, DF), W(ALC_X0, H_LAND, D_ALC), W(ALC_X0, ALC_Y1, D_ALC), W(ALC_X0, ALC_Y1, DF), jl, Vector3(1, 0, 0), 0.4)
	gq(W(ALC_X1, H_LAND, DF), W(ALC_X1, H_LAND, D_ALC), W(ALC_X1, ALC_Y1, D_ALC), W(ALC_X1, ALC_Y1, DF), jr, Vector3(-1, 0, 0), 0.4)
	b.quad(W(ALC_X0, ALC_Y1, DF), W(ALC_X1, ALC_Y1, DF), W(ALC_X1, ALC_Y1, D_ALC), W(ALC_X0, ALC_Y1, D_ALC), T("#161d22"), Vector3.DOWN)
	var fl: Callable = PT(func(p: Vector3, _n: Vector3) -> Color: return landing_color(p.x, b.depth(p)))
	gq(W(ALC_X0, H_LAND, DF), W(ALC_X1, H_LAND, DF), W(ALC_X1, H_LAND, D_ALC), W(ALC_X0, H_LAND, D_ALC), fl, Vector3.UP, 0.5)
	b.quad(W(DOOR_X0, H_LAND, D_ALC), W(DOOR_X1, H_LAND, D_ALC), W(DOOR_X1, H_LAND, dd), W(DOOR_X0, H_LAND, dd), fl, Vector3.UP)


## Gooseneck lamp above the door: a dark dome shade, a glowing bowl under it, an arm to the wall.
func _lamp() -> void:
	var c := LAMP
	var rings := [[0.81, 0.0], [0.63, 0.27], [0.36, 0.5]]    # radius, height above the rim
	var seg := 20
	var shade: Dictionary = F(C_LAMP)
	for r in rings.size():
		var r0: float = rings[r][0]
		var h0: float = rings[r][1]
		var r1: float = rings[r + 1][0] if r + 1 < rings.size() else 0.0
		var h1: float = rings[r + 1][1] if r + 1 < rings.size() else 0.59
		for i in seg:
			var a0: float = TAU * i / seg
			var a1: float = TAU * (i + 1) / seg
			var p0: Vector3 = c + Vector3(cos(a0) * r0, h0, sin(a0) * r0)
			var p1: Vector3 = c + Vector3(cos(a1) * r0, h0, sin(a1) * r0)
			var q0: Vector3 = c + Vector3(cos(a0) * r1, h1, sin(a0) * r1)
			var q1: Vector3 = c + Vector3(cos(a1) * r1, h1, sin(a1) * r1)
			var am: float = (a0 + a1) * 0.5
			var n := Vector3(cos(am) * (h1 - h0), r0 - r1, sin(am) * (h1 - h0)).normalized()
			if r1 > 0.0:
				b.quad(p0, p1, q1, q0, shade, n)
			else:
				b.tri(p0, p1, q0, shade, n)
	# underside: dim rim, then the glowing bowl (final colors, the fog does not dim a light)
	var rim := {"all": "#9c8466", "fog": 0.0, "light": 0.0}
	var glow := {"all": "#f6cc96", "fog": 0.0, "light": 0.0}
	for i in seg:
		var a0: float = TAU * i / seg
		var a1: float = TAU * (i + 1) / seg
		var am: float = (a0 + a1) * 0.5
		var o0: Vector3 = c + Vector3(cos(a0) * 0.81, 0.0, sin(a0) * 0.81)
		var o1: Vector3 = c + Vector3(cos(a1) * 0.81, 0.0, sin(a1) * 0.81)
		var m0: Vector3 = c + Vector3(cos(a0) * 0.68, 0.0, sin(a0) * 0.68)
		var m1: Vector3 = c + Vector3(cos(a1) * 0.68, 0.0, sin(a1) * 0.68)
		var l0: Vector3 = c + Vector3(cos(a0) * 0.5, -0.22, sin(a0) * 0.5)
		var l1: Vector3 = c + Vector3(cos(a1) * 0.5, -0.22, sin(a1) * 0.5)
		b.quad(o0, o1, m1, m0, rim, Vector3.DOWN)
		b.quad(m0, m1, l1, l0, glow, Vector3(cos(am) * 0.77, -0.63, sin(am) * 0.77).normalized())
		b.tri(l0, l1, c + Vector3(0, -0.22, 0), glow, Vector3.DOWN)
	# arm: up from the shade, over, and down to a plate on the wall above the door
	var top: Vector3 = c + Vector3(0, 0.59, 0)
	var k1: Vector3 = c + Vector3(0.04, 0.93, 0.0)
	var k2: Vector3 = c + Vector3(0.62, 1.0, -0.2)
	var k3: Vector3 = c + Vector3(1.08, 0.76, -0.42)
	var k4: Vector3 = Vector3(c.x + 1.2, c.y + 0.32, -D_ALC + 0.04)
	bar(top - Vector3(0, 0.05, 0), k1, 0.09, 0.09, "#2a211b")
	bar(k1, k2, 0.09, 0.09, "#2f2620")
	bar(k2, k3, 0.09, 0.09, "#2f2620")
	bar(k3, k4, 0.09, 0.09, "#2a211b")
	solid(k4.x - 0.14, k4.x + 0.14, k4.y - 0.2, k4.y + 0.2, D_ALC - 0.07, D_ALC + 0.02, {"all": F("#2a211b"), "n": null})
	b.anchor("lamp_junction", c)


# =====================================================================================
# podium terrace
# =====================================================================================

func _podium() -> void:
	# wall along the plaza: scene 1's three panels (pilaster at the building, dark bay, lighter bay)
	var w := Vector3(-1, 0, 0)
	for seg in [[D_POD_S, 62.3, "#252d2f"], [62.3, 68.0, "#131a20"], [68.0, DN, "#1f2c32"]]:
		var da: float = seg[0]
		var db: float = seg[1]
		gq(W(XW, -0.2, da), W(XW, -0.2, db), W(XW, PODIUM_Y, db), W(XW, PODIUM_Y, da), T(seg[2]), w, 4.0)
	# terrace floor: the building's dark tone, a little of the lamp's warmth near the landing
	var top: Callable = PT(func(p: Vector3, _n: Vector3) -> Color:
		var d: float = b.depth(p)
		var g: float = clampf(1.0 - (DN - d) / 6.0, 0.0, 1.0) * clampf((p.x - 24.5) / 4.0, 0.0, 1.0)
		return Color("#1b252b").lerp(Color("#4a3f36"), 0.45 * g * g))
	gq(W(XW, PODIUM_Y, D_POD_S), W(X_E, PODIUM_Y, D_POD_S), W(X_E, PODIUM_Y, DN + 0.2), W(XW, PODIUM_Y, DN + 0.2), top, Vector3.UP, 1.0)
	gq(W(XW, -0.2, D_POD_S), W(X_E, -0.2, D_POD_S), W(X_E, PODIUM_Y, D_POD_S), W(XW, PODIUM_Y, D_POD_S), T(C_DARK), Vector3(0, 0, 1), 6.0)
	gq(W(X_E, -0.2, D_POD_S), W(X_E, -0.2, DN + 0.2), W(X_E, PODIUM_Y, DN + 0.2), W(X_E, PODIUM_Y, D_POD_S), T(C_DARK), Vector3(1, 0, 0), 6.0)
	# its end against the stairs (x XW .. X_TOP, hidden in the stringer)
	b.quad(W(XW, -0.2, DN + 0.2), W(X_TOP, -0.2, DN + 0.2), W(X_TOP, PODIUM_Y, DN + 0.2), W(XW, PODIUM_Y, DN + 0.2), T(C_DARK), Vector3(0, 0, -1))


# =====================================================================================
# ground: the bank under stairs, landing, wall block and podium, down into the fog
# =====================================================================================

func _ground() -> void:
	var deep: float = Plan.Y_DEEP
	var dark: Callable = T(C_DARK)
	# toward the canyon the bank takes the lighter tone of scene 1's plaza edge
	var west: Callable = PT(func(p: Vector3, _n: Vector3) -> Color:
		return ramp([-40.0, -4.0, 0.0], [C_DARK, "#18232a", "#1a252b"], p.y))
	solid(X0, X_E, deep, -0.2, D_SEAM, D_WALL_N, {"all": dark, "w": west, "u": null}, 40.0)
	solid(25.6, X_E, deep, -0.2, D_POD_S, D_SEAM, {"all": dark, "n": null, "u": null}, 40.0)
	# undersides over the plaza slab (stairs and landing south of the seam, podium west of the bank)
	b.quad(W(X0, -0.2, D_SO), W(25.6, -0.2, D_SO), W(25.6, -0.2, D_SEAM), W(X0, -0.2, D_SEAM), dark, Vector3.DOWN)
	b.quad(W(XW, -0.2, D_POD_S), W(25.6, -0.2, D_POD_S), W(25.6, -0.2, D_SO), W(XW, -0.2, D_SO), dark, Vector3.DOWN)
	b.quad(W(X0, -0.2, D_SO), W(X0, -0.2, D_SEAM), W(X0, 0.0, D_SEAM), W(X0, 0.0, D_SO), dark, Vector3(-1, 0, 0))
	# floor of the corner between the stair parapet, the wall block and the ramp
	var paving: Callable = PT(func(p: Vector3, _n: Vector3) -> Color: return gallery_color(p.x, b.depth(p)))
	solid(gal_xe(D_WALL_N) - 0.1, X_TOP + 0.05, -0.3, -0.01, PAR_OUT - 0.05, D_WALL_N, {"all": T("#1b252b"), "t": paving, "u": null, "s": null, "e": null, "w": null}, 0.7)


# =====================================================================================
# gallery: the ramp along the foot of the building
# =====================================================================================

## x of the railing line (canyon edge of the floor) at depth d
static func gal_xw(d: float) -> float:
	return G_K.x if d <= G_K.y else G_K.x + G_DIR * (d - G_K.y)


## x of the building side of the ramp at depth d
static func gal_xe(d: float) -> float:
	return G_XE + G_DIR * (d - 90.0)


## floor height at depth d
static func gal_y(d: float) -> float:
	return maxf(d - G_D0, 0.0) * G_SLOPE


## Painted floor of the strip and the ramp. Scene 1 paints the gallery warm grey near the
## stairs and slate where it runs off into the haze, and a warm pool in front of the lowest
## steps. In ramp terms: the color cools with the distance along the ramp, later on the
## building side than at the railing; the pool lies east of the line plaza edge -> stair foot.
const GAL_S := [82.5, 85.4, 90.0, 95.3, 100.8, 107.2, 114.5]
const GAL_C := ["#6a6055", "#665e54", "#545455", "#4d5457", "#475057", "#435059", "#404e56"]


static func gallery_color(x: float, d: float) -> Color:
	var c: Color = ramp(GAL_S, GAL_C, d - 2.7 * maxf(x - gal_xw(d), 0.0))
	var pool: float = smoothstep(-0.6, 0.6, x - 0.189 * d) * (1.0 - smoothstep(88.5, 91.5, d))
	c = c.lerp(ramp([78.5, 82.0, 90.0], ["#6a5a4e", "#83654e", "#8f6a4e"], d), pool)
	# the light fades out toward the unlit plaza floor at the seam (scene 1's floor color there)
	return Color("#3a3f43").lerp(c, smoothstep(D_SEAM - 0.2, D_SEAM + 2.6, d))


## the face toward the canyon (scene 1's plaza edge and gallery front)
static func fascia_color(d: float) -> Color:
	return ramp([77.0, 82.25, 85.0, 95.0, 105.0, 114.5], ["#1a252b", "#232e33", "#203035", "#223136", "#23313a", "#25343c"], d)


func _gallery() -> void:
	var floor_sh: Callable = PT(func(p: Vector3, _n: Vector3) -> Color: return gallery_color(p.x, b.depth(p)))
	var fascia: Callable = PT(func(p: Vector3, _n: Vector3) -> Color: return fascia_color(b.depth(p)))
	var under: Callable = T("#0f171c")
	var xs: float = X0 + 0.2             # the strip runs 0.2 m under the first riser
	# floor: slices of depth from the plaza slab to the lookout end
	var ds: Array = [D_SEAM - 0.1]
	var d: float = D_SEAM
	while d < G_D1 - 0.01:
		ds.append(d)
		if d < G_K.y and d + 0.75 > G_K.y:
			ds.append(G_K.y)
		if d < G_D0 and d + 0.75 > G_D0:
			ds.append(G_D0)
		d += 0.75
	ds.append(G_D1)
	for i in ds.size() - 1:
		var da: float = ds[i]
		var db: float = ds[i + 1]
		if db - da < 0.01:
			continue
		var ya: float = gal_y(da) - (0.004 if da < D_SEAM else 0.0)
		var yb: float = gal_y(db)
		var ea: float = xs if da < G_D0 else gal_xe(da)
		var eb: float = xs if db <= G_D0 else gal_xe(db)
		gq(W(gal_xw(da), ya, da), W(ea, ya, da), W(eb, yb, db), W(gal_xw(db), yb, db), floor_sh, Vector3(0, 1, G_SLOPE).normalized() if da >= G_D0 else Vector3.UP, 0.7)
		# face toward the canyon and underside
		var wn := Vector3(-1, 0, 0) if db <= G_K.y else Vector3(-1, 0, -G_DIR).normalized()
		if da >= D_SEAM:
			b.quad(W(gal_xw(da), G_BOT, da), W(gal_xw(db), G_BOT, db), W(gal_xw(db), yb, db), W(gal_xw(da), ya, da), fascia, wn)
			b.quad(W(gal_xw(da), G_BOT, da), W(ea, G_BOT, da), W(eb, G_BOT, db), W(gal_xw(db), G_BOT, db), under, Vector3.DOWN)
	# a 0.1 m lip under the plaza slab's edge, so no crack opens at the seam
	var dl: float = D_SEAM - 0.1
	b.quad(W(G_K.x, -0.2, dl), W(xs, -0.2, dl), W(xs, -0.004, dl), W(G_K.x, -0.004, dl), T(C_DARK), Vector3(0, 0, 1))
	b.quad(W(G_K.x, -0.2, dl), W(xs, -0.2, dl), W(xs, -0.2, D_SEAM), W(G_K.x, -0.2, D_SEAM), under, Vector3.DOWN)
	b.quad(W(G_K.x, -0.2, dl), W(G_K.x, -0.2, D_SEAM), W(G_K.x, 0.0, D_SEAM), W(G_K.x, -0.004, dl), fascia, Vector3(-1, 0, 0))
	# south end under the plaza slab's edge, north end, building side
	b.quad(W(G_K.x, G_BOT, D_SEAM), W(xs, G_BOT, D_SEAM), W(xs, 0.0, D_SEAM), W(G_K.x, 0.0, D_SEAM), T(C_DARK), Vector3(0, 0, 1))
	var y1: float = gal_y(G_D1)
	gq(W(gal_xw(G_D1), G_BOT, G_D1), W(gal_xe(G_D1), G_BOT, G_D1), W(gal_xe(G_D1), y1 + 0.3, G_D1), W(gal_xw(G_D1), y1 + 0.3, G_D1), T("#1b272d"), Vector3(0, 0, -1))
	var en := Vector3(1, 0, G_DIR).normalized()
	gq(W(gal_xe(G_D0), G_BOT, G_D0), W(gal_xe(G_D1), G_BOT, G_D1), W(gal_xe(G_D1), y1 + 0.3, G_D1), W(gal_xe(G_D0), 0.3, G_D0), T("#141d22"), en, 4.0)
	# kerb on the building side (0.3 m high, 0.25 m wide) and a low upstand closing the lookout end
	var kt: Callable = T("#2b3336")
	gq(W(gal_xe(G_D0) - 0.25, 0.3, G_D0), W(gal_xe(G_D0), 0.3, G_D0), W(gal_xe(G_D1), y1 + 0.3, G_D1), W(gal_xe(G_D1) - 0.25, y1 + 0.3, G_D1), kt, Vector3.UP, 4.0)
	gq(W(gal_xe(G_D0) - 0.25, 0.0, G_D0), W(gal_xe(G_D1) - 0.25, y1, G_D1), W(gal_xe(G_D1) - 0.25, y1 + 0.3, G_D1), W(gal_xe(G_D0) - 0.25, 0.3, G_D0), T("#1d272c"), -en, 4.0)
	b.quad(W(gal_xe(G_D0) - 0.25, 0.0, G_D0), W(gal_xe(G_D0), 0.0, G_D0), W(gal_xe(G_D0), 0.3, G_D0), W(gal_xe(G_D0) - 0.25, 0.3, G_D0), T("#1d272c"), Vector3(0, 0, 1))
	var xa: float = gal_xw(G_D1)
	var xb: float = gal_xe(G_D1) - 0.25
	b.quad(W(xa, y1, G_D1 - 0.25), W(xb, y1, G_D1 - 0.25), W(xb, y1 + 0.3, G_D1 - 0.25), W(xa, y1 + 0.3, G_D1 - 0.25), T("#1d272c"), Vector3(0, 0, 1))
	b.quad(W(xa, y1 + 0.3, G_D1 - 0.25), W(xb, y1 + 0.3, G_D1 - 0.25), W(xb, y1 + 0.3, G_D1), W(xa, y1 + 0.3, G_D1), kt, Vector3.UP)
	b.quad(W(xa, y1, G_D1 - 0.25), W(xa, y1, G_D1), W(xa, y1 + 0.3, G_D1), W(xa, y1 + 0.3, G_D1 - 0.25), fascia, Vector3(-1, 0, 0))


## railing on the canyon edge and across the lookout end: posts every ~2.9 m, top and mid rail
func _gallery_railing() -> void:
	var pts: Array = []            # floor points of the railing line, 0.08 m inside the edge
	var n0: int = 3
	for i in n0 + 1:
		var d: float = lerpf(G_K.y, G_D0, float(i) / n0)
		pts.append(W(gal_xw(d) + 0.08, gal_y(d), d))
	var n1: int = 8
	for i in range(1, n1 + 1):
		var d: float = lerpf(G_D0, G_D1 - 0.37, float(i) / n1)
		pts.append(W(gal_xw(d) + 0.08, gal_y(d), d))
	var ye: float = gal_y(G_D1)
	var x_end: float = gal_xe(G_D1) - 0.4
	var x_nw: float = (pts[pts.size() - 1] as Vector3).x
	for i in range(1, 4):
		pts.append(W(lerpf(x_nw, x_end, float(i) / 3.0), ye, G_D1 - 0.37))
	for i in pts.size():
		var p: Vector3 = pts[i]
		var far: bool = b.depth(p) > 100.0
		var col = "#271b12" if i == 0 else ("#1f282d" if far else "#222324")
		var w: float = 0.2 if i == 0 else 0.12
		post(p.x, b.depth(p), p.y - 0.05, p.y + G_RAIL, w, col)
		if i + 1 < pts.size():
			var q: Vector3 = pts[i + 1]
			var up := Vector3(0, G_RAIL - 0.05, 0)
			bar(p + up, q + up, 0.1, 0.1, "#1f282d" if far else "#222222")
			bar(p + up * 0.5, q + up * 0.5, 0.07, 0.07, "#2a2d2e")


## One pier under the lookout: block, haunch and a column that falls into the canyon
## (the build of scene 1's walkway piers: lit toward the canyon, dark toward the viewer).
func _gallery_pier() -> void:
	var lit: Callable = PT(func(p: Vector3, _n: Vector3) -> Color:
		return ramp([-60.0, -12.0, -4.0], ["#1d2b33", "#233036", "#243137"], p.y))
	var sh := {"all": T("#141d22"), "w": lit, "e": T(C_DARKER)}
	var top := {"all": T("#141d22"), "w": lit, "e": T(C_DARKER), "t": null}
	solid(9.2, 13.4, -6.3, G_BOT, 109.3, 113.3, top)
	solid(9.8, 12.8, -8.0, -6.3, 109.8, 112.8, sh)
	solid(10.3, 12.3, Plan.Y_DEEP, -8.0, 110.2, 112.4, {"all": T("#141d22"), "w": lit, "e": T(C_DARKER), "u": null}, 30.0)


# =====================================================================================
# anchors / paths (colliders: cornertest/regions/nav.gd; people: scripts/actors/people.gd)
# =====================================================================================

## point of the ramp floor that the scene 1 camera sees at concept pixel (u, v)
static func ramp_at_px(u: float, v: float) -> Vector3:
	var kx: float = (u - 530.0) / 1000.0
	var ky: float = (v - 440.0) / 1000.0
	var d: float = (5.2 + G_SLOPE * G_D0) / (G_SLOPE + ky)
	return Vector3(kx * d, 5.2 - ky * d, -d)


func _publish() -> void:
	var dm: float = (DN + DF) * 0.5
	b.anchor("stairs_bottom", W(X0 - 0.6, 0.0, dm))
	b.anchor("stairs_top", W(X_TOP + 0.6, H_LAND, dm))
	b.anchor("stairs_depth_range", Vector2(DN + 0.3, DF - 0.3))
	b.anchor("landing_center", W(28.0, H_LAND, 83.0))
	b.anchor("landing_door", W(33.25, H_LAND, DF - 0.6))
	b.anchor("junction_center", W(16.8, 0.0, 70.0))
	# colliders: a ramp over the level steps (bottom centre, top centre, width)
	b.anchor("stairs_ramp", [W(X0 - 0.1, 0.0, dm), W(X_TOP, H_LAND, dm), DF - DN - 0.4])
	b.anchor("landing_poly", PackedVector3Array([W(X_TOP, H_LAND, DN), W(X_E, H_LAND, DN), W(X_E, H_LAND, DF), W(X_TOP, H_LAND, DF)]))
	# gallery: the ramp floor [rail side south, wall side south, wall side north, rail side north]
	var y1: float = gal_y(G_D1)
	b.anchor("gallery_at_grade", true)
	b.anchor("upper_walkway_quad", PackedVector3Array([W(gal_xw(G_D0), 0.0, G_D0), W(gal_xe(G_D0) - 0.25, 0.0, G_D0),
		W(gal_xe(G_D1) - 0.25, y1, G_D1 - 0.25), W(gal_xw(G_D1), y1, G_D1 - 0.25)]))
	b.anchor("upper_walkway_access", PackedVector3Array([W(15.9, 0.0, 86.0), W(15.6, gal_y(92.0), 92.0)]))
	var npc: Vector3 = ramp_at_px(695.0, 480.0)
	var near_mid: Vector3 = W((gal_xw(93.0) + gal_xe(93.0)) * 0.5, gal_y(93.0), 93.0)
	var far_mid: Vector3 = W((gal_xw(112.0) + gal_xe(112.0)) * 0.5, gal_y(112.0), 112.0)
	b.anchor("upper_walkway_near", near_mid)
	b.anchor("upper_walkway_far", far_mid)
	b.anchor("upper_walkway_npc", npc)
	b.path("upper_walkway", PackedVector3Array([far_mid, npc, near_mid, W(15.9, 0.0, 86.0)]),
		{"concept_px": Vector2(695, 480), "concept_point": npc})
	b.path("junction_stairs", PackedVector3Array([
		W(16.0, 0.0, 72.0), W(X0 - 0.6, 0.0, 80.0), W(X_TOP + 0.5, H_LAND, 80.0),
		W(30.0, H_LAND, 86.0), W(33.25, H_LAND, DF - 0.8)]), {})
