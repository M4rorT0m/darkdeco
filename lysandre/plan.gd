extends RefCounted
## LYSANDRE • private residences on the main canyon. X east, Y up, Z south.
##
## DESIGN
## A pair of cut-stone towers joined only at the garden and the private supper club.
## The sky between them is as much a part of the silhouette as the twin lanterns.
## A chandelier hangs in that opening. Its pendant cut repeats in the door glass,
## the garden and the fluted crowns. Champagne glass and the name are the lights
## from a distance. Only a few of the apartments have their shutters open.
##
## foot      ground to L4, valet landing at L2. Paired turbine housings
##           repeat the wings' pendant cut. Feed pipes trace the four corners.
## house     L4 to L6, the plinth that holds the residences together
## entrance  L4 south, doormen under a fanlight and passenger canopy
## garden    L6, private court open to the sky on both ends
## wings     L6 up, the two residential shafts and their lanterns
## salon     L8, the suspended supper club and the glass drops below it

const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")

const NAME := "LYSANDRE"
const WALL := Color("#1e2c32")
const WALL_X := Color("#223238")
const PIER := Color("#283840")
const DEEP := Color("#10181d")
const EDGE := Color("#6f8b93")
const LIT := Color("#d08e4d")
const LIT_HOT := Color("#f6c27a")

const FOOT := 56.0
const CORE := 46.0
const HOUSE_X := 50.0
const HOUSE_Z := 32.0
const CUT := 7.0
const AXIS := 33.0
const WING_X := 15.0
const WING_Z := 25.0
const CORNER := 5.0
const SALON_R := 21.0
const PARAPET := 1.18
const RISE := 114.0


static func layer_y(i: int) -> float:
	return OpenPlan.layer_y(i)


static func ground_y() -> float:
	return OpenPlan.ground_y()


static func entry_y() -> float:
	return layer_y(3)


static func fan_y(n: Vector3) -> float:
	return maxf(56.0, entry_y() - 44.0 + n.x * 10.0)


static func garden_y() -> float:
	return layer_y(5)


static func salon_y() -> float:
	return layer_y(7)


static func roof_y() -> float:
	return salon_y() + RISE


static func stone_lift() -> Array:
	return [[ground_y(), -0.34], [layer_y(0), -0.1], [garden_y(), 0.42], [roof_y(), 0.84]]


static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x) > absf(n.z) else WALL


static func stone_col(base: Color, p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return DEEP
	return Light.stone(base, n, p.y, stone_lift(), 1.0)
