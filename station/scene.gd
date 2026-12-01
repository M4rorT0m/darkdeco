extends RefCounted
## Scene "station": ONE BUILDING at the open world's scale, a plain commercial block with a
## railway station inside it and a tunnel through it that the game's own train drives through.
## Plan (shared dimensions, the design): station/plan.gd. Under the tower scene's red sky with no
## fog on the geometry; flown with station/fly_cam.gd.
## Regions: env (sky and backdrop only; the open world skips it) + the building's parts.
## Actors: the train (station/actors/train.gd, an adapter round scripts/actors/train.gd).
## Game args: --train-x=<m> stands the train with its nose at x (deterministic shots);
## --no-train hides it; without either it runs through on its own.

const TITLE := "Station building"

const REGION_DIR := "res://station/regions/"
const REGIONS := ["env", "foot", "body", "portals", "station", "top"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://station/actors/"
const ACTORS := ["train"]

const CONCEPT := ""   ## no reference picture (F1/F2 compare off)

const CAMERA_RIG := "res://station/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
