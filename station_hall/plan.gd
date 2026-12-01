extends RefCounted
## THE PLAN of scene "station_hall": the inside of the station hall of scene "station"
## (MERIDIAN's foot, STATION WEST), at true scale, walkable. Statics only.
##
## The numbers of the hall are COPIED from station/plan.gd (HALL_*, PLAT_*, TRACK_DS, OPEN_*,
## TUN_*, FRONT_*, the glass wall of station/regions/station.gd). They are copied, not preloaded,
## because station/ is being reworked by another owner; if the exterior changes, change them here.
##
## AXES: as in scene "station": x east, d = depth NORTH, world z = -d.
## HEIGHTS: y = 0 is the PLATFORM TOP (station: plat_y()), so the mirrored floor
## (actors/reflection.gd) is the plane y = 0 as in the casino. The track deck is DECK_Y below.

## --- copied from station/plan.gd ---
const HALL_HX := 36.0          ## hall half length along x (x -36 .. 36)
const HALL_N := 22.0           ## the glass back wall (d)
const FRONT_IN := -51.5        ## inner face of the colonnade wall (d)
const FRONT_PIER := -58.0      ## outer face of the colonnade's piers and parapet (d)
const PLAT_H := 1.1            ## platform top above the track deck
const PLAT_GAP := 2.2          ## platform edge from a track centre line
const TRACK_DS := [-4.0, 4.0]  ## track centre lines (d), south first
const RAIL_GAUGE := 1.5
const RAIL_TOP := 0.25         ## rail top above the deck (= scripts/actors/train.gd RAIL)
const TUN_HW := 14.0           ## tunnel half width (d -14 .. 14)
const TUN_H := 30.0            ## tunnel clear height above the deck
const HALL_H := 40.0           ## hall ceiling above the deck
const OPEN_N := 5
const OPEN_W := 9.6
const SILL_UP := 1.1           ## colonnade sill above the platform (the parapet is the barrier)
const HEAD_UP := 34.0          ## opening head above the deck
const HEAD_STEP_W := 1.4       ## the stepped heads (station/regions/station.gd)
const HEAD_STEP_H := 3.2
const CORE_X := 130.5          ## the tunnel runs out to the building's west / east faces
const MULL_X := [-24.0, -12.0, 0.0, 12.0, 24.0]   ## glass wall mullion piers (station.gd)
const MULL_W := 1.4
const MULL_OUT := 1.2
const GLASS_HEAD := 3.5        ## stone band over the glass under the ceiling
const STATION_NAME := "STATION WEST"
const STORE_NAME := "MERIDIAN"

## --- derived, in this scene's heights (platform top = 0) ---
const DECK_Y := -PLAT_H                    ## -1.1
const RAIL_Y := DECK_Y + RAIL_TOP          ## -0.85
const CEIL_Y := HALL_H - PLAT_H            ## 38.9
const TUN_TOP := TUN_H - PLAT_H            ## 28.9
const SILL_Y := SILL_UP                    ## 1.1
const HEAD_Y := HEAD_UP - PLAT_H           ## 32.9
const GLASS_TOP := CEIL_Y - GLASS_HEAD     ## 35.4
const PLAT_S := [FRONT_IN, -4.0 - PLAT_GAP]   ## south platform d range: -51.5 .. -6.2
const PLAT_N := [4.0 + PLAT_GAP, HALL_N]      ## north platform: 6.2 .. 22

## --- this scene's own parts ---
## THE FOOTBRIDGE over both tracks, in the hall's middle (in front of the glass wall's middle
## pier). A slim deck along d at x BR_X0..BR_X1 on two piers (one on each platform); on each
## platform one straight flight along the platform, both landing on the deck's EAST side: the
## south flight rises WEST from its foot at x BR_X1 + FL_RUN, the north flight descends EAST.
const BR_X0 := -2.0
const BR_X1 := 1.6
const BR_TOP := 7.2            ## walking surface of the bridge
const BR_UNDER := 6.3          ## its underside (the train is about 4.6 m above the rail)
const BR_D := [-11.6, 11.6]    ## the deck's d range (both landings included)
const FL_S := [-11.6, -8.0]    ## south flight d range (also the south pier's)
const FL_N := [8.0, 11.6]      ## north flight d range (also the north pier's)
const FL_RUN := 13.4           ## each flight's run along x (rise BR_TOP: 28 deg)
const FL_STEPS := 40
const FL_SOFFIT := 0.9         ## the flight's stone body under the steps (vertical)
const PARA_H := 1.1            ## stone parapets (the barriers) above the walking surface
const PARA_T := 0.3

## THE MERIDIAN STAIR: a broad flight at the hall's WEST end, south of the tunnel, rising west
## into a tall recess cut into the west wall, to a landing with a lit doorway (the way up into
## the store; nothing beyond the door exists).
const MS_D := [-32.0, -20.0]   ## the recess and the flight (d)
const MS_FOOT_X := -21.0       ## the first riser (x)
const MS_TOP := 8.0            ## landing height
const MS_STEPS := 44
const MS_TOP_X := -37.0        ## the last riser (x): run 16 m
const MS_BACK_X := -47.0       ## the recess's back wall (x)
const MS_HEAD_Y := 21.0        ## the recess's ceiling
const DOOR_D := [-28.6, -23.4] ## the lit doorway in the back wall (d)
const DOOR_H := 6.0            ## above the landing

## Fittings (plan positions, d, x).
const CLOCK := Vector3(10.0, 15.2, -17.0)      ## hanging clock centre (x, y, d)
const CLOCK_R := 1.5
const BOARD := Vector3(10.0, 9.0, -17.0)       ## departure board: centre of its bottom edge (x, y, d); it hangs under the clock
const BOARD_W := 7.0
const BOARD_H := 3.2
const KIOSK := Vector3(14.0, 0.0, -42.0)       ## ticket booth centre (x, -, d)
const KIOSK_SIZE := Vector3(6.0, 3.6, 3.6)
const LANTERNS := [Vector2(28.0, -15.0), Vector2(6.0, -15.0), Vector2(-14.0, -15.0), Vector2(-2.0, 17.5), Vector2(-26.0, 17.5)]   ## (x, d)
const BENCHES := [Vector2(24.0, -40.0), Vector2(0.0, -40.0), Vector2(-18.0, -40.0), Vector2(-14.0, 18.0)]   ## (x, d) centre; benches run along x

## The walker's start on the south platform.
const START := Vector3(26.0, 0.0, 23.0)   ## world (z = -d): x 26, d -23


## world point from plan (x, y, d)
static func W(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d)


## The colonnade openings as [x0, x1], OPEN_N of OPEN_W with equal piers (station/plan.gd).
static func openings() -> Array:
	var span := HALL_HX * 2.0
	var pw := (span - OPEN_N * OPEN_W) / float(OPEN_N - 1)
	var r: Array = []
	for i in OPEN_N:
		var x0 := -HALL_HX + i * (OPEN_W + pw)
		r.append(Vector2(x0, x0 + OPEN_W))
	return r
