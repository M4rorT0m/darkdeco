extends "res://speeder/actors/dock.gd"
const Session = preload("res://speeder/variants/session.gd")

func setup(world, opts: Dictionary) -> void:
	super.setup(world, Session.options(opts))
