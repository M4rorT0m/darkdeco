extends RefCounted
## SERAPHINE • Private residences
##
## DESIGN
## A pair of narrow, chamfered apartment wings rises from one heavy plinth. The
## owner's salon joins them at the head. Seen through the open slot, its great
## hanging diamond is the same cut as the stone on the entrance. Three swept
## feathers either side of the diamond form the house crest.
##
## foundation   ground to L4. The roof carries the arrival court.
## arrival      L4, south. Porte cochere, guests and landing at the door.
## podium       L4 to L6. House name above the entrance, fluted corner bays.
## wings        L6 to salon. Quiet suites in pairs about an open sky court.
## salon        L8 and above. Pendant under the span, private loggia on top,
##              a single tapering lantern rising above the two shoulders.
## Light picks out the threshold, the cut glass, and a few occupied rooms.
## Coordinates below use world x, y, z. South is positive z.
const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")
const WALL := Color("#1e2c32")
const WALL_X := Color("#223238")
const PIER := Color("#283840")
const DEEP := Color("#10181d")
const LIT := Color("#d08e4d")
const LIT_HOT := Color("#f6c27a")
const EDGE := Color("#6f8b93")

const BASE := 56.0         ## Square foundation half-width
const FRONT := 36.0        ## Arrival wall z, leaving a 20 m forecourt
const GAP := 21.0          ## Clear half-width below the salon
const OUTER := 47.0        ## Outside of an apartment wing
const REACH := 24.0        ## Wing extends this far north and south
const BRIDGE := 26.0       ## Half-depth of the salon floor
const LOGGIA := 15.0       ## South face of the salon itself
const SALON_H := 35.0      ## Height to the foot of the crown
const SPIRE := 154.0       ## Above the salon floor


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


static func entry_y() -> float:
	return layer_y(3)


## L6 and L8 are reference heights for the roof and the open arch. When
## tuning compresses the city, keep the full height of the L4 entrance
## and enough clear air between the winter garden and the pendant.
static func court_y() -> float:
	return maxf(layer_y(5), entry_y() + 154.0)


static func span_y() -> float:
	return maxf(layer_y(7) + 10.0, court_y() + 130.0)


static func jewel_y() -> float:
	return span_y() - 34.0


static func salon_y() -> float:
	return span_y() + 22.0


static func top_y() -> float:
	return salon_y() + SPIRE


static func stone_lift() -> Array:
	return [[ground_y(), -0.3], [layer_y(0), 0.0], [court_y(), 0.42], [top_y(), 0.9]]


static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	return Light.stone(base, n, p.y, stone_lift(), 1.0)


static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL
