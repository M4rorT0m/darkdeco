extends Node
## OUTSKIRTS FOG: every frame, the active camera's outskirts factor (openworld/plan.gd outskirts():
## 0 in the city grid, 1 well outside it) goes to gen/haze.gd set_outskirts(), which blends the
## fog globals from the city's values to the clearer outskirts values. Created once by
## gen/haze.gd apply() under the city generator. In the city (t = 0) nothing changes.

const Plan = preload("res://openworld/plan.gd")
const Haze = preload("res://openworld/gen/haze.gd")


func _ready() -> void:
	process_priority = 1000   # after the camera rigs moved the camera this frame


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	Haze.set_outskirts(Plan.outskirts(cam.global_position))
