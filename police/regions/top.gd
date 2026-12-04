extends RefCounted
## Scene "police", part "top": Plan.top_y0() .. Plan.top_apex_y(): THE WATCH.
## The room with the overview of the whole city: central dispatch round the map table, the look-out
## gallery on all four sides, the radio, the searchlights. A broad flat HEAD overhanging a slimmer
## NECK on all four sides on one clean splayed soffit (a hammerhead), brutalist: slabs, one long
## dark slot per face, blunt blocks.
## FORM (bottom to top)
##   neck    plain, 2 * HALF_NECK square, one deep vertical slot up the middle of each face (the line
##           of the body's slots), four corner piers with lighter edges. The telephone exchange: blind.
##   splay   one inverted truncated pyramid from the neck out to the head's edge (DEEP, no corbels).
##   head    a broad flat block. Each face: ONE recessed slot of dark glass (the look-out gallery),
##           WATCH_IN deep, a splayed sill, divided into SEGS panes by broad blind piers; a few panes
##           lit (never symmetric, never the whole slot). POLICE in lit strokes above the slot on the
##           south and north faces. Lighter strips on the vertical corners and along the top and
##           bottom edges.
##   roof    one blunt radio block set back to the north (no fins: the head is stronger without;
##           fins on it read as horns or a stepped hat), and two searchlight emplacements (short
##           blunt blocks) on opposite corners, each with one lit lens face under a brow. The beams are an actor: police/actors/searchlights.gd.
## LIGHT: painted only (tower/light.gd area sources). Every lit pane, the letters and the lenses
## are area sources; the stone round them (sill, pier cheeks, the slot's soffit, the face round the
## letters, the lens brow) takes the warm falloff per vertex, so those faces are tessellated.
## Axes: x east, d north (world z = -d), y up. Face frame (s, o, y) as press/regions/top.gd: s left
## -> right seen from outside the face, o out from the face plane. Faces: 0 south (the front),
## 1 east, 2 north, 3 west.

const Plan = preload("res://police/plan.gd")
const PKit = preload("res://police/kit.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")
const Letters = preload("res://press/letters.gd")

const NECK_SLOT_W := 12.0          ## the neck's slot (as the body's wing slots) ...
const NECK_SLOT_D := 5.0           ## ... and its depth
const WATCH_IN := 4.0              ## how deep the watch slot is cut into the head
const WATCH_HALF := 47.0           ## the slot runs s = -WATCH_HALF .. WATCH_HALF (solid corners beyond)
const SILL_RISE := 1.2             ## the splayed sill: its back edge this much above its front edge
const SEGS := 7                    ## panes per face
const SLOT_PIER := 2.6             ## the blind piers between the panes
## lit panes per face (index 0..SEGS-1, left to right seen from outside): loose, never symmetric
const LIT_SEGS := {0: [1, 4], 1: [5], 2: [2, 3], 3: [1]}
const NAME_Y := 24.5               ## the letters' baseline above head_y0()
const RADIO := [-28.0, 28.0, 4.0, 36.0]       ## the radio block in plan [x0, x1, d0, d1], set back north
const LAMPS := Plan.TOP_LAMPS
const LAMP_HALF := Plan.TOP_LAMP_HALF
const LAMP_H := Plan.TOP_LAMP_H
const CELL := 2.5                  ## tessellation of faces that take painted light

var b
var k
var srcs: Array = []


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0              # the open world fogs it like every building; the design scene has no fog
	k = PKit.new(b)
	_setup_lights()
	_neck()
	_splay()
	_head()
	_roof()


# =====================================================================================
# face frame (as press/regions/top.gd)
# =====================================================================================

static func _n(f: int) -> Vector2:
	match f:
		0: return Vector2(0, -1)
		1: return Vector2(1, 0)
		2: return Vector2(0, 1)
	return Vector2(-1, 0)


static func fp(f: int, e: float, s: float, o: float, y: float) -> Vector3:
	var nn := _n(f)
	var r := Vector2(-nn.y, nn.x)
	var x := r.x * s + nn.x * (e + o)
	var d := r.y * s + nn.y * (e + o)
	return Vector3(x, y, -d)


static func fn3(f: int) -> Vector3:
	var nn := _n(f)
	return Vector3(nn.x, 0, -nn.y)


static func sd3(f: int) -> Vector3:
	return fp(f, 0.0, 1.0, 0.0, 0.0) - fp(f, 0.0, 0.0, 0.0, 0.0)


# =====================================================================================
# shading
# =====================================================================================

func _lit_wall(p: Vector3, n: Vector3) -> Color:
	return Light.lit(k.wall_col(p, n), p, n, srcs)


func _lit_pier(p: Vector3, n: Vector3) -> Color:
	return Light.lit(k.pier_col(p, n), p, n, srcs)


func _lit_deep(p: Vector3, n: Vector3) -> Color:
	return Light.lit(Plan.DEEP, p, n, srcs)


func lwall() -> Callable:
	return Callable(self, "_lit_wall")


func lpier() -> Callable:
	return Callable(self, "_lit_pier")


func ldeep() -> Callable:
	return Callable(self, "_lit_deep")


func _slot_y0() -> float:
	return Plan.head_y0() + Plan.WATCH_SLOT_Y


func _slot_y1() -> float:
	return _slot_y0() + Plan.WATCH_SLOT_H


## Pane i of a face: [s0, s1].
static func _seg(i: int) -> Array:
	var w := (2.0 * WATCH_HALF - float(SEGS - 1) * SLOT_PIER) / float(SEGS)
	var s0 := -WATCH_HALF + float(i) * (w + SLOT_PIER)
	return [s0, s0 + w]


func _setup_lights() -> void:
	srcs.clear()
	var e := Plan.TOP_HALF_HEAD - WATCH_IN
	var y0 := _slot_y0() + SILL_RISE
	var y1 := _slot_y1()
	for f in LIT_SEGS:
		for i in LIT_SEGS[f]:
			var sg := _seg(i)
			var c := fp(f, e, (sg[0] + sg[1]) * 0.5, 0.1, (y0 + y1) * 0.5)
			srcs.append(Light.area(c, fn3(f), sd3(f) * (sg[1] - sg[0]) * 0.5, Vector3(0, (y1 - y0) * 0.5, 0), 1.6, 6.0))
	# the letters: one broad soft source per face along the word
	var w := Letters.width(Plan.NAME, Plan.NAME_LETTER, {})
	var yn := Plan.head_y0() + NAME_Y + Plan.NAME_LETTER * 0.5
	for f in [0, 2]:
		# standing 3 m out and shining back onto the face (a source in the face's own plane only grazes it)
		srcs.append(Light.area(fp(f, Plan.TOP_HALF_HEAD, 0.0, 3.0, yn), -fn3(f), sd3(f) * w * 0.5, Vector3(0, Plan.NAME_LETTER * 0.4, 0), 0.4, 5.0, Vector2(1, 1)))
	# the lenses
	for L in LAMPS:
		var f: int = L[2]
		var c := _lamp_lens_c(L)
		srcs.append(Light.area(c, fn3(f), sd3(f) * 2.6, Vector3(0, 1.4, 0), 1.0, 3.0))


# =====================================================================================
# geometry helpers
# =====================================================================================

## Tessellated quad a-b-c-d facing n.
func gquad(a: Vector3, bq: Vector3, c: Vector3, d: Vector3, n: Vector3, shade, cell := CELL) -> void:
	var nu := clampi(ceili(maxf(a.distance_to(bq), d.distance_to(c)) / cell), 1, 60)
	var nv := clampi(ceili(maxf(a.distance_to(d), bq.distance_to(c)) / cell), 1, 60)
	for i in nu:
		var u0 := float(i) / nu
		var u1 := float(i + 1) / nu
		for j in nv:
			var v0 := float(j) / nv
			var v1 := float(j + 1) / nv
			b.quad(a.lerp(bq, u0).lerp(d.lerp(c, u0), v0), a.lerp(bq, u1).lerp(d.lerp(c, u1), v0),
				a.lerp(bq, u1).lerp(d.lerp(c, u1), v1), a.lerp(bq, u0).lerp(d.lerp(c, u0), v1), shade, n)


## Closed axis-aligned box with tessellated sides (top / bottom DEEP through the shade).
func tbox(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, shade, cell := CELL, top := true, bottom := true) -> void:
	var za := -d1
	var zb := -d0
	gquad(Vector3(x0, y0, zb), Vector3(x1, y0, zb), Vector3(x1, y1, zb), Vector3(x0, y1, zb), Kit.N_SOUTH, shade, cell)
	gquad(Vector3(x1, y0, za), Vector3(x0, y0, za), Vector3(x0, y1, za), Vector3(x1, y1, za), Kit.N_NORTH, shade, cell)
	gquad(Vector3(x1, y0, zb), Vector3(x1, y0, za), Vector3(x1, y1, za), Vector3(x1, y1, zb), Kit.N_EAST, shade, cell)
	gquad(Vector3(x0, y0, za), Vector3(x0, y0, zb), Vector3(x0, y1, zb), Vector3(x0, y1, za), Kit.N_WEST, shade, cell)
	if top:
		gquad(Vector3(x0, y1, zb), Vector3(x1, y1, zb), Vector3(x1, y1, za), Vector3(x0, y1, za), Kit.N_UP, shade, maxf(cell, 6.0))
	if bottom:
		gquad(Vector3(x0, y0, zb), Vector3(x1, y0, zb), Vector3(x1, y0, za), Vector3(x0, y0, za), Kit.N_DOWN, shade, maxf(cell, 6.0))


## A box in face frame f: s0..s1 along the face, o0..o1 out of plane e, y0..y1.
func fbox(f: int, e: float, s0: float, s1: float, o0: float, o1: float, y0: float, y1: float, shade, cell := CELL, top := true, bottom := true) -> void:
	var p := fp(f, e, s0, o0, y0)
	var q := fp(f, e, s1, o1, y1)
	tbox(minf(p.x, q.x), maxf(p.x, q.x), y0, y1, minf(-p.z, -q.z), maxf(-p.z, -q.z), shade, cell, top, bottom)


## A lit pane with an explicit outward normal (the window shader; brighter at the bottom).
func pane(bl: Vector3, br: Vector3, tr: Vector3, tl: Vector3, n: Vector3, style: Dictionary) -> void:
	var col: Color = Color(style.get("color", Plan.LIT))
	col.a = float(style.get("fog", 0.0))
	var cu0 := Color(float(style.get("cols", 1)), float(style.get("rows", 1)), float(style.get("bar", 0.035)), float(style.get("intensity", 1.0)))
	var cu1 := Color(float(style.get("bottom_boost", 0.3)), float(style.get("frame", 0.0)), float(style.get("top_dim", 0.2)), float(style.get("mullion", 0.12)))
	b._wtri(bl, br, tr, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), n, col, cu0, cu1)
	b._wtri(bl, tr, tl, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), n, col, cu0, cu1)


# =====================================================================================
# the neck
# =====================================================================================

func _neck() -> void:
	var n := Plan.HALF_NECK
	var y0 := Plan.top_y0()
	var y1 := Plan.splay_y0()
	var inner := n - NECK_SLOT_D
	var hs := NECK_SLOT_W * 0.5
	k.box(-inner, inner, y0, y1, -inner, inner, k.deep())
	# four corner piers (each closes itself; the slot between two of them is the deep box's face)
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var xa: float = sx * hs
			var xb: float = sx * n
			var da: float = sd * hs
			var db: float = sd * n
			k.box_edged(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db))
	# the slots' ceilings, where the splay starts (looking down)
	for f in 4:
		var a := fp(f, inner, -hs, 0.0, y1)
		var c := fp(f, n, hs, 0.0, y1)
		b.quad(Vector3(a.x, y1, a.z), Vector3(c.x, y1, a.z), Vector3(c.x, y1, c.z), Vector3(a.x, y1, c.z), Plan.DEEP, Kit.N_DOWN)


# =====================================================================================
# the splay: one clean inverted truncated pyramid, DEEP (it looks down)
# =====================================================================================

func _splay() -> void:
	var n := Plan.HALF_NECK
	var h := Plan.TOP_HALF_HEAD
	var ys := Plan.splay_y0()
	var yh := Plan.head_y0()
	for f in 4:
		var p0 := fp(f, n, -n, 0.0, ys)
		var p1 := fp(f, n, n, 0.0, ys)
		var p2 := fp(f, h, h, 0.0, yh)
		var p3 := fp(f, h, -h, 0.0, yh)
		var out := fn3(f)
		var nrm := (out * (yh - ys) + Vector3(0, -(h - n), 0)).normalized()
		gquad(p0, p1, p2, p3, nrm, ldeep(), 5.0)


# =====================================================================================
# the head: THE WATCH
# =====================================================================================

func _head() -> void:
	var h := Plan.TOP_HALF_HEAD
	var y0 := Plan.head_y0()
	var y1 := Plan.top_head_y1()
	var ya := _slot_y0()
	var yb := _slot_y1()
	var e := h - WATCH_IN
	# the band under the slot, the slot's back (glass plane), the solid above
	tbox(-h, h, y0, ya, -h, h, lwall(), CELL, false, true)
	k.box(-e, e, ya, yb, -e, e, k.deep(), false, false)
	tbox(-h, h, yb, y1, -h, h, lwall(), CELL, true, false)
	for f in 4:
		# the slot's soffit (the underside of the solid above, looking down into the slot)
		gquad(fp(f, e, -WATCH_HALF, 0.0, yb), fp(f, e, WATCH_HALF, 0.0, yb), fp(f, h, WATCH_HALF, 0.0, yb), fp(f, h, -WATCH_HALF, 0.0, yb), Kit.N_DOWN, ldeep(), 2.0)
		# the solid corners where the slot stops (their cheeks catch the end panes' light)
		fbox(f, e, WATCH_HALF, h, 0.0, WATCH_IN, ya, yb, lwall(), 2.0, false, false)
		fbox(f, e, -h, -WATCH_HALF, 0.0, WATCH_IN, ya, yb, lwall(), 2.0, false, false)
		# the splayed sill
		var s0 := fp(f, h, -WATCH_HALF, 0.0, ya)
		var s1 := fp(f, h, WATCH_HALF, 0.0, ya)
		var s2 := fp(f, e, WATCH_HALF, 0.0, ya + SILL_RISE)
		var s3 := fp(f, e, -WATCH_HALF, 0.0, ya + SILL_RISE)
		var sn := (fn3(f) * SILL_RISE + Vector3(0, WATCH_IN, 0)).normalized()
		gquad(s0, s1, s2, s3, sn, ldeep(), 1.5)
		# the blind piers between the panes
		for i in SEGS - 1:
			var sa: float = _seg(i)[1]
			fbox(f, e, sa, sa + SLOT_PIER, 0.0, WATCH_IN - 1.8, ya, yb, ldeep(), 1.5, false, false)
		# the panes: dark glass, a few lit
		var lit: Array = LIT_SEGS.get(f, [])
		for i in SEGS:
			var sg := _seg(i)
			var bl := fp(f, e, sg[0], 0.05, ya + SILL_RISE)
			var br := fp(f, e, sg[1], 0.05, ya + SILL_RISE)
			var tr := fp(f, e, sg[1], 0.05, yb)
			var tl := fp(f, e, sg[0], 0.05, yb)
			if i in lit:
				pane(bl, br, tr, tl, fn3(f), {"color": Plan.LIT, "cols": 3, "rows": 2, "bar": 0.03,
					"intensity": 1.0, "bottom_boost": 0.35, "top_dim": 0.25, "mullion": 0.1})
			else:
				b.quad(bl, br, tr, tl, {"all": Plan.GLASS_DARK, "light": 0.0}, fn3(f))
	_head_edges()
	_name(0)
	_name(2)


## Lighter strips on the head's four vertical corners and along its top and bottom edges.
func _head_edges() -> void:
	var h := Plan.TOP_HALF_HEAD
	var y0 := Plan.head_y0()
	var y1 := Plan.top_head_y1()
	var w := PKit.EDGE_W
	var o := PKit.EDGE_O
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var xa: float = sx * (h - w)
			var xb: float = sx * (h + o)
			var da: float = sd * (h - w)
			var db: float = sd * (h + o)
			k.box(minf(xa, xb), maxf(xa, xb), y0, y1, minf(da, db), maxf(da, db), k.edge())
	for yy in [[y0, y0 + w], [y1 - w, y1]]:
		for f in 4:
			fbox(f, h, -h, h, -w, o, yy[0], yy[1], k.edge(), 50.0)


func _name(f: int) -> void:
	var anchor := fp(f, Plan.TOP_HALF_HEAD, 0.0, 0.0, Plan.head_y0() + NAME_Y)
	var old: float = b.light
	b.light = 0.0
	b.view_origin = anchor + fn3(f) * 1000.0
	var face := {"all": Plan.LIT_HOT, "light": 0.0, "vgrad": [anchor.y, anchor.y + Plan.NAME_LETTER, Plan.LIT_HOT, Color("#eaa962"), 0.8]}
	Letters.emit(b, Plan.NAME, anchor, fn3(f), Plan.NAME_LETTER, face, {"depth": 0.5, "o": 0.1, "side": {"all": Color("#a8622e"), "light": 0.0}})
	b.light = old


# =====================================================================================
# the roof: the radio block, two searchlight emplacements
# =====================================================================================

func _roof() -> void:
	var y1 := Plan.top_head_y1()
	k.box_edged(RADIO[0], RADIO[1], y1, y1 + Plan.TOP_RADIO_H, RADIO[2], RADIO[3])
	for L in LAMPS:
		_lamp(L)


func _lamp_lens_c(L: Array) -> Vector3:
	var f: int = L[2]
	var c := Vector3(L[0], Plan.top_head_y1() + LAMP_H * 0.45, -float(L[1]))
	return c + fn3(f) * (LAMP_HALF + 0.06)


## A short blunt block, one face carrying the lens under a projecting brow.
func _lamp(L: Array) -> void:
	var x: float = L[0]
	var d: float = L[1]
	var f: int = L[2]
	var y1 := Plan.top_head_y1()
	var hw := LAMP_HALF
	tbox(x - hw, x + hw, y1, y1 + LAMP_H, d - hw, d + hw, lwall(), 1.0)
	# the brow over the lens
	var c := Vector3(x, 0, -d)
	var brow_a := c + fn3(f) * hw - sd3(f) * (hw + 0.5)
	var brow_b := c + fn3(f) * (hw + 1.6) + sd3(f) * (hw + 0.5)
	tbox(minf(brow_a.x, brow_b.x), maxf(brow_a.x, brow_b.x), y1 + LAMP_H - 1.0, y1 + LAMP_H, minf(-brow_a.z, -brow_b.z), maxf(-brow_a.z, -brow_b.z), lpier(), 0.8)
	# the lens: a square lit face
	var lc := _lamp_lens_c(L)
	var u := sd3(f) * 2.6
	var v := Vector3(0, 1.4, 0)
	pane(lc - u - v, lc + u - v, lc + u + v, lc - u + v, fn3(f), {"color": Plan.LIT_HOT, "cols": 1, "rows": 1, "bar": 0.0,
		"intensity": 1.2, "bottom_boost": 0.1, "top_dim": 0.1, "mullion": 0.0})
