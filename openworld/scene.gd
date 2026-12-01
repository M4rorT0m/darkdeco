extends RefCounted
## Scene "openworld": the whole city at true scale as procedural massing, to fly through.
## Plan: openworld/plan.gd. Generator: openworld/gen/city_gen.gd (created by regions/city.gd).

const TITLE := "Open world"

const REGION_DIR := "res://openworld/regions/"
const REGIONS := ["city"]
const OPTIONAL_REGIONS := []

const LOOK := "res://openworld/look_params.gd"

const ACTOR_DIR := "res://openworld/actors/"
const ACTORS := ["figures"]

const CONCEPT := "res://reference/concept.jpg"

## Walk mode (the default: scene 1's detective and scene 6's follow camera) and fly mode (F, or
## --pose / --fly: openworld/fly_cam.gd). openworld/walk/rig.gd.
const CAMERA_RIG := "res://openworld/walk/rig.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
