extends RefCounted
## Part "top" of THE COURIER (scene "press"): Plan.top_y0() .. Plan.mast_y(), all four faces.
## Bottom to top:
##   block   the setback block on the body's roof (the editors' floors): an octagonal core, strong
##           corner piers with stepped heads, proud ribs with tall narrow lit windows between them,
##           a stepped parapet;
##   signs   "THE COURIER" as big open letters on a low truss frame along the body's FRONT roof
##           edge, and a second sign along the NORTH edge; lit warm toward the outside, dark
##           silhouettes from behind, raking struts back to the roof;
##   drum    the octagonal clock drum: a round glowing dial on each face (ten to midnight), twelve
##           dark hour bars, two dark hands, a stepped ring frame, lit slits on the chamfers;
##   cap     a stepped ziggurat with rounded shoulders and a lit frieze at one step;
##   mast    a tapering lattice radio mast of flat dark members, ring platforms, three amber marker
##           lights and a beacon with a painted halo.
## Painted light: every opaque surface takes its colour per vertex from _col(): the face colour
## from plan.gd, a soft vertical gradient toward a lighter teal, and a warm wash from the painted
## light sources in `lights` (dials, sign letters, window strips). Large faces are tessellated so
## the wash shows as a gradient. No engine lights.
## Axes: x east, d north (world z = -d), y up. Face frame (s, o, y): s left -> right seen from
## outside the face, o out from the face plane. Faces: 0 south (front), 1 east, 2 north, 3 west.

const Plan = preload("res://press/plan.gd")
const LETTERS_PATH := "res://press/letters.gd"

# ---- palette -------------------------------------------------------------------------------------
const WALL := Plan.WALL
const WALL_X := Plan.WALL_X
const PIER := Plan.PIER
const PIER_X := Color("#2d3d44")
const DEEP := Plan.DEEP
const LIT := Plan.LIT
const LIT_HOT := Plan.LIT_HOT
const TEAL_HI := Color("#3a5661")       ## the stone's light end of the vertical gradient (sky side)
const EDGE := Color("#4a6068")          ## thin lighter pier edges
const WARM_EDGE := Color("#a8622e")     ## the sign letters' darker warm sides
const LETTER_BACK := Color("#1b2125")
const MEMBER := Color("#1a252a")        ## truss and mast members
const DIAL_HOT := Color("#ffe9b8")
const DIAL_RIM := Color("#8c5226")
const INK := Color("#21170f")           ## hour bars and hands
const WASH_DIAL := Color("#b8733f")
const WASH_SIGN := Color("#e3a060")
const WASH_WIN := Color("#c98a4c")
const HALO := Color("#e8a865")
const WIN_DIM := Color("#8a5834")
const RECESS := Color("#152126")       ## unlit window recesses

# ---- dimensions (m) ------------------------------------------------------------------------------
const CORE := 26.0                      ## the block's core half width (window plane)
const CORE_CH := 4.0
const RIB_O := 1.5                      ## ribs stand this far proud of the core
const PIER_C := 25.5                    ## corner pier centre (x and d)
const PIER_HW := 4.5
const SIGN_E := Plan.HALF_BODY_B - 4.0  ## the signs' plane, from the axis
const FRAME_H := 4.6                    ## the truss under the letters
const DRUM_CH := 2.5
const DIAL_R := Plan.CLOCK_D * 0.5
const CAP_TIERS := [[16.0, 5.0, 8.0], [12.0, 3.6, 7.0], [8.0, 2.4, 6.0], [5.0, 1.6, 5.0]]   ## half, chamfer, height
const MAST_BASE := 3.6
const MAST_TOP := 0.35
const HOUR := 11.0 + 50.0 / 60.0        ## ten to midnight

var b
var lights: Array = []
var y_lo := 0.0
var y_hi := 1.0


func build(p_b) -> void:
	b = p_b
	var old_light: float = b.light
	b.light = 0.0
	var y0 := Plan.top_y0()
	var yd := Plan.drum_y0()
	var yc := Plan.cap_y0()
	var ym := yc + Plan.CAP_H
	y_lo = y0
	y_hi = ym
	_setup_lights(y0, yd)
	_block(y0, yd)
	_sign(0, y0)
	_sign(2, y0)
	_drum(yd, yc)
	_cap(yc, ym)
	_mast(ym, Plan.mast_y())
	b.light = old_light


# =====================================================================================
# face frame
# =====================================================================================

static func _n(f: int) -> Vector2:
	match f:
		0: return Vector2(0, -1)
		1: return Vector2(1, 0)
		2: return Vector2(0, 1)
	return Vector2(-1, 0)


static func fp(f: int, e: float, s: float, o: float, y: float) -> Vector3:
	var nn := _n(f)
	var r := Vector2(-nn.y, nn.x)
	var x := r.x * s + nn.x * (e + o)
	var d := r.y * s + nn.y * (e + o)
	return Vector3(x, y, -d)


static func fn3(f: int) -> Vector3:
	var nn := _n(f)
	return Vector3(nn.x, 0, -nn.y)


static func sd3(f: int) -> Vector3:
	return fp(f, 0.0, 1.0, 0.0, 0.0) - fp(f, 0.0, 0.0, 0.0, 0.0)


# =====================================================================================
# painted light
# =====================================================================================

## A light: segment a..b (a == b: a point), optional disc radius (light spread over a disc
## around the segment, in the plane normal to nrm), falloff radius r, colour, strength k.
## nrm != 0: only the half space in front of the light is lit.
func _add_light(a: Vector3, bq: Vector3, disc: float, nrm: Vector3, r: float, col: Color, k: float) -> void:
	var mid := (a + bq) * 0.5
	var reach := r + disc + a.distance_to(bq) * 0.5
	lights.append({"a": a, "b": bq, "disc": disc, "n": nrm, "r": r, "c": col, "k": k, "mid": mid, "reach": reach})


func _setup_lights(y0: float, yd: float) -> void:
	lights.clear()
	# the dials
	var yk := yd + Plan.DRUM_H * 0.5
	for f in 4:
		var c := fp(f, Plan.HALF_DRUM, 0.0, 0.6, yk)
		_add_light(c, c, DIAL_R, fn3(f), 14.0, WASH_DIAL, 0.75)
	# the sign letters (omni: they warm the roof edge, the truss and the block behind them)
	var ys := y0 + FRAME_H + Plan.ROOF_SIGN_LETTER * 0.45
	var half := _sign_len() * 0.5
	for f in [0, 2]:
		_add_light(fp(f, SIGN_E, -half, 0.5, ys), fp(f, SIGN_E, half, 0.5, ys), 0.0, Vector3.ZERO, 22.0, WASH_SIGN, 0.95)
	# the block's window strips warm their reveals
	for f in 4:
		for w in _lit_win(f):
			var s: float = w[0]
			_add_light(fp(f, CORE, s, 0.4, _lit_y0(y0) + float(w[1])), fp(f, CORE, s, 0.4, yd - 9.0 - float(w[2])), 0.0, fn3(f), 3.6, WASH_WIN, 0.55)


static func _closest(a: Vector3, bq: Vector3, p: Vector3) -> Vector3:
	var ab := bq - a
	var l2 := ab.length_squared()
	if l2 < 1e-8:
		return a
	return a + ab * clampf((p - a).dot(ab) / l2, 0.0, 1.0)


func _col(p: Vector3, n: Vector3, ns: Color, ew: Color) -> Color:
	var c: Color
	if absf(n.y) > 0.6:
		c = DEEP
	else:
		var ax := absf(n.x)
		var az := absf(n.z)
		c = ns.lerp(ew, ax / maxf(ax + az, 1e-5))
		var t := clampf((p.y - y_lo) / (y_hi - y_lo), 0.0, 1.0)
		c = c.lerp(TEAL_HI, 0.08 + 0.3 * t)
	for L in lights:
		var mid: Vector3 = L["mid"]
		if absf(p.x - mid.x) > L["reach"] or absf(p.y - mid.y) > L["reach"] or absf(p.z - mid.z) > L["reach"]:
			continue
		var q := _closest(L["a"], L["b"], p)
		var v := p - q
		var ln: Vector3 = L["n"]
		var disc: float = L["disc"]
		if ln != Vector3.ZERO:
			var vn := v.dot(ln)
			if vn < -0.3:
				continue
			if disc > 0.0:
				var vp := v - ln * vn
				var lp := vp.length()
				if lp > 1e-5:
					vp = vp * (maxf(lp - disc, 0.0) / lp)
				v = ln * vn + vp
		var dist := v.length()
		var r: float = L["r"]
		if dist >= r:
			continue
		var f := 1.0 - dist / r
		f = f * f
		var facing := 1.0
		if dist > 0.05:
			# a surface facing the light gets the full wash; facing away nothing
			facing = clampf(-n.dot(v / dist) * 0.6 + 0.5, 0.0, 1.0)
		if n.y > 0.6:
			facing *= 0.3
		c = c.lerp(L["c"], minf(f * facing * float(L["k"]), 0.92))
	return c


func sh(ns: Color, ew: Color) -> Callable:
	return func(p: Vector3, n: Vector3) -> Color: return _col(p, n, ns, ew)


func sh_wall() -> Callable:
	return sh(WALL, WALL_X)


func sh_pier() -> Callable:
	return sh(PIER, PIER_X)


# =====================================================================================
# geometry helpers
# =====================================================================================

## Tessellated quad a-b-c-d (a bottom-left, b bottom-right, c top-right, d top-left), facing n.
func gquad(a: Vector3, bq: Vector3, c: Vector3, d: Vector3, n: Vector3, shade, cell := 4.0) -> void:
	var nu := clampi(ceili(maxf(a.distance_to(bq), d.distance_to(c)) / cell), 1, 40)
	var nv := clampi(ceili(maxf(a.distance_to(d), bq.distance_to(c)) / cell), 1, 40)
	for i in nu:
		var u0 := float(i) / nu
		var u1 := float(i + 1) / nu
		for j in nv:
			var v0 := float(j) / nv
			var v1 := float(j + 1) / nv
			var p00 := a.lerp(bq, u0).lerp(d.lerp(c, u0), v0)
			var p10 := a.lerp(bq, u1).lerp(d.lerp(c, u1), v0)
			var p11 := a.lerp(bq, u1).lerp(d.lerp(c, u1), v1)
			var p01 := a.lerp(bq, u0).lerp(d.lerp(c, u0), v1)
			b.quad(p00, p10, p11, p01, shade, n)


## Closed axis-aligned box (x, y, depth d), tessellated sides.
func gbox(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, shade, cell := 4.0) -> void:
	var xa := minf(x0, x1)
	var xb := maxf(x0, x1)
	var za := -maxf(d0, d1)
	var zb := -minf(d0, d1)
	# south (+z), north (-z), east (+x), west (-x)
	gquad(Vector3(xa, y0, zb), Vector3(xb, y0, zb), Vector3(xb, y1, zb), Vector3(xa, y1, zb), Vector3(0, 0, 1), shade, cell)
	gquad(Vector3(xb, y0, za), Vector3(xa, y0, za), Vector3(xa, y1, za), Vector3(xb, y1, za), Vector3(0, 0, -1), shade, cell)
	gquad(Vector3(xb, y0, zb), Vector3(xb, y0, za), Vector3(xb, y1, za), Vector3(xb, y1, zb), Vector3(1, 0, 0), shade, cell)
	gquad(Vector3(xa, y0, za), Vector3(xa, y0, zb), Vector3(xa, y1, zb), Vector3(xa, y1, za), Vector3(-1, 0, 0), shade, cell)
	b.quad(Vector3(xa, y1, zb), Vector3(xb, y1, zb), Vector3(xb, y1, za), Vector3(xa, y1, za), shade, Vector3.UP)
	b.quad(Vector3(xa, y0, zb), Vector3(xb, y0, zb), Vector3(xb, y0, za), Vector3(xa, y0, za), shade, Vector3.DOWN)


## Box in face frame f: s0..s1 along the face, o0..o1 out of plane e, y0..y1.
func fbox(f: int, e: float, s0: float, s1: float, o0: float, o1: float, y0: float, y1: float, shade, cell := 4.0) -> void:
	var p := fp(f, e, s0, o0, y0)
	var q := fp(f, e, s1, o1, y1)
	gbox(p.x, q.x, y0, y1, -p.z, -q.z, shade, cell)


## Octagon ring (half width h, corner chamfer c) at height y around plan centre (cx, cd).
static func _oct(cx: float, cd: float, h: float, c: float, y: float) -> PackedVector3Array:
	var q := [Vector2(h, -h + c), Vector2(h, h - c), Vector2(h - c, h), Vector2(-h + c, h),
		Vector2(-h, h - c), Vector2(-h, -h + c), Vector2(-h + c, -h), Vector2(h - c, -h)]
	var out := PackedVector3Array()
	for v in q:
		out.append(Vector3(cx + v.x, y, -(cd + v.y)))
	return out


## A closed stack of octagon rings [[y, half, chamfer], ...] bottom to top (rings at the same y
## make a flat step).
func ostack(cx: float, cd: float, rings: Array, shade, cell := 4.0, close_bottom := true, close_top := true) -> void:
	for k in rings.size() - 1:
		var r0: Array = rings[k]
		var r1: Array = rings[k + 1]
		var lo := _oct(cx, cd, r0[1], r0[2], r0[0])
		var hi := _oct(cx, cd, r1[1], r1[2], r1[0])
		var flat := absf(float(r1[0]) - float(r0[0])) < 1e-4
		if flat and absf(float(r1[1]) - float(r0[1])) < 1e-4:
			continue
		for i in 8:
			var j := (i + 1) % 8
			var a := lo[i]
			var bq := lo[j]
			var c := hi[j]
			var d := hi[i]
			if a.distance_to(bq) < 1e-3 and d.distance_to(c) < 1e-3:
				continue
			var n: Vector3
			if flat:
				n = Vector3.UP if float(r1[1]) < float(r0[1]) else Vector3.DOWN
			else:
				n = (bq - a).cross(d - a)
				if n.length_squared() < 1e-10:
					n = (c - d).cross(d - a)
				n = n.normalized()
				var mid := (a + bq + c + d) * 0.25
				if n.dot(mid - Vector3(cx, mid.y, -cd)) < 0.0:
					n = -n
			gquad(a, bq, c, d, n, shade, cell if not flat else 50.0)
	if close_bottom:
		var r: Array = rings[0]
		b.poly(_oct(cx, cd, r[1], r[2], r[0]), shade, Vector3.DOWN)
	if close_top:
		var r: Array = rings[rings.size() - 1]
		b.poly(_oct(cx, cd, r[1], r[2], r[0]), shade, Vector3.UP)


## Closed prism of a polygon (s, y) on face f, between o0 and o1.
func fprism(f: int, e: float, poly: PackedVector2Array, o0: float, o1: float, shade) -> void:
	var a := PackedVector3Array()
	var c := PackedVector3Array()
	for p in poly:
		a.append(fp(f, e, p.x, o1, p.y))
		c.append(fp(f, e, p.x, o0, p.y))
	b.loft(a, c, shade)


## Lit quad (window shader) with an explicit outward normal.
func wquad(bl: Vector3, br: Vector3, tr: Vector3, tl: Vector3, n: Vector3, style: Dictionary) -> void:
	var col: Color = Color(style.get("color", LIT))
	col.a = 1.0
	var cu0 := Color(float(style.get("cols", 1)), float(style.get("rows", 1)), float(style.get("bar", 0.035)), float(style.get("intensity", 1.0)))
	var cu1 := Color(float(style.get("bottom_boost", 0.15)), float(style.get("frame", 0.0)), float(style.get("top_dim", 0.1)), float(style.get("mullion", 0.12)))
	b._wtri(bl, br, tr, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), n, col, cu0, cu1)
	b._wtri(bl, tr, tl, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), n, col, cu0, cu1)


func strip(f: int, e: float, o: float, s0: float, s1: float, y0: float, y1: float, style: Dictionary) -> void:
	wquad(fp(f, e, s0, o, y0), fp(f, e, s1, o, y0), fp(f, e, s1, o, y1), fp(f, e, s0, o, y1), fn3(f), style)


## Triangle with per-vertex colours (opaque surface buffer, no lamp light).
func ctri(p0: Vector3, p1: Vector3, p2: Vector3, n: Vector3, c0: Color, c1: Color, c2: Color) -> void:
	if ((p1 - p0).cross(p2 - p0)).dot(n) > 0.0:
		var t := p1
		p1 = p2
		p2 = t
		var tc := c1
		c1 = c2
		c2 = tc
	for pc in [[p0, c0], [p1, c1], [p2, c2]]:
		var c: Color = pc[1]
		c.a = 1.0
		b.target.add_vertex(pc[0], n, c, Vector2.ZERO, Vector2(0.0, 0.0))


## A flat painted polygon in face frame f at offset o (one colour).
func fpoly(f: int, e: float, pts: PackedVector2Array, o: float, col: Color) -> void:
	var p3 := PackedVector3Array()
	for p in pts:
		p3.append(fp(f, e, p.x, o, p.y))
	b.poly(p3, {"all": col, "light": 0.0}, fn3(f))


static func arc(out: PackedVector2Array, cs: float, cy: float, r: float, a0: float, a1: float, segs: int) -> void:
	for i in segs + 1:
		var t := lerpf(a0, a1, float(i) / float(segs))
		out.append(Vector2(cs + r * cos(t), cy + r * sin(t)))


## Additive halo in the plane of face f (visible from that side and, faintly, through).
func face_glow(f: int, e: float, s: float, y: float, o: float, r: float, col: Color, inten: float, falloff := 2.2, sx := 1.0, sy := 1.0) -> void:
	var c := col
	c.a = 1.0
	var cu0 := Color(inten, 1.0, falloff, 0.6)
	var qa := fp(f, e, s - r * sx, o, y - r * sy)
	var qb := fp(f, e, s + r * sx, o, y - r * sy)
	var qc := fp(f, e, s + r * sx, o, y + r * sy)
	var qd := fp(f, e, s - r * sx, o, y + r * sy)
	var n := fn3(f)
	for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		b.glowbuf.add_vertex(t[0], n, c, t[3], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[1], n, c, t[4], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[2], n, c, t[5], Vector2.ZERO, cu0)


## Small round halo seen from every side (two crossed quads).
func halo(pos: Vector3, r: float, col: Color, inten: float) -> void:
	face_glow(0, 0.0, pos.x, pos.y, pos.z, r, col, inten)
	face_glow(1, 0.0, -pos.z, pos.y, pos.x, r, col, inten)


# =====================================================================================
# the setback block
# =====================================================================================

## Window centres along a face (between the ribs).
## The lit window strips per face: [s, start above _lit_y0, stop below the strip's top].
static func _lit_win(f: int) -> Array:
	match f:
		0: return [[-6.0, 0.0, 0.0], [12.0, 9.0, 0.0]]
		1: return [[-18.0, 0.0, 14.0], [0.0, 0.0, 0.0], [12.0, 12.0, 0.0]]
		2: return [[6.0, 0.0, 0.0], [-12.0, 0.0, 18.0]]
	return [[-6.0, 6.0, 0.0], [18.0, 0.0, 0.0]]


## Lowest lit window sill: above the roof signs' letters.
static func _lit_y0(y0: float) -> float:
	return y0 + FRAME_H + Plan.ROOF_SIGN_LETTER + 3.0


static func _win_s() -> Array:
	return [-18.0, -12.0, -6.0, 0.0, 6.0, 12.0, 18.0]


func _block(y0: float, yd: float) -> void:
	var yp := yd - 6.0                  # parapet foot
	# core
	ostack(0.0, 0.0, [[y0, CORE, CORE_CH], [yp, CORE, CORE_CH]], sh_wall(), 4.0, true, false)
	# corner piers with stepped heads
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var cx: float = sx * PIER_C
			var cd: float = sd * PIER_C
			ostack(cx, cd, [
				[y0, PIER_HW, 1.6], [yd + 2.0, PIER_HW, 1.6],
				[yd + 2.0, PIER_HW - 1.0, 1.3], [yd + 6.0, PIER_HW - 1.0, 1.3],
				[yd + 6.0, PIER_HW - 2.0, 1.0], [yd + 9.0, PIER_HW - 2.0, 1.0],
				[yd + 9.0, PIER_HW - 3.0, 0.6], [yd + 11.0, PIER_HW - 3.0, 0.6],
			], sh_pier(), 4.0)
	var lit := []
	for f in 4:
		# ribs between the windows, rising into the parapet; stepped feet at the top
		for s in [-15.0, -9.0, -3.0, 3.0, 9.0, 15.0]:
			fbox(f, CORE, s - 1.0, s + 1.0, -0.5, RIB_O, y0, yp + 1.0, sh_pier(), 4.0)
		# thin lighter edges on the corner piers' outer faces
		for sg in [-1.0, 1.0]:
			var s_edge: float = sg * (PIER_C + PIER_HW - 1.6)
			var s_in: float = s_edge - sg * 0.45
			var e := PIER_C + PIER_HW
			var y_top := yd + 2.0
			fpoly(f, e, PackedVector2Array([Vector2(minf(s_edge, s_in), y0 + 0.5), Vector2(maxf(s_edge, s_in), y0 + 0.5),
				Vector2(maxf(s_edge, s_in), y_top - 0.3), Vector2(minf(s_edge, s_in), y_top - 0.3)]), 0.03, EDGE)
		# tall narrow window recesses, dark; only two or three per face lit (dimmer than the sign
		# letters), and only above the sign line so no light shows through the sign's word gap
		for s in _win_s():
			var hw := 1.65 if absf(s) < 17.0 else 1.25
			fpoly(f, CORE, PackedVector2Array([Vector2(s - hw, y0 + 0.5), Vector2(s + hw, y0 + 0.5),
				Vector2(s + hw, yp - 3.0), Vector2(s - hw, yp - 3.0)]), 0.03, RECESS)
		for w in _lit_win(f):
			var s: float = w[0]
			var hw := 1.65 if absf(s) < 17.0 else 1.25
			strip(f, CORE, 0.06, s - hw, s + hw, _lit_y0(y0) + float(w[1]), yp - 3.0 - float(w[2]), {"color": LIT, "rows": 9, "bar": 0.05,
				"intensity": 0.62, "bottom_boost": 0.1, "top_dim": 0.2, "mullion": 0.12})
	# the stepped parapet
	ostack(0.0, 0.0, [[yp, CORE + RIB_O + 0.4, CORE_CH + 1.0], [yp + 3.0, CORE + RIB_O + 0.4, CORE_CH + 1.0],
		[yp + 3.0, CORE + 0.5, CORE_CH + 0.5], [yd, CORE + 0.5, CORE_CH + 0.5]], sh_pier(), 4.0)
	# a lit frieze under the parapet (one thin band per face)
	for f in 4:
		strip(f, CORE, 0.05, -20.6, 20.6, yp - 2.2, yp - 1.2, {"color": LIT_HOT, "intensity": 0.9, "bottom_boost": 0.0, "top_dim": 0.0})
	# the roof terrace between parapet and drum
	ostack(0.0, 0.0, [[yd - 0.01, CORE + 0.5, CORE_CH + 0.5], [yd, CORE + 0.5, CORE_CH + 0.5]], {"all": DEEP, "light": 0.0}, 50.0, false, true)


# =====================================================================================
# the roof signs
# =====================================================================================

const SIGN_W := 6.6     ## fallback letter width
const SIGN_GAP := 1.3
const SIGN_SPACE := 4.0
const LETTER_OPTS := {"stroke": 0.1, "track": 0.1, "wide": 0.88}
const LETTER_D := 0.7
const WORD_GAP := 0.42          ## gap between the words, x letter height


func _letters_lib():
	if ResourceLoader.exists(LETTERS_PATH):
		return load(LETTERS_PATH)
	return null


func _sign_len() -> float:
	var lib = _letters_lib()
	if lib != null:
		var tot := 0.0
		var words := Plan.NAME.split(" ")
		for wd in words:
			tot += lib.width(wd, Plan.ROOF_SIGN_LETTER, LETTER_OPTS)
		return tot + WORD_GAP * Plan.ROOF_SIGN_LETTER * (words.size() - 1)
	var n := 0
	var spaces := 0
	for ch in Plan.NAME:
		if ch == " ":
			spaces += 1
		else:
			n += 1
	return n * SIGN_W + (n - 1 - spaces) * SIGN_GAP + spaces * (SIGN_SPACE + SIGN_GAP)


func _sign(f: int, y0: float) -> void:
	var e := SIGN_E
	var L := _sign_len()
	var half := L * 0.5 + 1.2
	var yt := y0 + FRAME_H
	var lh := Plan.ROOF_SIGN_LETTER
	var mem := sh(MEMBER, MEMBER)
	# truss: chords, verticals, diagonals, in a plane behind the letters
	var o0 := -0.9
	var o1 := -0.4
	fbox(f, e, -half, half, o0, o1, y0, y0 + 0.6, mem, 3.0)
	fbox(f, e, -half, half, o0, o1, yt - 0.7, yt, mem, 3.0)
	var nseg := int(round(2.0 * half / 5.5))
	var step := 2.0 * half / nseg
	for i in nseg + 1:
		var s := -half + step * i
		fbox(f, e, clampf(s - 0.25, -half, half - 0.5), clampf(s + 0.25, -half + 0.5, half), o0, o1, y0 + 0.6, yt - 0.7, mem, 3.0)
		if i < nseg:
			var a := fp(f, e, s, (o0 + o1) * 0.5, y0 + 0.6)
			var c := fp(f, e, s + step, (o0 + o1) * 0.5, yt - 0.7)
			if i % 2 == 1:
				a = fp(f, e, s, (o0 + o1) * 0.5, yt - 0.7)
				c = fp(f, e, s + step, (o0 + o1) * 0.5, y0 + 0.6)
			b.beam(a, c, 0.45, 0.4, mem)
	# back posts behind the letters and raking struts down to the roof (toward the block)
	for i in nseg + 1:
		if i % 2 == 1:
			continue
		var s := -half + step * i
		fbox(f, e, s - 0.22, s + 0.22, o0 - 0.5, o0, yt, yt + lh * 0.82, mem, 3.0)
		b.beam(fp(f, e, s, o0 - 0.25, yt + lh * 0.75), fp(f, e, s, -6.5, y0), 0.4, 0.4, mem)
	# a thin rail along the top of the back posts, one per word (none in the word gap, where it
	# would read as a hyphen)
	var lib0 = _letters_lib()
	var yr := yt + lh * 0.82
	if lib0 != null:
		var x := -L * 0.5
		for wd in Plan.NAME.split(" "):
			var w: float = lib0.width(wd, lh, LETTER_OPTS)
			fbox(f, e, x + 0.3, x + w - 0.3, o0 - 0.5, o0, yr - 0.45, yr, mem, 3.0)
			x += w + WORD_GAP * lh
	else:
		fbox(f, e, -half + 0.4, half - 0.4, o0 - 0.5, o0, yr - 0.45, yr, mem, 3.0)
	# the letters
	var lib = _letters_lib()
	var s_cur := -L * 0.5
	var nf := fn3(f)
	var face_shade := func(p: Vector3, n: Vector3) -> Color:
		var d := n.dot(nf)
		if d > 0.7:
			var t := clampf((p.y - yt) / lh, 0.0, 1.0)
			return LIT_HOT.lerp(Color("#eaa962"), t * 0.8)
		if d < -0.7:
			return LETTER_BACK
		if n.y > 0.7:
			return WARM_EDGE.darkened(0.25)
		return WARM_EDGE
	if lib != null:
		_sign_letters_lib(lib, f, e, yt, lh, face_shade)
	else:
		for ch in Plan.NAME:
			if ch == " ":
				s_cur += SIGN_SPACE + SIGN_GAP
				continue
			_block_letter(f, e, s_cur, yt, SIGN_W, lh, face_shade)
			s_cur += SIGN_W + SIGN_GAP
	# the glow round the letters, in front of them: a soft band fading out at its edges
	var cs := [-L * 0.5 - 7.0, -L * 0.5 + 6.0, L * 0.5 - 6.0, L * 0.5 + 7.0]
	var rs := [yt - 6.0, yt + lh * 0.45, yt + lh + 8.0]
	for i in 3:
		for j in 2:
			var pts := PackedVector3Array([fp(f, e, cs[i], 0.9, rs[j]), fp(f, e, cs[i + 1], 0.9, rs[j]),
				fp(f, e, cs[i + 1], 0.9, rs[j + 1]), fp(f, e, cs[i], 0.9, rs[j + 1])])
			var cols := []
			for k in 4:
				var ci: int = i + (1 if k == 1 or k == 2 else 0)
				var rj: int = j + (1 if k >= 2 else 0)
				var a := 0.0
				if ci in [1, 2] and rj == 1:
					a = 0.17
				var c := HALO
				c.a = a
				cols.append(c)
			b.glow_poly(pts, cols, 1.0, 0.6)


## Fallback while press/letters.gd does not exist: one open frame per letter (a slab ring).
func _block_letter(f: int, e: float, s0: float, yt: float, w: float, h: float, shade) -> void:
	var t := 1.3
	fprism(f, e, PackedVector2Array([Vector2(s0, yt), Vector2(s0 + w, yt), Vector2(s0 + w, yt + t), Vector2(s0, yt + t)]), 0.0, 0.7, shade)
	fprism(f, e, PackedVector2Array([Vector2(s0, yt + h - t), Vector2(s0 + w, yt + h - t), Vector2(s0 + w, yt + h), Vector2(s0, yt + h)]), 0.0, 0.7, shade)
	fprism(f, e, PackedVector2Array([Vector2(s0, yt + t), Vector2(s0 + t, yt + t), Vector2(s0 + t, yt + h - t), Vector2(s0, yt + h - t)]), 0.0, 0.7, shade)


## The letters from press/letters.gd: open (skeleton-weight) block capitals, each stroke a closed
## prism 0..LETTER_D proud of the sign plane.
func _sign_letters_lib(lib, f: int, e: float, yt: float, lh: float, shade) -> void:
	var words := Plan.NAME.split(" ")
	var x := -_sign_len() * 0.5
	for wd in words:
		var w: float = lib.width(wd, lh, LETTER_OPTS)
		for poly: PackedVector2Array in lib.shapes(wd, lh, LETTER_OPTS):
			var moved := PackedVector2Array()
			for v in poly:
				moved.append(Vector2(x + v.x, yt + v.y))
			fprism(f, e, moved, 0.0, LETTER_D, shade)
		x += w + WORD_GAP * lh


# =====================================================================================
# the clock drum
# =====================================================================================

func _drum(yd: float, yc: float) -> void:
	var h := Plan.HALF_DRUM
	ostack(0.0, 0.0, [
		[yd, h + 1.6, DRUM_CH + 1.0], [yd + 4.0, h + 1.6, DRUM_CH + 1.0],
		[yd + 4.0, h, DRUM_CH], [yc - 4.0, h, DRUM_CH],
		[yc - 4.0, h + 1.4, DRUM_CH + 0.8], [yc - 1.6, h + 1.4, DRUM_CH + 0.8],
		[yc - 1.6, h + 0.6, DRUM_CH + 0.4], [yc, h + 0.6, DRUM_CH + 0.4],
	], sh_wall(), 2.5)
	var yk := yd + Plan.DRUM_H * 0.5
	for f in 4:
		_dial(f, h, yk)
		# a stepped fin on the chamfer to the right of face f, rising past the cornice, with a lit
		# slit on its outer face
		var nn := _n(f)
		var r := Vector2(-nn.y, nn.x)
		var cpt := nn * h + r * (h - DRUM_CH * 0.5)          # chamfer centre (plan), right of face f
		var cdir := (nn + r).normalized()
		var tang := Vector2(-cdir.y, cdir.x)
		var cp := cpt - nn * (DRUM_CH * 0.5)
		var steps := [[1.0, 2.6, yd + 4.0, yc + 5.0], [0.7, 2.0, yc + 5.0, yc + 9.0], [0.4, 1.4, yc + 9.0, yc + 12.5]]
		for st in steps:
			var tw: float = st[0]
			var out: float = st[1]
			var q := PackedVector2Array([cp - tang * tw - cdir * 0.3, cp + tang * tw - cdir * 0.3,
				cp + tang * tw + cdir * out, cp - tang * tw + cdir * out])
			vprism(q, float(st[2]), float(st[3]), sh_pier())
		var cs := cp + cdir * 2.64
		var p0 := cs - tang * 0.4
		var p1 := cs + tang * 0.4
		var n3 := Vector3(cdir.x, 0, -cdir.y)
		var y_a := yk - 15.0
		var y_b := yk + 15.0
		wquad(Vector3(p1.x, y_a, -p1.y), Vector3(p0.x, y_a, -p0.y), Vector3(p0.x, y_b, -p0.y), Vector3(p1.x, y_b, -p1.y), n3,
			{"color": LIT, "intensity": 1.0, "bottom_boost": 0.1, "top_dim": 0.3})


## Closed vertical prism of a convex plan polygon (x, d), tessellated sides.
func vprism(q: PackedVector2Array, y0: float, y1: float, shade, cell := 3.0) -> void:
	var cen := Vector2.ZERO
	for v in q:
		cen += v
	cen /= float(q.size())
	var lo := PackedVector3Array()
	var hi := PackedVector3Array()
	for v in q:
		lo.append(Vector3(v.x, y0, -v.y))
		hi.append(Vector3(v.x, y1, -v.y))
	for i in q.size():
		var j := (i + 1) % q.size()
		var e := q[j] - q[i]
		var n2 := Vector2(e.y, -e.x).normalized()
		if n2.dot((q[i] + q[j]) * 0.5 - cen) < 0.0:
			n2 = -n2
		gquad(lo[i], lo[j], hi[j], hi[i], Vector3(n2.x, 0, -n2.y), shade, cell)
	b.poly(lo, shade, Vector3.DOWN)
	b.poly(hi, shade, Vector3.UP)


func _dial(f: int, e: float, yk: float) -> void:
	var nf := fn3(f)
	var ring := sh(DEEP.lerp(PIER, 0.5), DEEP.lerp(PIER_X, 0.5))
	# stepped frame: an outer square plaque with chamfered corners, two rings
	var pl := DIAL_R + 1.4
	var plq := PackedVector2Array([Vector2(-pl + 3.0, yk - pl), Vector2(pl - 3.0, yk - pl), Vector2(pl, yk - pl + 3.0),
		Vector2(pl, yk + pl - 3.0), Vector2(pl - 3.0, yk + pl), Vector2(-pl + 3.0, yk + pl), Vector2(-pl, yk + pl - 3.0), Vector2(-pl, yk - pl + 3.0)])
	fprism(f, e, plq, -0.2, 0.4, sh(WALL, WALL_X))
	_ring(f, e, yk, DIAL_R + 1.2, DIAL_R + 0.3, 0.3, 1.2, ring)
	_ring(f, e, yk, DIAL_R + 0.5, DIAL_R - 0.1, 0.3, 1.9, sh(PIER, PIER_X))
	# the glowing dial: radial ramp, brightest at the centre
	var o := 0.55
	var ramp := [[0.0, DIAL_HOT], [0.3, LIT_HOT], [0.62, Color("#eeac62")], [0.86, LIT], [1.0, DIAL_RIM]]
	var radii := [0.0, 0.3, 0.62, 0.86, 1.0]
	var seg := 48
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		for k in radii.size() - 1:
			var ra: float = float(radii[k]) * DIAL_R
			var rb: float = float(radii[k + 1]) * DIAL_R
			var ca: Color = ramp[k][1]
			var cb: Color = ramp[k + 1][1]
			var p00 := fp(f, e, ra * cos(a0), o, yk + ra * sin(a0))
			var p01 := fp(f, e, ra * cos(a1), o, yk + ra * sin(a1))
			var p10 := fp(f, e, rb * cos(a0), o, yk + rb * sin(a0))
			var p11 := fp(f, e, rb * cos(a1), o, yk + rb * sin(a1))
			if k == 0:
				ctri(p00, p10, p11, nf, ca, cb, cb)
			else:
				ctri(p00, p10, p11, nf, ca, cb, cb)
				ctri(p00, p11, p01, nf, ca, cb, ca)
	# twelve hour bars
	for hr in 12:
		var ang := TAU * hr / 12.0
		var main := hr % 3 == 0
		var r0 := DIAL_R * (0.68 if main else 0.76)
		var r1 := DIAL_R * 0.93
		var w := 0.65 if main else 0.4
		_hand_poly(f, e, yk, ang, r0, r1, w, w, o + 0.12)
	# the hands: ten to midnight
	var a_min := TAU * 50.0 / 60.0
	var a_hr := TAU * HOUR / 12.0
	_hand_poly(f, e, yk, a_hr, -1.6, DIAL_R * 0.55, 0.85, 0.35, o + 0.24)
	_hand_poly(f, e, yk, a_min, -2.2, DIAL_R * 0.86, 0.6, 0.22, o + 0.32)
	var boss := PackedVector2Array()
	arc(boss, 0.0, yk, 1.0, 0.0, TAU, 16)
	boss.remove_at(boss.size() - 1)
	fpoly(f, e, boss, o + 0.4, INK)
	# the dial's halo
	face_glow(f, e, 0.0, yk, 2.2, DIAL_R * 1.75, HALO, 0.42, 2.4)


## A tapering bar from radius r0 to r1 along clock angle ang (0 = twelve, clockwise seen from
## outside), half width w0 at r0 and w1 at r1.
func _hand_poly(f: int, e: float, yk: float, ang: float, r0: float, r1: float, w0: float, w1: float, o: float) -> void:
	var dv := Vector2(sin(ang), cos(ang))
	var pv := Vector2(dv.y, -dv.x)
	var c := Vector2(0.0, yk)
	var pts := PackedVector2Array([c + dv * r0 - pv * w0, c + dv * r0 + pv * w0, c + dv * r1 + pv * w1, c + dv * r1 - pv * w1])
	fpoly(f, e, pts, o, INK)


## A ring (outer radius ro, inner ri) on face f round (0, yk), as two closed halves.
func _ring(f: int, e: float, yk: float, ro: float, ri: float, o0: float, o1: float, shade) -> void:
	for side in [0, 1]:
		var a0: float = -PI * 0.5 + PI * side
		var a1: float = a0 + PI
		var poly := PackedVector2Array()
		arc(poly, 0.0, yk, ro, a0, a1, 24)
		var inner := PackedVector2Array()
		arc(inner, 0.0, yk, ri, a1, a0, 24)
		poly.append_array(inner)
		fprism(f, e, poly, o0, o1, shade)


# =====================================================================================
# the cap
# =====================================================================================

func _cap(yc: float, ym: float) -> void:
	var y := yc
	var rings := []
	var ti := 0
	var total := 0.0
	for t in CAP_TIERS:
		total += float(t[2])
	var scale := Plan.CAP_H / total
	for t in CAP_TIERS:
		var hw: float = t[0]
		var ch: float = t[1]
		var th: float = float(t[2]) * scale
		var y1 := y + th
		var rnd := minf(1.6, th * 0.3)
		if ti == 0:
			# the lit frieze: a thin glowing band standing just proud round the first tier, under
			# its rounded shoulder
			var yb1 := y1 - rnd - 0.8
			var yb0 := yb1 - 1.8
			ostack(0.0, 0.0, [[y, hw, ch], [yb0, hw, ch]], sh_pier(), 2.5, true, false)
			ostack(0.0, 0.0, [[yb0, hw + 0.15, ch], [yb1, hw + 0.15, ch]], {"all": LIT_HOT, "light": 0.0,
				"vgrad": [yb0, yb1, LIT_HOT, LIT, 1.0]}, 50.0, true, true)
			rings = [[yb1, hw, ch], [y1 - rnd, hw, ch], [y1 - rnd * 0.35, hw - rnd * 0.4, ch + rnd * 0.2], [y1, hw - rnd, ch + rnd * 0.4]]
		else:
			rings = [[y, hw, ch], [y1 - rnd, hw, ch], [y1 - rnd * 0.35, hw - rnd * 0.4, ch + rnd * 0.2], [y1, hw - rnd, ch + rnd * 0.4]]
		ostack(0.0, 0.0, rings, sh_pier(), 2.5)
		y = y1
		ti += 1


# =====================================================================================
# the mast
# =====================================================================================

func _mast(ym: float, ytip: float) -> void:
	var mem := sh(MEMBER, MEMBER)
	var ytop := ytip - 6.0
	# a small housing at the foot
	ostack(0.0, 0.0, [[ym - 0.5, MAST_BASE + 0.8, 0.8], [ym + 3.0, MAST_BASE + 0.8, 0.8]], sh_pier(), 3.0)
	var hw_at := func(y: float) -> float:
		return lerpf(MAST_BASE, MAST_TOP, clampf((y - ym) / (ytop - ym), 0.0, 1.0))
	# four legs
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			b.beam(Vector3(sx * MAST_BASE, ym, -sd * MAST_BASE), Vector3(sx * MAST_TOP, ytop, -sd * MAST_TOP), 0.55, 0.55, mem)
	# cross braces: X per panel on each face
	var nseg := 9
	var ys := []
	for i in nseg + 1:
		var t := float(i) / nseg
		ys.append(lerpf(ym + 3.0, ytop, 1.0 - pow(1.0 - t, 1.25)))
	for f in 4:
		for i in nseg:
			var ya: float = ys[i]
			var yb: float = ys[i + 1]
			var ha: float = hw_at.call(ya)
			var hb: float = hw_at.call(yb)
			b.beam(fp(f, ha, -ha, 0.0, ya), fp(f, hb, hb, 0.0, yb), 0.22, 0.3, mem)
			b.beam(fp(f, ha, ha, 0.0, ya), fp(f, hb, -hb, 0.0, yb), 0.22, 0.3, mem)
			b.beam(fp(f, hb, -hb, 0.0, yb), fp(f, hb, hb, 0.0, yb), 0.25, 0.3, mem)
	# ring platforms
	for yp in [ym + 32.0, ym + 70.0]:
		var hp: float = hw_at.call(yp) + 1.6
		gbox(-hp, hp, yp - 0.5, yp, -hp, hp, sh(PIER, PIER_X), 50.0)
		for f in 4:
			fbox(f, hp - 0.12, -hp, hp, 0.0, 0.12, yp, yp + 1.1, mem, 50.0)
	# the whip at the top
	b.beam(Vector3(0, ytop - 1.0, 0), Vector3(0, ytip - 1.0, 0), 0.3, 0.3, mem)
	# three amber marker lights and the beacon
	for yl in [ym + 32.6, ym + 70.6, ytop]:
		var hl: float = hw_at.call(yl)
		var pos := Vector3(hl + (1.4 if yl < ytop else 0.0), yl + 0.5, 0.0)
		if yl >= ytop:
			pos = Vector3(0.0, yl, 0.0)
		gbox(pos.x - 0.6, pos.x + 0.6, pos.y - 0.6, pos.y + 0.6, -0.6, 0.6, {"all": LIT_HOT, "light": 0.0}, 50.0)
		halo(pos, 5.0, HALO, 0.8)
	var bp := Vector3(0.0, ytip - 0.6, 0.0)
	gbox(-0.7, 0.7, bp.y - 0.7, bp.y + 0.7, -0.7, 0.7, {"all": DIAL_HOT, "light": 0.0}, 50.0)
	halo(bp, 7.0, HALO, 0.85)
	halo(bp, 2.5, DIAL_HOT, 0.9)
