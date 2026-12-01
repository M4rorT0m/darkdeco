extends RefCounted
## The service dock of the casino tower: a human-scale steel platform with a lift door, low on the
## EAST face (reference: tower/reference/concept_service_dock.png, right half). Owner: the dock
## agent. Shared numbers: tower/plan.gd (DOCK_*, dock_y(), dock_clear()).
##
## Parts: a thick dark steel slab with a plain fascia on three diagonal truss brackets that run
## down and back into the wall; rails derived from the walkable edge (both side edges, wrapping
## the outer corners, the middle of the outer edge open for the flying car); two caged deck lamps
## marking the open edge; the lift door (two warm leaves with inlaid arches) in a stepped deco
## surround of vertical fins; one caged wall lamp on a gooseneck arm; a crate and two tanks; two
## big pipe runs rising beside the dock and bending into the wall.
## LIGHT is painted, one model for the whole dock (tower/paint.gd): four warm sources (the wall
## lamp, shaded above, the glowing door, the two deck lamps) light every vertex by distance and
## facing (_lit), on faces subdivided so the falloff shows; the bay wall round the
## surround takes the same light as an additive spill grid (_wall_spill); small additive halos.
## The scene has no fog (tower/look_params.gd), so every colour here is the final screen colour,
## sampled from the reference (python tools/sample.py with DECO_CONCEPT=<the dock picture>).
## Frame: o = out from the wall plane (east, +x), t = along the face (= d, north), y up.
## World point = (E + o, y, -t).

const Plan = preload("res://tower/plan.gd")
const Paint = preload("res://tower/paint.gd")

const SLOT := 0.0           ## the dock wall is shaft.gd's flat bay wall (DOCK_WALL_O), exactly at HALF_SHAFT_A
const SLAB := 1.1           ## deck slab depth (its edge is the fascia)
const EMBED := 0.3

# ---- palette: final colours (sampled from the reference) ------------------------------------
const DECK := Color("#283436")         # deck top, away from the light (ref #232e2f .. #384344)
const FASCIA := Color("#152427")       # ref #142427 / #111e21
const LIP := Color("#2c3d42")          # the thin lip along the deck's top edge (catches the light)
const STEEL := Color("#0c181b")        # brackets (ref #0d1a1d / #0f1b1e)
const STEEL_SIDE := Color("#0a1316")
const STEEL_TOP := Color("#1c2c30")    # the brackets' top edges, a step lighter (sky)
const UNDER := Color("#091215")
const SLIT := Color("#0b0d0e")         # the dark slots between the fins
const FIN := Color("#2b2c2a")          # fin fronts in the dark (ref #2a2a29)
const FIN_SIDE := Color("#151817")
const FIN_TOP := Color("#1c1d1b")
const FRAME := Color("#3a3024")
# the warm sources (tower/paint.gd), colours as the light's hue
const LAMP_COL := Color("#f39a3c")     # the wall lamp
const DOOR_COL := Color("#f0922f")     # the lit door leaves
const DECK_LAMP_COL := Color("#f0a050")
const LAMP_R := 16.0                   # reach of the wall lamp (m)
const LAMP_S := 1.6
const LAMP_D0 := 2.0                   # core: half strength 2 m from the bulb
const DOOR_LO := Color("#e99a3c")      # leaves: brighter low (ref #eb9a39 / #e68f2f)
const DOOR_HI := Color("#c27630")      # ... a little deeper at the top (ref #c0722b)
const INLAY := Color("#f6b45e")        # the inlaid arch strips
const SEAM := Color("#6a421d")         # the meeting line of the leaves
const SHADE := Color("#1b1f1e")        # lamp shades, arms, caps
const BULB := Color("#ffd28e")
const GLOW := Color("#f0a050")
const RAIL := Color("#0d1518")
const TANK := Color("#172427")         # ref #182527
const CRATE := Color("#262823")
const PIPE := Color("#0e191c")
const PIPE_LIT := Color("#1d2b30")
const SHADOW := Color("#2a1e12")       # the worker's painted shadow on the pool

var b
var E := 0.0      # wall plane x
var Y := 0.0      # deck top
var TC := 0.0     # door centre (t)
var LAMP := Vector3.ZERO   # the wall lamp's bulb (world)
var SRCS: Array = []       # the warm sources (tower/paint.gd Src)


func build(p_b) -> void:
	b = p_b
	E = Plan.HALF_SHAFT_A - SLOT
	Y = Plan.dock_y()
	TC = Plan.DOCK_DOOR_D
	var lh := Y + Plan.DOCK_DOOR_H + 1.05
	LAMP = _w(1.55, TC, lh)
	b.fog = 1.0
	b.light = 0.0
	_sources()
	_deck()
	_brackets()
	_rails()
	_deck_lamps()
	_surround()
	_door()
	_wall_lamp(lh)
	_props()
	_pipes()
	_shadow()
	_wall_spill()


## The dock's light: the wall lamp (its shade keeps most light off what is above it), the lit door
## (lights the deck and the jambs near it), the two caged deck lamps (small pools).
func _sources() -> void:
	SRCS = []
	var lamp := Paint.point(LAMP + Vector3(0, -0.25, 0), LAMP_R, LAMP_S, LAMP_COL, 0.3)
	lamp.up = 0.45
	lamp.d0 = LAMP_D0
	SRCS.append(lamp)
	var dh := Plan.DOCK_DOOR_H
	var door := Paint.segment(_w(0.6, TC - 1.0, Y + dh * 0.45), _w(0.6, TC + 1.0, Y + dh * 0.45), 7.0, 1.6, DOOR_COL, 0.6)
	door.d0 = 1.3
	SRCS.append(door)
	var hw := Plan.DOCK_W * 0.5
	for s in [-1.0, 1.0]:
		var dl := Paint.point(_w(Plan.DOCK_OUT - 0.4, s * (hw - 2.75), Y + 0.3), 2.6, 0.6, DECK_LAMP_COL, 0.5)
		dl.d0 = 0.55
		SRCS.append(dl)


# =============================================================================================
# frame + primitives
# =============================================================================================

func _w(o: float, t: float, y: float) -> Vector3:
	return Vector3(E + o, y, -t)


const NO := Vector3(1, 0, 0)       # faces out (east)
const NB := Vector3(-1, 0, 0)
const NT := Vector3(0, 0, -1)      # faces +t (north)
const NTB := Vector3(0, 0, 1)
const NU := Vector3(0, 1, 0)
const ND := Vector3(0, -1, 0)


## Quad subdivided nu x nv (bilinear), for painted gradients.
func _sq(a: Vector3, bb: Vector3, c: Vector3, d: Vector3, shade, n: Vector3, nu := 1, nv := 1) -> void:
	for i in nu:
		for j in nv:
			var u0 := float(i) / nu
			var u1 := float(i + 1) / nu
			var v0 := float(j) / nv
			var v1 := float(j + 1) / nv
			b.quad(_bl(a, bb, c, d, u0, v0), _bl(a, bb, c, d, u1, v0), _bl(a, bb, c, d, u1, v1), _bl(a, bb, c, d, u0, v1), shade, n)


static func _bl(a: Vector3, bb: Vector3, c: Vector3, d: Vector3, u: float, v: float) -> Vector3:
	return a.lerp(bb, u).lerp(d.lerp(c, u), v)


## Closed box in the face frame. cols: {"o": front, "t": sides (+-t), "u": top, "d": bottom,
## "b": back} (Color or Callable). A box standing on the wall (o0 <= 0) has no back face unless
## "b" is given; a free-standing one always gets one (colour "b", else the side colour).
## sub: subdivisions [n along t, n along y] for the front and the sides.
func _box(o0: float, o1: float, t0: float, t1: float, y0: float, y1: float, cols: Dictionary, sub := Vector2i(1, 1)) -> void:
	var f = cols.get("o", STEEL)
	var s = cols.get("t", f)
	var u = cols.get("u", s)
	var dn = cols.get("d", u)
	var nt := maxi(1, sub.x)
	var ny := maxi(1, sub.y)
	_sq(_w(o1, t0, y0), _w(o1, t1, y0), _w(o1, t1, y1), _w(o1, t0, y1), f, NO, nt, ny)
	_sq(_w(o0, t1, y0), _w(o1, t1, y0), _w(o1, t1, y1), _w(o0, t1, y1), s, NT, 1, ny)
	_sq(_w(o0, t0, y0), _w(o1, t0, y0), _w(o1, t0, y1), _w(o0, t0, y1), s, NTB, 1, ny)
	_sq(_w(o0, t0, y1), _w(o1, t0, y1), _w(o1, t1, y1), _w(o0, t1, y1), u, NU, 1, nt)
	_sq(_w(o0, t0, y0), _w(o1, t0, y0), _w(o1, t1, y0), _w(o0, t1, y0), dn, ND)
	if cols.has("b") or o0 > 0.001:
		_sq(_w(o0, t0, y0), _w(o0, t1, y0), _w(o0, t1, y1), _w(o0, t0, y1), cols.get("b", s), NB)


## Shade: base lit by the dock's sources at each vertex (tower/paint.gd), amb = the cool light.
func _lit(base: Color, amb := 1.0) -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		return Paint.shade(base, amb, SRCS, p, n)


func _pool_col(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(DECK, 1.0, SRCS, p, n)


## The bay wall round the surround (shaft.gd's flat wall, plane o = 0) takes the same light as
## an additive spill grid laid 2 cm in front of it; the fins, slits and frame stand further out
## and hide it where they are.
func _wall_spill() -> void:
	var a := _w(0.0, TC - 12.0, Y)
	Paint.spill(b, a, _w(0.0, TC + 12.0, Y) - a, Vector3(0, 16.0, 0), 32, 20, NO, SRCS, 0.02)


## Additive halo, crossed (one disc facing south/north, one facing east/west), so it reads from
## every side of the fly camera.
func _halo(p: Vector3, r: float, col: Color, inten: float) -> void:
	b.glow(p, r, col, inten * 0.6, 2.2)
	var c := Color(col.r, col.g, col.b, 1.0)
	var cu0 := Color(inten * 0.6, 1.0, 2.2, 1.0)
	var a := p + Vector3(0, -r, r)
	var bb := p + Vector3(0, -r, -r)
	var cc := p + Vector3(0, r, -r)
	var d := p + Vector3(0, r, r)
	var n := Vector3(1, 0, 0)
	for tr in [[a, bb, cc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [a, cc, d, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		for k in 3:
			b.glowbuf.add_vertex(tr[k], n, c, tr[k + 3], Vector2.ZERO, cu0)


## A closed tube along a polyline of world points, segs-sided, mitred at the joints, capped.
func _tube(path: Array, r: float, shade, segs := 10) -> void:
	var rings: Array = []
	var m := path.size()
	for i in m:
		var p: Vector3 = path[i]
		var tg: Vector3
		if i == 0:
			tg = (path[1] - p).normalized()
		elif i == m - 1:
			tg = (p - path[i - 1]).normalized()
		else:
			tg = ((p - path[i - 1]).normalized() + (path[i + 1] - p).normalized()).normalized()
		var ref := Vector3(0, 0, 1) if absf(tg.z) < 0.9 else Vector3(1, 0, 0)
		var ax := tg.cross(ref).normalized()
		var ay := tg.cross(ax).normalized()
		# mitre: scale the ring in the bend plane so the wall thickness stays r
		var sc := 1.0
		if i > 0 and i < m - 1:
			var t0: Vector3 = (p - path[i - 1]).normalized()
			sc = 1.0 / maxf(t0.dot(tg), 0.3)
		var ring := PackedVector3Array()
		for k in segs:
			var a := TAU * (float(k) + 0.5) / segs
			var off := ax * cos(a) * r + ay * sin(a) * r
			if sc != 1.0:
				# stretch the component along the bend direction
				var bend: Vector3 = ((path[i + 1] - p).normalized() - (p - path[i - 1]).normalized())
				if bend.length() > 1e-4:
					bend = bend.normalized()
					off += bend * off.dot(bend) * (sc - 1.0)
			ring.append(p + off)
		rings.append(ring)
	for i in m - 1:
		b.loft(rings[i], rings[i + 1], shade, false)
	var c0: PackedVector3Array = rings[0]
	var c1: PackedVector3Array = rings[m - 1]
	b.poly(c0, shade, -(path[1] - path[0]).normalized())
	b.poly(c1, shade, (path[m - 1] - path[m - 2]).normalized())


func _pipe_shade(p: Vector3, n: Vector3) -> Color:
	# a step lighter on the side turned toward the dock's light (north-east-up), flat otherwise
	var k := clampf(n.dot(Vector3(0.55, 0.35, -0.75).normalized()), 0.0, 1.0)
	return PIPE.lerp(PIPE_LIT, 1.0 if k > 0.55 else (0.45 if k > 0.15 else 0.0))


# =============================================================================================
# deck, brackets, rails
# =============================================================================================

func _deck() -> void:
	var hw := Plan.DOCK_W * 0.5
	var out := Plan.DOCK_OUT
	var yb := Y - SLAB
	# the slab: top painted with the pool (fine grid), fascia, soffit
	var nt := 28
	var no := 24
	for i in no:
		for j in nt:
			var o0 := -EMBED + (out + EMBED) * float(i) / no
			var o1 := -EMBED + (out + EMBED) * float(i + 1) / no
			var t0 := -hw + 2.0 * hw * float(j) / nt
			var t1 := -hw + 2.0 * hw * float(j + 1) / nt
			b.quad(_w(o0, t0, Y), _w(o1, t0, Y), _w(o1, t1, Y), _w(o0, t1, Y), _pool_col, NU)
	# fascia (outer edge and both side edges) with a thin lip at the top
	var lip := 0.12
	var fa := _lit(FASCIA)
	var li := _lit(LIP)
	_sq(_w(out, -hw, yb), _w(out, hw, yb), _w(out, hw, Y - lip), _w(out, -hw, Y - lip), fa, NO, 28, 1)
	_sq(_w(out, -hw, Y - lip), _w(out, hw, Y - lip), _w(out, hw, Y), _w(out, -hw, Y), li, NO, 28, 1)
	for s in [-1.0, 1.0]:
		var n := NT if s > 0 else NTB
		var t: float = s * hw
		_sq(_w(-EMBED, t, yb), _w(out, t, yb), _w(out, t, Y - lip), _w(-EMBED, t, Y - lip), fa, n, 24, 1)
		_sq(_w(-EMBED, t, Y - lip), _w(out, t, Y - lip), _w(out, t, Y), _w(-EMBED, t, Y), li, n, 24, 1)
	_sq(_w(-EMBED, -hw, yb), _w(out, -hw, yb), _w(out, hw, yb), _w(-EMBED, hw, yb), UNDER, ND)
	# a plain girder under the fascia's outer edge (the reference's deep edge beam)
	_box(out - 0.9, out - 0.1, -hw + 0.1, hw - 0.1, yb - 0.9, yb, {"o": FASCIA, "t": STEEL_SIDE, "d": UNDER, "u": UNDER, "b": STEEL_SIDE})


func _brackets() -> void:
	var hw := Plan.DOCK_W * 0.5
	var out := Plan.DOCK_OUT
	var yb := Y - SLAB - 0.9          # under the edge girder
	var ylo := Y - Plan.DOCK_BELOW    # where the struts meet the wall
	var reach := out - 0.5
	var w := 0.55                     # member width along t
	var h := 0.6                      # member depth
	for tc in [-hw + 0.9, 0.0, hw - 0.9]:
		# wall plate the bracket bolts to
		_box(-EMBED, 0.35, tc - 0.75, tc + 0.75, ylo - 1.2, Y - SLAB, {"o": STEEL, "t": STEEL_SIDE, "u": UNDER, "d": UNDER})
		# top chord under the deck
		_member(Vector2(0.0, yb + 0.3), Vector2(reach, yb + 0.3), tc, w, h)
		# the main strut: from the outer end of the chord down and back into the wall
		_member(Vector2(reach, yb + 0.3), Vector2(0.0, ylo), tc, w, h * 1.3)
		# webs: verticals and diagonals between chord and strut (a clear triangle pattern)
		# two verticals, and a W of diagonals: wall top -> first vertical foot -> second vertical top
		var yc := yb + 0.3
		var o1 := reach * 0.36
		var o2 := reach * 0.68
		var s1 := lerpf(ylo, yc, o1 / reach)
		var s2 := lerpf(ylo, yc, o2 / reach)
		_member(Vector2(o1, yc), Vector2(o1, s1), tc, w * 0.8, h * 0.8)
		_member(Vector2(o2, yc), Vector2(o2, s2), tc, w * 0.8, h * 0.8)
		_member(Vector2(0.15, yc), Vector2(o1, s1), tc, w * 0.75, h * 0.75)
		_member(Vector2(o1, s1), Vector2(o2, yc), tc, w * 0.75, h * 0.75)
		# the wall post of the truss
		_member(Vector2(0.15, yc), Vector2(0.15, ylo), tc, w, h)
	# cross ties between the brackets under the deck (seen from below and from the side)
	_box(reach - 0.4, reach + 0.1, -hw + 0.9, hw - 0.9, yb + 0.05, yb + 0.55, {"o": STEEL, "t": STEEL_SIDE, "u": UNDER, "d": UNDER, "b": STEEL})


## A straight steel member in the vertical plane at t = tc, from (o, y) a to b, width w (t) and
## depth h (in the plane), as a closed beam.
func _member(a: Vector2, bb: Vector2, tc: float, w: float, h: float) -> void:
	b.beam(_w(a.x, tc, a.y), _w(bb.x, tc, bb.y), w, h, _steel_shade)


func _steel_shade(_p: Vector3, n: Vector3) -> Color:
	if absf(n.z) > 0.7:
		return STEEL       # the broad faces seen from the north and south: the silhouette
	if n.y < -0.5:
		return UNDER
	if n.y > 0.5:
		return STEEL_TOP   # top edges catch the sky
	return STEEL_SIDE


func _rails() -> void:
	var hw := Plan.DOCK_W * 0.5
	var out := Plan.DOCK_OUT
	var i := 0.12      # inset from the edge
	var wrap := 2.3    # how far the rail turns along the outer edge at each corner
	for s in [-1.0, 1.0]:
		var path := PackedVector3Array([
			_w(0.0, s * (hw - i), Y),
			_w(out - i, s * (hw - i), Y),
			_w(out - i, s * (hw - wrap), Y),
		])
		b.railing(path, _lit(RAIL), {"height": 1.05, "spacing": 2.0, "post_w": 0.09, "rail_w": 0.09, "rail_h": 0.08, "mid": true})
		# the end post at the open gap: a heavier stanchion
		var e := _w(out - i, s * (hw - wrap), Y)
		b.post(e, 1.12, 0.14, RAIL)


func _deck_lamps() -> void:
	var hw := Plan.DOCK_W * 0.5
	var out := Plan.DOCK_OUT
	for s in [-1.0, 1.0]:
		var t: float = s * (hw - 2.75)
		var o := out - 0.4
		_box(o - 0.2, o + 0.2, t - 0.2, t + 0.2, Y, Y + 0.1, {"o": SHADE, "u": SHADE}) # foot
		_box(o - 0.14, o + 0.14, t - 0.14, t + 0.14, Y + 0.1, Y + 0.42, {"o": BULB, "t": BULB, "u": BULB})
		_box(o - 0.18, o + 0.18, t - 0.18, t + 0.18, Y + 0.42, Y + 0.5, {"o": SHADE, "u": SHADE, "d": SHADE})
		# cage bars (flat dark strips across the warm glass)
		for k in [-1.0, 1.0]:
			_box(o + 0.14, o + 0.16, t + k * 0.05 - 0.015, t + k * 0.05 + 0.015, Y + 0.1, Y + 0.42, {"o": SHADE})
		_halo(_w(o, t, Y + 0.28), 0.9, GLOW, 0.55)
		# its small pool on the deck is one of the deck's sources (_sources)


# =============================================================================================
# door wall: stepped fins, frame, door, lamp
# =============================================================================================

## Fins from the door's centre outward: [t from, t to (one side), proud o, top above the deck].
const FINS := [
	[0.0, 0.38, 0.95, 12.2],
	[0.45, 1.15, 0.85, 11.4],
	[1.22, 1.92, 0.72, 10.0],
	[1.99, 2.69, 0.58, 8.4],
	[2.76, 3.46, 0.44, 6.6],
	[3.53, 4.13, 0.30, 4.6],
]
const FRAME_HW := 1.92
const FRAME_O := 0.8


func _surround() -> void:
	# dark slots between the fins (the reference's near-black slits): one flat strip on the wall
	# behind the fins, stepped with them, so no lit rectangle frames the ziggurat
	for k in range(FINS.size()):
		var f: Array = FINS[k]
		var tb: float = float(FINS[k + 1][0]) if k + 1 < FINS.size() else float(f[1])
		var yt: float = Y + float(FINS[k + 1][3] if k + 1 < FINS.size() else f[3]) - 0.3
		for s in [-1.0, 1.0]:
			var t0: float = TC + s * (float(f[1]) - 0.05)
			var t1: float = TC + s * (tb + 0.05)
			if absf(t1 - t0) > 0.02:
				_box(-EMBED, 0.06, minf(t0, t1), maxf(t0, t1), Y, yt, {"o": SLIT, "t": SLIT, "u": SLIT})
	var yd := Y + Plan.DOCK_DOOR_H + 0.55     # top of the door frame
	for f in FINS:
		var ta: float = f[0]
		var tb: float = f[1]
		var o: float = f[2]
		var y1: float = Y + float(f[3])
		var y0 := yd if ta < FRAME_HW - 0.01 else Y
		var front := _lit(FIN)
		var side := _lit(FIN_SIDE)
		if ta == 0.0:
			_box(0.0, o, TC - tb, TC + tb, y0, y1, {"o": front, "t": side, "u": FIN_TOP}, Vector2i(2, 12))
		else:
			for s in [-1.0, 1.0]:
				var t0: float = TC + s * ta
				var t1: float = TC + s * tb
				_box(0.0, o, minf(t0, t1), maxf(t0, t1), y0, y1, {"o": front, "t": side, "u": FIN_TOP}, Vector2i(2, 12))


func _door() -> void:
	var hw := Plan.DOCK_DOOR_W * 0.5
	var dh := Plan.DOCK_DOOR_H
	var yd := Y + dh + 0.55
	var fr := _lit(FRAME)
	var fs := _lit(FIN_SIDE)
	# jambs and the stepped header (two tiers)
	for s in [-1.0, 1.0]:
		var t0: float = TC + s * hw
		var t1: float = TC + s * FRAME_HW
		_box(0.0, FRAME_O, minf(t0, t1), maxf(t0, t1), Y, yd, {"o": fr, "t": fs, "u": FIN_TOP}, Vector2i(1, 6))
	_box(0.0, FRAME_O, TC - hw, TC + hw, Y + dh, yd, {"o": fr, "t": fs, "u": FIN_TOP, "d": fs}, Vector2i(3, 1))
	_box(0.0, FRAME_O + 0.12, TC - FRAME_HW - 0.12, TC + FRAME_HW + 0.12, yd, yd + 0.35, {"o": fr, "t": fs, "u": FIN_TOP, "d": FIN_SIDE}, Vector2i(4, 1))
	# the inner reveal: a darker step right round the opening (the reference's nested frame)
	var rv := _lit(FIN_SIDE, 0.8)
	for s in [-1.0, 1.0]:
		var ta: float = TC + s * hw
		var tb: float = TC + s * (hw + 0.2)
		_box(0.0, FRAME_O + 0.1, minf(ta, tb), maxf(ta, tb), Y, Y + dh + 0.2, {"o": rv, "t": rv, "u": rv}, Vector2i(1, 4))
	_box(0.0, FRAME_O + 0.1, TC - hw - 0.2, TC + hw + 0.2, Y + dh, Y + dh + 0.2, {"o": rv, "t": rv, "u": rv, "d": rv})
	# the two leaves (flat warm, brighter low), a dark meeting line, inlaid arches
	var od := 0.35
	var leaf := func(p: Vector3, _n: Vector3) -> Color:
		return DOOR_LO.lerp(DOOR_HI, clampf((p.y - Y) / dh, 0.0, 1.0))
	_sq(_w(od, TC - hw, Y), _w(od, TC + hw, Y), _w(od, TC + hw, Y + dh), _w(od, TC - hw, Y + dh), leaf, NO, 1, 4)
	# the back of the recess (behind the leaves, never seen, closes the hole): the leaves fill it
	_sq(_w(od + 0.01, TC - 0.03, Y), _w(od + 0.01, TC + 0.03, Y), _w(od + 0.01, TC + 0.03, Y + dh), _w(od + 0.01, TC - 0.03, Y + dh), SEAM, NO)
	for s in [-1.0, 1.0]:
		var c: float = TC + s * hw * 0.5
		for r in [0.42, 0.27]:
			_arch_strip(od + 0.015, c, r, Y + 0.35, Y + dh - 0.55, 0.04)


## An inlaid arch: two vertical strips joined by a half circle, flat on the leaf (plane o).
func _arch_strip(o: float, tc: float, r: float, y0: float, ys: float, w: float) -> void:
	for s in [-1.0, 1.0]:
		var t: float = tc + s * r
		_sq(_w(o, t - w * 0.5, y0), _w(o, t + w * 0.5, y0), _w(o, t + w * 0.5, ys), _w(o, t - w * 0.5, ys), INLAY, NO)
	var n := 10
	for k in n:
		var a0 := PI * float(k) / n
		var a1 := PI * float(k + 1) / n
		var ri := r - w * 0.5
		var ro := r + w * 0.5
		_sq(_w(o, tc + cos(a0) * ri, ys + sin(a0) * ri), _w(o, tc + cos(a0) * ro, ys + sin(a0) * ro),
			_w(o, tc + cos(a1) * ro, ys + sin(a1) * ro), _w(o, tc + cos(a1) * ri, ys + sin(a1) * ri), INLAY, NO)


func _wall_lamp(lh: float) -> void:
	var lo := LAMP.x - E
	# gooseneck arm from the fin front, up, out and down to the shade
	var o0: float = FINS[0][2]
	var arm := [
		_w(o0 - 0.1, TC, lh + 0.75),
		_w(o0 + 0.15, TC, lh + 0.95),
		_w(lo - 0.15, TC, lh + 0.98),
		_w(lo, TC, lh + 0.8),
		_w(lo, TC, lh + 0.42),
	]
	_tube(arm, 0.055, SHADE, 6)
	# a round back plate on the fin
	_box(o0, o0 + 0.06, TC - 0.16, TC + 0.16, lh + 0.6, lh + 0.9, {"o": SHADE})
	# the shade: an 8-sided dome frustum, dark outside, warm underside
	var segs := 10
	var r0 := 0.11
	var r1 := 0.42
	var ytop := lh + 0.42
	var ybot := lh + 0.12
	var top := PackedVector3Array()
	var bot := PackedVector3Array()
	for k in segs:
		var a := TAU * float(k) / segs
		top.append(LAMP + Vector3(cos(a) * r0, ytop - LAMP.y, sin(a) * r0))
		bot.append(LAMP + Vector3(cos(a) * r1, ybot - LAMP.y, sin(a) * r1))
	b.loft(top, bot, SHADE, false)
	b.poly(top, SHADE, NU)
	b.poly(bot, BULB.lerp(GLOW, 0.4), ND)
	# the caged bulb under it
	var cage := PackedVector3Array()
	var cage2 := PackedVector3Array()
	for k in 8:
		var a := TAU * float(k) / 8.0
		cage.append(LAMP + Vector3(cos(a) * 0.15, ybot - 0.005 - LAMP.y, sin(a) * 0.15))
		cage2.append(LAMP + Vector3(cos(a) * 0.13, ybot - 0.3 - LAMP.y, sin(a) * 0.13))
	b.loft(cage, cage2, BULB, true)
	# cage bars: thin dark rings round the bulb
	for yy in [ybot - 0.1, ybot - 0.2]:
		_box(lo - 0.155, lo + 0.155, TC - 0.155, TC + 0.155, yy - 0.012, yy + 0.012, {"o": SHADE, "t": SHADE, "u": SHADE, "d": SHADE, "b": SHADE})
	_halo(Vector3(LAMP.x, ybot - 0.15, LAMP.z), 1.6, GLOW, 0.8)
	# the painted light cone on the wall, under the lamp (additive, soft)
	var c0 := Color(GLOW.r, GLOW.g, GLOW.b, 0.22)
	var c1 := Color(GLOW.r, GLOW.g, GLOW.b, 0.0)
	var oc: float = FINS[0][2] + 0.05
	b.glow_poly(PackedVector3Array([_w(oc + 0.4, TC - 0.3, ybot), _w(oc + 0.4, TC + 0.3, ybot), _w(oc, TC + 2.6, Y + Plan.DOCK_DOOR_H + 0.7), _w(oc, TC - 2.6, Y + Plan.DOCK_DOOR_H + 0.7)]), [c0, c0, c1, c1], 1.0, 0.0)


# =============================================================================================
# props, pipes, shadow
# =============================================================================================

func _props() -> void:
	# a conduit down the wall beside the surround, into a junction box (as in the reference)
	var tcd := TC - 4.75
	_tube([_w(0.22, tcd, Y + 2.3), _w(0.22, tcd, Y + 14.0)], 0.1, SHADE, 6)
	_tube([_w(0.22, tcd, Y), _w(0.22, tcd, Y + 1.6)], 0.1, SHADE, 6)
	_box(0.0, 0.42, tcd - 0.34, tcd + 0.34, Y + 1.6, Y + 2.3, {"o": _lit(CRATE), "t": SHADE, "u": SHADE, "d": SHADE})
	# a small crate on the far side of the worker
	var ct := Plan.DOCK_MAN_D - 1.7
	_box(0.35, 1.15, ct - 0.45, ct + 0.45, Y, Y + 0.7, {"o": _lit(CRATE), "t": _lit(CRATE), "u": _lit(CRATE), "b": CRATE})
	_box(0.3, 1.2, ct - 0.5, ct + 0.5, Y + 0.7, Y + 0.78, {"o": SHADE, "u": SHADE, "b": SHADE})
	# two tall tanks on the near side of the door, by the wall
	for tk in [[TC + 2.85, 0.48, 2.0], [TC + 3.95, 0.52, 1.75]]:
		var t: float = tk[0]
		var r: float = tk[1]
		var h: float = tk[2]
		var c := _w(0.75, t, Y)
		var ring0 := PackedVector3Array()
		var ring1 := PackedVector3Array()
		var ring2 := PackedVector3Array()
		for k in 12:
			var a := TAU * float(k) / 12.0
			ring0.append(c + Vector3(cos(a) * r, 0.0, sin(a) * r))
			ring1.append(c + Vector3(cos(a) * r, h, sin(a) * r))
			ring2.append(c + Vector3(cos(a) * r * 0.55, h + r * 0.45, sin(a) * r * 0.55))
		var sh := _lit(TANK)
		b.loft(ring0, ring1, sh, false)
		b.loft(ring1, ring2, sh, false)
		b.poly(ring2, SHADE, NU)
		b.poly(ring0, TANK, ND)
		# valve stub on top
		_box(0.65, 0.85, t - 0.1, t + 0.1, Y + h + r * 0.45, Y + h + r * 0.45 + 0.22, {"o": SHADE, "u": SHADE, "b": SHADE})


func _pipes() -> void:
	var gy := Plan.ground_y()
	var hw := Plan.DOCK_W * 0.5
	# both runs on the south side (the far side in the hero view, as in the reference): a big one
	# bending into the wall high above the deck, a thinner one just under the deck
	_pipe_run(-hw - 3.8, 1.25, 2.9, gy, Y + 9.0, 2.4)
	_pipe_run(-hw - 8.2, 1.0, 2.4, gy, Y - 4.0, 2.0)


## A vertical pipe at t, radius r, axis o_ax out from the wall, from y0 up to y_bend, then a
## quarter bend of radius rb back into the wall. Collars at intervals.
func _pipe_run(t: float, r: float, o_ax: float, y0: float, y_bend: float, rb: float) -> void:
	var path: Array = [_w(o_ax, t, y0), _w(o_ax, t, y_bend)]
	var oc := o_ax - rb
	for k in range(1, 7):
		var a := PI * 0.5 * float(k) / 6.0
		path.append(_w(oc + rb * cos(a), t, y_bend + rb * sin(a)))
	path.append(_w(-EMBED, t, y_bend + rb))
	_tube(path, r, _pipe_shade, 12)
	# collars: short wider bands
	var ys := [y_bend - 1.2, y_bend - 12.0, y_bend - 26.0, y_bend - 42.0]
	for yc in ys:
		if yc < y0 + 2.0:
			continue
		_tube([_w(o_ax, t, yc - 0.35), _w(o_ax, t, yc + 0.35)], r * 1.12, _pipe_shade, 12)
	# a collar on the horizontal stub at the wall
	_tube([_w(0.15, t, y_bend + rb), _w(0.75, t, y_bend + rb)], r * 1.14, _pipe_shade, 12)


## The worker's painted shadow on the pool: from his feet away from the lamp.
func _shadow() -> void:
	var feet := _w(Plan.DOCK_MAN_O, Plan.DOCK_MAN_D, Y + 0.02)
	var lamp_g := Vector3(LAMP.x, Y + 0.02, LAMP.z)
	var dir := (feet - lamp_g)
	dir.y = 0.0
	dir = dir.normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var L := 4.6
	var pts := PackedVector3Array([feet + side * 0.22, feet + dir * L + side * 0.32, feet + dir * L - side * 0.32, feet - side * 0.22])
	var c0 := Color(SHADOW.r, SHADOW.g, SHADOW.b, 0.85)
	var c1 := Color(SHADOW.r, SHADOW.g, SHADOW.b, 0.25)
	b.overlay_poly(pts, [c0, c1, c1, c0], 1.0, 0.0)
