extends RefCounted
## THE PLAN of scene "tower": ONE building, the casino tower, from its crown down to the ground,
## at the open world's scale (it would fill one 120 m lot of openworld/plan.gd, e.g. G1 "Kasino").
## Statics only; other scripts preload this. Reference: tower/reference/concept_exterior.png
## (the right tower = the whole silhouette and the crown; the left building = the casino
## entrance with its terrace, seen close; both are THIS building).
##
## Axes as in the open world: x east, d = depth NORTH, world z = -d, y up. The tower's axis is
## x = 0, d = 0. The FRONT is the SOUTH face (toward -d, world +z); the home camera looks north.
## Heights come from the open world's layer stack (OpenPlan.layer_y), so the building keeps
## fitting the city when the layer gap is tuned.
##
## Three bands, one region file and one owner each. A band's solids stay inside its tiers'
## half width + PROUD (piers, ribs); only the terrace and the crown's fan may reach further.
## Each band closes its own top and bottom, so the seams at PORTAL_Y0 / CROWN_Y0 are flat planes.
##   shaft  (tower/regions/shaft.gd):  ground_y() .. portal_y0()   root + the stepped shaft
##   portal (tower/regions/portal.gd): portal_y0() .. crown_y0()   the casino tier: arch, terrace
##   crown  (tower/regions/crown.gd):  crown_y0() .. mast_y()      shoulder, arch niche, fan, lantern

const OpenPlan = preload("res://openworld/plan.gd")

const LOT := 120.0

## Shared face colours, sampled from the reference (the scene has no fog, so these are the
## colours on screen). Every band uses these for its walls, so the seams do not show.
const WALL := Color("#1e2c32")        ## faces looking north / south
const WALL_X := Color("#223238")      ## faces looking east / west, a step lighter
const PIER := Color("#283840")        ## pier and rib fronts
const DEEP := Color("#10181d")        ## recesses, reveals in shadow, undersides, roofs
const LIT := Color("#d08e4d")         ## warm strips and windows
const LIT_HOT := Color("#f6c27a")     ## the brightest light (lantern, the heart of a glow)
const PROUD := 3.0             ## how far piers / ribs may stand proud of a tier's half width
const TERRACE_LAYER := 6       ## the terrace floor is walkable layer L7 (index 6)
const TOP_LAYER := 7           ## L8: where the crown starts

## Half widths (m) of the square tiers, bottom to top. Starting values: tune from the pictures.
## Shaft band (tower/regions/shaft.gd): a square core of HALF_SHAFT_C from the ground to
## portal_y0() (its flat top is the seam plane), wrapped in two rings of fluted piers that fill the
## lot: ring 1 out to HALF_SHAFT_B, ring 2 out to HALF_SHAFT_A (= HALF_ROOT). The pier heights
## step down from the face centres to the corners (shaft.gd RING*_H), so the y ranges below are
## only the envelope's rough tiers.
const HALF_ROOT := 60.0        ## ground .. L1 (the pier bundle runs on down, unlit)
## The root's stepped foot (shaft.gd FOOT): the arcade band and the upper plinth reach 65, the
## lower plinth (ground .. -220, far under the walkable layers) HALF_FOOT. Below L1 only: the
## side canyons (openworld/plan.gd SIDE 30 m) keep at least 10 m clear down there.
const HALF_FOOT := 70.0
const HALF_SHAFT_A := 60.0     ## L1 .. L4: outer pier ring (heads 96..304 m)
const HALF_SHAFT_B := 50.0     ## L4 .. L6: inner pier ring (heads 292..400 m)
const HALF_SHAFT_C := 40.0     ## core, up to portal_y0()
const HALF_CASINO := 36.0      ## the casino tier (portal band)
const HALF_SHOULDER := 28.0    ## crown: the block under the arch niche
const HALF_NICHE := 20.0       ## crown: the tall tier with the great arch niche on each face
const HALF_LANTERN := 5.0      ## crown: the lit lantern

## The casino entrance on the front (south) face, measured from the terrace floor.
const ARCH_OUTER_W := 50.0     ## outermost of the nested arch reveals
const ARCH_OUTER_H := 86.0
const GLASS_W := 7.0           ## the lit sunburst window with the doors at its foot
const GLASS_H := 11.0
const TERRACE_R := 8.0         ## semicircular balcony (plan), centred on the front face at x = 0
const TERRACE_BELOW := 40.0    ## the cove corbel under the terrace may reach this far down

## Crown heights above crown_y0().
const SHOULDER_H := 40.0
const NICHE_H := 53.0
const FAN_R := 33.0            ## the sunburst fan: a half disc of fins standing on the niche tier
const LANTERN_H := 27.0
const MAST_H := 22.0


## The service dock (tower/regions/dock.gd, reference: tower/reference/concept_service_dock.png):
## a human-scale steel platform with a lift door, low on the EAST face, down in the haze.
## The shaft keeps the east face plain (no slits, niches or pipes) inside dock_clear().
const DOCK_LAYER := 1          ## the platform floor is walkable layer L2 (index 1)
const DOCK_W := 14.0           ## along the face (d), centred on d = 0
const DOCK_OUT := 12.0         ## how far the platform stands out from the face
const DOCK_BELOW := 12.0       ## the truss brackets under it reach this far down
const DOCK_DOOR_W := 2.6       ## the lift door (two leaves)
const DOCK_DOOR_H := 2.8
const DOCK_SURROUND_H := 9.0   ## the stepped deco surround above the door
const DOCK_DOOR_D := 0.5       ## the door's centre along the face (d)
const DOCK_MAN_O := 1.7        ## the worker's feet: out from the face ...
const DOCK_MAN_D := -1.9       ## ... and along it (d), beside the door


static func dock_y() -> float:
	return OpenPlan.layer_y(DOCK_LAYER)


## The part of the east face the dock owns: (d_min, y_min, d_size, y_size).
static func dock_clear() -> Rect2:
	return Rect2(-DOCK_W * 0.5 - 4.0, dock_y() - DOCK_BELOW - 4.0, DOCK_W + 8.0, DOCK_BELOW + DOCK_SURROUND_H + 12.0)


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


static func terrace_y() -> float:
	return OpenPlan.layer_y(TERRACE_LAYER)


## Seam shaft | portal.
static func portal_y0() -> float:
	return terrace_y() - TERRACE_BELOW


## Seam portal | crown.
static func crown_y0() -> float:
	return OpenPlan.layer_y(TOP_LAYER)


static func niche_y0() -> float:
	return crown_y0() + SHOULDER_H


static func fan_y0() -> float:
	return niche_y0() + NICHE_H


static func lantern_y1() -> float:
	return fan_y0() + FAN_R + LANTERN_H


static func mast_y() -> float:
	return lantern_y1() + MAST_H


## The shaft's tiers as [y0, y1, half width], bottom to top.
static func shaft_tiers() -> Array:
	return [
		[ground_y(), layer_y(0), HALF_ROOT],
		[layer_y(0), layer_y(3), HALF_SHAFT_A],
		[layer_y(3), layer_y(5), HALF_SHAFT_B],
		[layer_y(5), portal_y0(), HALF_SHAFT_C],
	]
