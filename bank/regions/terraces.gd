extends RefCounted
## Public forecourt on L3, sheltered air dock on L4. Rail paths are the exposed
## boundaries themselves; the dock gate interrupts both visible rail and collider.
const Plan = preload("res://bank/plan.gd")
const Kit = preload("res://bank/kit.gd")
const Paint = preload("res://tower/paint.gd")
const Letters = preload("res://press/letters.gd")
func build(b) -> void:
	b.fog = 1.0
	_entry(b)
	_dock(b)
	_setback_rails(b)

func _entry(b) -> void:
	var y := Plan.entry_y()
	var z := Plan.DEPTH_B
	Kit.box(b,-48,48,y-2.1,y,z,Plan.PUBLIC_OUT,Kit.pier)
	b.solid_box(Vector3(0,y-1.05,(z+Plan.PUBLIC_OUT)*0.5),Vector3(96,2.1,Plan.PUBLIC_OUT-z))
	# A recessed-looking doorway under a monumental pair of pylons.
	Kit.box(b,-14,14,y,y+34,z,z+0.12,Plan.DEEP)
	for x in [-15.5,15.5]:
		Kit.box(b,x-2.2,x+2.2,y,y+37,z-0.3,z+3.5,Kit.pier,3)
		Kit.box(b,x-0.22,x+0.22,y+3,y+34,z+3.5,z+3.65,Kit.edge)
	Kit.box(b,-18,18,y+34,y+39,z-0.3,z+4,Kit.pier)
	for x in [-5.0,5.0]:
		Kit.window(b,Vector3(x,y+0.3,z+0.18),Vector3.BACK,6.6,25,true,4)
	Kit.box(b,-17,17,y+8.8,y+10,z+0.1,z+9,Kit.pier)
	Letters.emit(b,"RESERVE",Vector3(0,y+40,z+0.2),Vector3.BACK,6.2,Plan.LIT_HOT,{"depth":0.2,"side":Plan.DEEP})
	var lights := [Paint.segment(Vector3(-6,y+5,z+1),Vector3(6,y+5,z+1),22,0.9,Plan.LIT)]
	Kit.spill(b,Vector3(-21,y,z+0.2),Vector3(42,0,0),Vector3(0,0,15.5),Vector3.UP,lights)
	Kit.spill(b,Vector3(-22,y,z+0.22),Vector3(44,0,0),Vector3(0,34,0),Vector3.BACK,lights)
	var sign_src := Paint.segment(Vector3(-22,y+43,z+0.7),Vector3(22,y+43,z+0.7),8,0.35,Plan.LIT)
	Kit.spill(b,Vector3(-32,y+37,z+0.12),Vector3(64,0,0),Vector3(0,13,0),Vector3.BACK,[sign_src])
	# Bench silhouettes, two seats; they do not interrupt the route from the doors.
	for x in [-29.0,29.0]:
		Kit.box(b,x-3.5,x+3.5,y+0.45,y+0.7,47,48,Kit.pier)
		Kit.box(b,x-3.5,x+3.5,y+0.7,y+1.2,47,47.25,Kit.pier)
		for sx in [-2.7,2.7]:
			Kit.box(b,x+sx-0.15,x+sx+0.15,y,y+0.45,47.1,47.9,Plan.DEEP)

func _dock(b) -> void:
	var y := Plan.dock_y()
	var x := Plan.HALF_C
	Kit.box(b,x,Plan.DOCK_OUT,y-2,y,Plan.DOCK_Z0,Plan.DOCK_Z1,Kit.pier)
	b.solid_box(Vector3((x+Plan.DOCK_OUT)*0.5,y-1,-1),Vector3(Plan.DOCK_OUT-x,2,28))
	Kit.box(b,x,x+0.12,y,y+15,-10,8,Plan.DEEP)
	Kit.window(b,Vector3(x+0.2,y+0.3,-1),Vector3.RIGHT,7,10,true,3)
	Kit.box(b,x-0.2,Plan.DOCK_OUT,y+14,y+16,-13,11,Kit.pier)
	for z in [-12.5,10.5]:
		Kit.box(b,60.5,61.5,y,y+14,z-0.5,z+0.5,Kit.pier)
	Letters.emit(b,"VAULT",Vector3(x+0.3,y+19,-1),Vector3.RIGHT,3.8,Plan.LIT,{"depth":0.15,"side":Plan.DEEP})
	var lights := [Paint.segment(Vector3(x+1,y+3,-5),Vector3(x+1,y+3,3),20,1,Plan.LIT)]
	Kit.spill(b,Vector3(x+0.2,y,Plan.DOCK_Z0),Vector3(20,0,0),Vector3(0,0,28),Vector3.UP,lights)
	Kit.spill(b,Vector3(x+0.22,y,-15),Vector3(0,0,28),Vector3(0,14,0),Vector3.RIGHT,lights)
	var sign_src := Paint.segment(Vector3(x+0.7,y+20,-8),Vector3(x+0.7,y+20,6),7,0.3,Plan.LIT)
	Kit.spill(b,Vector3(x+0.1,y+16,-14),Vector3(0,0,26),Vector3(0,10,0),Vector3.RIGHT,[sign_src])
	# Edge lamps flank an 8 m aircraft transfer gate. No blocking collider at the gate.
	for z in [-6.0,4.0]:
		Kit.box(b,62.4,63.2,y,y+0.9,z-0.4,z+0.4,Kit.pier)
		Kit.box(b,62.5,63.1,y+0.9,y+1.1,z-0.3,z+0.3,Plan.LIT_HOT)
		var lamp := Paint.point(Vector3(62.8,y+1.2,z),4,0.6,Plan.LIT)
		Kit.spill(b,Vector3(60,y,z-2),Vector3(4,0,0),Vector3(0,0,4),Vector3.UP,[lamp])

func _setback_rails(b) -> void:
	# Union the real lower-tier outline and the platform before tracing the rail.
	# This joins every curved corner and avoids a second rail across the platform.
	var public_rect := PackedVector2Array([Vector2(-48,40),Vector2(48,40),Vector2(48,55.4),Vector2(-48,55.4)])
	var public_union := Geometry2D.merge_polygons(Kit.outline(55.4,47.4,10.4),public_rect)
	for outline: PackedVector2Array in public_union:
		var path := PackedVector3Array()
		for p in outline:
			path.append(Vector3(p.x,Plan.entry_y(),p.y))
		path.append(path[0])
		Kit.rail(b,path)
	var dock_rect := PackedVector2Array([Vector2(43,-14.4),Vector2(63.4,-14.4),Vector2(63.4,12.4),Vector2(43,12.4)])
	var dock_union := Geometry2D.merge_polygons(Kit.outline(49.4,39.4,8.4),dock_rect)
	for outline: PackedVector2Array in dock_union:
		# Begin immediately after the air gate, traverse the whole perimeter, stop
		# immediately before it. The same open path drives rails and colliders.
		for i in outline.size():
			var a := outline[i]
			var c := outline[(i+1)%outline.size()]
			if absf(a.x-63.4)>0.01 or absf(c.x-63.4)>0.01:
				continue
			var ascending := c.y>a.y
			var path := PackedVector3Array([Vector3(63.4,Plan.dock_y(),4.0 if ascending else -6.0)])
			for j in outline.size():
				var p := outline[(i+1+j)%outline.size()]
				path.append(Vector3(p.x,Plan.dock_y(),p.y))
			path.append(Vector3(63.4,Plan.dock_y(),-6.0 if ascending else 4.0))
			Kit.rail(b,path)
			break
