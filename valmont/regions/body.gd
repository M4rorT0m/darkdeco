extends RefCounted
## VALMONT, part "body": blocks B and C, grand_y() (L4) .. ledge_y() (L7), and everything that
## stands on the grand terrace (L4) and on the upper terrace (L6). Plan: valmont/plan.gd (the
## DESIGN block, and the part's own section at its end). Vocabulary: the casino tower
## (tower/regions/portal.gd nested arch, shaft.gd piers) and THE COURIER (press/regions/body.gd
## bays with flutes and window runs).
##
## FORM
##   block B (FP_B, L4 .. L6), the ballroom block: a core whose walls stand REC behind the
##     footprint; square CORNER piers and strong piers with their fronts on the footprint; an
##     ATTIC band at the full footprint under the upper terrace (its top is that terrace's floor).
##     Between the piers recessed bays (east, west, north), each with two broad flutes with
##     stepped heads and a channel between them holding a tall narrow window run.
##   the ballroom composition (B's south face, standing on the grand terrace): the BALLROOM GLASS
##     (Plan.BALLROOM_GLASS) in N_RINGS nested round-arched reveals stepping back from an outer
##     opening ARCH_OUT to the glass plane Plan.BALLROOM_D, an archivolt band round the opening,
##     a sunburst of seven giant rays over it, all on an arch wall between two 8 m flanking piers.
##   the north sign: the name in lit capitals down a blade in the middle of B's north face.
##   block C (FP_C, L6 .. L7): plain strong piers, a head band at the full footprint (the
##     gargoyle zone: plain), and on its south face the LOGGIA: three tall lit arches
##     (Plan.LOGGIA_GLASS) in their own stepped reveals under one shared frame with a stepped crest.
##   terraces: a solid parapet with a lighter cap along the whole outer edge of each (L4: the
##     podium's footprint, L6: B's), a stepped lamp pylon at each Plan.terrace_lamps() position,
##     two big urns at the feet of the flanking piers (Plan.GRAND_FURNITURE).
## LIGHT (painted: tower/light.gd area sources and tower/paint.gd point / segment sources, all
##   summed as one warm k; no engine lights). The ballroom glass and the loggia panes are area
##   sources, plus a bounce off the lit floor in front of them: they light the reveals' sides and
##   soffits (vertex colours on finely cut faces), the lower fronts (flanking piers, archivolt,
##   rings) and the floor (additive spill grids a few cm above the base's floor quad and above
##   B's roof). The lamps light the floor and the parapet round them. The north sign lights its
##   blade and the flutes beside it. Window runs: mostly dark glass; at most two small lit groups
##   per face, each with its warm falloff on the channel and the flute sides.
## KEEP-OUTS: a 3 m circle round each searchlight (Plan.SEARCHLIGHTS) stays free; nothing stands
##   in front of the glass; block C within 5 m of its corners above ledge_y() - 11 m is plain
##   wall (the top's gargoyles); nothing above ledge_y().
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).
## Face frames (as press/regions/body.gd): 0 north, 1 south, 2 east, 3 west; t along, o out.

const Plan = preload("res://valmont/plan.gd")
const Solid = preload("res://valmont/solid.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")
const Letters = preload("res://press/letters.gd")

# ---- blocks ----------------------------------------------------------------------------------
const REC := 2.5               ## B: the core walls stand this far behind the footprint
const REC_C := 2.0             ## C: the same
const CORNER_W := 4.0          ## square corner piers
const PIER_W := 5.0            ## B's intermediate piers (east / west)
const PIER_W_C := 4.0          ## C's piers
const ATTIC_H := 14.0          ## B's attic band under the upper terrace (full footprint)
const HEAD_C_H := 4.0          ## C's head band under the ledge (full footprint, plain)
const EDGE_W := 0.45           ## lighter edge strips on the pier fronts
const EDGE_O := 0.05
const FLUTE_OUT := 1.0         ## flute fronts in front of the core
const BAY_MARGIN := 1.0
const CHANNEL_W := 3.2
const RUN_W := 1.8
const FLUTE_TOP := 3.0         ## the flutes' stepped heads end this far under the attic
const STEP_H := 4.5            ## each step of a flute head

# ---- the ballroom composition ------------------------------------------------------------------
const SLAB_HW := 22.0          ## the arch wall between the flanking piers
const SLAB_BACK := 1.5         ## its front behind FP_B
const FLANK := [22.0, 30.0]    ## flanking piers |x|
const ARCH_OUT := [18.0, 112.0]   ## outer opening: half width, height above the floor
const N_RINGS := 6
const RING_GROW := 1.5         ## ring sizes grow as u^RING_GROW from the glass out
const BAND_W := 2.5            ## archivolt band round the opening ...
const BAND_O := 0.6            ## ... proud of the arch wall
const RAYS := [45.0, 60.0, 75.0, 90.0, 105.0, 120.0, 135.0]
const RAY_W := [1.0, 2.8]      ## a ray's width at its foot and at its end
const RAY_O := 0.7
const ARRIS_W := 0.16          ## the lighter line along each reveal step's inner arris
const ARRIS_LIFT := 1.1

# ---- the loggia ----------------------------------------------------------------------------------
const L_RINGS := [[4.6, 41.0], [3.8, 37.5]]   ## outer rings [half width, crown above floor]; then the glass
const L_FRAME_HW := 19.5
const L_FRAME_STEPS := [[19.5, 43.0]]   ## the frame top [half width, above upper_y()]; the medallion sunburst crowns it
const L_BAY_D := 1.5           ## C's south bays: in front of the glass plane

# ---- glass and light -------------------------------------------------------------------------------
const GLASS_O := 0.06
const MULL_O := 0.1
const MULL_W := 0.28
const GLASS_HOT := Color("#ffcd7c")
const GLASS_MID := Color("#eb9a44")
const GLASS_LOW := Color("#a8662e")
const GLASS_TOP := Color("#6a4426")
const GLASS_DIM := Color("#4c3222")   ## the head of a tall pane
const GLOW_H := 36.0           ## the ballroom glass' glow falls off over this height (m)
const GLOW_H_SMALL := 19.0     ## the loggia's
const MULLION := Color("#2a1f15")
const DOOR_BAND := Color("#17120e")
const GLASS_DARK := Color("#131b20")
const LAMP_COL := Color("#f2a04e")
const LAMP_BODY := Color("#151d22")   ## the pylons and urns: darker than the stone, so they read as silhouettes
const WEDGE_DARK := 0.12       ## light left in a mullion's shadow band on the floor
const LIGHT_FOG := 0.45        ## fog weight of painted light (it keeps its warmth with distance)
const ARC_SEGS := 40
const SUB := 2.5               ## max edge length of refined outlines (m)
const CELL := Vector2(4.0, 2.5)   ## the grid prism caps are cut into (x, y)

# ---- lamps -----------------------------------------------------------------------------------------
## the pylon, bottom to top: [half x, half d, height of the piece]; the 4th piece is the lit head
const LAMP := [[1.0, 0.6, 0.9], [0.42, 0.42, 3.7], [0.62, 0.62, 0.4], [0.5, 0.5, 1.3], [0.78, 0.78, 0.3], [0.45, 0.45, 0.25]]
const LAMP_HEAD := 3

# ---- the opulence pass -----------------------------------------------------------------------------
## torchere pieces, bottom to top (scale 1, ~16.5 m with its fan): [half x, half d, height]
const TORCH := [[2.0, 1.2, 1.4], [1.6, 1.0, 0.7], [0.95, 0.8, 9.0], [1.3, 1.05, 0.5], [1.6, 1.15, 0.7], [2.1, 1.2, 0.8]]
const TORCH_SHAFT := 2
const TORCH_FAN_R := 3.4       ## the lit fan over the bowl (scale 1)
const TORCH_UPPER := 0.6       ## the upper terrace's smaller pair
const RAY_WASH := 0.4         ## the sunburst's rays: warm at their inner ends, fading along them
const RAY_WASH_LEN := 24.0
const SLAB_WASH := 0.22        ## the same wash on the arch wall between the rays
const BRASS := Color("#f0b46a")   ## the thin lit "brass" lines
const BRASS_W := 0.32
const ATTIC_WASH := 1.0        ## strength of the concealed wash under the south frieze
const FRIEZE := [400.0 - 398.0, 410.0 - 398.0]   ## relief zone above ATTIC_Y
const CHEV_PITCH := 10.5
const L_FRAME_TOP := 43.0      ## the loggia frame's top above upper_y()
const MEDAL := [8.0, 51.5]     ## medallion: radius, centre above upper_y()
const MEDAL_RAYS := [8.8, 12.0]
const MEDAL_WASH := 2.4

var b
var rng := RandomNumberGenerator.new()
var YG := 244.0
var YU := 412.0
var YL := 480.0
var ATTIC_Y := 398.0
var HEAD_C_Y := 470.0
var A: Array = []              ## ballroom arch half widths, outer (0) .. glass (N_RINGS)
var YS: Array = []             ## their spring heights
var src_glass: Array = []      ## ballroom glass: Light.area sources
var pts_ball: Array = []       ## the bounce off the lit floor in front of it (Paint)
var src_log: Array = []
var pts_log: Array = []
var lamps_g: Array = []        ## lamp heads (Paint points)
var lamps_u: Array = []
var _warm_r := 1.0
var torch_g: Array = []        ## torchere heads on the grand terrace (Paint points)
var torch_u: Array = []
var pts_ball_t: Array = []     ## pts_ball + torch_g
var wash_attic: Array = []     ## the concealed wash along the foot of B's south attic frieze
var wash_medal: Array = []
var _face := 1                 ## the face _sprism / _arris / _strip build on (1 = south, identity)
var _ft := Vector3(-1, 0, 0)
var _fn := Vector3(0, 0, 1)     ## the concealed wash on the loggia frame's ledge (medallion, sunburst)


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0              # the open world fogs it like every building; the design scene has no fog
	b.light = 0.0
	rng.seed = 40417
	_layout()
	_block_b()
	_ballroom()
	_sign()
	_block_c()
	_loggia()
	_terrace("grand")
	_terrace("upper")
	_torches()
	_ballroom_gilding()
	_frieze()
	_sides()
	_roofs()


# =====================================================================================
# layout and light sources
# =====================================================================================

func _layout() -> void:
	YG = Plan.grand_y()
	YU = Plan.upper_y()
	YL = Plan.ledge_y()
	ATTIC_Y = YU - ATTIC_H
	HEAD_C_Y = YL - HEAD_C_H
	_warm_r = Light.WARM.srgb_to_linear().r
	A.clear()
	YS.clear()
	var a_in: float = Plan.BALLROOM_GLASS[0]
	var h_in: float = Plan.BALLROOM_GLASS[1]
	for k in N_RINGS + 1:
		var u := pow(1.0 - float(k) / float(N_RINGS), RING_GROW)
		var a := lerpf(a_in, float(ARCH_OUT[0]), u)
		var cr := lerpf(h_in, float(ARCH_OUT[1]), u)
		A.append(a)
		YS.append(YG + cr - a)
	var ns := Kit.N_SOUTH
	# the ballroom glass: its lower part (bright, short reach), the whole pane, the doors
	var zg := -Plan.BALLROOM_D + GLASS_O
	src_glass = [
		Light.area(Vector3(0, YG + 9.0, zg), ns, Vector3(a_in, 0, 0), Vector3(0, 9.0, 0), 1.25, 7.0),
		Light.area(Vector3(0, YG + h_in * 0.5, zg), ns, Vector3(a_in, 0, 0), Vector3(0, h_in * 0.5, 0), 0.5, 14.0),
		Light.area(Vector3(0, YG + 2.6, zg), ns, Vector3(a_in * 0.7, 0, 0), Vector3(0, 2.6, 0), 0.8, 4.0),
	]
	var db := Plan.BALLROOM_D - 9.0
	var bo = Paint.segment(Vector3(-ARCH_OUT[0], YG + 0.4, -db), Vector3(ARCH_OUT[0], YG + 0.4, -db), 20.0, 1.0, Plan.LIT)
	bo.d0 = 6.0
	pts_ball = [bo]
	# the loggia: three panes
	var zl := -Plan.LOGGIA_D + GLASS_O
	var lw: float = Plan.LOGGIA_GLASS[0]
	var lh: float = Plan.LOGGIA_GLASS[1]
	src_log = []
	for i in 3:
		var xc := (float(i) - 1.0) * Plan.LOGGIA_PITCH
		src_log.append(Light.area(Vector3(xc, YU + 7.0, zl), ns, Vector3(lw, 0, 0), Vector3(0, 7.0, 0), 1.15, 5.0))
		src_log.append(Light.area(Vector3(xc, YU + lh * 0.5, zl), ns, Vector3(lw, 0, 0), Vector3(0, lh * 0.5, 0), 0.45, 9.0))
	var dl := Plan.LOGGIA_D - 6.0
	var lo = Paint.segment(Vector3(-17.0, YU + 0.4, -dl), Vector3(17.0, YU + 0.4, -dl), 13.0, 0.8, Plan.LIT)
	lo.d0 = 4.0
	pts_log = [lo]
	lamps_g = _lamp_srcs("grand")
	lamps_u = _lamp_srcs("upper")
	# the torcheres: their fan heads (Paint points)
	torch_g = []
	for r in Plan.GRAND_FURNITURE:
		torch_g.append(_torch_src(_furn_centre(r), YG, 1.0))
	torch_u = []
	for r in Plan.UPPER_FURNITURE:
		torch_u.append(_torch_src(_furn_centre(r), YU, TORCH_UPPER))
	pts_ball_t = pts_ball + torch_g
	# concealed washes: along the foot of B's south attic, and on the ledge of the loggia frame
	var dw := float(Plan.FP_B[2]) - 1.6
	var aw = Paint.segment(Vector3(-30.0, ATTIC_Y - 0.5, -dw), Vector3(30.0, ATTIC_Y - 0.5, -dw), 14.0, ATTIC_WASH, Plan.LIT)
	aw.d0 = 4.0
	wash_attic = [aw]
	var df := float(Plan.FP_C[2]) - 0.8
	var cw = Paint.segment(Vector3(-12.0, YU + L_FRAME_TOP + 0.4, -df), Vector3(12.0, YU + L_FRAME_TOP + 0.4, -df), 17.0, MEDAL_WASH, Plan.LIT)
	cw.d0 = 5.0
	wash_medal = [cw]


static func _furn_centre(r: Array) -> Vector2:
	return Vector2((float(r[0]) + float(r[1])) * 0.5, (float(r[2]) + float(r[3])) * 0.5)


func _torch_src(c: Vector2, y: float, s: float):
	var p = Paint.point(Vector3(c.x, y + _torch_head_y() * s + 1.2 * s, -c.y), 18.0 * s, 1.1, LAMP_COL)
	p.d0 = 3.5 * s
	return p


## Height of a torchere's bowl top (scale 1).
static func _torch_head_y() -> float:
	var y := 0.0
	for pc in TORCH:
		y += float(pc[2])
	return y


func _lamp_head_y(place: String) -> float:
	var y := YG if place == "grand" else YU
	for i in LAMP_HEAD:
		y += float(LAMP[i][2])
	return y + float(LAMP[LAMP_HEAD][2]) * 0.5


func _lamp_srcs(place: String) -> Array:
	var out: Array = []
	var hy := _lamp_head_y(place)
	for q: Vector2 in Plan.terrace_lamps(place):
		var s = Paint.point(Vector3(q.x, hy, -q.y), 12.0, 1.6, LAMP_COL)
		s.d0 = 2.5
		out.append(s)
	return out


# =====================================================================================
# shading: the shared stone, plus the warm light of sources (one k, the colour Light.WARM)
# =====================================================================================

## k of area sources (tower/light.gd) plus point / segment sources (tower/paint.gd).
func _k(p: Vector3, n: Vector3, areas: Array, pts: Array) -> float:
	var k := 0.0
	if not areas.is_empty():
		k += Light.k_at(areas, p, n)
	if not pts.is_empty():
		k += Paint.warm(pts, p, n).r / _warm_r
	return k


func _stone(p: Vector3, n: Vector3, base: Color) -> Color:
	return Plan.stone_col(base, p, n)


## The stone (base) plus the warm light of the sources.
func _lit(p: Vector3, n: Vector3, base: Color, areas: Array, pts: Array) -> Color:
	return Light.add(Plan.stone_col(base, p, n), _k(p, n, areas, pts))


## Like _lit, but the base is already the final unlit colour (no stone gradient).
func _lit_flat(p: Vector3, n: Vector3, base: Color, areas: Array, pts: Array) -> Color:
	return Light.add(base, _k(p, n, areas, pts))


func wall_sh(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.wall_base(n), p, n)


func pier_sh(p: Vector3, n: Vector3) -> Color:
	return Plan.stone_col(Plan.PIER, p, n)


func edge_sh(p: Vector3, n: Vector3) -> Color:
	return Solid.edge_col(p, n)


## Flutes: fronts between wall and pier; their sides a step darker (two planes).
func flute_sh(p: Vector3, n: Vector3, face: int) -> Color:
	var base := Plan.wall_base(n)
	if absf(n.dot(_n3(face))) > 0.5:
		return Plan.stone_col(base.lerp(Plan.PIER, 0.55), p, n)
	return Plan.stone_col(base.lerp(Plan.DEEP, 0.2), p, n)


func glass_dark_sh(p: Vector3, n: Vector3) -> Color:
	return GLASS_DARK.lerp(Plan.stone_col(Plan.wall_base(n), p, n), 0.4)


func _sh(base: Color) -> Callable:
	return Callable(self, "_stone").bind(base)


func _lsh(base: Color, areas: Array, pts: Array) -> Callable:
	return Callable(self, "_lit").bind(base, areas, pts)


# =====================================================================================
# face frames (t along, o out) and small solids
# =====================================================================================

static func _xd(face: int, t: float, o: float) -> Vector2:
	match face:
		0: return Vector2(t, o)
		1: return Vector2(-t, -o)
		2: return Vector2(o, -t)
		_: return Vector2(-o, t)


static func _w3(face: int, t: float, o: float, y: float) -> Vector3:
	var p := _xd(face, t, o)
	return Vector3(p.x, y, -p.y)


static func _n3(face: int) -> Vector3:
	var o: Vector2 = [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)][face]
	return Vector3(o.x, 0.0, -o.y)


static func _t3(face: int) -> Vector3:
	return _w3(face, 1.0, 0.0, 0.0) - _w3(face, 0.0, 0.0, 0.0)


## A closed box in a face frame (t0..t1 along, o0..o1 out).
func _fb(face: int, t0: float, t1: float, o0: float, o1: float, y0: float, y1: float, sh, top := true, bottom := false) -> void:
	var a := _xd(face, t0, o0)
	var c := _xd(face, t1, o1)
	Solid.box(b, minf(a.x, c.x), maxf(a.x, c.x), y0, y1, minf(a.y, c.y), maxf(a.y, c.y), sh, top, bottom)


## The two lighter edge strips on a pier front (t0..t1 at plane o) of a face.
func _fedges(face: int, t0: float, t1: float, o: float, y0: float, y1: float) -> void:
	var n := _n3(face)
	var oo := o + EDGE_O
	var sh := Callable(self, "edge_sh")
	for e in [[t0, t0 + EDGE_W], [t1 - EDGE_W, t1]]:
		b.quad(_w3(face, e[0], oo, y0), _w3(face, e[1], oo, y0), _w3(face, e[1], oo, y1), _w3(face, e[0], oo, y1), sh, n)


## A pier: a closed box (x, d) with edge strips on the fronts of the faces listed (0..3).
func _pier(x0: float, x1: float, d0: float, d1: float, y0: float, y1: float, faces: Array, sh, top := false) -> void:
	Solid.box(b, x0, x1, y0, y1, d0, d1, sh, top, false)
	for f in faces:
		match int(f):
			0: _fedges(0, x0, x1, d1, y0, y1)
			1: _fedges(1, -x1, -x0, -d0, y0, y1)
			2: _fedges(2, -d1, -d0, x1, y0, y1)
			3: _fedges(3, d0, d1, -x0, y0, y1)


## A flute in a bay: a box t0..t1, o0..o1 from y0 to y_top, its head stepping in twice.
func _flute(face: int, t0: float, t1: float, o0: float, o1: float, y0: float, y_top: float) -> void:
	var sh := Callable(self, "flute_sh").bind(face)
	var s := minf(1.1, (t1 - t0) * 0.2)
	var y1 := y_top - 2.0 * STEP_H
	_fb(face, t0, t1, o0, o1, y0, y1, sh, true)
	_fb(face, t0 + s, t1 - s, o0, o1, y1, y1 + STEP_H, sh, true)
	_fb(face, t0 + 2.0 * s, t1 - 2.0 * s, o0, o1, y1 + STEP_H, y_top, sh, true)


# =====================================================================================
# block B
# =====================================================================================

func _block_b() -> void:
	var f: Array = Plan.FP_B
	var x1: float = f[1]
	var ds: float = f[2]
	var dn: float = f[3]
	var xc := x1 - REC
	var dg: float = Plan.BALLROOM_D
	var wall := Callable(self, "wall_sh")
	var pier := Callable(self, "pier_sh")
	# the core (its south face is the glass plane) and the attic band (the upper terrace's floor)
	Solid.box(b, -xc, xc, YG, ATTIC_Y, dg, dn - REC, wall, false, false)
	Solid.tier(b, [ATTIC_Y, YU, f], wall, Callable(self, "edge_sh"))
	# corner piers
	for sx in [-1.0, 1.0]:
		var xa: float = sx * (x1 - CORNER_W)
		var xb: float = sx * x1
		var fx := 2 if sx > 0.0 else 3
		_pier(minf(xa, xb), maxf(xa, xb), ds, ds + CORNER_W, YG, ATTIC_Y, [1, fx], pier)
		_pier(minf(xa, xb), maxf(xa, xb), dn - CORNER_W, dn, YG, ATTIC_Y, [0, fx], pier)
	# south: the flanking piers (the ballroom composition between them is _ballroom()) and the
	# narrow recessed bays outside them, one window run each
	for sx in [-1.0, 1.0]:
		var pa: float = sx * float(FLANK[0])
		var pb: float = sx * float(FLANK[1])
		_pier(minf(pa, pb), maxf(pa, pb), ds, dg, YG, ATTIC_Y, [1], pier)
		var fa: float = sx * float(FLANK[1])
		var fb: float = sx * xc
		Solid.box(b, minf(fa, fb), maxf(fa, fb), YG, ATTIC_Y, ds + REC, dg, wall, false, false)
	var south_runs: Array = []
	for sx in [-1.0, 1.0]:
		var tcs: float = -sx * (float(FLANK[1]) + (x1 - CORNER_W)) * 0.5
		south_runs.append([tcs, -(ds + REC)])
	_runs(1, south_runs, YG + 14.0, ATTIC_Y - 10.0, 1, false)
	# east and west: two piers, three bays with flutes
	var d0 := ds + CORNER_W
	var d1 := dn - CORNER_W
	var bw := (d1 - d0 - 2.0 * PIER_W) / 3.0
	var bays_d: Array = []
	for i in 3:
		var ba := d0 + float(i) * (bw + PIER_W)
		bays_d.append([ba, ba + bw])
	for face in [2, 3]:
		var bays_t: Array = []
		for bd in bays_d:
			bays_t.append([-float(bd[1]), -float(bd[0])] if face == 2 else [float(bd[0]), float(bd[1])])
		var piers_t: Array = []
		for i in 2:
			var pa := d0 + bw + float(i) * (bw + PIER_W)
			piers_t.append([-(pa + PIER_W), -pa] if face == 2 else [pa, pa + PIER_W])
		_bay_face(face, x1, xc, bays_t, piers_t, rng.randi_range(1, 2), [1])
	# north: the sign's blade in the middle (_sign), a pier and two bays on each side
	var nb: Array = [[-34.0, -22.5], [-18.5, -6.0], [6.0, 18.5], [22.5, 34.0]]
	_bay_face(0, dn, dn - REC, nb, [[-22.5, -18.5], [18.5, 22.5]], 1, [0, 3])


## The bays and piers of one face of B: piers (t ranges) from the core to the front plane, each
## bay two flutes with stepped heads and a window run in the channel between them.
func _bay_face(face: int, o_front: float, o_core: float, bays_t: Array, piers_t: Array, lit_groups: int, skip: Array = []) -> void:
	var pier := Callable(self, "pier_sh")
	for pt in piers_t:
		_fb(face, pt[0], pt[1], o_core - 0.2, o_front, YG, ATTIC_Y, pier, false)
		_fedges(face, pt[0], pt[1], o_front, YG, ATTIC_Y)
	var chans: Array = []
	for bi in bays_t.size():
		if bi in skip:
			continue
		var bt: Array = bays_t[bi]
		var t0: float = bt[0]
		var t1: float = bt[1]
		var tc := (t0 + t1) * 0.5
		var c0 := tc - CHANNEL_W * 0.5
		var c1 := tc + CHANNEL_W * 0.5
		_flute(face, t0 + BAY_MARGIN, c0, o_core - 0.2, o_core + FLUTE_OUT, YG, ATTIC_Y - FLUTE_TOP)
		_flute(face, c1, t1 - BAY_MARGIN, o_core - 0.2, o_core + FLUTE_OUT, YG, ATTIC_Y - FLUTE_TOP)
		chans.append([tc, o_core])
	_runs(face, chans, YG + 10.0, ATTIC_Y - FLUTE_TOP - 2.0 * STEP_H - 4.0, lit_groups)


## Window runs in channels [[t centre, o plane], ...] of a face from y0 to y1: tall narrow dark
## slots with stone between them; lit_groups loose groups lit (a lit stretch over one or two
## neighbouring channels round one height).
func _runs(face: int, chans: Array, y0: float, y1: float, lit_groups: int, flutes := true) -> void:
	var groups: Array = []
	for g in lit_groups:
		var c0 := rng.randi_range(0, chans.size() - 1)
		var cs: Array = [c0]
		if chans.size() > 1 and rng.randf() < 0.5:
			cs.append(c0 + 1 if c0 + 1 < chans.size() else c0 - 1)
		groups.append([cs, rng.randf_range(y0 + 30.0, y1 - 20.0)])
	var n := _n3(face)
	for ci in chans.size():
		var tc: float = chans[ci][0]
		var o: float = float(chans[ci][1]) + 0.05
		var wa := tc - RUN_W * 0.5
		var wb := tc + RUN_W * 0.5
		var y := y1
		var runs: Array = []
		while y > y0 + 8.0:
			var ya := maxf(y - rng.randf_range(22.0, 44.0), y0)
			if y - ya > 8.0:
				runs.append([ya, y])
			y = ya - rng.randf_range(5.0, 9.0)
		for r in runs:
			b.quad(_w3(face, wa, o, r[0]), _w3(face, wb, o, r[0]), _w3(face, wb, o, r[1]), _w3(face, wa, o, r[1]), Callable(self, "glass_dark_sh"), n)
		for g in groups:
			if not (ci in g[0]):
				continue
			var gy: float = g[1]
			for r in runs:
				var ra: float = r[0]
				var rb: float = r[1]
				var la := maxf(ra + 1.0, gy - rng.randf_range(4.0, 9.0))
				var lb := minf(rb - 1.0, gy + rng.randf_range(4.0, 9.0))
				if lb - la > 5.0:
					_lit_run(face, wa, wb, o, la, lb, flutes)


## A lit stretch of a run: the glass with transoms, its warm falloff on the channel round it
## (strongest on the sill) and on the flute sides that flank the channel.
func _lit_run(face: int, wa: float, wb: float, o: float, y0: float, y1: float, flutes: bool) -> void:
	var n := _n3(face)
	var col: Color = Plan.LIT if rng.randf() > 0.2 else Plan.LIT_HOT
	var bl := _w3(face, wa, o + 0.03, y0)
	var br := _w3(face, wb, o + 0.03, y0)
	var up := Vector3(0, y1 - y0, 0)
	b.view_origin = bl + n * 1000.0
	b.window(bl, br, br + up, bl + up, {
		"color": col, "cols": 1, "rows": maxi(1, int(round((y1 - y0) / 4.2))), "bar": 0.06 / maxf(y1 - y0, 1.0) * 4.0,
		"intensity": rng.randf_range(0.85, 1.0), "bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.25, "fog": 0.0})
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.5)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var oo := o + 0.02
	var m := (CHANNEL_W - RUN_W) * 0.5
	var inner := [_w3(face, wa, oo, y0), _w3(face, wb, oo, y0), _w3(face, wb, oo, y1), _w3(face, wa, oo, y1)]
	var outer := [_w3(face, wa - m, oo, y0 - 3.0), _w3(face, wb + m, oo, y0 - 3.0), _w3(face, wb + m, oo, y1 + 1.5), _w3(face, wa - m, oo, y1 + 1.5)]
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)
	var tc := (wa + wb) * 0.5
	var core := o - 0.05
	for s in ([-1.0, 1.0] if flutes else []):
		var t: float = tc + s * CHANNEL_W * 0.5 - s * 0.02
		var back_a := _w3(face, t, core, y0 - 1.0)
		var back_b := _w3(face, t, core, y1 + 1.0)
		var fr_a := _w3(face, t, core + FLUTE_OUT, y0 - 1.0)
		var fr_b := _w3(face, t, core + FLUTE_OUT, y1 + 1.0)
		var w2 := Color(warm.r, warm.g, warm.b, 0.55)
		var w3 := Color(warm.r, warm.g, warm.b, 0.1)
		b.view_origin = (back_a + back_b) * 0.5 - _t3(face) * s * 100.0
		b.overlay_poly(PackedVector3Array([back_a, back_b, fr_b, fr_a]), [w2, w2, w3, w3], 1.0, 0.0)
	b.view_origin = bl + n * 1000.0


# =====================================================================================
# prisms on a south-facing plane (x, y), cut fine so painted light shows
# =====================================================================================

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


## The polygon with extra points where its edges cross the CELL grid and every SUB m along
## slanted edges.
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


## A prism of the polygon (x, y) on a south-facing plane, from d_back (in the wall) out to
## d_front (d_front < d_back). Front cap cut into CELL cells; each side edge gets
## side_fn.call(n2, mid) -> shade, or null to skip it (n2 its outward normal in (x, y)). No back.
func _sprism(poly_in: PackedVector2Array, d_front: float, d_back: float, front, side_fn: Callable) -> void:
	var poly := _refine(poly_in)
	var n := poly.size()
	var area := 0.0
	for i in n:
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		area += p0.x * p1.y - p1.x * p0.y
	var ccw := area > 0.0
	var dc := _cuts(d_front, d_back, 1.0)
	for i in n:
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		var dv := p1 - p0
		if dv.length_squared() < 1e-8:
			continue
		var n2 := Vector2(dv.y, -dv.x).normalized() if ccw else Vector2(-dv.y, dv.x).normalized()
		var c = side_fn.call(n2, (p0 + p1) * 0.5)
		if c == null:
			continue
		var nw := Vector3(n2.x, n2.y, 0.0)
		for j in dc.size() - 1:
			var da: float = dc[j]
			var db: float = dc[j + 1]
			b.quad(_P(Vector3(p0.x, p0.y, -da)), _P(Vector3(p1.x, p1.y, -da)), _P(Vector3(p1.x, p1.y, -db)), _P(Vector3(p0.x, p0.y, -db)), c, _P(nw))
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in poly:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var xs := _cuts(lo.x, hi.x, CELL.x)
	var ys := _cuts(lo.y, hi.y, CELL.y)
	var z := -d_front
	for i in xs.size() - 1:
		for j in ys.size() - 1:
			var x0: float = xs[i]
			var x1: float = xs[i + 1]
			var y0: float = ys[j]
			var y1: float = ys[j + 1]
			var cell := PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(poly, cell):
				var idx := Geometry2D.triangulate_polygon(part)
				for k in range(0, idx.size(), 3):
					var a: Vector2 = part[idx[k]]
					var c2: Vector2 = part[idx[k + 1]]
					var d: Vector2 = part[idx[k + 2]]
					b.tri(_P(Vector3(a.x, a.y, z)), _P(Vector3(c2.x, c2.y, z)), _P(Vector3(d.x, d.y, z)), front, _P(Kit.N_SOUTH))


## Round-arch outline centred on x = cx, from (cx - a, yf) up, over the half circle, down to
## (cx + a, yf) (or the reverse).
static func _arch_line(cx: float, a: float, ys: float, yf: float, ltr: bool) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(cx - a, yf), Vector2(cx - a, ys)])
	for i in range(1, ARC_SEGS):
		var th := PI - PI * float(i) / float(ARC_SEGS)
		out.append(Vector2(cx + a * cos(th), ys + a * sin(th)))
	out.append(Vector2(cx + a, ys))
	out.append(Vector2(cx + a, yf))
	if not ltr:
		out.reverse()
	return out


## A thin lighter line on a step's front (plane d) just outside the arch line (cx, a, ys): the
## step's front tone lifted, plus the light it catches.
func _arris(cx: float, a: float, ys: float, yf: float, d: float, base: Color, areas: Array, pts: Array) -> void:
	var l := base.srgb_to_linear()
	var lifted := Color(l.r * (1.0 + ARRIS_LIFT), l.g * (1.0 + ARRIS_LIFT), l.b * (1.0 + ARRIS_LIFT)).linear_to_srgb()
	var line := _refine_open(_arch_line(cx, a, ys, yf, true))
	var z := -d + 0.025
	var sh := Callable(self, "_lit_flat").bind(lifted, areas, pts)
	for j in line.size() - 1:
		var p0: Vector2 = line[j]
		var p1: Vector2 = line[j + 1]
		if absf(p0.y - yf) < 0.01 and absf(p1.y - yf) < 0.01:
			continue
		var q0 := _out_of_arch(p0, cx, a, ys)
		var q1 := _out_of_arch(p1, cx, a, ys)
		b.quad(_P(Vector3(p0.x, p0.y, z)), _P(Vector3(p1.x, p1.y, z)), _P(Vector3(q1.x, q1.y, z)), _P(Vector3(q0.x, q0.y, z)), sh, _P(Kit.N_SOUTH))


func _refine_open(line: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in line.size() - 1:
		var p0: Vector2 = line[i]
		var p1: Vector2 = line[i + 1]
		var m := maxi(1, int(ceil(p0.distance_to(p1) / SUB)))
		for k in m:
			out.append(p0.lerp(p1, float(k) / float(m)))
	out.append(line[line.size() - 1])
	return out


static func _out_of_arch(p: Vector2, cx: float, a: float, ys: float) -> Vector2:
	if p.y <= ys + 0.001:
		return Vector2(p.x + signf(p.x - cx) * ARRIS_W, p.y)
	var d := Vector2(p.x - cx, p.y - ys)
	return Vector2(cx, ys) + d * ((a + ARRIS_W) / maxf(d.length(), 1e-4))


## The front tone of reveal ring k of n: PIER outside to DEEP at the glass, every other step a
## shade darker so each step reads as its own flat tone.
static func _ring_front(k: int, n: int) -> Color:
	var t := float(k) / float(maxi(n - 1, 1))
	var c: Color = Plan.PIER.lerp(Plan.DEEP, pow(t, 0.8) * 0.85)
	if k % 2 == 1:
		c = c.lerp(Plan.DEEP, 0.25)
	return c


## Nested reveal rings of one arch: rings[k] = [half width, spring y]; rings.size() - 1 rings,
## the last entry is the glass opening. Ring k's front at d_front0 + (k + 1) * step, its back at
## d_back. Their reveals (sides, soffits) and fronts take the light of the sources.
func _rings(cx: float, rings: Array, yf: float, d_front0: float, step: float, d_back: float, areas: Array, pts: Array) -> void:
	var nr := rings.size() - 1
	for k in nr:
		var ak: float = rings[k][0]
		var ysk: float = rings[k][1]
		var ak1: float = rings[k + 1][0]
		var ysk1: float = rings[k + 1][1]
		var poly := _arch_line(cx, ak, ysk, yf, true)
		poly.append_array(_arch_line(cx, ak1, ysk1, yf, false))
		var intr := _lsh(Plan.DEEP, areas, pts)
		var side := func(n2: Vector2, m: Vector2):
			if n2.y < -0.7 and absf(m.y - yf) < 0.01:
				return null
			# the outer boundary faces away from the axis: it lies against the step outside
			var dir := Vector2(m.x - cx, 0.0) if m.y <= ysk1 else Vector2(m.x - cx, m.y - ysk1)
			if n2.dot(dir) > 0.0:
				return null
			return intr
		var df := d_front0 + float(k + 1) * step
		var fc := _ring_front(k, nr)
		_sprism(poly, df, d_back, _lsh(fc, areas, pts), side)
		_arris(cx, ak1, ysk1, yf, df, fc, areas, pts)


# =====================================================================================
# the ballroom: arch wall, archivolt, sunburst, rings, glass, its light
# =====================================================================================

func _ballroom() -> void:
	var dg: float = Plan.BALLROOM_D
	var dw: float = float(Plan.FP_B[2]) + SLAB_BACK
	var a0: float = A[0]
	var ys0: float = YS[0]
	# the arch wall between the flanking piers, the outer opening cut out of it
	var slab := PackedVector2Array([Vector2(-SLAB_HW, YG)])
	slab.append_array(_arch_line(0.0, a0, ys0, YG, true))
	slab.append(Vector2(SLAB_HW, YG))
	slab.append(Vector2(SLAB_HW, ATTIC_Y))
	slab.append(Vector2(-SLAB_HW, ATTIC_Y))
	var intr := _lsh(Plan.DEEP, src_glass, pts_ball)
	var slab_side := func(n2: Vector2, m: Vector2):
		if absf(n2.y) > 0.7 and (absf(m.y - YG) < 0.01 or absf(m.y - ATTIC_Y) < 0.01):
			return null
		if absf(m.x) > SLAB_HW - 0.01:
			return null
		return intr
	_sprism(slab, dw, dg, Callable(self, "slab_sh"), slab_side)
	# the archivolt band round the opening, proud of the wall
	var band := _arch_line(0.0, a0 + BAND_W, ys0, YG, true)
	band.append_array(_arch_line(0.0, a0, ys0, YG, false))
	var bsh := _lsh(Plan.PIER, src_glass, pts_ball_t)
	var band_side := func(n2: Vector2, m: Vector2):
		if n2.y < -0.7 and absf(m.y - YG) < 0.01:
			return null
		return bsh
	_sprism(band, dw - BAND_O, dw, bsh, band_side)
	_arris(0.0, a0, ys0, YG, dw - BAND_O, Plan.PIER, src_glass, pts_ball)
	# the sunburst over the arch: seven giant rays on the wall
	var c := Vector2(0.0, ys0)
	var r0 := a0 + BAND_W + 1.2
	var rsh := Callable(self, "ray_sh")
	var ray_side := func(_n2: Vector2, _m: Vector2):
		return rsh
	for ang in RAYS:
		var th := deg_to_rad(float(ang))
		var dir := Vector2(cos(th), sin(th))
		var r1 := (ATTIC_Y - 1.5 - ys0) / maxf(dir.y, 1e-3)
		if absf(dir.x) > 1e-3:
			r1 = minf(r1, (SLAB_HW - 1.0) / absf(dir.x))
		if r1 - r0 < 4.0:
			continue
		var perp := Vector2(-dir.y, dir.x)
		var w0: float = RAY_W[0] * 0.5
		var w1: float = RAY_W[1] * 0.5
		var ray := PackedVector2Array([c + dir * r0 - perp * w0, c + dir * r1 - perp * w1, c + dir * r1 + perp * w1, c + dir * r0 + perp * w0])
		_sprism(ray, dw - RAY_O, dw, rsh, ray_side)
	# the nested reveals and the glass
	var rings: Array = []
	for k in N_RINGS + 1:
		rings.append([A[k], YS[k]])
	var step := (dg - dw - 0.7) / float(N_RINGS)
	_rings(0.0, rings, YG, dw, step, dg, src_glass, pts_ball)
	_glass(0.0, A[N_RINGS], YS[N_RINGS], YG, dg, float(Plan.BALLROOM_GLASS[1]), true)
	# painted light: the flanking piers' lower fronts and inner sides, the floor in front
	for sx in [-1.0, 1.0]:
		var pa: float = sx * float(FLANK[0])
		var pb: float = sx * float(FLANK[1])
		var xa := minf(pa, pb)
		var xb := maxf(pa, pb)
		_spill(Vector3(xa, YG, -Plan.FP_B[2]), Vector3(xb - xa, 0, 0), Vector3(0, 40.0, 0), 8, 24, Kit.N_SOUTH, src_glass, pts_ball_t)
		var xi := pa
		_spill(Vector3(xi, YG, -Plan.FP_B[2]), Vector3(0, 0, -SLAB_BACK), Vector3(0, 60.0, 0), 1, 24, Vector3(-sx, 0, 0), src_glass, pts_ball_t)


## The lit glass of an arch (cx, half width a, spring ys, floor yf) on the plane d: a warm
## gradient, brightest at the bottom centre; a few thin bars: frame, two verticals, transoms, a
## fan of rays in the head; the doors as a low dark band with door mullions at its foot.
func _glass(cx: float, a: float, ys: float, yf: float, d: float, gh: float, big: bool) -> void:
	var outline := _arch_line(cx, a, ys, yf, true)
	var base := Vector2(cx, yf)
	# the gradient's scale height: the glow is hottest at the doors and falls to deep amber over
	# GLOW_H (big) metres, whatever the pane's height (the head of a tall pane stays dim)
	var hs := minf(gh, GLOW_H if big else GLOW_H_SMALL)
	var col := func(q: Vector3, _n: Vector3) -> Color:
		var u := Vector2((q.x - cx) / (a * 1.6), (q.y - yf) / hs).length()
		if u < 0.3:
			return GLASS_HOT.lerp(GLASS_MID, u / 0.3)
		if u < 0.68:
			return GLASS_MID.lerp(GLASS_LOW, (u - 0.3) / 0.38)
		if u < 1.0:
			return GLASS_LOW.lerp(GLASS_TOP, (u - 0.68) / 0.32)
		return GLASS_TOP.lerp(GLASS_DIM, clampf((u - 1.0) / 0.5, 0.0, 1.0))
	b.fog = LIGHT_FOG
	var z := -d + GLASS_O
	var rr := [0.0, 0.06, 0.14, 0.24, 0.36, 0.5, 0.66, 0.82, 1.0]
	for j in outline.size() - 1:
		var p0: Vector2 = outline[j]
		var p1: Vector2 = outline[j + 1]
		for r in rr.size() - 1:
			var u0: float = rr[r]
			var u1: float = rr[r + 1]
			var q00 := base.lerp(p0, u0)
			var q01 := base.lerp(p1, u0)
			var q10 := base.lerp(p0, u1)
			var q11 := base.lerp(p1, u1)
			if r == 0:
				b.tri(Vector3(q00.x, q00.y, z), Vector3(q10.x, q10.y, z), Vector3(q11.x, q11.y, z), col, Kit.N_SOUTH)
			else:
				b.quad(Vector3(q00.x, q00.y, z), Vector3(q10.x, q10.y, z), Vector3(q11.x, q11.y, z), Vector3(q01.x, q01.y, z), col, Kit.N_SOUTH)
	b.fog = 1.0
	var zm := -d + MULL_O
	var w := MULL_W if big else MULL_W * 0.7
	for j in outline.size() - 1:
		_strip(outline[j], outline[j + 1], w * 1.5, zm, MULLION)
	var door_h := 5.0 if big else 3.2
	var band_h := 1.2 if big else 0.6
	# the doors: a low dark band (the door head) and door mullions under it
	_strip(Vector2(cx - a, yf + door_h + band_h * 0.5), Vector2(cx + a, yf + door_h + band_h * 0.5), band_h, zm, DOOR_BAND)
	var nd := 4 if big else 2
	for i in nd + 1:
		var x := cx - a + 2.0 * a * float(i) / float(nd)
		_strip(Vector2(x, yf), Vector2(x, yf + door_h), w * 1.4, zm, DOOR_BAND)
	# verticals and transoms up the shaft
	var yt0 := yf + door_h + band_h
	var verts: Array = [-a / 3.0, a / 3.0] if big else [0.0]
	for sv in verts:
		_strip(Vector2(cx + float(sv), yt0), Vector2(cx + float(sv), ys), w, zm, MULLION)
	var trans: Array = [0.36, 0.64] if big else [0.5]
	for tk in trans:
		var yy := lerpf(yt0, ys, float(tk))
		_strip(Vector2(cx - a, yy), Vector2(cx + a, yy), w, zm, MULLION)
	_strip(Vector2(cx - a, ys), Vector2(cx + a, ys), w, zm, MULLION)
	# the fan in the head: rays from the spring centre and one arc
	var nr := 8 if big else 4
	for i in range(1, nr):
		var th := PI * float(i) / float(nr)
		var dir := Vector2(cos(th), sin(th))
		_strip(Vector2(cx, ys) + dir * a * 0.22, Vector2(cx, ys) + dir * a, w, zm, MULLION)
	var prev := Vector2.ZERO
	for i in 17:
		var th := PI * float(i) / 16.0
		var q := Vector2(cx, ys) + Vector2(cos(th), sin(th)) * a * 0.22
		if i > 0:
			_strip(prev, q, w, zm, MULLION)
		prev = q


## A flat bar from p to q (x, y) of width wd on the plane z, facing south.
func _strip(p: Vector2, q: Vector2, wd: float, z: float, col) -> void:
	var dv := q - p
	if dv.length() < 0.001:
		return
	var nrm := Vector2(-dv.y, dv.x).normalized() * wd * 0.5
	var ext := dv.normalized() * wd * 0.5
	var a0 := p - ext + nrm
	var a1 := q + ext + nrm
	var a2 := q + ext - nrm
	var a3 := p - ext - nrm
	b.quad(_P(Vector3(a0.x, a0.y, z)), _P(Vector3(a1.x, a1.y, z)), _P(Vector3(a2.x, a2.y, z)), _P(Vector3(a3.x, a3.y, z)), col, _P(Kit.N_SOUTH))


## Additive spill grid on a flat face: origin + u [0..1] + v [0..1], nu x nv cells, lift m in
## front of the face (normal n); each vertex carries the warm k of the sources there (the same
## light model as the vertex colours, tower/paint.gd spill()).
func _spill(origin: Vector3, u: Vector3, v: Vector3, nu: int, nv: int, n: Vector3, areas: Array, pts: Array, lift := 0.05, gain := 1.0) -> void:
	var o := origin + n * lift
	var cu0 := Color(1.0, 0.0, 1.0, LIGHT_FOG)
	var hue := Light.WARM
	var grid: Array = []
	var any := false
	for j in nv + 1:
		var row: Array = []
		for i in nu + 1:
			var p := o + u * (float(i) / float(nu)) + v * (float(j) / float(nv))
			var k := _k(p - n * lift, n, areas, pts) * gain
			var c := Color(0, 0, 0, 0)
			if k > 1e-3:
				c = Color(hue.r, hue.g, hue.b, clampf(k, 0.0, 1.0))
				any = true
			row.append([p, c])
		grid.append(row)
	if not any:
		return
	for j in nv:
		for i in nu:
			var q00: Array = grid[j][i]
			var q10: Array = grid[j][i + 1]
			var q11: Array = grid[j + 1][i + 1]
			var q01: Array = grid[j + 1][i]
			if (q00[1] as Color).a + (q10[1] as Color).a + (q11[1] as Color).a + (q01[1] as Color).a < 1e-3:
				continue
			for t in [[q00, q10, q11], [q00, q11, q01]]:
				for vv in t:
					b.glowbuf.add_vertex(vv[0], n, vv[1], Vector2.ZERO, Vector2.ZERO, cu0)


# =====================================================================================
# the north sign
# =====================================================================================

func _sign() -> void:
	var dn: float = Plan.FP_B[3]
	var hw := 6.0
	var pier := Callable(self, "pier_sh")
	_fb(0, -hw, hw, dn - REC - 0.2, dn, YG, ATTIC_Y, pier, false)
	_fedges(0, -hw, hw, dn, YG, ATTIC_Y)
	var h := 9.5
	var gap := 1.8
	var top := ATTIC_Y - 6.0
	var col_h := float(Plan.NAME.length()) * h + float(Plan.NAME.length() - 1) * gap
	b.fog = LIGHT_FOG
	Letters.emit_column(b, Plan.NAME, Vector3(0.0, top, -dn), Kit.N_NORTH, h, Plan.LIT_HOT, {"gap": gap, "depth": 0.3, "side": Plan.LIT})
	for i in Plan.NAME.length():
		var yc := top - h * 0.5 - float(i) * (h + gap)
		b.glow(Vector3(0.0, yc, -(dn + 0.7)), 7.0, Plan.LIT, 0.22, 2.2, LIGHT_FOG)
	b.fog = 1.0
	var src = Paint.segment(Vector3(0.0, top - 2.0, -(dn + 1.2)), Vector3(0.0, top - col_h + 2.0, -(dn + 1.2)), 11.0, 1.0, Plan.LIT)
	src.d0 = 3.5
	var y0 := top - col_h - 12.0
	_spill(Vector3(-hw, y0, -dn), Vector3(2.0 * hw, 0, 0), Vector3(0, YU - 1.0 - y0, 0), 8, 50, Kit.N_NORTH, [], [src])
	# the flutes either side of the blade
	var of := dn - REC + FLUTE_OUT
	for sx in [-1.0, 1.0]:
		var xa: float = sx * (hw + BAY_MARGIN)
		var xb: float = sx * (hw + 7.0)
		_spill(Vector3(minf(xa, xb), y0, -of), Vector3(absf(xb - xa), 0, 0), Vector3(0, ATTIC_Y - FLUTE_TOP - y0, 0), 5, 40, Kit.N_NORTH, [], [src])


# =====================================================================================
# block C and the loggia
# =====================================================================================

func _block_c() -> void:
	var f: Array = Plan.FP_C
	var x1: float = f[1]
	var ds: float = f[2]
	var dn: float = f[3]
	var xc := x1 - REC_C
	var dl: float = Plan.LOGGIA_D
	var wall := Callable(self, "wall_sh")
	var pier := Callable(self, "pier_sh")
	Solid.box(b, -xc, xc, YU, HEAD_C_Y, dl, dn - REC_C, wall, false, false)
	Solid.tier(b, [HEAD_C_Y, YL, f], wall, Callable(self, "edge_sh"))
	var ye := YL - 12.0         # edge strips stop short of the gargoyle zone (ledge_y() - 11)
	for sx in [-1.0, 1.0]:
		var xa: float = sx * (x1 - CORNER_W)
		var xb: float = sx * x1
		var fx := 2 if sx > 0.0 else 3
		Solid.box(b, minf(xa, xb), maxf(xa, xb), YU, HEAD_C_Y, ds, ds + CORNER_W, pier, false, false)
		Solid.box(b, minf(xa, xb), maxf(xa, xb), YU, HEAD_C_Y, dn - CORNER_W, dn, pier, false, false)
		_fedges(1, minf(-xa, -xb), maxf(-xa, -xb), -ds, YU, ye)
		_fedges(0, minf(xa, xb), maxf(xa, xb), dn, YU, ye)
		if fx == 2:
			_fedges(2, -ds - CORNER_W, -ds, x1, YU, ye)
			_fedges(2, -dn, -dn + CORNER_W, x1, YU, ye)
		else:
			_fedges(3, ds, ds + CORNER_W, x1, YU, ye)
			_fedges(3, dn - CORNER_W, dn, x1, YU, ye)
		# the south bays beside the loggia frame
		var fa: float = sx * L_FRAME_HW
		var fb: float = sx * xc
		Solid.box(b, minf(fa, fb), maxf(fa, fb), YU, HEAD_C_Y, dl - L_BAY_D, dl, wall, false, false)
	# east / west: two plain piers; north: two plain piers
	var d0 := ds + CORNER_W
	var d1 := dn - CORNER_W
	var bw := (d1 - d0 - 2.0 * PIER_W_C) / 3.0
	for i in 2:
		var pa := d0 + bw + float(i) * (bw + PIER_W_C)
		for face in [2, 3]:
			var ta := -(pa + PIER_W_C) if face == 2 else pa
			_fb(face, ta, ta + PIER_W_C, xc - 0.2, x1, YU, HEAD_C_Y, pier, false)
			_fedges(face, ta, ta + PIER_W_C, x1, YU, ye)
	var nbw := (2.0 * (x1 - CORNER_W) - 2.0 * PIER_W_C) / 3.0
	for i in 2:
		var ta := -(x1 - CORNER_W) + nbw + float(i) * (nbw + PIER_W_C)
		_fb(0, ta, ta + PIER_W_C, dn - REC_C - 0.2, dn, YU, HEAD_C_Y, pier, false)
		_fedges(0, ta, ta + PIER_W_C, dn, YU, ye)


func _loggia() -> void:
	var df: float = Plan.FP_C[2]
	var dl: float = Plan.LOGGIA_D
	var pitch: float = Plan.LOGGIA_PITCH
	var lw: float = Plan.LOGGIA_GLASS[0]
	var lh: float = Plan.LOGGIA_GLASS[1]
	# the shared frame: a slab with three arch openings and a stepped crest
	var poly := PackedVector2Array([Vector2(-L_FRAME_HW, YU)])
	for i in 3:
		var xc := (float(i) - 1.0) * pitch
		var a0: float = L_RINGS[0][0]
		poly.append_array(_arch_line(xc, a0, YU + float(L_RINGS[0][1]) - a0, YU, true))
	poly.append(Vector2(L_FRAME_HW, YU))
	var n_st := L_FRAME_STEPS.size()
	for k in n_st:
		var s: Array = L_FRAME_STEPS[k]
		poly.append(Vector2(float(s[0]), YU + float(s[1])))
		if k < n_st - 1:
			poly.append(Vector2(float(L_FRAME_STEPS[k + 1][0]), YU + float(s[1])))
	for k in range(n_st - 1, -1, -1):
		var s: Array = L_FRAME_STEPS[k]
		if k < n_st - 1:
			poly.append(Vector2(-float(L_FRAME_STEPS[k + 1][0]), YU + float(s[1])))
		poly.append(Vector2(-float(s[0]), YU + float(s[1])))
	var intr := _lsh(Plan.DEEP, src_log, pts_log)
	var outer := _sh(Plan.PIER)
	var top_y := YU + float(L_FRAME_STEPS[n_st - 1][1])
	var crest_y := YU + float(L_FRAME_STEPS[0][1]) - 0.01
	var frame_side := func(n2: Vector2, m: Vector2):
		if n2.y < -0.7 and absf(m.y - YU) < 0.01:
			return null
		if n2.y > 0.7 and absf(m.y - top_y) < 0.01 and top_y > HEAD_C_Y - 0.01:
			return null
		if absf(m.x) > L_FRAME_HW - 0.01 or m.y > crest_y:
			return outer
		return intr
	_sprism(poly, df, dl, _lsh(Plan.WALL, src_log, pts_log), frame_side)
	for i in 3:
		var xc := (float(i) - 1.0) * pitch
		var rings: Array = []
		for r in L_RINGS:
			rings.append([float(r[0]), YU + float(r[1]) - float(r[0])])
		rings.append([lw, YU + lh - lw])
		var step := (dl - df - 1.6) / float(L_RINGS.size())
		_rings(xc, rings, YU, df, step, dl, src_log, pts_log)
		_glass(xc, lw, YU + lh - lw, YU, dl, lh, false)
	_medallion()


# =====================================================================================
# terraces: parapet, lamps, the light on the floor
# =====================================================================================

func _terrace(place: String) -> void:
	var t: Dictionary = {}
	for tt in Plan.terraces():
		if tt["name"] == place:
			t = tt
	var f: Array = t["outer"]
	var y: float = t["y"]
	var lamps: Array = (lamps_g + torch_g) if place == "grand" else (lamps_u + torch_u)
	var areas: Array = src_glass if place == "grand" else src_log
	_parapet(f, y, lamps, float(Plan.FP_B[2]) if place == "grand" else INF)
	for q: Vector2 in Plan.terrace_lamps(place):
		_lamp(Vector3(q.x, y, -q.y), lamps)
	# the floor's light: the south strip (glass and lamps), the arch openings (glass)
	var inner: Array = t["inner"]
	var tp := Plan.PARAPET_T
	var x0: float = float(f[0]) + tp
	var x1: float = float(f[1]) - tp
	var d0: float = float(f[2]) + tp
	var d1: float = inner[2]
	var nu := int(ceil((x1 - x0) / 1.2))
	var nv := int(ceil((d1 - d0) / 1.2))
	_spill(Vector3(x0, y, -d0), Vector3(x1 - x0, 0, 0), Vector3(0, 0, -(d1 - d0)), nu, nv, Vector3.UP, [], lamps, 0.04)
	if place == "grand":
		var a: float = Plan.BALLROOM_GLASS[0]
		_floor_fan(0.0, a, Plan.BALLROOM_D, y, 6.0, [-a * 0.5, 0.0, a * 0.5], d0, x1, areas)
	else:
		for i in 3:
			var xc := (float(i) - 1.0) * Plan.LOGGIA_PITCH
			_floor_fan(xc, Plan.LOGGIA_GLASS[0], Plan.LOGGIA_D, y, 3.0, [xc], d0, x1, areas)


## The light of a glass on the floor in front of it: a fan of lit wedges from a virtual point
## D behind the pane (cx, d_glass + D) through the pane (half width a); the door mullions (x at
## the glass plane) throw dark bands. Every vertex carries the k of the glass sources there.
## From the glass plane south to d_end; nothing beyond |x| = x_lim.
func _floor_fan(cx: float, a: float, d_glass: float, y: float, D: float, mullions: Array, d_end: float, x_lim: float, areas: Array) -> void:
	var cu0 := Color(1.0, 0.0, 1.0, LIGHT_FOG)
	var hue := Light.WARM
	var sh := 0.35                 # half width of a mullion's shadow at the glass plane
	var spans: Array = []          # [x0, x1, gain] at the glass plane (relative to cx)
	var bounds: Array = [-a]
	for m in mullions:
		bounds.append(float(m) - cx)
	bounds.append(a)
	for i in bounds.size() - 1:
		var lo: float = float(bounds[i]) + (sh if i > 0 else 0.0)
		var hi: float = float(bounds[i + 1]) - (sh if i < bounds.size() - 2 else 0.0)
		spans.append([lo, hi, 1.0])
		if i < bounds.size() - 2:
			spans.append([hi, hi + 2.0 * sh, WEDGE_DARK])
	var stations: Array = [0.05, 0.6, 1.5, 3.0, 5.0, 8.0, 12.0, 17.0, 23.0, 30.0, 38.0, 47.0]
	for sp in spans:
		var xa: float = sp[0]
		var xb: float = sp[1]
		var gain: float = sp[2]
		var nx := maxi(1, int(ceil((xb - xa) / 0.7)))
		for i in nx:
			var g0 := lerpf(xa, xb, float(i) / float(nx))
			var g1 := lerpf(xa, xb, float(i + 1) / float(nx))
			for j in stations.size() - 1:
				var s0: float = stations[j]
				var s1: float = stations[j + 1]
				var e0 := d_glass - s0
				var e1 := d_glass - s1
				if e0 <= d_end:
					break
				e1 = maxf(e1, d_end)
				var q: Array = []
				var ok := true
				for c in [[g0, e0], [g1, e0], [g1, e1], [g0, e1]]:
					var x: float = cx + float(c[0]) * (D + d_glass - float(c[1])) / D
					if absf(x) > x_lim:
						ok = false
					var p := Vector3(x, yy_of(y), -float(c[1]))
					var k := Light.k_at(areas, Vector3(x, y, -float(c[1])), Vector3.UP) * gain
					q.append([p, Color(hue.r, hue.g, hue.b, clampf(k, 0.0, 1.0))])
				if not ok:
					continue
				for t in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
					for vv in t:
						b.glowbuf.add_vertex(vv[0], Vector3.UP, vv[1], Vector2.ZERO, Vector2.ZERO, cu0)


static func yy_of(y: float) -> float:
	return y + 0.035


## A solid parapet along the whole rectangle f at floor y: a wall PARAPET_T thick with a thin
## lighter cap strip, corners joined; the lamps' light on its inner face and cap.
func _parapet(f: Array, y: float, lamps: Array, d_end := INF) -> void:
	var tp := Plan.PARAPET_T
	var h := Plan.PARAPET_H
	var ch := 0.16
	var co := 0.05
	var x0: float = f[0]
	var x1: float = f[1]
	var d0: float = f[2]
	var d1: float = f[3]
	var wall := Callable(self, "wall_sh")
	var cap := Callable(self, "cap_sh")
	var yb := y + h - ch
	# with d_end (the grand terrace) the side runs stop at the gable walls of the tilted roofs
	# and there is no north run
	var north := d_end > d1
	var de := (d1 - tp) if north else d_end
	var dc := (d1 - tp - co) if north else d_end
	# body: south (and north) full width, east and west between them
	Solid.box(b, x0, x1, y, yb, d0, d0 + tp, wall, false, false)
	if north:
		Solid.box(b, x0, x1, y, yb, d1 - tp, d1, wall, false, false)
	Solid.box(b, x1 - tp, x1, y, yb, d0 + tp, de, wall, false, false)
	Solid.box(b, x0, x0 + tp, y, yb, d0 + tp, de, wall, false, false)
	# the cap: a thin strip a little proud on both sides
	Solid.box(b, x0 - co, x1 + co, yb, y + h, d0 - co, d0 + tp + co, cap, true, true)
	if north:
		Solid.box(b, x0 - co, x1 + co, yb, y + h, d1 - tp - co, d1 + co, cap, true, true)
	Solid.box(b, x1 - tp - co, x1 + co, yb, y + h, d0 + tp + co, dc, cap, true, true)
	Solid.box(b, x0 - co, x0 + tp + co, yb, y + h, d0 + tp + co, dc, cap, true, true)
	# the lamps' light on the south run's inner face and its cap
	var nu := int(ceil((x1 - x0) / 1.0))
	_spill(Vector3(x0 + tp, y, -(d0 + tp)), Vector3(x1 - x0 - 2.0 * tp, 0, 0), Vector3(0, h - ch, 0), nu, 2, Kit.N_NORTH, [], lamps, 0.03)
	_spill(Vector3(x0, y + h, -(d0 - co)), Vector3(x1 - x0, 0, 0), Vector3(0, 0, -(tp + 2.0 * co)), nu, 1, Vector3.UP, [], lamps, 0.03)


func cap_sh(p: Vector3, n: Vector3) -> Color:
	return Solid.edge_col(p, n)


## A lamp pylon standing at p (floor): stepped pieces (LAMP), the head lit (glass on four sides
## with a few bars, a crossed halo); its own light on its pieces.
func _lamp(p: Vector3, lamps: Array) -> void:
	var y := p.y
	var sh := Callable(self, "lamp_sh").bind(lamps)
	for i in LAMP.size():
		var pc: Array = LAMP[i]
		var hx: float = pc[0]
		var hd: float = pc[1]
		var h: float = pc[2]
		if i == LAMP_HEAD:
			_lamp_head(Vector3(p.x, y, p.z), hx, h)
		else:
			Solid.box(b, p.x - hx, p.x + hx, y, y + h, -p.z - hd, -p.z + hd, sh, true, i > 0)
		y += h


## The pylons are dark bronze-black (silhouettes against the lit floor), warm where the head lights them.
func lamp_sh(p: Vector3, n: Vector3, lamps: Array) -> Color:
	return Light.add(LAMP_BODY if absf(n.y) <= 0.5 else Plan.DEEP, _k(p, n, [], lamps) * 0.5)


func _lamp_head(c: Vector3, hw: float, h: float) -> void:
	var d := -c.z
	for face in 4:
		var n := _n3(face)
		var o := (d if face == 0 else (-d if face == 1 else (c.x if face == 2 else -c.x))) + hw
		var tc := (c.x if face == 0 else (-c.x if face == 1 else (-d if face == 2 else d)))
		var bl := _w3(face, tc - hw, o, c.y)
		var br := _w3(face, tc + hw, o, c.y)
		var up := Vector3(0, h, 0)
		b.view_origin = bl + n * 1000.0
		b.window(bl, br, br + up, bl + up, {"color": Plan.LIT_HOT, "cols": 2, "rows": 1, "bar": 0.05,
			"intensity": 1.0, "bottom_boost": 0.3, "top_dim": 0.15, "mullion": 0.2, "fog": LIGHT_FOG})
	var hc := c + Vector3(0, h * 0.5, 0)
	_halo(hc, 3.4, LAMP_COL, 0.45)


## A tight additive halo in two crossed planes (seen from the front and from the side).
func _halo(pos: Vector3, radius: float, col: Color, inten: float) -> void:
	b.glow(pos, radius, col, inten, 2.2, LIGHT_FOG, 1.0, 1.0)
	var cc := col
	cc.a = 1.0
	var cu0 := Color(inten, 1.0, 2.2, LIGHT_FOG)
	var right := Vector3(0, 0, radius)
	var up := Vector3(0, radius, 0)
	var qa := pos - right - up
	var qb := pos + right - up
	var qc := pos + right + up
	var qd := pos - right + up
	var n := Vector3(1, 0, 0)
	for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		b.glowbuf.add_vertex(t[0], n, cc, t[3], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[1], n, cc, t[4], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[2], n, cc, t[5], Vector2.ZERO, cu0)


# =====================================================================================
# the opulence pass: gilding by light, torcheres, the attic frieze, the medallion
# =====================================================================================

## The crown wash of the sunburst: 1 at the rays' inner ends, fading out along them.
func _crown_wash(p: Vector3) -> float:
	var c := Vector2(0.0, float(YS[0]))
	var dist := Vector2(p.x, p.y).distance_to(c)
	if p.y < float(YS[0]) - 1.0:
		return 0.0
	var r0 := float(A[0]) + BAND_W
	return 1.0 - smoothstep(r0, r0 + RAY_WASH_LEN, dist)


## The sunburst's rays: stone, washed warm from the arch's crown.
func ray_sh(p: Vector3, n: Vector3) -> Color:
	var f := 1.0 if n.z > 0.5 else 0.55
	return Light.add(Plan.stone_col(Plan.PIER, p, n), RAY_WASH * f * _crown_wash(p))


## The arch wall: stone, the glass' and torcheres' light, a softer crown wash between the rays.
func slab_sh(p: Vector3, n: Vector3) -> Color:
	var k := _k(p, n, src_glass, pts_ball_t)
	if n.z > 0.5:
		k += SLAB_WASH * _crown_wash(p)
	return Light.add(Plan.stone_col(Plan.WALL, p, n), k)


## A thin lit "brass" line along a polyline (x, y) on the south-facing plane z, with a soft warm
## falloff on the stone either side.
func _brass(line: PackedVector2Array, z: float, w: float, glow_w: float) -> void:
	var pts := _refine_open(line)
	b.fog = LIGHT_FOG
	for j in pts.size() - 1:
		_strip(pts[j], pts[j + 1], w, z, BRASS)
	b.fog = 1.0
	var warm := Color(BRASS.r, BRASS.g, BRASS.b, 0.2)
	var clear := Color(BRASS.r, BRASS.g, BRASS.b, 0.0)
	var zo := z - 0.01
	for j in pts.size() - 1:
		var p0: Vector2 = pts[j]
		var p1: Vector2 = pts[j + 1]
		var dv := p1 - p0
		if dv.length() < 1e-4:
			continue
		var nr := Vector2(-dv.y, dv.x).normalized()
		for s in [-1.0, 1.0]:
			var i0: Vector2 = p0 + nr * (w * 0.5) * s
			var i1: Vector2 = p1 + nr * (w * 0.5) * s
			var o0: Vector2 = p0 + nr * (w * 0.5 + glow_w) * s
			var o1: Vector2 = p1 + nr * (w * 0.5 + glow_w) * s
			b.view_origin = Vector3(p0.x, p0.y, zo + 1000.0)
			b.overlay_poly(PackedVector3Array([Vector3(i0.x, i0.y, zo), Vector3(i1.x, i1.y, zo), Vector3(o1.x, o1.y, zo), Vector3(o0.x, o0.y, zo)]), [warm, warm, clear, clear], 1.0, 0.0)


## The ballroom's gilding: a lit line round the archivolt band and up each flanking pier's inner
## edge from the floor to the springing.
func _ballroom_gilding() -> void:
	var dw: float = float(Plan.FP_B[2]) + SLAB_BACK
	var a0: float = A[0]
	var ys0: float = YS[0]
	_brass(_arch_line(0.0, a0 + BAND_W * 0.5, ys0, YG + 0.3, true), -(dw - BAND_O) + 0.03, BRASS_W, 0.5)
	var zp := -float(Plan.FP_B[2]) + EDGE_O + 0.03
	for sx in [-1.0, 1.0]:
		var x: float = sx * (float(FLANK[0]) + EDGE_W + 0.35)
		_brass(PackedVector2Array([Vector2(x, YG + 0.3), Vector2(x, ys0)]), zp, BRASS_W, 0.6)


## Torcheres: the grand pair at the flanking piers, the upper pair at the loggia wall's ends.
func _torches() -> void:
	for i in Plan.GRAND_FURNITURE.size():
		_torch(_furn_centre(Plan.GRAND_FURNITURE[i]), YG, 1.0, [torch_g[i]] + pts_ball)
	for i in Plan.UPPER_FURNITURE.size():
		_torch(_furn_centre(Plan.UPPER_FURNITURE[i]), YU, TORCH_UPPER, [torch_u[i]] + pts_log)


## One torchere at (x, d) c on floor y, scale s: a stepped plinth, a tall shaft fluted with
## lighter strips, a collar, a stepped bowl and a lit fan over it (two crossed planes), a halo;
## dark bronze where its own light does not fall.
func _torch(c: Vector2, y: float, s: float, srcs: Array) -> void:
	var sh := Callable(self, "lamp_sh").bind(srcs)
	var fl := Callable(self, "_lit_flat").bind(LAMP_BODY.lerp(Plan.EDGE, 0.28), [], srcs)
	var z := -c.y
	var yy := y
	for i in TORCH.size():
		var pc: Array = TORCH[i]
		var hx: float = float(pc[0]) * s
		var hd: float = float(pc[1]) * s
		var h: float = float(pc[2]) * s
		Solid.box(b, c.x - hx, c.x + hx, yy, yy + h, c.y - hd, c.y + hd, sh, true, i > 0)
		if i == TORCH_SHAFT:
			# fluting by light: three thin lighter strips on the front, two on each side
			for tx in [-0.55, 0.0, 0.55]:
				var x0: float = c.x + (tx - 0.07) * s
				var x1: float = c.x + (tx + 0.07) * s
				var zf := z + hd + 0.02
				b.quad(Vector3(x0, yy, zf), Vector3(x1, yy, zf), Vector3(x1, yy + h, zf), Vector3(x0, yy + h, zf), fl, Kit.N_SOUTH)
			for sx in [-1.0, 1.0]:
				var xf: float = c.x + sx * (hx + 0.02)
				for td in [-0.35, 0.35]:
					var za: float = z + (td - 0.07) * s
					var zb: float = z + (td + 0.07) * s
					b.quad(Vector3(xf, yy, za), Vector3(xf, yy, zb), Vector3(xf, yy + h, zb), Vector3(xf, yy + h, za), fl, Vector3(sx, 0, 0))
		yy += h
	var fc := Vector3(c.x, yy + 0.05, z)
	var r := TORCH_FAN_R * s
	b.fog = LIGHT_FOG
	for u in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		var nn: Vector3 = u.cross(Vector3.UP).normalized()
		for k in 7:
			var a0 := deg_to_rad(12.0 + float(k) * 22.3)
			var a1 := a0 + deg_to_rad(16.0)
			var col := func(q: Vector3, _n: Vector3) -> Color:
				var t := clampf(q.distance_to(fc) / r, 0.0, 1.0)
				return Plan.LIT_HOT.lerp(Plan.LIT, smoothstep(0.1, 0.6, t)).lerp(Color("#9a5a2a"), smoothstep(0.6, 1.0, t))
			var p0: Vector3 = fc + (u * cos(a0) + Vector3.UP * sin(a0)) * r * 0.18
			var p1: Vector3 = fc + (u * cos(a1) + Vector3.UP * sin(a1)) * r * 0.18
			var q0: Vector3 = fc + (u * cos(a0) + Vector3.UP * sin(a0)) * r
			var q1: Vector3 = fc + (u * cos(a1) + Vector3.UP * sin(a1)) * r
			var qm: Vector3 = fc + (u * cos((a0 + a1) * 0.5) + Vector3.UP * sin((a0 + a1) * 0.5)) * r * 1.04
			for sg in [1.0, -1.0]:
				var o: Vector3 = nn * 0.02 * sg
				b.quad(p0 + o, q0 + o, qm + o, p1 + o, col, nn * sg)
				b.tri(p1 + o, qm + o, q1 + o, col, nn * sg)
			# the rim: closes the blade, so no view along its plane looks between the two leaves
			var cm: Vector3 = (p0 + p1 + q0 + q1 + qm) / 5.0
			var rim := [p0, q0, qm, q1, p1]
			for e in rim.size():
				var ea: Vector3 = rim[e]
				var eb: Vector3 = rim[(e + 1) % rim.size()]
				var en: Vector3 = (eb - ea).cross(nn).normalized()
				if en.dot((ea + eb) * 0.5 - cm) < 0.0:
					en = -en
				var oo: Vector3 = nn * 0.02
				b.quad(ea - oo, eb - oo, eb + oo, ea + oo, col, en)
	b.fog = 1.0
	_halo(fc + Vector3(0, r * 0.45, 0), r * 1.6, LAMP_COL, 0.42)


## Plate in a face frame: a polygon (t, y) extruded from o0 (on the wall) out to o1; sides and
## front, no back.
func _fplate(face: int, poly: PackedVector2Array, o0: float, o1: float, sh) -> void:
	var n := poly.size()
	var area := 0.0
	for i in n:
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		area += p0.x * p1.y - p1.x * p0.y
	var t3 := _t3(face)
	var front := PackedVector3Array()
	for i in n:
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		front.append(_w3(face, p0.x, o1, p0.y))
		var dv := p1 - p0
		if dv.length_squared() < 1e-8:
			continue
		var n2 := Vector2(dv.y, -dv.x).normalized() if area > 0.0 else Vector2(-dv.y, dv.x).normalized()
		var nw := (t3 * n2.x + Vector3.UP * n2.y).normalized()
		b.quad(_w3(face, p0.x, o0, p0.y), _w3(face, p1.x, o0, p1.y), _w3(face, p1.x, o1, p1.y), _w3(face, p0.x, o1, p0.y), sh, nw)
	b.poly(front, sh, _n3(face))


static func _rect(t0: float, t1: float, y0: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(t0, y0), Vector2(t1, y0), Vector2(t1, y1), Vector2(t0, y1)])


## Washed relief on B's south attic: stone plus the concealed wash under it.
func frieze_lit_sh(p: Vector3, n: Vector3) -> Color:
	return Light.add(Plan.stone_col(Plan.PIER, p, n), _k(p, n, [], wash_attic))


## The attic frieze of block B on all four faces, in the base frieze's language: two fillets,
## nested chevrons, a stepped key at each end, on the south a sunburst over the axis (washed
## warm from a concealed light at its foot). The other faces stay unlit relief.
func _frieze() -> void:
	var f: Array = Plan.FP_B
	var x1: float = f[1]
	var ds: float = f[2]
	var dn: float = f[3]
	var faces := [[1, -x1, x1, -ds], [0, -x1, x1, dn], [2, -dn, -ds, x1], [3, ds, dn, x1]]
	var y0 := ATTIC_Y + float(FRIEZE[0])
	var y1 := ATTIC_Y + float(FRIEZE[1])
	for fc in faces:
		var face: int = fc[0]
		var lo: float = float(fc[1]) + 1.5
		var hi: float = float(fc[2]) - 1.5
		var o: float = fc[3]
		var sh = Callable(self, "frieze_lit_sh") if face == 1 else Callable(self, "pier_sh")
		_fplate(face, _rect(lo, hi, y0 - 1.3, y0 - 0.5), o, o + 0.35, sh)
		_fplate(face, _rect(lo, hi, y1 + 0.4, y1 + 1.2), o, o + 0.35, sh)
		# stepped keys at the ends
		for e in [[lo, 1.0], [hi, -1.0]]:
			var t0: float = e[0]
			var sg: float = e[1]
			var steps := [[3.6, 0.0, 0.5], [2.4, 1.6, 0.8], [1.2, 3.2, 1.1]]
			for st in steps:
				var w: float = st[0]
				var ins: float = st[1]
				var ta := t0 + sg * 0.0
				var tb := t0 + sg * w
				_fplate(face, _rect(minf(ta, tb), maxf(ta, tb), y0 + ins * 0.5, y1 - ins * 0.5), o, o + float(st[2]), sh)
		# chevrons, leaving the middle to the sun on the south face
		var c0 := lo + 4.4
		var c1 := hi - 4.4
		var spans: Array = [[c0, c1]]
		if face == 1:
			spans = [[c0, -10.5], [10.5, c1]]
			_sun(o, y0, y1, sh)
		for sp in spans:
			var a: float = sp[0]
			var bb: float = sp[1]
			var nch := int(floor((bb - a) / CHEV_PITCH))
			var m := (bb - a - float(nch) * CHEV_PITCH) * 0.5
			for i in nch:
				var tc := a + m + (float(i) + 0.5) * CHEV_PITCH
				_fplate(face, _chevron(tc, 5.0, y1 - 0.4, y0 + 0.4, 1.4), o, o + 0.55, sh)
				_fplate(face, _chevron(tc, 2.6, y1 - 0.4, y0 + 4.4, 1.1), o, o + 0.85, sh)
	# the concealed wash's light on the south attic wall between the reliefs
	_spill(Vector3(-x1 + 1.0, ATTIC_Y, -ds), Vector3(2.0 * x1 - 2.0, 0, 0), Vector3(0, ATTIC_H, 0), 60, 8, Kit.N_SOUTH, [], wash_attic, 0.04)


## A V of stroke s: arms from (tc -+ h, yt) down to the apex (tc, yb).
static func _chevron(tc: float, h: float, yt: float, yb: float, s: float) -> PackedVector2Array:
	var k := sqrt(1.0 + pow(h / maxf(yt - yb, 0.1), 2.0))
	return PackedVector2Array([Vector2(tc - h, yt), Vector2(tc - h + s, yt), Vector2(tc, yb + s * k * (yt - yb) / h),
		Vector2(tc + h - s, yt), Vector2(tc + h, yt), Vector2(tc, yb)])


## The sunburst over the axis of B's south attic: a half-disc core and nine wedge rays.
func _sun(o: float, y0: float, y1: float, sh) -> void:
	var c := Vector2(0.0, y0 - 0.5)
	var core := PackedVector2Array()
	for i in 17:
		var th := PI * float(i) / 16.0
		core.append(c + Vector2(cos(th), sin(th)) * 2.6)
	_fplate(1, core, o, o + 0.95, sh)
	var r1 := y1 - c.y - 0.2
	for k in 9:
		var th := deg_to_rad(10.0 + 20.0 * float(k))
		var hw := deg_to_rad(5.5)
		var ray := PackedVector2Array([c + Vector2(cos(th - hw * 0.5), sin(th - hw * 0.5)) * 3.3, c + Vector2(cos(th - hw), sin(th - hw)) * r1,
			c + Vector2(cos(th + hw), sin(th + hw)) * r1, c + Vector2(cos(th + hw * 0.5), sin(th + hw * 0.5)) * 3.3])
		_fplate(1, ray, o, o + 0.6, sh)


## Medallion stone: washed warm from the frame's ledge (strongest low).
func medal_sh(p: Vector3, n: Vector3) -> Color:
	return Light.add(Plan.stone_col(Plan.PIER, p, n), _k(p, n, [], wash_medal))


## The owner's emblem over the loggia: a sunburst of rays rising behind a disc with the monogram
## V, on the core of block C between the frame's top and the head band; washed warm from a
## concealed light on the frame's ledge, a thin lit ring round the disc.
func _medallion() -> void:
	var dl: float = Plan.LOGGIA_D
	var cy := YU + float(MEDAL[1])
	var r: float = MEDAL[0]
	var c := Vector2(0.0, cy)
	var ytop := YU + L_FRAME_TOP
	var sh := Callable(self, "medal_sh")
	var side := func(_n2: Vector2, _m: Vector2):
		return sh
	# rays: all round above the frame's top
	var nr := 14
	for k in nr:
		var th := deg_to_rad(-36.0 + 252.0 * float(k) / float(nr - 1))
		var hw := deg_to_rad(4.2)
		var ra: float = MEDAL_RAYS[0]
		var rb: float = MEDAL_RAYS[1]
		var ray := PackedVector2Array([c + Vector2(cos(th - hw * 0.6), sin(th - hw * 0.6)) * ra, c + Vector2(cos(th - hw), sin(th - hw)) * rb,
			c + Vector2(cos(th + hw), sin(th + hw)) * rb, c + Vector2(cos(th + hw * 0.6), sin(th + hw * 0.6)) * ra])
		var low := INF
		for q in ray:
			low = minf(low, q.y)
		if low < ytop + 0.3:
			continue
		_sprism(ray, dl - 1.4, dl, sh, side)
	# the disc
	var disc := PackedVector2Array()
	for i in 48:
		var th := TAU * float(i) / 48.0
		disc.append(c + Vector2(cos(th), sin(th)) * r)
	_sprism(disc, dl - 2.4, dl, sh, side)
	# the lit ring and the monogram
	var ring := PackedVector2Array()
	for i in 65:
		var th := TAU * float(i) / 64.0
		ring.append(c + Vector2(cos(th), sin(th)) * (r - 0.7))
	_brass(ring, -(dl - 2.4) + 0.03, BRASS_W * 0.8, 0.6)
	var lh := 12.0
	Letters.emit(b, "V", Vector3(0.0, cy - lh * 0.5, -(dl - 2.4)), Kit.N_SOUTH, lh, sh, {"depth": 0.45, "wide": 0.95})


# =====================================================================================
# the sides pass: one composition per side face (a blind arch niche with relief), balconies
# =====================================================================================

const NICHE_DARK := 0.6       ## the niche back: a recessed stone tone between WALL and DEEP, not a void
const BALC_TH := 0.45          ## balcony parapet thickness
const BALC_H := 1.25           ## balcony parapet height
const BALC_SLAB := 1.2         ## balcony floor slab thickness
const DOOR := [1.3, 11.0]      ## a balcony door slot: half width, height

## Build _sprism / _arris / _strip on face f: their (x, y, d) is read as (-t, y, -o) of the face.
func _set_face(f: int) -> void:
	_face = f
	_ft = _t3(f)
	_fn = _n3(f)


func _P(v: Vector3) -> Vector3:
	if _face == 1:
		return v
	return _ft * (-v.x) + _fn * v.z + Vector3(0.0, v.y, 0.0)


func _sides() -> void:
	var yb := Plan.layer_y(Plan.BALCONY_LAYER)
	var fb: Array = Plan.FP_B
	var xb: float = fb[1]
	# block B east and west: the middle bay (d 6.3 .. 23.7), a balcony on L5
	var dmid := (float(fb[2]) + CORNER_W + float(fb[3]) - CORNER_W) * 0.5
	var hb := ((float(fb[3]) - float(fb[2]) - 2.0 * CORNER_W - 2.0 * PIER_W) / 3.0) * 0.5
	for face in [2, 3]:
		var tc := -dmid if face == 2 else dmid
		_niche(face, tc, hb, xb - REC, xb, YG + Plan.SIDE_ROOF_RISE, ATTIC_Y, yb, 6.4, yb + 58.0, 1.4, {"hw": 9.0, "out": 5.0, "hw2": 5.0, "out2": 7.0}, [], true)
	# block B north: a pair of plain niches in the outer bays, flanking the blade
	var dn: float = fb[3]
	for tc in [-28.25, 28.25]:
		_niche(0, tc, 5.75, dn - REC, dn, YG + Plan.SIDE_ROOF_RISE, ATTIC_Y, yb, 4.0, yb + 56.0, 1.1, {}, [], false)
	# block C: east, west, north, one smaller blind arch with its fan each
	var fc: Array = Plan.FP_C
	var xcc: float = fc[1]
	var dcm := (float(fc[2]) + float(fc[3])) * 0.5
	var y0n := YU + 6.0
	for face in [2, 3]:
		var tc := -dcm if face == 2 else dcm
		_niche(face, tc, 6.0, xcc - REC_C, xcc, YU, HEAD_C_Y, y0n, 3.6, y0n + 38.0, 1.2, {}, [], true)
	_niche(0, 0.0, 7.0, float(fc[3]) - REC_C, float(fc[3]), YU, HEAD_C_Y, y0n, 3.8, y0n + 38.0, 1.3, {}, [], true)
	_set_face(1)


## One side composition in the bay tc +- hb of a face (core plane oc, pier fronts at of), from
## y_base to y_top: a slab filling the bay with a blind arch niche cut in it (sill y0n, half width a,
## spring ys), a proud archivolt band with a lighter arris, a stepped inner reveal, the niche back
## DEEP with a relief fan in its head, a fan of rays over the crown, a nested chevron panel under
## the sill. balc (when not empty) puts a balcony on the sill with a lit door slot; band [y0, y1]
## a row of chevrons across the slab under the head.
func _niche(face: int, tc: float, hb: float, oc: float, of: float, y_base: float, y_top: float, y0n: float, a: float, ys: float, bw: float, balc: Dictionary, band: Array, fans: bool) -> void:
	_set_face(face)
	var rec := of - oc
	var o_s := oc + rec * 0.36
	var o_b := oc + rec * 0.7
	var o_r := oc + rec * 0.2
	var cx := -tc
	var has_b := not balc.is_empty()
	var srcs: Array = []
	if has_b:
		srcs = [Light.area(_w3(face, tc, oc + 0.3, y0n + DOOR[1] * 0.5), _n3(face), _t3(face) * float(DOOR[0]), Vector3(0, float(DOOR[1]) * 0.5, 0), 1.1, 7.0)]
	var intr := _lsh(Plan.DEEP, srcs, [])
	var wall := _lsh(Plan.WALL, srcs, [])
	var pier := _lsh(Plan.PIER, srcs, [])
	# the slab: below the sill, and the part with the arch cut from the sill up
	var low := PackedVector2Array([Vector2(cx - hb, y_base), Vector2(cx + hb, y_base), Vector2(cx + hb, y0n), Vector2(cx - hb, y0n)])
	var low_side := func(n2: Vector2, m: Vector2):
		if absf(n2.y) < 0.3 or n2.y < -0.7:
			return null
		if absf(m.x - cx) > a - 0.01 or has_b:
			return null
		return intr
	_sprism(low, -o_s, -oc, wall, low_side)
	var up := PackedVector2Array([Vector2(cx - hb, y0n)])
	up.append_array(_arch_line(cx, a, ys, y0n, true))
	up.append(Vector2(cx + hb, y0n))
	up.append(Vector2(cx + hb, y_top))
	up.append(Vector2(cx - hb, y_top))
	var up_side := func(n2: Vector2, m: Vector2):
		if absf(n2.y) > 0.7 and (absf(m.y - y0n) < 0.01 or absf(m.y - y_top) < 0.01):
			return null
		if absf(m.x - cx) > hb - 0.01:
			return null
		return intr
	_sprism(up, -o_s, -oc, wall, up_side)
	# the archivolt band
	var bd := _arch_line(cx, a + bw, ys, y0n, true)
	bd.append_array(_arch_line(cx, a, ys, y0n, false))
	var band_side := func(n2: Vector2, m: Vector2):
		if n2.y < -0.7 and absf(m.y - y0n) < 0.01 and has_b:
			return null
		return pier
	_sprism(bd, -o_b, -o_s, pier, band_side)
	_arris(cx, a + bw - ARRIS_W, ys, y0n, -o_b, Plan.PIER, srcs, [])
	# the inner reveal step and the niche back
	var ri := 0.9
	_rings(cx, [[a, ys], [a - ri, ys]], y0n, -o_s, o_s - o_r, -oc, srcs, [])
	var back := _arch_line(cx, a - ri, ys, y0n, true)
	var none := func(_n2: Vector2, _m: Vector2):
		return null
	_sprism(back, -(oc + 0.03), -oc, _lsh(Plan.WALL.lerp(Plan.DEEP, NICHE_DARK), srcs, []), none)
	if has_b:
		_balcony(face, tc, hb, oc, o_s, of, y0n, balc, srcs)
	_set_face(face)
	if not fans:
		_set_face(1)
		return
	# the relief fan in the niche's head
	var rsh := Callable(self, "pier_sh")
	var all := func(_n2: Vector2, _m: Vector2):
		return rsh
	var c := Vector2(cx, ys)
	var core := PackedVector2Array()
	for i in 9:
		var th := PI * float(i) / 8.0
		core.append(c + Vector2(cos(th), sin(th)) * 0.9)
	_sprism(core, -(oc + 0.55), -(oc + 0.03), rsh, all)
	var rf := a - ri - 0.5
	for k in 7:
		var th := deg_to_rad(18.0 + 24.0 * float(k))
		var dir := Vector2(cos(th), sin(th))
		var pp := Vector2(-dir.y, dir.x)
		var ray := PackedVector2Array([c + dir * 1.3 - pp * 0.12, c + dir * rf - pp * 0.38, c + dir * rf + pp * 0.38, c + dir * 1.3 + pp * 0.12])
		_sprism(ray, -(oc + 0.4), -(oc + 0.03), rsh, all)
	# the rays over the crown
	var r0 := a + bw + 0.8
	for ang in RAYS:
		var th := deg_to_rad(float(ang))
		var dir := Vector2(cos(th), sin(th))
		var ytop: float = (float(band[0]) if not band.is_empty() else y_top) - 1.5
		var r1 := (float(ytop) - ys) / maxf(dir.y, 1e-3)
		if absf(dir.x) > 1e-3:
			r1 = minf(r1, (hb - 0.8) / absf(dir.x))
		if r1 - r0 < 3.0:
			continue
		var pp := Vector2(-dir.y, dir.x)
		var ray := PackedVector2Array([c + dir * r0 - pp * 0.3, c + dir * r1 - pp * 0.8, c + dir * r1 + pp * 0.8, c + dir * r0 + pp * 0.3])
		_sprism(ray, -(o_s + 0.5), -o_s, rsh, all)
	_set_face(1)


## A balcony on face's bay tc at floor y: a floor slab (hw x out, a centre step hw2 x out2) on a
## stepped corbel, a solid parapet on its open edges meeting the pier fronts, a lit door slot in
## the niche behind; the door's light on the floor and the parapet's inner faces.
func _balcony(face: int, tc: float, hb: float, oc: float, o_s: float, of: float, y: float, bl: Dictionary, srcs: Array) -> void:
	var hw: float = bl["hw"]
	var out: float = bl["out"]
	var hw2: float = bl["hw2"]
	var out2: float = bl["out2"]
	var sh := _lsh(Plan.WALL, srcs, [])
	var ys := y - BALC_SLAB
	_fb(face, tc - hw, tc + hw, of, of + out, ys, y, sh, true, true)
	_fb(face, tc - hw2, tc + hw2, of + out - 0.01, of + out2, ys, y, sh, true, true)
	_fb(face, tc - hb + 0.01, tc + hb - 0.01, oc, of + 0.01, ys, y, sh, true, false)
	# the corbel
	var pier := Callable(self, "pier_sh")
	var yy := ys
	for k in 3:
		var w := hw2 - 1.4 * float(k)
		var o1 := of + out2 - 1.6 - 1.7 * float(k)
		var h := 3.2 + 1.2 * float(k)
		if o1 - o_s < 0.6:
			break
		_fb(face, tc - w, tc + w, o_s, o1, yy - h, yy, pier, false, true)
		_fedges(face, tc - w, tc + w, o1, yy - h, yy)
		yy -= h
	# the parapet
	var ph := y + BALC_H
	var segs := [[tc - hw, tc - hw + BALC_TH, of, of + out], [tc - hw, tc - hw2 + BALC_TH, of + out - BALC_TH, of + out],
		[tc - hw2, tc - hw2 + BALC_TH, of + out - BALC_TH, of + out2], [tc - hw2, tc + hw2, of + out2 - BALC_TH, of + out2],
		[tc + hw2 - BALC_TH, tc + hw2, of + out - BALC_TH, of + out2], [tc + hw2 - BALC_TH, tc + hw, of + out - BALC_TH, of + out],
		[tc + hw - BALC_TH, tc + hw, of, of + out]]
	for sg in segs:
		_fb(face, sg[0], sg[1], sg[2], sg[3], y, ph, sh, true, false)
	# the door slot
	var n := _n3(face)
	var dw: float = DOOR[0]
	var dh: float = DOOR[1]
	var bl3 := _w3(face, tc - dw, oc + 0.06, y)
	var br3 := _w3(face, tc + dw, oc + 0.06, y)
	var upv := Vector3(0, dh, 0)
	b.view_origin = bl3 + n * 1000.0
	b.window(bl3, br3, br3 + upv, bl3 + upv, {"color": Plan.LIT, "cols": 2, "rows": 3, "bar": 0.02, "intensity": 0.95,
		"bottom_boost": 0.35, "top_dim": 0.3, "mullion": 0.2, "fog": 0.0})
	# its light: the floor, the parapet's inner faces, the niche back round the door
	var tt := _t3(face)
	_spill(_w3(face, tc - hw + BALC_TH, oc, y), tt * (2.0 * (hw - BALC_TH)), n * (of + out - BALC_TH - oc), 14, 8, Vector3.UP, srcs, [], 0.04)
	_spill(_w3(face, tc - hw2 + BALC_TH, of + out - BALC_TH, y), tt * (2.0 * (hw2 - BALC_TH)), n * (out2 - out), 8, 2, Vector3.UP, srcs, [], 0.04)
	_spill(_w3(face, tc - hw2 + BALC_TH, of + out2 - BALC_TH, y), tt * (2.0 * (hw2 - BALC_TH)), Vector3(0, BALC_H, 0), 8, 1, -n, srcs, [], 0.03)
	for sx in [-1.0, 1.0]:
		var ta: float = tc + sx * (hw - BALC_TH)
		var tb: float = tc + sx * (hw2 - BALC_TH)
		_spill(_w3(face, minf(ta, tb), of + out - BALC_TH, y), tt * absf(tb - ta), Vector3(0, BALC_H, 0), 4, 1, -n, srcs, [], 0.03)
	_spill(_w3(face, tc - 4.0, oc + 0.03, y), tt * 8.0, Vector3(0, dh + 6.0, 0), 8, 10, n, srcs, [], 0.03, 0.7)


# =====================================================================================
# the tilted roofs over the grand terrace's side and north strips
# =====================================================================================

const ROOF_DARK := 0.5         ## the slope's stone: between WALL and DEEP (a face half turned to the sky)
const SEAM_PITCH := 4.5        ## standing seams up the slope
const SEAM_W := 0.8
const SEAM_O := 0.4
const EAVE := 1.0              ## the eave's fascia step at the podium's edge

## The slope: darker than the walls, with the height gradient of a side face (never lit).
func roof_sh(p: Vector3, n: Vector3) -> Color:
	var nh := Vector3(n.x, 0.0, n.z)
	nh = nh.normalized() if nh.length() > 1e-3 else Kit.N_SOUTH
	return Plan.stone_col(Plan.WALL.lerp(Plan.DEEP, ROOF_DARK), p, nh)


func seam_sh(p: Vector3, n: Vector3) -> Color:
	var nh := Vector3(n.x, 0.0, n.z)
	nh = nh.normalized() if nh.length() > 1e-3 else Kit.N_SOUTH
	return Plan.stone_col(Plan.WALL.lerp(Plan.DEEP, ROOF_DARK * 0.45), p, nh)


## Lean-to roofs on the podium's roof east, west and north of block B: from the eave at the
## podium's edge (a 1 m fascia) up to block B's walls at grand_y() + SIDE_ROOF_RISE, hipped at the
## two north corners, a gable wall at d = FP_B[2] behind each colonnade; standing seams up the
## slopes; at the top a flashing step that fills block B's bays, so its piers stand on the roof.
func _roofs() -> void:
	var E: float = Plan.FP_PODIUM[1]
	var N: float = Plan.FP_PODIUM[3]
	var S: float = Plan.FP_B[2]
	var bx: float = Plan.FP_B[1]
	var bn: float = Plan.FP_B[3]
	var y0 := YG
	var ye := YG + EAVE
	var yr := YG + Plan.SIDE_ROOF_RISE
	var rsh := Callable(self, "roof_sh")
	var wsh := Callable(self, "pier_sh")
	var W := func(x: float, y: float, d: float) -> Vector3:
		return Vector3(x, y, -d)
	var nn := Vector3(0.0, 1.0, -(yr - ye) / (N - bn)).normalized()   # the north slope
	for sx in [-1.0, 1.0]:
		var ne := Vector3(sx * (yr - ye) / (E - bx), 1.0, 0.0).normalized()
		var a: Vector3 = W.call(sx * E, ye, S)
		var bb: Vector3 = W.call(sx * E, ye, N)
		var c: Vector3 = W.call(sx * bx, yr, bn)
		var d: Vector3 = W.call(sx * bx, yr, S)
		b.poly(PackedVector3Array([a, bb, c, d]) if sx > 0.0 else PackedVector3Array([d, c, bb, a]), rsh, ne)
		# the fascia along the side edge
		var fa: Vector3 = W.call(sx * E, y0, S)
		var fb: Vector3 = W.call(sx * E, y0, N)
		b.quad(fa, fb, bb, a, wsh, Vector3(sx, 0, 0))
		# the gable wall (faces south, into the colonnade's back)
		b.poly(PackedVector3Array([W.call(sx * bx, y0, S), W.call(sx * E, y0, S), a, d]), wsh, Kit.N_SOUTH)
		# the flashing step in block B's side bays
		var x0: float = sx * (bx - REC - 0.2)
		var x1: float = sx * bx
		Solid.box(b, minf(x0, x1), maxf(x0, x1), y0, yr, S + 0.1, bn - 0.1, wsh, true, false)
		# standing seams
		var dd := S + 3.0
		while dd < bn - 2.0:
			_seam(W.call(sx * E, ye, dd), W.call(sx * bx, yr, dd), Vector3(0, 0, 1), ne)
			dd += SEAM_PITCH
	# the north slope, its fascia, the flashing step in the north bays, seams
	b.poly(PackedVector3Array([W.call(E, ye, N), W.call(-E, ye, N), W.call(-bx, yr, bn), W.call(bx, yr, bn)]), rsh, nn)
	b.quad(W.call(-E, y0, N), W.call(E, y0, N), W.call(E, ye, N), W.call(-E, ye, N), wsh, Kit.N_NORTH)
	Solid.box(b, -bx + 0.1, bx - 0.1, y0, yr, bn - REC - 0.2, bn, wsh, true, false)
	var xx := -bx + 2.5
	while xx < bx - 2.0:
		_seam(W.call(xx, ye, N), W.call(xx, yr, bn), Vector3(1, 0, 0), nn)
		xx += SEAM_PITCH


## A standing seam from p0 (eave) to p1 (top) on a slope with normal n: a closed strip SEAM_W
## wide (across = unit vector across the slope), SEAM_O proud, its ends capped.
func _seam(p0: Vector3, p1: Vector3, across: Vector3, n: Vector3) -> void:
	var sh := Callable(self, "seam_sh")
	var h := across * (SEAM_W * 0.5)
	var o := n * SEAM_O
	var up := (p1 - p0).normalized()
	var r := up.cross(n).normalized()
	if r.dot(across) < 0.0:
		h = -h
	var a0 := p0 - h
	var a1 := p0 + h
	var b0 := p1 - h
	var b1 := p1 + h
	b.quad(a0 + o, a1 + o, b1 + o, b0 + o, sh, n)
	b.quad(a1, b1, b1 + o, a1 + o, sh, r)
	b.quad(b0, a0, a0 + o, b0 + o, sh, -r)
	b.quad(a0, a1, a1 + o, a0 + o, sh, -up)
	b.quad(b1, b0, b0 + o, b1 + o, sh, up)
