extends RefCounted
## Scene "undercity": the abandoned snowy street at the very bottom of the canyon, under
## centuries of city built on top. Black foundations rising into darkness, luminous teal mist
## from below, old girder trusses and hanging chains overhead, a dead flywheel machine in an old underpass portal. Same constants as
## scripts/scenes/city.gd (docs/SCENES.md). Design notes: undercity/DESIGN.md.

const TITLE := "Undercity"

const REGION_DIR := "res://undercity/regions/"
const REGIONS := ["sky", "far", "street", "mid", "mist", "machine", "near", "nav"]
const OPTIONAL_REGIONS := []

const LOOK := "res://undercity/look_params.gd"

const ACTOR_DIR := "res://undercity/actors/"
const ACTORS := ["people", "snow", "prints", "lamp", "chains"]

const CONCEPT := ""

## the walker's start pose (undercity/actors/people.gd PLAYER_FEET): street at d 36, ~50 px tall
const PLAYER_HOME := Vector3(13.3, 0.0, -36.0)
const FOLLOW_GAIN := Vector3(0.065, 0.1, 0.04)
const PARALLAX := Vector2(0.6, 0.25)
const DRIFT_MIN := Vector3(-2.2, -0.5, -1.5)
const DRIFT_MAX := Vector3(2.2, 0.5, 0.0)

const PORTALS := []
const SPAWNS := {}
