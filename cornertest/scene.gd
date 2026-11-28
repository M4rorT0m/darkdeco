extends RefCounted
## Scene "cornertest" (THROWAWAY TEST): scene 1 rebuilt as closed 3D solids on one plan
## (cornertest/plan.gd), so a camera can travel and turn with the walker instead of a scene
## switch. From the scene 1 camera (rail position 0) the frame matches scene 1.

const TITLE := "Corner test"

const REGION_DIR := "res://cornertest/regions/"
const REGIONS := [
	"sky", "far_city", "train_bridge", "chasm", "left_bridge", "left_building",
	"right_upper", "junction", "walkway", "shop", "right_edge",
	"east_street",
	"nav",
]
const OPTIONAL_REGIONS := []

const LOOK := "res://scripts/look_params.gd"

const ACTOR_DIR := "res://cornertest/actors/"
const ACTORS := ["train", "people"]

const CONCEPT := "res://reference/concept.jpg"

## Saved local camera controls and follow behavior, fitted to this scene's existing route.
const CAMERA_RIG := "res://cornertest_b/camera_transfer/camera.gd"
const PLAYER_HOME := Vector3(19.293, 0.0, -34.667)
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2(0.6, 0.25)
const DRIFT_MIN := Vector3(-0.6, -0.25, 0.0)
const DRIFT_MAX := Vector3(0.6, 0.25, 0.0)

const PORTALS := []
const SPAWNS := {}
