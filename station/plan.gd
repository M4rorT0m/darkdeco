extends RefCounted
## THE PLAN of scene "station": a big DEPARTMENT STORE ("KAUFHAUS") with a small RAILWAY STATION
## at its foot. A straight tunnel runs through the whole building along x at L1; two of the game's
## own trains (scene 1's streamliner, scripts/actors/train.gd) drive through it and stop in the
## station hall. Statics only; every other script of the scene preloads this file. Copied from
## blank/ (blank/plan.gd explains the conventions).
##
## DESIGN
##   name / purpose ......... "KAUFHAUS": a department store over a railway station; the line
##                            runs straight through the building's foot, west face to east face.
##   silhouette ............. a broad calm block that uses the whole lot (114 m) from the foot up
##                            to L7, a setback tier to L8 and a low cap. On the front ONE giant
##                            composition: a glowing three-pane atrium between two broad pylons
##                            that end in lit light-columns, the name sign across the front under
##                            the cornice. Not the casino (no organ-pipe bundle, no fan crown), not
##                            THE COURIER (no slab steps, clock drum, mast or ticker), not the
##                            backdrop buildings (they have no atrium, pylons or sign).
##   signature features ..... 1. the atrium: three panes 9 m x 122 m, brighter low;
##                            2. the pylons with their light columns;
##                            3. the sign KAUFHAUS (about 3x the station sign's letters);
##                            4. at the foot, small: the station colonnade with STATION, the hole
##                               (28 x 30 m) and its portals, the trains on 280 m of track.
##   human-scale places ..... the store entrance at L4: a doorstep with a marquee and three lit
##                            doors, the atrium rising from it, two show windows on each side;
##                            the station platforms at L1 behind the colonnade.
##   what is lit ............ the atrium, the light columns, the sign, the doors, the marquee's
##                            underside, four show windows (each lighting its sill and reveals);
##                            the station's glass back wall and its sign; at most LIT_MAX (6) tall
##                            strips on the other three faces (backdrop/base.gd lit_run).
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. Axis x 0, d 0; the
## FRONT is the SOUTH face. The tunnel runs along x; its mouths are on the west and east faces.
## HEIGHTS from the open world's layer stack (OpenPlan.layer_y). Defaults (gap 80, depth 450):
## ground -450, L1 0, L2 80, L3 144, L4 244, L5 316, L6 412, L7 480, L8 568.
## SIZE: the lot is 120 m square; every solid inside +-60 m, except named add-ons: the doorstep
## and marquee (about 6 m into the canyon) and the track STUBS, which carry the deck and its two
## tracks out of both mouths to x = +-STUB_X on one slim pier each (STUB_PIER_X, mid canyon).
##
## PARTS (region files, flat seams):
##   foot     ground_y() .. body_y0()   plinth and root, just under the station (regions/foot.gd)
##   body     body_y0()  .. top_y0()    the block with the HOLLOW (tunnel + hall) left out, its
##                                      relief and the few window runs (regions/body.gd)
##   portals  the two mouth frames, the track stubs and piers, the rails (regions/portals.gd)
##   station  the colonnade on the front at L1, the sign STATION, the platforms, the hall's
##            glass back wall, platform-end railings and the hall's painted light (regions/station.gd)
##   store    the store front: shop band with doors and show windows, doorstep, marquee, atrium,
##            pylons, light columns, the sign (regions/store.gd)
##   top      top_y0() .. cap_y1()       setback tier to L8 and the cap (regions/top.gd)
## The HOLLOW (hollow_boxes()) is owned by the body: its floor, walls and ceiling are faces of the
## body's closed solids. The body leaves front_clear(), store_clears() and portal_clear() plain.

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
const DECK_LAYER := 0          ## L1: the track deck (the station sits at the building's foot)
const STORE_LAYER := 3         ## L4: the store's entrance (the layer of the city's walkways)
const TOP_LAYER := 6           ## L7: seam body | top (the body's roof, the store sign under it)
const ROOF_LAYER := 7          ## L8: the setback tier's roof
const FOOT_GAP := 16.0         ## the foot | body seam lies this far below the deck

## Half widths (m). Every solid inside +-LOT / 2 = 60 (pier fronts at HALF, proud parts <= 60).
const HALF_FOOT := 59.8        ## the plinth
const HALF := 57.0             ## the body: pier fronts
const RECESS := 1.5            ## the body's core wall stands this far behind HALF
const HALF_TIER := 46.0        ## the setback tier on the roof (L7 .. L8)
const HALF_CAP := 32.0         ## a low cap on it
const CAP_H := 10.0            ## the cap's height above ROOF_LAYER

## THE TUNNEL (clear opening, along x through the whole body).
const TUN_D := 0.0             ## centre line (d): the mouths sit centred on the side faces
const TUN_HW := 14.0           ## half width (d): 28 m clear
const TUN_H := 30.0            ## clear height above the deck
const TRACK_DS := [-4.0, 4.0]  ## the two track centre lines (d); south track first
const RAIL_GAUGE := 1.5
const RAIL_TOP := 0.25         ## rail top above the deck (= scripts/actors/train.gd RAIL)
const STUB_X := 140.0          ## the stubs end here (x = +-STUB_X), half way into the next lots
const STUB_T := 6.0            ## the stub band's depth below the deck
const STUB_PIER_X := 75.0      ## a slim pier under each stub, mid canyon, down to the ground
const STUB_PIER_W := 3.0       ## its width along x (across d it is the deck's width less 6 m)

## THE HALL (the tunnel widens into it in the middle, open to the front).
const HALL_HX := 36.0          ## half length along x
const HALL_N := 22.0           ## its back wall (d)
const HALL_H := 40.0           ## ceiling above the deck
const PLAT_H := 1.1            ## platform top above the deck
const PLAT_GAP := 2.2          ## platform edge from a track centre line

## THE COLONNADE (the station's front on the south face).
const FRONT_IN := -51.5        ## inner face of the colonnade wall (d)
const FRONT_OUT := -59.0       ## front of its pylons and head band (d)
const FRONT_PIER := -58.0      ## front of its piers and parapet (d)
const OPEN_N := 5
const OPEN_W := 9.6
const SILL_UP := 1.1           ## sill above the platform top (the parapet is the barrier)
const HEAD_UP := 34.0          ## opening head above the deck
const PYLON_X := 42.0          ## the frame's outer edge (x); the pylons run HALL_HX .. PYLON_X
const FRAME_Y0_DOWN := 8.0     ## the frame starts this far below the deck
const FRAME_TOP_UP := 50.0     ## the head band's top above the deck
const SIGN_TEXT := "STATION"
const SIGN_H := 6.5            ## letter height (the store's sign is about three times this)

## THE PORTALS (west and east mouths): rings around the clear opening, [grow t, grow y, proud].
const PORTAL_RINGS := [[6.0, 6.0, 1.5], [12.0, 13.0, 3.0], [19.0, 21.0, 4.5]]
const PORTAL_DOWN := 14.0      ## the ring posts start this far below the deck
const PORTAL_CROWN := [[20.0, 6.0], [11.0, 5.0]]  ## steps above the outer ring: [half t, height]

## THE STORE FRONT (south face, L4 .. the body's roof): see regions/store.gd.
const STORE_NAME := "KAUFHAUS"
const STORE_SIGN_H := 18.0     ## letter height of the store sign
const SHOP_DOWN := 12.0        ## the shop floor band starts this far below the entrance level
const SHOP_UP := 28.0          ## ... and ends this far above it
const ATRIUM_HX := 22.0        ## the atrium between the pylons (x +-)
const PANES := [[-16.0, -8.5], [-3.75, 3.75], [8.5, 16.0]]  ## the three great panes (x)
const PANE_SILL_UP := 14.0     ## pane sill above the entrance level
const PANE_HEAD_UP := 150.0    ## pane head above the entrance level
const ATRIUM_TOP_UP := 176.0   ## the atrium's head band top above the entrance level
const SPYLON_X := [22.0, 32.0] ## the store pylons (x, both sides)
const SPYLON_TOP_UP := 176.0   ## pylon top above the entrance level
const LIGHT_COL_H := 16.0      ## the lit light-column on each pylon
const SIGN_BAND := [446.0 - 480.0, 472.0 - 480.0]   ## the sign band (y) relative to top_y0()
const DOORSTEP := [18.0, 8.0]  ## half width (x), depth out of the pier fronts (d)
const SHOW_X := [[33.5, 39.5], [42.5, 48.5]]   ## the show-window bays (|x|), both sides

## Light budget outside the station and the store front (backdrop/base.gd lit_run reads
## backdrop/plan.gd LIT_MAX = 6).


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


static func body_y0() -> float:
	return deck_y() - FOOT_GAP


static func top_y0() -> float:
	return OpenPlan.layer_y(TOP_LAYER)


static func cap_y0() -> float:
	return OpenPlan.layer_y(ROOF_LAYER)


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


static func store_y() -> float:
	return OpenPlan.layer_y(STORE_LAYER)


static func shop_y0() -> float:
	return store_y() - SHOP_DOWN


static func shop_y1() -> float:
	return store_y() + SHOP_UP


static func atrium_top() -> float:
	return store_y() + ATRIUM_TOP_UP


static func sign_y0() -> float:
	return top_y0() + float(SIGN_BAND[0])


static func sign_y1() -> float:
	return top_y0() + float(SIGN_BAND[1])


## The store front's keep-outs on the south face (the body leaves them plain core wall):
## the shop floor band (full width), the atrium with its pylons and light columns, the sign band.
static func store_clears() -> Array:
	var w := HALF - 7.0
	var px: float = SPYLON_X[1] + 1.0
	return [
		Rect2(-w, shop_y0() - 1.0, w * 2.0, shop_y1() - shop_y0() + 2.0),
		Rect2(-px, shop_y0() - 1.0, px * 2.0, atrium_top() + LIGHT_COL_H - shop_y0() + 4.0),
		Rect2(-w, sign_y0() - 1.0, w * 2.0, sign_y1() - sign_y0() + 2.0),
	]


## The stone's soft height gradient (backdrop/plan.gd stone_lift with this building's roof).
static func roof_y() -> float:
	return top_y0()
