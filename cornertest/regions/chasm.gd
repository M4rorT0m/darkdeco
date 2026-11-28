extends RefCounted
## Corner test, territory "canyon": the towers standing in and beyond the canyon, as closed solids.
##
## 1. THE MEASURED TOWERS (what scene 1 shows through the viaduct arches, area A, and through the
##    left bridge's arch, area B): the boxes of regions/chasm.gd with their sampled paints, each
##    rebuilt as a full box: front, both sides, back, a FLAT roof, and a foot in the deep fog
##    (plan.gd Y_DEEP). What changed against scene 1, which only had to hold for one camera:
##      * roofs are flat. Scene 1 sloped every roof below eye level along the camera ray so that
##        it was edge-on. Now the roof lies at the height of the silhouette's BACK edge and is
##        painted like the wall under it (the painting shows no top faces).
##      * every face exists and is painted: the faces scene 1 shows keep their paint, the others
##        take the tower's own base color at that height in its darker tone (AWAY / NORTH).
##        Below the frame bottom the base color simply continues down to the fog.
##      * floating parts (upper tiers, the sky bridge, facade panels) have an underside.
##      * slit windows are thin slabs ON the wall that the scene 1 camera sees at their pixel
##        (scene 1 hung camera-facing cards in front of the towers, some of them in mid-air in
##        front of a receding side wall).
##      * spires are closed pyramids standing on a plinth that reaches the roof.
##      * scene 1's haze backdrop (a box at d 1400) is gone: the sky region's haze walls and fog
##        floor close the canyon.
##      * parts that hung in the air or overlapped a neighbour are attached: T1's tiers and
##        T4's crown no longer overlap, T4's crown stands back so its spire has a roof to stand
##        on, T3's pilaster and M9's strip wrap the corner they cover, the fin is a blade of
##        R1's back corner, the M1 seam is M1's rear wing, R6 ends at the canyon's east edge.
## 2. NEW TOWERS scene 1 never showed (the fields at the end of this file): the west and
##    north-west beyond the viaduct, the north-east beyond the viaduct, the canyon south of the
##    scene 1 camera, low towers deep in the canyon, and the two terminal towers the viaduct runs
##    into. Same language: stepped shafts, a projecting bay, setback crowns, spires, tiny lit
##    slits; painted by world height and face (no screen-space paint): south faces carry the
##    base tone, the face toward the canyon the lit tone, north / away / tops the darker tone,
##    every tone drifting to the haze far below. All of them are hidden from the scene 1 camera
##    (behind the left building, behind the right building, below the frame, behind the camera).
##
## Colors of part 1: every face is painted per vertex with a "paint" = Callable(u, v) -> Color (the
## concept color at that pixel of the scene 1 frame), unfogged at the vertex. That is a fixed
## vertex color of the solid: from the scene 1 camera it renders as sampled, from anywhere else
## the shared fog does the rest.

const Plan = preload("res://cornertest/plan.gd")
const Via = preload("res://cornertest/regions/train_bridge.gd")

const BOTTOM := -600.0          ## towers rise from the deep fog (= plan.gd Y_DEEP)
const STRIP_PX := 8.0           ## max on-screen height of one paint strip (vertex color interp.)
const CUT_V := 950.0            ## below this row (at the back of a box) the scene 1 frame ends
const EYE := 5.2                ## the scene 1 camera's height
const AWAY := 0.90              ## tone of a side wall that faces away from the canyon axis
const NORTH := 0.84             ## tone of a north wall
const SLIT_OUT := 0.06          ## a slit window's pane stands this far proud of its wall

var b                           ## DecoBuilder
var _warn: Dictionary = {}      ## tag -> max color error (unreachable targets after fog)
var _fit_cache: Dictionary = {} ## face key -> fitted paint Callable (see FIT at the end)
var _boxes: Array = []          ## every measured box: {tag, x0, x1, y0, y1, d0, d1}
var _slits: Array = []          ## measured slit windows, placed on their walls after the boxes
var _mark := false              ## --canyon-mark: new towers in flat magenta (hidden-from-scene-1 test)
var _new: Array = []            ## plan circles [x, d, r] of the new towers (spacing)


func build(builder) -> void:
	b = builder
	_mark = OS.get_cmdline_user_args().has("--canyon-mark")
	_a_left_towers()
	_a_right_towers()
	_a_slits()
	_b_left()
	_b_lower_left()
	_b_middle()
	_b_right()
	_b_slits()
	_place_slits()
	_unseen_slits()
	var n_old: int = _boxes.size()
	_viaduct_ends()
	var n0: int = _new.size()
	_field_west()
	var n1: int = _new.size()
	_field_east()
	var n2: int = _new.size()
	_field_south()
	var n3: int = _new.size()
	_field_deep()
	print("[chasm] %d measured boxes; new towers: %d viaduct ends, %d west, %d east, %d south, %d deep" % [n_old, n0, n1 - n0, n2 - n1, n3 - n2, _new.size() - n3])
	for tag in _warn:
		if float(_warn[tag]) > 2.5:
			print("[chasm] '%s': target not reachable through fog, max err %.1f/255 (lower fw)" % [tag, _warn[tag]])


# =====================================================================================
# Camera helpers (concept pixel <-> world at depth d, scene 1 camera)
# =====================================================================================

static func X(u: float, d: float) -> float:
	return (u - 530.0) * d / 1000.0


static func Y(v: float, d: float) -> float:
	return 5.2 - (v - 440.0) * d / 1000.0


static func Wd(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d)


## v row where world height y appears at depth d
static func row(y: float, d: float) -> float:
	return 440.0 - (y - 5.2) * 1000.0 / d


# =====================================================================================
# Paints: Callable(u, v) -> target sRGB color as seen in the concept
# =====================================================================================

static func _lerp_stops(xs: PackedFloat32Array, cs: Array, x: float) -> Color:
	var n: int = xs.size()
	if x <= xs[0]:
		return cs[0]
	for i in range(1, n):
		if x <= xs[i]:
			var t: float = (x - xs[i - 1]) / maxf(xs[i] - xs[i - 1], 1e-6)
			return (cs[i - 1] as Color).lerp(cs[i], t)
	return cs[n - 1]


## Vertical stops [v0, "#c0", v1, "#c1", ...] (piecewise linear in v, clamped at the ends).
static func vstops(stops: Array) -> Callable:
	var vs := PackedFloat32Array()
	var cs: Array = []
	for i in range(0, stops.size(), 2):
		vs.append(float(stops[i]))
		cs.append(Color(String(stops[i + 1])))
	return func(_u: float, v: float) -> Color:
		return _lerp_stops(vs, cs, v)


## Fitted paint: a uniform bilinear grid [u0, du, nu, v0, dv, nv, "rrggbb..."] (row-major, v rows),
## the format written by scene 1's colour-fitting tool into FIT.
static func fit_paint(spec: Array) -> Callable:
	var u0: float = float(spec[0])
	var du: float = maxf(float(spec[1]), 1e-3)
	var nu: int = int(spec[2])
	var v0: float = float(spec[3])
	var dv: float = maxf(float(spec[4]), 1e-3)
	var nv: int = int(spec[5])
	var hexs: String = spec[6]
	var cols := PackedColorArray()
	for k in nu * nv:
		cols.append(Color.html("#" + hexs.substr(k * 6, 6)))
	return func(u: float, v: float) -> Color:
		var fu: float = clampf((u - u0) / du, 0.0, float(nu - 1))
		var fv: float = clampf((v - v0) / dv, 0.0, float(nv - 1))
		var i: int = mini(int(fu), nu - 2)
		var j: int = mini(int(fv), nv - 2)
		var tu: float = fu - float(i)
		var tv: float = fv - float(j)
		var c0: Color = cols[j * nu + i].lerp(cols[j * nu + i + 1], tu)
		var c1: Color = cols[(j + 1) * nu + i].lerp(cols[(j + 1) * nu + i + 1], tu)
		return c0.lerp(c1, tv)


## Bilinear grid: us = [u0, u1, ...], vs = [v0, v1, ...], rows[j][i] = color at (us[i], vs[j]).
static func grid(us: Array, vs: Array, rows: Array) -> Callable:
	var ux := PackedFloat32Array(us)
	var vx := PackedFloat32Array(vs)
	var cols: Array = []
	for r in rows:
		var rr: Array = []
		for c in r:
			rr.append(Color(String(c)))
		cols.append(rr)
	return func(u: float, v: float) -> Color:
		var rowc: Array = []
		for r in cols:
			rowc.append(_lerp_stops(ux, r, u))
		return _lerp_stops(vx, rowc, v)


## Paint `top` above v0, `bottom` below v1, blended in between.
static func vblend(top: Callable, bottom: Callable, v0: float, v1: float) -> Callable:
	return func(u: float, v: float) -> Color:
		if v <= v0:
			return top.call(u, v)
		if v >= v1:
			return bottom.call(u, v)
		return (top.call(u, v) as Color).lerp(bottom.call(u, v), (v - v0) / (v1 - v0))


# =====================================================================================
# Geometry emitters (per-vertex unfogged paint)
# =====================================================================================

## Final vertex color: the paint's target at the vertex's pixel, unfogged at p (alpha = fog weight).
func _vcol(paint: Callable, p: Vector3, fw: float, tag: String) -> Color:
	var px: Vector2 = b.proj(p)
	var t: Color = paint.call(px.x, px.y)
	var c: Color = b.unfog(t, p, fw)
	c = Color(clampf(c.r, 0.0, 1.0), clampf(c.g, 0.0, 1.0), clampf(c.b, 0.0, 1.0))
	if px.y > 300.0 and px.y < 945.0 and px.x > 250.0 and px.x < 760.0:
		var back: Color = b.fogged(c, p, fw)
		var e: float = maxf(maxf(absf(back.r - t.r), absf(back.g - t.g)), absf(back.b - t.b)) * 255.0
		if e > float(_warn.get(tag, 0.0)):
			_warn[tag] = e
	c.a = fw
	return c


func _tri3(pa: Vector3, pb: Vector3, pc: Vector3, ca: Color, cb: Color, cc: Color, n: Vector3, lw: float) -> void:
	if ((pb - pa).cross(pc - pa)).dot(n) > 0.0:   # builder convention: clockwise = front
		var tp: Vector3 = pb
		pb = pc
		pc = tp
		var tc: Color = cb
		cb = cc
		cc = tc
	var uv2 := Vector2(lw, 0.0)
	b.target.add_vertex(pa, n, ca, Vector2.ZERO, uv2)
	b.target.add_vertex(pb, n, cb, Vector2.ZERO, uv2)
	b.target.add_vertex(pc, n, cc, Vector2.ZERO, uv2)


## The paint a face key really uses: the colour fit (FIT) when one exists, else the authored one.
func _paint_for(key: String, paint: Callable) -> Callable:
	if not FIT.has(key):
		return paint
	if not _fit_cache.has(key):
		_fit_cache[key] = fit_paint(FIT[key])
	return _fit_cache[key]


## Planar quad p0 p1 p2 p3 (around the edge; p0->p1 = i direction, p0->p3 = j direction),
## subdivided ni x nj, painted per vertex. key = "<tower>:<face>" (colour fit).
func _face(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, paint: Callable, fw: float, ni: int, nj: int, key: String, lw: float = 0.35) -> void:
	ni = maxi(ni, 1)
	nj = maxi(nj, 1)
	var pk: Callable = _paint_for(key, paint)
	var pts: Array = []
	var cols: Array = []
	for j in nj + 1:
		var tj: float = float(j) / nj
		var a: Vector3 = p0.lerp(p3, tj)
		var c: Vector3 = p1.lerp(p2, tj)
		var rp: Array = []
		var rc: Array = []
		for i in ni + 1:
			var p: Vector3 = a.lerp(c, float(i) / ni)
			rp.append(p)
			rc.append(_vcol(pk, p, fw, key))
		pts.append(rp)
		cols.append(rc)
	for j in nj:
		for i in ni:
			_tri3(pts[j][i], pts[j][i + 1], pts[j + 1][i + 1], cols[j][i], cols[j][i + 1], cols[j + 1][i + 1], n, lw)
			_tri3(pts[j][i], pts[j + 1][i + 1], pts[j + 1][i], cols[j][i], cols[j + 1][i + 1], cols[j + 1][i], n, lw)


## Flat quad in one final vertex color.
func _flat(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, col: Color, fw: float) -> void:
	var c := Color(col.r, col.g, col.b, fw)
	_tri3(p0, p1, p2, c, c, c, n, 0.35)
	_tri3(p0, p2, p3, c, c, c, n, 0.35)


static func _dim(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k)


## A tower's own base color by height (before fog): its paint read down the vertical line
## (x, d) of one of its painted walls, unfogged there. Below y_lo (the frame bottom) and above
## y_hi it keeps the last color. This is what the faces scene 1 never showed are painted with.
func _material(key: String, paint: Callable, x: float, d: float, y_lo: float, y_hi: float, fw: float) -> Callable:
	var pk: Callable = _paint_for(key, paint)
	var u: float = clampf(530.0 + 1000.0 * x / d, 0.0, 1672.0)
	return func(y: float) -> Color:
		var yy: float = clampf(y, y_lo, y_hi)
		var c: Color = b.unfog(pk.call(u, row(yy, d)), Wd(x, yy, d), fw)
		return Color(clampf(c.r, 0.0, 1.0), clampf(c.g, 0.0, 1.0), clampf(c.b, 0.0, 1.0))


## Vertical wall over the plan edge pa -> pb, y0 .. y1, in nj strips of the material * k.
func _wall(pa: Vector3, pb: Vector3, y0: float, y1: float, n: Vector3, mat: Callable, k: float, fw: float, nj: int) -> void:
	nj = maxi(nj, 1)
	for j in nj:
		var ya: float = lerpf(y0, y1, float(j) / nj)
		var yb: float = lerpf(y0, y1, float(j + 1) / nj)
		var ca: Color = _dim(mat.call(ya), k)
		var cb: Color = _dim(mat.call(yb), k)
		ca.a = fw
		cb.a = fw
		var a0 := Vector3(pa.x, ya, pa.z)
		var b0 := Vector3(pb.x, ya, pb.z)
		var b1 := Vector3(pb.x, yb, pb.z)
		var a1 := Vector3(pa.x, yb, pa.z)
		_tri3(a0, b0, b1, ca, ca, cb, n, 0.35)
		_tri3(a0, b1, a1, ca, cb, cb, n, 0.35)


## A closed world box x0..x1, y0..y1, depth d0..d1.
## paints: {"front", "side", "top", "bottom"} (side/bottom default to front). The front (south)
## wall, the side wall toward the canyon axis (x = 0, where the scene 1 camera stands) and a
## roof below eye level carry scene 1's paint; the other walls carry the tower's material in
## its darker tones. Below the scene 1 frame the walls go on down in their last color.
func _box(tag: String, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, paints: Dictionary, fw: float = 1.0) -> void:
	_boxes.append({"tag": tag, "x0": x0, "x1": x1, "y0": y0, "y1": y1, "d0": d0, "d1": d1})
	var pf: Callable = paints["front"]
	var ps: Callable = paints.get("side", pf)
	var pb: Callable = paints.get("bottom", pf)
	var e_seen: bool = x1 < 0.0        # the east wall looks at the canyon axis
	var w_seen: bool = x0 > 0.0        # the west wall does
	# the part the scene 1 frame can show: rows above CUT_V at the box's back depth
	var y_cut: float = clampf(Y(CUT_V, d1), y0, y1)
	var dm: float = (d0 + d1) * 0.5
	var mat: Callable = _material(tag + ":front", pf, (x0 + x1) * 0.5, d0, y_cut, y1, fw)
	var mat_e: Callable = _material(tag + ":side", ps, x1, dm, y_cut, y1, fw) if e_seen else mat
	var mat_w: Callable = _material(tag + ":side", ps, x0, dm, y_cut, y1, fw) if w_seen else mat
	var k_e: float = 1.0 if e_seen else AWAY
	var k_w: float = 1.0 if w_seen else AWAY
	var a := Wd(x0, 0.0, d0)
	var c := Wd(x1, 0.0, d0)
	var g := Wd(x1, 0.0, d1)
	var h := Wd(x0, 0.0, d1)
	if y_cut < y1:
		var nj: int = clampi(int(ceil(absf(row(y_cut, d0) - row(y1, d0)) / STRIP_PX)), 1, 160)
		var ni: int = clampi(int(ceil(absf(x1 - x0) * 1000.0 / d0 / 10.0)), 1, 60)
		_face(Wd(x0, y_cut, d0), Wd(x1, y_cut, d0), Wd(x1, y1, d0), Wd(x0, y1, d0), Vector3(0, 0, 1), pf, fw, ni, nj, tag + ":front")
		if e_seen:
			var nd: int = clampi(int(ceil(absf(1000.0 * x1 / d0 - 1000.0 * x1 / d1) / 6.0)), 1, 30)
			_face(Wd(x1, y_cut, d0), Wd(x1, y_cut, d1), Wd(x1, y1, d1), Wd(x1, y1, d0), Vector3(1, 0, 0), ps, fw, nd, nj, tag + ":side")
		else:
			_wall(c, g, y_cut, y1, Vector3(1, 0, 0), mat, AWAY, fw, nj)
		if w_seen:
			var nd2: int = clampi(int(ceil(absf(1000.0 * x0 / d0 - 1000.0 * x0 / d1) / 6.0)), 1, 30)
			_face(Wd(x0, y_cut, d1), Wd(x0, y_cut, d0), Wd(x0, y1, d0), Wd(x0, y1, d1), Vector3(-1, 0, 0), ps, fw, nd2, nj, tag + ":side")
		else:
			_wall(h, a, y_cut, y1, Vector3(-1, 0, 0), mat, AWAY, fw, nj)
		_wall(g, h, y_cut, y1, Vector3(0, 0, -1), mat, NORTH, fw, nj)
		# roof: flat. Below eye level the scene 1 camera sees it: painted like the front wall
		# under it, lit side included (the painting shows no top faces, so the roof must not
		# read as a face of its own from any camera).
		if y1 < EYE:
			var pt: Callable = paints.get("top", _paint_for(tag + ":front", pf))
			var ndt: int = clampi(int(ceil(absf(row(y1, d0) - row(y1, d1)) / 6.0)), 1, 30)
			_face(Wd(x0, y1, d0), Wd(x1, y1, d0), Wd(x1, y1, d1), Wd(x0, y1, d1), Vector3(0, 1, 0), pt, fw, ni, ndt, tag + ":top")
		else:
			_flat(Wd(x0, y1, d0), Wd(x1, y1, d0), Wd(x1, y1, d1), Wd(x0, y1, d1), Vector3(0, 1, 0), _dim(mat.call(y1), AWAY), fw)
	else:
		_flat(Wd(x0, y1, d0), Wd(x1, y1, d0), Wd(x1, y1, d1), Wd(x0, y1, d1), Vector3(0, 1, 0), mat.call(y1), fw)
	if y_cut > y0:
		# the foot below the frame: the same walls in their last color, down to the fog
		_wall(a, c, y0, y_cut, Vector3(0, 0, 1), mat, 1.0, fw, 1)
		_wall(c, g, y0, y_cut, Vector3(1, 0, 0), mat_e, k_e, fw, 1)
		_wall(h, a, y0, y_cut, Vector3(-1, 0, 0), mat_w, k_w, fw, 1)
		_wall(g, h, y0, y_cut, Vector3(0, 0, -1), mat, NORTH, fw, 1)
		_flat(Wd(x0, y0, d1), Wd(x1, y0, d1), Wd(x1, y0, d0), Wd(x0, y0, d0), Vector3(0, -1, 0), _dim(mat.call(y0), NORTH), fw)
	elif y0 > EYE:
		# a floating part above eye level: scene 1 sees its underside
		var ndb: int = clampi(int(ceil(absf(row(y0, d0) - row(y0, d1)) / 6.0)), 1, 30)
		_face(Wd(x0, y0, d1), Wd(x1, y0, d1), Wd(x1, y0, d0), Wd(x0, y0, d0), Vector3(0, -1, 0), pb, fw, 1, ndb, tag + ":bottom")
	else:
		_flat(Wd(x0, y0, d1), Wd(x1, y0, d1), Wd(x1, y0, d0), Wd(x0, y0, d0), Vector3(0, -1, 0), _dim(mat.call(y0), NORTH), fw)


## A tower block from its VISIBLE SILHOUETTE in concept px: columns u_l..u_r, top row v_t, front
## depth d, depth extent D. The wall toward the canyon axis (east wall for u < 530, west wall for
## u > 530) belongs to the silhouette, so the box is sized such that its BACK edge lands on
## u_r / u_l. The roof is flat: above eye level at the front edge's height, below eye level
## (where the camera looks down onto it) at the height that puts its BACK edge on row v_t.
## opts: "side" paint, "fw" fog weight, "y_b" world bottom (default BOTTOM),
##       "front_edges": true -> u_l/u_r are the front face edges (side faces extend beyond).
func _tower(tag: String, u_l: float, u_r: float, v_t: float, d: float, D: float, paint: Callable, opts: Dictionary = {}) -> void:
	var d1: float = d + D
	var fe: bool = opts.get("front_edges", false)
	var x0: float = X(u_l, d)
	var x1: float = X(u_r, d)
	if not fe:
		if u_r < 530.0:
			x1 = X(u_r, d1)
		if u_l > 530.0:
			x0 = X(u_l, d1)
	var y1: float = Y(v_t, d1) if v_t > 440.0 else Y(v_t, d)
	var paints := {"front": paint, "side": opts.get("side", paint)}
	_box(tag, x0, x1, float(opts.get("y_b", BOTTOM)), y1, d, d1, paints, float(opts.get("fw", 1.0)))


## Square pyramid spire: tip at concept px (u, v_tip), base row v_base, base half width hw_px,
## front of the base at depth d. Closed (it has a base), and where the roof under it lies lower
## than the base (roofs below eye level) it stands on a square plinth that reaches into the roof.
func _spire_px(tag: String, u: float, v_tip: float, v_base: float, hw_px: float, d: float, paint: Callable, fw: float = 1.0) -> void:
	var hw: float = hw_px * d / 1000.0
	var dc: float = d + hw
	var x: float = X(u, d)
	var yb: float = Y(v_base, d)
	var y_roof: float = yb
	var found := false
	for bx in _boxes:
		if x > float(bx["x0"]) - 0.05 and x < float(bx["x1"]) + 0.05 and dc > float(bx["d0"]) and dc < float(bx["d1"]) and float(bx["y1"]) <= yb + 0.6:
			if not found or float(bx["y1"]) > y_roof:
				y_roof = float(bx["y1"])
				found = true
	var y_low: float = y_roof - 0.1 if (found and y_roof < yb - 0.02) else yb
	var foot := [Vector2(x - hw, d), Vector2(x + hw, d), Vector2(x + hw, d + 2.0 * hw), Vector2(x - hw, d + 2.0 * hw)]
	var apex: Vector3 = Wd(x, Y(v_tip, d), dc)
	var mid := Wd(x, yb, dc)
	for i in 4:
		var q0: Vector2 = foot[i]
		var q1: Vector2 = foot[(i + 1) % 4]
		var p0: Vector3 = Wd(q0.x, yb, q0.y)
		var p1: Vector3 = Wd(q1.x, yb, q1.y)
		var n: Vector3 = (p1 - p0).cross(apex - p0).normalized()
		if n.dot(((p0 + p1) * 0.5 + apex) * 0.5 - mid) < 0.0:
			n = -n
		_tri3(p0, p1, apex, _vcol(paint, p0, fw, tag), _vcol(paint, p1, fw, tag), _vcol(paint, apex, fw, tag), n, 0.35)
		if y_low < yb:
			var l0: Vector3 = Wd(q0.x, y_low, q0.y)
			var l1: Vector3 = Wd(q1.x, y_low, q1.y)
			var nw: Vector3 = Vector3(n.x, 0.0, n.z).normalized()
			var c0: Color = _vcol(paint, l0, fw, tag)
			var c1: Color = _vcol(paint, l1, fw, tag)
			var c2: Color = _vcol(paint, p1, fw, tag)
			var c3: Color = _vcol(paint, p0, fw, tag)
			_tri3(l0, l1, p1, c0, c1, c2, nw, 0.35)
			_tri3(l0, p1, p0, c0, c2, c3, nw, 0.35)
	var cb: Color = _vcol(paint, Wd(x, y_low, d), fw, tag)
	_flat(Wd(x - hw, y_low, d + 2.0 * hw), Wd(x + hw, y_low, d + 2.0 * hw), Wd(x + hw, y_low, d), Wd(x - hw, y_low, d), Vector3(0, -1, 0), cb, fw)


# =====================================================================================
# Slit windows
# =====================================================================================

## Lit slit window at concept px rect (u0,v0)-(u1,v1), painted with a vertical gradient (stops as
## in vstops, target colors as seen in the concept; painted rather than emissive so the dim, hazy
## slits keep their exact hue ramps). d = the depth scene 1 gave it; the slit is put on the wall
## the scene 1 camera really sees at that pixel (see _place_slits).
func _slit(u0: float, v0: float, u1: float, v1: float, d: float, stops: Array, fw: float = 1.0) -> void:
	_slits.append([u0, v0, u1, v1, d, stops, fw])


## A window pane: the rectangle bl-br-tr-tl, SLIT_OUT in front of its wall (normal n), with its
## four reveals back to the wall: a closed slab. col = Callable(p) -> final vertex color.
func _pane(bl: Vector3, br: Vector3, tr: Vector3, tl: Vector3, n: Vector3, col: Callable, nj: int) -> void:
	var back: Vector3 = -n * (SLIT_OUT + 0.02)
	nj = maxi(nj, 1)
	for j in nj:
		var t0: float = float(j) / nj
		var t1: float = float(j + 1) / nj
		var p0: Vector3 = bl.lerp(tl, t0)
		var p1: Vector3 = br.lerp(tr, t0)
		var p2: Vector3 = br.lerp(tr, t1)
		var p3: Vector3 = bl.lerp(tl, t1)
		var c0: Color = col.call(p0)
		var c1: Color = col.call(p1)
		var c2: Color = col.call(p2)
		var c3: Color = col.call(p3)
		_tri3(p0, p1, p2, c0, c1, c2, n, 0.0)
		_tri3(p0, p2, p3, c0, c2, c3, n, 0.0)
	var ring := [bl, br, tr, tl]
	var ctr: Vector3 = (bl + br + tr + tl) * 0.25
	for i in 4:
		var q0: Vector3 = ring[i]
		var q1: Vector3 = ring[(i + 1) % 4]
		var en: Vector3 = (q1 - q0).cross(n).normalized()
		if en.dot((q0 + q1) * 0.5 - ctr) < 0.0:
			en = -en
		var e0: Color = col.call(q0)
		var e1: Color = col.call(q1)
		_tri3(q0, q1, q1 + back, e0, e1, e1, en, 0.0)
		_tri3(q0, q1 + back, q0 + back, e0, e1, e0, en, 0.0)


## Put every measured slit on the wall the scene 1 camera sees through the slit's centre pixel:
## a south wall (the usual case) or a side wall toward the canyon axis (then the slit becomes a
## world rectangle on that receding wall); the depth scene 1 gave it is not used. A slit whose
## pixel meets no wall (a roof, a spire, the haze) is dropped: one, the far turret's top light.
func _place_slits() -> void:
	for s in _slits:
		var u0: float = s[0]
		var v0: float = s[1]
		var u1: float = s[2]
		var v1: float = s[3]
		var fw: float = s[6]
		var uc: float = (u0 + u1) * 0.5
		var vc: float = (v0 + v1) * 0.5
		var best_d: float = INF
		var kind := ""
		var hit: Dictionary = {}
		for bx in _boxes:
			var d0: float = bx["d0"]
			var d1: float = bx["d1"]
			if d0 < best_d:
				var x: float = X(uc, d0)
				var y: float = Y(vc, d0)
				if x >= bx["x0"] and x <= bx["x1"] and y >= bx["y0"] and y <= bx["y1"]:
					best_d = d0
					kind = "front"
					hit = bx
			for side in 2:
				var xs: float = bx["x1"] if side == 0 else bx["x0"]
				if (side == 0 and not (xs < 0.0 and uc < 530.0)) or (side == 1 and not (xs > 0.0 and uc > 530.0)):
					continue
				var dd: float = xs * 1000.0 / (uc - 530.0)
				if dd > d0 and dd < d1 and dd < best_d:
					var ys: float = Y(vc, dd)
					if ys >= bx["y0"] and ys <= bx["y1"]:
						best_d = dd
						kind = "east" if side == 0 else "west"
						hit = bx
			if float(bx["y1"]) < EYE and vc > 440.0:
				var dt: float = (EYE - float(bx["y1"])) * 1000.0 / (vc - 440.0)
				if dt > d0 and dt < d1 and dt < best_d:
					var xt: float = X(uc, dt)
					if xt >= bx["x0"] and xt <= bx["x1"]:
						best_d = dt
						kind = "roof"
						hit = bx
		if kind == "" or kind == "roof":
			print("[chasm] slit at u %.0f v %.0f (d %.0f): no wall there (%s at d %.1f), dropped" % [uc, vc, s[4], kind, best_d])
			continue
		var paint: Callable = vstops(s[5])
		var col := func(p: Vector3) -> Color: return _vcol(paint, p, fw, "slit")
		var nj: int = clampi(int(ceil((v1 - v0) / 3.0)), 1, 40)
		if kind == "front":
			var df: float = hit["d0"]
			var xa: float = clampf(X(u0, df), float(hit["x0"]) + 0.01, float(hit["x1"]) - 0.01)
			var xb: float = clampf(X(u1, df), float(hit["x0"]) + 0.01, float(hit["x1"]) - 0.01)
			var ya: float = clampf(Y(v1, df), float(hit["y0"]) + 0.01, float(hit["y1"]) - 0.01)
			var yb: float = clampf(Y(v0, df), float(hit["y0"]) + 0.01, float(hit["y1"]) - 0.01)
			var dz: float = df - SLIT_OUT
			_pane(Wd(xa, ya, dz), Wd(xb, ya, dz), Wd(xb, yb, dz), Wd(xa, yb, dz), Vector3(0, 0, 1), col, nj)
		else:
			var east: bool = kind == "east"
			var xw: float = hit["x1"] if east else hit["x0"]
			var da: float = clampf(xw * 1000.0 / (u0 - 530.0), float(hit["d0"]) + 0.01, float(hit["d1"]) - 0.01)
			var db: float = clampf(xw * 1000.0 / (u1 - 530.0), float(hit["d0"]) + 0.01, float(hit["d1"]) - 0.01)
			var dmid: float = (da + db) * 0.5
			var y_lo: float = clampf(Y(v1, dmid), float(hit["y0"]) + 0.01, float(hit["y1"]) - 0.01)
			var y_hi: float = clampf(Y(v0, dmid), float(hit["y0"]) + 0.01, float(hit["y1"]) - 0.01)
			var xo: float = xw + (SLIT_OUT if east else -SLIT_OUT)
			var nrm := Vector3(1, 0, 0) if east else Vector3(-1, 0, 0)
			_pane(Wd(xo, y_lo, da), Wd(xo, y_lo, db), Wd(xo, y_hi, db), Wd(xo, y_hi, da), nrm, col, nj)


## The walls scene 1 never showed get the towers' own slit windows too: one pair of small pale
## panes high on the north wall, and one on the side wall that looks away from the canyon axis,
## of every measured tower that is wide enough to carry them.
func _unseen_slits() -> void:
	_rng.seed = 9505
	for bx in _boxes:
		var x0: float = bx["x0"]
		var x1: float = bx["x1"]
		var d0: float = bx["d0"]
		var d1: float = bx["d1"]
		var y1: float = bx["y1"]
		if x1 - x0 < 2.4 or d1 - d0 < 3.5 or y1 - float(bx["y0"]) < 30.0:
			continue
		for side in 2:
			var k: float = _rng.randf()
			var yw: float = y1 - 5.0 - 22.0 * _rng.randf()
			var cw := Color(String(SLIT_COLS[_rng.randi() % 3]))
			cw.a = 1.0
			var col := func(_p: Vector3) -> Color: return cw
			if side == 0:
				var xc: float = lerpf(x0 + 0.7, x1 - 0.7, k)
				var dz: float = d1 + SLIT_OUT
				for r in 2:
					var yl: float = yw + r * 1.75
					_pane(Wd(xc + 0.28, yl, dz), Wd(xc - 0.28, yl, dz), Wd(xc - 0.28, yl + 1.4, dz), Wd(xc + 0.28, yl + 1.4, dz), Vector3(0, 0, -1), col, 1)
			elif not (x1 < 0.0 and x0 > 0.0):
				var east: bool = x0 > 0.0 or (x1 >= 0.0 and x0 <= 0.0 and k < 0.5)   # the wall that looks away
				if x1 < 0.0:
					east = false
				var xw: float = (x1 + SLIT_OUT) if east else (x0 - SLIT_OUT)
				var dc: float = lerpf(d0 + 0.7, d1 - 0.7, _rng.randf())
				var nrm := Vector3(1, 0, 0) if east else Vector3(-1, 0, 0)
				for r in 2:
					var yl2: float = yw + r * 1.75
					_pane(Wd(xw, yl2, dc - 0.28), Wd(xw, yl2, dc + 0.28), Wd(xw, yl2 + 1.4, dc + 0.28), Wd(xw, yl2 + 1.4, dc - 0.28), nrm, col, 1)


# =====================================================================================
# The far haze. Scene 1 closed the canyon with a 460 px wide box of haze at d = 1400 m. A wall
# like that is a card for one camera, so it is gone: behind the towers the canyon now ends in
# the sky region's haze walls and fog floor (cornertest/regions/sky.gd paints them with these
# same colors below row 325). haze() stays: far towers fade into it at their lower end.
# =====================================================================================

## The far haze color at a concept pixel. A: left arch gap #3d5562 (v 342) -> #455f6c (v 404)
## above the sky bridge, #445e6d below it; B: the light shaft below the left bridge.
func haze() -> Callable:
	return vstops([336, "#3c5461", 350, "#3e5663", 366, "#415866", 382, "#425b68", 398, "#445e6b",
		420, "#445e6c", 450, "#435f6d", 500, "#435f6d", 530, "#435f6d",
		556, "#405a68", 590, "#405a69", 614, "#3e5968", 638, "#3d5766", 662, "#3b5562", 686, "#3a5461",
		710, "#395360", 734, "#38525f", 760, "#38525f", 800, "#39505e", 860, "#3b5361", 900, "#3d5764", 941, "#3e5865"])


func _a_left_towers() -> void:
	var h := haze()
	# F1: far lit tower strip u 360-369, #4d5b68 (v 338) -> #445a68 (v 380), fades into the haze.
	_tower("F1", 360, 369, 320, 700, 10, vblend(vstops([338, "#4d5b68", 350, "#485a69", 362, "#445a67", 380, "#445a68"]), h, 380, 392))
	# small far turrets on the sky bridge line: u 313-326 (spire tip u 320 v 383) and u 375-384
	var tur := vstops([383, "#384c58", 395, "#374d5a", 406, "#374d5a"])
	_tower("turret L", 313.7, 326, 389, 600, 4, vblend(tur, h, 412, 420))
	_spire_px("turret L spire", 320, 381, 389, 2.5, 600, tur)
	var tur2 := vstops([386, "#36505d", 398, "#38525f", 406, "#3b5260"])
	_tower("turret R", 375, 384, 391, 600, 4, vblend(tur2, h, 412, 420))
	_spire_px("turret R spire", 378.5, 383, 391, 2.0, 600, tur2)

	# T1: left tower, upper tier u 294-314 above the sky bridge, lower tier u 294-328 below it.
	var t1 := vstops([350, "#2a3f4d", 360, "#2c414f", 370, "#2e4452", 380, "#2f4654", 390, "#304755", 400, "#314a57",
		420, "#324957", 430, "#334a58", 440, "#344b58", 450, "#354c59", 470, "#354d5c", 490, "#384f5d", 505, "#374f5d"])
	_tower("T1 upper", 270, 315.2, 320, 260, 12, t1, {"y_b": Y(414, 260)})
	_tower("T1 lower", 270, 329.9, 414, 260, 12, t1)
	# sky bridge (connector) v 410.5-420.5 between T1 and T2, slightly recessed: #2f4855 / #314957
	var con := vstops([410, "#2f4855", 414, "#304856", 420, "#314957"])
	var dc := 262.0
	_box("connector", X(300, dc), X(395, dc), Y(420.5, dc), Y(410.5, dc), dc, dc + 8.0, {"front": con})
	# T2: u 384-407: #304653 (v 340) -> #334a58 (v 420) -> #395362 (v 500)
	var t2 := vstops([340, "#304653", 360, "#324856", 390, "#324957", 410, "#344b57", 430, "#334a58",
		450, "#364d5a", 470, "#384f5d", 490, "#39535f", 505, "#395362"])
	_tower("T2", 385.4, 410, 320, 260, 12, t2)
	# T2a: u 368-384 below the sky bridge, behind T2: #344b5b (v 420) -> #3e5966 (v 490)
	var t2a := vstops([420, "#344b5b", 440, "#344e5d", 460, "#36505f", 480, "#3a5564", 492, "#3e5966", 505, "#3d5766"])
	_tower("T2a", 368, 386, 415, 330, 10, t2a)
	# T3: u 407-430: #314755 (v 340-360) -> #2d4350 (v 380-410) -> #364c59 (v 500)
	var t3 := vstops([340, "#314753", 360, "#314755", 372, "#2d4352", 400, "#2d4350", 430, "#2e4451", 450, "#2f4553",
		470, "#314856", 490, "#344c59", 505, "#364c59"])
	_tower("T3", 408.7, 432, 320, 240, 10, t3)
	# its slightly darker right pilaster u 424-431 below v 430 (#2d4350 -> #334752)
	_tower("T3 pilaster", 424.2, 431.9, 425, 239.5, 6.5, vstops([425, "#2e4451", 446, "#2d4350", 470, "#2c424f", 482, "#2e4451", 494, "#314753", 505, "#334752"]))
	# T4: the dark tower u 431-460 below v 384: #263947 -> #2c414e (v 506)
	var t4 := vstops([386, "#263947", 406, "#253947", 426, "#273a48", 446, "#283b49", 466, "#283d4a", 486, "#293f4c", 505, "#2c414e"])
	_tower("T4", 431.6, 461.2, 384, 200, 14, t4)
	# its crown u 427-451 (v 336-384): glowing #3b4f5a-#3f515b left of the bright slit, #334859 ->
	# #2a3d4b right of it, with a dark spire (tip ~ (445, 356)) rising in front
	var crown := grid([427, 430, 440, 451], [343, 360, 368, 376, 384],
		[["#3b4f5a", "#3e505a", "#344853", "#344853"],
		["#3f515b", "#3f505a", "#314755", "#314755"],
		["#3a4b55", "#384953", "#304654", "#304654"],
		["#33454f", "#32444f", "#2c3f4d", "#2c3f4d"],
		["#2f4250", "#2c3f4b", "#2a3d4b", "#2a3d4b"]])
	_tower("T4 crown", 427, 450, 330, 202, 6, crown, {"y_b": Y(384, 200)})
	_spire_px("T4 spire", 445.0, 355, 385, 4.5, 200.02, vstops([355, "#2f4452", 366, "#283c49", 376, "#253848", 384, "#253a4a"]))
	# T4b: lighter far strip right of the spire, u 451-461 (v 345-384): #364a57 -> #394f5c
	_tower("T4b", 450, 461, 320, 330, 6, vstops([345, "#364a57", 363, "#394f5c", 384, "#384e5a", 392, "#263947"]))
	# T5: u 460-482: #293c4a (v 355) -> #2e4451 (v 415) -> #304653 (v 465+)
	var t5 := vstops([350, "#293c4a", 365, "#2a3d4b", 385, "#2d404e", 405, "#2d4350", 435, "#2e4551",
		455, "#324651", 465, "#304653", 505, "#2f4653"])
	_tower("T5", 459.2, 484, 320, 280, 10, t5)


func _a_right_towers() -> void:
	# FR: far block behind the arch: left part #2d404b (v 364) -> #364754 (v 412),
	#     lighter right part u 583-600: #344755 (v 352-384) -> #2b3f4a (v 400) -> #344754 (v 440)
	var frl := vstops([358, "#2d404e", 370, "#2f4250", 388, "#304350", 400, "#334652", 412, "#364754", 425, "#2a3c46"])
	_tower("FR left", 548, 583.5, 330, 600, 8, frl)
	var frr := vstops([352, "#334654", 384, "#344755", 392, "#314450", 400, "#2b3f4a", 408, "#2c404b",
		416, "#314550", 432, "#324652", 440, "#344754", 448, "#334653", 456, "#2e4049"])
	_tower("FR right", 583.5, 601, 330, 600, 8, frr)
	# S1: dark spire tower u 563-582 (tip (572, 362)), #233744 body; its base widens to u 550 at v 422
	var s1 := vstops([380, "#233744", 404, "#243843", 420, "#22343e", 444, "#233742", 456, "#263842", 480, "#293a43", 505, "#253944"])
	_tower("S1", 564.2, 583.7, 383, 220, 10, s1)
	_spire_px("S1 spire", 572.5, 361, 384, 7.0, 222, vstops([361, "#2b3e4c", 370, "#263947", 376, "#233644", 384, "#233744"]))
	_tower("S1 base", 549, 583.7, 423, 222, 8, vstops([424, "#21343e", 440, "#22353e", 456, "#253743", 472, "#2a3942", 488, "#2b3b43", 505, "#253944"]))
	# S2: u 600-628 (continues behind the right building): #213441 (v 350) -> #283b47 (v 390) -> #2a3d4b
	var s2 := vstops([350, "#213441", 366, "#243844", 382, "#263a45", 398, "#293b48", 422, "#293d49", 438, "#2a3d4b", 455, "#2b3d49"])
	_tower("S2", 600.7, 645, 330, 250, 10, s2)


# =====================================================================================
# Area A lit slits (pale, hazy). Measured peaks: JPEG-softened, so painted a little brighter.
# =====================================================================================


func _a_slits() -> void:
	# T1 (d 260): two pairs at u 306.5-308.8 (pale, brighter downward)
	_slit(306.6, 430.0, 308.9, 436.8, 260, [430, "#526470", 437, "#536370"])
	_slit(306.6, 442.5, 308.8, 449.5, 260, [443, "#4e606c", 450, "#506674"])
	_slit(306.5, 475.1, 308.7, 483.0, 260, [475, "#5e6f77", 483, "#5e707a"])
	_slit(306.5, 487.8, 308.5, 495.9, 260, [488, "#65737c", 496, "#68727b"])
	# far turret (d 600): dim top light u 315.5-319 v 383-390 and slit u 318.5-320 v 397-404
	_slit(315.5, 383.1, 319.0, 390.0, 600, [383, "#475e6c", 390, "#475f6b"])
	_slit(318.5, 396.7, 320.1, 404.2, 600, [397, "#576870", 404, "#4d5f6b"])
	# T2 pair u 396-398
	_slit(396.0, 432.2, 398.0, 439.7, 260, [432, "#52636d", 440, "#54626b"])
	_slit(396.0, 443.7, 398.0, 449.7, 260, [444, "#596772", 450, "#586a76"])
	# bright slit on the T4 crown: two lights u 430.8-435.4 / 437-439.6 (mullion at 436), v 343-385,
	# cool and dim at the top (#455863), warm at the bottom (#918579); thin tail u 429.7-431.3 v 399-412
	var w1 := [343, "#3f515b", 350, "#465a64", 358, "#4e5f67", 364, "#5a686b", 370, "#6f7373", 376, "#7c776f", 382, "#8f8377", 385, "#7a7266"]
	_slit(430.8, 343, 435.4, 385, 200, w1)
	_slit(437.0, 345, 439.6, 384.5, 200, [345, "#415560", 352, "#4a5b65", 361, "#59646a", 370, "#6a7274", 379, "#7d7e79", 384, "#6f716c"])
	_slit(429.7, 399.5, 431.3, 412, 200, [399, "#7a7f7d", 405, "#77787a", 412, "#6c7579"])
	# T4 pair u 451.6-453.8
	_slit(451.6, 453.1, 453.8, 460.4, 200, [453, "#5d686e", 460, "#58626b"])
	_slit(451.9, 464.7, 453.7, 471.7, 200, [465, "#626669", 472, "#69737c"])
	# T5 pair u 466-468 (dim)
	_slit(465.9, 440.0, 467.8, 444.0, 280, [440, "#4b5f68", 444, "#485a64"])
	_slit(465.8, 446.1, 467.7, 450.8, 280, [446, "#43565d", 451, "#40545f"])
	# right arch: twin pale slits on top of the S1 base (u 554-557 / 560.5-563, v 413-424)
	_slit(554.1, 413.0, 557.0, 423.6, 222, [413, "#4e5a64", 419, "#5d666d", 424, "#67717b"])
	_slit(560.5, 414.0, 562.8, 423.5, 222, [414, "#4a5862", 418, "#556066", 423, "#59686d"])
	# S1 slits: two-row window u 557.8-560.3 v 440-452, u 557.6-559.7 v 487-493, u 565 column
	_slit(557.8, 440.6, 560.3, 445.4, 222, [441, "#62676a", 445, "#696b6a"])
	_slit(557.8, 447.0, 560.3, 451.9, 222, [447, "#656661", 452, "#5f6062"])
	_slit(557.6, 486.7, 559.7, 493.1, 222, [487, "#55584f", 493, "#616469"])
	_slit(557.4, 474.3, 560.3, 477.2, 222, [474, "#324049", 477, "#3a4851"])
	_slit(564.9, 464.3, 566.5, 471.8, 220, [464, "#5a5f63", 472, "#5d6266"])
	_slit(564.6, 474.4, 566.8, 477.7, 220, [474, "#52575b", 478, "#54595d"])
	# S2 slits u 623.3-625.6: v 384-391 (dim), 394.5-400.5 (#808082), 408-417 (warm #a39288)
	_slit(623.5, 384.2, 625.5, 390.8, 250, [384, "#646061", 391, "#626365"])
	_slit(623.3, 394.5, 625.6, 400.4, 250, [394, "#747476", 400, "#808082"])
	_slit(623.3, 408.0, 625.6, 417.0, 250, [408, "#8c8079", 417, "#a39288"])


# =====================================================================================
# Area B: the abyss seen through the left bridge arch (opening u 297-712, v 556-941).
# B towers stand at d 72-500 behind the bridge (d > 63.4); towers whose top is not visible
# end just below the bridge line of sight (top back edge at row HID, behind the deck).
# =====================================================================================


# =====================================================================================
# Area B: the abyss seen through the left bridge arch (opening u 297-712, v 556-941).
# B towers stand at d 72-500 behind the bridge (d > 63.4); towers whose top is not visible
# end just below the bridge line of sight (top back edge at row HID, behind the deck).
# =====================================================================================

const HID := 545.0      ## hidden top: back edge of the top face lands behind the bridge deck


## Depth extent that makes the side face toward the vanishing point span from the front edge
## u_front to the back edge u_back (both concept px) for a box at depth d.
static func side_depth(u_front: float, u_back: float, d: float) -> float:
	return d * ((u_front - 530.0) / (u_back - 530.0) - 1.0)


## Left group: B1 (dark, u 285-319) with its lit right face (u 319-331), its lower wider tier
## (u 306-331, top v 685) and the darker far tower at the left edge of the light gap (u 331-344).
func _b_left() -> void:
	var d1 := 150.0
	var b1 := vstops([600, "#2c414e", 625, "#2a3f4d", 650, "#283e4b", 690, "#2b3e4b", 725, "#283b47", 750, "#263a45",
		800, "#273b48", 850, "#283b47", 900, "#283e4b", 941, "#2a3e4b"])
	var b2 := vstops([576, "#39505e", 616, "#384f5d", 636, "#36505d", 676, "#384f5c", 690, "#394f5d"])
	_tower("B1", 280, 319.9, HID, d1, side_depth(319.9, 331, d1), b1, {"front_edges": true, "side": b2})
	# lower tier: front u 306-331 (#2b414e v 688 -> #2f4552), right face u 331-337
	var d2 := 130.0
	var b1l := vstops([688, "#2b414e", 708, "#2c424f", 748, "#2e4451", 788, "#2f4452", 828, "#314553", 870, "#2f4552", 941, "#2f4552"])
	var g2 := vstops([690, "#3a5360", 740, "#385060", 768, "#354b57", 800, "#304755", 840, "#314856", 870, "#324956"])
	_tower("B1 tier", 307, 331.3, 685, d2, side_depth(331.3, 338, d2), b1l, {"front_edges": true, "side": g2})
	# far tower at the light gap's left edge: #3d5865 (v 568) -> #36505f (v 640-664) -> #374e5c (v 760)
	_tower("Gf", 329, 344, HID, 500, 8, vstops([568, "#3d5865", 592, "#3a5462", 616, "#38505f", 640, "#36505f",
		664, "#36505f", 688, "#3a5360", 712, "#3a5360", 736, "#384f5d", 760, "#374e5c", 800, "#384f5d"]))


## Lower-left stepped towers with spires (v 795-941), nearest at d 120-128.
func _b_lower_left() -> void:
	# L2: u 304-338, top v 874, spire tip (321, 857): #2a3d4b -> #293f4c
	var l2 := vstops([874, "#2a3d4b", 905, "#2a3f4c", 941, "#293f4c"])
	_tower("L2", 304, 339.5, 874, 120, 5, l2)
	_spire_px("L2 spire", 321.5, 856, 875, 3.0, 121, l2)
	# L1: u 338-363, shoulders v 810.5, needle spire tip (350, 794): #2d4351 -> #304654
	var l1 := vstops([794, "#2d4351", 852, "#2e4452", 892, "#2e4451", 912, "#304654", 941, "#304654"])
	_tower("L1", 338.5, 363, 810.5, 125, 5, l1)
	_spire_px("L1 spire", 350.5, 793, 811, 3.5, 126, l1)
	# L1b: right shoulder u 363-376 from v 843 (small pinnacle u 369): #2f4653
	var l1b := vstops([838, "#2f4653", 877, "#2e4452", 909, "#2f4553", 941, "#2f4553"])
	_tower("L1b", 362, 376, 843, 128, 4, l1b)
	_spire_px("L1b pin", 369.5, 838, 843.5, 1.5, 128.5, l1b)
	# L3: u 376-394, top v 897: #314755 -> #304654
	_tower("L3", 376, 394.5, 897, 122, 4, vstops([897, "#314755", 913, "#304755", 927, "#2f4553", 941, "#304654"]))


## Middle towers u 367-604 (d 100-230); their lower parts dissolve into the light shaft.
func _b_middle() -> void:
	# M12: u 367-400 #364f5c -> #37515e (v 800) -> shaft #3d5663 (v 895)
	_tower("M12", 368, 402.5, HID, 230, 10, vstops([560, "#364f5c", 608, "#38515f", 656, "#344e5b", 680, "#354e5b",
		728, "#374e5d", 776, "#384f5d", 800, "#38525f", 840, "#3b5260", 860, "#3c5562", 895, "#3d5663", 941, "#3d5764"]))
	# M11a: u 400-425 (v 556-660) #304854 -> #374d5a
	_tower("M11a", 401.3, 427, HID, 200, 8, vstops([560, "#304854", 576, "#314856", 592, "#324958", 608, "#344b5a",
		624, "#354b59", 640, "#374d5a", 660, "#374c59", 700, "#374e5c"]))
	# M11low: u 400-412 from v 660: #334956 -> #384f5d (v 800) -> #3e5865
	_tower("M11low", 401.3, 413, 660, 160, 6, vstops([660, "#334956", 684, "#304653", 706, "#314856", 728, "#364c5a",
		750, "#374d5b", 772, "#344c5a", 800, "#384f5d", 840, "#3a515f", 880, "#3b5562", 900, "#3d5764", 941, "#3e5865"]))
	# M11b: u 412-425 from v 619.5: #2b414e -> #354c5a (v 800) -> #3d5764
	_tower("M11b", 412, 419.5, 619.5, 150, side_depth(419.5, 426, 150), vstops([620, "#2b414e", 644, "#2e4351", 688, "#2e4451", 710, "#304653",
		732, "#314856", 776, "#344b59", 800, "#354c5a", 835, "#3a515f", 865, "#3b5461", 895, "#3c5663", 941, "#3d5764"]), {"front_edges": true})
	# M10: lighter strip u 426-432: #2e4450 -> #374c58 (v 610) -> #344a58 -> #3d5764
	_tower("M10", 424, 434, HID, 180, 6, vstops([560, "#2e4450", 584, "#324853", 608, "#374c58", 632, "#374c59",
		656, "#344955", 704, "#334956", 752, "#344b59", 800, "#354c5a", 840, "#364d5b", 880, "#38505e", 920, "#3b5562", 941, "#3d5764"]))
	# M9a: u 433-449 (dark, carries the 2x3 lit window u 441-447 v 588-621): #283b49 -> #364c5a -> #405765
	_tower("M9a", 433.3, 449, HID, 160, 8, vstops([560, "#283b49", 584, "#2a3d4c", 608, "#2b3e4a", 632, "#293f4c",
		680, "#2a404d", 704, "#2c424f", 728, "#2e4551", 752, "#314754", 776, "#314754", 805, "#364d5a",
		835, "#384f5d", 865, "#3a515f", 895, "#3d5462", 925, "#3f5664", 941, "#405765"]))
	# M9s: lighter strip u 441-449 from v 637: #334956 -> #374d5b -> #3f5664
	_tower("M9s", 442.7, 449.6, 637, 159.5, 3.5, vstops([637, "#2f4552", 650, "#334956", 700, "#344a57", 750, "#364c58",
		800, "#374d5b", 835, "#39505e", 865, "#3a515f", 895, "#3c5361", 941, "#3f5664"]))
	# M9b: u 449-463: #293c4a -> #314754 (v 800) -> #3d5462
	_tower("M9b", 448, 464, HID, 165, 8, vstops([560, "#293c4a", 584, "#2b3e4c", 608, "#2c3f4d", 632, "#293f4c",
		656, "#293d49", 680, "#2b3d4a", 704, "#2c414f", 752, "#2e4451", 800, "#314754", 835, "#334a58",
		865, "#354c5a", 895, "#37515e", 925, "#3d5462", 941, "#3d5462"]))
	# M8: u 463-480: #2c424f -> #273b47 (v 610) -> #3b5260 (v 935)
	_tower("M8", 463, 480, HID, 160, 8, vstops([560, "#2c424f", 585, "#2d4350", 610, "#273b47", 635, "#293c4a",
		660, "#2b3f4c", 710, "#2d424f", 760, "#304653", 810, "#324855", 835, "#344957", 860, "#354d59",
		885, "#384f5c", 910, "#37515e", 941, "#3b5260"]))
	# M7: lighter strip u 480-489: #2b3f4a -> #334752 -> #374e5c
	_tower("M7", 479, 490, HID, 175, 6, vstops([560, "#2b3f4a", 585, "#2f434e", 610, "#314550", 635, "#334752",
		710, "#324854", 785, "#334954", 835, "#314754", 885, "#334a58", 941, "#374e5c"]))
	# M6: u 489-505 (dark): #233742 -> #324957
	_tower("M6", 489, 505, HID, 150, 8, vstops([560, "#233742", 610, "#243843", 660, "#263a45", 710, "#283c47",
		760, "#293d4a", 810, "#2a404d", 860, "#2d4350", 910, "#304653", 941, "#324957"]))
	# M5: u 505-531: #2b3f49 -> #2e424d (flat) -> #304654
	_tower("M5", 504, 531, HID, 170, 8, vstops([560, "#2b3f49", 600, "#2c404b", 640, "#2e424d", 735, "#2f4450",
		810, "#2f4552", 860, "#304653", 910, "#2f4552", 941, "#304654"]))
	# M4: u 531-553 above N1: #223440 -> #243843
	_tower("M4", 530, 553, HID, 180, 8, vstops([560, "#223440", 600, "#233642", 640, "#243843", 700, "#243743", 760, "#243743"]))
	# N1: near dark tower in front of the viaduct pier, stepped top: u 518-534 at v 732, u 534-553 at v 702.5
	_tower("N1a", 518.5, 534.1, 732, 96, 6, vstops([732, "#21333f", 761, "#1f323d", 811, "#213540", 861, "#233742", 911, "#253946", 941, "#273b46"]))
	_tower("N1b", 534.1, 553, 702.5, 96, 6, vstops([703, "#1f313b", 756, "#20323c", 806, "#233440", 856, "#243843", 906, "#263a45", 941, "#253944"]))
	# M3: u 553-571 (v 556-695), windows u 557-561: #253944 -> #293d48
	_tower("M3", 553, 572, HID, 170, 8, vstops([560, "#253944", 592, "#263a44", 624, "#273b46", 672, "#293d48", 700, "#293d48"]))
	# N2a: u 553-563 from v 696: dark then #2b3d47
	_tower("N2a", 553.8, 563, 696, 116, 5, vstops([696, "#21333d", 712, "#22343e", 731, "#293b45", 756, "#2b3d47", 806, "#2d3e48", 941, "#2d3f49"]))
	# N2c: u 563-585 from v 703.5 (dark #21333d), N2b: lighter u 565-576 from v 760
	_tower("N2c", 563, 585, 703.5, 118, 5, vstops([704, "#22343d", 758, "#21333d", 812, "#22333d", 862, "#22343e", 912, "#23353f", 941, "#243640"]))
	_tower("N2b", 565, 576.8, 760, 104, 4, vstops([760, "#2a3c46", 812, "#2c3e48", 887, "#2c3e48", 941, "#2c3e48"]))
	# M2: dark u 571-586: #20313a
	_tower("M2", 572, 587, HID, 130, 8, vstops([560, "#20313a", 600, "#1f3038", 640, "#21323a", 700, "#23343c", 760, "#23343c"]))
	# M1: u 586-597 #273840 -> #2b3c44, dark seam u 597-600
	_tower("M1", 585.5, 598, HID, 120, 6, vstops([560, "#273840", 604, "#293841", 648, "#2b3d44", 692, "#2b3c44", 758, "#2b3c44"]))
	_tower("M1 line", 589.3, 590.8, HID, 119.5, 0.5, vstops([560, "#21323a", 600, "#203139", 650, "#24353d", 700, "#283941", 760, "#283941"]), {"front_edges": true})
	_box("M1 seam", X(590, 125), X(600.5, 125), BOTTOM, Y(HID, 129), 125, 129, {"front": vstops([560, "#1e2e36", 600, "#1d2e36", 640, "#22333b", 700, "#293a42", 760, "#2a3b43"])})
	# N2e: lighter u 583-595 from v 762 (#293a42)
	_tower("N2e", 584.3, 596.5, 762, 100, 4, vstops([762, "#293a42", 812, "#293a43", 862, "#283a43", 912, "#273842", 941, "#273943"]))


## Right group (darkest, nearest, d 72-80): R1 with its lit left edge, R1 lower tier, an
## art-deco fin (front u 656-659, lit left face u 641-656) and R5 with its lit left face.
func _b_right() -> void:
	var d := 80.0
	var r1 := vstops([560, "#18262e", 610, "#18272e", 660, "#192730", 685, "#1a2831", 735, "#1a2932", 762, "#192a32",
		790, "#1a2b33", 815, "#1b2c34", 865, "#1c2d35", 915, "#1c2d36", 941, "#1b2c36"])
	var hl := vstops([560, "#2a3842", 582, "#2c3a44", 604, "#2d3b45", 626, "#2b3c44", 692, "#2a3b43", 758, "#2a3b43"])
	_tower("R1", 604.9, 642, HID, d, side_depth(604.9, 600, d), r1, {"front_edges": true, "side": hl})
	# lighter recessed panel at the top of R1's window column (u 629-637.5, down to v 597) and the
	# dark notch beside it (u 637.5-641, fading out by v 640)
	_tower("R1 panel", 629, 637.5, HID, d - 0.4, 0.4, vstops([556, "#25343b", 585, "#27363d", 592, "#24333a", 600, "#213037",
		612, "#213139", 640, "#1f3138", 648, "#22303a", 652, "#1b2931"]), {"front_edges": true, "y_b": Y(652.5, d - 0.4)})
	_tower("R1 notch", 637.5, 641, HID, d - 0.4, 0.4, vstops([556, "#202f36", 590, "#1d2c33", 598, "#14232a", 620, "#16232b",
		645, "#13242c", 652, "#19272e"]), {"front_edges": true, "y_b": Y(653, d - 0.4)})
	# R1's lower tier only widens it to the left (u 595-604, top v 762, chamfered corner)
	_tower("R1 low", 595.5, 605.5, 762, d - 0.3, 3, vstops([762, "#1a2b33", 815, "#1b2c34", 865, "#1c2d35", 915, "#1c2d36", 941, "#1b2c36"]))
	var df := 74.0
	var fin := vstops([560, "#1b2a31", 700, "#1c2c32", 800, "#1e2d34", 900, "#1e2e36", 941, "#1e2e36"])
	var r2 := vstops([560, "#26353c", 585, "#24333a", 635, "#25343b", 685, "#24333a", 760, "#26353c", 860, "#27363d", 910, "#23343c", 941, "#25333c"])
	_tower("fin", 656, 662.5, HID, df, side_depth(656, 642, df), fin, {"front_edges": true, "side": r2})
	var d_web: float = df + side_depth(656, 642, df)
	_box("fin web", X(641, d), X(662.5, df), BOTTOM, Y(HID, d_web + 2.3), d_web, d_web + 2.3, {"front": fin})
	var d5 := 72.0
	var r5 := vstops([570, "#17242b", 595, "#18272e", 645, "#1a272f", 695, "#18262e", 745, "#19282f", 845, "#19282f", 895, "#1a2930", 941, "#1b2931"])
	var r4 := vstops([570, "#24333a", 645, "#25343b", 720, "#25343b", 795, "#25343b", 845, "#26353d", 895, "#25343b", 941, "#25333c"])
	_tower("R5", 671, 692, HID, d5, side_depth(671, 659, d5), r5, {"front_edges": true, "side": r4})
	# R6: tower right behind the bridge's right pier; only its lit left face shows (u 692-713,
	# #1e2e34 at the arch top -> #253238 -> #28353c)
	var d6 := 70.0
	var r6 := vstops([600, "#1e2e34", 625, "#212f36", 650, "#253238", 700, "#263439", 750, "#27343a", 875, "#26333a", 925, "#26343b", 941, "#28353c"])
	_tower("R6", 716, 530.0 + 1000.0 * (Plan.X_CANYON_E - 0.25) / d6, HID, d6, side_depth(716, 692, d6), r5, {"front_edges": true, "side": r6})


## Area B window slits, measured from the concept (centroid, effective width/height after the
## JPEG blur, peak colors; two-row windows are split at their mullion). Warm on the near right
## towers, pale and hazy further away.
func _b_slits() -> void:
	# B1 lower tier (d 130): u 316-318.5, two two-row windows
	_slit(316.1, 713.3, 318.5, 717.7, 130, [713, "#4f5965", 718, "#4d515c"])
	_slit(316.2, 719.4, 318.4, 723.1, 130, [719, "#4c4f58", 723, "#5c6165"])
	_slit(316.1, 728.2, 318.4, 731.2, 130, [728, "#57666d", 731, "#5a6569"])
	_slit(316.1, 733.3, 318.4, 737.4, 130, [733, "#5e6367", 737, "#556565"])
	_slit(316.2, 808.3, 318.8, 814.1, 130, [808, "#555d68", 814, "#565c68"])
	_slit(316.4, 815.9, 318.7, 819.3, 130, [816, "#5d646a", 819, "#5a6169"])
	_slit(316.4, 826.2, 318.6, 829.1, 130, [826, "#546167", 829, "#5a636a"])
	_slit(316.4, 831.3, 318.6, 835.8, 130, [831, "#5b6066", 836, "#646c6e"])
	# B1 lit right face (d 150): dim slits u 329-331 v 658-678
	_slit(329.1, 658.5, 331.4, 663.9, 150, [658, "#4c5c6b", 664, "#50606f"])
	_slit(329.2, 668.1, 331.2, 671.1, 150, [668, "#4b5b6a", 671, "#4b5b6a"])
	_slit(329.0, 673.4, 331.0, 677.9, 150, [673, "#405664", 678, "#445a68"])
	# B1 tier right face (d 128): u 331.4-333 v 776-786
	_slit(331.4, 776.3, 333.0, 779.2, 128, [776, "#5c6d77", 779, "#64727b"])
	_slit(331.4, 781.3, 333.0, 786.1, 128, [781, "#5c6b72", 786, "#68767f"])
	# L2 (d 120): u 321.4-323.6
	_slit(321.4, 900.1, 323.6, 906.9, 120, [900, "#495a62", 907, "#505d66"])
	_slit(321.5, 908.9, 323.5, 911.9, 120, [909, "#49535d", 912, "#4f5c65"])
	_slit(321.3, 921.2, 323.8, 930.7, 120, [921, "#46525e", 931, "#4a5863"])
	# L1 (d 125): u 349-351.8 and u 359.5-362.8
	_slit(348.8, 836.3, 351.4, 843.3, 125, [836, "#46535b", 843, "#4a5358"])
	_slit(349.5, 849.6, 351.8, 853.0, 125, [850, "#48515a", 853, "#54575c"])
	_slit(349.5, 855.6, 351.8, 859.9, 125, [856, "#5d6162", 860, "#505a5c"])
	_slit(359.1, 884.3, 362.7, 891.7, 125, [884, "#4d5c63", 892, "#4c5b62"])
	_slit(360.2, 896.9, 362.9, 903.9, 125, [897, "#4d565b", 904, "#505e67"])
	_slit(359.6, 908.8, 362.7, 917.5, 125, [909, "#576268", 918, "#5c656a"])
	# M12 (d 230): u 383-385 (dim, v 585-596), u 388-390, u 397.4-399.2
	_slit(383.1, 585.0, 385.1, 596.0, 230, [585, "#475a68", 596, "#4c626f"])
	_slit(388.0, 708.3, 390.1, 714.7, 230, [708, "#515f6a", 715, "#515e67"])
	_slit(388.1, 718.7, 390.1, 724.8, 230, [719, "#596a74", 725, "#54656f"])
	_slit(397.4, 797.7, 399.3, 804.5, 230, [798, "#4e626d", 805, "#546169"])
	_slit(397.4, 810.0, 399.1, 815.3, 230, [810, "#5d6a72", 815, "#626f78"])
	# M11a (d 200): u 402.6-404.3 (three), u 414-416.2 (three)
	_slit(402.6, 632.1, 404.2, 636.4, 200, [632, "#637782", 636, "#4e606a"])
	_slit(402.7, 644.0, 404.3, 648.1, 200, [644, "#546670", 648, "#63757f"])
	_slit(402.7, 652.0, 404.3, 657.6, 200, [652, "#697a84", 658, "#647785"])
	_slit(413.9, 597.6, 416.0, 600.8, 200, [598, "#42525f", 601, "#435360"])
	_slit(414.5, 602.2, 416.2, 606.1, 200, [602, "#445461", 606, "#4a5a67"])
	_slit(414.6, 609.3, 416.2, 614.8, 200, [609, "#5c6874", 615, "#5b6974"])
	# M11low (d 160): u 410-412
	_slit(409.9, 724.4, 411.8, 729.8, 160, [724, "#465a63", 730, "#4d616a"])
	_slit(410.3, 734.2, 412.1, 739.7, 160, [734, "#4b5f68", 740, "#485c67"])
	# M10 (d 180): small light u 428-431.6 v 643-648
	_slit(428.2, 643.1, 431.6, 648.0, 180, [643, "#3e505e", 648, "#485963"])
	# M9a (d 160): 2x3 window, panes u 441.3-442.9 | 443.9-445.8 (right pane ~10% dimmer),
	# rows v 589-596.5, 600-607.5, 611.5-619.5
	for r in [[589, 596.5, "#8a877e", "#7c766a"], [600, 607.5, "#79766f", "#6e6a62"], [611.5, 619.5, "#9a958b", "#8a8276"]]:
		_slit(441.7, r[0], 442.9, r[1], 160, [r[0], r[2], r[1], r[2]])
		_slit(444.1, r[0], 445.6, r[1], 160, [r[0], r[3], r[1], r[3]])
	# M9b (d 165): u 459.5-462.5, three + two
	_slit(459.4, 655.7, 462.5, 664.0, 165, [656, "#5b6268", 664, "#5c676b"])
	_slit(459.7, 669.5, 462.4, 673.1, 165, [670, "#5b6161", 673, "#6a6e6d"])
	_slit(459.7, 675.2, 462.4, 681.1, 165, [675, "#666465", 681, "#727272"])
	_slit(459.7, 686.0, 462.3, 693.2, 165, [686, "#848589", 693, "#9b9a95"])
	_slit(459.6, 757.7, 462.6, 763.9, 165, [758, "#576163", 764, "#5e696f"])
	_slit(459.7, 768.4, 462.2, 775.7, 165, [768, "#616767", 776, "#646f75"])
	# M8 (d 160): u 475.4-477.9, four
	_slit(475.5, 835.1, 477.9, 842.9, 160, [835, "#4d5e68", 843, "#505e69"])
	_slit(475.7, 847.1, 477.7, 854.9, 160, [847, "#536269", 855, "#54626b"])
	_slit(475.3, 870.1, 478.0, 877.9, 160, [870, "#505c6c", 878, "#51646b"])
	_slit(475.4, 883.1, 477.8, 891.2, 160, [883, "#57646d", 891, "#54626b"])
	# N1 (d 96, in front of the viaduct pier): u 542-545.5 (two two-row windows), u 546-549.5 (dim + two)
	_slit(542.1, 801.5, 545.5, 807.2, 96, [802, "#62615d", 807, "#64635e"])
	_slit(542.1, 808.9, 545.5, 812.6, 96, [809, "#5c5d58", 813, "#4c5051"])
	_slit(542.4, 817.9, 545.3, 822.2, 96, [818, "#74736e", 822, "#736f66"])
	_slit(542.4, 824.3, 545.3, 829.6, 96, [824, "#90897f", 830, "#95958d"])
	_slit(546.0, 873.4, 549.7, 882.4, 96, [873, "#3b454e", 882, "#464a55"])
	_slit(546.8, 896.4, 549.3, 904.9, 96, [896, "#706b72", 905, "#7b797e"])
	_slit(546.9, 911.0, 549.4, 920.0, 96, [911, "#777b7a", 920, "#7a7d82"])
	# M3 (d 170): u 558-560.3, five two-row windows
	_slit(558.0, 570.0, 560.2, 574.0, 170, [570, "#4f575a", 574, "#4b4f50"])
	_slit(558.0, 575.8, 560.2, 579.2, 170, [576, "#5e605d", 579, "#5c6262"])
	_slit(558.0, 584.6, 560.3, 588.9, 170, [585, "#485052", 589, "#515554"])
	_slit(558.0, 590.0, 560.3, 595.2, 170, [590, "#565855", 595, "#5d5d5d"])
	_slit(558.0, 609.4, 560.3, 613.1, 170, [609, "#555452", 613, "#625e5b"])
	_slit(558.0, 614.0, 560.3, 620.0, 170, [614, "#656160", 620, "#65666a"])
	_slit(557.9, 636.2, 560.3, 641.3, 170, [636, "#5a5f5b", 641, "#6a6965"])
	_slit(557.9, 643.2, 560.3, 648.5, 170, [643, "#716e69", 648, "#6c6865"])
	_slit(557.9, 654.3, 560.3, 663.1, 170, [654, "#6a6b6d", 663, "#666a69"])
	# R1 lower part (d 80): u 622.4-624.7, four two-row windows (pale)
	_slit(622.3, 850.2, 624.7, 857.0, 80, [850, "#58585a", 857, "#61605c"])
	_slit(622.3, 858.5, 624.7, 863.8, 80, [858, "#6d6a61", 864, "#787468"])
	_slit(622.4, 869.1, 624.8, 874.1, 80, [869, "#5c5d61", 874, "#625e5d"])
	_slit(622.4, 876.6, 624.8, 882.3, 80, [877, "#6d6966", 882, "#6c6d6f"])
	_slit(622.5, 899.9, 624.7, 906.6, 80, [900, "#767674", 907, "#6c6c64"])
	_slit(622.5, 908.1, 624.7, 913.6, 80, [908, "#7f7870", 914, "#67686a"])
	_slit(622.6, 920.2, 624.7, 925.2, 80, [920, "#5f615e", 925, "#63645e"])
	_slit(622.6, 927.0, 624.7, 933.2, 80, [927, "#837a73", 933, "#857e78"])
	# R1 (d 79.5, in front of its top panel): u 633.5-636.9, four two-row windows (warm)
	_slit(633.5, 618.7, 636.0, 627.5, 79.5, [619, "#988c80", 628, "#9e9180"])
	_slit(633.7, 630.2, 636.2, 638.6, 79.5, [630, "#9e9282", 639, "#9e8f7c"])
	_slit(634.3, 651.5, 636.4, 659.9, 79.5, [652, "#99948e", 660, "#a89587"])
	_slit(634.3, 662.4, 636.4, 671.4, 79.5, [662, "#ab998b", 671, "#a18f81"])
	_slit(634.5, 717.1, 636.8, 725.4, 79.5, [717, "#898383", 725, "#877a6a"])
	_slit(634.5, 728.0, 636.8, 737.4, 79.5, [728, "#8e7e6f", 737, "#928179"])
	_slit(634.6, 747.9, 636.9, 755.7, 79.5, [748, "#89857c", 756, "#9b8b7e"])
	_slit(634.6, 758.3, 636.9, 766.8, 79.5, [758, "#998b7e", 767, "#968476"])


# =====================================================================================
# FIT: colour refinement per face key, least-squares fitted to the concept pixels where each
# face is visible (tools: ID pass with --chasm-ids). Empty = authored paints only.
# =====================================================================================


# =====================================================================================
# NEW TOWERS (scene 1 never showed them)
#
# Painted by world height and face, not by screen pixel:
#   TONES   the measured towers' own base colors before fog, near .. far (R1 #18262e unfogs to
#           #121d25, N1 to #192b36, T4 to #1e2e3d, B1 to #253947, T2 to #2e4452); a tower takes
#           the tone of its distance layer, the shared fog adds the rest for every camera
#   lit     the wall toward the canyon is LIT lighter (R1 #18262e -> #2a3b43, B1 #2a3f4d -> #384f5d)
#   south walls and tops carry the base tone, north and away walls the darker tone (AWAY)
#   every tone drifts to DEEP far below (M9a's base goes #223342 -> #344957 from y -15 to -55)
# =====================================================================================

const TONES := ["#14212a", "#1a2b37", "#203341", "#273b49", "#2d4351"]
const LIT := Color(0.066, 0.074, 0.074)
const DEEP := Color("#3a5462")
const DRIFT_Y0 := 25.0          ## the drift to DEEP starts below this height ...
const DRIFT_Y1 := -125.0        ## ... and is complete (DRIFT_K) here
const DRIFT_K := 0.85
## base colors of lit slits before fog (the measured ones: pale and hazy far away, warm near)
const SLIT_COLS := ["#5f6c74", "#6d777c", "#59676f", "#7c7f7c", "#8a877e", "#978b7c"]

var _rng := RandomNumberGenerator.new()


func _ncol(tone: Color, n: Vector3, lit: Vector3, y: float) -> Color:
	if _mark:
		return Color(1.0, 0.0, 1.0, 0.0)
	var c: Color = tone
	if n.y > 0.5 or n.z > 0.5:
		pass                                   # tops and south walls: the base tone
	elif n.dot(lit) > 0.6:
		c = Color(tone.r + LIT.r, tone.g + LIT.g, tone.b + LIT.b)
	else:
		c = _dim(tone, AWAY)
	c = c.lerp(DEEP, clampf((DRIFT_Y0 - y) / (DRIFT_Y0 - DRIFT_Y1), 0.0, 1.0) * DRIFT_K)
	c.a = 1.0
	return c


## Closed box around (cx, cz) with the horizontal axis ax (half width hw along it, half depth hd
## across it), y0 .. y1.
func _nbox(cx: float, cz: float, ax: Vector3, hw: float, hd: float, y0: float, y1: float, tone: Color, lit: Vector3) -> void:
	var az := Vector3(-ax.z, 0.0, ax.x)
	var o := Vector3(cx, 0.0, cz)
	var k := [o - ax * hw - az * hd, o + ax * hw - az * hd, o + ax * hw + az * hd, o - ax * hw + az * hd]
	var ys: Array = [y0]
	for yb in [DRIFT_Y1, DRIFT_Y0]:
		if yb > y0 + 0.5 and yb < y1 - 0.5:
			ys.append(yb)
	ys.append(y1)
	for i in 4:
		var p: Vector3 = k[i]
		var q: Vector3 = k[(i + 1) % 4]
		var n: Vector3 = (q - p).cross(Vector3.UP).normalized()
		if n.dot((p + q) * 0.5 - o) < 0.0:
			n = -n
		for j in ys.size() - 1:
			var ca: Color = _ncol(tone, n, lit, ys[j])
			var cb: Color = _ncol(tone, n, lit, ys[j + 1])
			var a0 := Vector3(p.x, ys[j], p.z)
			var b0 := Vector3(q.x, ys[j], q.z)
			var b1 := Vector3(q.x, ys[j + 1], q.z)
			var a1 := Vector3(p.x, ys[j + 1], p.z)
			_tri3(a0, b0, b1, ca, ca, cb, n, 0.35)
			_tri3(a0, b1, a1, ca, cb, cb, n, 0.35)
	var up := Vector3(0, y1, 0)
	var dn := Vector3(0, y0, 0)
	var ct: Color = _ncol(tone, Vector3.UP, lit, y1)
	var cb2: Color = _ncol(tone, Vector3.DOWN, lit, y0)
	_flat(k[0] + up, k[1] + up, k[2] + up, k[3] + up, Vector3.UP, ct, ct.a)
	_flat(k[3] + dn, k[2] + dn, k[1] + dn, k[0] + dn, Vector3.DOWN, cb2, cb2.a)


## A new tower in the canyon's language: shaft (w along ax, dp across) from the deep fog, a
## projecting bay on each of its four walls (one tone lighter, running a little higher than the
## shaft), 0-2 setback crowns, a spire, and a few lit slit pairs on every wall.
## o: "ax" Vector3 (default east), "steps" 0..2, "spire" height (m), "y0", "lit" direction,
##    "wins" slit pairs per wall, "bay" false = none.
func _ntower(x: float, d: float, w: float, dp: float, y_top: float, ti: int, o: Dictionary = {}) -> void:
	var ax: Vector3 = o.get("ax", Vector3(1, 0, 0))
	var az := Vector3(-ax.z, 0.0, ax.x)
	var lit: Vector3 = o.get("lit", Vector3(1, 0, 0) if x < 0.0 else Vector3(-1, 0, 0))
	var tone := Color(String(TONES[ti]))
	var tone2 := Color(String(TONES[mini(ti + 1, TONES.size() - 1)]))
	var steps: int = o.get("steps", 1)
	var spire: float = o.get("spire", 0.0)
	var y0: float = o.get("y0", BOTTOM)
	var m: float = minf(w, dp)
	var h1: float = clampf(m * 0.7, 4.0, 14.0) if steps >= 1 else 0.0
	var h2: float = h1 * 0.75 if steps >= 2 else 0.0
	var y_sh: float = y_top - spire - h1 - h2
	var cz: float = -d
	_new.append([x, d, 0.5 * sqrt(w * w + dp * dp)])
	_nbox(x, cz, ax, w * 0.5, dp * 0.5, y0, y_sh, tone, lit)
	if o.get("bay", true):
		var y_bay: float = y_sh + (h1 * 0.45 if steps >= 1 else 2.2)
		_nbox(x, cz, ax, w * 0.18, dp * 0.5 + 0.7, y0, y_bay, tone2, lit)
		_nbox(x, cz, ax, w * 0.5 + 0.7, dp * 0.18, y0, y_bay, tone2, lit)
	var top_f: float = 0.5
	if steps >= 1:
		_nbox(x, cz, ax, w * 0.37, dp * 0.37, y_sh, y_sh + h1, tone, lit)
		top_f = 0.37
	if steps >= 2:
		_nbox(x, cz, ax, w * 0.24, dp * 0.24, y_sh + h1, y_sh + h1 + h2, tone, lit)
		top_f = 0.24
	if spire > 0.0:
		var hs: float = m * top_f * 0.62
		var yb: float = y_top - spire
		var o3 := Vector3(x, yb, cz)
		var base := [o3 - ax * hs - az * hs, o3 + ax * hs - az * hs, o3 + ax * hs + az * hs, o3 - ax * hs + az * hs]
		var apex := Vector3(x, y_top, cz)
		for i in 4:
			var p: Vector3 = base[i]
			var q: Vector3 = base[(i + 1) % 4]
			var nh: Vector3 = (q - p).cross(Vector3.UP).normalized()
			if nh.dot((p + q) * 0.5 - o3) < 0.0:
				nh = -nh
			var n: Vector3 = (nh * spire + Vector3.UP * hs).normalized()
			var c: Color = _ncol(tone, nh, lit, yb)
			_tri3(p, q, apex, c, c, c, n, 0.35)
		var cdn: Color = _ncol(tone, Vector3.DOWN, lit, yb)
		_flat(base[3], base[2], base[1], base[0], Vector3.DOWN, cdn, cdn.a)
	# lit slits: pairs of small panes between the bay and the corner of each wall
	var nw: int = o.get("wins", 3)
	var ctr := Vector3(x, 0.0, cz)
	for fi in 4:
		var fn: Vector3 = [az, ax, -az, -ax][fi]
		var tang: Vector3 = ax if fi % 2 == 0 else az
		var half: float = dp * 0.5 if fi % 2 == 0 else w * 0.5
		var span: float = w * 0.5 if fi % 2 == 0 else dp * 0.5
		var off: float = span * 0.68 * (1.0 if _rng.randf() < 0.5 else -1.0)
		var y_a: float = maxf(y_sh - 80.0, y0 + 6.0)
		for g in nw:
			var yw: float = lerpf(y_a, y_sh - 7.0, _rng.randf())
			var hexc: String = SLIT_COLS[_rng.randi() % SLIT_COLS.size()]
			if _rng.randf() < 0.3:
				off = -off
			var cw := Color(hexc)
			if _mark:
				cw = Color(1.0, 0.0, 1.0, 0.0)
			else:
				cw.a = 1.0
			var col := func(_p: Vector3) -> Color: return cw
			var pc: Vector3 = ctr + fn * (half + SLIT_OUT) + tang * off
			for r in 2:
				var yl: float = yw + r * 2.15
				_pane(pc - tang * 0.36 + Vector3(0, yl, 0), pc + tang * 0.36 + Vector3(0, yl, 0),
					pc + tang * 0.36 + Vector3(0, yl + 1.7, 0), pc - tang * 0.36 + Vector3(0, yl + 1.7, 0), fn, col, 1)


func _free(x: float, d: float, r: float, gap: float = 5.0) -> bool:
	for c in _new:
		if Vector2(x - float(c[0]), d - float(c[1])).length() < r + float(c[2]) + gap:
			return false
	return true


## metres beyond the viaduct's far (north-west) face; negative = on the scene 1 camera's side
func _beyond_viaduct(x: float, d: float) -> float:
	var f: Dictionary = Via.frame()
	return (Vector3(x, 0.0, -d) - (f["o"] as Vector3)).dot(f["e"]) - Via.W_WALL


func _tone_at(x: float, d: float) -> int:
	var r: float = Vector2(x, d - 40.0).length()
	return 1 if r < 105.0 else (2 if r < 165.0 else (3 if r < 215.0 else 4))


## The two towers the viaduct runs into (its ends would otherwise hang in the air): one in the
## south-west, one in the north-east, standing square to the viaduct around its last pier.
func _viaduct_ends() -> void:
	_rng.seed = 77
	var f: Dictionary = Via.frame()
	var sr := Vector2(-279.6, 307.3)
	if b.registry.has("anchors") and b.registry["anchors"].has("viaduct_s_range"):
		sr = b.registry["anchors"]["viaduct_s_range"]
	var dirv: Vector3 = f["dir"]
	for end in 2:
		var s: float = sr.x - 9.0 if end == 0 else sr.y + 9.0
		var p: Vector3 = Via.fpos(f, s, 0.0, Via.W_WALL * 0.5)
		_ntower(p.x, -p.z, 30.0, 27.0, 112.0 if end == 0 else 126.0, 3, {"ax": dirv, "steps": 2, "spire": 16.0,
			"lit": dirv if end == 0 else -dirv, "wins": 4})


## West and north-west of the viaduct, out to D_FAR: hidden from the scene 1 camera behind the
## left building (every corner left of concept u 255) or behind the camera.
func _field_west() -> void:
	_rng.seed = 4101
	var made := 0
	for t in 6000:
		if made >= 54:
			break
		var x: float = _rng.randf_range(-250.0, -28.0)
		var d: float = _rng.randf_range(-80.0, 250.0)
		var w: float = _rng.randf_range(11.0, 24.0)
		var dp: float = _rng.randf_range(11.0, 22.0)
		var r: float = 0.5 * sqrt(w * w + dp * dp) + 1.0
		if Vector2(x, d).length() + r > Plan.D_FAR - 6.0:
			continue
		if _beyond_viaduct(x, d) < r + 7.0:
			continue
		var df: float = d + dp * 0.5 + 1.0
		if df > 0.0 and x + w * 0.5 + 1.5 > -0.275 * df:
			continue
		if not _free(x, d, r):
			continue
		var ti: int = _tone_at(x, d)
		var tall: float = _rng.randf_range(52.0, 150.0)
		_ntower(x, d, w, dp, tall, ti, {"steps": _rng.randi_range(0, 2), "spire": (_rng.randf_range(8.0, 20.0) if _rng.randf() < 0.45 else 0.0),
			"lit": Vector3(1, 0, 0), "wins": 3})
		made += 1


## North-east beyond the viaduct (the street's territory ends at the viaduct): hidden from the
## scene 1 camera behind the right building (every corner right of concept u 720).
func _field_east() -> void:
	_rng.seed = 5202
	var made := 0
	for t in 20000:
		if made >= 14:
			break
		var x: float = _rng.randf_range(26.0, 200.0)
		var d: float = _rng.randf_range(130.0, 250.0)
		var w: float = _rng.randf_range(10.0, 19.0)
		var dp: float = _rng.randf_range(10.0, 17.0)
		var r: float = 0.5 * sqrt(w * w + dp * dp) + 1.0
		if Vector2(x, d).length() + r > Plan.D_FAR - 6.0:
			continue
		if _beyond_viaduct(x, d) < r + 6.0:
			continue
		if x - w * 0.5 - 1.5 < 0.19 * (d + dp * 0.5 + 1.0):
			continue
		if Vector2(x - 70.0, d - 170.0).length() < r + 15.0:      # the inspection view high_sw stands here
			continue
		if not _free(x, d, r, 3.0):
			continue
		_ntower(x, d, w, dp, _rng.randf_range(58.0, 140.0), _tone_at(x, d), {"steps": _rng.randi_range(0, 2),
			"spire": (_rng.randf_range(8.0, 20.0) if _rng.randf() < 0.45 else 0.0), "lit": Vector3(-1, 0, 0), "wins": 3})
		made += 1


## The canyon goes on behind the scene 1 camera: towers standing in it, south of the camera.
func _field_south() -> void:
	_rng.seed = 6303
	var made := 0
	for t in 6000:
		if made >= 16:
			break
		var w: float = _rng.randf_range(8.0, 13.0)
		var dp: float = _rng.randf_range(8.0, 16.0)
		var x: float = _rng.randf_range(Plan.X_CANYON_W + 1.6 + w * 0.5, Plan.X_CANYON_E - 1.6 - w * 0.5)
		var d: float = _rng.randf_range(-246.0, -14.0 - dp * 0.5)
		var r: float = 0.5 * sqrt(w * w + dp * dp) + 1.0
		if Vector2(x, d).length() + r > Plan.D_FAR - 6.0 or not _free(x, d, r):
			continue
		var ti: int = 1 if d > -70.0 else (2 if d > -130.0 else (3 if d > -190.0 else 4))
		_ntower(x, d, w, dp, _rng.randf_range(34.0, 128.0), ti, {"steps": _rng.randi_range(0, 2),
			"spire": (_rng.randf_range(6.0, 16.0) if _rng.randf() < 0.45 else 0.0), "wins": 3})
		made += 1


## Low towers deep in the canyon, under the scene 1 frame: between the camera and the left bridge
## and between the bridge and the viaduct. Each top lies below the ray through the frame's
## bottom edge (y < 5.2 - 0.501 d, with 4 m to spare), so no camera on the rail ever sees them;
## they are there for a look down from the bridge or from above.
func _field_deep() -> void:
	_rng.seed = 7404
	var made := 0
	for t in 20000:
		if made >= 13:
			break
		var w: float = _rng.randf_range(5.0, 8.5)
		var dp: float = _rng.randf_range(5.0, 9.0)
		var x: float = _rng.randf_range(-12.6 + w * 0.5, 12.6 - w * 0.5)
		var d: float = _rng.randf_range(8.0, 90.0)
		var r: float = 0.5 * sqrt(w * w + dp * dp) + 1.0
		if d + dp * 0.5 > 53.0 and d - dp * 0.5 < 67.0:           # the left bridge and what hangs under it
			continue
		if d > 60.0 and x + w * 0.5 > 3.0:                        # the measured R towers stand there
			continue
		if absf(x) - w * 0.5 < 4.5 and d + dp * 0.5 > 30.0 and d < 57.0:   # the inspection view canyon_up looks up from here
			continue
		if not _free(x, d, r, 2.5):
			continue
		var y_top: float = EYE - 0.501 * (d + dp * 0.5 + 1.0) - 4.0 - _rng.randf_range(0.0, 22.0)
		_ntower(x, d, w, dp, y_top, 1, {"steps": _rng.randi_range(0, 1), "spire": (_rng.randf_range(4.0, 9.0) if _rng.randf() < 0.5 else 0.0), "wins": 2})
		made += 1


# =====================================================================================
# FIT: colour refinement per face key, least-squares fitted to the concept pixels where each
# face is visible (tools: ID pass with --chasm-ids). Empty = authored paints only.
# =====================================================================================

const FIT := {
	"B1 tier:front": [308.0, 11.000, 3, 686.0, 15.500, 13, "2b414e2b414f2c43502c414e2c424f2b42502d414e2d424f2b42502e424f2e42502c42512e43502e43502d43522f45512e44512e44522f45522f44513043522f45522f45523044523045533045533046542f44523046543047552f44522f45532f46542f44512f45522f46532f45523046532f4652"],
	"B1 tier:side": [332.0, 4.000, 2, 686.0, 15.500, 13, "3a515f3c53613b52603c536139505e3a515f374e5c384f5d374f5c374e5c384e5d364b5a3449583244542f47562f4553304755304856314856324957304755324957314855324a57324855334a56"],
	"B1:front": [297.0, 10.500, 3, 586.0, 16.091, 23, "2a414d2b424e2c434f2a404d2b414e2c424f2a3f4c2c414e2b414e273e4b2c414e2c414f273c4a2a404d2b414f293c4a2a404d2a414e2a3d4a2b404d2b414e2a3d4a2b3f4d2b404e293c492a3e4b2b3f4c263a45283c47293d4a263a44263a46283b48263a45263a45273b46263a45263a45273b46273a46273b47273b47273a48283b48283c48273a48283b49293d49273a47283c492a3e4b273b46293d492b3f4c273b492a3e4b2c404d263d4a2a3f4d2e424f273d4a2b414e2f4451283d4a2c414f314553293c4a2e414f324754"],
	"B1:side": [320.0, 9.000, 2, 576.0, 15.429, 8, "384f5d3a515f39505e3a505e384f5d39505e384f5d374f5d364f5d36505d364f5c36515d354d5c38515c374c5c3c515f"],
	"F1:front": [361.0, 4.000, 2, 344.0, 16.069, 30, "4558674c5c6a3e5462455a683e5563435a68415967445b69425c69425c69415c6a415c6a415d6b405d6b425e6c425e6c44606f415d6b3f5a6a2e4651334a5813222930465315232b354c582437403c5562364d58415b68405a68405a69405a693f59683e59673e59683d59673d58673e58673c56653d57663a54623a54613a546138525f3a546138525f38525f37515e38525f37515e38525f38525f39525f39525f3a515f3a515f39505e39505e38525f385360"],
	"FR left:front": [556.0, 12.500, 3, 354.0, 18.333, 4, "2b3d492d404e3043512e414f2f42502d414e3144522f424f2c3f4c35475330434f2b3e4a"],
	"FR right:front": [585.0, 13.000, 2, 354.0, 16.333, 7, "3346543548573447563447553447552f434f2f434f293d483145502e424d324852334653334952344756"],
	"Gf:front": [333.0, 6.000, 2, 571.0, 15.600, 16, "3853603f5a6839515e3d576736505c395463374f5c37516136505c37516036505d365060364f5d3651603a4f5e3852613c505e3954613c505e3a53603b505e39505e3a4f5e374e5c394f5d374e5c384e5c384f5d374e5c374e5c364d5b354c5a"],
	"L1:front": [338.0, 10.000, 2, 812.0, 16.000, 9, "2e44522d43512e43502c43522f424e2b43512f424f2c43512f44512d44512e45522e44513046543046533046543046542f4553304654"],
	"L1:side": [351.0, 10.000, 2, 812.0, 16.000, 9, "2d42512d43522e43512d44523043512e45522f44512e44522e44512e43522e44512f43522f44522e44533045532d45553046542e4755"],
	"L1b:front": [364.0, 2.000, 2, 845.0, 15.833, 7, "2e45522e45522f45532f45532e44522e44532f43512e42503044513144523044523046542e45532e4553"],
	"L1b:side": [369.0, 6.000, 2, 845.0, 15.833, 7, "3046543047552f45532e45532e43512c43512e44522d44522f45532e45532e45532e45532f45532f4553"],
	"L2:front": [306.0, 7.500, 3, 876.0, 16.000, 5, "293d4b293d4b293d4b293d4b2a3d4b2a3e4b293f4c293f4c2a3f4c293f4c29404c2a3f4c283e4b293f4c293f4c"],
	"L2:side": [323.0, 12.000, 2, 876.0, 16.000, 5, "293e4b2a3e4b2a3e4c2a3d4b2b404d2a3e4d2c3f4d293f4d2c3f4c29414e"],
	"L3:front": [378.0, 6.000, 2, 899.0, 13.667, 4, "3147553147553047553047552e45532f45532f4553304654"],
	"L3:side": [387.0, 6.000, 2, 898.0, 14.000, 4, "324856445d6b2f45533c54612e44523148563046542c4452"],
	"M10:front": [427.0, 1.000, 2, 559.0, 15.875, 25, "2c424f2c424f2d43502d43502e44512e44513045523045523246543246543347543347543247543247542f45522f45522e44512e44512e44512e44512f45522f4552314855314855314856314856314856314856334a58334a58344b58344b58344c59344c59354c5a354c5a364d5b364d5b384f5d384f5d39505e39505e3953603953603a54613a54613b55623b55623e58653e5865"],
	"M11a:front": [401.0, 10.000, 3, 559.0, 16.500, 7, "3048542f4753304855314856314856314956324858334a58334a57344a5a344c59344c58344b59354c59354d59374b58364d59354e5a394b57374d59364f5b"],
	"M11b:front": [413.0, 7.000, 2, 622.0, 15.900, 21, "28404e2a414d2b42512e424f2f445330434f3046532d424f3147552d43503349562f4551354a58314753354a57314855324856314957324957344b59344b59354c5a354c5a364d5b374e5c374e5c39505e374e5c3b526039505e3c54613b52603b55623b53613c56633b55623d57643b56623d57643c56633d57643e5865"],
	"M11b:side": [424.0, 1.000, 2, 622.0, 15.900, 21, "2b414e2b414e2d424f2d424f2c414e2c414e2a404d2a404d2a404d2a404d2e44502e44502f45522f4552304754304754314856314856304755304755304755304755324956324956334b57334b57344b59344b59364d5b364d5b384f5d384f5d39515e39515e3953603953603a54613a54613b55623b55623e58653e5865"],
	"M11low:front": [402.0, 5.000, 2, 662.0, 16.353, 18, "374d5a344a573046542f45532f4552304653304856334957334d5c364b5c38505e364c5b3a5260334a583b5260334a583c5361344b593c5361374e5c3b5260384f5d3c52613a515f3c53613b53603c55623b55623c56633c56633d57643d57643e58653e58653e58653e5865"],
	"M11low:side": [410.0, 1.000, 2, 662.0, 16.353, 18, "344a57344a57304553304553304654304654324956324956344b58344b58344b58344b58324957324957334a58334a58354c5a354c5a374e5c374e5c384f5d384f5d3a515f3a515f3b53613b53613b55623b55623c56633c56633d57643d57643d57643d57643d57643d5764"],
	"M12:front": [369.0, 12.500, 3, 559.0, 16.048, 22, "3c576436505e324b593d576436505c324a573c556338505d334a5839536138515f334c5a38526136505f324c5b385261354f5e334d5b36505f344e5c334d5a354f5c344e5b354e5b364f5c354d5b374d5b374f5d364d5b374d5b384f5d374e5c374e5c384e5c374e5d354f5d384e5c374f5d354f5c384e5d374f5c364e5b37505d37505d374f5c37525e38525f38515e38525f38536039536139525f3a52603b53613a52603b53613b54623b53603b55623c56633b53613c55623c57643c54623c56633e5865"],
	"M12:side": [397.0, 2.000, 2, 559.0, 15.875, 25, "314856324957314857314857324958324958314a59314a5a314b5a324c5b324c5a334d5b344e5b344e5b364f5c364f5c384e5d374f5c374e5c374f5c354d5b364e5c364d5c374f5d38515e38515e3c54603a525f3b535f3a525f3a515d3a515e3b515f3b525f3b52603b53603c54613c54613b55623c55623c56633c56633d57643d57643d57643d57643d57643d57643f59663e5865"],
	"M1:front": [592.0, 3.000, 2, 563.0, 16.417, 13, "26373f2b3c44273840293a422938412938412a3a422a3a422a3d442a3d442b3e452a3d442a3c442a3b432a3b432b3c442b3c442c3d452b3c442b3c442a3b43293a422a3b432a3b432b3c442b3c44"],
	"M2:front": [576.0, 7.000, 2, 558.0, 15.889, 10, "22333b1a2b3323333b1c2b3423323a1c2b3421323a1b2c3422333b1c2d3523343c1c2d3523343c1d2e3623343c1e2f3724353d1f303824353d21323a"],
	"M3:front": [556.0, 13.000, 2, 558.0, 15.889, 10, "253a46243641273b45253a45263b45263a46253a45263945283b472639462a3c47263a452a3d482639462a3e49273b46293e49283c472a3e4a293c47"],
	"M8:front": [464.0, 12.000, 2, 559.0, 15.875, 25, "2b424e2d44502d43502d43502b404e2a3f4c283b48273b47283b48283c48293d492a3d4a2b3f4b2b3f4b2c3f4d2c3f4d2c3f4d2c3f4d2c404e2d414e2d43502d43502e44512f45522f4652304653304753314754314754324855314754324855314755314855334a58334956344b59364b56344d5a374c58344f5c394e5a36505e384f5c38515f37505e3b53603a515f3d54623b5260"],
	"M9a:front": [433.0, 11.000, 2, 558.0, 15.917, 25, "273b49283c4a293c4b293d4a2b3e4b2a3e4a2b3d4a2a3e4a2a3e4c2a3f4b293f4d283e4b2b414e263d4a2c424f263c492e4451273c492d4451283e4a2e455229404c3048542b424e3349562c424f3349562d4350344a572f4552374d5b324856374d5b354b59374e5c374e5c384f5d39505e3a515f3b52603a515f3b53613c53613c53613d54623e55633e55633f5664405765415866"],
	"M9b:front": [450.0, 9.000, 2, 558.0, 15.917, 25, "273b48263a472b3e4c2a3d4b2c3f4d2b3e4c2c3f4d2c3f4d2b3f4d2b3f4d293e4b293f4b283d492b3e49273d4a2d3e48283e4c2e3e492a404e2c404c2c43502c424f2d43502d43502e43512f45522e44513146522f4552314653314754314754324957314856324957324957334a58334a58334a58344b59364d5b364d5b38505d374f5d39536037515e3b55623a53613f56643e5462"],
	"M9s:front": [443.0, 2.000, 2, 649.0, 16.167, 19, "324855364c59324855364c59314754364c59324856374c59324956384c58334a57384d59344a57374d5a344a57374d5a354b58374d5b374d5b384e5c384e5c384f5d384f5d384f5d39505e39505e39505e39505e3a515f3a515f3b52603b52603d54623d54623f56643f56643f56643f5664"],
	"N1a:front": [520.0, 12.000, 2, 734.0, 15.846, 14, "2236422234411f323d21323d1e323c20323c1f333e22333f20343f233541203540233642213640243743223641243843223641253944233742263a45233742273b46243744283c47253846283c48273b46293d48"],
	"N1b:front": [535.0, 8.000, 3, 705.0, 15.667, 16, "1f313b1f313b1f313b1f313b1f313b1f313b20323d20323d20323c20323d20323d20323c21333e20323d20323c22344022343f21333d22343f22343f23353f223540243540253542233742243641253643233742233742243743243843243843253842253944253943263841253a45253943273741263a45263943273741263a45263944273842263a45253944253944"],
	"N2a:front": [556.0, 5.000, 2, 698.0, 16.133, 16, "21333e1d2f3925374123353f293b45293b452b3d472a3c462b3d472b3d472b3d47293c452d3e482a3c4730404a2c3e4a2f3f492b3d492d3f482b3d472d404a2c3e472e414c2d3e472e3f4c2d40492f3f4d2c40492d404b2d3f482d404a2d3e48"],
	"N2b:front": [568.0, 6.000, 2, 762.0, 16.182, 12, "2b3d472739432a3c462a3c462b3d472b3d472c3e482c3e482c3e472c3e472b3e462b3e462b3d472b3d472c3e482c3e482c3e482c3e482b3d472b3d472b3d472b3d472d3f492c3e48"],
	"N2c:front": [566.0, 9.000, 3, 705.0, 15.667, 16, "21333e24353e23343c23353f23353e21323921333d21333c22323a22343f21333c21333a23343f21333c21333b21323d21323c21323c1f313b20313c22333d1e2f3920313b23343e1d2e381f313b23343e1d2f3920323c23353f1e303a20323c23353f20323c22343e23353f21333d22343e23353f23353f23353f22343e24364024364023353f243640243640243640"],
	"N2e:front": [587.0, 6.000, 2, 764.0, 16.000, 12, "293a412a3b43293a432a3b44293a442a3b44293a44293a42273942273840283a44273942283a45283a42283a44293b44273944283a43263943283942263842283943273943283943"],
	"R1 low:front": [600.0, 2.000, 2, 764.0, 16.000, 12, "192a32192a321a2b331a2b331a2b331a2b331a2b331a2b331a2b331a2b331b2c341b2c341c2d351c2d351c2d361c2d361c2d361c2d361c2d361c2d361c2d371c2d371b2c361b2c36"],
	"R1 panel:front": [630.0, 6.000, 2, 558.0, 15.500, 7, "25343b24333a25343b25343b24333a25343b2130371f2f36242f351e2e35232e36202f341f3138233033"],
	"R1:front": [605.0, 11.333, 4, 558.0, 15.917, 25, "18272e18262d17262d16252c18272e18272e17262d17262d18272e18272e18272e18272e18272e18272e19272e19272e18272f18272f19272e1b272e18273018262f1a262f1c282f1827301927301a272f1c29301827301927301a28301c29311928311a28311a28311a28311929311a28311a28311a28321a2a321a28311b28321b29321a2b331a29321b29321c29331a2b33192a321a29321b2a331a2b33192b331a2a331b2b341a2b331a2b331a2b331b2c341a2b331a2b331c2c341c2c341a2b331b2c341c2c341c2b341a2b331b2c341b2c341b2c341b2c351b2c351b2c341b2c341c2d361d2d361e2c351b2c341c2d361e2d361e2d351d2c351c2d361e2d361d2d361c2d351c2c361d2d371e2d361d2c361e2c361d2d371d2d361d2c361e2b341d2d361d2d361c2c36"],
	"R1:side": [602.0, 1.000, 2, 697.0, 17.333, 4, "2b3c442b3c44293a42293a42283941283941293a42293a42"],
	"R5:front": [671.0, 10.000, 3, 574.0, 15.913, 24, "17262d18272e19282f17272e18272e18282f18262e18272e18272e19262e19262e19262e18262e1a272f1a272e19262e1a272f1a272e19262e19262e19262d19272e18252d18252d19272f18262e18252d19272e19272e19272e19272e19272f1a272e18272e19282f1a272e18272e19282f1a272e19282f19282f1a282f1a293019282f1a282f1a283019282f19282f1928301927301a272f1a28301928301a28301b29321a28311a28301b29321a28311a28301b2a311a29301a29301b2a321a28311a29301b29321a28311a28301b2a331b29321b2830"],
	"R5:side": [661.0, 8.000, 2, 570.0, 16.087, 24, "24333b23323925343b23323925343b24333a25343b25343b25343b25343b25343b25343b26353c25343b25343b24333a25343b25343b25343b25343b25343b25343b25343b24333a25343b25343b25343b25343b25343b25343b25343b25333b25343c25333c26353c26353d26343c26343c26343c26353c25343c26353b22333b25333b22333b25333c24323b26333d"],
	"R6:side": [694.0, 9.000, 3, 590.0, 15.909, 23, "1c2b321d2c331d2e331f2d351f2e341e2e33222e36212f35202f3524303723313624313625323825323827323825323826333828333925323826343827343a26323926343926353a26333a26343a26343926333b26343a26343927343a26343a26343927343b26343a26343a26333b25333a26343926333c26333a26333926333b26333a27343926333b26333a26343926333c26333a26343926333b26333a26333925333b26333a26343924343b25343a27343a24343a25343a27343a25343b26343b27353a27343d28353c28363b"],
	"S1 base:front": [556.0, 6.000, 2, 426.0, 15.600, 6, "2132401f343a22354223353e253845253641283a45293842283a44273a44253843213945"],
	"S1 spire:spire": [568.0, 8.000, 2, 369.0, 12.000, 2, "2c3f4d223543243745203341"],
	"S1:front": [566.0, 14.000, 2, 384.0, 15.000, 9, "23374125384623374124384422343f24384221354023374222374323364125374422333d28394523313b273a45212f38263b47202e37"],
	"S2:front": [604.0, 11.500, 3, 355.0, 17.167, 7, "223543243843263a45243845263a45283a45273b47283b47293a46293c48293c482a3b47293e49293d492a3c48293d4a2a3d4b2a3d4a253844273a46293d48"],
	"T1 lower:front": [297.0, 11.000, 3, 415.0, 14.833, 7, "314957304957314958334a59334a57314b57354c5a354b59334b59354d5a344d5b334d5b364e5b364e5b354e5d374e5d374e5b364e5c374e60364d5d364e5c"],
	"T1 lower:side": [322.0, 5.000, 2, 422.0, 16.400, 6, "334957334a58344a58314b58344b59304b58344d5c324c5b36505f354f5e37515f36505e"],
	"T1 upper:front": [297.0, 6.000, 2, 357.0, 18.333, 4, "2b404c2a3f4a2f45512d45523248552e4956354b57304c59"],
	"T1 upper:side": [305.0, 7.000, 2, 347.0, 15.500, 5, "2a3e4c2b3f4d2c42502d43512e46542f4554304855324757324c57354b59"],
	"T2:front": [386.0, 7.500, 3, 343.0, 16.100, 11, "3349573047542f4552324856314755314855314856314856324856314957314856334957324a59334a57354a57334a59334a58344a58334b5a344b59364d5a344c5b364d5b384f5c374e5d38505d39505d39526039525f364e5b3b5766385362314c5a"],
	"T2a:front": [369.0, 11.000, 2, 423.0, 16.200, 6, "364d5d334b5b344e5d344e5d354f5e36505f3752613953623a55663d58653c56683d5967"],
	"T3 pilaster:front": [426.0, 3.000, 2, 426.0, 15.600, 6, "2f45522d43502d43502c424f2b414e2b414e2c424f2c424f2e44512f4552324753334854"],
	"T3:front": [409.0, 9.000, 3, 344.0, 16.000, 11, "2f4653344b5839505d3147553046543046542e44522c42512d42522b404e2c43502e45542b404e2d43503046542c414f2e44513147542c42502f45523348552d4452304754344a562f4655324a56354c57324958344c59364e59364c5b384e5a394f59"],
	"T4 crown:front": [429.0, 9.000, 3, 346.0, 21.000, 2, "40535e3a4e5a2f445231464f304553304357"],
	"T4 spire:spire": [443.0, 5.000, 2, 368.0, 15.000, 2, "243847233341233b4b253a4d"],
	"T4:front": [433.0, 10.500, 3, 386.0, 16.857, 8, "263c48263b47263947243a47263a47273a48253947273a48273a48273a48283b49283d4a283b49293c49293e4a283d4a293e4b2a3f4b293f4c29404d2a404d2b414f2b414f2b414f"],
	"T4:side": [457.0, 1.000, 2, 388.0, 16.571, 8, "263947263947273a48273a48283b49283b49273d4a273d4a283d4b283d4b2a3e4c2a3e4c2a404d2a404d2b414e2b414e"],
	"T4b:front": [453.0, 4.000, 2, 348.0, 14.500, 3, "384e5b344a57384e5b374d5a374d5a394f5c"],
	"T5:front": [460.0, 9.500, 3, 350.0, 15.400, 11, "283c4a293c4a2a3c4a293d4b2a3d4b2c3f4d2a3f4d2c3f4d2f42502d404e2d414f3044522e42502d43502e45523044522e44512e44513246533045503045513246523146513146513145513046523046533045523046533046532f46532f46532f4653"],
	"backdrop:front": [316.0, 9.429, 8, 339.0, 16.172, 30, "38546039535f3b53603d54623b53603f55634259664058654057653f57653f56643f56643d5564405664435867405765445b69425b684159664157653e57654057654258673f5765445d6a435d6a425c69425b68415a67415a67435a68405966455f6c455f6c455f6c455f6c435d6a425b69435b69425a68445f6d455f6c445e6b435d6a425c6a415c6a425b69425b69435e6c445f6d445e6c445e6c425e6c415d6b425c6b425c6a405b69425e6c44606e435f6d425e6c425e6c425d6c425d6b3d57653f5a68425d6c435f6d425e6c425e6c425e6c425d6c3a53623b55643e5967435f6d435e6d435e6d425e6d425e6c3850603a53623d5866435f6d445e6e435e6d435e6c425e6c3850603b54633e5867425c6b435e6c435e6c435e6c425e6b3952613c55643e5867405b69425c6a425d6b425d6b425d6b3b54633d56653f5867405a68415b68415c69415c69425d6a3c55653e57663f5868405968405a67405b68415b69415c693d56663e57673f5868405a69405a69405a68405b68405b693d56663e57673f5868405969405a693f5a693f5a683f5a683d55663d56663e57673f58673e5a683e5a683e5a683e5a673c54653c55653d56663d57663e58673e59673e59663e59663b54643b54643b54643b55653d57663d57663d57653d57643a53633a53633953633953633b55633c56633c56633c56633a51623952623953623953623a54623a54613a55613a55613950613951613a52613a54613a5461395360395460395560394e5f39505f3a52603a5361395360385360385460385460384d5d394e5d3a4f5e3a505f39525f38535f385460385460374b5b384c5c384d5c384e5c38515f385360385460395561374a5a374b5a374c5a374d5c38515e395360395461395561354958364a59364b5a364d5b38505d3a52603a54613a5562344857354a58354b5a364d5b384f5d3a515f3a53603b5562334856344a58354b59364d5b384f5d39505e3a52603c5462"],
	"connector:front": [322.0, 10.000, 7, 413.0, 6.000, 2, "3048552e47552f4754304956304a573048552f45533147563048552f48563048573047572f46572f4657"],
	"fin:side": [643.0, 12.000, 2, 561.0, 15.792, 25, "26353c26353c25343b24333a24333a23323924333a23323924333a24333a25343b25343b25343b24333a25343b24333a24333a24333a25343b25343b26353c25343b26353c25343b26353c26353c26353c26353c26353c26353c26353c25343b26353c26353c26353c26353c27363d26353c28373e27353c26363d26363d24353d24353d23343c22343c24343c23333b26333c25333c"],
	"turret L:front": [316.0, 7.000, 2, 392.0, 16.000, 2, "3b4e56324958394c59354d5b"],
	"turret R:front": [377.0, 5.000, 2, 392.0, 16.000, 2, "344f5b37525f344b593f5564"],
}
