extends RefCounted
## AUREL BANK: inclined temple terraces above one continuous upright Art Deco base.
## DESIGN: three tapering upper masses and a small temple; no flaring lower steps.
## Public places are CUT INTO solid tiers: L2 east-west shopping passage and gardens,
## L3 planted terraces and bank portal. Every terrace is the roof of the tier below.
## No suspended platforms: the lower freight entrance is also recessed in the body.
## Palette/light: cool slate-teal, dark roof planes, few amber storefronts and slits.
## Axes: world x east, z SOUTH, y up; city levels drive all public floor heights.
const OpenPlan = preload("res://openworld/plan.gd")
const Light = preload("res://tower/light.gd")
const WALL := Color("#1e2c32")
const WALL_X := Color("#223238")
const PIER := Color("#283840")
const DEEP := Color("#10181d")
const GLASS := Color("#132229")
const EDGE := Color("#6f8b93")
const LIT := Color("#d08e4d")
const LIT_HOT := Color("#f6c27a")
const BASE_HALF_X := 96.0
const BASE_HALF_Z := 76.0
const PASSAGE_X := 84.0
const PASSAGE_BACK := 48.0
const PASSAGE_FRONT := 64.0
const PASSAGE_H := 14.0
const PASSAGE_PIERS := [-76.0,-25.0,25.0,76.0]
const SHOP_X := [-50.0,0.0,50.0]
const SERVICE_X := 11.0
const SERVICE_BACK := 67.0
const SERVICE_FRONT := BASE_HALF_Z
const SERVICE_H := 12.0

static func ground_y() -> float:
	return OpenPlan.ground_y()
static func street_y() -> float:
	return OpenPlan.layer_y(1)
static func garden_y() -> float:
	return OpenPlan.layer_y(2)
static func sanctuary_y() -> float:
	return garden_y()+60.0
static func crown_y() -> float:
	return garden_y()+102.0
static func service_y() -> float:
	return OpenPlan.layer_y(0)

## [bottom y, top y, bottom half-x/z, top half-x/z, corner chamfer].
## Tiers 3/4 are assembled around carved service/passage volumes in foundation.gd.
## Indices 0..3 are construction height intervals of ONE continuous vertical base.
## They share an identical outline: no exposed ledges or stepped facade courses.
static func tiers() -> Array:
	return [
		[ground_y(),ground_y()*5.0/9.0,BASE_HALF_X,BASE_HALF_Z,BASE_HALF_X,BASE_HALF_Z,0.0],
		[ground_y()*5.0/9.0,ground_y()*2.0/9.0,BASE_HALF_X,BASE_HALF_Z,BASE_HALF_X,BASE_HALF_Z,0.0],
		[ground_y()*2.0/9.0,service_y(),BASE_HALF_X,BASE_HALF_Z,BASE_HALF_X,BASE_HALF_Z,0.0],
		[service_y(),street_y(),BASE_HALF_X,BASE_HALF_Z,BASE_HALF_X,BASE_HALF_Z,0.0],
		[street_y(),garden_y(),84.0,64.0,58.0,44.0,0.0],
		[garden_y(),sanctuary_y(),46.0,34.0,24.0,16.0,3.0],
		[sanctuary_y(),garden_y()+82.0,22.0,15.0,17.0,14.0,1.0],
	]

static func base_tier() -> Array:
	return [ground_y(),street_y(),BASE_HALF_X,BASE_HALF_Z,BASE_HALF_X,BASE_HALF_Z,0.0]

## Occupied terrace outer footprint and inner building, all supported by lower mass.
static func terraces() -> Array:
	return [
		{"y":street_y(),"hx":96.0,"hz":76.0,"inner_x":84.0,"inner_z":64.0},
		{"y":garden_y(),"hx":58.0,"hz":44.0,"inner_x":46.0,"inner_z":34.0},
	]

## [x,z,terrace index,width,depth,tall tree]. Keep the through routes >= 2.5 m wide.
static func garden_beds() -> Array:
	return [[-90,-20,0,5.5,26.0,true],[90,-20,0,5.5,26.0,true],
		[-90,20,0,5.5,18.0,true],[90,20,0,5.5,18.0,true],
		[-56,70,0,30.0,4.0,false],[56,70,0,30.0,4.0,false],
		[-44,-70,0,30.0,4.0,true],[44,-70,0,30.0,4.0,false],
		[-52,-7,1,5.5,22.0,true],[52,-7,1,5.5,22.0,true],
		[-29,39,1,22.0,3.5,false],[29,39,1,22.0,3.5,false],
		[-24,-39,1,22.0,3.5,true],[24,-39,1,22.0,3.5,false]]

static func stone_lift() -> Array:
	return [[ground_y(),-0.35],[service_y(),0.05],[street_y(),0.2],[garden_y(),0.5],[crown_y(),0.8]]
static func stone_col(base: Color,p: Vector3,n: Vector3) -> Color:
	return DEEP if absf(n.y)>0.5 else Light.stone(base,n,p.y,stone_lift(),1.0)
static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x)>absf(n.z) else WALL
static func figures() -> Array:
	return [Vector3(-48,street_y(),52),Vector3(-14,street_y(),54),Vector3(14,street_y(),52),
		Vector3(48,street_y(),54),Vector3(18,street_y(),71),Vector3(90,street_y(),42),
		Vector3(-90,street_y(),-42),Vector3(-12,garden_y(),39),Vector3(12,garden_y(),39),
		Vector3(52,garden_y(),-23),Vector3(2,garden_y(),38),Vector3(3,service_y(),72)]

static func tier_extents(index: int,y: float) -> Vector2:
	var t: Array=tiers()[index]
	var k := (y-float(t[0]))/float(t[1]-t[0])
	return Vector2(lerpf(t[2],t[4],k),lerpf(t[3],t[5],k))
