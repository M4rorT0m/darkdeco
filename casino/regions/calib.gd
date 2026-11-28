extends RefCounted
## CALIB (optional: built only with --only=...,calib): bright wire markers at the anchors of
## casino/regions/kit.gd, to check the lens against the concept. Blend the shot with the concept:
## the rings must lie on the dais steps, the post on the detective, the arch on the arch.

const K = preload("res://casino/regions/kit.gd")

const LINE := "#ff30ff"
const LINE2 := "#30ffff"


func build(b) -> void:
	K.begin(b)
	# dais steps: a ring at the top edge of each step, and the floor ring
	for i in K.DAIS_R.size():
		_ring(b, 0.0, K.D_DAIS, float(K.DAIS_R[i]), K.DAIS_STEP * (i + 1), LINE)
	_ring(b, 0.0, K.D_DAIS, float(K.DAIS_R[0]), 0.0, LINE2)
	# table top (oval: half length TABLE_RX, half width 1.1)
	_ring(b, 0.0, K.D_DAIS, K.TABLE_RX, K.TABLE_TOP, LINE2, 1.1)
	# the detective: a 1.88 m post (hat included) at his feet
	_post(b, K.WALKER, 1.88, LINE)
	# a chair-height post (1.05 m) at the front left of the table, on the platform
	_post(b, Vector3(-1.6, K.DAIS_TOP, -(K.D_DAIS - 1.6)), 1.05, LINE)
	# the great arch (outer edge u 792..1350, semicircle on top) and the slots' feet
	var d: float = K.D_ARCH
	var xl: float = K.xu(792.0, d)
	var xr: float = K.xu(1350.0, d)
	var r: float = (xr - xl) * 0.5
	var y_spring: float = K.yv(279.0, d)
	_seg(b, Vector3(xl, 0.0, -d), Vector3(xl, y_spring, -d), LINE)
	_seg(b, Vector3(xr, 0.0, -d), Vector3(xr, y_spring, -d), LINE)
	for i in 24:
		var a0: float = PI * float(i) / 24.0
		var a1: float = PI * float(i + 1) / 24.0
		_seg(b, Vector3((xl + xr) * 0.5 + cos(a0) * r, y_spring + sin(a0) * r, -d), Vector3((xl + xr) * 0.5 + cos(a1) * r, y_spring + sin(a1) * r, -d), LINE)
	_post(b, Vector3(K.xu(1550.0, K.D_SLOTS), 0.0, -K.D_SLOTS), 2.4, LINE2)
	# the horizon and the axis, far away
	_seg(b, K.P(0.0, K.V0, 300.0), K.P(K.W, K.V0, 300.0), LINE2, 0.25)
	_seg(b, K.P(K.U0, 0.0, 300.0), K.P(K.U0, K.H, 300.0), LINE2, 0.25)


func _ring(b, cx: float, cd: float, r: float, y: float, col: String, rz: float = -1.0) -> void:
	var n := 96
	var rd: float = r if rz < 0.0 else rz
	for i in n:
		var a0: float = TAU * float(i) / n
		var a1: float = TAU * float(i + 1) / n
		_seg(b, Vector3(cx + cos(a0) * r, y, -cd + sin(a0) * rd), Vector3(cx + cos(a1) * r, y, -cd + sin(a1) * rd), col)


func _post(b, feet: Vector3, h: float, col: String) -> void:
	_seg(b, feet, feet + Vector3(0, h, 0), col)
	_seg(b, feet + Vector3(-0.3, 0, 0), feet + Vector3(0.3, 0, 0), col)
	_seg(b, feet + Vector3(-0.3, h, 0), feet + Vector3(0.3, h, 0), col)


## a thin camera-facing line (about 1.5 px wide at the entry pose)
func _seg(b, p: Vector3, q: Vector3, col: String, w_scale: float = 1.0) -> void:
	var mid: Vector3 = (p + q) * 0.5
	var w: float = 1.5 * maxf(-mid.z, 1.0) / K.F * w_scale * (4.0 if w_scale < 1.0 else 1.0)
	var view: Vector3 = (mid - K.CAM).normalized()
	var side: Vector3 = (q - p).cross(view).normalized() * w * 0.5
	b.quad(p - side, q - side, q + side, p + side, K.S(col))
