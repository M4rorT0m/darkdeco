extends RefCounted
## MACHINE: what is left at the bottom of a city built on itself for centuries - a dead pump
## engine standing in the old underpass portal (R2, u ~968-1222, d 51.8), plus the iron of
## the levels above: a big girder truss crossing high over the street (the chains hanging out of
## the darkness are actors/chains.gd - they sway in the draught).
## Flat frontal shapes only: the flywheel is a flat ring with spokes, pipes are bands with
## flange strips. Dark iron (#0f171c .. #141c21), a faint cold rim where the mist catches an
## edge, snow lines on top. No light of its own (the flickering bulb is actors/lamp.gd).

const B = preload("res://scripts/builder.gd")
const Far = preload("res://undercity/regions/far.gd")

const D := 47.0
const FW := 0.45
const IRON := "#11191e"
const IRON2 := "#151e24"
const RIM := "#22313a"
const SNOW := "#5d6f75"

## flywheel: center px, radius px (at D)
const WHEEL_C := Vector2(1062.0, 474.0)
const WHEEL_R := 66.0


static func S(c) -> Dictionary:
	return {"all": c, "fog": FW, "light": 0.0}


static func x(u: float, d: float) -> float:
	return (u - B.U0) * d / B.F


func build(b) -> void:
	_engine(b)
	_wheel(b)
	_pipes(b)
	_overhead(b)


## engine block, base plinth, a lamp bracket stub
func _engine(b) -> void:
	# plinth under everything (snow line on top)
	_block(b, 990.0, 1236.0, 536.0, 553.0, D + 0.4, IRON2)
	# pump housing right of the wheel, stepped top (deco)
	_block(b, 1120.0, 1214.0, 470.0, 537.0, D + 0.2, IRON)
	_block(b, 1132.0, 1202.0, 456.0, 471.0, D + 0.25, IRON)
	# a dead gauge (flat disc) on the housing
	_disc(b, Vector2(1180.0, 492.0), 7.0, D + 0.15, RIM, 14)
	_disc(b, Vector2(1180.0, 492.0), 5.5, D + 0.14, "#0b1115", 14)
	# wheel bearing stand
	_block(b, 1048.0, 1076.0, 474.0, 537.0, D + 0.3, IRON2)


func _block(b, u0: float, u1: float, v0: float, v1: float, d: float, col: String) -> void:
	var a: Vector3 = B.P(u0, v1, d)
	var c: Vector3 = B.P(u1, v0, d)
	b.box_d(a.x, c.x, a.y, c.y, d, d + 1.2, {"all": col, "front": col, "top": SNOW, "left": RIM, "right": RIM, "fog": FW, "light": 0.0})


## flat disc (frontal polygon) at px center c, radius r px, depth d
func _disc(b, c: Vector2, r: float, d: float, col: String, n: int = 32) -> void:
	var pts: Array = []
	for i in n:
		var a: float = TAU * i / n
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	b.poly_px(pts, d, S(col))


## flat ring between radii r0 < r1 (px), angles a0..a1 (rad), as quads
func _ring(b, c: Vector2, r0: float, r1: float, d: float, col: String, a0: float = 0.0, a1: float = TAU, n: int = 48) -> void:
	for i in n:
		var t0: float = lerpf(a0, a1, float(i) / n)
		var t1: float = lerpf(a0, a1, float(i + 1) / n)
		var p0 := c + Vector2(cos(t0), sin(t0)) * r1
		var p1 := c + Vector2(cos(t1), sin(t1)) * r1
		var p2 := c + Vector2(cos(t1), sin(t1)) * r0
		var p3 := c + Vector2(cos(t0), sin(t0)) * r0
		b.poly_px([p0, p1, p2, p3], d, S(col))


## the flywheel: rim, 6 spokes, hub; a cold highlight on the upper-left of the rim and a snow
## line along its top. The dark portal shows between the spokes.
func _wheel(b) -> void:
	var c := WHEEL_C
	var r := WHEEL_R
	_ring(b, c, r * 0.84, r, D, IRON)
	_ring(b, c, r * 0.96, r, D - 0.02, RIM, PI * 1.08, PI * 1.55, 16)          # mist catching the rim
	_ring(b, c, r * 0.985, r * 1.025, D - 0.03, SNOW, PI * 1.32, PI * 1.72, 16)  # snow on top
	for k in 6:
		var a: float = TAU * k / 6.0 + 0.2
		var dirv := Vector2(cos(a), sin(a))
		var nrm := Vector2(-dirv.y, dirv.x) * 2.6
		var p0 := c + dirv * r * 0.16
		var p1 := c + dirv * r * 0.86
		b.poly_px([p0 - nrm, p1 - nrm * 0.7, p1 + nrm * 0.7, p0 + nrm], D + 0.01, S(IRON))
	_disc(b, c, r * 0.17, D - 0.01, IRON2, 20)
	_disc(b, c, r * 0.07, D - 0.02, RIM, 12)


## pipes: one big horizontal run from the housing along R2/R3 to the right edge, one vertical
## pipe rising out of the frame, flange strips every ~60 px, snow on the horizontal one
func _pipes(b) -> void:
	var dh := D + 1.0
	var v0 := 486.0
	var v1 := 500.0
	b.poly_px([Vector2(1210.0, v0), Vector2(1480.0, v0), Vector2(1480.0, v1), Vector2(1210.0, v1)], dh, S(IRON2))
	b.poly_px([Vector2(1210.0, v0 - 1.5), Vector2(1480.0, v0 - 1.5), Vector2(1480.0, v0), Vector2(1210.0, v0)], dh - 0.01, S(SNOW))
	var u := 1240.0
	while u < 1480.0:
		b.poly_px([Vector2(u, v0 - 2.0), Vector2(u + 4.0, v0 - 2.0), Vector2(u + 4.0, v1 + 2.0), Vector2(u, v1 + 2.0)], dh - 0.02, S(RIM))
		u += 62.0
	# vertical pipe out of the housing, up into the dark
	var uu := 1150.0
	var w := 14.0
	b.poly_px([Vector2(uu, -80.0), Vector2(uu + w, -80.0), Vector2(uu + w, 458.0), Vector2(uu, 458.0)], D + 0.3, S(IRON2))
	var v := 80.0
	while v < 450.0:
		b.poly_px([Vector2(uu - 2.0, v), Vector2(uu + w + 2.0, v), Vector2(uu + w + 2.0, v + 4.0), Vector2(uu - 2.0, v + 4.0)], D + 0.28, S(RIM))
		v += 74.0


## the levels above: a big near truss high over the street, chains hanging at several depths
func _overhead(b) -> void:
	# near truss: between the near piers, behind them (d 30), its underside the darkest band
	Far._truss(b, 40.0, 26.0, 30.0, 200.0, 1480.0, 0.15)
	# (the hanging chains are actors/chains.gd: they sway)

