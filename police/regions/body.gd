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
##   - Each wing side: one deep window channel (dark glass) and, under the deck slab where the
##     hangar plant is, one recessed LOUVRE PANEL (_wing_body).
## SECOND LAYER (round 2, police_detail_pass.md), in clusters with calm stone between:
##   - SERVICE SPINES: duct bundles in four of the eight re-entrant corners, one per quadrant
##     (DUCT_CORNERS), organ-pipe heads, a collar every 40 m, stepped caps; the other four empty.
##   - CONCRETE JOINTS at L4 .. L7 round wings, corner piers and the core above the decks (not in
##     entry_clear() nor hangar_clear()).
##   - LAYER POSTS: the house railing on each ledge, a hood slab, the police lamp block on its
##     bracket slab, the layer's numeral as unlit relief; two-leaf door with a lit transom.
##   - the north wing end (the working side): a cable trunk and a pair of intake hoods.
##   - the L8 shoulder round the neck: a gallery with the house railing all round.
## LIGHT: the layer posts' doors and lamps with their falloff (none added on the north: its posts
##   keep round 1's door and an unlit lamp block), seven lit stretches in the window channels.
## KEEP-OUTS: entry_clear() on the front wing's end face is one plain flat wall at d = -WING_OUT;
##   hangar_clear(side) on the core is plain at the core's face; nothing on the deck slabs; the
##   core's roof at top_y0() is a plain flat DEEP top (the neck stands on it).
## Axes: x east, d north (world z = -d), y up. Face frames: o = out from the axis along the
##   side's direction, t = along the face (t = (-v.y, v.x) for the side direction v).

const Plan = preload("res://police/plan.gd")
const PKit = preload("res://police/kit.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Paint = preload("res://tower/paint.gd")
const Letters = preload("res://press/letters.gd")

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
## ---- round 2: the layer posts' second layer --------------------------------------------------
const DOOR_W := 4.0            ## the widened two-leaf door (not on the north) ...
const DOOR_H := 5.4
const TRANSOM_GAP := 0.3       ## ... with a lit transom above it
const TRANSOM_H := 1.3
const HOOD_OVER := 0.6         ## the plain hood slab over the door: overhang each side ...
const HOOD_OUT := 1.2          ## ... depth, thickness
const HOOD_T := 0.5
const LAMP_ABOVE := 1.4        ## the police lamp: its bracket slab this far above the hood ...
const BRACKET_W := 1.6
const BRACKET_OUT := 1.9
const BRACKET_T := 0.4
const LAMP := 1.2              ## ... and the lamp block on it
const LAMP_REACH := 9.0
const LAMP_GAIN := 1.1
const NUM_H := 4.0             ## the layer's numeral beside the door (unlit relief)
const NUM_Y := 2.2
const NUM_DEPTH := 0.25
const NUM_LIFT := 0.35         ## how far it leans from DEEP toward PIER
## ---- round 2: the house railing (police_detail_pass.md) -----------------------------------------
const RAIL_W := 0.35
const RAIL_T := 0.25
const RAIL_GAP := 0.4          ## the shadow between the parapet's top and the rail
const RAIL_BLOCK := 0.5
const RAIL_EVERY := 4.0
const RAIL_MIX := 0.5
## ---- round 2: concrete joints ------------------------------------------------------------------
const JOINT_H := 0.3
const JOINT_O := 0.1           ## the dark band stands this far proud (over the edge strips)
## ---- round 2: plant floor louvres under each deck -----------------------------------------------
const LOUV_W := 14.0
const LOUV_H := 20.0
const LOUV_TOP := 5.0          ## the panel's head stands this far under the roof slab
const LOUV_D := 1.6            ## its recess
const LOUV_PITCH := 1.6        ## the slats
const LOUV_SLAT := 0.45
const LOUV_SLAT_IN := 0.25     ## slat fronts this far behind the face
const CHAN_GAP := 6.0          ## solid stone between the window channel's top and the panel
## ---- round 2: the duct bundles ([size, t offset, o offset, head under the wing's roof]) --------
const DUCTS := [
	[3.4, 0.0, 0.0, 5.0],
	[2.6, 0.0, 3.8, 13.0],
	[2.4, 3.8, 0.0, 22.0],
	[2.0, 0.0, 6.8, 34.0],
]
## [the wing the bundle leans on (on its +t side), how many ducts]: one per quadrant
const DUCT_CORNERS := [["s", 4], ["e", 3], ["n", 2], ["w", 3]]
const DUCT_COLLAR_FIRST := 28.0
const DUCT_COLLAR_EVERY := 40.0
const DUCT_COLLAR_H := 1.4
const DUCT_COLLAR_OUT := 0.45
const DUCT_CAP_OUT := 0.5
const DUCT_CAP_H := 1.6
const DUCT_CAP_IN := 0.5
const DUCT_TOP_H := 1.2
## ---- round 2: the north wing end's plant -------------------------------------------------------
const TRUNK_T := -14.0         ## the cable trunk on the east pier (north frame: -t is east)
const TRUNK_W := 2.6
const TRUNK_OUT := 1.2
const TRUNK_HEAD := 18.0
const HOODS_T := [10.2, 17.8]  ## the pair of intake hoods on the west pier
const HOOD_Y := 14.0           ## above L4
const INTAKE_W := 6.8
const INTAKE_H := 9.0
const INTAKE_OUT := 3.0
const INTAKE_MOUTH := 2.6

var b
var k


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	k = PKit.new(b)
	_core()
	for side in Plan.SIDES:
		_wing(side)
	for dc in DUCT_CORNERS:
		_ducts(String(dc[0]), int(dc[1]))
	_gallery()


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
	_wing_body(side, y0, yt)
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
	# the roof slab: the deck floor, top exactly at deck_y
	fbox(side, -w - SLAB_LIP, w + SLAB_LIP, c, e + SLAB_LIP, yt, yd, k.pier(), true, true)
	# the layer posts in the slot
	for pl in _post_layers(side):
		_post(side, int(pl[0]), float(pl[1]))
	_joints(side)
	if side == "n":
		_north_plant(yt)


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
		if i == Plan.PODIUM_LAYER and (side == "e" or side == "w") and Plan.flank_on(side):
			continue   # the depot's upper house stands against the wing end from L3 to L4
		out.append([i, y])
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


## A layer post at walkable layer i (height ly): a ledge across the slot with the house railing,
## a lit two-leaf door with a lit transom on the slot's back wall under a plain hood slab, the
## police lamp (a lit block on a short bracket slab) above it, the layer's numeral beside it as
## unlit relief, and the warm falloff of door and lamp on the back, the cheeks, the ledge and the
## railing (additive spill grids, tower/paint.gd). The north wing (the working side, no new light
## on the north face) keeps round 1's door and an unlit lamp block.
func _post(side: String, i: int, ly: float) -> void:
	var e := Plan.WING_OUT
	var hs := Plan.SLOT_W * 0.5
	var ob := e - Plan.SLOT_DEPTH
	var y0 := Plan.podium_y()
	var on := _o3(side)
	var tn := _t3(side)
	var fl := ly
	var north := side == "n"
	if ly > y0 + 0.01:
		fbox(side, -hs, hs, ob, e, ly - LEDGE_T, ly, k.pier(), true, true)
	# (L3: the podium's roof is the slot's floor; the podium is flush with the wing ends)
	# the depot's roof terrace continues the L4 ledge on the east and west wings: no rail across
	# the route from the police door onto it
	var onto_depot := i == Plan.DEPOT_LAYER and (side == "e" or side == "w") and Plan.flank_on(side)
	if not onto_depot:
		_house_rail(side, -hs, hs, e, fl, true, true)
	# the door (and transom)
	var dw := POST_W if north else DOOR_W
	var dh := POST_H if north else DOOR_H
	var bl := _w3(side, -dw * 0.5, ob + 0.06, fl)
	var br := _w3(side, dw * 0.5, ob + 0.06, fl)
	_pane(bl, br, dh, on, Plan.LIT, 1, 1.0, 2)
	var top := fl + dh
	if not north:
		var ta := top + TRANSOM_GAP
		_pane(bl + Vector3(0, ta - fl, 0), br + Vector3(0, ta - fl, 0), TRANSOM_H, on, Plan.LIT, 1, 0.9, 3)
		top = ta + TRANSOM_H
	# the hood slab over the door, the bracket slab and the lamp block above it
	fbox(side, -dw * 0.5 - HOOD_OVER, dw * 0.5 + HOOD_OVER, ob, ob + HOOD_OUT, top + 0.3, top + 0.3 + HOOD_T, k.pier())
	var by := top + 0.3 + HOOD_T + LAMP_ABOVE
	fbox(side, -BRACKET_W * 0.5, BRACKET_W * 0.5, ob, ob + BRACKET_OUT, by - BRACKET_T, by, k.pier())
	var lh := LAMP * 0.5
	var lo0 := ob + BRACKET_OUT - LAMP - 0.1
	var lo1 := lo0 + LAMP
	fbox(side, -lh, lh, lo0, lo1, by, by + LAMP, k.pier())
	var lamp_c := _w3(side, 0.0, (lo0 + lo1) * 0.5, by + lh)
	var col: Color = Plan.GLASS_DARK if north else Plan.LIT_HOT
	var inset := 0.12
	var gl := LAMP - 2.0 * inset
	var gup := Vector3(0, gl, 0)
	# lit panes on the lamp's front and two sides (unlit glass on the north)
	var f0 := _w3(side, -lh + inset, lo1 + 0.03, by + inset)
	var f1 := _w3(side, lh - inset, lo1 + 0.03, by + inset)
	if north:
		b.quad(f0, f1, f1 + gup, f0 + gup, col, on)
	else:
		_pane(f0, f1, gl, on, col, 1, 1.0)
	for sd in [-1.0, 1.0]:
		var s0 := _w3(side, sd * (lh + 0.03), lo0 + inset, by + inset)
		var s1 := _w3(side, sd * (lh + 0.03), lo1 - inset, by + inset)
		var sn: Vector3 = tn * sd
		if north:
			b.quad(s0, s1, s1 + gup, s0 + gup, col, sn)
		else:
			_pane(s0, s1, gl, sn, col, 1, 1.0)
	# the light: a segment up the door a little in front of it, and the lamp
	var srcs: Array = [Paint.segment(_w3(side, 0.0, ob + 0.5, fl + 0.4), _w3(side, 0.0, ob + 0.5, top - 0.5), POST_REACH, POST_GAIN, Plan.LIT)]
	if not north:
		srcs.append(Paint.point(lamp_c + on * 0.2, LAMP_REACH, LAMP_GAIN, Plan.LIT))
	# the layer's numeral beside the door: unlit relief, a shade lighter than the slot's back
	var nt := (dw * 0.5 + hs) * 0.5 + 0.3
	Letters.emit(b, str(i + 1), _w3(side, nt, ob, fl + NUM_Y), on, NUM_H, Callable(self, "_num_col").bind(srcs), {"depth": NUM_DEPTH})
	# back wall round the door (the door itself covers its middle)
	Paint.spill(b, _w3(side, -hs, ob, fl), tn * Plan.SLOT_W, Vector3(0, POST_SPILL_H, 0), 12, 20, on, srcs, 0.05)
	# the two cheeks
	for s in [-1.0, 1.0]:
		var cn: Vector3 = -tn * s
		Paint.spill(b, _w3(side, s * hs, ob, fl), on * Plan.SLOT_DEPTH, Vector3(0, POST_SPILL_H, 0), 5, 20, cn, srcs, 0.05)
	# the ledge's floor and the parapet's inner face
	Paint.spill(b, _w3(side, -hs, ob, fl), tn * Plan.SLOT_W, on * (Plan.SLOT_DEPTH - PARAPET_T), 12, 5, Vector3.UP, srcs, 0.04)
	if not onto_depot:
		Paint.spill(b, _w3(side, -hs, e - PARAPET_T, fl), tn * Plan.SLOT_W, Vector3(0, Plan.PARAPET_H, 0), 12, 2, -on, srcs, 0.04)


## The numerals' relief: the slot's dark stone a shade lighter, lit only by the door's light.
func _num_col(p: Vector3, n: Vector3, srcs: Array) -> Color:
	var nn := Vector3(n.x, 0.0, n.z) if absf(n.y) < 0.5 else Vector3(0.0, 0.0, 1.0)
	var base := Plan.stone_col(Plan.DEEP.lerp(Plan.PIER, NUM_LIFT), p, nn)
	return Paint.shade(base, 1.0, srcs, p, n)


## One tall narrow window strip in the channel of a wing side face (sign s: the +t or -t side):
## dark glass in a deep reveal, with the lit stretches of LIT_STRIPS on it.
func _strip(side: String, s: float) -> void:
	var w := Plan.WING_HALF_W
	var oc := _chan_o()
	var y0 := Plan.podium_y() + STRIP_FOOT
	var y1 := _chan_top(side) - STRIP_HEAD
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


# -------------------------------------------------------------------------------------------
# round 2: the wing's body in sections (window channel, plant floor with its louvre panel)

## The window channel's top on a wing's side faces (above it: solid, then the louvre panel).
func _chan_top(side: String) -> float:
	return _louv_y0(side) - CHAN_GAP


func _louv_y0(side: String) -> float:
	return Plan.deck_y(side) - Plan.DECK_SLAB - LOUV_TOP - LOUV_H


## The wing's inner block (core face .. slot back), in four sections from the podium up: the window
## channel on both side faces, solid stone, the plant floor's recessed louvre panel, solid stone.
func _wing_body(side: String, y0: float, yt: float) -> void:
	var c := Plan.HALF_CORE
	var w := Plan.WING_HALF_W
	var oi := Plan.WING_OUT - Plan.SLOT_DEPTH - BACK_T
	var oc := _chan_o()
	var cw := CHAN_W * 0.5
	var lw := LOUV_W * 0.5
	var o0 := c + REVEAL_D
	var ch1 := _chan_top(side)
	var l0 := _louv_y0(side)
	var l1 := l0 + LOUV_H
	# the channel section
	fbox(side, -w, w, o0, oc - cw, y0, ch1, k.wall(), true, false)
	fbox(side, -w + CHAN_D, w - CHAN_D, oc - cw, oc + cw, y0, ch1, k.deep(), true, false)
	fbox(side, -w, w, oc + cw, oi, y0, ch1, k.wall(), true, false)
	# solid stone between
	fbox(side, -w, w, o0, oi, ch1, l0, k.wall(), true, true)
	# the louvre section: the panel is a recess LOUV_D deep, its back dark, slats across it
	fbox(side, -w, w, o0, oc - lw, l0, l1, k.wall(), true, true)
	fbox(side, -w + LOUV_D, w - LOUV_D, oc - lw, oc + lw, l0, l1, k.deep(), true, true)
	fbox(side, -w, w, oc + lw, oi, l0, l1, k.wall(), true, true)
	var y := l0 + LOUV_PITCH * 0.6
	while y + LOUV_SLAT < l1 - 0.4:
		for s in [-1.0, 1.0]:
			var ta: float = s * (w - LOUV_D)
			var tb: float = s * (w - LOUV_SLAT_IN)
			fbox(side, minf(ta, tb), maxf(ta, tb), oc - lw, oc + lw, y, y + LOUV_SLAT, k.pier())
		y += LOUV_PITCH
	# solid stone up to the roof slab
	fbox(side, -w, w, o0, oi, l1, yt, k.wall(), true, false)


# -------------------------------------------------------------------------------------------
# round 2: the house railing

## The rail's stone: the pier stone leaning toward the edge light on every face (also its top), so
## it reads as one thin light line along the walkable edge.
func _rail_col(p: Vector3, n: Vector3) -> Color:
	var nn := Vector3(n.x, 0.0, n.z) if absf(n.y) < 0.5 else Vector3(0.0, 0.0, 1.0)
	return Plan.stone_col(Plan.PIER, p, nn).lerp(Plan.EDGE, RAIL_MIX)


## The house railing along a side's frame at outer face o_out, from t0 to t1, on floor y: the
## solid parapet (Plan.PARAPET_H), blunt blocks every RAIL_EVERY m and the flat rail on them.
## end0 / end1: put a block at that end (false where another run's block already stands).
func _house_rail(side: String, t0: float, t1: float, o_out: float, y: float, end0: bool, end1: bool) -> void:
	var ph := Plan.PARAPET_H
	fbox(side, t0, t1, o_out - PARAPET_T, o_out, y, y + ph, k.pier(), true, false)
	var om := o_out - PARAPET_T * 0.5
	var rw := RAIL_W * 0.5
	var bl := RAIL_BLOCK * 0.5
	var ta := t0 + bl
	var tb := t1 - bl
	var n := maxi(1, int(ceil((tb - ta) / RAIL_EVERY)))
	for j in n + 1:
		if (j == 0 and not end0) or (j == n and not end1):
			continue
		var tc := lerpf(ta, tb, float(j) / float(n))
		fbox(side, tc - bl, tc + bl, om - rw, om + rw, y + ph, y + ph + RAIL_GAP, k.pier(), false, false)
	fbox(side, t0, t1, om - rw, om + rw, y + ph + RAIL_GAP, y + ph + RAIL_GAP + RAIL_T, Callable(self, "_rail_col"))


## The core's shoulder at L8 round the neck: a walkable gallery under the watch; the house railing
## along its outer edge all round, corners joined (each run owns the corner at its +t end).
func _gallery() -> void:
	var c := Plan.HALF_CORE
	for side in Plan.SIDES:
		_house_rail(side, -c + PARAPET_T, c, c, Plan.top_y0(), false, true)


# -------------------------------------------------------------------------------------------
# round 2: concrete joints

## A thin horizontal shadow joint on a face (frame side, plane o, t0..t1) at height y: a dark band
## standing JOINT_O proud (over the edge strips), so the line runs on round the corners.
func _joint(side: String, t0: float, t1: float, o: float, y: float) -> void:
	if t1 - t0 < 0.3:
		return
	fbox(side, t0, t1, o - 0.3, o + JOINT_O, y - JOINT_H * 0.5, y + JOINT_H * 0.5, Plan.DEEP)


## A joint on the wing's side face at t = s * w, from o0 to o1.
func _joint_side(side: String, s: float, o0: float, o1: float, y: float) -> void:
	var w := Plan.WING_HALF_W
	var ta: float = s * (w - 0.3)
	var tb: float = s * (w + JOINT_O)
	fbox(side, minf(ta, tb), maxf(ta, tb), o0, o1, y - JOINT_H * 0.5, y + JOINT_H * 0.5, Plan.DEEP)


## The joints of one side at the walkable layers L4 .. L7: round the wing (its two side faces and its
## end's piers) and on the core's face (the corner piers; above the deck the whole face, not in the
## recess and not inside hangar_clear()). None inside entry_clear().
func _joints(side: String) -> void:
	var c := Plan.HALF_CORE
	var w := Plan.WING_HALF_W
	var e := Plan.WING_OUT
	var hs := Plan.SLOT_W * 0.5
	var yd := Plan.deck_y(side)
	var yt := yd - Plan.DECK_SLAB
	var hc: Array = Plan.hangar_clear(side)
	var r0: float = float(hc[3]) + CORE_RECESS_GAP
	var r1 := Plan.top_y0() - CORE_RECESS_HEAD
	var ec := Plan.entry_clear()
	var oc := _chan_o()
	for i in range(Plan.ENTRY_LAYER, Plan.TOP_LAYER):
		var y := Plan.layer_y(i)
		if y < yt - 1.0:
			# wing sides, broken at the window channel (or the louvre panel)
			var gw := CHAN_W * 0.5
			if y > _louv_y0(side) - 0.5:
				gw = LOUV_W * 0.5
			var in_entry := side == "s" and y > float(ec[2]) and y < float(ec[3])
			for s in [-1.0, 1.0]:
				_joint_side(side, s, c + REVEAL_D, oc - gw, y)
				_joint_side(side, s, oc + gw, e if in_entry else e + JOINT_O, y)
			# the end's two piers (not inside entry_clear on the front)
			if not in_entry:
				_joint(side, -w - JOINT_O, -hs, e, y)
				_joint(side, hs, w + JOINT_O, e, y)
			# the corner piers' faces on this side (below the deck the wing hides the rest)
			_joint(side, -c - JOINT_O, -w, c, y)
			_joint(side, w, c + JOINT_O, c, y)
		elif y > yd + 0.5 and y < Plan.top_y0() - 1.0:
			if y >= float(hc[2]) - 0.5 and y <= float(hc[3]) + 0.5:
				continue
			if y > r0 and y < r1:
				_joint(side, -c - JOINT_O, -hs, c, y)
				_joint(side, hs, c + JOINT_O, c, y)
			else:
				_joint(side, -c - JOINT_O, c + JOINT_O, c, y)


# -------------------------------------------------------------------------------------------
# round 2: the service spines (duct bundles in four re-entrant corners) and the north plant

## A bundle of square ducts standing in the re-entrant corner on the +t side of `side`'s wing
## (against the wing's side face and the core's corner pier), from the podium up to a few metres
## under the wing's deck, organ-pipe heights, a broad collar every DUCT_COLLAR_EVERY m, blunt
## stepped caps. n: how many of DUCTS to use.
func _ducts(side: String, n: int) -> void:
	var c := Plan.HALF_CORE
	var w := Plan.WING_HALF_W
	var y0 := Plan.podium_y()
	var yt := Plan.deck_y(side) - Plan.DECK_SLAB
	for j in n:
		var d: Array = DUCTS[j]
		var sz: float = d[0]
		var t0: float = w + float(d[1])
		var o0: float = c + float(d[2])
		var y1: float = yt - float(d[3])
		fbox(side, t0, t0 + sz, o0, o0 + sz, y0, y1, k.pier(), false, false)
		fedge(side, t0 + sz, o0 + sz, 1.0, 1.0, y0, y1)
		var cy := y0 + DUCT_COLLAR_FIRST
		while cy + DUCT_COLLAR_H < y1 - 8.0:
			var g := DUCT_COLLAR_OUT
			fbox(side, maxf(t0 - g, w), t0 + sz + g, maxf(o0 - g, c), o0 + sz + g, cy, cy + DUCT_COLLAR_H, k.pier())
			cy += DUCT_COLLAR_EVERY
		# the stepped cap
		var g2 := DUCT_CAP_OUT
		fbox(side, maxf(t0 - g2, w), t0 + sz + g2, maxf(o0 - g2, c), o0 + sz + g2, y1, y1 + DUCT_CAP_H, k.pier())
		fbox(side, t0 + DUCT_CAP_IN, t0 + sz - DUCT_CAP_IN, o0 + DUCT_CAP_IN, o0 + sz - DUCT_CAP_IN, y1 + DUCT_CAP_H, y1 + DUCT_CAP_H + DUCT_TOP_H, k.pier())


## The north wing's end (the working side): a cable trunk up the east pier and a pair of intake
## hoods on the west pier, nothing else. Unlit (no new light on the north face).
func _north_plant(yt: float) -> void:
	var side := "n"
	var e := Plan.WING_OUT
	var y0 := Plan.podium_y()
	# the cable trunk (in the north frame, -t is east)
	fbox(side, TRUNK_T - TRUNK_W * 0.5, TRUNK_T + TRUNK_W * 0.5, e, e + TRUNK_OUT, y0 + 4.0, yt - TRUNK_HEAD, k.pier())
	fedge(side, TRUNK_T + TRUNK_W * 0.5, e + TRUNK_OUT, 1.0, 1.0, y0 + 4.0, yt - TRUNK_HEAD)
	# the two intake hoods: a box standing proud, its mouth a dark band low on its front
	var hy := Plan.layer_y(Plan.ENTRY_LAYER) + HOOD_Y
	for tc in HOODS_T:
		var t0: float = float(tc) - INTAKE_W * 0.5
		var t1: float = float(tc) + INTAKE_W * 0.5
		fbox(side, t0, t1, e, e + INTAKE_OUT, hy, hy + INTAKE_H, k.pier())
		fbox(side, t0 + 0.4, t1 - 0.4, e + INTAKE_OUT - 0.5, e + INTAKE_OUT + 0.02, hy + 0.4, hy + 0.4 + INTAKE_MOUTH, k.deep())
