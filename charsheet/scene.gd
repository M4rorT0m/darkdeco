extends RefCounted
## Scene "charsheet": a character sheet for the shared figure (scripts/actors/person_rig.gd).
## Not a place in the game: a plain dark studio wall with a row of figures (turnaround),
## rendered with a long lens through tools (see charsheet/sheet.py). Same constants as the
## other scene configs (docs/SCENES.md).

const TITLE := "Character sheet"

const REGION_DIR := "res://charsheet/regions/"
const REGIONS := ["backdrop"]
const OPTIONAL_REGIONS := []

const LOOK := "res://charsheet/look_params.gd"

const ACTOR_DIR := "res://charsheet/actors/"
const ACTORS := ["sheet"]

const CONCEPT := ""

const PLAYER_HOME := Vector3(0.0, 0.0, 0.0)
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
