extends RefCounted
## A six-column Roman portico at each end, a closed central cella and one broad
## triangular pediment. No tiny capitals, roof tiles or realistic stone ornament.
const Plan = preload("res://bank/plan.gd")
const Kit = preload("res://bank/kit.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")
const Letters = preload("res://press/letters.gd")
var sources: Array = []

func build(b) -> void:
	b.fog = 1.0
	var floor_y := Plan.temple_floor()
	var cap := Plan.entablature_y()
	var roof := Plan.roof_y()
	for side in [-1.0,1.0]:
		for x in [-21.0,-7.0,7.0,21.0]:
			sources.append(Light.area(Vector3(x,floor_y+13,side*12.15),Vector3(0,0,side),Vector3(2.2,0,0),Vector3(0,12,0),0.7,10))
	Kit.rounded(b,43,33,8,Plan.top_y0(),floor_y,Kit.pier)
	b.solid_box(Vector3(0,floor_y-1.5,0),Vector3(86,3,66))
	Kit.box(b,-29,29,floor_y,cap,-12,12,Callable(self,"lit_stone"),3)
	for side in [-1.0,1.0]:
		for x in Plan.COLUMN_X:
			Kit.box(b,x-3.1,x+3.1,floor_y,floor_y+1.6,side*24-3.1,side*24+3.1,Callable(self,"lit_stone"),2)
			Kit.column(b,x,side*24,floor_y+1.6,cap-2.0,2.3,Callable(self,"lit_stone"))
			Kit.box(b,x-3.0,x+3.0,cap-2,cap,side*24-3,side*24+3,Callable(self,"lit_stone"),2)
		for x in [-21.0,-7.0,7.0,21.0]:
			Kit.window(b,Vector3(x,floor_y+2,side*12.08),Vector3(0,0,side),4.4,25,true,4)
			var src := Paint.segment(Vector3(x,floor_y+2,side*13),Vector3(x,floor_y+18,side*13),18,0.7,Plan.LIT)
			Kit.spill(b,Vector3(x-6,floor_y,side*12),Vector3(12,0,0),Vector3(0,0,side*18),Vector3.UP,[src])
		Letters.emit(b,"AUREL",Vector3(0,cap+1.4,side*28.12),Vector3(0,0,side),6.2,Plan.LIT_HOT,{"depth":0.18,"side":Plan.DEEP,"track":0.28})
		# The letters cast a restrained wash onto their stone frieze.
		var sign_src := Paint.segment(Vector3(-16,cap+4,side*28.5),Vector3(16,cap+4,side*28.5),8,0.38,Plan.LIT)
		Kit.spill(b,Vector3(-32,cap,side*28.02),Vector3(64,0,0),Vector3(0,9,0),Vector3(0,0,side),[sign_src])
		_balance(b,side,roof)
	Kit.box(b,-40,40,cap,roof,-28,28,Kit.pier)
	# A single closed triangular prism. All upward-sloping roof faces are DEEP.
	b.prism_z(PackedVector2Array([Vector2(-41,roof),Vector2(41,roof),Vector2(0,Plan.ridge_y())]),-29,29,Kit.stone)
	# Quiet stone cornice following the pediment; it is not a glowing roof outline.
	for side in [-1.0,1.0]:
		b.beam(Vector3(-41,roof,side*29.1),Vector3(0,Plan.ridge_y(),side*29.1),0.65,0.65,Kit.edge)
		b.beam(Vector3(0,Plan.ridge_y(),side*29.1),Vector3(41,roof,side*29.1),0.65,0.65,Kit.edge)
	# Perimeter of the rooftop terrace, safely closed on all sides; core access is via doors.
	var loop := PackedVector3Array()
	for p in Kit.outline(42.4,32.4,7.4):
		loop.append(Vector3(p.x,floor_y,p.y))
	loop.append(loop[0])
	Kit.rail(b,loop)

func lit_stone(p: Vector3,n: Vector3) -> Color:
	return Light.lit(Plan.stone_col(Plan.PIER,p,n),p,n,sources)

func _balance(b,side: float,y: float) -> void:
	# Scales of trust: one graphic emblem mounted on the stone tympanum.
	var z := side*29.3
	var col := Plan.LIT
	b.beam(Vector3(0,y+3,z),Vector3(0,y+11,z),0.55,0.55,col)
	b.beam(Vector3(-8,y+8,z),Vector3(8,y+8,z),0.5,0.5,col)
	b.beam(Vector3(-3,y+3,z),Vector3(3,y+3,z),0.5,0.5,col)
	for x in [-7.0,7.0]:
		b.beam(Vector3(x,y+8,z),Vector3(x-2,y+4.8,z),0.25,0.25,col)
		b.beam(Vector3(x,y+8,z),Vector3(x+2,y+4.8,z),0.25,0.25,col)
		b.beam(Vector3(x-2,y+4.8,z),Vector3(x+2,y+4.8,z),0.5,0.5,col)
	var src := Paint.point(Vector3(0,y+7,side*30),13,0.5,Plan.LIT)
	# The triangular spill cannot extend past the pediment silhouette.
	var pts := PackedVector3Array([Vector3(-24,y+1,z-side*0.15),Vector3(24,y+1,z-side*0.15),Vector3(0,y+12,z-side*0.15)])
	b.overlay_poly(pts,[Color(0.7,0.4,0.16,0),Color(0.7,0.4,0.16,0),Color(0.7,0.4,0.16,0.08)],1,1)
	Kit.spill(b,Vector3(-10,y+2,side*29.08),Vector3(20,0,0),Vector3(0,8,0),Vector3(0,0,side),[src])
