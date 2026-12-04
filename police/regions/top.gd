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
	_neck_plant()
	_splay()
	_splay_hips()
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
	var yr := y1 + Plan.TOP_RADIO_H
	k.box_edged(RADIO[0], RADIO[1], y1, yr, RADIO[2], RADIO[3])
	for L in LAMPS:
		_lamp(L)
	_railing()
	# THE RADIO ROOF: one cluster round the radio block. Dishes [x, d, y of the pedestal foot,
	# radius, yaw (deg right of north), tilt up (deg), pedestal height, warning lamp on the feed]
	for dsh in DISHES:
		var foot := Vector3(dsh[0], y1 if dsh[2] == 0 else yr, -float(dsh[1]))
		_dish(foot, dsh[3], deg_to_rad(dsh[4]), deg_to_rad(dsh[5]), dsh[6], dsh[7])
	for m in MASTS:
		_mast(m)
	_relay()
	_tall_mast(MAIN_MAST)
	_tall_mast(SECOND_MAST)
	_horns()
	_trunks()


# =====================================================================================
# round 2: the radio roof, the house railing, the neck's plant, the splay's relief
# =====================================================================================

## [x, d, on (0 head roof, 1 radio block), radius, yaw deg, tilt deg, pedestal h, lamp]
const DISHES := [
	[39.0, 2.0, 0, 12.0, 125.0, 30.0, 4.0, true],      # the big one (24 m), east of the block, aimed south-east
	[-11.0, 14.0, 1, 8.0, 230.0, 38.0, 2.0, false],   # on the block, aimed south-west
	[-41.0, 24.0, 0, 5.0, 290.0, 24.0, 3.0, false],   # the small one, west, aimed west-north-west
]
## the aerials on the radio block's north half: [x, d, top above the head's roof, crossbars (0 none,
## 1 along x, 2 along d)]; the low cluster (the first one carries a warning lamp and the relay)
const MASTS := [
	[-19.0, 29.0, 46.0, 1],
	[-7.0, 33.0, 36.0, 0],
	[8.0, 27.0, 41.0, 2],
	[20.0, 32.0, 31.0, 1],
]
## THE TWO TALL AERIALS (the user: sized to the building), added to the low cluster above. Each:
## x, d of the foot on the radio block; stages [top above the head's roof, full width] bottom to
## top (a blunt collar at each change); arm tiers [height above the head's roof, half length,
## axis "x" / "d"]; warning lamps at these heights above the head's roof; drum relays [height,
## side "w" / "e" / "n" / "s", radius].
const MAIN_MAST := {
	"x": -24.0, "d": 32.0,
	"stages": [[62.0, 5.0], [104.0, 3.6], [140.0, 2.4], [Plan.TOP_MAST_H, 1.3]],
	"arms": [[56.0, 10.0, "x"], [98.0, 8.0, "d"], [133.0, 6.0, "x"], [158.0, 3.5, "d"]],
	"lamps": [Plan.TOP_MAST_H, 104.0],
	"relays": [[44.0, "w", 2.4], [82.0, "s", 1.8]],
}
const SECOND_MAST := {
	"x": 18.0, "d": 7.0,
	"stages": [[48.0, 3.0], [80.0, 2.0], [Plan.TOP_MAST2_H, 1.1]],
	"arms": [[70.0, 6.0, "d"], [76.0, 6.0, "d"], [94.0, 3.0, "x"]],
	"lamps": [Plan.TOP_MAST2_H],
	"relays": [[38.0, "e", 1.6]],
}
const DISH_SEGS := 20
const RAIL_H := Plan.PARAPET_H


func _metal_rim(_p: Vector3, _n: Vector3) -> Color:
	return Plan.PIER.lerp(Plan.EDGE, 0.4)


## A faceted parabolic dish: a front bowl (DEEP), a back shell (wall stone), a flat rim face (pier)
## and a thick outer rim band with a lighter line, on a blunt pedestal with a yoke and an axle.
## Closed: bowl + rim face + band + back. The feed on a short boom at the bowl's centre.
func _dish(foot: Vector3, R: float, yaw: float, tilt: float, ped_h: float, lamp: bool) -> void:
	var hd := Vector3(sin(yaw), 0, -cos(yaw))
	var a := (hd * cos(tilt) + Vector3.UP * sin(tilt)).normalized()
	var uh := Vector3(cos(yaw), 0, sin(yaw))
	var vv := a.cross(uh).normalized()
	var pw := maxf(1.2, R * 0.22)
	var ytop := foot.y + ped_h
	tbox(foot.x - pw, foot.x + pw, foot.y, ytop, -foot.z - pw, -foot.z + pw, k.wall(), 50.0)
	var piv := Vector3(foot.x, ytop + R * cos(tilt) + 1.0, foot.z)
	var arm := R * 0.42
	for sg in [-1.0, 1.0]:
		b.beam(Vector3(foot.x, ytop, foot.z) + uh * (sg * arm), piv + uh * (sg * arm), 0.9, 0.9, k.pier())
	b.beam(piv - uh * (arm + 0.4), piv + uh * (arm + 0.4), 0.7, 0.7, k.pier())
	var c := piv + a * 0.8
	var dep := R * 0.28
	var th := maxf(0.6, R * 0.12)
	var wr := maxf(0.4, R * 0.07)
	var rs := [0.0, 0.3, 0.55, 0.8, 1.0]
	var F := func(r: float, t: float) -> Vector3:
		return c + a * (dep * (r / R) * (r / R)) + (uh * cos(t) + vv * sin(t)) * r
	for j in DISH_SEGS:
		var t0 := TAU * j / DISH_SEGS
		var t1 := TAU * (j + 1) / DISH_SEGS
		for i in rs.size() - 1:
			var r0: float = float(rs[i]) * R
			var r1: float = float(rs[i + 1]) * R
			# the bowl (concave side, looking along a) and the back shell
			_q(F.call(r0, t0), F.call(r1, t0), F.call(r1, t1), F.call(r0, t1), a, Plan.DEEP)
			_q(F.call(r0, t0) - a * th, F.call(r1, t0) - a * th, F.call(r1, t1) - a * th, F.call(r0, t1) - a * th, -a, k.wall())
		# the flat rim face, the outer band, the back's last ring out to the band
		var rim0: Vector3 = F.call(R, t0)
		var rim1: Vector3 = F.call(R, t1)
		var ro0 := rim0 + (uh * cos(t0) + vv * sin(t0)) * wr
		var ro1 := rim1 + (uh * cos(t1) + vv * sin(t1)) * wr
		_q(rim0, ro0, ro1, rim1, a, k.pier())
		var bk0 := ro0 - a * (th + 0.4)
		var bk1 := ro1 - a * (th + 0.4)
		var radial := (uh * cos((t0 + t1) * 0.5) + vv * sin((t0 + t1) * 0.5))
		_q(ro0, bk0, bk1, ro1, radial, Callable(self, "_metal_rim"))
		_q(rim0 - a * th, bk0, bk1, rim1 - a * th, -a, k.wall())
	# the feed: a short square boom out of the bowl, a blunt horn block at its end
	var f0 := c + a * 0.2
	var f1 := c + a * (dep + R * 0.45)
	b.beam(f0, f1, 0.5, 0.5, k.pier())
	b.beam(f1 - a * 0.6, f1 + a * 0.6, 1.3, 1.3, k.pier())
	if lamp:
		_warning(f1 + a * 0.9, 0.35)


## A quad with its normal turned toward `ref`.
func _q(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, ref: Vector3, shade) -> void:
	var n := (p1 - p0).cross(p3 - p0)
	if n.length_squared() < 1e-10:
		n = (p2 - p1).cross(p3 - p1)
	if n.length_squared() < 1e-10:
		n = (p2 - p0).cross(p3 - p0)
	if n.length_squared() < 1e-10:
		return
	n = n.normalized()
	if n.dot(ref) < 0.0:
		n = -n
	b.quad(p0, p1, p2, p3, shade, n)


## A small amber warning lamp: a lit block and a tight halo crossed in two planes.
func _warning(pos: Vector3, hw: float) -> void:
	var lit := {"all": Plan.LIT_HOT, "light": 0.0, "fog": 0.3}
	tbox(pos.x - hw, pos.x + hw, pos.y - hw, pos.y + hw, -pos.z - hw, -pos.z + hw, lit, 50.0)
	_halo(pos, 3.2, Color("#e8a865"), 0.75)


## An additive halo seen from every side: two crossed quads (the guide's halo trap).
func _halo(pos: Vector3, r: float, col: Color, inten: float) -> void:
	var cc := col
	cc.a = 1.0
	var cu0 := Color(inten, 1.0, 2.4, 0.6)
	for pl in [[Vector3(1, 0, 0), Vector3(0, 0, 1)], [Vector3(0, 0, 1), Vector3(1, 0, 0)]]:
		var u: Vector3 = pl[0] * r
		var v := Vector3(0, r, 0)
		var n: Vector3 = pl[1]
		var qa := pos - u - v
		var qb := pos + u - v
		var qc := pos + u + v
		var qd := pos - u + v
		for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
			b.glowbuf.add_vertex(t[0], n, cc, t[3], Vector2.ZERO, cu0)
			b.glowbuf.add_vertex(t[1], n, cc, t[4], Vector2.ZERO, cu0)
			b.glowbuf.add_vertex(t[2], n, cc, t[5], Vector2.ZERO, cu0)


## A square aerial on the radio block: stepped twice, blunt flat top, short dipole arms near the top.
func _mast(m: Array) -> void:
	var x: float = m[0]
	var d: float = m[1]
	var y0 := Plan.top_head_y1() + Plan.TOP_RADIO_H
	var yt := Plan.top_head_y1() + float(m[2])
	var h := yt - y0
	var steps := [[y0, y0 + h * 0.35, 2.2], [y0 + h * 0.35, y0 + h * 0.72, 1.6], [y0 + h * 0.72, yt, 1.15]]
	# a blunt foot block
	k.box(x - 1.6, x + 1.6, y0, y0 + 2.0, d - 1.6, d + 1.6, k.wall())
	for st in steps:
		var w: float = float(st[2]) * 0.5
		k.box(x - w, x + w, st[0], st[1], d - w, d + w, k.pier())
	var bars: int = m[3]
	if bars > 0:
		for yy in [yt - 3.0, yt - 7.5]:
			var L := 3.2
			if bars == 1:
				k.box(x - L, x + L, yy - 0.2, yy + 0.2, d - 0.2, d + 0.2, k.pier())
			else:
				k.box(x - 0.2, x + 0.2, yy - 0.2, yy + 0.2, d - L, d + L, k.pier())
	if m == MASTS[0]:
		k.box(x - 0.7, x + 0.7, yt, yt + 0.5, d - 0.7, d + 0.7, k.pier())
		_warning(Vector3(x, yt + 0.9, -d), 0.4)


## A tall aerial: a telescoping square mast standing on the radio block (stages narrowing with a
## blunt collar at each step), broad crossbar tiers with blunt end blocks, drum relays clamped to its
## lower stages on short brackets, small amber warning lamps. Closed boxes only, nothing under 0.6 m.
func _tall_mast(m: Dictionary) -> void:
	var x: float = m["x"]
	var d: float = m["d"]
	var yh := Plan.top_head_y1()
	var y := yh + Plan.TOP_RADIO_H
	var stages: Array = m["stages"]
	var w0: float = float(stages[0][1]) * 0.5
	k.box(x - w0 - 1.2, x + w0 + 1.2, y, y + 3.0, d - w0 - 1.2, d + w0 + 1.2, k.wall())
	var widths := {}
	for i in stages.size():
		var st: Array = stages[i]
		var w: float = float(st[1]) * 0.5
		var yt: float = yh + float(st[0])
		k.box(x - w, x + w, y, yt, d - w, d + w, k.pier())
		if i < stages.size() - 1:
			var cw := w + 0.6
			k.box(x - cw, x + cw, yt - 2.0, yt, d - cw, d + cw, k.wall())
		else:
			k.box(x - w - 0.3, x + w + 0.3, yt - 1.2, yt, d - w - 0.3, d + w + 0.3, k.wall())
		widths[i] = [y, yt, w]
		y = yt
	for arm in m["arms"]:
		var ya: float = yh + float(arm[0])
		var L: float = arm[1]
		var t := 0.4
		var e := 0.7
		if arm[2] == "x":
			k.box(x - L, x + L, ya - t, ya + t, d - t, d + t, k.pier())
			for sg in [-1.0, 1.0]:
				k.box(x + sg * L - e, x + sg * L + e, ya - 1.2, ya + 1.2, d - e, d + e, k.pier())
		else:
			k.box(x - t, x + t, ya - t, ya + t, d - L, d + L, k.pier())
			for sg in [-1.0, 1.0]:
				k.box(x - e, x + e, ya - 1.2, ya + 1.2, d + sg * L - e, d + sg * L + e, k.pier())
	for rl in m["relays"]:
		var yr2: float = yh + float(rl[0])
		var r: float = rl[2]
		var w := _width_at(widths, yr2)
		var dir := Vector3(-1, 0, 0)
		match String(rl[1]):
			"e": dir = Vector3(1, 0, 0)
			"n": dir = Vector3(0, 0, -1)
			"s": dir = Vector3(0, 0, 1)
		var base := Vector3(x, yr2, -d)
		var c := base + dir * (w + r * 0.5 + 1.2)
		b.beam(base, c, 0.7, 0.7, k.pier())
		var side := dir.cross(Vector3.UP).normalized()
		var front := PackedVector3Array()
		var back := PackedVector3Array()
		for i in 16:
			var t2 := TAU * i / 16.0
			var off := side * (cos(t2) * r) + Vector3.UP * (sin(t2) * r)
			front.append(c + dir * (r * 0.4) + off)
			back.append(c - dir * (r * 0.4) + off)
		b.loft(front, back, k.pier())
	for ly in m["lamps"]:
		var yl: float = yh + float(ly)
		if ly == m["lamps"][0]:
			_warning(Vector3(x, yl + 0.7, -d), 0.55)
		else:
			var w2 := _width_at(widths, yl - 1.0) + 0.6
			_warning(Vector3(x, yl - 1.0, -d) + Vector3(0, 0, 1) * (w2 + 0.5), 0.45)


static func _width_at(widths: Dictionary, y: float) -> float:
	for i in widths:
		var s: Array = widths[i]
		if y >= float(s[0]) and y <= float(s[1]):
			return float(s[2])
	return 1.0


## The microwave relay: a short closed drum on a bracket off the tallest aerial, facing west.
func _relay() -> void:
	var m: Array = MASTS[0]
	var x: float = m[0]
	var d: float = m[1]
	var y := Plan.top_head_y1() + float(m[2]) * 0.62
	var c := Vector3(x - 3.2, y, -d)
	b.beam(Vector3(x, y, -d), c + Vector3(0.6, 0, 0), 0.6, 0.6, k.pier())
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for i in 16:
		var t := TAU * i / 16.0
		var off := Vector3(0, cos(t) * 1.7, sin(t) * 1.7)
		front.append(c + Vector3(-0.7, 0, 0) + off)
		back.append(c + Vector3(0.7, 0, 0) + off)
	b.loft(front, back, k.pier())


## The siren / loudspeaker cluster: three blunt rectangular horns on a post at the radio block's
## south-west corner, pointing down at the city.
func _horns() -> void:
	var yr := Plan.top_head_y1() + Plan.TOP_RADIO_H
	var px := RADIO[0] + 3.0
	var pd := RADIO[2] + 3.0
	k.box(px - 0.6, px + 0.6, yr, yr + 9.0, pd - 0.6, pd + 0.6, k.pier())
	var hub := Vector3(px, yr + 8.0, -pd)
	k.box(px - 1.2, px + 1.2, yr + 7.0, yr + 9.4, pd - 1.2, pd + 1.2, k.wall())
	for yaw_deg in [180.0, 225.0, 270.0]:
		var yaw := deg_to_rad(yaw_deg)
		var dv := (Vector3(sin(yaw), 0, -cos(yaw)) * cos(0.45) + Vector3(0, -sin(0.45), 0)).normalized()
		var side := dv.cross(Vector3.UP).normalized()
		var up := side.cross(dv).normalized()
		var p0 := hub + dv * 1.0
		var p1 := hub + dv * 4.2
		var cap0 := PackedVector3Array([p0 - side * 0.4 - up * 0.3, p0 + side * 0.4 - up * 0.3, p0 + side * 0.4 + up * 0.3, p0 - side * 0.4 + up * 0.3])
		var cap1 := PackedVector3Array([p1 - side * 1.2 - up * 0.8, p1 + side * 1.2 - up * 0.8, p1 + side * 1.2 + up * 0.8, p1 - side * 1.2 + up * 0.8])
		b.loft(cap0, cap1, k.pier())


## Flat cable trunks on the head's roof from the radio block to the two dishes standing there.
func _trunks() -> void:
	var y1 := Plan.top_head_y1()
	var t := 0.8
	# east: from the block's east face to the big dish's pedestal
	tbox(RADIO[1], 37.0, y1, y1 + t, 1.0, 3.0, k.wall(), 50.0)
	# west: from the block's west face to the small dish
	tbox(-41.0, RADIO[0], y1, y1 + t, 21.5, 23.5, k.wall(), 50.0)


## THE HOUSE RAILING round the head's roof: the solid parapet (the blocking edge) and on it one flat
## bar carried on short blunt blocks every 4 m, a slot of shadow between; corners joined.
func _railing() -> void:
	var h := Plan.TOP_HALF_HEAD
	var y1 := Plan.top_head_y1()
	var pt := 0.6
	var yp := y1 + RAIL_H
	var ya := yp + 0.4
	var yb := ya + 0.25
	var rw := 0.35
	for f in 4:
		# parapet, full length on faces 0 / 2, between them on 1 / 3 (joined corners)
		var s_end := h if f % 2 == 0 else h - pt
		fbox(f, h - pt, -s_end, s_end, 0.0, pt, y1, yp, k.wall(), 50.0, true, false)
		var r_end := h - (pt - rw) * 0.5 if f % 2 == 0 else h - (pt + rw) * 0.5
		var o0 := (pt - rw) * 0.5
		fbox(f, h - pt, -r_end, r_end, o0, o0 + rw, ya, yb, k.edge(), 50.0)
		var n := int(floor(2.0 * (h - 1.0) / 4.0))
		var step := 2.0 * (h - 1.0) / float(n)
		for i in n + 1:
			var s := -(h - 1.0) + step * float(i)
			fbox(f, h - pt, s - 0.25, s + 0.25, o0, o0 + rw, yp, ya, k.pier(), 50.0, false, false)


## The neck's plant (the telephone exchange behind it): a louvre panel on two faces, one cable
## trunk with collars up the west face. Face frame on the neck's plane e = HALF_NECK.
func _neck_plant() -> void:
	var n := Plan.HALF_NECK
	var y0 := Plan.top_y0()
	var ys := Plan.splay_y0()
	_louvre(0, n, -21.0, -10.0, y0 + 34.0, y0 + 48.0)
	_louvre(1, n, 10.0, 20.0, y0 + 18.0, y0 + 30.0)
	var s0 := 14.0
	var s1 := 16.6
	fbox(3, n, s0, s1, 0.0, 1.0, y0, ys, k.pier(), 6.0, false, false)
	var yy := y0 + 14.0
	while yy < ys - 6.0:
		fbox(3, n, s0 - 0.5, s1 + 0.5, 0.0, 1.35, yy, yy + 1.4, k.wall(), 50.0)
		yy += 26.0


## A recessed-looking louvre: a plain frame standing proud, a DEEP back plate, deep horizontal slats.
func _louvre(f: int, e: float, s0: float, s1: float, y0: float, y1: float) -> void:
	var fw := 0.9
	var o := 0.8
	fbox(f, e, s0, s1, 0.0, 0.08, y0, y1, k.deep(), 50.0, false, false)
	fbox(f, e, s0, s1, 0.0, o, y0, y0 + fw, k.pier(), 50.0)
	fbox(f, e, s0, s1, 0.0, o, y1 - fw, y1, k.pier(), 50.0)
	fbox(f, e, s0, s0 + fw, 0.0, o, y0 + fw, y1 - fw, k.pier(), 50.0, false, false)
	fbox(f, e, s1 - fw, s1, 0.0, o, y0 + fw, y1 - fw, k.pier(), 50.0, false, false)
	var yy := y0 + fw + 0.5
	while yy + 0.45 < y1 - fw - 0.3:
		fbox(f, e, s0 + fw, s1 - fw, 0.0, 0.55, yy, yy + 0.45, k.wall(), 50.0)
		yy += 1.3


## The splay's relief: a lighter line down each of its four hips (its own edges, not ribs).
func _splay_hips() -> void:
	var n := Plan.HALF_NECK
	var h := Plan.TOP_HALF_HEAD
	var col := {"all": Plan.DEEP.lerp(Plan.EDGE, 0.28), "light": 0.0}
	for f in 4:
		b.beam(fp(f, n, n, 0.0, Plan.splay_y0()), fp(f, h, h, 0.0, Plan.head_y0()), 1.0, 1.0, col)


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
