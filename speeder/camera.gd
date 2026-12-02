extends "res://scripts/camera_rig.gd"
## The standard fixed style lens, centred on the future speeder at the world origin.
## Wheel / +/- zoom and middle-button reset remain the game's normal controls.

func setup(p_look, cfg: GDScript, opts: Dictionary) -> void:
	# Compensate for the style lens' off-centre principal point without rotating the camera.
	var distance := 20.0
	var side := (Builder.W * 0.5 - Builder.U0) * distance / Builder.F
	p_look.camera.position = Vector3(-side, 4.0, distance)
	super.setup(p_look, cfg, opts)
