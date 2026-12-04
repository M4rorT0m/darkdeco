extends "res://backdrop/base.gd"
## WORKS: THE STEAM WORKS, the lowest of the five (vault crown below L4).
##
## CONCEPT
##   What it is: the district steam and heating plant. It burns coal day and night and sends
##   steam through the city's mains to the towers round it; nobody visits, a few stokers and
##   turbine men work it.
##   What is housed where: below L1 the plain plinth holds the coal bunkers and the ash pits
##   (no windows). At L1 a heavy BASE COURSE is the firing floor storey, the coal coming in.
##   Above it, under the vault, ONE great boiler and turbine hall: a single clear span from
##   L1 to the vault's crown, so the roof is a barrel vault (one span, no columns inside).
##   At the north end the BOILER HOUSE: a full-width block standing above the eaves into
##   which the vault runs; its two flues climb the north wall as two broad piers from the
##   ground and leave its roof as the two STACKS, a designed equal pair.
##   Architect's reasoning: the long walls carry the vault's outward thrust, so their
##   buttresses step back as the thrust lessens and end visibly under the eaves band on which
##   the vault springs. The south gable is the face: square corner pylons rise to the springing,
##   the arch rises off them, and between them one great arched window of dark industrial
##   glass, a few broad stone mullions. Hot air leaves through one plain ridge ventilator along
##   the crown. Nothing else is on the roof: no points, no teeth.
## FORM (closed solids round x 0, d 0; faces 0 north, 1 south, 2 east, 3 west):
##   plinth (ground..L1) / base course at L1 / wall with bays (two flutes, a channel, one dark
##   slot) between stepped buttresses / eaves band / barrel vault with the gable end wall /
##   ridge ventilator / boiler house / two flue piers that become the stacks.
## LIGHT: four strips. Two short ones low in the great window's two middle lights (the fires
##   glowing in the hall), one low in the west wall's southmost slot (the turbine men), one
##   low in the north wall's middle slot (the firing floor under the boiler house).

const HX := 45.0             ## half width (x) at the corner pylons
const HD := 56.0             ## half depth (d)
const BUT := 6.0             ## the wall (flute fronts) stands this far behind the half width
const RECESS := 1.4          ## the window channels: this far behind the wall
const STEPS := [6.0, 4.2, 2.8]   ## buttress projection in front of the wall, per stage
const CORNER := 11.0         ## corner pylons: square, this wide
const BW := 9.0              ## the buttresses between
const BAND_IN := 1.6         ## base course: this far behind the half width
const EAVES_IN := 2.5        ## the eaves band: this far behind the half width
const CH := 6.0              ## channel width in a bay
const WIN_W := 4.0           ## the window slot
const BASE_H := 32.0         ## the base course (from 4 m below L1)
const EAVES_H := 10.0        ## the eaves band under the springing
const BAR_EVERY := 30.0      ## thin stone bars across the dark glass
const BAR_H := 0.6
const EAVES_UP := 36.0       ## the eaves (the vault's springing) this far above L3
const VAULT_RISE := 36.0     ## the vault's crown above the eaves
const VAULT_N := 8           ## facets of the vault
const VAULT_IN := 1.0        ## the vault springs this far inside the eaves band
const GABLE_OUT := 0.8       ## the gable end wall stands this far proud of the vault's curve
const FRONT_O := 54.0        ## the south face (frontispiece and gable wall) plane, o
const FRONT_T := 3.0         ## its thickness
const GW := 29.0             ## the great window: half width, also the radius of its round head
const MULL_W := 2.6          ## its broad stone mullions
const BH_D := 22.0           ## the boiler house's south face (d)
const BH_UP := 6.0           ## the boiler house's roof above the vault's crown
const VENT_HX := 6.0         ## the ridge ventilator: half width
const VENT_H := 7.0          ## its height above the crown
const FLUE_X := 20.0         ## the flue piers / stacks: centre x (+-)
const FLUE_H := 5.0          ## their half width
const FLUE_O := 55.0         ## the flue piers' front (north), o
const STACK_UP := 170.0      ## the stacks' tops above L3

var _y1 := 0.0
var _roof := 0.0


func build(p_b) -> void:
	var yg := Plan.ground_y()
	_y1 = Plan.layer_y(0)
	_roof = Plan.layer_y(2) + EAVES_UP
	begin(p_b, _roof, 101)
	var crown := _roof + VAULT_RISE
	var base_top := _y1 - 4.0 + BASE_H
	var eaves0 := _roof - EAVES_H
	var win0 := base_top + 10.0
	var win1 := eaves0 - 10.0
	var stages: Array = [yg, _roof - 92.0, _roof - 52.0, eaves0 + 0.5]

	var wall := Callable(self, "wall_col")
	var band := Callable(self, "band_col")
	var recess := Callable(self, "recess_col")
	var pier_sh := Callable(self, "pier_col")
	var esh := Callable(self, "edge_col")
	c = Vector2.ZERO

	# ---- the masses: plinth, the recessed core of the hall, base course, eaves band
	block(HX - BUT, HD - BUT, yg, _y1, wall, false, true)
	block(HX - BUT - RECESS, HD - BUT - RECESS, _y1 - 1.0, eaves0 + 1.0, recess, false, false)
	block(HX - BAND_IN, HD - BAND_IN, _y1 - 4.0, base_top, band)
	block(HX - EAVES_IN, HD - EAVES_IN, eaves0, _roof, band, true, true)

	# ---- the four corner pylons: square, ground to the springing
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var xa: float = sx * (HX - CORNER)
			var xb: float = sx * HX
			var da: float = sd * (HD - CORNER)
			var db: float = sd * HD
			box(minf(xa, xb), maxf(xa, xb), yg, _roof, minf(da, db), maxf(da, db), pier_sh, true, true)
	corner_edges(HX, HD, _y1, _roof)
	for face in 4:
		var ht := half_t(face, HX, HD)
		var ho := half_o(face, HX, HD)
		face_quad(face, -ht + CORNER - EDGE_W, -ht + CORNER, ho + 0.04, _y1, _roof, esh)
		face_quad(face, ht - CORNER, ht - CORNER + EDGE_W, ho + 0.04, _y1, _roof, esh)

	# ---- the long east / west walls: stepped buttresses that end under the eaves band, bays
	for face in [2, 3]:
		var wo := HX - BUT
		var co := wo - RECESS
		var lay := _layout(face)
		for k in 3:
			var proj: float = STEPS[k]
			var ya: float = stages[k]
			var yb: float = stages[k + 1]
			for bt in lay[0]:
				face_box(face, bt[0], bt[1], co - 0.2, wo + proj, ya, yb, pier_sh, true, k == 0)
				if yb > _y1:
					pier_edges(face, bt[0], bt[1], wo + proj, maxf(ya, _y1), yb)
		for bay in lay[1]:
			_bay(face, bay[0], bay[1], wo, co, base_top - 1.0, eaves0 + 1.0, win0, win1)

	# ---- the north wall: the two flue piers (ground to the boiler house roof), the firing-floor
	# bay between them, plain wall outside them
	var bh_top := crown + BH_UP
	var wn := HD - BUT
	var cn := wn - RECESS
	for sx in [-1.0, 1.0]:
		var t0: float = sx * FLUE_X - FLUE_H
		var t1: float = sx * FLUE_X + FLUE_H
		face_box(0, t0, t1, cn - 0.2, FLUE_O, yg, bh_top + 0.5, pier_sh, false, true)
		pier_edges(0, t0, t1, FLUE_O, _y1, bh_top + 0.5)
		var oa: float = sx * (FLUE_X + FLUE_H)
		var ob: float = sx * (HX - CORNER)
		face_box(0, minf(oa, ob), maxf(oa, ob), cn - 0.2, wn, base_top - 1.0, eaves0 + 1.0, Callable(self, "flute_col"), false, false)
	_bay(0, -(FLUE_X - FLUE_H), FLUE_X - FLUE_H, wn, cn, base_top - 1.0, eaves0 + 1.0, win0, win1)

	# ---- the south face: a flat frontispiece between the pylons with the great arched window
	var fx := HX - CORNER + 0.5
	face_box(1, -fx, fx, FRONT_O - FRONT_T, FRONT_O, base_top - 1.0, _roof, Callable(self, "face_col"), true, false)
	_great_window(win0, _roof)

	# ---- light
	var west: Array = _layout(3)[1]
	_lit(1, -0.5 * GW * 0.5, FRONT_O + 0.02, win0, win0 + 11.0, 3.6)
	_lit(1, 0.5 * GW * 0.5, FRONT_O + 0.02, win0, win0 + 11.0, 3.6)
	_lit(3, (float(west[0][0]) + float(west[0][1])) * 0.5, HX - BUT - RECESS, win0 + 4.0, win0 + 18.0, WIN_W)
	_lit(0, 0.0, cn, win0, win0 + 14.0, WIN_W)

	# ---- the roof: the barrel vault from the gable wall into the boiler house
	var vs := HX - EAVES_IN - VAULT_IN
	_vault(-(FRONT_O - FRONT_T + 0.5), BH_D + 1.0, vs, VAULT_RISE, _roof, 1.0, Callable(self, "roof_col"))
	_vault(-FRONT_O, -(FRONT_O - FRONT_T), vs + GABLE_OUT, VAULT_RISE + GABLE_OUT, _roof, 1.0, Callable(self, "face_col"))

	# ---- the ridge ventilator: one plain raised monitor along the crown, a dark louvre run
	var v0 := -(FRONT_O - FRONT_T) + 10.0
	var v1 := BH_D + 1.0
	box(-VENT_HX, VENT_HX, crown - 3.0, crown + VENT_H, v0, v1, band, true, true)
	c = Vector2(0.0, (v0 + v1) * 0.5)
	var vh := (v1 - v0) * 0.5
	for face in [2, 3]:
		face_quad(face, -vh + 3.0, vh - 1.0, VENT_HX + 0.05, crown + 1.5, crown + 4.5, Callable(self, "glass_col"))
	c = Vector2.ZERO

	# ---- the boiler house: full width above the eaves, the vault runs into its south face
	var bx := HX - EAVES_IN
	var bd := HD - EAVES_IN
	box(-bx, bx, _roof - 2.0, bh_top, BH_D, bd, wall, true, false)
	box(-bx - 0.8, bx + 0.8, bh_top - 7.0, bh_top - 3.0, BH_D - 0.8, bd + 0.8, band, true, true)
	c = Vector2(0.0, (BH_D + bd) * 0.5)
	corner_edges(bx, (bd - BH_D) * 0.5, _roof, bh_top)
	c = Vector2.ZERO

	# ---- the two stacks: the flue piers carried on up, an equal pair, one band near the top
	var stack_top := Plan.layer_y(2) + STACK_UP
	for sx in [-1.0, 1.0]:
		c = Vector2(sx * FLUE_X, FLUE_O - FLUE_H)
		block(FLUE_H, FLUE_H, bh_top - 1.0, stack_top, wall, true, true)
		corner_edges(FLUE_H, FLUE_H, bh_top, stack_top)
		block(FLUE_H + 0.9, FLUE_H + 0.9, stack_top - 16.0, stack_top - 12.0, band)
	c = Vector2.ZERO


## The great window of the south face: dark glass, a rectangle from y0 to the springing ys with a
## half-round head of radius GW, a thin lighter frame round it, three broad stone mullions, one
## broad transom on the springing line and a few thin bars below.
func _great_window(y0: float, ys: float) -> void:
	var o := FRONT_O + 0.05
	var n := 16
	b.view_origin = _w3(1, 0.0, o + 1000.0, ys)
	var ring := PackedVector3Array()
	ring.append(_w3(1, -GW, o, y0))
	for i in n + 1:
		var a := PI - PI * float(i) / float(n)
		ring.append(_w3(1, GW * cos(a), o, ys + GW * sin(a)))
	ring.append(_w3(1, GW, o, y0))
	b.poly(ring, Callable(self, "glass_col"), _n3(1))
	# the frame: two side strips and a ring of strips round the head
	var esh := Callable(self, "edge_col")
	var fw := 1.0
	face_quad(1, -GW - fw, -GW, o, y0, ys, esh)
	face_quad(1, GW, GW + fw, o, y0, ys, esh)
	for i in n:
		var a0 := PI - PI * float(i) / float(n)
		var a1 := PI - PI * float(i + 1) / float(n)
		var pts := PackedVector3Array([
			_w3(1, GW * cos(a0), o, ys + GW * sin(a0)), _w3(1, GW * cos(a1), o, ys + GW * sin(a1)),
			_w3(1, (GW + fw) * cos(a1), o, ys + (GW + fw) * sin(a1)), _w3(1, (GW + fw) * cos(a0), o, ys + (GW + fw) * sin(a0))])
		b.poly(pts, esh, _n3(1))
	# the mullions, each up to the head's curve at its outer edge
	var psh := Callable(self, "pier_col")
	for tm in [-GW * 0.5, 0.0, GW * 0.5]:
		var te: float = absf(tm) + MULL_W * 0.5
		var top: float = ys + sqrt(maxf(GW * GW - te * te, 0.0)) + 0.3
		face_box(1, tm - MULL_W * 0.5, tm + MULL_W * 0.5, FRONT_O - 0.5, FRONT_O + 1.2, y0 - 0.5, top, psh, true, true)
	face_box(1, -GW, GW, FRONT_O - 0.5, FRONT_O + 1.2, ys - 1.6, ys, psh, true, true)
	var fsh := Callable(self, "flute_col")
	var y := y0 + 36.0
	while y < ys - 12.0:
		face_quad(1, -GW, GW, o + 0.05, y, y + BAR_H, fsh)
		y += 36.0


## The south face and the gable end wall: wall stone, the gable's curved rim toward DEEP.
func face_col(p: Vector3, n: Vector3) -> Color:
	return _up_blend(wall_col(p, _flat(n)), n)


## Dark glass: a clear step darker than the channel floor, so the dark slots read.
func glass_col(p: Vector3, n: Vector3) -> Color:
	return Plan.GLASS.lerp(wall_col(p, n), 0.12)


## The vault's facets: the wall colour of the facet's facing, blended toward DEEP with how far
## the facet turns up (the crown is DEEP, the springing nearly wall).
func roof_col(p: Vector3, n: Vector3) -> Color:
	return _up_blend(wall_col(p, _flat(n)), n)


static func _flat(n: Vector3) -> Vector3:
	var h := Vector3(n.x, 0.0, n.z)
	return h.normalized() if h.length() > 0.01 else Vector3(0, 0, -1)


static func _up_blend(col: Color, n: Vector3) -> Color:
	if n.y < -0.5:
		return Plan.DEEP
	return col.lerp(Plan.DEEP, clampf(n.y, 0.0, 1.0))


## A closed barrel vault along d (d0..d1): a circular segment of half span hs (across x) and
## rise r over the springing y0 (its curve in VAULT_N flat facets), with a short upright footing
## sunk `sink` below y0, a flat bottom and flat end faces (south at d0, north at d1).
func _vault(d0: float, d1: float, hs: float, r: float, y0: float, sink: float, sh) -> void:
	var rad := (hs * hs + r * r) / (2.0 * r)
	var yc := y0 + r - rad
	var a0 := asin(clampf(hs / rad, -1.0, 1.0))
	var z0 := -d0
	var z1 := -d1
	var pts: Array = []
	for i in VAULT_N + 1:
		var a := -a0 + 2.0 * a0 * float(i) / float(VAULT_N)
		pts.append(Vector2(rad * sin(a), yc + rad * cos(a)))   # (x, y)
	pts[0] = Vector2(-hs, y0)
	pts[VAULT_N] = Vector2(hs, y0)
	for i in VAULT_N:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[i + 1]
		var am := -a0 + 2.0 * a0 * (float(i) + 0.5) / float(VAULT_N)
		var nn := Vector3(sin(am), cos(am), 0.0)
		b.quad(Vector3(p.x, p.y, z0), Vector3(p.x, p.y, z1), Vector3(q.x, q.y, z1), Vector3(q.x, q.y, z0), sh, nn)
	var yb := y0 - sink
	for sx in [-1.0, 1.0]:
		var x: float = sx * hs
		b.quad(Vector3(x, yb, z0), Vector3(x, yb, z1), Vector3(x, y0, z1), Vector3(x, y0, z0), sh, Vector3(sx, 0, 0))
	b.quad(Vector3(-hs, yb, z0), Vector3(hs, yb, z0), Vector3(hs, yb, z1), Vector3(-hs, yb, z1), Plan.DEEP, Kit.N_DOWN)
	for e in [[z0, Kit.N_SOUTH], [z1, Kit.N_NORTH]]:
		var ring := PackedVector3Array()
		ring.append(Vector3(-hs, yb, e[0]))
		for p in pts:
			ring.append(Vector3(p.x, p.y, e[0]))
		ring.append(Vector3(hs, yb, e[0]))
		b.poly(ring, sh, e[1])


## [buttresses between the corners [[t0, t1], ...], bays [[t0, t1], ...]] of a long face.
func _layout(face: int) -> Array:
	var ht := half_t(face, HX, HD)
	var n := 4
	var t_in := -ht + CORNER
	var bay := (2.0 * (ht - CORNER) - float(n - 1) * BW) / float(n)
	var buts: Array = []
	var bays: Array = []
	for i in n:
		var ta := t_in + float(i) * (bay + BW)
		bays.append([ta, ta + bay])
		if i > 0:
			buts.append([ta - BW, ta])
	return [buts, bays]


## One bay t0..t1: two broad flutes at the wall plane wo, the channel between them (its floor
## is the core at co) with one tall dark window slot crossed by a few thin stone bars.
func _bay(face: int, t0: float, t1: float, wo: float, co: float, y0: float, y1: float, win0: float, win1: float) -> void:
	var tc := (t0 + t1) * 0.5
	var fsh := Callable(self, "flute_col")
	face_box(face, t0, tc - CH * 0.5, co - 0.2, wo, y0, y1, fsh, false, false)
	face_box(face, tc + CH * 0.5, t1, co - 0.2, wo, y0, y1, fsh, false, false)
	b.view_origin = _w3(face, tc, co + 1000.0, (win0 + win1) * 0.5)
	dark_run(face, tc, co, win0, win1, WIN_W)
	var y := win0 + BAR_EVERY
	while y < win1 - 10.0:
		face_quad(face, tc - WIN_W * 0.5, tc + WIN_W * 0.5, co + 0.1, y, y + BAR_H, fsh)
		y += BAR_EVERY


## A lit stretch of glass at tc on a face's plane o (in front of the dark glass and its bars).
func _lit(face: int, tc: float, o: float, y0: float, y1: float, w: float) -> void:
	lit_run(face, tc, o + 0.06, y0, y1, w)
