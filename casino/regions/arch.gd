extends RefCounted
## ARCH: everything between columns u 700 and 1400 of the concept, above the floor.
##   * the great arch wall at d 63.5 (K.D_ARCH): two massive piers, the arch (traced from the
##     concept: a slightly flattened arch, each half its own superellipse quarter), a lighter
##     proud arch band that runs down both jambs and turns amber toward the plinths (the two
##     tall light strips), real wall thickness with a darker inner face
##   * pilasters, plinths, the amber window strips high on the right
##   * the far zone seen THROUGH the arch, flat layers in real depth:
##       d 143.5  the far wall: tall pointed windows onto the city (regions/outside.gd), a
##                balcony under each, lower openings, two pilaster clusters with an amber slit
##       d 165    the back wall of the central recess (lighter: haze)
##     the far wall runs on to the right (x 52) with the same bays, because the camera later
##     looks through the arch from the left front
##   * the recess's own colors turn into a warm grey-brown haze behind the chandelier (baked
##     into the surfaces: back wall, side faces, clusters, floor), cool slate toward the sides
## Colors are final, sampled from the concept. Notes: casino/notes/arch.md.

const K = preload("res://casino/regions/kit.gd")

# ---- the arch wall ----
const D := 63.5             ## K.D_ARCH: the wall's front face
const DF := 63.38           ## front of the proud arch band
const T := 1.6              ## wall thickness
const Y_TOP := 32.0
const X_L := -9.26          ## column 689: the left owner's closing pier (d 63.7) covers the seam
const X_R := 9.2            ## 1 m past u 1400
const SEG := 28             ## segments per arch quarter

## The arch edges in concept px: crown column UC, apex row "va", and per side
## [jamb column, spring row, superellipse exponent] (least-squares fit, residual < 1.6 px).
const UC := 1072.0
const OUT := {"va": -41.9, "L": [792.0, 168.6, 1.84], "R": [1351.0, 178.6, 2.58]}
const INN := {"va": -3.3, "L": [820.0, 188.7, 1.92], "R": [1329.5, 227.0, 2.77]}
const PLINTH_V := [508.0, 506.0]     ## rows where the jamb bands stand on their plinths (L, R)

## the band's color down the jambs (row -> color): cool stone that turns into the amber strip
const JAMB := [[170.0, "#252a2e"], [190.0, "#20272d"], [230.0, "#22292d"], [270.0, "#262a2e"],
	[290.0, "#292c2f"], [310.0, "#2f2f2f"], [330.0, "#333131"], [350.0, "#373331"], [370.0, "#3b3531"],
	[390.0, "#423832"], [400.0, "#493a32"], [408.0, "#513d32"], [416.0, "#564032"], [424.0, "#5e4332"],
	[432.0, "#664633"], [440.0, "#724b34"], [448.0, "#7b4f34"], [456.0, "#895635"], [464.0, "#955b36"],
	[472.0, "#a46338"], [480.0, "#b46c3a"], [488.0, "#c4753c"], [496.0, "#d58140"], [504.0, "#e08a42"],
	[508.0, "#e48d44"]]

# ---- the far zone ----
const D_W := 143.5          ## the far wall
const D_BAL := 141.0        ## front edge of the balconies
const D_B := 165.0          ## back wall of the central recess
## left end: it closes against the left bay's glazed side wall (left_wall.gd GX = -20.6, solid
## from d 140.9 to 150) and must not pass it: beyond x -20.95 it would show in that window
const FAR_X0 := -20.9
const FLOOR_X0 := -22.0     ## the far floor runs on under that side wall
const FAR_X1 := 52.0
const Y_FAR := 34.0
const NICHE := 1.2          ## depth of the lower openings
const Y_FLOOR := 0.006      ## the far floor lies just above floor.gd's slab (0) and inlay (0.004), under the gloss (0.008)

## far wall, final color by height (m): dark under the vault, lighter in the floor haze
const FAR_RAMP := [[0.0, "#263036"], [1.44, "#212c32"], [3.65, "#1c282f"], [5.86, "#1a262e"],
	[9.2, "#19242c"], [13.6, "#17222a"], [18.0, "#152028"], [22.4, "#141e26"], [28.0, "#111920"]]
## back wall of the recess (deeper: lighter)
const BACK_RAMP := [[0.0, "#2f353a"], [1.2, "#2c3236"], [3.73, "#282f33"], [6.27, "#242c32"],
	[10.08, "#1f292f"], [15.16, "#1d262c"], [20.23, "#192229"], [25.31, "#141e25"], [30.39, "#131b22"]]
## the pilaster clusters beside the recess (they catch a little warm light at mid height)
const CLUSTER_RAMP := [[0.0, "#2c3338"], [1.45, "#283035"], [3.65, "#283035"], [5.85, "#2c3235"],
	[7.51, "#2f3233"], [9.16, "#363433"], [11.36, "#2f3234"], [13.56, "#272e32"], [15.77, "#222a30"],
	[17.97, "#1d272e"], [20.17, "#19232b"], [22.38, "#151f26"], [26.8, "#131b22"]]
const NICHE_RAMP := [[0.0, "#2b3d47"], [2.0, "#283943"], [4.4, "#263741"]]

## The warm grey-brown haze behind the chandelier (concept #534237 around u 1068, v 440..500),
## baked into the recess's surfaces: strongest low on the hall's axis, gone toward the sides
## (WARM_SX, m) and upward (WARM_Y: height -> share). The cone of haze is centerpiece.gd's.
const WARM := Color("#534237")
const WARM_K := 0.9
const WARM_SX := 5.4
const WARM_Y := [[0.0, 1.0], [1.2, 0.95], [3.73, 0.8], [6.27, 0.38], [10.08, 0.1], [12.6, 0.0]]
const MULLION := "#17232b"
const GLASS_TINT := Color("#141f27")


func build(b) -> void:
	K.begin(b)
	# far to near (alpha overlays draw in this order)
	_far_floor(b)
	_back_wall(b)
	_far_wall(b)
	_balcony(b, K.xu(1253.0, D_BAL), 17.0, 6.65, 11.975, 15.065, "#343333", "#343333")
	_balcony(b, K.xu(847.0, D_BAL), K.xu(910.0, D_BAL), 5.76, -11.093, -9.713, "#3a3633", "#2f3234")
	for i in [1, 2, 3]:
		var xc: float = 13.52 + 9.0 * i
		_balcony(b, xc - 3.49, xc + 3.48, 6.65, xc - 1.545, xc + 1.545, "#343333", "#343333")
	_wall(b)
	_band(b)
	_pilasters(b)
	_plinths(b)
	_strips(b)


# =====================================================================================
# small helpers
# =====================================================================================

static func _w(q: Vector2, d: float) -> Vector3:
	return Vector3(q.x, q.y, -d)


## frontal rect at depth d with a height ramp, split at the ramp's stops (exact gradient)
func _vrect(b, x0: float, x1: float, y0: float, y1: float, d: float, ramp: Array) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001:
		return
	var cuts: Array = [y0]
	for s in ramp:
		if float(s[0]) > y0 + 0.01 and float(s[0]) < y1 - 0.01:
			cuts.append(float(s[0]))
	cuts.append(y1)
	var sh := func(p: Vector3, _n: Vector3) -> Color: return K.ramp(p.y, ramp)
	for j in cuts.size() - 1:
		var ya: float = cuts[j]
		var yb: float = cuts[j + 1]
		b.quad(Vector3(x0, ya, -d), Vector3(x1, ya, -d), Vector3(x1, yb, -d), Vector3(x0, yb, -d), sh, Vector3(0, 0, 1))


## frontal polygon (world x, y) at depth d with a height ramp
func _vpoly(b, xy: Array, d: float, ramp: Array) -> void:
	var pts := PackedVector3Array()
	for q in xy:
		pts.append(Vector3(q.x, q.y, -d))
	var sh := func(p: Vector3, _n: Vector3) -> Color: return K.ramp(p.y, ramp)
	b.poly(pts, sh, Vector3(0, 0, 1))


## a wall on the plane x = const (normal nx = +1 or -1), depth d0..d1, with a height ramp
func _xwall(b, x: float, d0: float, d1: float, y0: float, y1: float, nx: float, ramp: Array, dark: float = 1.0) -> void:
	var cuts: Array = [y0]
	for s in ramp:
		if float(s[0]) > y0 + 0.01 and float(s[0]) < y1 - 0.01:
			cuts.append(float(s[0]))
	cuts.append(y1)
	var sh := func(p: Vector3, _n: Vector3) -> Color:
		var c: Color = K.ramp(p.y, ramp) * dark
		c.a = 1.0
		return c
	for j in cuts.size() - 1:
		var ya: float = cuts[j]
		var yb: float = cuts[j + 1]
		b.quad(Vector3(x, ya, -d0), Vector3(x, ya, -d1), Vector3(x, yb, -d1), Vector3(x, yb, -d0), sh, Vector3(nx, 0, 0))


## top profile of a pointed (lancet) arch: (x0, ys) -> apex (mid, ys + h) -> (x1, ys)
static func _pointed(x0: float, x1: float, ys: float, h: float, n: int = 7) -> Array:
	var w: float = x1 - x0
	var r: float = (h * h + w * w * 0.25) / w
	var a_end: float = acos(clampf((w * 0.5 - r) / r, -1.0, 1.0))
	var out: Array = []
	for i in n + 1:
		var a: float = lerpf(PI, a_end, float(i) / n)
		out.append(Vector2(x0 + r + r * cos(a), ys + r * sin(a)))
	for i in range(n - 1, -1, -1):
		var a2: float = lerpf(PI, a_end, float(i) / n)
		out.append(Vector2(x1 - r - r * cos(a2), ys + r * sin(a2)))
	return out


# =====================================================================================
# the arch wall
# =====================================================================================

## an arch edge from the left spring over the crown to the right spring: world (x, y), from
## concept px at the band's front depth
func _curve(c: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	var va: float = c["va"]
	var l: Array = c["L"]
	var r: Array = c["R"]
	for i in SEG + 1:
		var t: float = float(i) / SEG * PI * 0.5
		var u: float = UC - (UC - float(l[0])) * pow(cos(t), 2.0 / float(l[2]))
		var v: float = float(l[1]) - (float(l[1]) - va) * pow(sin(t), 2.0 / float(l[2]))
		out.append(Vector2(K.xu(u, DF), K.yv(v, DF)))
	for i in range(SEG - 1, -1, -1):
		var t2: float = float(i) / SEG * PI * 0.5
		var u2: float = UC + (float(r[0]) - UC) * pow(cos(t2), 2.0 / float(r[2]))
		var v2: float = float(r[1]) - (float(r[1]) - va) * pow(sin(t2), 2.0 / float(r[2]))
		out.append(Vector2(K.xu(u2, DF), K.yv(v2, DF)))
	return out


## the wall's front face (final color by entry-frame pixel): near-black blue slate, a little
## lighter toward the floor; the right pier flatter
static func _wall_col(u: float, v: float) -> Color:
	var l: Color = K.ramp(v, [[0.0, "#101920"], [300.0, "#121b22"], [460.0, "#162026"], [577.0, "#1a232a"]])
	var r: Color = K.ramp(v, [[0.0, "#161d23"], [150.0, "#151d24"], [300.0, "#131c23"], [577.0, "#141e25"]])
	return l.lerp(r, smoothstep(980.0, 1160.0, u))


## the strip of wall beside the left amber strip: it catches its glow low down
static func _wall_glow_col(u: float, v: float) -> Color:
	var c: Color = _wall_col(u, v)
	return c.lerp(Color("#302c2b"), pow(clampf((v - 400.0) / 108.0, 0.0, 1.0), 1.4))


func _wall(b) -> void:
	var inn: PackedVector2Array = _curve(INN)
	var n: int = inn.size()
	var xli: float = inn[0].x
	var xri: float = inn[n - 1].x
	var sh: Callable = K.field(_wall_col)
	var x768: float = K.xu(768.0, D)
	var x792: float = K.xu(792.0, D)
	# front: the two piers, full height
	K.grid(b, X_L, x768, 0.0, Y_TOP, D, 1, 16, sh)
	K.grid(b, x768, x792, 0.0, Y_TOP, D, 1, 64, K.field(_wall_glow_col))
	K.grid(b, x792, xli, 0.0, Y_TOP, D, 1, 16, sh)
	K.grid(b, xri, X_R, 0.0, Y_TOP, D, 1, 16, sh)
	# front: above the arch
	for i in n - 1:
		var p: Vector2 = inn[i]
		var q: Vector2 = inn[i + 1]
		if q.x - p.x < 0.0005:
			continue
		b.quad(_w(p, D), _w(q, D), Vector3(q.x, Y_TOP, -D), Vector3(p.x, Y_TOP, -D), sh, Vector3(0, 0, 1))
	# back face (toward the far zone) and the two ends: closed, never seen from the hall
	var dk: Dictionary = K.S(K.BLACK)
	var db: float = D + T
	b.quad(Vector3(X_L, 0.0, -db), Vector3(xli, 0.0, -db), Vector3(xli, Y_TOP, -db), Vector3(X_L, Y_TOP, -db), dk, Vector3(0, 0, -1))
	b.quad(Vector3(xri, 0.0, -db), Vector3(X_R, 0.0, -db), Vector3(X_R, Y_TOP, -db), Vector3(xri, Y_TOP, -db), dk, Vector3(0, 0, -1))
	for i in n - 1:
		var p2: Vector2 = inn[i]
		var q2: Vector2 = inn[i + 1]
		if q2.x - p2.x < 0.0005:
			continue
		b.quad(_w(p2, db), _w(q2, db), Vector3(q2.x, Y_TOP, -db), Vector3(p2.x, Y_TOP, -db), dk, Vector3(0, 0, -1))
	b.quad(Vector3(X_L, 0.0, -D), Vector3(X_L, 0.0, -db), Vector3(X_L, Y_TOP, -db), Vector3(X_L, Y_TOP, -D), dk, Vector3(-1, 0, 0))
	b.quad(Vector3(X_R, 0.0, -D), Vector3(X_R, 0.0, -db), Vector3(X_R, Y_TOP, -db), Vector3(X_R, Y_TOP, -D), dk, Vector3(1, 0, 0))
	# the inner face of the opening (the wall's thickness): darker than the front
	var rv: Dictionary = K.SG("#111a20", "#141d24", 14.0, 0.0)
	for i in n - 1:
		var a: Vector2 = inn[i]
		var c: Vector2 = inn[i + 1]
		var tg: Vector2 = c - a
		if tg.length() < 0.0005:
			continue
		var nrm := Vector3(tg.y, -tg.x, 0.0).normalized()      # toward the opening
		b.quad(_w(a, DF), _w(c, DF), _w(c, db), _w(a, db), rv, nrm)
	b.quad(Vector3(xli, 0.0, -DF), Vector3(xli, 0.0, -db), Vector3(xli, inn[0].y, -db), Vector3(xli, inn[0].y, -DF), rv, Vector3(1, 0, 0))
	b.quad(Vector3(xri, 0.0, -DF), Vector3(xri, 0.0, -db), Vector3(xri, inn[n - 1].y, -db), Vector3(xri, inn[n - 1].y, -DF), rv, Vector3(-1, 0, 0))


## the arch band's front (final color by entry-frame pixel): the left haunch catches the
## chandelier (warm brown), the right one stays gray; both jambs turn amber toward the plinth
static func _band_col(u: float, v: float) -> Color:
	if v >= 170.0:
		return K.ramp(v, JAMB)
	var l: Color = K.ramp(v, [[2.0, "#332f2c"], [38.0, "#39302a"], [62.0, "#41332c"], [86.0, "#49372d"],
		[110.0, "#3c312b"], [134.0, "#35302e"], [158.0, "#2b2c2e"], [170.0, "#252a2e"]])
	var r: Color = K.ramp(v, [[2.0, "#2b2b2b"], [62.0, "#2c2c2c"], [98.0, "#292b2c"], [134.0, "#272a2d"], [170.0, "#252a2e"]])
	return l.lerp(r, smoothstep(1030.0, 1110.0, u))


func _band(b) -> void:
	var out: PackedVector2Array = _curve(OUT)
	var inn: PackedVector2Array = _curve(INN)
	var n: int = out.size()
	var sh: Callable = K.field(_band_col)
	var side: Dictionary = K.S("#182026")
	# the arc
	for i in n - 1:
		b.quad(_w(out[i], DF), _w(out[i + 1], DF), _w(inn[i + 1], DF), _w(inn[i], DF), sh, Vector3(0, 0, 1))
		var tg: Vector2 = out[i + 1] - out[i]
		if tg.length() > 0.0005:
			var nrm := Vector3(-tg.y, tg.x, 0.0).normalized()  # away from the opening
			b.quad(_w(out[i], DF), _w(out[i + 1], DF), _w(out[i + 1], D), _w(out[i], D), side, nrm)
	# the jambs, sliced so the amber gradient is smooth
	for s in 2:
		var xo: float = out[0].x if s == 0 else out[n - 1].x
		var xi: float = inn[0].x if s == 0 else inn[n - 1].x
		var yo: float = out[0].y if s == 0 else out[n - 1].y
		var yi: float = inn[0].y if s == 0 else inn[n - 1].y
		var y0: float = K.yv(float(PLINTH_V[s]), DF)
		var y_stop: float = minf(yo, yi)
		var ys: Array = [y0]
		var v: float = float(PLINTH_V[s]) - 6.0
		while K.yv(v, DF) < y_stop - 0.05:
			ys.append(K.yv(v, DF))
			v -= 8.0 if v > 390.0 else 20.0
		for j in ys.size() - 1:
			b.quad(Vector3(xo, ys[j], -DF), Vector3(xi, ys[j], -DF), Vector3(xi, ys[j + 1], -DF), Vector3(xo, ys[j + 1], -DF), sh, Vector3(0, 0, 1))
		var yl: float = ys[ys.size() - 1]
		b.quad(Vector3(xo, yl, -DF), Vector3(xi, yl, -DF), Vector3(xi, yi, -DF), Vector3(xo, yo, -DF), sh, Vector3(0, 0, 1))
		b.quad(Vector3(xo, y0, -DF), Vector3(xo, y0, -D), Vector3(xo, yo, -D), Vector3(xo, yo, -DF), side, Vector3(-1.0 if s == 0 else 1.0, 0, 0))


static func _pil_l_col(_u: float, v: float) -> Color:
	return K.ramp(v, [[10.0, "#162026"], [40.0, "#182128"], [80.0, "#1c242b"], [120.0, "#1e262c"], [160.0, "#20272c"],
		[250.0, "#23292d"], [300.0, "#272b2e"], [400.0, "#252b2f"], [450.0, "#232b30"], [540.0, "#232b30"], [577.0, "#21292f"]])


static func _pil_r_col(_u: float, v: float) -> Color:
	return K.ramp(v, [[120.0, "#22272b"], [200.0, "#20262a"], [250.0, "#23272b"], [300.0, "#27292c"], [340.0, "#2c2c2d"],
		[360.0, "#302e2d"], [380.0, "#38312c"], [400.0, "#38322e"], [420.0, "#36312d"], [450.0, "#2b2d2e"], [506.0, "#2b2c2d"]])


## a flat pilaster proud of the wall: front on the px columns u0..u1 at depth d0, world
## heights y0..y1, front color from fn(u, v), one flat tone on its sides
func _pilaster(b, u0: float, u1: float, y0: float, y1: float, d0: float, fn: Callable, side) -> void:
	var x0: float = K.xu(u0, d0)
	var x1: float = K.xu(u1, d0)
	K.grid(b, x0, x1, y0, y1, d0, 1, 48, K.field(fn))
	b.quad(Vector3(x0, y0, -d0), Vector3(x0, y0, -D), Vector3(x0, y1, -D), Vector3(x0, y1, -d0), side, Vector3(-1, 0, 0))
	b.quad(Vector3(x1, y0, -d0), Vector3(x1, y0, -D), Vector3(x1, y1, -D), Vector3(x1, y1, -d0), side, Vector3(1, 0, 0))
	b.quad(Vector3(x0, y1, -d0), Vector3(x1, y1, -d0), Vector3(x1, y1, -D), Vector3(x0, y1, -D), side, Vector3(0, 1, 0))
	b.quad(Vector3(x0, y0, -d0), Vector3(x1, y0, -d0), Vector3(x1, y0, -D), Vector3(x0, y0, -D), side, Vector3(0, -1, 0))


func _pilasters(b) -> void:
	var d0: float = D - 0.35
	# left pier: u 742..767, floor to the top
	_pilaster(b, 742.0, 767.5, 0.0, Y_TOP, d0, _pil_l_col, K.S("#1a2228"))
	# right pier: the shaft u 1392.. (runs on behind the neighbour's pier), from its pedestal
	# (cap at v 506) up to v 115, where the lit strip takes over
	_pilaster(b, 1392.0, 1417.0, K.yv(506.0, d0), K.yv(115.0, d0), d0, _pil_r_col, K.S("#1b2126"))
	var dp: float = D - 0.6
	K.box_px(b, 1386.0, 506.0, 1421.0, 512.0, dp, D, K.SF("#453429", "#2c2824", "#5a4030", "#1b2126"))
	K.box_px(b, 1386.0, 512.0, 1421.0, K.row(0.0, dp), dp, D, K.SF("#272a2d", "#1e2428"))


## the pier plinths under the jamb bands: a lit block under each amber strip (it steps into
## the opening, as in the concept) and a dark block beside it under the pier
func _plinths(b) -> void:
	var d0: float = 62.7
	var d1: float = 63.0
	# left
	K.box_px(b, 769.0, 512.0, 801.0, K.row(0.0, d1), d1, D, K.SF("#182127", "#141c22", "#222a30"))
	K.box_px(b, 801.0, 514.0, 829.2, K.row(0.0, d0), d0, D, K.SF("#2f3030", "#3a332e", "#3f352c"))
	K.box_px(b, 801.0, 509.0, 827.0, 514.0, 62.8, D, K.SF("#3d342c", "#3a322c", "#4a3a2e"))
	# right
	K.box_px(b, 1352.0, 512.0, 1384.0, K.row(0.0, d1), d1, D, K.SF("#141d24", "#10181e", "#1c242a"))
	K.box_px(b, 1320.2, 512.0, 1352.0, K.row(0.0, d0), d0, D, K.SF("#20262b", "#262c30", "#2a2e30"))
	K.box_px(b, 1322.0, 507.0, 1352.0, 512.0, 62.8, D, K.SF("#262a2b", "#252a2c", "#3a3330"))


## the tall amber window strips high on the right pier (u 1368..1399): stacked lit panes in
## a dark recess, dimmer the higher they are
func _strips(b) -> void:
	var d: float = D - 0.01
	var rec: Dictionary = K.S("#0b141b")
	# strip A (u 1368..1379.5)
	K.rpx(b, 1366.5, K.row(19.0, d), 1381.0, 148.0, D - 0.005, rec)
	K.amber(b, 1368.0, 100.0, 1379.5, 146.0, d, 1.0, "#ac6837", "#b06a37")
	K.amber(b, 1368.0, 43.0, 1379.5, 93.0, d, 1.0, "#965d34", "#b7703a")
	K.amber(b, 1368.0, -12.0, 1379.5, 37.0, d, 1.0, "#5e412d", "#855332")
	K.amber(b, 1368.0, -67.0, 1379.5, -18.0, d, 1.0, "#4a3529", "#5a3f2c")
	K.amber(b, 1368.0, -122.0, 1379.5, -73.0, d, 1.0, "#3a2c25", "#463328")
	K.amber(b, 1368.0, -177.0, 1379.5, -128.0, d, 1.0, "#2c2421", "#372a24")
	# strip B (u 1389..1397.5), above the right pilaster
	K.rpx(b, 1387.5, K.row(19.0, d), 1399.0, 112.0, D - 0.005, rec)
	K.amber(b, 1389.0, 42.0, 1397.5, 110.0, d, 1.0, "#c6773a", "#c67840")
	K.amber(b, 1389.0, -30.0, 1397.5, 36.0, d, 1.0, "#8a5631", "#c4763a")
	K.amber(b, 1389.0, -102.0, 1397.5, -36.0, d, 1.0, "#5e412d", "#7d4f30")
	K.amber(b, 1389.0, -174.0, 1397.5, -108.0, d, 1.0, "#3f2f27", "#553b2b")


# =====================================================================================
# the far zone
# =====================================================================================

## the far floor (final color by entry-frame pixel): it takes the tone of the walls' feet
## (lighter toward the axis, where the recess is), so they dissolve into the haze, and it is
## a little lighter toward the arch, as the concept shows it between the piers
static func _far_floor_col(u: float, v: float) -> Color:
	var c: Color = K.ramp(absf(u - 1068.0), [[0.0, "#30363a"], [110.0, "#2f353a"], [140.0, "#2b3338"], [200.0, "#273137"], [260.0, "#242d33"]])
	return c.lerp(Color("#2a363d"), 0.6 * clampf((v - 520.0) / 45.0, 0.0, 1.0))


## share of the warm haze in a surface's color at world x, height y (0..1)
static func _warm(x: float, y: float) -> float:
	var ky: float = 0.0
	if y <= float(WARM_Y[0][0]):
		ky = float(WARM_Y[0][1])
	for i in range(1, WARM_Y.size()):
		if y > float(WARM_Y[i - 1][0]) and y <= float(WARM_Y[i][0]):
			ky = lerpf(float(WARM_Y[i - 1][1]), float(WARM_Y[i][1]), (y - float(WARM_Y[i - 1][0])) / (float(WARM_Y[i][0]) - float(WARM_Y[i - 1][0])))
	return WARM_K * ky * exp(-pow(x / WARM_SX, 2.0))


## a height ramp with the warm haze at world x mixed in (stops at the ramp's and the haze's heights)
static func _warm_ramp(ramp: Array, x: float) -> Array:
	var ys: Array = []
	for st in ramp:
		ys.append(float(st[0]))
	for st in WARM_Y:
		if not ys.has(float(st[0])):
			ys.append(float(st[0]))
	ys.sort()
	var out: Array = []
	for y in ys:
		out.append([y, K.ramp(y, ramp).lerp(WARM, _warm(x, y))])
	return out


func _far_floor(b) -> void:
	# from the back of the arch wall on; its first meters fade in from the hall floor's tone
	# (floor.gd), so there is no step under the arch. Toward the recess it takes the warm haze
	# of the walls' feet.
	var sh := func(p: Vector3, _n: Vector3) -> Color:
		var s: Vector2 = K.proj(p)
		var c: Color = Color("#1d272e").lerp(_far_floor_col(s.x, s.y), smoothstep(D + T, 77.0, -p.z))
		return c.lerp(WARM, _warm(p.x, 0.0) * clampf((-p.z - 95.0) / 48.0, 0.0, 1.0))
	var ds: Array = [D + T, 69.0, 73.0, 77.0, 85.0, 95.0, 107.0, 119.0, 131.0, D_W, D_B]
	var xs: Array = [FLOOR_X0, -17.5, -14.0]
	var x := -11.0
	while x <= 11.0:
		xs.append(x)
		x += 1.0
	xs.append_array([14.0, 18.0, 24.0, 31.0, 38.0, 45.0, FAR_X1])
	for j in ds.size() - 1:
		for i in xs.size() - 1:
			b.quad(Vector3(xs[i], Y_FLOOR, -ds[j]), Vector3(xs[i + 1], Y_FLOOR, -ds[j]), Vector3(xs[i + 1], Y_FLOOR, -ds[j + 1]), Vector3(xs[i], Y_FLOOR, -ds[j + 1]), sh, Vector3.UP)


## the recess's back wall: its height ramp, with the warm haze baked in (a 1 m grid)
func _back_wall(b) -> void:
	var x := -9.0
	while x < 10.0:
		_vcol(b, x, x + 1.0, D_B, BACK_RAMP)
		x += 1.0


## one column x0..x1 of a frontal wall at depth d, floor to Y_FAR: the ramp plus the warm haze,
## each edge with the haze of its own x (so neighbouring columns join without a seam)
func _vcol(b, x0: float, x1: float, d: float, ramp: Array) -> void:
	var ra: Array = _warm_ramp(ramp, x0)
	var rb: Array = _warm_ramp(ramp, x1)
	var sh := func(p: Vector3, _n: Vector3) -> Color:
		return K.ramp(p.y, ra if absf(p.x - x0) < absf(p.x - x1) else rb)
	for j in ra.size() - 1:
		var ya: float = ra[j][0]
		var yb: float = ra[j + 1][0]
		b.quad(Vector3(x0, ya, -d), Vector3(x1, ya, -d), Vector3(x1, yb, -d), Vector3(x0, yb, -d), sh, Vector3(0, 0, 1))
	var top: float = ra[ra.size() - 1][0]
	if top < Y_FAR:
		b.quad(Vector3(x0, top, -d), Vector3(x1, top, -d), Vector3(x1, Y_FAR, -d), Vector3(x0, Y_FAR, -d), sh, Vector3(0, 0, 1))


## the far wall at D_W, left to right: plain wall, the left bay, the left cluster, the open
## central recess, the right cluster, then the right bays (the first one is the concept's)
func _far_wall(b) -> void:
	var dc: float = D_W - 0.3                       # front of the pilaster clusters
	var cl0: float = K.xu(929.0, dc)
	var cl1: float = K.xu(957.5, dc)
	var cr0: float = K.xu(1199.0, dc)
	var cr1: float = K.xu(1229.5, dc)
	# left bay (u 867..892: window, u 878..890: the small pointed opening under the balcony)
	_vrect(b, FAR_X0, -11.093, 0.0, Y_FAR, D_W, FAR_RAMP)
	_bay(b, -11.093, -9.713, 5.76, 16.9, 1.65, -10.487, -9.824, 2.44, 0.385, true, [0.5], K.yv(218.0, D_W))
	_vrect(b, -9.713, cl1, 0.0, Y_FAR, D_W, FAR_RAMP)
	_surround(b, K.xu(847.0, D_W), K.xu(906.0, D_W), -11.093, -9.713, 5.76, 16.9, 1.65)
	# the recess: its two side faces run back to the back wall
	_xwall(b, cl1, dc, D_B, 0.0, Y_FAR, 1.0, _warm_ramp(BACK_RAMP, cl1))
	_xwall(b, cr0, dc, D_B, 0.0, Y_FAR, -1.0, _warm_ramp(BACK_RAMP, cr0))
	# the clusters: one proud pilaster each, two dark grooves, an amber slit between them
	_cluster(b, cl0, cl1, dc, [937.0, 938.6], [947.0, 950.6], 940.0, 946.6, 328.0, 405.0, 355.0)
	_cluster(b, cr0, cr1, dc, [1207.0, 1210.6], [1219.0, 1221.6], 1212.0, 1218.6, 364.0, 410.0, -1.0)
	# right bays
	var x: float = cr0
	for i in 4:
		var xc: float = 13.52 + 9.0 * i
		_vrect(b, x, xc - 1.545, 0.0, Y_FAR, D_W, FAR_RAMP)
		_bay(b, xc - 1.545, xc + 1.545, 6.65, 18.0, 3.37, xc - 1.545, xc + 1.545, 4.314, 0.45, false, [0.3333, 0.6667], 18.0)
		x = xc + 1.545
	_vrect(b, x, FAR_X1, 0.0, Y_FAR, D_W, FAR_RAMP)
	# the far zone's right end (never seen from the rail; closes the view)
	_xwall(b, FAR_X1, D + T, D_W, 0.0, Y_FAR, -1.0, FAR_RAMP)


## One bay column x0..x1 of the far wall: a tall pointed window (sill yb, spring ys, rise h)
## over a lower opening n0..n1 (pointed: spring ny + rise nh; else a chamfered head at ny).
## The window is a real hole onto the city; the lower opening is a shallow lit niche.
func _bay(b, x0: float, x1: float, yb: float, ys: float, h: float, n0: float, n1: float, ny: float, nh: float, pointed: bool, mull: Array, y_transom: float) -> void:
	var top: Array = _pointed(x0, x1, ys, h)
	# wall above the window
	var above: Array = top.duplicate()
	above.append(Vector2(x1, Y_FAR))
	above.append(Vector2(x0, Y_FAR))
	_vpoly(b, above, D_W, FAR_RAMP)
	# wall under the window, around the lower opening
	_vrect(b, x0, n0, 0.0, yb, D_W, FAR_RAMP)
	_vrect(b, n1, x1, 0.0, yb, D_W, FAR_RAMP)
	var head: Array = _pointed(n0, n1, ny, nh, 4) if pointed else [Vector2(n0, ny - nh), Vector2(n0 + nh, ny), Vector2(n1 - nh, ny), Vector2(n1, ny - nh)]
	var over: Array = head.duplicate()
	over.append(Vector2(n1, yb))
	over.append(Vector2(n0, yb))
	_vpoly(b, over, D_W, FAR_RAMP)
	# the niche: lit back, darker sides
	var outline: Array = [Vector2(n0, 0.0)]
	outline.append_array(head)
	outline.append(Vector2(n1, 0.0))
	_vpoly(b, outline, D_W + NICHE, NICHE_RAMP)
	var sd: Dictionary = K.S("#1b2830")
	for i in outline.size() - 1:
		var p: Vector2 = outline[i]
		var q: Vector2 = outline[i + 1]
		var tg: Vector2 = q - p
		if tg.length() < 0.0005:
			continue
		b.quad(_w(p, D_W), _w(q, D_W), _w(q, D_W + NICHE), _w(p, D_W + NICHE), sd, Vector3(tg.y, -tg.x, 0.0).normalized())
	# the glass: a dark tint, heavy at the head and gone at the sill (the concept's far
	# windows are dark above and hazy-light low down)
	var y_apex: float = ys + h
	var dg: float = D_W + 0.03
	var rows: Array = [yb]
	for t in [0.5, 0.7]:
		var yr: float = lerpf(yb, y_apex, t)
		if yr < ys - 0.2:
			rows.append(yr)
	rows.append(ys)
	for j in rows.size() - 1:
		var ca := Color(GLASS_TINT, _tint((float(rows[j]) - yb) / (y_apex - yb)))
		var cb := Color(GLASS_TINT, _tint((float(rows[j + 1]) - yb) / (y_apex - yb)))
		b.overlay_poly(PackedVector3Array([Vector3(x0, rows[j], -dg), Vector3(x1, rows[j], -dg), Vector3(x1, rows[j + 1], -dg), Vector3(x0, rows[j + 1], -dg)]), [ca, ca, cb, cb], 1.0, 0.0)
	var gl := PackedVector3Array()
	var cols: Array = []
	for q2 in top:
		gl.append(Vector3(q2.x, q2.y, -dg))
		cols.append(Color(GLASS_TINT, _tint((q2.y - yb) / (y_apex - yb))))
	b.overlay_poly(gl, cols, 1.0, 0.0)
	# thin mullions and one transom
	var mw: float = 0.035
	var ms: Dictionary = K.S(MULLION)
	for f in mull:
		var xm: float = lerpf(x0, x1, float(f))
		var ym: float = ys + h * (1.0 - absf(float(f) - 0.5) * 2.0) * 0.9
		b.quad(Vector3(xm - mw, yb, -(D_W + 0.01)), Vector3(xm + mw, yb, -(D_W + 0.01)), Vector3(xm + mw, ym, -(D_W + 0.01)), Vector3(xm - mw, ym, -(D_W + 0.01)), ms, Vector3(0, 0, 1))
	b.quad(Vector3(x0, y_transom - mw, -(D_W + 0.01)), Vector3(x1, y_transom - mw, -(D_W + 0.01)), Vector3(x1, y_transom + mw, -(D_W + 0.01)), Vector3(x0, y_transom + mw, -(D_W + 0.01)), ms, Vector3(0, 0, 1))


## opacity of the glass tint, t = 0 at the sill .. 1 at the apex
static func _tint(t: float) -> float:
	var st: Array = [[0.0, 0.0], [0.5, 0.4], [0.7, 0.67], [0.9, 0.87], [1.0, 0.95]]
	for i in range(1, st.size()):
		if t <= float(st[i][0]):
			return lerpf(float(st[i - 1][1]), float(st[i][1]), (t - float(st[i - 1][0])) / (float(st[i][0]) - float(st[i - 1][0])))
	return 0.95


## a pilaster cluster of the far wall: a flat proud pier (front at depth dc), two dark
## grooves, and an amber slit window between them (px rows v0..v1, an optional bar at v_bar)
func _cluster(b, x0: float, x1: float, dc: float, g0: Array, g1: Array, su0: float, su1: float, v0: float, v1: float, v_bar: float) -> void:
	_vcol(b, x0, x1, dc, CLUSTER_RAMP)
	_xwall(b, x0, dc, D_W, 0.0, Y_FAR, -1.0, _warm_ramp(CLUSTER_RAMP, x0), 0.8)
	_xwall(b, x1, dc, D_W, 0.0, Y_FAR, 1.0, _warm_ramp(CLUSTER_RAMP, x1), 0.8)
	var groove := func(p: Vector3, _n: Vector3) -> Color:
		var c: Color = K.ramp(p.y, FAR_RAMP)
		return c
	for g in [g0, g1]:
		var xa: float = K.xu(float(g[0]), dc)
		var xb: float = K.xu(float(g[1]), dc)
		b.quad(Vector3(xa, 0.0, -(dc - 0.01)), Vector3(xb, 0.0, -(dc - 0.01)), Vector3(xb, Y_FAR, -(dc - 0.01)), Vector3(xa, Y_FAR, -(dc - 0.01)), groove, Vector3(0, 0, 1))
	var ds: float = dc - 0.02
	if v_bar > 0.0:
		K.amber(b, su0, v0, su1, v_bar - 1.5, ds, 1.0, "#6f4831", "#9a5d36")
		K.amber(b, su0, v_bar + 1.5, su1, v1, ds, 1.0, "#885333", "#dc8843")
	else:
		K.amber(b, su0, v0, su1, v1, ds, 1.0, "#6d4a34", "#db8945")


## a balcony on the far wall: slab x0..x1 (front edge at D_BAL), floor at y, a thin railing
## (light top rail, dark posts), and the lit foot of the wall behind it beside the window
func _balcony(b, x0: float, x1: float, y: float, wx0: float, wx1: float, band_l: String, band_r: String) -> void:
	b.box_d(x0, x1, y - 0.3, y, D_BAL, D_W, K.SF("#1c282f", "#172229", "#283036", "#121b22"))
	var h: float = 0.9
	# the wall's lit foot behind the rail
	b.rect_d(x0 + 0.15, wx0, y, y + h, D_W - 0.01, K.S(band_l))
	b.rect_d(wx1, x1 - 0.15, y, y + h, D_W - 0.01, K.S(band_r))
	# railing: posts, then the top rail (front and the two short returns)
	var dr: float = D_BAL + 0.05
	var post: Dictionary = K.S("#18232a")
	var rail: Dictionary = K.S("#3a3633")
	var np: int = maxi(2, int(round((x1 - x0) / 0.44)))
	for i in np + 1:
		var px: float = lerpf(x0 + 0.03, x1 - 0.03, float(i) / np)
		b.box_d(px - 0.028, px + 0.028, y, y + h, dr - 0.028, dr + 0.028, post)
	for xe in [x0 + 0.03, x1 - 0.03]:
		for k in [0.4, 0.75]:
			var dd: float = lerpf(dr, D_W, k)
			b.box_d(xe - 0.028, xe + 0.028, y, y + h, dd - 0.028, dd + 0.028, post)
		b.box_d(xe - 0.035, xe + 0.035, y + h - 0.035, y + h + 0.035, dr, D_W, rail)
	b.box_d(x0, x1, y + h - 0.035, y + h + 0.035, dr - 0.035, dr + 0.035, rail)


## the left window's shallow surround: a slightly lighter pointed panel around the window
## (concept u 847..906, apex v 133), lighter toward the balcony
func _surround(b, x0: float, x1: float, wx0: float, wx1: float, yb: float, ys: float, h: float) -> void:
	var d: float = D_W - 0.02
	var ramp: Array = [[yb, "#252e34"], [9.2, "#1f2a31"], [13.6, "#1a2830"], [18.0, "#18252d"], [20.7, "#162129"]]
	_vrect(b, x0, wx0, yb, ys, d, ramp)
	_vrect(b, wx1, x1, yb, ys, d, ramp)
	var y_sp: float = K.yv(163.0, D_W)
	var poly: Array = [Vector2(x0, ys)]
	poly.append_array(_pointed(x0, x1, y_sp, K.yv(133.0, D_W) - y_sp))
	poly.append(Vector2(x1, ys))
	var win: Array = _pointed(wx0, wx1, ys, h)
	for i in range(win.size() - 1, -1, -1):
		poly.append(win[i])
	_vpoly(b, poly, d, ramp)
