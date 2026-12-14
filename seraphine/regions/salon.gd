extends "res://seraphine/stone.gd"
## FORM   One suite occupies the span. Its recessed loggia looks down the
##        street. Below, twin ribs surround a drop of cut glass, visible
##        through the opening from both sides of the house.
## LIGHT  Amber at the heart of the drop and behind the five salon doors.
## KEEP   Balcony between the square end cheeks. The railing and its stop
##        run the entire exposed edge. The upper roof belongs to crown.gd.
const HALF := Plan.GAP
const EDGE := Plan.BRIDGE
const BACK := Plan.LOGGIA
const SCREEN := Color("#0e161b")
const PITCH := 6.4
const SILL := 1.14

var y: float
var glow: Array = []


func build(builder) -> void:
	b = builder
	b.fog = 1.0
	y = Plan.salon_y()
	turn(SOUTH)
	_span()
	_pendant()
	_loggia()


func _span() -> void:
	var soffit := Plan.span_y()
	block(0, 2*HALF, soffit, y, -EDGE, EDGE, WALL)
	for n: Vector3 in [SOUTH,NORTH]:
		turn(n)
		# Three reveals under the bridge rise to a shallow chevron.
		for i in 3:
			var r := HALF + (3-i)*1.8
			var h := soffit + i*2.7
			var k := 1.85 - i*0.52
			relief([Vector2(-r,h-17),Vector2(-r+5,h-5),Vector2(0,h+3),
					Vector2(r-5,h-5),Vector2(r,h-17),Vector2(r,h+8),Vector2(-r,h+8)],
					EDGE-5, EDGE+k, PIER if i != 1 else DEEP)
		block(0, 2*HALF, y-4, y-1, EDGE-0.1, EDGE+0.65, DEEP)
		block(0, 2*HALF, y-1, y, EDGE-0.1, EDGE+1.12, SILVER)
		crest(0, y-9.2, EDGE+0.9, 6.8, false)
	turn(SOUTH)
	# At the two ends of the bridge the wings become solid side walls.
	for s: float in [-1,1]:
		var x := (HALF+Plan.OUTER)*0.5*s
		block(x, Plan.OUTER-HALF, y, y+28.0, -EDGE, EDGE, WALL)
		drum(x, 0, 12.5, 23.8, 3.2, y+28, y+45, PIER, 0.66)
		drum(x, 0, 8.5, 16, 2.5, y+45, y+51, WALL, 0.87)
	# A solid rear wall, with a second view out from the private suite.
	block(0, 2*HALF, y, y+Plan.SALON_H, -EDGE, BACK, WALL)
	turn(NORTH)
	blade(0, 38, y+0.25, y+Plan.SALON_H-0.25, 4.5, EDGE-0.2, EDGE+0.23, DEEP)
	for i in range(-2,3):
		var x := i * PITCH
		blade(x, 5.5, y+3+absi(i), y+31-absi(i), 4, EDGE+0.21, EDGE+0.43, PIER)
		blade(x, 3.9, y+5+absi(i), y+29-absi(i), 3, EDGE+0.41, EDGE+0.65, GLASS)
		if i == 0:
			pane(x, EDGE+0.65, y+9, 3.3, 16, 3, 1, 0.85)
	turn(SOUTH)


func _pendant() -> void:
	var z := Plan.span_y()
	var g := Plan.jewel_y()
	var c := Vector3(0,g,0)
	var src := Paint.point(c, 44, 2.8, HOT)
	var sh := func(p: Vector3, n: Vector3) -> Color:
		return Paint.shade(stone(p,n,PIER), 1.0, [src], p, n)
	drum(0,0,9,9,4,z-3,z,PIER)
	drum(0,0,6,6,3,z-5,z-3,SILVER)
	drum(0,0,1.8,1.8,1,g+15,z-5,PIER,1.05,sh)
	# Openwork cage. Each side leans out to the girdle then comes to
	# a single point. The narrow gilded arrises catch the crystal light.
	for dir: Vector3 in [EAST, WEST]:
		var upper := c + UP*18.5
		var knee := c + dir*11.7 - UP
		var lower := c - UP*25
		for e in [[upper,knee],[knee,lower]]:
			b.beam(e[0], e[1], 1.75, 1.75, sh)
			b.beam(e[0]-dir*0.98, e[1]-dir*0.98, 0.64, 0.5, sh)
	drum(0,0,1.36,1.36,0.78,g-27,g-23,PIER,1.2,sh)
	drum(0,0,0.22,0.22,0.11,g-34,g-27,PIER,5.0,sh)
	# The eight facets vary in tone, brightest on the equator. The
	# connecting dark wires stay visible through the gaps between ribs.
	var facets := 8
	for i in facets:
		var a := (i+0.5)*TAU/facets
		var d := a + TAU/facets
		var p := c + Vector3(cos(a),0,sin(a))*7.0
		var q := c + Vector3(cos(d),0,sin(d))*7.0
		var end := Color("#ae6635") if i%2 else Color("#dc8e46")
		var hot := Light.WARM_HOT if i%3 else HOT
		for tip: float in [16.4,-20.3]:
			var apex := c + UP*tip
			var facet := func(v: Vector3, _n: Vector3) -> Color:
				return hot.lerp(end, clampf((v.y-g)/tip,0,1))
			var n := (q-p).cross(apex-p).normalized()
			b.tri(p,q,apex,facet, n if n.dot(p-c) > 0 else -n)
			if i%2 == 0:
				b.beam(p,apex,0.18,0.14,Color("#9a5d32"))
	halo(c+SOUTH*7.0, 25, 0.28)
	halo(c+NORTH*7.0, 25, 0.28)
	Paint.spill(b, Vector3(-HALF,z,-EDGE), EAST*HALF*2, SOUTH*EDGE*2, 10, 10, -UP, [src])


func _loggia() -> void:
	for i in range(-2,3):
		var x := PITCH*i
		var h := 17.8 - absi(i)*2.5
		var src := Paint.segment(at(x,y+2.5,BACK+0.9), at(x,y+h,BACK+0.9), 18, 1.15, AMBER)
		src.d0 = 3.6
		src.sb = 0.37
		glow.append(src)
	for i in range(-2,3):
		_door(i*PITCH, 17.8 - absi(i)*2.5)
	# Stepped jambs under a fluted lintel.
	for s: float in [-1,1]:
		for i in 3:
			var x := s*(17.0+i*1.6)
			var front := BACK+2.3+i*2.25
			block(x, 1.62, y, y+19+i*2, BACK-0.1, front, PIER, _lit.bind(PIER))
			block(x, 0.42, y+0.5, y+18+i*2, front-0.1, front+0.22, SILVER, _lit.bind(SILVER))
			b.solid_between(at(x-0.81,y,BACK), at(x+0.81,y+5,front+0.22))
		_sconce(s*17.0, BACK+2.3)
	block(0, HALF*2, y+26, y+Plan.SALON_H, BACK-0.25, EDGE, PIER)
	block(0, HALF*2, y+25.25, y+26, BACK-0.25, EDGE+0.55, SILVER)
	block(0, HALF*2, y+24, y+25.25, BACK-0.2, EDGE-0.45, DEEP)
	crest(0,y+30.2,EDGE,4.35,true)
	# Thin balcony rail, returned into the flanks. Every open metre of
	# floor between the cheeks has a matching solid blocker.
	var left := at(-HALF,y,EDGE-0.12)
	var end := at(HALF,y,EDGE-0.12)
	b.railing(PackedVector3Array([left,end]), _lit.bind(PIER),
			{"height": SILL, "spacing": 2.15, "post_w": 0.1, "rail_w": 0.13, "rail_h": 0.105})
	b.solid_between(left - SOUTH*0.065, end + UP*SILL + SOUTH*0.065)
	b.solid_between(at(-HALF,y-0.8,BACK), at(HALF,y,EDGE))
	b.solid_between(at(-HALF,y,BACK-0.3), at(HALF,y+5,BACK+0.24))
	for s: float in [-1,1]:
		b.solid_between(at(s*HALF,y,BACK),at(s*(HALF+0.5),y+5,EDGE))
	Paint.spill(b, at(-HALF,y,BACK), EAST*2*HALF, SOUTH*(EDGE-BACK), 42, 12, UP, glow, 0.028)
	# The door frames cast dark stripes that spread across the terrace.
	for i in range(-2,4):
		var x := (i-0.5)*PITCH
		var color := Color("#10181da6")
		b.overlay_poly(PackedVector3Array([at(x-0.66,y+0.04,BACK), at(x+0.66,y+0.04,BACK),
			at(x*1.15+1.0,y+0.04,EDGE), at(x*1.15-1.0,y+0.04,EDGE)]),
			[color, color, Color(color,0.2), Color(color,0.2)], 1.0, 0.6)


func _lit(p: Vector3, n: Vector3, base: Color) -> Color:
	return Paint.shade(stone(p,n,base), 1.0, glow, p, n)


## Cut-glass side lamps, elevated clear of the balcony walk.
func _sconce(x: float, z: float) -> void:
	var c := at(x, y+7, z+0.92)
	var src := Paint.segment(c-UP*2, c+UP*2, 8.5, 0.75, AMBER)
	blade(x,1.42,y+2.4,y+12.4,1.35,z+0.1,z+0.54,DEEP)
	blade(x,0.76,y+4.0,y+10.7,1.46,z+0.46,z+0.81,HOT,HOT)
	block(x,0.1,y+4.0,y+10.7,z+0.79,z+0.93,PIER)
	halo(c,4.0,0.23)
	Paint.spill(b,at(x-0.81,y,z+0.54),right*1.62,UP*14,4,12,face,[src])
	glow.append(src)


func _door(x: float, h: float) -> void:
	var r := 2.36
	var z := BACK+0.22
	block(x, 6.32, y, y+24, BACK-0.2, BACK+0.1, DEEP, _lit.bind(DEEP))
	var glass := func(p: Vector3, _n: Vector3) -> Color:
		return Light.WARM_HOT.lerp(Color("#99552e"), smoothstep(y,y+h+3,p.y))
	relief([Vector2(x-r,y),Vector2(x+r,y),Vector2(x+r,y+h),Vector2(x,y+h+3.4),
			Vector2(x-r,y+h)], z-0.14,z,AMBER,glass)
	for s: float in [-1,1]:
		var a := x+s*(r+0.36)
		block(a, 0.72, y, y+h, z-0.3, z+0.84, PIER, _lit.bind(PIER))
		b.solid_between(at(a-0.36,y,BACK),at(a+0.36,y+5,z+0.84))
		var elbow := at(x+s*1.25,y+h-1.2,z+0.09)
		b.beam(at(x,y+h-4.5,z+0.09),elbow,0.14,0.13,SCREEN)
		b.beam(elbow,at(x,y+h+1.6,z+0.09),0.14,0.13,SCREEN)
		b.beam(elbow,at(x+s*r,y+h,z+0.09),0.14,0.13,SCREEN)
		b.beam(at(x,y+h-4.5,z+0.09),at(x+s*r,y+h-2.4,z+0.09),0.14,0.13,SCREEN)
	var head := y+h
	relief([Vector2(x-r,head),Vector2(x,head+3.4),Vector2(x+r,head),
			Vector2(x+r+0.72,head),Vector2(x,head+4.5),Vector2(x-r-0.72,head)],
			z-0.3,z+0.84,PIER,_lit.bind(PIER))
	block(x, 0.14, y, y+h-4.45, z-0.05, z+0.14, SCREEN)
	block(x, r*2, y+3.6, y+3.75, z-0.04, z+0.135, SCREEN)
