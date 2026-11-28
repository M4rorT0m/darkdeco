extends "res://scripts/actors/train.gd"
## Same existing train, held at its original reference pose while inspecting the model.
func setup(world, opts) -> void:
	super.setup(world, opts)
	set_process(false)
	if spot:
		spot.visible = false
