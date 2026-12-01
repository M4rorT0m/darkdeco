extends RefCounted
## Scene "backdrop": THE LINEUP of the five plain background buildings (backdrop/plan.gd), in a
## row along x under the tower scene's red sky, no fog on the geometry. Each building is one
## file in backdrop/buildings/; the region files here only move it to its slot. A single
## building for the open world: backdrop/scene_<name>.gd.

const TITLE := "Background buildings"

const REGION_DIR := "res://backdrop/regions/"
const REGIONS := ["env", "works", "slab", "octagon", "twin", "ziggurat"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://backdrop/actors/"
const ACTORS := []

const CONCEPT := ""

const CAMERA_RIG := "res://backdrop/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
