extends RefCounted
## Four tall lanterns and continuous barriers derived from the two platform boundaries.
## The stair is the only opening in the upper boundary; its handrails join that boundary.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")
const Paint = preload("res://tower/paint.gd")
func build(b) -> void:
	b.fog=1.0
	var y := Plan.court_y()
	var u := Plan.entry_y()
	# Outer edge of the city platform, closed until a real bridge connection is assigned.
	Kit.rail(b,PackedVector3Array([Vector3(-59.6,y,-39.6),Vector3(59.6,y,-39.6),Vector3(59.6,y,61.6),Vector3(-59.6,y,61.6),Vector3(-59.6,y,-39.6)]))
	# Upper terrace boundary returns down both exposed stair sides to the lower court.
	Kit.rail(b,PackedVector3Array([Vector3(-28,y,49),Vector3(-28,u,43),Vector3(-57.6,u,43),Vector3(-57.6,u,-37.6),Vector3(57.6,u,-37.6),Vector3(57.6,u,43),Vector3(28,u,43),Vector3(28,y,49)]))
	for p in Plan.LAMPS:
		_lamp(b,p.x,p.y,y)

func _lamp(b,x: float,z: float,y: float) -> void:
	# A ten-metre civic lantern reads as a bold vertical accent from the whole-building view.
	Kit.box(b,x-1.5,x+1.5,y,y+0.8,z-1.5,z+1.5,Kit.pier)
	Kit.box(b,x-0.65,x+0.65,y+0.8,y+6.6,z-0.65,z+0.65,Kit.edge)
	Kit.box(b,x-1.15,x+1.15,y+6.6,y+6.95,z-1.15,z+1.15,Kit.pier)
	Kit.box(b,x-0.8,x+0.8,y+6.95,y+9.3,z-0.8,z+0.8,Plan.LIT)
	for sx in [-1.0,1.0]:
		for sz in [-1.0,1.0]:
			Kit.box(b,x+sx*0.8-0.10,x+sx*0.8+0.10,y+6.9,y+9.5,z+sz*0.8-0.10,z+sz*0.8+0.10,Plan.DEEP)
	Kit.box(b,x-1.1,x+1.1,y+9.3,y+9.65,z-1.1,z+1.1,Kit.pier)
	Kit.box(b,x-0.55,x+0.55,y+9.65,y+10.2,z-0.55,z+0.55,Kit.pier)
	b.solid_box(Vector3(x,y+0.4,z),Vector3(3,0.8,3))
	b.solid_box(Vector3(x,y+3.7,z),Vector3(1.3,5.8,1.3))
	b.solid_box(Vector3(x,y+8.1,z),Vector3(2.3,3,2.3))
	var src := Paint.point(Vector3(x,y+7.5,z),14.0,0.85,Plan.LIT)
	src.d0=4.5
	# Rectangular local painted falloff; no engine lights or circular floor pool.
	_lamp_floor(b,Vector3(x,y,z),src)
	for side in [-1.0,1.0]:
		Kit.spill(b,Vector3(x-0.65,y+0.8,z+side*0.66),Vector3(1.3,0,0),Vector3(0,5.8,0),Vector3(0,0,side),[src])
	b.glow(Vector3(x,y+8,z),2.6,Plan.LIT,0.16,2.0,1.0)

func _lamp_floor(b,centre: Vector3,src) -> void:
	# Feather the painted rectangular footprint into the pavement, including corners.
	# The source is intentionally stronger than a physical lamp so it reads in the flat art.
	var grid: Array=[]
	b.view_origin=centre+Vector3.UP*1000
	for j in 15:
		var row: Array=[]
		for i in 15:
			var dx := float(i)-7.0
			var dz := float(j)-7.0
			var p := centre+Vector3(dx,0.06,dz)
			var w := Paint.warm([src],p,Vector3.UP)
			var peak := maxf(w.r,maxf(w.g,w.b))
			var fade := (1.0-smoothstep(3.5,7.0,absf(dx)))*(1.0-smoothstep(3.5,7.0,absf(dz)))
			var c := Color(0,0,0,0)
			if peak>0.00001:
				c=Color(w.r/peak,w.g/peak,w.b/peak).linear_to_srgb()
				c.a=peak*fade
			row.append([p,c])
		grid.append(row)
	for j in 14:
		for i in 14:
			var a: Array=grid[j][i]
			var c: Array=grid[j][i+1]
			var d: Array=grid[j+1][i+1]
			var e: Array=grid[j+1][i]
			b.glow_poly(PackedVector3Array([a[0],c[0],d[0],e[0]]),[a[1],c[1],d[1],e[1]],1.0,1.0)
