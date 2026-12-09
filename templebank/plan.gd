extends RefCounted
## AUREL BANK: a public branch, ONE low temple at STATION WEST's level.
## DESIGN: a 116 m broad pediment over eight monumental faceted columns; no tower.
## Signature: triangular gable, fluted portico, great recessed door, AUREL BANK frieze.
## Public place: L2 forecourt, three-metre stair to the colonnade, four tall lanterns.
## Light: one central amber entrance, the name, lanterns, two small side window runs.
## Parts: foundation through entry_y; hall/portico through cap_y; roof above cap_y.
## Axes: world x east, z SOUTH, y up. All heights follow the city layer stack.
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
const HALF_X := 58.0
const COURT_X := 60.0
const COURT_FRONT := 62.0
const COURT_BACK := -40.0
const PORCH_FRONT := 43.0
const COLUMN_Z := 33.0
const CELL_FRONT := 12.0
const CELL_BACK := -32.0
const CELL_X := 48.0
const COLUMN_X := [-49.0,-35.0,-21.0,-10.0,10.0,21.0,35.0,49.0]
const LAMPS := [Vector2(-35,53),Vector2(35,53),Vector2(-51,53),Vector2(51,53)]

static func ground_y() -> float:
	return OpenPlan.ground_y()
static func court_y() -> float:
	return OpenPlan.layer_y(1)
static func entry_y() -> float:
	return court_y()+3.0
static func cap_y() -> float:
	return entry_y()+40.0
static func eave_y() -> float:
	return cap_y()+10.0
static func ridge_y() -> float:
	return eave_y()+18.0
static func stone_lift() -> Array:
	return [[ground_y(),-0.35],[court_y()-40,-0.05],[entry_y(),0.12],[cap_y(),0.65],[ridge_y(),0.8]]
static func stone_col(base: Color,p: Vector3,n: Vector3) -> Color:
	return DEEP if absf(n.y)>0.5 else Light.stone(base,n,p.y,stone_lift(),1.0)
static func wall_base(n: Vector3) -> Color:
	return WALL_X if absf(n.x)>absf(n.z) else WALL
static func figures() -> Array:
	return [Vector3(-3.2,entry_y(),17),Vector3(2.6,entry_y(),18.6),Vector3(15,entry_y(),39.5),Vector3(-20,court_y(),54)]
