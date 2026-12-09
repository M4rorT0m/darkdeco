extends RefCounted
## Four compact air-freight decks on the lower house, one per cardinal face.
## Each deck is a closed slab on two broad brackets. Its three exposed edges share
## one railing/collision path; the existing foundation wall encloses the fourth.
## A recessed amber service door lights a clear central route beneath a canopy.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")
const Base = preload("res://templebank/basekit.gd")
const Paint = preload("res://tower/paint.gd")


func build(b) -> void:
	b.fog = 1.0
	for face in 4:
		_dock(b, face)


func _dock(b, face: int) -> void:
	var t: float = Plan.SERVICE_T[face]
	var y := Plan.service_y(face)
	var half_w := Plan.SERVICE_HALF_W
	var out := Plan.SERVICE_OUT
	var n := Plan.base_normal(face)
	var u := Vector3(n.z, 0, -n.x)
	Base.box(b, face, t-half_w, t+half_w, y-1.25, y, -0.2, out, Kit.pier, true)
	for offset in [-7.3, 7.3]:
		_bracket(b, face, t+offset, y)
	Kit.rail(b, PackedVector3Array([
		Plan.base_point(face, t-half_w+0.2, y, 0.05),
		Plan.base_point(face, t-half_w+0.2, y, out-0.2),
		Plan.base_point(face, t+half_w-0.2, y, out-0.2),
		Plan.base_point(face, t+half_w-0.2, y, 0.05)
	]))

	# One tall dark surround, a plain nested doorway and a projecting stone canopy.
	Base.box(b, face, t-5.8, t+5.8, y, y+18, 0.02, 0.35, Plan.DEEP, true)
	for side in [-1.0, 1.0]:
		var jamb: float = t+side*2.7
		Base.box(b, face, jamb-0.5, jamb+0.5, y, y+8.5, 0.35, 0.9, Kit.edge, true)
	Base.box(b, face, t-3.2, t+3.2, y+7.6, y+8.5, 0.35, 0.9, Kit.edge, true)
	Base.box(b, face, t-7, t+7, y+10.2, y+11, 0.1, 3.2, Kit.pier, true)
	for offset in [-3.1, 0.0, 3.1]:
		Base.box(b, face, t+offset-0.5, t+offset+0.5,
			y+12.3, y+17.1-absf(offset)*0.45, 0.35, 0.75, Kit.edge)

	# Clean luminous glazing; the frame and floor receive its painted light.
	var door := Plan.base_point(face, t, y+0.25, 0.42)
	var bl := door-u*2.0
	b.view_origin = door+n*1000.0
	b.window(bl, bl+u*4.0, bl+u*4.0+Vector3.UP*7.0, bl+Vector3.UP*7.0,
		{"color": Plan.LIT, "cols": 2, "rows": 2, "bar": 0.018,
		"intensity": 1.0, "bottom_boost": 0.18, "top_dim": 0.26,
		"mullion": 0.12, "fog": 1.0})
	var source := Paint.segment(Plan.base_point(face,t,y+1.0,1.05),
		Plan.base_point(face,t,y+6.2,1.05),8.5,0.62,Plan.LIT)
	Kit.spill(b,Plan.base_point(face,t-7,y,0.45),u*14.0,n*(out-0.65),Vector3.UP,[source])
	Kit.spill(b,Plan.base_point(face,t-5.8,y+0.1,0.36),u*11.6,Vector3.UP*10.0,n,[source])
	# Light on the projecting jambs and underside stays clipped to those surfaces.
	for side in [-1.0,1.0]:
		var inner: float = t+side*2.2
		Kit.spill(b,Plan.base_point(face,inner,y+0.1,0.36),n*0.54,
			Vector3.UP*7.5,-u*side,[source])
	Kit.spill(b,Plan.base_point(face,t-3.2,y+7.6,0.36),u*6.4,n*0.54,Vector3.DOWN,[source])

	# Small closed freight silhouettes sit against the wall, outside the central route.
	_crate(b, face, t-7.9, y, 3.0, 2.4, 2.3, 1.8)
	_crate(b, face, t-7.8, y+1.8, 3.0, 2.0, 1.9, 1.35)
	_crate(b, face, t+7.8, y, 2.6, 2.5, 2.0, 1.65)


func _crate(b,face: int,t: float,y: float,o: float,w: float,d: float,h: float) -> void:
	Base.box(b,face,t-w*0.5,t+w*0.5,y,y+h,o-d*0.5,o+d*0.5,Kit.pier,true)
	# Two broad dark fastening strips, kept on the crate's front face.
	for side in [-1.0,1.0]:
		var strap: float=t+side*w*0.27
		Base.box(b,face,strap-0.09,strap+0.09,y+0.05,y+h-0.05,
			o+d*0.5,o+d*0.5+0.035,Plan.DEEP)


## Closed triangular cantilever: one profile drives both rendered faces and collision.
func _bracket(b,face: int,t: float,y: float) -> void:
	var n := Plan.base_normal(face)
	var u := Vector3(n.z,0,-n.x)
	# Clockwise in (outward distance, height), so its top normal is UP.
	var profile := PackedVector2Array([
		Vector2(-0.15,y-1.25),Vector2(Plan.SERVICE_OUT-1.0,y-1.25),Vector2(-0.15,y-8.0)
	])
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	var hull := PackedVector3Array()
	for p in profile:
		left.append(Plan.base_point(face,t-0.8,p.y,p.x))
		right.append(Plan.base_point(face,t+0.8,p.y,p.x))
		hull.append(left[-1])
		hull.append(right[-1])
	b.poly(left,Kit.pier,-u)
	b.poly(right,Kit.pier,u)
	for i in 3:
		var j := (i+1)%3
		var delta := profile[j]-profile[i]
		var outward := (-n*delta.y+Vector3.UP*delta.x).normalized()
		b.quad(left[i],left[j],right[j],right[i],Kit.stone,outward)
	Kit.convex(b,hull)
