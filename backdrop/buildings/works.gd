extends "res://backdrop/base.gd"
## WORKS: a low, heavy works hall, the lowest of the five (eaves a little above L3, the vault's
## crown below L4), deeper than wide, its round gable end facing south, with two tall chimney
## stacks near its east flank.
##
## FORM (all closed solids, modelled round x 0, d 0; faces 0 north, 1 south, 2 east, 3 west):
##   A plain block from the ground up to L1 (no relief, no windows below L1). Above L1 the wall
##   stands BUT behind the half width; broad BUTTRESSES at an even rhythm stand in front of it
##   (square ones on the four corners, BW wide ones between: three on the long east / west
##   faces, two on the short south / north ones). They rise from the ground and step back twice near the top (STEPS: the
##   projection of each stage), a battered, fortress-like outline, and die into the cornice.
##   Between the buttresses each BAY is a pair of broad flutes with one recessed channel, and in
##   the channel ONE tall dark window slot (big industrial glass with a few thin stone bars).
##   A tall plain BASE BAND at L1, a heavy plain CORNICE with a slightly proud cap at the eaves.
##   THE ROOF: one long round-arched hall roof, a BARREL VAULT along d (VAULT_N flat facets, a
##   near half-round of VAULT_RISE over the full width), closed by two plain arched END WALLS
##   standing a little proud of the vault at the south and north ends, so the round gable reads
##   from the front. Its facets blend from the
##   wall colour toward DEEP as they turn up, so the vault never reads as a lit deck.
##   THE STACKS: two tall slim square chimney stacks on the east half of the vault, side by side in
##   x (so both show from the south and the north) and staggered in d, of unequal height
##   (STACKS), each with lighter edge strips and one plain band near its top.
## LIGHT: three lit strips (Plan.LIT_MAX is the ceiling), one loose low group round the
##   south-west corner (two on the south face, one on the west face); north and east fully dark.

const HX := 45.0             ## half width (x) at the buttress fronts
const HD := 56.0             ## half depth (d)
const BUT := 6.0             ## the wall (flute fronts) stands this far behind the half width
const RECESS := 1.4          ## the window channels: this far behind the wall
const STEPS := [6.0, 3.4, 1.4]   ## buttress projection in front of the wall, per stage
const CORNER := 11.0         ## corner buttresses: square, this far in from the half width
const BW := 9.0              ## the buttresses between
const BAND_IN := 1.6         ## base band: this far behind the half width
const CORNICE_IN := 2.2      ## cornice: this far behind the half width
const CAP_IN := 1.6          ## the cornice's cap
const CH := 6.0              ## channel width in a bay
const WIN_W := 4.0           ## the window slot
const BASE_H := 32.0
const CORNICE_H := 22.0
const CAP_H := 4.0
const BAR_EVERY := 30.0      ## thin stone bars across the dark glass
const BAR_H := 0.6
const EAVES_UP := 36.0       ## the eaves (cornice cap top) this far above L3
const VAULT_RISE := 36.0     ## the vault's crown above the eaves
const VAULT_N := 8           ## facets of the vault
const VAULT_IN := 1.0        ## the vault springs this far inside the cap
const GABLE_OUT := 0.8       ## the end walls stand this far proud of the vault's curve
const GABLE_T := 2.2         ## end wall thickness (d)
const STACK_H := 4.5         ## stacks: half width
## [x, d, top above the vault's crown] of the two stacks, the tall one nearer the flank.
const STACKS := [[34.0, 22.0, 110.0], [6.0, 38.0, 64.0]]

var _y1 := 0.0
var _roof := 0.0


func build(p_b) -> void:
	var yg := Plan.ground_y()
	_y1 = Plan.layer_y(0)
	_roof = Plan.layer_y(2) + EAVES_UP
	begin(p_b, _roof, 101)
	var base_top := _y1 + BASE_H
	var corn0 := _roof - CORNICE_H
	var s1 := _roof - 92.0
	var s2 := _roof - 52.0
	var win0 := base_top + 12.0
	var win1 := _roof - 44.0
	var stages: Array = [yg, s1, s2, corn0 + 1.0]

	var wall := Callable(self, "wall_col")
	var band := Callable(self, "band_col")
	var recess := Callable(self, "recess_col")
	var pier_sh := Callable(self, "pier_col")
	c = Vector2.ZERO

	# ---- the masses: plain lower block, the recessed core above L1, bands
	block(HX - BUT, HD - BUT, yg, _y1, wall, false, true)
	block(HX - BUT - RECESS, HD - BUT - RECESS, _y1, corn0 + 1.0, recess, false, false)
	block(HX - BAND_IN, HD - BAND_IN, _y1, base_top, band)
	block(HX - CORNICE_IN, HD - CORNICE_IN, corn0, _roof - CAP_H, band, false, true)
	block(HX - CAP_IN, HD - CAP_IN, _roof - CAP_H, _roof, band)

	# ---- corner buttresses, stepping back twice
	for k in 3:
		var inset: float = BUT - float(STEPS[k])
		var ya: float = stages[k]
		var yb: float = stages[k + 1]
		for sx in [-1.0, 1.0]:
			for sd in [-1.0, 1.0]:
				var xa: float = sx * (HX - CORNER)
				var xb: float = sx * (HX - inset)
				var da: float = sd * (HD - CORNER)
				var db: float = sd * (HD - inset)
				box(minf(xa, xb), maxf(xa, xb), ya, yb, minf(da, db), maxf(da, db), pier_sh, true, k > 0)
		if yb > _y1:
			corner_edges(HX - inset, HD - inset, maxf(ya, _y1), yb)

	# ---- per face: the buttresses between, edge strips, the bays
	for face in 4:
		var ht := half_t(face, HX, HD)
		var ho := half_o(face, HX, HD)
		var wo := ho - BUT
		var co := wo - RECESS
		var lay := _layout(face)
		for k in 3:
			var proj: float = STEPS[k]
			var ya: float = stages[k]
			var yb: float = stages[k + 1]
			for bt in lay[0]:
				face_box(face, bt[0], bt[1], co - 0.2, wo + proj, ya, yb, pier_sh, true, k > 0)
				if yb > _y1:
					pier_edges(face, bt[0], bt[1], wo + proj, maxf(ya, _y1), yb)
			if yb > _y1:
				# the inner edges of the two corner buttresses on this face
				var e0 := maxf(ya, _y1)
				var esh := Callable(self, "edge_col")
				face_quad(face, -ht + CORNER - EDGE_W, -ht + CORNER, wo + proj + 0.04, e0, yb, esh)
				face_quad(face, ht - CORNER, ht - CORNER + EDGE_W, wo + proj + 0.04, e0, yb, esh)
		for bay in lay[1]:
			_bay(face, bay[0], bay[1], wo, co, base_top - 1.0, corn0 + 1.0, win0, win1)

	# ---- light: one loose low group round the south-west corner
	var south: Array = _layout(1)[1]
	var west: Array = _layout(3)[1]
	var co_s := HD - BUT - RECESS
	var co_w := HX - BUT - RECESS
	_lit(1, south[2], co_s, win0 + 2.0, win0 + 20.0)
	_lit(1, south[1], co_s, win0 + 12.0, win0 + 26.0)
	_lit(3, west[0], co_w, win0 + 6.0, win0 + 22.0)

	# ---- the roof: one long barrel vault along d with closed, slightly proud end walls
	var vs := HX - CAP_IN - VAULT_IN
	var vd := HD - CAP_IN - GABLE_T - 0.6
	_vault(-vd, vd, vs, VAULT_RISE, _roof, 1.0, Callable(self, "roof_col"))
	for sd in [-1.0, 1.0]:
		var da: float = sd * (vd - 0.6)
		var db: float = sd * (vd + GABLE_T - 0.6)
		_vault(minf(da, db), maxf(da, db), vs + GABLE_OUT, VAULT_RISE + GABLE_OUT, _roof, 1.0, Callable(self, "gable_col"))

	# ---- the two chimney stacks at the east end, each with one band near its top
	var crown := _roof + VAULT_RISE
	for s in STACKS:
		var top: float = crown + float(s[2])
		c = Vector2(float(s[0]), float(s[1]))
		block(STACK_H, STACK_H, _roof - 1.0, top, wall, true, true)
		corner_edges(STACK_H, STACK_H, _roof + 4.0, top)
		block(STACK_H + 0.9, STACK_H + 0.9, top - 14.0, top - 10.5, band)
	c = Vector2.ZERO


## Dark glass: a clear step darker than the channel floor, so the one tall slot per bay reads.
func glass_col(p: Vector3, n: Vector3) -> Color:
	return Plan.GLASS.lerp(wall_col(p, n), 0.12)


## The vault's facets: the wall colour of the facet's facing, blended toward DEEP with how far
## the facet turns up (the crown is DEEP, the springing nearly wall).
func roof_col(p: Vector3, n: Vector3) -> Color:
	return _up_blend(wall_col(p, _flat(n)), n)


## The arched end walls: pier stone, their curved rims blended toward DEEP the same way.
func gable_col(p: Vector3, n: Vector3) -> Color:
	return _up_blend(pier_col(p, _flat(n)), n)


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


## [buttresses between the corners [[t0, t1], ...], bays [[t0, t1], ...]] of a face.
func _layout(face: int) -> Array:
	var ht := half_t(face, HX, HD)
	var n := 4 if ht > 50.0 else 3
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


## A lit stretch of a bay's window slot (in front of the dark glass and its bars).
func _lit(face: int, bay: Array, co: float, y0: float, y1: float) -> void:
	var tc: float = (float(bay[0]) + float(bay[1])) * 0.5
	lit_run(face, tc, co + 0.06, y0, y1, WIN_W)
