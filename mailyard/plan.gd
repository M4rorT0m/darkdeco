extends RefCounted
## THE PLAN of scene "mailyard": THE MAIL YARD, the air-mail complex outside the city (part harbour,
## part freight yard, part fortress). BLOCKOUT ONLY: plain closed stone boxes at true size, so the
## layout and the scale can be judged in flight before real building starts. No windows, signs,
## figures or detail. The design source is mailyard/BLUEPRINT.html (blueprint v0), with the
## owner's v0.1 changes: a more compact complex (no bigger than the city, 1,170 x 930 m) and the
## new Tube Exchange with its pneumatic tube trunks (regions/tubes.gd). This file IS the blueprint in code: edit numbers here, never in the regions.
## Statics only; every region preloads this file.
##
## AXES (as in openworld/plan.gd): x east, d = depth NORTH, world z = -d, y up.
## Complex bounds x -585..585, d -430..500. The quay edge (south end of the deck) is d -180;
## south of it only the five finger piers reach out over the open air yard.
##
## HEIGHTS come from the open world's layer stack (OpenPlan.layer_y(i), i = 0..7 for L1..L8) and
## OpenPlan.ground_y(), never as plain numbers; offsets above a layer are fine. Defaults (layer gap
## 80, depth 450): ground -450, L1 0, L2 80, L3 144, L4 244, L5 316, L6 412, L7 480, L8 568.
##
## Rectangles are [x0, x1, d0, d1] in plan metres.
##
## TERRITORIES: one region file each (mailyard/regions/<name>.gd, all extend mailyard/kit.gd), so
## one agent per territory can work without sharing a file. Plan rectangles (rough, for orientation):
##   base     DECK [-585, 585, -180, 500] and everything under it down to the ground; the outer wall
##            ring, the rail gate lintel, the four CORNERS pylons
##   hall     HALL [-525, 95, -20, 180] (the Great Depot Hall, its monitor and crane bridges)
##   airyard  [-585, 135, -430, -20]: the five finger piers over the open air yard (d -430..-180),
##            their fin walls / stilts, gantry cranes, beacon pylons + lamps, the CRATE_YARD, the
##            quay road along d -180 (nothing built yet)
##   sheds    [-525, 265, 180, 500] (spine, sheds S1..S6, ROOST) plus SORT_TOWERS / galleries /
##            HALL_LINK [95, 265, 60, 200] and SUBSTATION [475, 555, 370, 440]
##   hq       [290, 585, -60, 310]: GATE_COURT with the visitor pad, GATEHOUSE, HQ_KEEP / tower /
##            control head, CUSTOMS; plus the gate bridge stub east of X1 (d GATE_D) and its piers
##   tubes    EXCHANGE [250, 450, 340, 470]; every trunk of trunks() wherever it runs; RAIL_HEAD
##            [125, 420, -160, -90], the track run through the rail gate, the viaduct east of X1
## SEAMS (who builds what where two territories meet):
##   - The deck surface (the top of the slab, any paving) belongs to base. A building's own floor
##     and roof, and anything standing on the deck, belong to that building's territory.
##   - The outer wall and the corner pylons belong to base; the gatehouse (in the east wall line)
##     belongs to hq. The customs house runs P.SINK into the east wall; that overlap is hq's.
##   - The spine's branches into the hall's north face belong to sheds and end at the hall's wall
##     plane (HALL[3]); the hall builds its north wall whole. The hall link (galleries) is sheds'.
##   - Trunks belong to tubes all the way into the faces they enter (drops into the exchange roof,
##     the HQ, the hall); the building only provides the face.
##   - Numbers shared by two territories live here; a region reads them, never copies them.

const OpenPlan = preload("res://openworld/plan.gd")

## Layer indices (L1 = 0 .. L8 = 7).
const L2 := 1
const L3 := 2
const L4 := 3
const L5 := 4
const L6 := 5
const L7 := 6

## Solids that stand on the deck start this far below its top, so no bottom face lies in the
## deck's top plane (no z-fighting, no back faces in the inside check). Same overlap where two
## solids meet end to end.
const SINK := 1.0

# ---------------------------------------------------------------------------------------------
# 1 / 2  outer wall and the deck

## 2: the deck (main level). Its top is L2; the slab below it is the undercroft.
const X0 := -585.0                     ## west edge of the deck (outer face of the west wall)
const X1 := 585.0                      ## east edge of the deck (outer face of the east wall)
const D_QUAY := -180.0                 ## the quay edge: the deck's south end
const D_NORTH := 500.0                 ## north edge (outer face of the north wall)
const DECK := [X0, X1, D_QUAY, D_NORTH]
const DECK_T := 20.0                   ## slab thickness (L2 - 20 .. L2)

## What carries the deck: "plinth" (a closed stepped solid down into the haze, the fortress on a
## rock; finger piers on fin walls) or "stilts" (the first blockout: a field of square piers).
const UNDER := "plinth"
## The plinth: steps from the deck's underside down to the ground; each step's bottom as a
## fraction of that height (uneven on purpose), each lower step PLINTH_STEP m wider per side.
## The top step is flush with the outer wall faces (the deck's edge).
const PLINTH_FRACS := [0.18, 0.47, 0.76, 1.0]
const PLINTH_STEP := 12.0
## Broad buttress fins on the long (north / south) faces, on every step: centres x, size.
const FIN_W := 30.0
const FIN_PROUD := 8.0
const FINS_SOUTH_X := [-395.0, -255.0, -115.0, 25.0, 175.0, 330.0, 480.0]   ## clear of the finger piers
const FINS_NORTH_X := [-510.0, -340.0, -170.0, 0.0, 170.0, 340.0, 510.0]
## Finger piers on "plinth": one fin wall under each pier's centre line, battered in x.
const PIER_FIN_T := 16.0               ## thickness at the top
const PIER_FIN_BATTER := 6.0           ## extra per side at the ground

## The links leaving the east wall (rail viaduct, gate bridge, tube trunks A / B / C) run this far
## past the wall and end as stubs. The open world lengthens the main ones (viaduct, trunk A) to
## reach the city: its installer sets the Engine meta LINK_MAIN_META (m) before building (an
## Engine meta, not a static var, so it survives the installer's live script reloads).
const LINK_LEN := 400.0
const LINK_MAIN_META := "mailyard_link_main"
## Heavy plain piers under the links outside the wall: one every LINK_PIER_STEP m.
const LINK_PIER_STEP := 150.0
const LINK_PIER := Vector2(14.0, 24.0) ## (along x, across) for the viaduct; the gate bridge's are as wide as the bridge

## "stilts": the deck's support piers, square, from the ground up into the slab, on a grid.
const PIER_W := 12.0
const PIER_XS := [-540.0, -420.0, -300.0, -180.0, -60.0, 60.0, 180.0, 300.0, 420.0, 540.0]
const PIER_DS := [-150.0, -30.0, 90.0, 210.0, 330.0, 450.0]

## 1: the outer wall, 20 m thick, top L2 + WALL_H. No south wall (the quay edge).
const WALL_T := 20.0
const WALL_H := 40.0
## East wall gaps: the rail gate (d centre RAIL_GATE_D, RAIL_W wide) and the gatehouse (d -30..90).
const RAIL_GATE_H := 30.0              ## clear height of the rail gate; a lintel closes above it

## 18: the corner pylons, 50 x 50, L2 .. L2 + 100.
const CORNER_H := 100.0
const CORNER_W := 50.0                 ## the walls run between the pylons
const CORNERS := [
	[-585.0, -535.0, 450.0, 500.0],    # NW
	[535.0, 585.0, 450.0, 500.0],      # NE
	[-585.0, -535.0, -180.0, -130.0],  # SW
	[535.0, 585.0, -180.0, -130.0],    # SE
]

# ---------------------------------------------------------------------------------------------
# 3  the Great Depot Hall (a hollow shell you can fly through)

const HALL := [-525.0, 95.0, -20.0, 180.0]   ## L2 .. L4
const HALL_SHELL := 6.0                ## wall and roof slab thickness
const HALL_DOOR_W := 60.0
const HALL_DOOR_H := 90.0
const HALL_DOORS_X := [-465.0, -325.0, -185.0, -45.0, 55.0]   ## south face, door centres
const HALL_END_DOOR_D := 80.0          ## one door in each end wall (west, east), centred here
## The roof monitor: a low flat raised strip along the ridge.
const MONITOR := [-485.0, 55.0, 60.0, 100.0]
const MONITOR_H := 12.0
## Two crane bridges inside: beams across the 200 m span (along d), wall to wall.
const CRANE_BRIDGE_XS := [-355.0, -95.0]
const CRANE_BRIDGE_Y := 130.0          ## beam centre above L2
const CRANE_BRIDGE_W := 12.0           ## along x
const CRANE_BRIDGE_H := 10.0

# ---------------------------------------------------------------------------------------------
# 4  the crate yard

const CRATE_YARD := [-525.0, 95.0, -160.0, -40.0]
## Five blocks of stacks (x0, x1), all d CRATE_D0..CRATE_D1; the lanes between them line up
## with the hall's south doors.
const CRATE_BLOCKS := [[-525.0, -490.0], [-440.0, -350.0], [-300.0, -210.0], [-160.0, -70.0], [-20.0, 30.0]]
const CRATE_D0 := -150.0
const CRATE_D1 := -50.0
const CRATE_SIZES := [6.0, 12.0, 18.0] ## crate widths and heights; every crate is CRATE_ROW deep
const CRATE_ROW := 18.0                ## row depth (along d); rows CRATE_ROW + CRATE_GAP apart
const CRATE_GAP := 2.0
const CRATE_MAX_STACK := 4
const CRATE_SEED := 4711

# ---------------------------------------------------------------------------------------------
# 5 / 6  the finger piers, their gantry cranes and the beacon pylons

const FINGER_XS := [-465.0, -325.0, -185.0, -45.0, 95.0]   ## pier centres
const FINGER_W := 40.0
const FINGER_D := [-430.0, -180.0]
const FINGER_T := 12.0                 ## slab thickness (L2 - 12 .. L2)
const FINGER_PIER_DS := [-390.0, -305.0, -220.0]             ## their own support piers (2 per row)
const FINGER_PIER_OFF := 12.0          ## support pier centres at pier centre +- this
const FINGER_PIER_W := 12.0

## One gantry crane per pier (same order as FINGER_XS): a solid portal frame across the pier.
const CRANE_DS := [-260.0, -330.0, -290.0, -360.0, -310.0]
const CRANE_LEG_SPAN := 70.0           ## leg centre to leg centre (across the pier, along x)
const CRANE_LEG := Vector2(10.0, 16.0) ## leg footprint (x, d)
const CRANE_BOOM_L := 150.0            ## along x
const CRANE_BOOM_D := 16.0
const CRANE_BOOM_H := 14.0
const CRANE_TOP := 150.0               ## boom top above L2
const CRANE_SILL_H := 10.0             ## the tie under the pier slab that joins the two legs
const CRANE_CAB := Vector3(12.0, 9.0, 12.0)   ## (x, y, d), hung under the boom
const CRANE_CAB_X := 22.0              ## cab centre east of the pier centre

## 6: beacon pylon at each pier head, L2 .. L3, one small amber lamp on top.
const BEACON := 30.0                   ## square
const BEACON_D := [-430.0, -400.0]
const LAMP := 3.0                      ## lamp box edge

# ---------------------------------------------------------------------------------------------
# 7 / 8 / 9  conveyor spine, sheds, sorting towers

const SPINE := [-525.0, 265.0, 200.0, 230.0]  ## L3 .. L3 + SPINE_H
const SPINE_H := 20.0
const SPINE_LEG_W := 8.0
const SPINE_LEG_XS := [-485.0, -405.0, -325.0, -245.0, -165.0, -85.0, -5.0, 75.0, 155.0, 235.0]
## Branches (straight boxes): to each shed (x0 + 25 .. x0 + 45, d 230..250) and to the hall's
## north face (x centre +- 10, d 180..200). They sit at the spine's height band, centred on L3
## for the sheds (whose roof is L3).
const SPINE_HALL_BRANCH_XS := [-425.0, -215.0, -5.0]

const SHED_X0S := [-525.0, -420.0, -315.0, -210.0, -105.0, 0.0]
const SHED_W := 70.0
const SHED_D := [250.0, 470.0]         ## L2 .. L3
const SHED_ROOF_INSET := 15.0          ## the low raised roof strip: inset from the long sides ...
const SHED_ROOF_H := 8.0               ## ... and its height above L3 (one flat step)

const SORT_TOWERS := [[125.0, 185.0, 60.0, 120.0], [205.0, 265.0, 60.0, 120.0]]   ## L2 .. L5
## Galleries (straight raised boxes, 20 m wide, 16 m tall): each tower to the spine, and the
## hall's east end to T1. The hall link runs above the east door (door top L2 + 90), at
## HALL_LINK_Y above L2, so the door stays clear to fly through.
const TOWER_GALLERIES := [[145.0, 165.0, 120.0, 200.0], [225.0, 245.0, 120.0, 200.0]]
const HALL_LINK := [95.0, 125.0, 82.0, 98.0]
const HALL_LINK_Y := 100.0
const GALLERY_H := 16.0

# ---------------------------------------------------------------------------------------------
# 10  rail head and viaduct

const RAIL_HEAD := [125.0, 420.0, -160.0, -90.0]
const PLATFORMS := [[125.0, 420.0, -160.0, -138.0], [125.0, 420.0, -110.0, -90.0]]
const PLATFORM_H := 2.0
const TRACK_BED := [125.0, 420.0, -138.0, -110.0]
const TRACK_BED_H := 0.6
## The run from the rail head to the rail gate, and the viaduct beyond it.
const RAIL_GATE_D := -110.0
const RAIL_W := 24.0
const VIADUCT_T := 12.0

# ---------------------------------------------------------------------------------------------
# 11  gate court, visitor pad, gatehouse, gate bridge

const GATE_COURT := [290.0, 535.0, -60.0, 120.0]   ## open deck (nothing built)
const PAD_C := Vector2(480.0, -20.0)
const PAD_R := 20.0                    ## octagon, 40 m across
const PAD_H := 0.5
const GATEHOUSE := [535.0, 585.0, -30.0, 90.0]     ## L2 .. L2 + 100
const GATEHOUSE_H := 100.0
const GATE_D := [15.0, 45.0]           ## the gate opening through it
const GATE_H := 30.0
const GATE_BRIDGE_T := 12.0

# ---------------------------------------------------------------------------------------------
# 12 / 13  HQ and the other buildings

const HQ_KEEP := [300.0, 460.0, 150.0, 310.0]   ## base footprint, L2 .. L4
const HQ_BATTER := 8.0                 ## the keep is this much narrower per side at its top
const HQ_TOWER := [350.0, 410.0, 200.0, 260.0]  ## L4 .. L7
const HQ_HEAD := [330.0, 430.0, 180.0, 280.0]   ## L6 .. L6 + HQ_HEAD_H
const HQ_HEAD_H := 40.0
## The single warm focal point: one thin amber band round the control head.
const HQ_STRIP_Y := 18.0               ## band bottom above L6
const HQ_STRIP_H := 3.0
const HQ_STRIP_PROUD := 0.5

const CUSTOMS := [480.0, 565.0, 150.0, 240.0]   ## L2 .. L2 + 80
const CUSTOMS_H := 80.0
const ROOST := [110.0, 220.0, 360.0, 470.0]     ## L2 .. L5
const SUBSTATION := [475.0, 555.0, 370.0, 440.0]   ## L2 .. L2 + 50
const SUBSTATION_H := 50.0

# ---------------------------------------------------------------------------------------------
# 14  the Tube Exchange and its pneumatic tube trunks (regions/tubes.gd)

const EXCHANGE := [250.0, 450.0, 340.0, 470.0]  ## L2 .. L3 + EXCHANGE_H, flat top
const EXCHANGE_H := 30.0
## Every tube runs at ONE height, TUBE_Y = L3 + TUBE_UP (between two layers on purpose). The
## exchange's roof (L3 + 30) lies below it, so every trunk starts TUBE_IN m inside the roof edge
## with a short vertical drop into the roof.
const TUBE_UP := 40.0
const TUBE_W := 2.0                    ## a tube: square, 2 m across
const TUBE_GAP := 0.6
const TUBE_COUNT := 4                  ## a trunk = 4 tubes side by side (9.8 m wide)
const TUBE_IN := 6.0
const CABLE := Color("#141d22")        ## = powerplant/plan.gd CABLE: near-black thin bands
const TUBE_PYLON_STEP := 90.0          ## pylons every 90 m where the trunk has nothing under it
const TUBE_PYLON_W := 4.0              ## the post; a TUBE_PYLON_HEAD square head carries the band
const TUBE_PYLON_HEAD := 12.0
## The trunks: see trunks() below (their outer ends follow the link lengths).

# ---------------------------------------------------------------------------------------------
# colours (= blank/plan.gd, powerplant/plan.gd: the shared stone palette; no fog in this scene)

const LIT := Color("#d08e4d")          ## the only warm colour: beacon lamps, the HQ band


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


static func deck_y() -> float:          ## the main level: L2
	return layer_y(L2)


static func link_main_len() -> float:  ## rail viaduct and trunk A
	if Engine.has_meta(LINK_MAIN_META):
		return float(Engine.get_meta(LINK_MAIN_META))
	return LINK_LEN


static func viaduct_x1() -> float:
	return X1 + link_main_len()


static func gate_bridge_x1() -> float:
	return X1 + LINK_LEN


## The x of the heavy piers under a link from the wall out to x_end.
static func link_pier_xs(x_end: float) -> Array:
	var r: Array = []
	var x := X1 + LINK_PIER_STEP
	while x < x_end - 10.0:
		r.append(x)
		x += LINK_PIER_STEP
	return r


## The trunks as plan polylines (x, d) of their centre lines, straight runs with mitred bends.
## The east trunks run ABOVE everything they cross (substation top L2 + 50, east wall L2 + 40,
## gatehouse L2 + 100, customs L2 + 80 all stay below TUBE_Y); A passes between the HQ keep and
## the customs house, C passes between the substation and the NE corner pylon.
static func trunks() -> Dictionary:
	var c_run := LINK_LEN - 35.0
	return {
		# A: east, then south between the keep and customs, then south-east, then east just north
		#    of the rail viaduct (which runs d -122..-98), over the wall and on with the viaduct
		"A": [Vector2(444.0, 355.0), Vector2(470.0, 355.0), Vector2(470.0, 0.0), Vector2(520.0, -85.0), Vector2(viaduct_x1(), -85.0)],
		# B: straight east over the substation and the wall
		"B": [Vector2(444.0, 405.0), Vector2(X1 + LINK_LEN, 405.0)],
		# C: east past the NE corner pylon's south side, over the wall, then north-east
		"C": [Vector2(444.0, 445.0), Vector2(X1 + 35.0, 445.0), Vector2(X1 + 35.0 + c_run * 0.7071, 445.0 + c_run * 0.7071)],
		# to the HQ: from the exchange's south face into the keep's (battered) north face
		"HQ": [Vector2(380.0, 346.0), Vector2(380.0, 302.0)],
		# to the hall: west past the roost's south side, then south over the sheds and the spine
		#    into the Great Depot Hall's north face
		"HALL": [Vector2(256.0, 350.0), Vector2(60.0, 350.0), Vector2(60.0, 176.0)],
	}


static func tube_y() -> float:          ## the centre height of every tube
	return layer_y(L3) + TUBE_UP


## The footprints [x0, x1, d0, d1] of everything a tube pylon must not stand on.
static func footprints() -> Array:
	var r: Array = [HALL, SPINE, HQ_KEEP, CUSTOMS, ROOST, SUBSTATION, EXCHANGE, GATEHOUSE]
	r.append([PAD_C.x - PAD_R - 6.0, PAD_C.x + PAD_R + 6.0, PAD_C.y - PAD_R - 6.0, PAD_C.y + PAD_R + 6.0])   # keep the visitor pad clear
	r.append_array(SORT_TOWERS)
	r.append_array(CORNERS)
	for x0 in SHED_X0S:
		r.append([x0, x0 + SHED_W, SHED_D[0], SHED_D[1]])
	r.append([X0, X1, D_NORTH - WALL_T, D_NORTH])
	r.append([X0, X0 + WALL_T, D_QUAY, D_NORTH])
	r.append([X1 - WALL_T, X1, D_QUAY, D_NORTH])
	return r
