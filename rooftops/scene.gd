extends RefCounted
## Scene "rooftops": the snowy high levels of the city. A skywalk high up on a tower, looking
## into the super-red dusk sky; snow falling; the roofs of the city far below in teal haze.
## Same constants as scripts/scenes/city.gd (see docs/SCENES.md); the plan is
## docs/ROOFTOPS_PLAN.md.

const TITLE := "Rooftops"

const REGION_DIR := "res://rooftops/regions/"
const REGIONS := []
const OPTIONAL_REGIONS := []

const LOOK := "res://rooftops/look_params.gd"

const ACTOR_DIR := "res://rooftops/actors/"
const ACTORS := []

const CONCEPT := ""

const PLAYER_HOME := Vector3(10.15, 0.0, -34.7)
const FOLLOW_GAIN := Vector3(0.065, 0.1, 0.04)
const PARALLAX := Vector2(0.6, 0.25)
const DRIFT_MIN := Vector3(-2.2, -0.5, -1.5)
const DRIFT_MAX := Vector3(2.2, 0.5, 0.0)

## R0's lit doorway (regions/right_tower.gd DOOR_D0..DOOR_D1, recess x 13.4..14.1) leads back
## down to the city; arriving from the city the walker steps out of that door onto the skywalk.
## The city still needs its own portal + "from_rooftops" spawn (docs/ROOFTOPS_PLAN.md).
const PORTALS := [{"center": Vector3(13.55, 1.0, -16.1), "size": Vector3(0.9, 2.2, 1.5), "to": "city", "spawn": "from_rooftops"}]
const SPAWNS := {"from_city": {"pos": Vector3(11.9, 0.0, -16.6), "yaw": -1.5708}}
