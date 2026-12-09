extends RefCounted
## Cardinal facade frame for the lower house. t runs right, o runs out of the wall.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")

static func box(b,face: int,t0: float,t1: float,y0: float,y1: float,o0: float,o1: float,shade = null,solid := false,step := 12.0) -> void:
	var a := Plan.base_point(face,t0,y0,o0)
	var c := Plan.base_point(face,t1,y1,o1)
	var lo := a.min(c)
	var hi := a.max(c)
	Kit.box(b,lo.x,hi.x,lo.y,hi.y,lo.z,hi.z,shade,step)
	if solid:
		b.solid_box((lo+hi)*0.5,hi-lo)

static func window(b,face: int,t: float,y: float,w: float,h: float,lit := true,rows := 3,out := 0.08) -> void:
	Kit.window(b,Plan.base_point(face,t,y,out),Plan.base_normal(face),w,h,lit,rows,2.4)

static func relief(b,face: int,pts: PackedVector2Array,o0: float,o1: float,shade = null) -> void:
	var sh = Kit.edge if shade==null else shade
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	var n := Plan.base_normal(face)
	var u := Vector3(n.z,0,-n.x)
	for p in pts:
		front.append(Plan.base_point(face,p.x,p.y,o1))
		back.append(Plan.base_point(face,p.x,p.y,o0))
	b.poly(front,sh,n)
	b.poly(back,sh,-n)
	for i in pts.size():
		var j := (i+1)%pts.size()
		var d := pts[j]-pts[i]
		var edge_n := (u*d.y-Vector3.UP*d.x).normalized()
		b.quad(back[i],back[j],front[j],front[i],sh,edge_n)

## Closed twelve-facet tubes. Each bend is sampled broadly, with no flange clutter.
static func pipe(b,points: PackedVector3Array,radius: float) -> void:
	for i in points.size()-1:
		var a := points[i]
		var c := points[i+1]
		var axis := (c-a).normalized()
		var u := axis.cross(Vector3.UP)
		if u.length_squared()<0.01:
			u=axis.cross(Vector3.BACK)
		u=u.normalized()
		var v := axis.cross(u).normalized()
		var aa := PackedVector3Array()
		var cc := PackedVector3Array()
		for k in 12:
			var angle := TAU*float(k)/12
			var radial := (u*cos(angle)+v*sin(angle))*radius
			aa.append(a+radial)
			cc.append(c+radial)
		b.poly(aa,Plan.DEEP,-axis)
		b.poly(cc,Plan.DEEP,axis)
		for k in 12:
			var j := (k+1)%12
			var n := ((aa[k]+aa[j])*0.5-a).normalized()
			b.quad(aa[k],aa[j],cc[j],cc[k],Kit.pier,n)
