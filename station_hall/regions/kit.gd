extends RefCounted
## Shared constants and helpers of scene "station_hall" (static). Read station_hall/DESIGN.md.
##
## World: x east, y up (y = 0 is the platform top), z = -d (d north). The camera is this scene's
## own rail (station_hall/camera_rail.gd) and mostly looks WEST along the hall, so:
##   * every shape sits at its true place and is a closed solid (the camera moves and turns);
##   * the builder's pixel helpers and b.glow() (a halo facing +z only) are NOT for this scene:
##     use world-space primitives, K.sbox (a box cut into cells so the painted light has vertices),
##     K.halo (a halo crossed in two planes) and K.paint (the painted-light shade).
## Colours are final (no engine light, no fog): K.begin(b) first in every build(b).

const Plan = preload("res://station_hall/plan.gd")
const Light = preload("res://tower/light.gd")

# ---- palette (the game's stone and light, low key like the casino) ----
const BLACK := Color("#0d141a")      ## near "black": blue-slate, never pure black
const DARK := Color("#111a20")
const SLATE := Color("#18232a")      ## walls facing north / south
const SLATE_X := Color("#1b272e")    ## walls facing east / west (a step lighter)
const PIER := Color("#202d35")       ## pier fronts
const DEEP := Color("#0f171c")       ## undersides, soffits, faces looking up or down
const EDGE := Color("#6f8b93")       ## thin lighter edge strips
const HAZE := Color("#253540")       ## the air of the hall's far (west) end
const FLOOR := Color("#151e24")      ## platform stone
const FLOOR_LINE := Color("#1d272d") ## its joints
const PLAT_EDGE := Color("#4c5a5e")  ## the painted lighter strip along a platform edge
const TROUGH := Color("#0b1115")     ## the track trough
const RAIL_C := Color("#56656b")     ## rails: thin light lines
const LIT := Color("#d08e4d")        ## warm strips, windows
const LIT_HOT := Color("#f6c27a")    ## signs, clock dial, the heart of a glow
const AMBER := Color("#f2a04e")      ## lamp amber
const AMBER_DIM := Color("#83512f")
const GLASS := Color("#d08e4d")      ## the great glass wall's glow (b.window colour)

# ---- the painted light ----
const FILL := 0.006                  ## warm fill on vertical faces inside the hall
static var _srcs: Array = []
static var _lsrcs: Array = []


## Call first in every region's build(b): final colours, no fog, no engine light.
static func begin(b) -> void:
	b.view_origin = Vector3(34.0, 5.0, 30.0)
	b.fog = 0.0
	b.light = 0.0


static func W(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d)


## The light sources of the hall (tower/light.gd areas): the glass wall (the one big warm
## source), the ticket booth's window, the stair's doorway, the lanterns.
static func srcs() -> Array:
	if _srcs.is_empty():
		_srcs.append(Light.area(W(0.0, 5.7, Plan.HALL_N - 0.1), Vector3(0, 0, 1),
			Vector3(Plan.HALL_HX, 0, 0), Vector3(0, 5.2, 0), 0.62, 10.0, Vector2(0.75, 0.5), 1.2))
		_srcs.append(Light.area(W(0.0, 23.0, Plan.HALL_N - 0.1), Vector3(0, 0, 1),
			Vector3(Plan.HALL_HX, 0, 0), Vector3(0, 12.0, 0), 0.22, 12.0, Vector2(0.75, 0.6), 1.2))
		# the booth's window faces east and north (kiosk.gd)
		var k: Vector3 = Plan.KIOSK
		_srcs.append(Light.area(W(k.x + Plan.KIOSK_SIZE.x * 0.5 + 0.05, 1.8, k.z), Vector3(1, 0, 0),
			Vector3(0, 0, 1.2), Vector3(0, 0.6, 0), 0.9, 3.5, Vector2(0.2, 0.2), 0.7))
		_srcs.append(Light.area(W(k.x, 1.8, k.z + Plan.KIOSK_SIZE.z * 0.5 + 0.05), Vector3(0, 0, -1),
			Vector3(2.0, 0, 0), Vector3(0, 0.6, 0), 0.9, 3.5, Vector2(0.2, 0.2), 0.7))
		# the doorway at the head of the MERIDIAN stair (faces east into the recess)
		var dm: float = (Plan.DOOR_D[0] + Plan.DOOR_D[1]) * 0.5
		_srcs.append(Light.area(W(Plan.MS_BACK_X + 0.05, Plan.MS_TOP + Plan.DOOR_H * 0.5, dm), Vector3(1, 0, 0),
			Vector3(0, 0, 2.6), Vector3(0, Plan.DOOR_H * 0.5, 0), 1.2, 6.0, Vector2(0.3, 0.3), 0.6))
	return _srcs


## The lanterns: a small vertical glowing box each, shining all round (four faces). They light
## vertical faces only (no round pools on the floor; the floor's mirror streaks them).
static func lantern_srcs() -> Array:
	if _lsrcs.is_empty():
		for l in Plan.LANTERNS:
			var c := W(l.x, 3.6, l.y)
			for nn in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
				_lsrcs.append(Light.area(c + nn * 0.3, nn, Vector3(nn.z, 0, nn.x) * 0.25, Vector3(0, 0.5, 0), 0.32, 2.2, Vector2(0.5, 0.5), 0.8))
	return _lsrcs


## Painted light k at p (normal n).
static func k_at(p: Vector3, n: Vector3) -> float:
	var k := Light.k_at(srcs(), p, n)
	if absf(n.y) < 0.5:
		k += Light.k_at(lantern_srcs(), p, n)
	if absf(p.x) <= Plan.HALL_HX + 0.1 and -p.z >= Plan.FRONT_IN - 0.1 and -p.z <= Plan.HALL_N + 0.1:
		k += FILL if absf(n.y) < 0.5 else FILL * 0.25
	return k


## The unlit stone: a step between faces looking N/S and E/W, a soft lift with height, darker
## low, and the hall's air toward its far (west) end, where it is lighter and more teal.
static func stone(base: Color, p: Vector3, n: Vector3) -> Color:
	var c := base
	if absf(n.y) > 0.6:
		c = c.lerp(DEEP, 0.55)
	var hy := clampf((p.y + 1.0) / 40.0, 0.0, 1.0)
	c = c.lerp(c * 1.3, hy * 0.6)
	c.a = 1.0
	var far := smoothstep(25.0, -45.0, p.x) * 0.2 + smoothstep(-45.0, -120.0, p.x) * 0.3
	far *= 1.0 - 0.5 * clampf(-p.y / 2.0, 0.0, 1.0)
	return c.lerp(HAZE, clampf(far, 0.0, 0.62))


## Shade callable: the stone (base) with the hall's painted light.
static func paint(base, lit := 1.0) -> Callable:
	var bc: Color = base if base is Color else Color(base)
	return func(p: Vector3, n: Vector3) -> Color:
		var c := stone(bc, p, n)
		var k := k_at(p, n) * lit
		return c if k < 0.0005 else Light.add(c, k)


## A per-facing stone shade: N/S faces `ns`, E/W faces `ew`, top / bottom DEEP.
static func paint_f(ns: Color, ew: Color, lit := 1.0) -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		var base: Color = ew if absf(n.x) > absf(n.z) else ns
		var c := stone(base, p, n)
		var k := k_at(p, n) * lit
		return c if k < 0.0005 else Light.add(c, k)


## one flat final colour
static func S(c) -> Dictionary:
	return {"all": c, "fog": 0.0, "light": 0.0}


# ---- geometry ----

static func _steps(a: float, c: float, step: float) -> Array:
	var r: Array = [a]
	var n := maxi(1, int(ceil((c - a) / step)))
	for i in range(1, n):
		r.append(a + (c - a) * float(i) / float(n))
	r.append(c)
	return r


## Closed box x0..x1, y0..y1, d0..d1 (plan d), every face cut into cells of about `step` m.
## faces: which faces to build ("n s e w u b"; default all) - leave out only faces that are
## buried in another solid.
static func sbox(b, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, step := 3.0, faces := "nsewub") -> void:
	var xs := _steps(x0, x1, step)
	var ds := _steps(d0, d1, step)
	var ys := _steps(y0, y1, step)
	if faces.contains("n"):
		_grid(b, func(u, v): return Vector3(u, v, -d1), xs, ys, sh, Vector3(0, 0, -1))
	if faces.contains("s"):
		_grid(b, func(u, v): return Vector3(u, v, -d0), xs, ys, sh, Vector3(0, 0, 1))
	if faces.contains("e"):
		_grid(b, func(u, v): return Vector3(x1, v, -u), ds, ys, sh, Vector3(1, 0, 0))
	if faces.contains("w"):
		_grid(b, func(u, v): return Vector3(x0, v, -u), ds, ys, sh, Vector3(-1, 0, 0))
	if faces.contains("u"):
		_grid(b, func(u, v): return Vector3(u, y1, -v), xs, ds, sh, Vector3(0, 1, 0))
	if faces.contains("b"):
		_grid(b, func(u, v): return Vector3(u, y0, -v), xs, ds, sh, Vector3(0, -1, 0))


static func _grid(b, f: Callable, us: Array, vs: Array, sh, n: Vector3) -> void:
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.quad(f.call(us[i], vs[j]), f.call(us[i + 1], vs[j]), f.call(us[i + 1], vs[j + 1]), f.call(us[i], vs[j + 1]), sh, n)


## A one-sided cut face (a wall seen only from one side), cut into cells. Corners in order.
static func face(b, a: Vector3, c: Vector3, step: float, sh, n: Vector3, y0: float, y1: float) -> void:
	# a, c: the two bottom corners; the face rises from y0 to y1
	var len_h := Vector2(c.x - a.x, c.z - a.z).length()
	var nu := maxi(1, int(ceil(len_h / step)))
	var nv := maxi(1, int(ceil((y1 - y0) / step)))
	for i in nu:
		var p0 := a.lerp(c, float(i) / nu)
		var p1 := a.lerp(c, float(i + 1) / nu)
		for j in nv:
			var ya := lerpf(y0, y1, float(j) / nv)
			var yb := lerpf(y0, y1, float(j + 1) / nv)
			b.quad(Vector3(p0.x, ya, p0.z), Vector3(p1.x, ya, p1.z), Vector3(p1.x, yb, p1.z), Vector3(p0.x, yb, p0.z), sh, n)


## A halo crossed in two planes (facing +z and +x), so it reads from every rail pose.
static func halo(b, pos: Vector3, radius: float, col: Color, inten: float, falloff := 2.2) -> void:
	var c := col
	c.a = 1.0
	var cu0 := Color(inten, 1.0, falloff, 0.0)
	for pl in [[Vector3(radius, 0, 0), Vector3(0, 0, 1)], [Vector3(0, 0, radius), Vector3(1, 0, 0)]]:
		var right: Vector3 = pl[0]
		var up := Vector3(0, radius, 0)
		var n: Vector3 = pl[1]
		var qa := pos - right - up
		var qb := pos + right - up
		var qc := pos + right + up
		var qd := pos - right + up
		for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
			b.glowbuf.add_vertex(t[0], n, c, t[3], Vector2.ZERO, cu0)
			b.glowbuf.add_vertex(t[1], n, c, t[4], Vector2.ZERO, cu0)
			b.glowbuf.add_vertex(t[2], n, c, t[5], Vector2.ZERO, cu0)


## Painted light: an alpha overlay polygon, one colour, opacity per vertex.
static func wash(b, pts: Array, col: Color, alphas: Array) -> void:
	var cols: Array = []
	for i in pts.size():
		cols.append(Color(col, float(alphas[i % alphas.size()])))
	b.overlay_poly(PackedVector3Array(pts), cols, 1.0, 0.0)


## Additive soft light polygon (per-vertex strength in alpha).
static func spill(b, pts: Array, col: Color, alphas: Array, inten := 1.0) -> void:
	var cols: Array = []
	for i in pts.size():
		cols.append(Color(col, float(alphas[i % alphas.size()])))
	b.glow_poly(PackedVector3Array(pts), cols, inten, 0.0)
