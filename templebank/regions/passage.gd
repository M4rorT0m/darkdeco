extends RefCounted
## A shopping arcade carved THROUGH the L2 tier. The foundation owns the floor,
## rear wall and ceiling; this region adds four closed front piers and three shops.
## The east-west route at z19..23 and both side exits remain completely open.
## Two warm panes, one dark shop, plain unlit names; no projecting decks or props.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")
const Letters = preload("res://press/letters.gd")
var sources: Array = []


func build(b) -> void:
	b.fog = 1.0
	var floor_y := Plan.street_y()
	var back := Plan.PASSAGE_BACK
	sources = []
	for i in [0,2]:
		var x: float = Plan.SHOP_X[i]-1.6
		sources.append(Light.area(Vector3(x,floor_y+3.6,back+0.46),Vector3.BACK,
			Vector3(2.7,0,0),Vector3(0,2.8,0),0.72,8.0))
	for x in Plan.PASSAGE_PIERS:
		_pier(b,x,floor_y)
	var names := ["CAFE","CHANGE","PRESSE"]
	for i in Plan.SHOP_X.size():
		_shop(b,Plan.SHOP_X[i],floor_y,names[i],i!=1)


func _pier(b,x: float,y: float) -> void:
	var front := Plan.PASSAGE_FRONT
	var top := y+Plan.PASSAGE_H
	_box(b,x-1.5,x+1.5,y,top,front-3.0,front,Callable(self,"pier_col"))
	# One broad capital below the tier's soffit and a restrained vertical flute.
	_box(b,x-1.7,x+1.7,top-1.2,top,front-3.0,front,Callable(self,"pier_col"))
	Kit.box(b,x-0.24,x+0.24,y+1.0,top-1.8,front,front+0.06,Kit.edge,3.0)


func _shop(b,x: float,y: float,title: String,lit: bool) -> void:
	var back := Plan.PASSAGE_BACK
	# All shop dressing stays against the carved rear wall, well behind the route.
	_box(b,x-7,x+7,y,y+11.7,back+0.02,back+0.35,Plan.DEEP)
	for side in [-1.0,1.0]:
		var edge: float=x+side*6.5
		_box(b,edge-0.35,edge+0.35,y,y+11.7,back+0.35,back+0.85,Callable(self,"pier_col"))
	_box(b,x-6.85,x+6.85,y+8.8,y+11.7,back+0.35,back+0.65,Callable(self,"pier_col"))
	# A display pane and a separate human-scale door; the centre shop is closed/dark.
	var pane_x := x-1.6
	for edge in [pane_x-3.05,pane_x+3.05]:
		_box(b,edge-0.25,edge+0.25,y+0.5,y+7.0,back+0.35,back+0.75,Callable(self,"pier_col"))
	_box(b,pane_x-3.3,pane_x+3.3,y+0.35,y+0.8,back+0.35,back+0.8,Callable(self,"pier_col"))
	_box(b,pane_x-3.3,pane_x+3.3,y+6.4,y+7.0,back+0.35,back+0.75,Callable(self,"pier_col"))
	var pane := Vector3(pane_x,y+0.8,back+0.43)
	b.view_origin = pane+Vector3.BACK*1000.0
	if lit:
		var bl := pane-Vector3.RIGHT*2.7
		b.window(bl,bl+Vector3.RIGHT*5.4,bl+Vector3.RIGHT*5.4+Vector3.UP*5.6,bl+Vector3.UP*5.6,
			{"color":Plan.LIT,"cols":1,"rows":2,"bar":0.018,"intensity":1.0,
			"bottom_boost":0.2,"top_dim":0.22,"mullion":0.15,"fog":1.0})
	else:
		Kit.window(b,pane,Vector3.BACK,5.4,5.6,false)
	var door_x := x+4.35
	for edge in [door_x-1.25,door_x+1.25]:
		_box(b,edge-0.2,edge+0.2,y,y+5.9,back+0.35,back+0.8,Callable(self,"pier_col"))
	_box(b,door_x-1.45,door_x+1.45,y+5.5,y+5.9,back+0.35,back+0.8,Callable(self,"pier_col"))
	Kit.window(b,Vector3(door_x,y+0.05,back+0.44),Vector3.BACK,2.1,5.4,false)
	Letters.emit(b,title,Vector3(x,y+9.35,back+0.7),Vector3.BACK,1.55,
		Plan.EDGE.lerp(Plan.PIER,0.28),{"depth":0.06,"side":Plan.DEEP,"track":0.19})
	if lit:
		var source := Paint.segment(Vector3(pane_x,y+1.0,back+0.95),
			Vector3(pane_x,y+5.8,back+0.95),9.0,0.65,Plan.LIT)
		# Warm spill is clipped to the rear wall and covered floor of this shop bay.
		Kit.spill(b,Vector3(x-7,y,back+0.9),Vector3(14,0,0),Vector3(0,0,7.0),Vector3.UP,[source])
		Kit.spill(b,Vector3(x-6.85,y+0.05,back+0.36),Vector3(13.7,0,0),Vector3.UP*8.6,Vector3.BACK,[source])


func pier_col(p: Vector3,n: Vector3) -> Color:
	return Light.lit(Plan.stone_col(Plan.PIER,p,n),p,n,sources)


func _box(b,x0: float,x1: float,y0: float,y1: float,z0: float,z1: float,shade) -> void:
	Kit.box(b,x0,x1,y0,y1,z0,z1,shade,2.0)
	b.solid_box(Vector3((x0+x1)*0.5,(y0+y1)*0.5,(z0+z1)*0.5),Vector3(x1-x0,y1-y0,z1-z0))
