extends RefCounted
## Scene "police", part "decks": everything standing ON the four wing roofs, the landing decks of
## the flying patrol cruisers (deck 1 command, 2 and 4 patrol, 3 transport).
##
## FORM (one family, built by _deck(side) in a local frame):
##   a = along the core face (the viewer's right when looking at the hangar from outside),
##   o = outward from the axis (o = HALF_CORE at the core face, WING_OUT at the wing's end),
##   y = world height. _p(side, a, o, y) maps to world.
##   - THE HOOD: a hooded portal standing in front of the core wall: two massive cheeks and a thick
##     lintel slab, HOOD_OUT proud; inside it the hangar mouth, a clean warm lit plane just in front
##     of the core wall (three thin door tracks, brighter at the floor).
##   - THE CANOPY: one thick cantilevered slab over the inner deck, CANOPY_OUT from the core wall,
##     its underside splayed up toward the tip; the soffit catches the hangar's light.
##   - THE NUMERAL: Plan.DECK_NO[side] as lit strokes on the core wall beside the wing (the plain
##     panel between the wing's edge and the core's corner), with its falloff on the stone.
##   - THE PARAPET: one solid low wall along the three open edges, joined corners.
##   - LANDING LAMPS: two blunt stone blocks at the outer corners, one lit face each.
##   - Deck 3 (transport) has the larger mouth; deck 1 (command) carries a control cab on its canopy.
## LIGHT: painted only (tower/light.gd area sources, additive spill grids just in front of faces).
## KEEP-OUTS: the deck floor (the wing's roof slab) is the body's; nothing here rises more than
## Plan.DECK_H above Plan.deck_y(side) or leaves the wing's footprint, except the numeral and its
## falloff, which sit on Plan.hangar_clear(side) on the core's face.
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://police/plan.gd")
const PKit = preload("res://police/kit.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")
const Letters = preload("res://press/letters.gd")

const HOOD_OUT := 4.5       ## how far the hood stands proud of the core wall
const LINTEL_H := 4.0       ## the lintel slab above the mouth
const CANOPY_TOP := 21.8    ## the canopy's top above the deck (inside Plan.HANGAR_CLEAR_H)
const CANOPY_OUT := 12.0    ## the canopy's reach from the core wall
const CANOPY_T0 := 3.4      ## its thickness at the wall ...
const CANOPY_T1 := 2.0      ## ... and at its tip (the underside splays up toward the tip)
const CAB_H := 3.2          ## deck 1's control cab on the canopy
const PARAPET_T := 0.7      ## parapet thickness
const LAMP_W := 3.6         ## the landing lamp blocks: plan size ...
const LAMP_H := 4.2         ## ... and height above the deck
const NUM_H := 10.0         ## the numeral's height
const NUM_A := 26.0         ## its centre along the core face (on the panel beside the wing)

var b
var k


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0              # the open world fogs it like every building; the design scene has no fog
	k = PKit.new(b)
	for side in Plan.SIDES:
		_deck(side)


# =====================================================================================
# the local frame
# =====================================================================================

## Plan direction of a (the viewer's right looking at the core face from outside).
static func _right(side: String) -> Vector2:
	var v := Plan.side_dir(side)
	return Vector2(-v.y, v.x)


## World point of (a, o, y) on side.
static func _p(side: String, a: float, o: float, y: float) -> Vector3:
	var q := Plan.side_dir(side) * o + _right(side) * a
	return Vector3(q.x, y, -q.y)


## World direction of the local a axis.
static func _rw(side: String) -> Vector3:
	var r := _right(side)
	return Vector3(r.x, 0.0, -r.y)


## A closed box given in the local frame (a0..a1, y0..y1, o0..o1).
func _lbox(side: String, a0: float, a1: float, y0: float, y1: float, o0: float, o1: float, sh = null) -> void:
	var p0 := Plan.side_dir(side) * o0 + _right(side) * a0
	var p1 := Plan.side_dir(side) * o1 + _right(side) * a1
	k.box(minf(p0.x, p1.x), maxf(p0.x, p1.x), y0, y1, minf(p0.y, p1.y), maxf(p0.y, p1.y), sh)


## The mouth's size on this side: [width, height].
static func mouth(side: String) -> Vector2:
	if side == "n":
		return Vector2(Plan.HANGAR_W + 3.0, Plan.HANGAR_H + 1.0)
	return Vector2(Plan.HANGAR_W, Plan.HANGAR_H)


## The mouth's brightness: deck 1 faces the home camera and stays under the door and the head.
static func mouth_i(side: String) -> float:
	return 0.78 if side == "s" else 1.0


# =====================================================================================
# one deck
# =====================================================================================

func _deck(side: String) -> void:
	var y := Plan.deck_y(side)
	var oc := Plan.HALF_CORE
	var oe := Plan.WING_OUT
	var hw := Plan.WING_HALF_W
	var pt := PARAPET_T
	var nw := Plan.side_n(side)
	var rw := _rw(side)
	var m := mouth(side)
	var mw := m.x * 0.5
	var hood_top := y + m.y + LINTEL_H
	var inten := mouth_i(side)

	# ---- the light sources -------------------------------------------------------------------
	var mouth_src := Light.area(_p(side, 0.0, oc + 0.1, y + m.y * 0.5), nw, rw * mw, Vector3.UP * m.y * 0.5,
		1.5 * inten, 9.0, Vector2(0.7, 0.2))
	var lamp_srcs: Array = []
	var lamp_o := oe - pt - LAMP_W * 0.5
	for s in [-1.0, 1.0]:
		var fa: float = s * (hw - pt - LAMP_W)
		lamp_srcs.append(Light.area(_p(side, fa - s * 0.05, lamp_o, y + LAMP_H - 1.0), -rw * s, nw * 0.85,
			Vector3.UP * 0.6, 1.1, 3.2, Vector2.ZERO, 0.3))
	var floor_srcs: Array = [mouth_src] + lamp_srcs

	# ---- the hood: two cheeks and the lintel across them, wall to wall between the parapets -----
	var hx := hw - pt
	for s in [-1.0, 1.0]:
		var a0: float = s * mw
		var a1: float = s * hx
		_lbox(side, minf(a0, a1), maxf(a0, a1), y, y + m.y, oc, oc + HOOD_OUT, k.pier())
	_lbox(side, -hx, hx, y + m.y, hood_top, oc, oc + HOOD_OUT, k.pier())
	# the painted edge light on the hood's two outer front corners and along its top front edge
	var ew := PKit.EDGE_W
	var eo := PKit.EDGE_O
	for s in [-1.0, 1.0]:
		var e0: float = s * (hx - ew)
		var e1: float = s * hx
		_lbox(side, minf(e0, e1), maxf(e0, e1), y, hood_top, oc + HOOD_OUT - ew, oc + HOOD_OUT + eo, k.edge())
	_lbox(side, -hx + ew, hx - ew, hood_top - ew * 0.6, hood_top, oc + HOOD_OUT - ew, oc + HOOD_OUT + eo, k.edge())
	# the mouth: a clean warm plane just in front of the core wall, three door tracks
	var bl := _p(side, -mw, oc + 0.1, y)
	var br := _p(side, mw, oc + 0.1, y)
	var up := Vector3.UP * m.y
	b.view_origin = (bl + br) * 0.5 + nw * 1000.0
	b.window(bl, br, br + up, bl + up, {"color": Plan.LIT, "cols": 4, "rows": 1, "bar": 0.006,
		"intensity": 0.95 * inten, "bottom_boost": 0.55, "top_dim": 0.35, "mullion": 0.35, "fog": 0.0})
	# its light on the cheeks' inner faces and on the lintel's soffit
	for s in [-1.0, 1.0]:
		var cn: Vector3 = -rw * float(s)
		_spill(_p(side, s * mw, oc + 0.1, y), nw * (HOOD_OUT - 0.1), Vector3.UP * m.y, 6, 12, cn, [mouth_src], 1.0)
	_spill(_p(side, -mw, oc + 0.1, y + m.y), rw * m.x, nw * (HOOD_OUT - 0.1), 24, 5, Vector3.DOWN, [mouth_src], 1.0)

	# ---- the canopy: a thick slab from the core wall, underside splayed up toward the tip -----
	var cy1 := y + CANOPY_TOP
	var cy0 := cy1 - CANOPY_T0
	var cyt := cy1 - CANOPY_T1
	var ca := hw - 0.5
	_canopy(side, -ca, ca, oc, oc + CANOPY_OUT, cy0, cyt, cy1)
	# its soffit catches the hangar's light and the lit floor below
	var bounce := Light.area(_p(side, 0.0, oc + HOOD_OUT + 4.0, y + 0.1), Vector3.UP, rw * mw, nw * 4.0, 0.55, 9.0, Vector2(0.5, 0.5))
	var slope := Vector2(CANOPY_OUT, cyt - cy0).normalized()
	var nb := (nw * slope.y - Vector3.UP * slope.x).normalized()
	_spill(_p(side, -ca, oc + HOOD_OUT, cy0 + (cyt - cy0) * HOOD_OUT / CANOPY_OUT), rw * (2.0 * ca),
		_p(side, 0.0, oc + CANOPY_OUT, cyt) - _p(side, 0.0, oc + HOOD_OUT, cy0 + (cyt - cy0) * HOOD_OUT / CANOPY_OUT),
		32, 8, nb, [mouth_src, bounce], 1.0)
	if side == "s":
		_cab(side, oc, cy1)

	# ---- the parapet: the two side edges and the outer edge, joined at the corners -------------
	var ph := y + Plan.PARAPET_H
	_lbox(side, -hw, -hw + pt, y, ph, oc, oe - pt)
	_lbox(side, hw - pt, hw, y, ph, oc, oe - pt)
	_lbox(side, -hw, hw, y, ph, oe - pt, oe)
	# its inner faces take the lamps' light (and a little of the mouth's)
	_spill(_p(side, -hw + pt, oe - pt, y), rw * (2.0 * (hw - pt)), Vector3.UP * Plan.PARAPET_H, 40, 2, -nw, floor_srcs, 1.0)
	for s in [-1.0, 1.0]:
		_spill(_p(side, s * (hw - pt), oc, y), nw * (oe - pt - oc), Vector3.UP * Plan.PARAPET_H, 26, 2, -rw * float(s), floor_srcs, 1.0)

	# ---- the landing lamps: two blunt blocks in the outer corners, one lit face each -----------
	for s in [-1.0, 1.0]:
		var la: float = s * (hw - pt)
		var lb: float = s * (hw - pt - LAMP_W)
		_lbox(side, minf(la, lb), maxf(la, lb), y, y + LAMP_H, oe - pt - LAMP_W, oe - pt, k.pier())
		var fn: Vector3 = -rw * float(s)
		var p0 := _p(side, lb - s * 0.05, lamp_o + s * 0.85, y + LAMP_H - 1.6)
		var p1 := _p(side, lb - s * 0.05, lamp_o - s * 0.85, y + LAMP_H - 1.6)
		var lu := Vector3.UP * 1.2
		b.view_origin = (p0 + p1) * 0.5 + fn * 1000.0
		b.window(p0, p1, p1 + lu, p0 + lu, {"color": Plan.LIT_HOT, "cols": 1, "rows": 1, "bar": 0.0,
			"intensity": 1.0, "bottom_boost": 0.3, "top_dim": 0.1, "mullion": 0.0, "fog": 0.0})

	# ---- the floor light: the hangar's glow falls out onto the deck, the lamps' pools ----------
	_spill(_p(side, -hw + pt, oc, y), rw * (2.0 * (hw - pt)), nw * (oe - pt - oc), 44, 26, Vector3.UP, floor_srcs, 1.0, 0.05)

	# ---- the numeral, on the core wall beside the wing ---------------------------------------
	_numeral(side, y)


## The command deck's control cab: a plain blunt box on the canopy with one dark glass slot.
func _cab(side: String, oc: float, cy1: float) -> void:
	var o0 := oc + 4.0
	var o1 := oc + 9.0
	_lbox(side, -5.0, 5.0, cy1, cy1 + CAB_H, o0, o1, k.pier())
	var nw := Plan.side_n(side)
	var g0 := _p(side, -4.0, o1 + 0.05, cy1 + 1.3)
	var g1 := _p(side, 4.0, o1 + 0.05, cy1 + 1.3)
	var gu := Vector3.UP * 1.0
	b.quad(g0, g1, g1 + gu, g0 + gu, Plan.GLASS_DARK, nw)


## The deck's numeral: lit strokes on the core wall's plain panel beside the wing (the viewer's
## right), with a soft falloff on the stone round them. No plate behind it.
func _numeral(side: String, y: float) -> void:
	var nw := Plan.side_n(side)
	var rw := _rw(side)
	var oc := Plan.HALF_CORE
	var txt: String = Plan.DECK_NO[side]
	var base_y := y + 5.5
	var opts := {"wide": 1.0}
	var wdt := Letters.width(txt, NUM_H, opts)
	Letters.emit(b, txt, _p(side, NUM_A, oc + 0.16, base_y), nw, NUM_H, Plan.LIT.lerp(Plan.LIT_HOT, 0.65), opts)
	# the stroke rectangles in the panel's (a, y) plane, for the falloff
	var rects: Array = []
	for poly: PackedVector2Array in Letters.shapes(txt, NUM_H, opts):
		var r := Rect2(poly[0], Vector2.ZERO)
		for v in poly:
			r = r.expand(v)
		r.position += Vector2(NUM_A - wdt * 0.5, base_y)
		rects.append(r)
	var a0 := Plan.WING_HALF_W + 0.1
	var a1 := Plan.HALF_CORE - 0.1
	var nu := int((a1 - a0) / 0.4)
	var nv := int(Plan.HANGAR_CLEAR_H / 0.4)
	var grid: Array = []
	for j in nv + 1:
		var row: Array = []
		for i in nu + 1:
			var a := a0 + (a1 - a0) * float(i) / float(nu)
			var yy := y + Plan.HANGAR_CLEAR_H * float(j) / float(nv)
			var kk := 0.0
			for r: Rect2 in rects:
				var dx := maxf(maxf(r.position.x - a, a - r.end.x), 0.0)
				var dy := maxf(maxf(r.position.y - yy, yy - r.end.y), 0.0)
				var d := sqrt(dx * dx + dy * dy)
				var f := 1.0 / (1.0 + (d / 0.9) * (d / 0.9))
				kk = maxf(kk, 0.4 * f * f * (1.0 - smoothstep(2.0, 3.5, d)))
			row.append([_p(side, a, oc + 0.06, yy), kk])
		grid.append(row)
	_grid(grid, nu, nv, nw)


# =====================================================================================
# painted light helpers
# =====================================================================================

## An additive spill grid: origin + u * [0..1] + v * [0..1], nu x nv cells, lifted `lift` in front
## of the face with normal n; each vertex carries the warm light of srcs (tower/light.gd) there.
func _spill(origin: Vector3, u: Vector3, v: Vector3, nu: int, nv: int, n: Vector3, srcs: Array, gain := 1.0, lift := 0.04) -> void:
	var grid: Array = []
	for j in nv + 1:
		var row: Array = []
		for i in nu + 1:
			var p := origin + u * (float(i) / nu) + v * (float(j) / nv)
			row.append([p + n * lift, Light.k_at(srcs, p, n) * gain])
		grid.append(row)
	_grid(grid, nu, nv, n)


## Draw a grid of [point, k] as additive warm quads (skips dark cells).
func _grid(grid: Array, nu: int, nv: int, n: Vector3) -> void:
	var w := Light.WARM
	for j in nv:
		for i in nu:
			var q := [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
			var mx := 0.0
			for e in q:
				mx = maxf(mx, float(e[1]))
			if mx < 0.004:
				continue
			var pts := PackedVector3Array()
			var cs: Array = []
			for e in q:
				pts.append(e[0])
				cs.append(Color(w.r, w.g, w.b, clampf(float(e[1]), 0.0, 0.92)))
			b.view_origin = pts[0] + n * 1000.0
			b.glow_poly(pts, cs, 1.0, 1.0)


## The canopy as a closed prism: section (o, y) wall-bottom yb0 at o0, tip-bottom yb1 at o1, top yt,
## extruded along a from a0 to a1.
func _canopy(side: String, a0: float, a1: float, o0: float, o1: float, yb0: float, yb1: float, yt: float) -> void:
	var nw := Plan.side_n(side)
	var rw := _rw(side)
	var sh: Callable = k.wall()
	# bottom (splayed): normal perpendicular to the slope, pointing down and a little out
	var slope := Vector2(o1 - o0, yb1 - yb0).normalized()      # (o, y) along the soffit
	var nb := nw * slope.y - Vector3.UP * slope.x
	nb = nb.normalized()
	b.quad(_p(side, a0, o0, yb0), _p(side, a1, o0, yb0), _p(side, a1, o1, yb1), _p(side, a0, o1, yb1), sh, nb)
	b.quad(_p(side, a0, o0, yt), _p(side, a1, o0, yt), _p(side, a1, o1, yt), _p(side, a0, o1, yt), Plan.DEEP, Vector3.UP)
	b.quad(_p(side, a0, o1, yb1), _p(side, a1, o1, yb1), _p(side, a1, o1, yt), _p(side, a0, o1, yt), sh, nw)
	b.quad(_p(side, a0, o0, yb0), _p(side, a1, o0, yb0), _p(side, a1, o0, yt), _p(side, a0, o0, yt), sh, -nw)
	for e in [[a0, -1.0], [a1, 1.0]]:
		var a: float = e[0]
		var pts := PackedVector3Array([_p(side, a, o0, yb0), _p(side, a, o1, yb1), _p(side, a, o1, yt), _p(side, a, o0, yt)])
		b.poly(pts, sh, rw * float(e[1]))
