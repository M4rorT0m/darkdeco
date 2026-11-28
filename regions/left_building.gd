extends RefCounted
## LEFT BUILDING (author: left) - the dark art-deco tower framing the left edge of the concept
## (concept px u 0..287, full height).
##
## Massing (real 3D; the camera sits at x=0, so the tower's +X faces look into the canyon and
## recede toward the vanishing point (530, 440)):
##   L  buttress   front z=-22 (u <62.2); its +X face is the lit "pillar" u 62.2-113 (v 389-941);
##                 its top is a 45 deg roof sloping down toward the canyon (lit band (0,288)-(113,396)).
##   A  main mass  front z=-24.75 (u <166.75); +X face = lit band u 166.75-201.55; it rests on a
##                 lit diagonal strut (113,686)-(201,592)-(224,608)-(113,767).
##   B  rear tower front z=-53.44 (u 201.5-235.6), 45 deg chamfer (u 235.6-245.2), +X face
##                 (u 245.2-270.7; 276 near the top, cornice bump at v 103-142); warm-lit crown.
##   D  base       same front plane, wider (to u 250.55), chamfer u 250.55-264, canyon wall
##                 x=-14.4 (u 264-282 above the bridge deck, -287.1 below it).  The left bridge
##                 (near face z=-57.42) abuts this wall.
##   core          a dark backing plane (z=-62) just inside the silhouette.
## Faces are authored in concept pixels ON their 3D planes (ray/plane intersection), so they land
## exactly on the painting while being physically placed surfaces.
## All coordinates are CONTINUOUS concept coordinates (pixel i spans [i, i+1)); edges were
## measured with sub-pixel row/column scans of reference/concept.jpg.
## Colors are final (fog 0, no lamp light), sampled from the concept (rect medians).

const B = preload("res://scripts/builder.gd")

# ---- depths ----------------------------------------------------------------------------------
const D_L := 22.0         # buttress front
const D_A := 24.75        # main mass front
const D_STRUT := 24.70    # lit diagonal strut under A (just in front of A)
const D_B := 53.44        # rear tower + base front plane (base canyon wall lands on x=-14.4)

# ---- palette ---------------------------------------------------------------------------------
const FRONT := "#0f161c"        # frontal faces: (10-70,100-280) (5-55,400-600)
const FRONT_B := "#0e151b"      # rear tower / base front (205-232,100-450) (120-195,800-930)
const PILLAR := "#16232b"       # L +X face (66-110, 420-930)
const ROOF_L := "#223138"       # L sloped top band (30,320)
const SIDE_A := "#17242c"       # A +X face, top -> #18252d lower down
const SIDE_A_LOW := "#18252d"
const STRUT := "#203139"        # diagonal strut (130-170, 660-690)
const CHAMF_B_TOP := "#181f26"  # B chamfer beside the crown (240, 20-60)
const CHAMF_B := "#19252b"      # B chamfer (238-244, 80-300) -> #1a272e (300-470)
const CHAMF_B_LOW := "#1a272e"
const SIDE_B := "#131c23"       # B +X face (249-268, 10-450)
const BUMP := "#172128"         # cornice bump on the silhouette (278,115)
const TRI := "#24333a"          # small lit facet (238-246, 484-500)
const CHAMF_D := [[600.0, "#17252c"], [800.0, "#18262e"], [900.0, "#1d2b34"]]  # D chamfer (252-262, 540-941)
const SIDE_D := [[600.0, "#131d23"], [760.0, "#141f27"]]  # D canyon wall (266-280, 520-700) (266-284, 700-930)
const RIM_D := "#17252d"        # 1 px lit rim on the wall's back edge above the deck (281, 465-520)


func build(b) -> void:
	b.fog = 0.0     # painted colors are final
	b.light = 0.0   # no lamp reaches this facade in the concept
	_core(b)
	_buttress_L(b)
	_mass_A(b)
	_strut(b)
	_tower_BD(b)
	_crown(b)
	_window_A(b)
	_window_B(b)
	_window_C(b)


# =============================================================================================
# helpers
# =============================================================================================

static func S(c) -> Dictionary:
	return {"all": c, "fog": 0.0, "light": 0.0}


static func V(u: float, v: float) -> Vector2:
	return Vector2(u, v)


## 3D point on the plane (normal n through q) that renders at concept pixel (u, v).
static func on_plane(u: float, v: float, n: Vector3, q: Vector3) -> Vector3:
	var dir := Vector3((u - B.U0) / B.F, -(v - B.V0) / B.F, -1.0)
	var t: float = n.dot(q - B.CAM) / n.dot(dir)
	return B.CAM + dir * t


static func plane_z(d: float) -> Array:
	return [Vector3(0, 0, 1), Vector3(0, 0, -d)]


static func plane_x(x: float) -> Array:
	return [Vector3(1, 0, 0), Vector3(x, 0, 0)]


## 45 deg chamfer between a front face (depth d_f, right edge seen at column u_c) and the
## +X side wall (chamfer/wall edge seen at column u_e).  Returns its plane, the wall x and
## the depth where the wall starts.
static func chamfer(u_c: float, d_f: float, u_e: float) -> Dictionary:
	var x_c: float = (u_c - B.U0) * d_f / B.F
	var k: float = (u_e - B.U0) / B.F
	var c: float = (k * d_f - x_c) / (1.0 - k)
	return {"plane": [Vector3(1, 0, 1).normalized(), Vector3(x_c, 0, -d_f)], "x": x_c + c, "d": d_f + c}


## Planar polygon given in concept pixels, placed on `plane` ([normal, point]).
func face(b, px: Array, plane: Array, shade) -> void:
	var pts := PackedVector3Array()
	for p in px:
		pts.append(on_plane(p.x, p.y, plane[0], plane[1]))
	b.poly(pts, shade)


## Same, colored by a ramp over screen rows (stops [[v, color], ...]); sliced at every stop so
## the per-vertex interpolation reproduces the ramp exactly.
func grad_face(b, px: Array, plane: Array, stops: Array) -> void:
	var cuts: Array = [-INF]
	for s in stops:
		cuts.append(float(s[0]))
	cuts.append(INF)
	for i in range(cuts.size() - 1):
		var piece: Array = clip_v(px, cuts[i], cuts[i + 1])
		if piece.size() < 3:
			continue
		var pts := PackedVector3Array()
		for p in piece:
			pts.append(on_plane(p.x, p.y, plane[0], plane[1]))
		b.poly(pts, func(p3: Vector3, _n: Vector3) -> Color: return ramp(stops, B.proj(p3).y))


static func ramp(stops: Array, x: float) -> Color:
	if x <= float(stops[0][0]):
		return Color(stops[0][1])
	for i in range(1, stops.size()):
		if x <= float(stops[i][0]):
			var k: float = (x - float(stops[i - 1][0])) / maxf(float(stops[i][0]) - float(stops[i - 1][0]), 1e-6)
			return Color(stops[i - 1][1]).lerp(Color(stops[i][1]), k)
	return Color(stops[stops.size() - 1][1])


## Clip a px polygon to the band v0 <= v <= v1 (Sutherland-Hodgman, two horizontal lines).
static func clip_v(poly: Array, v0: float, v1: float) -> Array:
	return _clip_half(_clip_half(poly, v0, true), v1, false)


static func _clip_half(poly: Array, vc: float, keep_greater: bool) -> Array:
	if is_inf(vc) or poly.size() < 3:
		return poly
	var out: Array = []
	var n: int = poly.size()
	for i in n:
		var a: Vector2 = poly[i]
		var c: Vector2 = poly[(i + 1) % n]
		var ain: bool = (a.y >= vc) if keep_greater else (a.y <= vc)
		var cin: bool = (c.y >= vc) if keep_greater else (c.y <= vc)
		if ain:
			out.append(a)
		if ain != cin:
			out.append(a.lerp(c, (vc - a.y) / (c.y - a.y)))
	return out


## Shade callable giving each vertex the color of the nearest listed corner (per-vertex colors).
## (Callable shades use the builder defaults b.fog / b.light, both 0 in build().)
static func corner_colors(pts: Array, cols: Array) -> Callable:
	return func(p3: Vector3, _n: Vector3) -> Color:
		var best: int = 0
		var bd: float = INF
		for i in pts.size():
			var dd: float = p3.distance_squared_to(pts[i])
			if dd < bd:
				bd = dd
				best = i
		return Color(cols[best])


# =============================================================================================
# core: a dark backing plane behind all faces, 1.5 px inside the silhouette, so MSAA samples
# falling between two faces that share a corner edge never see the sky behind the tower
# =============================================================================================
func _core(b) -> void:
	var px := [V(-40, -40), V(274.5, -40), V(274.5, 104), V(269, 142), V(269, 456), V(280, 466),
		V(280, 628), V(285.3, 628), V(285.3, 990), V(-40, 990)]
	face(b, px, plane_z(62.0), S("#111a20"))


# =============================================================================================
# L - buttress in front of the main mass (u 0-113, v 288-941)
# =============================================================================================
func _buttress_L(b) -> void:
	var x_l: float = (62.2 - B.U0) * D_L / B.F       # its +X wall
	var d_back: float = x_l * B.F / (113.0 - B.U0)   # depth where that wall reaches u 113
	# front face; top edge = roof eave  v = 0.9415 u + 330.53
	face(b, [V(-40, 292.9), V(62.2, 389.1), V(62.2, 990), V(-40, 990)], plane_z(D_L), S(FRONT))
	# +X face = lit pillar u 62.2-113, top edge (62.2,388.7)-(113,395.9)
	face(b, [V(62.2, 388.7), V(113.0, 395.9), V(113.0, 990), V(62.2, 990)], plane_x(x_l), S(PILLAR))
	# 45 deg roof sloping down toward the canyon: eave on the front plane, ridge
	# (v = 0.9556 u + 288.04) on the back plane
	var fl: Vector3 = B.P(-40, 292.9, D_L)
	var fr: Vector3 = B.P(62.2, 389.1, D_L)
	var br: Vector3 = B.P(113.0, 396.0, d_back)
	var bl: Vector3 = B.P(-40, 249.8, d_back)
	b.tri(fl, fr, br, S(ROOF_L))
	b.tri(fl, br, bl, S(ROOF_L))


# =============================================================================================
# A - main mass (front u <166.75, lit +X face u 166.75-201.55), resting on the strut
# =============================================================================================
func _mass_A(b) -> void:
	var x_a: float = (166.75 - B.U0) * D_A / B.F
	# front face: bottom edge runs inside the strut (hidden)
	face(b, [V(-40, -40), V(166.75, -40), V(166.75, 650), V(100, 720), V(-40, 720)], plane_z(D_A), S(FRONT))
	# +X face: the lit vertical band; bottom hidden by the strut
	grad_face(b, [V(166.75, -40), V(201.55, -40), V(201.55, 602), V(166.75, 645)], plane_x(x_a),
		[[50.0, SIDE_A], [500.0, SIDE_A_LOW]])


# =============================================================================================
# lit diagonal strut under A: upper edge slope -1.067, lower edge slope -1.428,
# top-right edge (201.2,592.4)-(224,608.2)
# =============================================================================================
func _strut(b) -> void:
	face(b, [V(100, 700.1), V(201.2, 592.4), V(224.0, 608.2), V(100, 785.9)], plane_z(D_STRUT), S(STRUT))


# =============================================================================================
# B (rear tower) + D (base / bridge abutment): one front plane z=-53.44
# =============================================================================================
func _tower_BD(b) -> void:
	# front face: crown edge on top (v = 15.4 + 1.206 (u - 201.5)), right edge 235.6 (tower),
	# 250.55 (base) below the little lit facet at v 482-519; left part hidden behind A / strut.
	var front := [V(195, 7.6), V(235.6, 56.5), V(235.6, 484), V(250.55, 495), V(250.55, 990),
		V(90, 990), V(90, 560), V(195, 560)]
	face(b, front, plane_z(D_B), S(FRONT_B))

	# B: chamfer u 235.6-245.2 (darker beside the crown) and +X wall
	var cb: Dictionary = chamfer(235.6, D_B, 245.2)
	face(b, [V(239.4, -40), V(245.2, -40), V(245.2, 64), V(239.4, 64)], cb["plane"], S(CHAMF_B_TOP))
	grad_face(b, [V(235.6, 56.5), V(239.4, 64), V(245.2, 64), V(245.2, 490), V(235.6, 490)], cb["plane"],
		[[100.0, CHAMF_B], [300.0, CHAMF_B], [450.0, CHAMF_B_LOW]])
	var side_b := [V(245.2, -40), V(275.95, -40), V(275.95, 103), V(270.7, 142), V(270.7, 530), V(245.2, 530)]
	face(b, side_b, plane_x(cb["x"]), S(SIDE_B))
	# cornice bump on the silhouette (v 103-142, out to u 281.5), slightly in front of the wall
	face(b, [V(275.95, 103), V(279.5, 105.5), V(281.5, 109.5), V(281.5, 133.5), V(271, 142.5), V(270.7, 142)],
		plane_x(cb["x"] + 0.05), S(BUMP))

	# small lit facet where the tower chamfer steps out to the base chamfer
	face(b, [V(235.85, 482.0), V(247.2, 482.0), V(263.8, 492.7), V(235.85, 519.3)], plane_z(D_B - 0.05), S(TRI))

	# D: chamfer u 250.55-264 and canyon wall x=-14.4
	var cd: Dictionary = chamfer(250.55, D_B, 264.0)
	grad_face(b, [V(250.55, 484.3), V(264.0, 493.3), V(264.0, 990), V(250.55, 990)], cd["plane"],
		CHAMF_D)
	var side_d := [V(264.0, 470), V(270.7, 457), V(282.0, 465.5), V(282.0, 600), V(287.1, 626),
		V(287.1, 990), V(264.0, 990)]
	grad_face(b, side_d, plane_x(cd["x"]), SIDE_D)
	# lit 1 px rim on the wall's back edge above the deck
	face(b, [V(281.0, 464.5), V(282.0, 465.5), V(282.0, 520), V(281.0, 520)], plane_x(cd["x"] + 0.03), S(RIM_D))
	# lit pier cap rising from below the frame at the base's corner (u 251.5-273, v 865-941)
	var cap := [V(251.5, 990), V(251.5, 873), V(255.5, 868), V(261.5, 865.5), V(267.5, 868.5), V(272.5, 877),
		V(272.8, 888), V(270.8, 912), V(264.5, 930), V(263.8, 990)]
	grad_face(b, cap, plane_z(D_B - 0.3), [[866.0, "#1c2a33"], [880.0, "#1f2d36"], [941.0, "#1f2d36"]])
	# dark line just inside the rim (u 280, v 463-519) and the dark joint where the bridge deck
	# meets the wall (u 280-281, v 519-531)
	face(b, [V(280.0, 463.5), V(281.0, 464.5), V(281.0, 519), V(280.0, 519)], plane_x(cd["x"] + 0.03), S("#0f1c25"))
	face(b, [V(279.8, 519), V(281.4, 519), V(281.4, 531.5), V(279.8, 531.5)], plane_x(cd["x"] + 0.04), S("#0d1418"))


# =============================================================================================
# warm-lit sloped crown of tower B (u 200-240, v 0-66), seen above its front edge; vertical
# fins: dark slot u 212.5-216.5 (v <33), dark notch u 224.5-229.5 (v <12)
# =============================================================================================
func _crown(b) -> void:
	var d: float = D_B - 0.4
	var edge := func(u: float) -> float: return 15.4 + 1.206 * (u - 201.5)
	# warm strips: [u0, u1, ramp stops]
	var strips := [
		[195.0, 212.6, [[0.0, "#383a3c"], [12.0, "#44403e"], [24.0, "#4c4844"]]],
		[217.2, 224.6, [[0.0, "#353a38"], [15.0, "#403d3a"], [33.0, "#514843"], [42.0, "#554c45"]]],
		[224.6, 229.6, [[0.0, "#2e3233"], [30.0, "#3e3e3a"], [45.0, "#4b4641"]]],
		[229.6, 239.5, [[0.0, "#303637"], [30.0, "#40413c"], [48.0, "#4f4b42"], [58.0, "#58534d"]]],
	]
	for s in strips:
		var u0: float = s[0]
		var u1: float = s[1]
		var px: Array = [V(u0, -40), V(u1, -40)]
		if u1 >= 239.0:
			px.append_array([V(u1, 66.0), V(237.5, 61.5), V(234.5, 55.9)])
		else:
			px.append(V(u1, edge.call(u1)))
		px.append(V(u0, edge.call(u0)))
		grad_face(b, px, plane_z(d), s[2])
	# dark slot and notch (fins in shadow), dark gap beside the slot
	grad_face(b, [V(212.6, -40), V(217.2, -40), V(217.2, edge.call(217.2)), V(212.6, edge.call(212.6))], plane_z(d),
		[[0.0, "#161e27"], [30.0, "#1a1d22"]])
	face(b, [V(224.6, -40), V(229.6, -40), V(229.6, 12.5), V(224.6, 12.5)], plane_z(d - 0.02), S("#1a2427"))


# =============================================================================================
# windows - two narrow panes each, split by dark diagonal bars.  The painting's perspective of
# the panes is inconsistent with the wall, so they are authored in pixels (forced perspective)
# on a plane just in front of the wall.  Each pane column sits on a dark brown frame (the bars
# between sections are that frame showing through).  Every section has a color ramp along the
# pane (t: 0 top edge .. 1 bottom edge), 1 px lighter rims on its sides and a light sill line on
# its bottom edge.  Edges measured with sub-pixel R-channel scans (continuous coordinates).
# Section = [quad [tl, tr, br, bl], ramp stops, rim left, rim right, sill]
# =============================================================================================
const WIN_FRAME := "#170b03"

const WIN_A := [
	[   # left pane
		[[Vector2(83.3, -10), Vector2(94.8, -10), Vector2(95.0, 93.77), Vector2(83.4, 78.26)],
			[[0.0, "#875836"], [0.25, "#99663e"], [0.5, "#9c6539"], [1.0, "#97643f"]], "#86644b", "#8f6a4d", "#8a6548"],
		[[Vector2(83.8, 87.48), Vector2(95.1, 101.7), Vector2(95.7, 175.06), Vector2(84.1, 162.28)],
			[[0.0, "#a26942"], [0.5, "#a56a3f"], [0.53, "#d08b4d"], [1.0, "#d48e50"]], "#c49a72", "#cf9a64", "#cc9f75"],
	],
	[   # right pane
		[[Vector2(103.6, -7.2), Vector2(112.2, 7.4), Vector2(112.4, 50.13), Vector2(103.6, 34.09)],
			[[0.0, "#7f563a"], [0.5, "#905e38"], [1.0, "#97663b"]], "#86654c", "#8b6446", "#8c674d"],
		[[Vector2(103.6, 42.13), Vector2(112.9, 58.13), Vector2(113.6, 119.26), Vector2(103.7, 105.25)],
			[[0.0, "#986440"], [0.4, "#a46a3c"], [1.0, "#a06b41"]], "#956f54", "#9e7055", "#8a7063"],
		[[Vector2(103.8, 113.27), Vector2(113.6, 126.48), Vector2(113.9, 196.32), Vector2(103.9, 184.72)],
			[[0.0, "#a66b3c"], [0.46, "#aa6c3e"], [0.49, "#d18b4c"], [1.0, "#d39159"]], "#c39469", "#d6996b", "#cfa27a"],
	],
]

const WIN_B := [
	[
		[[Vector2(113.1, 327.03), Vector2(122.8, 335.08), Vector2(122.8, 393.3), Vector2(113.1, 389.6)],
			[[0.0, "#8a5c38"], [0.12, "#8f5f3a"], [0.16, "#ce8446"], [0.5, "#d18548"], [0.75, "#c37e44"], [1.0, "#b2733d"]], "#b07a4c", "#cd915f", "#ac7c56"],
		[[Vector2(113.1, 397.28), Vector2(122.8, 400.57), Vector2(122.85, 524.35), Vector2(113.1, 527.73)],
			[[0.0, "#5a452a"], [0.025, "#a06a35"], [0.04, "#c78447"], [0.3, "#d5904a"], [0.5, "#dd914e"], [1.0, "#d48d4a"]], "#dc9c62", "#e3a46e", "#c09670"],
	],
	[
		[[Vector2(131.4, 342.8), Vector2(140.2, 349.5), Vector2(140.4, 400.76), Vector2(131.4, 397.32)],
			[[0.0, "#895c3b"], [0.12, "#8f603d"], [0.17, "#ca8548"], [0.5, "#cc8b4b"], [0.62, "#b8793f"], [1.0, "#ab7240"]], "#b88858", "#c39064", "#a87c56"],
		[[Vector2(131.45, 405.17), Vector2(140.7, 408.06), Vector2(140.55, 518.4), Vector2(131.5, 521.19)],
			[[0.0, "#6e5747"], [0.03, "#835c42"], [0.045, "#b47e55"], [0.06, "#c88750"], [0.3, "#d09151"], [0.5, "#d69154"], [1.0, "#d29054"]], "#d6a773", "#d1a26e", "#c39a72"],
	],
]

const WIN_C := [
	[
		[[Vector2(201.9, 737.9), Vector2(210.35, 719.2), Vector2(210.4, 787.66), Vector2(202.0, 809.17)],
			[[0.0, "#936542"], [0.3, "#a06a3f"], [1.0, "#9e6741"]], "#9b7a5b", "#9d7154", "#8f6e52"],
		[[Vector2(202.1, 820.13), Vector2(210.35, 797.94), Vector2(210.5, 887.07), Vector2(202.4, 914.44)],
			[[0.0, "#9c6a43"], [0.37, "#a7704a"], [0.40, "#cd8f50"], [1.0, "#d39359"]], "#937251", "#a9815e", "#cda280"],
	],
	[
		[[Vector2(217.4, 702.5), Vector2(223.7, 689.5), Vector2(223.2, 760.72), Vector2(217.45, 774.86)],
			[[0.0, "#825836"], [0.4, "#8f5f39"], [0.7, "#a76e42"], [1.0, "#a46e45"]], "#a67554", "", "#916f54"],
		[[Vector2(217.4, 786.67), Vector2(223.8, 768.94), Vector2(222.6, 850.72), Vector2(217.45, 868.34)],
			[[0.0, "#966640"], [0.4, "#a26a3e"], [0.7, "#b87b4b"], [1.0, "#c28958"]], "#ae815a", "", "#bb9777"],
	],
]


# frame widths (left, right, top, bottom) in px, measured on the concept
func _window_A(b) -> void:
	_window(b, WIN_A, D_A - 0.03, Vector4(1.5, 2.0, 1.2, 2.0))


func _window_B(b) -> void:
	# window B is set slightly proud of the wall: its frame overlaps the pillar's back edge
	_window(b, WIN_B, 24.5, Vector4(1.6, 2.2, 1.2, 2.0))


func _window_C(b) -> void:
	_window(b, WIN_C, D_B - 0.04, Vector4(1.0, 1.2, 1.0, 1.5))


func _window(b, columns: Array, d: float, grow: Vector4) -> void:
	for col in columns:
		_frame(b, col, d + 0.02, grow)
		for sec in col:
			_pane(b, sec[0], d, sec[1], sec[2], sec[3], sec[4])


## Dark frame behind one pane column: hull of its sections grown by `grow` px.
func _frame(b, col: Array, d: float, grow: Vector4) -> void:
	var first: Array = col[0][0]
	var last: Array = col[col.size() - 1][0]
	var px := [first[0] + Vector2(-grow.x, -grow.z), first[1] + Vector2(grow.y, -grow.z),
		last[2] + Vector2(grow.y, grow.w), last[3] + Vector2(-grow.x, grow.w)]
	b.poly(PackedVector3Array([B.P(px[0].x, px[0].y, d), B.P(px[1].x, px[1].y, d),
		B.P(px[2].x, px[2].y, d), B.P(px[3].x, px[3].y, d)]), S(WIN_FRAME), Vector3(0, 0, 1))


## One pane section: ramp along the pane, side rims, sill line (all 1 px, slightly in front).
## The pane is sliced at every ramp stop, so steps in the ramp stay crisp.
func _pane(b, quad: Array, d: float, stops: Array, rim_l: String, rim_r: String, sill: String) -> void:
	var tl: Vector2 = quad[0]
	var tr: Vector2 = quad[1]
	var br: Vector2 = quad[2]
	var bl: Vector2 = quad[3]
	var ts: Array = [0.0]
	for st in stops:
		if float(st[0]) > ts[ts.size() - 1] + 1e-4 and float(st[0]) < 1.0:
			ts.append(float(st[0]))
	ts.append(1.0)
	for i in range(ts.size() - 1):
		var t0: float = ts[i]
		var t1: float = ts[i + 1]
		var a0: Vector2 = tl.lerp(bl, t0)
		var b0: Vector2 = tr.lerp(br, t0)
		var a1: Vector2 = tl.lerp(bl, t1)
		var b1: Vector2 = tr.lerp(br, t1)
		var c0: Color = ramp(stops, t0)
		var c1: Color = ramp(stops, t1)
		var p := [B.P(a0.x, a0.y, d), B.P(b0.x, b0.y, d), B.P(b1.x, b1.y, d), B.P(a1.x, a1.y, d)]
		b.quad(p[0], p[1], p[2], p[3], corner_colors(p, [c0, c0, c1, c1]), Vector3(0, 0, 1))
	var dr: float = d - 0.005
	var ox := Vector2(1.0, 0.0)
	if rim_l != "":
		_quad_px(b, [tl, tl + ox, bl + ox, bl], dr, rim_l)
	if rim_r != "":
		_quad_px(b, [tr - ox, tr, br, br - ox], dr, rim_r)
	if sill != "":
		var e: Vector2 = (br - bl).normalized()
		var nin := Vector2(e.y, -e.x) * 1.4      # 1.4 px into the pane, perpendicular to the sill
		_quad_px(b, [bl + nin, br + nin, br, bl], dr - 0.002, sill)


func _quad_px(b, px: Array, d: float, color: String) -> void:
	b.quad(B.P(px[0].x, px[0].y, d), B.P(px[1].x, px[1].y, d), B.P(px[2].x, px[2].y, d), B.P(px[3].x, px[3].y, d), S(color), Vector3(0, 0, 1))
