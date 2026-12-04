extends RefCounted
## Scene "police", part "body": podium_y() .. top_y0(), THE CRUCIFORM SHAFT. Owner: the body agent.
## Plan: police/plan.gd (DESIGN, PARTS); stone through police/kit.gd.
##
## FORM: a square CORE (Plan.HALF_CORE) from L3 to L8 and four WINGS (Plan.wing_rect), each wing
##   ending at a different deck height (Plan.deck_y). Brutalist: big blind slabs, slots, shadow.
##   - THE CORNER PIERS: the four corners of the core that show between the wings (|x|, |d| from
##     WING_HALF_W to HALF_CORE) are separate boxes in pier stone with lighter edge strips, full
##     height L3 .. L8; a dark REVEAL joint parts each from the wing beside it below the deck.
##   - THE SLOT: up the middle of every wing END face a slot SLOT_W wide, SLOT_DEPTH deep, with a
##     dark back: each arm ends as two massive blind PIERS either side of a shadow. Built from
##     closed boxes: the wing's inner block, two piers, the back wall, a head piece (and on the
##     front wing the plain block of Plan.entry_clear(), the front agent's face).
##   - THE CORE ABOVE THE DECKS: plain inside Plan.hangar_clear(side) (decks' face); above it a
##     shallow central RECESS of the slot's width carries the arm's vertical line up to near L8.
##   - Each wing's roof SLAB (DECK_SLAB thick, top = Plan.deck_y(side), a small lip all round).
## LIGHT: see the LAYER POSTS (added in the next pass).
## KEEP-OUTS: entry_clear() on the front wing's end face is one plain flat wall at d = -WING_OUT;
##   hangar_clear(side) on the core is plain at the core's face; nothing on the deck slabs; the
##   core's roof at top_y0() is a plain flat DEEP top (the neck stands on it).
## Axes: x east, d north (world z = -d), y up. Face frames: o = out from the axis along the
##   side's direction, t = along the face (t = (-v.y, v.x) for the side direction v).

const Plan = preload("res://police/plan.gd")
const PKit = preload("res://police/kit.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Paint = preload("res://tower/paint.gd")

## ---- the slot (Plan.SLOT_W, Plan.SLOT_DEPTH) -------------------------------------------------
const SLOT_HEAD := 12.0        ## solid head piece between the slot's top and the roof slab
const BACK_T := 1.0            ## thickness of the slot's back wall (its own dark box)
## ---- the corner piers and reveals --------------------------------------------------------------
const REVEAL_W := 1.4          ## the dark joint between a wing's side and the core's corner pier
const REVEAL_D := 1.6
## ---- the core above the decks ------------------------------------------------------------------
const CORE_RECESS_D := 2.0     ## the shallow central recess above the hangar_clear zone
const CORE_RECESS_GAP := 6.0   ## its foot stands this far above the clear zone
const CORE_RECESS_HEAD := 12.0 ## its head stops this far below top_y0()
## ---- the roof slab ----------------------------------------------------------------------------
const SLAB_LIP := 0.6          ## the deck slab overhangs the wing's faces by this much
## ---- the layer posts (a lit door on a ledge in the slot at each walkable layer) ---------------
const POST_W := 3.0
const POST_H := 5.0
const LEDGE_T := 1.4           ## the ledge slab across the slot
const LEDGE_FLOOR := 0.4       ## the patrol layer's (L3) floor slab in the slot
const PARAPET_T := 0.5         ## the ledge's solid parapet (Plan.PARAPET_H high)
const POST_REACH := 14.0       ## the door's painted falloff
const POST_GAIN := 1.6
const POST_SPILL_H := 20.0     ## how high the spill grids round a door reach
## ---- the wing sides: one window channel per side face ------------------------------------------
const CHAN_W := 4.0            ## the channel (a deep reveal) ...
const CHAN_D := 1.4            ## ... and its depth
const STRIP_W := 2.0           ## the dark glass strip in it
const STRIP_FOOT := 14.0       ## the strip starts this far above the podium ...
const STRIP_HEAD := 18.0       ## ... and stops this far under the roof slab
const STRIP_REACH := 9.0
const STRIP_GAIN := 1.0
const STRIP_BAY := 9.0          ## transoms in a lit stretch
## The lit stretches: [side, t sign, y0 (absolute, m), length]. Seven on the whole body, loose,
## different on each face; none on the front wing's sides near the door.
const LIT_STRIPS := [
	["s", 1.0, 352.0, 26.0],
	["e", -1.0, 196.0, 34.0],
	["e", 1.0, 340.0, 22.0],
	["n", 1.0, 176.0, 30.0],
	["n", -1.0, 262.0, 16.0],
	["w", -1.0, 256.0, 28.0],
	["w", 1.0, 336.0, 18.0],
]
var b
var k


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	k = PKit.new(b)
	_core()
	for side in Plan.SIDES:
		_wing(side)


# -------------------------------------------------------------------------------------------
# face frames

static func _tan(side: String) -> Vector2:
	var v := Plan.side_dir(side)
	return Vector2(-v.y, v.x)


## Plan point (x, d) of frame coordinates t (along), o (out).
static func _xd(side: String, t: float, o: float) -> Vector2:
	return Plan.side_dir(side) * o + _tan(side) * t


## A closed box in a side's frame: t0..t1 along, o0..o1 out, y0..y1.
func fbox(side: String, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, sh = null, top := true, bottom := true) -> void:
	var a := _xd(side, t0, o0)
	var c := _xd(side, t1, o1)
	k.box(minf(a.x, c.x), maxf(a.x, c.x), y0, y1, minf(a.y, c.y), maxf(a.y, c.y), sh, top, bottom)


## A lighter edge strip on a convex vertical corner at (t, o) whose faces look toward st (along t)
## and so (along o), each +-1.
func fedge(side: String, t: float, o: float, st: float, so: float, y0: float, y1: float) -> void:
	var ta := t - st * PKit.EDGE_W
	var tb := t + st * PKit.EDGE_O
	var oa := o - so * PKit.EDGE_W
	var ob := o + so * PKit.EDGE_O
	fbox(side, minf(ta, tb), maxf(ta, tb), minf(oa, ob), maxf(oa, ob), y0, y1, k.edge(), false, false)


# -------------------------------------------------------------------------------------------
# the core

func _core() -> void:
	var y0 := Plan.podium_y()
	var y1 := Plan.top_y0()
	var c := Plan.HALF_CORE
	var w := Plan.WING_HALF_W
	var inn := c - CORE_RECESS_D
	# the inner core: its faces are the recesses' backs (the dark shader paints them)
	k.box(-inn, inn, y0, y1, -inn, inn, k.deep(), true, false)
	# the four corner piers, full height, edged on their two outer corners and the outer edge
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var xa: float = sx * w
			var xb: float = sx * c
			var da: float = sd * w
			var db: float = sd * c
			k.box(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), k.pier(), true, false)
	for side in Plan.SIDES:
		_core_face(side, y0, y1)
		# edge strip on the pier's outer corner (t = +c, o = c): each corner once
		fedge(side, c, c, 1.0, 1.0, y0, y1)


## The core's face slab between the two corner piers on one side: plain down to the deck and
## through the hangar_clear zone, then a central recess up to near L8, then a plain head.
func _core_face(side: String, y0: float, y1: float) -> void:
	var c := Plan.HALF_CORE
	var w := Plan.WING_HALF_W
	var inn := c - CORE_RECESS_D
	var hs := Plan.SLOT_W * 0.5
	var r0: float = float(Plan.hangar_clear(side)[3]) + CORE_RECESS_GAP
	var r1 := y1 - CORE_RECESS_HEAD
	# side slabs of the face, full height
	fbox(side, -w, -hs, inn, c, y0, y1, k.wall(), true, false)
	fbox(side, hs, w, inn, c, y0, y1, k.wall(), true, false)
	# centre: below and above the recess
	fbox(side, -hs, hs, inn, c, y0, r0, k.wall(), true, false)
	fbox(side, -hs, hs, inn, c, r1, y1, k.wall(), true, true)


# -------------------------------------------------------------------------------------------
# a wing

func _wing(side: String) -> void:
	var y0 := Plan.podium_y()
	var yd := Plan.deck_y(side)
	var yt := yd - Plan.DECK_SLAB
	var c := Plan.HALF_CORE
	var w := Plan.WING_HALF_W
	var e := Plan.WING_OUT
	var hs := Plan.SLOT_W * 0.5
	var ob := e - Plan.SLOT_DEPTH          # the slot's back face
	var oi := ob - BACK_T                  # the inner block's end
	# the inner block: core face .. slot back, minus the reveal joints at the core, cut by the
	# window channel on each side face (its back is the dark middle piece)
	var oc := _chan_o()
	var cw := CHAN_W * 0.5
	fbox(side, -w, w, c + REVEAL_D, oc - cw, y0, yt, k.wall(), false, false)
	fbox(side, -w + CHAN_D, w - CHAN_D, oc - cw, oc + cw, y0, yt, k.deep(), false, false)
	fbox(side, -w, w, oc + cw, oi, y0, yt, k.wall(), false, false)
	for s in [-1.0, 1.0]:
		_strip(side, s)
	# the reveal joints: the wing narrows where it meets the core (the narrow block's sides are dark)
	fbox(side, -w + REVEAL_W, w - REVEAL_W, c - 0.5, c + REVEAL_D, y0, yt, k.deep(), false, false)
	# the slot's spans (the front wing keeps entry_clear() plain)
	var sy1 := yt - SLOT_HEAD
	var spans: Array = [[y0, sy1]]
	if side == "s":
		var ec := Plan.entry_clear()
		spans = [[y0, float(ec[2])], [float(ec[3]), sy1]]
	# the two blind piers either side of the slot
	for s in [-1.0, 1.0]:
		var ta: float = s * hs
		var tb: float = s * w
		fbox(side, minf(ta, tb), maxf(ta, tb), oi, e, y0, yt, k.pier(), false, false)
		fedge(side, s * w, e, s, 1.0, y0, yt)
		for sp in spans:
			fedge(side, s * hs, e, -s, 1.0, sp[0], sp[1])
	# the slot: back wall, head piece, the plain entry block on the front
	fbox(side, -hs, hs, oi, ob, y0, yt, k.deep(), false, false)
	fbox(side, -hs, hs, ob, e, sy1, yt, k.pier(), false, true)
	if side == "s":
		var ec := Plan.entry_clear()
		fbox(side, -hs, hs, ob, e, float(ec[2]), float(ec[3]), k.pier(), true, true)
	# the underside of the wing's end where it overhangs the podium (foot: HALF_LAB)
	if e > Plan.HALF_LAB:
		var a := _xd(side, -w, Plan.HALF_LAB)
		var cc := _xd(side, w, e)
		var x0 := minf(a.x, cc.x)
		var x1 := maxf(a.x, cc.x)
		var d0 := minf(a.y, cc.y)
		var d1 := maxf(a.y, cc.y)
		b.quad(Vector3(x0, y0, -d0), Vector3(x1, y0, -d0), Vector3(x1, y0, -d1), Vector3(x0, y0, -d1), Plan.DEEP, Kit.N_DOWN)
	# the roof slab: the deck floor, top exactly at deck_y
	fbox(side, -w - SLAB_LIP, w + SLAB_LIP, c, e + SLAB_LIP, yt, yd, k.pier(), true, true)
	# the layer posts in the slot
	for ly in _post_layers(side):
		_post(side, ly)


## The heights of the layer posts on a wing: every walkable layer from the podium up that fits in
## the slot (not the front wing's L4: the main door is there).
func _post_layers(side: String) -> Array:
	var out: Array = []
	var top := Plan.deck_y(side) - Plan.DECK_SLAB - SLOT_HEAD - POST_H - 4.0
	for i in range(Plan.PODIUM_LAYER, Plan.TOP_LAYER):
		var y := Plan.layer_y(i)
		if y > top:
			continue
		if side == "s" and i == Plan.ENTRY_LAYER:
			continue
		out.append(y)
	return out


# -------------------------------------------------------------------------------------------
# world helpers

static func _w3(side: String, t: float, o: float, y: float) -> Vector3:
	var p := _xd(side, t, o)
	return Vector3(p.x, y, -p.y)


## World unit vectors: out of the face, along +t.
static func _o3(side: String) -> Vector3:
	return Plan.side_n(side)


static func _t3(side: String) -> Vector3:
	var v := _tan(side)
	return Vector3(v.x, 0.0, -v.y)


## The window channel's middle (o) on the wing side faces.
static func _chan_o() -> float:
	return (Plan.HALF_CORE + REVEAL_D + Plan.WING_OUT - Plan.SLOT_DEPTH - BACK_T) * 0.5


# -------------------------------------------------------------------------------------------
# light

## A lit pane: clean glowing glass with a few bars, brighter at the bottom.
func _pane(bl: Vector3, br: Vector3, h: float, n: Vector3, col: Color, rows: int, inten: float, cols := 1) -> void:
	var up := Vector3(0, h, 0)
	b.view_origin = (bl + br) * 0.5 + up * 0.5 + n * 1000.0
	b.window(bl, br, br + up, bl + up, {
		"color": col, "cols": cols, "rows": rows, "bar": 0.025,
		"intensity": inten, "bottom_boost": 0.35, "top_dim": 0.2, "mullion": 0.25, "fog": 0.0})


## A layer post at layer height ly: a ledge with a solid parapet across the slot, a lit door on
## the slot's back wall, and its warm falloff on the back, the cheeks, the ledge and the soffit
## of the next ledge above (additive spill grids, tower/paint.gd).
func _post(side: String, ly: float) -> void:
	var e := Plan.WING_OUT
	var hs := Plan.SLOT_W * 0.5
	var ob := e - Plan.SLOT_DEPTH
	var y0 := Plan.podium_y()
	var on := _o3(side)
	var tn := _t3(side)
	var fl := ly
	if ly <= y0 + 0.01:
		# the patrol layer (L3): the slot's own floor, a thin slab on the podium line
		fl = y0 + LEDGE_FLOOR
		fbox(side, -hs, hs, ob, e, y0, fl, k.pier(), true, false)
	else:
		fbox(side, -hs, hs, ob, e, ly - LEDGE_T, ly, k.pier(), true, true)
	fbox(side, -hs, hs, e - PARAPET_T, e, fl, fl + Plan.PARAPET_H, k.pier(), true, false)
	# the door
	var bl := _w3(side, -POST_W * 0.5, ob + 0.06, fl)
	var br := _w3(side, POST_W * 0.5, ob + 0.06, fl)
	_pane(bl, br, POST_H, on, Plan.LIT, 2, 1.0, 2)
	# its light: a segment up the door, a little in front of it
	var src := Paint.segment(_w3(side, 0.0, ob + 0.5, fl + 0.4), _w3(side, 0.0, ob + 0.5, fl + POST_H - 0.5), POST_REACH, POST_GAIN, Plan.LIT)
	var srcs := [src]
	# back wall round the door (the door itself covers its middle)
	Paint.spill(b, _w3(side, -hs, ob, fl), tn * Plan.SLOT_W, Vector3(0, POST_SPILL_H, 0), 12, 16, on, srcs, 0.05)
	# the two cheeks
	for s in [-1.0, 1.0]:
		var cn: Vector3 = -tn * s
		Paint.spill(b, _w3(side, s * hs, ob, fl), on * Plan.SLOT_DEPTH, Vector3(0, POST_SPILL_H, 0), 5, 16, cn, srcs, 0.05)
	# the ledge's floor and the parapet's inner face
	Paint.spill(b, _w3(side, -hs, ob, fl), tn * Plan.SLOT_W, on * (Plan.SLOT_DEPTH - PARAPET_T), 12, 5, Vector3.UP, srcs, 0.04)
	Paint.spill(b, _w3(side, -hs, e - PARAPET_T, fl), tn * Plan.SLOT_W, Vector3(0, Plan.PARAPET_H, 0), 12, 2, -on, srcs, 0.04)


## One tall narrow window strip in the channel of a wing side face (sign s: the +t or -t side):
## dark glass in a deep reveal, with the lit stretches of LIT_STRIPS on it.
func _strip(side: String, s: float) -> void:
	var w := Plan.WING_HALF_W
	var oc := _chan_o()
	var y0 := Plan.podium_y() + STRIP_FOOT
	var y1 := Plan.deck_y(side) - Plan.DECK_SLAB - STRIP_HEAD
	var tt := s * (w - CHAN_D + 0.05)
	var n := _t3(side) * s
	var a := _w3(side, tt, oc - STRIP_W * 0.5, y0)
	var bb := _w3(side, tt, oc + STRIP_W * 0.5, y0)
	var up := Vector3(0, y1 - y0, 0)
	b.quad(a, bb, bb + up, a + up, Plan.GLASS_DARK, n)
	for ls in LIT_STRIPS:
		if ls[0] != side or float(ls[1]) != s:
			continue
		var la: float = ls[2]
		var lb: float = la + float(ls[3])
		var pa := a + n * 0.04 + Vector3(0, la - y0, 0)
		var pb := bb + n * 0.04 + Vector3(0, la - y0, 0)
		_pane(pa, pb, lb - la, n, Plan.LIT, maxi(2, int(round((lb - la) / STRIP_BAY))), 0.95)
		var src := Paint.segment(_w3(side, s * (w - CHAN_D + 0.4), oc, la + 0.5), _w3(side, s * (w - CHAN_D + 0.4), oc, lb - 0.5), STRIP_REACH, STRIP_GAIN, Plan.LIT)
		var srcs := [src]
		# the channel's back round the strip and its two cheeks
		var back0 := _w3(side, s * (w - CHAN_D), oc - CHAN_W * 0.5, la - 4.0)
		var along := _o3(side) * CHAN_W
		Paint.spill(b, back0, along, Vector3(0, lb - la + 8.0, 0), 4, 16, n, srcs, 0.05)
		for q in [-1.0, 1.0]:
			var ch := _w3(side, s * (w - CHAN_D), oc + q * CHAN_W * 0.5, la - 4.0)
			Paint.spill(b, ch, n * CHAN_D, Vector3(0, lb - la + 8.0, 0), 2, 16, -_o3(side) * q, srcs, 0.05)
