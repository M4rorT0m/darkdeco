extends RefCounted
## Seven steep closed steps. Public galleries are subtracted by assembling solids around
## their clear volumes; each horizontal terrace is a fully supported lower-tier roof.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")

func build(b) -> void:
	b.fog=1.0
	var tiers := Plan.tiers()
	for i in tiers.size():
		if i==3 or i==4:
			continue
		_tier(b,tiers[i])
	# Recessed freight court: 22 m clear frontage, enclosed by the full lower house.
	var y := Plan.service_y()
	var top := Plan.street_y()
	_box(b,-44,44,y,top,-37,Plan.SERVICE_BACK)
	_box(b,-44,-Plan.SERVICE_X,y,top,Plan.SERVICE_BACK,37)
	_box(b,Plan.SERVICE_X,44,y,top,Plan.SERVICE_BACK,37)
	_box(b,-Plan.SERVICE_X,Plan.SERVICE_X,y+Plan.SERVICE_H,top,Plan.SERVICE_BACK,37)
	# L2 passage: east-west open space at z16..27, y80..94, wall of shops at z16.
	y=Plan.street_y()
	top=Plan.garden_y()
	_box(b,-Plan.PASSAGE_X,Plan.PASSAGE_X,y,top,-27,Plan.PASSAGE_BACK)
	_box(b,-Plan.PASSAGE_X,Plan.PASSAGE_X,y+Plan.PASSAGE_H,top,Plan.PASSAGE_BACK,27)

func _box(b,x0: float,x1: float,y0: float,y1: float,z0: float,z1: float) -> void:
	Kit.box(b,x0,x1,y0,y1,z0,z1)
	b.solid_box(Vector3((x0+x1)*0.5,(y0+y1)*0.5,(z0+z1)*0.5),Vector3(x1-x0,y1-y0,z1-z0))

func _outline(hx: float,hz: float,c: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(hx-c,hz),Vector2(-hx+c,hz),Vector2(-hx,hz-c),Vector2(-hx,-hz+c),
		Vector2(-hx+c,-hz),Vector2(hx-c,-hz),Vector2(hx,-hz+c),Vector2(hx,hz-c)])

func _tier(b,t: Array) -> void:
	var lo := _outline(t[2],t[3],t[6])
	var hi := _outline(t[4],t[5],t[6])
	var bottom := PackedVector3Array()
	var top := PackedVector3Array()
	var hull := PackedVector3Array()
	for k in lo.size():
		bottom.append(Vector3(lo[k].x,t[0],lo[k].y))
		top.append(Vector3(hi[k].x,t[1],hi[k].y))
		hull.append(bottom[k])
		hull.append(top[k])
	b.poly(bottom,Plan.DEEP,Vector3.DOWN)
	b.poly(top,Plan.DEEP,Vector3.UP)
	for k in lo.size():
		var j := (k+1)%lo.size()
		var edge := bottom[j]-bottom[k]
		var rise := top[k]-bottom[k]
		var n := edge.cross(rise).normalized()
		var centre := (bottom[k]+bottom[j]+top[k]+top[j])*0.25
		if n.dot(Vector3(centre.x,0,centre.z))<0:
			n=-n
		var cuts := maxi(1,ceili((float(t[1])-float(t[0]))/14.0))
		for step in cuts:
			var a := float(step)/cuts
			var c := float(step+1)/cuts
			b.quad(bottom[k].lerp(top[k],a),bottom[j].lerp(top[j],a),bottom[j].lerp(top[j],c),bottom[k].lerp(top[k],c),Kit.stone,n)
	Kit.convex(b,hull)
