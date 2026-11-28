extends RefCounted
## LEFT BRIDGE (author: left) - the footbridge crossing the chasm from the left building to the
## main walkway junction (concept px u 281-790, v 505-941).
##
## Real 3D: deck top y=0, near face z=-57.42 (deck edge at v 530.56), dark kerb on the far edge
## z=-62.35..-62.55 (v 521.9-523.4), x from -17 (inside the left building, hidden) to 14.77 (the
## main walkway's railing line, where the walkway author takes over); its visible left end is the
## building's canyon wall (x=-14.4, u 281.7).  (WORLD_PLAN gives d 57.8 / 63.4 for v 530 / 522
## read as pixel indices; the painted edges are ~0.6-1 px lower in continuous coordinates, so the
## deck sits slightly nearer at the same y=0 - published as anchor "left_bridge_deck".)
## Below the deck the same front plane carries the spandrels, the left corbel against the
## building and the upper right pier;
## a big rounded arch opening shows the chasm.  The dark bands along the arch sides are the
## barrel's inner faces (lofted from the front opening edge back to the painted opening edge;
## the right one is deeper than physically consistent - forced perspective, as painted).
## Railing on the near edge only (top rail v 509-510.4, mid rail v 516-517.3, 12 posts; the
## painting shows no far railing).  All px coordinates are CONTINUOUS concept coordinates (pixel
## i spans [i, i+1)); edges were measured with sub-pixel scans.  Colors are final (fog 0, no lamp
## light), sampled from the concept.

const B = preload("res://scripts/builder.gd")

const D0 := 57.42         # near face of deck / spandrel plane (deck edge v 530.56)
const D_KERB := 62.35     # far kerb front (deck/kerb boundary v 523.4)
const D1 := 62.55         # far edge of the deck (back of the kerb)
const KERB_H := 0.093     # kerb top at v 521.9
const X_LEFT := -17.0     # deck runs into the left building (hidden behind it)
const U_WALL := 281.7     # visible left end of the bridge front = the building's canyon wall edge
const X_RIGHT := 14.77    # main walkway railing line (walkway author continues from here)
const L_BACK := 62.0      # depth of the painted opening edge on the left (barrel inner face)
const R_BACK := 68.5      # ... and on the right (deeper: the painting shows a wider band there)

# ---- palette (concept samples, row medians over u 300-760) -----------------------------------
const DECK_TOP := "#5e5e5b"     # v 524-528
const DECK_EDGE := "#7d7872"    # v 529 near-edge highlight
const DECK_FAR := "#646766"     # v 524 faint light line behind the kerb
const KERB := "#161d21"         # v 522 far edge
const FASCIA := "#1a252b"       # v 538-555
# shadowed slab edge under the deck lip, row medians v 531-537
const FASCIA_RAMP := [[531.0, "#1a1e21"], [532.0, "#0f171b"], [533.5, "#141e25"], [536.0, "#121d23"], [537.6, FASCIA]]
const SPANDREL := "#1a272d"     # (300,560) (330,560) (750,640)
const CORBEL := "#15222a"       # (290,610) left corbel against the building
const BAND_R := "#10171d"       # right arch side (720,600) (730,640)
const BAND_L_IN := "#0f1a21"    # left arch side, inner edge (313,571)
const PIER_LOW := [[680.0, "#111820"], [800.0, "#131c23"], [900.0, "#131e24"]]  # recessed lower right pier (740, 700..900)
const RAIL := "#11171b"         # rails / posts


func build(b) -> void:
	b.fog = 0.0
	b.light = 0.0
	_deck(b)
	_front_face(b)
	_arch_sides(b)
	_lower_right_pier(b)
	_railing(b)
	# walkable deck for gameplay (nav / people): y 0, x x0..x1 at depth d0 (near) .. d1 (far)
	b.anchor("left_bridge_deck", {"y": 0.0, "x0": (U_WALL - B.U0) * D0 / B.F, "x1": X_RIGHT,
		"d0": D0, "d1": D_KERB, "rail_d": D0 + 0.08, "rail_top": _y_at(509.0, D0 + 0.08)})


static func S(c) -> Dictionary:
	return {"all": c, "fog": 0.0, "light": 0.0}


static func V(u: float, v: float) -> Vector2:
	return Vector2(u, v)


## Frontal polygon in concept px at depth d, colored by a ramp over screen rows:
## stops = [[v, color], ...]. The polygon is sliced at every stop so the ramp is exact.
func grad_px(b, px: Array, d: float, stops: Array) -> void:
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
			pts.append(B.P(p.x, p.y, d))
		b.poly(pts, func(p3: Vector3, _n: Vector3) -> Color: return ramp(stops, B.proj(p3).y), Vector3(0, 0, 1))


static func ramp(stops: Array, x: float) -> Color:
	if x <= float(stops[0][0]):
		return Color(stops[0][1])
	for i in range(1, stops.size()):
		if x <= float(stops[i][0]):
			var k: float = (x - float(stops[i - 1][0])) / maxf(float(stops[i][0]) - float(stops[i - 1][0]), 1e-6)
			return Color(stops[i - 1][1]).lerp(Color(stops[i][1]), k)
	return Color(stops[stops.size() - 1][1])


## Clip a px polygon to the band v0 <= v <= v1 (Sutherland-Hodgman on two horizontal lines).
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


# =============================================================================================
# deck: top surface (v 522-530), far kerb
# =============================================================================================
func _deck(b) -> void:
	var d_edge: float = B.depth_for_row(529.15, 0.0)  # light near-edge strip v 529.15-530.56
	var d_far: float = B.depth_for_row(524.5, 0.0)    # faint light line behind the kerb v 523.4-524.5
	var x_wall: float = (U_WALL - B.U0) * D0 / B.F
	b.quad(B.Wd(x_wall, 0, D0), B.Wd(X_RIGHT, 0, D0), B.Wd(X_RIGHT, 0, d_edge), B.Wd(X_LEFT, 0, d_edge), S(DECK_EDGE), Vector3.UP)
	b.quad(B.Wd(X_LEFT, 0, d_edge), B.Wd(X_RIGHT, 0, d_edge), B.Wd(X_RIGHT, 0, d_far), B.Wd(X_LEFT, 0, d_far), S(DECK_TOP), Vector3.UP)
	b.quad(B.Wd(X_LEFT, 0, d_far), B.Wd(X_RIGHT, 0, d_far), B.Wd(X_RIGHT, 0, D_KERB), B.Wd(X_LEFT, 0, D_KERB), S(DECK_FAR), Vector3.UP)
	# far kerb: the dark line v 521.9-523.4
	b.box_d(X_LEFT, X_RIGHT, 0.0, KERB_H, D_KERB, D1, S(KERB))


# =============================================================================================
# front plane z=-D0: fascia (v 530.56-555.5) + spandrels + left corbel + upper right pier,
# with the arch opening cut out (outline = outer edge of the dark arch-side bands)
# =============================================================================================

# Arch edges measured with sub-pixel row scans of the concept (top -> down, same rows per pair).
# right side: front opening edge (outer edge of the dark band) and painted opening edge
const R_OUT := [Vector2(681, 555.5), Vector2(684.8, 557), Vector2(692.7, 559), Vector2(699.2, 561), Vector2(703.9, 563), Vector2(708.2, 565), Vector2(711.7, 567), Vector2(714.9, 569), Vector2(718.1, 571), Vector2(720.9, 573), Vector2(724.1, 575), Vector2(727, 577), Vector2(729.6, 579), Vector2(731.8, 581), Vector2(733.9, 583), Vector2(735.9, 585), Vector2(737.8, 587), Vector2(739.4, 589), Vector2(740.9, 591), Vector2(742, 593), Vector2(742.9, 595), Vector2(743.8, 597), Vector2(744.6, 599), Vector2(745.4, 601), Vector2(746, 603), Vector2(746.5, 605), Vector2(747, 607), Vector2(747.2, 609), Vector2(747.2, 662)]
const R_IN := [Vector2(645, 555.5), Vector2(647.6, 557), Vector2(651.2, 559), Vector2(655.9, 561), Vector2(659, 563), Vector2(663.3, 565), Vector2(666.2, 567), Vector2(670.2, 569), Vector2(672.3, 571), Vector2(674.9, 573), Vector2(678.6, 575), Vector2(681.4, 577), Vector2(684.2, 579), Vector2(687.2, 581), Vector2(689.6, 583), Vector2(691.9, 585), Vector2(694.4, 587), Vector2(697, 589), Vector2(699.1, 591), Vector2(701.4, 593), Vector2(703.4, 595), Vector2(705.6, 597), Vector2(707.4, 599), Vector2(709, 601), Vector2(710.4, 603), Vector2(712, 605), Vector2(713.3, 607), Vector2(714.2, 609), Vector2(714.3, 662)]
# left side: outer edge of the soft dark band (then the corbel, behind a 1.8 px lit rim, below v 595)
const L_OUT := [Vector2(341, 555.5), Vector2(339, 557), Vector2(335.4, 559), Vector2(331.5, 561), Vector2(327, 563), Vector2(322.8, 565), Vector2(319.4, 567), Vector2(315.8, 569), Vector2(312.8, 571), Vector2(309.9, 573), Vector2(307.4, 575), Vector2(304.8, 577), Vector2(302.8, 579), Vector2(300.4, 581), Vector2(298.8, 583), Vector2(296.5, 585), Vector2(295, 587), Vector2(293.8, 589), Vector2(292.3, 591), Vector2(291.1, 593), Vector2(283.5, 595), Vector2(283.5, 597), Vector2(283.5, 599), Vector2(283.5, 601), Vector2(283.5, 603), Vector2(283.5, 605), Vector2(283.5, 607), Vector2(283.5, 609), Vector2(283.5, 613), Vector2(283.5, 620), Vector2(283.5, 627.5)]
const L_IN := [Vector2(367, 555.5), Vector2(359, 557), Vector2(352.4, 559), Vector2(347.5, 561), Vector2(342.5, 563), Vector2(338.3, 565), Vector2(334.4, 567), Vector2(330.8, 569), Vector2(327.3, 571), Vector2(324.4, 573), Vector2(321.4, 575), Vector2(318.8, 577), Vector2(316.3, 579), Vector2(313.9, 581), Vector2(311.8, 583), Vector2(309.5, 585), Vector2(307.5, 587), Vector2(305.8, 589), Vector2(304.3, 591), Vector2(303.1, 593), Vector2(302, 595), Vector2(301, 597), Vector2(300.1, 599), Vector2(299.3, 601), Vector2(298.5, 603), Vector2(297.9, 605), Vector2(297.3, 607), Vector2(296.9, 609), Vector2(296.4, 613), Vector2(296.2, 620), Vector2(296, 627.5)]


func _front_face(b) -> void:
	# fascia strip from the deck edge (v 530.56) to the soffit (v 555.5), dark slab edge on top
	var v_edge: float = B.V0 + B.CAM.y * B.F / D0
	grad_px(b, [V(U_WALL, v_edge), V(786, v_edge), V(786, 555.5), V(U_WALL, 555.5)], D0, FASCIA_RAMP)
	# left spandrel + corbel against the building
	var left: Array = [V(U_WALL, 555.5)]
	for p in L_OUT:
		left.append(p)
	left.append(V(U_WALL, 628))
	b.poly_px(left, D0, S(SPANDREL))
	# right spandrel + upper pier (u 747-761.5; its bottom is cut diagonally (747.2,661)-(760,671))
	var right: Array = [V(761.5, 555.5), V(761.5, 672), V(760, 671), V(747.2, 661)]
	var r_out: Array = R_OUT.duplicate()
	r_out.reverse()
	for p in r_out:
		if p.y < 661.0:
			right.append(p)
	b.poly_px(right, D0, S(SPANDREL))


# =============================================================================================
# arch sides: ruled strips from the front opening edge (z=-D0) back to the painted edge
# =============================================================================================
func _strip(b, front: Array, back: Array, d_back: float, cols_front: Array, cols_back: Array) -> void:
	var f3: Array = []
	var k3: Array = []
	for i in front.size():
		f3.append(B.P(front[i].x, front[i].y, D0))
		k3.append(B.P(back[i].x, back[i].y, d_back))
	_strip3(b, f3, k3, cols_front, cols_back)


## Ruled strip between two 3D polylines with per-vertex colors.
func _strip3(b, f3: Array, k3: Array, cols_front: Array, cols_back: Array) -> void:
	for i in range(f3.size() - 1):
		var pts := [f3[i], f3[i + 1], k3[i + 1], k3[i]]
		var cols := [cols_front[i], cols_front[i + 1], cols_back[i + 1], cols_back[i]]
		b.quad(pts[0], pts[1], pts[2], pts[3], nearest_color(pts, cols))


static func nearest_color(pts: Array, cols: Array) -> Callable:
	return func(p3: Vector3, _n: Vector3) -> Color:
		var best: int = 0
		var bd: float = INF
		for i in pts.size():
			var dd: float = p3.distance_squared_to(pts[i])
			if dd < bd:
				bd = dd
				best = i
		return Color(cols[best])


func _arch_sides(b) -> void:
	# right: uniform dark, barrel inner face lofted back to R_BACK
	var cf: Array = []
	var ck: Array = []
	for i in R_OUT.size():
		cf.append(BAND_R)
		ck.append(BAND_R)
	_strip(b, R_OUT, R_IN, R_BACK, cf, ck)
	# left: the soft dark band - spandrel color at the front edge fading to dark within the
	# outer 30 % of the band near the soffit (sharper), more gradually lower down where the band
	# also lightens toward the corbel color; the corbel part (v >= 595) is uniform.
	var f3: Array = []
	var m3: Array = []
	var k3: Array = []
	var cf2: Array = []
	var cm2: Array = []
	for i in L_OUT.size():
		var v: float = L_IN[i].y
		var fo: Vector3 = B.P(L_OUT[i].x, L_OUT[i].y, D0)
		var ki: Vector3 = B.P(L_IN[i].x, L_IN[i].y, L_BACK)
		var t: float = clampf((v - 570.0) / (593.0 - 570.0), 0.0, 1.0)
		f3.append(fo)
		k3.append(ki)
		m3.append(fo.lerp(ki, lerpf(0.3, 0.85, t)))
		if v >= 594.0:
			cf2.append(CORBEL)
			cm2.append(CORBEL)
		else:
			cf2.append(SPANDREL)
			cm2.append(Color(BAND_L_IN).lerp(Color("#142129"), clampf((v - 575.0) / 18.0, 0.0, 1.0)).to_html(false))
	_strip3(b, f3, m3, cf2, cm2)
	_strip3(b, m3, k3, cm2, cm2)


# =============================================================================================
# lower right pier: recessed below the arch side (u 714.3-769.5, v 661-941); the walkway's
# supports take over at u ~770
# =============================================================================================
func _lower_right_pier(b) -> void:
	var px := [V(714.3, 655), V(747.5, 655), V(761, 664), V(769.5, 678), V(769.5, 990), V(714.3, 990)]
	grad_px(b, px, D0 + 1.0, PIER_LOW)


# =============================================================================================
# railing on the near edge: posts measured against the deck (v 524-528), rails at v 509 / 516
# =============================================================================================
const POSTS_U := [306.5, 343.9, 390.0, 428.1, 465.7, 503.0, 539.7, 575.7, 611.5, 646.9, 681.9, 718.5]


func _railing(b) -> void:
	var d: float = D0 + 0.08
	var x0: float = (U_WALL - B.U0) * d / B.F
	var x_top_end: float = (736.5 - B.U0) * d / B.F
	var x_mid_end: float = (745.5 - B.U0) * d / B.F
	# top rail rows 509.0-510.4, mid rail rows 516.0-517.3
	b.box_d(x0, x_top_end, _y_at(510.4, d), _y_at(509.0, d), d - 0.03, d + 0.03, S(RAIL))
	b.box_d(x0, x_mid_end, _y_at(517.3, d), _y_at(516.0, d), d - 0.025, d + 0.025, S(RAIL))
	for u in POSTS_U:
		var x: float = (u - B.U0) * d / B.F
		b.box_d(x - 0.05, x + 0.05, 0.0, _y_at(509.2, d), d - 0.04, d + 0.04, S(RAIL))


static func _y_at(v: float, d: float) -> float:
	return B.CAM.y - (v - B.V0) * d / B.F
