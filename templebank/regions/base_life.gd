extends RefCounted
## Inset streets in the vertical bank base. Foundation owns their carved envelope;
## this region supplies rear-wall shops, supported switchbacks and real edge walls.
## Five upper front streets connect through four alternating stair halls. Quieter
## side courts and service bays stay inset, with no added platforms or engine lights.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")
const Letters = preload("res://press/letters.gd")
const FRONT_Z := 71.0
const BACK_Z := 63.2
const FLIGHT_W := 4.1
const STAIR_WALL := 0.35
const STAIR_CAP := 0.45
var sources: Array = []


func build(b) -> void:
	b.fog=1.0
	var galleries := Plan.base_galleries()
	var shops: Array=[]
	sources.clear()
	for i in galleries.size():
		var g: Dictionary=galleries[i]
		var row := _shop_row(g,i)
		shops.append_array(row)
		for shop in row:
			if shop.lit:
				var n := Plan.base_normal(g.face)
				var u := Vector3(n.z,0,-n.x)
				var source_at := Plan.base_point(g.face,shop.a-1.6,g.y+3.5,g.depth-0.8)
				sources.append(Light.area(source_at,n,u*2.6,Vector3.UP*2.7,0.64,6.0))
	for shop in shops:
		_shop(b,shop)
	for i in galleries.size():
		_gallery_boundary(b,galleries[i])
		if i>=14:
			_service_pipes(b,galleries[i],i)
	for stair in Plan.base_stairs():
		_stair_hall(b,stair)


## Front shops never land on a stair-room void where the rear wall was removed.
## A few broad shop groups are more readable than a grid of tiny luminous windows.
func _shop_row(g: Dictionary,index: int) -> Array:
	var intervals: Array=[Vector2(g.a0+2.0,g.a1-2.0)]
	if int(g.face)==0 and float(g.y)>-100.0:
		for stair in Plan.base_stairs():
			if float(g.y)>=float(stair.y) and float(g.y)<float(stair.y)+float(stair.rise)+16.0:
				intervals=_subtract(intervals,float(stair.x0),float(stair.x1))
	var row: Array=[]
	var names := ["CAFE","TAILOR","RADIO","PRESSE","FLEURS","BOOKS","CHANGE"]
	var services := ["ARCHIVE","POSTE","DEPOT","ATELIER"]
	for span: Vector2 in intervals:
		var count := 5 if index<5 else (3 if index<14 else 2)
		count=mini(count,floori((span.y-span.x)/18.0))
		for i in count:
			var along := lerpf(span.x,span.y,(float(i)+0.5)/float(count))
			var lit := (i==(index%count) or i==((index+2)%count)) if index<5 else i==(index%count)
			if index>=14:
				lit=lit and index%3!=0
			var utility := index>=14 and i==count-1
			row.append({"g":g,"a":along,"lit":lit and not utility,"utility":utility,
				"name":services[index%services.size()] if utility else names[(index+i)%names.size()]})
	return row


func _shop(b,shop: Dictionary) -> void:
	var g: Dictionary=shop.g
	var face: int=g.face
	var y: float=g.y
	var a: float=shop.a
	var depth: float=g.depth
	var n := Plan.base_normal(face)
	var u := Vector3(n.z,0,-n.x)
	# Closed shallow shop-front solids all have their backs against solid stone.
	_face_box(b,face,a-6.7,a+6.7,y,y+11.2,depth-0.36,depth-0.02,Plan.DEEP)
	for side in [-1.0,1.0]:
		var edge: float=a+side*6.35
		_face_box(b,face,edge-0.35,edge+0.35,y,y+11.2,depth-0.82,depth-0.35,Callable(self,"lit_stone"))
	_face_box(b,face,a-6.35,a+6.35,y+8.5,y+11.2,depth-0.65,depth-0.35,Callable(self,"lit_stone"))
	if shop.utility:
		_service_door(b,g,a)
	else:
		var pane_a := a-1.6
		for edge in [pane_a-2.95,pane_a+2.95]:
			_face_box(b,face,edge-0.2,edge+0.2,y+0.45,y+6.7,depth-0.78,depth-0.35,Callable(self,"lit_stone"))
		_face_box(b,face,pane_a-3.15,pane_a+3.15,y+0.35,y+0.8,depth-0.85,depth-0.35,Callable(self,"lit_stone"))
		_face_box(b,face,pane_a-3.15,pane_a+3.15,y+6.2,y+6.7,depth-0.75,depth-0.35,Callable(self,"lit_stone"))
		var pane := Plan.base_point(face,pane_a,y+0.8,depth-0.44)
		_pane(b,pane,n,5.2,5.4,shop.lit)
		var door := a+4.0
		for edge in [door-1.2,door+1.2]:
			_face_box(b,face,edge-0.2,edge+0.2,y,y+5.9,depth-0.8,depth-0.35,Callable(self,"lit_stone"))
		_face_box(b,face,door-1.4,door+1.4,y+5.5,y+5.9,depth-0.8,depth-0.35,Callable(self,"lit_stone"))
		_pane(b,Plan.base_point(face,door,y+0.05,depth-0.44),n,2.0,5.4,false)
		if shop.lit:
			var source := Paint.segment(Plan.base_point(face,pane_a,y+1.0,depth-0.95),
				Plan.base_point(face,pane_a,y+5.7,depth-0.95),7.5,0.7,Plan.LIT)
			# These patches end inside this shop bay and the supported gallery floor.
			_spill(b,Plan.base_point(face,a-6.6,y,depth-0.9),u*13.2,n*7.4,Vector3.UP,[source])
			_spill(b,Plan.base_point(face,a-6.3,y+0.05,depth-0.37),u*12.6,Vector3.UP*8.4,n,[source])
	Letters.emit(b,shop.name,Plan.base_point(face,a,y+9.0,depth-0.7),n,1.5,
		Plan.EDGE.lerp(Plan.PIER,0.35),{"depth":0.055,"side":Plan.DEEP,"track":0.17})


func _service_door(b,g: Dictionary,a: float) -> void:
	var face: int=g.face
	var depth: float=g.depth
	var y: float=g.y
	# A broad closed shutter and one off-centre vertical seam, not machinery clutter.
	_face_box(b,face,a-4.8,a+4.8,y+0.1,y+7.5,depth-0.43,depth-0.36,Plan.GLASS)
	_face_box(b,face,a-0.12,a+0.12,y+0.1,y+7.5,depth-0.5,depth-0.42,Kit.pier)
	for level in [2.4,5.0]:
		_face_box(b,face,a-4.8,a+4.8,y+level,y+level+0.16,depth-0.49,depth-0.42,Kit.pier)


func _pane(b,origin: Vector3,n: Vector3,w: float,h: float,lit: bool) -> void:
	var u := Vector3(n.z,0,-n.x)
	var a := origin-u*w*0.5
	b.view_origin=origin+n*1000.0
	if not lit:
		Kit.face(b,a,u*w,Vector3.UP*h,n,Plan.GLASS)
		return
	b.window(a,a+u*w,a+u*w+Vector3.UP*h,a+Vector3.UP*h,
		{"color":Plan.LIT,"cols":1,"rows":2,"bar":0.018,"intensity":0.9,
		"bottom_boost":0.16,"top_dim":0.26,"mullion":0.14,"fog":1.0})


func lit_stone(p: Vector3,n: Vector3) -> Color:
	return Plan.DEEP if absf(n.y)>0.5 else Light.lit(Plan.stone_col(Plan.PIER,p,n),p,n,sources)


## Fade at each clipped patch edge; light never prints a rectangular panel on stone.
func _spill(b,origin: Vector3,u: Vector3,v: Vector3,n: Vector3,lights: Array) -> void:
	var nx := maxi(2,ceili(u.length()/1.2))
	var ny := maxi(2,ceili(v.length()/1.2))
	var grid: Array=[]
	for j in ny+1:
		var row: Array=[]
		for i in nx+1:
			var sx := float(i)/nx
			var sy := float(j)/ny
			var p := origin+u*sx+v*sy
			var warm := Paint.warm(lights,p,n)
			var amount := maxf(warm.r,maxf(warm.g,warm.b))
			var feather := smoothstep(0.0,0.12,sx)*smoothstep(0.0,0.12,1.0-sx)
			feather*=smoothstep(0.0,0.12,sy)*smoothstep(0.0,0.12,1.0-sy)
			var color := Color(0,0,0,0)
			if amount>0.0001:
				color=Color(warm.r/amount,warm.g/amount,warm.b/amount).linear_to_srgb()
				color.a=amount*feather
			row.append([p+n*0.045,color])
		grid.append(row)
	for j in ny:
		for i in nx:
			var p: Array=grid[j][i]
			var q: Array=grid[j][i+1]
			var r: Array=grid[j+1][i+1]
			var s: Array=grid[j+1][i]
			for triangle in [[p,q,r],[p,r,s]]:
				for vertex in triangle:
					b.glowbuf.add_vertex(vertex[0],n,vertex[1],Vector2.ZERO,Vector2.ZERO,Color(1,0,1,1))


func _service_pipes(b,g: Dictionary,index: int) -> void:
	var a: float=g.a0+3.0 if index%2==0 else g.a1-3.0
	# Two broad dark runs beside the service group, wholly within the carved court.
	for offset in [-0.75,0.75]:
		_face_box(b,g.face,a+offset-0.25,a+offset+0.25,g.y+0.1,g.y+13.4,g.depth-0.85,g.depth-0.35,Kit.pier)
	_face_box(b,g.face,a-1.0,a+1.0,g.y+12.6,g.y+13.1,g.depth-0.9,g.depth-0.35,Kit.edge)


func _gallery_boundary(b,g: Dictionary) -> void:
	var spans: Array=[Vector2(g.a0,g.a1)]
	if int(g.face)==0 and float(g.y)>-100.0:
		for stair in Plan.base_stairs():
			var floor_y: float=g.y
			var inner: float=stair.x1 if float(stair.x0)<0.0 else stair.x0
			var direction := -1.0 if inner<0.0 else 1.0
			if is_equal_approx(floor_y,float(stair.y)):
				# The bottom of the stair room is solid; include its full front edge.
				spans.append(Vector2(stair.x0,stair.x1))
			elif floor_y>float(stair.y) and floor_y<float(stair.y)+float(stair.rise)+16.0:
				# Above it, only the four-metre approach landing is a floor.
				spans=_subtract(spans,float(stair.x0),float(stair.x1))
				if is_equal_approx(floor_y,float(stair.y)+float(stair.rise)):
					spans.append(Vector2(minf(inner,inner+direction*4.0),maxf(inner,inner+direction*4.0)))
	spans=_merge(spans)
	for span: Vector2 in spans:
		var a := Plan.base_point(g.face,span.x,g.y,0.4)
		var c := Plan.base_point(g.face,span.y,g.y,0.4)
		_parapet(b,a,c,0.5,0.65,true)


## Two half-rise flights, with an unobstructed approach at each gallery and a
## deep turning landing. All three slabs sit INSIDE the carved solid envelope.
func _stair_hall(b,s: Dictionary) -> void:
	var inner: float=s.x1 if float(s.x0)<0.0 else s.x0
	var direction := -1.0 if inner<0.0 else 1.0
	var near_x := inner+direction*4.0
	var far_x := inner+direction*24.0
	var outer_x := inner+direction*28.0
	var y: float=s.y
	var half_rise: float=s.rise*0.5
	var upper_y: float=s.y+s.rise
	# Closed 0.6m slabs reconnect the upper gallery floor removed by the stair void.
	_slab(b,minf(inner,near_x),maxf(inner,near_x),y,s.z0,s.z1)
	_slab(b,minf(inner,near_x),maxf(inner,near_x),upper_y,s.z0,s.z1)
	_slab(b,minf(far_x,outer_x),maxf(far_x,outer_x),y+half_rise,BACK_Z-FLIGHT_W*0.5,FRONT_Z+FLIGHT_W*0.5)
	_flight(b,Vector3(near_x,y,FRONT_Z),Vector3(far_x,y+half_rise,FRONT_Z))
	_flight(b,Vector3(far_x,y+half_rise,BACK_Z),Vector3(near_x,upper_y,BACK_Z))
	var front_outer := FRONT_Z+FLIGHT_W*0.5-STAIR_WALL*0.5
	var back_outer := BACK_Z-FLIGHT_W*0.5+STAIR_WALL*0.5
	var front_inner := FRONT_Z-FLIGHT_W*0.5+STAIR_WALL*0.5
	var back_inner := BACK_Z+FLIGHT_W*0.5-STAIR_WALL*0.5
	# Far landing: front and rear exposed edges join the flight walls. The far
	# masonry wall already encloses its last side. Close only the well between flights.
	_parapet(b,Vector3(far_x,y+half_rise,front_outer),Vector3(outer_x,y+half_rise,front_outer),STAIR_WALL,STAIR_CAP)
	_parapet(b,Vector3(far_x,y+half_rise,back_outer),Vector3(outer_x,y+half_rise,back_outer),STAIR_WALL,STAIR_CAP)
	var turn_edge := far_x+direction*STAIR_WALL*0.5
	_parapet(b,Vector3(turn_edge,y+half_rise,back_inner),Vector3(turn_edge,y+half_rise,front_inner),STAIR_WALL,STAIR_CAP)
	# Upper landing's void edge stays open exactly at the return-flight arrival.
	var arrival_edge := near_x-direction*STAIR_WALL*0.5
	_parapet(b,Vector3(arrival_edge,upper_y,s.z0),Vector3(arrival_edge,upper_y,back_outer),STAIR_WALL,STAIR_CAP)
	_parapet(b,Vector3(arrival_edge,upper_y,back_inner),Vector3(arrival_edge,upper_y,75.6),STAIR_WALL,STAIR_CAP)


func _flight(b,a: Vector3,c: Vector3) -> void:
	# Forty-four 25cm risers over twenty metres; collision is one continuous ramp.
	# Both the underside and every tread are closed, with explicit outward normals.
	_slope_band(b,a-Vector3.UP*0.8,c-Vector3.UP*0.8,FLIGHT_W,0.8,Kit.pier,true)
	var steps := 44
	for i in steps:
		var p := a.lerp(c,float(i)/steps)
		var q := a.lerp(c,float(i+1)/steps)
		Kit.box(b,minf(p.x,q.x),maxf(p.x,q.x),p.y-0.02,q.y,a.z-FLIGHT_W*0.5,a.z+FLIGHT_W*0.5,Kit.pier)
	for side in [-1.0,1.0]:
		var z: float=a.z+side*(FLIGHT_W*0.5-STAIR_WALL*0.5)
		_parapet(b,Vector3(a.x,a.y,z),Vector3(c.x,c.y,z),STAIR_WALL,STAIR_CAP)


func _slab(b,x0: float,x1: float,y: float,z0: float,z1: float) -> void:
	Kit.box(b,x0,x1,y-0.6,y,z0,z1,Kit.pier)
	b.solid_box(Vector3((x0+x1)*0.5,y-0.3,(z0+z1)*0.5),Vector3(x1-x0,0.6,z1-z0))


## A thick stone wall with a broad coping; common vertices drive visible solids
## and collision. The slope is vertical shear, not a tilted box leaving open ends.
func _parapet(b,a: Vector3,c: Vector3,wall_w: float,cap_w: float,ornament := false) -> void:
	if a.distance_to(c)<0.01: return
	_slope_band(b,a,c,wall_w,1.13,Kit.pier,true)
	_slope_band(b,a+Vector3.UP*1.13,c+Vector3.UP*1.13,cap_w,0.22,Kit.edge,true)
	if not ornament: return
	var delta := c-a
	var tangent := Vector3(delta.x,0,delta.z).normalized()
	var n := tangent.cross(Vector3.UP)
	var count := maxi(1,roundi(delta.length()/9.0))
	for i in count:
		var at := a.lerp(c,(float(i)+0.5)/count)+n*(wall_w*0.5+0.03)+Vector3.UP*0.62
		_slope_band(b,at-tangent*0.45-Vector3.UP*0.36,at+tangent*0.45-Vector3.UP*0.36,0.08,0.72,Kit.edge,true)


func _slope_band(b,a: Vector3,c: Vector3,w: float,h: float,shade,collision: bool) -> void:
	var delta := c-a
	var tangent := Vector3(delta.x,0,delta.z).normalized()
	var side := tangent.cross(Vector3.UP)
	var q := PackedVector3Array([a-side*w*0.5,a+side*w*0.5,c+side*w*0.5,c-side*w*0.5])
	var up := Vector3.UP*h
	var top_n := side.cross(delta).normalized()
	if top_n.y<0.0: top_n=-top_n
	b.quad(q[0],q[1],q[1]+up,q[0]+up,shade,-tangent)
	b.quad(q[2],q[3],q[3]+up,q[2]+up,shade,tangent)
	b.quad(q[1],q[2],q[2]+up,q[1]+up,shade,side)
	b.quad(q[3],q[0],q[0]+up,q[3]+up,shade,-side)
	b.quad(q[0]+up,q[1]+up,q[2]+up,q[3]+up,Plan.DEEP,top_n)
	b.quad(q[3],q[2],q[1],q[0],Plan.DEEP,-top_n)
	if collision:
		var hull := q.duplicate()
		for p in q: hull.append(p+up)
		Kit.convex(b,hull)


func _face_box(b,face: int,a0: float,a1: float,y0: float,y1: float,inset0: float,inset1: float,shade) -> void:
	var p := Plan.base_point(face,a0,y0,inset0)
	var q := Plan.base_point(face,a1,y1,inset1)
	var low := p.min(q)
	var high := p.max(q)
	Kit.box(b,low.x,high.x,low.y,high.y,low.z,high.z,shade,2.0)
	b.solid_box((low+high)*0.5,high-low)


func _subtract(spans: Array,cut0: float,cut1: float) -> Array:
	var out: Array=[]
	for span: Vector2 in spans:
		if cut1<=span.x or cut0>=span.y:
			out.append(span)
		else:
			if cut0>span.x: out.append(Vector2(span.x,cut0))
			if cut1<span.y: out.append(Vector2(cut1,span.y))
	return out


func _merge(spans: Array) -> Array:
	spans.sort_custom(func(a: Vector2,c: Vector2) -> bool: return a.x<c.x)
	var out: Array=[]
	for span: Vector2 in spans:
		if out.is_empty() or span.x>(out[-1] as Vector2).y+0.001:
			out.append(span)
		else:
			var prev: Vector2=out[-1]
			out[-1]=Vector2(prev.x,maxf(prev.y,span.y))
	return out
