extends RefCounted
## FORM: one closed cella, eight faceted front columns and three side piers per flank.
## LIGHT: one central glazed entrance; two short side slits. All other bays dark.
## KEEP-OUT: roof owns cap_y and above; forecourt owns lamps and boundary rails.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")
var sources: Array = []

func build(b) -> void:
	b.fog=1.0
	var y := Plan.entry_y()
	var cap := Plan.cap_y()
	sources=[Light.area(Vector3(0,y+13,12.5),Vector3.BACK,Vector3(4,0,0),Vector3(0,12,0),0.9,14)]
	Kit.box(b,-48,48,y,cap,-32,12,Callable(self,"stone"),3)
	b.solid_box(Vector3(0,(y+cap)*0.5,-10),Vector3(96,cap-y,44))
	# Monumental nested reveals keep the door legible behind the open central bay.
	for f in [[15.0,35.5,16.0],[12.6,32.8,18.0],[10.2,30.0,20.0]]:
		var h: float=f[0]
		var top: float=y+f[1]
		var z: float=f[2]
		Kit.box(b,-h,-h+1.5,y,top,12,z,Callable(self,"pier"),2)
		Kit.box(b,h-1.5,h,y,top,12,z,Callable(self,"pier"),2)
		Kit.box(b,-h,h,top-1.5,top,12,z,Callable(self,"pier"),2)
		for sx in [-1.0,1.0]:
			b.solid_box(Vector3(sx*(h-0.75),(y+top)*0.5,(12+z)*0.5),Vector3(1.5,top-y,z-12))
		b.solid_box(Vector3(0,top-0.75,(12+z)*0.5),Vector3(h*2,1.5,z-12))
	Kit.box(b,-8.6,8.6,y,y+28.5,12,12.3,Plan.DEEP)
	Kit.window(b,Vector3(0,y+0.2,12.36),Vector3.BACK,8.0,25.5,true,5,3.0)
	# Bronze-dark central door stile and transom: the glass stays clean.
	Kit.box(b,-0.16,0.16,y,y+25.7,12.38,12.65,Plan.DEEP)
	Kit.box(b,-4,4,y+4.4,y+4.65,12.38,12.65,Plan.DEEP)
	var source := Paint.segment(Vector3(0,y+1,13),Vector3(0,y+20,13),16,0.68,Plan.LIT)
	Kit.spill(b,Vector3(-19,y,12.5),Vector3(38,0,0),Vector3(0,0,29),Vector3.UP,[source])
	# Eight single monumental columns; broad facets stand in for classical fluting.
	for x in Plan.COLUMN_X:
		_column(b,x,Plan.COLUMN_Z,y,cap)
	for side in [-1.0,1.0]:
		for z in [-26.0,-9.0,8.0]:
			_column(b,side*52,z,y,cap)
		# Side slits sit in the dark bays between the piers, with only one low lit run.
		for z in [-18.0,0.0]:
			Kit.window(b,Vector3(side*48.06,y+7,z),Vector3(side,0,0),2.5,25,false)
		Kit.window(b,Vector3(side*48.10,y+8,-18),Vector3(side,0,0),2.5,8,true,2,2.5)
		# Quiet front wing panels: sunken stone and an unlit geometric fan relief.
		var xc: float=side*33.0
		Kit.box(b,xc-10,xc+10,y+6,y+32,12.02,12.12,Plan.DEEP)
		for dx in [-6.0,-3.0,0.0,3.0,6.0]:
			var h: float=15.0-absf(dx)*0.8
			Kit.box(b,xc+dx-0.45,xc+dx+0.45,y+11,y+11+h,12.13,12.5,Kit.edge)
	# Rear facade: three large quiet pilasters and two dark clerestories.
	for x in [-40.0,0.0,40.0]:
		Kit.box(b,x-2.3,x+2.3,y,cap,-34,-32,Kit.pier)
	for x in [-20.0,20.0]:
		Kit.window(b,Vector3(x,y+15,-32.08),Vector3.FORWARD,3.5,17,false)

func _column(b,x: float,z: float,y: float,cap: float) -> void:
	Kit.box(b,x-4.1,x+4.1,y,y+1.8,z-4.1,z+4.1,Callable(self,"pier"),2)
	Kit.box(b,x-3.6,x+3.6,y+1.8,y+3,z-3.6,z+3.6,Callable(self,"pier"),2)
	Kit.column(b,x,z,y+3,cap-2.5,3.1,Callable(self,"pier"))
	# Four broad shallow flute inlays, closed solids; no realistic tiny flutes.
	for s in [-1.0,1.0]:
		Kit.box(b,x-0.44,x+0.44,y+4.2,cap-4,z+s*3.06-0.04,z+s*3.06+0.04,Kit.stone,4)
		Kit.box(b,x+s*3.06-0.04,x+s*3.06+0.04,y+4.2,cap-4,z-0.44,z+0.44,Kit.stone,4)
	Kit.box(b,x-3.7,x+3.7,cap-2.5,cap-1,z-3.7,z+3.7,Callable(self,"pier"),2)
	Kit.box(b,x-4.2,x+4.2,cap-1,cap,z-4.2,z+4.2,Callable(self,"pier"),2)
	b.solid_box(Vector3(x,y+0.9,z),Vector3(8.2,1.8,8.2))
	b.solid_box(Vector3(x,y+2.4,z),Vector3(7.2,1.2,7.2))
	var column_body := StaticBody3D.new()
	var column_shape := CylinderShape3D.new()
	column_shape.radius=3.1
	column_shape.height=cap-y-5.5
	var column_collision := CollisionShape3D.new()
	column_collision.shape=column_shape
	column_body.position=Vector3(x,(y+3+cap-2.5)*0.5,z)
	column_body.add_child(column_collision)
	b.root.add_child(column_body)
	b.solid_box(Vector3(x,cap-1.75,z),Vector3(7.4,1.5,7.4))
	b.solid_box(Vector3(x,cap-0.5,z),Vector3(8.4,1,8.4))

func stone(p: Vector3,n: Vector3) -> Color:
	return Light.lit(Plan.stone_col(Plan.wall_base(n),p,n),p,n,sources)
func pier(p: Vector3,n: Vector3) -> Color:
	return Light.lit(Plan.stone_col(Plan.PIER,p,n),p,n,sources)
