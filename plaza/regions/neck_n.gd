extends "res://plaza/bridge.gd"
## THE PLAZA, part "neck_n": the flight deck's NORTH NECK at L4 on the north-south axis (local x 0 =
## world x 75), from the garage's north face (local d N_ARM[3]) to VALMONT's gate (local d NECK_N_D1
## = world d 191, between its newels). Built by plaza/bridge.gd.


func extent() -> Array:
	return ["d", float(Plan.N_ARM[3]), Plan.NECK_N_D1, float(Plan.N_ARM[3])]
