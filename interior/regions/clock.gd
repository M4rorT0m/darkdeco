extends RefCounted
## CLOCK: a simple flat 2D cuckoo clock on the back wall (centered u 580, d 8; 1 px = 8 mm).
## Chalet roof, the little cuckoo door in the gable, a cream dial whose hands stopped at
## 11:50, two chains with pine-cone weights. Built only from frontal polygons, lit from the
## right (the table lamp): a thin warm edge on the right / top edges. The pendulum swings
## (interior/actors/pendulum.gd).

const B = preload("res://scripts/builder.gd")
const K = preload("res://interior/regions/kit.gd")

const SHIFT_U := 120.0    ## the clock is drawn at u 580 and the region node is moved right
const CU := 580.0         ## center column (before the shift)
const D := K.D_BACK - 0.02
const DIAL := Vector2(580.0, 366.0)
const DIAL_R := 15.0
const PIVOT_V := 398.0     ## pendulum pivot (actor)

const WOOD := "#2e1e14"
const WOOD_DK := "#1c120c"
const EDGE := "#6e4b2e"


func build(b) -> void:
	b.root.position.x = SHIFT_U * D / B.F
	var d := D
	# carved back board (a little wider than the case, darker)
	b.poly_px([Vector2(549, 340), Vector2(611, 340), Vector2(611, 404), Vector2(600, 412), Vector2(560, 412), Vector2(549, 404)], d + 0.006, K.S(WOOD_DK))
	# case
	K.rpx(b, 554.0, 338.0, 606.0, 400.0, d, K.S(WOOD))
	K.rpx(b, 604.0, 338.0, 606.0, 400.0, d - 0.001, K.S(EDGE))      # lit right edge
	# roof: two slabs meeting at the ridge, big eaves, lit upper edge on the right slab
	b.poly_px([Vector2(540, 344), Vector2(580, 304), Vector2(583, 307), Vector2(546, 346)], d - 0.003, K.S(WOOD_DK))
	b.poly_px([Vector2(580, 304), Vector2(620, 344), Vector2(614, 346), Vector2(577, 307)], d - 0.003, K.S("#3a2618"))
	b.poly_px([Vector2(580, 303), Vector2(621, 343.5), Vector2(619.5, 345), Vector2(579.2, 305)], d - 0.004, K.S(EDGE))
	# gable + cuckoo door (closed, a dark little arch)
	b.poly_px([Vector2(556, 338), Vector2(580, 314), Vector2(604, 338)], d - 0.002, K.S("#24170f"))
	b.poly_px([Vector2(575, 336), Vector2(575, 326), Vector2(577, 322.5), Vector2(580, 321.5), Vector2(583, 322.5), Vector2(585, 326), Vector2(585, 336)], d - 0.003, K.S("#0e0906"))
	# finial on the ridge
	b.poly_px([Vector2(580, 296), Vector2(583, 300), Vector2(580, 304), Vector2(577, 300)], d - 0.004, K.S(WOOD))
	# dial: dark rim, cream face (lit), 12 tick marks, hands at 11:50
	_disc(b, DIAL, DIAL_R + 2.5, d - 0.003, "#140d08")
	_disc(b, DIAL, DIAL_R, d - 0.004, "#c4ae88")
	for i in 12:
		var a: float = TAU * i / 12.0
		var p0: Vector2 = DIAL + Vector2(sin(a), -cos(a)) * (DIAL_R - 3.0)
		var p1: Vector2 = DIAL + Vector2(sin(a), -cos(a)) * (DIAL_R - 0.8)
		_bar(b, p0, p1, 0.9, d - 0.005, "#5a4430")
	_bar(b, DIAL, DIAL + _hand(11.0 * 30.0 + 25.0, 8.5), 1.6, d - 0.006, "#120b06")   # hour hand
	_bar(b, DIAL, DIAL + _hand(300.0, 13.0), 1.1, d - 0.006, "#120b06")               # minute hand
	_disc(b, DIAL, 1.6, d - 0.007, "#120b06")
	# bottom carving
	b.poly_px([Vector2(558, 400), Vector2(602, 400), Vector2(594, 408), Vector2(566, 408)], d - 0.001, K.S(WOOD_DK))
	# chains and pine-cone weights (left one hangs lower: the clock was wound a while ago)
	for c in [[566.0, 478.0], [594.0, 506.0]]:
		var u: float = c[0]
		var v_end: float = c[1]
		K.rpx(b, u - 0.6, 404.0, u + 0.6, v_end, d - 0.004, K.S("#5f5240"))
		_cone(b, u, v_end, d - 0.005)


static func _hand(deg: float, r: float) -> Vector2:
	var a: float = deg_to_rad(deg)
	return Vector2(sin(a), -cos(a)) * r


func _disc(b, c: Vector2, r: float, d: float, col: String) -> void:
	var pts: Array = []
	for i in 28:
		var a: float = TAU * i / 28.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	b.poly_px(pts, d, K.S(col))


## a thin bar between two px points
func _bar(b, p0: Vector2, p1: Vector2, w: float, d: float, col: String) -> void:
	var t: Vector2 = (p1 - p0).normalized()
	var n := Vector2(-t.y, t.x) * w * 0.5
	b.poly_px([p0 + n, p1 + n, p1 - n, p0 - n], d, K.S(col))


## pine-cone weight: an elongated hexagon hanging from its chain, a lit right flank
func _cone(b, u: float, v: float, d: float) -> void:
	b.poly_px([Vector2(u - 3, v), Vector2(u + 3, v), Vector2(u + 5, v + 6), Vector2(u + 4.5, v + 20),
		Vector2(u, v + 25), Vector2(u - 4.5, v + 20), Vector2(u - 5, v + 6)], d, K.S("#24170e"))
	b.poly_px([Vector2(u + 1.5, v + 2), Vector2(u + 3, v), Vector2(u + 5, v + 6), Vector2(u + 4.5, v + 20),
		Vector2(u + 2.5, v + 22)], d - 0.001, K.S("#5a3c24"))
	for k in [7.0, 12.0, 17.0]:
		K.rpx(b, u - 4.0, v + k, u + 4.0, v + k + 0.9, d - 0.002, K.S("#140c07"))
