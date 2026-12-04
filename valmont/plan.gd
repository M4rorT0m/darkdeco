extends RefCounted
## THE PLAN of scene "valmont": ONE BUILDING, VALMONT, the residence tower of an eccentric
## billionaire who gives parties on every terrace of it (a Great Gatsby house, stood on end).
## In the style of the casino tower (tower/) with a little more ornament; 1920s deco, a touch
## retro-futurist. Statics only; every other script of the scene preloads this file.
##
## DESIGN
##   name / purpose ......... VALMONT. A private tower: the owner lives in a small penthouse on
##                            the roof; everything below is ballrooms, and their roofs are the
##                            party terraces. The public only gets in as guests.
##   silhouette ............. a CASCADE: four blocks that step back toward the NORTH, so the
##                            south front is a giant staircase of terraces and the north face one
##                            sheer cliff (the side views show a staircase profile, the front a
##                            slim stepped tower). On the roof stands the penthouse: a tall glass
##                            PAVILION, glazed on all four sides between columns, and on its
##                            roof a deco statue backed by a fan (a hinted shell, as the casino
##                            has one). The first design's two crossed rings were rejected by
##                            the user on 2026-12-04. Blunt forms only: no spire, no pyramid, no
##                            rows of teeth along an edge. Differs from the casino (a bundle of
##                            organ-pipe piers with a fan crown) and THE COURIER (a broad slab
##                            with a clock drum and a mast).
##   signature features ..... 1. The lit glass pavilion on the roof with its statue (reads from 600 m).
##                            2. The lit axis up the south front: entrance arch (L4), the
##                               ballroom's great arched glass (L6), the loggia (L8), the
##                               pavilion (roof), each standing on its terrace.
##                            3. Four giant gargoyles (deco eagle heads, as on the Chrysler
##                               building) on the corners of ONE setback (the ledge); nowhere else.
##                            4. The name VALMONT in lit capitals over the entrance and as a
##                               vertical sign on the north cliff; two slow searchlights.
##   human-scale places ..... entrance   L4 south   nested arch, marquee with the name, pylons
##                            grand terrace L6 south (34 m deep) + sides: a COURT between two lit
##                               colonnades, a fountain on the axis, the ballroom glass in
##                               nested reveals behind it, torcheres, the big crowd
##                            upper terrace L8 south + sides: a loggia of three tall lit arches
##                            gargoyle ledge (L8 + 68 m): narrow, a few guests between the gargoyles
##                            roof (ledge + 88 m): the pavilion; the host alone at the parapet
##   what is lit ............ the four glass compositions of the axis (the pavilion on all four sides), the name,
##                            lamps on the terraces (few, big), a handful of tall narrow window
##                            strips on the side and north faces. Everything else dark stone.
##                            Lit share about the casino's (tools/lit_share.py).
##   life ................... the game's own figures as dark silhouettes against the glass on
##                            every terrace and at the entrance (actors/), two searchlights.
##
## AXES (as in the open world): x east, d = depth NORTH, world z = -d, y up. The building's axis is
## x = 0. The FRONT is the SOUTH face (toward -d, world +z); the home camera looks north.
##
## HEIGHTS come from the open world's layer stack (OpenPlan.layer_y(i), i = 0..7 for the walkable
## layers L1..L8). Defaults: ground -450, L1 0, L2 80, L3 144, L4 244, L5 316, L6 412, L7 480,
## L8 568.
##
## SIZE: the lot is LOT = 120 m square. Every solid stays inside +-60 m; only named add-ons (the
## doorstep and marquee, the gargoyles) reach out of their tier.
##
## PARTS: one region file and one owner each, flat seams between them. Each part builds only
## between its seams and closes its OWN top and bottom.
##   base  ground_y() .. grand_y()   the root, the podium, the entrance on L2 (regions/base.gd)
##   body  grand_y()  .. ledge_y()   tiers B and C, everything standing on the grand terrace (L4)
##                                   and the upper terrace (L6), the north sign (regions/body.gd)
##   top   ledge_y()  .. top_y()     tier D, the gargoyle ledge (L7), the gargoyles, the roof
##                                   terrace (L8), the pavilion, its statue (regions/top.gd)
##   works ground_y() .. entry_y()   the industrial dressing on the root's four faces: ducts,
##                                   louvres, fan drums, a service dock (regions/works.gd)
##   court grand_y()  .. + COLONNADE_H  the two colonnades and the fountain standing on the grand
##                                   terrace (regions/court.gd); parapet, lamps, torcheres: body
##   life  actors/                   figures on every terrace and at the entrance, searchlights
## A terrace FLOOR is the roof of the part below (it closes it, DEEP); everything standing ON a
## terrace (parapet, lamps, glass, the wall behind) belongs to the part above the seam.

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const NAME := "VALMONT"
const LOT := 120.0
const PROUD := 3.0             ## how far piers / ribs may stand proud of a tier's faces

## Shared face colours. There is NO fog in the design scene, so these are the colours on screen.
## The same values as tower/plan.gd and press/plan.gd: every building of the city uses them.
const WALL := Color("#1e2c32")        ## faces looking north / south
const WALL_X := Color("#223238")      ## faces looking east / west, a step lighter
const PIER := Color("#283840")        ## pier and rib fronts
const DEEP := Color("#10181d")        ## recesses, reveals in shadow, undersides, roofs
const LIT := Color("#d08e4d")         ## warm strips and windows (amber only as light)
const LIT_HOT := Color("#f6c27a")     ## the brightest light (a sign, the heart of a glow)
const EDGE := Color("#6f8b93")        ## the light the thin edge strips lean toward

## Layers (indices into OpenPlan.layer_y).
## RAISED on 2026-12-04 (user: "its too short. the main entrance at bottom should be same street
## level as the entrance on courier and kaufhaus. so the building needs to be taller"): THE
## COURIER's and MERIDIAN's entrances are on L4, the layer of the city's walkways, so the entrance
## went from L2 to L4 and every level above it moved up two layers; the gargoyle ledge and the
## roof now stand ABOVE the layer stack (L8 is its top), at fixed rises over the upper terrace.
const ENTRY_LAYER := 3         ## L4: the entrance doorstep; the root | podium step
const GRAND_LAYER := 5         ## L6: the grand terrace (the court); seam base | body
const UPPER_LAYER := 7         ## L8: the upper terrace
const BALCONY_LAYER := 6       ## L7: the side balconies on block B
const DOCK_LAYER := 2          ## L3: the works' service dock on the root
const LEDGE_RISE := 68.0       ## the gargoyle ledge above upper_y(); seam body | top
const ROOF_RISE := 88.0        ## the roof terrace with the pavilion above ledge_y()

## The blocks, as footprints [x0, x1, d0, d1] (m). They share the NORTH side (a cliff with small
## steps) and step back from the SOUTH: the difference between two footprints is a terrace.
const FP_ROOT := [-56.0, 56.0, -56.0, 56.0]      ## ground .. L2
const FP_PODIUM := [-52.0, 52.0, -54.0, 54.0]    ## L2 .. L4   (tier A)
const FP_B := [-38.0, 38.0, -20.0, 50.0]         ## L4 .. L6   (the ballroom block)
const FP_C := [-29.0, 29.0, -8.0, 44.0]          ## L6 .. L7
const FP_D := [-21.0, 21.0, 0.0, 38.0]           ## L7 .. L8
const FP_PENT := [-12.0, 12.0, 7.0, 31.0]        ## the penthouse PAVILION, on the roof (24 m square)
const HALF_A := 54.0           ## the podium's south reach (fly_cam.gd aims with it)

## Terraces: the parapet every walkable edge gets (a SOLID low wall, no balusters, no teeth).
const PARAPET_H := 1.25
const PARAPET_T := 0.7

## The penthouse pavilion and its crown piece.
const PENT_H := 30.0           ## the pavilion's walls and cornice above roof_y()
const PENT_ROOF_H := 5.0       ## its blunt stepped roof above that
const STATUE_H := 28.0         ## the crown piece standing on the roof (a deco statue with a fan)
## The pavilion is glazed on ALL FOUR sides: PAV_BAYS tall panes per side with columns between.
const PAV_BAYS := 3
const PAV_GLASS := [2.7, 22.0]         ## [half width, height] of one pane, standing on roof_y() + PAV_SILL
const PAV_SILL := 1.2
const PAV_PITCH := 7.2                 ## pane centres along a side: -PAV_PITCH, 0, +PAV_PITCH from its middle

## The four lit glass compositions of the south axis, all centred on x = 0, each standing on its
## terrace floor: [half width, height] of the GLASS itself (the reveals round it are the part's).
const DOOR_GLASS := [7.0, 30.0]        ## entrance, on the podium's south face, floor entry_y()
const BALLROOM_GLASS := [8.0, 80.0]    ## on block B's south face, floor grand_y()
const LOGGIA_GLASS := [3.0, 34.0]      ## each of three arches on block C's south face, floor upper_y()
const LOGGIA_PITCH := 11.0             ## their centres: x = -11, 0, +11
const PENT_GLASS := [2.7, 22.0]        ## = PAV_GLASS: the middle pane of the pavilion's south side (the door)

## The gargoyles: on the four corners of block C's top (the L7 ledge), pointing diagonally out.
const GARGOYLE_OUT := 13.0     ## how far a head reaches past the corner, along the diagonal
const GARGOYLE_H := 9.0        ## the height of the head block (it hangs BELOW ledge_y() + 2)

## The grand terrace is a COURT (user, 2026-12-04: the bare terrace was "too open, large and
## empty", and the whole building should be more opulent): two open COLONNADES stand on its east
## and west ends (giant columns carrying a heavy entablature and a flat roof, lit from their
## ceilings, walkable underneath), a FOUNTAIN stands on the axis. All built by the body.
const FP_COLONNADES := [[-52.0, -38.0, -54.0, -20.0], [38.0, 52.0, -54.0, -20.0]]   ## [x0, x1, d0, d1]
const COLONNADE_H := 26.0      ## top of the entablature (its flat roof) above grand_y()
const GRAND_FOUNTAIN := [0.0, -41.0, 7.0]   ## x, d, outer radius of the basin (figures keep 1 m off)

## The grand terrace's former SIDE and NORTH walks (the strips of the podium's roof beside and
## behind block B, north of d = FP_B[2]) are TILTED ROOFS now (user, 2026-12-04: the flat strips
## "still feel empty"): lean-to roofs rising from the podium's edge at grand_y() to block B's
## walls at grand_y() + SIDE_ROOF_RISE, hipped at the two north corners, closed by a gable wall
## at d = FP_B[2] behind each colonnade. Built by the body. Nobody walks there: no parapet, no
## lamps, no figures. The grand terrace's walkable floor is the court only (d <= FP_B[2]).
const SIDE_ROOF_RISE := 14.0

## The two searchlights (actors/searchlights.gd builds drum and beam): (x, d); they stand on the
## colonnades' ROOFS, at searchlight_y(). The body keeps a 3 m circle round each free.
const SEARCHLIGHTS := [Vector2(-45.0, -47.0), Vector2(45.0, -47.0)]

## Who may stand where on a terrace, so furniture and guests never overlap:
##   the owning PART puts lamps / pylons / urns only within FURNITURE_EDGE of the parapet's inner
##   face or within FURNITURE_WALL of the wall behind (never in front of the glass);
##   the FIGURES (actors) keep at least those distances, except a guest leaning at the parapet
##   midway between two lamps (lamp positions: terrace_lamps()).
const FURNITURE_EDGE := 1.6
const FURNITURE_WALL := 2.5
const LAMP_PITCH := 18.0       ## lamps along a parapet: on the corners and about every 18 m

## The doorstep in front of the entrance (an add-on of the base, reaching into the canyon).
const STEP_HALF_W := 22.0
const STEP_OUT := 10.0         ## past the podium's south face (d = FP_PODIUM[2] - STEP_OUT)


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


static func entry_y() -> float:
	return layer_y(ENTRY_LAYER)


## Seam base | body: the grand terrace floor.
static func grand_y() -> float:
	return layer_y(GRAND_LAYER)


static func upper_y() -> float:
	return layer_y(UPPER_LAYER)


## Seam body | top: the gargoyle ledge floor.
static func ledge_y() -> float:
	return upper_y() + LEDGE_RISE


static func roof_y() -> float:
	return ledge_y() + ROOF_RISE


static func pent_y1() -> float:
	return roof_y() + PENT_H


## The floor the searchlights stand on: the colonnades' roofs.
static func searchlight_y() -> float:
	return grand_y() + COLONNADE_H


## The highest point of the building.
static func top_y() -> float:
	return statue_y0() + STATUE_H


## Where the crown piece stands: the top of the pavilion's stepped roof; its axis is the
## pavilion's centre, pent_centre().
static func statue_y0() -> float:
	return pent_y1() + PENT_ROOF_H


## The pavilion's centre (x, d).
static func pent_centre() -> Vector2:
	return Vector2(0.5 * (FP_PENT[0] + FP_PENT[1]), 0.5 * (FP_PENT[2] + FP_PENT[3]))


## The unlit stone's soft height gradient (tower/light.gd Light.stone): [y, extra brightness]
## stops, linear between, flat outside. Darker low down, lighter toward the top. Every part
## paints its stone with stone_col() below, so the colours meet exactly at the seams.
static func stone_lift() -> Array:
	return [[ground_y(), -0.3], [layer_y(0), 0.0], [ledge_y(), 0.7], [top_y(), 0.9]]


## The tiers of each part as [y0, y1, footprint], bottom to top.
static func base_tiers() -> Array:
	return [
		[ground_y(), entry_y(), FP_ROOT],
		[entry_y(), grand_y(), FP_PODIUM],
	]


static func body_tiers() -> Array:
	return [
		[grand_y(), upper_y(), FP_B],
		[upper_y(), ledge_y(), FP_C],
	]


static func top_tiers() -> Array:
	return [
		[ledge_y(), roof_y(), FP_D],
		[roof_y(), pent_y1(), FP_PENT],
	]


## Every terrace: its floor height, the footprint of the block it lies on ("outer", the parapet
## runs along its edge) and of the block standing on it ("inner", the wall behind the guests),
## and the part that owns what stands on it. Walkable = outer shrunk by PARAPET_T, minus inner.
## The south strip of each is the party floor; side and north strips are narrow walks.
static func terraces() -> Array:
	return [
		# grand: only the SOUTH strip (the court, d <= FP_B[2]) is walkable; the side and north
		# strips are tilted roofs (SIDE_ROOF_RISE): no parapet, lamps or figures there
		{"name": "grand", "y": grand_y(), "outer": FP_PODIUM, "inner": FP_B, "owner": "body"},
		{"name": "upper", "y": upper_y(), "outer": FP_B, "inner": FP_C, "owner": "body"},
		{"name": "ledge", "y": ledge_y(), "outer": FP_C, "inner": FP_D, "owner": "top"},
		{"name": "roof", "y": roof_y(), "outer": FP_D, "inner": FP_PENT, "owner": "top"},
	]


## The lit glass a terrace's guests stand in front of (the light behind the figures): its centre
## at floor level, on the wall's outer face, for "entry", "grand", "upper", "roof".
static func glass_foot(place: String) -> Vector3:
	match place:
		"entry":
			return Vector3(0.0, entry_y(), -FP_PODIUM[2])
		"grand":
			return Vector3(0.0, grand_y(), -FP_B[2])
		"upper":
			return Vector3(0.0, upper_y(), -FP_C[2])
		"roof":
			return Vector3(0.0, roof_y(), -FP_PENT[2])
	return Vector3.ZERO


## The doorstep's floor rectangle [x0, x1, d0, d1] at entry_y() (south of the podium's face; the
## root's top carries its north part, the rest is a slab the base builds).
static func doorstep() -> Array:
	return [-STEP_HALF_W, STEP_HALF_W, FP_PODIUM[2] - STEP_OUT, FP_PODIUM[2]]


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


## Lamp positions (x, d) along the parapet of a terrace ("grand", "upper", "ledge", "roof"): on
## the two south corners and evenly along the south edge, about LAMP_PITCH apart, set in from the
## parapet's outer face by PARAPET_T + 0.6. The owning part builds a lamp at each; the figures
## keep 1.5 m away from them. (Side and north walks get no lamps.)
static func terrace_lamps(place: String) -> Array:
	for t in terraces():
		if t["name"] != place:
			continue
		var f: Array = t["outer"]
		var inset: float = PARAPET_T + 0.6
		var x0: float = f[0] + inset
		var x1: float = f[1] - inset
		if place == "grand":          # only along the court's edge, between the two colonnades
			x0 = FP_COLONNADES[0][1] + inset
			x1 = FP_COLONNADES[1][0] - inset
		var d: float = f[2] + inset
		var n: int = maxi(1, int(round((x1 - x0) / LAMP_PITCH)))
		var out: Array = []
		for i in n + 1:
			out.append(Vector2(lerpf(x0, x1, float(i) / float(n)), d))
		return out
	return []


# ---- constants added by part "base" (only its owner edits below this line) ---------------------

## The two entrance pylons, giant torcheres (x, d of their footprint's centre): they stand on the
## root's 2 m ledge against the podium's south face, flanking the arch, from x +-21.3 to +-29.0 and
## d -56 .. -54 (only their inner 0.7 m overlaps the doorstep, where its side parapets end in
## them); cup, lantern and cap reach out to d -56.9 above 30 m. The lantern is 33.5 .. 41.5 m
## above entry_y(). Figures keep away from them.
const ENTRY_PYLONS := [Vector2(-25.15, -55.0), Vector2(25.15, -55.0)]
const ENTRY_PYLON_HALF := Vector2(3.85, 1.0)   ## half extents (x, d) of a pylon's footprint

## The gate in the doorstep's south parapet (local x, centred on the axis): the plaza's north
## bridge (deck 16 m, slab 2 m, parapets PARAPET_T thick inside its edges) lands flush on the
## doorstep's south edge (doorstep()[2]) between these two x. The parapet run stops at them; a
## blunt end block (newel) closes each end and reaches in to x = +-(8 - PARAPET_T), in line with
## the bridge parapets' inner faces, so the two parapets join in a closed corner. Clear walk
## width through the gate: x -7.3 .. 7.3. Nothing of the doorstep stands south of its edge here.
const DOORSTEP_GATE := [-8.0, 8.0]


# ---- constants added by part "body" (only its owner edits below this line) ---------------------

## The ballroom glass does NOT stand on block B's outer face: it sits 7 m back in its nested
## reveals, in the plane d = BALLROOM_D (glass_foot("grand") gives the face, d = FP_B[2]). The
## same for the loggia's three arches on block C (plane d = LOGGIA_D, 3.5 m behind FP_C[2]).
const BALLROOM_D := -13.0
const LOGGIA_D := -4.5
## Furniture on the terraces besides the lamps, as [x0, x1, d0, d1] (figures keep out): on the
## grand terrace two giant torcheres (~16.5 m, a lit fan head) at the feet of the flanking piers
## beside the ballroom arch; on the upper terrace a smaller pair (~10 m) at the ends of the
## loggia wall, in front of block C's south bays.
const GRAND_FURNITURE := [[-28.0, -24.0, -22.45, -20.0], [24.0, 28.0, -22.45, -20.0]]
const UPPER_FURNITURE := [[-23.7, -21.3, -9.5, -8.0], [21.3, 23.7, -9.5, -8.0]]
## The side balconies of block B on L5 (party places): the free floor inside their parapets as
## [x0, x1, d0, d1, y]; one on the axis of the east face, one on the west. Each has a lit door at
## its back (x = the face's core). y is layer_y(4) at the default layer gap; side_balconies()
## gives the same with the live y.
const SIDE_BALCONIES := [[38.0, 42.55, 6.45, 23.55, 316.0], [-42.55, -38.0, 6.45, 23.55, 316.0]]


static func side_balconies() -> Array:
	var out: Array = []
	for r in SIDE_BALCONIES:
		out.append([r[0], r[1], r[2], r[3], layer_y(BALCONY_LAYER)])
	return out


## The floor in the ballroom arch's opening in front of the glass [x0, x1, d0, d1] (y grand_y()):
## guests may stand here, silhouetted against the glass (the reveals step in round it).
static func ballroom_alcove() -> Array:
	return [-BALLROOM_GLASS[0], BALLROOM_GLASS[0], FP_B[2], BALLROOM_D - 0.1]


## The floors in the loggia's three arch openings, [x0, x1, d0, d1] each (y upper_y()).
static func loggia_alcoves() -> Array:
	var out: Array = []
	for i in 3:
		var xc: float = (float(i) - 1.0) * LOGGIA_PITCH
		out.append([xc - LOGGIA_GLASS[0], xc + LOGGIA_GLASS[0], FP_C[2], LOGGIA_D - 0.1])
	return out


# ---- constants added by part "works" (only its owner edits below this line) --------------------

## The service dock on the root's EAST face at L1 (floor layer_y(0)): the WALKABLE floor inside
## its solid parapet, [x0, x1, d0, d1] (the wall is at x 56; slab and parapet reach to x 65,
## d +-7). The lift door is in the wall at d -2 .. 2; keep WORKS_DOCK_DOOR clear.
const WORKS_DOCK := [56.0, 64.3, -6.3, 6.3]
const WORKS_DOCK_DOOR := [56.0, 58.0, -2.2, 2.2]   ## [x0, x1, d0, d1] in front of the door
## The service lamp's bulb: (x, y ABOVE layer_y(0), d). Workers stand in its light.
const WORKS_DOCK_LAMP := Vector3(58.6, 6.4, 0.0)


# ---- constants added by part "court" (only its owner edits below this line) --------------------

## The colonnades' giant columns: two rows (x centres +-49.5 outer, +-39.8 inner) of five (d
## centres below), each standing on a square plinth 3.4 m wide. COURT_COLUMNS: the plinths' foot
## rectangles [x0, x1, d0, d1], both colonnades (figures keep out; the hall between the rows,
## x +-41.5 .. +-47.8, is free floor).
const COURT_COL_X := [49.5, 39.8]
const COURT_COL_D := [-51.5, -44.075, -36.65, -29.225, -21.8]
const COURT_COLUMNS := [
	[-51.2, -47.8, -53.2, -49.8], [-51.2, -47.8, -45.775, -42.375], [-51.2, -47.8, -38.35, -34.95], [-51.2, -47.8, -30.925, -27.525], [-51.2, -47.8, -23.5, -20.1],
	[-41.5, -38.1, -53.2, -49.8], [-41.5, -38.1, -45.775, -42.375], [-41.5, -38.1, -38.35, -34.95], [-41.5, -38.1, -30.925, -27.525], [-41.5, -38.1, -23.5, -20.1],
	[47.8, 51.2, -53.2, -49.8], [47.8, 51.2, -45.775, -42.375], [47.8, 51.2, -38.35, -34.95], [47.8, 51.2, -30.925, -27.525], [47.8, 51.2, -23.5, -20.1],
	[38.1, 41.5, -53.2, -49.8], [38.1, 41.5, -45.775, -42.375], [38.1, 41.5, -38.35, -34.95], [38.1, 41.5, -30.925, -27.525], [38.1, 41.5, -23.5, -20.1],
]
## Nothing else of the court stands on the floor besides the columns and the fountain.
const COURT_FURNITURE := []


# ---- constants added by part "top" (only its owner edits below this line) ----------------------


# ---- constants added by "life" (actors; only its owner edits below this line) ------------------

