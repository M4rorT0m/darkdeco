extends Node3D
## The exact original train and people, including PersonRig.detective_look.
const City = preload("res://scripts/scenes/city.gd")

func setup(world, opts: Dictionary) -> void:
	for actor in City.ACTORS:
		var node = load(City.ACTOR_DIR + actor + ".gd").new()
		node.name = actor.capitalize()
		add_child(node)
		node.setup(world, opts)
