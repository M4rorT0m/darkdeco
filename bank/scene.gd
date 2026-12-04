extends RefCounted
## AUREL RESERVE, one bank at city scale. No fog in the design scene.
const TITLE := "AUREL RESERVE — Bank"

const REGION_DIR := "res://bank/regions/"
const REGIONS := ["env", "foundation", "body", "terraces", "temple"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://bank/actors/"
const ACTORS := ["people", "aircar"]   ## the game's own rig plus a local hovering vehicle

const CONCEPT := ""   ## no reference picture (F1/F2 compare off)

const CAMERA_RIG := "res://bank/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
