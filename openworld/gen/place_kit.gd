extends RefCounted
## PLACE KIT: the walkable parts of the generated city (walkways, bridges, stair doors, docks,
## shops) built from the hand-built place (cornertest/regions: walkway.gd, left_bridge.gd,
## junction.gd, shop.gd, right_upper.gd). Few, heavy, simple shapes, each a closed solid:
##   walkway understructure  a PIER every ~18 m: a drop block under the deck edge, a quarter-round
##                           cove (the haunch) stepping in to a broad column that runs down the
##                           facade until it stands on a lower deck or reaches the ground;
##   bridge                  side canyons: ONE wide flat-crowned arch (crown band under the
##                           fascia, big rounded upper corners) whose ends corbel down into the
##                           walkway piers; main canyon: a viaduct on three arches, its two piers
##                           running down into the depth;
##   stair door              the junction's unit: a solid one-storey stair with a closed stringer
##                           wall on the open side, a landing, a recessed doorway and a small dark
##                           lamp shade with a warm underside above it;
##   doorway                 the recessed doorway alone (the upper end of a stair door);
##   shop                    a dark shop front with one lit window, an awning, a hood plate, a
##                           wall lamp and a painted warm wash on the deck in front;
##   dock                    a platform on two heavy coved corbels;
##   cantilever              a broad slab mass projecting over a walkway.
## Decks, fascias and railings are drawn by emit_decks.gd (its grid derives the rails from the
## walkable outline); posts come out of post_mesh() as one MultiMesh.
## Colours are plain BASE colours (the real fog grades them with distance): all of them are the
## named constants below, so they can be shifted together.
## Frames: face frame (f, e, s, o, y): s along face f of a wall plane e, o out from it, y up
## (faces 0 north, 1 south, 2 east, 3 west, as massing.gd). Profile parts are prisms: a polygon in
## a vertical plane (a = horizontal, y), extruded along a horizontal axis c.

const Kit = preload("res://openworld/gen/kit.gd")

# ---- palette (base colours, before fog) -------------------------------------------------------
const DECK_WALK := Color("#252b2e")     # walking surface: dark, to sit with the near-black walls
const DECK_LIP := Color("#5a6465")      # thin lit strip along every open deck edge
const DECK_TRIM := Color("#525a5b")     # the light trim at the top of the fascia
const FASCIA_TOP := Color("#0e171b")    # fascia, darkest at the top ...
const FASCIA_BOT := Color("#18232a")    # ... lighter toward its bottom
const SOFFIT := Color("#0e151b")        # undersides
const SPANDREL_TOP := Color("#1a252c")  # bridge faces along the canyon (spandrel, arch ends)
const SPANDREL_BOT := Color("#16212a")
const ARCH := Color("#111a20")          # arch sides and soffits inside the opening
const PIER_LIT := Color("#1f2c33")      # canyon face of piers, corbels, drop blocks
const PIER_LIT_LO := Color("#1a272e")   # ... further down
const PIER_SIDE := Color("#111a1f")     # pier faces along the walkway
const RAIL := Color("#132129")
const STEP_TREAD := Color("#252b2e")
const STEP_NOSE := Color("#4f585a")     # risers: the painting's light nosing lines
const STRINGER := Color("#141d22")
const LANDING := Color("#252b2e")
const SURROUND := Color("#192329")      # door surround, shop front
const SURROUND_X := Color("#1d282e")
const DOOR_DARK := Color("#17191a")
const DOOR_LIT := Color("#e0a060")
const LAMP_SHADE := Color("#2a302f")
const LAMP_GLOW := Color("#f6cc96")
const SHOP_GLASS := Color("#ce8445")
const SHOP_DOOR := Color("#1d1814")
const AWNING_TOP := Color("#252e32")
const AWNING_FRONT := Color("#151d21")
const AWNING_UNDER := Color("#3d3128")  # lit by the window below
const WASH := Color("#c78a52")          # warm floor wash in front of a shop (painted)
const CANTI_LIT := Color("#223038")
const CANTI_SIDE := Color("#131c22")
const DOCK_TOP := Color("#2e2b27")    # a dark, faintly warm top (a landing for the lit dock lamps)

# ---- dimensions (m) -----------------------------------------------------------------------------
const FASCIA_H := 1.45       # deck = solid slab this deep (its edge face is the fascia)
const TRIM_H := 0.14
const PIER_HW := 1.8         # pier half width along the walkway
const PIER_O := 3.0          # column face out from the wall
const BLOCK_IN := 0.25       # drop block face behind the deck edge
const BLOCK_H := 3.0         # drop block below the deck soffit
const HAUNCH_H := 6.5        # height of the cove from block to column
const EMBED := 0.3           # parts reach this far into the wall
const ARCH_E := 2.2          # bridge end mass beyond the walkway edge
const CROWN := 0.5           # crown band under the bridge fascia
const CORB_DROP := 2.5       # arch side below the fillet before the end corbel's cove
const CORB_COVE := 7.0
const VIA_PIER := 5.0        # viaduct pier width along the span
const RAIL_H := 1.05
const RAIL_MID := 0.45
const RAIL_W := 0.07
const RAIL_T := 0.05
const POST := 0.05
const POST_GAP := 2.15
const ARC_SEGS := 6

static var _v := PackedVector3Array()
static var _n := PackedVector3Array()
static var _c := PackedColorArray()
static var _fw := 1.0
static var stats := {}
static var _tri_cache := {}   # same-shaped profiles share one triangulation


# =====================================================================================
# batching
# =====================================================================================

static func begin(bld) -> void:
	_fw = float(bld.fog)
	_v = PackedVector3Array()
	_n = PackedVector3Array()
	_c = PackedColorArray()


static func flush(bld) -> void:
	var k := _v.size()
	if k == 0:
		return
	var buf = bld.surf
	buf.verts.append_array(_v)
	buf.normals.append_array(_n)
	buf.colors.append_array(_c)
	var uv := PackedVector2Array()
	uv.resize(k)
	buf.uvs.append_array(uv)
	var uv2 := PackedVector2Array()
	uv2.resize(k)
	uv2.fill(Vector2(float(bld.light), 0.0))
	buf.uv2s.append_array(uv2)
	var z := PackedFloat32Array()
	z.resize(k * 4)
	buf.c0.append_array(z)
	buf.c1.append_array(z)
	_v = PackedVector3Array()
	_n = PackedVector3Array()
	_c = PackedColorArray()


static func pending() -> int:
	return _v.size()


static func _fwc(c: Color) -> Color:
	return Color(c.r, c.g, c.b, _fw)


## Quad with one colour and an explicit outward normal (winding fixed to match it).
static func q(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	q4(a, b, c, d, n, col, col, col, col)


static func q4(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	ca = _fwc(ca)
	cb = _fwc(cb)
	cc = _fwc(cc)
	cd = _fwc(cd)
	if ((b - a).cross(c - a)).dot(n) > 0.0:
		_v.append_array(PackedVector3Array([a, c, b, a, d, c]))
		_c.append_array(PackedColorArray([ca, cc, cb, ca, cd, cc]))
	else:
		_v.append_array(PackedVector3Array([a, b, c, a, c, d]))
		_c.append_array(PackedColorArray([ca, cb, cc, ca, cc, cd]))
	_n.append_array(PackedVector3Array([n, n, n, n, n, n]))


static func t3(a: Vector3, b: Vector3, c: Vector3, n: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	ca = _fwc(ca)
	cb = _fwc(cb)
	cc = _fwc(cc)
	if ((b - a).cross(c - a)).dot(n) > 0.0:
		_v.append_array(PackedVector3Array([a, c, b]))
		_c.append_array(PackedColorArray([ca, cc, cb]))
	else:
		_v.append_array(PackedVector3Array([a, b, c]))
		_c.append_array(PackedColorArray([ca, cb, cc]))
	_n.append_array(PackedVector3Array([n, n, n]))


## Closed axis-aligned box (world x, y, depth d; z = -d). ns = +-d faces, ew = +-x faces.
static func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, ns: Color, ew: Color, top: Color, bottom := true) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001 or d1 - d0 < 0.001:
		return
	var z0 := -d0
	var z1 := -d1
	q(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Kit.N_NORTH, ns)
	q(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Kit.N_SOUTH, ns)
	q(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Kit.N_EAST, ew)
	q(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), Kit.N_WEST, ew)
	q(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Kit.N_UP, top)
	if bottom:
		q(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Kit.N_DOWN, top)


# =====================================================================================
# face frame
# =====================================================================================

static func fp(f: int, e: float, s: float, o: float, y: float) -> Vector3:
	match f:
		0: return Vector3(s, y, -(e + o))
		1: return Vector3(s, y, -(e - o))
		2: return Vector3(e + o, y, -s)
	return Vector3(e - o, y, -s)


static func sdir(f: int) -> Vector3:
	return Vector3(1, 0, 0) if f <= 1 else Vector3(0, 0, -1)


static func odir(f: int) -> Vector3:
	match f:
		0: return Kit.N_NORTH
		1: return Kit.N_SOUTH
		2: return Kit.N_EAST
	return Kit.N_WEST


## Box in the face frame: s0..s1 along, o0..o1 out, y0..y1. front = the face looking out,
## side = the faces looking along s, top/bottom.
static func fbox(f: int, e: float, s0: float, s1: float, o0: float, o1: float, y0: float, y1: float, front: Color, side: Color, top: Color, bottom := false, back := false) -> void:
	if absf(s1 - s0) < 0.001 or o1 - o0 < 0.001 or y1 - y0 < 0.001:
		return
	var sa := minf(s0, s1)
	var sb := maxf(s0, s1)
	var sd := sdir(f)
	var od := odir(f)
	var p := [fp(f, e, sa, o0, y0), fp(f, e, sb, o0, y0), fp(f, e, sb, o1, y0), fp(f, e, sa, o1, y0),
		fp(f, e, sa, o0, y1), fp(f, e, sb, o0, y1), fp(f, e, sb, o1, y1), fp(f, e, sa, o1, y1)]
	q(p[3], p[2], p[6], p[7], od, front)
	if back:
		q(p[0], p[1], p[5], p[4], -od, side)
	q(p[0], p[3], p[7], p[4], -sd, side)
	q(p[1], p[2], p[6], p[5], sd, side)
	q(p[4], p[5], p[6], p[7], Kit.N_UP, top)
	if bottom:
		q(p[0], p[1], p[2], p[3], Kit.N_DOWN, top)


# =====================================================================================
# prisms: polygon (a, y) in a vertical plane, extruded along c
# =====================================================================================

## World point = O + A * a + UP * y + C * c (A, C unit horizontal, perpendicular).
## pal: {"cap": [hi, lo], "out": [hi, lo] (edges facing +A), "back": Color (facing -A),
##       "under": Color (facing down), "top": Color, "y_hi": float, "y_lo": float}
## skip_top: no faces looking up (a deck covers them); skip_back: no faces looking -A (in a wall).
static func prism(O: Vector3, A: Vector3, C: Vector3, poly: PackedVector2Array, c0: float, c1: float, pal: Dictionary, skip_top := true, skip_back := true, caps := true, tri_key := "") -> void:
	var n := poly.size()
	if n < 3:
		return
	# orientation: signed area > 0 = counter-clockwise in (a, y)
	var area := 0.0
	for i in n:
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		area += p0.x * p1.y - p1.x * p0.y
	var ccw := area > 0.0
	var y_hi: float = pal.get("y_hi", 0.0)
	var y_lo: float = pal.get("y_lo", -30.0)
	var cap: Array = pal["cap"]
	var outc: Array = pal["out"]
	var backc: Color = pal.get("back", cap[1])
	var under: Color = pal.get("under", SOFFIT)
	var topc: Color = pal.get("top", Kit.ROOF)
	for i in n:
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		var dv := p1 - p0
		if dv.length_squared() < 1e-8:
			continue
		var n2 := Vector2(dv.y, -dv.x).normalized() if ccw else Vector2(-dv.y, dv.x).normalized()
		if n2.y > 0.7 and skip_top:
			continue
		if n2.x < -0.9 and skip_back:
			continue
		var nw := (A * n2.x + Vector3.UP * n2.y).normalized()
		var ca: Color
		var cb: Color
		if n2.y < -0.45:
			ca = under
			cb = under
		elif n2.y > 0.7:
			ca = topc
			cb = topc
		elif n2.x >= 0.0:
			ca = _grad(outc, p0.y, y_hi, y_lo)
			cb = _grad(outc, p1.y, y_hi, y_lo)
		else:
			ca = backc
			cb = backc
		var w0 := O + A * p0.x + Vector3.UP * p0.y
		var w1 := O + A * p1.x + Vector3.UP * p1.y
		q4(w0 + C * c0, w1 + C * c0, w1 + C * c1, w0 + C * c1, nw, ca, cb, cb, ca)
	if not caps:
		return
	var idx: PackedInt32Array
	if tri_key != "" and _tri_cache.has(tri_key) and (_tri_cache[tri_key] as Array)[0] == n:
		idx = _tri_cache[tri_key][1]
	else:
		idx = Geometry2D.triangulate_polygon(poly)
		if tri_key != "" and not idx.is_empty():
			_tri_cache[tri_key] = [n, idx]
	if idx.is_empty():
		stats["bad_poly"] = int(stats.get("bad_poly", 0)) + 1
		return
	var cols := PackedColorArray()
	var w0s := PackedVector3Array()
	var w1s := PackedVector3Array()
	for i in n:
		var p: Vector2 = poly[i]
		cols.append(_grad(cap, p.y, y_hi, y_lo))
		var w := O + A * p.x + Vector3.UP * p.y
		w0s.append(w + C * c0)
		w1s.append(w + C * c1)
	for k in range(0, idx.size(), 3):
		var i0: int = idx[k]
		var i1: int = idx[k + 1]
		var i2: int = idx[k + 2]
		t3(w0s[i0], w0s[i1], w0s[i2], -C, cols[i0], cols[i1], cols[i2])
		t3(w1s[i0], w1s[i1], w1s[i2], C, cols[i0], cols[i1], cols[i2])


static func _grad(c: Array, y: float, y_hi: float, y_lo: float) -> Color:
	var t := clampf((y_hi - y) / maxf(y_hi - y_lo, 0.01), 0.0, 1.0)
	return (c[0] as Color).lerp(c[1], t)


## Quarter ellipse from (a0, y0) to (a1, y1) (a cove when the centre (a0, y1) is the empty side).
static func _cove(out: PackedVector2Array, a0: float, y0: float, a1: float, y1: float, segs := ARC_SEGS) -> void:
	for i in range(1, segs + 1):
		var t := float(i) / float(segs) * PI * 0.5
		out.append(Vector2(a0 + (a1 - a0) * sin(t), y1 + (y0 - y1) * cos(t)))


## Quarter circle fillet in an opening's upper corner. side = the opening side line a = a_s,
## crown y = yc, r radius, toward = +1 if the opening lies at +a of a_s. from_side: start on the
## side (a_s, yc - r) and end on the crown, else the reverse.
static func _fillet(out: PackedVector2Array, a_s: float, yc: float, r: float, toward: float, from_side: bool) -> void:
	var cx := a_s + toward * r
	var cy := yc - r
	for i in range(0, ARC_SEGS + 1):
		var k := i if from_side else ARC_SEGS - i
		var t := float(k) / float(ARC_SEGS) * PI * 0.5
		# t = 0: on the side (a_s, cy); t = pi/2: on the crown (cx, yc)
		out.append(Vector2(cx - toward * r * cos(t), cy + r * sin(t)))


# =====================================================================================
# walkway pier: drop block, cove (haunch), column down to y_stop
# =====================================================================================

static func pier(f: int, e: float, sc: float, w: float, ytop: float, y_stop: float, hw := PIER_HW) -> void:
	var yb := ytop - FASCIA_H
	var yk := yb - BLOCK_H
	var yl := yk - HAUNCH_H
	if y_stop > yl - 1.0:
		y_stop = yl - 1.0
	var ob := w - BLOCK_IN
	var poly := PackedVector2Array([Vector2(-EMBED, yb), Vector2(ob, yb), Vector2(ob, yk)])
	_cove(poly, ob, yk, PIER_O, yl)
	poly.append(Vector2(PIER_O, y_stop))
	poly.append(Vector2(-EMBED, y_stop))
	prism(fp(f, e, 0.0, 0.0, 0.0), odir(f), sdir(f), poly, sc - hw, sc + hw,
		{"cap": [PIER_SIDE, PIER_SIDE], "out": [PIER_LIT, PIER_LIT_LO], "under": SOFFIT, "y_hi": yb, "y_lo": yb - 40.0}, true, true, true, "pier%.2f" % w)
	stats["piers"] = int(stats.get("piers", 0)) + 1


## The plan rect a pier's column occupies (for stop lookups).
static func pier_rect(f: int, e: float, sc: float, hw := PIER_HW) -> Rect2:
	return _strip(f, e, sc - hw, sc + hw, 0.0, PIER_O)


static func _strip(f: int, e: float, t0: float, t1: float, o0: float, o1: float) -> Rect2:
	match f:
		0: return Rect2(t0, e + o0, t1 - t0, o1 - o0)
		1: return Rect2(t0, e - o1, t1 - t0, o1 - o0)
		2: return Rect2(e + o0, t0, o1 - o0, t1 - t0)
	return Rect2(e - o1, t0, o1 - o0, t1 - t0)


# =====================================================================================
# bridges
# =====================================================================================

## A bridge's under-deck structure. axis 0: span along x (u = x, t = d), axis 1: along d
## (u = d, t = x). u0..u1 = the deck between the walkway edges, t0..t1 its width.
## ends: [end at u0, end at u1], each {"walk": bool, "w": walkway width, "stop": column stop y}.
## piers: [[u centre, stop y], ...] (viaduct). Returns nothing; the deck itself is the grid's.
static func bridge(axis: int, u0: float, u1: float, t0: float, t1: float, ytop: float, ends: Array, piers: Array) -> void:
	var O := Vector3.ZERO
	var A := Vector3(1, 0, 0) if axis == 0 else Vector3(0, 0, -1)
	var C := Vector3(0, 0, -1) if axis == 0 else Vector3(1, 0, 0)
	var yb := ytop - FASCIA_H
	var yc := yb - CROWN
	# openings between the end masses and the piers
	var edges: Array = [u0 + ARCH_E]   # opening boundaries, left to right: [l0, r0, l1, r1, ...]
	var ps: Array = piers.duplicate()
	ps.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	for p in ps:
		edges.append(float(p[0]) - VIA_PIER * 0.5)
		edges.append(float(p[0]) + VIA_PIER * 0.5)
	edges.append(u1 - ARCH_E)
	var min_open := INF
	for i in range(0, edges.size(), 2):
		min_open = minf(min_open, float(edges[i + 1]) - float(edges[i]))
	var r := clampf(min_open * (0.2 if ps.is_empty() else 0.24), 2.5, 8.0)
	r = minf(r, min_open * 0.5 - 0.5)
	var y_corb := yc - r - CORB_DROP
	var y_low := y_corb - CORB_COVE
	var ea: Dictionary = ends[0]
	var eb: Dictionary = ends[1]
	var poly := PackedVector2Array()
	# start at the top of end a, walk clockwise in (u, y) ... any orientation works
	var wa: float = float(ea.get("w", 6.0))
	var wb: float = float(eb.get("w", 6.0))
	if bool(ea["walk"]):
		poly.append(Vector2(u0 - wa - EMBED, yb))
	else:
		poly.append(Vector2(u0, yb))
	if bool(eb["walk"]):
		poly.append(Vector2(u1 + wb + EMBED, yb))
		poly.append(Vector2(u1 + wb + EMBED, float(eb["stop"])))
		poly.append(Vector2(u1 + wb - PIER_O, float(eb["stop"])))
		poly.append(Vector2(u1 + wb - PIER_O, y_low))
		# cove up and out to the arch side at u1 - ARCH_E (centre on the canyon side below)
		var tmp := PackedVector2Array()
		tmp.append(Vector2(u1 - ARCH_E, y_corb))
		_cove(tmp, u1 - ARCH_E, y_corb, u1 + wb - PIER_O, y_low)
		for i in range(tmp.size() - 2, -1, -1):
			poly.append(tmp[i])
	else:
		poly.append(Vector2(u1, yb))
		poly.append(Vector2(u1, float(eb["stop"])))
		poly.append(Vector2(u1 - ARCH_E, float(eb["stop"])))
	# right side of the last opening, up to its fillet, along the crown ...
	var k := edges.size() - 1
	while k > 0:
		var r_side: float = edges[k]
		var l_side: float = edges[k - 1]
		_fillet(poly, r_side, yc, r, -1.0, true)
		_fillet(poly, l_side, yc, r, 1.0, false)
		if k - 2 > 0:
			# a viaduct pier between this opening and the next one to the left
			var pidx := int((k - 2) / 2.0)
			var stop: float = float(ps[pidx][1])
			poly.append(Vector2(l_side, stop))
			poly.append(Vector2(float(edges[k - 2]), stop))
		k -= 2
	if bool(ea["walk"]):
		poly.append(Vector2(u0 + ARCH_E, y_corb))
		_cove(poly, u0 + ARCH_E, y_corb, u0 - wa + PIER_O, y_low)
		poly.append(Vector2(u0 - wa + PIER_O, float(ea["stop"])))
		poly.append(Vector2(u0 - wa - EMBED, float(ea["stop"])))
	else:
		poly.append(Vector2(u0 + ARCH_E, float(ea["stop"])))
		poly.append(Vector2(u0, float(ea["stop"])))
	prism(O, A, C, poly, t0, t1, {"cap": [SPANDREL_TOP, SPANDREL_BOT], "out": [ARCH, ARCH], "back": ARCH,
		"under": SOFFIT, "y_hi": yb, "y_lo": yb - 40.0}, true, false)
	stats["arches"] = int(stats.get("arches", 0)) + int(edges.size() / 2.0)


## Lowest y of the end corbel's cove (where a walkway column under a bridge end begins).
static func bridge_low(ytop: float, r_open: float) -> float:
	return ytop - FASCIA_H - CROWN - r_open - CORB_DROP - CORB_COVE


# =====================================================================================
# dock: a platform on two coved corbels
# =====================================================================================

## The dock deck lies o w .. w + dd out from the wall, s tc - dw/2 .. tc + dw/2 (drawn by the grid).
static func dock(f: int, e: float, tc: float, dw: float, w: float, dd: float, ytop: float, stops: Array) -> void:
	var yb := ytop - FASCIA_H
	var ob := w + dd - 0.4
	for i in 2:
		var sc := tc + (dw * 0.5 - 1.7) * (-1.0 if i == 0 else 1.0)
		var poly := PackedVector2Array([Vector2(-EMBED, yb), Vector2(ob, yb), Vector2(ob, yb - 1.4)])
		_cove(poly, ob, yb - 1.4, PIER_O, yb - 1.4 - 9.0)
		poly.append(Vector2(PIER_O, minf(float(stops[i]), yb - 11.0)))
		poly.append(Vector2(-EMBED, minf(float(stops[i]), yb - 11.0)))
		prism(fp(f, e, 0.0, 0.0, 0.0), odir(f), sdir(f), poly, sc - 1.3, sc + 1.3,
			{"cap": [PIER_SIDE, PIER_SIDE], "out": [PIER_LIT, PIER_LIT_LO], "under": SOFFIT, "y_hi": yb, "y_lo": yb - 40.0}, true, true, true, "dock%.2f" % dd)


# =====================================================================================
# stair door (regions/junction.gd): stair + stringer wall + landing + doorway + lamp
# =====================================================================================

## st: massing stair dict; y0 lower deck, rise/run/width/landing from massing; lit: the door glows.
static func stair_door(bld, f: int, e: float, foot: float, dir: float, y0: float, rise_total: float, run: float, n: int, width: float, land: float, door_s: float, door_w: float, door_h: float, lit: bool) -> void:
	var rise := rise_total / float(n)
	var tread := run / float(n)
	var top := y0 + rise_total
	var O := fp(f, e, foot, 0.0, 0.0)
	var A := sdir(f) * dir
	var C := odir(f)
	var st_in := width - 0.45      # stringer inner face
	# steps + landing: one sawtooth prism from inside the wall to the stringer
	var poly := PackedVector2Array([Vector2(0.0, y0)])
	for i in n:
		var yi := y0 + rise * float(i + 1)
		poly.append(Vector2(tread * i, yi))
		poly.append(Vector2(tread * (i + 1), yi))
	poly.append(Vector2(run + land, top))
	poly.append(Vector2(run + land, y0))
	_stair_prism(O, A, C, poly, -EMBED, st_in, "stair%d" % n)
	# the two lowest steps run full width in front of the stringer's end
	var low := PackedVector2Array([Vector2(0.0, y0), Vector2(0.0, y0 + rise), Vector2(tread, y0 + rise), Vector2(tread, y0 + 2.0 * rise),
		Vector2(2.0 * tread, y0 + 2.0 * rise), Vector2(2.0 * tread, y0)])
	_stair_prism(O, A, C, low, st_in, width)
	# the landing's open side: full width up to the landing top
	var lside := PackedVector2Array([Vector2(run - tread, y0), Vector2(run + land, y0), Vector2(run + land, top), Vector2(run - tread, top)])
	_stair_prism(O, A, C, lside, st_in, width)
	# stringer wall: closed side, its top 0.08 above the nosing line, from riser 2 to the landing
	var kerb := 0.08
	var a2 := 2.0 * tread
	var ae := run - tread
	var sw := PackedVector2Array([Vector2(a2, y0), Vector2(ae, y0), Vector2(ae, top + kerb), Vector2(a2, y0 + rise * 3.0 + kerb)])
	prism(O, A, C, sw, st_in, width, {"cap": [STRINGER, STRINGER], "out": [STRINGER, STRINGER], "back": STRINGER, "top": STRINGER,
		"under": SOFFIT, "y_hi": top, "y_lo": y0}, false, false)
	# handrail on the stringer, level along the landing's open side, across the landing's end
	var hh := 0.95
	var rail := PackedVector2Array([Vector2(a2, y0 + rise * 3.0 + kerb + hh), Vector2(ae, top + kerb + hh), Vector2(run + land, top + kerb + hh),
		Vector2(run + land, top + kerb + hh - RAIL_T), Vector2(ae, top + kerb + hh - RAIL_T), Vector2(a2, y0 + rise * 3.0 + kerb + hh - RAIL_T)])
	prism(O, A, C, rail, width - RAIL_W, width, {"cap": [RAIL, RAIL], "out": [RAIL, RAIL], "back": RAIL, "top": RAIL, "under": RAIL}, false, false)
	var re := PackedVector2Array([Vector2(run + land - RAIL_W, top + kerb + hh), Vector2(run + land, top + kerb + hh),
		Vector2(run + land, top + kerb + hh - RAIL_T), Vector2(run + land - RAIL_W, top + kerb + hh - RAIL_T)])
	prism(O, A, C, re, 0.0, width - RAIL_W, {"cap": [RAIL, RAIL], "out": [RAIL, RAIL], "back": RAIL, "top": RAIL, "under": RAIL}, false, false)
	# a few posts: on the stringer and the landing
	var posts: Array = []   # [a, c, foot y, top y]
	var na := int(floor((ae - a2) / POST_GAP))
	for i in range(1, na + 1):
		var a := a2 + (ae - a2) * float(i) / float(na + 1)
		var yf := minf(y0 + rise * (1.0 + a / tread), top) + kerb
		posts.append([a, width - RAIL_W * 0.5, yf, yf + hh - RAIL_T])
	posts.append([run + land * 0.5, width - RAIL_W * 0.5, top, top + kerb + hh - RAIL_T])
	posts.append([run + land - RAIL_W * 0.5, width - RAIL_W * 0.5, top, top + kerb + hh - RAIL_T])
	posts.append([run + land - RAIL_W * 0.5, width * 0.5, top, top + kerb + hh - RAIL_T])
	for p in posts:
		var pa: float = p[0]
		var pc: float = p[1]
		var c0 := O + A * pa + C * pc
		box(c0.x - POST * 0.5, c0.x + POST * 0.5, float(p[2]) - 0.05, float(p[3]), -c0.z - POST * 0.5, -c0.z + POST * 0.5, RAIL, RAIL, RAIL, false)
	doorway(bld, f, e, door_s, top, door_w, door_h, lit, true)
	stats["stair_doors"] = int(stats.get("stair_doors", 0)) + 1


static func _stair_prism(O: Vector3, A: Vector3, C: Vector3, poly: PackedVector2Array, c0: float, c1: float, key := "") -> void:
	# treads (faces up) dark, risers (faces -A, toward the foot) light: the nosing lines
	prism(O, A, C, poly, c0, c1, {"cap": [STRINGER, STRINGER], "out": [STRINGER, STRINGER], "back": STEP_NOSE, "top": STEP_TREAD,
		"under": SOFFIT, "y_hi": 0.0, "y_lo": -1.0}, false, false, true, key)


# =====================================================================================
# doorway: surround with a real recess, door (lit or dark), lamp above
# =====================================================================================

static func doorway(bld, f: int, e: float, sc: float, y: float, dw: float, dh: float, lit: bool, lamp: bool) -> void:
	var o1 := 0.55
	var jw := 0.4
	var hw := dw * 0.5
	var ytop := y + dh + 0.6
	fbox(f, e, sc - hw - jw, sc - hw, -EMBED, o1, y, ytop, SURROUND, SURROUND_X, SURROUND)
	fbox(f, e, sc + hw, sc + hw + jw, -EMBED, o1, y, ytop, SURROUND, SURROUND_X, SURROUND)
	fbox(f, e, sc - hw, sc + hw, -EMBED, o1, y + dh, ytop, SURROUND, SURROUND_X, SURROUND, true)
	var od := odir(f)
	var od_in := 0.25
	var bl := fp(f, e, sc - hw, od_in, y)
	var br := fp(f, e, sc + hw, od_in, y)
	var tr := fp(f, e, sc + hw, od_in, y + dh)
	var tl := fp(f, e, sc - hw, od_in, y + dh)
	if lit:
		_wquad(bld, bl, br, tr, tl, od, DOOR_LIT, 0.35, 0.1)
	else:
		q(bl, br, tr, tl, od, DOOR_DARK)
	if lamp:
		var ly := ytop + 0.45
		# bracket and shade
		fbox(f, e, sc - 0.04, sc + 0.04, -EMBED, o1 + 0.55, ly, ly + 0.08, LAMP_SHADE, LAMP_SHADE, LAMP_SHADE, true)
		fbox(f, e, sc - 0.26, sc + 0.26, o1 + 0.3, o1 + 0.8, ly - 0.24, ly, LAMP_SHADE, LAMP_SHADE, LAMP_SHADE, false)
		if lit:
			# the warm underside of the shade (looking down)
			_wquad(bld, fp(f, e, sc - 0.22, o1 + 0.34, ly - 0.245), fp(f, e, sc + 0.22, o1 + 0.34, ly - 0.245),
				fp(f, e, sc + 0.22, o1 + 0.76, ly - 0.245), fp(f, e, sc - 0.22, o1 + 0.76, ly - 0.245), Kit.N_DOWN, LAMP_GLOW, 0.0, 0.0)
		else:
			q(fp(f, e, sc - 0.26, o1 + 0.3, ly - 0.24), fp(f, e, sc + 0.26, o1 + 0.3, ly - 0.24),
				fp(f, e, sc + 0.26, o1 + 0.8, ly - 0.24), fp(f, e, sc - 0.26, o1 + 0.8, ly - 0.24), Kit.N_DOWN, LAMP_SHADE)
	stats["doors"] = int(stats.get("doors", 0)) + 1
	if lit:
		stats["lit_doors"] = int(stats.get("lit_doors", 0)) + 1


## Emissive quad into bld.win (bottom brighter, top dimmer).
static func _wquad(bld, bl: Vector3, br: Vector3, tr: Vector3, tl: Vector3, n: Vector3, col: Color, boost: float, dim: float) -> void:
	var c := col
	c.a = float(bld.fog) * 0.85
	var cu0 := Color(1, 1, 0.0, 1.0)
	var cu1 := Color(boost, 0.0, dim, 0.0)
	bld._wtri(bl, br, tr, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), n, c, cu0, cu1)
	bld._wtri(bl, tr, tl, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), n, c, cu0, cu1)


# =====================================================================================
# shop: the single warm focal point of a place (regions/shop.gd)
# =====================================================================================

## Centred at sc along face f; deck top y; w = walkway width (the wash stops short of the lip).
static func shop(bld, f: int, e: float, sc: float, y: float, w: float) -> void:
	var fo := 0.45                  # shop front plane
	var s0 := sc - 5.0
	var s1 := sc + 5.0
	# the front block (in the wall plane, proud by fo), up to the hood
	fbox(f, e, s0, s1, -EMBED, fo, y, y + 4.6, SURROUND, SURROUND_X, SURROUND)
	var od := odir(f)
	# window (lit) and door (dark), just proud of the front
	var wo := fo + 0.02
	_wquad(bld, fp(f, e, sc - 4.3, wo, y + 0.95), fp(f, e, sc + 1.5, wo, y + 0.95), fp(f, e, sc + 1.5, wo, y + 3.3),
		fp(f, e, sc - 4.3, wo, y + 3.3), od, SHOP_GLASS, 0.3, 0.25)
	q(fp(f, e, sc + 2.4, wo, y), fp(f, e, sc + 3.6, wo, y), fp(f, e, sc + 3.6, wo, y + 2.5), fp(f, e, sc + 2.4, wo, y + 2.5), od, SHOP_DOOR)
	# awning: a sloped slab, level along the wall, closed cheeks
	var aw := PackedVector2Array([Vector2(fo - 0.05, y + 4.45), Vector2(fo + 1.25, y + 3.4), Vector2(fo + 1.25, y + 3.22), Vector2(fo - 0.05, y + 4.27)])
	prism(fp(f, e, 0.0, 0.0, 0.0), od, sdir(f), aw, sc - 4.8, sc + 2.1,
		{"cap": [AWNING_FRONT, AWNING_FRONT], "out": [AWNING_FRONT, AWNING_FRONT], "top": AWNING_TOP, "under": AWNING_UNDER, "back": AWNING_FRONT}, false, true)
	# hood plate above the awning
	fbox(f, e, sc - 5.0, sc + 2.3, fo - 0.05, fo + 0.16, y + 4.5, y + 5.6, AWNING_FRONT, AWNING_FRONT, AWNING_TOP)
	# gooseneck wall lamp beside it
	var ls := sc - 6.2
	fbox(f, e, ls - 0.04, ls + 0.04, -EMBED, 0.75, y + 4.1, y + 4.18, LAMP_SHADE, LAMP_SHADE, LAMP_SHADE, true)
	fbox(f, e, ls - 0.24, ls + 0.24, 0.45, 0.95, y + 3.82, y + 4.1, LAMP_SHADE, LAMP_SHADE, LAMP_SHADE, false)
	_wquad(bld, fp(f, e, ls - 0.2, 0.49, y + 3.815), fp(f, e, ls + 0.2, 0.49, y + 3.815), fp(f, e, ls + 0.2, 0.91, y + 3.815),
		fp(f, e, ls - 0.2, 0.91, y + 3.815), Kit.N_DOWN, LAMP_GLOW, 0.0, 0.0)
	# painted warm wash on the deck in front (fades into the deck colour; stops short of the lip)
	var cell := 0.8
	var o_a := fo + 0.02
	var o_b := w - 0.45
	var sa := sc - 8.0
	var sb := sc + 7.0
	var ni := int(ceil((sb - sa) / cell))
	var nj := int(ceil((o_b - o_a) / cell))
	var yw := y + 0.012
	var src := Vector2(sc - 1.4, o_a)
	for i in ni:
		var s_a := lerpf(sa, sb, float(i) / ni)
		var s_b := lerpf(sa, sb, float(i + 1) / ni)
		for j in nj:
			var oa := lerpf(o_a, o_b, float(j) / nj)
			var ob := lerpf(o_a, o_b, float(j + 1) / nj)
			q4(fp(f, e, s_a, oa, yw), fp(f, e, s_b, oa, yw), fp(f, e, s_b, ob, yw), fp(f, e, s_a, ob, yw), Kit.N_UP,
				_wash(src, s_a, oa), _wash(src, s_b, oa), _wash(src, s_b, ob), _wash(src, s_a, ob))
	stats["shops"] = int(stats.get("shops", 0)) + 1


static func _wash(src: Vector2, s: float, o: float) -> Color:
	# elongated along the walkway, strongest at the shop front
	var dx := (s - src.x) / 7.5
	var dy := (o - src.y) / 4.5
	var k := clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0)
	return DECK_WALK.lerp(WASH, k * k * 0.85)


# =====================================================================================
# cantilever: a broad slab mass over a walkway (regions/right_upper.gd, much simplified)
# =====================================================================================

static func cantilever(f: int, e: float, s0: float, s1: float, y: float, w: float) -> void:
	var y0 := y + 11.0
	var poly := PackedVector2Array([Vector2(-EMBED, y0), Vector2(w - 1.2, y0 + 1.6), Vector2(w - 1.2, y0 + 5.2), Vector2(-EMBED, y0 + 5.2)])
	prism(fp(f, e, 0.0, 0.0, 0.0), odir(f), sdir(f), poly, s0, s1,
		{"cap": [CANTI_SIDE, CANTI_SIDE], "out": [CANTI_LIT, CANTI_LIT], "under": SOFFIT, "top": Kit.ROOF, "y_hi": y0 + 5.0, "y_lo": y0}, false, true)
	stats["cantilevers"] = int(stats.get("cantilevers", 0)) + 1


# =====================================================================================
# posts: every railing post of the city as one MultiMesh (the same surface material)
# =====================================================================================

## feet: post foot positions (world). h: height up to the underside of the top rail.
static func post_mesh(root: Node3D, mat: Material, feet: PackedVector3Array, h: float, fog: float, light: float) -> void:
	if feet.is_empty():
		return
	var GeoBuffer = load("res://scripts/geo_buffer.gd")
	var g = GeoBuffer.new()
	var r := POST * 0.5
	var col := RAIL
	col.a = fog
	var faces := [
		[Vector3(-r, 0, r), Vector3(r, 0, r), Vector3(r, h, r), Vector3(-r, h, r), Vector3(0, 0, 1)],
		[Vector3(r, 0, -r), Vector3(-r, 0, -r), Vector3(-r, h, -r), Vector3(r, h, -r), Vector3(0, 0, -1)],
		[Vector3(r, 0, r), Vector3(r, 0, -r), Vector3(r, h, -r), Vector3(r, h, r), Vector3(1, 0, 0)],
		[Vector3(-r, 0, -r), Vector3(-r, 0, r), Vector3(-r, h, r), Vector3(-r, h, -r), Vector3(-1, 0, 0)],
		[Vector3(-r, h, r), Vector3(r, h, r), Vector3(r, h, -r), Vector3(-r, h, -r), Vector3(0, 1, 0)],
	]
	for fc in faces:
		var a: Vector3 = fc[0]
		var b: Vector3 = fc[1]
		var c: Vector3 = fc[2]
		var d: Vector3 = fc[3]
		var n: Vector3 = fc[4]
		var tris := [[a, b, c], [a, c, d]]
		for t in tris:
			var p0: Vector3 = t[0]
			var p1: Vector3 = t[1]
			var p2: Vector3 = t[2]
			if ((p1 - p0).cross(p2 - p0)).dot(n) > 0.0:
				var tmp := p1
				p1 = p2
				p2 = tmp
			for p in [p0, p1, p2]:
				g.add_vertex(p, n, col, Vector2.ZERO, Vector2(light, 0.0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = g.to_mesh()
	mm.instance_count = feet.size()
	var buf := PackedFloat32Array()
	buf.resize(feet.size() * 12)
	for i in feet.size():
		var p: Vector3 = feet[i]
		var k := i * 12
		buf[k] = 1.0
		buf[k + 3] = p.x
		buf[k + 5] = 1.0
		buf[k + 7] = p.y
		buf[k + 10] = 1.0
		buf[k + 11] = p.z
	mm.buffer = buf
	var mi := MultiMeshInstance3D.new()
	mi.name = "posts"
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	stats["posts"] = feet.size()
