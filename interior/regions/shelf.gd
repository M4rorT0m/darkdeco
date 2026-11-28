extends RefCounted
## SHELF: a tall art-deco bookcase against the back wall, far right (u 1338..1502). Flat
## frontal shapes only: a dark case with a stepped (ziggurat) crown, four open shelves whose
## boards carry a thin lit top edge, a closed cupboard base. The books are slim upright
## rectangles in muted colors (oxblood, teal, ochre, slate, cream), varied in height and width,
## a few with a gilt title band, one leaning, one small lying stack, a small deco vase.
## Dim: far from the lamp, lit a little from the left. Deterministic (fixed seed).

const B = preload("res://scripts/builder.gd")
const K = preload("res://interior/regions/kit.gd")

const D := 7.82            ## case front
const D_BACK := 7.97       ## case back panel (just in front of the wall)
const U0 := 1338.0
const U1 := 1502.0
const V_TOP := 318.0
## shelf boards (top row of each board), the cupboard base below the last
const BOARDS := [390.0, 465.0, 540.0, 615.0]
const BOARD_H := 6.0

const CASE := "#18120f"
const CASE_EDGE := "#3a2a1e"
const INSIDE := "#0c0a09"
const BOOKS := ["#3b2a22", "#4a1f1d", "#22343a", "#5a4a32", "#2b2f36", "#6b5b44", "#1f2a22", "#7d6e54", "#3a3340", "#55301f", "#2d3b33"]


func build(b) -> void:
	var floor_v: float = K.floor_v(D)
	# outer side face (faces -X, toward the room): a dark strip
	var xl: float = K.xu(U0, D)
	b.quad(B.Wd(xl, K.FLOOR, D), B.Wd(xl, K.FLOOR, D_BACK), B.Wd(xl, K.yv(V_TOP, D), D_BACK), B.Wd(xl, K.yv(V_TOP, D), D), K.S("#0d0a08"), Vector3(-1, 0, 0))
	# back panel (the dark inside of the case)
	K.rpx(b, U0, V_TOP, U1, floor_v, D_BACK - 0.005, K.S(INSIDE))
	# case frame: two sides, top, crown steps, base cupboard
	K.rpx(b, U0, V_TOP, U0 + 10.0, floor_v, D, K.S(CASE))
	K.rpx(b, U1 - 10.0, V_TOP, U1, floor_v, D, K.S(CASE))
	K.rpx(b, U0, V_TOP, U1, V_TOP + 12.0, D, K.S(CASE))
	K.rpx(b, U0 + 30.0, V_TOP - 14.0, U1 - 30.0, V_TOP, D, K.S(CASE))
	K.rpx(b, U0 + 58.0, V_TOP - 26.0, U1 - 58.0, V_TOP - 14.0, D, K.S(CASE))
	# lit edges: the left side of each block and the tops of the crown steps
	K.rpx(b, U0, V_TOP, U0 + 2.0, floor_v, D - 0.002, K.S(CASE_EDGE))
	for st in [[U0, U1, V_TOP], [U0 + 30.0, U1 - 30.0, V_TOP - 14.0], [U0 + 58.0, U1 - 58.0, V_TOP - 26.0]]:
		K.rpx(b, st[0], st[2], st[1], st[2] + 1.5, D - 0.002, K.S("#4a382a"))
	# a fluted band on the crown (three thin grooves)
	for k in [-8.0, 0.0, 8.0]:
		var uc: float = (U0 + U1) * 0.5 + k
		K.rpx(b, uc - 0.8, V_TOP - 22.0, uc + 0.8, V_TOP - 4.0, D - 0.003, K.S("#0e0a08"))
	# cupboard base: closed doors with a center seam and two small pulls
	var base_v: float = BOARDS[BOARDS.size() - 1] + BOARD_H
	K.rpx(b, U0, base_v, U1, floor_v, D, K.S("#1c1511"))
	K.rpx(b, (U0 + U1) * 0.5 - 0.7, base_v + 4.0, (U0 + U1) * 0.5 + 0.7, floor_v - 4.0, D - 0.002, K.S("#0c0907"))
	for uu in [(U0 + U1) * 0.5 - 7.0, (U0 + U1) * 0.5 + 5.0]:
		K.rpx(b, uu, base_v + 22.0, uu + 2.0, base_v + 26.0, D - 0.003, K.S("#6a5843"))
	K.rpx(b, U0, floor_v - 5.0, U1, floor_v, D - 0.002, K.S("#0d0a08"))
	# shelf boards with their lit top edge
	for bv in BOARDS:
		K.rpx(b, U0 + 10.0, bv, U1 - 10.0, bv + BOARD_H, D - 0.001, K.S(CASE))
		K.rpx(b, U0 + 10.0, bv, U1 - 10.0, bv + 1.3, D - 0.002, K.S("#4d3a2b"))
	_books(b)


## fill each shelf (row bottom = its board) with books, left to right
func _books(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1937
	var d := D + 0.08
	var tops := [V_TOP + 12.0, BOARDS[0] + BOARD_H, BOARDS[1] + BOARD_H, BOARDS[2] + BOARD_H]
	for row in 4:
		var floor_row: float = BOARDS[row]
		var room: float = floor_row - float(tops[row])
		var u: float = U0 + 12.0
		var end: float = U1 - 12.0
		# one row holds a small lying stack, one a deco vase, one leans its last book
		var stack_at: float = -1.0 if row != 1 else U0 + 92.0
		var vase_at: float = -1.0 if row != 3 else U0 + 100.0
		while u < end - 4.0:
			if stack_at > 0.0 and u >= stack_at:
				u = _stack(b, rng, u, floor_row, d)
				stack_at = -1.0
				continue
			if vase_at > 0.0 and u >= vase_at:
				_vase(b, u + 8.0, floor_row, d)
				u += 26.0
				vase_at = -1.0
				continue
			if rng.randf() < 0.08:
				u += rng.randf_range(4.0, 9.0)   # a gap
				continue
			var w: float = rng.randf_range(4.0, 8.5)
			var h: float = minf(rng.randf_range(room * 0.5, room * 0.82), room - 6.0)
			if u + w > end:
				break
			var col := Color(BOOKS[rng.randi() % BOOKS.size()])
			# the lamp is to the left: books dimmer toward the right of the case
			col = col.darkened(0.25 * (u - U0) / (U1 - U0))
			K.rpx(b, u, floor_row - h, u + w, floor_row, d, K.S(col))
			# spine details: a gilt band, a dark top line
			if rng.randf() < 0.45:
				var gv: float = floor_row - h * rng.randf_range(0.6, 0.8)
				K.rpx(b, u + 0.8, gv, u + w - 0.8, gv + 1.2, d - 0.001, K.S("#8f7a52"))
			K.rpx(b, u, floor_row - h, u + w, floor_row - h + 1.0, d - 0.001, K.S(col.lightened(0.18)))
			u += w + rng.randf_range(0.0, 0.6)
		if row == 2:
			# the last book of this row leans against the case side
			var h2: float = room * 0.7
			b.poly_px([Vector2(end - 20.0, floor_row), Vector2(end - 13.0, floor_row), Vector2(end - 1.0, floor_row - h2 + 3.0), Vector2(end - 8.0, floor_row - h2)], d - 0.01, K.S("#4a1f1d"))


## a small lying stack of three books; returns the next free u
func _stack(b, rng: RandomNumberGenerator, u: float, floor_row: float, d: float) -> float:
	var v: float = floor_row
	for i in 3:
		var w: float = rng.randf_range(24.0, 32.0)
		var t: float = rng.randf_range(4.0, 6.0)
		var c := Color(BOOKS[(i * 4 + 2) % BOOKS.size()])
		K.rpx(b, u + i * 1.5, v - t, u + i * 1.5 + w, v, d, K.S(c))
		K.rpx(b, u + i * 1.5, v - t, u + i * 1.5 + w, v - t + 1.0, d - 0.001, K.S(c.lightened(0.2)))
		v -= t
	return u + 36.0


## a small stepped deco vase (cream, lit left edge)
func _vase(b, u: float, floor_row: float, d: float) -> void:
	b.poly_px([Vector2(u - 5, floor_row), Vector2(u + 5, floor_row), Vector2(u + 7, floor_row - 14), Vector2(u + 4, floor_row - 22),
		Vector2(u + 4, floor_row - 27), Vector2(u - 4, floor_row - 27), Vector2(u - 4, floor_row - 22), Vector2(u - 7, floor_row - 14)], d, K.S("#8c8370"))
	b.poly_px([Vector2(u - 5, floor_row), Vector2(u - 2, floor_row), Vector2(u - 3, floor_row - 22), Vector2(u - 4, floor_row - 27),
		Vector2(u - 4, floor_row - 22), Vector2(u - 7, floor_row - 14)], d - 0.001, K.S("#b0a68e"))
