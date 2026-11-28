extends RefCounted
## Scene "interior": the first time inside a building. A small apartment high in a tower, seen
## through its doorway: the murder scene. Edward Hopper's lamp-lit rooms in the game's flat,
## layered art-deco style. Same constants as scripts/scenes/city.gd (docs/SCENES.md).
## Design notes: interior/DESIGN.md. Key 4 in game, --scene=interior for the tools.

const TITLE := "Interior"

const REGION_DIR := "res://interior/regions/"
const REGIONS := ["outside", "room", "window", "clock", "shelf", "furniture", "light", "victim", "portal", "nav"]
const OPTIONAL_REGIONS := []

const LOOK := "res://interior/look_params.gd"

const ACTOR_DIR := "res://interior/actors/"
const ACTORS := ["people", "pendulum"]

const CONCEPT := ""

## the walker's start pose (interior/actors/people.gd PLAYER_FEET): standing left of the body
const PLAYER_HOME := Vector3(0.05, 3.4, -6.3)
## the doorway frame is only 2.6 m from the camera, so the drift box is small (a near slab
## moves ~4 px per cm of camera travel)
const FOLLOW_GAIN := Vector3(0.05, 0.0, 0.03)
const PARALLAX := Vector2(0.22, 0.08)
const DRIFT_MIN := Vector3(-0.25, -0.1, -0.3)
const DRIFT_MAX := Vector3(0.25, 0.1, 0.0)

## the closed door on the left of the back wall (room.gd _next_room) leads out to the corridor;
## for now it takes the walker back down to the city (scene 1, its default start pose)
const PORTALS := [{"center": Vector3(-2.16, 4.4, -7.35), "size": Vector3(1.0, 2.2, 0.6), "to": "city", "spawn": ""}]
const SPAWNS := {}
