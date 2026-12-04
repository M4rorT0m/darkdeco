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

## ---- round 2: the detail layer ---------------------------------------------------------------
## The root's plant (ground .. L1): louvres [side, a0, a1, y0, y1, glows], recessed LOUVRE_DEEP;
## two dim furnace glows only (south, east), none on the north.
const LOUVRES := [["s", -9.0, 9.0, -115.0, -45.0, true], ["e", 4.0, 19.0, -125.0, -60.0, true], ["w", -19.0, -4.0, -125.0, -60.0, false]]
const LOUVRE_DEEP := 2.0
const SLAT_PITCH := 2.6
## outfall hoods under the east / west louvres: [side, a0, a1, y of the hood's underside]
const OUTFALLS := [["e", 5.0, 18.0, -147.0], ["w", -18.0, -5.0, -147.0]]
## square ducts [side, a0, a1, y0, y1] (y0 = ground: a long plain run down to the ground)
const DUCTS := [
	["s", -21.6, -19.0, -200.0, -25.0], ["s", -18.4, -15.8, -450.0, -38.0], ["s", -15.2, -12.6, -200.0, -52.0],
	["s", 19.0, 21.6, -200.0, -25.0], ["s", 15.8, 18.4, -450.0, -38.0], ["s", 12.6, 15.2, -200.0, -52.0],
	["e", -20.0, -17.4, -200.0, -30.0], ["e", -16.8, -14.2, -450.0, -44.0], ["e", -13.6, -11.0, -200.0, -22.0], ["e", -10.4, -7.8, -200.0, -58.0],
	["w", 17.4, 20.0, -200.0, -30.0], ["w", 14.2, 16.8, -450.0, -44.0], ["w", 11.0, 13.6, -200.0, -22.0], ["w", 7.8, 10.4, -200.0, -58.0],
	["n", 13.6, 16.2, -200.0, -10.0], ["n", 16.8, 19.4, -450.0, -7.0], ["n", 20.0, 22.4, -200.0, -13.0]]
const DUCT_OUT := 1.5
const COLLAR_YS := [-40.0, -80.0, -120.0, -160.0]
const DRUMS := [["n", -38.0, -62.0], ["n", 38.0, -62.0]]   ## exhaust drums [side, a, y] (dark, no blades)
const DRUM_R := 7.4
## the cabin by the gate, its crates, the barrier, the bollards (x, d on the apron at L1)
const CABIN := [19.0, 22.4, 58.0, 61.2]
const CABIN_H := 3.4
const BOLLARDS := [[-17.9, 59.4], [-17.9, 61.8], [17.9, 59.4], [17.9, 61.8]]
const BARRIER := Vector2(15.1, 64.5)
const RAIL_LIFT := 0.4       ## the house railing: the rail's gap above the parapet ...
const RAIL_T := 0.25         ## ... its thickness ...
const RAIL_W := 0.35         ## ... and width; blocks every RAIL_GAP
const RAIL_GAP := 4.0
const DOCK_LAMP := Vector2(-64.7, 6.3)    ## (x, d) of the dock's lamp standard
const DOCK_LAMP_Y := 4.6

## Figures for police/actors/foot_people.gd: [x, y, d, yaw (rad)]: three on the apron, one at the
## coroner's door.
const FIGURES := [[-5.5, 0.0, 61.5, 1.2], [-4.2, 0.0, 62.6, -2.2], [18.2, 0.0, 62.6, 2.6], [-60.6, 0.0, 1.8, -1.57]]

enum {K_WALL, K_PIER, K_DEEP, K_GLASS, K_EDGE, K_DUCT, K_RAIL}

var b
var k
var srcs: Array = []
var cuts: Array = []
var duct_n := Vector3.ZERO      ## K_DUCT: faces looking this way are PIER fronts, the rest wall stone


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
	# ---- round 2: the detail layer
	_root_plant()
	_custody_detail()
	_apron_detail()
	_dock_detail()
	_bridge_detail()
	_tie()
	_roof_detail()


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
	# round 2: the two dim furnace louvres of the root, the dock lamp
	for lv in LOUVRES:
		if lv[5]:
			var sd: String = lv[0]
			var la: float = (float(lv[1]) + float(lv[2])) * 0.5
			var ly: float = (float(lv[3]) + float(lv[4])) * 0.5
			srcs.append(Light.area(_p(sd, h - LOUVRE_DEEP + 0.1, la, ly), Plan.side_n(sd), _t(sd) * ((float(lv[2]) - float(lv[1])) * 0.5), Vector3(0, (float(lv[4]) - float(lv[3])) * 0.5, 0), 0.45, 2.6, Vector2(0.9, 0.9)))
	srcs.append(Light.area(_W(DOCK_LAMP.x, y1 + DOCK_LAMP_Y, DOCK_LAMP.y), Vector3(0, -1, 0), Vector3(0.35, 0, 0), Vector3(0, 0, 0.35), 0.8, 2.4, Vector2.ZERO, 0.15))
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
	_wall("n", h, -h, h, g, y2, [[-Plan.SALLY_W * 0.5, Plan.SALLY_W * 0.5, y1, y1 + Plan.SALLY_H]] + _root_holes("n"))
	_wall("s", h, -h, h, g, y2, _root_holes("s"))
	_wall("e", h, -h, h, g, y2, slit_holes + _root_holes("e"))
	var west: Array = slit_holes.duplicate()
	west.append([-PORTAL_HALF, PORTAL_HALF, y1, y1 + DOCK_HOOD_Y])
	_wall("w", h, -h, h, g, y2, west + _root_holes("w"))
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
		{"color": Plan.LIT, "cols": 3, "rows": 3, "bar": 0.004, "intensity": 0.9, "bottom_boost": 0.4, "top_dim": 0.5, "mullion": 0.3, "fog": 0.0})


## A lamp head: lit panes on its four sides and a crossed halo.
func _lamp(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, halo := 3.2) -> void:
	var st := {"color": Plan.LIT_HOT, "cols": 1, "rows": 1, "bar": 0.02, "intensity": 1.0, "bottom_boost": 0.2, "top_dim": 0.1, "mullion": 0.2, "fog": 0.0}
	var hgt := y1 - y0
	_lit_pane(_W(x0, y0, d1 + 0.02), _W(x1, y0, d1 + 0.02), hgt, Kit.N_NORTH, st)
	_lit_pane(_W(x1, y0, d0 - 0.02), _W(x0, y0, d0 - 0.02), hgt, Kit.N_SOUTH, st)
	_lit_pane(_W(x1 + 0.02, y0, d1), _W(x1 + 0.02, y0, d0), hgt, Kit.N_EAST, st)
	_lit_pane(_W(x0 - 0.02, y0, d0), _W(x0 - 0.02, y0, d1), hgt, Kit.N_WEST, st)
	var c := _W((x0 + x1) * 0.5, (y0 + y1) * 0.5, (d0 + d1) * 0.5)
	b.glow(c, halo, Plan.LIT_HOT, 0.45, 2.0, 1.0)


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
## ss: the sources to shade with (null = all of them).
func _col(p: Vector3, n: Vector3, kind: int, ss = null) -> Color:
	var c: Color
	if kind == K_RAIL:
		# the house rail: every face leans toward the edge light (a thin light line)
		var nh := Vector3(n.x, 0.0, n.z)
		if nh.length() < 0.1:
			nh = Vector3(0, 0, 1)
		c = Plan.stone_col(Plan.PIER, p, nh.normalized()).lerp(Plan.EDGE, PKit.EDGE_MIX)
	elif absf(n.y) > 0.5:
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
			K_DUCT:
				c = Plan.stone_col(Plan.PIER if n.dot(duct_n) > 0.9 else Plan.wall_base(n), p, n)
			_:
				c = Plan.stone_col(Plan.wall_base(n), p, n)
	return Light.lit(c, p, n, srcs if ss == null else ss)


## The sources whose light can reach a planar patch (centre c, radius rad, normal n), tested
## against each source's rectangle as Light.k_at measures it; conservative, so shading a patch
## with this list equals shading it with all sources. Returns [list, fine]: fine = the smallest
## reach among the sources within CUT_A reaches (where the falloff needs a fine grid), -1 if none.
func _reach(c: Vector3, rad: float, n: Vector3) -> Array:
	var list: Array = []
	var fine := -1.0
	for s: Dictionary in srcs:
		var r: float = s["r"]
		var sc: Vector3 = s["c"]
		var hu: Vector3 = s["u"]
		var hv: Vector3 = s["v"]
		var lu := hu.length()
		var lv := hv.length()
		var ext := lu + lv
		var dist := (sc - c).length()
		if dist >= rad + ext + Light.CUT_B * r:
			continue
		if (c - sc).dot(s["n"] as Vector3) < -rad:
			continue     # the whole patch lies behind the source's plane
		if (sc - c).dot(n) + ext < -Light.WRAP * (dist + rad + ext):
			continue     # the source lies behind the patch's plane: no point of it faces the light
		var q := sc
		if lu > 1e-6:
			q += hu / lu * clampf((c - sc).dot(hu / lu), -lu, lu)
		if lv > 1e-6:
			q += hv / lv * clampf((c - sc).dot(hv / lv), -lv, lv)
		var dq := (q - c).length() - rad
		if dq >= Light.CUT_B * r:
			continue
		list.append(s)
		if dq < Light.CUT_A * r:
			fine = r if fine < 0.0 else minf(fine, r)
	return [list, fine]


const GRID_PIECE := 8.0   ## a face is cut in pieces of at most this size ...
const GRID_SPLIT := 3.0   ## ... and a piece a light reaches is halved again down to this size


## A planar quad p00 p10 p11 p01, cut in pieces; only the pieces a light source reaches are
## subdivided finely, and each piece is shaded with just the sources that reach it.
func _grid(p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3, n: Vector3, kind: int) -> void:
	var lu := maxf((p10 - p00).length(), (p11 - p01).length())
	var lv := maxf((p01 - p00).length(), (p11 - p10).length())
	var mu := maxi(1, int(ceil(lu / GRID_PIECE)))
	var mv := maxi(1, int(ceil(lv / GRID_PIECE)))
	for J in mv:
		for I in mu:
			_piece(_bl(p00, p10, p11, p01, float(I) / mu, float(J) / mv),
					_bl(p00, p10, p11, p01, float(I + 1) / mu, float(J) / mv),
					_bl(p00, p10, p11, p01, float(I + 1) / mu, float(J + 1) / mv),
					_bl(p00, p10, p11, p01, float(I) / mu, float(J + 1) / mv), n, kind)


func _piece(q00: Vector3, q10: Vector3, q11: Vector3, q01: Vector3, n: Vector3, kind: int) -> void:
	var c := (q00 + q10 + q11 + q01) * 0.25
	var rad := maxf(maxf((q00 - c).length(), (q10 - c).length()), maxf((q11 - c).length(), (q01 - c).length()))
	var rr := _reach(c, rad, n)
	var list: Array = rr[0]
	var r: float = rr[1]
	var sh := Callable(self, "_col").bind(kind, list)
	if r <= 0.0:
		b.quad(q00, q10, q11, q01, sh, n)
		return
	var lu := maxf((q10 - q00).length(), (q11 - q01).length())
	var lv := maxf((q01 - q00).length(), (q11 - q10).length())
	var su := 2 if lu > GRID_SPLIT else 1
	var sv := 2 if lv > GRID_SPLIT else 1
	if su * sv > 1:
		for j in sv:
			for i in su:
				_piece(_bl(q00, q10, q11, q01, float(i) / su, float(j) / sv),
						_bl(q00, q10, q11, q01, float(i + 1) / su, float(j) / sv),
						_bl(q00, q10, q11, q01, float(i + 1) / su, float(j + 1) / sv),
						_bl(q00, q10, q11, q01, float(i) / su, float(j + 1) / sv), n, kind)
		return
	var cell := clampf(r * 0.4, 0.6, 2.5)
	var nu := clampi(int(ceil(lu / cell)), 1, 64)
	var nv := clampi(int(ceil(lv / cell)), 1, 64)
	for j in nv:
		for i in nu:
			b.quad(_bl(q00, q10, q11, q01, float(i) / nu, float(j) / nv),
					_bl(q00, q10, q11, q01, float(i + 1) / nu, float(j) / nv),
					_bl(q00, q10, q11, q01, float(i + 1) / nu, float(j + 1) / nv),
					_bl(q00, q10, q11, q01, float(i) / nu, float(j + 1) / nv), sh, n)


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



# =============================================================================================
# ROUND 2: THE DETAIL LAYER (plant on the root, barred bays, the house railing, furniture at the
# apron and the dock, the bridge's collars and bracket, the risers tying gate and window, roof
# plant). Everything closed, blunt, at most 2 m proud of the faces (the lot's +-60 m), except on
# the named add-ons (apron, dock, bridge).

## A box in a face's frame: a0..a1 along the face, y0..y1, o0..o1 = distance from the axis.
func _fb(side: String, a0: float, a1: float, y0: float, y1: float, o0: float, o1: float, kind: int) -> void:
	var p0 := _p(side, o0, a0, y0)
	var p1 := _p(side, o1, a1, y1)
	_box(minf(p0.x, p1.x), maxf(p0.x, p1.x), y0, y1, minf(-p0.z, -p1.z), maxf(-p0.z, -p1.z), kind)


## The root's openings (louvres, outfalls) for _blocks().
func _root_holes(side: String) -> Array:
	var out: Array = []
	for lv in LOUVRES:
		if lv[0] == side:
			out.append([float(lv[1]), float(lv[2]), float(lv[3]), float(lv[4])])
	for of in OUTFALLS:
		if of[0] == side:
			out.append([float(of[1]) + 1.0, float(of[2]) - 1.0, float(of[3]) - 5.0, float(of[3])])
	return out


func _root_plant() -> void:
	for lv in LOUVRES:
		_louvre(lv)
	for of in OUTFALLS:
		_outfall(of)
	for dc in DUCTS:
		_duct(dc[0], dc[1], dc[2], dc[3], dc[4])
	for dr in DRUMS:
		_drum(dr[0], dr[1], dr[2])
	_tank("s", 0.0, -185.0, -150.0)


## A recessed louvre panel: deep horizontal slats in a plain raised frame; a glowing one has a
## dim warm back (a furnace behind it) that warms the slats.
func _louvre(lv: Array) -> void:
	var side: String = lv[0]
	var a0: float = lv[1]
	var a1: float = lv[2]
	var y0: float = lv[3]
	var y1: float = lv[4]
	var h := Plan.HALF_CUSTODY
	var ob := h - LOUVRE_DEEP
	_recess(side, h, a0, a1, y0, y1, LOUVRE_DEEP, K_DEEP)
	if lv[5]:
		_lit_pane(_p(side, ob + 0.06, a0, y0), _p(side, ob + 0.06, a1, y0), y1 - y0, Plan.side_n(side),
			{"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.13, "bottom_boost": 0.7, "top_dim": 0.8, "mullion": 0.2, "fog": 0.0})
	var y := y0 + 1.3
	while y + 1.1 < y1:
		_fb(side, a0, a1, y, y + 1.1, ob + 0.25, h - 0.2, K_PIER)
		y += SLAT_PITCH
	var f := 1.4
	_fb(side, a0 - f, a1 + f, y1, y1 + f, h, h + 0.6, K_WALL)
	_fb(side, a0 - f, a1 + f, y0 - f, y0, h, h + 0.6, K_WALL)
	_fb(side, a0 - f, a0, y0, y1, h, h + 0.6, K_WALL)
	_fb(side, a1, a1 + f, y0, y1, h, h + 0.6, K_WALL)


## An outfall: a dark opening under a heavy hood slab.
func _outfall(of: Array) -> void:
	var side: String = of[0]
	var a0: float = of[1]
	var a1: float = of[2]
	var y: float = of[3]
	var h := Plan.HALF_CUSTODY
	_recess(side, h, a0 + 1.0, a1 - 1.0, y - 5.0, y, 1.5, K_DEEP)
	duct_n = Plan.side_n(side)
	_fb(side, a0, a1, y, y + 3.0, h, h + 2.0, K_DUCT)
	_fb(side, a0 + 0.6, a1 - 0.6, y + 3.0, y + 4.0, h, h + 1.2, K_DUCT)


## A square duct standing on the face: collars every 40 m (above y -200), a blunt stepped head,
## a plinth where it does not run down to the ground, light strips on its front edges.
func _duct(side: String, a0: float, a1: float, y0: float, y1: float) -> void:
	var h := Plan.HALF_CUSTODY
	duct_n = Plan.side_n(side)
	var o1 := h + DUCT_OUT
	_fb(side, a0, a1, y0, y1, h, o1, K_DUCT)
	_fb(side, a0, a0 + 0.3, y0, y1, o1, o1 + 0.05, K_EDGE)
	_fb(side, a1 - 0.3, a1, y0, y1, o1, o1 + 0.05, K_EDGE)
	for cy in COLLAR_YS:
		if cy > y0 + 4.0 and cy < y1 - 4.0:
			_fb(side, a0 - 0.4, a1 + 0.4, cy - 1.2, cy + 1.2, h, o1 + 0.4, K_DUCT)
	_fb(side, a0 - 0.4, a1 + 0.4, y1, y1 + 1.6, h, o1 + 0.4, K_DUCT)
	_fb(side, a0, a1, y1 + 1.6, y1 + 2.2, h, o1, K_DUCT)
	if y0 > Plan.ground_y() + 1.0:
		_fb(side, a0 - 0.4, a1 + 0.4, y0 - 1.6, y0, h, o1 + 0.4, K_DUCT)


## A plain round exhaust drum: a stepped square housing, a heavy round rim, a recessed dark disc
## and a blunt square hub. No blades.
func _drum(side: String, a: float, y: float) -> void:
	var h := Plan.HALF_CUSTODY
	var n := Plan.side_n(side)
	var t := _t(side)
	duct_n = n
	_fb(side, a - 8.9, a + 8.9, y - 8.9, y + 8.9, h, h + 0.8, K_DUCT)
	_fb(side, a - 8.2, a + 8.2, y - 8.2, y + 8.2, h, h + 1.4, K_DUCT)
	var r0 := DRUM_R
	var r1 := DRUM_R - 1.1
	var oa := h + 1.4
	var ob := h + 2.0
	var od := h + 1.46
	var segs := 28
	var disc := PackedVector3Array()
	var shp := Callable(self, "_col").bind(K_PIER)
	var shd := Callable(self, "_col").bind(K_DEEP)
	for i in segs:
		var t0 := TAU * float(i) / segs
		var t1 := TAU * float(i + 1) / segs
		var c0 := Vector2(cos(t0), sin(t0))
		var c1 := Vector2(cos(t1), sin(t1))
		var rad := (t * cos((t0 + t1) * 0.5) + Vector3.UP * sin((t0 + t1) * 0.5)).normalized()
		# the rim's outer wall, its front ring, the inner wall down to the disc
		b.quad(_p(side, oa, a + c0.x * r0, y + c0.y * r0), _p(side, oa, a + c1.x * r0, y + c1.y * r0), _p(side, ob, a + c1.x * r0, y + c1.y * r0), _p(side, ob, a + c0.x * r0, y + c0.y * r0), shp, rad)
		b.quad(_p(side, ob, a + c0.x * r0, y + c0.y * r0), _p(side, ob, a + c1.x * r0, y + c1.y * r0), _p(side, ob, a + c1.x * r1, y + c1.y * r1), _p(side, ob, a + c0.x * r1, y + c0.y * r1), shp, n)
		b.quad(_p(side, od, a + c0.x * r1, y + c0.y * r1), _p(side, od, a + c1.x * r1, y + c1.y * r1), _p(side, ob, a + c1.x * r1, y + c1.y * r1), _p(side, ob, a + c0.x * r1, y + c0.y * r1), shd, -rad)
		disc.append(_p(side, od, a + c0.x * r1, y + c0.y * r1))
	b.poly(disc, Plan.GLASS_DARK, n)
	_fb(side, a - 1.6, a + 1.6, y - 1.6, y + 1.6, h, h + 2.0, K_PIER)


## A ribbed tank drum hugging the face: a flat half-octagon in plan, three ribs, plinth and cap.
func _tank(side: String, a: float, y0: float, y1: float) -> void:
	var h := Plan.HALF_CUSTODY
	duct_n = Plan.side_n(side)
	var prof := [Vector2(-9.0, 0.0), Vector2(-8.0, 1.0), Vector2(-6.0, 1.5), Vector2(6.0, 1.5), Vector2(8.0, 1.0), Vector2(9.0, 0.0)]
	_prism(side, a, prof, y0, y1, K_DUCT)
	var rib := [Vector2(-9.4, 0.0), Vector2(-8.4, 1.4), Vector2(-6.2, 1.9), Vector2(6.2, 1.9), Vector2(8.4, 1.4), Vector2(9.4, 0.0)]
	for ry in [y0 + 6.0, (y0 + y1) * 0.5, y1 - 6.0]:
		_prism(side, a, rib, ry - 0.7, ry + 0.7, K_PIER)
	_fb(side, a - 10.0, a + 10.0, y0 - 3.0, y0, h, h + 2.0, K_DUCT)
	_fb(side, a - 9.6, a + 9.6, y1, y1 + 1.2, h, h + 1.7, K_DUCT)


## A vertical prism on the face: profile points (a offset, out from the face), y0..y1, closed.
func _prism(side: String, a: float, prof: Array, y0: float, y1: float, kind: int) -> void:
	var h := Plan.HALF_CUSTODY
	var sh := Callable(self, "_col").bind(kind)
	var cen := Vector2.ZERO
	for q: Vector2 in prof:
		cen += q
	cen /= prof.size()
	var top := PackedVector3Array()
	var bot := PackedVector3Array()
	for i in prof.size():
		var q0: Vector2 = prof[i]
		var q1: Vector2 = prof[(i + 1) % prof.size()]
		top.append(_p(side, h + q0.y, a + q0.x, y1))
		bot.append(_p(side, h + q0.y, a + q0.x, y0))
		if i == prof.size() - 1:
			continue     # the back (on the wall) is not drawn
		var p0 := _p(side, h + q0.y, a + q0.x, y0)
		var p1 := _p(side, h + q1.y, a + q1.x, y0)
		var e := p1 - p0
		var nn := e.cross(Vector3.UP).normalized()
		var mid := (q0 + q1) * 0.5
		var mw := _p(side, h + mid.y, a + mid.x, y0) - _p(side, h + cen.y, a + cen.x, y0)
		if nn.dot(mw) < 0.0:
			nn = -nn
		b.quad(p0, p1, p1 + Vector3(0, y1 - y0, 0), p0 + Vector3(0, y1 - y0, 0), sh, nn)
	b.poly(top, Plan.DEEP, Vector3.UP)
	b.poly(bot, Plan.DEEP, Vector3.DOWN)


# ---------------------------------------------------------------------------------------------
# the custody block: barred bays (hood + sill per slit group), the shadow joint, the hoist beam

func _custody_detail() -> void:
	var y1 := Plan.custody_y()
	var h := Plan.HALF_CUSTODY
	for side in ["e", "w"]:
		for gc in SLIT_GROUPS:
			_fb(side, gc - 6.6, gc + 6.6, y1 + SLIT_Y1 + 0.8, y1 + SLIT_Y1 + 2.4, h, h + 1.6, K_WALL)
			_fb(side, gc - 6.2, gc + 6.2, y1 + SLIT_Y0 - 2.0, y1 + SLIT_Y0 - 0.8, h, h + 1.2, K_WALL)
	# one shadow joint round the block at L1 + 40 (interrupted by the barred bays)
	var jy := y1 + 40.0
	for side in Plan.SIDES:
		var cuts_a: Array = []
		if side == "e" or side == "w":
			for gc in SLIT_GROUPS:
				cuts_a.append([gc - 7.0, gc + 7.0])
		var a := -h
		for c in cuts_a:
			_vrect(side, h + 0.02, a, c[0], jy - 0.15, jy + 0.15, K_DEEP)
			a = c[1]
		_vrect(side, h + 0.02, a, h, jy - 0.15, jy + 0.15, K_DEEP)
		for fa in FINS:
			_vrect(side, h + FIN_OUT + 0.02, fa - FIN_W * 0.5, fa + FIN_W * 0.5, jy - 0.15, jy + 0.15, K_DEEP)
	# the hoist beam over the coroner's door, its block
	_box(-(h + 9.0), -h, y1 + 22.0, y1 + 23.6, -0.6, 0.6, K_PIER)
	_box(-(h + 8.5), -(h + 7.1), y1 + 19.6, y1 + 22.0, -0.75, 0.75, K_WALL)


# ---------------------------------------------------------------------------------------------
# the house railing: a rail on blocks above a parapet whose centre line runs along pts (x, d)

func _rail(pts: Array, ytop: float) -> void:
	var ya := ytop + RAIL_LIFT
	var yb := ya + RAIL_T
	var n := pts.size()
	for i in n - 1:
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[i + 1]
		var L := p.distance_to(q)
		var dir := (q - p) / L
		var e0 := p - dir * (RAIL_W * 0.5 if i > 0 else 0.0)
		var e1 := q + dir * (RAIL_W * 0.5 if i < n - 2 else 0.0)
		_pbox(e0, e1, RAIL_W, ya, yb, K_RAIL)
		var m := maxi(1, int(round(L / RAIL_GAP)))
		for j in m + 1:
			if j == 0 and i > 0:
				continue
			var s := clampf(L * float(j) / m, 0.25, L - 0.25)
			var c := p + dir * s
			_pbox(c - dir * 0.25, c + dir * 0.25, 0.4, ytop, ya, K_WALL)


## An axis-aligned bar from e0 to e1 in plan, w wide.
func _pbox(e0: Vector2, e1: Vector2, w: float, y0: float, y1: float, kind: int) -> void:
	if absf(e1.x - e0.x) >= absf(e1.y - e0.y):
		_box(minf(e0.x, e1.x), maxf(e0.x, e1.x), y0, y1, e0.y - w * 0.5, e0.y + w * 0.5, kind)
	else:
		_box(e0.x - w * 0.5, e0.x + w * 0.5, y0, y1, minf(e0.y, e1.y), maxf(e0.y, e1.y), kind)


# ---------------------------------------------------------------------------------------------
# THE APRON: railing, guard cabin, bollards, barrier, crates; the stepped bracket under it

func _apron_detail() -> void:
	var y1 := Plan.custody_y()
	var h := Plan.HALF_CUSTODY
	var out := h + Plan.APRON_OUT
	var pt := y1 + PARAPET_H
	for sx in [-1.0, 1.0]:
		var xs: float = sx * (APRON_HALF - PARAPET_T * 0.5)
		var dn := out - PARAPET_T * 0.5
		_rail([Vector2(xs, h + FIN_OUT), Vector2(xs, dn), Vector2(sx * (OPENING_HALF + PYLON_W), dn)], pt)
	# the stepped bracket under the apron
	_box(-10.0, 10.0, y1 - 7.0, y1 - APRON_T, h, h + 7.0, K_WALL)
	_box(-8.5, 8.5, y1 - 13.0, y1 - 7.0, h, h + 4.0, K_WALL)
	_box(-7.0, 7.0, y1 - 21.0, y1 - 13.0, h, h + 2.0, K_WALL)
	# the guard cabin beside the gate: a blunt box, a dark glass slot, one small lit pane
	var cx0: float = CABIN[0]
	var cx1: float = CABIN[1]
	var cd0: float = CABIN[2]
	var cd1: float = CABIN[3]
	_box(cx0, cx1, y1, y1 + CABIN_H, cd0, cd1, K_WALL)
	_box(cx0 - 0.35, cx1, y1 + CABIN_H, y1 + CABIN_H + 0.45, cd0, cd1 + 0.4, K_PIER)
	_grid(_W(cx0 + 0.4, y1 + 1.9, cd1 + 0.03), _W(cx1 - 0.4, y1 + 1.9, cd1 + 0.03), _W(cx1 - 0.4, y1 + 2.6, cd1 + 0.03), _W(cx0 + 0.4, y1 + 2.6, cd1 + 0.03), Kit.N_NORTH, K_GLASS)
	_lit_pane(_W(cx0 - 0.03, y1 + 1.3, cd0 + 0.9), _W(cx0 - 0.03, y1 + 1.3, cd0 + 1.9), 0.9, Kit.N_WEST,
		{"color": Plan.LIT, "cols": 1, "rows": 1, "bar": 0.0, "intensity": 0.55, "bottom_boost": 0.3, "top_dim": 0.2, "mullion": 0.2, "fog": 0.0})
	# crates by the cabin
	for cr in [[19.6, 20.9, 62.0, 63.3, 0.0, 1.3], [21.0, 22.3, 62.0, 63.3, 0.0, 1.3], [20.2, 21.5, 62.2, 63.4, 1.3, 2.5], [19.8, 21.0, 63.6, 64.8, 0.0, 1.2]]:
		_box(cr[0], cr[1], y1 + float(cr[4]), y1 + float(cr[5]), cr[2], cr[3], K_PIER)
	# bollards, two each side of the gate
	for bo in BOLLARDS:
		var bx: float = bo[0]
		var bd: float = bo[1]
		_box(bx - 0.35, bx + 0.35, y1, y1 + 1.0, bd - 0.35, bd + 0.35, K_PIER)
		_box(bx - 0.42, bx + 0.42, y1 + 1.0, y1 + 1.18, bd - 0.42, bd + 0.42, K_WALL)
	# the barrier beside the opening: a post, a heavy pivot block, the boom RAISED (upright)
	var bxx := BARRIER.x
	var bdd := BARRIER.y
	_box(bxx - 0.4, bxx + 0.4, y1, y1 + 1.4, bdd - 0.4, bdd + 0.4, K_PIER)
	_box(bxx - 0.6, bxx + 0.6, y1 + 1.4, y1 + 2.4, bdd - 0.6, bdd + 0.6, K_WALL)
	_box(bxx - 0.25, bxx + 0.25, y1 + 2.4, y1 + 8.4, bdd - 0.25, bdd + 0.25, K_RAIL)


# ---------------------------------------------------------------------------------------------
# THE DOCK: railing with post blocks at the opening, a trolley block, one lamp standard

func _dock_detail() -> void:
	var y1 := Plan.custody_y()
	var h := Plan.HALF_CUSTODY
	var hd := Plan.DOCK_W * 0.5
	var out := h + Plan.DOCK_OUT
	var pt := y1 + PARAPET_H
	for sd in [-1.0, 1.0]:
		var dl: float = sd * (hd - PARAPET_T * 0.5)
		var xo := -(out - PARAPET_T * 0.5)
		_rail([Vector2(-h, dl), Vector2(xo, dl), Vector2(xo, sd * (DOCK_OPENING_HALF + 0.35))], pt)
		# the post block at the opening
		var d0: float = sd * DOCK_OPENING_HALF
		var d1: float = sd * (DOCK_OPENING_HALF + 0.7)
		_box(-out, -out + 0.7, y1, pt + RAIL_LIFT + RAIL_T + 0.15, minf(d0, d1), maxf(d0, d1), K_PIER)
	# trolley block on low wheel blocks
	_box(-63.6, -61.2, y1 + 0.35, y1 + 1.25, -8.6, -7.2, K_PIER)
	for wx in [-63.3, -61.5]:
		_box(wx - 0.3, wx + 0.3, y1, y1 + 0.35, -8.5, -7.3, K_DEEP)
	# the lamp standard beside the opening
	var lx := DOCK_LAMP.x
	var ld := DOCK_LAMP.y
	_box(lx - 0.25, lx + 0.25, y1, y1 + DOCK_LAMP_Y, ld - 0.25, ld + 0.25, K_PIER)
	_box(lx - 0.3, lx + 0.3, y1 + DOCK_LAMP_Y, y1 + DOCK_LAMP_Y + 0.7, ld - 0.3, ld + 0.3, K_DEEP)
	_lamp(lx - 0.33, lx + 0.33, y1 + DOCK_LAMP_Y, y1 + DOCK_LAMP_Y + 0.7, ld - 0.33, ld + 0.33, 1.4)
	_box(lx - 0.45, lx + 0.45, y1 + DOCK_LAMP_Y + 0.7, y1 + DOCK_LAMP_Y + 1.0, ld - 0.45, ld + 0.45, K_PIER)


# ---------------------------------------------------------------------------------------------
# THE PRISONER BRIDGE: collars, a stepped bracket where it leaves the face, a blind end plate

func _bridge_detail() -> void:
	var y2 := Plan.lab_y()
	var hl := Plan.HALF_LAB
	var by0 := y2 + 20.0
	var by1 := by0 + Plan.PBRIDGE_H
	var bw := Plan.PBRIDGE_W * 0.5
	var xe := hl + Plan.PBRIDGE_OUT
	for xc in [hl + 1.5, hl + 4.5, hl + 7.5]:
		_box(xc - 0.5, xc + 0.5, by0 - 0.5, by1 + 0.5, -bw - 0.5, bw + 0.5, K_PIER)
	var x0 := hl - SLOT_DEEP
	_box(x0, hl + 5.0, by0 - 4.0, by0, -bw - 0.5, bw + 0.5, K_WALL)
	_box(x0, hl + 2.5, by0 - 11.0, by0 - 4.0, -bw - 0.5, bw + 0.5, K_WALL)
	_box(x0, hl + 0.5, y2, by0 - 11.0, -bw - 0.5, bw + 0.5, K_WALL)
	_box(xe, xe + 0.6, by0 - 0.6, by1 + 0.6, -bw - 0.6, bw + 0.6, K_PIER)
	_vrect("e", xe + 0.62, -bw + 0.7, bw - 0.7, by0 + 0.7, by1 - 0.7, K_DEEP)


# ---------------------------------------------------------------------------------------------
# THE TIE: two cable risers from the sally port hood up to the autopsy window's sill

func _tie() -> void:
	var y1 := Plan.custody_y()
	var y2 := Plan.lab_y()
	var h := Plan.HALF_CUSTODY
	var hl := Plan.HALF_LAB
	var ys := y2 + 10.0 - REVEAL_SPLAY     ## the reveal's outer sill
	var yh := y1 + HOOD_Y + HOOD_T
	var o1 := h + 1.6
	duct_n = Plan.side_n("n")
	for sx in [-1.0, 1.0]:
		var a0: float = sx * 9.5
		var a1: float = sx * 12.5
		var lo := minf(a0, a1)
		var hi := maxf(a0, a1)
		_fb("n", lo, hi, yh, y2, h, o1, K_DUCT)
		_fb("n", lo, hi, y2, ys, hl, o1, K_DUCT)
		_fb("n", lo, lo + 0.3, yh, ys, o1, o1 + 0.05, K_EDGE)
		_fb("n", hi - 0.3, hi, yh, ys, o1, o1 + 0.05, K_EDGE)
		for cy in [y1 + 42.0, y1 + 66.0]:
			_fb("n", lo - 0.4, hi + 0.4, cy - 1.1, cy + 1.1, h, o1 + 0.4, K_DUCT)
		_fb("n", lo - 0.4, hi + 0.4, ys - 1.4, ys, hl, o1 + 0.4, K_DUCT)


# ---------------------------------------------------------------------------------------------
# THE PODIUM ROOF: collars and caps on the stacks, vent cowls on the south yards, the railing
# along the flat margins between the wings and the wedges

func _roof_detail() -> void:
	var y3 := Plan.podium_y()
	var hl := Plan.HALF_LAB
	for sx in [-1.0, 1.0]:
		for s in STACKS:
			var x: float = sx * float(s[0])
			var d: float = float(s[1])
			var r: float = s[2]
			var top: float = y3 + float(s[3])
			var cy: float = y3 + float(s[3]) * 0.62
			_box(x - r - 0.6, x + r + 0.6, cy - 1.0, cy + 1.0, d - r - 0.6, d + r + 0.6, K_PIER)
			_box(x - r - 0.45, x + r + 0.45, top, top + 1.3, d - r - 0.45, d + r + 0.45, K_PIER)
			_box(x - r + 0.4, x + r - 0.4, top + 1.3, top + 2.0, d - r + 0.4, d + r - 0.4, K_WALL)
		for cw in [[44.0, -40.0], [38.0, -48.0]]:
			var cx: float = sx * float(cw[0])
			var cd: float = cw[1]
			var surf := y3 + YARD_LOW + (YARD_HIGH - YARD_LOW) * (hl - absf(cx)) / (hl - YARD_IN)
			_box(cx - 1.4, cx + 1.4, y3, surf + 3.0, cd - 1.4, cd + 1.4, K_PIER)
			_box(cx - 1.8, cx + 1.8, surf + 3.0, surf + 3.7, cd - 1.8, cd + 1.8, K_WALL)
	# the flat margins between a wing's side face (WING_HALF_W) and a wedge (YARD_IN): a parapet
	# with the house rail along the outer edge, ending on blocks at both walls
	for side in Plan.SIDES:
		for sg in [-1.0, 1.0]:
			var a0: float = sg * Plan.WING_HALF_W
			var a1: float = sg * YARD_IN
			var lo := minf(a0, a1)
			var hi := maxf(a0, a1)
			_fb(side, lo, hi, y3, y3 + PARAPET_H, hl - PARAPET_T, hl, K_WALL)
			var pa := _p(side, hl - PARAPET_T * 0.5, lo, y3)
			var pb := _p(side, hl - PARAPET_T * 0.5, hi, y3)
			_rail([Vector2(pa.x, -pa.z), Vector2(pb.x, -pb.z)], y3 + PARAPET_H)
