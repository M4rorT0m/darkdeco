extends RefCounted
## SHOP (corner test): the little lit cafe set into the right building's walkway wall, the
## gooseneck wall lamp next to it and the warm light on the wall around them, as closed solids.
## Colors are the samples of regions/shop.gd (scene 1).
##
##   * SHOP BLOCK: a closed block inside the right building's volume (x 23 .. 27.15,
##     d 24 .. 35.26, y -0.3 .. 5.85). Its west face is the shop front in the wall plane x = 23
##     (window opening with real reveals, base and sill); inside it lies the ROOM
##     (x 23.12 / 23.3 .. 27, d 26.9 .. 35.11, y 0.02 .. 3.6) with all six sides, the counter, the
##     pendant lamps, the corner posts and the picture. The room is right from any angle
##     through the window.
##   * DOOR: a surround block on the wall north of the window with a real recess (0.15 m), the
##     door leaf in it; the same room lies behind the door.
##   * two PILASTERS (beside the door, and at the shop's south end), the AWNING (a sloped slab
##     with closed cheeks, level along the wall), the HOOD plate above it, the gooseneck LAMP.
##   * LIGHT is painted: the wash on the wall under the lamp and the contact shadow are
##     overlays, the lamps' spill on the wall is an additive sheet computed from the three
##     lamp cones scene 1 used as engine lights (the pool on the floor is painted by walkway.gd
##     from the same cones). No engine lights.

const XW := 23.0                 # facade plane (walkway wall), faces -X
const Y_BACK_TOP := 5.85         # top of the shop block (hidden by the hood)
const X_SHELL_E := 27.15         # the block's back
const D_SHELL_S := 24.0          # its south end (behind the right pilaster)
const D_SHELL_N := 35.26         # its north end
const X_WALL_N := 23.2           # the block's west face north of the shop front (behind the right building's wall, x 23.15)
const Y_FOOT := -0.3

# door surround, just in front of the right building's fins (x 22.9)
const X_FRONT := 22.88
const X_DOOR := 23.03            # door leaf, 0.15 m back
const U_DOOR_L := 1195.5
const U_DOOR_R := 1217.0
const Y_DOOR := 2.58
const Y_SKIN := 3.96             # top of the surround (the lamp's light cone starts here)

# pilaster right of the door: front u 1217 .. 1229 (x 22.85), its near side u 1229 .. 1233.6
const X_PIL1 := 22.85
const U_PIL1_L := 1217.0
const U_PIL1_R := 1229.0
const Y_PIL1 := 4.2              # stays under the sloped awning

# window opening (glass line) and frames
const U_WIN_FRAME_L := 1250.0
const U_WIN_L := 1255.0
const U_WIN_R := 1381.0
const U_WIN_FRAME_R := 1384.0
const Y_SILL := 1.03
const Y_WIN_TOP := 3.35
const X_REVEAL := 23.12          # wall thickness at the window = the room's west wall
const X_ROOM_N := 23.3           # the room's west wall north of the shop front (behind the building's wall)

# right pilaster (south end of the shop), projects to x 22.64
const X_PIL2 := 22.64
const Y_PIL2 := 3.15

# awning: level along the wall (scene 1 drew it 0.15 m higher at its far end)
const D_AWN_N := 26.6            # near end
const D_AWN_F := 33.45           # far end
const X_LIP := 22.03             # front lip line
const Y_AWN_WALL := 4.455        # where the slope meets the wall
const Y_AWN_LIP := 3.32
const AWN_T := 0.14              # slab thickness = fascia height
const X_HOOD := 22.85            # hood plate front plane
const Y_HOOD_BOT := 4.69
const Y_HOOD_TOP := 5.98

# room
const X_BACK := 27.0             # back wall (faces -X)
const D_FARWALL := 35.11         # north wall (faces +Z); corner with the back wall at u 1299
const D_IN_NEAR := 26.9          # south wall
const Y_CEIL := 3.6
const Y_FLOOR := 0.02
const X_CNT := 25.4              # counter front
const X_CNT_B := 26.0            # counter back
const Y_CNT := 0.967             # counter top
const D_CNT_F := 33.87           # counter far end (u 1280)
const D_CNT_N := 28.0

# gooseneck lamp (on the wall at d = D_LAMP)
const D_LAMP := 34.95

var b   # DecoBuilder


func build(builder) -> void:
	b = builder
	var prev_light: float = b.light
	b.light = 0.0
	_standins()
	_shell()
	_front_wall()
	_door()
	_pilaster_door()
	_pilaster_right()
	_interior()
	_awning()
	_hood()
	_wall_lamp()
	b.light = prev_light
	_wall_wash()
	_contact_shadow()
	_wall_light()


# =====================================================================================
# helpers
# =====================================================================================

## depth at which the plane X = x shows at concept column u
static func dx(u: float, x: float = XW) -> float:
	return 1000.0 * x / (u - 530.0)


## world height that shows at concept row v at depth d
static func yv(v: float, d: float) -> float:
	return 5.2 - (v - 440.0) * d / 1000.0


## world point on the plane X = x that renders at concept pixel (u, v)
func W(u: float, v: float, x: float = XW) -> Vector3:
	return b.on_x(u, v, x)


## Callable shade rendering exactly the sRGB color col (fog compensated)
func flat(col) -> Callable:
	var c: Color = Color(col) if col is String else col
	return func(p: Vector3, _n: Vector3) -> Color: return b.unfog(c, p)


## Callable shade from a color field fn(u, v) over concept pixels (fog compensated)
func field(fn: Callable) -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color:
		var q: Vector2 = b.proj(p)
		return b.unfog(fn.call(q.x, q.y), p)


## Callable shade from a vertical ramp of concept rows: stops [[v, "#hex"], ...]
func vramp(stops: Array) -> Callable:
	return field(func(_u: float, v: float) -> Color: return ramp(v, stops))


## Callable shade from a horizontal ramp of concept columns
func uramp(stops: Array) -> Callable:
	return field(func(u: float, _v: float) -> Color: return ramp(u, stops))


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


## the t values of ramp stops
static func keys(stops: Array) -> Array:
	var out: Array = []
	for s in stops:
		out.append(float(s[0]))
	return out


## band heights (ascending): y0, the rows vs converted at depth d, y1
static func band_ys(vs: Array, d: float, y0: float, y1: float) -> Array:
	var inner: Array = []
	for v in vs:
		var y: float = yv(float(v), d)
		if y > y0 + 1e-4 and y < y1 - 1e-4:
			inner.append(y)
	inner.sort()
	var ys: Array = [y0]
	ys.append_array(inner)
	ys.append(y1)
	return ys


## Tessellated patch of the vertical plane X = x (faces -X): depths d0..d1, heights y0..y1.
func wall_patch(x: float, d0: float, d1: float, y0: float, y1: float, nd: int, ny: int, shade) -> void:
	for i in nd:
		var da: float = lerpf(d0, d1, float(i) / nd)
		var db: float = lerpf(d0, d1, float(i + 1) / nd)
		for j in ny:
			var ya: float = lerpf(y0, y1, float(j) / ny)
			var yb: float = lerpf(y0, y1, float(j + 1) / ny)
			b.quad(b.Wd(x, ya, da), b.Wd(x, ya, db), b.Wd(x, yb, db), b.Wd(x, yb, da), shade, Vector3(-1, 0, 0))


## Wall patch between concept columns u0..u1, heights y0..y1, banded at the concept rows vs.
func wall_rows(x: float, u0: float, u1: float, y0: float, y1: float, vs: Array, nd: int, shade) -> void:
	var d0: float = dx(u0, x)
	var d1: float = dx(u1, x)
	var ys: Array = band_ys(vs, (d0 + d1) * 0.5, y0, y1)
	for j in range(ys.size() - 1):
		wall_patch(x, d0, d1, float(ys[j]), float(ys[j + 1]), nd, 1, shade)


## Tessellated frontal patch (faces +Z) at depth d: x0..x1, y0..y1.
func front_patch(d: float, x0: float, x1: float, y0: float, y1: float, nx: int, ny: int, shade) -> void:
	for i in nx:
		var xa: float = lerpf(x0, x1, float(i) / nx)
		var xb: float = lerpf(x0, x1, float(i + 1) / nx)
		for j in ny:
			var ya: float = lerpf(y0, y1, float(j) / ny)
			var yb: float = lerpf(y0, y1, float(j + 1) / ny)
			b.quad(b.Wd(xa, ya, d), b.Wd(xb, ya, d), b.Wd(xb, yb, d), b.Wd(xa, yb, d), shade, Vector3(0, 0, 1))


## Frontal patch banded at the concept rows vs.
func front_rows(d: float, x0: float, x1: float, y0: float, y1: float, vs: Array, nx: int, shade) -> void:
	var ys: Array = band_ys(vs, d, y0, y1)
	for j in range(ys.size() - 1):
		front_patch(d, x0, x1, float(ys[j]), float(ys[j + 1]), nx, 1, shade)


## Polygon on the plane X = x from concept pixels (faces -X).
func wall_poly(px: Array, x: float, shade) -> void:
	var pts := PackedVector3Array()
	for q in px:
		pts.append(W(q.x, q.y, x))
	b.poly(pts, shade, Vector3(-1, 0, 0))


## Lat-long ellipsoid centred at c with radii r (latitudes lat0..lat1 in degrees).
func ellipsoid(c: Vector3, r: Vector3, nlat: int, nlon: int, shade, lat0: float = -90.0, lat1: float = 90.0) -> void:
	for i in nlat:
		var t0: float = deg_to_rad(lerpf(lat0, lat1, float(i) / nlat))
		var t1: float = deg_to_rad(lerpf(lat0, lat1, float(i + 1) / nlat))
		for k in nlon:
			var p0: float = TAU * float(k) / nlon
			var p1: float = TAU * float(k + 1) / nlon
			var a := c + Vector3(cos(t0) * cos(p0) * r.x, sin(t0) * r.y, cos(t0) * sin(p0) * r.z)
			var bb := c + Vector3(cos(t0) * cos(p1) * r.x, sin(t0) * r.y, cos(t0) * sin(p1) * r.z)
			var cc := c + Vector3(cos(t1) * cos(p1) * r.x, sin(t1) * r.y, cos(t1) * sin(p1) * r.z)
			var dd := c + Vector3(cos(t1) * cos(p0) * r.x, sin(t1) * r.y, cos(t1) * sin(p0) * r.z)
			var m: Vector3 = (a + bb + cc + dd) * 0.25 - c
			var nrm := Vector3(m.x / (r.x * r.x), m.y / (r.y * r.y), m.z / (r.z * r.z)).normalized()
			if a.distance_to(bb) < 1e-6:
				b.tri(a, cc, dd, shade, nrm)
			elif cc.distance_to(dd) < 1e-6:
				b.tri(a, bb, cc, shade, nrm)
			else:
				b.quad(a, bb, cc, dd, shade, nrm)


## Callable shade from a vertical ramp of world heights: stops [[y, "#hex"], ...] ascending
func yramp(stops: Array) -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color: return b.unfog(ramp(p.y, stops), p)


## flat quad with an explicit normal
func q(a: Vector3, c: Vector3, e: Vector3, f: Vector3, shade, n: Vector3) -> void:
	b.quad(a, c, e, f, shade, n)


## Patch of the vertical plane X = x that faces +X: depths d0..d1, heights y0..y1.
func east_patch(x: float, d0: float, d1: float, y0: float, y1: float, shade) -> void:
	if absf(d1 - d0) < 1e-4 or absf(y1 - y0) < 1e-4:
		return
	b.quad(b.Wd(x, y0, d0), b.Wd(x, y0, d1), b.Wd(x, y1, d1), b.Wd(x, y1, d0), shade, Vector3(1, 0, 0))


## Patch of the frontal plane at depth d: x0..x1, y0..y1, facing n (+Z or -Z).
func z_patch(d: float, x0: float, x1: float, y0: float, y1: float, shade, n: Vector3) -> void:
	b.quad(b.Wd(x0, y0, d), b.Wd(x1, y0, d), b.Wd(x1, y1, d), b.Wd(x0, y1, d), shade, n)


## Horizontal patch at height y: x0..x1, depths d0..d1, facing n (up or down).
func y_patch(y: float, x0: float, x1: float, d0: float, d1: float, shade, n: Vector3) -> void:
	b.quad(b.Wd(x0, y, d0), b.Wd(x1, y, d0), b.Wd(x1, y, d1), b.Wd(x0, y, d1), shade, n)


## horizontal elliptic disc
func disc(c: Vector3, rx: float, rz: float, n: Vector3, shade, nlon: int = 24) -> void:
	for k in nlon:
		var a0: float = TAU * float(k) / nlon
		var a1: float = TAU * float(k + 1) / nlon
		b.tri(c, c + Vector3(cos(a0) * rx, 0, sin(a0) * rz), c + Vector3(cos(a1) * rx, 0, sin(a1) * rz), shade, n)


# =====================================================================================
# stand-in (only while the right building's region is missing, e.g. --only shop)
# =====================================================================================

func _standins() -> void:
	var world: Node = b.root.get_parent()
	if world == null:
		return
	if world.get_node_or_null("right_upper") == null:
		b.box_d(XW, XW + 0.3, 0.0, 14.0, dx(1185.0), 61.3, {"all": "#10181e", "left": "#343c3e"})


# =====================================================================================
# the shop block's outer faces (inside the right building; they close the block on its own)
# =====================================================================================

func _shell() -> void:
	var dark: Callable = flat("#0e1619")
	var back: Callable = flat("#10181e")
	var d_step: float = dx(1229.0)        # the shop front (x 23) starts here
	z_patch(D_SHELL_S, XW, X_SHELL_E, Y_FOOT, Y_BACK_TOP, dark, Vector3(0, 0, 1))
	east_patch(X_SHELL_E, D_SHELL_S, D_SHELL_N, Y_FOOT, Y_BACK_TOP, back)
	z_patch(D_SHELL_N, X_WALL_N, X_SHELL_E, Y_FOOT, Y_BACK_TOP, back, Vector3(0, 0, -1))
	wall_patch(X_WALL_N, d_step, D_SHELL_N, Y_FOOT, Y_BACK_TOP, 1, 1, flat("#121b20"))
	z_patch(d_step, XW, X_WALL_N, Y_FOOT, Y_BACK_TOP, back, Vector3(0, 0, -1))
	wall_patch(XW, D_SHELL_S, d_step, Y_FOOT, 0.0, 1, 1, dark)
	for y in [Y_BACK_TOP, Y_FOOT]:
		var n: Vector3 = Vector3.UP if y > 0.0 else Vector3.DOWN
		var pts := PackedVector3Array([b.Wd(XW, y, D_SHELL_S), b.Wd(X_SHELL_E, y, D_SHELL_S), b.Wd(X_SHELL_E, y, D_SHELL_N),
			b.Wd(X_WALL_N, y, D_SHELL_N), b.Wd(X_WALL_N, y, d_step), b.Wd(XW, y, d_step)])
		b.poly(pts, back, n)


# =====================================================================================
# shop front (plane X = 23): wall, window frames and reveals, base and sill
# =====================================================================================

func _front_wall() -> void:
	# wall between the pilaster and the window (u 1229 .. 1250): in the pilaster's and the
	# awning's shadow; above it the dark wall strip between hood and awning (#10181c)
	var dim := [[470.0, "#10181c"], [500.0, "#202427"], [508.0, "#171c20"], [520.0, "#1e2223"], [530.0, "#332c27"],
		[540.0, "#3e342e"], [556.0, "#453833"], [572.0, "#433732"], [600.0, "#3f3430"]]
	wall_rows(XW, 1229.0, U_WIN_FRAME_L, 0.0, Y_BACK_TOP, keys(dim), 1, vramp(dim))
	# above the window (behind awning and hood) and the south end behind the right pilaster
	wall_patch(XW, dx(U_WIN_FRAME_L), dx(U_WIN_FRAME_R), Y_WIN_TOP, Y_BACK_TOP, 4, 1, flat("#10181c"))
	wall_patch(XW, dx(U_WIN_FRAME_R), D_SHELL_S, 0.0, Y_BACK_TOP, 2, 1, flat("#0e1619"))
	_window_frame()
	_base()


## Window frames: dark left frame (u 1250 .. 1255), the right frame strip lit from inside
## (u 1381 .. 1384), and the four reveals of the opening through the wall (x 23 .. 23.12).
func _window_frame() -> void:
	var fl := [[505.0, "#262420"], [520.0, "#332519"], [545.0, "#3d2a1e"], [575.0, "#3b2a1f"]]
	wall_rows(XW, U_WIN_FRAME_L, U_WIN_L, Y_SILL, Y_WIN_TOP, keys(fl), 1, vramp(fl))
	var fr := [[512.0, "#14151a"], [520.0, "#443731"], [528.0, "#503d2f"], [536.0, "#604534"], [544.0, "#6c4830"],
		[552.0, "#7a5238"], [560.0, "#825b3a"], [572.0, "#855f3b"], [580.0, "#936846"], [584.0, "#5f4430"], [596.0, "#6e5340"]]
	wall_rows(XW, U_WIN_R, U_WIN_FRAME_R, Y_SILL, Y_WIN_TOP, keys(fr), 1, vramp(fr))
	var dl: float = dx(U_WIN_L)
	var dr: float = dx(U_WIN_R)
	# far reveal (faces the scene 1 camera), lit by the interior
	var rev := [[508.0, "#644e40"], [512.0, "#7a5036"], [521.0, "#734b2e"], [527.0, "#795134"],
		[530.0, "#9f6234"], [533.0, "#bc7a49"], [540.0, "#c17c48"], [556.0, "#ce8046"], [562.0, "#d08248"],
		[572.0, "#c8824e"], [575.0, "#a86e40"]]
	front_rows(dl, XW, X_REVEAL, Y_SILL, Y_WIN_TOP, keys(rev), 1, vramp(rev))
	# near reveal (faces north), sill and head
	var lit := yramp([[Y_SILL, "#a86e40"], [2.0, "#c17c48"], [2.6, "#9f6234"], [3.0, "#795134"], [Y_WIN_TOP, "#644e40"]])
	for seg in [[Y_SILL, 2.0], [2.0, 2.6], [2.6, 3.0], [3.0, Y_WIN_TOP]]:
		z_patch(dr, XW, X_REVEAL, seg[0], seg[1], lit, Vector3(0, 0, -1))
	y_patch(Y_SILL, XW, X_REVEAL, dl, dr, flat("#d9a776"), Vector3.UP)
	y_patch(Y_WIN_TOP, XW, X_REVEAL, dl, dr, flat("#644e40"), Vector3.DOWN)


## Base under the window (u 1250 .. 1384) with the sill on top: a 3 px highlight (the sill
## catches the interior light), then the sill's dark shadow band, then the base.
func _base() -> void:
	var d0: float = dx(U_WIN_FRAME_L)
	var d1: float = dx(U_WIN_FRAME_R)
	var y_hl: float = Y_SILL - 0.085
	var y_sh: float = Y_SILL - 0.32
	var col := [[1255.0, "#453832"], [1265.0, "#44372e"], [1290.0, "#43362d"], [1310.0, "#3f352c"],
		[1330.0, "#3b332c"], [1345.0, "#36312d"], [1360.0, "#32302b"], [1375.0, "#2f2e2a"], [1384.0, "#2d2d2b"]]
	wall_patch(XW, d0, d1, 0.0, y_sh, 10, 1, uramp(col))
	var sh := func(p: Vector3, _n: Vector3) -> Color:
		var t: float = (y_hl - p.y) / (y_hl - y_sh)
		var c: Color = ramp(t, [[0.0, "#634228"], [0.2, "#4f392b"], [0.45, "#2d2722"], [0.7, "#221f1b"], [0.85, "#2a2621"], [1.0, "#3e3530"]])
		return b.unfog(c, p)
	var ys := [y_sh, lerpf(y_hl, y_sh, 0.85), lerpf(y_hl, y_sh, 0.7), lerpf(y_hl, y_sh, 0.45), lerpf(y_hl, y_sh, 0.2), y_hl]
	for j in range(ys.size() - 1):
		wall_patch(XW, dx(U_WIN_L), d1, float(ys[j]), float(ys[j + 1]), 8, 1, sh)
	wall_patch(XW, d0, dx(U_WIN_L), y_sh, y_hl, 1, 1, flat("#3c3029"))
	var hl := [[1258.0, "#b07c55"], [1268.0, "#d69465"], [1286.0, "#d29d6c"], [1295.0, "#d9a776"], [1310.0, "#dda979"],
		[1340.0, "#c99a6a"], [1358.0, "#cf9c69"], [1372.0, "#c28654"], [1384.0, "#8a6448"]]
	wall_patch(XW, dx(U_WIN_L), d1, y_hl, Y_SILL, 10, 1, uramp(hl))
	wall_patch(XW, d0, dx(U_WIN_L), y_hl, Y_SILL, 1, 1, flat("#4a3a2e"))


# =====================================================================================
# door: a surround block on the wall with a real recess, the leaf in it
# =====================================================================================

func _door() -> void:
	var d_n: float = dx(1185.0, X_FRONT)            # north end of the surround
	var d_s: float = dx(U_PIL1_L, X_PIL1)           # it ends against the pilaster
	var u_s: float = 530.0 + 1000.0 * X_FRONT / d_s
	var d_jf: float = dx(U_DOOR_L, X_FRONT)         # far jamb
	var d_jn: float = dx(1215.6, X_FRONT)           # near jamb
	# west face: the wall left of the door, lit by the lamp (u 1185 .. 1195.5) ...
	var stops := [[476.0, "#4e463a"], [486.0, "#a1744c"], [497.0, "#aa7546"], [516.0, "#9c6d43"],
		[540.0, "#8c6542"], [560.0, "#7a5c41"], [580.0, "#735741"], [600.0, "#725840"]]
	wall_rows(X_FRONT, 1185.0, U_DOOR_L, 0.0, Y_SKIN, keys(stops), 1, vramp(stops))
	# ... the lit wall above the door (v 476 .. 517) ...
	var above := func(u: float, v: float) -> Color:
		var lit: Color = ramp(u, [[1196.0, "#9e724d"], [1210.0, "#a27247"], [1214.0, "#9b6d44"], [1217.0, "#936944"]])
		return ramp(v, [[476.0, Color("#47423a")], [486.0, Color("#5c4a3a")], [500.0, lit], [517.0, lit.darkened(0.04)]])
	wall_rows(X_FRONT, U_DOOR_L, u_s, Y_DOOR, Y_SKIN, [517.0, 500.0, 486.0], 6, field(above))
	# ... and the thin light frame edge on the near side (u 1215.6 .. 1217)
	var edge := [[518.0, "#7a6048"], [560.0, "#6f5641"], [594.0, "#5f4a38"]]
	wall_rows(X_FRONT, 1215.6, u_s, 0.0, Y_DOOR, keys(edge), 1, vramp(edge))
	# the surround's north end and top
	z_patch(d_n, X_FRONT, X_WALL_N, 0.0, Y_SKIN, yramp([[0.0, "#725840"], [2.6, "#9c6d43"], [3.6, "#a1744c"], [Y_SKIN, "#4e463a"]]), Vector3(0, 0, -1))
	y_patch(Y_SKIN, X_FRONT, X_WALL_N, d_s, d_n, flat("#47423a"), Vector3.UP)
	# recess: shadowed far jamb (u 1195.5 .. 1199.9, faces the scene 1 camera), near jamb, head
	var rev := [[518.0, "#2f2418"], [524.0, "#3a2d22"], [560.0, "#3a2e23"], [594.0, "#33291f"]]
	front_rows(d_jf, X_FRONT, X_DOOR, 0.0, Y_DOOR, keys(rev), 1, vramp(rev))
	z_patch(d_jn, X_FRONT, X_DOOR, 0.0, Y_DOOR, flat("#6f5641"), Vector3(0, 0, -1))
	y_patch(Y_DOOR, X_FRONT, X_DOOR, d_jn, d_jf, flat("#2f2418"), Vector3.DOWN)
	# the leaf: panel with its dark transom band at the top; its back is flush with the room's wall
	var panel := [[518.0, "#262624"], [526.0, "#2b2a27"], [528.5, "#4b3d33"], [560.0, "#4a3b30"], [594.0, "#433429"]]
	var ys: Array = band_ys(keys(panel), (d_jf + d_jn) * 0.5, 0.0, Y_DOOR)
	for j in range(ys.size() - 1):
		wall_patch(X_DOOR, d_jf, d_jn, float(ys[j]), float(ys[j + 1]), 2, 1, vramp(panel))
	east_patch(X_ROOM_N, d_jn, d_jf, Y_FLOOR, Y_DOOR, yramp([[0.0, "#6c3c16"], [2.0, "#734628"], [Y_DOOR, "#5f3112"]]))


## Pilaster right of the door: lit front face (x 22.85, u 1217 .. 1229), its dark near side
## (u 1229 .. 1233.6) in the lamp's shadow, the far side and the top.
func _pilaster_door() -> void:
	var d0: float = dx(U_PIL1_L, X_PIL1)
	var d1: float = dx(U_PIL1_R, X_PIL1)
	var front := func(u: float, v: float) -> Color:
		var t: float = clampf((u - 1217.0) / 12.0, 0.0, 1.0)
		var lit: Color = ramp(v, [[500.0, "#8f6643"], [516.0, "#8b6242"], [556.0, "#7f5d3f"], [584.0, "#6d553c"], [600.0, "#6a533b"]])
		var shadow_top: Color = ramp(v, [[470.0, "#1d2126"], [500.0, "#26262a"], [506.0, "#4a3d34"], [512.0, "#6a4f3a"], [518.0, lit]])
		var c: Color = lit.lerp(shadow_top, t) if v < 518.0 else lit
		return c.darkened(0.06 * t)
	wall_rows(X_PIL1, U_PIL1_L, U_PIL1_R, 0.0, Y_PIL1, [600.0, 584.0, 556.0, 518.0, 512.0, 506.0, 500.0, 470.0], 3, field(front))
	var side := [[470.0, "#161b1f"], [505.0, "#1c2023"], [520.0, "#1d2123"], [556.0, "#262627"], [584.0, "#2c2927"], [600.0, "#2a2826"]]
	front_rows(d1, X_PIL1, X_WALL_N, 0.0, Y_PIL1, keys(side), 1, vramp(side))
	z_patch(d0, X_PIL1, X_WALL_N, 0.0, Y_PIL1, yramp([[0.0, "#6a533b"], [2.6, "#8b6242"], [3.2, "#4a3d34"], [Y_PIL1, "#26262a"]]), Vector3(0, 0, -1))
	y_patch(Y_PIL1, X_PIL1, X_WALL_N, d1, d0, flat("#26262a"), Vector3.UP)


## Right pilaster, the shop's south end (u 1384 .. under the right-edge tower): a block 0.36 m
## proud of the wall.
func _pilaster_right() -> void:
	var col := [[420.0, "#111a1f"], [470.0, "#0e1619"], [515.0, "#14151a"], [530.0, "#181c21"],
		[570.0, "#1b2023"], [590.0, "#232427"], [605.0, "#252526"], [636.0, "#242426"]]
	var d0: float = dx(U_WIN_FRAME_R, X_PIL2)
	var ys: Array = band_ys(keys(col), dx(1392.0, X_PIL2), 0.0, Y_PIL2)
	for j in range(ys.size() - 1):
		wall_patch(X_PIL2, d0, D_SHELL_S, float(ys[j]), float(ys[j + 1]), 2, 1, vramp(col))
	# the side toward the window catches its light
	z_patch(d0, X_PIL2, XW, 0.0, Y_PIL2, yramp([[0.0, "#2d2d2b"], [1.0, "#4a3a2e"], [2.4, "#3d2a1e"], [Y_PIL2, "#14151a"]]), Vector3(0, 0, -1))
	z_patch(D_SHELL_S, X_PIL2, XW, 0.0, Y_PIL2, flat("#0e1619"), Vector3(0, 0, 1))
	y_patch(Y_PIL2, X_PIL2, XW, D_SHELL_S, d0, flat("#14151a"), Vector3.UP)


# =====================================================================================
# the room behind the glass: all six sides, counter, lamps
# =====================================================================================

func _interior() -> void:
	# warm walls, darker toward the ceiling (above the lamp shades): the tones of the far wall
	var wall := yramp([[Y_FLOOR, "#a0602e"], [1.2, "#a46333"], [2.1, "#935c36"], [2.6, "#724a2c"], [3.1, "#664330"], [Y_CEIL, "#443226"]])
	var wall_ys := [Y_FLOOR, 1.2, 2.1, 2.6, 3.1, Y_CEIL]
	# north wall (frontal at d = D_FARWALL): brighter toward the corner
	var farwall := func(u: float, v: float) -> Color:
		var c: Color = ramp(v, [[508.0, "#443226"], [512.0, "#664330"], [518.0, "#6c4429"], [524.0, "#724a2c"],
			[528.0, "#7a4c2a"], [532.0, "#935c36"], [540.0, "#9c5c30"], [552.0, "#a46333"], [562.0, "#a86534"], [572.0, "#a0602e"]])
		return c.lightened(0.06 * clampf((u - 1268.0) / 20.0, 0.0, 1.0))
	front_rows(D_FARWALL, X_ROOM_N, X_BACK, Y_FLOOR, Y_CEIL, [572.0, 562.0, 552.0, 540.0, 532.0, 528.0, 524.0, 518.0, 512.0, 508.0], 4, field(farwall))
	# dark corner post (u 1297.3 .. 1300.3)
	b.box_d(X_BACK - 0.06, X_BACK, Y_FLOOR, Y_CEIL, D_FARWALL - 0.06, D_FARWALL, vramp([[520.0, "#6f452a"], [533.0, "#7b4d2d"], [548.0, "#8d562d"], [570.0, "#8f572c"]]))
	# back wall (x = X_BACK): bright below the lamp shades, dark above
	var back := func(u: float, v: float) -> Color:
		var c: Color = ramp(v, [[514.0, "#705440"], [518.0, "#885632"], [522.0, "#8b552f"], [526.0, "#925b35"],
			[530.0, "#9c6135"], [534.0, "#a86938"], [538.0, "#bd763f"], [542.0, "#cc8044"], [548.0, "#d38846"],
			[556.0, "#d98c48"], [566.0, "#d48c48"], [580.0, "#d38f50"]])
		# the near part (u > 1352) is a little darker in its upper half
		var t: float = clampf((u - 1352.0) / 20.0, 0.0, 1.0) * clampf((546.0 - v) / 10.0, 0.0, 1.0)
		return c.darkened(0.18 * t)
	var dref: float = dx(1335.0, X_BACK)
	var ys: Array = band_ys([580.0, 566.0, 556.0, 548.0, 542.0, 538.0, 534.0, 530.0, 526.0, 522.0, 518.0, 514.0], dref, Y_FLOOR, Y_CEIL)
	for j in range(ys.size() - 1):
		wall_patch(X_BACK, D_FARWALL, D_IN_NEAR, float(ys[j]), float(ys[j + 1]), 8, 1, field(back))
	# south wall and the inside of the front wall, around the window and the door
	var dl: float = dx(U_WIN_L)
	var dr: float = dx(U_WIN_R)
	var d_jf: float = dx(U_DOOR_L, X_FRONT)
	var d_jn: float = dx(1215.6, X_FRONT)
	var d_step: float = dx(1229.0)
	for j in range(wall_ys.size() - 1):
		var ya: float = wall_ys[j]
		var yb: float = wall_ys[j + 1]
		z_patch(D_IN_NEAR, X_REVEAL, X_BACK, ya, yb, wall, Vector3(0, 0, -1))
		# (north of the shop front the wall is the building's own, thicker: the room steps in)
		for seg in [[X_REVEAL, D_IN_NEAR, dr, Y_FLOOR, Y_CEIL], [X_REVEAL, dr, dl, Y_FLOOR, Y_SILL], [X_REVEAL, dr, dl, Y_WIN_TOP, Y_CEIL],
				[X_REVEAL, dl, d_step, Y_FLOOR, Y_CEIL], [X_ROOM_N, d_step, d_jn, Y_FLOOR, Y_CEIL], [X_ROOM_N, d_jn, d_jf, Y_DOOR, Y_CEIL],
				[X_ROOM_N, d_jf, D_FARWALL, Y_FLOOR, Y_CEIL]]:
			east_patch(seg[0], seg[1], seg[2], maxf(ya, seg[3]), maxf(minf(yb, seg[4]), maxf(ya, seg[3])), wall)
		z_patch(d_step, X_REVEAL, X_ROOM_N, ya, yb, wall, Vector3(0, 0, 1))
	# ceiling and floor
	for e in [[Y_CEIL, "#3a2416", Vector3.DOWN], [Y_FLOOR, "#4a3020", Vector3.UP]]:
		y_patch(e[0], X_REVEAL, X_BACK, D_IN_NEAR, d_step, flat(e[1]), e[2])
		y_patch(e[0], X_ROOM_N, X_BACK, d_step, D_FARWALL, flat(e[1]), e[2])
	# slim dark post on the north wall (u 1274 .. 1276.6, behind the left pendant)
	var dp: float = D_FARWALL - 0.05
	var post := [[510.0, "#4f3a2c"], [516.0, "#5a3420"], [530.0, "#5e3218"], [545.0, "#6c3a19"],
		[560.0, "#713f1f"], [575.0, "#6a3a1a"]]
	b.box_d((1274.8 - 530.0) * dp / 1000.0, (1276.3 - 530.0) * dp / 1000.0, Y_FLOOR, Y_CEIL, dp, D_FARWALL, vramp(post))
	# small light panel (picture / menu) on the north wall: (1264 .. 1266.5, 532 .. 547)
	var dpic: float = D_FARWALL - 0.02
	var q0: Vector3 = b.P(1264.0, 547.0, dpic)
	var q1: Vector3 = b.P(1266.5, 532.0, dpic)
	b.box_d(q0.x, q1.x, q0.y, q1.y, dpic, D_FARWALL, vramp([[532.0, "#b27349"], [540.0, "#bf8053"], [547.0, "#b47549"]]))
	_counter()
	# pendant discs: (1282,524) 23 x 8 px and (1350.5,533) 23 x 8 px, hung 2.5 m inside the facade
	_pendant(1282.0, 524.0, 11.5, 4.0)
	_pendant(1350.5, 533.0, 11.6, 4.0)


## Bar counter parallel to the facade, a closed block.
func _counter() -> void:
	var n := 8
	var x0: float = X_CNT - 0.03
	# top surface, bright under the lamps
	var top := [[1280.0, "#b97c4a"], [1300.0, "#e3a062"], [1320.0, "#eba364"], [1376.0, "#eb9e5a"], [1400.0, "#e09a5a"]]
	for i in n:
		var da: float = lerpf(D_CNT_F, D_CNT_N, float(i) / n)
		var db: float = lerpf(D_CNT_F, D_CNT_N, float(i + 1) / n)
		b.quad(b.Wd(x0, Y_CNT, da), b.Wd(X_CNT_B, Y_CNT, da), b.Wd(X_CNT_B, Y_CNT, db), b.Wd(x0, Y_CNT, db), uramp(top), Vector3(0, 1, 0))
	# front face (faces the window): bands measured in px below the top edge
	var front := func(u: float, v: float) -> Color:
		var vt: float = 440.0 + (5.2 - Y_CNT) * (u - 530.0) / X_CNT
		return ramp(v - vt, [[0.5, "#9a6232"], [2.5, "#6a3b1c"], [4.0, "#5f3112"], [6.0, "#734628"], [10.0, "#7f4d27"], [16.0, "#6c3c16"]])
	var dref: float = dx(1330.0, X_CNT)
	var ys: Array = [Y_FLOOR]
	for k in [16.0, 10.0, 6.0, 4.0, 2.5, 0.5]:
		ys.append(Y_CNT - k * dref / 1000.0)
	ys.append(Y_CNT)
	for j in range(ys.size() - 1):
		wall_patch(x0, D_CNT_F, D_CNT_N, float(ys[j]), float(ys[j + 1]), n, 1, field(front))
	# ends and back
	var side := yramp([[Y_FLOOR, "#6c3c16"], [0.7, "#734628"], [Y_CNT, "#5f3112"]])
	z_patch(D_CNT_F, x0, X_CNT_B, Y_FLOOR, Y_CNT, side, Vector3(0, 0, -1))
	z_patch(D_CNT_N, x0, X_CNT_B, Y_FLOOR, Y_CNT, side, Vector3(0, 0, 1))
	east_patch(X_CNT_B, D_CNT_N, D_CNT_F, Y_FLOOR, Y_CNT, side)
	# small items on the counter (cups / jars): (1306, 561..567), (1361.5, 568..575), (1291, 562..566)
	for it in [[1306.0, 2.6, 6.0, "#5c3e26"], [1361.5, 3.0, 7.0, "#6b4427"], [1291.0, 2.2, 4.5, "#7a4a2a"]]:
		var cx: float = X_CNT + 0.25
		var dd: float = dx(it[0], cx)
		var hw: float = b.m_at(float(it[1]) * 0.5, dd)
		var h: float = b.m_at(float(it[2]), dd)
		b.box_d(cx - hw, cx + hw, Y_CNT, Y_CNT + h, dd - hw, dd + hw, flat(it[3]))


## Pendant lamp centred on concept pixel (u, v) at x = 25.5: a glowing saucer (ellipsoid) whose
## silhouette is hw x hh px, with its cord up to the ceiling.
func _pendant(u: float, v: float, hw: float, hh: float) -> void:
	var x: float = 25.5
	var d: float = dx(u, x)
	var c: Vector3 = b.P(u, v, d)
	var rxz: float = circle_r(hw, x, d)
	var ry: float = b.m_at(hh, d)
	ellipsoid(c, Vector3(rxz, ry, rxz), 6, 16, func(p: Vector3, _n: Vector3) -> Color:
		var t: float = clampf((p.y - c.y) / ry, -1.0, 1.0)
		return b.unfog(ramp(t, [[-1.0, "#f0c088"], [-0.4, "#fbcf88"], [0.3, "#f6c98a"], [0.75, "#e8b97e"], [1.0, "#bf9466"]]), p))
	b.box(c + Vector3(-0.018, ry * 0.8, -0.018), Vector3(c.x + 0.018, Y_CEIL, c.z + 0.018), flat("#3c2516"))


## Radius of a horizontal circle centred at (x, d) whose silhouette is hw px wide (half width):
## off-axis objects look wider by 1 / cos(angle) in this lens.
static func circle_r(hw: float, x: float, d: float) -> float:
	return hw * d / 1000.0 * d / sqrt(x * x + d * d)


# =====================================================================================
# awning and hood
# =====================================================================================

## The shed awning: a sloped slab from the wall (y 4.455) to the front lip (x 22.03, y 3.32),
## closed by a cheek at each end; level along the wall.
func _awning() -> void:
	var col := func(u: float, v: float) -> Color:
		var base: Color = ramp(u, [[1190.0, "#3d362e"], [1205.0, "#393631"], [1218.0, "#33322f"], [1240.0, "#2f3130"],
			[1270.0, "#2c3031"], [1300.0, "#2b2f32"], [1340.0, "#2a2e31"], [1365.0, "#292e32"]])
		return base.darkened(0.04 * clampf((480.0 - v) / 15.0, 0.0, 1.0))
	var fas := uramp([[1190.0, "#2f2a24"], [1215.0, "#272421"], [1240.0, "#212426"], [1300.0, "#232426"], [1358.0, "#222527"]])
	var slope := Vector3(X_LIP - XW, Y_AWN_LIP - Y_AWN_WALL, 0.0)
	var up := Vector3(slope.y, -slope.x, 0.0).normalized()
	var wt: float = Y_AWN_WALL
	var lt: float = Y_AWN_LIP
	var ck := 0.06     # cheek thickness
	var n := 8
	for i in n:
		var da: float = lerpf(D_AWN_F, D_AWN_N, float(i) / n)
		var db: float = lerpf(D_AWN_F, D_AWN_N, float(i + 1) / n)
		b.quad(b.Wd(XW, wt, da), b.Wd(XW, wt, db), b.Wd(X_LIP, lt, db), b.Wd(X_LIP, lt, da), field(col), up)
		b.quad(b.Wd(X_LIP, lt, da), b.Wd(X_LIP, lt, db), b.Wd(X_LIP, lt - AWN_T, db), b.Wd(X_LIP, lt - AWN_T, da), fas, Vector3(-1, 0, 0))
		# underside, in the shop's own light
		var d0: float = clampf(da, D_AWN_N + ck, D_AWN_F - ck)
		var d1: float = clampf(db, D_AWN_N + ck, D_AWN_F - ck)
		b.quad(b.Wd(XW, wt - AWN_T, d0), b.Wd(XW, wt - AWN_T, d1), b.Wd(X_LIP, lt - AWN_T, d1), b.Wd(X_LIP, lt - AWN_T, d0), flat("#33291f"), -up)
	# cheeks: the slab's end (a faint light line along the slope) above the dark triangle
	var tri := PackedVector2Array([Vector2(XW, wt - 0.05), Vector2(X_LIP, lt - 0.05), Vector2(X_LIP, lt - AWN_T), Vector2(XW, lt - AWN_T)])
	var band := PackedVector2Array([Vector2(XW, wt), Vector2(X_LIP, lt), Vector2(X_LIP, lt - 0.05), Vector2(XW, wt - 0.05)])
	for e in [[D_AWN_N, D_AWN_N + ck], [D_AWN_F - ck, D_AWN_F]]:
		# only the outer end faces and the cheek's inner face are built: slope and fascia above
		var outer: float = e[0] if e[0] < D_AWN_N + 0.01 else e[1]
		var inner: float = e[1] if e[0] < D_AWN_N + 0.01 else e[0]
		var n_out := Vector3(0, 0, 1) if outer < inner else Vector3(0, 0, -1)
		var pts_tri := PackedVector3Array()
		var pts_band := PackedVector3Array()
		var pts_in := PackedVector3Array()
		for p2 in tri:
			pts_tri.append(b.Wd(p2.x, p2.y, outer))
			pts_in.append(b.Wd(p2.x, p2.y, inner))
		for p2 in band:
			pts_band.append(b.Wd(p2.x, p2.y, outer))
		b.poly(pts_tri, flat("#0e151b") if n_out.z > 0.0 else flat("#1d272c"), n_out)
		b.poly(pts_band, flat("#262e32"), n_out)
		b.poly(pts_in, flat("#1a1c1d"), -n_out)
		# the cheek's underside
		b.quad(b.Wd(XW, lt - AWN_T, outer), b.Wd(X_LIP, lt - AWN_T, outer), b.Wd(X_LIP, lt - AWN_T, inner), b.Wd(XW, lt - AWN_T, inner), flat("#1a1c1d"), Vector3.DOWN)


## Upper hood: a plate 0.15 m proud of the wall with a rounded far corner, level.
## Outline traced on the concept (top u 1270 .. 1395.5, bottom u 1217.5 .. 1395.5).
func _hood() -> void:
	var arc := [
		Vector2(1217.5, 453.2), Vector2(1218.0, 450.3), Vector2(1220.0, 447.5), Vector2(1222.0, 445.0), Vector2(1224.0, 441.8),
		Vector2(1226.0, 439.4), Vector2(1228.0, 437.1), Vector2(1230.0, 434.7), Vector2(1232.0, 432.4),
		Vector2(1236.0, 429.1), Vector2(1240.0, 425.8), Vector2(1244.0, 423.3), Vector2(1248.0, 420.9),
		Vector2(1252.0, 418.8), Vector2(1256.0, 416.8), Vector2(1260.0, 415.2), Vector2(1264.0, 413.8),
		Vector2(1270.0, 412.8),
	]
	var d_n: float = dx(1395.5, X_HOOD)
	var y_a: float = yv(453.2, dx(1217.5, X_HOOD))
	var y_b: float = yv(412.8, dx(1270.0, X_HOOD))
	var prof := PackedVector2Array([Vector2(d_n, Y_HOOD_TOP), Vector2(d_n, Y_HOOD_BOT)])
	for qq in arc:
		var d: float = dx(qq.x, X_HOOD)
		prof.append(Vector2(d, lerpf(Y_HOOD_BOT, Y_HOOD_TOP, clampf((yv(qq.y, d) - y_a) / (y_b - y_a), 0.0, 1.0))))
	var shade := func(p: Vector3, n: Vector3) -> Color:
		if n.x < -0.5:
			return b.unfog(Color("#27343a"), p)
		if n.z > 0.5:
			return b.unfog(Color("#1d272c").lerp(Color("#11181d"), clampf((Y_HOOD_TOP - p.y) / (Y_HOOD_TOP - Y_HOOD_BOT), 0.0, 1.0)), p)
		if n.y < -0.5:
			return b.unfog(Color("#11181d"), p)
		return b.unfog(Color("#1d272c"), p)
	b.prism_x(prof, X_HOOD, XW + 0.02, shade)


# =====================================================================================
# gooseneck wall lamp (left of the shop), traced at 10x: wall plate u 1184.5 .. 1191 /
# v 458.5 .. 472.5, arm arc peaking at (1175,450), neck u 1165.5 .. 1169 / v 457 .. 464.5,
# flat dark dome u 1155 .. 1180 / v 464.5 .. 473, glowing lens u 1154.5 .. 1180.5 / v 472 .. 478.5
# =====================================================================================

func _wall_lamp() -> void:
	var d: float = D_LAMP
	# wall plate
	var p0: Vector3 = b.P(1184.6, 472.5, d)
	var p1: Vector3 = b.P(1191.0, 458.5, d)
	b.box_d(p0.x - 0.06, X_FRONT + 0.03, p0.y, p1.y, d - 0.1, d + 0.1, flat("#151a1e"))
	# gooseneck arm (tube in the vertical plane d = D_LAMP)
	var arc := [Vector2(1186.4, 460.5), Vector2(1186.0, 457.5), Vector2(1184.6, 454.2), Vector2(1182.2, 451.6),
		Vector2(1178.6, 450.2), Vector2(1175.0, 450.0), Vector2(1172.0, 450.9), Vector2(1169.6, 453.4), Vector2(1168.2, 457.5)]
	var w: float = b.m_at(1.7, d)
	for i in range(arc.size() - 1):
		b.beam(b.P(arc[i].x, arc[i].y, d), b.P(arc[i + 1].x, arc[i + 1].y, d), w, w, flat("#1a1f24"))
	# neck
	var n0: Vector3 = b.P(1165.6, 465.0, d)
	var n1: Vector3 = b.P(1169.2, 457.0, d)
	b.box_d(n0.x, n1.x, n0.y, n1.y, d - 0.06, d + 0.06, flat("#171b21"))
	# shade: flat dark dome (upper half ellipsoid), closed underneath
	var x_l: float = (1167.5 - 530.0) * d / 1000.0
	var cs: Vector3 = b.P(1167.5, 473.0, d)
	var hs: float = b.m_at(8.5, d)
	var rs: float = circle_r(12.6, x_l, d)
	ellipsoid(cs, Vector3(rs, hs, rs), 6, 32, func(p: Vector3, _n: Vector3) -> Color:
		var t: float = clampf((p.y - cs.y) / hs, 0.0, 1.0)
		return b.unfog(ramp(t, [[0.0, "#190e04"], [0.18, "#151519"], [0.4, "#171c24"], [1.0, "#1d2026"]]), p), 0.0, 90.0)
	disc(cs, rs, rs, Vector3.DOWN, flat("#190e04"), 32)
	# glowing lens under the dome: a bowl (lower half ellipsoid), widest and brightest right under
	# the dome's rim (v 473.5, u 1155.5 .. 1179), tapering to its tip at v 477.5
	var cg: Vector3 = cs
	var hg: float = b.m_at(4.6, d)
	var rg: float = circle_r(12.2, x_l, d)
	ellipsoid(cg, Vector3(rg, hg, rg), 6, 36, func(p: Vector3, _n: Vector3) -> Color:
		var t: float = clampf((cg.y - p.y) / hg, 0.0, 1.0)
		return b.unfog(ramp(t, [[0.0, "#e9d6b2"], [0.3, "#efd6a8"], [0.6, "#e6c896"], [0.85, "#b39a70"], [1.0, "#8c7552"]]), p), -90.0, 0.0)


# =====================================================================================
# painted light
# =====================================================================================

## Warm wash of the gooseneck lamp on right_upper's walkway-wall fins (u 1095 .. 1185, from the
## shade v 476 down to the floor). Alpha-blended paint in front of the fins (x 22.86): the concept
## lights the fins unevenly (the dark stripe u 1132.5 .. 1140.5 stays dark, the fin under the lamp
## u 1167.5 .. 1185 is brightest), which plain additive light cannot reproduce. Table: per zone
## [u0, u1, sample columns, rows [v, colors at the columns]]; row v = -1 is the floor line.
const WASH := [
	[1095.0, 1114.5, [1098.0, 1106.0, 1112.0],
		[[476.0, ["172123", "182126", "192126"]], [488.0, ["192325", "192325", "1a2224"]], [500.0, ["1b2326", "1a2225", "1a2224"]], [512.0, ["1b2325", "1d2225", "1e2425"]], [524.0, ["1d2527", "1e2326", "1e2324"]], [538.0, ["212629", "212528", "232524"]], [546.0, ["252b2b", "242827", "262728"]], [554.0, ["262a29", "292927", "292927"]], [562.0, ["2c2c22", "292d2a", "2b2a25"]], [-1.0, ["2f2f2a", "322e2b", "3c332c"]]]],
	[1114.5, 1132.5, [1116.5, 1123.5, 1130.5],
		[[476.0, ["313a3b", "343a3a", "353b3b"]], [500.0, ["33383a", "343a38", "353b39"]], [512.0, ["353a3a", "383a37", "373a39"]], [524.0, ["363a3a", "393b36", "3a3c39"]], [538.0, ["3b3c37", "3c3d37", "3d3c37"]], [546.0, ["3b3c37", "413e39", "4d463a"]], [554.0, ["3f3f38", "4b433a", "554939"]], [562.0, ["444036", "54483b", "574a3d"]], [-1.0, ["52463e", "524636", "5a4b3b"]]]],
	[1132.5, 1140.5, [1134.5, 1138.5],
		[[476.0, ["191e21", "171f22"]], [488.0, ["1c2222", "1b2023"]], [500.0, ["1f2523", "1e2324"]], [512.0, ["222425", "1f2324"]], [524.0, ["252724", "272726"]], [530.0, ["282723", "2b2626"]], [538.0, ["2f2c27", "383029"]], [546.0, ["38312b", "3c3228"]], [554.0, ["3a3028", "3c3228"]], [570.0, ["383025", "3b3128"]], [-1.0, ["463325", "413023"]]]],
	[1140.5, 1167.5, [1142.5, 1148.5, 1154.5, 1160.5, 1165.5],
		[[476.0, ["373d3d", "383d38", "454441", "4d4336", "3e2e14"]], [480.0, ["353b3b", "3b3d38", "41403b", "443f39", "423a2f"]], [484.0, ["373b3c", "3b3d38", "434039", "474139", "463c32"]], [488.0, ["3a3e3d", "3c3d38", "433f39", "494137", "514032"]], [492.0, ["3c3e3b", "3e3e39", "45423a", "4d4338", "5d4a37"]], [496.0, ["3b3d3a", "3f3f37", "47443b", "524839", "705438"]], [500.0, ["3b3d3a", "434138", "4a443a", "5a4b3a", "725638"]], [506.0, ["40413c", "474338", "524637", "715940", "735537"]], [512.0, ["43423c", "4c4439", "6a543d", "765b40", "745839"]], [518.0, ["47433d", "574a3a", "70563e", "795b42", "755a3b"]], [524.0, ["51483f", "644f3b", "70563e", "785a41", "755a39"]], [530.0, ["5c4e41", "63533d", "6f573f", "745a3f", "76583b"]], [538.0, ["5f4f40", "64513e", "6c563f", "725940", "73583c"]], [546.0, ["5b4e3d", "63513d", "6a543d", "705840", "73593e"]], [554.0, ["5b4e3d", "62503c", "69533c", "6e563e", "70563d"]], [562.0, ["5e4d3d", "62503c", "64523c", "6a543d", "6e563d"]], [570.0, ["5e4d3d", "62503c", "64523c", "6a543d", "6d553d"]], [-1.0, ["624c35", "6b4c34", "694f34", "6f5439", "735437"]]]],
	[1167.5, 1185.0, [1170.0, 1176.0, 1182.0],
		[[476.0, ["5e4123", "6c533d", "655143"]], [480.0, ["604d3a", "775235", "714c2f"]], [482.0, ["66513e", "9d724f", "9b6d4a"]], [484.0, ["6e523a", "a4744c", "a5744b"]], [488.0, ["986e47", "a97344", "ad7544"]], [492.0, ["a06f45", "a97445", "ae7646"]], [500.0, ["9c6f42", "a47244", "aa7445"]], [506.0, ["9b7045", "a27246", "a97547"]], [512.0, ["9a6e45", "9e6f44", "a17143"]], [518.0, ["956943", "986b42", "9c6d42"]], [524.0, ["926744", "946843", "986c43"]], [530.0, ["8c6642", "906640", "946a41"]], [538.0, ["83603f", "886441", "8d6540"]], [546.0, ["7e5f41", "846243", "876343"]], [554.0, ["765c3e", "7c5f41", "805f40"]], [562.0, ["74593e", "765b3e", "765b3d"]], [570.0, ["71573e", "72583d", "73593e"]], [578.0, ["70563f", "71563e", "73583d"]], [-1.0, ["75543b", "73553a", "74583a"]]]],
]


func _wall_wash() -> void:
	var xo: float = 22.86
	for z in WASH:
		var us: Array = [float(z[0])]
		us.append_array(z[2])
		us.append(float(z[1]))
		var rows: Array = z[3]
		for j in range(rows.size() - 1):
			for i in range(us.size() - 1):
				var pts := PackedVector3Array()
				var cols: Array = []
				for corner in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var u: float = us[corner[0]]
					var row: Array = rows[corner[1]]
					var v: float = float(row[0])
					var p: Vector3 = b.Wd(xo, 0.0, dx(u, xo)) if v < 0.0 else W(u, v, xo)
					# column 0 / last are the zone edges: they take the nearest sample's color
					var k: int = clampi(corner[0] - 1, 0, (row[1] as Array).size() - 1)
					var c: Color = b.unfog(Color("#" + String(row[1][k])), p)
					c.a = 1.0
					pts.append(p)
					cols.append(c)
				b.overlay_poly(pts, cols, 1.0, 1.0)


## Contact shadow where the lit walkway floor meets the walls (u 1095 .. 1399.6): the concept
## has a 2-3 px dark warm line there (u 1240: v 600 #412d22 / 601 #402416, u 1280: 610 #3c230d).
func _contact_shadow() -> void:
	var y: float = 0.004
	var d0: float = dx(1095.0, 22.6)
	var d1: float = dx(1399.6, 22.6)
	var n := 12
	var k := Color("#241000")
	var prof := [[22.6, 0.0], [22.85, 0.62], [23.0, 0.8]]
	for i in n:
		var da: float = lerpf(d0, d1, float(i) / n)
		var db: float = lerpf(d0, d1, float(i + 1) / n)
		for j in range(prof.size() - 1):
			var xa: float = prof[j][0]
			var xb: float = prof[j + 1][0]
			var pts := PackedVector3Array([b.Wd(xa, y, da), b.Wd(xa, y, db), b.Wd(xb, y, db), b.Wd(xb, y, da)])
			var cols: Array = []
			for q in [prof[j], prof[j], prof[j + 1], prof[j + 1]]:
				var c: Color = k
				c.a = q[1]
				cols.append(c)
			b.overlay_poly(pts, cols, 1.0, 1.0)


## The three lamp cones scene 1 used as engine lights (fitted there against the concept's floor
## pool): [position, aim, color, energy, range, cone angle (deg), distance attenuation, cone
## attenuation]. A = the gooseneck lamp's broad cone, C = its bright core, B = the spill from
## the shop window. Here they are only a formula for painted light (walkway.gd paints the floor
## pool from the same table).
const LAMPS := [
	[Vector3(21.6, 3.639, -34.458), Vector3(22.69, 0.0, -34.528), "#ffa645", 1.954, 9.45, 70.24, 0.817, 0.666],
	[Vector3(21.6, 3.639, -34.458), Vector3(19.238, 0.0, -31.166), "#ffa33e", 4.235, 11.09, 38.74, 0.961, 5.89],
	[Vector3(22.978, 2.876, -27.854), Vector3(16.716, 0.0, -31.021), "#ff9c00", 1.693, 20.5, 77.72, 1.36, 0.424],
]


## Light (linear RGB) the lamps put on a surface point p with normal n: the engine's spot
## formula (range and distance falloff, cone falloff, wrapped diffuse 0.25).
static func lamp_light(p: Vector3, n: Vector3) -> Color:
	var sum := Color(0, 0, 0)
	for l in LAMPS:
		var pos: Vector3 = l[0]
		var rel: Vector3 = pos - p
		var dist: float = maxf(rel.length(), 1e-4)
		var to_l: Vector3 = rel / dist
		var nd: float = pow(dist / float(l[4]), 4.0)
		var att: float = pow(maxf(1.0 - nd, 0.0), 2.0) * pow(dist, -float(l[6]))
		var axis: Vector3 = ((l[1] as Vector3) - pos).normalized()
		var cone: float = cos(deg_to_rad(float(l[5])))
		var scos: float = maxf((-to_l).dot(axis), cone)
		var rim: float = maxf(1e-4, (1.0 - scos) / (1.0 - cone))
		att *= 1.0 - pow(rim, 1.0 / float(l[7]))
		var w: float = clampf((n.dot(to_l) + 0.25) / 1.25, 0.0, 1.0)
		var c: Color = Color(String(l[2])).srgb_to_linear()
		var k: float = float(l[3]) * w * att
		sum += Color(c.r * k, c.g * k, c.b * k)
	return sum


## The lamps' spill on the right building's walkway wall outside the painted wash (north of it
## and above it): an additive sheet just in front of the wall, strength = what the wall took
## from the engine lights in scene 1 (receptivity 0.35).
func _wall_light() -> void:
	var x: float = 22.87
	var nrm := Vector3(-1, 0, 0)
	var cells: Array = []      # [pts, linear colors]
	var peak: float = 1e-6
	var step := 0.5
	var d: float = dx(1185.0, X_FRONT)
	while d < 50.0:
		var d2: float = minf(d + step, 50.0)
		var y: float = 0.0
		while y < 8.0:
			var y2: float = y + step
			# the wash overlay covers u 1095 .. 1185 from the floor up to concept row 476
			var mid_d: float = (d + d2) * 0.5
			if not (mid_d < dx(1095.0, 22.86) and (y + y2) * 0.5 < 5.2 - 36.0 * mid_d / 1000.0):
				var pts := PackedVector3Array([b.Wd(x, y, d), b.Wd(x, y, d2), b.Wd(x, y2, d2), b.Wd(x, y2, d)])
				var cols: Array = []
				for p in pts:
					var c: Color = lamp_light(p, nrm) * 0.35
					peak = maxf(peak, maxf(c.r, maxf(c.g, c.b)))
					cols.append(c)
				cells.append([pts, cols])
			y = y2
		d = d2
	if peak < 2e-4:
		return
	for cell in cells:
		var cols: Array = []
		for c in cell[1]:
			var s: Color = Color(c.r / peak, c.g / peak, c.b / peak).linear_to_srgb()
			s.a = 1.0
			cols.append(s)
		b.glow_poly(cell[0], cols, peak, 1.0)
