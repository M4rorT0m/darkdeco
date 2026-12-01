extends RefCounted
## The continuous closed root; broad vertical ribs disappear into the city's cloud bank.
const Plan = preload("res://bank/plan.gd")
const Kit = preload("res://bank/kit.gd")
func build(b) -> void:
	b.fog = 1.0
	Kit.rounded(b,Plan.HALF_FOOT,Plan.FOOT_DEPTH,12,Plan.ground_y(),0)
	Kit.solid_prism(b,Kit.outline(Plan.HALF_FOOT,Plan.FOOT_DEPTH,12),Plan.ground_y(),0)
	for side in [-1.0,1.0]:
		for x in [-35.0,0.0,35.0]:
			Kit.box(b,x-2.2,x+2.2,Plan.ground_y(),0,side*50-0.8,side*50+0.8,Kit.pier)
	Kit.rounded(b,58.4,50.4,12.4,-3,0,Kit.pier)
