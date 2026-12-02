extends RefCounted
## Design workshop, key 1. Start with an empty room; build the speeder from the user's sketch.

const TITLE := "Speeder workshop"
const REGION_DIR := "res://speeder/regions/"
const REGIONS := ["room"]
const OPTIONAL_REGIONS := []
const LOOK := "res://tower/look_params.gd"   ## flat colours, no fog, grain or texture
const ACTOR_DIR := "res://speeder/actors/"
const ACTORS := []
const CONCEPT := ""

const CAMERA_RIG := "res://speeder/camera.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO
const PORTALS := []
const SPAWNS := {}
