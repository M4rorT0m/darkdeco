extends RefCounted
## Scene "valmont": ONE BUILDING, VALMONT, an eccentric billionaire's party tower (a cascade of
## terraces, a penthouse inside a ring crown), at the open world's scale. Plan and design:
## valmont/plan.gd. Under the tower scene's red sky with no fog on the geometry; flown with
## valmont/fly_cam.gd. Regions: env (sky and backdrop only; the open world skips it) + the parts.

const TITLE := "VALMONT (party tower)"

const REGION_DIR := "res://valmont/regions/"
const REGIONS := ["env", "base", "works", "body", "court", "top"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://valmont/actors/"
const ACTORS := ["entry_people", "terrace_people", "searchlights"]   ## the game's own rig only

const CONCEPT := ""   ## no reference picture (F1/F2 compare off)

const CAMERA_RIG := "res://valmont/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
