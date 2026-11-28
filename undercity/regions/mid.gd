extends RefCounted
## MID: the feet of the megatowers on the far side of the street (d 48 .. 75) - the menacing
## black shapes. Frontal slabs only (+ a narrow side face toward the vanishing point where a
## slab steps back, like the city's buttresses). Stepped art-deco setbacks at the base, a few
## vertical fins, very few lit slits. A gap left of center (u ~330-640) opens the canyon
## behind, where the mist and the sun shaft are.
## Colors: dark slate as in the painting's mid layer (#141d22 .. #1b252b) before fog; the fog
## (weight 1) lifts them toward #1d2b31 with distance.

const B = preload("res://scripts/builder.gd")
const Deco = preload("res://undercity/regions/deco.gd")

const FRONT := "#121b21"
const FRONT2 := "#151f25"
const SIDE := "#1d2a31"         # faces toward the canyon gap (lit by the mist)
const SNOW := "#5d6f75"         # snow on setbacks: thin light lines
const FOG_W := 0.45             # the tower feet stay near-black against the mist


func build(b) -> void:
	_left_tower(b)
	_right_tower(b)


## frontal block: screen px u0..u1 at depth d, from ground (y=0) up to world height y_top,
## extruded back to d1. top face = snow (shows as a line only below eye level)
func blk(b, u0: float, u1: float, y_top: float, d: float, d1: float, front, side = SIDE) -> void:
	var x0: float = (u0 - B.U0) * d / B.F
	var x1: float = (u1 - B.U0) * d / B.F
	# slight haze lift on the lower part of every face (darker high up, like the city's towers)
	b.box_d(x0, x1, -2.0, y_top, d, d1, {"all": front, "front": front, "left": side, "right": side, "top": SNOW,
		"vgrad": [0.0, 45.0, "#18242b", front, 0.55], "fog": FOG_W, "light": 0.3})


## height so that the top of a slab at depth d lands on screen row v
static func y_at(v: float, d: float) -> float:
	return B.CAM.y - (v - B.V0) * d / B.F


func _left_tower(b) -> void:
	# a colossal pier left of the gap: rises out of the frame, stepped plinth at its foot
	var d := 58.0
	blk(b, 150, 340, 900.0, d, d + 30.0, FRONT)
	# plinth steps (setbacks) widening toward the ground
	blk(b, 140, 362, y_at(452, d - 0.35), d - 0.35, d, FRONT2)
	blk(b, 130, 384, y_at(494, d - 0.7), d - 0.7, d - 0.35, FRONT2)
	# a thin fin in front of the pier face
	blk(b, 236, 246, 900.0, d - 0.6, d, "#0f171c")


func _right_tower(b) -> void:
	# the big foundation block right of the gap: an old underpass portal at its foot
	# three separate buildings, not one wall: each one's side face toward the vanishing point
	# shows as a lit vertical strip where it stands behind its neighbour (the city's pilasters)
	var d := 52.0
	# R1 (left, nearest the gap): buttress stepping toward the street
	blk(b, 690, 874, 900.0, d - 1.0, d + 1.0, FRONT)
	blk(b, 640, 760, 900.0, d - 1.2, d, FRONT2)
	blk(b, 624, 784, y_at(500, d - 1.6), d - 1.6, d - 1.2, FRONT2)
	# R2 (the portal's building), a little further back: its lit side face shows at u 874-906
	blk(b, 906, 1300, 900.0, d, d + 8.0, FRONT)
	# R3 (right), nearer, a narrow slab with a setback crown out of the frame
	blk(b, 1318, 1470, 900.0, d - 2.5, d - 1.5, FRONT2)
	# deco fins
	for u in [960.0, 1236.0, 1392.0]:
		blk(b, u, u + 12.0, 900.0, (d - 2.9) if u > 1310.0 else (d - 0.6), (d - 2.5) if u > 1310.0 else d, "#0e161b")
	# the old underpass: a stepped art-deco portal - nested flat frames, each a little nearer,
	# narrower, lower and darker, ending in the dark recess (an underpass mouth)
	var steps := [[968.0, 1222.0, 10.6, "#16222a"], [984.0, 1206.0, 9.6, "#121c22"], [998.0, 1192.0, 8.6, "#0f171d"], [1012.0, 1178.0, 7.6, "#0a1015"]]
	for i in steps.size():
		var s: Array = steps[i]
		var dd: float = d - 0.05 - 0.05 * i
		b.rect_d((s[0] - B.U0) * dd / B.F, (s[1] - B.U0) * dd / B.F, -1.0, s[2], dd, {"all": s[3], "fog": FOG_W, "light": 0.2})
	_drifts(b)
	_windows(b)
	_variation(b)


## only slight variation on the big upper faces: a recessed panel a shade darker or lighter,
## one faint setback ledge high up. Flat tones, no new shapes.
func _variation(b) -> void:
	# [u0, u1, v_top, v_bottom, depth, color]
	for p in [[1000.0, 1166.0, -60.0, 330.0, 51.97, "#0f171c"], [760.0, 860.0, -60.0, 420.0, 50.97, "#141e24"],
			[176.0, 300.0, -60.0, 420.0, 57.97, "#131c22"], [1336.0, 1452.0, -60.0, 300.0, 49.47, "#121b20"]]:
		b.poly_px([Vector2(p[0], p[2]), Vector2(p[1], p[2]), Vector2(p[1], p[3]), Vector2(p[0], p[3])], p[4],
			{"all": p[5], "fog": FOG_W, "light": 0.0})
	# a faint ledge line where R2 and the left tower step back, high in the frame
	b.poly_px([Vector2(906.0, 88.0), Vector2(1300.0, 88.0), Vector2(1300.0, 90.0), Vector2(906.0, 90.0)], 51.96, {"all": "#1b2830", "fog": FOG_W, "light": 0.0})
	b.poly_px([Vector2(150.0, 60.0), Vector2(340.0, 60.0), Vector2(340.0, 62.0), Vector2(150.0, 62.0)], 57.96, {"all": "#1b2830", "fog": FOG_W, "light": 0.0})


## snow piled against the tower feet: flat angular wedges (frontal), a snow line on every
## plinth step, never rounded CG drifts. [u0, u1, height m, depth]
func _drifts(b) -> void:
	var drift := {"all": "#52646a", "fog": 0.8, "light": 0.6}
	for w in [[250.0, 392.0, 0.9, 54.9], [612.0, 796.0, 0.7, 50.3], [796.0, 1000.0, 1.2, 51.85], [1190.0, 1400.0, 1.0, 51.85]]:
		var u0: float = w[0]
		var u1: float = w[1]
		var h: float = w[2]
		var dd: float = w[3]
		var x0: float = (u0 - B.U0) * dd / B.F
		var x1: float = (u1 - B.U0) * dd / B.F
		var ramp: float = minf((x1 - x0) * 0.3, 3.0)
		b.poly(PackedVector3Array([B.Wd(x0 - ramp, 0.0, dd), B.Wd(x1, 0.0, dd), B.Wd(x1, h, dd),
			B.Wd(x0 + ramp * 0.6, h * 0.92, dd)]), drift, Vector3(0, 0, 1))
	# thin snow lines on the plinth steps (their fronts), like the city's lit edge lines
	for s in [[140.0, 362.0, 452.0, 57.6], [130.0, 384.0, 494.0, 57.25], [624.0, 784.0, 500.0, 50.35]]:
		var dd2: float = s[3] - 0.02
		var y: float = y_at(s[2], dd2)
		b.rect_d((s[0] - B.U0) * dd2 / B.F, (s[1] - B.U0) * dd2 / B.F, y - 0.12, y, dd2, {"all": "#66787d", "fog": FOG_W, "light": 0.0})


## sparse lit slits in pairs (the painting's near windows: two narrow panes, dark frame,
## brighter toward the bottom), never a grid
func _windows(b) -> void:
	# windows sit in recessed bays running up into the dark, stacked; all dead but one
	Deco.bay_stack(b, 1160.0, 1192.0, 318.0, 104.0, 150.0, 3, 51.94, 6.0, 5.0, 2, FOG_W, 0, 0.55)  # R2
	Deco.bay_stack(b, 778.0, 804.0, 236.0, 86.0, 124.0, 3, 50.94, 5.0, 4.0, 2, FOG_W)              # R1
	Deco.bay_stack(b, 264.0, 290.0, 184.0, 72.0, 110.0, 3, 57.94, 5.0, 4.0, 2, FOG_W)              # left tower
