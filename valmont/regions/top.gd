extends RefCounted
## VALMONT, part "top": ledge_y() (L7) .. top_y(). Block D, the gargoyle ledge (L7), the four
## gargoyles, the roof terrace (L8), the glass pavilion and its crown piece, a winged statue.
##
## FORM
##   gargoyles   four deco eagle heads on block C's top corners, pointing diagonally out, built as
##               LAYERED FLAT CUT-OUTS: one bold side profile (stepped crest sweeping back, brow,
##               hooked blunt beak, jaw, throat, a stepped corbel under the neck) extruded as a thick
##               centre plate, a smaller cheek plate and a brow plate on each side, and three
##               swept-back feather blades lying flat on each of the two walls of the corner.
##   ledge       a solid parapet with a thin lighter cap along block C's edge; the gargoyle necks
##               rise through its corners. Two lamps (the corner lamp places are left to the heads).
##   block D     the slim top shaft: proud piers on every face (two pairs on south / north, three
##               on the east, west and north faces), full height. On the south axis between the inner piers: a lit door to the ledge and above
##               it one tall lit slot, which light the piers' reveals and the ledge floor. On the
##               east, west and north axes one tall dark stepped niche up to under the belt (NICHE:
##               two nested frames, a darker panel, a sunburst emblem in its head). On the south a
##               relief emblem on a slab bridging the inner piers, washed softly from the roof side.
##               Under the roof parapet a relief belt, proud of every pier, with a palmette frieze.
##   roof        parapet with cap all round, a lamp on each south corner.
##   pavilion    FP_PENT, a glass house the same on all four sides: PAV_BAYS tall lit panes per side
##               (PAV_GLASS on a plain base band PAV_SILL high), columns with a lighter flute rib
##               between them, heavy corner piers wrapping the corners with a light edge strip, a
##               deep entablature with a thin lighter cornice lip up to pent_y1(), then a blunt roof
##               of three low setbacks (PENT_ROOF_H). The south middle pane has the door as a low,
##               dimmer band under a stone transom.
##   statue      on a stepped plinth at statue_y0(), on the axis pent_centre(): a faceless winged
##               herald holding up a lit globe. LAYERED FLAT CUT-OUTS again: the body is a real
##               square stepped pylon (a long robe, reads from every side) with lighter fold panels,
##               a blunt head block, two raised arm plates meeting over the head, and per side four
##               wing blades fanning up from the shoulders (the "hinted shell"), stacked back in
##               layers of alternating value. Blunt everywhere; the globe's top is top_y().
## LIGHT (painted, tower/paint.gd sources): the slot and door, the ledge lamps, the twelve panes
##   (a source along each sill, a weaker one up each pane), the roof lamps, the globe. Stone near
##   them is shaded per vertex (lbox, cells of ~2.5 m); floors and the wall behind the slot get
##   additive spill grids (the roof floor on all four sides of the pavilion).
## KEEP-OUTS for the figures: the gargoyle corners (the neck blocks take ~3 m of each ledge corner);
##   on the roof the pavilion's base band and corner piers stand 0.4 / 1.0 m proud of FP_PENT
##   (corner piers x / d within 1 m outside FP_PENT at the corners, columns 1.15 m proud); the
##   two roof lamps on the south corners. The statue stands on the pavilion's roof (not walkable).
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://valmont/plan.gd")
const Solid = preload("res://valmont/solid.gd")
const Paint = preload("res://tower/paint.gd")
const Light = preload("res://tower/light.gd")
const Kit = preload("res://openworld/gen/kit.gd")

const CELL := 2.5                 ## lit faces are cut in cells of about this size (m)
const WARM := Color("#f2a24c")    ## the light the sources throw

# ---- gargoyle: the side profile (r = metres out along the diagonal from block C's corner,
# dy = metres above ledge_y()); the head hangs from +3.2 (the crest) to -6.8, the corbel down to
# -10.5. Stepped crest sweeping back, brow, a big hooked beak with a deep mouth notch, jaw, throat.
const G_PROFILE := [
	[-4.0, -3.0], [-4.0, 3.2], [1.0, 3.2], [2.2, 2.2], [4.4, 2.2], [5.4, 1.2], [8.6, 1.2],
	[9.6, 0.2], [11.8, -0.6], [13.2, -2.4], [13.0, -4.0], [12.0, -5.2], [11.6, -3.9],
	[9.4, -3.4], [10.4, -4.6], [9.6, -5.6], [7.0, -6.4], [4.4, -6.8], [2.6, -5.6], [1.8, -5.6],
	[1.8, -8.0], [0.8, -8.0], [0.8, -10.5], [-4.0, -10.5],
]
const G_CHEEK := [
	[3.0, 0.8], [8.4, 0.8], [9.4, -0.2], [11.2, -1.0], [11.4, -2.6], [9.0, -3.0], [9.6, -4.4],
	[9.0, -5.2], [6.8, -5.8], [4.2, -6.0], [2.4, -3.6],
]
const G_BROW := [[5.6, 0.6], [8.8, 0.6], [9.8, -0.4], [9.4, -1.4], [6.2, -1.0]]
const G_T := [1.3, 2.0, 2.5]      ## half thickness: centre plate, cheek plate, brow plate
const G_LEAN := [0.1, 0.3, 0.5]   ## how far each layer leans toward Plan.EDGE (layered values)
# feather blades on each wall: [length along the wall, top dy at the corner, proud]
const G_FEATHERS := [[4.8, -2.4, 0.9], [4.0, -4.6, 0.7], [3.2, -6.8, 0.5]]
const G_FEATHER_H := 1.7
const G_FEATHER_RISE := 2.0

# ---- block D -------------------------------------------------------------------------------
const PIERS_NS := [[2.4, 5.0, 2.0], [12.0, 15.0, 1.2]]     ## [|x| from, to, proud], mirrored
const PIERS_SIDE := [[7.5, 10.0, 1.8], [13.0, 16.0, 1.2]]   ## east, west, north faces: [|s| from, to, proud]
const NICHE := [7.5, 80.0]       ## the side niches: half width, height above ledge_y() (up to under the belt)
const DOOR := [1.6, 5.5]          ## half width, height
const SLOT := [0.9, 8.0, 52.0]    ## half width, from, to (above ledge_y)

# ---- the crown piece (figure coordinates: metres above the plinth's top, see _statue) ---------
const ST_PLINTH := 2.6            ## the stepped plinth's height above statue_y0()
const ST_BODY := [[0.0, 5.0, 2.9], [5.0, 10.0, 2.5], [10.0, 13.5, 2.15]]   ## robe tiers [y0, y1, half width]
const ST_FAN_HUB := 7.0           ## the shell's hub above the plinth (hidden behind the robe)
const ST_FAN := [14.0, 13.6, 12.8, 11.8, 10.6, 9.2]   ## blade lengths, near-vertical .. horizontal
const ST_GLOBE := [26.2, 1.5]     ## the lit globe: centre above statue_y0(), radius

var b
var SRCS: Array = []


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0              # the open world fogs it like every building; the design scene has no fog
	_sources()
	_block_d()
	_ledge()
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			_gargoyle(sx, sd)
	_roof()
	_penthouse()


# =====================================================================================
# helpers
# =====================================================================================

static func W(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d)


func _sources() -> void:
	SRCS = []
	var ly := Plan.ledge_y()
	var ry := Plan.roof_y()
	# the slot and the door on block D's south face (d = 0)
	var slot := Paint.segment(W(0, ly + SLOT[1], -0.4), W(0, ly + SLOT[2], -0.4), 9.0, 0.9, WARM, 0.25)
	slot.d0 = 1.6
	slot.sb = 0.45
	SRCS.append(slot)
	var door := Paint.segment(W(-DOOR[0], ly + 2.6, -0.5), W(DOOR[0], ly + 2.6, -0.5), 11.0, 1.1, WARM, 0.3)
	door.d0 = 2.2
	SRCS.append(door)
	# the ledge lamps (the two middle ones of terrace_lamps("ledge"))
	for p in _ledge_lamps():
		var lp := Paint.point(W(p.x, ly + 4.4, p.y), 8.0, 0.9, WARM)
		lp.d0 = 1.3
		SRCS.append(lp)
	# a soft wash on the south emblem from the pavilion side above it
	var ew := Paint.segment(W(-7.0, ry + 1.0, -3.0), W(7.0, ry + 1.0, -3.0), 9.0, 0.4, WARM, 0.3)
	ew.d0 = 3.0
	SRCS.append(ew)
	# the pavilion's twelve panes: a broad source along each sill (the floor and the column feet),
	# a weaker one up each pane (the column sides along their height)
	var gw: float = Plan.PAV_GLASS[0]
	var gh: float = Plan.PAV_GLASS[1]
	var y0 := ry + Plan.PAV_SILL
	for pane in _pav_panes():
		var c: Vector3 = pane[0]
		var n: Vector3 = pane[1]
		var a: Vector3 = pane[2]
		var o := c + n * 0.5
		var s1 := Paint.segment(o - a * (gw - 0.5) + Vector3(0, y0 + 1.5, 0), o + a * (gw - 0.5) + Vector3(0, y0 + 1.5, 0), 9.0, 0.85, WARM, 0.3)
		s1.d0 = 2.6
		SRCS.append(s1)
		var s2 := Paint.segment(o + Vector3(0, y0 + 3.0, 0), o + Vector3(0, y0 + gh - 2.0, 0), 4.5, 0.55, WARM, 0.3)
		s2.d0 = 1.6
		s2.sb = 0.2
		SRCS.append(s2)
	var pc := Plan.pent_centre()
	var ye := y0 + gh
	var e: float = 0.5 * (Plan.FP_PENT[1] - Plan.FP_PENT[0])
	for f in 4:
		# the frieze's concealed uplight: along the foot of the entablature, washing it and the fans
		var fr := Paint.segment(_fw(f, -e, 2.2, ye - 0.2), _fw(f, e, 2.2, ye - 0.2), 4.2, 0.9, WARM, 0.3)
		fr.d0 = 1.5
		SRCS.append(fr)
		# the statue's uplights on the plinth's top step, washing the robe and the shell's lower blades
		var su := Paint.segment(_fw(f, -7.0, -7.4, Plan.statue_y0() + ST_PLINTH + 1.0), _fw(f, 7.0, -7.4, Plan.statue_y0() + ST_PLINTH + 1.0), 14.0, 0.6, WARM, 0.3)
		su.d0 = 4.5
		SRCS.append(su)
	# the statue's lit globe
	var gl := Paint.point(W(pc.x, Plan.statue_y0() + ST_GLOBE[0], pc.y), 7.0, 1.0, WARM)
	gl.d0 = 2.0
	SRCS.append(gl)
	for p in _roof_lamps():
		var rp := Paint.point(W(p.x, ry + 4.4, p.y), 8.0, 0.9, WARM)
		rp.d0 = 1.3
		SRCS.append(rp)


func _ledge_lamps() -> Array:
	var all: Array = Plan.terrace_lamps("ledge")
	var out: Array = []
	for i in all.size():
		if i != 0 and i != all.size() - 1:
			out.append(all[i])
	return out


func _roof_lamps() -> Array:
	var all: Array = Plan.terrace_lamps("roof")
	return [all[0], all[all.size() - 1]]


## The stone of a face of kind "wall", "pier", "edge" at p, n, plus the warm light of SRCS.
func col(kind: String, p: Vector3, n: Vector3) -> Color:
	var c: Color
	if absf(n.y) > 0.5:
		c = Plan.DEEP
	elif kind == "wall":
		c = Plan.stone_col(Plan.wall_base(n), p, n)
	elif kind == "deep":
		c = Plan.stone_col(Plan.wall_base(n), p, n).lerp(Plan.DEEP, 0.45)
	elif kind == "edge":
		c = Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.4)
	else:
		c = Plan.stone_col(Plan.PIER, p, n)
	return _warm(c, p, n)


func _warm(c: Color, p: Vector3, n: Vector3) -> Color:
	var w: Color = Paint.warm(SRCS, p, n)
	if n.y > 0.5:
		w *= 0.3        # flat tops only glimmer: they must not read as lit decks
	if w.r + w.g + w.b < 1e-4:
		return c
	var l := c.srgb_to_linear()
	var o := Color(minf(l.r + w.r, 1.0), minf(l.g + w.g, 1.0), minf(l.b + w.b, 1.0)).linear_to_srgb()
	o.a = 1.0
	return o


## Triangle with per-vertex colours into the opaque buffer, wound for the outward normal n.
func ctri(p0: Vector3, p1: Vector3, p2: Vector3, n: Vector3, c0: Color, c1: Color, c2: Color) -> void:
	if ((p1 - p0).cross(p2 - p0)).dot(n) > 0.0:
		var t := p1
		p1 = p2
		p2 = t
		var tc := c1
		c1 = c2
		c2 = tc
	for pc in [[p0, c0], [p1, c1], [p2, c2]]:
		var c: Color = pc[1]
		c.a = b.fog
		b.target.add_vertex(pc[0], n, c, Vector2.ZERO, Vector2(0.0, 0.0))


## A rectangle a -> bq (bottom), d (above a), cut in cells of ~cell m, shaded per vertex.
func lquad(a: Vector3, bq: Vector3, d: Vector3, n: Vector3, kind: String, cell := CELL) -> void:
	var u := bq - a
	var v := d - a
	var nu := maxi(1, int(ceil(u.length() / cell)))
	var nv := maxi(1, int(ceil(v.length() / cell)))
	var grid: Array = []
	for j in nv + 1:
		var row: Array = []
		for i in nu + 1:
			var p := a + u * (float(i) / nu) + v * (float(j) / nv)
			row.append([p, col(kind, p, n)])
		grid.append(row)
	for j in nv:
		for i in nu:
			var q0: Array = grid[j][i]
			var q1: Array = grid[j][i + 1]
			var q2: Array = grid[j + 1][i + 1]
			var q3: Array = grid[j + 1][i]
			ctri(q0[0], q1[0], q2[0], n, q0[1], q1[1], q2[1])
			ctri(q0[0], q2[0], q3[0], n, q0[1], q2[1], q3[1])


## Closed lit box x0..x1, y0..y1, d0..d1 (faces cut in cells).
func lbox(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, kind: String, cell := CELL, top := true, bottom := true) -> void:
	var z0 := -d0
	var z1 := -d1
	lquad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x0, y1, z0), Vector3(0, 0, 1), kind, cell)     # south
	lquad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x0, y1, z1), Vector3(0, 0, -1), kind, cell)    # north
	lquad(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z0), Vector3(1, 0, 0), kind, cell)     # east
	lquad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z0), Vector3(-1, 0, 0), kind, cell)    # west
	if top:
		lquad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z1), Vector3(0, 1, 0), kind, cell)
	if bottom:
		lquad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x0, y0, z1), Vector3(0, -1, 0), kind, cell)


## Lit glass quad (window shader) with an explicit outward normal.
func wquad(bl: Vector3, br: Vector3, tr: Vector3, tl: Vector3, n: Vector3, style: Dictionary) -> void:
	var c: Color = Color(style.get("color", Plan.LIT))
	c.a = float(style.get("fog", 0.0))
	var cu0 := Color(float(style.get("cols", 1)), float(style.get("rows", 1)), float(style.get("bar", 0.035)), float(style.get("intensity", 1.0)))
	var cu1 := Color(float(style.get("bottom_boost", 0.15)), float(style.get("frame", 0.0)), float(style.get("top_dim", 0.1)), float(style.get("mullion", 0.12)))
	b._wtri(bl, br, tr, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), n, c, cu0, cu1)
	b._wtri(bl, tr, tl, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), n, c, cu0, cu1)


## A small additive halo, crossed in two planes so it shows from every side.
func halo_glow(pos: Vector3, radius: float, c: Color, inten: float) -> void:
	b.glow(pos, radius, c, inten, 2.2, 0.6, 1.0, 1.0)
	var cc := c
	cc.a = 1.0
	var cu0 := Color(inten, 1.0, 2.2, 0.6)
	var right := Vector3(0, 0, radius)
	var up := Vector3(0, radius, 0)
	var qa := pos - right - up
	var qb := pos + right - up
	var qc := pos + right + up
	var qd := pos - right + up
	for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		b.glowbuf.add_vertex(t[0], Vector3(1, 0, 0), cc, t[3], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[1], Vector3(1, 0, 0), cc, t[4], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[2], Vector3(1, 0, 0), cc, t[5], Vector2.ZERO, cu0)


func stone_sh(p: Vector3, n: Vector3) -> Color:
	return col("pier", p, n)


func edge_sh(p: Vector3, n: Vector3) -> Color:
	return col("edge", p, n)


# =====================================================================================
# block D: the shaft with piers, the lit door and slot on the south axis
# =====================================================================================

func _block_d() -> void:
	var ly := Plan.ledge_y()
	var ry := Plan.roof_y()
	var f: Array = Plan.FP_D
	Solid.tier(b, [ly, ry, f], Callable(Solid, "wall_col"), Callable(Solid, "edge_col"))
	# the piers on all four faces, each with a stepped key at its foot; on the east, west and north
	# faces a tall stepped niche between the inner piers; a relief emblem high on every face; a
	# relief belt with a palmette frieze under the roof parapet all round
	for fc in 4:
		var e4 := _de(fc)
		var prs: Array = PIERS_NS if fc == 0 else PIERS_SIDE
		for pr in prs:
			for sg in [-1.0, 1.0]:
				var s0: float = minf(sg * float(pr[0]), sg * float(pr[1]))
				var s1: float = maxf(sg * float(pr[0]), sg * float(pr[1]))
				var o: float = pr[2]
				dbox(fc, e4, s0, s1, 0.0, o, ly, ry, "pier", 3.0)
		if fc != 0:
			_niche(fc, e4)       # on the side faces the niche's head fan is the emblem (one composition)
		else:
			_emblem(fc, e4)
	_belt()
	# the lit door to the ledge and the slot above it (south face, d = 0)
	var n := Vector3(0, 0, 1)
	var z: float = -f[2] + 0.05
	wquad(Vector3(-DOOR[0], ly, z), Vector3(DOOR[0], ly, z), Vector3(DOOR[0], ly + DOOR[1], z), Vector3(-DOOR[0], ly + DOOR[1], z), n,
		{"color": Plan.LIT, "cols": 2, "rows": 2, "bar": 0.03, "intensity": 1.0, "bottom_boost": 0.35, "top_dim": 0.15, "mullion": 0.2})
	wquad(Vector3(-SLOT[0], ly + SLOT[1], z), Vector3(SLOT[0], ly + SLOT[1], z), Vector3(SLOT[0], ly + SLOT[2], z), Vector3(-SLOT[0], ly + SLOT[2], z), n,
		{"color": Plan.LIT, "cols": 1, "rows": 4, "bar": 0.012, "intensity": 0.95, "bottom_boost": 0.4, "top_dim": 0.45, "mullion": 0.2})
	# a dark lintel between door and slot
	lbox(-DOOR[0] - 0.4, DOOR[0] + 0.4, ly + DOOR[1], ly + DOOR[1] + 1.0, f[2] - 0.6, f[2], "pier", 1.2)
	# the warm spill on the wall between the inner piers, round the door and the slot
	Paint.spill(b, W(-2.4, ly, f[2]), Vector3(4.8, 0, 0), Vector3(0, SLOT[2] + 6.0, 0), 8, 40, Vector3(0, 0, 1), SRCS, 0.03, 1.0, 0.8)


## Block D's face plane on side f (0 south, 1 east, 2 north, 3 west): its distance from the centre
## pent_centre() (block D and the pavilion share the centre x 0, d 19).
static func _de(f: int) -> float:
	var fd: Array = Plan.FP_D
	return 0.5 * (fd[3] - fd[2]) if f % 2 == 0 else 0.5 * (fd[1] - fd[0])


## Closed lit box on a face plane e of side f: s0..s1 along it, o0..o1 out from it, y0..y1.
func dbox(f: int, e: float, s0: float, s1: float, o0: float, o1: float, y0: float, y1: float, kind: String, cell := CELL) -> void:
	var a := _fqe(f, e, s0, o0)
	var c := _fqe(f, e, s1, o1)
	lbox(minf(a.x, c.x), maxf(a.x, c.x), y0, y1, minf(a.y, c.y), maxf(a.y, c.y), kind, cell)


## The tall stepped niche on a side face: two nested frames with flat heads, a darker recessed
## panel, a relief fan in its head, a sill, and one short lit slot at its foot.
func _niche(f: int, e: float) -> void:
	var ly := Plan.ledge_y()
	var hw: float = NICHE[0]
	var top: float = ly + NICHE[1]
	for sg in [-1.0, 1.0]:
		dbox(f, e, minf(sg * (hw - 1.2), sg * hw), maxf(sg * (hw - 1.2), sg * hw), 0.0, 1.4, ly + 1.4, top, "pier", 3.0)
		dbox(f, e, minf(sg * (hw - 2.2), sg * (hw - 1.2)), maxf(sg * (hw - 2.2), sg * (hw - 1.2)), 0.0, 0.8, ly + 1.4, top - 4.0, "wall", 2.0)
	dbox(f, e, -hw, hw, 0.0, 1.4, top - 2.6, top, "edge", 3.0)
	dbox(f, e, -(hw - 1.2), hw - 1.2, 0.0, 0.8, top - 5.4, top - 4.0, "pier", 3.0)
	dbox(f, e, -(hw - 2.2), hw - 2.2, 0.0, 0.08, ly + 1.4, top - 5.4, "deep", 3.0)
	dbox(f, e, -(hw - 1.2), hw - 1.2, 0.0, 0.9, ly, ly + 1.4, "edge", 2.0)
	_fan_relief(f, e, 0.0, top - 11.5, 5.0, 9, 180.0, 0.08, 0.6)
	dbox(f, e, -1.0, 1.0, 0.08, 0.8, top - 12.2, top - 10.4, "edge", 1.0)


## The relief emblem high under the roof belt: a half sunburst with a hub block. On the south face
## it bridges the inner piers on a backing slab (and takes a soft wash from the pavilion side).
func _emblem(f: int, e: float) -> void:
	var ry := Plan.roof_y()
	var hy := ry - 15.0
	var o0 := 0.0
	if f == 0:
		o0 = 2.0
		dbox(f, e, -7.4, 7.4, 0.0, o0, hy - 1.0, ry - 3.4, "pier", 2.0)
	_fan_relief(f, e, 0.0, hy, 7.2, 9, 180.0, o0, o0 + 0.6)
	dbox(f, e, -1.4, 1.4, o0, o0 + 0.9, hy - 1.0, hy + 1.4, "edge", 1.0)


## The relief belt under the roof parapet, proud of every pier, with a palmette frieze on its face.
func _belt() -> void:
	var ry := Plan.roof_y()
	var y0 := ry - 3.4
	var y1 := ry - 0.3
	var t := 2.2
	var fd: Array = Plan.FP_D
	lbox(fd[0] - t, fd[1] + t, y0, y1, fd[2] - t, fd[3] + t, "pier", 2.0)
	lbox(fd[0] - t - 0.25, fd[1] + t + 0.25, y1 - 0.5, y1, fd[2] - t - 0.25, fd[3] + t + 0.25, "edge", 3.0)
	for fc in 4:
		var e := _de(fc) + t
		var half := _de(fc + 1) + t - 1.0
		var n := int(round(2.0 * half / 8.0))
		for i in n:
			var sc := -half + (2.0 * half) * (float(i) + 0.5) / float(n)
			_fan_relief(fc, e, sc, y0 + 0.2, 2.5, 5, 140.0, 0.0, 0.35)


# =====================================================================================
# terraces: parapets with caps, lamps, the warm floors
# =====================================================================================

## A solid parapet with a thin lighter cap round footprint fp at floor y (joined corners).
func _parapet(fp: Array, y: float) -> void:
	var t := Plan.PARAPET_T
	var h := Plan.PARAPET_H
	var hc := h - 0.14
	var x0: float = fp[0]
	var x1: float = fp[1]
	var d0: float = fp[2]
	var d1: float = fp[3]
	var runs := [
		[x0, x1, d0, d0 + t], [x0, x1, d1 - t, d1],
		[x0, x0 + t, d0 + t, d1 - t], [x1 - t, x1, d0 + t, d1 - t],
	]
	for r in runs:
		lbox(r[0], r[1], y, y + hc, r[2], r[3], "wall", CELL, false, false)
	# the cap: one lighter strip, a hair wider than the wall, closed corners
	var e := 0.06
	var caps := [
		[x0 - e, x1 + e, d0 - e, d0 + t + e], [x0 - e, x1 + e, d1 - t - e, d1 + e],
		[x0 - e, x0 + t + e, d0 + t + e, d1 - t - e], [x1 - t - e, x1 + e, d0 + t + e, d1 - t - e],
	]
	for r in caps:
		lbox(r[0], r[1], y + hc, y + h, r[2], r[3], "edge", CELL, true, true)


## A terrace lamp: a slim stone post, a lit lantern, a dark cap, a small crossed glow.
func _lamp(x: float, d: float, y: float) -> void:
	lbox(x - 0.3, x + 0.3, y, y + 3.6, d - 0.3, d + 0.3, "pier", 1.0)
	lbox(x - 0.55, x + 0.55, y + 3.4, y + 3.7, d - 0.55, d + 0.55, "edge", 1.0)
	var lc := func(_p: Vector3, n: Vector3) -> Color:
		return Plan.DEEP if absf(n.y) > 0.5 else Plan.LIT_HOT
	b.box_d(x - 0.45, x + 0.45, y + 3.7, y + 5.1, d - 0.45, d + 0.45, lc)
	lbox(x - 0.65, x + 0.65, y + 5.1, y + 5.45, d - 0.65, d + 0.65, "pier", 1.0)
	halo_glow(W(x, y + 4.4, d), 3.2, Color("#f2a865"), 0.3)


func _ledge() -> void:
	var ly := Plan.ledge_y()
	_parapet(Plan.FP_C, ly)
	for p in _ledge_lamps():
		_lamp(p.x, p.y, ly)
	# the warm light on the ledge's south strip (the body's roof stays DEEP; this lies on it)
	var c: Array = Plan.FP_C
	Paint.spill(b, W(c[0], ly + 0.04, c[2]), Vector3(c[1] - c[0], 0, 0), Vector3(0, 0, -(Plan.FP_D[2] - c[2])), 48, 8, Vector3.UP, SRCS, 0.0, 1.0, 1.0)


func _roof() -> void:
	var ry := Plan.roof_y()
	_parapet(Plan.FP_D, ry)
	for p in _roof_lamps():
		_lamp(p.x, p.y, ry)
	# the panes' light on the roof floor all round the pavilion (four strips)
	var f: Array = Plan.FP_D
	var q: Array = Plan.FP_PENT
	var y := ry + 0.04
	Paint.spill(b, W(f[0], y, f[2]), Vector3(f[1] - f[0], 0, 0), Vector3(0, 0, -(q[2] - f[2])), 42, 7, Vector3.UP, SRCS, 0.0, 1.0, 1.0)
	Paint.spill(b, W(f[0], y, q[3]), Vector3(f[1] - f[0], 0, 0), Vector3(0, 0, -(f[3] - q[3])), 42, 7, Vector3.UP, SRCS, 0.0, 1.0, 1.0)
	Paint.spill(b, W(f[0], y, q[2]), Vector3(q[0] - f[0], 0, 0), Vector3(0, 0, -(q[3] - q[2])), 9, 24, Vector3.UP, SRCS, 0.0, 1.0, 1.0)
	Paint.spill(b, W(q[1], y, q[2]), Vector3(f[1] - q[1], 0, 0), Vector3(0, 0, -(q[3] - q[2])), 9, 24, Vector3.UP, SRCS, 0.0, 1.0, 1.0)


# =====================================================================================
# the gargoyles: layered flat cut-outs
# =====================================================================================

## The world point of profile coordinates (r out along the diagonal, dy, t across) of a corner.
func _gp(c: Vector2, g: Vector2, r: float, dy: float, t: float) -> Vector3:
	var wv := Vector2(-g.y, g.x)
	var q := c + g * r + wv * t
	return W(q.x, Plan.ledge_y() + dy, q.y)


func _plate(c: Vector2, g: Vector2, prof: Array, t0: float, t1: float, sh: Callable) -> void:
	var fa := PackedVector3Array()
	var fb := PackedVector3Array()
	for p in prof:
		fa.append(_gp(c, g, float(p[0]), float(p[1]), t1))
		fb.append(_gp(c, g, float(p[0]), float(p[1]), t0))
	b.loft(fa, fb, sh)


func _gargoyle(sx: float, sd: float) -> void:
	var fc: Array = Plan.FP_C
	var c := Vector2(fc[1] if sx > 0.0 else fc[0], fc[3] if sd > 0.0 else fc[2])
	var g := Vector2(sx, sd).normalized()
	var stone := Callable(self, "garg_col").bind(G_LEAN[0])
	_plate(c, g, G_PROFILE, -G_T[0], G_T[0], stone)
	for s in [-1.0, 1.0]:
		_plate(c, g, G_CHEEK, minf(s * G_T[0], s * G_T[1]), maxf(s * G_T[0], s * G_T[1]), Callable(self, "garg_col").bind(G_LEAN[1]))
		_plate(c, g, G_BROW, minf(s * G_T[1], s * G_T[2]), maxf(s * G_T[1], s * G_T[2]), Callable(self, "garg_col").bind(G_LEAN[2]))
	stone = Callable(self, "garg_col").bind(0.22)
	# feather blades flat on the two walls of the corner, swept back and up
	var ly := Plan.ledge_y()
	for f in G_FEATHERS:
		var l: float = f[0]
		var yt: float = f[1]
		var o: float = f[2]
		var prof := [[0.0, yt - G_FEATHER_H], [l, yt - G_FEATHER_H + G_FEATHER_RISE], [l + 0.8, yt + G_FEATHER_RISE], [0.0, yt]]
		# on the x-face (normal sx): s runs along d away from the corner
		var fa := PackedVector3Array()
		var fb := PackedVector3Array()
		for p in prof:
			fa.append(W(c.x + sx * o, ly + float(p[1]), c.y - sd * float(p[0])))
			fb.append(W(c.x - sx * 0.2, ly + float(p[1]), c.y - sd * float(p[0])))
		b.loft(fa, fb, stone)
		# on the d-face (normal sd): s runs along x away from the corner
		fa = PackedVector3Array()
		fb = PackedVector3Array()
		for p in prof:
			fa.append(W(c.x - sx * float(p[0]), ly + float(p[1]), c.y + sd * o))
			fb.append(W(c.x - sx * float(p[0]), ly + float(p[1]), c.y - sd * 0.2))
		b.loft(fa, fb, stone)


## Gargoyle stone: PIER on the flat plates, the outline faces leaning lighter, DEEP up / down.
## lean: the layer's step toward Plan.EDGE (centre plate darkest, brow plate lightest).
## Flat tops and bottoms are DEEP; the slanted facets of the head (beak, brow, jaw) keep the stone
## and only darken toward DEEP as they turn up or down, so the head reads as a few big planes.
func garg_col(p: Vector3, n: Vector3, lean: float) -> Color:
	if absf(n.y) > 0.85:
		return Plan.DEEP
	var c := Light.stone(Plan.PIER, n, p.y, Plan.stone_lift(), 1.0)
	c = c.lerp(Plan.EDGE, lean + 0.15 * maxf(0.0, n.dot(Light.SKY)))
	return c.lerp(Plan.DEEP, clampf((absf(n.y) - 0.3) / 0.55, 0.0, 1.0) * (0.85 if n.y < 0.0 else 0.6))


# =====================================================================================
# the pavilion: a glass house glazed on all four sides
# =====================================================================================

## Face frame of the pavilion: side f (0 south, 1 east, 2 north, 3 west); outward normal and the
## direction "right as seen from outside", both in plan (x, d).
static func _fn(f: int) -> Vector2:
	match f:
		0: return Vector2(0, -1)
		1: return Vector2(1, 0)
		2: return Vector2(0, 1)
	return Vector2(-1, 0)


static func _fr(f: int) -> Vector2:
	var nn := _fn(f)
	return Vector2(-nn.y, nn.x)


## The plan point (x, d) at s along side f, o out from its face plane.
static func _fq(f: int, s: float, o: float) -> Vector2:
	var pc := Plan.pent_centre()
	var e: float = 0.5 * (Plan.FP_PENT[1] - Plan.FP_PENT[0])
	return pc + _fr(f) * s + _fn(f) * (e + o)


static func _fw(f: int, s: float, o: float, y: float) -> Vector3:
	var q := _fq(f, s, o)
	return W(q.x, y, q.y)


## Closed lit box on side f: s0..s1 along the face, o0..o1 out from it, y0..y1.
func fbox(f: int, s0: float, s1: float, o0: float, o1: float, y0: float, y1: float, kind: String, cell := CELL) -> void:
	var a := _fq(f, s0, o0)
	var c := _fq(f, s1, o1)
	lbox(minf(a.x, c.x), maxf(a.x, c.x), y0, y1, minf(a.y, c.y), maxf(a.y, c.y), kind, cell)


## The twelve panes: [centre on the face plane at y = 0, outward normal, along (right)].
func _pav_panes() -> Array:
	var out: Array = []
	for f in 4:
		var nn := _fn(f)
		var rr := _fr(f)
		for k in range(-1, 2):
			out.append([_fw(f, k * Plan.PAV_PITCH, 0.0, 0.0), Vector3(nn.x, 0, -nn.y), Vector3(rr.x, 0, -rr.y), f, k])
	return out


func _penthouse() -> void:
	var ry := Plan.roof_y()
	var fp: Array = Plan.FP_PENT
	var y1 := Plan.pent_y1()
	var e: float = 0.5 * (fp[1] - fp[0])           # 12
	var gw: float = Plan.PAV_GLASS[0]
	var gh: float = Plan.PAV_GLASS[1]
	var ys := ry + Plan.PAV_SILL                   # the panes' foot
	var ye := ys + gh                              # the entablature's foot
	var pc := Plan.pent_centre()
	# the core (the walls behind the glass and the columns), closed
	Solid.box(b, fp[0], fp[1], ry, y1, fp[2], fp[3], Callable(Solid, "wall_col"))
	# the plain base band under the panes
	lbox(fp[0] - 0.4, fp[1] + 0.4, ry, ys, fp[2] - 0.4, fp[3] + 0.4, "pier")
	var pitch: float = Plan.PAV_PITCH
	for f in 4:
		# the columns between the panes, each with a lighter flute rib on its front
		for sg in [-1.0, 1.0]:
			var s0: float = sg * gw
			var s1: float = sg * (pitch - gw)
			fbox(f, minf(s0, s1), maxf(s0, s1), 0.0, 0.8, ys, ye - 2.6, "pier", 3.0)
			var sm: float = sg * 0.5 * pitch
			# two broad flutes (lighter ribs) and a stepped capital, washed by the panes
			for fl in [-0.45, 0.45]:
				fbox(f, sm + fl - 0.2, sm + fl + 0.2, 0.8, 1.15, ys + 0.6, ye - 2.6, "edge", 3.0)
			fbox(f, sm - 1.2, sm + 1.2, 0.0, 1.3, ye - 2.6, ye - 1.3, "edge", 1.2)
			fbox(f, sm - 1.55, sm + 1.55, 0.0, 1.0, ye - 1.3, ye, "pier", 1.2)
		# the glass: three panes; the south middle one has the door as a low dimmer band
		var nn := _fn(f)
		var n3 := Vector3(nn.x, 0, -nn.y)
		for k in range(-1, 2):
			var sc: float = k * pitch
			var yg := ys
			if f == 0 and k == 0:
				_pane(f, sc, gw, ys, ys + 3.4, n3, {"cols": 2, "rows": 1, "intensity": 0.55, "bottom_boost": 0.1, "top_dim": 0.0})
				fbox(f, sc - gw, sc + gw, 0.0, 0.45, ys + 3.4, ys + 4.0, "pier", 2.0)
				yg = ys + 4.0
			_pane(f, sc, gw, yg, ye, n3, {"cols": 1, "rows": 3})
	# the heavy corner piers: wrapping the corner, proud on both faces, a lighter edge strip outside
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			var cx: float = pc.x + sx * e
			var cd: float = pc.y + sd * e
			var xa: float = cx - sx * (e - pitch - gw)
			var xb: float = cx + sx * 1.0
			var da: float = cd - sd * (e - pitch - gw)
			var db: float = cd + sd * 1.0
			lbox(minf(xa, xb), maxf(xa, xb), ry, ye, minf(da, db), maxf(da, db), "pier", 3.0)
			var xc: float = cx + sx * 1.08
			var dc: float = cd + sd * 1.08
			lbox(minf(xc, xc - sx * 0.9), maxf(xc, xc - sx * 0.9), ry, ye, minf(dc, dc - sd * 0.9), maxf(dc, dc - sd * 0.9), "edge", 3.0)
	# the entablature (flush with the corner piers) and a thin lighter cornice lip
	lbox(fp[0] - 1.0, fp[1] + 1.0, ye, y1 - 1.0, fp[2] - 1.0, fp[3] + 1.0, "wall", 1.2)
	lbox(fp[0] - 1.6, fp[1] + 1.6, y1 - 1.0, y1, fp[2] - 1.6, fp[3] + 1.6, "edge", 3.0)
	# the frieze: a fan (palmette) over every pane, washed warm from below
	for f in 4:
		for k in range(-1, 2):
			_fan_relief(f, e + 1.0, k * pitch, ye + 0.35, 4.6, 5, 128.0, 0.0, 0.45)
	# the brass inlay: one thin continuous lit line under the cornice lip, all round
	_lit_ring(e + 1.0, y1 - 1.3, y1 - 1.04, 0.12)
	# the blunt stepped roof: three low setbacks, a small fan cresting on each side of the middle step
	var steps := [[10.5, 0.0, 2.0], [8.0, 2.0, 3.6], [6.0, 3.6, Plan.PENT_ROOF_H]]
	for st in steps:
		var h: float = st[0]
		lbox(pc.x - h, pc.x + h, y1 + float(st[1]), y1 + float(st[2]), pc.y - h, pc.y + h, "pier" if h < 9.0 else "edge", 3.0)
	for f in 4:
		_fan_relief(f, 8.0, 0.0, y1 + 2.0, 3.6, 5, 120.0, 0.0, 0.7)
	_statue()


## One lit pane on side f, centred at s = sc, half width hw, y0..y1 (just in front of the core).
func _pane(f: int, sc: float, hw: float, y0: float, y1: float, n3: Vector3, extra: Dictionary) -> void:
	var st := {"color": Plan.LIT, "cols": 2, "rows": 4, "bar": 0.018, "intensity": 0.95, "bottom_boost": 0.45, "top_dim": 0.4, "mullion": 0.2}
	st.merge(extra, true)
	wquad(_fw(f, sc - hw, 0.05, y0), _fw(f, sc + hw, 0.05, y0), _fw(f, sc + hw, 0.05, y1), _fw(f, sc - hw, 0.05, y1), n3, st)


# =====================================================================================
# the crown piece: a winged herald holding up a lit globe, layered flat cut-outs
# =====================================================================================
# Figure coordinates: x across (east), y up from the figure's foot, d along north (behind the
# figure is +d: the front looks south). The body is a real square stepped pylon (reads from every
# side), the arms, head and wings are plates in the x-y plane, the wings stacked back in layers.

## A plate in the x-y plane (figure coordinates), from d0 to d1.
func _splate(poly: Array, d0: float, d1: float, lean: float) -> void:
	var pc := Plan.pent_centre()
	var f0 := Plan.statue_y0() + ST_PLINTH
	var fa := PackedVector3Array()
	var fb := PackedVector3Array()
	for q in poly:
		fa.append(W(pc.x + float(q[0]), f0 + float(q[1]), pc.y + d0))
		fb.append(W(pc.x + float(q[0]), f0 + float(q[1]), pc.y + d1))
	b.loft(fa, fb, Callable(self, "statue_col").bind(lean))


func statue_col(p: Vector3, n: Vector3, lean: float) -> Color:
	return _warm(garg_col(p, n, lean), p, n)


## A box in figure coordinates (lit stone of kind).
func _sbox(hx: float, y0: float, y1: float, d0: float, d1: float, kind: String, x0 := 0.0) -> void:
	var pc := Plan.pent_centre()
	var f0 := Plan.statue_y0() + ST_PLINTH
	lbox(pc.x + x0 - hx, pc.x + x0 + hx, f0 + y0, f0 + y1, pc.y + d0, pc.y + d1, kind, 2.0)


func _statue() -> void:
	var pc := Plan.pent_centre()
	var y0 := Plan.statue_y0()
	# the broad stepped plinth growing out of the roof's top step
	lbox(pc.x - 5.8, pc.x + 5.8, y0, y0 + 1.2, pc.y - 5.8, pc.y + 5.8, "edge", 1.5)
	lbox(pc.x - 4.4, pc.x + 4.4, y0 + 1.2, y0 + ST_PLINTH, pc.y - 4.4, pc.y + 4.4, "pier", 1.5)
	# THE SHELL: two broad stepped fans behind the figure, a quarter disc a side, wide flat blades
	# touching at their roots, each blade a layer further back (thick enough to read edge-on)
	var hub := Vector2(0.0, ST_FAN_HUB)
	var nb: int = ST_FAN.size()
	var half := deg_to_rad(90.0 / nb * 0.5 + 0.6)
	for sx in [-1.0, 1.0]:
		for i in nb:
			var th := deg_to_rad(90.0 / nb * (i + 0.5))
			var l: float = ST_FAN[i]
			var da := Vector2(sx * sin(th - half), cos(th - half))
			var db := Vector2(sx * sin(th + half), cos(th + half))
			var pts: Array = []
			var r0 := 2.2
			var m := 6
			for k in m + 1:
				var q: Vector2 = hub + da * lerpf(r0, l, float(k) / m)
				pts.append([q.x, q.y])
			for k in range(m, -1, -1):
				var q2: Vector2 = hub + db * lerpf(r0, l, float(k) / m)
				pts.append([q2.x, q2.y])
			var d0: float = 2.0 + 0.45 * i
			_splate(pts, d0, d0 + 1.0, 0.3 if i % 2 == 0 else 0.14)
	# the figure: a robe pylon in three steps, a shoulder yoke, neck, a blunt head block
	for t in ST_BODY:
		var hw: float = t[2]
		_sbox(hw, float(t[0]), float(t[1]), -hw * 0.7, hw * 0.7, "pier")
	_sbox(0.7, 0.6, 12.8, -ST_BODY[0][2] * 0.7 - 0.25, -ST_BODY[2][2] * 0.7 + 0.1, "edge")     # the fold panel in front
	_sbox(2.1, 13.5, 15.3, -1.5, 1.5, "edge")
	_sbox(0.6, 15.3, 15.8, -0.6, 0.6, "pier")
	_sbox(1.0, 15.8, 18.6, -1.15, 1.15, "edge")
	# the raised arms, meeting over the head round the globe
	for sx in [-1.0, 1.0]:
		var arm := [[sx * 2.1, 14.4], [sx * 3.0, 15.3], [sx * 1.2, 22.4], [sx * 0.35, 22.4], [sx * 0.35, 21.6]]
		_splate(arm, -0.7, 0.7, 0.5)
	# the lit globe: two crossed octagonal discs and a tight crossed glow
	var gy := y0 + ST_GLOBE[0]
	var gr: float = ST_GLOBE[1]
	var hot := func(_p: Vector3, n: Vector3) -> Color:
		return Plan.LIT_HOT if absf(n.y) < 0.85 else Color("#d8954f")
	for plane in [0, 1]:
		var fa := PackedVector3Array()
		var fb := PackedVector3Array()
		for k in 8:
			var a := TAU * (float(k) + 0.5) / 8.0
			var u := cos(a) * gr
			var v := sin(a) * gr
			if plane == 0:
				fa.append(W(pc.x + u, gy + v, pc.y - 0.5))
				fb.append(W(pc.x + u, gy + v, pc.y + 0.5))
			else:
				fa.append(W(pc.x - 0.5, gy + v, pc.y + u))
				fb.append(W(pc.x + 0.5, gy + v, pc.y + u))
		b.loft(fa, fb, hot)
	halo_glow(W(pc.x, gy, pc.y), 5.0, Color("#f2a865"), 0.42)


## A half sunburst relief standing on side f's plane (plane offset e from the centre): blades
## fanning up from a hub at (sc, yh), radius r, plates from o0 to o1, alternate values.
func _fan_relief(f: int, e: float, sc: float, yh: float, r: float, nb: int, spread: float, o0: float, o1: float) -> void:
	var pc := Plan.pent_centre()
	var half := deg_to_rad(spread / nb * 0.5 - 1.2)
	for i in nb:
		var th := deg_to_rad(-spread * 0.5 + spread / nb * (i + 0.5))
		var l: float = r * (1.0 - 0.12 * absf(float(i) - (nb - 1) * 0.5) / maxf((nb - 1) * 0.5, 1.0))
		var da := Vector2(sin(th - half), cos(th - half))
		var db := Vector2(sin(th + half), cos(th + half))
		var poly := [Vector2(sc, yh) + da * 0.6, Vector2(sc, yh) + da * (l * 0.5), Vector2(sc, yh) + da * l,
			Vector2(sc, yh) + db * l, Vector2(sc, yh) + db * (l * 0.5), Vector2(sc, yh) + db * 0.6]
		var fa := PackedVector3Array()
		var fb := PackedVector3Array()
		for q in poly:
			var a := _fqe(f, e, q.x, o1)
			var c := _fqe(f, e, q.x, o0)
			fa.append(W(a.x, q.y, a.y))
			fb.append(W(c.x, q.y, c.y))
		b.loft(fa, fb, Callable(self, "statue_col").bind(0.32 if i % 2 == 0 else 0.16))


## Like _fq, for a plane at e from the pavilion's centre.
static func _fqe(f: int, e: float, s: float, o: float) -> Vector2:
	return Plan.pent_centre() + _fr(f) * s + _fn(f) * (e + o)


## A thin continuous lit line (brass inlay) round the pavilion: a closed ring of four slim boxes.
func _lit_ring(e: float, y0: float, y1: float, t: float) -> void:
	var pc := Plan.pent_centre()
	var sh := func(_p: Vector3, n: Vector3) -> Color:
		return Plan.LIT_HOT if absf(n.y) < 0.5 else Color("#c98a4c")
	b.box_d(pc.x - e - t, pc.x + e + t, y0, y1, pc.y - e - t, pc.y - e, sh)
	b.box_d(pc.x - e - t, pc.x + e + t, y0, y1, pc.y + e, pc.y + e + t, sh)
	b.box_d(pc.x - e - t, pc.x - e, y0, y1, pc.y - e, pc.y + e, sh)
	b.box_d(pc.x + e, pc.x + e + t, y0, y1, pc.y - e, pc.y + e, sh)
