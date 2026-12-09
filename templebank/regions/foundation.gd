extends RefCounted
## One continuous vertical base carries the inclined temple terraces. Public galleries
## are carved from closed solids; the service court is a recess inside the base.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")

func build(b) -> void:
	b.fog=1.0
	var tiers := Plan.tiers()
	# Merge all lower construction intervals into a single closed shaft. Its outline
	# continues above the service court to the shopping terrace without a setback.
	var base := Plan.base_tier()
	base[1] = Plan.service_y()
	_tier(b,base)
	for i in range(5,tiers.size()):
		_tier(b,tiers[i])
	_carved_tier(b,3,Plan.SERVICE_H,Plan.SERVICE_BACK,Plan.SERVICE_X)
	_carved_tier(b,4,Plan.PASSAGE_H,Plan.PASSAGE_BACK)

## The gallery is carved from a true frustum: its ceiling, rear volume and flanks
## share the same sloping outside planes. Nothing is stacked on an upright box.
func _carved_tier(b,index: int,clear_height: float,recess_back: float,half_open := -1.0) -> void:
	var t: Array=Plan.tiers()[index]
	var y0: float=t[0]
	var yc := y0+clear_height
	var lo := Plan.tier_extents(index,y0)
	var hi := Plan.tier_extents(index,yc)
	_tier(b,[yc,t[1],hi.x,hi.y,t[4],t[5],0.0])
	_loft(b,_rect(-lo.x,lo.x,-lo.y,recess_back),_rect(-hi.x,hi.x,-hi.y,recess_back),y0,yc)
	if half_open>0:
		_loft(b,_rect(-lo.x,-half_open,recess_back,lo.y),_rect(-hi.x,-half_open,recess_back,hi.y),y0,yc)
		_loft(b,_rect(half_open,lo.x,recess_back,lo.y),_rect(half_open,hi.x,recess_back,hi.y),y0,yc)

func _rect(x0: float,x1: float,z0: float,z1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x1,z1),Vector2(x0,z1),Vector2(x0,z0),Vector2(x1,z0)])

func _outline(hx: float,hz: float,c: float) -> PackedVector2Array:
	if c<0.01:
		return _rect(-hx,hx,-hz,hz)
	return PackedVector2Array([Vector2(hx-c,hz),Vector2(-hx+c,hz),Vector2(-hx,hz-c),Vector2(-hx,-hz+c),
		Vector2(-hx+c,-hz),Vector2(hx-c,-hz),Vector2(hx,-hz+c),Vector2(hx,hz-c)])

func _tier(b,t: Array) -> void:
	var lo := _outline(t[2],t[3],t[6])
	var hi := _outline(t[4],t[5],t[6])
	_loft(b,lo,hi,t[0],t[1])

func _loft(b,lo: PackedVector2Array,hi: PackedVector2Array,y0: float,y1: float) -> void:
	var bottom := PackedVector3Array()
	var top := PackedVector3Array()
	var hull := PackedVector3Array()
	for k in lo.size():
		bottom.append(Vector3(lo[k].x,y0,lo[k].y))
		top.append(Vector3(hi[k].x,y1,hi[k].y))
		hull.append(bottom[k])
		hull.append(top[k])
	b.poly(bottom,Plan.DEEP,Vector3.DOWN)
	b.poly(top,Plan.DEEP,Vector3.UP)
	for k in lo.size():
		var j := (k+1)%lo.size()
		var edge := bottom[j]-bottom[k]
		var rise := top[k]-bottom[k]
		var n := rise.cross(edge).normalized()
		# Outlines run counterclockwise in X/Z plan; cross(rise,edge) points outward
		# even for off-centre service wings, unlike a radial-origin normal test.
		var cuts := maxi(1,ceili((y1-y0)/14.0))
		for step in cuts:
			var a := float(step)/cuts
			var c := float(step+1)/cuts
			b.quad(bottom[k].lerp(top[k],a),bottom[j].lerp(top[j],a),bottom[j].lerp(top[j],c),bottom[k].lerp(top[k],c),Kit.stone,n)
	Kit.convex(b,hull)
