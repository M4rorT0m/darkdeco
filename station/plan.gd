extends RefCounted
## THE PLAN of scene "station": a plain commercial block with a TRAIN STATION inside it and a
## straight tunnel through the whole building along x that the game's own train (scene 1's
## streamliner, scripts/actors/train.gd) drives through. Statics only; every other script of the
## scene preloads this file. Copied from blank/ (blank/plan.gd explains the conventions).
##
## DESIGN
##   name / purpose ......... "STATION": an office block whose L4 floor is a railway station; the
##                            line runs straight through the building, west face to east face.
##   silhouette ............. a calm square block (foot, one tall body, a two-step top: a setback
##                            tier and a low cap; no mast). Not the casino (no bundle of organ-pipe
##                            piers, no fan crown), not THE COURIER (no slab steps, clock or mast).
##   signature features ..... 1. the hole: a 28 m wide, 30 m tall clear tunnel through the building
##                               at L4, sky visible through it from west and east;
##                            2. a giant nested portal round each mouth (three stepped rings and a
##                               stepped crown, ~95 m tall, 82 m wide) on the west and east faces;
##                            3. the station front on the south face: a tall framed colonnade of
##                               five 44 m openings between broad piers, the warm hall behind it;
##                            4. one big lit sign "STATION" on the colonnade's head band.
##   human-scale places ..... the two platforms in the hall (L4, behind the colonnade, framed by the
##                            colonnade's pylons, head band and crown); the train in the mouths.
##   what is lit ............ the hall: a glowing glass back wall (the one warm focal place) whose
##                            painted light falls on the platforms, the soffit, the side walls and
##                            the colonnade's reveals; the sign; at most LIT_MAX (6) tall strips on
##                            the rest of the building (backdrop/base.gd lit_run counts them).
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. Axis x 0, d 0; the
## FRONT is the SOUTH face. The tunnel runs along x; its mouths are on the west and east faces.
## HEIGHTS from the open world's layer stack (OpenPlan.layer_y). Defaults (gap 80, depth 450):
## ground -450, L1 0, L2 80, L3 144, L4 244, L5 316, L6 412, L7 480, L8 568.
## SIZE: the lot is 120 m square; every solid inside +-60 m, except the track STUBS, which carry
## the deck and its two tracks out of both mouths to x = +-STUB_X (half way across the side canyon).
##
## PARTS (region files, flat seams):
##   foot     ground_y() .. body_y0()   plinth and root (regions/foot.gd)
##   body     body_y0()  .. top_y0()    the block with the HOLLOW (tunnel + hall) left out, its
##                                      relief and the few window runs (regions/body.gd)
##   portals  the two mouth frames, the track stubs, the rails (regions/portals.gd)
##   station  the colonnade on the front, the sign, the platforms, the hall's glass back wall,
##            platform-end railings and the hall's painted light (regions/station.gd)
##   top      top_y0() .. cap_y1()       setback tier and cap (regions/top.gd)
## The HOLLOW (hollow_boxes()) is owned by the body: its floor, walls and ceiling are faces of the
## body's closed solids. The body leaves the keep-outs front_clear() and portal_clear() plain.

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const LOT := 120.0

## Shared face colours (= blank/plan.gd, backdrop/plan.gd).
const WALL := Color("#1e2c32")
const WALL_X := Color("#223238")
const PIER := Color("#283840")
const DEEP := Color("#10181d")
const LIT := Color("#d08e4d")
const LIT_HOT := Color("#f6c27a")
const EDGE := Color("#6f8b93")

## Layers (indices into OpenPlan.layer_y).
const BODY_LAYER := 1          ## L2: seam foot | body
const DECK_LAYER := 3          ## L4: the track deck
const TOP_LAYER := 5           ## L6: seam body | top (the body's roof)
const CAP_LAYER := 6           ## L7: the setback tier's roof

## Half widths (m).
const HALF_FOOT := 58.0        ## the plinth
const HALF := 54.0             ## the body: pier fronts
const RECESS := 1.5            ## the body's core wall stands this far behind HALF
const HALF_TIER := 44.0        ## the setback tier on the roof
const HALF_CAP := 30.0         ## the cap
const CAP_H := 26.0            ## the cap's height above CAP_LAYER

## THE TUNNEL (clear opening, along x through the whole body).
const TUN_D := 0.0             ## centre line (d): the mouths sit centred on the side faces
const TUN_HW := 14.0           ## half width (d): 28 m clear
const TUN_H := 30.0            ## clear height above the deck
const TRACK_DS := [-4.0, 4.0]  ## the two track centre lines (d); south track first
const RAIL_GAUGE := 1.5
const RAIL_TOP := 0.25         ## rail top above the deck (= scripts/actors/train.gd RAIL)
const STUB_X := 75.0           ## the stubs end here (x = +-STUB_X)
const STUB_T := 6.0            ## the stub band's depth below the deck

## THE HALL (the tunnel widens into it in the middle, open to the front).
const HALL_HX := 36.0          ## half length along x
const HALL_N := 22.0           ## its back wall (d)
const HALL_H := 52.0           ## ceiling above the deck
const PLAT_H := 1.1            ## platform top above the deck
const PLAT_GAP := 2.2          ## platform edge from a track centre line

## THE COLONNADE (front, south face).
const FRONT_IN := -48.5        ## inner face of the colonnade wall (d)
const FRONT_OUT := -56.0       ## front of its pylons and head band (d)
const FRONT_PIER := -55.0      ## front of its piers and parapet (d)
const OPEN_N := 5
const OPEN_W := 9.6
const SILL_UP := 1.1           ## sill above the platform top (the parapet is the barrier)
const HEAD_UP := 46.0          ## opening head above the deck
const PYLON_X := 44.0          ## the frame's outer edge (x); the pylons run HALL_HX .. PYLON_X
const FRAME_Y0_DOWN := 8.0     ## the frame starts this far below the deck
const FRAME_TOP_UP := 78.0     ## the head band's top above the deck
const SIGN_TEXT := "STATION"
const SIGN_H := 11.0           ## letter height

## THE PORTALS (west and east mouths): rings around the clear opening, [grow t, grow y, proud].
const PORTAL_RINGS := [[8.0, 9.0, 1.5], [17.0, 21.0, 3.5], [27.0, 34.0, 5.6]]
const PORTAL_DOWN := 14.0      ## the ring posts start this far below the deck
const PORTAL_CROWN := [[27.0, 9.0], [15.0, 8.0]]  ## steps above the outer ring: [half t, height]

## Light budget outside the station (backdrop/base.gd lit_run reads backdrop/plan.gd LIT_MAX = 6).


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


static func body_y0() -> float:
	return OpenPlan.layer_y(BODY_LAYER)


static func top_y0() -> float:
	return OpenPlan.layer_y(TOP_LAYER)


static func cap_y0() -> float:
	return OpenPlan.layer_y(CAP_LAYER)


static func cap_y1() -> float:
	return cap_y0() + CAP_H


static func deck_y() -> float:
	return OpenPlan.layer_y(DECK_LAYER)


static func tunnel_top() -> float:
	return deck_y() + TUN_H


static func hall_top() -> float:
	return deck_y() + HALL_H


static func plat_y() -> float:
	return deck_y() + PLAT_H


static func sill_y() -> float:
	return plat_y() + SILL_UP


static func head_y() -> float:
	return deck_y() + HEAD_UP


static func frame_y0() -> float:
	return deck_y() - FRAME_Y0_DOWN


static func frame_top() -> float:
	return deck_y() + FRAME_TOP_UP


static func core() -> float:
	return HALF - RECESS


static func tun_d0() -> float:
	return TUN_D - TUN_HW


static func tun_d1() -> float:
	return TUN_D + TUN_HW


## The HOLLOW as boxes [x0, x1, y0, y1, d0, d1]: the tunnel (through the core) and the hall
## (from the colonnade's inner face to the back wall).
static func hollow_boxes() -> Array:
	var c := core()
	return [
		[-c, c, deck_y(), tunnel_top(), tun_d0(), tun_d1()],
		[-HALL_HX, HALL_HX, deck_y(), hall_top(), FRONT_IN, HALL_N],
	]


## The platforms [x0, x1, d0, d1] (top at plat_y()).
static func platforms() -> Array:
	return [
		[-HALL_HX, HALL_HX, FRONT_IN, float(TRACK_DS[0]) - PLAT_GAP],
		[-HALL_HX, HALL_HX, float(TRACK_DS[1]) + PLAT_GAP, HALL_N],
	]


## The front openings as [x0, x1] between the pylons, OPEN_N of OPEN_W with equal piers.
static func openings() -> Array:
	var span := HALL_HX * 2.0
	var pw := (span - OPEN_N * OPEN_W) / float(OPEN_N - 1)
	var r: Array = []
	for i in OPEN_N:
		var x0 := -HALL_HX + i * (OPEN_W + pw)
		r.append(Vector2(x0, x0 + OPEN_W))
	return r


## The front keep-out the body leaves plain (x0, y0, x1-x0, y1-y0): the colonnade frame and crown.
static func front_clear() -> Rect2:
	var y0 := frame_y0() - 2.0
	var y1 := frame_top() + 16.0
	return Rect2(-PYLON_X - 2.0, y0, (PYLON_X + 2.0) * 2.0, y1 - y0)


## The keep-out on the west and east faces round each mouth, in the face frame t (along the face)
## and y. On the east face t = -d, on the west face t = d (backdrop/base.gd face frames).
static func portal_clear(face: int) -> Rect2:
	var outer: Array = PORTAL_RINGS[PORTAL_RINGS.size() - 1]
	var tc := portal_tc(face)
	var hw := TUN_HW + float(outer[0]) + 2.0
	var y0 := deck_y() - PORTAL_DOWN - 2.0
	var y1 := tunnel_top() + float(outer[1]) + portal_crown_h() + 2.0
	return Rect2(tc - hw, y0, hw * 2.0, y1 - y0)


static func portal_crown_h() -> float:
	var h := 0.0
	for s in PORTAL_CROWN:
		h += float(s[1])
	return h


## The tunnel's centre in a side face's t (face 2 east: t = -d; face 3 west: t = d).
static func portal_tc(face: int) -> float:
	return -TUN_D if face == 2 else TUN_D


## The stone's soft height gradient (backdrop/plan.gd stone_lift with this building's roof).
static func roof_y() -> float:
	return top_y0()
