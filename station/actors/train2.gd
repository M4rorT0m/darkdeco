extends "res://station/actors/train.gd"
## The second train of scene "station": the same adapter (station/actors/train.gd) on the NORTH
## track, running EAST, half a cycle after the first one. Game arg --train2-x=<m> stands its nose
## at world x = m; --no-train hides it too.


func setup(world, opts) -> void:
	track = 1
	dir = 1.0
	arg = "train2-x"
	phase = CYCLE * 0.5
	super.setup(world, opts)
