extends "res://seraphine/stone.gd"
## FORM   Twin houses, tall narrow faces to the street, chamfered returns.
##        The high windows sit in long channels between pointed stone reeds.
## LIGHT  A few rooms on each side. The pendant warms the two inner walls.
## KEEP   The centre stays open above the low lantern of the winter garden.
const HALF := (Plan.OUTER - Plan.GAP)*0.5
const AXIS := Plan.GAP + HALF
const Z := Plan.REACH

var foot: float
var roof: float


func build(builder) -> void:
	b = builder
	b.fog = 1.0
	foot = Plan.court_y()
	roof = Plan.salon_y()
	for s: float in [-1, 1]:
		var x := AXIS*s
		drum(x,0,HALF,Z,4.0,foot,roof,WALL)
		# Two folded planes on the outside taper into the pier pair.
		drum(x,0,HALF+2.25,Z+2.25,5.0,foot,foot+21,PIER,0.94)
		drum(x,0,HALF+1.6,Z+1.3,4.5,foot+20.9,foot+24,DEEP,0.92)
		for n: Vector3 in [SOUTH, NORTH]:
			turn(n)
			_suites(x*n.z, n.z*s > 0.0)
		turn(EAST*s)
		_flank(s)
		turn(WEST*s)
		_inner()
	_garden()


func _suites(cx: float, high: bool) -> void:
	var y := foot + 5.0
	blade(cx, 17.5, y, roof-0.6, 9.0, Z-0.2, Z+2.4, PIER)
	blade(cx, 12.5, y+7, roof-5.0, 7.0, Z+2, Z+2.63, DEEP)
	for s: float in [-1, 1]:
		# Offset highlights run along the arrises, tapering out at both ends.
		blade(cx+s*7.7, 0.64, y+12, roof-7, 2.2, Z+2.26, Z+2.55, RIM)
		blade(cx+s*4.45, 1.9, y+15, roof-13, 3.2, Z+2.59, Z+3, PIER)
	blade(cx, 5.8, y+17, roof-16, 5.2, Z+2.55, Z+2.85, GLASS)
	var sill := lerpf(y+23, roof-46, 0.70 if high else 0.09)
	pane(cx, Z+2.85, sill, 3.1, 21, 4, 2, 0.89)
	if high:
		pane(cx, Z+2.85, sill+26, 3.1, 9.5, 2, 2, 0.65)
	else:
		pane(cx, Z+2.85, roof-41, 3.1, 11, 2, 2, 0.55)
	# A broad shoulder and a slim crown rise out of each shaft.
	blade(cx, 10.2, roof-21, roof+30, 11, Z-4.3, Z+3.1, PIER)
	blade(cx, 6.7, roof-16, roof+23, 8, Z+2.9, Z+3.3, DEEP)
	blade(cx, 3.6, roof-9, roof+16, 5, Z+3.25, Z+3.55, SILVER)


func _flank(s: float) -> void:
	var x := Plan.OUTER
	# Lift spine on the outside, anchored in the plinth. The tallest blade
	# continues past the eaves and frames the salon from east and west.
	for i in range(-2,3):
		var r := absi(i)
		var lo := foot + 1.5 + 13.0*r
		var hi := roof + 39.0 - 20.0*r
		var o := x + 5.0 - r*1.35
		var k := i*7.8
		blade(k, 7.5, lo, hi, 11, x-2.0, o, PIER)
		blade(k, 4.35, lo+6, hi-6, 7.0, o-0.3, o+0.28, DEEP)
		if r == 1:
			var y := lerpf(foot+35, roof-44, 0.83 if i*s > 0 else 0.21)
			pane(k, o+0.28, y, 2.3, 25.0, 5, 1, 0.83)
		else:
			blade(k, 1.3, lo+11, hi-11, 2.5, o+0.2, o+0.57, SILVER)
		blade(k+3, 0.52, lo+10, hi-12, 1.4, o-0.15, o+0.22, RIM)


func _inner() -> void:
	var out := -Plan.GAP
	var top := Plan.span_y()
	var g := Plan.jewel_y()
	var src := Paint.point(Vector3(0,g,0), 43.0, 2.65, HOT)
	Paint.spill(b, at(-20,g-39,out), right*40, UP*(top-g+39), 12, 16, face, [src])
	for s: float in [-1, 1]:
		var sh := func(p: Vector3, n: Vector3) -> Color:
			return Paint.shade(stone(p,n,PIER), 1.0, [src], p, n)
		blade(s*14, 8.5, foot+9, top-1, 10, out-1.6, out+1.8, PIER, sh)
		blade(s*14, 2.1, foot+15, top-8, 6, out+1.55, out+2.2, SILVER)
		blade(s*6, 4.8, foot+23, top-18, 5, out-0.5, out+0.35, GLASS)
		if (s < 0) == (face == WEST):
			pane(s*6,out+0.35,foot+37,2.4,18,4,1,0.66)


## The winter garden is roofed in smoky glass with an eight-sided lantern
## profile above the transoms. It closes the base of the void in silhouette.
func _garden() -> void:
	var y := foot
	drum(0,0,21.3,22,4,y,y+6,PIER)
	drum(0,0,17,18,4,y+6,y+20,GLASS)
	drum(0,0,17.4,18.4,4,y+20,y+33,PIER,0.34)
	drum(0,0,6,6.35,2,y+33,y+35,SILVER)
	drum(0,0,4.7,5,2,y+35,y+40,WALL,0.4)
	for n: Vector3 in [SOUTH,NORTH,EAST,WEST]:
		turn(n)
		var out := 18.0 if n.z != 0 else 17.0
		for i in range(-2,3):
			block(i*5.8, 1.15, y+6, y+20, out-0.3, out+0.8, PIER)
		block(0, 25, y+17.4, y+18.0, out-0.4, out+0.63, SILVER)
		if n.z != 0:
			for s: float in [-1, 1]:
				pane(2.9*s, out, y+6.6, 4.0, 10.2, 2, 2, 0.71)
			# The roof is folded into three rising diamonds.
			for i in range(-1,2):
				blade(i*5.6, 5.2, y+18, y+32-absf(i)*5, 4.4, out-12, out+0.53, PIER)
				blade(i*5.6, 1.3, y+20, y+30-absf(i)*5, 2, out+0.4, out+0.71, SILVER)
