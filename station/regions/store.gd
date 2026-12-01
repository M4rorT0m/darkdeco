extends "res://station/kit.gd"
## Part "store" of scene "station": MERIDIAN's front on the south face between the two towers,
## from the arcade's base course at the entrance level (L4) up to the cornice under the eaves.
## Plan: station/plan.gd (STORE_*, PORTAL_*, SHOW_*, PIER_*, LIT_BAYS, DOORSTEP). The body leaves
## store_clears() empty; this part builds everything there.
##
## FORM (references: Wertheim Leipziger Platz, Karstadt Hermannplatz, Tietz, KaDeWe):
##   arcade      at the entrance level a heavy stone wall, ARC_TOP_UP tall, with ONE great
##               round-arched PORTAL in the middle (four arched layers, each wider and further
##               out: deep nested reveals) and three round-arched SHOW WINDOWS on each side, each
##               in two arched layers, between heavy piers. In the portal: three lit doors, a stone
##               lintel, warm glass above and in the arch. The show windows: clean warm glass with
##               a few bars, brighter low.
##   sign        MERIDIAN in lit block capitals on a band over the portal's arch (as TIETZ over
##               its portal), the one main sign of the store.
##   doorstep    a short terrace in front of the portal on stepped corbels, its railing on the
##               open edges (both sides and the front, joined, from the portal's front to the
##               portal's front); none across the portal.
##   string      a heavy string course over the arcade, the width of the front.
##   pier front  above it, through all storeys to the cornice: PIER_N + 1 slim even stone piers,
##               tower to tower, with dark recessed glass between them and a few thin transoms;
##               a loose group of five bays lit low (LIT_BAYS), nothing else lit.
## LIGHT (painted, no engine lights): every opening lights its own reveals, sill, arch soffits and
##   the stone round it (opening_k); the portal's light falls on the doorstep (step_k); the sign
##   paints a warm glow on its band; the lit bays carry base.gd lit_run's falloff.
## Axes: x east, d north (world z = -d), y up. The front plane is o = -d = world z.

const Letters = preload("res://press/letters.gd")

const ARCH_SEGS := 14
const ARCH_BANDS := [0.0, 1.0, 2.5, 5.0, 9.0]   ## the spandrels' bands over each arch (m above it)
const DOOR_H := 9.0
const LINTEL_H := 1.6
const RAIL_COL := Color("#141b1f")

var ys := 0.0
var cc := 0.0
var hh := 0.0
var _ops: Array = []           ## [xc, hw (outer), y_sill, y_spring, o_glass, o_front, strength]


func build(p_b) -> void:
	ys = S.store_y()
	start(p_b, 6161, [ys, S.shop_y0(), S.arc_top(), S.pier_y0(), ys + S.PORTAL_SPRING_UP, ys + S.SHOW_SPRING_UP, ys + DOOR_H])
	c = Vector2.ZERO
	cc = S.core_d()
	hh = S.HALF_D
	_plan_openings()
	_arcade()
	_glazing()
	_sign()
	_doorstep()
	_pier_front()


func _plan_openings() -> void:
	_ops = []
	var pl: Array = S.PORTAL_LAYERS
	var outer: Array = pl[pl.size() - 1]
	_ops.append([0.0, outer[0], ys, ys + S.PORTAL_SPRING_UP, cc, outer[1], 1.0])
	for sx in [-1.0, 1.0]:
		for xc in S.SHOW_C:
			_ops.append([sx * float(xc), S.SHOW_W[1], ys + S.SHOW_SILL_UP, ys + S.SHOW_SPRING_UP, cc, float(pl[1][1]), 0.85])


# -------------------------------------------------------------------------------------------
# light

## Distance (in the front plane) from (x, y) to an arched opening's outline (0 inside).
static func _arch_dist(x: float, y: float, xc: float, hw: float, y0: float, ysp: float) -> float:
	if y <= ysp:
		return Vector2(maxf(absf(x - xc) - hw, 0.0), maxf(y0 - y, 0.0)).length()
	return maxf(Vector2(x - xc, y - ysp).length() - hw, 0.0)


## Painted light of the openings at p (normal n): reveals, sills, arch soffits, the inner layers'
## fronts inside the reveals and a short falloff on the stone round the outer arch.
func opening_k(p: Vector3, n: Vector3) -> float:
	var o := p.z
	var k := 0.0
	for op in _ops:
		var xc: float = op[0]
		var hw: float = op[1]
		var y0: float = op[2]
		var ysp: float = op[3]
		var og: float = op[4]
		var of: float = op[5]
		var s: float = op[6]
		if o < og - 0.25 or o > of + 0.2 or p.y < y0 - 3.5:
			continue
		var dist := _arch_dist(p.x, p.y, xc, hw, y0, ysp)
		var yk := 1.0 - 0.5 * clampf((p.y - y0) / maxf(ysp + hw - y0, 1.0), 0.0, 1.0)
		var dep := clampf((o - og) / maxf(of - og, 0.1), 0.0, 1.0)
		if dist < 0.2 and o < of + 0.1:
			if n.z > 0.5:
				# the fronts of the inner layers, seen inside the reveal
				k = maxf(k, s * (0.2 + 0.45 * (1.0 - dep)) * yk)
			elif n.y > 0.5 and absf(p.y - y0) < 0.25:
				k = maxf(k, s * (0.95 - 0.5 * dep))
			else:
				var tgt := Vector2(xc, clampf(p.y, y0, ysp))
				var v := tgt - Vector2(p.x, p.y)
				if v.length() > 0.01 and (n.x * v.x + n.y * v.y) / v.length() > 0.3:
					k = maxf(k, s * (0.25 + 0.65 * (1.0 - dep)) * yk)
		elif n.z > 0.5 and absf(o - of) < 0.15 and dist < 2.2:
			var f := 1.0 - dist / 2.2
			k = maxf(k, s * 0.32 * f * f * yk)
	return k


## The doorstep: lit by the portal's doors and glass.
func step_k(p: Vector3, n: Vector3) -> float:
	var o := p.z
	var dw: float = S.DOORSTEP[0]
	if absf(p.x) > dw + 2.0 or p.y > ys + 2.5 or p.y < ys - 9.0 or o < hh:
		return 0.0
	var pl: Array = S.PORTAL_LAYERS
	var of: float = pl[pl.size() - 1][1]
	var out := maxf(o - of, 0.0)
	var under := clampf(1.0 - absf(p.x) / (dw + 2.0), 0.0, 1.0)
	if n.y > 0.5:
		return under * lerpf(0.8, 0.3, clampf(out / float(S.DOORSTEP[1]), 0.0, 1.0))
	if n.z > 0.5:
		return under * 0.25 * clampf(1.0 - (ys - p.y) / 6.0, 0.0, 1.0)
	return 0.0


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
# the arcade

func _arcade() -> void:
	var psh := Callable(self, "pier_col")
	var w := S.TOWER_X
	var pl: Array = S.PORTAL_LAYERS
	var y1 := S.arc_top()
	var psp := ys + S.PORTAL_SPRING_UP
	var ssp := ys + S.SHOW_SPRING_UP
	var ssill := ys + S.SHOW_SILL_UP
	# the base course under the entrance level, and the portal's pedestal
	fbox(-w, w, S.shop_y0(), ys, cc - 0.2, float(pl[1][1]), psh, 3.0)
	fbox(-S.PORTAL_X, S.PORTAL_X, S.shop_y0(), ys, float(pl[1][1]) - 0.1, float(pl[3][1]), psh, 2.0)
	# the arched layers, back to front
	var o0 := cc - 0.2
	for i in pl.size():
		var hw: float = pl[i][0]
		var o1: float = pl[i][1]
		var holes: Array = []
		var xw := w if i < 2 else S.PORTAL_X
		if i < 2:
			for sx in [-1.0]:
				for j in range(S.SHOW_C.size() - 1, -1, -1):
					holes.append([sx * float(S.SHOW_C[j]), float(S.SHOW_W[i]), ssill, ssp])
		holes.append([0.0, hw, ys, psp])
		if i < 2:
			for xc in S.SHOW_C:
				holes.append([float(xc), float(S.SHOW_W[i]), ssill, ssp])
		_arch_wall(-xw, xw, ys, y1, o0, o1, holes, psh)
		# lighter edges on the outer layers' arch fronts are left to the light: keep it calm
		o0 = o1
	# the string course over the arcade, the width of the front
	fbox(-w, w, y1, S.pier_y0(), cc - 0.2, hh + 1.0, Callable(self, "band_col"), 3.0)


## A wall x0..x1, y0..y1, out o0..o1 with round-arched holes [xc, hw, y_sill, y_spring] (sorted
## by xc): solid piers between the holes, a solid under each sill, and over each arch closed
## spandrel pieces (ARCH_SEGS strips across, cut into bands that follow the arch so its painted
## light has vertices to live on).
func _arch_wall(x0: float, x1: float, y0: float, y1: float, o0: float, o1: float, holes: Array, sh) -> void:
	var cur := x0
	for h in holes:
		var xc: float = h[0]
		var hw: float = h[1]
		var ysl: float = h[2]
		var ysp: float = h[3]
		if xc - hw > cur + 0.01:
			fbox(cur, xc - hw, y0, y1, o0, o1, sh, 1.5)
		if ysl > y0 + 0.01:
			fbox(xc - hw, xc + hw, y0, ysl, o0, o1, sh, 1.5)
		var hs: Array = ARCH_BANDS.duplicate()
		var top := float(hs[hs.size() - 1])
		while ysp + top < y1:
			top += 6.0
			hs.append(top)
		for i in ARCH_SEGS:
			var ta := PI * float(i) / float(ARCH_SEGS)
			var tb := PI * float(i + 1) / float(ARCH_SEGS)
			var xa := xc - hw * cos(ta)
			var xb := xc - hw * cos(tb)
			var ya := ysp + hw * sin(ta)
			var yb := ysp + hw * sin(tb)
			for k in hs.size() - 1:
				var a0 := minf(ya + float(hs[k]), y1)
				var b0 := minf(yb + float(hs[k]), y1)
				var a1 := minf(ya + float(hs[k + 1]), y1) if k < hs.size() - 2 else y1
				var b1 := minf(yb + float(hs[k + 1]), y1) if k < hs.size() - 2 else y1
				if a1 - a0 < 0.02 and b1 - b0 < 0.02:
					continue
				hexa([Vector3(xa, a0, o1), Vector3(xb, b0, o1), Vector3(xb, b1, o1), Vector3(xa, a1, o1),
					Vector3(xa, a0, o0), Vector3(xb, b0, o0), Vector3(xb, b1, o0), Vector3(xa, a1, o0)], sh)
		cur = xc + hw
	if x1 > cur + 0.01:
		fbox(cur, x1, y0, y1, o0, o1, sh, 1.5)


# -------------------------------------------------------------------------------------------
# the glass: the portal's doors, lintel and lit glass, the show windows

func _glazing() -> void:
	var psh := Callable(self, "pier_col")
	var pl: Array = S.PORTAL_LAYERS
	var hw: float = pl[0][0]
	var psp := ys + S.PORTAL_SPRING_UP
	# the portal: three hot doors, a stone lintel, warm glass to the spring, the arch dimmer
	_glass(-hw, hw, ys, ys + DOOR_H, Plan.LIT_HOT, 0.95, 3, 1, 0.3, 0.1)
	fbox(-hw, hw, ys + DOOR_H, ys + DOOR_H + LINTEL_H, cc - 0.2, cc + 0.7, psh, 1.0)
	_glass(-hw, hw, ys + DOOR_H + LINTEL_H, psp, Plan.LIT, 0.85, 3, 3, 0.35, 0.45)
	_fan(0.0, hw, psp, Plan.LIT, 0.42)
	# the show windows
	var sw: float = S.SHOW_W[0]
	var ssp := ys + S.SHOW_SPRING_UP
	for sx in [-1.0, 1.0]:
		for xc in S.SHOW_C:
			var x: float = sx * float(xc)
			_glass(x - sw, x + sw, ys + S.SHOW_SILL_UP, ssp, Plan.LIT, 0.8, 2, 3, 0.4, 0.5)
			_fan(x, sw, ssp, Plan.LIT, 0.36)


## Clean lit glass on the core plane: brighter low, a few thin bars.
func _glass(x0: float, x1: float, y0: float, y1: float, col: Color, inten: float, cols: int, rows: int, boost: float, dim: float) -> void:
	var z := cc + 0.05
	b.view_origin = Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z + 1000.0)
	b.window(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), {
		"color": col, "cols": cols, "rows": rows, "bar": 0.03 / maxf(1.0, (x1 - x0) * 0.25), "intensity": inten,
		"bottom_boost": boost, "top_dim": dim, "mullion": 0.12, "fog": 0.0})


## The glass in an arch over the spring line: ARCH_SEGS vertical strips, an even dim glow.
func _fan(xc: float, hw: float, ysp: float, col: Color, inten: float) -> void:
	var z := cc + 0.05
	b.view_origin = Vector3(xc, ysp, z + 1000.0)
	for i in ARCH_SEGS:
		var ta := PI * float(i) / float(ARCH_SEGS)
		var tb := PI * float(i + 1) / float(ARCH_SEGS)
		var xa := xc - hw * cos(ta)
		var xb := xc - hw * cos(tb)
		var ya := ysp + hw * sin(ta)
		var yb := ysp + hw * sin(tb)
		b.window(Vector3(xa, ysp, z), Vector3(xb, ysp, z), Vector3(xb, yb, z), Vector3(xa, ya, z), {
			"color": col, "cols": 1, "rows": 1, "bar": 0.0, "intensity": inten,
			"bottom_boost": 0.0, "top_dim": 0.0, "mullion": 0.0, "fog": 0.0})


# -------------------------------------------------------------------------------------------
# the sign over the portal

func _sign() -> void:
	var pl: Array = S.PORTAL_LAYERS
	var of: float = float(pl[pl.size() - 1][1])
	var crown: float = ys + S.PORTAL_SPRING_UP + float(pl[pl.size() - 1][0])
	var y0 := crown + 2.0
	var y1 := S.arc_top() - 2.0
	var w0 := S.PORTAL_X - 1.0
	fbox(-w0, w0, y0, y1, of - 0.2, of + 0.5, Callable(self, "band_col"), 2.0)
	var h := S.STORE_SIGN_H
	var opts := {"wide": 1.1, "track": 0.24}
	var w := Letters.width(S.STORE_NAME, h, opts)
	var maxw := w0 * 2.0 - 4.0
	if w > maxw:
		h *= maxw / w
		w = maxw
	var base := y0 + (y1 - y0 - h) * 0.5
	var z := of + 0.5
	_halo(Vector3(0.0, base + h * 0.5, z + 0.04), w * 0.5, h * 0.5 + 0.6, 2.5, 0.38)
	b.view_origin = Vector3(0, base, z + 1000.0)
	Letters.emit(b, S.STORE_NAME, Vector3(0.0, base, z + 0.1), Vector3(0, 0, 1), h, Plan.LIT_HOT, opts)
	print("[station store] sign %s: letters %.1f m tall, %.1f m wide" % [S.STORE_NAME, h, w])


## A soft warm halo on a front plane z round a lit rectangle (centre, half width, half height).
func _halo(cen: Vector3, hw: float, hv: float, m: float, alpha: float) -> void:
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, alpha)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var z := cen.z
	b.view_origin = Vector3(cen.x, cen.y, z + 1000.0)
	var inner := [Vector3(cen.x - hw, cen.y - hv, z), Vector3(cen.x + hw, cen.y - hv, z), Vector3(cen.x + hw, cen.y + hv, z), Vector3(cen.x - hw, cen.y + hv, z)]
	var outer := [Vector3(cen.x - hw - m, cen.y - hv - m, z), Vector3(cen.x + hw + m, cen.y - hv - m, z), Vector3(cen.x + hw + m, cen.y + hv + m, z), Vector3(cen.x - hw - m, cen.y + hv + m, z)]
	b.overlay_poly(PackedVector3Array(inner), [warm, warm, warm, warm], 1.0, 0.0)
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)


# -------------------------------------------------------------------------------------------
# the doorstep and its railing

func _doorstep() -> void:
	var psh := Callable(self, "pier_col")
	var pl: Array = S.PORTAL_LAYERS
	var of: float = float(pl[pl.size() - 1][1])
	var dw: float = S.DOORSTEP[0]
	var o0 := float(pl[1][1]) + 0.1
	var o1 := of + float(S.DOORSTEP[1])
	fbox(-dw, dw, ys - 2.0, ys, o0, o1, Callable(self, "step_col"), 1.5)
	for sx in [-1.0, 1.0]:
		for cx in [6.0, 17.0]:
			var a: float = sx * (cx - 2.0)
			var e: float = sx * (cx + 2.0)
			fbox(minf(a, e), maxf(a, e), ys - 9.0, ys - 2.0, of - 0.1, of + 2.5, psh, 1.5)
			fbox(minf(a, e), maxf(a, e), ys - 5.0, ys - 2.0, of + 2.5, of + 4.2, psh, 1.5)
	# the railing on the open edges, joined at the corners, from the portal's front to its front
	var x := dw - 0.15
	var oe := o1 - 0.15
	b.railing(PackedVector3Array([Vector3(-x, ys, of + 0.05), Vector3(-x, ys, oe), Vector3(x, ys, oe), Vector3(x, ys, of + 0.05)]),
		RAIL_COL, {"height": 1.1, "spacing": 1.6, "post_w": 0.09, "rail_w": 0.1, "rail_h": 0.08})


func step_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return _store_lit(Plan.DEEP.lerp(Plan.WALL, 0.35), p, n)
	return pier_col(p, n)


# -------------------------------------------------------------------------------------------
# the pier front

func _pier_front() -> void:
	var y0 := S.pier_y0()
	var y1 := S.pier_y1()
	var w := S.TOWER_X
	var n := S.PIER_N
	var p := w * 2.0 / float(n)
	var pw := S.PIER_W
	var fsh := Callable(self, "flute_col")
	for i in n + 1:
		var x := -w + p * float(i)
		var a := maxf(x - pw * 0.5, -w)
		var e := minf(x + pw * 0.5, w)
		# face 1: t = -x
		pier(1, -e, -a, cc, hh, y0, y1)
	for i in n:
		var ga := -w + p * float(i) + pw * 0.5
		var gb := -w + p * float(i + 1) - pw * 0.5
		var tc := -(ga + gb) * 0.5
		var gw := gb - ga
		var lit: Array = []
		for lb in S.LIT_BAYS:
			if int(lb[0]) == i:
				lit = [y0 + float(lb[1]), y0 + float(lb[1]) + float(lb[2])]
		if lit.is_empty():
			dark_run(1, tc, cc, y0, y1, gw)
		else:
			dark_run(1, tc, cc, y0, lit[0], gw)
			lit_run(1, tc, cc, lit[0], lit[1], gw)
			dark_run(1, tc, cc, lit[1], y1, gw)
		for f in S.TRANSOMS:
			var yt := lerpf(y0, y1, float(f))
			fbox(ga, gb, yt - 0.4, yt + 0.4, cc - 0.2, cc + 0.5, fsh, 4.0)
