extends RefCounted
## Shared constants + helpers of the casino (static). Read casino/DESIGN.md first.
##
## The casino has its OWN lens, solved from casino/reference/concept.png. It is a long lens:
## the concept's dais and table are very flat ellipses, which only a far camera gives.
## The builder's pixel helpers (b.poly_px, b.box_px, b.prism_px, b.window_px, b.glow_px,
## Builder.P / proj / on_y ...) use the SHARED lens of the other scenes and land in the wrong
## place here. Use the helpers below, and the builder's world-space primitives.
##
## World frame: the floor is y = 0. The entry camera sits at CAM = (0, EYE, 0) and looks down
## -Z along the hall's axis (x = 0: arch, chandelier, dais and table are all on it).
## "Depth d" = meters in front of the ENTRY camera (world z = -d).
## The camera MOVES in this scene (casino/camera_rail.gd), so every shape sits at its true
## depth and has real, closed, painted geometry.

const B = preload("res://scripts/builder.gd")

# ---- lens of the entry frame (concept px, frame 1672 x 941) ----
const W := 1672.0
const H := 941.0
const F := 2600.0           ## focal length, px
const U0 := 1068.0          ## vanishing point column = the hall's axis
const V0 := 450.0           ## horizon row
const EYE := 3.1            ## eye height above the floor, m
const CAM := Vector3(0.0, EYE, 0.0)
const FLOOR := 0.0

# ---- anchors measured on the concept (px -> world), see casino/DESIGN.md ----
const WALKER := Vector3(-5.25, 0.0, -26.9)   ## the detective's feet in the concept (560, 750)
const D_DAIS := 48.8        ## dais / table / chandelier center depth (all at x = 0)
const DAIS_R := [5.9, 5.6, 5.3, 5.0]         ## step radii, bottom to top (4 steps of 0.15 m; the last is the platform)
const DAIS_STEP := 0.15
const DAIS_TOP := 0.6       ## platform height (4 risers, as the concept shows at the axis)
const TABLE_TOP := 1.45     ## table top height above the hall floor (0.85 above the platform)
const TABLE_RX := 2.06      ## oval table half length (along x)
const D_ARCH := 63.5        ## front face of the great arch's piers
const D_STAIR_FOOT := 41.0  ## first step of the grand staircase
const D_SLOTS := 37.8       ## the slot machines' feet

# ---- palette (sampled on the concept; the same family as the rest of the game) ----
const BLACK := "#0d141a"        ## near "black": blue-slate, never pure black
const BLACK2 := "#0f171d"
const DARK := "#131c24"         ## darkest floor / deep shadow
const SLATE := "#19252d"        ## dark wall
const SLATE2 := "#1c262c"       ## alcove wall
const SLATE3 := "#272b2e"       ## lighter pier face
const STONE_WARM := "#2c2a2a"   ## wall that catches warm light
const GLASS_HI := "#283a46"     ## window onto the city, top
const GLASS_LO := "#364c57"     ## window onto the city, low (haze)
const AMBER_DIM := "#83512f"
const AMBER_TOP := "#9b5c32"    ## lit strip, top
const AMBER_BOT := "#ba6e36"    ## lit strip, bottom
const AMBER_HOT := "#ee9b4f"    ## lantern / slot screen
const AMBER_PEAK := "#f6a95a"   ## chandelier panes (the brightest thing in the frame)
const HAZE_WARM := "#534237"    ## warm haze under the chandelier
const STEP_LIT := "#7b4f34"     ## a stair tread catching the light
const FLOOR_NEAR := "#131c24"
const FLOOR_MID := "#1b232a"
const FLOOR_LINE := "#232a2f"   ## inlay lines


## Call first in every region's build(b): colors are final, faces orient to the casino camera.
static func begin(b) -> void:
	b.view_origin = CAM
	b.fog = 0.0
	b.light = 0.0


# ---- lens math (entry frame) ----

## world point at concept pixel (u, v), depth d
static func P(u: float, v: float, d: float) -> Vector3:
	return Vector3((u - U0) * d / F, EYE - (v - V0) * d / F, -d)


## world x of concept column u at depth d
static func xu(u: float, d: float) -> float:
	return (u - U0) * d / F


## world y of concept row v at depth d
static func yv(v: float, d: float) -> float:
	return EYE - (v - V0) * d / F


## concept pixel of a world point (entry camera)
static func proj(p: Vector3) -> Vector2:
	var d: float = maxf(-p.z, 0.001)
	return Vector2(U0 + p.x * F / d, V0 - (p.y - EYE) * F / d)


## pixels per meter at depth d (a 1.8 m person is 1.8 * ppm px tall)
static func ppm(d: float) -> float:
	return F / d


## depth at which concept row v meets the horizontal plane y (v below the horizon for y < EYE)
static func depth_y(v: float, y: float = 0.0) -> float:
	return F * (EYE - y) / (v - V0)


## concept row of height y at depth d
static func row(y: float, d: float) -> float:
	return V0 + (EYE - y) * F / d


## world point where the ray of concept pixel (u, v) meets the plane y (default: the floor)
static func on_y(u: float, v: float, y: float = 0.0) -> Vector3:
	return P(u, v, depth_y(v, y))


## concept px points -> world points on the frontal plane at depth d
static func pts(px_pts: Array, d: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for q in px_pts:
		out.append(P(q.x, q.y, d))
	return out


# ---- shades (final colors) ----

## one flat final color on every face
static func S(c) -> Dictionary:
	return {"all": c, "fog": 0.0, "light": 0.0}


## a flat color per facing: front (toward the entry camera), the two sides, top, underside.
## A slightly different flat tone per face is what makes a box read as painted, not lit.
static func SF(front, side, top = null, bottom = null) -> Dictionary:
	return {"all": front, "front": front, "back": front, "left": side, "right": side,
		"top": top if top != null else side, "bottom": bottom if bottom != null else side,
		"fog": 0.0, "light": 0.0}


## vertical gradient between world heights: c_top at y_top, c_bot at y_bot
static func SG(c_top, c_bot, y_top: float, y_bot: float) -> Dictionary:
	return {"all": c_top, "vgrad": [y_bot, y_top, c_bot, c_top, 1.0], "fog": 0.0, "light": 0.0}


## piecewise linear color ramp, stops = [[t, "#hex" or Color], ...] ascending in t
static func ramp(t: float, stops: Array) -> Color:
	if t <= float(stops[0][0]):
		return Color(stops[0][1])
	for i in range(1, stops.size()):
		if t <= float(stops[i][0]):
			var a: Array = stops[i - 1]
			var c: Array = stops[i]
			return Color(a[1]).lerp(Color(c[1]), (t - float(a[0])) / (float(c[0]) - float(a[0])))
	return Color(stops[stops.size() - 1][1])


## Shade from a color field fn(u, v) over ENTRY-frame pixels (final colors). Use it only for
## soft washes on big surfaces; the color is baked per vertex, so tessellate (grid below).
static func field(fn: Callable) -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color:
		var q: Vector2 = proj(p)
		return fn.call(q.x, q.y)


# ---- geometry in concept px ----

## frontal rect in concept px at depth d (faces the entry camera)
static func rpx(b, u0: float, v0: float, u1: float, v1: float, d: float, shade) -> void:
	b.poly(pts([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)], d), shade, Vector3(0, 0, 1))


## frontal polygon in concept px at depth d (faces the entry camera)
static func ppx(b, px_pts: Array, d: float, shade) -> void:
	b.poly(pts(px_pts, d), shade, Vector3(0, 0, 1))


## A real box whose FRONT face lands on the px rect (u0, v0)-(u1, v1) at depth d0 and that
## runs straight back to depth d1 (closed: 6 faces).
static func box_px(b, u0: float, v0: float, u1: float, v1: float, d0: float, d1: float, shade) -> void:
	b.box_d(xu(u0, d0), xu(u1, d0), yv(v1, d0), yv(v0, d0), d0, d1, shade)


## A real vertical prism from a frontal px outline at depth d0, extruded back to d1 (closed).
static func prism_px(b, px_pts: Array, d0: float, d1: float, shade) -> void:
	var xy := PackedVector2Array()
	for q in px_pts:
		xy.append(Vector2(xu(q.x, d0), yv(q.y, d0)))
	b.prism_z(xy, d0, d1, shade)


## Tessellated frontal rect (world x0..x1, y0..y1 at depth d), nx * ny quads, for field() washes.
static func grid(b, x0: float, x1: float, y0: float, y1: float, d: float, nx: int, ny: int, shade) -> void:
	for i in nx:
		var xa: float = lerpf(x0, x1, float(i) / nx)
		var xb: float = lerpf(x0, x1, float(i + 1) / nx)
		for j in ny:
			var ya: float = lerpf(y0, y1, float(j) / ny)
			var yb: float = lerpf(y0, y1, float(j + 1) / ny)
			b.quad(Vector3(xa, ya, -d), Vector3(xb, ya, -d), Vector3(xb, yb, -d), Vector3(xa, yb, -d), shade, Vector3(0, 0, 1))


## circle on the horizontal plane y around (cx, depth cd), as world points (n segments)
static func circle(cx: float, cd: float, r: float, y: float, n: int = 64) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		var a: float = TAU * float(i) / n
		out.append(Vector3(cx + cos(a) * r, y, -cd + sin(a) * r))
	return out


## the same circle as a plan polygon (x, depth) for b.prism_y(plan, y0, y1, shade): a drum
static func plan_circle(cx: float, cd: float, r: float, n: int = 64, rz: float = -1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var rd: float = r if rz < 0.0 else rz
	for i in n:
		var a: float = TAU * float(i) / n
		out.append(Vector2(cx + cos(a) * r, cd + sin(a) * rd))
	return out


## A lit amber panel (window strip, lantern pane, slot screen): frontal px rect at depth d,
## dimmer at its top, brightest at its bottom, like every lit pane in the game. k scales it.
static func amber(b, u0: float, v0: float, u1: float, v1: float, d: float, k: float = 1.0, c_top = AMBER_TOP, c_bot = AMBER_BOT) -> void:
	var top := Color(c_top) * k
	var bot := Color(c_bot) * k
	top.a = 1.0
	bot.a = 1.0
	rpx(b, u0, v0, u1, v1, d, SG(top, bot, yv(v0, d), yv(v1, d)))


## Painted light: an alpha overlay polygon (world points) with one flat color.
static func light_shape(b, wpts: PackedVector3Array, col: Color, a: float) -> void:
	var cols: Array = []
	for _p in wpts:
		cols.append(Color(col, a))
	b.overlay_poly(wpts, cols, 1.0, 0.0)
