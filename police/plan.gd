extends RefCounted
## THE PLAN of scene "police": ONE BUILDING, the city's police headquarters, called CENTRAL
## ("take him to Central"). Statics only; every other script of the scene preloads this file.
## Made from the template blank/ (docs/BUILDING_GUIDE.md); the style rules are in the skill
## .agents/skills/darkdeco-style/SKILL.md. There is no reference picture: the design is this block.
## The full room programme (who works where, the numbers behind it) is police/PROGRAM.html.
##
## DESIGN
##   name / purpose ......... CENTRAL, the one police headquarters of a vertical city of about three
##                            million people on eight walkable layers, with flying cars. It polices
##                            every layer and every direction from one house, so it is built round
##                            DISPATCH: a landing deck with a hangar on each of its four sides, at
##                            four different heights, a public door on the city's walkway layer, a
##                            closed custody foot, and a watch room above everything.
##   period / manner ........ the casino and THE COURIER are 1920s deco. This is the same city's
##                            public-works building of a decade later: stripped, heavy, BRUTALIST.
##                            Only slabs, slots, fins, blind walls, cantilevers and splayed
##                            soffits. NO arches, NO columns, NO ornament, NO statues, NO gargoyles
##                            (the neighbours have all of those). Blunt forms only: no spire, no
##                            pyramid, no rows of teeth along an edge (user feedback 2026-12-04).
##   silhouette ............. a HAMMERHEAD ON A CROSS. A square podium (the foot, up to L3). On it
##                            a CRUCIFORM shaft: a square core with four wings, one per side. The
##                            wings stop at different heights and their flat roofs are the landing
##                            decks: north L5, east and west L6, south (the front) L7. The core
##                            runs on to L8, narrows to a neck and carries THE WATCH: a broad flat
##                            head that overhangs the neck on all four sides on one clean splayed
##                            soffit. On its roof one blunt radio block, dishes, short aerials
##                            and two tall stepped masts off the axis (the user asked for radio
##                            gear and for aerials sized to the building; flat tops, no spire).
##                            From the side a stair up from the north deck to the front wing.
##                            THE DEPOT (see the block at the end): the tower alone read as thin
##                            ("doesn't yet feel like a giant police headquarters"), so from the
##                            door's layer down the house spreads over the lot on each side:
##                            the MOTOR POOL west, the HOLDING HOUSE east, unlike each other
##                            (two equal shoulders beside a tower would be a church front).
##                            Differs from: the casino (pier bundle, fan crown), THE COURIER
##                            (stepped slab, clock drum, mast), MERIDIAN (block, hipped roof,
##                            corner towers), AURELIAN (sheer shaft, roof temple), VALMONT (cascade
##                            of terraces, glass pavilion), the backdrop's BEACON TOWER (very slim,
##                            glazed room and beacon drum) and TRANSIT AUTHORITY (a gate).
##   signature features ..... 1 THE WATCH: the overhanging head, a recessed dark glass slot on
##                              each face (a few lit segments, never a lit band), POLICE in lit
##                              capitals on its south and north faces, two slow searchlights.
##                            2 THE FOUR DECKS: on each wing roof a hooded hangar mouth glowing
##                              from inside, a cantilevered canopy slab, one giant lit numeral.
##                            3 THE DOOR: the public entrance on L4 in the foot of a slot that
##                              runs the whole height of the front wing, under one great
##                              cantilevered canopy, between two tall lamp pylons (the pair of
##                              lamps every police house has).
##                            4 THE FOOT: blind, with the cell tiers as groups of tall dark
##                              slits, the sally port and the great north-light window of the
##                              autopsy theatres on the north face, a closed prisoner bridge stub.
##   who is where (bottom to top; details in PROGRAM.html):
##                            ground .. L1  ROOT: plant, magazine, deep evidence vault, impound
##                            L1 .. L2     CUSTODY: sally port (north), booking, line-up, the cell
##                                         tiers (east and west), coroner's dock (west)
##                            L2 .. L3     FORENSICS: mortuary and autopsy theatres (north light),
##                                         crime laboratory, identification bureau, evidence
##                                         intake; the prisoner bridge to the courts (east)
##                            L3 .. L4     PATROL: muster halls, lockers, armoury counter,
##                                         the foot patrol's layer posts
##                            L4           PUBLIC HALL behind the front door: desk, complaints,
##                                         permits, lost property, press room
##                            L4 .. L5     DETECTIVE BUREAU: squads, interview rooms, records in use
##                            L5 deck N    TRANSPORT: prisoner wagons, coroner, heavy lift (bay 3)
##                            L5 .. L6     TRAFFIC (the sky lanes), training, canteen, surgery
##                            L6 decks E W PATROL FLIGHTS east and west (bays 2 and 4)
##                            L6 .. L7     ADMINISTRATION, internal affairs, legal, the court desk
##                            L7 deck S    COMMAND flight: the flying squad, the chief (bay 1)
##                            L7 .. L8     COMMAND: the commissioner, the staff, the situation room
##                            neck         telephone exchange, call-box switchboard, teleprinters
##                            THE WATCH    central dispatch round the city map table, the look-out
##                                         gallery on all four sides, radio, searchlights
##   human-scale places ..... THE DOOR, L4 south (front.gd): doorstep, canopy, pylons, people.
##                            THE DECKS, L5 north, L6 east / west, L7 south (decks.gd): landable
##                            flat roofs with a parapet, the hangar mouth, deck crew.
##                            THE SALLY PORT, L1 north (foot.gd): an apron in front of the gate.
##                            LAYER POSTS (body.gd): in each wing end's slot a lit door at every
##                            walkable layer the wing passes (the beat's own door on that layer).
##   what is lit ............ POLICE on the head and a few segments of the watch slot; the four
##                            hangar mouths and their numerals; the door (glass column in the
##                            slot above it, the pylon lamps, the name on the canopy); the sally
##                            port gate and the autopsy window; the layer-post doors; a handful of
##                            tall narrow strips. Everything else is dark stone with its gradient.
##                            Lit share about the casino's (tools/lit_share.py: mid_front 2.7 %,
##                            front_full 1.3 %).
##   richness (user feedback) no large bare walkable deck (each deck carries its hangar hood,
##                            canopy and numeral; the podium's corner roofs are pitched and carry
##                            the laboratory stacks), ONE composition per side face, calm stone
##                            between; no small relief repeated on every pier and bay.
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. The building's axis is
## x = 0, d = 0. The FRONT is the SOUTH face (toward -d, world +z); the home camera looks north.
## In the open world the installer may turn the building, so nothing on it names a compass
## direction: the decks carry the numerals 1 (south), 2 (east), 3 (north), 4 (west).
##
## HEIGHTS come from the open world's layer stack (OpenPlan.layer_y(i), i = 0..7 for the walkable
## layers L1..L8), never as plain numbers. Defaults (layer gap 80, depth 450): ground -450, L1 0,
## L2 80, L3 144, L4 244, L5 316, L6 412, L7 480, L8 568.
##
## SIZE: the lot is LOT = 120 m square; side canyons 30 m, the main canyon 90 m. Every solid stays
## inside +-60 m; only the named add-ons reach further (the doorstep, the sally port apron, the
## docks, the prisoner bridge stub), never more than 12 m into a canyon.
##
## PARTS: one region file and one owner each, flat seams between them. Each part builds only in
## its own space, closes its OWN top and bottom, and paints unlit stone with stone_col() through
## police/kit.gd, so the seams never show.
##   foot  (regions/foot.gd):  ground_y() .. podium_y(): root, custody block, forensics block, the
##                             podium roof at L3 and what stands in its four corner yards (pitched
##                             roofs, stacks: up to podium_y() + YARD_H, inside the re-entrant
##                             corners only), sally port, docks, prisoner bridge stub.
##   body  (regions/body.gd):  podium_y() .. top_y0(): the core and the four wings, each wing's
##                             roof slab (the deck floor), the slots, layer posts, window strips.
##                             Leaves plain: entry_clear() on the front wing's end face (front's)
##                             and hangar_clear(side) on the core above each deck (decks').
##   decks (regions/decks.gd): everything standing ON the four wing roofs, up to DECK_H above
##                             each: parapet, hangar hood and mouth, canopy, numeral, lamps.
##   front (regions/front.gd): THE DOOR: everything inside entry_clear() and the doorstep.
##   top   (regions/top.gd):   top_y0() .. apex_y(): neck, splay, the watch head, radio block.
##   life  (actors/):          people at the door and on the decks, the searchlights.

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const NAME := "POLICE"          ## the head's letters (south and north)
const NAME_HOUSE := "CENTRAL"   ## the canopy over the door
const LOT := 120.0
const PROUD := 3.0             ## how far fins / ribs / hoods may stand proud of a face

## Shared face colours. There is NO fog in the design scene, so these are the colours on screen.
## The same values as tower/plan.gd and press/plan.gd: every building of the city uses them.
## In the open world the installer darkens the dark ones to sit in the city fog (TONE).
const WALL := Color("#1e2c32")        ## faces looking north / south
const WALL_X := Color("#223238")      ## faces looking east / west, a step lighter
const PIER := Color("#283840")        ## fin and rib fronts
const DEEP := Color("#10181d")        ## recesses, reveals in shadow, undersides, roofs
const LIT := Color("#d08e4d")         ## warm strips and windows (amber only as light)
const LIT_HOT := Color("#f6c27a")     ## the brightest light (a sign, the heart of a glow)
const EDGE := Color("#6f8b93")        ## the light the thin edge strips lean toward
const GLASS_DARK := Color("#0c1317")  ## unlit glass: a shade under DEEP, never black

## ---- layers (indices into OpenPlan.layer_y) -------------------------------------------------
const CUSTODY_LAYER := 0       ## L1: the custody block's floor, sally port, coroner's dock
const LAB_LAYER := 1           ## L2: the forensics block's floor, the prisoner bridge
const PODIUM_LAYER := 2        ## L3: seam foot | body (the podium roof)
const ENTRY_LAYER := 3         ## L4: the public door, on the front wing's end face
const TOP_LAYER := 7           ## L8: seam body | top (the core's roof)
## The layer each wing's roof (its landing deck) sits on.
const WING_TOP := {"s": 6, "e": 5, "n": 4, "w": 5}     ## L7, L6, L5, L6
## The numeral each deck carries (compass names would lie once the installer turns the building).
const DECK_NO := {"s": "1", "e": "2", "n": "3", "w": "4"}
const SIDES := ["s", "e", "n", "w"]

## ---- plan sizes (m) -------------------------------------------------------------------------
const HALF_ROOT := 58.0        ## the root: ground .. L1
const HALF_CUSTODY := 58.0     ## the custody block: L1 .. L2
const HALF_LAB := 56.0         ## the forensics block: L2 .. L3 (one setback; flush with the wing ends above, WING_OUT)
const HALF_CORE := 30.0        ## the core: a 60 m square, L3 .. L8
const WING_HALF_W := 22.0      ## a wing is 44 m wide ...
const WING_OUT := 56.0         ## ... and its end face stands 56 m from the axis (26 m beyond the core)
const HALF_NECK := 25.0        ## the neck above L8
const HALF_HEAD := 55.0        ## THE WATCH (overhangs the neck by 30 m; its edge lines up with the wing ends)
const HALF_RADIO := 20.0       ## the blunt block on the head's roof

## ---- the foot (foot.gd) ---------------------------------------------------------------------
const YARD_H := 70.0           ## the corner yards' roofs and stacks may rise this far above podium_y()
const SALLY_W := 34.0          ## the sally port gate on the north face at L1, centred on x = 0
const SALLY_H := 14.0
const APRON_OUT := 10.0        ## the apron in front of it
const AUTOPSY_WIN_W := 30.0    ## the great north-light window over the gate (L2 + 10 .. L3 - 10)
const DOCK_W := 22.0           ## the coroner's dock on the west face at L1, centred on d = 0
const DOCK_OUT := 8.0
const PBRIDGE_W := 9.0         ## the closed prisoner bridge stub on the east face, floor at L2 + 20
const PBRIDGE_H := 8.0
const PBRIDGE_OUT := 11.0

## ---- the body (body.gd) ---------------------------------------------------------------------
const SLOT_W := 12.0           ## the slot up the middle of every wing end face ...
const SLOT_DEPTH := 5.0        ## ... and how deep it is cut
const DECK_SLAB := 2.0         ## thickness of a wing's roof slab (its top is the deck, at the layer)

## ---- the door (front.gd), measured from entry_y() on the front wing's end face ----------------
const DOORSTEP_W := 36.0       ## the ledge in front of the doors (along x), centred on x = 0
const DOORSTEP_OUT := 8.0
const ENTRY_BELOW := 8.0       ## front owns the face this far below the doorstep (the bracket)
const ENTRY_CLEAR_H := 46.0    ## ... and this far above it; the body's slot starts above that
const CANOPY_Y := 16.0         ## underside of the great canopy above the doorstep
const CANOPY_OUT := 12.0
const PYLON_H := 30.0          ## the two lamp pylons on the doorstep's ends

## ---- the decks (decks.gd), measured from each deck_y(side) ------------------------------------
const DECK_H := 26.0           ## nothing of decks.gd rises higher above its deck
const HANGAR_W := 32.0         ## the hangar mouth in the core wall behind each deck ...
const HANGAR_H := 12.0         ## ... (a patrol cruiser is 6.7 x 2.6 m and about 2 m high)
const HANGAR_CLEAR_H := 22.0   ## the body keeps the core wall plain this high above the deck
const PARAPET_H := 1.1

## ---- the top (top.gd), heights above top_y0() -------------------------------------------------
const NECK_H := 96.0           ## the neck; the splay takes its upper SPLAY_H (raised from 56: the watch stands above every roof)
const SPLAY_H := 20.0          ## the head's splayed soffit: from the neck out to the head
const HEAD_H := 44.0           ## THE WATCH
const WATCH_SLOT_Y := 8.0      ## the dark glass slot: its sill above head_y0() ...
const WATCH_SLOT_H := 11.0     ## ... and its height
const NAME_LETTER := 13.0      ## POLICE on the head, above the slot
const RADIO_H := 18.0          ## the block on the head's roof
const FIN_H := 0.0             ## no fins: tried and dropped (they read as horns or a stepped hat)

## The unlit stone's soft height gradient (tower/light.gd Light.stone): [y, extra brightness]
## stops, linear between, flat outside; a value m multiplies the colour by (1 + m) in linear
## light. Darker low down, lighter toward the top. Every part paints its stone with stone_col().
static func stone_lift() -> Array:
	return [[ground_y(), -0.3], [layer_y(0), 0.0], [top_y0(), 0.7], [apex_y(), 0.9]]


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


static func custody_y() -> float:
	return OpenPlan.layer_y(CUSTODY_LAYER)


static func lab_y() -> float:
	return OpenPlan.layer_y(LAB_LAYER)


## Seam foot | body: the podium roof.
static func podium_y() -> float:
	return OpenPlan.layer_y(PODIUM_LAYER)


static func entry_y() -> float:
	return OpenPlan.layer_y(ENTRY_LAYER)


## The deck (roof) of the wing on side "s" / "e" / "n" / "w".
static func deck_y(side: String) -> float:
	return OpenPlan.layer_y(int(WING_TOP[side]))


## Seam body | top: the core's roof.
static func top_y0() -> float:
	return OpenPlan.layer_y(TOP_LAYER)


static func splay_y0() -> float:
	return top_y0() + NECK_H - SPLAY_H


static func head_y0() -> float:
	return top_y0() + NECK_H


static func head_y1() -> float:
	return head_y0() + HEAD_H


static func radio_y1() -> float:
	return head_y1() + RADIO_H


static func apex_y() -> float:
	return radio_y1() + FIN_H


## The outward direction of a side in plan as (x, d): "s" -> (0, -1), "e" -> (1, 0), ...
static func side_dir(side: String) -> Vector2:
	match side:
		"s":
			return Vector2(0.0, -1.0)
		"n":
			return Vector2(0.0, 1.0)
		"e":
			return Vector2(1.0, 0.0)
	return Vector2(-1.0, 0.0)


## The outward normal of a side in WORLD space (z = -d).
static func side_n(side: String) -> Vector3:
	var v := side_dir(side)
	return Vector3(v.x, 0.0, -v.y)


## A wing's footprint in plan as [x0, x1, d0, d1] (from the core's face out to the end face).
static func wing_rect(side: String) -> Array:
	match side:
		"s":
			return [-WING_HALF_W, WING_HALF_W, -WING_OUT, -HALF_CORE]
		"n":
			return [-WING_HALF_W, WING_HALF_W, HALF_CORE, WING_OUT]
		"e":
			return [HALF_CORE, WING_OUT, -WING_HALF_W, WING_HALF_W]
	return [-WING_OUT, -HALF_CORE, -WING_HALF_W, WING_HALF_W]


## KEEP-OUT (front.gd owns it): on the front wing's end face (d = -WING_OUT) the body leaves the
## whole width plain between these heights. Returns [x0, x1, y0, y1].
static func entry_clear() -> Array:
	return [-WING_HALF_W, WING_HALF_W, entry_y() - ENTRY_BELOW, entry_y() + ENTRY_CLEAR_H]


## KEEP-OUT (decks.gd owns it): on the core's face above the deck of `side` the body leaves this
## plain. Returns [a0, a1, y0, y1], a = the coordinate along the face (x for s / n, d for e / w).
static func hangar_clear(side: String) -> Array:
	return [-HALF_CORE, HALF_CORE, deck_y(side), deck_y(side) + HANGAR_CLEAR_H]


## The unlit stone at point p with outward normal n, for a base colour (WALL / WALL_X / PIER):
## the height gradient plus a small lift on faces turned to the sky side (Light.SKY, south-east).
## Faces looking up or down are DEEP (no visible top faces).
static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	return Light.stone(base, n, p.y, stone_lift(), 1.0)


## The wall colour for a face: WALL looking north / south, WALL_X looking east / west.
static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL


## ---- top: added by the top agent ----
## THE WATCH as built: wider and flatter than HALF_HEAD / HEAD_H so it reads from 600 m (its edge
## lines up with the east and west wings' end faces below), no fins (the head is stronger
## without). top.gd and actors/searchlights.gd use these; head_y0() is unchanged.
const TOP_HALF_HEAD := HALF_HEAD
const TOP_HEAD_H := HEAD_H
const TOP_RADIO_H := RADIO_H
## the two searchlight emplacements on the head's roof: [x, d, the face (0 s, 1 e, 2 n, 3 w) the
## lens looks to]; short blunt blocks LAMP_HALF square, LAMP_H tall
const TOP_LAMPS := [[-43.0, -43.0, 0], [43.0, 43.0, 2]]
const TOP_LAMP_HALF := 5.0
const TOP_LAMP_H := 6.0


static func top_head_y1() -> float:
	return head_y0() + TOP_HEAD_H


static func top_apex_y() -> float:
	return top_head_y1() + TOP_RADIO_H


## The radio roof (round 2): the main aerial's flat top stands TOP_MAST_H above the head's roof
## (off the axis, on the radio block's north-west), the second one TOP_MAST2_H (south-east of the
## block). The main mast's top is the building's real apex (top_mast_y()).
const TOP_MAST_H := 165.0
const TOP_MAST2_H := 100.0


static func top_mast_y() -> float:
	return top_head_y1() + TOP_MAST_H


## ---- THE DEPOT: the broad base either side of the tower (the lead's block) ----
## The user, 2026-12-04, after the detail pass: the tower "doesn't yet feel like a giant police
## headquarters"; from the main entrance down "it just turns like sideways very thick"; "way more
## like a full, like dedicated, like garage space of all the different vehicles ... they have all
## the equipment saved somewhere. They have all the cars stored somewhere. That's probably where
## they repair them as well. And like bigger, just like holding area"; "I still like how the tower
## looks. I wouldn't change anything"; "make sure it doesn't look like a church".
## So the house takes three lots in a row: the tower's lot and the neighbouring lot on each side
## (lot pitch = LOT + the 30 m side canyon). Two UNLIKE flanks, long and horizontal where the
## tower is vertical (two equal shoulders beside a middle tower would be the church front):
##   WEST  regions/depot_w.gd  THE MOTOR POOL: garage decks with launch mouths, the repair hall,
##         fuel and parts; beside the coroner's dock on the tower's west face.
##   EAST  regions/depot_e.gd  THE HOLDING HOUSE: the big lock-up (the tower's prisoner bridge
##         lands in it), the quartermaster's stores and the armoury, a walled yard on the roof.
## Shared massing of a flank (sx = +1 east, -1 west; distances from the axis):
##   root + plinth  DEPOT_X0 .. DEPOT_X1, d +-DEPOT_HALF_D, ground_y() .. podium_y() (L3)
##   lid            HALF_LAB .. DEPOT_X0, portal_y() .. podium_y(): the side canyon runs on as a
##                  covered police street through the portal under it
##   upper house    from the tower's wing end (WING_OUT) outward on plinth and lid, podium_y() ..
##                  depot_y() (L4, the door's layer); its plan and steps are the flank's own
## Envelope: nothing of a flank above depot_y() + DEPOT_ROOF_MAX, nothing beyond d +-LOT/2 or
## |x| > DEPOT_X1 + 2, nothing inside |x| < WING_OUT above L3 (the tower is not touched).
const DEPOT_LAYER := 3         ## L4: the flanks' upper roofs (the door's layer)
const DEPOT_X0 := 90.0         ## a flank's inner face below the lid: LOT / 2 + the 30 m canyon
const DEPOT_X1 := 210.0        ## ... and its outer face (one whole lot)
const DEPOT_HALF_D := 58.0
const DEPOT_PORTAL_H := 120.0  ## the canyon portal's head above L1 (the lid's underside)
const DEPOT_ROOF_MAX := 40.0   ## tallest roof item (stacks, yard walls) above depot_y()
const CRUISER_L := 6.7         ## a patrol cruiser's hull (the friend's speeder, PR #14): length
const CRUISER_W := 2.6         ## ... and width


static func depot_y() -> float:
	return OpenPlan.layer_y(DEPOT_LAYER)


static func portal_y() -> float:
	return OpenPlan.layer_y(CUSTODY_LAYER) + DEPOT_PORTAL_H


## +1 for the east flank, -1 for the west one.
static func flank_sx(side: String) -> float:
	return 1.0 if side == "e" else -1.0


## Game arg --police-depot=both (default) | e | w | 0: which flanks are built (for comparing).
static func flank_on(side: String) -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--police-depot="):
			var m := a.get_slice("=", 1)
			return m == "both" or m == side
	return true
