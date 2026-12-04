extends Node
## Playable speeder camera by default; the established world inspection tools stay available.
const Flight = preload("res://speeder/camera.gd")
const Legacy = preload("res://openworld/walk/rig.gd")
var controller: Node
var s_cam: float:
	get:
		return 24.0 if controller is Flight else float(controller.s_cam) if controller != null else 0.0

func setup(look, cfg, opts: Dictionary) -> void:
	controller = Flight.new() if get_tree().get_first_node_in_group("speeder_vehicle") != null else Legacy.new()
	add_child(controller)
	controller.setup(look, cfg, opts)
