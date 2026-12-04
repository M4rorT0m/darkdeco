extends "res://plaza/bridge.gd"
## THE PLAZA, part "neck_w": the flight deck's WEST NECK at L4 on the east-west axis (local d 0 =
## world d 105), from the casino's doorstep stub (local x NECK_W_X0 = world x -9, its open east
## end) to the garage's west face (local x W_ARM[0]). Built by plaza/bridge.gd.


func extent() -> Array:
	return ["x", Plan.NECK_W_X0, float(Plan.W_ARM[0]), float(Plan.W_ARM[0])]
