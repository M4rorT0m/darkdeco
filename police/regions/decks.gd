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
## the house railing (police_detail_pass): a flat bar on short blocks above the parapet
const RAIL_GAP := 0.4       ## shadow slot between the parapet's top and the rail
const RAIL_T := 0.25        ## the rail's thickness ...
const RAIL_W := 0.35        ## ... and width
const RAIL_BLOCK := 0.5     ## the blocks carrying it: length ...
const RAIL_STEP := 4.0      ## ... and spacing (about)
## the painted landing marks: unlit pale stone (the floor's DEEP toward the edge light)
const MARK := Color(0.193, 0.252, 0.276)   ## = Plan.DEEP.lerp(Plan.EDGE, 0.35) (#313f46)
const MAST_H := 6.6         ## the signal mast's post (its lamp box sits on it, 2.4 m)
const BOARD_COL := Color("#8a5834")   ## the dispatch board's dim dots
const BOARD := {
	"s": ["C01 OUT", "C04 IN", "C07 RDY"],
	"e": ["C14 OUT", "C09 IN", "C22 RDY"],
	"n": ["T03 IN", "T05 OUT", "H01 RDY"],
	"w": ["C31 OUT", "C28 RDY", "C35 IN"],
}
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
	# one lamp block in the outer corner on +a; the signal mast stands in the corner on -a
	var fa := hw - pt - LAMP_W
	lamp_srcs.append(Light.area(_p(side, fa - 0.05, lamp_o, y + LAMP_H - 1.0), -rw, nw * 0.85,
		Vector3.UP * 0.6, 1.1, 3.2, Vector2.ZERO, 0.3))
	lamp_srcs.append(_mast(side, y))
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
	# a shadow joint along the lintel's foot, across the hood's front
	var jo := oc + HOOD_OUT + 0.02
	b.quad(_p(side, -hx + ew, jo, y + m.y), _p(side, hx - ew, jo, y + m.y), _p(side, hx - ew, jo, y + m.y + 0.35),
		_p(side, -hx + ew, jo, y + m.y + 0.35), Plan.DEEP, nw)
	# the dispatch board, cantilevered from the cheek opposite the numeral
	_board(side, y, mw, hx)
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

	# the house railing on it, and a shadow joint along its outer faces
	_railing(side, y)

	# ---- the landing lamp: a blunt block in the outer corner on +a, one lit face ---------------
	var la := hw - pt
	var lb := hw - pt - LAMP_W
	_lbox(side, lb, la, y, y + LAMP_H, oe - pt - LAMP_W, oe - pt, k.pier())
	var p0 := _p(side, lb - 0.05, lamp_o + 0.85, y + LAMP_H - 1.6)
	var p1 := _p(side, lb - 0.05, lamp_o - 0.85, y + LAMP_H - 1.6)
	var lu := Vector3.UP * 1.2
	b.view_origin = (p0 + p1) * 0.5 - rw * 1000.0
	b.window(p0, p1, p1 + lu, p0 + lu, {"color": Plan.LIT_HOT, "cols": 1, "rows": 1, "bar": 0.0,
		"intensity": 1.0, "bottom_boost": 0.3, "top_dim": 0.1, "mullion": 0.0, "fog": 0.0})

	# ---- the working floor: painted landing marks, the gear against the side parapets ----------
	_floor_marks(side, y)
	_gear(side, y)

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
	var polys := _num_polys(txt, NUM_H)
	var wdt := _polys_w(polys)
	_emit_polys(polys, _p(side, NUM_A - wdt * 0.5, oc + 0.16, base_y), rw, Vector3.UP, nw, Plan.LIT.lerp(Plan.LIT_HOT, 0.65))
	# the stroke rectangles in the panel's (a, y) plane, for the falloff
	var rects: Array = []
	for poly: PackedVector2Array in polys:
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


## The numeral's strokes as convex 2D polygons (x right from 0, y up from the baseline). "1" is a
## plain bar (the font's flagged 1 read like an arrow from above).
## foot: give the "1" a base bar (on the floor, where a plain bar would read as the centre line).
static func _num_polys(txt: String, h: float, foot := false) -> Array:
	if txt == "1":
		var w := 0.2 * h
		if foot:
			var fw := 0.62 * h
			var fh := 0.17 * h
			var x0 := (fw - w) * 0.5
			return [PackedVector2Array([Vector2(0, 0), Vector2(fw, 0), Vector2(fw, fh), Vector2(0, fh)]),
				PackedVector2Array([Vector2(x0, fh), Vector2(x0 + w, fh), Vector2(x0 + w, h), Vector2(x0, h)])]
		return [PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])]
	return Letters.shapes(txt, h, {"wide": 1.0})


static func _polys_w(polys: Array) -> float:
	var w := 0.0
	for poly: PackedVector2Array in polys:
		for v in poly:
			w = maxf(w, v.x)
	return w


## Draw 2D polygons on a plane: left baseline point `anchor`, axes right / up, face normal n.
func _emit_polys(polys: Array, anchor: Vector3, right: Vector3, up: Vector3, n: Vector3, col) -> void:
	for poly: PackedVector2Array in polys:
		var pts := PackedVector3Array()
		for v in poly:
			pts.append(anchor + right * v.x + up * v.y)
		if pts.size() == 4:
			b.quad(pts[0], pts[1], pts[2], pts[3], col, n)
		else:
			b.poly(pts, col, n)


# =====================================================================================
# detail: railing, floor marks, gear, signal mast, dispatch board
# =====================================================================================

## The rail's stone: the pier stone leaning toward the edge light, its TOP light too (so the rail
## reads as one thin light line); its underside DEEP.
func _rail_col(p: Vector3, n: Vector3) -> Color:
	if n.y < -0.5:
		return Plan.DEEP
	if n.y > 0.5:
		return Plan.stone_col(Plan.PIER, p, Vector3(0, 0, 1)).lerp(Plan.EDGE, 0.6)
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.55)


## A local box whose top is drawn with the shade too (k.box paints tops DEEP).
func _rbox(side: String, a0: float, a1: float, y0: float, y1: float, o0: float, o1: float, sh: Callable) -> void:
	var p0 := Plan.side_dir(side) * o0 + _right(side) * a0
	var p1 := Plan.side_dir(side) * o1 + _right(side) * a1
	var x0 := minf(p0.x, p1.x)
	var x1 := maxf(p0.x, p1.x)
	var d0 := minf(p0.y, p1.y)
	var d1 := maxf(p0.y, p1.y)
	k.box(x0, x1, y0, y1, d0, d1, sh, false, true)
	b.quad(Vector3(x0, y1, -d0), Vector3(x1, y1, -d0), Vector3(x1, y1, -d1), Vector3(x0, y1, -d1), sh, Vector3.UP)


## The house railing on the parapet's three runs: a flat bar RAIL_GAP above the parapet on short
## blunt blocks about every RAIL_STEP, joined at the outer corners, ending on a block at the
## hood's front on each side; plus a shadow joint along the parapet's outer faces.
func _railing(side: String, y: float) -> void:
	var sh := Callable(self, "_rail_col")
	var pt := PARAPET_T
	var hw := Plan.WING_HALF_W
	var oe := Plan.WING_OUT
	var ph := y + Plan.PARAPET_H
	var ry0 := ph + RAIL_GAP
	var ry1 := ry0 + RAIL_T
	var rh := RAIL_W * 0.5
	var bh := RAIL_BLOCK * 0.5
	var ac := hw - pt * 0.5                    # the side runs' centre line
	var occ := oe - pt * 0.5                   # the outer run's centre line
	var o_start := Plan.HALF_CORE + HOOD_OUT
	# the side runs: from the hood's front to the outer rail
	for s in [-1.0, 1.0]:
		var c: float = s * ac
		_rbox(side, c - rh, c + rh, ry0, ry1, o_start, occ - rh, sh)
		var n := maxi(1, int(round((occ - o_start - bh) / RAIL_STEP)))
		for i in n + 1:
			var o := lerpf(o_start + bh, occ, float(i) / float(n))
			_lbox(side, c - rh, c + rh, ph, ry0, o - bh, o + bh, k.pier())
	# the outer run, corner to corner (the corner blocks belong to the side runs)
	_rbox(side, -ac - rh, ac + rh, ry0, ry1, occ - rh, occ + rh, sh)
	var no := maxi(2, int(round(2.0 * ac / RAIL_STEP)))
	for i in range(1, no):
		var a := lerpf(-ac, ac, float(i) / float(no))
		_lbox(side, a - bh, a + bh, ph, ry0, occ - rh, occ + rh, k.pier())
	# a shallow shadow joint along the parapet's outer faces
	var nw := Plan.side_n(side)
	var rw := _rw(side)
	var j0 := y + 0.45
	var j1 := y + 0.7
	b.quad(_p(side, -hw, oe + 0.02, j0), _p(side, hw, oe + 0.02, j0), _p(side, hw, oe + 0.02, j1), _p(side, -hw, oe + 0.02, j1), Plan.DEEP, nw)
	for s in [-1.0, 1.0]:
		var a: float = s * (hw + 0.02)
		b.quad(_p(side, a, Plan.HALF_CORE, j0), _p(side, a, oe, j0), _p(side, a, oe, j1), _p(side, a, Plan.HALF_CORE, j1), Plan.DEEP, rw * float(s))


## A flat painted mark on the deck floor (unlit pale stone), a0..a1 x o0..o1.
func _mark(side: String, y: float, a0: float, a1: float, o0: float, o1: float) -> void:
	var yy := y + 0.03
	b.quad(_p(side, a0, o0, yy), _p(side, a1, o0, yy), _p(side, a1, o1, yy), _p(side, a0, o1, yy), MARK, Vector3.UP)


## A rectangular outline of width w on the floor.
func _mark_frame(side: String, y: float, a0: float, a1: float, o0: float, o1: float, w: float) -> void:
	_mark(side, y, a0, a1, o0, o0 + w)
	_mark(side, y, a0, a1, o1 - w, o1)
	_mark(side, y, a0, a0 + w, o0 + w, o1 - w)
	_mark(side, y, a1 - w, a1, o0 + w, o1 - w)


## The landing marks: two pads with a broad outline (deck 3: one heavy-lift square), a centre line
## from the mouth, the deck's numeral large near the outer edge (reading from outside, above).
func _floor_marks(side: String, y: float) -> void:
	var o_hood := Plan.HALF_CORE + HOOD_OUT
	var num_h := 5.5
	var base_o := 54.6
	if side == "n":
		# heavy lift: one large square pad with an inner outline, a short lead-in line
		_mark_frame(side, y, -6.5, 6.5, 37.0, 49.0, 0.6)
		_mark_frame(side, y, -4.6, 4.6, 38.9, 47.1, 0.3)
		_mark(side, y, -0.2, 0.2, o_hood + 0.5, 37.0)
		num_h = 4.8
	else:
		for c in [-8.0, 8.0]:
			_mark_frame(side, y, c - 2.5, c + 2.5, 40.0, 49.0, 0.45)
		_mark(side, y, -0.2, 0.2, o_hood + 0.5, 46.6)
	var polys := _num_polys(Plan.DECK_NO[side], num_h, true)
	var w := _polys_w(polys)
	var nw := Plan.side_n(side)
	_emit_polys(polys, _p(side, -w * 0.5, base_o, y + 0.03), _rw(side), -nw, Vector3.UP, MARK)
	# two bollards at each pad's head
	var heads: Array = [[-7.2, 7.2]] if side == "n" else [[-10.0, -6.0], [6.0, 10.0]]
	for pair in heads:
		for a in pair:
			_lbox(side, float(a) - 0.25, float(a) + 0.25, y, y + 0.8, 49.6, 50.1, k.pier())


## The gear, in two clusters against the side parapets (the pads and the centre line stay clear):
## on +a a fuel pump block with its hose reel drum and a tool cabinet; on -a a stack of crates and
## a low trolley (deck 3: a parked hoist block instead of the trolley).
func _gear(side: String, y: float) -> void:
	var ai := Plan.WING_HALF_W - PARAPET_T          # the side parapets' inner faces (|a|)
	# +a: fuel pump, hose reel, tool cabinet
	_lbox(side, ai - 1.2, ai, y, y + 2.0, 39.0, 40.2, k.pier())
	_drum(side, ai - 1.1, ai - 0.15, 41.2, y + 0.75, 0.7)
	_lbox(side, ai - 0.8, ai, y, y + 2.2, 36.0, 38.0, k.pier())
	# -a: crates
	_lbox(side, -ai, -ai + 1.6, y, y + 1.2, 42.0, 43.6, k.wall())
	_lbox(side, -ai + 0.1, -ai + 1.5, y + 1.2, y + 2.3, 42.1, 43.5, k.wall())
	_lbox(side, -ai, -ai + 1.4, y, y + 1.1, 43.8, 45.2, k.wall())
	if side == "n":
		_lbox(side, -ai, -ai + 3.0, y, y + 2.6, 46.0, 49.0, k.pier())
		_lbox(side, -ai + 0.7, -ai + 2.3, y + 2.6, y + 3.6, 46.7, 48.3, k.pier())
	else:
		# the low trolley: two runner blocks and its bed
		_lbox(side, -ai + 0.3, -ai + 1.5, y, y + 0.25, 37.0, 37.4, k.pier())
		_lbox(side, -ai + 0.3, -ai + 1.5, y, y + 0.25, 39.0, 39.4, k.pier())
		_lbox(side, -ai + 0.3, -ai + 1.5, y + 0.25, y + 0.65, 36.9, 39.5, k.pier())


## A drum lying along a (an octagonal prism), a0..a1, centre at (o, yc), radius r.
func _drum(side: String, a0: float, a1: float, o: float, yc: float, r: float) -> void:
	var nw := Plan.side_n(side)
	var rw := _rw(side)
	var sh: Callable = k.pier()
	var ring0 := PackedVector3Array()
	var ring1 := PackedVector3Array()
	for i in 8:
		var t := TAU * (float(i) + 0.5) / 8.0
		ring0.append(_p(side, a0, o + cos(t) * r, yc + sin(t) * r))
		ring1.append(_p(side, a1, o + cos(t) * r, yc + sin(t) * r))
	for i in 8:
		var j := (i + 1) % 8
		var t := TAU * (float(i) + 1.0) / 8.0
		var n := (nw * cos(t) + Vector3.UP * sin(t)).normalized()
		b.quad(ring0[i], ring0[j], ring1[j], ring1[i], sh, n)
	b.poly(ring0, sh, -rw)
	b.poly(ring1, sh, rw)


## The signal mast in the outer corner on -a: a blunt post carrying a box with two stacked lamp
## faces turned out to the approaching cruisers (upper lit amber, lower dark). Returns the light
## source that paints its foot (parapet and floor). Deck 3 (north face, over budget) is dim.
func _mast(side: String, y: float) -> Dictionary:
	var ai := Plan.WING_HALF_W - PARAPET_T
	var oi := Plan.WING_OUT - PARAPET_T
	var nw := Plan.side_n(side)
	var rw := _rw(side)
	var dim := 0.45 if side == "n" else 1.0
	_lbox(side, -ai, -ai + 1.0, y, y + MAST_H, oi - 1.0, oi, k.pier())
	_lbox(side, -ai, -ai + 1.6, y + MAST_H, y + MAST_H + 2.4, oi - 1.6, oi, k.pier())
	var fo := oi + 0.04
	var l0 := _p(side, -ai + 0.25, fo, y + MAST_H + 1.35)
	var l1 := _p(side, -ai + 1.35, fo, y + MAST_H + 1.35)
	var lu := Vector3.UP * 0.8
	b.view_origin = (l0 + l1) * 0.5 + nw * 1000.0
	b.window(l0, l1, l1 + lu, l0 + lu, {"color": Plan.LIT_HOT, "cols": 1, "rows": 1, "bar": 0.0,
		"intensity": dim, "bottom_boost": 0.2, "top_dim": 0.1, "mullion": 0.0, "fog": 0.0})
	var d0 := _p(side, -ai + 0.25, fo, y + MAST_H + 0.3)
	var d1 := _p(side, -ai + 1.35, fo, y + MAST_H + 0.3)
	b.quad(d0, d1, d1 + lu, d0 + lu, Plan.GLASS_DARK, nw)
	# its light on the parapet and the floor at the mast's foot
	return Light.area(_p(side, -ai + 0.8, oi - 0.8, y + MAST_H - 0.05), Vector3.DOWN, rw * 0.8, nw * 0.8,
		0.5 * dim, 3.0, Vector2(0.5, 0.5))


## The deck's dispatch board: a dark panel cantilevered from the hood's cheek on -a (opposite the
## numeral) on two blunt brackets, with three short rows of dim dot-matrix text.
func _board(side: String, y: float, mw: float, hx: float) -> void:
	var nw := Plan.side_n(side)
	var of := Plan.HALF_CORE + HOOD_OUT
	var a0 := -hx + 0.3
	var a1 := -mw - 0.3
	var y0 := y + 4.4
	var y1 := y0 + 3.6
	var ac := (a0 + a1) * 0.5
	for by in [y0 + 0.5, y1 - 0.9]:
		_lbox(side, ac - 0.3, ac + 0.3, by, by + 0.4, of, of + 0.45, k.pier())
	_lbox(side, a0, a1, y0, y1, of + 0.45, of + 0.8, k.deep())
	var ff := of + 0.82
	b.quad(_p(side, a0 + 0.12, ff, y0 + 0.12), _p(side, a1 - 0.12, ff, y0 + 0.12), _p(side, a1 - 0.12, ff, y1 - 0.12),
		_p(side, a0 + 0.12, ff, y1 - 0.12), Plan.GLASS_DARK, nw)
	var rows: Array = BOARD[side]
	var longest := 0
	for t: String in rows:
		longest = maxi(longest, Letters.dots_cols(t))
	var pitch := minf(0.1, (a1 - a0 - 0.5) / float(longest))
	for i in rows.size():
		var by := y1 - 1.0 - float(i) * 1.05
		Letters.dots(b, String(rows[i]), _p(side, a0 + 0.25, ff + 0.02, by), nw, pitch, BOARD_COL, {"align": "left"})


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
