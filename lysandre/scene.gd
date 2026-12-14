extends RefCounted
## The city and the lineup build these same regions without the sky.

const TITLE := "LYSANDRE"

const REGION_DIR := "res://lysandre/regions/"
const REGIONS := ["env", "foot", "house", "entrance", "garden", "wings", "salon", "nav"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://lysandre/actors/"
const ACTORS := ["guests"]

const CONCEPT := ""   ## no reference picture (F1/F2 compare off)

const CAMERA_RIG := "res://lysandre/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
