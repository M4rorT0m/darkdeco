extends RefCounted
## PORTAL: the doorway we look through, 2.5 m from the camera: the near black frame of the
## view (the city's near piers / the undercity's black slabs). A stepped art-deco portal: an
## outer frame (nearer, wider opening) and the door frame itself, each nearly black, with the
## jamb's inner face showing as a narrow strip that catches the room's warm light, and a thin
## light line on the inner edges. Colors final.

const B = preload("res://scripts/builder.gd")
const K = preload("res://interior/regions/kit.gd")

## [depth front, depth back, opening u left, u right, v top, front color]
const STEPS := [
	[2.52, 2.57, 112.0, 1568.0, 124.0, "#0b1115"],
	[2.6, 2.65, 150.0, 1530.0, 160.0, "#0f171c"],
]


func build(b) -> void:
	for s in STEPS:
		_frame(b, s[0], s[1], s[2], s[3], s[4], s[5])
	# a thin light line along the inner edge of the door frame (the edge catches the lamp)
	var s1: Array = STEPS[1]
	var d: float = s1[0] - 0.004
	K.rpx(b, s1[2] - 2.0, s1[4] - 2.0, s1[2], 1200.0, d, K.S("#26302f"))
	K.rpx(b, s1[3], s1[4] - 2.0, s1[3] + 2.0, 1200.0, d, K.S("#2e3534"))
	K.rpx(b, s1[2] - 2.0, s1[4] - 2.0, s1[3] + 2.0, s1[4], d, K.S("#1d2526"))
	_deco(b, s1)


## art-deco detail on the door frame: stepped corbels in the opening's top corners (each step
## edged with a thin light line) and three flutes down each jamb front
func _deco(b, s1: Array) -> void:
	var d: float = s1[0] - 0.006
	var ul: float = s1[2]
	var ur: float = s1[3]
	var vt: float = s1[4]
	var col := K.S("#0f171c")
	var edge := K.S("#26302f")
	for st in [[70.0, 0.0, 26.0], [40.0, 26.0, 50.0], [18.0, 50.0, 70.0]]:
		var w: float = st[0]
		var v0: float = vt + float(st[1])
		var v1: float = vt + float(st[2])
		K.rpx(b, ul - 2.0, v0 - 1.0, ul + w, v1, d, col)
		K.rpx(b, ur - w, v0 - 1.0, ur + 2.0, v1, d, col)
		K.rpx(b, ul, v1, ul + w, v1 + 1.6, d - 0.001, edge)
		K.rpx(b, ur - w, v1, ur, v1 + 1.6, d - 0.001, edge)
		K.rpx(b, ul + w, v0, ul + w + 1.6, v1 + 1.6, d - 0.001, edge)
		K.rpx(b, ur - w - 1.6, v0, ur - w, v1 + 1.6, d - 0.001, edge)
	for k in [12.0, 22.0, 32.0]:
		K.rpx(b, ul - k - 1.5, vt - 30.0, ul - k, 1200.0, d, K.S("#131c21"))
		K.rpx(b, ur + k, vt - 30.0, ur + k + 1.5, 1200.0, d, K.S("#131c21"))


func _frame(b, d0: float, d1: float, u0: float, u1: float, v0: float, col: String) -> void:
	var xl: float = K.xu(u0, d0)
	var xr: float = K.xu(u1, d0)
	var yt: float = K.yv(v0, d0)
	var lo := -6.0
	var hi := 14.0
	# left jamb: its inner face (faces +X) is a narrow strip
	var jl := {"all": col, "front": col, "right": "#1a2224", "fog": 0.0, "light": 0.0}
	b.box_d(-12.0, xl, lo, hi, d0, d1, jl)
	# right jamb: its inner face (faces -X)
	var jr := {"all": col, "front": col, "left": "#1c2426", "fog": 0.0, "light": 0.0}
	b.box_d(xr, 12.0, lo, hi, d0, d1, jr)
	# lintel: its underside (faces down) seen as a thin dark band
	b.box_d(-12.0, 12.0, yt, hi, d0, d1, {"all": col, "front": col, "bottom": "#121a1e", "fog": 0.0, "light": 0.0})
