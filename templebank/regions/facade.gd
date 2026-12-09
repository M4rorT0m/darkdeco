extends RefCounted
## Deco dress follows each battered wall plane. Broad stepped reliefs, a monumental
## portal and sparse glass keep the temple silhouette calm; no projecting decks.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")
const Paint = preload("res://tower/paint.gd")
const Letters = preload("res://press/letters.gd")
var portal_sources: Array = []


func build(b) -> void:
	b.fog = 1.0
	var tiers := Plan.tiers()
	for i in [3,4]:
		# The shaft has uninterrupted ribs and no intermediate horizontal courses.
		var t: Array = Plan.base_tier() if i==3 else tiers[i]
		for f in 4:
			var half: float = t[4] if f%2==0 else t[5]
			var low: float = t[0]+5.0
			if i==4:
				low = Plan.street_y()+19.0
			# Broad ribs converge with the inclined pyramid edges in both axes.
			for sign_side in [-1.0,1.0]:
				_panel(b,t,f,_span(t,f,low)*0.82*sign_side,3.8,low,t[1]-3.0,0.65,Kit.pier,_span(t,f,t[1]-3.0)*0.82*sign_side)
				_panel(b,t,f,(_span(t,f,low+3.0)*0.82-1.3)*sign_side,0.32,low+3.0,t[1]-4.0,0.71,Kit.edge,(_span(t,f,t[1]-4.0)*0.82-1.3)*sign_side)
			# A single shallow brow finishes each tier; the roof remains dark.
			_panel(b,t,f,0,half*2.0-8.0,t[1]-2.0,t[1]-0.8,0.24,Kit.pier)
			if i==3:
				for k in [-1.0,1.0]:
					_window(b,t,f,k*half*0.31,Plan.service_y()+31.0,1.8,23.0,f==3 and k<0)
					_window(b,t,f,k*half*0.31,lerpf(Plan.ground_y(),Plan.service_y(),0.60),1.6,42.0,f==1 and k>0)
			else:
				for k in [-1.0,1.0]:
					_window(b,t,f,k*half*0.40,t[0]+25.0,1.65,24.0,f==0 and k>0)
			if i>=3:
				_step_mark(b,t,f,0,t[1]-23.0,5.0,11.0)
	_sanctuary(b,tiers[5])
	for i in [6]:
		var t: Array = tiers[i]
		for f in 4:
			var half: float = t[4] if f%2==0 else t[5]
			for sign_side in [-1.0,1.0]:
				_panel(b,t,f,sign_side*half*0.62,1.5,t[0],t[1]-0.7,0.35,Kit.pier)
			if i==6:
				_window(b,t,f,0,t[0]+3.0,2.1,14.0,f==0)
			else:
				_panel(b,t,f,0,1.2,t[0]+1.0,t[1]-1.0,0.04,Plan.GLASS)
	_service(b)


func _sanctuary(b,t: Array) -> void:
	var y := Plan.garden_y()
	var face_n := _normal(t,0)
	portal_sources = []
	for side in [-1.0,1.0]:
		var low := _at(t,0,side*3.5,y+1.0)+face_n*1.6
		portal_sources.append(Paint.segment(low,low+_up(t,0)*23.0,11.0,0.48,Plan.LIT))
	for f in 4:
		var half: float = t[4] if f%2==0 else t[5]
		for sign_side in [-1.0,1.0]:
			_panel(b,t,f,sign_side*(_span(t,f,y)-5.0),2.6,y,y+57.0,0.55,Kit.pier,sign_side*(_span(t,f,y+57.0)-4.0))
			_panel(b,t,f,sign_side*(_span(t,f,y+2.0)-6.0),0.28,y+2.0,y+54.0,0.61,Kit.edge,sign_side*(_span(t,f,y+54.0)-5.0))
		if f!=0:
			for k in [-1.0,1.0]:
				_window(b,t,f,k*half*0.43,y+9.0,2.0,31.0,f==1 and k<0)
			_step_mark(b,t,f,0,y+37.0,4.0,13.0)
	# Nested, stepped portal: the dark centre reads as a deep opening in the mass.
	_panel(b,t,0,0,22.0,y+0.02,y+30.0,0.08,Callable(self,"_portal_dark"))
	_panel(b,t,0,0,15.0,y+30.0,y+35.0,0.08,Callable(self,"_portal_dark"))
	for side in [-1.0,1.0]:
		_panel(b,t,0,side*11.7,2.2,y,y+31.0,1.0,Callable(self,"_portal_stone"))
		_panel(b,t,0,side*8.15,2.2,y+30.0,y+36.2,1.0,Callable(self,"_portal_stone"))
		_panel(b,t,0,side*9.15,0.36,y+1.0,y+29.0,0.8,Kit.edge)
	_panel(b,t,0,0,18.5,y+35.0,y+37.2,1.0,Callable(self,"_portal_stone"))
	for side in [-1.0,1.0]:
		_panel(b,t,0,side*10.0,5.6,y+29.2,y+31.4,1.0,Callable(self,"_portal_stone"))
	_window(b,t,0,0,y+1.0,7.0,24.0,true,0.15)
	# A human-scale pair of doors under the tall glazed bank hall.
	_panel(b,t,0,0,0.26,y+1.0,y+7.0,0.28,Plan.DEEP)
	_panel(b,t,0,0,7.0,y+7.0,y+7.28,0.28,Plan.DEEP)
	var n := _normal(t,0)
	var up := _up(t,0)
	var anchor := _at(t,0,0,y+43.5)+n*0.12
	Letters.emit(b,"AUREL BANK",anchor,n,5.4,Plan.LIT_HOT,
		{"up":up.normalized(),"depth":0.12,"side":Plan.PIER,"track":0.12,"stroke":0.105})
	var glow := Paint.segment(anchor-Vector3.RIGHT*17.0+n*0.4,anchor+Vector3.RIGHT*17.0+n*0.4,7.0,0.24,Plan.LIT)
	Kit.spill(b,_at(t,0,-21.0,y+39.0),Vector3.RIGHT*42.0,up*16.0,n,[glow])
	# Entry light belongs on the solid roof in front of the portal, never beyond its edge.
	var floor_src := Paint.segment(Vector3(0,y+1,34.8),Vector3(0,y+5,34.8),8.0,0.58,Plan.LIT)
	Kit.spill(b,Vector3(-8,y+0.01,34.5),Vector3.RIGHT*16.0,Vector3.BACK*9.0,Vector3.UP,[floor_src])


func _portal_dark(p: Vector3,n: Vector3) -> Color:
	return Paint.shade(Plan.DEEP,1.0,portal_sources,p,n)
func _portal_stone(p: Vector3,n: Vector3) -> Color:
	return Paint.shade(Plan.stone_col(Plan.PIER,p,n),1.0,portal_sources,p,n)


func _service(b) -> void:
	var y := Plan.service_y()
	var back := Plan.SERVICE_BACK
	# Freight loading is a recess inside the lowest occupied tier, with its floor
	# carried by the previous solid step. Keep the centre of the court clear.
	Kit.box(b,-7.2,7.2,y,y+10.5,back+0.03,back+0.3,Plan.DEEP)
	for x in [-7.0,7.0]:
		Kit.box(b,x-0.7,x+0.7,y,y+10.7,back+0.3,back+0.9,Kit.pier)
		b.solid_box(Vector3(x,y+5.35,back+0.6),Vector3(1.4,10.7,0.6))
	Kit.box(b,-7.7,7.7,y+9.5,y+10.7,back+0.3,back+0.9,Kit.pier)
	Kit.window(b,Vector3(-4,y+1.0,back+0.35),Vector3.BACK,1.4,5.7,true,2,2.0)
	for x in [-1.5,1.5,4.5]:
		Kit.box(b,x-1.3,x+1.3,y+0.1,y+8.8,back+0.31,back+0.36,Plan.GLASS)
	# One small crate stack against each flank, simple closed silhouettes.
	for x in [-9.0,9.0]:
		Kit.box(b,x-0.8,x+0.8,y,y+1.5,back+2.0,back+4.2,Kit.pier)
		b.solid_box(Vector3(x,y+0.75,back+3.1),Vector3(1.6,1.5,2.2))
	# The two utility runs end under the ceiling and connect to a wall-mounted box.
	for x in [-9.4,-8.7]:
		Kit.beam(b,Vector3(x,y+0.2,back+0.6),Vector3(x,y+9.4,back+0.6),0.16,0.16,Kit.edge)
	Kit.box(b,-10.0,-8.1,y+7.0,y+9.3,back+0.1,back+0.8,Kit.pier)


## The four actual wall planes: all detail follows the batter rather than floating
## in front of it. Explicit extrusion normals close every raised stone panel.
func _cardinal(face: int) -> Vector3:
	return [Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT][face]
func _slope(t: Array,face: int) -> float:
	var ix := 3 if face%2==0 else 2
	return float(t[ix+2]-t[ix])/float(t[1]-t[0])
func _up(t: Array,face: int) -> Vector3:
	return Vector3.UP+_cardinal(face)*_slope(t,face)
func _normal(t: Array,face: int) -> Vector3:
	return (_cardinal(face)-Vector3.UP*_slope(t,face)).normalized()
func _at(t: Array,face: int,along: float,y: float) -> Vector3:
	# South/north depth is z; east/west depth is x.
	var ix := 3 if face%2==0 else 2
	var half := lerpf(t[ix],t[ix+2],(y-float(t[0]))/float(t[1]-t[0]))
	var n := _cardinal(face)
	return n*half+Vector3(n.z,0,-n.x)*along+Vector3.UP*y


func _span(t: Array,face: int,y: float) -> float:
	var ix := 2 if face%2==0 else 3
	return lerpf(t[ix],t[ix+2],(y-float(t[0]))/float(t[1]-t[0]))


func _panel(b,t: Array,face: int,along: float,w: float,y0: float,y1: float,depth: float,shade,along_top := INF) -> void:
	var n := _normal(t,face)
	var c := _cardinal(face)
	var u := Vector3(c.z,0,-c.x)
	var upper_along := along if is_inf(along_top) else along_top
	var a := _at(t,face,along-w*0.5,y0)-n*0.03
	var d := _at(t,face,upper_along-w*0.5,y1)-n*0.03
	var q := [a,a+u*w,d+u*w,d]
	var e := n*(depth+0.03)
	var count := maxi(1,ceili((y1-y0)/8.0))
	for j in count:
		var low: Vector3=q[0].lerp(q[3],float(j)/count)+e
		var high: Vector3=q[0].lerp(q[3],float(j+1)/count)+e
		b.quad(low,low+u*w,high+u*w,high,shade,n)
	b.quad(q[0],q[1],q[2],q[3],shade,-n)
	for j in 4:
		var k := (j+1)%4
		var side_n: Vector3=(q[k]-q[j]).cross(n).normalized()
		b.quad(q[j],q[k],q[k]+e,q[j]+e,Plan.DEEP if absf(side_n.y)>0.5 else shade,side_n)
	# Any relief meeting an occupied terrace must block exactly where its visible
	# stone projects: notably portal jambs and the upper sanctuary's corner ribs.
	if absf(y0-Plan.garden_y())<0.05 or absf(y0-Plan.street_y())<0.05:
		var hull := PackedVector3Array()
		for p in q:
			hull.append(p)
			hull.append(p+e)
		Kit.convex(b,hull)


func _window(b,t: Array,face: int,along: float,y: float,w: float,h: float,lit: bool,offset := 0.06) -> void:
	var n := _normal(t,face)
	var c := _cardinal(face)
	var u := Vector3(c.z,0,-c.x)
	var up := _up(t,face)
	var o := _at(t,face,along-w*0.5,y)+n*offset
	b.view_origin=o+n*1000.0
	if lit:
		b.window(o,o+u*w,o+u*w+up*h,o+up*h,
			{"color":Plan.LIT,"cols":1,"rows":3,"bar":0.018,"intensity":1.0,
			"bottom_boost":0.20,"top_dim":0.24,"mullion":0.16,"fog":1.0})
		var centre := _at(t,face,along,y)+n*(offset+0.45)
		var src := Paint.segment(centre+up*0.4,centre+up*(h-0.4),5.0,0.5,Plan.LIT)
		Kit.spill(b,_at(t,face,along-w*0.5-4.5,y-3.5)+n*(offset+0.01),u*(w+9.0),up*(h+7.0),n,[src])
	else:
		Kit.face(b,o,u*w,up*h,n,Plan.GLASS)


func _step_mark(b,t: Array,face: int,along: float,y: float,w: float,h: float) -> void:
	# A single stair-step emblem is shared by the roof-comb and the lower banks.
	for side in [-1.0,1.0]:
		_panel(b,t,face,along+side*w*0.5,0.65,y,y+h*0.5,0.20,Kit.pier)
		_panel(b,t,face,along+side*w*0.25,0.65,y+h*0.5,y+h,0.20,Kit.pier)
		_panel(b,t,face,along+side*w*0.375,w*0.25+0.6,y+h*0.5-0.4,y+h*0.5+0.4,0.20,Kit.pier)
	_panel(b,t,face,along,w*0.5+0.65,y+h-0.4,y+h+0.4,0.20,Kit.pier)
