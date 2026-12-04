extends RefCounted
## Scene "police", part "depot_w": THE MOTOR POOL, the west flank of the depot. Where every vehicle
## of the force is kept, launched, fuelled and repaired.
## Plan: police/plan.gd (THE DEPOT block). Props: police/props.gd (the parked cruiser, the wagon).
## Figures: police/actors/depot_w_people.gd (FIGURES below).
##
## FORM (u = distance from the building's axis, outward; x = -u on this flank):
##   ROOT      u 90..210, ground .. L1: blind; one duct run and one outfall on the west face.
##   PLINTH    u 90..210, L1 .. L3: THE GARAGE DECKS. Four tiers, each a long deep LAUNCH MOUTH on
##             the south and the north face between two heavy end piers: a dark slot MOUTH_H high,
##             MOUTH_DEEP deep, the slab edge with the house railing broken by launch gaps, a row of
##             parked cruisers nose-out against a dim back wall. The L2 mouth on the south is the
##             LIT one (a warm ramp door in its back wall, the light falling off along the back wall,
##             floor and soffit, the hulls dark against it): the flank's focal point. Every other
##             mouth is dark. MOTOR POOL in unlit stone capitals on the band above the top tier.
##             West face: its own composition, THE PARTS DOCK at L1 (a low wide dark gate under a
##             hood) with two fuel trunks rising from it to the yard at L3.
##   LID       u 56..90, portal_y() .. L3: closes the side canyon overhead (the covered police
##             street); a shadow joint on its two portal faces.
##   THE HALL  u 51..150, L3 .. L4: THE REPAIR HALL, a long blind block overhanging the plinth by
##             2 m on the south and the north (one deep shadow line at L3). In its south face one
##             deep DOOR BAY: the tall hangar door half open and lit, the leaf slid across the other
##             half, a cruiser on a lift block in the opening, a gantry beam over it with a hoist
##             block; the bay floor is an apron with the house railing and a launch gap.
##             u 51..56 plugs the wing's slot up to L4.
##   THE ROOF  (L4) the TERRACE in front of the wing's police door (marshal's cabin with one small
##             lit pane, a row of bollards, a notice case), the RECOVERY PAD with its marks, a
##             wrecked cruiser on blocks with crates, the hall's blind monitor roof; the house
##             railing on every open edge (the wing's face and the test cell close the rest).
##   THE YARD  u 150..210 on the plinth's roof at L3: FUEL AND PARTS inside a bund wall: four
##             ribbed tank drums on a plinth, a pump block, cable trunks; the ENGINE TEST CELL
##             against the hall's outer end with three blunt stacks.
## LIGHT: painted only (tower/light.gd). Warm things: the L2 south mouth, the hall's door, the
## marshal's cabin pane. The north face gets no light.
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://police/plan.gd")
const PKit = preload("res://police/kit.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")
const Letters = preload("res://press/letters.gd")
const Props = preload("res://police/props.gd")

const SIDE := "w"

## ---- the plinth (garage decks) ----
const PIER_W := 8.0          ## the end piers either side of a mouth
const MOUTH_H := 11.0        ## a mouth's clear height
const MOUTH_DEEP := 14.0     ## how deep a mouth is cut (its back wall at |d| = DEPOT_HALF_D - this)
const BAY := 3.7             ## parking pitch along the back wall
const GAP_W := 9.0           ## a launch gap in the slab edge's railing ...
const GAP_STEP := 26.0       ## ... one every this far
const LIT_TIER := 2          ## the lit mouth: south face, tier index (L2)
const RAMP_U := 150.0        ## its warm ramp door in the back wall: centre along u ...
const RAMP_W := 14.0         ## ... width ...
const RAMP_H := 6.5          ## ... height
const NAME := "MOTOR POOL"
const NAME_H := 9.0
## ---- the west face ----
const DOCK_HALF := 22.0      ## the parts dock: d -DOCK_HALF .. DOCK_HALF ...
const DOCK_H := 10.0         ## ... its gate's height above L1 ...
const DOCK_DEEP := 8.0       ## ... and depth
## ---- the hall ----
const HALL_U1 := 150.0       ## the hall's outer end
const HALL_HALF_D := 60.0    ## overhangs the plinth (58) by 2 m
const PLUG_U := 51.0         ## the slot plug's inner face (the wing's slot back)
const DOOR_U0 := 92.0        ## the door bay along u
const DOOR_U1 := 124.0
const DOOR_H := 34.0         ## the bay's clear height (its head)
const BAY_DEEP := 12.0       ## the door bay's depth from the hall's face
const LEAF_U := 108.0        ## the door's leaf covers u LEAF_U .. DOOR_U1; u DOOR_U0 .. LEAF_U is open
const DOOR_GLOW_H := 26.0    ## the lit opening's height (above it the dark door head)
## ---- the yard ----
const BUND_H := 3.0
const BUND_T := 1.2
const CELL_U1 := 172.0       ## the engine test cell: u HALL_U1 .. this, d CELL_D0 .. CELL_D1
const CELL_D0 := 8.0
const CELL_D1 := 44.0
const CELL_TOP := 8.0        ## above L4
## ---- the roof ----
const PAD := [84.0, 126.0, -20.0, 22.0]   ## the recovery pad [u0, u1, d0, d1]
## ---- railing (police_detail_pass, as decks.gd) ----
const PARAPET_T := 0.7
const RAIL_GAP := 0.4
const RAIL_T := 0.25
const RAIL_W := 0.35
const RAIL_BLOCK := 0.5
const RAIL_STEP := 4.0
const MARK := Color(0.193, 0.252, 0.276)   ## painted floor marks (= decks.gd MARK)

## The figures (actors/depot_w_people.gd): [u, y, d, facing deg right of north, light source u, y, d]
static func figures() -> Array:
	var y2: float = tiers()[LIT_TIER]
	var y3 := Plan.podium_y()
	var y4 := Plan.depot_y()
	var bd := Plan.DEPOT_HALF_D - MOUTH_DEEP
	return [
		# the lit mouth: one at a launch gap, looking out
		[RAMP_U - 7.5, y2, -(Plan.DEPOT_HALF_D - 2.2), 180.0, Vector3(RAMP_U, y2 + 3.0, -bd)],
		# the hall's door: one by the lift
		[103.5, y3, -54.5, 200.0, Vector3(100.0, y3 + 8.0, -(HALL_HALF_D - BAY_DEEP))],
		# the terrace: the marshal at the cabin, one more by the bollards
		[69.5, y4, -18.8, 200.0, Vector3(68.5, y4 + 1.8, -16.1)],
		[75.0, y4, 3.0, 90.0, Vector3(68.5, y4 + 1.8, -16.1)],
	]


var b
var k
var sx := -1.0
var srcs_mouth: Array = []
var srcs_door: Array = []
var srcs_cabin: Array = []


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	k = PKit.new(b)
	if not Plan.flank_on(SIDE):
		return
	sx = Plan.flank_sx(SIDE)
	_sources()
	_root()
	_plinth()
	_west()
	_lid()
	_hall()
	_door()
	_roof()
	_yard()


# =====================================================================================
# frame helpers
# =====================================================================================

## World point of (u, y, d) on this flank.
func _W(u: float, y: float, d: float) -> Vector3:
	return Vector3(sx * u, y, -d)


## World direction of +u.
func _nu() -> Vector3:
	return Vector3(sx, 0.0, 0.0)


## World normal of a face looking to d sign s (-1 south, +1 north).
static func _nd(s: float) -> Vector3:
	return Vector3(0.0, 0.0, -s)


## A closed box on this flank: ua..ub are distances from the axis.
func _ub(ua: float, ub: float, y0: float, y1: float, d0: float, d1: float, sh = null, top := true, bottom := true) -> void:
	k.box(minf(sx * ua, sx * ub), maxf(sx * ua, sx * ub), y0, y1, minf(d0, d1), maxf(d0, d1), sh, top, bottom)


func _ube(ua: float, ub: float, y0: float, y1: float, d0: float, d1: float, sh = null) -> void:
	k.box_edged(minf(sx * ua, sx * ub), maxf(sx * ua, sx * ub), y0, y1, minf(d0, d1), maxf(d0, d1), sh)


## A box whose top is drawn with the shade too (k.box paints tops DEEP): the rails.
func _ubt(ua: float, ub: float, y0: float, y1: float, d0: float, d1: float, sh: Callable) -> void:
	var x0 := minf(sx * ua, sx * ub)
	var x1 := maxf(sx * ua, sx * ub)
	var da := minf(d0, d1)
	var db := maxf(d0, d1)
	k.box(x0, x1, y0, y1, da, db, sh, false, true)
	b.quad(Vector3(x0, y1, -da), Vector3(x1, y1, -da), Vector3(x1, y1, -db), Vector3(x0, y1, -db), sh, Vector3.UP)


## A flat quad on a face of constant d (a shadow joint, a painted plane): u0..u1, y0..y1.
func _dquad(u0: float, u1: float, y0: float, y1: float, d: float, n: Vector3, col) -> void:
	b.quad(_W(u0, y0, d), _W(u1, y0, d), _W(u1, y1, d), _W(u0, y1, d), col, n)


## A flat quad on a face of constant u: d0..d1, y0..y1.
func _uquad(u: float, d0: float, d1: float, y0: float, y1: float, n: Vector3, col) -> void:
	b.quad(_W(u, y0, d0), _W(u, y0, d1), _W(u, y1, d1), _W(u, y1, d0), col, n)


## The tier floors of the garage decks (y).
static func tiers() -> Array:
	var y1 := Plan.layer_y(0)
	var y2 := Plan.lab_y()
	return [y1 + 10.0, y1 + 45.0, y2, y2 + 35.0]


# =====================================================================================
# the light sources
# =====================================================================================

func _sources() -> void:
	var h: float = Plan.DEPOT_HALF_D
	var bd := h - MOUTH_DEEP
	var f: float = tiers()[LIT_TIER]
	var n := _nd(-1.0)
	# the lit mouth: the ramp door in the back wall, and a broad dim glow of the deck's own lamps
	srcs_mouth = [
		Light.area(_W(RAMP_U, f + RAMP_H * 0.5, -bd + 0.1), n, Vector3(RAMP_W * 0.5, 0, 0), Vector3(0, RAMP_H * 0.5, 0), 1.6, 11.0, Vector2(0.6, 0.2)),
		Light.area(_W(RAMP_U, f + MOUTH_H - 0.3, -bd - 5.0), Vector3.DOWN, Vector3(22.0, 0, 0), Vector3(0, 0, 3.0), 0.35, 9.0, Vector2(0.9, 0.5)),
	]
	# the hall's door: the open half of the opening
	var y3 := Plan.podium_y()
	var bay_d := -(HALL_HALF_D - BAY_DEEP)
	var hw := (LEAF_U - DOOR_U0) * 0.5
	srcs_door = [Light.area(_W(DOOR_U0 + hw, y3 + DOOR_GLOW_H * 0.5, bay_d - 0.1), n, Vector3(hw, 0, 0),
		Vector3(0, DOOR_GLOW_H * 0.5, 0), 1.5, 13.0, Vector2(0.4, 0.5))]
	# the marshal's cabin pane on the terrace
	var y4 := Plan.depot_y()
	srcs_cabin = [Light.area(_W(68.5, y4 + 1.8, -16.1), n, Vector3(0.9, 0, 0), Vector3(0, 0.45, 0), 0.7, 2.6, Vector2.ZERO, 0.3)]


# =====================================================================================
# root
# =====================================================================================

func _root() -> void:
	var h: float = Plan.DEPOT_HALF_D
	var g := Plan.ground_y()
	var y1 := Plan.layer_y(0)
	var u1: float = Plan.DEPOT_X1
	_ub(Plan.DEPOT_X0, u1, g, y1, -h, h)
	# one plain duct run down the west face, into one outfall near the ground
	var nu := _nu()
	_ub(u1, u1 + 1.6, g + 60.0, y1 - 6.0, -30.0, -26.0, k.pier())
	_ub(u1, u1 + 1.6, g + 60.0, y1 - 6.0, -24.0, -20.0, k.pier())
	_ub(u1, u1 + 1.9, y1 - 9.0, y1 - 6.0, -31.0, -19.0)                    # the collar at its head
	_ub(u1, u1 + 1.9, g + 56.0, g + 60.0, -31.0, -19.0)                    # the outfall's hood
	_uquad(u1 + 0.03, -30.0, -20.0, g + 46.0, g + 55.0, nu, Plan.DEEP)    # the outfall mouth
	# a joint at L1 on the three outer faces
	_joint_ring(y1 - 0.3)


## A thin shadow joint (0.3 m, DEEP) round the plinth's south, west and north faces.
func _joint_ring(y: float) -> void:
	var h: float = Plan.DEPOT_HALF_D
	var u0: float = Plan.DEPOT_X0
	var u1: float = Plan.DEPOT_X1
	for s in [-1.0, 1.0]:
		_dquad(u0, u1, y, y + 0.3, s * (h + 0.03), _nd(s), Plan.DEEP)
	_uquad(u1 + 0.03, -h, h, y, y + 0.3, _nu(), Plan.DEEP)


# =====================================================================================
# the plinth: garage decks
# =====================================================================================

func _plinth() -> void:
	var u0: float = Plan.DEPOT_X0
	var u1: float = Plan.DEPOT_X1
	var h: float = Plan.DEPOT_HALF_D
	var ui := u0 + PIER_W
	var uo := u1 - PIER_W
	var y1 := Plan.layer_y(0)
	var y3 := Plan.podium_y()
	var bd := h - MOUTH_DEEP
	# the end piers, full depth and height; the outer one carries the west dock's recess
	_ub(u0, ui, y1, y3, -h, h)
	_ub(uo, u1, y1 + DOCK_H, y3, -DOCK_HALF, DOCK_HALF)
	for s in [-1.0, 1.0]:
		_ub(uo, u1, y1, y3, s * DOCK_HALF, s * h)
	# the core behind the mouths (its faces in the mouths are the dim back walls)
	_ub(ui, uo, y1, y3, -bd, bd, Callable(self, "_back_col"))
	# the slab bands between the mouths, south and north
	var ys: Array = [y1]
	for t in tiers():
		ys.append(t)
		ys.append(t + MOUTH_H)
	ys.append(y3)
	for i in range(0, ys.size(), 2):
		for s in [-1.0, 1.0]:
			_ub(ui, uo, ys[i], ys[i + 1], s * bd, s * h)
	# the mouths' contents
	var ts := tiers()
	for s in [-1.0, 1.0]:
		for t in ts.size():
			_mouth(s, float(ts[t]), s < 0.0 and t == LIT_TIER, t * 2 + (0 if s < 0.0 else 1))
	_joint_ring(Plan.lab_y() - 0.3)
	_name()


## The mouths' back wall: dim stone between DEEP and the wall, so the hulls read against it.
func _back_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.DEEP, p, n).lerp(Plan.stone_col(Plan.WALL, p, n), 0.4)


## One launch mouth on face s at floor f: the parked row, the slab edge's railing with its launch
## gaps; the lit one also the ramp door and its light.
func _mouth(s: float, f: float, lit: bool, salt: int) -> void:
	var h: float = Plan.DEPOT_HALF_D
	var bd := h - MOUTH_DEEP
	var ui: float = Plan.DEPOT_X0 + PIER_W
	var uo: float = Plan.DEPOT_X1 - PIER_W
	var n := _nd(s)
	# the launch gaps (centres along u)
	var gaps: Array = []
	var g := ui + GAP_STEP * 0.5
	while g < uo - GAP_W:
		gaps.append(g)
		g += GAP_STEP
	# the parked row, nose-out; a few bays empty
	var yaw := 0.0 if s > 0.0 else 180.0
	var dc := s * (bd + 0.5 + Plan.CRUISER_L * 0.5)
	var nb := int((uo - ui - 2.0) / BAY)
	for i in nb:
		var u := ui + 1.0 + BAY * (float(i) + 0.5)
		if lit and absf(u - RAMP_U) < RAMP_W * 0.5 + 1.0:
			continue       # the ramp door stays clear
		var hsh := (i * 7 + salt * 13) % 9
		if hsh == 3 or hsh == 7:
			continue
		Props.cruiser(b, k, _W(u, f, dc), yaw)
	# the slab edge's railing, broken by the launch gaps; each run ends on a block
	var runs: Array = []
	var a := ui
	for gc in gaps:
		runs.append([a, float(gc) - GAP_W * 0.5])
		a = float(gc) + GAP_W * 0.5
	runs.append([a, uo])
	for r in runs:
		_rail_u(float(r[0]), float(r[1]), f, s * h, -s)
	if not lit:
		return
	# ---- the lit mouth ----
	var bdw := -bd - 0.06
	var p0 := _W(RAMP_U - RAMP_W * 0.5, f, bdw)
	var p1 := _W(RAMP_U + RAMP_W * 0.5, f, bdw)
	var up := Vector3.UP * RAMP_H
	b.view_origin = (p0 + p1) * 0.5 + n * 1000.0
	b.window(p0, p1, p1 + up, p0 + up, {"color": Plan.LIT, "cols": 3, "rows": 1, "bar": 0.01,
		"intensity": 0.9, "bottom_boost": 0.6, "top_dim": 0.3, "mullion": 0.3, "fog": 0.0})
	# its light on the back wall, the floor, the soffit and the parapet's inner face
	var ua := RAMP_U - 40.0
	var ub := RAMP_U + 40.0
	_spill(_W(ua, f, bdw), _W(ub, f, bdw) - _W(ua, f, bdw), up * (MOUTH_H / RAMP_H), 64, 9, n, srcs_mouth)
	_spill(_W(ua, f, -bd), _W(ub, f, -bd) - _W(ua, f, -bd), _W(ua, f, -h) - _W(ua, f, -bd), 64, 12, Vector3.UP, srcs_mouth)
	_spill(_W(ua, f + MOUTH_H, -bd), _W(ub, f + MOUTH_H, -bd) - _W(ua, f + MOUTH_H, -bd),
		_W(ua, f + MOUTH_H, -h) - _W(ua, f + MOUTH_H, -bd), 64, 10, Vector3.DOWN, srcs_mouth)
	_spill(_W(ua, f, -h + PARAPET_T), _W(ub, f, -h + PARAPET_T) - _W(ua, f, -h + PARAPET_T),
		Vector3.UP * Plan.PARAPET_H, 64, 2, -n, srcs_mouth)


## MOTOR POOL in unlit stone capitals on the band above the top tier, south face.
func _name() -> void:
	var h: float = Plan.DEPOT_HALF_D
	var t3: float = tiers()[3] + MOUTH_H
	var y3 := Plan.podium_y()
	var base := t3 + (y3 - t3 - NAME_H) * 0.5 - 0.6
	var mid := (Plan.DEPOT_X0 + Plan.DEPOT_X1) * 0.5
	var sh := Callable(self, "_letter_col")
	Letters.emit(b, NAME, _W(mid, base, -h), _nd(-1.0), NAME_H, sh, {"depth": 0.6, "o": 0.0, "wide": 1.1})


func _letter_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	if n.z > 0.9:
		return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.32)
	return Plan.stone_col(Plan.PIER, p, n)


# =====================================================================================
# the west face: the parts dock and the fuel trunks
# =====================================================================================

func _west() -> void:
	var u1: float = Plan.DEPOT_X1
	var y1 := Plan.layer_y(0)
	var y3 := Plan.podium_y()
	var nu := _nu()
	var ub := u1 - DOCK_DEEP
	# the gate in the dock's back: a dark shutter plane, a slot of shadow under the hood
	_uquad(ub + 0.04, -DOCK_HALF + 2.0, DOCK_HALF - 2.0, y1, y1 + DOCK_H - 1.5, nu, Plan.GLASS_DARK)
	# the hood: a heavy slab over the dock, 2 m proud (the envelope ends at 212)
	_ube(u1 - 1.0, u1 + 2.0, y1 + DOCK_H, y1 + DOCK_H + 3.2, -DOCK_HALF - 2.0, DOCK_HALF + 2.0, k.pier())
	# the two fuel trunks from the hood to the yard's bund wall, with one broad collar
	for dc in [-11.0, 5.0]:
		_ub(u1, u1 + 1.6, y1 + DOCK_H + 3.2, y3 + BUND_H, dc, dc + 4.0, k.pier())
		_ub(u1, u1 + 2.0, y1 + 70.0, y1 + 73.0, dc - 0.5, dc + 4.5)
	# a cable trunk beside them, ending in a louvre panel at L2
	_ub(u1, u1 + 1.0, y1 + DOCK_H + 3.2, Plan.lab_y() - 4.0, 14.0, 16.0, k.pier())
	_louvre(Plan.lab_y() - 4.0, Plan.lab_y() + 8.0, 12.0, 26.0)


## A recessed louvre panel on the west face: a plain frame, deep horizontal slats in shadow.
func _louvre(y0: float, y1: float, d0: float, d1: float) -> void:
	var u1: float = Plan.DEPOT_X1
	var nu := _nu()
	_ub(u1, u1 + 0.6, y0, y0 + 0.8, d0, d1, k.pier())
	_ub(u1, u1 + 0.6, y1 - 0.8, y1, d0, d1, k.pier())
	_ub(u1, u1 + 0.6, y0 + 0.8, y1 - 0.8, d0, d0 + 0.8, k.pier())
	_ub(u1, u1 + 0.6, y0 + 0.8, y1 - 0.8, d1 - 0.8, d1, k.pier())
	_uquad(u1 + 0.02, d0 + 0.8, d1 - 0.8, y0 + 0.8, y1 - 0.8, nu, Plan.DEEP)
	var y := y0 + 1.3
	while y < y1 - 1.4:
		_ub(u1, u1 + 0.45, y, y + 0.35, d0 + 0.8, d1 - 0.8)
		y += 1.1


# =====================================================================================
# the lid over the side canyon
# =====================================================================================

func _lid() -> void:
	var h: float = Plan.DEPOT_HALF_D
	var y0 := Plan.portal_y()
	_ub(Plan.HALF_LAB, Plan.DEPOT_X0, y0, Plan.podium_y(), -h, h)
	# the portal's head: a thick band 1.2 m proud on each portal face, a joint above it
	for s in [-1.0, 1.0]:
		_ub(Plan.HALF_LAB + 2.0, Plan.DEPOT_X0, y0 - 0.0, y0 + 5.0, s * h, s * (h + 1.2), k.pier())
		_dquad(Plan.HALF_LAB, Plan.DEPOT_X0, y0 + 8.0, y0 + 8.3, s * (h + 0.03), _nd(s), Plan.DEEP)


# =====================================================================================
# the repair hall
# =====================================================================================

func _hall() -> void:
	var y3 := Plan.podium_y()
	var y4 := Plan.depot_y()
	var hd := HALL_HALF_D
	var bay_d := -hd + BAY_DEEP
	# the main block behind the door bay
	_ub(Plan.WING_OUT, HALL_U1, y3, y4, bay_d, hd)
	# the front layer either side of the bay and above it
	_ub(Plan.WING_OUT, DOOR_U0, y3, y4, -hd, bay_d)
	_ub(DOOR_U1, HALL_U1, y3, y4, -hd, bay_d)
	_ub(DOOR_U0, DOOR_U1, y3 + DOOR_H, y4, -hd, bay_d)
	# the slot plug
	_ub(PLUG_U, Plan.WING_OUT, y3, y4, -Plan.SLOT_W * 0.5, Plan.SLOT_W * 0.5)
	# the lighter edge strips on the hall's two outer corners
	for s in [-1.0, 1.0]:
		var da: float = s * hd
		var db: float = s * (hd - PKit.EDGE_W)
		_ub(HALL_U1 - PKit.EDGE_W, HALL_U1 + PKit.EDGE_O, y3, y4, da + s * PKit.EDGE_O, db, k.edge())
	# one shadow joint on the two long faces, a third of the way up
	var jy := y3 + 62.0
	for s in [-1.0, 1.0]:
		_dquad(Plan.WING_OUT, DOOR_U0 if s < 0.0 else HALL_U1, jy, jy + 0.3, s * (hd + 0.03), _nd(s), Plan.DEEP)
		if s < 0.0:
			_dquad(DOOR_U1, HALL_U1, jy, jy + 0.3, -(hd + 0.03), _nd(s), Plan.DEEP)


## The door bay: the lit open half, the leaf, the lift with its cruiser, the gantry beam, the
## apron's railing with its launch gap; the light on cheeks, floor and head.
func _door() -> void:
	var y3 := Plan.podium_y()
	var hd := HALL_HALF_D
	var h: float = Plan.DEPOT_HALF_D
	var bay_d := -hd + BAY_DEEP
	var n := _nd(-1.0)
	# the lit opening (the open half), a dark door head above it
	var bw := bay_d - 0.06
	var p0 := _W(DOOR_U0, y3, bw)
	var p1 := _W(LEAF_U, y3, bw)
	var up := Vector3.UP * DOOR_GLOW_H
	b.view_origin = (p0 + p1) * 0.5 + n * 1000.0
	b.window(p0, p1, p1 + up, p0 + up, {"color": Plan.LIT, "cols": 2, "rows": 3, "bar": 0.008,
		"intensity": 0.85, "bottom_boost": 0.7, "top_dim": 0.45, "mullion": 0.25, "fog": 0.0})
	_dquad(DOOR_U0, LEAF_U, y3 + DOOR_GLOW_H, y3 + DOOR_H, bw, n, Plan.DEEP)
	# the leaf, slid across the other half
	_ube(LEAF_U - 0.5, DOOR_U1, y3, y3 + DOOR_GLOW_H + 0.8, bay_d - 1.4, bay_d)
	# the lift block in the opening, the cruiser on it (side on, nose out of the hall's end)
	_ub(95.0, 105.0, y3, y3 + 2.4, bay_d - 7.5, bay_d - 1.5, k.pier())
	_ub(97.0, 103.0, y3 + 2.4, y3 + 2.7, bay_d - 6.5, bay_d - 2.5, k.deep())
	Props.cruiser(b, k, _W(100.0, y3 + 2.7, bay_d - 4.5), 270.0)
	# the gantry beam: a blunt box beam from the door's head out over the lift, a hoist block at its tip
	var by0 := y3 + DOOR_H - 3.2
	_ube(98.2, 101.8, by0, y3 + DOOR_H, bay_d, -hd + 0.5, k.pier())
	_ub(98.6, 101.4, by0 - 2.6, by0, -hd + 1.0, -hd + 3.4, k.pier())
	# the apron's railing along the plinth's edge, a launch gap in the middle; ends on the cheeks
	_rail_u(DOOR_U0, 102.0, y3, -h, 1.0)
	_rail_u(114.0, DOOR_U1, y3, -h, 1.0)
	# the light: cheeks, floor, head (soffit), the beam's underside
	for e in [[DOOR_U0, 1.0], [DOOR_U1, -1.0]]:
		var u: float = e[0]
		var cn: Vector3 = _nu() * float(e[1])
		_spill(_W(u, y3, bay_d), _W(u, y3, -hd) - _W(u, y3, bay_d), Vector3.UP * DOOR_H, 10, 24, cn, srcs_door)
	_spill(_W(DOOR_U0, y3, bay_d), _W(DOOR_U1, y3, bay_d) - _W(DOOR_U0, y3, bay_d), _W(DOOR_U0, y3, -h) - _W(DOOR_U0, y3, bay_d), 28, 10, Vector3.UP, srcs_door)
	_spill(_W(DOOR_U0, y3 + DOOR_H, bay_d), _W(DOOR_U1, y3 + DOOR_H, bay_d) - _W(DOOR_U0, y3 + DOOR_H, bay_d),
		_W(DOOR_U0, y3 + DOOR_H, -hd) - _W(DOOR_U0, y3 + DOOR_H, bay_d), 28, 10, Vector3.DOWN, srcs_door)
	_spill(_W(LEAF_U - 0.5, y3, bay_d - 1.4), _W(DOOR_U1, y3, bay_d - 1.4) - _W(LEAF_U - 0.5, y3, bay_d - 1.4),
		Vector3.UP * (DOOR_GLOW_H + 0.8), 14, 20, n, srcs_door, 0.6)


# =====================================================================================
# the roof at L4: terrace, pad, wreck, monitor, railing
# =====================================================================================

func _roof() -> void:
	var y4 := Plan.depot_y()
	var hd := HALL_HALF_D
	var wh: float = Plan.WING_HALF_W
	var u0: float = Plan.WING_OUT
	var u1 := HALL_U1
	# ---- the railing on every open edge, joined at the corners -------------------------------
	_rail_u(u0, u1, y4, -hd, 1.0)                      # south
	_rail_u(u0, u1, y4, hd, -1.0)                      # north
	_rail_d(u0, -hd, -wh, y4, 1.0)                     # east, either side of the wing's face
	_rail_d(u0, wh, hd, y4, 1.0)
	_rail_d(u1, -hd, CELL_D0, y4, -1.0)                # west, either side of the test cell
	_rail_d(u1, CELL_D1, hd, y4, -1.0)
	# ---- the terrace at the police door ------------------------------------------------------
	# the marshal's cabin: a blunt box with one small lit pane looking south, a flat roof slab
	var cu0 := 66.5
	var cu1 := 70.5
	_ub(cu0, cu1, y4, y4 + 2.9, -16.0, -13.5, k.pier())
	_ub(cu0 - 0.3, cu1 + 0.3, y4 + 2.9, y4 + 3.3, -16.3, -13.2)
	var g0 := _W(cu0 + 0.6, y4 + 1.35, -16.04)
	var g1 := _W(cu1 - 0.6, y4 + 1.35, -16.04)
	var gu := Vector3.UP * 0.9
	b.view_origin = (g0 + g1) * 0.5 + _nd(-1.0) * 1000.0
	b.window(g0, g1, g1 + gu, g0 + gu, {"color": Plan.LIT, "cols": 2, "rows": 1, "bar": 0.03,
		"intensity": 0.8, "bottom_boost": 0.4, "top_dim": 0.2, "mullion": 0.1, "fog": 0.0})
	_spill(_W(cu0 - 3.0, y4, -16.0), _W(cu1 + 3.0, y4, -16.0) - _W(cu0 - 3.0, y4, -16.0), Vector3(0, 0, 5.0), 14, 10, Vector3.UP, srcs_cabin)
	# a row of bollards between the terrace and the pad, a gap on the route from the door
	for i in 11:
		var d := -20.0 + 4.0 * float(i)
		if absf(d) < 5.0:
			continue
		_ub(79.6, 80.4, y4, y4 + 0.9, d - 0.4, d + 0.4, k.pier())
	# the painted walk lane from the door to the pad, between the bollards
	_mark(y4, Plan.WING_OUT + 1.0, 80.0, -3.2, -2.8)
	_mark(y4, Plan.WING_OUT + 1.0, 80.0, 2.8, 3.2)
	# the marshal's board: a dark dot-matrix panel on two blunt posts, facing the door
	_ub(60.5, 61.1, y4, y4 + 3.4, -12.0, -11.4, k.pier())
	_ub(60.5, 61.1, y4, y4 + 3.4, -7.6, -7.0, k.pier())
	_ub(60.3, 61.3, y4 + 1.6, y4 + 3.8, -12.3, -6.7, k.deep())
	var bf := _W(60.28, 0.0, 0.0).x
	for i in 2:
		var rows: Array = ["BAY 2 OUT", "PAD CLEAR"]
		Letters.dots(b, String(rows[i]), Vector3(bf + 0.02, y4 + 2.95 - 0.85 * float(i), 11.95), Vector3(1, 0, 0), 0.085, Color("#8a5834"), {"align": "left"})
	# crates by the cabin
	_ub(72.0, 73.6, y4, y4 + 1.2, -19.0, -17.4)
	_ub(72.2, 73.4, y4 + 1.2, y4 + 2.2, -18.8, -17.6)
	_ub(73.9, 75.3, y4, y4 + 1.0, -19.0, -17.6)
	# the notice case: a dark glass case on two legs, by the door
	_ub(62.0, 62.4, y4, y4 + 1.2, 10.0, 10.4, k.pier())
	_ub(62.0, 62.4, y4, y4 + 1.2, 12.6, 13.0, k.pier())
	_ub(61.8, 62.6, y4 + 1.2, y4 + 2.6, 9.8, 13.2, k.pier())
	_uquad(61.78, 10.0, 13.0, y4 + 1.4, y4 + 2.4, -_nu(), Plan.GLASS_DARK)
	# ---- the recovery pad: a broad outline, an inner square, the lead-in line ------------------
	var pu0: float = PAD[0]
	var pu1: float = PAD[1]
	var pd0: float = PAD[2]
	var pd1: float = PAD[3]
	_mark_frame(y4, pu0, pu1, pd0, pd1, 0.8)
	_mark_frame(y4, pu0 + 6.0, pu1 - 6.0, pd0 + 6.0, pd1 - 6.0, 0.4)
	_mark(y4, 81.0, pu0, -0.25, 0.25)
	_mark(y4, (pu0 + pu1) * 0.5 - 4.0, (pu0 + pu1) * 0.5 + 4.0, (pd0 + pd1) * 0.5 - 0.3, (pd0 + pd1) * 0.5 + 0.3)
	_mark(y4, (pu0 + pu1) * 0.5 - 0.3, (pu0 + pu1) * 0.5 + 0.3, (pd0 + pd1) * 0.5 - 4.0, (pd0 + pd1) * 0.5 + 4.0)
	# ---- the wrecked cruiser on blocks, crates and a pod beside it (south of the pad) ---------
	var wu := 112.0
	var wd := -38.0
	for c in [[-2.2, -0.8], [2.2, -0.8], [-2.2, 0.8], [2.2, 0.8]]:
		_ub(wu + c[0] - 0.4, wu + c[0] + 0.4, y4, y4 + 0.8, wd + c[1] - 0.4, wd + c[1] + 0.4, k.pier())
	Props.cruiser(b, k, _W(wu, y4 + 0.55, wd), 283.0)
	_ub(wu + 5.0, wu + 7.2, y4, y4 + 0.8, wd - 3.0, wd - 1.8, Callable(self, "_hull_col"))   # a pod off it
	_ub(98.0, 100.0, y4, y4 + 1.6, -44.0, -42.0)
	_ub(98.2, 99.8, y4 + 1.6, y4 + 2.8, -43.8, -42.2)
	_ub(100.4, 102.0, y4, y4 + 1.2, -44.0, -42.4)
	# a parked hoist block (the recovery crane's trolley) by the wreck
	_ub(120.0, 124.0, y4, y4 + 2.6, -44.0, -40.0, k.pier())
	_ub(120.8, 123.2, y4 + 2.6, y4 + 3.6, -43.2, -40.8, k.pier())
	# the lift motor room: a blunt penthouse in the south-west corner, a louvre on its east face
	_ube(128.0, 146.0, y4, y4 + 7.0, -54.0, -28.0, k.pier())
	_ux_louvre_in(128.0, y4 + 1.5, y4 + 5.5, -50.0, -32.0)
	# ---- the hall's monitor roof: a blind blunt block along the north, a louvre band ----------
	_ube(86.0, 142.0, y4, y4 + 6.0, 32.0, 50.0, k.pier())
	_dquad(90.0, 138.0, y4 + 1.6, y4 + 4.4, 31.97, _nd(-1.0), Plan.DEEP)
	for ly in [y4 + 2.1, y4 + 3.2]:
		_ub(90.0, 138.0, ly, ly + 0.4, 31.5, 32.0)
	# the duct bundle from the monitor to the test cell
	for i in 2:
		var dd := 37.0 + 4.0 * float(i)
		_ub(142.0, HALL_U1, y4 + 1.0, y4 + 3.2, dd, dd + 2.6, k.pier())
	_ub(144.0, 145.6, y4 + 0.6, y4 + 3.6, 36.4, 43.8)


func _hull_col(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	var c := Plan.stone_col(Plan.DEEP, p, n)
	return Color(c.r * 0.82, c.g * 0.82, c.b * 0.82, 1.0)


func _mark(y: float, u0: float, u1: float, d0: float, d1: float) -> void:
	var yy := y + 0.03
	b.quad(_W(u0, yy, d0), _W(u1, yy, d0), _W(u1, yy, d1), _W(u0, yy, d1), MARK, Vector3.UP)


func _mark_frame(y: float, u0: float, u1: float, d0: float, d1: float, w: float) -> void:
	_mark(y, u0, u1, d0, d0 + w)
	_mark(y, u0, u1, d1 - w, d1)
	_mark(y, u0, u0 + w, d0 + w, d1 - w)
	_mark(y, u1 - w, u1, d0 + w, d1 - w)


# =====================================================================================
# the house railing (police_detail_pass): parapet + a flat bar on blocks
# =====================================================================================

## The rail's stone: the pier stone leaning toward the edge light, its top light too; underside DEEP.
func _rail_col(p: Vector3, n: Vector3) -> Color:
	if n.y < -0.5:
		return Plan.DEEP
	if n.y > 0.5:
		return Plan.stone_col(Plan.PIER, p, Vector3(0, 0, 1)).lerp(Plan.EDGE, 0.6)
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.55)


## A railing along u (constant d = edge) from ua to ub at floor y; inward = the d sign toward the
## walkable floor. The parapet stands inside the edge; blocks at both ends and about every RAIL_STEP.
func _rail_u(ua: float, ub: float, y: float, edge: float, inward: float) -> void:
	var u0 := minf(ua, ub)
	var u1 := maxf(ua, ub)
	var pd := edge + inward * PARAPET_T
	_ub(u0, u1, y, y + Plan.PARAPET_H, edge, pd)
	var c := edge + inward * PARAPET_T * 0.5
	var ry0 := y + Plan.PARAPET_H + RAIL_GAP
	var rh := RAIL_W * 0.5
	var bh := RAIL_BLOCK * 0.5
	_ubt(u0, u1, ry0, ry0 + RAIL_T, c - rh, c + rh, Callable(self, "_rail_col"))
	var nb := maxi(1, int(round((u1 - u0 - RAIL_BLOCK) / RAIL_STEP)))
	for i in nb + 1:
		var u := lerpf(u0 + bh, u1 - bh, float(i) / float(nb))
		_ub(u - bh, u + bh, y + Plan.PARAPET_H, ry0, c - rh, c + rh, k.pier())
	# a shallow shadow joint along the parapet's outer face
	_dquad(u0, u1, y + 0.45, y + 0.7, edge - inward * 0.02, _nd(-inward), Plan.DEEP)


## A railing along d (constant u) from da to db at floor y; inward = the u sign toward the floor.
func _rail_d(u: float, da: float, db: float, y: float, inward: float) -> void:
	var d0 := minf(da, db)
	var d1 := maxf(da, db)
	var pu := u + inward * PARAPET_T
	_ub(u, pu, y, y + Plan.PARAPET_H, d0, d1)
	var c := u + inward * PARAPET_T * 0.5
	var ry0 := y + Plan.PARAPET_H + RAIL_GAP
	var rh := RAIL_W * 0.5
	var bh := RAIL_BLOCK * 0.5
	_ubt(c - rh, c + rh, ry0, ry0 + RAIL_T, d0, d1, Callable(self, "_rail_col"))
	var nb := maxi(1, int(round((d1 - d0 - RAIL_BLOCK) / RAIL_STEP)))
	for i in nb + 1:
		var d := lerpf(d0 + bh, d1 - bh, float(i) / float(nb))
		_ub(c - rh, c + rh, y + Plan.PARAPET_H, ry0, d - bh, d + bh, k.pier())
	_uquad(u - inward * 0.02, d0, d1, y + 0.45, y + 0.7, -_nu() * inward, Plan.DEEP)


# =====================================================================================
# the yard: fuel and parts, the engine test cell
# =====================================================================================

func _yard() -> void:
	var y3 := Plan.podium_y()
	var y4 := Plan.depot_y()
	var h: float = Plan.DEPOT_HALF_D
	var u1: float = Plan.DEPOT_X1
	# the bund wall round the yard (the hall's end face closes it on the inner side)
	_ub(HALL_U1, u1, y3, y3 + BUND_H, -h, -h + BUND_T)
	_ub(HALL_U1, u1, y3, y3 + BUND_H, h - BUND_T, h)
	_ub(u1 - BUND_T, u1, y3, y3 + BUND_H, -h + BUND_T, h - BUND_T)
	_dquad(HALL_U1, u1, y3 + 1.2, y3 + 1.5, -(h + 0.03), _nd(-1.0), Plan.DEEP)
	# ---- the engine test cell: a blunt block on the hall's end, three stacks, an intake hood --
	_ube(HALL_U1, CELL_U1, y3, y4 + CELL_TOP, CELL_D0, CELL_D1, k.pier())
	for i in 3:
		var dc := CELL_D0 + 8.0 + 10.0 * float(i)
		var top := y4 + CELL_TOP + (22.0 if i == 1 else 16.0)
		_vdrum(HALL_U1 + 11.0, dc, y4 + CELL_TOP, top, 3.0, 8, k.wall())
		_vdrum(HALL_U1 + 11.0, dc, top - 2.0, top, 3.4, 8, k.pier())       # the flat collar at its top
	_ub(CELL_U1, CELL_U1 + 3.0, y3 + 40.0, y3 + 46.0, CELL_D0 + 6.0, CELL_D1 - 6.0)  # the intake hood
	_ux_louvre(CELL_U1, y3 + 26.0, y3 + 40.0, CELL_D0 + 7.0, CELL_D1 - 7.0)
	# ---- the tank drums: four ribbed drums on one plinth ---------------------------------------
	_ub(156.0, 206.0, y3, y3 + 2.0, -52.0, -2.0)
	for c in [[168.0, -40.0], [193.0, -40.0], [168.0, -15.0], [193.0, -15.0]]:
		var r := 9.0
		_vdrum(c[0], c[1], y3 + 2.0, y3 + 17.0, r, 12, k.wall())
		for ry in [y3 + 6.0, y3 + 11.0, y3 + 15.5]:
			_vdrum(c[0], c[1], ry, ry + 0.8, r + 0.35, 12, k.pier())
		_vdrum(c[0], c[1], y3 + 17.0, y3 + 18.4, r - 3.0, 12, k.pier())    # the blunt cap
	# ---- the pump block and the cable trunks --------------------------------------------------
	_ube(182.0, 200.0, y3, y3 + 7.0, 12.0, 26.0, k.pier())
	_ub(184.0, 198.0, y3 + 7.0, y3 + 8.2, 14.0, 24.0)
	for i in 3:
		var dd := 16.0 + 3.0 * float(i)
		_ub(CELL_U1, 182.0, y3, y3 + 1.4, dd, dd + 2.0, k.pier())          # trunks to the cell
	_ub(200.0, u1 - BUND_T, y3, y3 + 1.4, 6.0, 9.2, k.pier())              # to the west face's trunks
	_ub(200.0, u1 - BUND_T, y3, y3 + 1.4, -10.0, -6.8, k.pier())
	_ub(186.0, 189.0, y3, y3 + 1.4, -2.0, 12.0, k.pier())                  # pump to the tank plinth


## A vertical n-sided drum (closed), centre (u, d), y0..y1, radius r.
func _vdrum(u: float, d: float, y0: float, y1: float, r: float, sides: int, sh) -> void:
	var c := _W(u, 0.0, d)
	var lo := PackedVector3Array()
	var hi := PackedVector3Array()
	for i in sides:
		var t := TAU * (float(i) + 0.5) / float(sides)
		lo.append(Vector3(c.x + cos(t) * r, y0, c.z + sin(t) * r))
		hi.append(Vector3(c.x + cos(t) * r, y1, c.z + sin(t) * r))
	for i in sides:
		var j := (i + 1) % sides
		var t := TAU * (float(i) + 1.0) / float(sides)
		b.quad(lo[i], lo[j], hi[j], hi[i], sh, Vector3(cos(t), 0.0, sin(t)))
	b.poly(hi, Plan.DEEP, Vector3.UP)
	b.poly(lo, Plan.DEEP, Vector3.DOWN)


## A louvre panel on a face of constant u looking inward (-u, toward the axis).
func _ux_louvre_in(u: float, y0: float, y1: float, d0: float, d1: float) -> void:
	_ub(u - 0.6, u, y0, y0 + 0.8, d0, d1, k.pier())
	_ub(u - 0.6, u, y1 - 0.8, y1, d0, d1, k.pier())
	_ub(u - 0.6, u, y0 + 0.8, y1 - 0.8, d0, d0 + 0.8, k.pier())
	_ub(u - 0.6, u, y0 + 0.8, y1 - 0.8, d1 - 0.8, d1, k.pier())
	_uquad(u - 0.02, d0 + 0.8, d1 - 0.8, y0 + 0.8, y1 - 0.8, -_nu(), Plan.DEEP)
	var y := y0 + 1.3
	while y < y1 - 1.4:
		_ub(u - 0.45, u, y, y + 0.35, d0 + 0.8, d1 - 0.8)
		y += 1.1


## A louvre panel on a face of constant u looking outward (+u): frame, DEEP back, slats.
func _ux_louvre(u: float, y0: float, y1: float, d0: float, d1: float) -> void:
	var nu := _nu()
	_ub(u, u + 0.6, y0, y0 + 0.8, d0, d1, k.pier())
	_ub(u, u + 0.6, y1 - 0.8, y1, d0, d1, k.pier())
	_ub(u, u + 0.6, y0 + 0.8, y1 - 0.8, d0, d0 + 0.8, k.pier())
	_ub(u, u + 0.6, y0 + 0.8, y1 - 0.8, d1 - 0.8, d1, k.pier())
	_uquad(u + 0.02, d0 + 0.8, d1 - 0.8, y0 + 0.8, y1 - 0.8, nu, Plan.DEEP)
	var y := y0 + 1.3
	while y < y1 - 1.4:
		_ub(u, u + 0.45, y, y + 0.35, d0 + 0.8, d1 - 0.8)
		y += 1.1


# =====================================================================================
# painted light helpers (as decks.gd)
# =====================================================================================

## An additive spill grid: origin + u * [0..1] + v * [0..1], nu x nv cells, lifted `lift` in front
## of the face with normal n; each vertex carries the warm light of srcs there.
func _spill(origin: Vector3, u: Vector3, v: Vector3, nu: int, nv: int, n: Vector3, srcs: Array, gain := 1.0, lift := 0.05) -> void:
	var grid: Array = []
	for j in nv + 1:
		var row: Array = []
		for i in nu + 1:
			var p := origin + u * (float(i) / nu) + v * (float(j) / nv)
			row.append([p + n * lift, Light.k_at(srcs, p, n) * gain])
		grid.append(row)
	var w := Light.WARM
	for j in nv:
		for i in nu:
			var q := [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
			var mx := 0.0
			for e in q:
				mx = maxf(mx, float(e[1]))
			if mx < 0.004:
				continue
			var pts := PackedVector3Array()
			var cs: Array = []
			for e in q:
				pts.append(e[0])
				cs.append(Color(w.r, w.g, w.b, clampf(float(e[1]), 0.0, 0.92)))
			b.view_origin = pts[0] + n * 1000.0
			b.glow_poly(pts, cs, 1.0, 1.0)
