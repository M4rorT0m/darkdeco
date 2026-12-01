extends RefCounted
## THE PLAN of scene "station": MERIDIAN, a broad old-school DEPARTMENT STORE with a small
## RAILWAY STATION ("STATION WEST") at its foot. A straight tunnel runs through the whole building
## along x at L2; two of the game's own trains (scene 1's streamliner, scripts/actors/train.gd)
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
##   placement .............. lot F4 of the open world, across the 90 m main canyon from THE
##                            COURIER (F3), the front turned to face it: from the Courier's
##                            doorstep at L4 one looks straight across the bridge at the arcade
##                            and, with the lens shifted fully down beside the bridge, at the lit
##                            station at L2 (the lowest layer the lens test shows it clearly).
##   silhouette ............. a block of one lot (114 m), eaves at L6; a steep dark hipped roof
##                            over it; two square corner TOWERS on the front corners, full height,
##                            rising above the roof in two steps and ending in lit LIGHT COLUMNS;
##                            in the middle of the front a CENTRE PAVILION standing forward and
##                            rising above the eaves into a stepped GABLE crowned by the store's
##                            emblem, a big plain GLOBE with thin lit meridians. Not the casino (no
##                            organ-pipe shaft, no fan crown), not THE COURIER (no slab steps,
##                            clock drum, mast or ticker).
##   signature features ..... 1. the GLOBE on the gable (names the store without letters);
##                            2. at L4 a real ARCADE: a public walk 12 m deep behind five open
##                               round arches on heavy piers, tower to tower; behind it the store's
##                               real front (the inner wall) with a great glowing portal and two
##                               glowing show windows each side, their light falling through the
##                               arches; in front THE PLAZA on two giant stepped brackets and a
##                               flat arch, with lanterns, benches, a stand and people; the walk
##                               runs through both towers onto stubs on the side faces; from the
##                               plaza THE BRIDGE, a broad street across the main canyon;
##                            3. the pier front above: a close even row of slim stone piers, dark
##                               recessed glass; gargoyles on the string course over each pier;
##                            4. the towers with their light columns, one carrying a vertical
##                               blade sign MERIDIAN;
##                            5. at the foot, small: the station colonnade with STATION WEST, the
##                               tunnel (28 x 30 m) with its portals, the trains on 150 m of track.
##   human-scale places ..... the arcade walk at L4 (the city's walkway layer, like THE COURIER's
##                            entrance): the plaza, the inner portal, the tower archways and two
##                            stub heads for later bridges (east, west), the bridge to the
##                            Courier's doorstep; the station platforms at L2.
##   what is lit ............ the inner portal and four inner show windows (painted light through
##                            the arches onto piers, soffit, floor and ledge), MERIDIAN over the
##                            centre arch, the blade sign, the globe's meridians, five pier-front
##                            bays low, the light columns; the station's glass back wall and its
##                            sign; at most LIT_MAX (6) strips on the other faces.
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. Axis x 0, d 0; the
## FRONT is the long SOUTH face. The tunnel runs along x; its mouths are on the west and east faces.
## HEIGHTS from the open world's layer stack (OpenPlan.layer_y). Defaults (gap 80, depth 450):
## ground -450, L1 0, L2 80, L3 144, L4 244, L5 316, L6 412, L7 480, L8 568.
## SIZE: one lot: every solid inside x +-LOT_X / 2 = 60 and d +-LOT_D / 2 = 60, except named
## add-ons: THE PLAZA (to o 86) with its brackets, the two walkway stub heads at L4 (into the
## side canyons, for later bridges), THE BRIDGE across the main canyon, the gargoyles' heads (about 3 m
## past the lot) and the track STUBS, which carry the deck and its two tracks out of both mouths to
## x = +-STUB_X on one slim pier each (STUB_PIER_X, mid canyon).
##
## PARTS (region files, flat seams):
##   foot     ground_y() .. body_y0()   plinth and root, just under the station (regions/foot.gd)
##   body     body_y0()  .. top_y0()    the block with the HOLLOW (tunnel + hall) left out, the two
##                                      front towers' shafts, the relief and window runs of the
##                                      north, east and west faces and of the front below the store
##                                      (regions/body.gd)
##   portals  the two mouth frames, the track stubs and piers, the rails (regions/portals.gd)
##   station  the colonnade on the front at L2, the sign, the platforms, the hall's glass back
##            wall, platform-end railings and the hall's painted light (regions/station.gd)
##   store    the store front between the towers from the shop band to the cornice: the arcade
##            (arch wall, walk floor, inner wall with portal and show windows, painted light),
##            the stub heads, the centre pavilion, the sign, the string course
##            with its gargoyles, the pier front, the blade sign (regions/store.gd)
##   plaza    THE PLAZA, its brackets and flat arch, THE BRIDGE, paving, kerbs, all the L4
##            railings, lanterns, benches and the stand (regions/plaza.gd)
##   top      top_y0() .. the towers' caps: the hipped roof, the towers' steps and light columns,
##            the pavilion's gable and the globe (regions/top.gd)
## The arcade walk is a void in the body (walk_voids()): the body's core and tower shafts are built
## round it; the store part builds its floor, arch wall and inner wall relief.
## The HOLLOW (hollow_boxes()) is owned by the body: its floor, walls and ceiling are faces of the
## body's closed solids. The body leaves front_clear(), store_clears() and portal_clear() plain.

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const LOT_X := 120.0           ## along x: one lot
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
const DECK_LAYER := 1          ## L2: the track deck (chosen by the lens test from the Courier's doorstep)
const STORE_LAYER := 3         ## L4: the store's entrance (the layer of the city's walkways)
const TOP_LAYER := 5           ## L6: the eaves (seam body | top)
const FOOT_GAP := 16.0         ## the foot | body seam lies this far below the deck

## Half sizes (m). Pier fronts at HALF_X / HALF_D, the core wall RECESS behind them.
const HALF_X := 57.0
const HALF_D := 57.0
const RECESS := 1.5
const FOOT_OUT := 2.8          ## the plinth stands this far beyond the pier fronts
const CORNICE_H := 8.0         ## the body's head cornice under the eaves

## THE TOWERS: two square shafts on the front corners, body_y0() .. the eaves (body), then two
## steps and a light column above the roof (top). Inner edges at |x| = TOWER_X, d = -TOWER_D;
## they stand TOWER_OUT proud of the pier fronts on the front and the side.
const TOWER_X := 46.0
const TOWER_D := 46.0
const TOWER_OUT := 1.5
const TOWER_STEPS := [[0.0, 32.0], [2.0, 14.0]]   ## above the eaves: [inset, height]
const LIGHT_COL := [3.0, 16.0]                    ## the light column: [inset, height]
const TOWER_CAP := [2.5, 3.0]                     ## its stone cap: [inset, height]

## THE ROOF: a steep dark hipped roof over the main block, from the eaves.
const ROOF_IN := 14.0          ## the ridge plateau stands this far in from the eaves line
const ROOF_H := 30.0           ## its height above the eaves

## THE GARGOYLES: plain waterspouts on the string course over the arcade's piers.
const GARG_LEN := 5.5          ## reach out of the string course

## THE TUNNEL (clear opening, along x through the whole body).
const TUN_D := 0.0             ## centre line (d): the mouths sit centred on the side faces
const TUN_HW := 14.0           ## half width (d): 28 m clear
const TUN_H := 30.0            ## clear height above the deck
const TRACK_DS := [-4.0, 4.0]  ## the two track centre lines (d); south track first
const RAIL_GAUGE := 1.5
const RAIL_TOP := 0.25         ## rail top above the deck (= scripts/actors/train.gd RAIL)
const STUB_X := 75.0           ## the stubs end here (x = +-STUB_X), mid side canyon
const STUB_T := 6.0            ## the stub band's depth below the deck
const STUB_PIER_X := 68.0      ## a slim pier under each stub, in the side canyon, down to the ground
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
## Depths on the front are o = -d (out of the building).
const STORE_NAME := "MERIDIAN"
const STORE_SIGN_H := 6.0      ## letter height of the sign over the centre arch
const SHOP_DOWN := 12.0        ## the arcade's base course starts this far below the entrance level
## The arcade: the walk (floor at store_y()) between the inner wall and the arch wall.
const INNER_BACK := 40.5       ## the core's face behind the walk (o); the inner wall's relief stands on it
const WALK_IN := 42.5          ## the inner wall's front = the walk's back (o)
const WALK_OUT := 54.5         ## the arch wall's inner face = the walk's front (o)
const ARCH_FRONT := 57.5       ## the arch wall's front (o)
const WALK_H := 35.0           ## the walk's soffit above the entrance level
const ARC_TOP_UP := 30.0       ## the arch wall's top = the string course's foot, above the entrance
const COURSE_H := 5.0          ## the string course (the gargoyles' seat), up to WALK_H
## The five open arches of the arch wall: the centre one (in the pavilion) and two each side.
const CENTRE_HW := 8.0         ## clear half width of the centre arch
const CENTRE_OUT_HW := 10.0    ## its outer (pavilion) layer
const CENTRE_SPRING_UP := 26.0
const SHOW_C := [22.5, 37.5]   ## the side arches' centres (|x|)
const SHOW_HW := 4.5
const SHOW_SPRING_UP := 22.0
## The store's real front on the inner wall, behind the arches: [hw, outer layer hw, spring up, sill up].
const INNER_PORTAL := [6.0, 7.5, 17.0, 0.0]
const INNER_SHOW := [3.3, 4.3, 14.0, 1.5]
## Outside: the walkway stub heads on the side faces (the plaza and the bridge: below).
const SIDE_STUB_X := 75.0      ## the east / west stub heads end here (|x|), mid side canyon
## THE PLAZA (regions/plaza.gd): the public place at the entrance level in front of the arcade,
## tower to tower and round the towers' front corners into the side stub heads (one walkable
## surface), carried by ONE form: two giant stepped brackets off the towers' fronts with the
## plaza's front fascia between them as a flat arch, a frame round the station below.
const PLAZA_HX := 62.0         ## half width (x): 3.5 m past the towers' outer faces (58.5)
const PLAZA_OUT := 86.0        ## its open front edge (o): 28.5 m out of the arch wall
const PLAZA_T := 2.5           ## slab thickness
const BRACKET_X := [46.5, 61.5]   ## the brackets' x range (|x|), under the towers' fronts
const BRACKET_STEPS := [[86.0, 15.0], [79.0, 28.0], [72.0, 42.0], [65.0, 58.0]]   ## [out to o, depth below the plaza]
const ARCH_DEPTH := [4.5, 15.0]    ## the flat arch (front fascia): depth below the plaza at the centre / at the brackets
const ARCH_T := 4.0            ## its thickness (o), back from the front edge
## THE BRIDGE: a broad street from the plaza's front edge across the rest of the main canyon to
## THE COURIER's doorstep, no piers. In this design scene it simply ends in the air.
const BRIDGE_HW := 7.5         ## half width (x): 15 m
const BRIDGE_END := 154.0      ## its end (o) = the doorstep's edge: lot edge 60 + canyon 90 + the Courier's face 12 m in its lot - its doorstep 8
const BRIDGE_T := 1.8          ## deck thickness
const PAVE := 6.0              ## the paving squares (m), one pattern over plaza and bridge
## The furniture: tall lanterns on plinths [x, o] (the same kind on the plaza and along the
## bridge; the last pair stands at the Courier's end), benches [x, o, yaw], the stand.
const LANTERNS := [[-10.5, 84.4], [10.5, 84.4], [-36.0, 84.4], [36.0, 84.4],
	[-6.3, 108.0], [6.3, 108.0], [-6.3, 130.0], [6.3, 130.0], [-6.3, 151.6], [6.3, 151.6]]
const LANTERN_H := 5.8         ## the lantern's top above the floor
const BENCHES := [[-23.0, 82.0, 0.0], [23.0, 82.0, 0.0], [-47.0, 76.0, 0.0]]
const KIOSK := [45.0, 73.0]    ## the stand's centre (x, o); it faces +o (toward the bridge)
const KIOSK_SIZE := [5.0, 3.2, 3.3]   ## width (x), depth (o), height
## The people (station/actors/plaza_people.gd): [x, o, yaw (rad, 0 = facing +o, toward the
## Courier), walk phase (-1 = standing)].
const PLAZA_FIGURES := [
	[-2.4, 63.2, 1.28, -1.0], [0.4, 64.4, -2.03, -1.0], [2.4, 62.3, PI, 0.3],   # at the centre arch
	[43.8, 76.4, 2.55, -1.0], [46.4, 76.7, -2.55, -1.0],                         # at the stand
	[-2.6, 112.0, 0.0, 0.1], [3.1, 126.0, PI, 0.6],                              # crossing the bridge
	[-30.0, 85.2, 0.0, -1.0],                                                    # at the rail, looking down
	[-17.0, 71.0, 2.76, 0.8],                                                    # crossing the plaza
	[5.2, 89.5, -1.37, -1.0]]                                                    # waiting at the bridge's head
const TOWER_ARCH_H := 26.0     ## the archway through each tower, above the entrance level
## The centre pavilion and its gable (the gable and the globe: regions/top.gd).
const PAV_X := 14.0            ## half width
const PAV_FRONT := 60.0        ## its front (o), 2.5 m forward of the arch wall
const PAV_TOP_UP := 12.0       ## its body rises this far above the eaves
const GABLE := [[11.0, 8.0], [8.0, 7.0], [5.0, 6.0]]   ## steps on it: [half width, height]
const GLOBE_R := 7.0           ## the emblem: a plain globe, 14 m
const GLOBE_PLINTH := [4.0, 3.0]   ## its plinth: [half width, height]
## The quiet second sign: MERIDIAN stacked on the east tower's front.
const BLADE_H := 5.0
## The pier front over the string course: PIER_N + 1 slim piers, even, tower to tower.
const PIER_N := 14
const PIER_W := 2.4
const TRANSOMS := [0.3, 0.56, 0.8]   ## thin stone transoms, as fractions of the pier front height
## The lit bays (a loose group, low): [bay index 0..PIER_N-1, y0 above pier_y0(), length].
const LIT_BAYS := [[1, 4.0, 22.0], [2, 6.0, 16.0], [11, 5.0, 24.0], [12, 8.0, 16.0]]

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


static func walk_top() -> float:
	return store_y() + WALK_H


static func pav_top() -> float:
	return top_y0() + PAV_TOP_UP


## The walk's open volume [x0, x1, y0, y1, d0, d1]: tower to tower under the soffit, and through
## both towers (to the side faces) under the archways.
static func walk_voids() -> Array:
	return [
		[-TOWER_X, TOWER_X, store_y(), walk_top(), -WALK_OUT, -INNER_BACK],
		[-HALF_X - TOWER_OUT, -TOWER_X, store_y(), store_y() + TOWER_ARCH_H, -WALK_OUT, -INNER_BACK],
		[TOWER_X, HALF_X + TOWER_OUT, store_y(), store_y() + TOWER_ARCH_H, -WALK_OUT, -INNER_BACK],
	]


## The keep-out round the walk's exit on a side face (face frame t, y): the body leaves it open.
static func passage_clear(face: int) -> Rect2:
	var t0 := INNER_BACK if face == 2 else -WALK_OUT
	return Rect2(t0 - 1.0, store_y() - 3.0, WALK_OUT - INNER_BACK + 2.0, TOWER_ARCH_H + 5.0)


## The pier front: from the string course's top (= the walk's soffit) to the cornice.
static func pier_y0() -> float:
	return walk_top()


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
