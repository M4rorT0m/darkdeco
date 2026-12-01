extends RefCounted
## THE PLAN of scene "station": MERIDIAN, a broad old-school DEPARTMENT STORE with a small
## RAILWAY STATION ("STATION WEST") at its foot. A straight tunnel runs through the whole building
## along x at L1; two of the game's own trains (scene 1's streamliner, scripts/actors/train.gd)
## drive through it and stop in the station hall. Statics only; every other script of the scene
## preloads this file. Copied from blank/ (blank/plan.gd explains the conventions).
##
## DESIGN
##   name / purpose ......... "MERIDIAN" (STORE_NAME): a department store over a railway station;
##                            the line runs straight through the building's foot, west to east.
##   references ............. Berlin's old department stores (Wertheim Leipziger Platz, Karstadt
##                            Hermannplatz, Tietz, KaDeWe), translated into the flat painted style:
##                            close full-height stone piers, one great arched portal, a heavy dark
##                            roof, corner towers ending in light columns, gargoyles (Chrysler).
##   silhouette ............. a BROAD, low block: 264 m along the line (two lots and the canyon
##                            between them), one lot deep, eaves at L6; a steep dark hipped roof
##                            over it; two square corner TOWERS on the front corners, full height,
##                            rising above the roof in two steps and ending in lit LIGHT COLUMNS;
##                            on each tower's first setback three big faceted GARGOYLES reaching
##                            out against the sky. Not the casino (no organ-pipe shaft, no fan
##                            crown), not THE COURIER (no slab steps, clock drum, mast or ticker).
##   signature features ..... 1. the pier front: above L4 a close even row of slim stone piers
##                               through all storeys, dark recessed glass between them;
##                            2. at L4 an ARCADE: ONE great round-arched portal (nested reveals)
##                               and three round-arched show windows on each side between heavy
##                               piers; MERIDIAN in the band over the portal;
##                            3. the roof, the towers with their light columns, the gargoyles;
##                            4. at the foot, small: the station colonnade with STATION WEST, the
##                               tunnel (28 x 30 m) with its portals, the trains on 430 m of track.
##   human-scale places ..... the store entrance at L4: a doorstep with a railing in front of the
##                            great portal, its doors and warm glass; the station platforms at L1.
##   what is lit ............ the portal's doors and glass, six show windows (each lighting its
##                            sill and reveals), the sign; a loose group of five pier-front bays
##                            low on the front; the light columns; the station's glass back wall
##                            and its sign; at most LIT_MAX (6) strips on the other faces.
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. Axis x 0, d 0; the
## FRONT is the long SOUTH face. The tunnel runs along x; its mouths are on the west and east faces.
## HEIGHTS from the open world's layer stack (OpenPlan.layer_y). Defaults (gap 80, depth 450):
## ground -450, L1 0, L2 80, L3 144, L4 244, L5 316, L6 412, L7 480, L8 568.
## SIZE: two lots and the canyon between them: every solid inside x +-LOT_X / 2 = 135 and
## d +-LOT_D / 2 = 60, except named add-ons: the doorstep (about 5 m into the canyon), the
## gargoyles' heads (up to about 6 m past the lot) and the track STUBS, which carry the deck and
## its two tracks out of both mouths to x = +-STUB_X on one slim pier each (STUB_PIER_X, mid canyon).
##
## PARTS (region files, flat seams):
##   foot     ground_y() .. body_y0()   plinth and root, just under the station (regions/foot.gd)
##   body     body_y0()  .. top_y0()    the block with the HOLLOW (tunnel + hall) left out, the two
##                                      front towers' shafts, the relief and window runs of the
##                                      north, east and west faces and of the front below the store
##                                      (regions/body.gd)
##   portals  the two mouth frames, the track stubs and piers, the rails (regions/portals.gd)
##   station  the colonnade on the front at L1, the sign, the platforms, the hall's glass back
##            wall, platform-end railings and the hall's painted light (regions/station.gd)
##   store    the store front between the towers from the shop band to the cornice: arcade with
##            portal and show windows, sign, doorstep, string course, pier front (regions/store.gd)
##   top      top_y0() .. the towers' caps: the hipped roof, the towers' steps and light columns,
##            the gargoyles (regions/top.gd)
## The HOLLOW (hollow_boxes()) is owned by the body: its floor, walls and ceiling are faces of the
## body's closed solids. The body leaves front_clear(), store_clears() and portal_clear() plain.

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const LOT_X := 270.0           ## along x: two lots of 120 m and the 30 m canyon between them
const LOT_D := 120.0           ## along d: one lot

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
const TOP_LAYER := 5           ## L6: the eaves (seam body | top)
const FOOT_GAP := 16.0         ## the foot | body seam lies this far below the deck

## Half sizes (m). Pier fronts at HALF_X / HALF_D, the core wall RECESS behind them.
const HALF_X := 132.0
const HALF_D := 57.0
const RECESS := 1.5
const FOOT_OUT := 2.8          ## the plinth stands this far beyond the pier fronts
const CORNICE_H := 8.0         ## the body's head cornice under the eaves

## THE TOWERS: two square shafts on the front corners, body_y0() .. the eaves (body), then two
## steps and a light column above the roof (top). Inner edges at |x| = TOWER_X, d = -TOWER_D;
## they stand TOWER_OUT proud of the pier fronts on the front and the side.
const TOWER_X := 118.0
const TOWER_D := 44.0
const TOWER_OUT := 1.5
const TOWER_STEPS := [[0.0, 32.0], [2.5, 14.0]]   ## above the eaves: [inset, height]
const LIGHT_COL := [4.0, 16.0]                    ## the light column: [inset, height]
const TOWER_CAP := [3.0, 3.0]                     ## its stone cap: [inset, height]

## THE ROOF: a steep dark hipped roof over the main block, from the eaves.
const ROOF_IN := 15.0          ## the ridge plateau stands this far in from the eaves line
const ROOF_H := 30.0           ## its height above the eaves

## THE GARGOYLES: big faceted waterspouts on the towers' first setback.
const GARG_LEN := 10.0         ## reach out of the tower face

## THE TUNNEL (clear opening, along x through the whole body).
const TUN_D := 0.0             ## centre line (d): the mouths sit centred on the side faces
const TUN_HW := 14.0           ## half width (d): 28 m clear
const TUN_H := 30.0            ## clear height above the deck
const TRACK_DS := [-4.0, 4.0]  ## the two track centre lines (d); south track first
const RAIL_GAUGE := 1.5
const RAIL_TOP := 0.25         ## rail top above the deck (= scripts/actors/train.gd RAIL)
const STUB_X := 215.0          ## the stubs end here (x = +-STUB_X), well into the next lots
const STUB_T := 6.0            ## the stub band's depth below the deck
const STUB_PIER_X := 150.0     ## a slim pier under each stub, mid canyon, down to the ground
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
const SIGN_TEXT := "STATION WEST"
const SIGN_H := 4.0            ## letter height

## THE PORTALS (west and east mouths): rings around the clear opening, [grow t, grow y, proud].
const PORTAL_RINGS := [[6.0, 6.0, 1.5], [12.0, 13.0, 3.0], [19.0, 21.0, 4.5]]
const PORTAL_DOWN := 14.0      ## the ring posts start this far below the deck
const PORTAL_CROWN := [[20.0, 6.0], [11.0, 5.0]]  ## steps above the outer ring: [half t, height]

## THE STORE FRONT (south face between the towers, the shop band .. the cornice): regions/store.gd.
const STORE_NAME := "MERIDIAN"
const STORE_SIGN_H := 6.0      ## letter height of the store sign (over the portal)
const SHOP_DOWN := 12.0        ## the arcade's base course starts this far below the entrance level
const ARC_TOP_UP := 62.0       ## the arcade's top above the entrance level
const COURSE_H := 5.0          ## the string course over the arcade
## The portal: four arched layers stepping out (nested reveals), [half width, front out (o)].
const PORTAL_LAYERS := [[10.0, 56.4], [13.0, 57.5], [16.0, 58.5], [19.0, 59.5]]
const PORTAL_X := 25.0         ## the portal block's half width (its outer layers)
const PORTAL_SPRING_UP := 30.0 ## the arches spring this far above the entrance level
## The show windows: three on each side, centres |x|, two arched layers (inner, front half width).
const SHOW_C := [40.5, 71.5, 102.5]
const SHOW_W := [7.0, 9.5]
const SHOW_SILL_UP := 2.0
const SHOW_SPRING_UP := 24.0
const DOORSTEP := [22.0, 5.0]  ## half width (x), depth out of the portal front (d)
## The pier front over the string course: PIER_N + 1 slim piers, even, tower to tower.
const PIER_N := 36
const PIER_W := 2.4
const TRANSOMS := [0.3, 0.56, 0.8]   ## thin stone transoms, as fractions of the pier front height
## The lit bays (a loose group, low): [bay index 0..PIER_N-1, y0 above pier_y0(), length].
const LIT_BAYS := [[7, 4.0, 22.0], [8, 4.0, 16.0], [9, 9.0, 20.0], [26, 6.0, 18.0], [27, 6.0, 24.0]]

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


static func core_x() -> float:
	return HALF_X - RECESS


static func core_d() -> float:
	return HALF_D - RECESS


## Outward distance of a face's core wall / pier fronts (face frames of backdrop/base.gd:
## 0 north, 1 south, 2 east, 3 west).
static func core_o(face: int) -> float:
	return core_d() if face < 2 else core_x()


static func half_o(face: int) -> float:
	return HALF_D if face < 2 else HALF_X


static func tun_d0() -> float:
	return TUN_D - TUN_HW


static func tun_d1() -> float:
	return TUN_D + TUN_HW


## The HOLLOW as boxes [x0, x1, y0, y1, d0, d1]: the tunnel (through the core) and the hall
## (from the colonnade's inner face to the back wall).
static func hollow_boxes() -> Array:
	return [
		[-core_x(), core_x(), deck_y(), tunnel_top(), tun_d0(), tun_d1()],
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


static func arc_top() -> float:
	return store_y() + ARC_TOP_UP


## The pier front: from the string course's top to the cornice under the eaves.
static func pier_y0() -> float:
	return arc_top() + COURSE_H


static func pier_y1() -> float:
	return top_y0() - CORNICE_H


## The store front's keep-out on the south face (the body builds nothing there): between the
## towers from the shop band's foot up to the cornice.
static func store_clears() -> Array:
	return [Rect2(-TOWER_X, shop_y0() - 1.0, TOWER_X * 2.0, pier_y1() - shop_y0() + 1.0)]


## The tower shaft on side sx (-1 west, +1 east) as [x0, x1, d0, d1].
static func tower_box(sx: float) -> Array:
	var a := sx * TOWER_X
	var e := sx * (HALF_X + TOWER_OUT)
	return [minf(a, e), maxf(a, e), -(HALF_D + TOWER_OUT), -TOWER_D]


## The stone's soft height gradient (backdrop/plan.gd stone_lift with this building's roof).
static func roof_y() -> float:
	return top_y0()
