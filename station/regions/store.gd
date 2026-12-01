extends "res://station/kit.gd"
## Part "store" of scene "station": the department store's front on the south face, from the shop
## floor band at the entrance level (L4) up to the sign under the body's cornice. Plan:
## station/plan.gd (STORE_*, PANES, SPYLON_*, SHOW_X, DOORSTEP, store_clears()). The body leaves
## store_clears() as plain core wall; this part builds everything in front of it.
##
## FORM (the building's identity, one giant composition):
##   atrium     three great panes (PANES) between broad piers, rising from the entrance to the
##              atrium head (clean glowing glass, brighter low, a few thin bars, stepped heads),
##              under a plain head band;
##   pylons     two broad pylons flanking the atrium (SPYLON_X), proud to the lot edge, each ending
##              in a plain lit LIGHT COLUMN (glass on three sides, a stone cap);
##   sign       the store's name (STORE_NAME) in big lit block capitals (press/letters.gd) on a
##              band right under the cornice, across the whole front;
##   shop band  at the entrance level a stone band the width of the front: under the atrium three
##              lit doors, a DOORSTEP (a short terrace on stepped corbels) with a MARQUEE over the
##              doors; on each side two separate tall SHOW WINDOWS between piers (SHOW_X).
##   railing    the doorstep's open edges (both sides and the front, joined at the corners, from
##              wall to wall); none across the doors.
## LIGHT (painted, no engine lights): every opening (panes, doors, show windows) lights its own
##   reveals, sill, head and the pier fronts round it (opening_k, as press/regions/hall.gd
##   _win_k); the doors and the marquee's lit underside light the doorstep; the light columns
##   and the sign paint a warm glow on the stone round them (overlays).
## Axes: x east, d north (world z = -d), y up. The front plane is o = -d = world z.

const Letters = preload("res://press/letters.gd")

const PANE_OUT := 1.5          ## the atrium piers stand this far in front of the pier plane
const STEP_W := 1.5            ## the panes' stepped heads
const STEP_H := 4.0
const DOORS := [[-10.0, -6.0], [-2.0, 2.0], [6.0, 10.0]]
const DOOR_H := 7.0
const SHOW_SILL := 2.0         ## show-window sill above the entrance level
const SHOW_HEAD := 20.0        ## show-window head above the entrance level
const MARQUEE := [16.0, 7.5, 10.0, 6.5]   ## half width, bottom, top above the entrance, out
const RAIL_COL := Color("#141b1f")
const UNDER_HOT := Color("#e0a462")

var ys := 0.0
var cc := 0.0
var hh := 0.0
var _ops: Array = []           ## [x0, x1, y0, y1, o_glass, o_front, strength]


func build(p_b) -> void:
	ys = S.store_y()
	start(p_b, 6161, [ys, S.shop_y0(), S.shop_y1(), ys + S.PANE_SILL_UP, ys + S.PANE_HEAD_UP, S.atrium_top(), S.sign_y0(), S.sign_y1(), ys + DOOR_H])
	c = Vector2.ZERO
	cc = S.core()
	hh = S.HALF
	_plan_openings()
	_shop_band()
	_atrium()
	_pylons()
	_sign()
	_doorstep()


func _plan_openings() -> void:
	_ops = []
	for pn in S.PANES:
		_ops.append([pn[0], pn[1], ys + S.PANE_SILL_UP, ys + S.PANE_HEAD_UP, cc, hh + PANE_OUT, 1.0])
	for dr in DOORS:
		_ops.append([dr[0], dr[1], ys, ys + DOOR_H, cc, hh + 0.5, 0.9])
	for sx in [-1.0, 1.0]:
		for w in S.SHOW_X:
			var a: float = sx * float(w[0])
			var e: float = sx * float(w[1])
			_ops.append([minf(a, e), maxf(a, e), ys + SHOW_SILL, ys + SHOW_HEAD, cc, hh + 0.5, 0.85])


# -------------------------------------------------------------------------------------------
# light

## Painted light of the openings at p (normal n): reveals, sills, heads, the fronts round them.
func opening_k(p: Vector3, n: Vector3) -> float:
	var o := p.z
	var k := 0.0
	for op in _ops:
		var x0: float = op[0]
		var x1: float = op[1]
		var y0: float = op[2]
		var y1: float = op[3]
		var og: float = op[4]
		var of: float = op[5]
		var s: float = op[6]
		if o < og - 0.1 or o > of + 0.2:
			continue
		var dt := maxf(maxf(x0 - p.x, p.x - x1), 0.0)
		var dy := maxf(maxf(y0 - p.y, p.y - y1), 0.0)
		var yk := 1.0 - 0.45 * clampf((p.y - y0) / maxf(y1 - y0, 1.0), 0.0, 1.0)
		var dep := clampf((o - og) / maxf(of - og, 0.1), 0.0, 1.0)
		if dt < 0.15 and dy < 0.15 and o < of + 0.1:
			if absf(n.x) > 0.5 and signf(n.x) == signf((x0 + x1) * 0.5 - p.x):
				k = maxf(k, s * (0.25 + 0.65 * (1.0 - dep)) * yk)
			elif n.y > 0.5 and absf(p.y - y0) < 0.2:
				k = maxf(k, s * (0.95 - 0.5 * dep))
			elif n.y < -0.5 and absf(p.y - y1) < 0.2:
				k = maxf(k, s * 0.55 * (1.0 - 0.6 * dep))
		elif n.z > 0.5 and absf(o - of) < 0.15:
			var e := maxf(dt, dy)
			if e < 3.0 and (dt > 0.0 or dy > 0.0):
				var f := 1.0 - e / 3.0
				k = maxf(k, s * 0.45 * f * f * yk)
	return k


## The doorstep and the shop band's foot: lit by the doors and the marquee's underside.
func step_k(p: Vector3, n: Vector3) -> float:
	var o := p.z
	if absf(p.x) > S.DOORSTEP[0] + 2.0 or p.y > ys + 2.5 or p.y < ys - 9.0 or o < hh - 0.5:
		return 0.0
	var out := o - hh
	var under := clampf(1.0 - absf(p.x) / (MARQUEE[0] + 2.0), 0.0, 1.0)
	var k := 0.0
	if n.y > 0.5:
		k = under * lerpf(0.75, 0.25, clampf(out / S.DOORSTEP[1], 0.0, 1.0))
	elif n.z > 0.5:
		k = under * 0.25 * clampf(1.0 - (ys - p.y) / 6.0, 0.0, 1.0)
	return k


func _store_lit(base: Color, p: Vector3, n: Vector3) -> Color:
	var k := maxf(opening_k(p, n), step_k(p, n))
	return Light.add(base, k) if k > 0.0005 else base


func wall_col(p: Vector3, n: Vector3) -> Color:
	return _store_lit(super.wall_col(p, n), p, n)


func pier_col(p: Vector3, n: Vector3) -> Color:
	return _store_lit(super.pier_col(p, n), p, n)


## A front box: x0..x1, y0..y1, out o0..o1 (o = -d).
func fbox(x0: float, x1: float, y0: float, y1: float, o0: float, o1: float, sh, step := 2.0) -> void:
	sbox(x0, x1, y0, y1, -o1, -o0, sh, step)


# -------------------------------------------------------------------------------------------
# the shop floor band: base course, doors, show windows

func _shop_band() -> void:
	var psh := Callable(self, "pier_col")
	var w := hh - 7.0
	var y0 := S.shop_y0()
	var y1 := S.shop_y1()
	var px0: float = S.SPYLON_X[1]
	# the base course under the entrance level
	fbox(-w, w, y0, ys, cc - 0.2, hh + 0.5, psh, 3.0)
	# the atrium's foot: stone round the three doors, up to the pane sill
	var ysill := ys + S.PANE_SILL_UP
	var ax: float = S.ATRIUM_HX
	var xs: Array = [-ax]
	for dr in DOORS:
		xs.append(dr[0])
		xs.append(dr[1])
	xs.append(ax)
	for i in range(0, xs.size(), 2):
		fbox(xs[i], xs[i + 1], ys, ysill, cc - 0.2, hh + 0.5, psh, 1.0)
	for dr in DOORS:
		fbox(dr[0], dr[1], ys + DOOR_H, ysill, cc - 0.2, hh + 0.5, psh, 1.0)
		_glass(dr[0], dr[1], ys, ys + DOOR_H, Plan.LIT_HOT, 0.95, 2, 1)
	# both sides: the show windows between piers, under a head band
	var yh := ys + SHOW_HEAD
	for sx in [-1.0, 1.0]:
		var edges: Array = [px0]
		for sw in S.SHOW_X:
			edges.append(sw[0])
			edges.append(sw[1])
		edges.append(w)
		for i in range(0, edges.size(), 2):
			_fbox_s(sx, edges[i], edges[i + 1], ys, yh, cc - 0.2, hh + 0.5, psh)
		for sw in S.SHOW_X:
			_fbox_s(sx, sw[0], sw[1], ys, ys + SHOW_SILL, cc - 0.2, hh - 0.3, psh)
			var a: float = sx * float(sw[0])
			var e: float = sx * float(sw[1])
			_glass(minf(a, e), maxf(a, e), ys + SHOW_SILL, yh, Plan.LIT, 0.78, 1, 2)
		_fbox_s(sx, px0, w, yh, y1, cc - 0.2, hh + 0.5, psh)


## fbox mirrored to side sx (|x| range a..e).
func _fbox_s(sx: float, a: float, e: float, y0: float, y1: float, o0: float, o1: float, sh) -> void:
	fbox(minf(sx * a, sx * e), maxf(sx * a, sx * e), y0, y1, o0, o1, sh, 1.0)


## Clean lit glass on the core plane: brighter low, a few thin bars.
func _glass(x0: float, x1: float, y0: float, y1: float, col: Color, inten: float, cols: int, rows: int) -> void:
	var z := cc + 0.05
	b.view_origin = Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z + 1000.0)
	b.window(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), {
		"color": col, "cols": cols, "rows": rows, "bar": 0.03 / maxf(1.0, (x1 - x0) * 0.25), "intensity": inten,
		"bottom_boost": 0.4, "top_dim": 0.3, "mullion": 0.15, "fog": 0.0})


# -------------------------------------------------------------------------------------------
# the atrium

func _atrium() -> void:
	var psh := Callable(self, "pier_col")
	var wsh := Callable(self, "wall_col")
	var y0 := ys + S.PANE_SILL_UP
	var y1 := ys + S.PANE_HEAD_UP
	var ax: float = S.ATRIUM_HX
	var of := hh + PANE_OUT
	# the piers between and beside the panes
	var xs: Array = [-ax]
	for pn in S.PANES:
		xs.append(pn[0])
		xs.append(pn[1])
	xs.append(ax)
	for i in range(0, xs.size(), 2):
		fbox(xs[i], xs[i + 1], y0, y1, cc - 0.2, of, psh, 2.0)
		pier_edges(1, -float(xs[i + 1]), -float(xs[i]), of, y0, y1)
	# the panes: glass, stepped heads, a hot heart low in the middle
	for pn in S.PANES:
		var a: float = pn[0]
		var e: float = pn[1]
		var h1 := y1 - STEP_H * 2.0
		for k in 2:
			var w := STEP_W * float(k + 1)
			var ya := y1 - STEP_H * float(2 - k)
			fbox(a, a + w, ya, y1, cc - 0.2, of - 0.4, psh, 1.0)
			fbox(e - w, e, ya, y1, cc - 0.2, of - 0.4, psh, 1.0)
		var z := cc + 0.05
		b.view_origin = Vector3((a + e) * 0.5, y0, z + 1000.0)
		var parts := [[a, e, y0, h1], [a + STEP_W, e - STEP_W, h1, h1 + STEP_H], [a + STEP_W * 2.0, e - STEP_W * 2.0, h1 + STEP_H, y1]]
		for q in parts:
			var ka := _glass_k(q[2], y0, y1)
			var kb := _glass_k(q[3], y0, y1)
			b.window(Vector3(q[0], q[2], z), Vector3(q[1], q[2], z), Vector3(q[1], q[3], z), Vector3(q[0], q[3], z), {
				"color": Plan.LIT, "cols": 2 if q == parts[0] else 1, "rows": 3 if q == parts[0] else 1,
				"bar": 0.006, "intensity": 1.0, "bottom_boost": ka - 1.0, "top_dim": 1.0 - kb, "mullion": 0.12, "fog": 0.0})
		_heart(a, e, y0, h1, z + 0.08)
	# the head band over the atrium, with three deco speed lines across it
	fbox(-ax, ax, y1, S.atrium_top(), cc - 0.2, hh + 0.5, wsh, 3.0)
	var ym := (y1 + S.atrium_top()) * 0.5
	for k in 3:
		var yl := ym - 3.0 + float(k) * 2.6
		face_quad(1, -ax + 2.0, ax - 2.0, hh + 0.5 + 0.04, yl, yl + 0.8, Callable(self, "edge_col"))


## Glass brightness at height y of a pane y0..y1: hot low, dim at the head (so only the lower
## part of the tall panes reads as bright light from far).
func _glass_k(y: float, y0: float, y1: float) -> float:
	var v := clampf((y - y0) / (y1 - y0), 0.0, 1.0)
	return lerpf(1.15, 0.22, pow(v, 0.4))


func _heart(xa: float, xb: float, y0: float, y1: float, z: float) -> void:
	var xm := (xa + xb) * 0.5
	var ym := y0 + (y1 - y0) * 0.12
	var yt := y0 + (y1 - y0) * 0.4
	var hot := Color(Plan.LIT_HOT.r, Plan.LIT_HOT.g, Plan.LIT_HOT.b, 0.42)
	var off := Color(hot, 0.0)
	for sd in [[xa, xm, off, hot], [xm, xb, hot, off]]:
		var ca: Color = sd[2]
		var cb: Color = sd[3]
		b.glow_poly(PackedVector3Array([Vector3(sd[0], y0, z), Vector3(sd[1], y0, z), Vector3(sd[1], ym, z), Vector3(sd[0], ym, z)]),
			[Color(ca, ca.a * 0.6), Color(cb, cb.a * 0.6), cb, ca], 1.0, 0.0)
		b.glow_poly(PackedVector3Array([Vector3(sd[0], ym, z), Vector3(sd[1], ym, z), Vector3(sd[1], yt, z), Vector3(sd[0], yt, z)]),
			[ca, cb, Color(cb, 0.0), Color(ca, 0.0)], 1.0, 0.0)


# -------------------------------------------------------------------------------------------
# the pylons and their light columns

func _pylons() -> void:
	var psh := Callable(self, "pier_col")
	var y0 := S.shop_y0()
	var yt := ys + S.SPYLON_TOP_UP
	var x0: float = S.SPYLON_X[0]
	var x1: float = S.SPYLON_X[1]
	var lo := S.LOT * 0.5
	for sx in [-1.0, 1.0]:
		var a: float = minf(sx * x0, sx * x1)
		var e: float = maxf(sx * x0, sx * x1)
		fbox(a, e, y0, yt, cc - 0.2, lo, psh, 4.0)
		pier_edges(1, -e, -a, lo, y0, yt)
		# the light column: a dark core with lit glass on its front and both sides, a stone cap
		var ca := a + 1.5
		var ce := e - 1.5
		var cy1 := yt + S.LIGHT_COL_H
		var o1 := lo - 1.0
		box(ca, ce, yt, cy1, -o1, -(cc - 0.2), Plan.DEEP)
		var z := o1 + 0.05
		b.view_origin = Vector3((ca + ce) * 0.5, yt, z + 1000.0)
		var st := {"color": Plan.LIT_HOT, "cols": 1, "rows": 3, "bar": 0.01, "intensity": 0.95,
			"bottom_boost": 0.25, "top_dim": 0.15, "mullion": 0.2, "fog": 0.0}
		b.window(Vector3(ca, yt, z), Vector3(ce, yt, z), Vector3(ce, cy1, z), Vector3(ca, cy1, z), st)
		for side in [[ca - 0.05, -1.0], [ce + 0.05, 1.0]]:
			var xx: float = side[0]
			b.view_origin = Vector3(xx + float(side[1]) * 1000.0, yt, o1 - 2.0)
			b.window(Vector3(xx, yt, cc + 0.5), Vector3(xx, yt, o1), Vector3(xx, cy1, o1), Vector3(xx, cy1, cc + 0.5), st)
		box(ca - 0.8, ce + 0.8, cy1, cy1 + 2.5, -(o1 + 0.6), -(cc - 0.2), psh)
		# its warm glow on the wall round it and on the pylon's head
		_halo(Vector3((ca + ce) * 0.5, (yt + cy1) * 0.5, cc + 0.07), (ce - ca) * 0.5, (cy1 - yt) * 0.5, 5.0, 0.4)


## A soft warm halo on a front plane z round a lit rectangle (centre, half width, half height).
func _halo(cen: Vector3, hw: float, hv: float, m: float, alpha: float) -> void:
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, alpha)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var z := cen.z
	b.view_origin = Vector3(cen.x, cen.y, z + 1000.0)
	var inner := [Vector3(cen.x - hw, cen.y - hv, z), Vector3(cen.x + hw, cen.y - hv, z), Vector3(cen.x + hw, cen.y + hv, z), Vector3(cen.x - hw, cen.y + hv, z)]
	var outer := [Vector3(cen.x - hw - m, cen.y - hv - m, z), Vector3(cen.x + hw + m, cen.y - hv - m, z), Vector3(cen.x + hw + m, cen.y + hv + m, z), Vector3(cen.x - hw - m, cen.y + hv + m, z)]
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)


# -------------------------------------------------------------------------------------------
# the sign

func _sign() -> void:
	var w0 := hh - 7.0
	var y0 := S.sign_y0()
	var y1 := S.sign_y1()
	var of := hh + 0.6
	fbox(-w0, w0, y0, y1, cc - 0.2, of, Callable(self, "band_col"), 4.0)
	var h := S.STORE_SIGN_H
	var opts := {"wide": 1.1, "track": 0.24}
	var w := Letters.width(S.STORE_NAME, h, opts)
	var maxw := w0 * 2.0 - 6.0
	if w > maxw:
		h *= maxw / w
		w = maxw
	var base := y0 + (y1 - y0 - h) * 0.5
	var z := of
	_halo(Vector3(0.0, base + h * 0.5, z + 0.04), w * 0.5, h * 0.5 + 0.8, 3.5, 0.38)
	b.view_origin = Vector3(0, base, z + 1000.0)
	Letters.emit(b, S.STORE_NAME, Vector3(0.0, base, z + 0.1), Vector3(0, 0, 1), h, Plan.LIT_HOT, opts)
	print("[station store] sign %s: letters %.1f m tall, %.1f m wide" % [S.STORE_NAME, h, w])


# -------------------------------------------------------------------------------------------
# the doorstep, its marquee and railing

func _doorstep() -> void:
	var psh := Callable(self, "pier_col")
	var dw: float = S.DOORSTEP[0]
	var o0 := hh + 0.2
	var o1 := hh + 0.5 + float(S.DOORSTEP[1])
	# the slab and its stepped corbels
	fbox(-dw, dw, ys - 2.0, ys, o0, o1, Callable(self, "step_col"), 1.5)
	for sx in [-1.0, 1.0]:
		var a: float = sx * (dw - 6.0)
		var e: float = sx * (dw - 2.0)
		fbox(minf(a, e), maxf(a, e), ys - 9.0, ys - 2.0, o0, o0 + 4.0, psh, 1.5)
		fbox(minf(a, e), maxf(a, e), ys - 5.0, ys - 2.0, o0 + 4.0, o0 + 6.5, psh, 1.5)
	# the marquee over the doors: dark fascia, warm underside, a thin lit strip on its lower edge
	var mw: float = MARQUEE[0]
	var mb := ys + float(MARQUEE[1])
	var mt := ys + float(MARQUEE[2])
	var mo := hh + 0.5 + float(MARQUEE[3])
	fbox(-mw, mw, mb, mt, hh + 0.4, mo, Callable(self, "marquee_col"), 1.5)
	b.view_origin = Vector3(0, mb, mo + 1000.0)
	b.window(Vector3(-mw + 0.4, mb + 0.25, mo + 0.05), Vector3(mw - 0.4, mb + 0.25, mo + 0.05),
		Vector3(mw - 0.4, mb + 0.65, mo + 0.05), Vector3(-mw + 0.4, mb + 0.65, mo + 0.05),
		{"color": Plan.LIT_HOT, "cols": 1, "rows": 1, "intensity": 0.9, "bottom_boost": 0.0, "top_dim": 0.0, "mullion": 0.0, "fog": 0.0})
	# the railing on the open edges, joined at the corners, wall to wall
	var x := dw - 0.15
	var oe := o1 - 0.15
	b.railing(PackedVector3Array([Vector3(-x, ys, hh + 0.55), Vector3(-x, ys, oe), Vector3(x, ys, oe), Vector3(x, ys, hh + 0.55)]),
		RAIL_COL, {"height": 1.1, "spacing": 1.6, "post_w": 0.09, "rail_w": 0.1, "rail_h": 0.08})


func step_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return _store_lit(Plan.DEEP.lerp(Plan.WALL, 0.35), p, n)
	return pier_col(p, n)


func marquee_col(p: Vector3, n: Vector3) -> Color:
	if n.y < -0.5:
		var f := clampf((p.z - hh) / float(MARQUEE[3]), 0.0, 1.0)
		return UNDER_HOT.lerp(Plan.LIT.darkened(0.35), f)
	if n.y > 0.5:
		return Plan.DEEP
	return super.pier_col(p, n).darkened(0.25)
