extends "res://backdrop/base.gd"
## OCTAGON: the slimmest and the tallest of the five: a narrow chamfered shaft (38 m across)
## that ends in a blunt, stepped, flat-topped crown, like a telescope pulled out.
##
## FORM (all closed convex solids round x 0, d 0):
##   foot     ground .. L1 + BASE_H: the plain chamfered shaft (H, CH), no relief, no windows.
##   shaft A  L1 .. L7 at half width H: on each of the four main faces one central recessed
##            CHANNEL (CHANNEL_W wide, RECESS deep) between two broad flat PIERS whose fronts are
##            the main face; a plain HEAD band (full outline) closes it under L7.
##   shaft B  L7 .. L8, set in to half width H_B, the same channel and piers, a head band under
##            the main roof at L8.
##   crown    four plain eight-sided DRUMS above L8 telescoping in (each clearly narrower and a
##            bit shorter than the one below, all flat-topped, the last a small cap), then one
##            short thin plain MAST on the cap. No sloped faces.
##   The four chamfer faces stay plain stone (a value between WALL and WALL_X); a thin lighter
##   edge strip runs where each chamfer face meets a main face (8 per shaft). The piers carry
##   edge strips along the channel.
## WINDOWS: each channel holds tall dark window runs stacked with stone between them.
## LIGHT: four short lit strips (LIGHTS) on the south, east and west faces at different heights;
##   the north face stays fully dark. No lit crown.

const H := 19.0              ## shaft A half width (footprint 38 m)
const CH := 6.6              ## its chamfer (> 2 x RECESS, so the core keeps its own chamfer)
const H_B := 16.5            ## shaft B half width (set in at L7)
const CH_B := 5.8
const RECESS := 2.2          ## channel floor behind the pier fronts
const CHANNEL_W := 6.0
const RUN_W := 2.4
const SLIT_W := 1.2          ## the narrow deep slit splitting each broad pier
## The crown over L8: drums [half width, height], telescoping in, then the mast.
const DRUMS := [[14.0, 21.0], [11.5, 17.0], [9.0, 13.0], [6.8, 9.0]]
const SINK := 0.5            ## each crown part sinks this far into the part under it
const MAST_W := 0.5          ## half width of the mast
const MAST_H := 15.0         ## the mast above the cap
const BASE_H := 8.0          ## the foot runs up past L1 as a plain base band
const HEAD_A := 10.0         ## head band of shaft A under L7
const HEAD_B := 8.0          ## head band of shaft B under L8
const EDGE_IN := 0.5         ## chamfer edge strip: width on each face
const RUN_LEN := Vector2(26.0, 52.0)
const RUN_GAP := Vector2(8.0, 13.0)

## The lit strips: [face, shaft (0 A, 1 B), y centre, length]. North (face 0) stays dark.
const LIGHTS := [[1, 0, 262.0, 16.0], [2, 0, 344.0, 13.0], [3, 0, 158.0, 18.0], [1, 1, 515.0, 12.0]]


func build(p_b) -> void:
	var yg := Plan.ground_y()
	var y1 := Plan.layer_y(0)
	var y7 := Plan.layer_y(6)
	var y8 := Plan.layer_y(7)
	begin(p_b, y8, 303, [y1 + BASE_H, y7 - HEAD_A, y7, y8 - HEAD_B])
	var plain := Callable(self, "plain_col")
	var outer := Callable(self, "outer_col")

	# ---- foot: plain shaft from the ground up to the base band
	prism(chamfered(H, CH), yg, y1 + BASE_H, outer, true, true)

	# ---- shaft A
	_shaft(H, CH, y1 + BASE_H, y7 - HEAD_A, 0)
	prism(chamfered(H, CH), y7 - HEAD_A, y7, outer, true, true)
	_chamfer_edges(H, CH, y1, y7, true)

	# ---- shaft B (set in)
	_shaft(H_B, CH_B, y7, y8 - HEAD_B, 1)
	prism(chamfered(H_B, CH_B), y8 - HEAD_B, y8, outer, true, true)
	_chamfer_edges(H_B, CH_B, y7, y8, false)

	# ---- crown: plain drums telescoping in, flat-topped, and a short mast on the cap
	var y := y8
	for s in DRUMS:
		var hd: float = s[0]
		prism(chamfered(hd, hd * CH_B / H_B), y - SINK, y + float(s[1]), plain, true, true)
		y += float(s[1])
	block(MAST_W, MAST_W, y - SINK, y + MAST_H, plain, true, true)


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
func _shaft(h: float, ch: float, y0: float, y1: float, si: int) -> void:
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
		_runs(face, si, core, y0, y1)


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

## The window runs of one channel: tall dark slots stacked top-down with stone between them;
## a LIGHTS entry for this face and shaft turns one short piece into a lit strip.
func _runs(face: int, si: int, core: float, y0: float, y1: float) -> void:
	var segs: Array = []
	var y := y1 - rng.randf_range(3.0, 6.0)
	while y > y0 + 8.0:
		var ya := maxf(y - rng.randf_range(RUN_LEN.x, RUN_LEN.y), y0 + 3.0)
		if y - ya > 6.0:
			segs.append([ya, y])
		y = ya - rng.randf_range(RUN_GAP.x, RUN_GAP.y)
	# each light of this face and shaft goes to the run nearest its y centre
	var lit := {}
	for l in LIGHTS:
		if int(l[0]) != face or int(l[1]) != si or segs.is_empty():
			continue
		var best := 0
		var bd := INF
		for i in segs.size():
			var d := absf((float(segs[i][0]) + float(segs[i][1])) * 0.5 - float(l[2]))
			if d < bd:
				bd = d
				best = i
		lit[best] = l
	for i in segs.size():
		var ya: float = segs[i][0]
		var yb: float = segs[i][1]
		if not lit.has(i):
			dark_run(face, 0.0, core, ya, yb, RUN_W)
			continue
		var ln: float = minf(float(lit[i][3]), yb - ya)
		var la := clampf(float(lit[i][2]) - ln * 0.5, ya, yb - ln)
		var lb := la + ln
		lit_run(face, 0.0, core, la, lb, RUN_W)
		if la - 4.0 - ya > 6.0:
			dark_run(face, 0.0, core, ya, la - 4.0, RUN_W)
		if yb - (lb + 4.0) > 6.0:
			dark_run(face, 0.0, core, lb + 4.0, yb, RUN_W)
