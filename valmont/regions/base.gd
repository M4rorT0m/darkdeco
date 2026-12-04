extends RefCounted
## VALMONT, part "base": the ROOT (ground .. L2), the PODIUM (L2 .. L4, the street face) and the
## ENTRANCE on L2. Everything stays at or below Plan.grand_y(); the podium's top is the grand
## terrace's floor (one closed DEEP top, nothing on it: parapet, lamps and all that stands there
## belong to the part "body").
##
## FORM
##   root      FP_ROOT, ground .. entry_y(): a dark, plain, unlit trunk with a few broad buttresses
##             (two per face plus the four corners) that carry the podium's piers on down, each
##             stepping back twice just under L2. No windows, no light.
##   podium    FP_PODIUM, entry_y() .. grand_y(), the casino's vocabulary at giant scale: on every
##             face big piers with stepped heads, broad flutes between them, square corner piers;
##             under the terrace edge on all four faces a fillet, a 10.5 m relief FRIEZE (nested
##             chevrons, a stepped key at each end, on the south a sunburst over the axis) and a
##             cornice. The SOUTH face is a slab REVEAL deep in front of the core, the entrance arch
##             cut through it. EAST / WEST: a blind arch on the axis (EW_ARCH: four stepped rings,
##             a fan in its head, a dark slot in a stepped frame at its foot) between two colossal
##             fluted pilasters. NORTH: a blind arcade of three arches (N_ARCH) round the three
##             window runs. All unlit relief, kept calm (_side_face).
##   entrance  south, centred on x 0, floor entry_y(): a round arch ARCH_HW*2 wide and ARCH_H tall
##             with N_RINGS nested reveal rings stepping in and back to the glass Plan.DOOR_GLASS
##             (clean glowing glass: a transom with a sunburst of bars, a band of door leaves at its
##             foot); one thin lit line traces the outer arch. Two giant TORCHERES (stepped plinth,
##             fluted shaft, flared cup, a big barred lantern, a blunt cap; 45 m) flank it on the
##             root's ledge against the wall (Plan.ENTRY_PYLONS); outside them two colossal flat
##             relief GUARDIANS (40 m, faceless winged heralds holding a sword point down, three
##             stepped plates within Plan.PROUD) on lit-slot plinths, the south piers standing on
##             their wings. Over the arch a lintel with the name Plan.NAME in lit capitals NAME_H
##             tall and a lit lower edge, above it round-topped organ pipes rising toward the
##             frieze's sunburst. Pipes, sunburst, the south frieze near the axis and the guardians
##             are gilded by concealed uplights (ups in _sources, _up_k): warm at the foot, fading up.
##   doorstep  Plan.doorstep() at entry_y(): a closed slab (the root's top carries the first 2 m) on
##             a cove corbel, a SOLID parapet (Plan.PARAPET_H / PARAPET_T, a lighter cap strip) along
##             its three open edges, joined at the corners and ending in the pylons at the wall.
##             The FRONT run has a GATE (Plan.DOORSTEP_GATE, x -8 .. 8) where the plaza's north
##             bridge lands flush on the slab's south face; each run end is closed by a blunt end
##             block (NEWEL) that reaches in to the bridge parapets' inner faces (x +-7.3). In the
##             design scene the gate ends open in the air (the bridge belongs to the plaza).
## LIGHT (painted, tower/light.gd area sources + tower/paint.gd point sources, see _sources()):
##   the glass (lights its reveals, the floor in the arch and on the doorstep), the arch mouth (the
##   pylons' inner faces, the parapet), the doors (the floor at the foot), the two lanterns (the
##   pylon heads and the wall round them); a warm glow behind the name. The floor light is an
##   additive grid laid just above the floor (_floor_light). On the east, west and north faces a
##   few tall narrow window strips in three runs, most of them dark glass, at most two lit groups
##   per face, each with a warm falloff on its channel and the flute sides.
## KEEP-OUTS: the doorway's centre is free; figures keep Plan.FURNITURE_EDGE from the parapet and
##   away from the pylons (Plan.ENTRY_PYLONS). Nothing of this part stands above grand_y().
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).
## Face frame (as tower/regions/portal.gd): f 0 north, 1 south, 2 east, 3 west; e = the signed
## wall plane (d for N/S, x for E/W), s along the face, o out from it, y up.

const Plan = preload("res://valmont/plan.gd")
const Solid = preload("res://valmont/solid.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")
const Letters = preload("res://press/letters.gd")

const SOUTH := 1
const WALLC := Color(0, 0, 0, 0)     ## shade sentinel: the wall colour of the face (Plan.wall_base)

# ---- the arch ----------------------------------------------------------------------------------
const REVEAL := 8.0          ## the south slab's depth in front of the core (= the arch's depth)
const ARCH_HW := 21.0        ## the outer opening's half width
const ARCH_H := 80.0         ## the outer opening's height above entry_y()
const N_RINGS := 8
const RING_D := 0.85
const RING_GROW := 1.45
const ARC_SEGS := 36
const EDGE_W := 0.32         ## the lighter line along each step's inner arris
const EDGE_LIFT := 1.1
const GLASS_O := 0.06        ## the glass in front of the core plane
const MULL_O := 0.14
const MULL_W := 0.26
const TRANSOM := 10.8        ## the transom (the sunburst's centre) above entry_y()
const DOOR_H := 5.4
const DOOR_LEAVES := 6

# ---- piers, flutes, windows ----------------------------------------------------------------------
const SOUTH_PIERS := [[33.0, 40.0, 3.0]]   ## [s0, s1, proud], mirrored; starts over the guardian
const SOUTH_PIER_Y0 := 47.0  ## above entry_y(): the south piers stand on the guardians' wings
const SIDE_PIERS := [[10.0, 15.0, 2.2], [35.0, 40.0, 2.2]]
const CORNER_IN := 46.5      ## the corner piers' inner edge on the N/S faces (E/W faces: + 2)
const CORNER_PROUD := 1.4
const FLUTE_O := 0.8
const SOUTH_FLUTES := [[42.8, 46.0]]
const SIDE_FLUTES := [[1.5, 9.4], [15.6, 23.5], [26.5, 34.4]]
## blind arches of the side faces: [half widths outer .. field, crowns above entry_y(), proud per ring]
const EW_ARCH := [[15.0, 13.0, 11.2, 9.6, 8.2], [84.0, 80.5, 77.0, 74.0, 71.0], [2.4, 1.8, 1.2, 0.6]]
const N_ARCH := [[8.5, 7.2, 6.0, 5.0], [110.0, 108.0, 106.0, 104.0], [1.8, 1.2, 0.6]]
const PIER_TOP := 30.0       ## pier shafts end this far below grand_y(); two head steps above
const RUNS := [-25.0, 0.0, 25.0]
const RUN_W := 1.8
const CHANNEL_W := 3.0
const STRIPS := [[12.0, 38.0], [43.0, 69.0], [74.0, 100.0], [105.0, 131.0]]   ## above entry_y()
## lit strips per face (0 north, 2 east, 3 west): [run, strip]; adjacent ones form one group
const LIT_STRIPS := {0: [[0, 2], [2, 0]], 2: [[2, 1], [1, 3]], 3: [[0, 1], [0, 2]]}

# ---- frieze and cornice (heights below grand_y()) -------------------------------------------------
const CORNICE := [4.0, 1.2]          ## [height, proud]
const FRIEZE := [5.0, 15.5]          ## the relief's top and bottom below grand_y()
const FILLET := [16.0, 17.5, 0.5]    ## [top, bottom, proud]
const RELIEF_O := 0.9
const CHEV_PITCH := 10.5
const CHEV_N := 8

# ---- pylons, lintel, pipes (heights above entry_y()) ----------------------------------------------
const PYLON := [21.3, 29.0]  ## s range (both sides); they stand on the root's ledge against the wall
const PYLON_O := 2.0
const PYLON_H := 30.0        ## the fluted shaft's top above entry_y(); capital, lantern, cap above
const LANTERN := [33.5, 41.5]
## the guardians: colossal flat relief figures on the slab outside the pylons
const GUARD_S := 36.5        ## their axis (both sides)
const GUARD_Y0 := 4.0        ## their feet above entry_y() (on a plinth)
const RELIEF_O_SOUTH := 1.2  ## the south frieze's relief depth (the other faces keep RELIEF_O)
const LINTEL := [27.0, 84.0, 100.0, 1.4]   ## [half width, y0, y1, proud]
const NAME_H := 10.0
const NAME_WIDE := 0.8
const PIPE_W := 4.4
const PIPE_PITCH := 5.4
const PIPE_O := 1.6

# ---- doorstep -------------------------------------------------------------------------------------
const STEP_T := 2.0
const CORBEL_H := 14.0
## the gate's end blocks: [outer edge past the gate (x), extra depth inward past the parapet,
## extra height over the parapet]
const NEWEL := [1.5, 0.5, 0.35]
const GATE_FADE := 0.45       ## the floor light's strength at the gate's very edge (1 = none)

# ---- colours (final on screen; the design scene has no fog) ---------------------------------------
const LINTEL_COL := Color("#152127")
const RELIEF := Plan.PIER
const FLUTE := Color("#243339")
const CAP := Color("#3f555c")
const GLASS_DARK := Color("#0f181d")
const GLASS_HOT := Color("#ffcd7c")
const GLASS_MID := Color("#eb9a44")
const GLASS_LOW := Color("#a8662e")
const GLASS_TOP := Color("#6a4426")
const MULLION := Color("#2a1f15")
const LANTERN_HOT := Color("#ffd99a")
const LIGHT_FOG := 0.45

# ---- painted light: [intensity, reach m] -----------------------------------------------------------
const SRC_GLASS := [1.35, 10.0]
const SRC_MOUTH := [0.9, 9.0]
const SRC_DOOR := [0.8, 3.5]
const LAMP := [24.0, 1.25]           ## Paint.point reach, strength
## concealed uplights ("gilding by light") on the south face: [s0, s1, soft, foot y, fade height,
## strength]; built in _sources (heights there)
const FLOOR_GAIN := 1.35

var b
var YF := 80.0
var Y1 := 244.0
var A: Array = []
var YS: Array = []
var RO: Array = []
var srcs: Array = []
var lamps: Array = []
var ups: Array = []
var cell_y := CELL.y     ## the face grid's y step for _frect (the root's plain faces: only the gradient's stops)
var up_z := 53.5


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0              # the open world fogs it like every building; the design scene has no fog
	_layout()
	_root()
	_podium()
	_frieze()
	_entrance()
	_pylons()
	_lintel()
	_doorstep()
	_floor_light()
	srcs = []
	lamps = []
	ups = []


# =====================================================================================
# layout and light
# =====================================================================================

func _layout() -> void:
	YF = Plan.entry_y()
	Y1 = Plan.grand_y()
	A.clear()
	YS.clear()
	RO.clear()
	var a_in: float = Plan.DOOR_GLASS[0]
	var h_in: float = Plan.DOOR_GLASS[1]
	for k in N_RINGS + 1:
		var u := pow(1.0 - float(k) / float(N_RINGS), RING_GROW)
		var a := lerpf(a_in, ARCH_HW, u)
		var crown := lerpf(h_in, ARCH_H, u)
		A.append(a)
		YS.append(YF + crown - a)
	for k in N_RINGS:
		RO.append(-float(k + 1) * RING_D)
	_sources()


func _sources() -> void:
	srcs.clear()
	lamps.clear()
	var e := _e(SOUTH)
	var gh: float = Plan.DOOR_GLASS[1]
	var gw: float = Plan.DOOR_GLASS[0]
	srcs.append(Light.area(fp(SOUTH, e, 0.0, -REVEAL + GLASS_O, YF + gh * 0.45), Kit.N_SOUTH, Vector3(gw, 0, 0), Vector3(0, gh * 0.45, 0), SRC_GLASS[0], SRC_GLASS[1]))
	srcs.append(Light.area(fp(SOUTH, e, 0.0, -REVEAL + GLASS_O, YF + DOOR_H * 0.5), Kit.N_SOUTH, Vector3(gw, 0, 0), Vector3(0, DOOR_H * 0.5, 0), SRC_DOOR[0], SRC_DOOR[1]))
	# the light pouring out of the arch's mouth: the pylons' inner faces, the doorstep, the parapet
	srcs.append(Light.area(fp(SOUTH, e, 0.0, -0.3, YF + 16.0), Kit.N_SOUTH, Vector3(ARCH_HW - 5.0, 0, 0), Vector3(0, 16.0, 0), SRC_MOUTH[0], SRC_MOUTH[1], Vector2.ZERO, 0.25))
	for sg in [-1.0, 1.0]:
		var sc: float = sg * (PYLON[0] + PYLON[1]) * 0.5
		lamps.append(Paint.point(fp(SOUTH, e, sc, PYLON_O * 0.7, YF + (LANTERN[0] + LANTERN[1]) * 0.5), LAMP[0], LAMP[1], Plan.LIT))
	# concealed uplights: [s0, s1, soft, foot y, fade height, strength]
	ups.clear()
	up_z = -float(Plan.FP_PODIUM[2]) - 0.5
	var fil := Y1 - float(FILLET[0])
	ups.append([-19.5, 19.5, 3.0, YF + float(LINTEL[2]), Y1 - float(FILLET[1]) - YF - float(LINTEL[2]) + 2.0, 0.6])   # the organ pipes
	ups.append([-13.0, 13.0, 3.0, fil, 11.5, 0.7])          # the sunburst
	ups.append([-26.0, 26.0, 9.0, fil, 11.5, 0.28])         # the frieze near the axis
	for sg in [-1.0, 1.0]:
		var gs: float = sg * GUARD_S
		ups.append([gs - 6.5, gs + 6.5, 2.5, YF + GUARD_Y0 - 0.5, 44.0, 0.55])   # the guardians


## Shade callable: the stone (base, or the face's wall colour for WALLC) plus the light (gain 0:
## no light, the plain gradient).
func _sh(base: Color, gain := 1.0) -> Callable:
	return Callable(self, "_shade").bind(base, gain)


func _shade(p: Vector3, n: Vector3, base: Color, gain: float) -> Color:
	var bc := Plan.wall_base(n) if base.a < 0.5 else base
	var c := Plan.stone_col(bc, p, n)
	if gain > 0.0:
		c = Light.lit(c, p, n, srcs, gain)
		c = _lamp(c, p, n, gain)
		c = Light.add(c, _up_k(p, n) * gain)
	return c


## The concealed uplights' light at p (gilding by light): strongest at each one's foot, fading up
## over its height, soft at its sides; faces turned down take it fully, the face itself a little
## less, faces looking up none (they stay DEEP).
func _up_k(p: Vector3, n: Vector3) -> float:
	if p.z < up_z or n.y > 0.5:
		return 0.0
	var k := 0.0
	for u in ups:
		var s0: float = u[0]
		var s1: float = u[1]
		var soft: float = u[2]
		var hx := smoothstep(s0 - soft, s0, p.x) * (1.0 - smoothstep(s1, s1 + soft, p.x))
		if hx <= 0.0:
			continue
		var t := (p.y - float(u[3])) / float(u[4])
		if t < 0.0 or t > 1.0:
			continue
		k += float(u[5]) * hx * pow(1.0 - t, 1.7)
	if k <= 0.0:
		return 0.0
	return k * (0.5 + 0.5 * maxf(0.0, -n.y) + 0.2 * absf(n.x))


func _lamp(c: Color, p: Vector3, n: Vector3, gain: float) -> Color:
	var w := Paint.warm(lamps, p, n)
	if w.r + w.g + w.b < 1e-5:
		return c
	var l := c.srgb_to_linear()
	var o := Color(minf(l.r + w.r * gain, 1.0), minf(l.g + w.g * gain, 1.0), minf(l.b + w.b * gain, 1.0)).linear_to_srgb()
	o.a = c.a
	return o


func wall_col(p: Vector3, n: Vector3) -> Color:
	return Solid.wall_col(p, n)


func pier_col(p: Vector3, n: Vector3) -> Color:
	return Solid.pier_col(p, n)


# =====================================================================================
# face frame
# =====================================================================================

## The podium's signed wall plane of face f.
func _e(f: int) -> float:
	var fpd: Array = Plan.FP_PODIUM
	match f:
		0: return fpd[3]
		1: return fpd[2]
		2: return fpd[1]
	return fpd[0]


## The podium's half width along face f.
func _half(f: int) -> float:
	var fpd: Array = Plan.FP_PODIUM
	return float(fpd[1]) if f <= 1 else float(fpd[3])


static func fp(f: int, e: float, s: float, o: float, y: float) -> Vector3:
	match f:
		0: return Vector3(s, y, -(e + o))
		1: return Vector3(s, y, -(e - o))
		2: return Vector3(e + o, y, -s)
	return Vector3(e - o, y, -s)


static func sdir(f: int) -> Vector3:
	return Vector3(1, 0, 0) if f <= 1 else Vector3(0, 0, -1)


static func odir(f: int) -> Vector3:
	match f:
		0: return Kit.N_NORTH
		1: return Kit.N_SOUTH
		2: return Kit.N_EAST
	return Kit.N_WEST


# =====================================================================================
# root: the trunk, a few broad buttresses
# =====================================================================================

func _root() -> void:
	var r: Array = Plan.FP_ROOT
	var g := Plan.ground_y()
	Solid.box(b, r[0], r[1], g, YF, r[2], r[3], Callable(self, "wall_col"))
	var re := [float(r[3]), float(r[2]), float(r[1]), float(r[0])]
	var steps := [[3.0, g, YF - 22.0], [2.0, YF - 22.0, YF - 10.0], [1.0, YF - 10.0, YF]]
	# unlit and plain: cut its faces only at multiples of 1000 m (the gradient's stop at y 0 is one;
	# the colours are exactly those of a finer grid, the ramp is linear between the stops)
	cell_y = 1000.0
	for f in 4:
		var pos: Array = [[27.0, 34.0]] if f == SOUTH else [[34.0, 41.0]]
		for pp in pos:
			for sg in [-1.0, 1.0]:
				for st in steps:
					_fbox(f, re[f], sg * float(pp[0]), sg * float(pp[1]), -0.2, st[0], st[1], st[2], _sh(Plan.WALL, 0.0), _sh(WALLC, 0.0), Plan.DEEP, Plan.DEEP)
	cell_y = CELL.y
	# the corners: square blocks proud on both faces, stepping back the same way
	var hx: float = r[1]
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			for st in steps:
				var o: float = st[0]
				var x0: float = sx * (hx - 11.0)
				var x1: float = sx * (hx + o)
				var d0: float = sd * (hx - 11.0)
				var d1: float = sd * (hx + o)
				Solid.box(b, minf(x0, x1), maxf(x0, x1), st[1], st[2], minf(d0, d1), maxf(d0, d1), Callable(self, "wall_col"))


# =====================================================================================
# podium: core, south slab, piers, flutes, windows
# =====================================================================================

func _podium() -> void:
	var fpd: Array = Plan.FP_PODIUM
	# the core: the whole footprint behind the south slab
	Solid.box(b, fpd[0], fpd[1], YF, Y1, float(fpd[2]) + REVEAL, fpd[3], Callable(self, "wall_col"), true, false)
	_south_slab()
	for f in [0, 2, 3]:
		_side_face(f)
	_south_face()
	_corners()


## The south slab, REVEAL deep, the outer arch cut out of it.
func _south_slab() -> void:
	var f := SOUTH
	var e := _e(f)
	var W := _half(f)
	var slab := PackedVector2Array([Vector2(-W, YF)])
	slab.append_array(_arch_line(A[0], YS[0], true))
	slab.append(Vector2(W, YF))
	slab.append(Vector2(W, Y1))
	slab.append(Vector2(-W, Y1))
	var intr := _sh(Plan.DEEP)
	var side := _sh(WALLC)
	var yf := YF
	var slab_col := func(n2: Vector2, m: Vector2):
		if n2.y > 0.7:
			return Plan.DEEP
		if n2.y < -0.7 and absf(m.y - yf) < 0.01:
			return null
		if absf(n2.x) > 0.999 and absf(m.x) > W - 0.01:
			return side
		return intr
	_prism(f, e, slab, -REVEAL, 0.0, _sh(WALLC), slab_col)


## A side face (north, east, west): piers with a palmette near each head, flutes, and the face's
## composition: on east / west one blind arch on the axis (EW_ARCH) with a fan in its head and a
## dark slot at its foot, flanked by two colossal fluted pilasters; on the north a blind arcade of
## three arches (N_ARCH) round the three window runs. All unlit relief, kept calm.
func _side_face(f: int) -> void:
	var e := _e(f)
	var g := 0.0
	var ew := f >= 2
	var W := _half(f)
	var arch: Array = EW_ARCH if ew else N_ARCH
	var crowns: Array = arch[1]
	var above := YF + float(crowns[0]) + 4.0     # where flutes and piers inside the composition resume
	for pp in SIDE_PIERS:
		for sg in [-1.0, 1.0]:
			var p0: float = pp[0]
			var p1: float = pp[1]
			var y0 := YF
			if ew and p0 < 12.0:
				y0 = above
				_fbox(f, e, sg * (p0 + 1.0), sg * (p1 - 1.0), -0.2, float(pp[2]) - 0.8, y0 - 2.0, y0, _sh(Plan.PIER, g), _sh(WALLC, g), Plan.DEEP, _sh(Plan.DEEP, g))
			_pier(f, e, sg * p0, sg * p1, pp[2], g, y0)
	for fl in SIDE_FLUTES:
		for sg in [-1.0, 1.0]:
			var y0 := YF
			if (ew and float(fl[0]) < 12.0) or not ew:
				y0 = above
			_fbox(f, e, sg * float(fl[0]), sg * float(fl[1]), -0.2, FLUTE_O, y0, Y1 - FILLET[1], _sh(FLUTE, g), _sh(WALLC, g), Plan.DEEP, Plan.DEEP if y0 > YF else null)
	if ew:
		_blind_arch(f, e, 0.0, arch, g)
		_slot(f, e, 0.0, g)
		for sg in [-1.0, 1.0]:
			_pilaster(f, e, sg * 19.5, g)
	else:
		for sc in RUNS:
			_blind_arch(f, e, sc, arch, g)
	# the window runs: on east / west the axis run's lower strips are the arch (its slot), on the
	# north the strips stand in the arches' fields and the top strip gives way to the arch heads
	var lit: Array = LIT_STRIPS.get(f, [])
	for ri in RUNS.size():
		for si in STRIPS.size():
			if ew and ri == 1 and si < 3:
				continue
			if not ew and si == 3:
				continue
			var on := false
			for ls in lit:
				if int(ls[0]) == ri and int(ls[1]) == si:
					on = true
			_strip(f, e, RUNS[ri], YF + float(STRIPS[si][0]), YF + float(STRIPS[si][1]), on, ew)


## A blind arch centred at sc: arch = [half widths outer .. field, crowns above entry_y() outer ..
## field, proud of each ring outer .. inner]; the rings step in and back to the wall plane, each
## with a lighter line on its inner arris; a fan of rays in the field's head.
func _blind_arch(f: int, e: float, sc: float, arch: Array, g: float) -> void:
	var hs: Array = arch[0]
	var cr: Array = arch[1]
	var pr: Array = arch[2]
	var n := pr.size()
	for k in n:
		var ak: float = hs[k]
		var ysk: float = YF + float(cr[k]) - ak
		var ring := _shift(_arch_line(ak, ysk, true), sc)
		ring.append_array(_shift(_arch_line(hs[k + 1], YF + float(cr[k + 1]) - float(hs[k + 1]), false), sc))
		var side := _sh(WALLC, g)
		var intr := _sh(Plan.DEEP, g)
		var yf := YF
		var first := k == 0
		var ring_col := func(n2: Vector2, m: Vector2):
			if n2.y < -0.7 and absf(m.y - yf) < 0.01:
				return null
			var mx := m.x - sc
			var r_out := absf(mx) if m.y <= ysk else Vector2(mx, m.y - ysk).length()
			var outer := r_out > ak - 0.05 and (n2.x * mx > 0.0 or (m.y > ysk and n2.dot(Vector2(mx, m.y - ysk)) > 0.0))
			if outer:
				return side if first else null
			if n2.y > 0.7:
				return Plan.DEEP
			return intr
		var o1: float = pr[k]
		_prism(f, e, ring, -0.2, o1, _sh(_ring_front(mini(2 * k, N_RINGS - 1)), g), ring_col)
		_edge_line_at(f, e, sc, hs[k + 1], YF + float(cr[k + 1]) - float(hs[k + 1]), o1, _ring_front(mini(2 * k, N_RINGS - 1)))
	# the fan in the field's head
	var af: float = hs[n]
	var ysf := YF + float(cr[n]) - af
	_fan(f, e, Vector2(sc, ysf), af - 0.7, _sh(RELIEF, g), _relief_edges(g), af * 0.28, 0.5, 9, 12.0, 168.0, 3.6)


static func _shift(p: PackedVector2Array, sc: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in p:
		out.append(Vector2(q.x + sc, q.y))
	return out


## The lighter arris line of _edge_line, for an arch centred at sc, unlit.
func _edge_line_at(f: int, e: float, sc: float, a: float, ys: float, o: float, base: Color) -> void:
	var inner := _arch_line(a, ys, true)
	var l := base.srgb_to_linear()
	var lifted := Color(l.r * (1.0 + EDGE_LIFT), l.g * (1.0 + EDGE_LIFT), l.b * (1.0 + EDGE_LIFT)).linear_to_srgb()
	var od := odir(f)
	var sh := _sh(lifted, 0.0)
	var oo := o + 0.025
	for j in inner.size() - 1:
		var p0: Vector2 = inner[j]
		var p1: Vector2 = inner[j + 1]
		if absf(p0.y - YF) < 0.01 and absf(p1.y - YF) < 0.01:
			continue
		var q0 := _out_of_arch(p0, a, ys)
		var q1 := _out_of_arch(p1, a, ys)
		b.quad(fp(f, e, p0.x + sc, oo, p0.y), fp(f, e, p1.x + sc, oo, p1.y), fp(f, e, q1.x + sc, oo, q1.y), fp(f, e, q0.x + sc, oo, q0.y), sh, od)


## A fan of n tapered rays round a raised half disc, centre c, radius r, between angles a0 .. a1
## (deg), each ray's tip half angle tip (deg); depth: the rays' proud, the disc + 0.4.
func _fan(f: int, e: float, c: Vector2, r: float, front, ec: Callable, r0: float, depth: float, n: int, a0: float, a1: float, tip: float) -> void:
	for i in n:
		var th := deg_to_rad(lerpf(a0, a1, float(i) / float(maxi(n - 1, 1))))
		var ta := deg_to_rad(tip * 0.45)
		var tb := deg_to_rad(tip)
		var rr := maxf(r0 * 1.3, 0.6)
		var ray := PackedVector2Array([c + _dir(th - ta) * rr, c + _dir(th - tb) * r, c + _dir(th + tb) * r, c + _dir(th + ta) * rr])
		_prism(f, e, ray, -0.2, depth, front, ec)
	var disc := PackedVector2Array([c + Vector2(r0, 0.0)])
	for i in range(1, 12):
		disc.append(c + _dir(PI * float(i) / 12.0) * r0)
	disc.append(c + Vector2(-r0, 0.0))
	_prism(f, e, disc, -0.2, depth + 0.4, front, ec)


## The dark slot at the foot of the east / west blind arch: dark glass in a stepped frame.
func _slot(f: int, e: float, sc: float, g: float) -> void:
	var od := odir(f)
	var y0 := YF + 2.0
	var y1 := YF + 46.0
	b.quad(fp(f, e, sc - 2.2, 0.05, y0), fp(f, e, sc + 2.2, 0.05, y0), fp(f, e, sc + 2.2, 0.05, y1), fp(f, e, sc - 2.2, 0.05, y1), GLASS_DARK, od)
	var fr := _sh(Plan.PIER, g)
	var sd := _sh(WALLC, g)
	_fbox(f, e, sc - 3.2, sc - 2.2, -0.2, 0.5, YF, y1, fr, sd, Plan.DEEP)
	_fbox(f, e, sc + 2.2, sc + 3.2, -0.2, 0.5, YF, y1, fr, sd, Plan.DEEP)
	_fbox(f, e, sc - 3.2, sc + 3.2, -0.2, 0.5, y1, y1 + 1.2, fr, sd, Plan.DEEP, _sh(Plan.DEEP, g))
	_fbox(f, e, sc - 4.0, sc + 4.0, -0.2, 0.8, y1 + 1.2, y1 + 2.4, fr, sd, Plan.DEEP, _sh(Plan.DEEP, g))
	for k in 3:
		var yy := y0 + (y1 - y0) * float(k + 1) / 4.0
		b.quad(fp(f, e, sc - 2.2, 0.09, yy - 0.12), fp(f, e, sc + 2.2, 0.09, yy - 0.12), fp(f, e, sc + 2.2, 0.09, yy + 0.12), fp(f, e, sc - 2.2, 0.09, yy + 0.12), Plan.DEEP, od)


## A colossal pilaster flanking the east / west arch: a broad shaft, a stepped capital and a tall
## palmette fan over it, standing on the flute behind it.
func _pilaster(f: int, e: float, sc: float, g: float) -> void:
	var fr := _sh(Plan.PIER, g)
	var sd := _sh(WALLC, g)
	var top := YF + 76.0
	_fbox(f, e, sc - 3.6, sc + 3.6, -0.2, 1.6, YF, YF + 3.0, fr, sd, Plan.DEEP)
	_fbox(f, e, sc - 3.1, sc + 3.1, -0.2, 1.8, YF + 3.0, top, fr, sd, Plan.DEEP)
	for k in [-1.6, 0.0, 1.6]:
		_fbox(f, e, sc + k - 0.45, sc + k + 0.45, 1.6, 2.15, YF + 6.0, top - 4.0, sd, sd, Plan.DEEP, _sh(Plan.DEEP, g))
	_fbox(f, e, sc - 3.6, sc + 3.6, -0.2, 2.2, top, top + 2.0, fr, sd, Plan.DEEP, _sh(Plan.DEEP, g))
	# (a palmette fan stood over the capital: taken out, it read as small bits from afar)


func _south_face() -> void:
	var f := SOUTH
	var e := _e(f)
	for pp in SOUTH_PIERS:
		for sg in [-1.0, 1.0]:
			_pier(f, e, sg * float(pp[0]), sg * float(pp[1]), pp[2], 1.0, YF + SOUTH_PIER_Y0)
			# a stepped corbel foot under the pier, over the guardian's head
			var c0: float = float(pp[0]) + 1.2
			var c1: float = float(pp[1]) - 1.2
			_fbox(f, e, sg * c0, sg * c1, -0.2, float(pp[2]) - 0.8, YF + SOUTH_PIER_Y0 - 2.0, YF + SOUTH_PIER_Y0, _sh(Plan.PIER), _sh(WALLC), Plan.DEEP, _sh(Plan.DEEP))
	for sg in [-1.0, 1.0]:
		_guardian(f, e, sg * GUARD_S)
	for fl in SOUTH_FLUTES:
		for sg in [-1.0, 1.0]:
			_fbox(f, e, sg * float(fl[0]), sg * float(fl[1]), -0.2, FLUTE_O, YF, Y1 - FILLET[1], _sh(FLUTE), _sh(WALLC), Plan.DEEP)


## A pier with two stepped heads under the frieze.
func _pier(f: int, e: float, s0: float, s1: float, proud: float, gain: float, y0 := -INF) -> void:
	var sa := minf(s0, s1)
	var sb := maxf(s0, s1)
	var yt := Y1 - PIER_TOP
	var yb := YF if y0 == -INF else y0
	var front := _sh(Plan.PIER, gain)
	var side := _sh(WALLC, gain)
	_fbox(f, e, sa, sb, -0.2, proud, yb, yt, front, side, Plan.DEEP, _sh(Plan.DEEP, gain))
	_fbox(f, e, sa + 0.7, sb - 0.7, -0.2, proud - 0.6, yt, yt + 4.5, front, side, Plan.DEEP)
	_fbox(f, e, sa + 1.4, sb - 1.4, -0.2, proud - 1.2, yt + 4.5, yt + 8.5, front, side, Plan.DEEP)


## A colossal guardian on the south slab: a faceless winged herald holding a sword point down,
## built as three flat stepped plates (silhouette, robe panel / inner wings / head, sword / arms /
## feather step), on a plinth whose front top edge hides the uplight (a thin lit line); the
## uplight washes it warm from the feet up (ups in _sources).
const GUARD_L0 := [
	[[-1.8, 0.0], [1.8, 0.0], [3.0, 19.0], [4.6, 26.5], [4.6, 28.6], [-4.6, 28.6], [-4.6, 26.5], [-3.0, 19.0]],
	[[-1.0, 28.0], [1.0, 28.0], [1.0, 30.5], [-1.0, 30.5]],
	[[3.4, 26.0], [6.2, 24.5], [6.5, 30.0], [6.0, 36.0], [4.8, 40.5], [3.2, 42.0], [2.6, 37.0], [3.0, 30.5]],
]
const GUARD_L1 := [
	[[-1.1, 0.0], [1.1, 0.0], [2.1, 19.0], [3.0, 26.6], [-3.0, 26.6], [-2.1, 19.0]],
	[[-2.6, 0.0], [2.6, 0.0], [2.6, 1.6], [-2.6, 1.6]],
	[[3.8, 27.2], [5.5, 26.6], [5.6, 31.0], [5.0, 35.5], [3.9, 39.0], [3.3, 35.5], [3.5, 30.5]],
]
const GUARD_L2 := [
	[[-0.4, 2.0], [0.4, 2.0], [0.4, 23.6], [-0.4, 23.6]],
	[[-2.0, 23.5], [2.0, 23.5], [2.0, 24.6], [-2.0, 24.6]],
	[[-0.45, 24.5], [0.45, 24.5], [0.45, 26.5], [-0.45, 26.5]],
	[[-0.8, 26.4], [0.8, 26.4], [0.8, 27.1], [-0.8, 27.1]],
	[[4.4, 28.2], [3.0, 28.7], [0.3, 26.0], [1.1, 25.0]],
	[[4.3, 30.5], [5.0, 30.0], [4.8, 34.0], [4.1, 36.5], [3.8, 34.0]],
]
const GUARD_O := [[-0.2, 0.9, -0.12], [0.8, 1.6, -0.04], [1.5, 2.4, 0.04]]   ## per layer: o0, o1, lean


func _guardian(f: int, e: float, sc: float) -> void:
	var y0 := YF + GUARD_Y0
	# the plinth and the uplight's slot along its front top edge
	_fbox(f, e, sc - 5.2, sc + 5.2, -0.2, 1.4, YF, y0, _sh(Plan.PIER), _sh(WALLC), Plan.DEEP)
	b.fog = LIGHT_FOG
	var a0 := fp(f, e, sc - 4.8, 1.43, y0 - 0.45)
	var a1 := fp(f, e, sc + 4.8, 1.43, y0 - 0.45)
	b.quad(a0, a1, a1 + Vector3(0, 0.32, 0), a0 + Vector3(0, 0.32, 0), Plan.LIT_HOT, odir(f))
	b.fog = 1.0
	var layers := [GUARD_L0, GUARD_L1, GUARD_L2]
	for li in 3:
		var polys: Array = []
		for shp in layers[li]:
			polys.append(_gpoly(shp, sc, y0, 1.0))
			# the wings and arms come in pairs: mirror every shape that lies off the axis
			var off := true
			for q in shp:
				if float(q[0]) <= 0.0:
					off = false
			if off:
				polys.append(_gpoly(shp, sc, y0, -1.0))
		var heads := [[1.9, 2.5, 32.3], [1.45, 2.05, 32.4], [0.85, 1.5, 32.6]]
		var hd: Array = heads[li]
		if li < 2:    # two head plates only: a third ring read as a target
			polys.append(_gpoly(_ellipse(Vector2(0.0, hd[2]), Vector2(hd[0], hd[1])), sc, y0, 1.0))
		var lay: Array = GUARD_O[li]
		var front := Callable(self, "_guard_col").bind(float(lay[2]))
		var edge := Callable(self, "_guard_col").bind(float(lay[2]) + 0.1)
		var ec := func(_n2: Vector2, _m: Vector2):
			return edge
		for poly in _union(polys):
			_prism(f, e, poly, lay[0], lay[1], front, ec)


## A guardian shape (u, v) placed at axis sc, feet y0, mirrored by m.
func _gpoly(shp: Array, sc: float, y0: float, m: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in shp:
		out.append(Vector2(sc + m * float(q[0]), y0 + float(q[1])))
	return out


## The guardian's head: an ellipse (u, v) centre c, radii r, added to a layer's shapes.
static func _ellipse(c: Vector2, r: Vector2, n := 20) -> Array:
	var out: Array = []
	for i in n:
		var t := TAU * float(i) / float(n)
		out.append([c.x + r.x * cos(t), c.y + r.y * sin(t)])
	return out


## Union of overlapping polygons (outer outlines only).
static func _union(polys: Array) -> Array:
	var out: Array = []
	for p in polys:
		var cur: PackedVector2Array = p
		var rest: Array = []
		for q in out:
			if not Geometry2D.intersect_polygons(cur, q).is_empty():
				# the outline is the merged polygon of the largest area (the rest would be holes)
				var best := 0.0
				for mp: PackedVector2Array in Geometry2D.merge_polygons(cur, q):
					var ar := absf(_area(mp))
					if ar > best:
						best = ar
						cur = mp
			else:
				rest.append(q)
		rest.append(cur)
		out = rest
	return out


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		var q0: Vector2 = p[i]
		var q1: Vector2 = p[(i + 1) % p.size()]
		a += q0.x * q1.y - q1.x * q0.y
	return a * 0.5


func _guard_col(p: Vector3, n: Vector3, lean: float) -> Color:
	# lean < 0 steps toward DEEP (the back plate darkest), > 0 toward the lighter edge colour
	var base := Plan.PIER.lerp(Plan.EDGE, lean) if lean >= 0.0 else Plan.PIER.lerp(Plan.DEEP, -lean * 2.5)
	return _shade(p, n, base, 1.0)


## The four corner piers: square, proud on both faces, with the same stepped heads.
func _corners() -> void:
	var fpd: Array = Plan.FP_PODIUM
	var hx: float = fpd[1]
	var hd: float = fpd[3]
	var yt := Y1 - PIER_TOP
	var steps := [[0.0, CORNER_PROUD, YF, yt], [0.7, CORNER_PROUD - 0.6, yt, yt + 4.5], [1.4, CORNER_PROUD - 1.2, yt + 4.5, yt + 8.5]]
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			for st in steps:
				var x0: float = sx * (CORNER_IN + float(st[0]))
				var x1: float = sx * (hx + float(st[1]))
				var d0: float = sd * (CORNER_IN + 2.0 + float(st[0]))
				var d1: float = sd * (hd + float(st[1]))
				Solid.box(b, minf(x0, x1), maxf(x0, x1), st[2], st[3], minf(d0, d1), maxf(d0, d1), Callable(self, "pier_col"), true, true)


## One window strip of a run: dark glass, or lit with its warm falloff on the channel and the
## flute sides flanking it.
func _strip(f: int, e: float, sc: float, y0: float, y1: float, lit: bool, flank := true) -> void:
	var wa := sc - RUN_W * 0.5
	var wb := sc + RUN_W * 0.5
	var od := odir(f)
	b.quad(fp(f, e, wa, 0.05, y0), fp(f, e, wb, 0.05, y0), fp(f, e, wb, 0.05, y1), fp(f, e, wa, 0.05, y1), GLASS_DARK, od)
	if not lit:
		return
	b.view_origin = fp(f, e, sc, 1000.0, (y0 + y1) * 0.5)
	var bl := fp(f, e, wa, 0.09, y0)
	var br := fp(f, e, wb, 0.09, y0)
	var up := Vector3(0, y1 - y0, 0)
	b.window(bl, br, br + up, bl + up, {"color": Plan.LIT, "cols": 1, "rows": maxi(1, int(round((y1 - y0) / 4.4))), "bar": 0.012,
		"intensity": 0.95, "bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.25, "fog": 0.0})
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.5)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var oo := 0.03
	var m := (CHANNEL_W - RUN_W) * 0.5
	var inner := [fp(f, e, wa, oo, y0), fp(f, e, wb, oo, y0), fp(f, e, wb, oo, y1), fp(f, e, wa, oo, y1)]
	var outer := [fp(f, e, wa - m, oo, y0 - 3.0), fp(f, e, wb + m, oo, y0 - 3.0), fp(f, e, wb + m, oo, y1 + 1.5), fp(f, e, wa - m, oo, y1 + 1.5)]
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)
	if not flank:
		return
	for sg in [-1.0, 1.0]:
		var t: float = sc + sg * (CHANNEL_W * 0.5 - 0.02)
		var back_a := fp(f, e, t, 0.0, y0 - 1.0)
		var back_b := fp(f, e, t, 0.0, y1 + 1.0)
		var fr_a := fp(f, e, t, FLUTE_O, y0 - 1.0)
		var fr_b := fp(f, e, t, FLUTE_O, y1 + 1.0)
		var w2 := Color(warm.r, warm.g, warm.b, 0.55)
		var w3 := Color(warm.r, warm.g, warm.b, 0.12)
		b.view_origin = (back_a + back_b) * 0.5 - sdir(f) * sg * 100.0
		b.overlay_poly(PackedVector3Array([back_a, back_b, fr_b, fr_a]), [w2, w2, w3, w3], 1.0, 0.0)


# =====================================================================================
# frieze, fillet, cornice: all four faces under the terrace edge
# =====================================================================================

func _frieze() -> void:
	for f in 4:
		var e := _e(f)
		var W := _half(f)
		var ns := f <= 1
		var g := 1.0 if f == SOUTH else 0.0
		# cornice and fillet: the N/S runs reach over the corners, the E/W runs fit between them
		var cw: float = W + (float(CORNICE[1]) if ns else 0.0)
		_fbox(f, e, -cw, cw, -0.2, CORNICE[1], Y1 - float(CORNICE[0]), Y1, _sh(Plan.PIER, g), _sh(WALLC, g), Plan.DEEP, _sh(Plan.DEEP, g))
		var fw: float = W + (float(FILLET[2]) if ns else 0.0)
		_fbox(f, e, -fw, fw, -0.2, FILLET[2], Y1 - float(FILLET[1]), Y1 - float(FILLET[0]), _sh(Plan.PIER, g), _sh(WALLC, g), Plan.DEEP, _sh(Plan.DEEP, g))
		var yt := Y1 - float(FRIEZE[0])
		var yb := Y1 - float(FRIEZE[1])
		var front := _sh(RELIEF, g)
		var ec := _relief_edges(g)
		var ro: float = RELIEF_O_SOUTH if f == SOUTH else RELIEF_O
		# nested chevrons
		for i in CHEV_N:
			var sc := (float(i) - float(CHEV_N - 1) * 0.5) * CHEV_PITCH
			if f == SOUTH and absf(sc) < 8.0:
				continue
			_prism(f, e, _chevron(sc, 4.8, yt, yb, 1.5), -0.2, ro, front, ec)
			_prism(f, e, _chevron(sc, 2.6, yt, yt - 5.2, 1.3), -0.2, ro, front, ec)
		# a stepped key at each end
		for sg in [-1.0, 1.0]:
			var k := PackedVector2Array()
			var s0 := W - 7.5
			var s1 := W - 1.5
			for q in [Vector2(s0, yb), Vector2(s1, yb), Vector2(s1, yt), Vector2(s1 - 2.0, yt), Vector2(s1 - 2.0, yt - 3.5),
					Vector2(s1 - 4.0, yt - 3.5), Vector2(s1 - 4.0, yt - 7.0), Vector2(s0, yt - 7.0)]:
				k.append(Vector2(q.x * sg, q.y))
			_prism(f, e, k, -0.2, ro, front, ec)
		if f == SOUTH:
			_sunburst(f, e, Vector2(0.0, Y1 - float(FILLET[0])), 11.3, front, ec)
			# the uplight's slot along the fillet's top edge near the axis: one thin lit line
			b.fog = LIGHT_FOG
			var l0 := fp(f, e, -21.0, float(FILLET[2]) + 0.02, Y1 - float(FILLET[0]) - 0.36)
			var l1 := fp(f, e, 21.0, float(FILLET[2]) + 0.02, Y1 - float(FILLET[0]) - 0.36)
			b.quad(l0, l1, l1 + Vector3(0, 0.3, 0), l0 + Vector3(0, 0.3, 0), Plan.LIT, odir(f))
			b.fog = 1.0


func _relief_edges(g: float) -> Callable:
	var side := _sh(WALLC, g)
	return func(n2: Vector2, _m: Vector2):
		if n2.y > 0.7:
			return Plan.DEEP
		return side


## A chevron pointing down: half width w, top yt, apex yb, horizontal stroke t.
func _chevron(sc: float, w: float, yt: float, yb: float, t: float) -> PackedVector2Array:
	var yi := yb + t * (yt - yb) / w
	return PackedVector2Array([Vector2(sc - w, yt), Vector2(sc, yb), Vector2(sc + w, yt), Vector2(sc + w - t, yt), Vector2(sc, yi), Vector2(sc - w + t, yt)])


## The half sunburst over the axis: tapered rays round a raised half disc.
func _sunburst(f: int, e: float, c: Vector2, r: float, front: Callable, ec: Callable) -> void:
	for i in 9:
		var th := deg_to_rad(10.0 + 20.0 * float(i))
		var a0 := deg_to_rad(2.2)
		var a1 := deg_to_rad(4.6)
		var r0 := 3.6
		var ray := PackedVector2Array([c + _dir(th - a0) * r0, c + _dir(th - a1) * r, c + _dir(th + a1) * r, c + _dir(th + a0) * r0])
		_prism(f, e, ray, -0.2, RELIEF_O_SOUTH, front, ec)
	var disc := PackedVector2Array([c + Vector2(2.8, 0.0)])
	for i in range(1, 16):
		disc.append(c + _dir(PI * float(i) / 16.0) * 2.8)
	disc.append(c + Vector2(-2.8, 0.0))
	_prism(f, e, disc, -0.2, RELIEF_O_SOUTH + 0.5, front, ec)


static func _dir(th: float) -> Vector2:
	return Vector2(cos(th), sin(th))


# =====================================================================================
# the entrance: reveal rings, glass
# =====================================================================================

func _entrance() -> void:
	var f := SOUTH
	var e := _e(f)
	_edge_line(f, e, A[0], YS[0], 0.0, Plan.WALL)
	_archivolt_line(f, e, A[0], YS[0], EDGE_W + 0.55, EDGE_W + 0.9)
	for k in N_RINGS:
		var ring := _arch_line(A[k], YS[k], true)
		ring.append_array(_arch_line(A[k + 1], YS[k + 1], false))
		var intr := _sh(Plan.DEEP)
		var ak: float = A[k]
		var ysk: float = YS[k]
		var yf := YF
		var ring_col := func(n2: Vector2, m: Vector2):
			if n2.y < -0.7 and absf(m.y - yf) < 0.01:
				return null
			var r_out := absf(m.x) if m.y <= ysk else Vector2(m.x, m.y - ysk).length()
			if r_out > ak - 0.05 and (n2.x * m.x > 0.0 or (m.y > ysk and n2.dot(Vector2(m.x, m.y - ysk)) > 0.0)):
				return null
			return intr
		_prism(f, e, ring, -REVEAL, RO[k], _sh(_ring_front(k)), ring_col)
		_edge_line(f, e, A[k + 1], YS[k + 1], RO[k], _ring_front(k))
	_glass(f, e)


func _ring_front(k: int) -> Color:
	var t := float(k) / float(N_RINGS - 1)
	var c: Color = Plan.PIER.lerp(Plan.DEEP, pow(t, 0.8))
	if k % 2 == 1:
		c = c.lerp(Plan.DEEP, 0.3)
	return c


## Arch outline from (-a, YF) up, over the half circle, down to (a, YF) (or the reverse).
func _arch_line(a: float, ys: float, left_to_right: bool) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(-a, YF), Vector2(-a, ys)])
	for i in range(1, ARC_SEGS):
		var th := PI - PI * float(i) / float(ARC_SEGS)
		out.append(Vector2(a * cos(th), ys + a * sin(th)))
	out.append(Vector2(a, ys))
	out.append(Vector2(a, YF))
	if not left_to_right:
		out.reverse()
	return out


## A thin lighter line on a step's front along its inner arris.
func _edge_line(f: int, e: float, a: float, ys: float, o: float, base: Color) -> void:
	var inner := _arch_line(a, ys, true)
	var l := base.srgb_to_linear()
	var lifted := Color(l.r * (1.0 + EDGE_LIFT), l.g * (1.0 + EDGE_LIFT), l.b * (1.0 + EDGE_LIFT)).linear_to_srgb()
	var od := odir(f)
	var oo := o + 0.025
	var sh := Callable(self, "_edge_shade").bind(lifted, ys, f)
	for j in inner.size() - 1:
		var p0: Vector2 = inner[j]
		var p1: Vector2 = inner[j + 1]
		if absf(p0.y - YF) < 0.01 and absf(p1.y - YF) < 0.01:
			continue
		var q0 := _out_of_arch(p0, a, ys)
		var q1 := _out_of_arch(p1, a, ys)
		var segs := maxi(1, int(ceil(p0.distance_to(p1) / SUB)))
		for i in segs:
			var t0 := float(i) / float(segs)
			var t1 := float(i + 1) / float(segs)
			var a0 := p0.lerp(p1, t0)
			var a1 := p0.lerp(p1, t1)
			var b0 := q0.lerp(q1, t0)
			var b1 := q0.lerp(q1, t1)
			b.quad(fp(f, e, a0.x, oo, a0.y), fp(f, e, a1.x, oo, a1.y), fp(f, e, b1.x, oo, b1.y), fp(f, e, b0.x, oo, b0.y), sh, od)


## One thin continuous lit line ("brass") tracing the outer arch on the slab face, d0 .. d1 outside
## the arch line, from the floor up over the crown and down again.
func _archivolt_line(f: int, e: float, a: float, ys: float, d0: float, d1: float) -> void:
	var line := _arch_line(a, ys, true)
	var od := odir(f)
	b.fog = LIGHT_FOG
	for j in line.size() - 1:
		var p0: Vector2 = line[j]
		var p1: Vector2 = line[j + 1]
		if absf(p0.y - YF) < 0.01 and absf(p1.y - YF) < 0.01:
			continue
		var i0 := _off_arch(p0, a, ys, d0)
		var i1 := _off_arch(p1, a, ys, d0)
		var o0 := _off_arch(p0, a, ys, d1)
		var o1 := _off_arch(p1, a, ys, d1)
		b.quad(fp(f, e, i0.x, 0.03, i0.y), fp(f, e, i1.x, 0.03, i1.y), fp(f, e, o1.x, 0.03, o1.y), fp(f, e, o0.x, 0.03, o0.y), Plan.LIT, od)
	b.fog = 1.0


func _off_arch(p: Vector2, a: float, ys: float, dist: float) -> Vector2:
	if p.y <= ys + 0.001:
		return Vector2(p.x + signf(p.x) * dist, p.y)
	var d := Vector2(p.x, p.y - ys)
	return Vector2(0.0, ys) + d * ((a + dist) / maxf(d.length(), 1e-4))


## The arris line: the step's front tone, lit as if it faced half out, half into the reveal.
func _edge_shade(p: Vector3, n: Vector3, base: Color, ys: float, f: int) -> Color:
	var s := p.dot(sdir(f))
	var d := Vector2(-s, 0.0) if p.y <= ys else Vector2(-s, ys - p.y)
	d = d.normalized()
	var nn := (n + sdir(f) * d.x + Vector3.UP * d.y).normalized()
	var c := Plan.stone_col(base, p, n)
	c = Light.lit(c, p, nn, srcs)
	return _lamp(c, p, nn, 1.0)


func _out_of_arch(p: Vector2, a: float, ys: float) -> Vector2:
	if p.y <= ys + 0.001:
		return Vector2(p.x + signf(p.x) * EDGE_W, p.y)
	var d := Vector2(p.x, p.y - ys)
	return Vector2(0.0, ys) + d * ((a + EDGE_W) / maxf(d.length(), 1e-4))


func _in_glass(s: float, y: float) -> bool:
	var a: float = A[N_RINGS]
	var ys: float = YS[N_RINGS]
	if absf(s) > a or y < YF:
		return false
	if y <= ys:
		return true
	return s * s + (y - ys) * (y - ys) <= a * a


func _glass_col(q: Vector3, _n: Vector3) -> Color:
	var a: float = A[N_RINGS]
	var gh: float = float(YS[N_RINGS]) + a - YF
	var u := Vector2(q.x / (a * 1.6), (q.y - YF) / gh).length()
	if u < 0.35:
		return GLASS_HOT.lerp(GLASS_MID, u / 0.35)
	if u < 0.7:
		return GLASS_MID.lerp(GLASS_LOW, (u - 0.35) / 0.35)
	return GLASS_LOW.lerp(GLASS_TOP, clampf((u - 0.7) / 0.3, 0.0, 1.0))


## The glass: a painted gradient (hottest at the foot) and flat bars: the frame, the transom with a
## sunburst of rays above it, two verticals below it, the door leaves as a dark band at the foot.
func _glass(f: int, e: float) -> void:
	var a: float = A[N_RINGS]
	var ys: float = YS[N_RINGS]
	var od := odir(f)
	var go := -REVEAL + GLASS_O
	var outline := _arch_line(a, ys, true)
	var base := Vector2(0.0, YF)
	var col := Callable(self, "_glass_col")
	b.fog = LIGHT_FOG
	var rings := [0.0, 0.15, 0.3, 0.5, 0.7, 1.0]
	for j in outline.size() - 1:
		var p0: Vector2 = outline[j]
		var p1: Vector2 = outline[j + 1]
		for r in rings.size() - 1:
			var u0: float = rings[r]
			var u1: float = rings[r + 1]
			var q00 := base.lerp(p0, u0)
			var q01 := base.lerp(p1, u0)
			var q10 := base.lerp(p0, u1)
			var q11 := base.lerp(p1, u1)
			if r == 0:
				b.tri(fp(f, e, q00.x, go, q00.y), fp(f, e, q10.x, go, q10.y), fp(f, e, q11.x, go, q11.y), col, od)
			else:
				b.quad(fp(f, e, q00.x, go, q00.y), fp(f, e, q10.x, go, q10.y), fp(f, e, q11.x, go, q11.y), fp(f, e, q01.x, go, q01.y), col, od)
	b.fog = 1.0
	var yt := YF + TRANSOM
	var c := Vector2(0.0, yt)
	for j in outline.size() - 1:
		_mull(f, e, outline[j], outline[j + 1], MULL_W * 1.8)
	_mull(f, e, Vector2(-a, yt), Vector2(a, yt), MULL_W * 1.3)
	for i in range(1, 10):
		var th := PI * float(i) / 10.0
		var dir := Vector2(cos(th), sin(th))
		_mull(f, e, c + dir * 1.2, c + dir * _ray_len(c, dir), MULL_W)
	for rr in [1.2, 0.62 * (ys + a - yt)]:
		var prev := Vector2.ZERO
		for i in 25:
			var th := PI * float(i) / 24.0
			var dv := Vector2(cos(th), sin(th))
			var q: Vector2 = c + dv * minf(rr, _ray_len(c, dv))
			if i > 0:
				_mull(f, e, prev, q, MULL_W)
			prev = q
	for sv in [-a * 0.62, a * 0.62]:
		_mull(f, e, Vector2(sv, YF + DOOR_H), Vector2(sv, yt), MULL_W)
	# the doors: a low band of dark leaves (frames) with the glow between them, a dark header
	for i in DOOR_LEAVES + 1:
		var sv := lerpf(-a, a, float(i) / float(DOOR_LEAVES))
		_mull(f, e, Vector2(sv, YF), Vector2(sv, YF + DOOR_H), MULL_W * 2.4)
	_mull(f, e, Vector2(-a, YF + DOOR_H + 0.25), Vector2(a, YF + DOOR_H + 0.25), 0.7)
	_mull(f, e, Vector2(-a, YF + 0.2), Vector2(a, YF + 0.2), 0.4)


func _ray_len(c: Vector2, dir: Vector2) -> float:
	var t := 0.0
	while t < 40.0 and _in_glass(c.x + dir.x * (t + 0.05), c.y + dir.y * (t + 0.05)):
		t += 0.05
	return t


func _mull(f: int, e: float, p: Vector2, q: Vector2, w: float) -> void:
	var d := q - p
	if d.length() < 0.001:
		return
	var nrm := Vector2(-d.y, d.x).normalized() * w * 0.5
	var ext := d.normalized() * w * 0.5
	var a0 := p - ext + nrm
	var a1 := q + ext + nrm
	var a2 := q + ext - nrm
	var a3 := p - ext - nrm
	var o := -REVEAL + MULL_O
	b.quad(fp(f, e, a0.x, o, a0.y), fp(f, e, a1.x, o, a1.y), fp(f, e, a2.x, o, a2.y), fp(f, e, a3.x, o, a3.y), MULLION, odir(f))


# =====================================================================================
# pylons with lanterns, the lintel with the name, the organ pipes over it
# =====================================================================================

func _pylons() -> void:
	var f := SOUTH
	var e := _e(f)
	var front := _sh(Plan.PIER)
	var side := _sh(WALLC)
	var top := _sh(Plan.DEEP)
	for sg in [-1.0, 1.0]:
		var s0: float = PYLON[0]
		var s1: float = PYLON[1]
		var S := func(v: float) -> float: return v * sg
		var pc := (s0 + s1) * 0.5
		# a giant torchere: a stepped plinth, a fluted shaft, a flared cup, a big lantern, a blunt cap
		_fbox(f, e, S.call(s0), S.call(s1), -0.2, PYLON_O, YF, YF + 5.0, front, side, top)
		_fbox(f, e, S.call(s0 + 0.3), S.call(s1 - 0.3), -0.2, PYLON_O - 0.2, YF + 5.0, YF + 6.2, front, side, top)
		_fbox(f, e, S.call(s0 + 0.8), S.call(s1 - 0.8), -0.2, PYLON_O - 0.6, YF + 6.2, YF + PYLON_H, side, side, top)
		for k in [-2.0, 0.0, 2.0]:
			_fbox(f, e, S.call(pc + k - 0.75), S.call(pc + k + 0.75), PYLON_O - 0.7, PYLON_O + 0.1, YF + 6.2, YF + PYLON_H, front, side, top)
		_fbox(f, e, S.call(s0 + 1.1), S.call(s1 - 1.1), -0.2, PYLON_O + 0.2, YF + PYLON_H, YF + PYLON_H + 1.5, front, side, top, top)
		_fbox(f, e, S.call(s0), S.call(s1), -0.2, PYLON_O + 0.6, YF + PYLON_H + 1.5, YF + LANTERN[0], front, side, top, top)
		# the lantern: a glowing block with a few dark bars
		var la := s0 + 0.7
		var lb := s1 - 0.7
		var lo0 := 0.3
		var lo1 := PYLON_O + 0.5
		var y0 := YF + float(LANTERN[0])
		var y1 := YF + float(LANTERN[1])
		var lc := Callable(self, "_lantern_col").bind(y0, y1)
		b.fog = LIGHT_FOG
		_fbox(f, e, S.call(la), S.call(lb), lo0, lo1, y0, y1, lc, lc, Plan.DEEP)
		b.fog = 1.0
		var sc: float = (la + lb) * 0.5
		for bs in [la + 1.6, sc, lb - 1.6]:
			_fbox(f, e, S.call(bs - 0.14), S.call(bs + 0.14), lo1 - 0.05, lo1 + 0.05, y0, y1, MULLION, MULLION, MULLION)
		_fbox(f, e, S.call(la), S.call(lb), lo1 - 0.05, lo1 + 0.05, y0 + 2.6, y0 + 2.9, MULLION, MULLION, MULLION)
		for bo in [lo0 + 0.7, lo1 - 0.7]:
			for ss in [la, lb]:
				_fbox(f, e, S.call(ss - 0.05), S.call(ss + 0.05), bo - 0.14, bo + 0.14, y0, y1, MULLION, MULLION, MULLION)
		# the cap over it (lit from below) and a blunt block on top
		_fbox(f, e, S.call(s0 + 0.2), S.call(s1 - 0.2), -0.2, PYLON_O + 0.9, y1, y1 + 1.8, front, side, top, top)
		_fbox(f, e, S.call(s0 + 2.0), S.call(s1 - 2.0), -0.2, PYLON_O - 0.1, y1 + 1.8, y1 + 3.8, front, side, top)
		var gp := fp(f, e, S.call(sc), lo1 + 0.1, (y0 + y1) * 0.5)
		b.glow(gp, 8.0, Plan.LIT, 0.45, 2.0, LIGHT_FOG)


func _lantern_col(p: Vector3, _n: Vector3, y0: float, y1: float) -> Color:
	var t := clampf((p.y - y0) / (y1 - y0), 0.0, 1.0)
	return LANTERN_HOT.lerp(Plan.LIT, smoothstep(0.2, 1.0, t))


func _lintel() -> void:
	var f := SOUTH
	var e := _e(f)
	var hw: float = LINTEL[0]
	var y0 := YF + float(LINTEL[1])
	var y1 := YF + float(LINTEL[2])
	var po: float = LINTEL[3]
	_fbox(f, e, -hw, hw, -0.2, po, y0, y1, _sh(LINTEL_COL), _sh(WALLC), Plan.DEEP, _sh(Plan.DEEP))
	# a stepped frame: a lighter rim round the panel
	_fbox(f, e, -hw - 1.2, -hw, -0.2, po + 0.35, y0 - 1.0, y1 + 1.0, _sh(Plan.PIER), _sh(WALLC), Plan.DEEP, _sh(Plan.DEEP))
	_fbox(f, e, hw, hw + 1.2, -0.2, po + 0.35, y0 - 1.0, y1 + 1.0, _sh(Plan.PIER), _sh(WALLC), Plan.DEEP, _sh(Plan.DEEP))
	b.fog = LIGHT_FOG
	var base := fp(f, e, 0.0, po + 0.03, y0 + (y1 - y0 - NAME_H) * 0.5)
	Letters.emit(b, Plan.NAME, base, odir(f), NAME_H, Plan.LIT_HOT, {"wide": NAME_WIDE})
	# a thin lit rule over the name, the panel's lower edge lit along its whole length (brass), the
	# name's warm glow on the panel
	var a0 := fp(f, e, -hw + 1.0, po + 0.03, y1 - 1.08)
	var a1 := fp(f, e, hw - 1.0, po + 0.03, y1 - 1.08)
	b.quad(a0, a1, a1 + Vector3(0, 0.36, 0), a0 + Vector3(0, 0.36, 0), Plan.LIT, odir(f))
	var e0 := fp(f, e, -hw, po + 0.03, y0)
	var e1 := fp(f, e, hw, po + 0.03, y0)
	b.quad(e0, e1, e1 + Vector3(0, 0.5, 0), e0 + Vector3(0, 0.5, 0), Plan.LIT_HOT, odir(f))
	b.glow(fp(f, e, 0.0, po + 0.02, (y0 + y1) * 0.5), 7.5, Plan.LIT, 0.28, 2.0, LIGHT_FOG, 3.6, 1.0)
	b.fog = 1.0
	# the organ pipes rising from the lintel toward the sunburst, the middle one tallest
	var ytop := Y1 - float(FILLET[1]) - 2.0
	for i in range(-3, 4):
		var sc := float(i) * PIPE_PITCH
		var top := ytop - 7.0 * absf(float(i))
		_pipe(f, e, sc, PIPE_W * 0.5, y1, top)


func _pipe(f: int, e: float, sc: float, hw: float, y0: float, top: float) -> void:
	var poly := PackedVector2Array([Vector2(sc - hw, y0), Vector2(sc + hw, y0), Vector2(sc + hw, top - hw)])
	for i in range(1, 16):
		var th := PI * float(i) / 16.0
		poly.append(Vector2(sc + hw * cos(th), top - hw + hw * sin(th)))
	poly.append(Vector2(sc - hw, top - hw))
	var side := _sh(WALLC)
	var under := _sh(Plan.DEEP)
	var pcol := func(n2: Vector2, _m: Vector2):
		if n2.y < -0.7:
			return under
		return side
	_prism(f, e, poly, -0.2, PIPE_O, _sh(Plan.PIER), pcol)


# =====================================================================================
# the doorstep: slab, cove corbel, parapet
# =====================================================================================

func _doorstep() -> void:
	var f := SOUTH
	var e := _e(f)
	var ds: Array = Plan.doorstep()
	var hw: float = ds[1]
	var out: float = float(Plan.FP_PODIUM[2]) - float(ds[2])     # 10 m past the podium face
	var root_o: float = float(Plan.FP_PODIUM[2]) - float(Plan.FP_ROOT[2])   # 2 m: the root's ledge
	var side := _sh(WALLC)
	# the slab (its top is the floor: DEEP, the light is the additive grid of _floor_light)
	_fbox(f, e, -hw, hw, root_o - 0.2, out, YF - STEP_T, YF, _sh(Plan.PIER), side, Plan.DEEP, _sh(Plan.DEEP))
	# the cove corbel under it, from the root's face out
	var o_in := root_o
	var o_out := out - 0.4
	var prof := PackedVector2Array([Vector2(o_in, YF - STEP_T), Vector2(o_out, YF - STEP_T), Vector2(o_out, YF - STEP_T - 0.8)])
	var yc := YF - STEP_T - CORBEL_H + 1.2
	var cs := 16
	for i in range(1, cs + 1):
		var t := float(i) / float(cs) * PI * 0.5
		prof.append(Vector2(o_out - (o_out - (o_in + 0.6)) * sin(t), yc + (YF - STEP_T - 0.8 - yc) * cos(t)))
	prof.append(Vector2(o_in + 0.6, yc - 1.2))
	prof.append(Vector2(o_in, yc - 1.2))
	_cove(f, e, prof, hw - 1.5)
	# the parapet: two front runs from the corners to the gate (Plan.DOORSTEP_GATE), each closed
	# at the gate by a blunt newel; two side runs ending in the pylons
	var ph: float = Plan.PARAPET_H
	var pt: float = Plan.PARAPET_T
	var st := _sh(WALLC)
	var top := _sh(Plan.DEEP)
	var od := odir(f)
	var sd := sdir(f)
	var cap := _sh(CAP)
	var cy0 := YF + ph - 0.16
	var cy1 := YF + ph
	for sg in [-1.0, 1.0]:
		var gx: float = absf(float(Plan.DOORSTEP_GATE[0 if sg < 0.0 else 1]))
		var n_in: float = gx - pt                     # the newel's gate face (bridge parapet's inner face)
		var n_out: float = gx + float(NEWEL[0])       # the newel's far face, where the run begins
		var n_o0: float = out - pt - float(NEWEL[1])  # the newel's back (inner) face
		var nh: float = YF + ph + float(NEWEL[2])
		# the front run: no end face at the newel (it butts into it)
		_frect(f, e, Vector2(sg * n_out, sg * hw), Vector2(out, out), Vector2(YF, YF + ph), st, od)
		_frect(f, e, Vector2(sg * n_out, sg * (hw - pt)), Vector2(out - pt, out - pt), Vector2(YF, YF + ph), st, -od)
		_frect(f, e, Vector2(sg * n_out, sg * hw), Vector2(out - pt, out), Vector2(YF + ph, YF + ph), top, Kit.N_UP)
		_frect(f, e, Vector2(sg * hw, sg * hw), Vector2(out - pt, out), Vector2(YF, YF + ph), st, sd * sg)
		# the newel: front flush with the slab's south face, deeper and a little taller than the run
		_frect(f, e, Vector2(sg * n_in, sg * n_out), Vector2(out, out), Vector2(YF, nh), st, od)
		_frect(f, e, Vector2(sg * n_in, sg * n_out), Vector2(n_o0, n_o0), Vector2(YF, nh), st, -od)
		_frect(f, e, Vector2(sg * n_in, sg * n_in), Vector2(n_o0, out), Vector2(YF, nh), st, -sd * sg)
		_frect(f, e, Vector2(sg * n_out, sg * n_out), Vector2(n_o0, out - pt), Vector2(YF, nh), st, sd * sg)
		_frect(f, e, Vector2(sg * n_out, sg * n_out), Vector2(out - pt, out), Vector2(YF + ph, nh), st, sd * sg)
		_frect(f, e, Vector2(sg * n_in, sg * n_out), Vector2(n_o0, out), Vector2(nh, nh), top, Kit.N_UP)
		# the newel's own cap band at its top, round its four faces
		var ny0 := nh - 0.16
		_frect(f, e, Vector2(sg * n_in, sg * n_out), Vector2(out + 0.02, out + 0.02), Vector2(ny0, nh), cap, od)
		_frect(f, e, Vector2(sg * n_in, sg * n_out), Vector2(n_o0 - 0.02, n_o0 - 0.02), Vector2(ny0, nh), cap, -od)
		_frect(f, e, Vector2(sg * (n_in - 0.02), sg * (n_in - 0.02)), Vector2(n_o0, out), Vector2(ny0, nh), cap, -sd * sg)
		_frect(f, e, Vector2(sg * (n_out + 0.02), sg * (n_out + 0.02)), Vector2(n_o0, out), Vector2(ny0, nh), cap, sd * sg)
		# the run's cap strips (outer and inner), from the newel to the corner
		_frect(f, e, Vector2(sg * n_out, sg * hw), Vector2(out + 0.02, out + 0.02), Vector2(cy0, cy1), cap, od)
		_frect(f, e, Vector2(sg * n_out, sg * (hw - pt)), Vector2(out - pt - 0.02, out - pt - 0.02), Vector2(cy0, cy1), cap, -od)
	for sg in [-1.0, 1.0]:
		_fbox(f, e, sg * (hw - pt), sg * hw, root_o - 0.2, out - pt, YF, YF + ph, st, st, top)
	# the side runs' cap strips (outer and inner)
	for sg in [-1.0, 1.0]:
		_frect(f, e, Vector2(sg * (hw + 0.02), sg * (hw + 0.02)), Vector2(root_o, out), Vector2(cy0, cy1), cap, sdir(f) * sg)
		_frect(f, e, Vector2(sg * (hw - pt - 0.02), sg * (hw - pt - 0.02)), Vector2(root_o, out - pt), Vector2(cy0, cy1), cap, -sdir(f) * sg)


## A profile (o, y) extruded along s from -hs to hs: its faces (the edge on the root's face, o =
## prof[0].x, is skipped: it sits on the wall) and two end caps.
func _cove(f: int, e: float, prof: PackedVector2Array, hs: float) -> void:
	var n := prof.size()
	var sh := _sh(WALLC)
	var od := odir(f)
	var sd := sdir(f)
	# the outward side of each edge from the profile's winding
	var area := 0.0
	for i in n:
		var q0: Vector2 = prof[i]
		var q1: Vector2 = prof[(i + 1) % n]
		area += q0.x * q1.y - q1.x * q0.y
	for i in n:
		var p0: Vector2 = prof[i]
		var p1: Vector2 = prof[(i + 1) % n]
		var dv := p1 - p0
		if dv.length_squared() < 1e-8:
			continue
		if absf(p0.x - prof[0].x) < 1e-4 and absf(p1.x - prof[0].x) < 1e-4:
			continue   # on the root's face
		if absf(p0.y - prof[0].y) < 1e-4 and absf(p1.y - prof[0].y) < 1e-4:
			continue   # under the slab
		var n2 := Vector2(dv.y, -dv.x).normalized() if area > 0.0 else Vector2(-dv.y, dv.x).normalized()
		var nw := (od * n2.x + Vector3.UP * n2.y).normalized()
		var m := maxi(1, int(ceil(2.0 * hs / CELL.x)))
		for k in m:
			var sa := lerpf(-hs, hs, float(k) / float(m))
			var sb := lerpf(-hs, hs, float(k + 1) / float(m))
			b.quad(fp(f, e, sa, p0.x, p0.y), fp(f, e, sb, p0.x, p0.y), fp(f, e, sb, p1.x, p1.y), fp(f, e, sa, p1.x, p1.y), sh, nw)
	var idx := Geometry2D.triangulate_polygon(prof)
	for sg in [-1.0, 1.0]:
		var s: float = sg * hs
		for k in range(0, idx.size(), 3):
			var a: Vector2 = prof[idx[k]]
			var c: Vector2 = prof[idx[k + 1]]
			var d: Vector2 = prof[idx[k + 2]]
			b.tri(fp(f, e, s, a.x, a.y), fp(f, e, s, c.x, c.y), fp(f, e, s, d.x, d.y), sh, sd * sg)


## The light on the floor in the arch and on the doorstep: an additive grid laid just above it,
## carrying the sources' warm light (as tower/paint.gd spill).
## It runs on through the gate (Plan.DOORSTEP_GATE) to the doorstep's south edge, between the
## newels, fading a little toward the edge (GATE_FADE).
func _floor_light() -> void:
	var ds: Array = Plan.doorstep()
	var pt: float = Plan.PARAPET_T
	var d0: float = float(ds[2]) + pt
	_light_grid(float(ds[0]) + pt, float(ds[1]) - pt, d0, float(Plan.FP_PODIUM[2]) + REVEAL - GLASS_O - 0.05, 1.0)
	# the strip in the gate, from the parapet's inner line out to the edge
	_light_grid(float(Plan.DOORSTEP_GATE[0]) + pt, float(Plan.DOORSTEP_GATE[1]) - pt, float(ds[2]), d0, GATE_FADE)


## One additive light grid over the floor rectangle x0..x1, d0..d1; its alpha is scaled from
## fade0 at d0 up to 1 at d1.
func _light_grid(x0: float, x1: float, d0: float, d1: float, fade0: float) -> void:
	var y := YF + 0.04
	var nu := int(ceil((x1 - x0) / 0.8))
	var nv := int(ceil((d1 - d0) / 0.8))
	var warm := Light.WARM.srgb_to_linear()
	var cu0 := Color(1.0, 0.0, 1.0, LIGHT_FOG)
	var grid: Array = []
	for j in nv + 1:
		var row: Array = []
		for i in nu + 1:
			var p := Vector3(lerpf(x0, x1, float(i) / nu), y, -lerpf(d0, d1, float(j) / nv))
			var k := Light.k_at(srcs, p, Vector3.UP) * FLOOR_GAIN
			var w := Paint.warm(lamps, p, Vector3.UP)
			var lin := Color(warm.r * k + w.r, warm.g * k + w.g, warm.b * k + w.b)
			var mx := maxf(lin.r, maxf(lin.g, lin.b))
			var c := Color(0, 0, 0, 0)
			if mx > 1e-4:
				var hue := Color(lin.r / mx, lin.g / mx, lin.b / mx).linear_to_srgb()
				c = Color(hue.r, hue.g, hue.b, clampf(mx, 0.0, 1.0) * lerpf(fade0, 1.0, float(j) / nv))
			row.append([p, c])
		grid.append(row)
	for j in nv:
		for i in nu:
			var q00: Array = grid[j][i]
			var q10: Array = grid[j][i + 1]
			var q11: Array = grid[j + 1][i + 1]
			var q01: Array = grid[j + 1][i]
			if (q00[1] as Color).a + (q10[1] as Color).a + (q11[1] as Color).a + (q01[1] as Color).a < 1e-4:
				continue
			for t in [[q00, q10, q11], [q00, q11, q01]]:
				for vv in t:
					b.glowbuf.add_vertex(vv[0], Vector3.UP, vv[1], Vector2.ZERO, Vector2.ZERO, cu0)


# =====================================================================================
# solids in the face frame (after tower/regions/portal.gd)
# =====================================================================================

const SUB := 2.0
const CELL := Vector2(4.0, 3.0)


## Box in the face frame: s0..s1 along, o0..o1 out, y0..y1. front / side / top / bottom / back are
## shades (bottom null: none); back: draw the face at o0 too. Faces are cut on the face grid.
func _fbox(f: int, e: float, s0: float, s1: float, o0: float, o1: float, y0: float, y1: float, front, side, top, bottom = null, back := false) -> void:
	var sa := minf(s0, s1)
	var sb := maxf(s0, s1)
	var sd := sdir(f)
	var od := odir(f)
	_frect(f, e, Vector2(sa, sb), Vector2(o1, o1), Vector2(y0, y1), front, od)
	if back:
		_frect(f, e, Vector2(sa, sb), Vector2(o0, o0), Vector2(y0, y1), front, -od)
	_frect(f, e, Vector2(sa, sa), Vector2(o0, o1), Vector2(y0, y1), side, -sd)
	_frect(f, e, Vector2(sb, sb), Vector2(o0, o1), Vector2(y0, y1), side, sd)
	_frect(f, e, Vector2(sa, sb), Vector2(o0, o1), Vector2(y1, y1), top, Kit.N_UP)
	if bottom != null:
		_frect(f, e, Vector2(sa, sb), Vector2(o0, o1), Vector2(y0, y0), bottom, Kit.N_DOWN)


static func _cuts(a0: float, a1: float, step: float) -> Array:
	var lo := minf(a0, a1)
	var hi := maxf(a0, a1)
	var out: Array = [lo]
	var g := ceilf(lo / step + 1e-4) * step
	while g < hi - 1e-4:
		out.append(g)
		g += step
	out.append(hi)
	return out


func _frect(f: int, e: float, sr: Vector2, orr: Vector2, yr: Vector2, shade, n: Vector3) -> void:
	var cs: Array = _cuts(sr.x, sr.y, CELL.x) if sr.x != sr.y else [sr.x]
	var co: Array = _cuts(orr.x, orr.y, SUB) if orr.x != orr.y else [orr.x]
	var cy: Array = _cuts(yr.x, yr.y, cell_y) if yr.x != yr.y else [yr.x]
	var cut: Array = [cs, co, cy]
	var axes: Array = []
	for ax in 3:
		if (cut[ax] as Array).size() > 1:
			axes.append(ax)
	if axes.size() != 2:
		return
	var cu: Array = cut[axes[0]]
	var cv: Array = cut[axes[1]]
	for i in cu.size() - 1:
		for j in cv.size() - 1:
			var q: Array = []
			for uv in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var v3: Array = [cs[0], co[0], cy[0]]
				v3[axes[0]] = cu[uv[0]]
				v3[axes[1]] = cv[uv[1]]
				q.append(fp(f, e, float(v3[0]), float(v3[1]), float(v3[2])))
			b.quad(q[0], q[1], q[2], q[3], shade, n)


func _refine(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := poly.size()
	for i in n:
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		out.append(p0)
		var d := p1 - p0
		var ts: Array = []
		for ax in 2:
			var a0: float = p0[ax]
			var a1: float = p1[ax]
			if absf(a1 - a0) < 1e-6:
				continue
			for g in _cuts(a0, a1, CELL[ax]):
				var t := (float(g) - a0) / (a1 - a0)
				if t > 1e-4 and t < 1.0 - 1e-4:
					ts.append(t)
		if absf(d.x) > 1e-6 and absf(d.y) > 1e-6:
			var m := int(ceil(d.length() / SUB))
			for k in range(1, m):
				ts.append(float(k) / float(m))
		ts.sort()
		var last := 0.0
		for t in ts:
			if float(t) - last > 1e-3:
				out.append(p0 + d * float(t))
				last = float(t)
	return out


## Prism of a polygon in the face plane (s, y), from o0 to o1 out. Front cap at o1; each edge's
## face gets edge_col.call(n2, mid) -> shade, or null to skip it. No back cap (it sits in the wall).
func _prism(f: int, e: float, poly_in: PackedVector2Array, o0: float, o1: float, front, edge_col: Callable) -> void:
	var poly := _refine(poly_in)
	var n := poly.size()
	var area := 0.0
	for i in n:
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		area += p0.x * p1.y - p1.x * p0.y
	var ccw := area > 0.0
	var sd := sdir(f)
	var ocuts := _cuts(o0, o1, SUB)
	for i in n:
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		var dv := p1 - p0
		if dv.length_squared() < 1e-8:
			continue
		var n2 := Vector2(dv.y, -dv.x).normalized() if ccw else Vector2(-dv.y, dv.x).normalized()
		var c = edge_col.call(n2, (p0 + p1) * 0.5)
		if c == null:
			continue
		var nw := (sd * n2.x + Vector3.UP * n2.y).normalized()
		for j in ocuts.size() - 1:
			var oa: float = ocuts[j]
			var ob: float = ocuts[j + 1]
			b.quad(fp(f, e, p0.x, oa, p0.y), fp(f, e, p1.x, oa, p1.y), fp(f, e, p1.x, ob, p1.y), fp(f, e, p0.x, ob, p0.y), c, nw)
	var od := odir(f)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in poly:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var xs := _cuts(lo.x, hi.x, CELL.x)
	var ys := _cuts(lo.y, hi.y, CELL.y)
	var fails := 0
	for i in xs.size() - 1:
		for j in ys.size() - 1:
			var cell := PackedVector2Array([Vector2(xs[i], ys[j]), Vector2(xs[i + 1], ys[j]), Vector2(xs[i + 1], ys[j + 1]), Vector2(xs[i], ys[j + 1])])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(poly, cell):
				var idx := Geometry2D.triangulate_polygon(part)
				if idx.is_empty():
					# a degenerate cell piece: fall back to its convex parts, fanned
					var parts := Geometry2D.decompose_polygon_in_convex(part)
					if parts.is_empty():
						fails += 1
					for cp: PackedVector2Array in parts:
						for k in range(1, cp.size() - 1):
							b.tri(fp(f, e, cp[0].x, o1, cp[0].y), fp(f, e, cp[k].x, o1, cp[k].y), fp(f, e, cp[k + 1].x, o1, cp[k + 1].y), front, od)
					continue
				for k in range(0, idx.size(), 3):
					var a: Vector2 = part[idx[k]]
					var c2: Vector2 = part[idx[k + 1]]
					var d: Vector2 = part[idx[k + 2]]
					b.tri(fp(f, e, a.x, o1, a.y), fp(f, e, c2.x, o1, c2.y), fp(f, e, d.x, o1, d.y), front, od)
	if fails > 0:
		push_warning("[valmont base] prism cap: %d cell triangulations failed" % fails)
