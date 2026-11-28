extends RefCounted
## Scene "casino": the grand casino hall. The detective walks through it to the poker table,
## where the story continues. The entry frame matches casino/reference/concept.png; then the
## camera travels with him on a rail (casino/camera_rail.gd), the first moving camera in the
## game. Same constants as scripts/scenes/city.gd (docs/SCENES.md), plus CAMERA_RIG.
## Design notes: casino/DESIGN.md. Key 5 in game, --scene=casino for the tools.

const TITLE := "Casino"

const REGION_DIR := "res://casino/regions/"
## one owner per region file (casino/DESIGN.md); a missing file is skipped
const REGIONS := ["backstop", "outside", "left_wall", "stairs", "arch", "right_wall", "floor", "centerpiece", "slots", "light", "nav"]
const OPTIONAL_REGIONS := ["calib"]

const LOOK := "res://casino/look_params.gd"

const ACTOR_DIR := "res://casino/actors/"
const ACTORS := ["people", "players", "seat", "foreground", "reflection"]

const CONCEPT := "res://casino/reference/concept.png"

## this scene's own camera rig (the other scenes use scripts/camera_rig.gd)
const CAMERA_RIG := "res://casino/camera_rail.gd"

## the walker's start pose: the detective in the concept (casino/regions/kit.gd WALKER)
const PLAYER_HOME := Vector3(-5.25, 0.0, -26.9)
## the rail camera does the following itself; these keep the shared tools working
## (tools/holes.py reads the DRIFT box: the mouse parallax around a rail pose)
const FOLLOW_GAIN := Vector3(0.0, 0.0, 0.0)
const PARALLAX := Vector2(0.4, 0.15)
const DRIFT_MIN := Vector3(-0.4, -0.15, 0.0)
const DRIFT_MAX := Vector3(0.4, 0.15, 0.0)

const PORTALS := []
const SPAWNS := {}
