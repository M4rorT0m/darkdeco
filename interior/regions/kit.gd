extends RefCounted
## Shared constants + helpers of the interior (static). Read interior/DESIGN.md first.
##
## The room is seen through a doorway, with the game's fixed camera (CAM y 5.2, VP (530, 440),
## F 1000). The floor is at y = FLOOR, so the eye is 1.8 m above it: Hopper's eye-level view.
## Everything is a flat painted shape at a depth. Colors are FINAL (fog weight 0) and no
## surface takes real lamp light (light 0). The light is painted: hard-edged shapes.

const B = preload("res://scripts/builder.gd")

const FLOOR := 3.4          ## floor height (eye 1.8 m above it)
const CEIL := 6.7           ## ceiling height
const D_BACK := 8.0         ## back wall front face (frontal)
const T_BACK := 0.22        ## back wall thickness (reveals of the door / window)
const D_PORTAL := 2.6       ## the doorway we look through (its jambs: the near black frame)

## openings in the back wall (concept-frame px at D_BACK)
const DOOR_U := [190.0, 330.0]      ## the adjoining dark room
const DOOR_TOP_V := 390.0
const WIN_U := [1000.0, 1290.0]     ## the window onto the night city
const WIN_V := [290.0, 528.0]       ## top, sill (above the dado rail)

## wainscot / dado (world y)
const DADO_Y := FLOOR + 0.95

## the pendant lamp over the round table
const LAMP := Vector3(1.75, 5.72, -5.9)     ## bottom center of the shade (glowing lip)
const TABLE := Vector3(1.75, FLOOR, -5.9)   ## table center on the floor
const POOL_R := 1.55                        ## the lamp's hard-edged pool on the floor (m)

## the wall sconce (deco fan of light up and down the wall), concept px on the back wall
const SCONCE_U := 470.0
const SCONCE_V := 398.0

## the victim, lying on her back across the floor in front of the table, head to the left
const BODY_D := 4.7
const BODY_FEET_X := 2.2
const BODY_HEAD_X := 0.43

# ---- palette (measured on reference/concept.jpg and the city / undercity renders) ----
const BLACK := "#0d141a"        ## the painting's near "black" (blue-slate, never pure black)
const BLACK2 := "#111a20"
const TEAL_SIDE := "#18252d"    ## lit side strip of a near slab
const AMBER_TOP := "#8a5a37"    ## lit window section top -> bottom
const AMBER_BOT := "#d08b4d"
const WARM_HI := "#e3a062"      ## brightest lit surface (the city shop counter)
const LAMP_CORE := "#fbcf88"    ## lamp lens


## flat final color
static func S(c) -> Dictionary:
	return {"all": c, "fog": 0.0, "light": 0.0}


## world x of concept column u at depth d
static func xu(u: float, d: float) -> float:
	return (u - B.U0) * d / B.F


## world y of concept row v at depth d
static func yv(v: float, d: float) -> float:
	return B.CAM.y - (v - B.V0) * d / B.F


## concept row of the floor at depth d
static func floor_v(d: float) -> float:
	return B.V0 + (B.CAM.y - FLOOR) * B.F / d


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


## Shade from a color field fn(u, v) over concept pixels (final colors)
static func field(fn: Callable) -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color:
		var q: Vector2 = B.proj(p)
		return fn.call(q.x, q.y)


## Tessellated frontal rect at depth d (x0..x1, y0..y1), nx * ny quads, so a Callable field
## can paint soft gradients across it.
static func grid(b, x0: float, x1: float, y0: float, y1: float, d: float, nx: int, ny: int, shade) -> void:
	for i in nx:
		var xa: float = lerpf(x0, x1, float(i) / nx)
		var xb: float = lerpf(x0, x1, float(i + 1) / nx)
		for j in ny:
			var ya: float = lerpf(y0, y1, float(j) / ny)
			var yb: float = lerpf(y0, y1, float(j + 1) / ny)
			b.quad(B.Wd(xa, ya, d), B.Wd(xb, ya, d), B.Wd(xb, yb, d), B.Wd(xa, yb, d), shade, Vector3(0, 0, 1))


## frontal rect in concept px at depth d
static func rpx(b, u0: float, v0: float, u1: float, v1: float, d: float, shade) -> void:
	b.poly_px([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)], d, shade)


## ellipse on the horizontal plane y (center c, radii rx along x, rz along depth), n segments
static func ellipse_y(c: Vector3, rx: float, rz: float, n: int = 40) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in n:
		var a: float = TAU * float(i) / n
		pts.append(c + Vector3(cos(a) * rx, 0.0, sin(a) * rz))
	return pts


## The city's lit window column (undercity/regions/deco.gd, the painting's left building):
## dark brown frame, one narrow pane split into stacked sections that ramp from dim amber at
## their top to bright amber at their bottom.
static func column(b, u0: float, v0: float, u1: float, v1: float, d: float, secs: int, k: float = 1.0, fr: float = 1.2) -> void:
	b.poly_px([Vector2(u0 - fr, v0 - fr), Vector2(u1 + fr, v0 - fr), Vector2(u1 + fr, v1 + fr), Vector2(u0 - fr, v1 + fr)], d + 0.02, S("#170b03"))
	var bar: float = maxf(1.2, (v1 - v0) * 0.05)
	var h: float = (v1 - v0 - bar * (secs - 1)) / secs
	for i in secs:
		var a: float = v0 + i * (h + bar)
		var top := Color("#8a5a37").lerp(Color("#a5693d"), float(i) / maxf(secs - 1, 1)) * k
		var bot := Color("#c98548").lerp(Color("#d8934f"), float(i) / maxf(secs - 1, 1)) * k
		top.a = 1.0
		bot.a = 1.0
		var ya: float = B.P(0, a, d).y
		var yb: float = B.P(0, a + h, d).y
		b.poly_px([Vector2(u0, a), Vector2(u1, a), Vector2(u1, a + h), Vector2(u0, a + h)], d,
			{"all": top, "vgrad": [yb, ya, bot, top, 1.0], "fog": 0.0, "light": 0.0})


## a window pair: two columns of width w px, gap g px
static func pair(b, u: float, v0: float, v1: float, w: float, g: float, d: float, secs: int, k: float = 1.0) -> void:
	column(b, u, v0, u + w, v1, d, secs, k)
	column(b, u + w + g, v0 + (v1 - v0) * 0.04, u + 2.0 * w + g, v1, d, secs, k * 0.92)


## Hard-edged painted light: an alpha overlay polygon with one flat color (Hopper's light
## shapes have crisp edges). pts are world points.
static func light_shape(b, pts: PackedVector3Array, col: Color, a: float) -> void:
	var cols: Array = []
	for _p in pts:
		cols.append(Color(col, a))
	b.overlay_poly(pts, cols, 1.0, 0.0)
