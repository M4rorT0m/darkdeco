extends RefCounted
## Scene "police": ONE BUILDING at the open world's scale, the police headquarters CENTRAL (made
## from blank/; docs/BUILDING_GUIDE.md). Plan (the design and every shared dimension): police/plan.gd.
## Under the tower scene's red sky with no fog on the geometry; flown with police/fly_cam.gd.
## Regions: env (sky and backdrop only; the open world skips it) + the building's five parts.

const TITLE := "CENTRAL (police headquarters)"

const REGION_DIR := "res://police/regions/"
const REGIONS := ["env", "foot", "body", "decks", "front", "top", "depot_w", "depot_e"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://police/actors/"
const ACTORS := ["searchlights", "deck_crew", "entry_people", "foot_people", "depot_w_people", "depot_e_people"]                     ## e.g. ["entry_people"] (the game's own rig only)

const CONCEPT := ""   ## no reference picture (F1/F2 compare off)

const CAMERA_RIG := "res://police/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
