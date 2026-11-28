extends RefCounted
## Scene "city": the concept-art vignette (walkways, viaduct, shop). Read by main.gd.
## Every scene config defines the same constants (see docs/SCENES.md).

const TITLE := "City"

## static world: region scripts REGION_DIR/<name>.gd with func build(b), built in this order
const REGION_DIR := "res://regions/"
const REGIONS := [
	"sky", "far_city", "train_bridge", "chasm", "left_bridge", "left_building",
	"right_upper", "junction", "walkway", "shop", "right_edge", "nav",
]
const OPTIONAL_REGIONS := ["calib"]   ## built only when named in --only=...

## look: a script with FOG / POST / BACKGROUND (format: scripts/look_params.gd)
const LOOK := "res://scripts/look_params.gd"

## actors: scripts ACTOR_DIR/<name>.gd with func setup(world, opts)
const ACTOR_DIR := "res://scripts/actors/"
const ACTORS := ["train", "people"]

## concept art for the F1 / F2 compare overlays ("" = none)
const CONCEPT := "res://reference/concept.jpg"

## Camera rig. The camera never rotates; it slides by an offset (meters) that follows the
## walker (FOLLOW_GAIN x the walker's displacement from PLAYER_HOME) plus mouse parallax
## (PARALLAX = max x / y offset), clamped to DRIFT_MIN..DRIFT_MAX: the offset range that was
## tested to render without holes (tools/shot.py --extra=--cam-shift=x,y,z --extra=--gap-color).
const PLAYER_HOME := Vector3(19.293, 0.0, -34.667)   ## = people.gd PLAYER_FEET
const FOLLOW_GAIN := Vector3(0.065, 0.1, 0.04)
const PARALLAX := Vector2(0.6, 0.25)
const DRIFT_MIN := Vector3(-2.2, -0.5, -1.5)
const DRIFT_MAX := Vector3(2.2, 0.5, 0.0)

## Scene links. Walking into a portal box loads scene `to` and puts the walker at that
## scene's SPAWNS[spawn]. Keep spawn points outside the portal boxes.
##   PORTALS: [{"center": Vector3, "size": Vector3, "to": "rooftops", "spawn": "from_city"}]
##   SPAWNS:  {"from_rooftops": {"pos": Vector3, "yaw": radians}}
const PORTALS := []
const SPAWNS := {}
