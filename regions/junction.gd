extends RefCounted
## JUNCTION - where the left bridge, the main walkway, the upper walkway and the stairs meet.
## Concept area u 560-990, v 350-530 (all px = reference/concept.jpg).
##
## 3D reading of the painting (meters, d = depth in front of the camera, see WORLD_PLAN):
##   * STAIRS stand on the walkway floor (y = 0) and climb toward +X along the building.
##     Their near face is a dark closed stringer (frontal plane d = DN, its floor line is
##     concept v 508.5). Treads run back in depth to the far parapet at d = DF: they converge
##     on the vanishing point like every depth line, which is why the painted treads slant
##     down-right and flatten toward eye level. 16 risers from x 17.1 to the landing nosing
##     at x 24.3. The painter drew the far side slightly higher than the near side, so the
##     treads tilt by 0.15 m over their 14 m length (invisible, keeps every edge on its line).
##   * The LANDING (floor y ~5.8, just above eye level, so only its lit front edge shows)
##     lies in a recess of the building behind the low podium wall that lines the walkway
##     (x = XW, top y 5.42). Its back wall (d = DF) holds the doorway alcove + gooseneck lamp.
##   * The UPPER WALKWAY is a raised gallery ramp left of the stairs, in front of right_upper's
##     left building (frontal d 88): near edge from d 64.5 (just behind the bridge, y 1.1) to
##     d 74 at the far end (y 3.5), back edge at d 87. It rises ~11 deg toward the far left and
##     its floor tilts ~2 deg up toward the back wall. The painting's railing does not shrink
##     with distance, so the railing is authored on its painted lines (0.8 m near, 0.5 m far):
##     forced perspective. At the junction it ends above the stair base (hidden 1.1-1.7 m drop
##     on its right side, like the painting); anchors give the people author an access ramp.
##     NPC: concept feet (695, 480) land on the gallery floor at d ~82 -> 28 px tall at the
##     painted people scale (the bridge NPC is 39 px at d 59.8 = 2.33 m).
##   NOTE for right_upper: the junction needs its backdrop at d >= 92 for u 707-962, v 330-545
##   (stairs reach d 90, alcove d 91); the frontal d 80 column (u 709-744) must sit behind d 90.
##   Thin lines (handrails, rails, posts) are authored on their painted pixel lines at the
##   depth of the element they belong to. Pixel coordinates are continuous: concept pixel
##   (i, j) covers [i, i+1) x [j, j+1), so a feature centred on pixel i sits at u = i + 0.5.

# ------------------------------------------------------------------------------ layout
const DN := 75.9            # stairs near face / landing front (frontal plane)
const DF := 90.0            # stairs far side, far parapet, landing back wall
const X0 := 17.1            # x of the first riser
const NR := 16              # risers (the 16th leads onto the landing); fitted to the painted streaks (0.8 px)
const X_TOP := 24.3         # landing nosing = last riser
const RUN := (X_TOP - X0) / (NR - 1)
const H_NEAR := 5.77        # landing height at the near face (fascia top lands on v 432.5)
const H_FAR := 5.92         # landing height at the far side (top nosing at v 431.5)
const X_STRINGER := 18.2    # near stringer wall starts here (concept u 770)
const XW := 23.8            # podium wall under the landing (receding, faces -X)
const PODIUM_Y := 5.42      # podium top (concept v ~437)
const U_RAY := 913.0        # the landing's right side runs along this view ray (hidden seam)
const D_ALCOVE := 91.0      # alcove back panel / door plane

# upper walkway: raised gallery ramp in front of right_upper's left building (frontal d 88).
# Concept lines v = y + z (u - x): near edge (post feet), back edge (floor band top), top rail.
const UW_R := Vector3(610.0, 472.0, 0.298)     # floor near edge (edge fit, u 610-714)
const UW_W := Vector3(646.0, 466.0, 0.206)     # floor back edge (edge fit, u 646-714)
const UW_T := Vector3(580.0, 454.8, 0.268)     # top rail (fit over 120 columns, rms 0.2 px)
const UW_M := Vector3(650.5, 479.0, 0.285)     # mid rail
const UW_U0 := 719.0        # near end (right edge of the end post)
const UW_U1 := 581.0        # far end column (disappears behind the chasm towers)
const UW_DR := Vector2(64.5, 74.0)    # depth of the near edge at u0 / u1
const UW_DW := Vector2(87.0, 87.0)    # depth of the back edge at u0 / u1
# railing posts (concept u, darkest columns)
const UW_POSTS_U := [582.5, 586.5, 590.5, 593.5, 598.5, 605.5, 611.0, 619.5, 629.0, 637.5, 647.5,
	658.5, 668.5, 679.5, 692.0, 703.5, 712.5, 718.5]
const STAIR_BASE_D0 := 77.0  # walkway author's floor ends at d 77 (their D_BACK)

# painted stair lines, v = y + z (u - x) in continuous concept px (darkest / brightest pixel fits)
const NH_LINE := Vector3(798.0, 460.9, -0.8)     # near handrail (dark)
const NS_LINE := Vector3(812.5, 460.9, -0.8)     # near stringer top edge (band bottom)
const FH_LINE := Vector3(786.5, 426.3, -0.768)   # far handrail (light), fit u 719-796 rms 0.3
const FC_LINE := Vector3(786.5, 429.4, -0.768)   # far parapet cap (dim line 3 px below)
const FH_FLAT_V := 417.4    # far handrail along the landing (u 797-832)
const LR_TOP_V := 421.0     # landing top rail (dark rows 420-421)
const LR_KICK_V := 429.0    # landing kick rail
const LR_POSTS_U := [857.5, 869.0, 881.0, 897.0, 911.5]

# ------------------------------------------------------------------------------ colors
# concept colors (final, after fog) - sampled with tools/sample.py
const C_STRINGER := "#141d24"     # near face of the stairs (u 800-830, v 470-505)
const C_STRINGER_END := "#242d34" # lit end strip of the stringer (u 771, v 490-505)
const C_HANDRAIL_N := "#080605"   # near handrail / landing rails (dark brown)
const C_HANDRAIL_F := "#3a4147"   # far handrail (light line)
const C_PARAPET := "#181f25"      # far parapet face along the stairs
const C_BACKWALL := "#121b22"     # dark wall around the alcove
const C_POST := "#1b1a19"         # upper walkway railing
const C_LAMP := "#221b16"         # lamp shade / arm

var b


func build(builder) -> void:
	b = builder
	b.light = 0.0     # everything here is painted; real lamps must not re-light it
	b.fog = 1.0
	_stair_steps()
	_step_caps()
	_near_stringer()
	_near_handrail()
	_far_parapet()
	_far_handrail()
	_landing()
	_landing_railing()
	_back_wall()
	_alcove()
	_lamp()
	_podium()
	_stair_base()
	_uw_floor()
	_uw_fascia()
	_uw_railing()
	_publish()


# =====================================================================================
# helpers
# =====================================================================================

## landing / stair height scale at depth d (near -> far tilt, see header)
static func h_at(d: float) -> float:
	return lerpf(H_NEAR, H_FAR, clampf((d - DN) / (DF - DN), 0.0, 1.0))


static func rise_at(d: float) -> float:
	return h_at(d) / NR


## concept line v(u) for a line given as Vector3(u_ref, v_ref, slope)
static func lv(line: Vector3, u: float) -> float:
	return line.y + line.z * (u - line.x)


## point of the 3D segment a-bq that projects onto screen column u
static func seg_at_u(a: Vector3, bq: Vector3, u: float) -> Vector3:
	var k: float = (u - 530.0) / 1000.0
	var ad: float = -a.z
	var dx: float = bq.x - a.x
	var dd: float = -(bq.z - a.z)
	var t: float = (k * ad - a.x) / (dx - k * dd)
	return a.lerp(bq, t)


## upper walkway near edge (railing feet) at column u
func uw_r(u: float) -> Vector3:
	return seg_at_u(b.P(UW_U0, lv(UW_R, UW_U0), UW_DR.x), b.P(UW_U1, lv(UW_R, UW_U1), UW_DR.y), u)


## upper walkway back edge at column u
func uw_w(u: float) -> Vector3:
	return seg_at_u(b.P(UW_U0, lv(UW_W, UW_U0), UW_DW.x), b.P(UW_U1, lv(UW_W, UW_U1), UW_DW.y), u)


## piecewise linear color ramp
static func ramp(xs: Array, cs: Array, x: float) -> Color:
	if x <= float(xs[0]):
		return Color(cs[0])
	for i in range(1, xs.size()):
		if x <= float(xs[i]):
			var t: float = (x - float(xs[i - 1])) / (float(xs[i]) - float(xs[i - 1]))
			return Color(cs[i - 1]).lerp(Color(cs[i]), t)
	return Color(cs[cs.size() - 1])


## shade Callable: target(p, n) is the concept color, the fog is compensated per vertex
func painted(target: Callable) -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		return b.unfog(target.call(p, n), p)


func flat(col) -> Callable:
	var c: Color = Color(col) if col is String else col
	return func(p: Vector3, _n: Vector3) -> Color:
		return b.unfog(c, p)


## bilinear grid over the quad a-bq-c-dq (a->bq = first axis), nu x nv cells
func grid(a: Vector3, bq: Vector3, c: Vector3, dq: Vector3, nu: int, nv: int, shade, n: Vector3) -> void:
	for i in nu:
		var s0: float = float(i) / nu
		var s1: float = float(i + 1) / nu
		for j in nv:
			var t0: float = float(j) / nv
			var t1: float = float(j + 1) / nv
			var p00: Vector3 = a.lerp(bq, s0).lerp(dq.lerp(c, s0), t0)
			var p10: Vector3 = a.lerp(bq, s1).lerp(dq.lerp(c, s1), t0)
			var p11: Vector3 = a.lerp(bq, s1).lerp(dq.lerp(c, s1), t1)
			var p01: Vector3 = a.lerp(bq, s0).lerp(dq.lerp(c, s0), t1)
			b.quad(p00, p10, p11, p01, shade, n)


## frontal panel over the px rect at depth d, painted per vertex by fn(u, v) -> concept color
func px_panel(u0: float, v0: float, u1: float, v1: float, d: float, fn: Callable, cell: float = 2.0) -> void:
	var nu: int = maxi(1, int(ceil((u1 - u0) / cell)))
	var nv: int = maxi(1, int(ceil((v1 - v0) / cell)))
	var sh: Callable = func(p: Vector3, _n: Vector3) -> Color:
		var q: Vector2 = b.proj(p)
		return b.unfog(fn.call(q.x, q.y), p)
	grid(b.P(u0, v1, d), b.P(u1, v1, d), b.P(u1, v0, d), b.P(u0, v0, d), nu, nv, sh, Vector3(0, 0, 1))


## frontal polygon given in px at depth d with a flat concept color
func px_poly(pts: Array, d: float, col) -> void:
	var pp := PackedVector3Array()
	for q in pts:
		pp.append(b.P(q.x, q.y, d))
	b.poly(pp, flat(col), Vector3(0, 0, 1))


## thin bar between two px points at depth d (h_px = on-screen thickness)
func px_bar(u0: float, v0: float, u1: float, v1: float, d: float, h_px: float, col, w: float = 0.06) -> void:
	var a: Vector3 = b.P(u0, v0, d)
	var c: Vector3 = b.P(u1, v1, d)
	var slope: float = absf(v1 - v0) / maxf(absf(u1 - u0), 1e-3)
	var h: float = b.m_at(h_px, d) / sqrt(1.0 + slope * slope) if absf(u1 - u0) > 1e-3 else b.m_at(h_px, d)
	if absf(u1 - u0) <= 1e-3:
		# vertical post: square section, h_px = width
		var hw: float = b.m_at(h_px, d) * 0.5
		var top: Vector3 = a if a.y > c.y else c
		var bot: Vector3 = c if a.y > c.y else a
		b.box(Vector3(bot.x - hw, bot.y, bot.z - w * 0.5), Vector3(bot.x + hw, top.y, bot.z + w * 0.5), flat(col))
		return
	b.beam(a, c, w, h, flat(col))


# =====================================================================================
# stairs
# =====================================================================================

## Concept colors of the stairs. The painting shows bright nosing lines on darker steps:
## at u 750 nosings #897b6e between #504030, at u 790 nosings #535758 between #2e3235.
## Both get ~25 % brighter toward the near side (offset samples along the flight).
const NOSE_W := 0.10        # lit nosing strip on the tread front (m)
const NOSE_H := 0.13        # lit nosing strip on the riser top (m)


static func _dmul(d: float, near: float, far: float) -> float:
	return lerpf(near, far, clampf((d - DN) / (DF - DN), 0.0, 1.0))


static func nosing_color(y: float, d: float) -> Color:
	var c: Color = ramp([0.3, 0.9, 1.6, 2.4, 3.2, 4.0, 4.8, 5.3, 5.8],
		["#a48a76", "#9a8876", "#8c8174", "#767068", "#686866", "#636567", "#626365", "#7a726d", "#b09079"], y)
	var m: float = _dmul(d, 1.14, 0.86)
	return Color(c.r * m, c.g * m, c.b * m)


static func tread_color(y: float, d: float) -> Color:
	var c: Color = ramp([0.3, 0.9, 1.6, 2.4, 3.2, 4.0, 4.8, 5.3, 5.8],
		["#86664e", "#58463a", "#4c4036", "#3f3b37", "#363536", "#333537", "#323335", "#3a3431", "#5a4a3c"], y)
	var m: float = _dmul(d, 1.12, 0.84)
	return Color(c.r * m, c.g * m, c.b * m)


static func riser_color(y: float, d: float) -> Color:
	var c: Color = ramp([0.3, 0.9, 1.6, 2.4, 3.2, 4.0, 4.8, 5.3, 5.8],
		["#86664e", "#4a3a2c", "#433730", "#38342f", "#303032", "#2d2f31", "#2c2d2f", "#34302d", "#3a2e25"], y)
	var m: float = _dmul(d, 1.08, 0.86)
	return Color(c.r * m, c.g * m, c.b * m)


func _stair_steps() -> void:
	var sh_t: Callable = painted(func(p: Vector3, _n: Vector3) -> Color: return tread_color(p.y, b.depth(p)))
	var sh_r: Callable = painted(func(p: Vector3, _n: Vector3) -> Color: return riser_color(p.y, b.depth(p)))
	var sh_n: Callable = painted(func(p: Vector3, _n: Vector3) -> Color: return nosing_color(p.y, b.depth(p)))
	var nd := 6
	for k in NR:
		var x: float = X0 + k * RUN
		var y0n: float = k * rise_at(DN)
		var y0f: float = k * rise_at(DF)
		var y1n: float = (k + 1) * rise_at(DN)
		var y1f: float = (k + 1) * rise_at(DF)
		# riser k (faces -X, toward the camera side): body + lit top strip
		grid(b.Wd(x, y0n, DN), b.Wd(x, y1n - NOSE_H, DN), b.Wd(x, y1f - NOSE_H, DF), b.Wd(x, y0f, DF), 1, nd, sh_r, Vector3(-1, 0, 0))
		grid(b.Wd(x, y1n - NOSE_H, DN), b.Wd(x, y1n, DN), b.Wd(x, y1f, DF), b.Wd(x, y1f - NOSE_H, DF), 1, nd, sh_n, Vector3(-1, 0, 0))
		if k < NR - 1:
			# tread k: lit nosing strip + body
			grid(b.Wd(x, y1n, DN), b.Wd(x + NOSE_W, y1n, DN), b.Wd(x + NOSE_W, y1f, DF), b.Wd(x, y1f, DF), 1, nd, sh_n, Vector3.UP)
			grid(b.Wd(x + NOSE_W, y1n, DN), b.Wd(x + RUN, y1n, DN), b.Wd(x + RUN, y1f, DF), b.Wd(x + NOSE_W, y1f, DF), 1, nd, sh_t, Vector3.UP)
			# solid body below the tread (occluder, never seen from the camera)
			b.quad(b.Wd(x + RUN, y1n, DN), b.Wd(x + RUN, 0.0, DN), b.Wd(x + RUN, 0.0, DF), b.Wd(x + RUN, y1f, DF), flat(C_STRINGER), Vector3(1, 0, 0))


## near ends of the bottom steps left of the stringer (u 753-770): lit warm like the stair base
func _step_caps() -> void:
	for k in NR:
		var x: float = X0 + k * RUN
		if x >= X_STRINGER:
			break
		var x1: float = minf(x + RUN, X_STRINGER + 0.02)
		var yt: float = (k + 1) * rise_at(DN)
		b.quad(b.Wd(x, 0.0, DN), b.Wd(x1, 0.0, DN), b.Wd(x1, yt, DN), b.Wd(x, yt, DN),
			painted(func(p: Vector3, _n: Vector3) -> Color:
				return Color("#5d5046").lerp(Color("#8e7d6c"), clampf((p.y - yt + 0.15) / 0.15, 0.0, 1.0))), Vector3(0, 0, 1))


## near stringer: dark frontal wall at DN whose straight top edge follows the painted line
## NS_LINE (concept band bottom), from u 770 to the landing.
func _near_stringer() -> void:
	var d := DN - 0.02
	var pts: Array = []
	var u_l: float = 530.0 + 1000.0 * X_STRINGER / DN
	var u_r: float = 530.0 + 1000.0 * X_TOP / DN
	var v_floor: float = 440.0 + 5200.0 / DN
	pts.append(Vector2(u_l, v_floor))
	pts.append(Vector2(u_r, v_floor))
	pts.append(Vector2(u_r, lv(NS_LINE, u_r)))
	pts.append(Vector2(u_l, lv(NS_LINE, u_l)))
	px_poly(pts, d, C_STRINGER)
	# lit end strip (u 770-772)
	px_poly([Vector2(u_l, v_floor), Vector2(u_l + 2.2, v_floor), Vector2(u_l + 2.2, lv(NS_LINE, u_l + 2.2)),
		Vector2(u_l, lv(NS_LINE, u_l))], d - 0.02, C_STRINGER_END)
	# small step-end caps where a nosing pokes above the straight stringer edge
	for k in NR - 1:
		var x: float = X0 + k * RUN
		if x < X_STRINGER:
			continue
		var yt: float = (k + 1) * rise_at(DN)
		var u0: float = 530.0 + 1000.0 * x / DN
		var vt: float = 440.0 + 1000.0 * (5.2 - yt) / DN
		var vs: float = lv(NS_LINE, u0)
		if vs > vt:
			var u1: float = u0 + (vs - vt) / 0.8
			px_poly([Vector2(u0, vs), Vector2(u0, vt), Vector2(u1, vt)], d, "#4a4b4a")


## near handrail: dark line NH_LINE from the newel (u 768.5) up to the landing top rail.
## Newel post at u 768.5 (v 485 -> 500).
func _near_handrail() -> void:
	var d := DN - 0.15
	var u_top: float = NH_LINE.x + (LR_TOP_V - NH_LINE.y) / NH_LINE.z
	px_bar(768.5, lv(NH_LINE, 768.5), u_top, LR_TOP_V, d, 2.3, C_HANDRAIL_N)
	px_bar(768.5, 500.0, 768.5, lv(NH_LINE, 768.5), d, 1.8, C_HANDRAIL_N)


# =====================================================================================
# far side
# =====================================================================================

## far parapet (frontal at DF): from the floor up to the painted cap line FC_LINE 3 px under the
## far handrail, then flat along the landing (u 797-832, v 419).
func _far_parapet() -> void:
	var d := DF - 0.01
	var v_floor: float = 440.0 + 5200.0 / d
	var u_l := 718.5
	var v_cap_l: float = lv(FC_LINE, u_l)
	var u_k := 797.5
	var v_cap_k: float = lv(FC_LINE, u_k)
	px_poly([Vector2(u_l, v_floor), Vector2(u_k, v_floor), Vector2(u_k, v_cap_k), Vector2(u_l, v_cap_l)], d, C_PARAPET)
	# landing part, lit by the lamp (warm toward the right / bottom)
	var y_l: float = h_at(DF)
	var v_land: float = 440.0 - 1000.0 * (y_l - 5.2) / d
	px_panel(u_k, 419.0, 832.5, v_land, d, func(u: float, v: float) -> Color:
		var t: float = clampf((u - 797.0) / 35.0, 0.0, 1.0)
		var c: Color = Color("#1b2326").lerp(Color("#3d352d"), t * t)
		var bott: float = clampf((v - 424.0) / 8.0, 0.0, 1.0)
		return c.lerp(Color("#4a3c2e"), bott * t * 0.6), 2.0)


## far handrail: light line FH_LINE from u 719 up to v FH_FLAT_V, then along the landing
func _far_handrail() -> void:
	var d := DF - 0.05
	var u_k: float = FH_LINE.x + (FH_FLAT_V - FH_LINE.y) / FH_LINE.z
	px_bar(719.5, lv(FH_LINE, 719.5), u_k, FH_FLAT_V, d, 1.6, C_HANDRAIL_F)
	px_bar(u_k, FH_FLAT_V, 832.5, FH_FLAT_V, d, 1.4, "#2b3336")


# =====================================================================================
# landing
# =====================================================================================

## landing front edge height: the painted fascia line drops 2 px from u 850 to u 912
## (v 433.5 -> 435.5), so the landing edge tilts 0.04 m/m toward +X (invisible, above eye).
const LAND_TILT := 0.04


func land_y(x: float, d: float) -> float:
	return h_at(d) - LAND_TILT * maxf(x - X_TOP, 0.0)


func _landing() -> void:
	var ray_k: float = (U_RAY - 530.0) / 1000.0
	var xr_n: float = ray_k * DN
	var xr_f: float = ray_k * DF
	var t := 0.45
	# slab (top never seen: above eye level); front face mostly hidden by the podium
	var xl: float = X_TOP + 0.03   # leave the top riser + nosing strip alone (no z-fight)
	var top := PackedVector3Array([b.Wd(xl, land_y(xl, DN), DN), b.Wd(xr_n, land_y(xr_n, DN), DN), b.Wd(xr_f, land_y(xr_f, DF), DF), b.Wd(xl, land_y(xl, DF), DF)])
	var bot := PackedVector3Array()
	for q in top:
		bot.append(q - Vector3(0, t, 0))
	b.loft(top, bot, flat("#2a2420"))
	# lit front edge: bright strip (~2 px) along the tilted edge (concept rows 433-435)
	var u0: float = 530.0 + 1000.0 * X_TOP / DN
	var n := 16
	for i in n:
		var ua: float = lerpf(u0, U_RAY, float(i) / n)
		var ub: float = lerpf(u0, U_RAY, float(i + 1) / n)
		var xa: float = (ua - 530.0) * DN / 1000.0
		var xb: float = (ub - 530.0) * DN / 1000.0
		var pa: Vector3 = b.Wd(xa, land_y(xa, DN), DN - 0.03)
		var pb: Vector3 = b.Wd(xb, land_y(xb, DN), DN - 0.03)
		var hgt: float = b.m_at(2.1, DN)
		b.quad(pa, pb, pb - Vector3(0, hgt, 0), pa - Vector3(0, hgt, 0),
			painted(func(p: Vector3, _n: Vector3) -> Color:
				return ramp([848.0, 858.0, 866.0, 878.0, 890.0, 905.0, 913.0],
					["#b09a82", "#b29a80", "#b4a08b", "#b49e8c", "#b29985", "#a89180", "#8c7564"], b.proj(p).x)), Vector3(0, 0, 1))
	# nosing of the landing along depth (top step edge seen from the left, v 431.5-433)
	var xa2: float = X_TOP - 0.01
	grid(b.Wd(xa2, h_at(DN), DN), b.Wd(xa2, h_at(DN) - 0.16, DN), b.Wd(xa2, h_at(DF) - 0.16, DF), b.Wd(xa2, h_at(DF), DF), 1, 6,
		painted(func(p: Vector3, _n: Vector3) -> Color:
			var s: float = clampf((b.depth(p) - DN) / (DF - DN), 0.0, 1.0)
			return Color("#c9a47c").lerp(Color("#5a5452"), s * s)), Vector3(-1, 0, 0))


## landing railing at the front (DN): top rail (dark core + lamp-lit top edge), kick rail, posts
func _landing_railing() -> void:
	var d := DN - 0.15
	var u_l: float = NH_LINE.x + (LR_TOP_V - NH_LINE.y) / NH_LINE.z
	px_bar(u_l, LR_TOP_V, U_RAY, LR_TOP_V, d, 1.9, "#24170e")
	px_bar(u_l + 1.0, LR_TOP_V - 1.45, U_RAY, LR_TOP_V - 1.45, d - 0.02, 0.9, "#5d5248")
	px_bar(850.0, LR_KICK_V, U_RAY, LR_KICK_V, d, 1.0, "#3a2a1c")
	for u in LR_POSTS_U:
		px_bar(u, 433.5, u, LR_TOP_V, d, 1.6, "#22160d")


# =====================================================================================
# back wall, alcove, lamp
# =====================================================================================

## frontal wall at DF around the alcove (u 797-913, v 340-432)
func _back_wall() -> void:
	var d := DF
	var y_l: float = h_at(DF)
	var v_land: float = 440.0 - 1000.0 * (y_l - 5.2) / d
	px_poly([Vector2(797.0, v_land), Vector2(857.0, v_land), Vector2(857.0, 340.0), Vector2(797.0, 340.0)], d, C_BACKWALL)
	px_poly([Vector2(856.0, 357.0), Vector2(U_RAY, 357.0), Vector2(U_RAY, 340.0), Vector2(856.0, 340.0)], d, C_BACKWALL)


## concept color of the alcove back panel / door at px (u, v)
static func alcove_color(u: float, v: float) -> Color:
	return table_color(ALC_U, ALC_V, ALC_C, u, v)


## Alcove back panel painted from a coarse grid of concept samples (3x3 medians, railing
## posts and the lamp shade interpolated out): dark cool top-left, lamp-warmed bottom-right,
## door frame strip (u 884), bright light pool on the door (u 888-903), dim right part.
const ALC_U := [858.5, 864.5, 870.5, 876.5, 880.5, 884.5, 888.5, 892.5, 896.5, 900.5, 903.5, 906.5, 909.5, 912.0]
const ALC_V := [359.0, 364.5, 370.5, 376.5, 381.5, 386.5, 391.5, 397.5, 404.5, 411.5, 417.5, 425.5, 430.5]
const ALC_C := [
	["#152026", "#1a232a", "#1a232a", "#1a232a", "#182128", "#151e22", "#262e30", "#2f3433", "#2f3332", "#2f3332", "#2f3334", "#2b3334", "#2b3134", "#252f31"],
	["#1b282e", "#1c252c", "#1e272e", "#1f282f", "#20292d", "#1b2223", "#343635", "#373634", "#383732", "#383734", "#363733", "#343532", "#303230", "#2b3131"],
	["#1d282e", "#1b2830", "#1c292f", "#222b2d", "#242b2e", "#212526", "#3e3d3a", "#3c3933", "#423b35", "#3f3a34", "#3e3b36", "#383733", "#343330", "#313131"],
	["#1e292f", "#202b2f", "#222c2e", "#272d2d", "#272b2c", "#262626", "#3b3734", "#473d39", "#4b4137", "#423930", "#443d35", "#3d3934", "#3a3732", "#353434"],
	["#202a2f", "#222b2f", "#252c2d", "#2c302e", "#2e302d", "#282725", "#4a4138", "#4a4138", "#4a4138", "#4a4138", "#40362c", "#423b35", "#413a34", "#3b393c"],
	["#212a2f", "#222c2e", "#252d2e", "#2d302e", "#353220", "#412f17", "#ac814c", "#cc9554", "#be8753", "#a57449", "#886444", "#554230", "#4a4339", "#423f39"],
	["#222b30", "#232d2f", "#292e2e", "#383732", "#423c34", "#4c3e2e", "#a9794e", "#c6844e", "#cf884e", "#c4834a", "#b67f51", "#795837", "#6b5037", "#4b4135"],
	["#242d32", "#263032", "#313432", "#433c32", "#574638", "#60432f", "#ae7b4a", "#bb7e47", "#bf814b", "#ba7d4b", "#b27c4f", "#815936", "#7a583a", "#64513c"],
	["#283032", "#2b312d", "#393832", "#564636", "#5e4836", "#563a27", "#a6764b", "#b37745", "#b47846", "#b07745", "#aa774b", "#7b5433", "#785638", "#69543d"],
	["#2a3030", "#343431", "#4b3f35", "#5a4834", "#5d4a39", "#583f30", "#9e724b", "#a57141", "#a36f43", "#a26f44", "#9d6f48", "#785133", "#745337", "#67533d"],
	["#31322a", "#443b2f", "#534338", "#5c4b3b", "#5d4a3c", "#4d3927", "#8c6946", "#916c48", "#8f6a4c", "#946847", "#90694a", "#6c513a", "#6e533e", "#67513f"],
	["#3d3d3a", "#4a4236", "#4e4139", "#524233", "#4c3e30", "#45372c", "#866245", "#8d643f", "#8e6642", "#906845", "#956d4a", "#73543e", "#6e5443", "#54463b"],
	["#3d3630", "#4a3f30", "#4e3e34", "#504031", "#49392a", "#42362e", "#826047", "#93663d", "#91653f", "#8f6642", "#90633d", "#684930", "#5c4839", "#4b3e35"],
]


## bilinear lookup in a table of concept colors (nodes us x vs, colors[row v][col u])
static func table_color(us: Array, vs: Array, cs: Array, u: float, v: float) -> Color:
	var i: int = 0
	while i < us.size() - 2 and u > float(us[i + 1]):
		i += 1
	var j: int = 0
	while j < vs.size() - 2 and v > float(vs[j + 1]):
		j += 1
	var tu: float = clampf((u - float(us[i])) / (float(us[i + 1]) - float(us[i])), 0.0, 1.0)
	var tv: float = clampf((v - float(vs[j])) / (float(vs[j + 1]) - float(vs[j])), 0.0, 1.0)
	var c0: Color = Color(cs[j][i]).lerp(Color(cs[j][i + 1]), tu)
	var c1: Color = Color(cs[j + 1][i]).lerp(Color(cs[j + 1][i + 1]), tu)
	return c0.lerp(c1, tv)


## the alcove: recessed back panel (door + lamp light), right jamb, lintel
func _alcove() -> void:
	var y_l: float = h_at(DF)
	var v_land: float = 440.0 - 1000.0 * (y_l - 5.2) / D_ALCOVE
	px_panel(856.5, 357.5, U_RAY, v_land + 0.5, D_ALCOVE, func(u: float, v: float) -> Color:
		return alcove_color(u, v), 1.0)
	# lintel (seen from below as a hair line) and right jamb (thin lit sliver)
	var x_r: float = (U_RAY - 530.0) * DF / 1000.0
	var y_t: float = 5.2 - (357.0 - 440.0) * DF / 1000.0
	b.quad(b.Wd((856.0 - 530.0) * DF / 1000.0, y_t, DF), b.Wd(x_r, y_t, DF), b.Wd(x_r, y_t, D_ALCOVE), b.Wd((856.0 - 530.0) * DF / 1000.0, y_t, D_ALCOVE),
		flat("#161d22"), Vector3.DOWN)


## gooseneck wall lamp at (888, 380): dark shade, glowing underside, arm, halo, real light
func _lamp() -> void:
	var d := D_ALCOVE - 0.6
	# shade (dark dome) u 881-899, v 377.5-384
	px_poly([Vector2(881.0, 384.0), Vector2(899.0, 384.0), Vector2(897.0, 381.0), Vector2(894.0, 378.5),
		Vector2(890.0, 377.5), Vector2(886.0, 378.5), Vector2(883.0, 381.0)], d, C_LAMP)
	# glowing underside (ellipse) v 383-386: dim rim + bright core (#f8cf98), unfogged final colors
	for e in [[8.6, 1.9, "#9c8466", 0.0], [7.4, 1.25, "#f6cc96", 0.06]]:
		var pp := PackedVector3Array()
		for i in 20:
			var a: float = TAU * i / 20.0
			pp.append(b.P(890.5 + float(e[0]) * cos(a), 384.9 + float(e[1]) * sin(a), d - 0.05 - float(e[3])))
		b.poly(pp, {"all": e[2], "fog": 0.0, "light": 0.0}, Vector3(0, 0, 1))
	# arm: from the shade top up and over to the door frame
	px_bar(890.0, 378.0, 890.5, 374.0, d, 1.1, "#2a211b")
	px_bar(890.5, 374.0, 896.5, 373.0, d, 1.0, "#2f2620")
	px_bar(896.5, 373.0, 901.0, 375.5, d, 1.0, "#2f2620")
	px_bar(901.0, 375.5, 901.5, 381.0, d, 1.1, "#2a211b")
	# faint halo (the concept shows almost none: the wall at u 872-880 stays #282e2e)
	b.glow_px(889.5, 385.0, d - 0.1, 9.0, "#ffb060", 0.12, 2.5, 0.3, 1.0, 0.6)
	var lp: Vector3 = b.P(889.5, 385.0, d)
	b.omni(lp + Vector3(0, -0.2, 0.6), "#ffb36b", 2.5, 7.0, 1.2)
	b.anchor("lamp_junction", lp)


# =====================================================================================
# podium wall under the landing (receding plane x = XW, faces -X)
# =====================================================================================

func _podium() -> void:
	# panels split exactly at the painted pilaster edges: u 843.6 (stair corner) | 880 | 912 | 920
	var cuts: Array = [DN, XW * 1000.0 / 350.0, XW * 1000.0 / 382.0, XW * 1000.0 / 390.0]
	var cols: Array = ["#1f2c32", "#131a20", "#252d2f"]
	for i in cuts.size() - 1:
		var da: float = cuts[i]
		var db: float = cuts[i + 1]
		b.quad(b.Wd(XW, 0.0, da), b.Wd(XW, PODIUM_Y, da), b.Wd(XW, PODIUM_Y, db), b.Wd(XW, 0.0, db),
			flat(cols[i]), Vector3(-1, 0, 0))


# =====================================================================================
# stair base: floor patch behind the walkway author's floor (d 77 -> 90), lamp-warmed
# =====================================================================================

func _stair_base() -> void:
	var sh: Callable = painted(func(p: Vector3, _n: Vector3) -> Color:
		var d: float = b.depth(p)
		var c: Color = ramp([77.0, 82.0, 90.0], ["#6a5a4e", "#83654e", "#8f6a4e"], d)
		return c.lerp(Color("#5b5049"), clampf((p.x - 17.0) / 4.0, 0.0, 1.0)))
	grid(b.Wd(14.6, 0.0, STAIR_BASE_D0), b.Wd(X0 + 0.02, 0.0, STAIR_BASE_D0), b.Wd(X0 + 0.02, 0.0, DF), b.Wd(14.6, 0.0, DF),
		2, 6, sh, Vector3.UP)
	# plaza edge behind the bridge (x 14.8, d 64-77): dark slab face seen above the bridge deck
	b.quad(b.Wd(14.8, 0.0, 64.0), b.Wd(14.6, 0.0, DF), b.Wd(14.6, -2.5, DF), b.Wd(14.8, -2.5, 64.0),
		flat("#1a252b"), Vector3(-1, 0, 0))


# =====================================================================================
# upper walkway: raised gallery ramp (forced perspective, see header)
# =====================================================================================

## concept color of the gallery floor at px (u, v)
func uw_floor_color(u: float, v: float) -> Color:
	var c: Color = ramp([585.0, 615.0, 635.0, 655.0, 675.0, 695.0, 712.0],
		["#3f4e56", "#435059", "#475057", "#4d5457", "#545455", "#5a5651", "#615950"], u)
	# warm light from the stair base on the near part, strongest along the railing side
	var vw: float = lv(UW_W, u)
	var vr: float = lv(UW_R, u)
	var across: float = clampf((v - vw) / maxf(vr - vw, 1.0), 0.0, 1.0)
	var w: float = clampf((u - 688.0) / 30.0, 0.0, 1.0) * across
	return c.lerp(Color("#6f6456"), w * 0.75)


## floor point of the gallery under screen pixel (u, v)
func uw_floor_at(u: float, v: float) -> Vector3:
	var r: Vector3 = uw_r(u)
	var w: Vector3 = uw_w(u)
	var dr: float = -r.z
	var dd: float = -(w.z - r.z)
	var dy: float = w.y - r.y
	var t: float = (1000.0 * (5.2 - r.y) - (v - 440.0) * dr) / ((v - 440.0) * dd + 1000.0 * dy)
	return r.lerp(w, t)


## strip columns along the gallery (more strips toward the near end where it is bigger)
func uw_columns(n: int) -> Array:
	var out: Array = []
	for i in n + 1:
		out.append(lerpf(UW_U1, UW_U0, float(i) / n))
	return out


func _uw_floor() -> void:
	var sh: Callable = painted(func(p: Vector3, _n: Vector3) -> Color:
		var q: Vector2 = b.proj(p)
		return uw_floor_color(q.x, q.y))
	var cols: Array = uw_columns(34)
	for i in cols.size() - 1:
		var ua: float = cols[i]
		var ub: float = cols[i + 1]
		grid(uw_r(ua), uw_r(ub), uw_w(ub), uw_w(ua), 1, 4, sh, Vector3.UP)


## front face under the near edge, down to the bridge slab line (v 540, always hidden below)
func _uw_fascia() -> void:
	var sh: Callable = painted(func(p: Vector3, _n: Vector3) -> Color:
		var u: float = b.proj(p).x
		return ramp([585.0, 620.0, 660.0, 700.0, 718.0], ["#25343c", "#23313a", "#223136", "#203035", "#232e33"], u))
	var cols: Array = uw_columns(20)
	for i in cols.size() - 1:
		var ra: Vector3 = uw_r(cols[i])
		var rb: Vector3 = uw_r(cols[i + 1])
		var ya: float = 5.2 - 0.1 * b.depth(ra)
		var yb: float = 5.2 - 0.1 * b.depth(rb)
		b.quad(ra, rb, Vector3(rb.x, yb, rb.z), Vector3(ra.x, ya, ra.z), sh)


## railing on the near edge: posts at the painted columns, top + mid rail on the painted lines
## (forced perspective: 0.8 m tall at the junction, 0.5 m at the far end)
func _uw_railing() -> void:
	var tops: Array = []
	var mids: Array = []
	var us: Array = [UW_U1]
	us.append_array(UW_POSTS_U)
	for u in us:
		var base: Vector3 = uw_r(u)
		var d: float = b.depth(base)
		var yt: float = 5.2 - (lv(UW_T, u) - 440.0) * d / 1000.0
		var ym: float = 5.2 - (lv(UW_M, u) - 440.0) * d / 1000.0
		tops.append(Vector3(base.x, yt, base.z))
		mids.append(Vector3(base.x, ym, base.z))
		if u == UW_U1:
			continue
		var end_post: bool = u >= UW_U0 - 0.5
		var w: float = b.m_at(2.2 if end_post else 1.3, d)
		var col = "#2d1d10" if end_post else ("#1f282d" if u < 640.0 else "#222324")
		b.box(Vector3(base.x - w * 0.5, base.y - 0.05, base.z - w * 0.5), Vector3(base.x + w * 0.5, yt, base.z + w * 0.5), flat(col))
	for i in tops.size() - 1:
		var pa: Vector3 = tops[i]
		var pb: Vector3 = tops[i + 1]
		var dm: float = (b.depth(pa) + b.depth(pb)) * 0.5
		var col = "#1f282d" if b.proj(pa).x < 640.0 else "#222222"
		b.beam(pa, pb, b.m_at(1.2, dm), b.m_at(1.3, dm), flat(col))
		b.beam(mids[i], mids[i + 1], b.m_at(0.8, dm), b.m_at(0.8, dm), flat("#2a2d2e"))


# =====================================================================================
# anchors / paths for the people author (colliders + NPC paths)
# =====================================================================================

func _publish() -> void:
	var dm: float = (DN + DF) * 0.5
	b.anchor("stairs_bottom", b.Wd(X0 - 0.6, 0.0, dm))
	b.anchor("stairs_top", b.Wd(X_TOP + 0.6, h_at(dm), dm))
	b.anchor("stairs_depth_range", Vector2(DN + 0.3, DF - 0.3))
	b.anchor("landing_center", b.Wd(28.0, h_at(83.0), 83.0))
	b.anchor("landing_door", b.Wd(32.2, h_at(DF), DF - 0.6))
	b.anchor("junction_center", b.Wd(16.8, 0.0, 70.0))
	var npc: Vector3 = uw_floor_at(695.0, 480.0)
	var near_mid: Vector3 = uw_r(712.0).lerp(uw_w(712.0), 0.45)
	var far_mid: Vector3 = uw_r(592.0).lerp(uw_w(592.0), 0.45)
	b.anchor("upper_walkway_near", near_mid)
	b.anchor("upper_walkway_far", far_mid)
	b.anchor("upper_walkway_npc", npc)       # concept feet (695, 480)
	# walkable surfaces: gallery = bilinear patch of these 4 corners (near edge R, back edge W)
	b.anchor("upper_walkway_quad", PackedVector3Array([uw_r(UW_U0), uw_w(UW_U0), uw_w(UW_U1), uw_r(UW_U1)]))
	# suggested invisible access ramp plaza -> gallery near end (hidden in the painting)
	b.anchor("upper_walkway_access", PackedVector3Array([b.Wd(16.4, 0.0, 72.0), uw_r(UW_U0).lerp(uw_w(UW_U0), 0.35)]))
	b.anchor("stairs_ramp", [b.Wd(X0 - 0.1, 0.0, dm), b.Wd(X_TOP, h_at(dm), dm), DF - DN - 0.4])
	var ray_k: float = (U_RAY - 530.0) / 1000.0
	b.anchor("landing_poly", PackedVector3Array([
		b.Wd(X_TOP, h_at(DN), DN), b.Wd(ray_k * DN, h_at(DN), DN),
		b.Wd(ray_k * DF, h_at(DF), DF), b.Wd(X_TOP, h_at(DF), DF)]))
	# NPC path along the gallery: passes the concept pose at (695, 480)
	b.path("upper_walkway", PackedVector3Array([
		uw_r(600.0).lerp(uw_w(600.0), 0.5), npc, near_mid, b.Wd(16.4, 0.0, 72.0)]),
		{"concept_px": Vector2(695, 480), "concept_point": npc})
	b.path("junction_stairs", PackedVector3Array([
		b.Wd(16.0, 0.0, 72.0), b.Wd(X0 - 0.6, 0.0, 80.0), b.Wd(X_TOP + 0.5, h_at(80.0), 80.0),
		b.Wd(30.0, h_at(86.0), 86.0), b.Wd(32.2, h_at(DF), DF - 0.8)]), {})
