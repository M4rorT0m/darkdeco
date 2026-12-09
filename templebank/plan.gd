extends RefCounted
## AUREL BANK: a public branch, ONE low temple at STATION WEST's level.
## DESIGN: a 116 m broad pediment over eight monumental faceted columns; no tower.
## Signature: triangular gable, fluted portico, great recessed door, AUREL BANK frieze.
## Public place: L2 forecourt, three-metre stair to the colonnade, four tall lanterns.
## Lower house: staggered freight decks, paired risers, cool chevrons and sparse window runs.
## Light: central entrance/name/lanterns; a few slit sections and four basement service doors.
## Parts: foundation/details/docks below court_y; hall/portico through cap_y; roof above cap_y.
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
## The lower house: south/east/north/west face frames, t right as seen from outside.
## Four compact service decks at staggered basement levels, inside a 10 m projection.
const SERVICE_T := [-18.0,16.0,20.0,-16.0]
const SERVICE_HALF_W := 11.0
const SERVICE_OUT := 9.0

static func base_origin(face: int) -> Vector3:
	return [Vector3(0,0,55),Vector3(57,0,8.5),Vector3(0,0,-38),Vector3(-57,0,8.5)][face]
static func base_normal(face: int) -> Vector3:
	return [Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT][face]
static func base_point(face: int,t: float,y: float,out := 0.0) -> Vector3:
	var n := base_normal(face)
	return base_origin(face)+Vector3(n.z,0,-n.x)*t+Vector3.UP*y+n*out
static func base_half_width(face: int) -> float:
	return 57.0 if face%2==0 else 46.5
static func base_y(fraction: float) -> float:
	return lerpf(ground_y(),court_y()-5.0,fraction)
static func service_y(face: int) -> float:
	return lerpf(ground_y(),OpenPlan.layer_y(0),[1.0,0.76,0.52,0.86][face])
static func service_clear(face: int) -> Rect2:
	return Rect2(SERVICE_T[face]-15,service_y(face)-12,30,36)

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
	var result := [Vector3(-3.2,entry_y(),17),Vector3(2.6,entry_y(),18.6),Vector3(15,entry_y(),39.5),Vector3(-20,court_y(),54)]
	for face in 4:
		result.append(base_point(face,SERVICE_T[face]+3.5,service_y(face),3.7))
	return result
