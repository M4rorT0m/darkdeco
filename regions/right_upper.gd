extends RefCounted
## right_upper — the big building mass on the right above walkway level
## (concept u 628-1400, v 0 .. walkway back edge), EXCEPT the shop facade (shop author) and the
## junction elements (upper walkway, stairs, landing, doorway alcove + lamp — junction author).
##
## 3D LAYOUT (camera / pixel math: docs/WORLD_PLAN.md). Every visible face is authored by its concept
## pixel outline, projected onto a real 3D plane, so silhouettes land exactly while depth stays plausible.
##  * TOWER above / behind the junction: vertical planes rotated ~19 deg about Y. Their horizontal edges
##    recede to the left toward the vanishing point (182.5, 440) — measured from the cantilever edges and
##    the slanted upper window panes.
##      RC  cantilever front face + pale fin      d 82 (u 655) .. 50 (u 961)
##      R   pilaster fronts (light strips)        1.5 m behind RC
##      RB  dark back wall of the upper facade    2.7 m behind RC
##      RL  deep recess wall under the cantilever: frontal d 93, behind the junction's stairs /
##          landing / alcove (their far side is d 90-91) and in front of the viaduct (d >= 126 there)
##  * LEFT BUILDING (u 628-712): frontal, slate pilasters d 88, back wall d 92 (in front of the
##    viaduct, d ~120 at u 630). Light column (u 710-743) d 91.2, just behind the stairs' far side.
##    Everything left of the stairs stops at the back edge of the junction's upper walkway floor
##    (x 24.5, y 0) so that floor and its railing stay visible.
##  * WALKWAY WALL: plane x = 22.9 facing -X (the main walkway's wall side, the shop facade continues
##    it at x 23), u 984-1215, fins as stripes (the warm-grey fins taper: wider toward the walkway).
##    Under the cantilever the wall steps back to x = 23.6 (u 913-961) with a frontal pier face d 54.7.
##  * ABOVE THE SHOP (u 1215-1400): receding wall x = 23.03, just behind the shop facade (x 23):
##    panels + the lighter block whose top edge (y 10.64) recedes toward the VP.
## Pixel convention: coordinates below are pixel-index boundaries measured on the concept ("708.5" =
## between pixels 708 and 709); hit() adds PX_SHIFT because the camera maps pixel k to [k, k+1).
## Colors are concept samples; shades un-fog them per vertex so the render shows the sampled color.

const B = preload("res://scripts/builder.gd")

## junction author's upper walkway: floor y = 0, wall-side (back) edge x = 24.5
const UW_XR := 24.5
const PX_SHIFT := 0.5

var b  # DecoBuilder

# planes: {"n": unit normal facing the camera, "c": n . p for points p on the plane}
var RC: Dictionary
var R: Dictionary
var RB: Dictionary
var RL: Dictionary
var WALK: Dictionary      # x = 22.9 walkway wall (light fins)
var WALK_D: Dictionary    # x = 23.0 dark stripes of the walkway wall
var LOWW: Dictionary      # x = 23.6 wall under the cantilever (u 913-961)
var SHOPW: Dictionary     # x = 23.03 wall above the shop (behind the shop facade x = 23)
## when non-empty, face() keeps only the part of each polygon inside this px polygon
var keep: PackedVector2Array = PackedVector2Array()
## px polygons face() cuts out of every polygon (openings of other authors' facades)
var cuts: Array = []

# ---- measured vertical edges of the walkway-wall fins: [[v, u], ...] (traced on the concept)
const E_LF2_L := [[0.0, 1059.9], [600.0, 1059.9]]
const E_LF2_R := [[0.0, 1093.4], [600.0, 1093.8]]
const E_G1_L := [[0.0, 1113.0], [130.0, 1113.5], [305.0, 1114.0], [600.0, 1114.1]]
const E_G1_R := [[0.0, 1127.8], [130.0, 1129.3], [305.0, 1131.3], [405.0, 1132.3], [480.0, 1133.0], [600.0, 1133.1]]
const E_G2_L := [[0.0, 1141.8], [200.0, 1141.4], [380.0, 1141.0], [600.0, 1141.0]]
const E_G2_R := [[0.0, 1156.2], [130.0, 1157.5], [305.0, 1159.1], [405.0, 1160.4], [460.0, 1161.0], [600.0, 1161.3]]
const E_G3_L := [[0.0, 1170.2], [130.0, 1169.9], [305.0, 1169.0], [405.0, 1168.2], [600.0, 1167.5]]
const E_G3_R := [[0.0, 1184.7], [130.0, 1185.8], [305.0, 1187.0], [430.0, 1188.2], [600.0, 1188.5]]
const E_G4_L := [[0.0, 1198.9], [130.0, 1198.0], [305.0, 1196.4], [430.0, 1195.5], [600.0, 1195.5]]
const E_G4_R := [[0.0, 1214.3], [310.0, 1214.3], [405.0, 1215.9], [460.0, 1216.2], [600.0, 1216.6]]
const E_LF1_L := [[0.0, 983.4], [600.0, 983.4]]
const E_LF1_R := [[0.0, 1021.4], [200.0, 1021.5], [400.0, 1021.8], [600.0, 1021.9]]
const E_MED_L := [[0.0, 1274.85], [600.0, 1274.85]]
const E_MED_R := [[0.0, 1349.0], [300.0, 1348.5], [400.0, 1349.0], [600.0, 1349.0]]
const E_BLK_L := [[0.0, 1356.2], [250.0, 1356.2], [310.0, 1355.8], [600.0, 1355.8]]
const E_RIGHT := [[0.0, 1401.0], [600.0, 1401.0]]


func build(builder) -> void:
	b = builder
	var n_r := Vector3(-1.0, 0.0, 0.3475).normalized()
	RC = plane(n_r, B.P(961.5, 440.0, 50.0))
	R = shifted(RC, 1.5)
	RB = shifted(RC, 2.7)
	RL = frontal(93.0)
	WALK = xplane(22.9)
	WALK_D = xplane(23.0)
	LOWW = xplane(23.6)
	SHOPW = xplane(23.03)

	left_building()
	upper_facade()
	upper_windows()
	cantilever()
	blade_a()
	lower_recess()
	lower_wall()
	walkway_wall()
	blade_b()
	shop_block()
	wall_backstop()


# =====================================================================================
# Plane / pixel helpers
# =====================================================================================

func plane(n: Vector3, p: Vector3) -> Dictionary:
	var nn := n.normalized()
	return {"n": nn, "c": nn.dot(p)}


## same plane moved `back` meters away from the camera
func shifted(pl: Dictionary, back: float) -> Dictionary:
	return {"n": pl["n"], "c": float(pl["c"]) - back}


func frontal(d: float) -> Dictionary:
	return {"n": Vector3(0, 0, 1), "c": -d}


## wall plane X = x facing -X (toward the camera axis)
func xplane(x: float) -> Dictionary:
	return {"n": Vector3(-1, 0, 0), "c": -x}


## world point where the ray through concept pixel (u, v) meets the plane
func hit(pl: Dictionary, u: float, v: float) -> Vector3:
	var r := Vector3((u + PX_SHIFT - B.U0) / B.F, -(v + PX_SHIFT - B.V0) / B.F, -1.0)
	var n: Vector3 = pl["n"]
	var t: float = (float(pl["c"]) - n.dot(B.CAM)) / n.dot(r)
	return B.CAM + r * t


func on(pl: Dictionary, pts) -> PackedVector3Array:
	var out := PackedVector3Array()
	for q in pts:
		out.append(hit(pl, q.x, q.y))
	return out


## screen row (px convention) where the vertical plane meets world height y at column u
func row_at(pl: Dictionary, u: float, y: float) -> float:
	var p: Vector3 = hit(pl, u, B.V0)
	return B.V0 - B.F * (y - B.CAM.y) / B.depth(p) - PX_SHIFT


## Polygon (concept px) on a plane. cuts_v / cuts_u split it into bands so per-vertex gradient
## shades can follow multi-stop ramps. `keep` / `cuts` (members) clip it first.
func face(pl: Dictionary, pts, shade, cuts_v: Array = [], cuts_u: Array = []) -> void:
	var pieces: Array = [PackedVector2Array(pts)]
	if not keep.is_empty():
		pieces = Geometry2D.intersect_polygons(pieces[0], keep)
	for c in cuts:
		var rest: Array = []
		for pc in pieces:
			rest.append_array(Geometry2D.clip_polygons(pc, c))
		pieces = rest
	if not cuts_v.is_empty():
		pieces = split(pieces, cuts_v, true)
	if not cuts_u.is_empty():
		pieces = split(pieces, cuts_u, false)
	for pc in pieces:
		if pc.size() >= 3:
			b.poly(on(pl, pc), shade, pl["n"])


func split(pieces: Array, cut_at: Array, horizontal: bool) -> Array:
	var out: Array = []
	var e: Array = [-5000.0]
	e.append_array(cut_at)
	e.append(5000.0)
	for pc in pieces:
		for i in range(e.size() - 1):
			var a: float = e[i]
			var c: float = e[i + 1]
			var band: PackedVector2Array
			if horizontal:
				band = PackedVector2Array([Vector2(-5000, a), Vector2(5000, a), Vector2(5000, c), Vector2(-5000, c)])
			else:
				band = PackedVector2Array([Vector2(a, -5000), Vector2(c, -5000), Vector2(c, 5000), Vector2(a, 5000)])
			for r in Geometry2D.intersect_polygons(pc, band):
				out.append(r)
	return out


func rect(pl: Dictionary, u0: float, v0: float, u1: float, v1: float, shade, cuts_v: Array = []) -> void:
	face(pl, [Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)], shade, cuts_v)


## traced edge moved sideways by du px
static func widen(e: Array, du: float) -> Array:
	var out: Array = []
	for k in e:
		out.append([float(k[0]), float(k[1]) + du])
	return out


## u of a traced vertical edge [[v, u], ...] at row v (piecewise linear, clamped)
static func edge_u(e: Array, v: float) -> float:
	if v <= float(e[0][0]):
		return float(e[0][1])
	for i in range(1, e.size()):
		if v <= float(e[i][0]):
			var t: float = (v - float(e[i - 1][0])) / maxf(float(e[i][0]) - float(e[i - 1][0]), 1e-6)
			return lerpf(float(e[i - 1][1]), float(e[i][1]), t)
	return float(e[e.size() - 1][1])


## Stripe between two traced edges from row v_top down to world height y_bot on plane pl.
func stripe(pl: Dictionary, el: Array, er: Array, v_top: float, y_bot: float, shade, cuts_v: Array = []) -> void:
	var pts: Array = []
	var ur_top := edge_u(er, v_top)
	pts.append(Vector2(edge_u(el, v_top), v_top))
	pts.append(Vector2(ur_top, v_top))
	var vb_r := row_at(pl, edge_u(er, 600.0), y_bot)
	for k in er:
		if float(k[0]) > v_top and float(k[0]) < vb_r:
			pts.append(Vector2(float(k[1]), float(k[0])))
	pts.append(Vector2(edge_u(er, vb_r), vb_r))
	var vb_l := row_at(pl, edge_u(el, 600.0), y_bot)
	pts.append(Vector2(edge_u(el, vb_l), vb_l))
	var back: Array = []
	for k in el:
		if float(k[0]) > v_top and float(k[0]) < vb_l:
			back.append(Vector2(float(k[1]), float(k[0])))
	back.reverse()
	pts.append_array(back)
	face(pl, pts, shade, cuts_v)


# =====================================================================================
# Color helpers (concept colors are what the render must show after fog)
# =====================================================================================

static func hexc(c) -> Color:
	return c if c is Color else Color(String(c))


static func stop_lerp(stops: Array, x: float) -> Color:
	if x <= float(stops[0][0]):
		return hexc(stops[0][1])
	for i in range(1, stops.size()):
		if x <= float(stops[i][0]):
			var a: Array = stops[i - 1]
			var c: Array = stops[i]
			var t: float = (x - float(a[0])) / maxf(float(c[0]) - float(a[0]), 1e-6)
			return hexc(a[1]).lerp(hexc(c[1]), t)
	return hexc(stops[stops.size() - 1][1])


static func stop_keys(stops: Array) -> Array:
	var out: Array = []
	for s in stops:
		out.append(float(s[0]))
	return out


## flat concept color
func flat(target) -> Callable:
	var t: Color = hexc(target)
	return func(p: Vector3, _n: Vector3) -> Color: return B.unfog(t, p)


## concept color ramp along the screen row v: stops [[v, "#hex"], ...]
func vramp(stops: Array) -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color: return B.unfog(stop_lerp(stops, B.proj(p).y - PX_SHIFT), p)


## concept color ramp along the screen column u
func uramp(stops: Array) -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color: return B.unfog(stop_lerp(stops, B.proj(p).x - PX_SHIFT), p)


# =====================================================================================
# Measured lines (px convention)
# =====================================================================================

## top edge of the cantilever front face (traced u 664..958, rms 0.3)
static func cant_top(u: float) -> float:
	return 254.6 - 0.4163 * (u - 664.0)


## bottom edge of the cantilever front face (traced u 660..954, rms 0.2)
static func cant_bot(u: float) -> float:
	return 311.18 - 0.300 * (u - 660.0)


## blade B top edge (traced u 986..1058)
static func bladeb_top(u: float) -> float:
	return 128.91 - 0.4935 * (u - 986.0)


## screen row of the junction's upper walkway floor back edge (x = UW_XR, y = 0) at column u
static func uw_back_v(u: float) -> float:
	return B.V0 + (B.CAM.y * 1000.0 / UW_XR) * (u + PX_SHIFT - B.U0) / B.F - PX_SHIFT


## keep-polygon: everything above the upper walkway's back edge (+0.6 px overlap), u 560 .. 1000
static func above_uw_floor() -> PackedVector2Array:
	return PackedVector2Array([Vector2(560, -200), Vector2(1000, -200), Vector2(1000, uw_back_v(1000) + 0.6), Vector2(560, uw_back_v(560) + 0.6)])


# =====================================================================================
# Left building (u 628-712): slate pilasters with recess slots, slanted roof line
# =====================================================================================

func left_building() -> void:
	var back := frontal(92.0)
	var front := frontal(88.0)
	keep = above_uw_floor()
	# back wall: the dark mass above the roof line (u 657.1-708, #162129) and the slots
	var bw := [Vector2(657.1, -150), Vector2(712, -150), Vector2(712, 540), Vector2(628.5, 540),
		Vector2(628.5, 126), Vector2(640, 101.5), Vector2(657.1, 85.6)]
	face(back, bw, vramp([[80, "#162129"], [125, "#111a21"]]), [80.0, 125.0])
	# recess slot colors differ a little (concept rows 200-440)
	var slot := shifted(back, -0.1)
	rect(slot, 646.5, 100, 651.9, 540, flat("#122028"))
	rect(slot, 656.9, 100, 661.0, 540, flat("#15232a"))
	rect(slot, 665.9, 100, 673.2, 540, flat("#101b23"))
	face(slot, [Vector2(693.0, 77.5), Vector2(695, 74), Vector2(702, 59.5), Vector2(707.6, 47.5), Vector2(709.8, 47.5),
		Vector2(709.8, 540), Vector2(693.0, 540)], vramp([[100, "#0f191f"], [300, "#111b21"], [440, "#152229"]]), [300.0])

	# slate face: bevel (628.5,126)-(640,101.5), roof line (646,95.5)-(707.6,40.2) (slope -0.9),
	# steep top of the dark slot (707.6,47.5)-(693,77.5); slots cut in from below
	var slate := PackedVector2Array([
		Vector2(628.5, 540), Vector2(628.5, 126), Vector2(640, 101.5), Vector2(646, 95.5), Vector2(707.6, 40.2),
		Vector2(707.6, 47.5), Vector2(702, 59.5), Vector2(695, 74), Vector2(693.0, 77.5), Vector2(693.0, 540),
		Vector2(673.2, 540), Vector2(673.2, 107.3), Vector2(665.9, 113.9), Vector2(665.9, 540),
		Vector2(661.0, 540), Vector2(661.0, 115.3), Vector2(656.9, 119.0), Vector2(656.9, 540),
		Vector2(651.9, 540), Vector2(651.9, 122.3), Vector2(646.5, 127.2), Vector2(646.5, 540)])
	# under the cantilever the pilaster tops follow the traced line (651.9,315.6)..(693,339.3)
	var cut := PackedVector2Array([Vector2(651.9, 240), Vector2(715, 240), Vector2(715, 350),
		Vector2(693, 339.3), Vector2(673.2, 327.7), Vector2(665.9, 321.8), Vector2(661, 319.6), Vector2(657, 317.0), Vector2(651.9, 315.6)])
	var shade := vramp([[90, "#1f2e35"], [200, "#20303a"], [300, "#22323a"], [440, "#24333b"]])
	for pc in Geometry2D.clip_polygons(slate, cut):
		face(front, pc, shade, [200.0, 300.0])
	keep = PackedVector2Array()


# =====================================================================================
# Upper facade (plane R / RB): light pilasters on a dark back wall, u 708-1004, v 0 .. cantilever
# =====================================================================================

func upper_facade() -> void:
	# back wall: everything between the pilasters (#10181e .. #121c23)
	var bw := [Vector2(706, -150), Vector2(1062, -150), Vector2(1062, 140), Vector2(961.6, 140),
		Vector2(961.6, cant_top(961.6) + 12), Vector2(706, cant_top(706) + 12)]
	face(RB, bw, uramp([[745, "#10171e"], [800, "#10171d"], [835, "#111b21"], [865, "#111c22"], [900, "#101a1f"], [990, "#10181e"]]), [], [745.0, 800.0, 835.0, 865.0, 900.0])
	# light pilasters (front faces on R; slightly leaning edges as traced; they run down behind
	# the cantilever)
	pilaster(708.0, 709.8, 740.2, 742.4, [[0, "#334247"], [40, "#344348"], [100, "#36454a"], [130, "#37464b"], [180, "#37464b"], [230, "#36454a"]])
	pilaster(804.1, 805.1, 829.5, 830.5, [[0, "#344348"], [100, "#354449"], [130, "#36454a"], [160, "#36454a"], [190, "#344248"]])
	pilaster(837.5, 838.3, 860.0, 861.2, [[0, "#344348"], [110, "#354449"], [160, "#334247"]])
	pilaster(867.6, 868.5, 875.5, 876.0, [[0, "#233237"], [60, "#243338"], [100, "#253439"]])
	# pale fin standing on the cantilever (front on RC, covers blade A)
	face(RC, [Vector2(936.8, -150), Vector2(968.2, -150), Vector2(968.2, 127.5), Vector2(961.6, 127.5),
		Vector2(961.6, cant_top(961.6)), Vector2(936.8, cant_top(936.8))], flat("#324145"))
	# window column: recessed panel u 756.4-793 (#1b262e, a bit lighter right of the windows)
	var panel := shifted(R, 0.5)
	face(panel, [Vector2(756.4, -150), Vector2(792.9, -150), Vector2(794.3, cant_top(794.3) + 12), Vector2(756.4, cant_top(756.4) + 12)],
		uramp([[757, "#1a242d"], [775, "#1b272e"], [788, "#1e292f"], [793, "#1f2a30"]]), [], [775.0, 788.0])
	# dark frame lines beside the windows and the darker recess of the right window column
	var pl2 := shifted(R, 0.48)
	rect(pl2, 766.6, -150, 769.0, cant_top(769) + 8, flat("#101c23"))
	rect(pl2, 777.4, -150, 779.6, cant_top(779.6) + 8, flat("#0e191f"))
	rect(pl2, 779.6, -150, 786.6, cant_top(786.6) + 8, flat("#151f25"))


## light pilaster front on plane R from the top of the frame down behind the cantilever;
## edges lean slightly (u at v 0 -> u at v 230, as traced on the concept)
func pilaster(l0: float, l1: float, r0: float, r1: float, stops: Array) -> void:
	var lu := func(v: float) -> float: return l0 + (l1 - l0) * v / 230.0
	var ru := func(v: float) -> float: return r0 + (r1 - r0) * v / 230.0
	var vb_l := cant_top(lu.call(230.0)) + 10.0
	var vb_r := cant_top(ru.call(230.0)) + 10.0
	face(R, [Vector2(lu.call(-150.0), -150), Vector2(ru.call(-150.0), -150), Vector2(ru.call(vb_r), vb_r), Vector2(lu.call(vb_l), vb_l)],
		vramp(stops), stop_keys(stops))


# =====================================================================================
# Lit windows: painted pane fields drawn with the window material (per-cell gradients)
# =====================================================================================

## Lit pane given by its 4 px corners (TL, TR, BR, BL). Color field: vertical stops (top, mid, bottom
## concept samples) times a horizontal profile (darker left edge, brightest right of center).
## Split into nu x 2 window cells so the window shader's linear gradient follows the field.
func lit_pane(pl: Dictionary, tl: Vector2, tr: Vector2, br: Vector2, bl: Vector2, c_top: String, c_mid: String, c_bot: String,
		hprof: Array = [[0.0, 0.8], [0.25, 0.97], [0.7, 1.05], [1.0, 0.95]], nu: int = 3) -> void:
	var col_at := func(fu: float, fv: float) -> Color:
		var c: Color = stop_lerp([[0.0, c_top], [0.5, c_mid], [1.0, c_bot]], fv).srgb_to_linear()
		var h: float = 1.0
		for i in range(1, hprof.size()):
			if fu <= float(hprof[i][0]):
				var t: float = (fu - float(hprof[i - 1][0])) / (float(hprof[i][0]) - float(hprof[i - 1][0]))
				h = lerpf(float(hprof[i - 1][1]), float(hprof[i][1]), t)
				break
		return Color(c.r * h, c.g * h, c.b * h)
	var pt := func(fu: float, fv: float) -> Vector2:
		var top: Vector2 = tl.lerp(tr, fu)
		var bot: Vector2 = bl.lerp(br, fu)
		return top.lerp(bot, fv)
	for i in nu:
		var fu0: float = float(i) / nu
		var fu1: float = float(i + 1) / nu
		var fm: float = (fu0 + fu1) * 0.5
		for j in 2:
			var fv0: float = j * 0.5
			var fv1: float = fv0 + 0.5
			var ct: Color = col_at.call(fm, fv0)
			var cb: Color = col_at.call(fm, fv1)
			# shader: color = glass * mix(1 + bb, 1 - td, uv.y) with uv.y = 0 at the bottom
			var bb := 0.0
			var glass_lin: Color = cb
			var lt: float = (ct.r + ct.g + ct.b) / maxf(cb.r + cb.g + cb.b, 1e-5)
			var td: float = 1.0 - lt
			var glass := Color(glass_lin.r, glass_lin.g, glass_lin.b).linear_to_srgb()
			var q_tl: Vector2 = pt.call(fu0, fv0)
			var q_tr: Vector2 = pt.call(fu1, fv0)
			var q_br: Vector2 = pt.call(fu1, fv1)
			var q_bl: Vector2 = pt.call(fu0, fv1)
			b.window(hit(pl, q_bl.x, q_bl.y), hit(pl, q_br.x, q_br.y), hit(pl, q_tr.x, q_tr.y), hit(pl, q_tl.x, q_tl.y), {
				"color": glass, "cols": 1, "rows": 1, "intensity": 1.0,
				"bottom_boost": bb, "top_dim": td, "frame": 0.0, "fog": 0.0})


## dark reveal behind a pane: 1.2 px wider on the right, 2.8 px deeper below
func reveal(pl: Dictionary, tl: Vector2, tr: Vector2, br: Vector2, bl: Vector2, color := "#24180f") -> void:
	face(shifted(pl, 0.03), [tl, tr + Vector2(1.2, 0), br + Vector2(1.2, 2.8), bl + Vector2(0, 2.8)], flat(color))


func upper_windows() -> void:
	var pl := shifted(R, 0.45)
	# two columns of four panes (lit rows traced on the concept), [TL, TR, BR, BL, top, mid, bottom]
	var panes := [
		[Vector2(759.5, -3), Vector2(766.5, -3), Vector2(766.5, 23.5), Vector2(759.5, 27.5), "#744f3a", "#9a6749", "#a67a5e"],
		[Vector2(759.5, 64.0), Vector2(766.5, 60.5), Vector2(766.5, 89.5), Vector2(759.5, 91.5), "#785940", "#925e3e", "#b3795f"],
		[Vector2(759.5, 138.0), Vector2(766.5, 136.0), Vector2(766.5, 162.5), Vector2(759.5, 165.5), "#775a46", "#87553c", "#c1906f"],
		[Vector2(759.5, 167.8), Vector2(766.5, 166.5), Vector2(766.5, 192.5), Vector2(759.5, 194.8), "#715341", "#986240", "#bb8259"],
		[Vector2(779.5, -3), Vector2(786.5, -3), Vector2(786.5, 10.5), Vector2(779.5, 14.8), "#a16f4d", "#b9814e", "#b98b66"],
		[Vector2(779.5, 52.8), Vector2(786.5, 49.5), Vector2(786.5, 78.5), Vector2(779.5, 81.5), "#8a6243", "#ba814e", "#cb8c56"],
		[Vector2(779.5, 129.8), Vector2(786.5, 127.5), Vector2(786.5, 154.5), Vector2(779.5, 156.5), "#7d5a40", "#9c6846", "#c28a56"],
		[Vector2(779.5, 160.6), Vector2(786.5, 158.5), Vector2(786.5, 185.5), Vector2(779.5, 187.2), "#8d613e", "#b37348", "#c58557"],
	]
	for p in panes:
		reveal(pl, p[0], p[1], p[2], p[3])
		lit_pane(pl, p[0], p[1], p[2], p[3], p[4], p[5], p[6])


# =====================================================================================
# Cantilever: slab protruding from the tower, front face on RC, back on RB
# =====================================================================================

func cantilever() -> void:
	# left end runs (659.5,256.5) -> (651.5,313.7) (traced rows 260-310)
	var front_px := [Vector2(659.5, cant_top(659.5)), Vector2(961.6, cant_top(961.6)),
		Vector2(961.6, cant_bot(961.6)), Vector2(651.5, cant_bot(651.5))]
	# front face color ramp along u (concept: #2a383e at the left end .. #233036 at the right)
	var face_stops := [[660, "#2a383e"], [680, "#28373c"], [705, "#26353c"], [740, "#25343a"], [800, "#243138"], [900, "#233036"], [960, "#233036"]]
	face(RC, front_px, uramp(face_stops), [], stop_keys(face_stops))
	# slab body (soffit + right end face, dark); front cap skipped (drawn above with the ramp)
	var n: Vector3 = RC["n"]
	var f := on(RC, front_px)
	var bk := PackedVector3Array()
	for p in f:
		bk.append(p - n * 2.7)
	var dark := hexc("#10181e")
	var soffit := hexc("#111a21")
	var body := func(p: Vector3, nn: Vector3) -> Color: return B.unfog(soffit if nn.y < -0.5 else dark, p)
	b.loft(f, bk, body, false)


## Blade A: light chamfer band above the cantilever top, thickening to 14 px and ending in a spike
## at (1004,105) against the upper light fin. Lies just behind RC so the pale fin hides its middle.
func blade_a() -> void:
	var pts := [Vector2(803, cant_top(803)), Vector2(808, 192.5), Vector2(822, 183.5), Vector2(834, 175.5),
		Vector2(861, 161.5), Vector2(878, 152.1), Vector2(890, 146.5), Vector2(902, 140.1), Vector2(914, 135.4),
		Vector2(926, 130.4), Vector2(934, 127.6), Vector2(969, 117.2), Vector2(984, 111.9), Vector2(1004, 104.2),
		Vector2(1004, 106.1), Vector2(984, 117.5), Vector2(969, 126.4), Vector2(961.6, cant_top(961.6)),
		Vector2(930, cant_top(930)), Vector2(870, cant_top(870)), Vector2(820, cant_top(820))]
	face(shifted(RC, 0.3), pts, uramp([[840, "#3a484d"], [930, "#38454a"], [975, "#333f45"], [1000, "#363f45"]]), [], [930.0, 975.0])


# =====================================================================================
# Lower recess under the cantilever (RL), the light column (u 710-743), window W3
# =====================================================================================

func lower_recess() -> void:
	keep = above_uw_floor()
	# deep dark wall behind stairs / landing / doorway alcove (#111a21); no lamp receptivity so the
	# junction's alcove lamp does not paint it
	b.light = 0.0
	face(RL, [Vector2(707, cant_bot(707) - 8), Vector2(962, cant_bot(962) - 8), Vector2(962, 545), Vector2(707, 545)], flat("#111a21"))
	b.light = 0.35
	# light column under the cantilever: haze ramp lighter toward the walkway
	var col_stops := [[320, "#16222a"], [340, "#18242c"], [360, "#19262e"], [380, "#1b2a31"], [400, "#1f2e35"], [420, "#223036"], [440, "#263339"], [460, "#2d3638"], [500, "#2f3839"]]
	face(frontal(91.2), [Vector2(709.7, 320.3), Vector2(743.5, 315.1), Vector2(743.5, 540), Vector2(709.7, 540)],
		vramp(col_stops), stop_keys(col_stops))
	keep = PackedVector2Array()
	# window W3 (u 825.5-838.5, v 307.5-354), 2 x 2 dim panes. Its lower part overlaps the
	# junction's frontal back wall (d 90, from v 340), so it sits just in front of that wall.
	var wl := frontal(89.9)
	face(shifted(wl, 0.03), [Vector2(825.0, 306.5), Vector2(839.5, 305.5), Vector2(839.5, 355.5), Vector2(825.0, 356.0)], flat("#1c1512"))
	var flat_h := [[0.0, 0.92], [0.5, 1.0], [1.0, 0.9]]
	lit_pane(wl, Vector2(825.5, 308.5), Vector2(830.5, 308.5), Vector2(830.5, 329.5), Vector2(825.5, 329.5), "#6c594b", "#52453d", "#5c4940", flat_h, 2)
	lit_pane(wl, Vector2(825.5, 330.5), Vector2(830.5, 330.5), Vector2(830.5, 353.8), Vector2(825.5, 353.8), "#5d4941", "#60473f", "#6a4f48", flat_h, 2)
	lit_pane(wl, Vector2(833.5, 307.5), Vector2(838.5, 307.0), Vector2(838.5, 328.5), Vector2(833.5, 328.5), "#745845", "#6d5042", "#544836", flat_h, 2)
	lit_pane(wl, Vector2(833.5, 329.5), Vector2(838.5, 329.5), Vector2(838.5, 353.3), Vector2(833.5, 353.3), "#62503f", "#684a39", "#675240", flat_h, 2)


# =====================================================================================
# Wall right of the doorway (u 913-984): x = 23.6 wall with the tall window W4, frontal pier face
# =====================================================================================

func lower_wall() -> void:
	var y_bot := -0.6
	var vb0 := row_at(LOWW, 913.5, y_bot)
	var vb1 := row_at(LOWW, 961.6, y_bot)
	# dark wall
	face(LOWW, [Vector2(913.5, cant_bot(913.5) - 6), Vector2(961.6, cant_bot(961.6) - 6), Vector2(961.6, vb1), Vector2(913.5, vb0)],
		vramp([[300, "#11181e"], [420, "#12191f"], [500, "#141d22"]]), [420.0])
	# light strip right of the alcove (u 913.5-924.8, from v 351.6), warm where the alcove lamp spills
	var ls := shifted(LOWW, -0.02)
	var ls_stops := [[355, "#1c2528"], [380, "#212a2d"], [393, "#2a2c2c"], [403, "#36332f"], [420, "#393532"], [432, "#33312e"], [442, "#2b2f2f"], [460, "#252d2f"], [480, "#262e31"], [520, "#242c2f"]]
	face(ls, [Vector2(913.5, 351.6), Vector2(924.8, 351.6), Vector2(924.8, row_at(LOWW, 924.8, y_bot)), Vector2(913.5, vb0)],
		vramp(ls_stops), stop_keys(ls_stops))
	# panel below the tall window (u 942.3-960.9, v 398.5 down)
	var pn := [[400, "#262c2f"], [440, "#292d2f"], [470, "#2c3031"], [500, "#2c3032"], [525, "#292e31"]]
	face(ls, [Vector2(942.3, 398.5), Vector2(960.9, 398.5), Vector2(960.9, row_at(LOWW, 960.9, y_bot)), Vector2(942.3, row_at(LOWW, 942.3, y_bot))],
		vramp(pn), stop_keys(pn))
	# tall window W4 u 942.5-960.5, v 291-398.5: dark frame, 2 columns x 3 rows of lit panes
	var wp := shifted(LOWW, -0.04)
	face(shifted(LOWW, -0.03), [Vector2(942.0, 291.5), Vector2(961.4, 289.5), Vector2(961.4, 398.5), Vector2(942.0, 398.5)], flat("#1b130d"))
	var cols := [
		[942.5, 949.5, [[293.2, 317.5], [319.5, 357.5], [359.5, 398.5]], [["#654d3d", "#614432", "#6c4a3a"], ["#6f4b36", "#7e553c", "#af774c"], ["#9b6942", "#af7144", "#d19158"]]],
		[954.5, 960.6, [[290.8, 316.3], [318.5, 356.5], [358.5, 398.5]], [["#6b4e3b", "#6c4d36", "#6b4837"], ["#794e38", "#8a5838", "#b77d4c"], ["#a36c3f", "#b27846", "#d79154"]]],
	]
	for c in cols:
		for k in 3:
			var vr: Array = c[2][k]
			var cc: Array = c[3][k]
			lit_pane(wp, Vector2(c[0], vr[0]), Vector2(c[1], vr[0]), Vector2(c[1], vr[1]), Vector2(c[0], vr[1]), cc[0], cc[1], cc[2])
	# frontal pier face right of the tall window (u 961.6-983.4, flat bottom at v 535.5 -> d 54.7)
	rect(frontal(54.7), 961.0, 200, 983.4, 541, vramp([[230, "#10181e"], [330, "#11191f"], [420, "#121b20"], [520, "#141d21"]]), [330.0, 420.0])
	var pier := frontal(54.7)
	var a0 := hit(WALK, 983.45, 200.0)
	var a1 := hit(WALK, 983.45, 541.0)
	var f0 := hit(pier, 983.4, 200.0)
	var f1 := hit(pier, 983.4, 541.0)
	var side_n := Vector3(-(f0.z - a0.z), 0.0, f0.x - a0.x).normalized()   # faces cameras left of the ray plane
	if side_n.x > 0.0:
		side_n = -side_n
	b.quad(a0, f0, f1, a1, flat("#11191f"), side_n)


# =====================================================================================
# Walkway wall x = 22.9 (u 984-1215): light / dark / warm-grey fins down to the floor
# =====================================================================================

func walkway_wall() -> void:
	var y_bot := -0.6
	cuts = shop_openings()
	# [plane, left edge, right edge, color stops]
	var fins := [
		[WALK, E_LF2_L, E_LF2_R, [[0, "#344245"], [200, "#354346"], [380, "#364447"], [450, "#344245"], [520, "#364244"]]],
		[WALK_D, E_LF2_R, E_G1_L, [[0, "#151f24"], [300, "#141f23"], [400, "#162024"], [460, "#182125"], [520, "#1d2426"]]],
		[WALK, E_G1_L, E_G1_R, [[0, "#494e4b"], [80, "#4a4f4b"], [150, "#434b48"], [200, "#3f4845"], [250, "#3d4644"], [300, "#3a4342"], [350, "#363f3e"], [400, "#333c3c"], [450, "#323a39"], [520, "#343a38"]]],
		[WALK_D, E_G1_R, E_G2_L, [[0, "#131b1f"], [60, "#121b20"], [140, "#162023"], [250, "#182125"], [350, "#172023"], [450, "#171f22"], [520, "#1d2224"]]],
		[WALK, E_G2_L, E_G2_R, [[0, "#4c524d"], [80, "#4c524c"], [150, "#484d4a"], [200, "#444b46"], [250, "#404946"], [300, "#3c4542"], [350, "#394240"], [400, "#353e3b"], [450, "#353b39"], [520, "#373b38"]]],
		[WALK_D, E_G2_R, E_G3_L, [[0, "#131c21"], [100, "#141c21"], [175, "#172023"], [275, "#182224"], [350, "#192324"], [400, "#1b2527"], [450, "#202729"], [520, "#22292a"]]],
		[WALK, E_G3_L, E_G3_R, [[0, "#4a4f49"], [100, "#49504a"], [150, "#464c49"], [200, "#424b48"], [250, "#404948"], [300, "#3e4745"], [380, "#3c4544"], [430, "#3c4240"], [520, "#3c4240"]]],
		[WALK_D, E_G3_R, E_G4_L, [[0, "#121b21"], [100, "#151d24"], [250, "#162024"], [330, "#172024"], [375, "#1c2429"], [400, "#1f282a"], [430, "#242c2d"], [520, "#262d2e"]]],
		[WALK, E_G4_L, E_G4_R, [[0, "#484e4a"], [100, "#434c4a"], [150, "#424b48"], [250, "#414a48"], [350, "#404848"], [400, "#3f4545"], [430, "#3e433f"], [520, "#3e433f"]]],
	]
	for f in fins:
		var el: Array = f[1]
		var er: Array = f[2]
		if f[0] == WALK_D:
			el = widen(el, -3.0)
			er = widen(er, 3.0)
		stripe(f[0], el, er, -150.0, y_bot, vramp(f[3]), stop_keys(f[3]))
	cuts = []
	# upper light fin u 1003.6-1034.7 and upper dark stripe u 1034.7-1059.9 end inside blade B
	var up_d := xplane(23.05)
	face(WALK, [Vector2(1003.6, -150), Vector2(1034.7, -150), Vector2(1034.7, bladeb_top(1034.7) + 2.0), Vector2(1003.6, bladeb_top(1003.6) + 2.0)], flat("#344245"))
	face(up_d, [Vector2(1034.7, -150), Vector2(1059.9, -150), Vector2(1059.9, bladeb_top(1059.9) + 1.0), Vector2(1034.7, bladeb_top(1034.7) + 1.0)], flat("#10171d"))
	# lower light fin u 983.4-1021.6 and lower dark stripe u 1021.6-1059.9 start under blade B
	var lf := [[130, "#354346"], [300, "#364447"], [450, "#354346"], [520, "#364244"]]
	face(WALK, [Vector2(983.4, 131.0), Vector2(1021.6, bladeb_top(1021.6)), Vector2(edge_u(E_LF1_R, 560), row_at(WALK, edge_u(E_LF1_R, 560), y_bot)),
		Vector2(983.4, row_at(WALK, 983.4, y_bot))], vramp(lf), stop_keys(lf))
	var ld := [[110, "#11191e"], [300, "#121a20"], [420, "#131c21"], [520, "#151d21"]]
	face(WALK_D, [Vector2(1018.6, bladeb_top(1018.6)), Vector2(1062.9, bladeb_top(1062.9)),
		Vector2(1062.9, row_at(WALK_D, 1062.9, y_bot)), Vector2(1018.6, row_at(WALK_D, 1018.6, y_bot))], vramp(ld), stop_keys(ld))


## Blade B: thin light spike over the fin tops, from (984.5,130.3) up to the tip at (1060.5,92)
func blade_b() -> void:
	var pts := [Vector2(984.0, 130.8), Vector2(986, bladeb_top(986)), Vector2(1004, bladeb_top(1004)), Vector2(1022, bladeb_top(1022)),
		Vector2(1040, bladeb_top(1040)), Vector2(1058, bladeb_top(1058)), Vector2(1060.5, bladeb_top(1060.5)),
		Vector2(1060.5, 93.9), Vector2(1057, 96.0), Vector2(1048, 103.4), Vector2(1039, 109.9), Vector2(1030, 116.7), Vector2(1024, 121.4),
		Vector2(1021.6, 123.6), Vector2(1012, 125.8), Vector2(1003, 127.7), Vector2(995, 129.6), Vector2(988, 130.8)]
	face(xplane(22.7), pts, uramp([[990, "#414e51"], [1003, "#4a5557"], [1040, "#4a5358"], [1058, "#3a4348"]]), [], [1003.0, 1040.0])


# =====================================================================================
# Above the shop (u 1214.5-1400, v 0 .. awning ~415): receding wall x = 23.03 behind the shop
# facade (x = 23). Panels: dark 1214.5-1274.9, medium 1274.9-1349, dark 1349-1356, then the
# lighter block whose top edge (y 10.64) recedes toward the VP: (1358,244.5) .. (1398,234.5).
# =====================================================================================

## Openings in the shop author's facade (walkway wall x ~ 23) that my walls behind / beside it
## must leave free: the door (u 1195.5-1217, y < 2.58) and the window with its frames
## (u 1250-1384, y < 3.35), so the door panel and the lit interior stay visible.
func shop_openings() -> Array:
	var door_l := row_at(WALK, 1195.0, 2.62)
	var door_r := row_at(WALK, 1217.5, 2.62)
	var win_l := row_at(SHOPW, 1249.5, 3.4)
	var win_r := row_at(SHOPW, 1384.5, 3.4)
	return [
		PackedVector2Array([Vector2(1195.0, door_l), Vector2(1217.5, door_r), Vector2(1217.5, 760), Vector2(1195.0, 760)]),
		PackedVector2Array([Vector2(1249.5, win_l), Vector2(1384.5, win_r), Vector2(1384.5, 760), Vector2(1249.5, 760)]),
	]


func shop_block() -> void:
	cuts = shop_openings()
	var y_bot := -0.6
	stripe(SHOPW, E_G4_R, E_MED_L, -150.0, y_bot, flat("#121b20"))
	var med := [[0, "#212c30"], [340, "#212c30"], [375, "#232d31"], [410, "#242e32"]]
	stripe(SHOPW, E_MED_L, E_MED_R, -150.0, y_bot, vramp(med), stop_keys(med))
	stripe(SHOPW, E_MED_R, E_BLK_L, -150.0, y_bot, flat("#111a1f"))
	face(SHOPW, [Vector2(1355.0, -150), Vector2(1401.0, -150), Vector2(1401.0, 236.0), Vector2(1355.0, 247.0)], flat("#111a1f"))
	# lighter block below its top edge
	var blk := xplane(23.02)
	face(blk, [Vector2(1356.2, 244.6), Vector2(1401.0, 233.8), Vector2(1401.0, row_at(blk, 1401.0, y_bot)), Vector2(1355.8, row_at(blk, 1355.8, y_bot)),
		Vector2(1355.8, 310.0)], vramp([[250, "#222d31"], [300, "#232e32"], [380, "#212c30"], [410, "#222d32"]]), [300.0, 380.0])
	# light cap line along its top edge (1-4 px)
	face(xplane(23.01), [Vector2(1357.5, 243.6), Vector2(1401.0, 233.0), Vector2(1401.0, 238.6), Vector2(1357.5, 245.0)], flat("#3a464b"))
	cuts = []


## Dark backstop behind the whole walkway wall and the wall above the shop (plane x = 23.1,
## behind the fins x 22.9, stripes x 23.0-23.05 and panels x 23.02-23.03). Hidden from the
## concept camera; when the camera drifts it fills the sub-pixel seams that open between those
## thin planes. The shop's door and window stay open so its interior remains visible.
func wall_backstop() -> void:
	cuts = shop_openings()
	stripe(xplane(23.1), [[0.0, 983.4], [600.0, 983.4]], [[0.0, 1401.0], [600.0, 1401.0]], -150.0, -0.6, flat("#121b20"))
	cuts = []
