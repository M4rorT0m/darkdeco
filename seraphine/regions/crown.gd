extends "res://seraphine/stone.gd"
## FORM   A diadem of knife-edged stone leaves, gathered into a single
##        eight-sided lamp. The narrow end façades echo the street front.
## LIGHT  The lantern shines down the inside edges of each leaf. The
##        long outer flanks stay dark. No bulbs round the outline.
## KEEP   All four façades start at the solid roof of the suite.
var foot: float
var lamp: float
var sources: Array


func build(builder) -> void:
	b = builder
	b.fog = 1.0
	foot = Plan.salon_y() + Plan.SALON_H
	lamp = Plan.top_y() - 63
	var spill := Paint.point(UP*(lamp+5), 46.0, 3.8, HOT)
	spill.d0 = 8.0
	sources = [spill]
	drum(0,0,35,23,9,foot,foot+3,DEEP)
	drum(0,0,34,22,9,foot+3,foot+5,SILVER)
	drum(0,0,33,21,8,foot+5,foot+14,WALL,0.87)
	drum(0,0,28.5,18,7,foot+14,foot+27,PIER,0.89)
	drum(0,0,20,16,6.5,foot+27,foot+46,WALL,0.78)
	drum(0,0,12,12,6,foot+46,lamp+1,PIER,0.93,_warm.bind(PIER))
	for n: Vector3 in [SOUTH,NORTH,EAST,WEST]:
		turn(n)
		_tiara()
	_lantern()


func _warm(p: Vector3, n: Vector3, base: Color) -> Color:
	return Paint.shade(stone(p,n,base), 1.0, sources, p, n)


func _tiara() -> void:
	var side := face.x != 0
	var depth := 35.0 if side else 23.0
	var width := 0.62 if side else 1.0
	var d := depth-2.8 if not side else depth-9.0
	# Raking light from the central slit reaches the arrises on each side.
	var line := Paint.segment(at(0,foot+18,d+3),at(0,lamp-6,d+3),24.0,0.36,AMBER,0.62)
	line.d0 = 5.2
	line.sb = 1.4
	sources.append(line)
	# Three stepped pairs, their upper tips standing clear of the roof.
	for s: float in [-1,1]:
		for i in 3:
			var x := s*(10.3+i*8.6)*width
			var w := 8.15*width
			var y := foot + 0.5 + 2.5*i
			var top := lamp+15-15.5*i
			var out := depth+0.9-2.2*(2-i)
			if side:
				top -= 4.0
				out -= 9.0
			# The top of the rib leans toward the lantern so the outline
			# breaks into long, uninterrupted facets below the tip.
			var points := [
				Vector2(x-s*w*0.49,y+7), Vector2(x,y), Vector2(x+s*w*0.5,y+7),
				Vector2(x+s*w*0.5,top-18), Vector2(x-s*w*0.18,top),
				Vector2(x-s*w*0.5,top-7)]
			if s < 0:
				points.reverse()
			relief(points, out-10, out, PIER, _warm.bind(PIER))
			blade(x, w*0.56, y+5, top-6.0, 7, out-0.1, out+0.35, WALL, _warm.bind(WALL))
			blade(x-s*w*0.33, 0.58, y+8, top-7, 3.0, out-0.1, out+0.36, SILVER, _warm.bind(SILVER))
	# Diamond head at the base of the lantern. A thin warm glass inlay
	# climbs up out of its dark socket.
	var r := 7.0*width
	blade(0,2*r,foot+0.4,lamp+6,10,d-12,d,DEEP,_warm.bind(DEEP))
	blade(0,1.58*r,foot+5,lamp+2,9,d-0.1,d+0.25,PIER,_warm.bind(PIER))
	blade(0,1.14*r,foot+10,lamp-2,7,d+0.1,d+0.45,DEEP,_warm.bind(DEEP))
	var lit := func(p: Vector3, _n: Vector3) -> Color:
		return Color("#815337").lerp(HOT, smoothstep(foot+10,lamp,p.y))
	blade(0,0.53*r,foot+14,lamp-4,5,d+0.38,d+0.66,HOT,lit)
	sources.pop_back()


func _lantern() -> void:
	var tip := Plan.top_y()
	# Fluted lantern. The narrow vertical stiles at the eight corners
	# stand proud of the inset glass and continue up into the finial.
	var glass := func(p: Vector3, n: Vector3) -> Color:
		var col := Light.WARM_HOT.lerp(AMBER,smoothstep(lamp+6,lamp+27,p.y))
		return col.lerp(Color("#c88245"),absf(n.x*n.z)*0.8)
	drum(0,0,8.5,8.5,5,lamp+1,lamp+27,HOT,0.86,glass)
	for i in 8:
		var u := EAST.rotated(UP,(i+0.5)*TAU/8)
		b.beam(u*9.3 + UP*lamp,u*7.9 + UP*(lamp+28),1.2,1.45,_warm.bind(PIER))
		if i%2 == 0:
			halo(u*8.7 + UP*(lamp+9),18.0,0.19)
	drum(0,0,7.8,7.8,4.6,lamp+27,lamp+34,PIER,0.55,_warm.bind(PIER))
	drum(0,0,4.4,4.4,2.4,lamp+34,lamp+38,SILVER,0.64)
	drum(0,0,2.45,2.45,1.5,lamp+38,tip,PIER,0.13)
