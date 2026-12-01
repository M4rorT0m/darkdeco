extends "res://station_hall/actors/train.gd"
## The second train of the station hall: the same adapter (station_hall/actors/train.gd) on the
## SOUTH track, running EAST, passing through the hall at speed without stopping, now and then
## (period 75 s, 25 s of it on the deck). --train2-x=<m> stands its nose at world x = m.


func setup(world, opts) -> void:
	track = 0
	dir = 1.0
	arg = "train2-x"
	stops = false
	cycle = 75.0
	gone = 50.0
	phase = 31.0
	super.setup(world, opts)
