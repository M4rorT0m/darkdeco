extends RefCounted
## Scene "station_hall": INSIDE the station hall of scene "station" (MERIDIAN's foot, STATION
## WEST), at true scale, walkable. The detective starts on the south platform; the camera is a
## rail in the casino's manner (station_hall/camera_rail.gd) that travels west with him.
## Design notes: station_hall/DESIGN.md. Plan: station_hall/plan.gd. --scene=station_hall.
## Game args: --pose=entry|mid|end|x,y,z,yaw,pitch,f,ppu,ppv, --rail=S, --train-x=M, --train2-x=M,
## --no-train, --player-test=..., --no-reflection (see DESIGN.md).

const TITLE := "Station hall"

const REGION_DIR := "res://station_hall/regions/"
const REGIONS := ["shell", "sky", "hall", "colonnade", "glass", "floor", "bridge", "stair", "fittings", "signs", "nav"]
const OPTIONAL_REGIONS := []

const LOOK := "res://station_hall/look_params.gd"

const ACTOR_DIR := "res://station_hall/actors/"
const ACTORS := ["people", "train", "train2", "board", "reflection"]

const CONCEPT := ""

const CAMERA_RIG := "res://station_hall/camera_rail.gd"

## the walker's start: the south platform (plan.gd START)
const PLAYER_HOME := Vector3(26.0, 0.0, 23.0)
## the rail camera does the following itself; these keep the shared tools working
const FOLLOW_GAIN := Vector3(0.0, 0.0, 0.0)
const PARALLAX := Vector2(0.4, 0.15)
const DRIFT_MIN := Vector3(-0.4, -0.15, 0.0)
const DRIFT_MAX := Vector3(0.4, 0.15, 0.0)

const PORTALS := []
const SPAWNS := {}
