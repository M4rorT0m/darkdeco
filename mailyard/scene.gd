extends RefCounted
## Scene "mailyard": THE MAIL YARD as a BLOCKOUT, the air-mail complex outside the city, as plain
## closed stone boxes at true size to judge layout and scale in flight. Plan (every number):
## mailyard/plan.gd; design source: mailyard/BLUEPRINT.html. Under the tower scene's red sky with
## no fog on the geometry; flown with mailyard/fly_cam.gd (F or --tw-fog=1 previews the city haze).

const TITLE := "Mail Yard (blockout)"

const REGION_DIR := "res://mailyard/regions/"
const REGIONS := ["env", "base", "hall", "airyard", "sheds", "hq", "tubes"]   ## one file per territory (plan.gd TERRITORIES)
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"   ## the tower scene's fog-free look and red sky

const ACTOR_DIR := "res://mailyard/actors/"
const ACTORS := []

const CONCEPT := ""

const CAMERA_RIG := "res://mailyard/fly_cam.gd"
const PLAYER_HOME := Vector3.ZERO
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO

const PORTALS := []
const SPAWNS := {}
