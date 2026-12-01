extends RefCounted
## Part "body" of THE COURIER: body_y0() .. top_y0(), the office slab. Owner: the body agent.
## Plan: press/plan.gd (no reference picture; family look: the casino tower, scene "tower", and
## reference/concept.jpg, tower/reference/concept_exterior.png).
##
## FORM: a broad slab in two square tiers (Plan.body_tiers(): HALF_BODY_A, then HALF_BODY_B).
##   Each tier is a closed CORE whose walls stand RECESS behind the tier's half width, with strong
##   continuous PIERS in front of it whose fronts are the half width: a square pier at each corner
##   (CORNER_W), a CENTRE pier on each face (CENTRE_W) and a lower QUARTER pier half way out on
##   each side (QUARTER_W, front QUARTER_BACK behind the others); the major piers carry thin
##   lighter edge strips. Between the piers each BAY is calm big relief: two broad raised FLUTES
##   (FLUTE_OUT proud of the core) with one narrow vertical CHANNEL between them, and in each
##   channel a few tall narrow WINDOW RUNS (the concept art's vocabulary): mostly dark slots, a
##   handful lit, gathered in LIT_GROUPS loose groups per face.
##   Solid bands at the half width close each tier: a base band, a head band; tier A's head rolls
##   into tier B's face as a quarter-round SHOULDER (SHOULDER_R = HALF_BODY_A - HALF_BODY_B), tier
##   B's base band is the plain TICKER band (front.gd hangs the ticker on it), its top a cornice
##   and the flat dark closed roof at top_y0() (top.gd stands on it).
## LIGHT (painted, no engine lights): every lit run paints a warm falloff onto the channel floor
##   round it (strongest on the sill) and onto the flute sides that flank it (alpha overlays).
##   The unlit stone: a mid teal with a vertical gradient (lighter toward the top), the piers and
##   flutes a step lighter. Faces looking up or down: DEEP.
## KEEP-OUTS (other parts): the front stays flat and unlit inside Plan.entry_clear() (a flat
##   panel flush with the pier fronts; front.gd builds the entrance on it); the ticker band
##   (ticker_y0() - 1 .. + TICKER_H + 1) is plain on all four faces; nothing proud on the
##   south-west and north-east corners (blade signs), nothing above top_y0().
## Axes: x east, d north (world z = -d), y up. Faces: 0 north, 1 south (the FRONT), 2 east, 3 west.

const Plan = preload("res://press/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")

const RECESS := 1.6          ## core wall behind the pier fronts
const CORNER_W := 7.0
const CENTRE_W := 6.0
const QUARTER_W := 3.2
const QUARTER_BACK := 0.7    ## the quarter piers' fronts stand this far behind the half width
const EDGE_W := 0.45         ## lighter edge strips on the major pier fronts
const BAND_BACK := 0.6       ## the bands stand this far behind the major pier fronts

const BASE_H := 6.0          ## tier A's base band on the hall roof
const HEAD_H := 8.0          ## tier A's head band below the shoulder
const SHOULDER_SEGS := 6
const CORNICE_H := 8.0       ## tier B's cornice under the roof

## The bays: [margin by the piers][flute][channel][flute][margin]
const FLUTE_OUT := 0.7       ## flute fronts in front of the core wall
const BAY_MARGIN := 1.0
const CHANNEL_W := 3.2
const RUN_W := 2.0           ## the window run inside the channel
const RUN_LEN := Vector2(26.0, 58.0)
const RUN_GAP := Vector2(6.0, 11.0)
const FLOOR_H := 4.2         ## transoms in the lit runs
const LIT_GROUPS := Vector2i(2, 3)   ## loose lit groups per face (min, max)
const LIT_LEN := Vector2(10.0, 24.0)

const TEAL := Color("#3c5764")          ## the city's haze teal: the stone's light end
const GLASS_DARK := Color("#131b20")

var b
var rng := RandomNumberGenerator.new()
var y_lo: float
var y_hi: float
var cuts: Array = []
## per face: [[tier index, y centre, half height, [field indices]], ...]
var _groups: Array = []


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	rng.seed = 51723
	y_lo = Plan.body_y0()
	y_hi = Plan.top_y0()
	var tiers: Array = Plan.body_tiers()
	var ta: Array = tiers[0]
	var tb: Array = tiers[1]
	var ha: float = ta[2]
	var hb: float = tb[2]
	var shoulder := ha - hb
	var tick1 := Plan.ticker_y0() + Plan.TICKER_H + 1.0
	var tick_top: float = maxf(tick1 + 1.0, tb[0] + 4.0)
	var a_y0: float = y_lo + BASE_H
	var a_y1: float = ta[1] - shoulder - HEAD_H
	var b_y1: float = y_hi - CORNICE_H
	cuts = [y_lo, a_y0, a_y1, ta[1] - shoulder, ta[1], tick_top, b_y1, y_hi]
	_plan_groups([[a_y0, a_y1], [tick_top, b_y1]])

	# ---- tier A: base band, core + piers + bays, head band, shoulder
	var ha_b := ha - BAND_BACK
	_majors(ha, y_lo, ta[1] - shoulder, true)
	_band(ha_b, y_lo, a_y0)
	_tier(ha, a_y0, a_y1, 0, true)
	_band(ha_b, a_y1, ta[1] - shoulder)
	_shoulder(ha_b, hb, ta[1] - shoulder, ta[1])

	# ---- tier B: the plain ticker band, core + piers + bays, cornice and roof
	_band(hb, tb[0], tick_top)
	_majors(hb, tick_top, y_hi, false)
	_tier(hb, tick_top, b_y1, 1, false)
	_band(hb - BAND_BACK, b_y1, y_hi)


## The lit groups of every face: LIT_GROUPS per face, each in one tier, round a y centre,
## over two or three neighbouring bays (of the four per face and tier).
func _plan_groups(sections: Array) -> void:
	_groups = []
	for face in 4:
		var gl: Array = []
		var n := rng.randi_range(LIT_GROUPS.x, LIT_GROUPS.y)
		for g in n:
			var ti := rng.randi_range(0, 1)
			var s: Array = sections[ti]
			var yc := rng.randf_range(float(s[0]) + 18.0, float(s[1]) - 18.0)
			var f0 := rng.randi_range(0, 2)
			var fl: Array = [f0, f0 + 1]
			if rng.randf() < 0.45 and f0 + 2 <= 3:
				fl.append(f0 + 2)
			gl.append([ti, yc, rng.randf_range(14.0, 26.0), fl])
		_groups.append(gl)


# -------------------------------------------------------------------------------------------
# face frames: along t, out o -> world (x, d)

static func _xd(face: int, t: float, o: float) -> Vector2:
	match face:
		0: return Vector2(t, o)
		1: return Vector2(-t, -o)
		2: return Vector2(o, -t)
		_: return Vector2(-o, t)


static func _w3(face: int, t: float, o: float, y: float) -> Vector3:
	var p := _xd(face, t, o)
	return Vector3(p.x, y, -p.y)


static func _n3(face: int) -> Vector3:
	var o: Vector2 = [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)][face]
	return Vector3(o.x, 0.0, -o.y)


## World unit vector along +t of a face.
static func _t3(face: int) -> Vector3:
	return _w3(face, 1.0, 0.0, 0.0) - _w3(face, 0.0, 0.0, 0.0)


# -------------------------------------------------------------------------------------------
# colour (no fog in this scene: these are the colours on screen)

## 0 at the body's foot .. 1 at its roof.
func _k(y: float) -> float:
	return clampf((y - y_lo) / (y_hi - y_lo), 0.0, 1.0)


func stone(y: float, x_facing: bool) -> Color:
	var base: Color = Plan.WALL_X if x_facing else Plan.WALL
	return base.lerp(TEAL, 0.12 + 0.5 * _k(y))


func pier_stone(y: float, x_facing: bool) -> Color:
	var base: Color = Plan.PIER.lightened(0.04) if x_facing else Plan.PIER
	return base.lerp(TEAL, 0.25 + 0.5 * _k(y))


## The recessed core walls (the bays' margins and channel floors).
func wall_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return stone(p.y, absf(n.x) > absf(n.z))


## Bands at the half width: faces looking up or down are dark.
func band_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.3 or n.y < -0.5:
		return Plan.DEEP
	return pier_stone(p.y, absf(n.x) > absf(n.z))


func pier_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return pier_stone(p.y, absf(n.x) > absf(n.z))


## The flutes: fronts between the wall and the piers in value; sides (looking along the face)
## a step darker, so the relief reads as two planes.
func flute_col(p: Vector3, n: Vector3, face: int) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	var xf := absf(n.x) > absf(n.z)
	var front := absf(n.dot(_n3(face))) > 0.5
	var c := stone(p.y, xf).lerp(pier_stone(p.y, xf), 0.55)
	return c if front else stone(p.y, xf).lerp(Plan.DEEP, 0.18)


## The shoulder: stone where it still looks out, darkening to DEEP where it looks up.
func shoulder_col(p: Vector3, n: Vector3) -> Color:
	var c := pier_stone(p.y, absf(n.x) > absf(n.z))
	return c.lerp(Plan.DEEP, smoothstep(0.35, 0.85, n.y))


func edge_col(p: Vector3, n: Vector3) -> Color:
	return pier_stone(p.y, absf(n.x) > absf(n.z)).lerp(Color("#6f8b93"), 0.35 + 0.2 * _k(p.y))


func glass_col(p: Vector3, n: Vector3) -> Color:
	return GLASS_DARK.lerp(stone(p.y, absf(n.x) > absf(n.z)), 0.45)


# -------------------------------------------------------------------------------------------
# solids

## Closed box x0..x1, y0..y1, d0..d1, its sides cut at the y levels in `cuts`.
func box_cut(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true, bottom := false) -> void:
	var z0 := -d0
	var z1 := -d1
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.append(y1)
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		b.quad(Vector3(x0, ya, z1), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x0, yb, z1), sh, Kit.N_NORTH)
		b.quad(Vector3(x0, ya, z0), Vector3(x1, ya, z0), Vector3(x1, yb, z0), Vector3(x0, yb, z0), sh, Kit.N_SOUTH)
		b.quad(Vector3(x1, ya, z0), Vector3(x1, ya, z1), Vector3(x1, yb, z1), Vector3(x1, yb, z0), sh, Kit.N_EAST)
		b.quad(Vector3(x0, ya, z0), Vector3(x0, ya, z1), Vector3(x0, yb, z1), Vector3(x0, yb, z0), sh, Kit.N_WEST)
	if top:
		b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Plan.DEEP, Kit.N_UP)
	if bottom:
		b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Plan.DEEP, Kit.N_DOWN)


## A box in a face's frame: t0..t1 along, o0..o1 out.
func face_box(face: int, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, sh, top := true, bottom := false) -> void:
	var a := _xd(face, t0, o0)
	var c := _xd(face, t1, o1)
	box_cut(minf(a.x, c.x), maxf(a.x, c.x), y0, y1, minf(a.y, c.y), maxf(a.y, c.y), sh, top, bottom)


## A flat quad on a face's plane o (t0..t1, y0..y1), facing out.
func face_quad(face: int, t0: float, t1: float, o: float, y0: float, y1: float, sh) -> void:
	b.quad(_w3(face, t0, o, y0), _w3(face, t1, o, y0), _w3(face, t1, o, y1), _w3(face, t0, o, y1), sh, _n3(face))


## A solid band all round at half width h, y0..y1, closed top and bottom (a recessed section
## above or below leaves a strip of both caps in view).
func _band(h: float, y0: float, y1: float) -> void:
	box_cut(-h, h, y0, y1, -h, h, Callable(self, "band_col"), true, true)


## Tier A's head rolls back into tier B's face: a quarter round from half width ha at y0 to hb
## at y1, mitred at the corners (tier B stands on it).
func _shoulder(ha: float, hb: float, y0: float, y1: float) -> void:
	var r := ha - hb
	var sh := Callable(self, "shoulder_col")
	for k in SHOULDER_SEGS:
		var a0 := float(k) / SHOULDER_SEGS * PI * 0.5
		var a1 := float(k + 1) / SHOULDER_SEGS * PI * 0.5
		var h0 := hb + r * cos(a0)
		var h1 := hb + r * cos(a1)
		var e0 := y0 + (y1 - y0) * sin(a0)
		var e1 := y0 + (y1 - y0) * sin(a1)
		var am := (a0 + a1) * 0.5
		var up := sin(am)
		var ou := cos(am)
		b.quad(Vector3(-h0, e0, -h0), Vector3(h0, e0, -h0), Vector3(h1, e1, -h1), Vector3(-h1, e1, -h1), sh, Vector3(0, up, -ou).normalized())
		b.quad(Vector3(-h0, e0, h0), Vector3(h0, e0, h0), Vector3(h1, e1, h1), Vector3(-h1, e1, h1), sh, Vector3(0, up, ou).normalized())
		b.quad(Vector3(h0, e0, -h0), Vector3(h0, e0, h0), Vector3(h1, e1, h1), Vector3(h1, e1, -h1), sh, Vector3(ou, up, 0).normalized())
		b.quad(Vector3(-h0, e0, -h0), Vector3(-h0, e0, h0), Vector3(-h1, e1, h1), Vector3(-h1, e1, -h1), sh, Vector3(-ou, up, 0).normalized())


# -------------------------------------------------------------------------------------------
# piers

## The piers of a face at half width h: [[t0, t1, front o, major], ...].
func _piers(h: float) -> Array:
	var q := (h - CORNER_W + CENTRE_W * 0.5) * 0.5
	return [
		[-h, -h + CORNER_W, h, true],
		[-q - QUARTER_W * 0.5, -q + QUARTER_W * 0.5, h - QUARTER_BACK, false],
		[-CENTRE_W * 0.5, CENTRE_W * 0.5, h, true],
		[q - QUARTER_W * 0.5, q + QUARTER_W * 0.5, h - QUARTER_BACK, false],
		[h - CORNER_W, h, h, true],
	]


## The major piers (corners, centres) and their lighter edge strips as continuous runs y0..y1
## through the bays and the (recessed) bands. entry: tier A (the front centre pier stops at
## Plan.entry_clear()).
func _majors(h: float, y0: float, y1: float, entry: bool) -> void:
	var core := h - RECESS
	var ec := Plan.entry_clear()
	var piers := _piers(h)
	var psh := Callable(self, "pier_col")
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var x0: float = h - CORNER_W if sx > 0 else -h
			var d0: float = h - CORNER_W if sd > 0 else -h
			box_cut(x0, x0 + CORNER_W, y0, y1, d0, d0 + CORNER_W, psh, true)
	for face in 4:
		var spans: Array = [[y0, y1]]
		if entry and face == 1:
			spans = [[y0, ec.position.y], [ec.end.y, y1]]
		var p: Array = piers[2]
		for sp in spans:
			face_box(face, p[0], p[1], core - 0.2, p[2], sp[0], sp[1], psh, true, sp[0] > y0)
		for q in [piers[0], piers[2], piers[4]]:
			var o: float = float(q[2]) + 0.04
			for e in [[q[0], q[0] + EDGE_W], [q[1] - EDGE_W, q[1]]]:
				var ss: Array = spans if q == piers[2] else [[y0, y1]]
				for sp in ss:
					face_quad(face, e[0], e[1], o, sp[0], sp[1], Callable(self, "edge_col"))


# -------------------------------------------------------------------------------------------
# a tier's bay section: core, quarter piers, bays

## One bay section y0..y1 of tier `ti` with half width h. entry: the front keeps
## Plan.entry_clear() plain (a flat panel flush with the pier fronts covers it).
func _tier(h: float, y0: float, y1: float, ti: int, entry: bool) -> void:
	var core := h - RECESS
	box_cut(-core, core, y0, y1, -core, core, Callable(self, "wall_col"), false)
	var ec := Plan.entry_clear()
	var piers := _piers(h)
	var psh := Callable(self, "pier_col")
	for face in 4:
		var front := entry and face == 1
		for p in [piers[1], piers[3]]:
			var t0: float = p[0]
			var t1: float = p[1]
			if front and t1 > ec.position.x - 0.5 and t0 < ec.end.x + 0.5:
				face_box(face, t0, t1, core - 0.2, p[2], y0, ec.position.y, psh, true)
				face_box(face, t0, t1, core - 0.2, p[2], ec.end.y, y1, psh, true, true)
				continue
			face_box(face, t0, t1, core - 0.2, p[2], y0, y1, psh, true)
		for i in piers.size() - 1:
			_bay(face, i, float(piers[i][1]), float(piers[i + 1][0]), core, y0, y1, ti, front, ec)
		if front:
			face_box(face, ec.position.x, ec.end.x, core - 0.2, h, ec.position.y, ec.end.y, Callable(self, "band_col"), true, true)


## One bay t0..t1 (field index fi) on a face: two broad flutes, the channel between them with
## its window runs (dark slots; lit where a lit group of this face covers them).
func _bay(face: int, fi: int, t0: float, t1: float, core: float, y0: float, y1: float, ti: int, front: bool, ec: Rect2) -> void:
	var tc := (t0 + t1) * 0.5
	var c0 := tc - CHANNEL_W * 0.5
	var c1 := tc + CHANNEL_W * 0.5
	var fsh := Callable(self, "flute_col").bind(face)
	# flutes: their tops and bottoms are inside the bands above and below
	face_box(face, t0 + BAY_MARGIN, c0, core - 0.2, core + FLUTE_OUT, y0, y1, fsh, false)
	face_box(face, c1, t1 - BAY_MARGIN, core - 0.2, core + FLUTE_OUT, y0, y1, fsh, false)
	b.view_origin = _w3(face, tc, core + 1000.0, (y0 + y1) * 0.5)
	# the runs: tall narrow slots with stone between them
	var o := core + 0.05
	var y := y1 - rng.randf_range(2.5, 7.0)
	while y > y0 + 8.0:
		var ya := maxf(y - rng.randf_range(RUN_LEN.x, RUN_LEN.y), y0 + 2.5)
		if y - ya > 6.0:
			_run(face, fi, tc, o, ya, y, ti, front, ec)
		y = ya - rng.randf_range(RUN_GAP.x, RUN_GAP.y)


func _in_entry(front: bool, ec: Rect2, tc: float, ya: float, yb: float) -> bool:
	return front and absf(tc) < ec.end.x + 2.0 and yb > ec.position.y - 2.0 and ya < ec.end.y + 2.0


## One window run ya..yb in the channel at tc: a dark slot, with the part a lit group covers lit.
func _run(face: int, fi: int, tc: float, o: float, ya: float, yb: float, ti: int, front: bool, ec: Rect2) -> void:
	if _in_entry(front, ec, tc, ya, yb):
		return
	var wa := tc - RUN_W * 0.5
	var wb := tc + RUN_W * 0.5
	face_quad(face, wa, wb, o, ya, yb, Callable(self, "glass_col"))
	for g in _groups[face]:
		if int(g[0]) != ti or not (fi in g[3]):
			continue
		var gy: float = g[1]
		var gh: float = g[2]
		var la := maxf(ya + 1.0, gy - gh + rng.randf_range(-6.0, 6.0))
		var lb := minf(yb - 1.0, la + rng.randf_range(LIT_LEN.x, LIT_LEN.y))
		if lb - la > 5.0:
			_lit(face, wa, wb, o, la, lb)


## A lit stretch of a run: the glass with floor transoms, and its painted warm falloff on the
## channel floor round it (deepest on the sill) and on the flute sides flanking the channel.
func _lit(face: int, wa: float, wb: float, o: float, y0: float, y1: float) -> void:
	var r := rng.randf()
	var col: Color = Plan.LIT
	if r < 0.15:
		col = Plan.LIT_HOT
	elif r < 0.3:
		col = Plan.LIT.lerp(Color("#b9a58a"), 0.45)
	var inten := rng.randf_range(0.85, 1.05)
	var bl := _w3(face, wa, o + 0.06, y0)
	var br := _w3(face, wb, o + 0.06, y0)
	var up := Vector3(0, y1 - y0, 0)
	b.window(bl, br, br + up, bl + up, {
		"color": col, "cols": 1, "rows": maxi(1, int(round((y1 - y0) / FLOOR_H))), "bar": 0.05 / maxf(y1 - y0, 1.0) * 4.0,
		"intensity": inten, "bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.25, "fog": 0.0})
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.5)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	# the channel floor round the run
	var oo := o + 0.02
	var m := (CHANNEL_W - RUN_W) * 0.5
	var inner := [_w3(face, wa, oo, y0), _w3(face, wb, oo, y0), _w3(face, wb, oo, y1), _w3(face, wa, oo, y1)]
	var outer := [_w3(face, wa - m, oo, y0 - 3.0), _w3(face, wb + m, oo, y0 - 3.0), _w3(face, wb + m, oo, y1 + 1.5), _w3(face, wa - m, oo, y1 + 1.5)]
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)
	# the flute sides flanking the channel: warm at the back, fading toward the front
	var tc := (wa + wb) * 0.5
	var core := o - 0.05
	for s in [-1.0, 1.0]:
		var t: float = tc + s * CHANNEL_W * 0.5 + s * -0.02
		var back_a := _w3(face, t, core, y0 - 1.0)
		var back_b := _w3(face, t, core, y1 + 1.0)
		var fr_a := _w3(face, t, core + FLUTE_OUT, y0 - 1.0)
		var fr_b := _w3(face, t, core + FLUTE_OUT, y1 + 1.0)
		var w2 := Color(warm.r, warm.g, warm.b, 0.55)
		var w3 := Color(warm.r, warm.g, warm.b, 0.12)
		b.view_origin = (back_a + back_b) * 0.5 - _t3(face) * s * 100.0
		b.overlay_poly(PackedVector3Array([back_a, back_b, fr_b, fr_a]), [w2, w2, w3, w3], 1.0, 0.0)
	b.view_origin = _w3(face, tc, core + 1000.0, (y0 + y1) * 0.5)
