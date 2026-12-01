extends RefCounted
## Scene "powerplant": THE POWER PLANT, the city's first megastructure on the outskirts (a
## kilometre of plain concrete: cooling towers, boiler house and turbine hall, stacks, a reactor
## drum, a conveyor gallery, pylons and cables). Plan (all sizes and heights): powerplant/plan.gd.
## Under the tower scene's red sky with no fog on the geometry; flown with powerplant/fly_cam.gd.
## Game args: --plume=0 leaves the vapour plume out; --tw-fog=1 previews the city haze.

const TITLE := "Power plant"

const REGION_DIR := "res://powerplant/regions/"
const REGIONS := ["env", "towers", "hall", "stacks", "reactor", "lines", "plume"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://powerplant/actors/"
const ACTORS := []

const CONCEPT := ""

const CAMERA_RIG := "res://powerplant/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
