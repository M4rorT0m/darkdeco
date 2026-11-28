extends RefCounted
## Disposable seamless corner-walk experiment. The original city is built unchanged.
const City = preload("res://scripts/scenes/city.gd")
const TITLE := "Corner walk B — spike"
const REGION_DIR := "res://cornertest_b/regions/"
const REGIONS := ["city", "route", "extension"]
const OPTIONAL_REGIONS := []
const LOOK := City.LOOK
const ACTOR_DIR := "res://cornertest_b/actors/"
const ACTORS := ["city", "walk"]
const CONCEPT := City.CONCEPT
const CAMERA_RIG := "res://cornertest_b/camera_rail.gd"
const PLAYER_HOME := City.PLAYER_HOME
const FOLLOW_GAIN := Vector3.ZERO
const PARALLAX := Vector2.ZERO
const DRIFT_MIN := Vector3.ZERO
const DRIFT_MAX := Vector3.ZERO
const PORTALS := []
const SPAWNS := {}
