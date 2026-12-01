extends "res://cornertest/actors/people.gd"
## Drop-in experiment: scene 1's people inside the open world. The player figure is built in its
## concept pose and then frozen (no input, no physics: the fly camera owns WASD here); the NPCs keep
## their walkers (pure functions of Sim.t), so at t = 0 everybody stands as in scene 1.


func _make_player(test_script: String) -> void:
	super._make_player(test_script)
	if player != null:
		player.set_physics_process(false)
		player.set_process(false)
		player.set_process_input(false)
		player.set_process_unhandled_input(false)
		player.remove_from_group("player")
