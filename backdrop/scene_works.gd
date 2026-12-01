extends RefCounted
## The background building "works" ALONE at x 0, d 0, for the open world's installer
## (openworld/lots/buildings/building.gd: {"name": "...", "scene": "res://backdrop/scene_works.gd",
## "lot": "..", "front": ".."}). Not a registered game scene; the lineup is backdrop/scene.gd.

const TITLE := "Backdrop: works"

const REGION_DIR := "res://backdrop/buildings/"
const REGIONS := ["works"]
const OPTIONAL_REGIONS := []

const LOOK := "res://tower/look_params.gd"

const ACTOR_DIR := "res://backdrop/actors/"
const ACTORS := []
