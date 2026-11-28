extends RefCounted
## WALKWAY (corner test): the main walkway as closed solids. Colors are the samples of
## regions/walkway.gd (scene 1); the shapes are one consistent structure:
##
##   * SLAB: top y = 0, 0.30 m thick, chasm edge one straight line x = X_EDGE (plan X_CANYON_E),
##     from the right-edge tower (d 14.5) north to plan D_PLAZA_F; it runs under the right
##     building's wall (x 22.9) and, north of d 54.4, under the junction podium (x 23.8).
##     Its edge face carries the light trim (0.13 m) of the painting.
##   * EDGE GIRDER: 1 m behind the slab edge, soffit y = -2.2, the whole length.
##   * PIERS P1, P2, P3: one family at one spacing (13.275 m). Each is a block under the slab
##     edge (4 m long, bottom y = -4.2), a haunch that steps 1.93 m inward and narrows to the
##     column (2.8 m x 1.15 m), and the column down into the deep fog; a cross girder ties each
##     pier to the bank wall. PJ is the corner pier under the bridge mouth (its painted profile).
##   * BANK WALL: the wall of the building below the deck, x = 22.9, down into the deep fog, with
##     the lit window strips of the painting set into it as real windows.
##   * RAILING: one height (1.05 m), posts every 2.15 m, from the tower to the bridge's near
##     railing (d 57.5); the bridge mouth stays open.
## The warm light of the shop on floor, railing and trim is painted (see shop.gd for the pool).

const Plan = preload("res://cornertest/plan.gd")

const X_EDGE := 14.8          # slab chasm edge (Plan.X_CANYON_E)
const X_BANK := 22.9          # bank wall below the deck = the right building's wall line
const X_SLAB_E := 23.2        # slab reaches 0.3 m under the right building's wall ...
const X_PLAZA_E := 24.1       # ... and under the junction podium (x 23.8) north of D_STEP
const D_STEP := 54.4
const D_S := 14.5             # south end: the north face of the right-edge tower
const D_N := 77.0             # north end (Plan.D_PLAZA_F; the junction laps 0.1 m under it)
const T_TRIM := 0.13          # light trim band on the slab edge
const T_SLAB := 0.30
const GIRDER_IN := 1.0        # girder face behind the slab edge
const GIRDER_W := 0.8
const Y_GIRDER := -2.2        # girder soffit

# piers
const PIER_D := [46.63, 33.355, 20.08]     # centres of P1, P2, P3 (one spacing, 13.275 m)
const PIER_COL := ["#243137", "#293436", "#233036"]   # their lit faces as sampled in scene 1
const BLOCK_HL := 2.0         # half length of the block (along the walkway)
const COL_HL := 1.4           # half length of the column
const Y_BLOCK := -4.2         # block bottom = haunch top
const BLOCK_E := 2.6          # block's east face (m behind the slab edge)
const COL_W := 1.93           # column's canyon face (m behind the slab edge)
const COL_E := 3.08           # column's east face
## haunch profile: [m below the block, fraction of the way from block to column]
const HAUNCH := [[0.0, 0.0], [0.45, 0.28], [1.3, 0.47], [2.3, 0.67], [3.3, 0.83], [4.3, 0.93], [5.3, 0.98], [6.5, 1.0]]
const DEEP_YS := [-12.0, -16.0, -20.0, -25.0, -30.0, -36.0, -44.0, -54.0, -70.0, -100.0, -150.0, -250.0, -400.0, -600.0]

# railing
const RAIL_X := 14.77         # posts are fascia mounted, just outside the trim
const RAIL_H := 1.05
const RAIL_MID := 0.44
const RAIL_D_N := 57.5        # corner post where the bridge's near railing arrives
const RAIL_BAYS := 20         # 2.15 m each

# colors sampled on the concept / scene 1 (final, after fog)
const C_FLOOR := "#3b3f42"
const C_PFRONT := "#141d22"   # south faces of piers and girder
const C_WALL := "#111a21"     # bank wall, deep shadow
const C_UNDER := "#0e151b"    # soffits
const C_BACK := "#10181e"     # north faces

var b


func build(builder) -> void:
	b = builder
	var prev_light: float = b.light
	b.light = 0.0
	build_slab()
	build_railing()
	build_girder()
	for i in PIER_D.size():
		build_pier(float(PIER_D[i]), String(PIER_COL[i]))
	build_pier_junction()
	build_bank()
	build_windows()
	_publish()
	b.light = prev_light


# =====================================================================================
# helpers
# =====================================================================================

static func ramp(t: float, stops: Array) -> Color:
	if t <= float(stops[0][0]):
		return Color(String(stops[0][1]))
	for i in range(1, stops.size()):
		if t <= float(stops[i][0]):
			var a: Array = stops[i - 1]
			var c: Array = stops[i]
			return Color(String(a[1])).lerp(Color(String(c[1])), (t - float(a[0])) / (float(c[0]) - float(a[0])))
	return Color(String(stops[stops.size() - 1][1]))


## shade: flat target color as seen from the scene 1 camera
func flat(col) -> Callable:
	var c: Color = Color(String(col)) if col is String else col
	return func(p: Vector3, _n: Vector3) -> Color: return b.unfog(c, p)


## shade of a block of the understructure: canyon faces `lit`, south faces C_PFRONT, soffits
## C_UNDER, everything else (north, east, tops) the dark tones
func mass(lit) -> Callable:
	var c: Color = Color(String(lit)) if lit is String else lit
	return func(p: Vector3, n: Vector3) -> Color:
		if n.x < -0.5:
			return b.unfog(c, p)
		if n.z > 0.5:
			return b.unfog(Color(C_PFRONT), p)
		if n.y < -0.5:
			return b.unfog(Color(C_UNDER), p)
		if n.z < -0.5:
			return b.unfog(Color(C_BACK), p)
		return b.unfog(Color(C_WALL), p)


static func _steps(a: float, c: float, cell: float) -> int:
	return maxi(1, int(ceil(absf(c - a) / maxf(cell, 0.01))))


## flat rectangle o + s * eu + t * ev (s, t in 0..1), tessellated so fog compensation holds
func patch(o: Vector3, eu: Vector3, ev: Vector3, n: Vector3, shade, cell: float = 4.0) -> void:
	var nu: int = _steps(0.0, eu.length(), cell)
	var nv: int = _steps(0.0, ev.length(), cell)
	for i in nu:
		for j in nv:
			var p00: Vector3 = o + eu * (float(i) / nu) + ev * (float(j) / nv)
			var p10: Vector3 = o + eu * (float(i + 1) / nu) + ev * (float(j) / nv)
			var p11: Vector3 = o + eu * (float(i + 1) / nu) + ev * (float(j + 1) / nv)
			var p01: Vector3 = o + eu * (float(i) / nu) + ev * (float(j + 1) / nv)
			b.quad(p00, p10, p11, p01, shade, n)


## closed axis-aligned box x0..x1, y0..y1, depth d0..d1 (all six faces, tessellated)
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, shade, cell: float = 4.0) -> void:
	var dx := Vector3(x1 - x0, 0, 0)
	var dy := Vector3(0, y1 - y0, 0)
	var dz := Vector3(0, 0, -(d1 - d0))
	var o: Vector3 = b.Wd(x0, y0, d0)
	patch(o, dz, dy, Vector3(-1, 0, 0), shade, cell)
	patch(o + dx, dz, dy, Vector3(1, 0, 0), shade, cell)
	patch(o, dx, dy, Vector3(0, 0, 1), shade, cell)
	patch(o + dz, dx, dy, Vector3(0, 0, -1), shade, cell)
	patch(o, dx, dz, Vector3(0, -1, 0), shade, cell)
	patch(o + dy, dx, dz, Vector3(0, 1, 0), shade, cell)


## the same box with its vertical faces cut at the given heights (a column into the fog)
func tower(x0: float, x1: float, d0: float, d1: float, ys: Array, shade, top: bool = true) -> void:
	for i in range(ys.size() - 1):
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		var capa := PackedVector3Array([b.Wd(x0, ya, d0), b.Wd(x1, ya, d0), b.Wd(x1, ya, d1), b.Wd(x0, ya, d1)])
		var capb := PackedVector3Array([b.Wd(x0, yb, d0), b.Wd(x1, yb, d0), b.Wd(x1, yb, d1), b.Wd(x0, yb, d1)])
		b.loft(capa, capb, shade, false)
	var yt: float = ys[0]
	var yl: float = ys[ys.size() - 1]
	if top:
		b.quad(b.Wd(x0, yt, d0), b.Wd(x1, yt, d0), b.Wd(x1, yt, d1), b.Wd(x0, yt, d1), shade, Vector3.UP)
	b.quad(b.Wd(x0, yl, d0), b.Wd(x1, yl, d0), b.Wd(x1, yl, d1), b.Wd(x0, yl, d1), shade, Vector3.DOWN)


# =====================================================================================
# slab: floor, trim, soffit
# =====================================================================================

## The trim's warm tint inside the lamp pool is painted: target color along the walkway
## (scene 1's TRIM_STOPS, moved from screen columns to depth).
const TRIM_STOPS := [[18.7, "#414a4e"], [19.7, "#474c4f"], [20.9, "#484a48"], [22.3, "#504f4e"], [23.9, "#545453"],
	[25.7, "#5d595a"], [27.8, "#605a56"], [30.4, "#625850"], [33.4, "#5d5955"], [37.1, "#52575a"], [41.7, "#50565a"],
	[47.6, "#4c5357"], [63.8, "#50575b"]]


func build_slab() -> void:
	# floor: one base color, the fog grades it with distance exactly as in scene 1
	var col: Color = b.unfog(C_FLOOR, b.Wd(19.0, 0.0, 40.0))
	var top := PackedVector3Array([
		b.Wd(X_EDGE, 0.0, D_S - 0.3), b.Wd(X_SLAB_E, 0.0, D_S - 0.3), b.Wd(X_SLAB_E, 0.0, D_STEP),
		b.Wd(X_PLAZA_E, 0.0, D_STEP), b.Wd(X_PLAZA_E, 0.0, D_N), b.Wd(X_EDGE, 0.0, D_N)])
	# The warm pool of the gooseneck lamp and the shop window is painted into the floor: per
	# vertex, the floor color plus the lamps' light (LAMPS), on a fine grid where they reach.
	var base: Color = col.srgb_to_linear()
	var lit := func(p: Vector3, _n: Vector3) -> Color:
		var l: Color = lamp_light(p, Vector3.UP)
		return Color(minf(base.r + l.r, 1.0), minf(base.g + l.g, 1.0), minf(base.b + l.b, 1.0)).linear_to_srgb()
	var d_pool := 50.0     # the lamps reach to d 48.4
	var cell := 0.25
	var nx: int = int(ceil((X_SLAB_E - X_EDGE) / cell))
	var nd: int = int(ceil((d_pool - (D_S - 0.3)) / cell))
	for i in nx:
		var xa: float = lerpf(X_EDGE, X_SLAB_E, float(i) / nx)
		var xb: float = lerpf(X_EDGE, X_SLAB_E, float(i + 1) / nx)
		for j in nd:
			var da: float = lerpf(D_S - 0.3, d_pool, float(j) / nd)
			var db: float = lerpf(D_S - 0.3, d_pool, float(j + 1) / nd)
			b.quad(b.Wd(xa, 0.0, da), b.Wd(xb, 0.0, da), b.Wd(xb, 0.0, db), b.Wd(xa, 0.0, db), lit, Vector3.UP)
	var rest := PackedVector3Array([
		b.Wd(X_EDGE, 0.0, d_pool), b.Wd(X_SLAB_E, 0.0, d_pool), b.Wd(X_SLAB_E, 0.0, D_STEP),
		b.Wd(X_PLAZA_E, 0.0, D_STEP), b.Wd(X_PLAZA_E, 0.0, D_N), b.Wd(X_EDGE, 0.0, D_N),
		# the left bridge's deck (same level) laps 0.2 m onto the slab at its mouth: leave that strip to it
		b.Wd(X_EDGE, 0.0, Plan.D_BRIDGE_F), b.Wd(X_EDGE + 0.2, 0.0, Plan.D_BRIDGE_F),
		b.Wd(X_EDGE + 0.2, 0.0, Plan.D_BRIDGE_N), b.Wd(X_EDGE, 0.0, Plan.D_BRIDGE_N)])
	b.poly(rest, {"all": col}, Vector3.UP)
	# ... the slab itself is closed there 1 cm lower (under the bridge's deck)
	var xn: float = X_EDGE + 0.2
	var dn0: float = Plan.D_BRIDGE_N
	var dn1: float = Plan.D_BRIDGE_F
	var lip := {"all": col}
	b.quad(b.Wd(X_EDGE, -0.01, dn0), b.Wd(xn, -0.01, dn0), b.Wd(xn, -0.01, dn1), b.Wd(X_EDGE, -0.01, dn1), lip, Vector3.UP)
	b.quad(b.Wd(xn, -0.01, dn0), b.Wd(xn, -0.01, dn1), b.Wd(xn, 0.0, dn1), b.Wd(xn, 0.0, dn0), lip, Vector3(-1, 0, 0))
	b.quad(b.Wd(X_EDGE, -0.01, dn0), b.Wd(xn, -0.01, dn0), b.Wd(xn, 0.0, dn0), b.Wd(X_EDGE, 0.0, dn0), lip, Vector3(0, 0, -1))
	b.quad(b.Wd(X_EDGE, -0.01, dn1), b.Wd(xn, -0.01, dn1), b.Wd(xn, 0.0, dn1), b.Wd(X_EDGE, 0.0, dn1), lip, Vector3(0, 0, 1))
	b.quad(b.Wd(X_EDGE, -0.01, dn0), b.Wd(X_EDGE, -0.01, dn1), b.Wd(X_EDGE, 0.0, dn1), b.Wd(X_EDGE, 0.0, dn0), lip, Vector3(1, 0, 0))
	var bot := PackedVector3Array()
	for p in top:
		bot.append(p + Vector3(0, -T_SLAB, 0))
	b.poly(bot, flat(C_UNDER), Vector3.DOWN)
	# edge face toward the canyon: light trim band, the rest in the girder's tone
	var trim := func(p: Vector3, _n: Vector3) -> Color: return b.unfog(ramp(b.depth(p), TRIM_STOPS), p)
	var o: Vector3 = b.Wd(X_EDGE, -T_TRIM, D_S - 0.3)
	var run := Vector3(0, 0, -(D_N - D_S + 0.3))
	patch(o, run, Vector3(0, T_TRIM, 0), Vector3(-1, 0, 0), trim, 1.0)
	patch(o + Vector3(0, T_TRIM - T_SLAB, 0), run, Vector3(0, T_SLAB - T_TRIM, 0), Vector3(-1, 0, 0), _girder_shade(), 2.0)
	# the other edge faces (inside the neighbours' solids, or at the seams): dark
	var dark: Callable = flat(C_BACK)
	for i in top.size():
		var a: Vector3 = top[i]
		var c: Vector3 = top[(i + 1) % top.size()]
		if absf(a.x - X_EDGE) < 0.001 and absf(c.x - X_EDGE) < 0.001:
			continue
		var n := Vector3(-(c.z - a.z), 0.0, c.x - a.x).normalized()   # outward: `top` runs counter-clockwise in plan
		b.quad(a, c, c + Vector3(0, -T_SLAB, 0), a + Vector3(0, -T_SLAB, 0), dark, n)


## The three lamp cones scene 1 used as engine lights (fitted there against the concept's floor
## pool): [position, aim, color, energy, range, cone angle (deg), distance attenuation, cone
## attenuation]. A = the gooseneck lamp's broad cone, C = its bright core, B = the spill from
## the shop window. Here they are only a formula for the painted floor pool (shop.gd holds the same
## table for the wall).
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



# =====================================================================================
# railing: one height, one spacing
# =====================================================================================

## The railing is dark gray away from the shop and a dark red-brown inside the lamp pool
## (scene 1's RAIL_STOPS / POST_STOPS, moved from screen columns to depth).
const RAIL_STOPS := [[19.7, "#131213"], [20.9, "#120d09"], [22.3, "#1a100c"], [23.9, "#1c0700"], [28.8, "#1a0500"],
	[30.9, "#140400"], [33.4, "#100e0c"], [36.3, "#1b1f22"]]
const POST_STOPS := [[18.9, "#13181b"], [20.35, "#18161b"], [21.9, "#18191b"], [23.7, "#15100d"], [25.6, "#1d1614"],
	[27.7, "#1f140e"], [32.2, "#1b1310"], [36.3, "#101316"], [60.0, "#0e1114"]]


func build_railing() -> void:
	var rail := func(p: Vector3, _n: Vector3) -> Color: return b.unfog(ramp(b.depth(p), RAIL_STOPS), p)
	var post := func(p: Vector3, _n: Vector3) -> Color: return b.unfog(ramp(b.depth(p), POST_STOPS), p)
	var bay: float = (RAIL_D_N - D_S) / RAIL_BAYS
	# corner newel where the left bridge's near railing (1.23 m high) arrives
	box(RAIL_X - 0.07, RAIL_X + 0.07, -0.6 * T_TRIM, 1.3, RAIL_D_N - 0.07, RAIL_D_N + 0.07, post, 1.0)
	for k in range(1, RAIL_BAYS):
		var d: float = RAIL_D_N - bay * k
		# posts hang down over the trim, like the painted ones
		box(RAIL_X - 0.03, RAIL_X + 0.03, -0.6 * T_TRIM, RAIL_H, d - 0.03, d + 0.03, post, 1.0)
	for k in RAIL_BAYS:
		var d0: float = RAIL_D_N - bay * k
		var d1: float = RAIL_D_N - bay * (k + 1) - (0.3 if k == RAIL_BAYS - 1 else 0.0)
		box(RAIL_X - 0.035, RAIL_X + 0.035, RAIL_H - 0.05, RAIL_H, d1, d0, rail, 1.1)
		box(RAIL_X - 0.02, RAIL_X + 0.02, RAIL_MID - 0.015, RAIL_MID + 0.015, d1, d0, rail, 1.1)


# =====================================================================================
# understructure
# =====================================================================================

func _girder_shade() -> Callable:
	return mass_fn(func(p: Vector3) -> Color:
		return Color("#1f2a2e").lerp(Color("#212c32"), clampf((b.depth(p) - 21.0) / 34.0, 0.0, 1.0)))


## like mass(), with the lit color given by a function of the point
func mass_fn(lit: Callable) -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		if n.x < -0.5:
			return b.unfog(lit.call(p), p)
		if n.z > 0.5:
			return b.unfog(Color(C_PFRONT), p)
		if n.y < -0.5:
			return b.unfog(Color(C_UNDER), p)
		if n.z < -0.5:
			return b.unfog(Color(C_BACK), p)
		return b.unfog(Color(C_WALL), p)


func build_girder() -> void:
	var x0: float = X_EDGE + GIRDER_IN
	box(x0, x0 + GIRDER_W, Y_GIRDER, -T_SLAB + 0.02, D_S - 0.3, D_N, _girder_shade(), 2.0)


## One pier: block, haunch, column, and the cross girder back to the bank wall.
func build_pier(dc: float, lit_hex: String) -> void:
	var lit := Color(lit_hex)
	# the canyon face is painted darker on the haunch (it leans over) and at the full tone on
	# the column: scene 1's ramps #182329 .. #243137, here by height
	var dark := Color("#18242a")
	var mid := Color("#202d35")
	var shade := func(p: Vector3, n: Vector3) -> Color:
		if n.x < -0.3:
			var c: Color = lit
			if p.y < Y_BLOCK + 0.001:
				var t: float = clampf((Y_BLOCK - p.y) / 10.3, 0.0, 1.0)
				c = dark.lerp(mid, t / 0.45) if t < 0.45 else mid.lerp(lit, (t - 0.45) / 0.55)
			return b.unfog(c, p)
		if n.z > 0.5:
			return b.unfog(Color(C_PFRONT), p)
		if n.z < -0.5:
			return b.unfog(Color(C_BACK), p)
		if n.y < -0.5:
			return b.unfog(Color(C_UNDER), p)
		return b.unfog(Color(C_WALL), p)
	# block
	var xw: float = X_EDGE + 0.02
	box(xw, X_EDGE + BLOCK_E, Y_BLOCK, -T_SLAB + 0.02, dc - BLOCK_HL, dc + BLOCK_HL, shade, 2.0)
	# haunch + column: horizontal slices, each a rectangle in plan
	var levels: Array = []     # [y, x west, x east, half length]
	for h in HAUNCH:
		var f: float = h[1]
		levels.append([Y_BLOCK - float(h[0]), lerpf(xw, X_EDGE + COL_W, f), lerpf(X_EDGE + BLOCK_E, X_EDGE + COL_E, f), lerpf(BLOCK_HL, COL_HL, f)])
	for y in DEEP_YS:
		levels.append([float(y), X_EDGE + COL_W, X_EDGE + COL_E, COL_HL])
	var prev := PackedVector3Array()
	for l in levels:
		var y: float = l[0]
		var cap := PackedVector3Array([
			b.Wd(float(l[1]), y, dc - float(l[3])), b.Wd(float(l[2]), y, dc - float(l[3])),
			b.Wd(float(l[2]), y, dc + float(l[3])), b.Wd(float(l[1]), y, dc + float(l[3]))])
		if not prev.is_empty():
			b.loft(prev, cap, shade, false)
		prev = cap
	b.poly(prev, shade, Vector3.DOWN)
	# cross girder from the pier to the bank wall, under the slab
	box(X_EDGE + BLOCK_E - 0.05, X_BANK + 0.2, -1.5, -T_SLAB + 0.02, dc - 0.6, dc + 0.6, mass(C_WALL), 2.0)


## PJ, the corner pier under the bridge mouth: its painted front (south) profile, 3 m deep,
## cut back under the girder on the walkway side. It stands against the east face of the left
## bridge's own end pier (x .. 15.0, left_bridge.gd) and reaches 0.4 m into it.
func build_pier_junction() -> void:
	var d0 := 58.6
	var d1 := 61.6
	var prof := PackedVector2Array([
		Vector2(14.6, -T_SLAB + 0.02), Vector2(15.18, -T_SLAB + 0.02), Vector2(15.18, -3.0), Vector2(15.65, -4.18),
		Vector2(15.88, -5.11), Vector2(16.11, -6.05), Vector2(16.23, -6.81), Vector2(16.23, -600.0), Vector2(14.6, -600.0)])
	# south face #152026 .. #1b282e downward (scene 1), canyon face a tone lighter
	var shade := func(p: Vector3, n: Vector3) -> Color:
		var t: float = clampf((-6.0 - p.y) / 12.0, 0.0, 1.0)
		if n.z > 0.5:
			return b.unfog(Color("#152026").lerp(Color("#1b282e"), t), p)
		if n.x < -0.3:
			return b.unfog(Color("#1d2a30").lerp(Color("#222f35"), t), p)
		if n.z < -0.5:
			return b.unfog(Color(C_BACK), p)
		if n.y < -0.5:
			return b.unfog(Color(C_UNDER), p)
		return b.unfog(Color(C_WALL), p)
	var ys: Array = [0.0, -1.5, -3.0, -5.0, -7.0, -9.0]
	ys.append_array(DEEP_YS)
	for i in range(ys.size() - 1):
		var band := PackedVector2Array([Vector2(-100, float(ys[i + 1])), Vector2(100, float(ys[i + 1])), Vector2(100, float(ys[i])), Vector2(-100, float(ys[i]))])
		for pc in Geometry2D.intersect_polygons(prof, band):
			if pc.size() >= 3:
				b.prism_z(pc, d0, d1, shade)


## The bank: the wall of the building below the deck (canyon face x = X_BANK), a closed mass
## under the right building from the tower to the plaza's north end, down into the deep fog.
func build_bank() -> void:
	var ys: Array = [-T_SLAB + 0.02, -2.0, -4.0, -7.0, -10.0, -14.0, -18.0, -23.0, -28.0, -34.0, -40.0, -50.0, -60.0, -75.0, -90.0,
		-110.0, -140.0, -200.0, -300.0, -450.0, -600.0]
	var ds: Array = [D_S - 0.3, 17.0, 20.0, 24.0, 28.0, 32.0, 36.0, 41.0, 46.0, 52.0, 58.0, 64.0, 70.0, D_N]
	# canyon face: the painted shadow is #111a21, a touch darker under the shop (#10171d)
	var west := func(p: Vector3, _n: Vector3) -> Color:
		var t: float = clampf((34.0 - b.depth(p)) / 8.0, 0.0, 1.0)
		return b.unfog(Color(C_WALL).lerp(Color("#10171d"), t), p)
	for i in range(ds.size() - 1):
		for j in range(ys.size() - 1):
			b.quad(b.Wd(X_BANK, ys[j], ds[i]), b.Wd(X_BANK, ys[j], ds[i + 1]), b.Wd(X_BANK, ys[j + 1], ds[i + 1]),
				b.Wd(X_BANK, ys[j + 1], ds[i]), west, Vector3(-1, 0, 0))
	# the rest of the mass: north and south ends, the back, top and bottom
	var xe: float = X_BANK + 4.6
	var yt: float = ys[0]
	var yl: float = ys[ys.size() - 1]
	var dark: Callable = flat(C_BACK)
	for j in range(ys.size() - 1):
		var ya: float = ys[j]
		var yb: float = ys[j + 1]
		b.quad(b.Wd(X_BANK, ya, D_N), b.Wd(xe, ya, D_N), b.Wd(xe, yb, D_N), b.Wd(X_BANK, yb, D_N), dark, Vector3(0, 0, -1))
		b.quad(b.Wd(X_BANK, ya, D_S - 0.3), b.Wd(xe, ya, D_S - 0.3), b.Wd(xe, yb, D_S - 0.3), b.Wd(X_BANK, yb, D_S - 0.3), flat(C_PFRONT), Vector3(0, 0, 1))
		for i in range(ds.size() - 1):
			b.quad(b.Wd(xe, ya, ds[i]), b.Wd(xe, ya, ds[i + 1]), b.Wd(xe, yb, ds[i + 1]), b.Wd(xe, yb, ds[i]), dark, Vector3(1, 0, 0))
	b.quad(b.Wd(X_BANK, yt, D_S - 0.3), b.Wd(xe, yt, D_S - 0.3), b.Wd(xe, yt, D_N), b.Wd(X_BANK, yt, D_N), dark, Vector3.UP)
	b.quad(b.Wd(X_BANK, yl, D_S - 0.3), b.Wd(xe, yl, D_S - 0.3), b.Wd(xe, yl, D_N), b.Wd(X_BANK, yl, D_N), dark, Vector3.DOWN)


# =====================================================================================
# lit windows in the bank wall (the building's lower floors)
# =====================================================================================

## Tall window strips, 1.0 .. 1.2 m wide, set into the wall plane. Each: depth of the far and
## near jamb, frame color, panes [y top, y bottom, color top, color bottom] (scene 1's samples).
const WINDOWS := [
	# bright strip under the plaza, an upper and a lower window
	[70.8, 69.6, "#24160c", [[-17.9, -19.1, "#925b3a", "#a36b45"], [-19.35, -20.55, "#a8703f", "#c3834b"]]],
	[70.8, 69.6, "#24160c", [[-23.65, -24.75, "#795532", "#885636"], [-25.0, -26.1, "#a9703f", "#c57d45"],
		[-26.5, -28.6, "#8a5a3b", "#8f5c39"], [-29.0, -31.1, "#8e6343", "#c3834f"]]],
	# its dim neighbour
	[73.8, 72.6, "#29221e", [[-18.3, -21.05, "#4f3f37", "#53403a"]]],
	[73.8, 72.6, "#29221e", [[-24.2, -29.4, "#57443b", "#5a463c"], [-29.65, -32.1, "#7a5a44", "#94694b"]]],
	# the window under the walkway, in the bay between P2 and P3
	[38.3, 37.7, "#2e1f14", [[-11.6, -12.35, "#865733", "#8d5c39"], [-12.4, -13.15, "#c7834a", "#d1894b"], [-13.3, -14.8, "#b07a4c", "#b97846"]]],
	# the same floors further down the wall (below the scene 1 frame; seen from the canyon)
	[26.6, 25.6, "#29221e", [[-24.2, -26.3, "#57443b", "#5a463c"], [-26.55, -28.6, "#4f3f37", "#53403a"]]],
	[53.6, 52.4, "#24160c", [[-36.0, -37.1, "#795532", "#885636"], [-37.35, -38.45, "#8a5a3b", "#8f5c39"], [-38.85, -40.9, "#8e6343", "#a8703f"]]],
	[38.5, 37.5, "#29221e", [[-44.0, -46.1, "#4f3f37", "#53403a"], [-46.35, -48.4, "#57443b", "#5a463c"]]],
	[64.8, 63.6, "#29221e", [[-52.0, -54.75, "#4f3f37", "#53403a"]]],
]


func build_windows() -> void:
	for w in WINDOWS:
		var df: float = w[0]
		var dn: float = w[1]
		var panes: Array = w[3]
		var y_top: float = float(panes[0][0]) + 0.1
		var y_bot: float = float(panes[panes.size() - 1][1]) - 0.1
		# frame: a flat architrave 4 cm proud of the wall
		box(X_BANK - 0.04, X_BANK + 0.02, y_bot, y_top, dn - 0.12, df + 0.12, {"all": Color(String(w[2])), "fog": 0.0}, 50.0)
		for pn in panes:
			_pane(X_BANK - 0.06, df, dn, float(pn[0]), float(pn[1]), String(pn[2]), String(pn[3]))


## one pane on the wall plane; vertical color ramp via the window shader
## (bottom = glass * (1 + k), top = glass * (1 - k), in linear light)
func _pane(x: float, df: float, dn: float, y_top: float, y_bot: float, c_top: String, c_bot: String) -> void:
	var ct: Color = Color(c_top).srgb_to_linear()
	var cb: Color = Color(c_bot).srgb_to_linear()
	var lt: float = ct.get_luminance()
	var lb: float = cb.get_luminance()
	var k: float = (lb - lt) / maxf(lb + lt, 1e-4)
	var g := Color((ct.r + cb.r) * 0.5, (ct.g + cb.g) * 0.5, (ct.b + cb.b) * 0.5).linear_to_srgb()
	b.window(b.Wd(x, y_bot, df), b.Wd(x, y_bot, dn), b.Wd(x, y_top, dn), b.Wd(x, y_top, df),
		{"color": g, "cols": 1, "rows": 1, "bottom_boost": k, "top_dim": k, "fog": 0.0, "frame": 0.0})


# =====================================================================================
# anchors for other systems (nav colliders, people, lights)
# =====================================================================================

func _publish() -> void:
	b.anchor("walkway_floor_y", 0.0)
	# floor chasm edge (world points, y = 0) from the near end to the junction
	b.anchor("walkway_edge", PackedVector3Array([b.Wd(X_EDGE, 0.0, D_S), b.Wd(X_EDGE, 0.0, 64.0)]))
	# that edge as a line v = x * u + y in the scene 1 frame
	b.anchor("walkway_fe_line", Vector2(5.2 / X_EDGE, 440.0 - 530.0 * 5.2 / X_EDGE))
	b.anchor("walkway_d_back", Plan.D_PLAZA_F)
	var bases := PackedVector3Array()
	var tops := PackedVector3Array()
	var bay: float = (RAIL_D_N - D_S) / RAIL_BAYS
	for k in RAIL_BAYS:
		bases.append(b.Wd(RAIL_X, 0.0, RAIL_D_N - bay * k))
		tops.append(b.Wd(RAIL_X, RAIL_H, RAIL_D_N - bay * k))
	# for the colliders (nav): the slab is straight now. Railing line from the right-edge tower to
	# the corner newel at the bridge's near railing; the bridge mouth (d 57.5 .. 62.55) is open.
	b.anchor("walkway_straight", {"x_edge": X_EDGE, "x_rail": RAIL_X, "rail_d_south": D_S, "rail_d_north": RAIL_D_N,
		"rail_h": RAIL_H, "d_south": D_S, "d_north": Plan.D_PLAZA_F, "x_wall": X_BANK})
	b.anchor("walkway_railing_posts", bases)  # post feet, far (bridge corner) -> near
	b.anchor("walkway_railing_top", tops)     # top rail at each post
