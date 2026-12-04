extends "res://backdrop/base.gd"
## OCTAGON = THE BEACON TOWER: the city's air traffic and weather bureau.
##
## CONCEPT
##   The tallest thing in its district on purpose: the flying cars and the airships steer by it.
##   It needs nothing but height, so it is the slimmest shaft in the city (38 m, chamfered).
##   Housed: bureau offices in the shaft L1..L7 (few windows, all dark at night); the forecasters'
##   and plotting rooms in the set-in upper shaft L7..L8; lift machinery and the water tank in a
##   closed stone head over L8 where the shaft's piers end; above it the CONTROL ROOM, the one
##   place awake at night: a ring of tall dark glass between eight stone piers that carry a flat
##   lid; above that the closed beacon drum with the beacon slot ring near its flat top.
##   Architect's reasoning: the crown is a stack of rooms, each looking like its job: stone for
##   machines, glass for eyes, a blunt drum for the lamp. Three decisive steps in (shaft head 33 m,
##   control room 27 m, beacon drum 23 m), nothing wider than the shaft, no point, no mast: a
##   pointed top would hide the beacon and an air-traffic tower is read by its lit ring, not a spike.
##
## FORM (closed convex solids round x 0, d 0)
##   foot      ground .. L1: plain chamfered shaft; a base course BASE proud of it round L1.
##   shaft A   L1 .. L7, half width H: four main faces each a recessed channel between broad split
##             piers, a plain head band under L7.
##   shaft B   L7 .. L8 + HEAD0, set in to H_B: the same piers and channels.
##   head      L8 + HEAD0 .. L8 + CTRL0: closed stone, flush with shaft B; its piers stop under it.
##   control   CTRL0 .. CTRL1: regular octagon, glass core R_GLASS, eight corner piers and one thin
##             mullion per side out to R_CTRL; a closed stone lid (LID) flush with the piers.
##   beacon    a regular octagon drum R_BEACON with a recessed slot band near its flat top.
## LIGHT (Plan.LIT_MAX = 6): two control-room panes (south, east) and the beacon slot on each of
##   the four main faces (hot). The shaft and the head stay fully dark: the bureau sleeps.

const H := 19.0              ## shaft A half width (footprint 38 m)
const CH := 6.6              ## its chamfer (> 2 x RECESS, so the core keeps its own chamfer)
const H_B := 16.5            ## shaft B half width (set in at L7)
const CH_B := 5.8
const RECESS := 2.2          ## channel floor behind the pier fronts
const CHANNEL_W := 6.0
const RUN_W := 2.4
const SLIT_W := 1.2          ## the narrow deep slit splitting each broad pier
const BASE := 0.9            ## base course: how far it stands proud of the foot
const BASE_Y := Vector2(-4.0, 7.0)   ## base course round L1 (below / above)
const HEAD_A := 10.0         ## head band of shaft A under L7
const HEAD0 := -4.0          ## shaft B's piers end here (from L8) under the closed head
const CTRL0 := 12.0          ## control room glass from L8 + CTRL0 ..
const CTRL1 := 34.0          ## .. to L8 + CTRL1
const LID := 6.0             ## the stone lid on the control room piers
const R_CTRL := 13.5         ## control room: pier fronts (apothem of a regular octagon)
const R_GLASS := 12.6        ## control room: the glass
const PIER_W := 1.4          ## corner pier: width on each side of the corner
const PIER_IN := 1.1         ## how far the piers reach in from R_CTRL
const MULL_W := 0.6
const R_BEACON := 11.5       ## the beacon drum
const R_SLOT := 10.5         ## its recessed slot band
const BEACON := [0.0, 22.0]  ## beacon drum from LID top, its height
const SLOT := [15.0, 19.0]   ## slot band, from the drum's foot
const SINK := 0.5            ## each crown part sinks this far into the part under it
const EDGE_IN := 0.5         ## chamfer edge strip: width on each face
const RUN_LEN := Vector2(26.0, 52.0)
const RUN_GAP := Vector2(8.0, 13.0)
const OCT := 0.41421356      ## tan(22.5 deg): half side of a regular octagon per unit apothem


func build(p_b) -> void:
	var yg := Plan.ground_y()
	var y1 := Plan.layer_y(0)
	var y7 := Plan.layer_y(6)
	var y8 := Plan.layer_y(7)
	var yc0 := y8 + CTRL0
	var yc1 := y8 + CTRL1
	var yb0 := yc1 + LID
	var yb1 := yb0 + float(BEACON[1])
	begin(p_b, y8, 303, [y1 + BASE_Y.y, y7 - HEAD_A, y7, y8 + HEAD0, yc0, yc1, yb0])
	var plain := Callable(self, "plain_col")
	var outer := Callable(self, "outer_col")

	# ---- foot and base course round L1
	prism(chamfered(H, CH), yg, y1 + BASE_Y.y, outer, true, true)
	prism(chamfered(H + BASE, CH + BASE * 0.4142), y1 + BASE_Y.x, y1 + BASE_Y.y, outer, true, true)

	# ---- shaft A: bureau offices
	_shaft(H, CH, y1 + BASE_Y.y, y7 - HEAD_A)
	prism(chamfered(H, CH), y7 - HEAD_A, y7, outer, true, true)
	_chamfer_edges(H, CH, y1 + BASE_Y.y, y7, true)

	# ---- shaft B: plotting rooms; its piers end under the closed head (lift machinery, tank)
	_shaft(H_B, CH_B, y7, y8 + HEAD0)
	prism(chamfered(H_B, CH_B), y8 + HEAD0, yc0, outer, true, true)
	_chamfer_edges(H_B, CH_B, y7, yc0, false)

	# ---- control room: glass core, eight corner piers, a mullion per side, the lid
	prism(_oct_pts(R_GLASS), yc0 - SINK, yc1 + SINK, Callable(self, "ctrl_glass_col"), true, true)
	var psh := Callable(self, "pier_col")
	var s := R_CTRL * OCT
	for k in 8:
		var a := _op(k, s - PIER_W, R_CTRL)
		var v := _op(k, s, R_CTRL)
		var b2 := _op(k + 1, -s + PIER_W, R_CTRL)
		var bi := _op(k + 1, -s + PIER_W, R_CTRL - PIER_IN)
		var ai := _op(k, s - PIER_W, R_CTRL - PIER_IN)
		prism([a, v, b2, bi, ai], yc0 - SINK, yc1 + SINK, psh, true, true)
		var m := MULL_W * 0.5
		prism([_op(k, -m, R_CTRL - PIER_IN), _op(k, m, R_CTRL - PIER_IN), _op(k, m, R_CTRL - 0.35), _op(k, -m, R_CTRL - 0.35)],
			yc0 - SINK, yc1 + SINK, psh, true, true)
	prism(_oct_pts(R_CTRL), yc1, yb0, plain, true, true)
	# the two lit panes (south, east), between a corner pier and the mullion, lit at desk height
	var pc := (s - PIER_W + MULL_W * 0.5) * 0.5
	var pw := (s - PIER_W) - MULL_W * 0.5 - 0.3
	lit_run(1, -pc, R_GLASS, yc0 + 1.5, yc0 + 9.5, pw)
	lit_run(2, pc, R_GLASS, yc0 + 1.5, yc0 + 9.5, pw)

	# ---- beacon drum: closed stone, a recessed slot band near the flat top, lit on four faces
	var ys0 := yb0 + float(SLOT[0])
	var ys1 := yb0 + float(SLOT[1])
	prism(_oct_pts(R_BEACON), yb0 - SINK, ys0, plain, true, true)
	prism(_oct_pts(R_SLOT), ys0 - SINK, ys1 + SINK, Callable(self, "core_col"), true, true)
	prism(_oct_pts(R_BEACON), ys1, yb1, plain, true, true)
	var sw := R_SLOT * OCT * 2.0 * 0.42
	for face in 4:
		lit_run(face, 0.0, R_SLOT, ys0 + 0.9, ys1 - 0.9, sw, true)


## A regular octagon of apothem r, main faces on the axes (plan points for prism()).
static func _oct_pts(r: float) -> Array:
	return chamfered(r, r * 2.0 / (2.0 + sqrt(2.0)))


## Point on side k of a regular octagon (k 0 east, counting toward north): t along, o out.
static func _op(k: int, t: float, o: float) -> Vector2:
	var a := float(k % 8) * PI * 0.25
	var n := Vector2(cos(a), sin(a))
	return n * o + Vector2(-n.y, n.x) * t


# -------------------------------------------------------------------------------------------
# colour

static func _diag(n: Vector3) -> bool:
	return absf(n.x) > 0.3 and absf(n.z) > 0.3


## The chamfer faces: plain stone between WALL and WALL_X in value.
func cham_col(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.WALL.lerp(Plan.WALL_X, 0.5), p, n, _lift)


## The lighter edge strips: a little stronger than base.gd's, rising with height.
func edge_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	var k := clampf((p.y - Plan.layer_y(0)) / (y_top - Plan.layer_y(0)), 0.0, 1.0)
	return pier_col(p, n).lerp(Plan.EDGE, 0.3 + 0.12 * k)


## Control room glass: dark glass on every side, DEEP above and below.
func ctrl_glass_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return glass_col(p, n)


## Foot and cap: wall stone on the main faces.
func plain_col(p: Vector3, n: Vector3) -> Color:
	return cham_col(p, n) if _diag(n) else wall_col(p, n)


## Bands flush with the pier fronts.
func outer_col(p: Vector3, n: Vector3) -> Color:
	return cham_col(p, n) if _diag(n) else pier_col(p, n)


## The core behind the piers: its main faces are the channel floors.
func core_col(p: Vector3, n: Vector3) -> Color:
	return cham_col(p, n) if _diag(n) else recess_col(p, n)


## The piers of a face: front in pier stone, the sides into the channel a step darker.
func pier_face_col(p: Vector3, n: Vector3, face: int) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	if _diag(n):
		return cham_col(p, n)
	if absf(n.dot(_n3(face))) > 0.5:
		return pier_col(p, n)
	return wall_col(p, n).lerp(Plan.DEEP, 0.2)


# -------------------------------------------------------------------------------------------
# solids

## Face-frame point (t along, o out) to plan (x, d) round x 0, d 0.
func _pt(face: int, t: float, o: float) -> Vector2:
	return _xd(face, t, o) - c


## One shaft section y0..y1 at half width h, chamfer ch: the recessed core, two piers per main
## face, their channel-side edge strips and the window runs in the channels. Tops and bottoms
## stay open (bands / the foot / the lower shaft close them).
func _shaft(h: float, ch: float, y0: float, y1: float) -> void:
	var core := h - RECESS
	var k := 2.0 * h - ch             # the chamfer lines: |x| + |d| = k
	prism(chamfered(core, core - (k - core)), y0, y1, Callable(self, "core_col"), false, false)
	var hw := CHANNEL_W * 0.5
	var esh := Callable(self, "edge_col")
	for face in 4:
		var psh := Callable(self, "pier_face_col").bind(face)
		var sc := (hw + h - ch) * 0.5     # the slit splitting each pier
		var sa := sc - SLIT_W * 0.5
		var sb := sc + SLIT_W * 0.5
		for s in [-1.0, 1.0]:
			var ob := core - 0.2
			prism([_pt(face, s * hw, ob), _pt(face, s * sa, ob), _pt(face, s * sa, h), _pt(face, s * hw, h)], y0, y1, psh, false, false)
			prism([_pt(face, s * sb, ob), _pt(face, s * (k - ob), ob), _pt(face, s * (k - h), h), _pt(face, s * sb, h)], y0, y1, psh, false, false)
		face_quad(face, hw, hw + EDGE_W, h + 0.04, y0, y1, esh)
		face_quad(face, -hw - EDGE_W, -hw, h + 0.04, y0, y1, esh)
		_runs(face, core, y0, y1)


## The thin lighter strips where each chamfer face meets a main face, y0..y1: small convex
## prisms wrapping the corner, standing EDGE_O proud of both faces.
func _chamfer_edges(h: float, ch: float, y0: float, y1: float, bottom: bool) -> void:
	var k := 2.0 * h - ch
	var tk := h - ch                  # the corner on the main face (t = tk, o = h)
	var eo := EDGE_O
	var r2 := sqrt(2.0)
	var sh := Callable(self, "edge_col")
	# in the north face's frame for the corner at +t; mirrored and rotated for the others
	var px := k + eo * r2 - (h + eo)  # the two offset lines meet here
	var a := EDGE_IN / r2
	var local := [Vector2(tk - EDGE_IN, h + eo), Vector2(px, h + eo), Vector2(px + a, h + eo - a),
		Vector2(px + a - 0.25 / r2, h + eo - a - 0.25 / r2), Vector2(tk - EDGE_IN, h - 0.25)]
	for face in 4:
		for s in [-1.0, 1.0]:
			var pts: Array = []
			for q in local:
				pts.append(_pt(face, s * q.x, q.y))
			prism(pts, y0, y1, sh, true, bottom)


# -------------------------------------------------------------------------------------------
# windows

## The window runs of one channel: tall dark slots stacked top-down with stone between them.
## All dark: at night the bureau's offices are empty.
func _runs(face: int, core: float, y0: float, y1: float) -> void:
	var y := y1 - rng.randf_range(3.0, 6.0)
	while y > y0 + 8.0:
		var ya := maxf(y - rng.randf_range(RUN_LEN.x, RUN_LEN.y), y0 + 3.0)
		if y - ya > 6.0:
			dark_run(face, 0.0, core, ya, y, RUN_W)
		y = ya - rng.randf_range(RUN_GAP.x, RUN_GAP.y)
