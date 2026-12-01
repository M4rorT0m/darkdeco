extends RefCounted
## EAST STREET (corner test, NEW city): the terrace street behind the right building, the part the
## walker reaches when he goes round the back corner. Nothing of it exists in scene 1; it is built
## in scene 1's language as closed solids on one plan.
##
## Plan (x = east, d = depth north = -z, y up; see cornertest/plan.gd):
##   * UPPER DECK   y 5.85, x 36 .. 73.2, d 76 .. 90.2: slab + edge beam + three piers into the fog
##                  under its north edge; the walkway's railing on the north edge. It continues the
##                  junction's landing (same level, same d range).
##   * EAST STAIRS  x 73.2 .. 79.2, d 78 .. 88, 18 risers down to the LOWER DECK (y 2.85,
##                  x 72.2 .. 105.2, d 76 .. 90.2), which leads onto the BRIDGE (x 100 .. 105.2,
##                  d 90.2 .. 116, the left bridge's design) across to tower N2: the way on.
##   * SOUTH ROW    d 60.8 .. 76 (against the right building's north face at d 61, which it hides):
##                  A  x 35.95 .. 48   the near-black slab (proscenium), tall lit strips
##                  B  x 48 .. 61      the shop block: lit shop, awning, door, gooseneck lamp
##                  C  x 61 .. 84      the fin block (light / dark vertical fins, as the walkway wall)
##                  D  x 84 .. 112     slate pilaster block along the lower deck
##   * NORTH SIDE   N1 x 54 .. 70, d 96 .. 122 near-black tower standing in the canyon;
##                  N2 x 94 .. 118, d 116 .. 142 the bridge's north abutment tower.
##   * FAR LAYERS   deco towers F1 .. F6 east and north-east (x 136 .. 258), each lighter and hazier.
## Screen grammar from the street camera (it looks due east from (x -6 .. 32, y 11.05, d 84.5)):
## frontal faces are the WEST faces; north is screen left. Painter's rule continued: faces toward
## the open canyon (north) are the lighter ones, faces toward the viewer (west) are dark, the rest
## take the building's darker tone. All light is painted (no engine lights).
## Colors are final colors as seen from CAMREF (the middle of the street run), un-fogged per vertex.

const B = preload("res://scripts/builder.gd")

const CAMREF := Vector3(20.0, 11.05, -84.5)
const HAZE := "#3c5764"

const Y_ST := 5.85        ## upper deck = the landing's level
const Y_LO := 2.85        ## lower deck and bridge
const X_W := 36.0         ## seam to the junction's landing
const X_E := 73.2         ## east edge of the upper deck (top of the stairs)
const X_STAIR := 79.2     ## foot of the stairs
const X_LO_E := 105.2     ## east edge of the lower deck = east edge of the bridge
const X_BR := 100.0       ## west edge of the bridge
const D_S := 76.0         ## building line of the south row
const D_N := 90.2         ## north edge of both decks
const D_RAIL := 90.0
const D_BR_N := 116.0     ## the bridge lands on N2's south face
const D_ROW_S := 60.8     ## south faces of the row: 0.2 m inside the right building's north face

const FLOOR := "#30383d"
const TRIM := "#50575b"
const RAIL := "#171c1f"

## gooseneck lamp: x, y of the lens, d
const LAMP_X := 60.2
const LAMP_Y := 9.72
const LAMP_D := 76.62

var b
## The FAR LAYERS (towers F1 .. F6, x 136 .. 258) are this canvas's own painted distance. The open
## world sets this to false (openworld/lots/handbuilt.gd): there the real city stands behind the
## street, and those towers would stand in the main canyon in front of lot F4.
var far_towers := true
## The open world sets this to true (openworld/lots/handbuilt.gd): the lower deck's east edge opens
## for the link to MERIDIAN (openworld/lots/link/link.gd); its railing keeps only the bridge's east
## side north of OPEN_EAST_D, where the link's north railing turns off it.
var open_east := false
const OPEN_EAST_D := 86.35


func build(builder) -> void:
	b = builder
	var prev_light: float = b.light
	b.light = 0.0
	_upper_deck()
	_stairs()
	_lower_deck()
	_bridge()
	_railings()
	_block_a()
	_block_b()
	_shop()
	_lamp()
	_block_c()
	_block_d()
	_tower_n1()
	_tower_n2()
	if far_towers:
		_far_towers()
	b.light = prev_light
	b.anchor("street_floor_y", Y_ST)
	b.anchor("street_lamp", W(LAMP_X, LAMP_Y, LAMP_D))
	b.anchor("street_bridge_deck", {"y": Y_LO, "x0": X_BR, "x1": X_LO_E, "d0": D_N, "d1": D_BR_N})


# =====================================================================================
# helpers
# =====================================================================================

static func W(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d)


static func col(c) -> Color:
	if c is Color:
		return c
	return Color(String(c))


## piecewise linear color ramp, st = [[t, color], ...] ascending
static func stops(st: Array, t: float) -> Color:
	if t <= float(st[0][0]):
		return col(st[0][1])
	for i in range(1, st.size()):
		if t <= float(st[i][0]):
			var k: float = (t - float(st[i - 1][0])) / maxf(float(st[i][0]) - float(st[i - 1][0]), 1e-6)
			return col(st[i - 1][1]).lerp(col(st[i][1]), k)
	return col(st[st.size() - 1][1])


## fog amount at p as seen from CAMREF (same math as shaders/fog.gdshaderinc), capped so the
## compensation stays tame deep in the canyon
static func fog_amt(p: Vector3) -> float:
	var fp: Dictionary = B.fog_params
	var dist: float = (p - CAMREF).length()
	var dd: float = maxf(dist - float(fp["start"]), 0.0)
	var od: float = float(fp["density"]) * dd
	var k: float = 1.0 / maxf(float(fp["hfalloff"]), 0.001)
	var a0: float = clampf(-(CAMREF.y - float(fp["href"])) * k, -60.0, 60.0)
	var a1: float = clampf(-(p.y - float(fp["href"])) * k, -60.0, 60.0)
	var da: float = a1 - a0
	var integ: float = exp(a0) if absf(da) < 1e-3 else (exp(a1) - exp(a0)) / da
	od += float(fp["hdensity"]) * dd * integ
	return minf(1.0 - exp(-od), 0.55)


## base color to author so the surface shows `target` from CAMREF
static func uf(target: Color, p: Vector3) -> Color:
	var a: float = fog_amt(p)
	var t: Color = target.srgb_to_linear()
	var f: Color = Color(HAZE).srgb_to_linear()
	var r := Color(clampf((t.r - a * f.r) / (1.0 - a), 0.0, 1.0), clampf((t.g - a * f.g) / (1.0 - a), 0.0, 1.0),
		clampf((t.b - a * f.b) / (1.0 - a), 0.0, 1.0))
	return r.linear_to_srgb()


static func face_key(n: Vector3) -> String:
	if n.y > 0.7:
		return "t"
	if n.y < -0.7:
		return "b"
	if absf(n.z) >= absf(n.x):
		return "n" if n.z < 0.0 else "s"
	return "e" if n.x > 0.0 else "w"


## Shade from a spec {"all" / "n" / "s" / "e" / "w" / "t" / "b": color or [[y, color], ...],
## "deep": [y0, range, amount]}: flat final colors per facing, soft vertical ramps, and the haze
## that rises from below. post(p, n, color) -> color paints light on top.
func S(spec: Dictionary, post: Callable = Callable()) -> Callable:
	var dp: Array = spec.get("deep", [-4.0, 300.0, 0.9])
	var hz: Color = Color("#3a5562")
	return func(p: Vector3, n: Vector3) -> Color:
		var c = spec.get(face_key(n), spec.get("all", "#ff00ff"))
		var cc: Color = stops(c, p.y) if c is Array else col(c)
		if p.y < float(dp[0]):
			var t: float = clampf((float(dp[0]) - p.y) / float(dp[1]), 0.0, 1.0)
			cc = cc.lerp(hz, (1.0 - (1.0 - t) * (1.0 - t)) * float(dp[2]))
		if post.is_valid():
			cc = post.call(p, n, cc)
		return uf(cc, p)


## heights at which tall solids get a ring of vertices (so vertical ramps and the haze work)
static func levels(y0: float, y1: float) -> Array:
	var out: Array = [y0]
	for y in [-600.0, -320.0, -170.0, -90.0, -45.0, -18.0, -4.0, 2.85, 5.85, 9.0, 13.0, 18.0, 24.0, 32.0, 42.0, 55.0,
			70.0, 90.0, 115.0, 145.0, 180.0]:
		if y > y0 + 0.05 and y < y1 - 0.05:
			out.append(y)
	out.append(y1)
	return out


static func ring(x0: float, x1: float, d0: float, d1: float, y: float) -> PackedVector3Array:
	return PackedVector3Array([W(x0, y, d0), W(x1, y, d0), W(x1, y, d1), W(x0, y, d1)])


## Closed vertical box x0..x1, d0..d1 with a ring of vertices at every height in ys (ascending).
func tower(x0: float, x1: float, d0: float, d1: float, ys: Array, shade, cap_top: bool = true, cap_bot: bool = true) -> void:
	for i in range(ys.size() - 1):
		b.loft(ring(x0, x1, d0, d1, float(ys[i + 1])), ring(x0, x1, d0, d1, float(ys[i])), shade, false)
	if cap_top:
		b.poly(ring(x0, x1, d0, d1, float(ys[ys.size() - 1])), shade, Vector3.UP)
	if cap_bot:
		b.poly(ring(x0, x1, d0, d1, float(ys[0])), shade, Vector3.DOWN)


## Closed solid from stacked rectangles: rs = [[y, x0, x1, d0, d1], ...] ascending in y.
func stack(rs: Array, shade) -> void:
	for i in range(rs.size() - 1):
		var a: Array = rs[i]
		var c: Array = rs[i + 1]
		b.loft(ring(c[1], c[2], c[3], c[4], c[0]), ring(a[1], a[2], a[3], a[4], a[0]), shade, false)
	var t: Array = rs[rs.size() - 1]
	var u: Array = rs[0]
	b.poly(ring(t[1], t[2], t[3], t[4], t[0]), shade, Vector3.UP)
	b.poly(ring(u[1], u[2], u[3], u[4], u[0]), shade, Vector3.DOWN)


## Pilaster / fin / panel standing `proud` m off a wall. face = which way the wall looks:
## "n" wall plane d = wall (a = x range), "s" likewise, "w" / "e" wall plane x = wall (a = d range).
## It runs 0.3 m into the wall, so nothing is coplanar.
func fin(face: String, a0: float, a1: float, wall: float, proud: float, y0: float, y1: float, shade) -> void:
	var ys: Array = levels(y0, y1)
	match face:
		"n":
			tower(a0, a1, wall - 0.3, wall + proud, ys, shade)
		"s":
			tower(a0, a1, wall - proud, wall + 0.3, ys, shade)
		"w":
			tower(wall - proud, wall + 0.3, a0, a1, ys, shade)
		"e":
			tower(wall - 0.3, wall + proud, a0, a1, ys, shade)


## Lit window on a wall (same face convention as fin): a dark frame standing 5 cm off the wall
## with the pane on it; mullions come from the window material.
func lit(face: String, a0: float, a1: float, y0: float, y1: float, wall: float, style: Dictionary, frame_col = "#1b130d") -> void:
	var m := 0.09
	var e := 0.065
	fin(face, a0 - m, a1 + m, wall, 0.05, y0 - m, y1 + m, S({"all": frame_col}))
	var out := Vector3.ZERO
	var bl := Vector3.ZERO
	var br := Vector3.ZERO
	match face:
		"n":
			out = Vector3(0, 0, -1)
			bl = W(a1, y0, wall + e)
			br = W(a0, y0, wall + e)
		"s":
			out = Vector3(0, 0, 1)
			bl = W(a0, y0, wall - e)
			br = W(a1, y0, wall - e)
		"w":
			out = Vector3(-1, 0, 0)
			bl = W(wall - e, y0, a1)
			br = W(wall - e, y0, a0)
		"e":
			out = Vector3(1, 0, 0)
			bl = W(wall + e, y0, a0)
			br = W(wall + e, y0, a1)
	var tr := Vector3(br.x, y1, br.z)
	var tl := Vector3(bl.x, y1, bl.z)
	var vo: Vector3 = b.view_origin
	b.view_origin = (bl + tr) * 0.5 + out * 1000.0
	b.window(bl, br, tr, tl, style)
	b.view_origin = vo


## warm lit strip (the left building's tall windows): 2 panes wide
static func amber(rows: int, bright: float = 1.0) -> Dictionary:
	return {"color": Color("#d98f52") * Color(bright, bright, bright), "cols": 2, "rows": rows, "bar": 0.05, "top_dim": 0.42,
		"bottom_boost": 0.08, "mullion": 0.14}


## horizontal floor painted per vertex
func floor_grid(x0: float, x1: float, d0: float, d1: float, y: float, sx: float, sd: float, shade) -> void:
	var nx: int = maxi(1, int(ceil((x1 - x0) / sx)))
	var nd: int = maxi(1, int(ceil((d1 - d0) / sd)))
	for i in nx:
		var xa: float = lerpf(x0, x1, float(i) / nx)
		var xb: float = lerpf(x0, x1, float(i + 1) / nx)
		for j in nd:
			var da: float = lerpf(d0, d1, float(j) / nd)
			var db: float = lerpf(d0, d1, float(j + 1) / nd)
			b.quad(W(xa, y, da), W(xb, y, da), W(xb, y, db), W(xa, y, db), shade, Vector3.UP)


## Lat-long ellipsoid (regions/shop.gd), latitudes lat0..lat1 in degrees.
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


# =====================================================================================
# painted light: the gooseneck lamp's pool and the shop window's spill
# =====================================================================================

## 0..1 warm light on the floor at (x, d)
static func pool_k(x: float, d: float) -> float:
	var kc: float = exp(-pow((x - 58.2) / 3.8, 2.0) - pow((d - 80.7) / 2.9, 2.0))
	var kh: float = 0.5 * exp(-pow((x - 57.0) / 8.5, 2.0) - pow((d - 81.2) / 5.4, 2.0))
	var sx: float = smoothstep(49.4, 51.4, x) * (1.0 - smoothstep(56.0, 58.2, x))
	var ks: float = 0.52 * sx * exp(-pow((d - 76.0) / 3.4, 2.0))
	return clampf(1.0 - (1.0 - kc) * (1.0 - kh) * (1.0 - ks), 0.0, 1.0)


const POOL := [[0.0, FLOOR], [0.1, "#3b3b3b"], [0.26, "#554135"], [0.42, "#6b4f3c"], [0.56, "#825f46"],
	[0.74, "#b47c4d"], [0.9, "#d59051"], [1.0, "#dc9858"]]


## unlit floor: darker at the west end, under the tall corner masses, and along the south wall
static func floor_base(x: float, d: float) -> Color:
	var c: Color = Color("#20272b").lerp(Color(FLOOR), smoothstep(38.0, 57.0, x))
	return c.lerp(Color("#1b2226"), 0.45 * (1.0 - smoothstep(76.0, 78.2, d)))


## The junction's painted landing floor at the seam x = 36 (cornertest/regions/junction.gd: plain
## slate, a little darker toward the north; the door lamp's pool ends at x 35.65). The street
## floor starts with exactly this color at the seam and blends into its own over 6 m.
static func landing_color(_x: float, d: float) -> Color:
	return Color("#3b3f42").lerp(Color("#34383b"), clampf((d - 75.9) / 14.1, 0.0, 1.0))


func floor_shade() -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color:
		var k: float = pool_k(p.x, -p.z)
		var base: Color = floor_base(p.x, -p.z)
		var mine: Color = uf(base.lerp(stops(POOL, k), smoothstep(0.0, 0.12, k)), p)
		if p.x >= 42.5:
			return mine
		# the landing is authored against the scene 1 camera's fog: take its base color as it is
		var theirs: Color = B.unfog(landing_color(p.x, -p.z), p)
		var t: float = smoothstep(X_W, 42.5, p.x)
		return theirs.lerp(mine, t)


## railings: dark grey, a dark red-brown inside the pool (as painted on the walkway)
func rail_shade() -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color:
		var k: float = clampf(pool_k(p.x, -p.z) * 1.7, 0.0, 1.0)
		return uf(Color(RAIL).lerp(Color("#1c0800"), k), p)


## 0..1 strength of the lamp's wash on the street wall at (x, y): a cone widening downward
## from the lens, plus a tight halo on the wall right behind the lens
static func wash_k(x: float, y: float) -> float:
	var drop: float = LAMP_Y - y
	var w: float = 0.3 + 0.42 * maxf(drop, 0.0)
	var k: float = exp(-pow((x - LAMP_X) / w, 2.0)) * smoothstep(-0.2, 0.25, drop) * 0.92
	var r2: float = pow(x - LAMP_X, 2.0) + pow(y - (LAMP_Y + 0.05), 2.0)
	return clampf(maxf(k, 0.7 * exp(-r2 / 0.26)), 0.0, 1.0)


# =====================================================================================
# decks, stairs, bridge
# =====================================================================================

const SUB := {"n": "#212c30", "w": "#141d22", "e": "#162026", "s": "#111a21", "b": "#111a21", "t": "#1a2328"}


## pier under a deck's north edge: block, haunch stepping inward, shaft into the fog
func pier(xc: float, y_top: float, d0: float = 87.9, d1: float = 90.1) -> void:
	var rs: Array = []
	for y in [-600.0, -320.0, -170.0, -90.0, -45.0, -18.0]:
		rs.append([y, xc - 1.0, xc + 1.0, d0 + 0.5, d1 - 0.1])
	rs.append([y_top - 12.5, xc - 1.0, xc + 1.0, d0 + 0.5, d1 - 0.1])
	rs.append([y_top - 9.5, xc - 1.2, xc + 1.2, d0 + 0.3, d1 - 0.06])
	rs.append([y_top - 7.0, xc - 1.5, xc + 1.5, d0, d1])
	rs.append([y_top, xc - 1.5, xc + 1.5, d0, d1])
	stack(rs, S({"n": [[-40.0, "#243137"], [0.0, "#202d35"], [4.0, "#243137"]], "w": "#141d22", "e": "#18232a",
		"s": "#111a21", "b": "#111a21", "t": "#1a2328"}))


func _upper_deck() -> void:
	# floor: fine grid where the light pool is, coarse elsewhere
	var fs := floor_shade()
	var de: float = D_N - 0.16      # the light edge strip along the north edge starts here
	floor_grid(X_W, 44.0, 75.6, de, Y_ST, 0.5, 1.2, fs)
	floor_grid(44.0, 70.0, 75.6, de, Y_ST, 0.5, 0.52, fs)
	floor_grid(70.0, X_E, 75.6, de, Y_ST, 1.6, 2.4, fs)
	floor_grid(X_W, 42.5, de, D_N, Y_ST, 0.5, 1.0, fs)
	floor_grid(42.5, X_E, de, D_N, Y_ST, 2.0, 1.0, func(p: Vector3, _n: Vector3) -> Color:
		return uf(floor_base(p.x, -p.z).lerp(Color("#4c5357"), smoothstep(42.5, 47.0, p.x)), p))
	# slab: body + the light trim on its outer faces; bottom
	var body := S({"n": "#212c30", "e": "#1a252b", "w": "#141d22", "s": "#111a21", "b": "#111a21"})
	b.loft(ring(X_W, X_E, 75.6, D_N, Y_ST - 0.13), ring(X_W, X_E, 75.6, D_N, Y_ST - 0.6), body, false)
	b.loft(ring(X_W, X_E, 75.6, D_N, Y_ST), ring(X_W, X_E, 75.6, D_N, Y_ST - 0.13), S({"all": TRIM, "w": "#141d22"}), false)
	b.poly(ring(X_W, X_E, 75.6, D_N, Y_ST - 0.6), body, Vector3.DOWN)
	# edge beam under the north edge and the three piers
	tower(X_W, X_E, 89.35, D_N - 0.08, [Y_ST - 2.3, Y_ST - 0.6], S(SUB))
	for xc in [41.5, 54.0, 66.5]:
		pier(xc, Y_ST - 0.6)
	# end wall of the terrace above the lower deck (the stairs lean on it)
	tower(X_E - 1.0, X_E, 75.6, D_N - 0.02, [Y_LO - 0.75, Y_ST - 0.6], S({"e": "#1a252b", "n": "#212c30", "w": "#141d22",
		"s": "#111a21", "b": "#111a21", "t": "#111a21"}))
	# light nosing at the head of the stairs
	tower(X_E - 0.14, X_E + 0.02, 78.0, 88.0, [Y_ST - 0.1, Y_ST + 0.02], S({"all": "#5b6062", "e": "#2b3236"}))


func _stairs() -> void:
	# 18 risers down from the terrace to the lower deck; solid steps
	var n := 18
	var rise: float = (Y_ST - Y_LO) / n
	var run: float = (X_STAIR - X_E) / n
	b.stairs(W(X_STAIR, Y_LO, 78.0), Vector3(-1, 0, 0), Vector3(0, 0, -10.0), n, rise, run,
		S({"t": "#30363a", "e": "#1b2429", "n": "#1f2a2f", "s": "#131c21", "w": "#141d22", "b": "#111a21"}), 0.25)
	# closed parapet walls on both sides, sloping with the flight (the junction stairs' stringers)
	for dd in [[77.72, 78.0], [88.0, 88.28]]:
		var a := PackedVector3Array()
		var c := PackedVector3Array()
		for q in [Vector2(X_E, Y_LO - 0.25), Vector2(X_STAIR + 0.3, Y_LO - 0.25), Vector2(X_STAIR + 0.3, Y_LO + 0.95),
				Vector2(X_E, Y_ST + 0.95)]:
			a.append(W(q.x, q.y, dd[0]))
			c.append(W(q.x, q.y, dd[1]))
		b.loft(a, c, S({"n": "#222d32", "s": "#141d24", "t": "#3a4147", "e": "#1b2429", "w": "#141d22", "b": "#111a21"}))


func _lower_deck() -> void:
	var x0: float = X_E - 1.0
	floor_grid(X_E, X_LO_E, 75.6, D_N, Y_LO, 4.0, 3.65, S({"all": "#2c3439"}))
	var body := S({"n": "#212c30", "e": "#1a252b", "w": "#141d22", "s": "#111a21", "b": "#111a21", "t": "#111a21"})
	b.loft(ring(x0, X_LO_E, 75.6, D_N, Y_LO - 0.13), ring(x0, X_LO_E, 75.6, D_N, Y_LO - 0.6), body, false)
	b.loft(ring(x0, X_LO_E, 75.6, D_N, Y_LO), ring(x0, X_LO_E, 75.6, D_N, Y_LO - 0.13), S({"all": TRIM, "w": "#141d22"}), false)
	b.poly(ring(x0, X_LO_E, 75.6, D_N, Y_LO - 0.6), body, Vector3.DOWN)
	b.poly(ring(x0, X_E, 75.6, D_N, Y_LO), body, Vector3.UP)
	tower(x0, X_BR - 1.5, 89.35, D_N - 0.08, [Y_LO - 2.3, Y_LO - 0.6], S(SUB))
	pier(80.5, Y_LO - 0.6)
	pier(91.0, Y_LO - 0.6)
	# east edge: beam and the pier at the south-east corner
	tower(X_LO_E - 0.85, X_LO_E - 0.08, 75.6, 87.0, [Y_LO - 2.3, Y_LO - 0.6], S({"e": "#212c30", "n": "#1c272c",
		"w": "#141d22", "s": "#111a21", "b": "#111a21", "t": "#111a21"}))


## The bridge: the left bridge's design turned north. Light deck band, dark fascia, spandrels
## with a flat arch on rounded corners, a pier at the deck and a corbel at N2.
func _bridge() -> void:
	var y: float = Y_LO
	var soff: float = y - 1.43
	var r := 3.7
	var da := 92.4            # south side of the opening
	var db := 113.6           # north side
	var prof: Array = [Vector2(D_N - 0.1, y), Vector2(D_BR_N + 0.3, y), Vector2(D_BR_N + 0.3, y - 9.5), Vector2(db, y - 7.2)]
	for i in range(0, 9):
		var t: float = float(i) / 8.0 * PI * 0.5
		prof.append(Vector2(db - r + r * cos(t), soff - r + r * sin(t)))
	for i in range(0, 9):
		var t2: float = PI * 0.5 + float(i) / 8.0 * PI * 0.5
		prof.append(Vector2(da + r + r * cos(t2), soff - r + r * sin(t2)))
	prof.append(Vector2(da, y - 9.0))
	prof.append(Vector2(D_N - 0.1, y - 9.0))
	var shade := S({"w": [[y - 9.5, "#15222a"], [y - 1.5, "#1a272d"], [y - 0.5, "#1a252b"], [y - 0.12, "#10181c"], [y, "#1a1e21"]],
		"e": "#141f26", "b": "#10171d", "n": "#10171d", "s": "#10171d", "t": "#5e5e5b"})
	_extrude_x(prof, X_BR, X_LO_E, shade, 0)
	# deck top: light near-edge strip, the deck, the dark kerb on the far edge
	b.quad(W(X_BR, y, D_N - 0.1), W(X_BR + 0.3, y, D_N - 0.1), W(X_BR + 0.3, y, D_BR_N + 0.3), W(X_BR, y, D_BR_N + 0.3),
		S({"all": "#7d7872"}), Vector3.UP)
	b.quad(W(X_BR + 0.3, y, D_N - 0.1), W(X_LO_E, y, D_N - 0.1), W(X_LO_E, y, D_BR_N + 0.3), W(X_BR + 0.3, y, D_BR_N + 0.3),
		S({"all": "#5e5e5b"}), Vector3.UP)
	tower(X_LO_E - 0.2, X_LO_E, D_N, D_BR_N, [y - 0.05, y + 0.093], S({"all": "#161d21"}))
	# the pier under the south springing (the deck's north-east corner) falls into the fog
	var rs: Array = []
	for yy in [-600.0, -320.0, -170.0, -90.0, -45.0, -18.0, y - 8.6]:
		rs.append([yy, X_BR + 0.25, X_LO_E - 0.25, 86.6, da - 0.25])
	stack(rs, S({"w": [[-60.0, "#131e24"], [-10.0, "#111820"]], "n": "#17232a", "e": "#141f26", "s": "#10171d", "b": "#10171d", "t": "#10171d"}))
	rs = [[y - 8.8, X_BR, X_LO_E - 0.08, 86.4, da + 0.02], [y - 0.6, X_BR, X_LO_E - 0.08, 86.4, da + 0.02]]
	stack(rs, S({"w": "#1a272d", "n": "#10171d", "e": "#141f26", "s": "#10171d", "b": "#10171d", "t": "#10171d"}))


## Closed extrusion along x of a profile given in (d, y); the edge `skip` (from point skip to
## skip + 1) gets no face (the deck top is painted separately).
func _extrude_x(prof: Array, x0: float, x1: float, shade, skip: int) -> void:
	var a := PackedVector3Array()
	var c := PackedVector3Array()
	var area := 0.0
	var n: int = prof.size()
	for i in n:
		var p: Vector2 = prof[i]
		var q: Vector2 = prof[(i + 1) % n]
		area += p.x * q.y - q.x * p.y
		a.append(W(x0, p.y, p.x))
		c.append(W(x1, p.y, p.x))
	b.poly(a, shade, Vector3(-1, 0, 0))
	b.poly(c, shade, Vector3(1, 0, 0))
	var sg: float = 1.0 if area > 0.0 else -1.0
	for i in n:
		if i == skip:
			continue
		var p2: Vector2 = prof[i]
		var q2: Vector2 = prof[(i + 1) % n]
		var e: Vector2 = q2 - p2
		if e.length_squared() < 1e-10:
			continue
		var nd: Vector2 = Vector2(e.y, -e.x).normalized() * sg     # outward in (d, y)
		b.quad(a[i], a[(i + 1) % n], c[(i + 1) % n], c[i], shade, Vector3(0.0, nd.y, -nd.x))


func _railings() -> void:
	var sh := rail_shade()
	var o := {"height": 1.1, "spacing": 2.15, "post_w": 0.07, "rail_w": 0.07, "rail_h": 0.055, "mid": true, "mid_frac": 0.52}
	# upper deck: north edge, then round the corner to the head of the stairs
	b.railing(PackedVector3Array([W(X_W + 0.06, Y_ST, D_RAIL), W(X_E - 0.2, Y_ST, D_RAIL), W(X_E - 0.2, Y_ST, 88.14)]), sh, o)
	b.railing(PackedVector3Array([W(X_E - 0.2, Y_ST, 77.86), W(X_E - 0.2, Y_ST, D_S + 0.04)]), sh, o)
	# lower deck: north edge to the bridge, east edge, and both sides of the bridge
	b.railing(PackedVector3Array([W(X_E + 0.1, Y_LO, D_RAIL), W(X_BR + 0.12, Y_LO, D_RAIL), W(X_BR + 0.12, Y_LO, D_BR_N - 0.05)]), sh, o)
	var d_east: float = OPEN_EAST_D if open_east else D_S + 0.04
	b.railing(PackedVector3Array([W(X_LO_E - 0.3, Y_LO, d_east), W(X_LO_E - 0.3, Y_LO, D_BR_N - 0.05)]), sh, o)


# =====================================================================================
# south row
# =====================================================================================

## A: the near-black slab at the corner (the frame crops it): broad shallow pilasters, a few tall
## lit strips. West face = frontal from the street camera.
func _block_a() -> void:
	var x0 := 35.95
	var x1 := 48.0
	var top := 150.0
	var tone := {"n": "#111a20", "w": "#10171d", "e": "#10181e", "s": "#0f161c", "t": "#0e151b", "b": "#0e151b"}
	tower(x0, x1, D_ROW_S, D_S, levels(-600.0, top), S(tone))
	# crown: two setbacks
	tower(x0 + 1.6, x1 - 1.6, D_ROW_S + 1.6, D_S - 1.6, [top - 0.5, top + 9.0], S(tone))
	tower(x0 + 3.6, x1 - 3.6, D_ROW_S + 3.6, D_S - 3.6, [top + 8.5, top + 16.0], S(tone))
	var pil := S({"n": [[5.85, "#151f25"], [14.0, "#17222a"], [40.0, "#1a262e"]], "w": [[5.0, "#141e25"], [30.0, "#16222b"]],
		"e": "#10181e", "s": "#0f161c", "t": "#0e151b", "b": "#0e151b"})
	# north face (street): pilasters between the window bays
	for a in [[36.6, 38.4], [41.0, 42.8], [46.0, 47.6]]:
		fin("n", a[0], a[1], D_S, 0.15, -30.0, top, pil)
	lit("n", 44.9, 45.6, 12.4, 17.0, D_S, amber(4, 0.9))
	lit("n", 44.9, 45.6, 22.0, 26.6, D_S, amber(4, 0.75))
	lit("n", 39.4, 40.1, 30.0, 34.6, D_S, amber(4, 0.75))
	# west face: pilasters, one tall lit strip, a dim one higher up
	for a in [[61.6, 63.6], [66.0, 68.0], [70.4, 72.4], [74.4, 75.6]]:
		fin("w", a[0], a[1], x0, 0.2, -30.0, top, pil)
	lit("w", 68.6, 69.7, 13.0, 18.6, x0, amber(5, 0.92))
	lit("w", 64.15, 65.45, 21.5, 27.7, x0, amber(5, 0.7))
	lit("w", 68.55, 69.85, 33.0, 39.2, x0, amber(5, 0.62))
	# east face above the shop block: the same pilasters
	for a in [[63.0, 65.0], [67.4, 69.4], [71.8, 73.8]]:
		fin("e", a[0], a[1], x1, 0.2, 62.0, top, pil)


## B: the shop block. Its street storey is hollowed for the shop room (see _shop); above the
## hood: dark wall with medium panels (the wall above scene 1's shop).
func _block_b() -> void:
	var x0 := 48.0
	var x1 := 61.0
	var top := 62.0
	var y_ceil: float = Y_ST + 3.6
	var tone := {"n": [[9.0, "#10181c"], [20.0, "#121b20"]], "w": "#10181e", "e": "#111a1f", "s": "#0f161c",
		"t": "#3a2416", "b": "#3a2416"}
	# below the street: one solid; its top is the shop floor
	tower(x0, x1, D_ROW_S, D_S, levels(-600.0, Y_ST), S({"n": "#111a21", "w": "#10181e", "e": "#111a1f", "s": "#0f161c",
		"t": "#4a3020", "b": "#0e151b"}))
	# above the shop: its underside is the shop ceiling
	var up := tone.duplicate()
	up["t"] = "#0e161b"
	tower(x0, x1, D_ROW_S, D_S, levels(y_ceil, top), S(up))
	tower(x0 + 1.5, x1 - 1.5, D_ROW_S + 1.5, D_S - 1.5, [top - 0.5, top + 6.0], S(up))
	# medium panels and one dark slot between them (north face), a light cap line on the first
	var med := S({"n": [[11.0, "#232d31"], [16.0, "#212c30"], [40.0, "#222d32"]], "w": "#141d22", "e": "#182227",
		"t": "#3a464b", "b": "#111a1f", "s": "#0f161c"})
	fin("n", 49.2, 52.6, D_S, 0.12, 12.2, top - 3.0, med)
	fin("n", 53.4, 56.8, D_S, 0.12, 12.2, top - 8.0, med)
	fin("n", 57.6, 60.2, D_S, 0.12, 14.6, top - 3.0, med)
	lit("n", 52.72, 53.28, 15.0, 19.4, D_S, amber(4, 0.75))
	# west / east faces above the neighbours: pilasters
	var pil := S({"all": "#141d22", "w": "#131c21", "e": "#161f25", "t": "#0e161b"})
	for a in [[63.0, 65.0], [67.4, 69.4], [71.8, 73.8]]:
		fin("e", a[0], a[1], x1, 0.2, 30.0, top, pil)


## The shop: scene 1's cafe rebuilt in this wall (window, sill, frames, door, pilasters, hood and
## shed awning, the room with back wall, counter and two pendant lamps). Along the wall from the
## far end (east): lamp, door, door pilaster, window, end pier; exactly scene 1's order.
func _shop() -> void:
	var y0: float = Y_ST
	var y_ceil: float = y0 + 3.6
	var y_sill: float = y0 + 1.03
	var y_wtop: float = y0 + 3.35
	var wx0 := 50.35          # glass, near (west) end
	var wx1 := 56.45          # glass, far end
	var d_back := 72.0
	var ys: Array = [y0, y0 + 0.8, y0 + 1.6, y0 + 2.3, y0 + 2.9, y_ceil]
	# west pier (the dark pier next to slab A); its east face is the room's near end wall
	var pier_w := S({"n": [[y0, "#242426"], [y0 + 1.5, "#1b2023"], [y_ceil, "#14151a"]], "w": "#10181e",
		"e": [[y0, "#8a5530"], [y_ceil, "#6a4228"]], "s": "#0f161c", "t": "#3a2416", "b": "#4a3020"})
	tower(48.0, wx0, D_ROW_S, D_S, ys, pier_w, false, false)
	# east pier: wall around the door, the lamp's bay; its west face is the room's far end wall
	var pier_e := S({"n": [[y0, "#3f3430"], [y0 + 1.6, "#3e342e"], [y0 + 2.6, "#332c27"], [y_ceil, "#1e2223"]], "e": "#111a1f",
		"w": [[y0, "#a0602e"], [y0 + 1.2, "#a86534"], [y0 + 2.2, "#9c5c30"], [y0 + 2.9, "#7a4c2a"], [y_ceil, "#664330"]],
		"s": "#0f161c", "t": "#3a2416", "b": "#4a3020"})
	tower(wx1, 61.0, D_ROW_S, D_S, ys, pier_e, false, false)
	# the mass behind the room; its north face is the bright back wall
	var back := S({"n": [[y0, "#d38f50"], [y0 + 1.0, "#d98c48"], [y0 + 1.7, "#cc8044"], [y0 + 2.3, "#a86938"], [y0 + 2.9, "#8b552f"],
		[y_ceil, "#705440"]], "s": "#0f161c", "w": "#0f161c", "e": "#0f161c", "t": "#3a2416", "b": "#4a3020"})
	tower(wx0, wx1, D_ROW_S, d_back, ys, back, false, false)
	# front wall under the sill and the lintel above the glass
	tower(wx0, wx1, D_S - 0.12, D_S, [y0, y_sill - 0.3, y_sill], S({"n": [[y0, "#43362d"], [y_sill - 0.3, "#3f352c"], [y_sill, "#2d2722"]],
		"s": "#7a4a2a", "t": "#d9a776", "b": "#4a3020", "w": "#3c3029", "e": "#3c3029"}), true, false)
	tower(wx0, wx1, D_S - 0.12, D_S, [y_wtop, y_ceil], S({"n": "#10181c", "s": "#6a4228", "b": "#734b2e", "t": "#3a2416",
		"w": "#10181c", "e": "#10181c"}), false, true)
	# sill: lit top, shadow band under it
	tower(wx0 - 0.1, wx1 + 0.1, D_S - 0.14, D_S + 0.07, [y_sill - 0.085, y_sill], S({"t": "#d9a776", "n": "#634228", "b": "#2d2722",
		"w": "#4a3a2e", "e": "#8a6448", "s": "#d9a776"}))
	# frames: dark near jamb, lit far jamb (it catches the room's light)
	tower(wx0, wx0 + 0.16, D_S - 0.1, D_S + 0.03, [y_sill, y_wtop], S({"n": "#3b2a1f", "e": "#7a5238", "w": "#262420", "s": "#3b2a1f",
		"t": "#3b2a1f", "b": "#3b2a1f"}))
	tower(wx1 - 0.16, wx1, D_S - 0.1, D_S + 0.03, [y_sill, y_sill + 0.8, y_sill + 1.6, y_wtop], S({"n": "#855f3b", "w": [[y_sill, "#a86e40"],
		[y_sill + 0.5, "#ce8046"], [y_sill + 1.5, "#bc7a49"], [y_wtop, "#7a5036"]], "e": "#3b2a1f", "s": "#855f3b", "t": "#3b2a1f", "b": "#3b2a1f"}))
	# counter along the room (front 1.6 m behind the glass), items on it
	var cnt := S({"t": "#eba364", "n": [[y0, "#6c3c16"], [y0 + 0.75, "#7f4d27"], [y0 + 0.9, "#5f3112"], [y0 + 0.967, "#9a6232"]],
		"w": "#7f4d27", "e": "#6c3c16", "s": "#5f3112", "b": "#4a3020"})
	tower(51.2, 55.9, 73.6, 74.2, [y0 + 0.02, y0 + 0.75, y0 + 0.9, y0 + 0.967], cnt)
	for it in [[52.3, 0.09, 0.2, "#5c3e26"], [54.9, 0.1, 0.24, "#6b4427"], [53.5, 0.07, 0.15, "#7a4a2a"]]:
		tower(it[0] - it[1], it[0] + it[1], 73.82, 73.98, [y0 + 0.96, y0 + 0.967 + it[2]], S({"all": it[3]}))
	# small light panel on the far end wall, dark corner post
	tower(wx1 - 0.03, wx1 + 0.2, 72.6, 73.0, [y0 + 1.75, y0 + 2.3], S({"all": "#bf8053"}))
	tower(wx1 - 0.07, wx1 + 0.2, d_back - 0.2, d_back + 0.07, [y0 + 0.01, y_ceil - 0.01], S({"all": "#7b4d2d"}))
	# two pendant lamps (glowing saucers on cords)
	for px in [52.5, 55.0]:
		var c: Vector3 = W(px, y0 + 2.35, 74.0)
		var ry := 0.135
		ellipsoid(c, Vector3(0.31, ry, 0.31), 6, 16, func(p: Vector3, _n: Vector3) -> Color:
			var t: float = clampf((p.y - c.y) / ry, -1.0, 1.0)
			return uf(stops([[-1.0, "#f0c088"], [-0.4, "#fbcf88"], [0.3, "#f6c98a"], [0.75, "#e8b97e"], [1.0, "#bf9466"]], t), p))
		tower(px - 0.018, px + 0.018, 73.982, 74.018, [y0 + 2.35 + ry * 0.8, y_ceil + 0.05], S({"all": "#3c2516"}))
	# door (far end): dark leaf with a transom band, in a light frame; the lit wall beside it is the lamp's painted wash (_lamp)
	var dx0 := 57.95
	var dx1 := 59.05
	var y_door: float = y0 + 2.58
	tower(dx0, dx1, D_S - 0.2, D_S + 0.03, [y0 + 0.01, y0 + 1.2, y_door - 0.3], S({"n": [[y0, "#433429"], [y0 + 1.2, "#4a3b30"],
		[y_door - 0.3, "#4b3d33"]], "all": "#33291f"}))
	tower(dx0, dx1, D_S - 0.2, D_S + 0.03, [y_door - 0.3, y_door], S({"n": "#262624", "all": "#262624"}))
	tower(dx1, dx1 + 0.07, D_S - 0.2, D_S + 0.05, [y0 + 0.01, y_door + 0.07], S({"n": "#7a6048", "all": "#3a2e23"}))
	tower(dx0 - 0.07, dx1 + 0.07, D_S - 0.2, D_S + 0.05, [y_door, y_door + 0.07], S({"n": "#6f5641", "all": "#3a2e23"}))
	# pilaster on the door's near side: lit front, dark side toward the viewer (the lamp's shadow)
	tower(57.36, dx0, D_S - 0.3, D_S + 0.15, [y0 + 0.01, y0 + 1.3, y0 + 2.9, y0 + 4.3], S({"n": [[y0, "#6a533b"], [y0 + 1.3, "#7f5d3f"],
		[y0 + 2.9, "#8b6242"], [y0 + 4.3, "#4a3d34"]], "w": [[y0, "#2a2826"], [y0 + 1.3, "#262627"], [y0 + 3.0, "#1c2023"]],
		"e": "#5f4a38", "t": "#26262a", "b": "#2a2826", "s": "#2a2826"}))
	# end pier's own pilaster next to slab A (scene 1's right pilaster), under the awning's end
	tower(48.6, 49.75, D_S - 0.3, D_S + 0.36, [y0 + 0.01, y0 + 1.6, y0 + 3.15], S({"n": [[y0, "#242426"], [y0 + 1.6, "#1b2023"],
		[y0 + 3.15, "#14151a"]], "w": "#0e1619", "e": "#252526", "t": "#14151a", "b": "#111a1f", "s": "#111a1f"}))
	_awning(49.7, 57.36)


## Hood plate + sloped shed awning with its fascia; both ends closed (the near end cap is the
## dark triangle scene 1 shows).
func _awning(x0: float, x1: float) -> void:
	var y0: float = Y_ST
	# hood plate on the wall
	tower(x0, x1, D_S - 0.3, D_S + 0.15, [y0 + 4.78, y0 + 6.04], S({"n": "#27343a", "w": [[y0 + 4.8, "#11181d"], [y0 + 6.0, "#1d272c"]],
		"e": "#1d272c", "t": "#2a353b", "b": "#11181d", "s": "#11181d"}))
	# shed: profile in (d, y): wall line, lip, fascia bottom, underside back to the wall
	var prof: Array = [Vector2(D_S - 0.2, y0 + 4.53), Vector2(D_S + 0.97, y0 + 3.38), Vector2(D_S + 0.97, y0 + 3.24), Vector2(D_S - 0.2, y0 + 3.62)]
	var sh := func(p: Vector3, n: Vector3) -> Color:
		var c: Color = Color("#2c3031")
		if n.x < -0.5:
			c = Color("#0e151b")                        # near end cap
		elif n.x > 0.5:
			c = Color("#3a332c")                        # far end cap, toward the lamp
		elif n.y < -0.3:
			c = Color("#5a3d28").lerp(Color("#2a2420"), clampf((-p.z - D_S) / 0.97, 0.0, 1.0))   # underside, lit by the window
		elif n.y < 0.3:
			c = Color("#232426")                        # fascia
		else:
			c = Color("#2c3031").lerp(Color("#3d362e"), clampf((p.x - 55.0) / 2.4, 0.0, 1.0))    # slope, warm at the lamp end
		return uf(c, p)
	_extrude_x(prof, x0, x1, sh, -1)
	# faint highlight along the near end's sloped edge
	b.quad(W(x0 - 0.012, y0 + 4.53, D_S - 0.2), W(x0 - 0.012, y0 + 3.38, D_S + 0.97), W(x0 - 0.012, y0 + 3.33, D_S + 0.95),
		W(x0 - 0.012, y0 + 4.47, D_S - 0.2), S({"all": "#262e32"}), Vector3(-1, 0, 0))


## Gooseneck wall lamp (scene 1's, same size): wall plate, arm, neck, dark dome, glowing lens;
## its painted wash on the wall and a tight halo.
func _lamp() -> void:
	var x: float = LAMP_X
	var dark := S({"all": "#1a1f24"})
	# wall plate
	tower(x - 0.11, x + 0.11, D_S - 0.2, D_S + 0.06, [LAMP_Y + 0.19, LAMP_Y + 0.68], S({"all": "#151a1e"}))
	# arm: arc in the plane x = LAMP_X from the plate out over the street
	var arc: Array = [Vector2(0.03, 0.62), Vector2(0.05, 0.74), Vector2(0.1, 0.85), Vector2(0.19, 0.94), Vector2(0.31, 0.99),
		Vector2(0.44, 1.0), Vector2(0.54, 0.96), Vector2(0.6, 0.88), Vector2(0.64, 0.74)]
	for i in range(arc.size() - 1):
		b.beam(W(x, LAMP_Y + arc[i].y, D_S + arc[i].x), W(x, LAMP_Y + arc[i + 1].y, D_S + arc[i + 1].x), 0.06, 0.06, dark)
	# neck
	tower(x - 0.06, x + 0.06, LAMP_D - 0.06, LAMP_D + 0.06, [LAMP_Y + 0.42, LAMP_Y + 0.76], S({"all": "#171b21"}))
	# dome (upper half) and lens bowl (lower half)
	var cs: Vector3 = W(x, LAMP_Y + 0.16, LAMP_D)
	ellipsoid(cs, Vector3(0.43, 0.3, 0.43), 6, 28, func(p: Vector3, _n: Vector3) -> Color:
		var t: float = clampf((p.y - cs.y) / 0.3, 0.0, 1.0)
		return uf(stops([[0.0, "#190e04"], [0.18, "#151519"], [0.4, "#171c24"], [1.0, "#1d2026"]], t), p), 0.0, 90.0)
	ellipsoid(cs, Vector3(0.42, 0.16, 0.42), 6, 28, func(p: Vector3, _n: Vector3) -> Color:
		var t: float = clampf((cs.y - p.y) / 0.16, 0.0, 1.0)
		return stops([[0.0, "#e9d6b2"], [0.3, "#efd6a8"], [0.6, "#e6c896"], [0.85, "#b39a70"], [1.0, "#8c7552"]], t), -90.0, 0.0)
	# tight halo round the lens: nested additive shells (reads the same from every side)
	var hc: Vector3 = W(x, LAMP_Y - 0.1, LAMP_D)
	for k in 14:
		var f: float = float(k) / 13.0
		_glow_shell(hc, lerpf(0.1, 0.56, f), Color(1.0, 0.66, 0.34, 0.03 * pow(1.0 - f, 1.6) + 0.002))
	# wash on the wall under the lamp: alpha paint just in front of the wall, door and frames
	var vo: Vector3 = b.view_origin
	b.view_origin = W(LAMP_X, LAMP_Y, 1000.0)
	var nx := 48
	var ny := 26
	var gx0 := 57.96
	var gx1 := 63.9
	var gy0: float = Y_ST + 0.02
	var gy1: float = LAMP_Y + 1.3
	for i in nx:
		for j in ny:
			var pts := PackedVector3Array()
			var cols: Array = []
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var p: Vector3 = W(lerpf(gx0, gx1, float(q[0]) / nx), lerpf(gy0, gy1, float(q[1]) / ny), D_S + 0.062)
				var cc: Color = uf(stops([[-0.6, "#b98250"], [0.0, "#aa7546"], [1.6, "#a27246"], [3.9, "#73583d"]], LAMP_Y - p.y), p)
				cc.a = wash_k(p.x, p.y)
				pts.append(p)
				cols.append(cc)
			b.overlay_poly(pts, cols, 1.0, 1.0)
	b.view_origin = vo


## additive sphere shell (uniform strength)
func _glow_shell(c: Vector3, r: float, colr: Color) -> void:
	var nlat := 8
	var nlon := 20
	for i in nlat:
		var t0: float = lerpf(-PI * 0.5, PI * 0.5, float(i) / nlat)
		var t1: float = lerpf(-PI * 0.5, PI * 0.5, float(i + 1) / nlat)
		for k in nlon:
			var p0: float = TAU * float(k) / nlon
			var p1: float = TAU * float(k + 1) / nlon
			var a := c + Vector3(cos(t0) * cos(p0), sin(t0), cos(t0) * sin(p0)) * r
			var bb := c + Vector3(cos(t0) * cos(p1), sin(t0), cos(t0) * sin(p1)) * r
			var cc := c + Vector3(cos(t1) * cos(p1), sin(t1), cos(t1) * sin(p1)) * r
			var dd := c + Vector3(cos(t1) * cos(p0), sin(t1), cos(t1) * sin(p0)) * r
			if a.distance_to(bb) > 1e-6:
				b.glow_poly(PackedVector3Array([a, bb, cc]), [colr], 1.0, 0.5)
			if cc.distance_to(dd) > 1e-6:
				b.glow_poly(PackedVector3Array([a, cc, dd]), [colr], 1.0, 0.5)


## C: the fin block. The walkway wall's language: wide shallow fins, light slate and warm grey,
## on a dark wall; darker toward the street, lighter up the wall.
func _block_c() -> void:
	var x0 := 61.0
	var x1 := 84.0
	var top := 118.0
	var tone := {"n": [[2.0, "#1b2225"], [9.0, "#1a2225"], [13.0, "#162024"], [24.0, "#141f23"], [60.0, "#131b1f"]], "w": "#10181e",
		"e": "#121b21", "s": "#0f161c", "t": "#0e161b", "b": "#0e151b"}
	tower(x0, x1, D_ROW_S, D_S, levels(-600.0, top), S(tone))
	tower(x0 + 2.0, x1 - 2.0, D_ROW_S + 2.0, D_S - 2.0, [top - 0.5, top + 10.0], S(tone))
	tower(x0 + 5.0, x1 - 5.0, D_ROW_S + 4.5, D_S - 4.5, [top + 9.5, top + 20.0], S(tone))
	var light := S({"n": [[2.0, "#364244"], [10.0, "#354346"], [24.0, "#364447"], [60.0, "#344245"]], "w": "#141d22", "e": "#1b2529",
		"t": "#414e51", "b": "#111a1f", "s": "#0f161c"})
	var warm := S({"n": [[2.0, "#343a38"], [8.0, "#323a39"], [11.0, "#353e3c"], [15.0, "#3a4342"], [20.0, "#3f4845"], [27.0, "#484d4a"],
		[60.0, "#4a4f4b"]], "w": "#141d22", "e": "#1e2729", "t": "#2a353b", "b": "#111a1f", "s": "#0f161c"})
	# [x0, x1, kind, top]: warm-grey fins beside the lamp bay (scene 1's G fins), light slate fins
	# further on. Their tops step up along the street (scene 1: the fin tops under blade B).
	for f in [[64.0, 65.4, 1, 18.0], [66.2, 67.6, 1, 20.6], [68.4, 69.8, 1, 23.2], [70.6, 72.0, 1, 25.8], [73.6, 76.4, 0, 31.0],
			[79.0, 82.2, 0, 38.0]]:
		fin("n", f[0], f[1], D_S, 0.12, -30.0, f[3], warm if f[2] == 1 else light)
	lit("n", 77.2, 78.2, 12.5, 18.5, D_S, amber(5, 0.85))
	lit("n", 77.2, 78.2, 26.0, 32.0, D_S, amber(5, 0.7))
	# west face above the shop block and east face above block D
	var pil := S({"all": "#141d22", "w": "#131c21", "e": "#172127", "t": "#0e161b"})
	for a in [[63.0, 65.0], [67.4, 69.4], [71.8, 73.8]]:
		fin("w", a[0], a[1], x0, 0.2, 64.0, top, pil)
		fin("e", a[0], a[1], x1, 0.2, 92.0, top, pil)


## D: slate pilaster block along the lower deck (scene 1's "left building" behind the junction):
## frontal slate pilasters with dark slots, a dark doorway on the lower deck.
func _block_d() -> void:
	var x0 := 84.0
	var x1 := 112.0
	var top := 88.0
	var tone := {"n": [[0.0, "#152229"], [20.0, "#111b21"], [60.0, "#101b23"]], "w": "#111a21", "e": "#16232a", "s": "#0f161c",
		"t": "#0e161b", "b": "#0e151b"}
	tower(x0, x1, D_ROW_S, D_S, levels(-600.0, top), S(tone))
	tower(x0 + 2.5, x1 - 2.5, D_ROW_S + 2.0, D_S - 2.0, [top - 0.5, top + 8.0], S(tone))
	tower(x0 + 7.0, x1 - 7.0, D_ROW_S + 4.5, D_S - 4.5, [top + 7.5, top + 22.0], S(tone))
	var slate := S({"n": [[0.0, "#24333b"], [12.0, "#22323a"], [30.0, "#20303a"], [70.0, "#1f2e35"]], "w": "#16222a", "e": "#1b2a32",
		"t": "#2a383e", "b": "#111a1f", "s": "#0f161c"})
	var xs: Array = [84.6, 86.4, 87.2, 90.4, 91.2, 92.6, 93.6, 97.4, 98.6, 99.8, 100.6, 104.2, 105.0, 107.0, 107.8, 111.4]
	for i in range(0, xs.size(), 2):
		fin("n", xs[i], xs[i + 1], D_S, 0.3, -30.0, top - 4.0 - 3.0 * float(i % 4), slate)
	# east face (the block's end): the same pilasters
	for a in [[62.6, 65.4], [66.4, 67.6], [68.6, 72.2], [73.2, 75.2]]:
		fin("e", a[0], a[1], x1, 0.3, -30.0, top - 6.0, slate)
	# doorway on the lower deck (the way on into the block): slate frame, dark leaf
	var y0: float = Y_LO
	tower(94.2, 96.4, D_S - 0.3, D_S + 0.32, [y0 + 0.01, y0 + 3.1], S({"n": "#2a383e", "w": "#16222a", "e": "#1b2a32", "t": "#3a464b",
		"b": "#111a1f", "s": "#0f161c"}))
	tower(94.55, 96.05, D_S - 0.3, D_S + 0.34, [y0 + 0.02, y0 + 2.7], S({"all": "#0e151b"}))


# =====================================================================================
# north side
# =====================================================================================

## N1: the near-black tower standing in the canyon north of the terrace (it crops the frame's
## left edge from the end of the street). South face toward the street: pilasters, tall lit strips.
func _tower_n1() -> void:
	var x0 := 54.0
	var x1 := 70.0
	var d0 := 96.0
	var d1 := 122.0
	var top := 140.0
	var tone := {"s": "#111a20", "w": "#10171d", "e": "#131c22", "n": [[-20.0, "#1b272e"], [60.0, "#16222a"]], "t": "#0e151b", "b": "#0e151b"}
	tower(x0, x1, d0, d1, levels(-600.0, top), S(tone))
	tower(x0 + 1.6, x1 - 1.6, d0 + 2.0, d1 - 2.0, [top - 0.5, top + 10.0], S(tone))
	tower(x0 + 4.0, x1 - 4.0, d0 + 5.0, d1 - 5.0, [top + 9.5, top + 24.0], S(tone))
	var pil := S({"s": [[0.0, "#151f25"], [30.0, "#17232b"]], "w": [[0.0, "#141e25"], [40.0, "#16222b"]], "e": "#17222b",
		"n": [[-20.0, "#202d35"], [60.0, "#1b2830"]], "t": "#0e151b", "b": "#0e151b"})
	for a in [[54.5, 56.3], [59.2, 60.6], [64.2, 65.6], [68.0, 69.6]]:
		fin("s", a[0], a[1], d0, 0.2, -40.0, top, pil)
		fin("n", a[0], a[1], d1, 0.2, -40.0, top, pil)
	for a in [[97.0, 99.4], [102.4, 104.4], [107.8, 109.8], [113.2, 115.2], [118.6, 121.0]]:
		fin("w", a[0], a[1], x0, 0.25, -40.0, top, pil)
		fin("e", a[0], a[1], x1, 0.25, -40.0, top, pil)
	lit("s", 61.9, 62.9, 10.6, 17.2, d0, amber(5, 0.95))
	lit("s", 66.3, 67.3, 14.0, 20.6, d0, amber(5, 0.8))
	lit("s", 57.2, 58.2, 24.0, 30.6, d0, amber(5, 0.72))
	lit("w", 105.5, 106.7, 16.0, 22.6, x0, amber(5, 0.75))
	lit("e", 100.2, 101.4, 6.0, 12.6, x1, amber(5, 0.7))
	lit("n", 61.9, 62.9, 20.0, 26.6, d1, amber(5, 0.6))


## N2: the bridge's north abutment tower. Mid-tone slate, pilasters, a dark portal where the
## bridge lands.
func _tower_n2() -> void:
	var x0 := 94.0
	var x1 := 118.0
	var d0 := D_BR_N
	var d1 := 142.0
	var top := 96.0
	var tone := {"s": [[-40.0, "#1a272d"], [20.0, "#16232a"], [70.0, "#15222a"]], "w": [[-40.0, "#1d2b33"], [30.0, "#182630"]],
		"e": "#1c2a32", "n": "#22323a", "t": "#111a21", "b": "#0e151b", "deep": [0.0, 240.0, 0.92]}
	tower(x0, x1, d0, d1, levels(-600.0, top), S(tone))
	tower(x0 + 2.5, x1 - 2.5, d0 + 2.5, d1 - 2.5, [top - 0.5, top + 12.0], S(tone))
	tower(x0 + 6.5, x1 - 6.5, d0 + 6.5, d1 - 6.5, [top + 11.5, top + 30.0], S(tone))
	tower(x0 + 10.6, x1 - 10.6, d0 + 11.6, d1 - 11.6, [top + 29.5, top + 52.0], S(tone))
	var pil := S({"s": [[-40.0, "#22313a"], [30.0, "#1e2d35"]], "w": [[-40.0, "#27373f"], [30.0, "#22323a"]], "e": "#22323a",
		"n": "#293a42", "t": "#111a21", "b": "#0e151b", "deep": [0.0, 240.0, 0.92]})
	for a in [[94.8, 97.6], [106.6, 109.0], [110.4, 112.8], [114.4, 117.2]]:
		fin("s", a[0], a[1], d0, 0.3, -60.0, top - 5.0, pil)
		fin("n", a[0], a[1], d1, 0.3, -60.0, top - 5.0, pil)
	for a in [[117.2, 120.4], [122.2, 124.6], [126.4, 128.8], [130.6, 133.0], [134.8, 137.2], [138.8, 141.2]]:
		fin("w", a[0], a[1], x0, 0.3, -60.0, top - 5.0, pil)
		fin("e", a[0], a[1], x1, 0.3, -60.0, top - 5.0, pil)
	# portal at the bridge: slate frame, dark opening, dim transom
	tower(X_BR - 0.4, X_LO_E + 0.4, d0 - 0.4, d0 + 0.3, [Y_LO - 0.3, Y_LO + 4.0], S({"s": "#27373f", "w": "#1d2b33", "e": "#22323a",
		"t": "#33434a", "b": "#111a21", "n": "#111a21"}))
	tower(X_BR + 0.9, X_LO_E - 0.9, d0 - 0.42, d0 + 0.3, [Y_LO + 0.01, Y_LO + 3.0], S({"all": "#0e151b"}))
	lit("s", X_BR + 1.0, X_LO_E - 1.0, Y_LO + 3.1, Y_LO + 3.6, d0 - 0.4, {"color": "#8a5a3b", "cols": 4, "rows": 1, "bar": 0.03,
		"top_dim": 0.1, "bottom_boost": 0.0, "mullion": 0.2})
	lit("w", 128.95, 130.45, 30.0, 40.0, x0, amber(6, 0.6))
	lit("s", 102.0, 103.2, 22.0, 30.0, d0, amber(6, 0.6))


# =====================================================================================
# far layers: deco towers east and north-east, lighter and hazier with distance
# =====================================================================================

## Deco tower: shaft, two setbacks, a spire or fin; pilaster strips on all four faces; pale slit
## windows on the west and north faces. base = the shaft's west-face tone.
func deco_tower(x0: float, x1: float, d0: float, d1: float, top: float, base: String, o: Dictionary = {}) -> void:
	var c: Color = Color(base)
	var hz: Color = Color("#3c5461")
	var low: Color = c.lerp(hz, float(o.get("low", 0.45)))
	var y_low: float = float(o.get("y_low", -30.0))
	var dp: Array = [y_low, float(o.get("deep", 160.0)), 0.95]
	var mk := func(k: float) -> Dictionary:
		var w0: Color = c.lerp(Color("#0e151b"), -k) if k < 0.0 else c.lerp(hz, k)
		return {"w": [[y_low, low], [top * 0.5, w0], [top, w0.darkened(0.05)]], "n": [[y_low, low.lightened(0.02)], [top, w0.lightened(0.035)]],
			"s": [[y_low, low.darkened(0.05)], [top, w0.darkened(0.14)]], "e": [[y_low, low], [top, w0.darkened(0.07)]],
			"t": w0.darkened(0.2), "b": w0.darkened(0.2), "deep": dp}
	var wall: Callable = S(mk.call(0.0))
	var pil: Callable = S(mk.call(float(o.get("pil_k", 0.2))))
	var sx: float = (x1 - x0)
	var sd: float = (d1 - d0)
	var y1: float = top * float(o.get("shaft", 0.7))
	var y2: float = top * float(o.get("set", 0.86))
	tower(x0, x1, d0, d1, levels(-600.0, y1), wall)
	tower(x0 + sx * 0.14, x1 - sx * 0.14, d0 + sd * 0.14, d1 - sd * 0.14, [y1 - 0.5, y2], wall)
	tower(x0 + sx * 0.29, x1 - sx * 0.29, d0 + sd * 0.29, d1 - sd * 0.29, [y2 - 0.5, top], wall)
	if o.get("spire", true):
		b.spire((x0 + x1) * 0.5, (d0 + d1) * 0.5, top - 0.5, minf(sx, sd) * 0.09, top + float(o.get("spire_h", top * 0.32)), wall)
	var n: int = int(o.get("pil", 4))
	var pr: float = float(o.get("proud", 0.5))
	# wings: lower masses against the north / south side, [side, width, height share, x inset share]
	for wg in o.get("wings", []):
		var wd: float = float(wg[1])
		var wy: float = top * float(wg[2])
		var ix: float = sx * float(wg[3])
		var a0: float = d1 - 0.3 if String(wg[0]) == "n" else d0 - wd
		var a1: float = a0 + wd + 0.3
		tower(x0 + ix, x1 - ix, a0, a1, levels(-600.0, wy), wall)
		tower(x0 + ix + sx * 0.1, x1 - ix - sx * 0.1, a0 + wd * 0.2, a1 - wd * 0.2, [wy - 0.5, wy + top * 0.07], wall)
		fin("w", a0 + wd * 0.3, a0 + wd * 0.75, x0 + ix, pr, y_low - 60.0, wy * 0.92, pil)
		fin("e", a0 + wd * 0.3, a0 + wd * 0.75, x1 - ix, pr, y_low - 60.0, wy * 0.92, pil)
	# pilaster strips: n per face, running up the shaft; the gaps between them hold the slits
	for i in n:
		var f0: float = (float(i) + 0.22) / n
		var f1: float = (float(i) + 0.78) / n
		fin("w", d0 + sd * f0, d0 + sd * f1, x0, pr, y_low - 60.0, y1 + (y2 - y1) * 0.45, pil)
		fin("e", d0 + sd * f0, d0 + sd * f1, x1, pr, y_low - 60.0, y1 + (y2 - y1) * 0.45, pil)
		fin("n", x0 + sx * f0, x0 + sx * f1, d1, pr, y_low - 60.0, y1 + (y2 - y1) * 0.45, pil)
		fin("s", x0 + sx * f0, x0 + sx * f1, d0, pr, y_low - 60.0, y1 + (y2 - y1) * 0.45, pil)
	# pale slits (far windows are grey-blue, not amber): small stacked panes in the gaps between
	# the pilasters. r = [face, bay index, y of the lowest pane, how many, warm 0..1]
	var rows: Array = o.get("slits", [])
	for r in rows:
		var i2: int = int(r[1])
		var gm: float = (float(i2) + 1.0) / n
		var warm_k: float = float(r[4]) if r.size() > 4 else 0.0
		var sc: Color = c.lerp(Color("#8c9092"), float(o.get("slit", 0.42))).lerp(Color("#a08a72"), warm_k)
		var st := {"color": sc, "cols": 1, "rows": 1, "bar": 0.0, "top_dim": 0.12, "bottom_boost": 0.1, "mullion": 0.5}
		var hw: float = float(o.get("slit_w", 0.34))
		for k in int(r[3]):
			var ya: float = float(r[2]) + 3.3 * k
			if String(r[0]) == "w":
				_pane("w", d0 + sd * gm - hw, d0 + sd * gm + hw, ya, ya + 2.4, x0, st)
			elif String(r[0]) == "n":
				_pane("n", x0 + sx * gm - hw, x0 + sx * gm + hw, ya, ya + 2.4, d1, st)
			elif String(r[0]) == "s":
				_pane("s", x0 + sx * gm - hw, x0 + sx * gm + hw, ya, ya + 2.4, d0, st)


## bare pane 4 cm off a wall (far towers: no frame needed at that size)
func _pane(face: String, a0: float, a1: float, y0: float, y1: float, wall: float, style: Dictionary) -> void:
	var e := 0.08
	var out := Vector3.ZERO
	var bl := Vector3.ZERO
	var br := Vector3.ZERO
	match face:
		"n":
			out = Vector3(0, 0, -1)
			bl = W(a1, y0, wall + e)
			br = W(a0, y0, wall + e)
		"s":
			out = Vector3(0, 0, 1)
			bl = W(a0, y0, wall - e)
			br = W(a1, y0, wall - e)
		"w":
			out = Vector3(-1, 0, 0)
			bl = W(wall - e, y0, a1)
			br = W(wall - e, y0, a0)
	var tr := Vector3(br.x, y1, br.z)
	var tl := Vector3(bl.x, y1, bl.z)
	var vo: Vector3 = b.view_origin
	b.view_origin = (bl + tr) * 0.5 + out * 1000.0
	b.window(bl, br, tr, tl, style)
	b.view_origin = vo


func _far_towers() -> void:
	# F1: the tall setback tower of this canvas (scene 1's central tower): dark mid slate
	deco_tower(150.0, 170.0, 96.0, 114.0, 66.0, "#22343f", {"low": 0.4, "pil": 4, "spire_h": 20.0, "slit_w": 0.4, "shaft": 0.66, "set": 0.84,
		"wings": [["n", 7.0, 0.5, 0.12], ["s", 6.0, 0.36, 0.16]],
		"slits": [["w", 0, 33.0, 3, 0.5], ["w", 1, 30.0, 4, 0.6], ["w", 2, 33.0, 3, 0.5], ["w", 1, 6.0, 2], ["w", 0, -8.0, 2], ["w", 2, 14.0, 2],
		["s", 1, 20.0, 3], ["n", 1, 24.0, 3]]})
	# F2: block north-east behind N1 / N2
	deco_tower(136.0, 154.0, 126.0, 146.0, 48.0, "#293c49", {"low": 0.45, "pil": 3, "spire": false, "wings": [["s", 6.0, 0.6, 0.1]],
		"slits": [["w", 0, 20.0, 2], ["w", 1, 4.0, 2], ["s", 0, 14.0, 2]]})
	# F3: on the street's axis, lower, broad and lighter: closes the view east
	deco_tower(192.0, 216.0, 72.0, 92.0, 46.0, "#2c414e", {"low": 0.5, "pil": 4, "spire_h": 9.0, "shaft": 0.7, "set": 0.86,
		"wings": [["n", 9.0, 0.56, 0.1], ["s", 8.0, 0.7, 0.14]],
		"slits": [["w", 1, 16.0, 2], ["w", 2, 2.0, 2], ["w", 0, 18.0, 2], ["w", 0, -12.0, 2], ["w", 2, -4.0, 1]]})
	# F4: tall and far in the north-east
	deco_tower(226.0, 250.0, 108.0, 130.0, 84.0, "#314754", {"low": 0.5, "pil": 4, "spire_h": 24.0, "wings": [["n", 8.0, 0.62, 0.1], ["s", 8.0, 0.5, 0.1]],
		"slits": [["w", 1, 40.0, 4], ["w", 0, 10.0, 2], ["w", 2, 24.0, 2]]})
	# F5: far block right of the axis, the lightest
	deco_tower(236.0, 258.0, 64.0, 84.0, 34.0, "#364d5a", {"low": 0.5, "pil": 4, "spire": false, "shaft": 0.66, "wings": [["n", 7.0, 0.5, 0.1]],
		"slits": [["w", 1, 8.0, 2], ["w", 2, 16.0, 2]]})
	# F6: slim tower between F1 and F3, mid distance
	deco_tower(172.0, 184.0, 124.0, 136.0, 58.0, "#2b3f4c", {"low": 0.45, "pil": 2, "spire_h": 14.0,
		"slits": [["w", 0, 26.0, 3], ["w", 0, 6.0, 2]]})
