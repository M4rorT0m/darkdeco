extends RefCounted
## RIGHT WALL: the hall's east side, everything right of concept column 1400.
##
## The concept's vertical bands (edges at u 1403 | 1426 | 1484 | 1556 | 1612) are a ROW OF
## DEEP PIERS along the wall, each farther one showing past the nearer one, exactly like the
## stacked slabs of the city. All inner faces lie in one plane x = X_P (8.1 m from the axis,
## the hall's clear half width: 8.1 m at d 63.5 is column 1400, where the arch wall ends), so
## a pier corner at depth d sits at column 1068 + X_P * 2600 / d:
##   light bands = the piers' inner faces (-X, turned to the chandelier):  A 1426..1484, B 1556..1612
##   dark bands  = the piers' fronts (+Z, turned to the camera, in shadow): 1403..1426, 1484..1556, 1612..
##     P1  d 38.71 .. 43.16   (front = the dark band at the frame's right edge, side = B)
##     P2  d 50.63 .. 58.83   (front = the dark band behind the slots, side = A)
##     P3  d 62.87 .. 64.6    (front = the dark band next to the arch wall; runs 1.1 m past it)
## Between the piers the wall is set back to x = X_BAY (bays). From the entry camera the bay
## walls are completely hidden behind the nearer pier, so the tall amber window strips in
## them (not in the concept's entry frame) only appear as the camera travels and turns right.
## Toward the camera the same rhythm goes on (P0, ...), outside the entry frame.

const K = preload("res://casino/regions/kit.gd")

const X_P := 8.1        ## the piers' inner faces
const X_BAY := 9.7      ## the bay walls (hidden from the entry camera: needs >= 9.57)
const X_OUT := 12.0     ## how far the masses run outward (never seen)
const Y_TOP := 32.0

## heights at which the faces are cut (colors are baked per vertex): close enough to the
## ramps' own stops that every face lands within a level of the sampled colors
const Y_CUTS := [0.0, 1.2, 2.5, 3.1, 3.7, 4.3, 5.0, 6.0, 7.2, 8.4, 9.4, 10.5, 12.2, 14.0, 20.0, Y_TOP]

## vertical color ramps [y, color], sampled on the concept (column, rows -> heights)
## fronts: near black slate, a touch lighter low down
const FRONT_P1 := [[0.0, "#131c23"], [1.3, "#121b21"], [2.65, "#111a21"], [4.0, "#10191f"], [5.3, "#0f171e"], [9.8, "#0f161d"], [Y_TOP, "#0c1318"]]   # u 1642
const FRONT_P2 := [[0.0, "#131b22"], [2.5, "#121a21"], [3.1, "#10181f"], [4.3, "#0f171e"], [6.0, "#0e161d"], [9.0, "#0d151c"], [12.0, "#0e161d"], [Y_TOP, "#0c1318"]]   # u 1520
const FRONT_P3 := [[0.0, "#10181f"], [4.0, "#0f181f"], [8.2, "#0f171d"], [14.0, "#0e151b"], [Y_TOP, "#0c1318"]]   # u 1414
## inner faces: slate that catches the chandelier's warm light around its height
const SIDE_A := [[0.0, "#22282d"], [1.2, "#23282c"], [2.5, "#252a2e"], [3.7, "#272b2e"], [5.0, "#2b2c2d"], [6.3, "#292b2e"], [8.15, "#262a2e"],
	[8.8, "#22282c"], [10.0, "#1f272b"], [11.3, "#1d252b"], [12.6, "#1a2329"], [20.0, "#141c23"], [Y_TOP, "#0f171d"]]   # u 1455
const SIDE_B := [[0.0, "#24282b"], [1.5, "#27292b"], [2.6, "#2b2b2b"], [3.1, "#2b2b2b"], [3.6, "#292a2c"], [4.05, "#25282b"], [5.0, "#20262c"],
	[5.95, "#1e252b"], [7.35, "#20262b"], [8.8, "#1d242a"], [10.2, "#1a2329"], [20.0, "#141c23"], [Y_TOP, "#0f171d"]]   # u 1584
## bay walls: in the piers' shadow
const BAY := [[0.0, "#182027"], [3.0, "#1a2229"], [7.0, "#172027"], [12.0, "#121a21"], [Y_TOP, "#0d151b"]]


## depth of the pier corner seen at concept column u
static func d_at(u: float) -> float:
	return X_P * K.F / (u - K.U0)


func build(b) -> void:
	K.begin(b)
	var p1 := [d_at(1612.0), d_at(1556.0)]
	var p2 := [d_at(1484.0), d_at(1426.0)]
	var p3 := [d_at(1403.0), K.D_ARCH + 1.1]
	_bay_wall(b, -9.0, K.D_ARCH + 1.1)
	_pier(b, p3[0], p3[1], FRONT_P3, SIDE_A)
	_pier(b, p2[0], p2[1], FRONT_P2, SIDE_A)
	_pier(b, p1[0], p1[1], FRONT_P1, SIDE_B)
	# the same rhythm toward the camera (outside the entry frame: u > 1672 for d < 34.9)
	var step: float = 11.7
	for i in range(1, 5):
		_pier(b, p1[0] - step * i, p1[1] - step * i, FRONT_P1, SIDE_B)
	# tall amber window strips in the two far bays (seen from the mid and end poses only)
	_strip(b, 46.7, 0.42)
	_strip(b, 48.8, 0.42)
	_strip(b, 62.2, 0.42)


static func _ramp_shade(stops: Array) -> Callable:
	return func(p: Vector3, _n: Vector3) -> Color: return K.ramp(p.y, stops)


## a pier: front (+Z) at depth d0, inner face (-X) at x = X_P from d0 to d1, back (-Z) at d1
func _pier(b, d0: float, d1: float, front: Array, side: Array) -> void:
	var fs: Callable = _ramp_shade(front)
	var ss: Callable = _ramp_shade(side)
	for i in range(Y_CUTS.size() - 1):
		var ya: float = Y_CUTS[i]
		var yb: float = Y_CUTS[i + 1]
		b.quad(Vector3(X_P, ya, -d0), Vector3(X_OUT, ya, -d0), Vector3(X_OUT, yb, -d0), Vector3(X_P, yb, -d0), fs, Vector3(0, 0, 1))
		b.quad(Vector3(X_P, ya, -d0), Vector3(X_P, ya, -d1), Vector3(X_P, yb, -d1), Vector3(X_P, yb, -d0), ss, Vector3(-1, 0, 0))
		b.quad(Vector3(X_P, ya, -d1), Vector3(X_OUT, ya, -d1), Vector3(X_OUT, yb, -d1), Vector3(X_P, yb, -d1), fs, Vector3(0, 0, -1))
	b.quad(Vector3(X_P, Y_TOP, -d0), Vector3(X_OUT, Y_TOP, -d0), Vector3(X_OUT, Y_TOP, -d1), Vector3(X_P, Y_TOP, -d1), K.S(K.BLACK), Vector3.UP)


## the set-back wall between the piers: one plane x = X_BAY facing the hall
func _bay_wall(b, d0: float, d1: float) -> void:
	var ws: Callable = _ramp_shade(BAY)
	for i in range(Y_CUTS.size() - 1):
		var ya: float = Y_CUTS[i]
		var yb: float = Y_CUTS[i + 1]
		b.quad(Vector3(X_BAY, ya, -d0), Vector3(X_BAY, ya, -d1), Vector3(X_BAY, yb, -d1), Vector3(X_BAY, yb, -d0), ws, Vector3(-1, 0, 0))


## a tall narrow lit window strip in a bay wall, centered at depth dc: amber, dimmer at the
## top and brightest at the bottom like every lit pane of the game, a dark transom, and a soft
## warm wash on the wall around it
func _strip(b, dc: float, w: float) -> void:
	var x: float = X_BAY - 0.02
	var y0 := 2.3
	var y1 := 15.5
	var da: float = dc - w * 0.5
	var db: float = dc + w * 0.5
	var pane: Dictionary = K.SG(K.AMBER_TOP, K.AMBER_BOT, y1, y0)
	b.quad(Vector3(x, y0, -da), Vector3(x, y0, -db), Vector3(x, y1, -db), Vector3(x, y1, -da), pane, Vector3(-1, 0, 0))
	# transoms: thin dark bars (the concept's strips are cut the same way)
	for yt in [5.9, 9.6]:
		b.quad(Vector3(x - 0.01, yt, -da), Vector3(x - 0.01, yt, -db), Vector3(x - 0.01, yt + 0.09, -db), Vector3(x - 0.01, yt + 0.09, -da), K.S(K.BLACK2), Vector3(-1, 0, 0))
	# the wash: a frame of alpha around the pane, strongest at its edge
	var g := 0.4
	var c := Color(K.AMBER_BOT)
	var xi: float = x + 0.008
	var inner := [Vector3(xi, y0, -da), Vector3(xi, y0, -db), Vector3(xi, y1, -db), Vector3(xi, y1, -da)]
	var outer := [Vector3(xi, y0 - g, -(da - g)), Vector3(xi, y0 - g, -(db + g)), Vector3(xi, y1 + g, -(db + g)), Vector3(xi, y1 + g, -(da - g))]
	for i in 4:
		var j: int = (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]),
			[Color(c, 0.16), Color(c, 0.16), Color(c, 0.0), Color(c, 0.0)], 1.0, 0.0)
