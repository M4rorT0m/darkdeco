extends "res://seraphine/stone.gd"
## FORM   A broad shoulder behind the gate. Fluted corner piers fold in
##        towards two smaller penthouse ranges under the great opening.
## LIGHT  Amber lettering on a recessed fascia. Scattered private suites.
## KEEP   Leave the first 72 m of the south axis for arrival.gd.
const Letters = preload("res://press/letters.gd")
const F := Plan.FRONT
const B := Plan.BASE


func build(builder) -> void:
	b = builder
	b.fog = 1.0
	var y := Plan.entry_y()
	var h := Plan.court_y()
	var seam := y + 94.0
	turn(SOUTH)
	block(0, B*2, y, seam, -B, F)
	# Recess the entrance in a darker field behind the carved surrounds.
	block(0, 68, y, y+73, F-0.1, F+0.035, Color("#152127"))
	_name(y + 75.0)
	for s in [-1, 1]:
		var x: float = s * 44.0
		# The first four metres stay flush along the landing area.
		blade(x, 20, y+4.5, seam+23, 12, F-4.1, F+0.85, PIER)
		blade(x, 14, y+7, seam+20, 10, F+0.66, F+1.16, DEEP)
		blade(x, 6, y+12, seam+17, 7, F+1, F+1.3, GLASS)
		for a in [-1, 1]:
			blade(x+a*6.6, 1.3, y+14, seam+12, 3.8, F+0.95, F+1.72, SILVER)
			blade(x+a*3.4, 2.45, y+16, seam+8, 3, F+1.1, F+2.2, PIER)
		pane(x, F+1.3, y + (26 if s < 0 else 52), 2.25, 16, 4, 1, 0.79)
	for n in [EAST, WEST, NORTH]:
		turn(n)
		var rear: bool = n == NORTH
		var center: float = 0.0 if rear else (B-F)*0.5*n.x
		var r: float = B if rear else (B+F)*0.5
		# Tall colonnette pairs frame a single monumental recessed panel.
		for s in [-1.0, 1.0]:
			var x: float = center + s * (r-12.0)
			block(x, 16, y, seam-2, B-0.1, B+1.45, PIER)
			block(x+s*6.6, 0.8, y+0.7, seam-2, B+1.3, B+1.7, SILVER)
			blade(x, 6.5, y+5, seam-4, 5, B+1.3, B+1.58, DEEP)
			blade(x, 3.3, y+9, seam-9, 3, B+1.56, B+1.85, GLASS)
			if (n == EAST) == (s < 0.0):
				pane(x, B+1.85, y+15, 2.45, 28, 6, 1, 0.84)
			blade(center+s*17, 5.2, y+2, seam-1, 6, B-0.2, B+2.3, PIER)
			blade(center+s*17, 0.6, y+9, seam-8, 1, B+2.2, B+2.4, SILVER)
		blade(center, 26, y+2, seam-4, 14, B-0.2, B+0.24, DEEP)
		blade(center, 21, y+6, seam-8, 12, B+0.1, B+0.44, PIER)
		blade(center, 9.5, y+14, seam-14, 7, B+0.3, B+0.6, GLASS)
		crest(center, y+57, B+0.6, 10, rear)
		if not rear:
			pane(center, B+0.6, y+23, 3.0, 16, 3)
		block(center, 2*r, seam-2, seam, B-0.1, B+1.72, PIER)
		block(center, 2*r, seam-2.8, seam-2.1, B-0.1, B+1.84, SILVER)

	# Stepped north roof. The top block is centred under the two wings.
	drum(0,-3.0,52.0,36.0,7.0,seam,h-6.0,WALL)
	drum(0,-3.0,52.0,36.0,7.0,h-6.0,h,PIER,0.94)
	for n: Vector3 in [SOUTH, NORTH, EAST, WEST]:
		turn(n)
		var side := n.x != 0
		var out := 52.0 if side else 36.0-n.z*3.0
		var axis := 3.0*n.x
		var edge := 22.0 if side else 35.0
		for s: float in [-1, 1]:
			var cx := axis + s*edge
			blade(cx, 12, seam-0.2, h+4, 9, out-2, out+1.25, PIER)
			blade(cx, 7, seam+3, h+1, 7, out+1, out+1.55, DEEP)
			blade(cx, 1, seam+7, h-2, 2, out+1.5, out+1.85, SILVER)
			blade(axis+s*(edge-10), 4, seam+1, h-3, 5, out-0.3, out+0.14, GLASS)
			if (s < 0) == (n == EAST or n == NORTH):
				pane(axis+s*(edge-10), out+0.14, seam+12, 2.3, 20, 4)
		# Splayed fins rise behind the name like the setting of a brooch.
		var step := 3.4 if side else 5.2
		for i in range(-2,3):
			var rise: float = 9.0 * absi(i)
			blade(axis+step*i, step-0.5, seam+3+rise, h+3-rise*0.5, 6, out-1.6, out+1.4-0.4*absi(i), PIER if i != 0 else SILVER)


func _name(y: float) -> void:
	var out := F + 1.3
	block(0, 77, y-2, y+16, F-0.1, out, DEEP)
	block(0, 77, y-2.65, y-2.0, F-0.1, out+0.3, SILVER)
	block(0, 77, y+16.0, y+17.2, F-0.1, out+0.3, PIER)
	var opts := {"style": "skeleton", "stroke": 0.088, "track": 0.26, "depth": 0.45, "side": Color("#775335")}
	Letters.emit(b, "SERAPHINE", at(0, y+1.6, out+0.12), face, 10.0, HOT, opts)
	var src := Paint.segment(at(-31,y+6.6,out+3), at(31,y+6.6,out+3), 14, 0.23, AMBER)
	Paint.spill(b, at(-38.5,y-2,out), right*77, UP*18, 30, 12, face, [src])
