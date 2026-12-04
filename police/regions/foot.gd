extends RefCounted
## Scene "police", part "foot": ground_y() .. podium_y() (L3), the corner yards on the podium roof
## and the add-ons that reach out of the lot (sally port apron, coroner's dock, prisoner bridge).
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).
##
## FORM
##   ROOT + CUSTODY (ground .. L2, half HALF_CUSTODY): one blind block. Per face four massive
##   buttress fins (FINS, FIN_W wide, FIN_OUT proud) from the ground to L2; they carry on, at the
##   same places, up the forensics block (L2 .. L3, half HALF_LAB, one setback) to the podium roof.
##   Corners carry the kit's lighter edge strips.
##   EAST / WEST: the cell tiers as three groups of four tall dark slits (SLIT_W x L1+20 .. L1+70,
##   SLIT_DEEP deep, dark glass at the back); one slit per face shows a dim warm line.
##   NORTH (rear): THE SALLY PORT, a SALLY_W x SALLY_H mouth GATE_DEEP deep, glowing from its
##   back, under a cantilevered hood slab, an apron (APRON_OUT) with a solid parapet on its open
##   edges (opening in the middle of the outer edge) and two blunt lamp pylons at the opening.
##   Straight above, on the forensics block: THE AUTOPSY WINDOW (AUTOPSY_WIN_W, L2+10 .. L3-10)
##   at the back of a deep splayed reveal. Gate, hood, pylons and window: one composition between
##   the inner pair of fins.
##   WEST: THE CORONER'S DOCK at L1 (DOCK_W x DOCK_OUT ledge, parapet with an opening), one lit
##   door under a short hood; the central slit group stands over it.
##   EAST: THE PRISONER BRIDGE STUB: a full-height slot in the forensics block, the closed box
##   bridge (floor L2+20) coming out of its back, PBRIDGE_OUT beyond the face, ending blind; three
##   dim slits in each side.
##   SOUTH (front): calm. Fins, and on the forensics block a group of four tall narrow strips in
##   recesses on the axis, two lit.
##   PODIUM ROOF (L3): closed over the whole forensics block. In each corner yard (|x|, |d| > 30) a
##   pitched slab (a wedge, DEEP on top) rising toward the axis; on the two north yards a bundle of
##   three blunt flat-topped laboratory stacks (up to YARD_H). Nothing lit up there.
## LIGHT (painted, tower/light.gd area sources, faces subdivided near a source): the gate (its
##   mouth, the apron floor, the hood's soffit), the pylon lamps (the apron round their feet), the
##   autopsy window (its reveal cheeks, sill and soffit), the coroner's door (its reveal, the dock,
##   the hood), the two lit south strips (their cheeks and sill), the bridge slits (dim), two dim
##   cell slits. Everything else is unlit stone with the shared gradient.
## KEEP-OUTS: the core |x|, |d| <= 30 and the wings Plan.wing_rect(side) above podium_y() (body's).

const Plan = preload("res://police/plan.gd")
const PKit = preload("res://police/kit.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")

const FINS := [-50.0, -26.0, 26.0, 50.0]   ## fin centres along every face
const FIN_W := 6.0
const FIN_OUT := 2.0                       ## proud of the face (custody 58 + 2 = 60: in the lot)
const SLIT_W := 1.2
const SLIT_PITCH := 3.2
const SLIT_Y0 := 20.0                      ## above custody_y()
const SLIT_Y1 := 70.0
const SLIT_DEEP := 3.0
const SLIT_GROUPS := [-38.0, 0.0, 38.0]
const GATE_DEEP := 8.0
const HOOD_Y := 15.5                       ## underside of the sally port hood above L1
const HOOD_T := 4.5
const HOOD_OUT := 8.0
const APRON_HALF := 23.0                   ## the apron spans between the inner fins
const APRON_T := 3.0
const PARAPET_H := 1.1
const PARAPET_T := 0.6
const OPENING_HALF := 12.0                 ## the craft opening in the apron's outer edge
const PYLON_W := 2.0
const PYLON_H := 17.0                      ## the shaft; then the lamp head and a cap
const LAMP_H := 2.5
const REVEAL_DEEP := 4.0                   ## the autopsy window's splayed reveal
const REVEAL_SPLAY := 4.0
const DOOR_W := 6.0
const DOOR_H := 10.0
const DOOR_DEEP := 2.0
const DOCK_HOOD_Y := 16.0           ## = the portal's head
const PORTAL_HALF := 7.0                   ## the coroner's door sits in a shallow portal ...
const PORTAL_DEEP := 3.0                   ## ... (nested reveals)
const CHANNEL_HALF := 19.0                 ## the shallow channel from the sally port hood up to L2
const CHANNEL_DEEP := 1.5
const DOCK_HOOD_OUT := 7.0
const DOCK_OPENING_HALF := 5.0
const SLOT_HALF := 7.5                     ## the bridge slot in the east face of the lab block
const SLOT_DEEP := 3.0
const SLOT_TOP := 4.0                      ## lintel left under the podium roof
const STRIPS := [-10.5, -3.5, 3.5, 10.5]   ## south strips (x), the lit ones below
const STRIPS_LIT := [-3.5, 10.5]
const STRIP_W := 2.0
const STRIP_DEEP := 1.5
const YARD_IN := 30.0                      ## the yards: HALF_CORE .. HALF_LAB in x and d
const YARD_LOW := 8.0                      ## the pitched slab's height at the outer edge ...
const YARD_HIGH := 34.0                    ## ... and at the edge toward the axis
const STACKS := [[47.0, 47.0, 3.0, 70.0], [39.5, 49.0, 2.5, 52.0], [48.5, 37.5, 2.5, 40.0]]   ## [x, d, half, h] (north-east; mirrored)

## Figures for police/actors/foot_people.gd: [x, y, d, yaw (rad)]: three on the apron, one at the
## coroner's door.
const FIGURES := [[-5.5, 0.0, 61.5, 1.2], [-4.2, 0.0, 62.6, -2.2], [6.5, 0.0, 63.4, 2.9], [-60.6, 0.0, 1.8, -1.57]]

enum {K_WALL, K_PIER, K_DEEP, K_GLASS, K_EDGE}

var b
var k
var srcs: Array = []
var cuts: Array = []


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0              # the open world fogs it like every building; the design scene has no fog
	k = PKit.new(b)
	for s in Plan.stone_lift():
		cuts.append(float(s[0]))
	_sources()
	_blocks()
	_fins()
	_north()
	_west()
	_east()
	_south()
	_slits()
	_roof()


# ---------------------------------------------------------------------------------------------
# light sources (all defined before any geometry: colours are computed when a face is emitted)

func _sources() -> void:
	var y1 := Plan.custody_y()
	var h := Plan.HALF_CUSTODY
	var hl := Plan.HALF_LAB
	var nn := Plan.side_n("n")
	var nw := Plan.side_n("w")
	# the sally port: the glowing back of the mouth, and the glow leaving the mouth's opening
	srcs.append(Light.area(_W(0, y1 + Plan.SALLY_H * 0.5, h - GATE_DEEP + 0.1), nn, Vector3(Plan.SALLY_W * 0.5, 0, 0), Vector3(0, Plan.SALLY_H * 0.5, 0), 1.5, 8.0))
	srcs.append(Light.area(_W(0, y1 + Plan.SALLY_H * 0.45, h), nn, Vector3(Plan.SALLY_W * 0.5, 0, 0), Vector3(0, Plan.SALLY_H * 0.45, 0), 0.8, 6.5, Vector2(0.6, 0.3), 0.35))
	# the pylon lamps, shining down and out
	for sx in [-1.0, 1.0]:
		var c := _W(sx * (OPENING_HALF + PYLON_W * 0.5), y1 + PYLON_H, h + Plan.APRON_OUT - PYLON_W * 0.5)
		srcs.append(Light.area(c, Vector3(0, -1, 0), Vector3(PYLON_W * 0.5, 0, 0), Vector3(0, 0, PYLON_W * 0.5), 0.9, 3.5, Vector2.ZERO, 0.15))
	# the autopsy window at the back of its reveal
	var wy0 := Plan.lab_y() + 10.0
	var wy1 := Plan.podium_y() - 10.0
	srcs.append(Light.area(_W(0, (wy0 + wy1) * 0.5, hl - REVEAL_DEEP + 0.1), nn, Vector3(Plan.AUTOPSY_WIN_W * 0.5, 0, 0), Vector3(0, (wy1 - wy0) * 0.5, 0), 1.2, 7.0, Vector2(0.5, 0.6), 0.5))
	# the coroner's door, its back and its opening
	var hp := h - PORTAL_DEEP
	srcs.append(Light.area(_W(-(hp - DOOR_DEEP + 0.1), y1 + DOOR_H * 0.5, 0), nw, Vector3(0, 0, DOOR_W * 0.5), Vector3(0, DOOR_H * 0.5, 0), 1.3, 4.5))
	srcs.append(Light.area(_W(-hp, y1 + DOOR_H * 0.45, 0), nw, Vector3(0, 0, DOOR_W * 0.5), Vector3(0, DOOR_H * 0.45, 0), 0.8, 5.5, Vector2(0.6, 0.3), 0.35))
	# the lit south strips
	var ns := Plan.side_n("s")
	for x in STRIPS_LIT:
		srcs.append(Light.area(_W(x, (Plan.lab_y() + 8.0 + Plan.podium_y() - 8.0) * 0.5, -(hl - STRIP_DEEP + 0.1)), ns, Vector3(STRIP_W * 0.5, 0, 0), Vector3(0, (Plan.podium_y() - Plan.lab_y() - 16.0) * 0.5, 0), 0.9, 2.2, Vector2(0.8, 1.0)))
	# the bridge's slits (dim) on both sides
	for sd in [-1.0, 1.0]:
		for x in _bridge_slits():
			srcs.append(Light.area(_W(x, Plan.lab_y() + 20.0 + Plan.PBRIDGE_H * 0.5, sd * Plan.PBRIDGE_W * 0.5), Vector3(0, 0, -sd), Vector3(0.45, 0, 0), Vector3(0, 2.5, 0), 0.4, 1.6))
	# two dim cell slits
	for dl in _dim_slits():
		var side: String = dl[0]
		var a: float = dl[1]
		srcs.append(Light.area(_p(side, h - SLIT_DEEP + 0.1, a, y1 + (SLIT_Y0 + SLIT_Y1) * 0.5), Plan.side_n(side), _t(side) * 0.15, Vector3(0, (SLIT_Y1 - SLIT_Y0) * 0.5, 0), 0.5, 1.4, Vector2(1.0, 1.0)))


func _bridge_slits() -> Array:
	var x0 := Plan.HALF_LAB
	return [x0 + 3.0, x0 + 6.0, x0 + 9.0]


func _dim_slits() -> Array:
	return [["w", -38.0 - SLIT_PITCH * 0.5], ["e", 38.0 + SLIT_PITCH * 0.5]]


# ---------------------------------------------------------------------------------------------
# the blocks: root + custody (ground .. L2) and the forensics block (L2 .. L3), faces with holes

func _blocks() -> void:
	var g := Plan.ground_y()
	var y1 := Plan.custody_y()
	var y2 := Plan.lab_y()
	var y3 := Plan.podium_y()
	var h := Plan.HALF_CUSTODY
	var hl := Plan.HALF_LAB
	# root + custody
	var slit_holes: Array = []
	for gc in SLIT_GROUPS:
		for i in 4:
			var a: float = gc + (float(i) - 1.5) * SLIT_PITCH
			slit_holes.append([a - SLIT_W * 0.5, a + SLIT_W * 0.5, y1 + SLIT_Y0, y1 + SLIT_Y1])
	_wall("n", h, -h, h, g, y2, [[-Plan.SALLY_W * 0.5, Plan.SALLY_W * 0.5, y1, y1 + Plan.SALLY_H],
		[-CHANNEL_HALF, CHANNEL_HALF, y1 + HOOD_Y + HOOD_T, y2 - 2.0]])
	_wall("s", h, -h, h, g, y2, [])
	_wall("e", h, -h, h, g, y2, slit_holes)
	var west: Array = slit_holes.duplicate()
	west.append([-PORTAL_HALF, PORTAL_HALF, y1, y1 + DOCK_HOOD_Y])
	_wall("w", h, -h, h, g, y2, west)
	_grid(_W(-h, g, -h), _W(h, g, -h), _W(h, g, h), _W(-h, g, h), Kit.N_DOWN, K_DEEP)
	_grid(_W(-h, y2, -h), _W(h, y2, -h), _W(h, y2, h), _W(-h, y2, h), Kit.N_UP, K_DEEP)
	# forensics block
	var wy0 := y2 + 10.0
	var wy1 := y3 - 10.0
	var ww := Plan.AUTOPSY_WIN_W * 0.5
	_wall("n", hl, -hl, hl, y2, y3, [[-ww - REVEAL_SPLAY, ww + REVEAL_SPLAY, wy0 - REVEAL_SPLAY, wy1 + REVEAL_SPLAY]])
	var strip_holes: Array = []
	for x in STRIPS:
		strip_holes.append([x - STRIP_W * 0.5, x + STRIP_W * 0.5, y2 + 8.0, y3 - 8.0])
	_wall("s", hl, -hl, hl, y2, y3, strip_holes)
	_wall("e", hl, -hl, hl, y2, y3, [[-SLOT_HALF, SLOT_HALF, y2, y3 - SLOT_TOP]])
	_wall("w", hl, -hl, hl, y2, y3, [])
	_grid(_W(-hl, y3, -hl), _W(hl, y3, -hl), _W(hl, y3, hl), _W(-hl, y3, hl), Kit.N_UP, K_DEEP)
	# the lighter corner strips
	for c in [[h, g, y2], [hl, y2, y3]]:
		var hh: float = c[0]
		for sx in [-1.0, 1.0]:
			for sd in [-1.0, 1.0]:
				var xa: float = sx * (hh - PKit.EDGE_W)
				var xb: float = sx * (hh + PKit.EDGE_O)
				var da: float = sd * (hh - PKit.EDGE_W)
				var db: float = sd * (hh + PKit.EDGE_O)
				_box(minf(xa, xb), maxf(xa, xb), c[1], c[2], minf(da, db), maxf(da, db), K_EDGE)


func _fins() -> void:
	var g := Plan.ground_y()
	var y2 := Plan.lab_y()
	var y3 := Plan.podium_y()
	for side in Plan.SIDES:
		for a in FINS:
			_fin(side, Plan.HALF_CUSTODY, a, g, y2)
			_fin(side, Plan.HALF_LAB, a, y2, y3)


func _fin(side: String, o: float, a: float, y0: float, y1: float) -> void:
	var p0 := _p(side, o, a - FIN_W * 0.5, y0)
	var p1 := _p(side, o + FIN_OUT, a + FIN_W * 0.5, y1)
	_box(minf(p0.x, p1.x), maxf(p0.x, p1.x), y0, y1, minf(-p0.z, -p1.z), maxf(-p0.z, -p1.z), K_PIER)


# ---------------------------------------------------------------------------------------------
# NORTH: the sally port and the autopsy window

func _north() -> void:
	var y1 := Plan.custody_y()
	var h := Plan.HALF_CUSTODY
	var hw := Plan.SALLY_W * 0.5
	# the mouth
	_recess("n", h, -hw, hw, y1, y1 + Plan.SALLY_H, GATE_DEEP, K_DEEP)
	_lit_pane(_W(-hw, y1, h - GATE_DEEP + 0.06), _W(hw, y1, h - GATE_DEEP + 0.06), Plan.SALLY_H, Plan.side_n("n"),
		{"color": Plan.LIT, "cols": 4, "rows": 1, "bar": 0.006, "intensity": 1.1, "bottom_boost": 0.45, "top_dim": 0.25, "mullion": 0.35, "fog": 0.0})
	# the channel tying the hood to the autopsy window
	_recess("n", h, -CHANNEL_HALF, CHANNEL_HALF, y1 + HOOD_Y + HOOD_T, Plan.lab_y() - 2.0, CHANNEL_DEEP, K_WALL)
	# the hood slab
	_box(-APRON_HALF, APRON_HALF, y1 + HOOD_Y, y1 + HOOD_Y + HOOD_T, h, h + HOOD_OUT, K_WALL)
	# the apron, its parapet and the pylons
	var out := h + Plan.APRON_OUT
	_box(-APRON_HALF, APRON_HALF, y1 - APRON_T, y1, h, out, K_WALL)
	for sx in [-1.0, 1.0]:
		var xo: float = sx * APRON_HALF
		var xi: float = sx * (APRON_HALF - PARAPET_T)
		_box(minf(xo, xi), maxf(xo, xi), y1, y1 + PARAPET_H, h + FIN_OUT, out, K_WALL)
		var xp: float = sx * (OPENING_HALF + PYLON_W)
		_box(minf(xp, xi), maxf(xp, xi), y1, y1 + PARAPET_H, out - PARAPET_T, out, K_WALL)
		# pylon: shaft, lamp head, cap
		var xa: float = sx * OPENING_HALF
		var xb: float = sx * (OPENING_HALF + PYLON_W)
		var x0 := minf(xa, xb)
		var x1 := maxf(xa, xb)
		var d0 := out - PYLON_W
		_box(x0, x1, y1, y1 + PYLON_H, d0, out, K_PIER)
		_box(x0 + 0.05, x1 - 0.05, y1 + PYLON_H, y1 + PYLON_H + LAMP_H, d0 + 0.05, out - 0.05, K_DEEP)
		_lamp(x0, x1, y1 + PYLON_H, y1 + PYLON_H + LAMP_H, d0, out)
		_box(x0 - 0.3, x1 + 0.3, y1 + PYLON_H + LAMP_H, y1 + PYLON_H + LAMP_H + 1.0, d0 - 0.3, out + 0.3, K_PIER)
	# the autopsy window in its splayed reveal
	var hl := Plan.HALF_LAB
	var ww := Plan.AUTOPSY_WIN_W * 0.5
	var wy0 := Plan.lab_y() + 10.0
	var wy1 := Plan.podium_y() - 10.0
	_recess("n", hl, -ww, ww, wy0, wy1, REVEAL_DEEP, K_DEEP, REVEAL_SPLAY)
	_lit_pane(_W(-ww, wy0, hl - REVEAL_DEEP + 0.06), _W(ww, wy0, hl - REVEAL_DEEP + 0.06), wy1 - wy0, Plan.side_n("n"),
		{"color": Plan.LIT, "cols": 5, "rows": 3, "bar": 0.004, "intensity": 1.0, "bottom_boost": 0.4, "top_dim": 0.3, "mullion": 0.3, "fog": 0.0})


## A lamp head: lit panes on its four sides and a crossed halo.
func _lamp(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float) -> void:
	var st := {"color": Plan.LIT_HOT, "cols": 1, "rows": 1, "bar": 0.02, "intensity": 1.0, "bottom_boost": 0.2, "top_dim": 0.1, "mullion": 0.2, "fog": 0.0}
	var hgt := y1 - y0
	_lit_pane(_W(x0, y0, d1 + 0.02), _W(x1, y0, d1 + 0.02), hgt, Kit.N_NORTH, st)
	_lit_pane(_W(x1, y0, d0 - 0.02), _W(x0, y0, d0 - 0.02), hgt, Kit.N_SOUTH, st)
	_lit_pane(_W(x1 + 0.02, y0, d1), _W(x1 + 0.02, y0, d0), hgt, Kit.N_EAST, st)
	_lit_pane(_W(x0 - 0.02, y0, d0), _W(x0 - 0.02, y0, d1), hgt, Kit.N_WEST, st)
	var c := _W((x0 + x1) * 0.5, (y0 + y1) * 0.5, (d0 + d1) * 0.5)
	b.glow(c, 3.2, Plan.LIT_HOT, 0.45, 2.0, 1.0)


# ---------------------------------------------------------------------------------------------
# WEST: the coroner's dock

func _west() -> void:
	var y1 := Plan.custody_y()
	var h := Plan.HALF_CUSTODY
	var dw := DOOR_W * 0.5
	var hp := h - PORTAL_DEEP
	_recess("w", h, -PORTAL_HALF, PORTAL_HALF, y1, y1 + DOCK_HOOD_Y, PORTAL_DEEP, K_DEEP, 0.0, true, [[-dw, dw, y1, y1 + DOOR_H]])
	_recess("w", hp, -dw, dw, y1, y1 + DOOR_H, DOOR_DEEP, K_DEEP)
	_lit_pane(_W(-(hp - DOOR_DEEP + 0.06), y1, -dw), _W(-(hp - DOOR_DEEP + 0.06), y1, dw), DOOR_H, Plan.side_n("w"),
		{"color": Plan.LIT, "cols": 2, "rows": 1, "bar": 0.02, "intensity": 1.1, "bottom_boost": 0.4, "top_dim": 0.2, "mullion": 0.3, "fog": 0.0})
	var hd := Plan.DOCK_W * 0.5
	var out := h + Plan.DOCK_OUT
	_box(-out, -h, y1 - 2.5, y1, -hd, hd, K_WALL)
	# hood
	_box(-(h + DOCK_HOOD_OUT), -h, y1 + DOCK_HOOD_Y, y1 + DOCK_HOOD_Y + 3.5, -(PORTAL_HALF + 1.5), PORTAL_HALF + 1.5, K_WALL)
	# parapet: the two short edges and the outer edge with the opening
	for sd in [-1.0, 1.0]:
		var da: float = sd * hd
		var db: float = sd * (hd - PARAPET_T)
		_box(-out, -h, y1, y1 + PARAPET_H, minf(da, db), maxf(da, db), K_WALL)
		var dc: float = sd * DOCK_OPENING_HALF
		_box(-out, -out + PARAPET_T, y1, y1 + PARAPET_H, minf(dc, db), maxf(dc, db), K_WALL)


# ---------------------------------------------------------------------------------------------
# EAST: the slot and the prisoner bridge stub

func _east() -> void:
	var y2 := Plan.lab_y()
	var y3 := Plan.podium_y()
	var hl := Plan.HALF_LAB
	_recess("e", hl, -SLOT_HALF, SLOT_HALF, y2, y3 - SLOT_TOP, SLOT_DEEP, K_DEEP, 0.0, false)
	var x0 := hl - SLOT_DEEP
	var x1 := hl + Plan.PBRIDGE_OUT
	var by0 := y2 + 20.0
	var by1 := by0 + Plan.PBRIDGE_H
	var bw := Plan.PBRIDGE_W * 0.5
	_box(x0, x1, by0, by1, -bw, bw, K_WALL)
	for sd in [-1.0, 1.0]:
		var n := Vector3(0, 0, -sd)
		for x in _bridge_slits():
			var d: float = sd * (bw + 0.04)
			var xa: float = x - 0.45
			var xb: float = x + 0.45
			var pa := _W(xa if sd > 0 else xb, by0 + 1.5, d)
			var pb := _W(xb if sd > 0 else xa, by0 + 1.5, d)
			_lit_pane(pa, pb, 5.0, n, {"color": Plan.LIT, "cols": 1, "rows": 2, "bar": 0.03, "intensity": 0.45, "bottom_boost": 0.2, "top_dim": 0.2, "mullion": 0.3, "fog": 0.0})


# ---------------------------------------------------------------------------------------------
# SOUTH: four tall strips on the forensics block, two lit

func _south() -> void:
	var y2 := Plan.lab_y()
	var y3 := Plan.podium_y()
	var hl := Plan.HALF_LAB
	for x in STRIPS:
		var lit: bool = STRIPS_LIT.has(x)
		_recess("s", hl, x - STRIP_W * 0.5, x + STRIP_W * 0.5, y2 + 8.0, y3 - 8.0, STRIP_DEEP, K_GLASS)
		if lit:
			var dd := -(hl - STRIP_DEEP + 0.06)
			_lit_pane(_W(x + STRIP_W * 0.5, y2 + 8.0, dd), _W(x - STRIP_W * 0.5, y2 + 8.0, dd), y3 - y2 - 16.0, Plan.side_n("s"),
				{"color": Plan.LIT, "cols": 1, "rows": 8, "bar": 0.03, "intensity": 0.95, "bottom_boost": 0.3, "top_dim": 0.25, "mullion": 0.25, "fog": 0.0})


# ---------------------------------------------------------------------------------------------
# EAST / WEST: the cell slits

func _slits() -> void:
	var y1 := Plan.custody_y()
	var h := Plan.HALF_CUSTODY
	var dims := _dim_slits()
	for side in ["e", "w"]:
		for gc in SLIT_GROUPS:
			for i in 4:
				var a: float = gc + (float(i) - 1.5) * SLIT_PITCH
				_recess(side, h, a - SLIT_W * 0.5, a + SLIT_W * 0.5, y1 + SLIT_Y0, y1 + SLIT_Y1, SLIT_DEEP, K_GLASS)
				for dl in dims:
					if dl[0] == side and absf(float(dl[1]) - a) < 0.01:
						var o := h - SLIT_DEEP + 0.06
						var t := _t(side)
						var c := _p(side, o, a, y1 + SLIT_Y0 + 4.0)
						var n := Plan.side_n(side)
						var pa := c - t * 0.15
						var pb := c + t * 0.15
						if (pb - pa).cross(Vector3.UP).dot(n) < 0.0:
							var tmp := pa
							pa = pb
							pb = tmp
						_lit_pane(pa, pb, SLIT_Y1 - SLIT_Y0 - 8.0, n, {"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.55, "bottom_boost": 0.3, "top_dim": 0.4, "mullion": 0.2, "fog": 0.0})


# ---------------------------------------------------------------------------------------------
# THE PODIUM ROOF: pitched slabs in the four corner yards, stacks on the north ones

func _roof() -> void:
	var y3 := Plan.podium_y()
	var hl := Plan.HALF_LAB
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			_wedge(sx, sd * YARD_IN, sd * hl, y3)
			if sd > 0.0:
				for s in STACKS:
					var x: float = sx * float(s[0])
					var d: float = float(s[1])
					var r: float = s[2]
					_box(x - r, x + r, y3, y3 + float(s[3]), d - r, d + r, K_PIER)


## A wedge over x from YARD_IN to HALF_LAB on the side sx, d from da to db: low at the outer
## edge, high toward the axis.
func _wedge(sx: float, da: float, db: float, y0: float) -> void:
	var d0 := minf(da, db)
	var d1 := maxf(da, db)
	var xi: float = sx * YARD_IN
	var xo: float = sx * Plan.HALF_LAB
	var yi := y0 + YARD_HIGH
	var yo := y0 + YARD_LOW
	var ni := Vector3(-sx, 0, 0)
	var no := Vector3(sx, 0, 0)
	_grid(_W(xi, y0, d0), _W(xi, y0, d1), _W(xi, yi, d1), _W(xi, yi, d0), ni, K_WALL)
	_grid(_W(xo, y0, d0), _W(xo, y0, d1), _W(xo, yo, d1), _W(xo, yo, d0), no, K_WALL)
	var top_n := Vector3(sx * (YARD_HIGH - YARD_LOW), absf(xo - xi), 0).normalized()
	_grid(_W(xi, yi, d0), _W(xo, yo, d0), _W(xo, yo, d1), _W(xi, yi, d1), top_n, K_DEEP)
	_grid(_W(xi, y0, d0), _W(xo, y0, d0), _W(xo, y0, d1), _W(xi, y0, d1), Kit.N_DOWN, K_DEEP)
	for e in [[d0, Kit.N_SOUTH], [d1, Kit.N_NORTH]]:
		var d: float = e[0]
		b.poly(PackedVector3Array([_W(xi, y0, d), _W(xo, y0, d), _W(xo, yo, d), _W(xi, yi, d)]), Callable(self, "_col").bind(K_WALL), e[1])


# ---------------------------------------------------------------------------------------------
# helpers

static func _W(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d)


## A point on the face of `side` at distance o from the axis, at a (x for n / s, d for e / w).
static func _p(side: String, o: float, a: float, y: float) -> Vector3:
	match side:
		"n":
			return _W(a, y, o)
		"s":
			return _W(a, y, -o)
		"e":
			return _W(o, y, a)
	return _W(-o, y, a)


## The world direction of increasing a on a face.
static func _t(side: String) -> Vector3:
	if side == "n" or side == "s":
		return Vector3(1, 0, 0)
	return Vector3(0, 0, -1)


## The colour of a face point: the shared stone (DEEP looking up / down) plus the painted light.
func _col(p: Vector3, n: Vector3, kind: int) -> Color:
	var c: Color
	if absf(n.y) > 0.5:
		c = Plan.DEEP
	else:
		match kind:
			K_PIER:
				c = Plan.stone_col(Plan.PIER, p, n)
			K_DEEP:
				c = Plan.stone_col(Plan.DEEP, p, n)
			K_GLASS:
				c = Plan.GLASS_DARK
			K_EDGE:
				c = k.edge_col(p, n)
			_:
				c = Plan.stone_col(Plan.wall_base(n), p, n)
	return Light.lit(c, p, n, srcs)


## The smallest reach of the sources whose light can reach a patch (centre c, radius rad); -1: none.
func _near(c: Vector3, rad: float) -> float:
	var best := -1.0
	for s: Dictionary in srcs:
		var r: float = s["r"]
		var ext: float = (s["u"] as Vector3).length() + (s["v"] as Vector3).length()
		if ((s["c"] as Vector3) - c).length() < rad + ext + Light.CUT_B * r:
			best = r if best < 0.0 else minf(best, r)
	return best


## A planar quad p00 p10 p11 p01, split in pieces of at most 24 m, each subdivided finely where
## a light source reaches it.
func _grid(p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3, n: Vector3, kind: int) -> void:
	var lu := maxf((p10 - p00).length(), (p11 - p01).length())
	var lv := maxf((p01 - p00).length(), (p11 - p10).length())
	var mu := maxi(1, int(ceil(lu / 24.0)))
	var mv := maxi(1, int(ceil(lv / 24.0)))
	var sh := Callable(self, "_col").bind(kind)
	for J in mv:
		for I in mu:
			var q00 := _bl(p00, p10, p11, p01, float(I) / mu, float(J) / mv)
			var q10 := _bl(p00, p10, p11, p01, float(I + 1) / mu, float(J) / mv)
			var q11 := _bl(p00, p10, p11, p01, float(I + 1) / mu, float(J + 1) / mv)
			var q01 := _bl(p00, p10, p11, p01, float(I) / mu, float(J + 1) / mv)
			var c := (q00 + q10 + q11 + q01) * 0.25
			var rad := maxf(maxf((q00 - c).length(), (q10 - c).length()), maxf((q11 - c).length(), (q01 - c).length()))
			var r := _near(c, rad)
			var nu := 1
			var nv := 1
			if r > 0.0:
				var cell := clampf(r * 0.3, 0.4, 2.5)
				nu = clampi(int(ceil(lu / mu / cell)), 1, 64)
				nv = clampi(int(ceil(lv / mv / cell)), 1, 64)
			for j in nv:
				for i in nu:
					var a := _bl(q00, q10, q11, q01, float(i) / nu, float(j) / nv)
					var bb := _bl(q00, q10, q11, q01, float(i + 1) / nu, float(j) / nv)
					var cc := _bl(q00, q10, q11, q01, float(i + 1) / nu, float(j + 1) / nv)
					var dd := _bl(q00, q10, q11, q01, float(i) / nu, float(j + 1) / nv)
					b.quad(a, bb, cc, dd, sh, n)


static func _bl(p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3, u: float, v: float) -> Vector3:
	return p00.lerp(p10, u).lerp(p01.lerp(p11, u), v)


## A vertical rectangle on the face plane of `side` (o from the axis), cut at the gradient stops.
func _vrect(side: String, o: float, a0: float, a1: float, y0: float, y1: float, kind: int) -> void:
	if a1 - a0 < 0.001 or y1 - y0 < 0.001:
		return
	var ys: Array = [y0]
	for c in cuts:
		if c > y0 + 0.05 and c < y1 - 0.05:
			ys.append(c)
	ys.append(y1)
	var n := Plan.side_n(side)
	for i in ys.size() - 1:
		_grid(_p(side, o, a0, ys[i]), _p(side, o, a1, ys[i]), _p(side, o, a1, ys[i + 1]), _p(side, o, a0, ys[i + 1]), n, kind)


## A face of `side` with rectangular holes [a0, a1, y0, y1] (holes must not overlap).
func _wall(side: String, o: float, a0: float, a1: float, y0: float, y1: float, holes: Array, kind := K_WALL) -> void:
	var ys: Array = [y0, y1]
	for hh in holes:
		for v in [float(hh[2]), float(hh[3])]:
			if v > y0 and v < y1 and not ys.has(v):
				ys.append(v)
	ys.sort()
	for i in ys.size() - 1:
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		var cover: Array = []
		for hh in holes:
			if float(hh[2]) <= ya + 0.001 and float(hh[3]) >= yb - 0.001:
				cover.append([float(hh[0]), float(hh[1])])
		cover.sort_custom(func(p, q): return p[0] < q[0])
		var a := a0
		for cv in cover:
			_vrect(side, o, a, cv[0], ya, yb, kind)
			a = maxf(a, cv[1])
		_vrect(side, o, a, a1, ya, yb, kind)


## A recess cut into the face of `side`: the opening a0..a1 x y0..y1 at the back (o - depth),
## widened by `splay` at the face; cheeks, sill and head, and (back) a back wall of `back_kind`.
func _recess(side: String, o: float, a0: float, a1: float, y0: float, y1: float, depth: float, back_kind: int, splay := 0.0, sill := true, back_holes := []) -> void:
	var ob := o - depth
	var t := _t(side)
	var bk := [_p(side, ob, a0, y0), _p(side, ob, a1, y0), _p(side, ob, a1, y1), _p(side, ob, a0, y1)]
	var fr := [_p(side, o, a0 - splay, y0 - splay), _p(side, o, a1 + splay, y0 - splay), _p(side, o, a1 + splay, y1 + splay), _p(side, o, a0 - splay, y1 + splay)]
	if back_holes.is_empty():
		_grid(bk[0], bk[1], bk[2], bk[3], Plan.side_n(side), back_kind)
	else:
		_wall(side, ob, a0, a1, y0, y1, back_holes, back_kind)
	# cheeks (a0: facing +t, a1: facing -t), sill (up), head (down)
	var parts := [[0, 3, t], [1, 2, -t], [0, 1, Vector3.UP], [3, 2, Vector3.DOWN]]
	for pp in parts:
		var i0: int = pp[0]
		var i1: int = pp[1]
		var hint: Vector3 = pp[2]
		if hint == Vector3.UP and not sill:
			continue
		var f0: Vector3 = fr[i0]
		var f1: Vector3 = fr[i1]
		var b0: Vector3 = bk[i0]
		var b1: Vector3 = bk[i1]
		var n := (f0 - b0).cross(b1 - b0).normalized()
		if n.dot(hint) < 0.0:
			n = -n
		_grid(b0, b1, f1, f0, n, K_DEEP)


## A lit pane: bottom edge bl -> br (left to right seen from outside), height h, facing n.
func _lit_pane(bl: Vector3, br: Vector3, h: float, n: Vector3, style: Dictionary) -> void:
	b.view_origin = (bl + br) * 0.5 + n * 1000.0
	var up := Vector3(0, h, 0)
	b.window(bl, br, br + up, bl + up, style)


## Closed box (explicit normals) through the subdividing, lit faces.
func _box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, kind: int) -> void:
	_vrect("n", d1, x0, x1, y0, y1, kind)
	_vrect("s", -d0, x0, x1, y0, y1, kind)
	_vrect("e", x1, d0, d1, y0, y1, kind)
	_vrect("w", -x0, d0, d1, y0, y1, kind)
	_grid(_W(x0, y1, d0), _W(x1, y1, d0), _W(x1, y1, d1), _W(x0, y1, d1), Kit.N_UP, kind)
	_grid(_W(x0, y0, d0), _W(x1, y0, d0), _W(x1, y0, d1), _W(x0, y0, d1), Kit.N_DOWN, kind)
