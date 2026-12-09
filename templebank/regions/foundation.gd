extends RefCounted
## Closed city root and broad L2 forecourt. The occupied architecture is only 71 m tall.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")
func build(b) -> void:
	b.fog=1.0
	var y := Plan.court_y()
	Kit.box(b,-57,57,Plan.ground_y(),y-5,-38,55)
	b.solid_box(Vector3(0,(Plan.ground_y()+y-5)*0.5,8.5),Vector3(114,y-5-Plan.ground_y(),93))
	Kit.box(b,-60,60,y-5,y,Plan.COURT_BACK,Plan.COURT_FRONT,Kit.pier)
	b.solid_box(Vector3(0,y-2.5,11),Vector3(120,5,102))
	# The temple's low stylobate. A single central broad stair climbs its south edge.
	Kit.box(b,-Plan.HALF_X,Plan.HALF_X,y,Plan.entry_y(),-38,Plan.PORCH_FRONT,Kit.pier)
	b.solid_box(Vector3(0,y+1.5,2.5),Vector3(116,3,81))
	for i in 12:
		var z1 := 49.0-float(i)*0.5
		Kit.box(b,-28,28,y, y+(i+1)*0.25,43,z1,Kit.pier)
	b.solid_ramp(Vector3(0,y,49),Vector3(0,Plan.entry_y(),43),56.0)
