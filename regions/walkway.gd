extends RefCounted
## WALKWAY: the main walkway (floor, railing, slab edge) and the massive supports below it.
## Concept area u 760-1400, v 500-941 (minus the shop facade). All px = reference/concept.jpg.
##
## 3D reading of the painting (lit faces face -X = toward the chasm, front faces +Z are dark):
##   * floor slab y = 0 with a thin light edge trim (0.15 m far -> 0.12 m near) along a slightly
##     skewed near edge (x 14.85 at d 60 -> x 16.2 at d 19): the painter's floor edge does not
##     converge exactly on the vanishing point, so the edge follows the concept line instead of
##     x = 14.77. Published as anchors (see _publish) for the nav / people authors.
##   * railing posts stand on that edge at the painted u positions; the top / mid rails follow
##     the painted lines, so the railing tapers from ~1.15 m (far) to ~0.65 m (near) - forced
##     perspective, the painting draws the near railing low.
##   * an edge beam (~2 m deep, lit -X face) spans between three piers P1, P2, P3. Each pier has
##     an upper "block" (lit -X face, dark front face), a haunch that steps inward (+X) and a
##     column that falls into the abyss (lit -X face, medium front face).
##   * a junction pier PJ at the far end, the dark lower wall of the building behind (x ~ 25.5)
##     and the lit windows low in the frame.

# ------------------------------------------------------------------ concept lines v = m*u + c
const FE := Vector2(0.30931, 286.22)   # floor near edge = top of the light trim: SE minus the
                                       # painted trim height 2.6 px (u 790) .. 6.2 px (u 1395)
const SE := Vector2(0.31531, 284.08)   # bottom of the trim = slab edge (12 sub-px edges, rms 0.3)
# (straight-line fits of the rails, for reference: top v = 0.28595 u + 285.09 (rms 0.9 px),
#  mid v = 0.30002 u + 285.84 (rms 0.4 px); the rails are built from TOP_V / MID_V below)

# railing post centres (u, ink centroid between the rails) measured on the concept
const POSTS_U := [771.28, 798.73, 825.42, 853.84, 884.03, 914.74, 946.96, 981.49, 1018.28, 1057.92,
	1103.19, 1152.67, 1206.01, 1262.50, 1321.67, 1385.24]

const D_NEAR := 15.0     # floor continues behind the right edge buildings
const D_FAR := 64.0      # junction (left bridge far edge 63.4)
const D_BACK := 77.0     # floor at the junction runs back to the end wall (v ~ 508)
const X_WALL := 25.5     # floor runs under the walls of right_upper / shop
const Y_UNDER := -0.07   # top of everything under the slab (hidden behind the trim)

# colors sampled on the concept (final, after fog)
const C_FLOOR := "#3b3f42"      # unlit floor u 880-960 v 535-560
const C_BEAM := "#212c30"       # edge beam -X face (u 950 v 590-630; B1 #212c32, B3 #1f2a2e)
const C_BLOCK1 := "#243137"     # pier P1 upper block -X face (850,600)
const C_BLOCK2 := "#293436"     # pier P2 upper block -X face (1060,680)
const C_P3 := "#233036"         # pier P3 -X face (1300,800)
const C_PFRONT := "#141d22"     # pier front faces (dark gaps 879-902 / 1092-1122)
const C_WALL := "#111a21"       # lower building wall in deep shadow

var b


func build(builder) -> void:
	b = builder
	var prev_light: float = b.light
	b.light = 0.0               # the shop lamps must not paint anything under the slab
	build_floor()
	build_trim()
	build_railing()
	build_lower_wall()
	build_edge_beams()
	build_pier_p1()
	build_pier_p2()
	build_pier_p3()
	build_pier_junction()
	build_windows()
	_publish()
	b.light = prev_light


# =====================================================================================
# helpers: concept lines <-> 3D
# =====================================================================================

static func _k(line: Vector2) -> float:
	return 530.0 * line.x + line.y - 440.0


## x of the point at height y and depth d that projects onto the concept line v = m u + c
static func line_x(line: Vector2, y: float, d: float) -> float:
	return ((5.2 - y) * 1000.0 - _k(line) * d) / (1000.0 * line.x)


## y of the point at (x, d) that projects onto the concept line
static func line_y(line: Vector2, x: float, d: float) -> float:
	return 5.2 - line.x * x - _k(line) * d / 1000.0


## floor near edge x at depth d (y = 0)
static func edge_x(d: float) -> float:
	return line_x(FE, 0.0, d)


## bottom of the light trim at depth d (on the floor edge plane)
static func trim_y(d: float) -> float:
	return line_y(SE, edge_x(d), d)


## depth at which the floor edge projects to column u
static func edge_d(u: float) -> float:
	# 530 + 1000 * edge_x(d) / d = u  ->  d = 1000*5.2/m / (u - 530 + k/m)
	return (5200.0 / FE.x) / (u - 530.0 + _k(FE) / FE.x)


## depth at which a face set `inset` m inboard of the floor edge (x = edge_x(d) + inset)
## projects to column u
static func edge_d_in(u: float, inset: float) -> float:
	return (5200.0 / FE.x + inset * 1000.0) / (u - 530.0 + _k(FE) / FE.x)


## final color target at point p (compensates the fog)
func uf(col, p: Vector3) -> Color:
	return b.unfog(col, p)


# =====================================================================================
# floor + edge trim
# =====================================================================================

func build_floor() -> void:
	var y := 0.0
	var pts := PackedVector3Array([
		b.Wd(edge_x(D_NEAR), y, D_NEAR),
		b.Wd(X_WALL, y, D_NEAR),
		b.Wd(X_WALL, y, D_BACK),
		b.Wd(14.8, y, D_BACK),
		b.Wd(14.8, y, D_FAR),
		b.Wd(edge_x(D_FAR), y, D_FAR),
	])
	var col: Color = uf(C_FLOOR, b.Wd(19.0, 0.0, 40.0))
	b.poly(pts, {"all": col, "light": 1.0}, Vector3.UP)


## The light trim on the slab's outer face: top = floor edge (FE), bottom = slab edge (SE).
## It faces away from the shop lamps, so its warm tint in the lamp pool is painted: the target
## color follows the concept along u (brightest trim pixels, unlit #4c5154 .. warm #605750).
const TRIM_STOPS := [[760.0, "#50575b"], [850.0, "#4c5357"], [900.0, "#50565a"], [950.0, "#52575a"],
	[1000.0, "#5d5955"], [1050.0, "#625850"], [1100.0, "#605a56"], [1150.0, "#5d595a"], [1200.0, "#545453"],
	[1250.0, "#504f4e"], [1300.0, "#484a48"], [1350.0, "#474c4f"], [1395.0, "#414a4e"], [1700.0, "#414a4e"]]


static func _stops_at(stops: Array, u: float) -> Color:
	if u <= float(stops[0][0]):
		return Color(String(stops[0][1]))
	for i in range(stops.size() - 1):
		var u0: float = stops[i][0]
		var u1: float = stops[i + 1][0]
		if u <= u1:
			return Color(String(stops[i][1])).lerp(Color(String(stops[i + 1][1])), (u - u0) / (u1 - u0))
	return Color(String(stops[stops.size() - 1][1]))


func build_trim() -> void:
	var fn := func(p: Vector3, _n: Vector3) -> Color:
		return b.unfog(_stops_at(TRIM_STOPS, b.proj(p).x), p)
	# segment it so the color stops are honoured: depths from the junction (D_FAR, u ~760)
	# every 10 px of u to u 1400, then on to D_NEAR behind the right edge buildings
	var ds: Array = [D_FAR]
	for k in range(78, 141):
		ds.append(edge_d(float(k) * 10.0))
	ds.append(D_NEAR)
	for i in range(ds.size() - 1):
		var d0: float = ds[i]
		var d1: float = ds[i + 1]
		b.quad(b.Wd(edge_x(d0), 0.0, d0), b.Wd(edge_x(d1), 0.0, d1), b.Wd(edge_x(d1), trim_y(d1), d1),
			b.Wd(edge_x(d0), trim_y(d0), d0), fn)
	# 1 px shadow line under the trim where it crosses P3's dark front face (concept u 1350-1400:
	# #090e12 / #0e171c right below the trim)
	var da: float = edge_d(1349.0)
	var dz: float = D_NEAR
	var sh := {"all": Color("#0b1115"), "fog": 0.0, "light": 0.0}
	b.quad(b.Wd(edge_x(da) - 0.005, trim_y(da), da), b.Wd(edge_x(dz) - 0.005, trim_y(dz), dz),
		b.Wd(edge_x(dz) - 0.005, trim_y(dz) - 1.1 * dz / 1000.0, dz), b.Wd(edge_x(da) - 0.005, trim_y(da) - 1.1 * da / 1000.0, da), sh)
	# thin slab body behind the trim (closes the floor from below, never seen)
	b.quad(b.Wd(edge_x(D_NEAR), trim_y(D_NEAR), D_NEAR), b.Wd(edge_x(D_FAR), trim_y(D_FAR), D_FAR),
		b.Wd(X_WALL, trim_y(D_FAR), D_FAR), b.Wd(X_WALL, trim_y(D_NEAR), D_NEAR), {"all": "#0c1114", "fog": 0.0}, Vector3.DOWN)


# =====================================================================================
# railing
# =====================================================================================

## Painted rail heights at each post (concept px, dark-line centroid; least-squares polyline
## with knots at the posts, rms 0.45 px top / 0.15 px mid). The painted top rail sags by up to
## 2 px against a straight line, so the rails are built segment by segment.
const TOP_V := [508.0, 515.0, 521.44, 529.51, 537.14, 545.32, 554.87, 565.93, 577.68, 589.53,
	602.04, 615.73, 630.59, 646.47, 663.23, 680.43]
const MID_V := [517.70, 525.70, 533.73, 542.03, 550.75, 560.02, 570.00, 580.68, 592.01, 604.26,
	617.73, 632.43, 648.16, 664.98, 682.76, 701.04]


## The painted railing is dark gray away from the shop and a saturated dark red-brown inside the
## lamp pool (concept darkest rail pixels: #1f2326 @ u 900, #190000 @ 1080, #2d1000 @ 1200,
## #191514 @ 1350; posts #1b1310 @ 1018, #1f140e @ 1103, #15100d @ 1206). Painted per vertex
## instead of lit, so the shop lamps do not have to reproduce it.
const RAIL_STOPS := [[760.0, "#1b1f22"], [960.0, "#1b1f22"], [1000.0, "#100e0c"], [1040.0, "#140400"],
	[1080.0, "#1a0500"], [1200.0, "#1c0700"], [1250.0, "#1a100c"], [1300.0, "#120d09"], [1350.0, "#131213"],
	[1700.0, "#131213"]]
const POST_STOPS := [[760.0, "#0e1114"], [960.0, "#101316"], [1018.0, "#1b1310"], [1103.0, "#1f140e"],
	[1152.0, "#1d1614"], [1206.0, "#15100d"], [1262.0, "#18191b"], [1321.0, "#18161b"], [1385.0, "#13181b"],
	[1700.0, "#13181b"]]


const TOP_PX := [[770.0, 1.2], [850.0, 1.6], [1000.0, 1.9], [1100.0, 2.4], [1400.0, 2.3], [1700.0, 2.3]]
const MID_PX := [[770.0, 1.1], [900.0, 1.2], [1000.0, 0.9], [1400.0, 0.85], [1700.0, 0.85]]


static func _stops_f(stops: Array, u: float) -> float:
	if u <= float(stops[0][0]):
		return float(stops[0][1])
	for i in range(stops.size() - 1):
		var u0: float = stops[i][0]
		var u1: float = stops[i + 1][0]
		if u <= u1:
			return lerpf(float(stops[i][1]), float(stops[i + 1][1]), (u - u0) / (u1 - u0))
	return float(stops[stops.size() - 1][1])


func build_railing() -> void:
	var shade := func(p: Vector3, _n: Vector3) -> Color:
		return b.unfog(_stops_at(RAIL_STOPS, b.proj(p).x), p)
	var post_shade := func(p: Vector3, _n: Vector3) -> Color:
		return b.unfog(_stops_at(POST_STOPS, b.proj(p).x), p)
	var off := 0.03   # posts sit just outside the trim (fascia mounted)
	var top_pts: Array = []   # Vector3(x, y, depth) - not world z
	var mid_pts: Array = []
	for i in POSTS_U.size():
		var u: float = POSTS_U[i]
		var d: float = (5200.0 / FE.x - off * 1000.0) / (u - 530.0 + _k(FE) / FE.x)
		var x: float = edge_x(d) - off
		var yt: float = 5.2 - (float(TOP_V[i]) - 440.0) * d / 1000.0
		var ym: float = 5.2 - (float(MID_V[i]) - 440.0) * d / 1000.0
		# painted posts are ~2 px wide far away and ~3 px near (concept rows between the rails;
		# +0.4 px against the global blur): forced width, very thin in depth so the -X side
		# adds < 1 px. They hang down over the trim to 60 % of its height, like the painted ones.
		var px_w: float = lerpf(2.4, 3.1, clampf((u - 800.0) / 585.0, 0.0, 1.0))
		var w: float = px_w * d / 1000.0
		var t: float = 0.012
		b.box_d(x - w * 0.5, x + w * 0.5, 0.6 * trim_y(d), yt, d - t * 0.5, d + t * 0.5, post_shade)
		top_pts.append(Vector3(x, yt, d))
		mid_pts.append(Vector3(x, ym, d))
	# extend both rails past the last post to d = 15 (behind the right edge buildings)
	var n: int = top_pts.size()
	for pts in [top_pts, mid_pts]:
		var a: Vector3 = pts[n - 2]
		var c: Vector3 = pts[n - 1]
		var k: float = (15.0 - c.z) / (c.z - a.z)
		pts.append(c + (c - a) * k)
	# painted line weight in px along u (matched on the rails' summed darkness, incl. the
	# global 0.45 px blur): the top rail is faint at the junction and heaviest in the lamp pool,
	# the mid rail stays a hair line
	for i in range(top_pts.size() - 1):
		var u0: float = b.proj(b.Wd(top_pts[i].x, top_pts[i].y, top_pts[i].z)).x
		var u1: float = b.proj(b.Wd(top_pts[i + 1].x, top_pts[i + 1].y, top_pts[i + 1].z)).x
		_rail(top_pts[i], top_pts[i + 1], _stops_f(TOP_PX, u0), _stops_f(TOP_PX, u1), shade)
		_rail(mid_pts[i], mid_pts[i + 1], _stops_f(MID_PX, u0), _stops_f(MID_PX, u1), shade)


## rail between two (x, y, d) points; vertical thickness given in concept px at each end
## (forced perspective), horizontal width 0.03 m
func _rail(p0: Vector3, p1: Vector3, px0: float, px1: float, shade) -> void:
	var h0: float = px0 * p0.z / 1000.0 * 0.5
	var h1: float = px1 * p1.z / 1000.0 * 0.5
	var w := 0.015
	var capa := PackedVector3Array([
		b.Wd(p0.x - w, p0.y - h0, p0.z), b.Wd(p0.x + w, p0.y - h0, p0.z),
		b.Wd(p0.x + w, p0.y + h0, p0.z), b.Wd(p0.x - w, p0.y + h0, p0.z)])
	var capb := PackedVector3Array([
		b.Wd(p1.x - w, p1.y - h1, p1.z), b.Wd(p1.x + w, p1.y - h1, p1.z),
		b.Wd(p1.x + w, p1.y + h1, p1.z), b.Wd(p1.x - w, p1.y + h1, p1.z)])
	b.loft(capa, capb, shade)


# =====================================================================================
# under-structure
# =====================================================================================

## dark lower wall of the building behind the supports (-X face at X_WALL). Built as a grid
## so every vertex gets its own fog compensation; the painted shadow is #111a21 on the left
## (u < 1050) and a touch darker under the shop (u ~ 1200: #10171d).
func build_lower_wall() -> void:
	var ds := [12.0, 20.0, 28.0, 36.0, 46.0, 58.0, 72.0, 90.0, 110.0, 140.0]
	var ys := [Y_UNDER - 0.01, -4.0, -10.0, -18.0, -28.0, -40.0, -60.0, -90.0, -140.0]
	var fn := func(p: Vector3, _n: Vector3) -> Color:
		var u: float = b.proj(p).x
		var t: float = clampf((u - 1050.0) / (1200.0 - 1050.0), 0.0, 1.0)
		var target: Color = Color("#111a21").lerp(Color("#10171d"), t)
		return b.unfog(target, p)
	for i in range(ds.size() - 1):
		for j in range(ys.size() - 1):
			b.quad(b.Wd(X_WALL, ys[j], ds[i]), b.Wd(X_WALL, ys[j], ds[i + 1]), b.Wd(X_WALL, ys[j + 1], ds[i + 1]),
				b.Wd(X_WALL, ys[j + 1], ds[i]), fn, Vector3(-1, 0, 0))


## Edge beam segments: lit -X face flush with the slab edge, from the trim down to the
## painted bottom line. Each segment spans the u range given; bottom line from two px points.
func build_edge_beams() -> void:
	# B1: -X face u 788.9 -> 834, bottom edge (800,574.9) (820,582.3)
	_beam_seg(788.9, 834.0, Vector2(788.9, 570.8), Vector2(834.0, 587.5), C_BEAM)
	# B2: u 902.5 -> 1027, bottom edge (910,618.3) (950,634.6) (1000,655.2)
	_beam_seg(902.5, 1027.0, Vector2(902.5, 615.3), Vector2(1027.0, 666.3), C_BEAM)
	# B3: u 1122 -> 1283, bottom edge (1130,710.4) (1200,739.1) (1270,767.6)
	_beam_seg(1122.0, 1283.0, Vector2(1122.0, 707.1), Vector2(1283.0, 772.9), "#1f2a2e")


func _beam_seg(u0: float, u1: float, bot0: Vector2, bot1: Vector2, col_hex: String) -> void:
	var inset := 0.02
	var d0: float = edge_d_in(u0, inset)     # far end
	var d1: float = edge_d_in(u1, inset)     # near end
	var x0: float = edge_x(d0) + inset
	var x1: float = edge_x(d1) + inset
	var yb0: float = 5.2 - (bot0.y - 440.0) * d0 / 1000.0
	var yb1: float = 5.2 - (bot1.y - 440.0) * d1 / 1000.0
	var yt := Y_UNDER
	var th := 0.6   # beam thickness (x)
	var col: Color = uf(col_hex, b.Wd(x0, (yb0 + yt) * 0.5, (d0 + d1) * 0.5))
	var capf := PackedVector3Array([b.Wd(x1, yt, d1), b.Wd(x1 + th, yt, d1), b.Wd(x1 + th, yb1, d1), b.Wd(x1, yb1, d1)])
	var capb := PackedVector3Array([b.Wd(x0, yt, d0), b.Wd(x0 + th, yt, d0), b.Wd(x0 + th, yb0, d0), b.Wd(x0, yb0, d0)])
	b.loft(capf, capb, {"all": col, "left": col, "front": uf(C_PFRONT, capf[0]), "bottom": uf(C_WALL, capf[0])})


## A pier "block": box under the slab whose -X face spans u_back..u_front (lit) and whose
## front face spans u_front..u_right (dark). Bottom line from two px points on the -X face.
func _pier_block(u_back: float, u_front: float, u_right: float, bot_back: Vector2, bot_front: Vector2, col_hex: String) -> Dictionary:
	var inset := 0.02
	var db: float = edge_d_in(u_back, inset)
	var df: float = edge_d_in(u_front, inset)
	var xb: float = edge_x(db) + inset
	var xf: float = edge_x(df) + inset
	var x_right: float = (u_right - 530.0) * df / 1000.0
	var yb_b: float = 5.2 - (bot_back.y - 440.0) * db / 1000.0
	var yb_f: float = 5.2 - (bot_front.y - 440.0) * df / 1000.0
	var yt := Y_UNDER
	var col: Color = uf(col_hex, b.Wd(xf, -2.0, (db + df) * 0.5))
	var capf := PackedVector3Array([b.Wd(xf, yt, df), b.Wd(x_right, yt, df), b.Wd(x_right, yb_f, df), b.Wd(xf, yb_f, df)])
	var capb := PackedVector3Array([b.Wd(xb, yt, db), b.Wd(x_right + (xb - xf), yt, db), b.Wd(x_right + (xb - xf), yb_b, db), b.Wd(xb, yb_b, db)])
	b.loft(capf, capb, {"all": col, "left": col, "front": uf(C_PFRONT, capf[2]), "bottom": uf(C_WALL, capf[2])})
	return {"db": db, "df": df, "xb": xb, "xf": xf, "x_right": x_right, "yb_b": yb_b, "yb_f": yb_f}


## piecewise linear u(v) along a measured curve (Array of Vector2(u, v), top to bottom)
static func _u_at(curve: Array, v: float) -> float:
	var first: Vector2 = curve[0]
	if v <= first.y:
		return first.x
	for i in range(curve.size() - 1):
		var p0: Vector2 = curve[i]
		var p1: Vector2 = curve[i + 1]
		if v <= p1.y:
			return lerpf(p0.x, p1.x, (v - p0.y) / maxf(p1.y - p0.y, 1e-6))
	var last: Vector2 = curve[curve.size() - 1]
	return last.x


## Haunch + column below a pier block, built as a stack of slices. The first slice starts
## 0.1 m inside the block's (sloping) bottom and sits 0.1 m behind the block, so the block
## hides the joint; the column then falls to y = -70.
## left  : back edge of the lit -X face (px curve, lies at depth db)
## right : front edge of the lit -X face (px curve, at depth df)
## face  : right edge of the (darker) front face (px curve, at depth df)
## ramp  : [[v_px, "#color"], ...] vertical color stops of the lit face (by screen row)
## v_end_back / v_end_front: px rows where the left / right curves become vertical
func _column(blk: Dictionary, left: Array, right: Array, face: Array, v_end_back: float, v_end_front: float,
		ramp: Array, col_front: String) -> void:
	var db: float = float(blk["db"]) + 0.1
	var df: float = float(blk["df"]) + 0.1
	var yb0: float = float(blk["yb_b"]) + 0.1
	var yf0: float = float(blk["yb_f"]) + 0.1
	var yb1: float = 5.2 - (v_end_back - 440.0) * db / 1000.0
	var yf1: float = 5.2 - (v_end_front - 440.0) * df / 1000.0
	# slice levels: 20 along the curved part, then every few meters down to y = -70 so the
	# per-vertex fog compensation stays exact on the long vertical column
	var lv: Array = []
	var n := 20
	for i in range(n + 1):
		var t: float = float(i) / float(n)
		lv.append([lerpf(yb0, yb1, t), lerpf(yf0, yf1, t)])
	for yy in [-12.0, -16.0, -20.0, -25.0, -30.0, -36.0, -44.0, -54.0, -70.0]:
		if yy < minf(yb1, yf1) - 0.5:
			lv.append([yy, yy])
	var plans: Array = []
	for l in lv:
		var yb: float = l[0]
		var yf: float = l[1]
		var vb: float = 440.0 + (5.2 - yb) * 1000.0 / db
		var vf: float = 440.0 + (5.2 - yf) * 1000.0 / df
		var xl: float = (_u_at(left, vb) - 530.0) * db / 1000.0
		var xr: float = (_u_at(right, vf) - 530.0) * df / 1000.0
		var xface: float = (_u_at(face, vf) - 530.0) * df / 1000.0
		plans.append(PackedVector3Array([
			b.Wd(xl, yb, db), b.Wd(xr, yf, df), b.Wd(xface, yf, df), b.Wd(xface + 0.6, yb, db)]))
	var c_front: Color = Color(col_front)
	# the lit face is painted: its ramp follows the screen row (concept v), not world height
	var fn := func(p: Vector3, nrm: Vector3) -> Color:
		if nrm.z > 0.7:
			return b.unfog(c_front, p)
		return b.unfog(_stops_at(ramp, b.proj(p).y), p)
	for i in range(plans.size() - 1):
		b.loft(plans[i], plans[i + 1], fn, false)


func build_pier_p1() -> void:
	# block: -X face u 834.5..879.2, bottom edge (840,635.2) (875,651.8); dark front face 879..902.5
	var blk: Dictionary = _pier_block(834.5, 879.2, 902.5, Vector2(834.5, 632.5), Vector2(879.2, 653.7), C_BLOCK1)
	# haunch + column (concept row edges v 640..780): back edge, front edge, front-face edge
	var left := [Vector2(835, 630), Vector2(849, 640), Vector2(856, 660), Vector2(865, 680), Vector2(871, 700),
		Vector2(875, 720), Vector2(877, 740), Vector2(878.5, 760), Vector2(879, 780)]
	var right := [Vector2(880, 652), Vector2(887, 660), Vector2(895, 680), Vector2(902, 700), Vector2(908, 720),
		Vector2(913, 740), Vector2(914, 760)]
	var face := [Vector2(939, 600), Vector2(939, 1000)]
	var ramp := [[680.0, "#182329"], [740.0, "#202d35"], [800.0, "#222f35"], [860.0, "#243137"]]
	_column(blk, left, right, face, 782.0, 762.0, ramp, "#141f25")


func build_pier_p2() -> void:
	# block: -X face u 1027.5..1091.9, bottom edge (1035,734.7) .. (1080,756.3); dark front 1092..1122
	var blk: Dictionary = _pier_block(1027.5, 1091.9, 1122.0, Vector2(1027.5, 731.1), Vector2(1091.9, 762.0), C_BLOCK2)
	# raked haunch + column (concept row edges v 740..860)
	var left := [Vector2(1027.5, 728), Vector2(1034, 740), Vector2(1046, 760), Vector2(1055, 780), Vector2(1064, 800),
		Vector2(1072, 820), Vector2(1079.5, 840)]
	var right := [Vector2(1091.9, 760), Vector2(1103, 780), Vector2(1112, 800), Vector2(1121, 820), Vector2(1128, 840),
		Vector2(1135.5, 860)]
	var face := [Vector2(1150, 760), Vector2(1157, 780), Vector2(1168, 800), Vector2(1171.5, 820)]
	var ramp := [[760.0, "#1a2529"], [840.0, "#1b282e"], [930.0, "#1e2b31"]]
	_column(blk, left, right, face, 842.0, 862.0, ramp, "#141d22")
	# the haunch's front face reaches up under beam B3 as a wedge whose right edge runs along
	# the painted diagonal (1128,712) -> (1152,760) (concept #131a20 .. #141d22 there)
	var dw: float = float(blk["df"]) + 0.03
	var wedge := func(p: Vector3, _n: Vector3) -> Color:
		return b.unfog(Color("#131b21"), p)
	b.prism_px([Vector2(1118, 700), Vector2(1128, 700), Vector2(1128, 712), Vector2(1152, 760),
		Vector2(1150, 763), Vector2(1118, 763)], dw, dw + 0.5, wedge)


func build_pier_p3() -> void:
	# P3: straight pier, lit -X face u 1283.9..1349.5 from the slab into the abyss, dark front
	# face (#121b20 .. #131c21) to the right edge buildings
	var db: float = edge_d_in(1283.9, 0.02)
	var df: float = edge_d_in(1349.5, 0.02)
	var xb: float = edge_x(db) + 0.02
	var xf: float = edge_x(df) + 0.02
	var x_right: float = xf + 1.6
	var fn := func(p: Vector3, nrm: Vector3) -> Color:
		if nrm.z > 0.7:
			return b.unfog(Color("#121b20").lerp(Color("#131c21"), clampf((b.proj(p).y - 760.0) / 80.0, 0.0, 1.0)), p)
		return b.unfog(Color(C_P3), p)
	var ys := [Y_UNDER, -3.0, -6.0, -10.0, -15.0, -21.0, -28.0, -38.0, -60.0]
	for i in range(ys.size() - 1):
		var y0: float = ys[i]
		var y1: float = ys[i + 1]
		var capa := PackedVector3Array([b.Wd(xb, y0, db), b.Wd(xf, y0, df), b.Wd(x_right, y0, df), b.Wd(x_right, y0, db)])
		var capb := PackedVector3Array([b.Wd(xb, y1, db), b.Wd(xf, y1, df), b.Wd(x_right, y1, df), b.Wd(x_right, y1, db)])
		b.loft(capa, capb, fn, false)


func build_pier_junction() -> void:
	# junction column: front face u 770..807 at the bottom, haunch curving up-left to u ~760;
	var d := 58.6
	var col := {"all": uf("#162127", b.P(790, 700, d)), "vgrad": [b.P(790, 700, d).y, b.P(790, 900, d).y, uf("#152026", b.P(790, 700, d)), uf("#1b282e", b.P(790, 900, d)), 1.0]}
	# its top right corner is cut diagonally under beam B1 (concept luminance edge (791,584) ->
	# (797,600) -> (801,616) -> (805,632) -> (807,645))
	var pts := [Vector2(760, 532), Vector2(789, 532), Vector2(789, 580), Vector2(791, 584), Vector2(797, 600),
		Vector2(801, 616), Vector2(805, 632), Vector2(807, 645), Vector2(807, 1000), Vector2(770, 1000),
		Vector2(770, 705), Vector2(767, 690), Vector2(763, 675), Vector2(760, 660)]
	b.prism_px(pts, d, d + 3.0, col)


## Lit windows low in the frame. The painted panes are parallelograms (top/bottom edges fall
## ~0.6 px per px to the right), drawn on dark frontal backing panels (forced perspective).
## Each pane: [u_left, u_right, v_top_center, v_bottom_center, slope, color_top, color_bottom]
const PANES_1 := [
	# right column (bright), concept pane edges (50% crossings) u 852.1 - 859.4
	[852.3, 859.15, 768.95, 786.0, 0.6, "#925b3a", "#a36b45"],
	[852.3, 859.15, 789.55, 807.1, 0.6, "#a8703f", "#c3834b"],
	[852.3, 859.15, 850.75, 866.7, 0.6, "#795532", "#885636"],
	[852.3, 859.15, 869.9, 885.5, 0.6, "#a9703f", "#c57d45"],
	[852.3, 859.15, 891.5, 921.3, 0.6, "#8a5a3b", "#8f5c39"],
	[852.3, 859.15, 927.4, 950.0, 0.6, "#8e6343", "#c3834f"],
	# left column (dim), u 839.7 - 846.2
	[840.0, 846.0, 760.7, 798.8, 0.55, "#4f3f37", "#53403a"],
	[840.0, 846.0, 841.6, 912.6, 0.55, "#57443b", "#5a463c"],
	[840.0, 842.0, 915.5, 950.0, 0.55, "#4f3d33", "#4f3c32"],
	[842.0, 846.0, 915.5, 950.0, 0.55, "#7a5a44", "#94694b"],
]
const PANES_2 := [
	# window 2, concept u 1059.3 - 1067.8: the upper pane is dim above v ~905 and bright below
	# (R ~135 -> ~205), its left 1.5 px stay dim
	[1059.6, 1067.85, 887.9, 905.5, 0.62, "#865733", "#8d5c39"],
	[1059.6, 1067.85, 905.5, 924.0, 0.62, "#c7834a", "#d1894b"],
	[1059.6, 1067.85, 926.6, 950.0, 0.62, "#b07a4c", "#b97846"],
	[1059.6, 1060.4, 887.9, 950.0, 0.62, "#7a5236", "#7e5638"],
]


## dark warm window frames (concept: ~1 px brown border around each pane column, bars between
## panes): [u_left, u_right, v_top_center, v_bottom_center, slope, color]
const FRAMES_1 := [
	[851.4, 860.1, 768.0, 808.0, 0.6, "#24160c"],
	[851.4, 860.1, 849.8, 950.0, 0.6, "#24160c"],
	[839.2, 846.8, 759.8, 799.6, 0.55, "#29221e"],
	[839.2, 846.8, 840.7, 950.0, 0.55, "#29221e"],
]
const FRAMES_2 := [
	[1058.6, 1068.6, 886.9, 950.0, 0.62, "#2e1f14"],
]


func build_windows() -> void:
	# backing panels (dark faces the windows sit on)
	var d1 := 66.0
	var back1 := func(p: Vector3, _n: Vector3) -> Color:
		var t: float = clampf((b.proj(p).y - 740.0) / 120.0, 0.0, 1.0)
		return b.unfog(Color("#121b22").lerp(Color("#131e25"), t), p)
	b.prism_px([Vector2(807, 735), Vector2(879, 735), Vector2(879, 1000), Vector2(807, 1000)], d1, d1 + 1.0, back1)
	for fr in FRAMES_1:
		_frame(fr, d1 - 0.03)
	for pn in PANES_1:
		_pane(pn, d1 - 0.06)
	var d2 := 46.0
	var back2 := {"all": uf("#111a21", b.P(1063.0, 910.0, d2))}
	b.prism_px([Vector2(1045, 870), Vector2(1079, 870), Vector2(1079, 1000), Vector2(1045, 1000)], d2, d2 + 1.0, back2)
	for fr in FRAMES_2:
		_frame(fr, d2 - 0.03)
	for pn in PANES_2:
		_pane(pn, d2 - 0.06)


## frontal parallelogram in px (same layout as a pane), flat painted color
func _frame(fr: Array, d: float) -> void:
	var ul: float = fr[0]
	var ur: float = fr[1]
	var uc: float = (ul + ur) * 0.5
	var sl: float = fr[4]
	var pts := [Vector2(ul, float(fr[2]) - sl * (uc - ul)), Vector2(ur, float(fr[2]) + sl * (ur - uc)),
		Vector2(ur, float(fr[3]) + sl * (ur - uc)), Vector2(ul, float(fr[3]) - sl * (uc - ul))]
	b.poly_px(pts, d, {"all": Color(String(fr[5])), "fog": 0.0, "light": 0.0})


## one pane as a frontal parallelogram; vertical color ramp via the window shader
## (bottom = glass*(1+k), top = glass*(1-k), in linear light)
func _pane(pn: Array, d: float) -> void:
	var ul: float = pn[0]
	var ur: float = pn[1]
	var uc: float = (ul + ur) * 0.5
	var sl: float = pn[4]
	var vt_l: float = float(pn[2]) - sl * (uc - ul)
	var vt_r: float = float(pn[2]) + sl * (ur - uc)
	var vb_l: float = float(pn[3]) - sl * (uc - ul)
	var vb_r: float = float(pn[3]) + sl * (ur - uc)
	var ct: Color = Color(String(pn[5])).srgb_to_linear()
	var cb: Color = Color(String(pn[6])).srgb_to_linear()
	var lt: float = ct.get_luminance()
	var lb: float = cb.get_luminance()
	var k: float = (lb - lt) / maxf(lb + lt, 1e-4)
	var g := Color((ct.r + cb.r) * 0.5, (ct.g + cb.g) * 0.5, (ct.b + cb.b) * 0.5).linear_to_srgb()
	b.window(b.P(ul, vb_l, d), b.P(ur, vb_r, d), b.P(ur, vt_r, d), b.P(ul, vt_l, d),
		{"color": g, "cols": 1, "rows": 1, "bottom_boost": k, "top_dim": k, "fog": 0.0, "frame": 0.0})


# =====================================================================================
# anchors for other systems (nav colliders, people, lights)
# =====================================================================================

func _publish() -> void:
	b.anchor("walkway_floor_y", 0.0)
	# floor near edge (world points, y = 0) from the near end to the junction; x is linear in d
	b.anchor("walkway_edge", PackedVector3Array([b.Wd(edge_x(D_NEAR), 0.0, D_NEAR), b.Wd(edge_x(D_FAR), 0.0, D_FAR)]))
	b.anchor("walkway_fe_line", FE)          # concept line v = FE.x * u + FE.y of that edge
	b.anchor("walkway_d_back", D_BACK)       # the walkway floor ends here (upper walkway beyond)
	var bases := PackedVector3Array()
	var tops := PackedVector3Array()
	var off := 0.03
	for i in POSTS_U.size():
		var u: float = POSTS_U[i]
		var d: float = (5200.0 / FE.x - off * 1000.0) / (u - 530.0 + _k(FE) / FE.x)
		var x: float = edge_x(d) - off
		bases.append(b.Wd(x, 0.0, d))
		tops.append(b.Wd(x, 5.2 - (float(TOP_V[i]) - 440.0) * d / 1000.0, d))
	b.anchor("walkway_railing_posts", bases)  # post feet, far (junction) -> near
	b.anchor("walkway_railing_top", tops)     # top rail at each post (0.64 .. 1.17 m high)
