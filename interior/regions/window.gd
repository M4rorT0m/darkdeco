extends RefCounted
## WINDOW: the sash window in the back wall (u 1000..1290, v 290..560). Dark frame and bars
## set in the middle of the wall's thickness, the roller shade pulled a quarter down (Hopper's
## half-drawn blinds; it catches the lamp, a pale warm panel), a sill board with a lit top
## edge, a faint cool sheen on the glass.

const B = preload("res://scripts/builder.gd")
const K = preload("res://interior/regions/kit.gd")

const SHADE_V := 326.0      ## bottom of the roller shade (px at the back wall)


func build(b) -> void:
	var d := K.D_BACK + 0.1
	var x0: float = K.xu(K.WIN_U[0], K.D_BACK)
	var x1: float = K.xu(K.WIN_U[1], K.D_BACK)
	var y1: float = K.yv(K.WIN_V[0], K.D_BACK)
	var y0: float = K.yv(K.WIN_V[1], K.D_BACK)
	var fr := K.S("#0c1215")
	var t := 0.055
	# outer frame
	b.rect_d(x0 - 0.01, x1 + 0.01, y0 - 0.01, y0 + t, d, fr)
	b.rect_d(x0 - 0.01, x1 + 0.01, y1 - t, y1 + 0.01, d, fr)
	b.rect_d(x0 - 0.01, x0 + t, y0, y1, d, fr)
	b.rect_d(x1 - t, x1 + 0.01, y0, y1, d, fr)
	# meeting rail (two sashes) and the center bar; thin deco glazing bars in the top sash
	var ym: float = (y0 + y1) * 0.5
	b.rect_d(x0, x1, ym - 0.035, ym + 0.035, d - 0.01, fr)
	var xm: float = (x0 + x1) * 0.5
	b.rect_d(xm - 0.022, xm + 0.022, y0, y1, d - 0.012, fr)
	for f in [0.25, 0.75]:
		var xb: float = lerpf(x0, x1, f)
		b.rect_d(xb - 0.01, xb + 0.01, ym, y1, d - 0.011, fr)
	# glass sheen: a faint cool diagonal band over the lower sash
	var c := Color("#9fb6bb")
	var g := d - 0.02
	var pts := PackedVector3Array([B.Wd(x0 + 0.3, y0, g), B.Wd(x0 + 0.75, y0, g), B.Wd(x0 + 1.25, ym, g), B.Wd(x0 + 0.8, ym, g)])
	b.overlay_poly(pts, [Color(c, 0.03), Color(c, 0.03), Color(c, 0.0), Color(c, 0.0)], 1.0, 0.0)
	_shade(b, x0, x1, y1)
	_sill(b, x0, x1, y0)


## the roller shade inside the frame: a flat pale panel, lighter low down, a dark bottom
## rail, the small pull ring
func _shade(b, x0: float, x1: float, y1: float) -> void:
	var d := K.D_BACK + 0.04
	var yb: float = K.yv(SHADE_V, K.D_BACK)
	b.rect_d(x0 + 0.03, x1 - 0.03, yb, y1, d,
		{"all": "#4c4237", "vgrad": [yb, y1, Color("#5a4c3d"), Color("#2f2a25"), 1.0], "fog": 0.0, "light": 0.0})
	b.rect_d(x0 + 0.02, x1 - 0.02, yb - 0.03, yb + 0.01, d - 0.01, K.S("#1a1613"))
	var xc: float = (x0 + x1) * 0.5
	b.rect_d(xc - 0.004, xc + 0.004, yb - 0.1, yb - 0.03, d - 0.012, K.S("#1a1613"))
	var ring := PackedVector3Array()
	for i in 12:
		var a: float = TAU * i / 12.0
		ring.append(B.Wd(xc + 0.022 * cos(a), yb - 0.12 + 0.022 * sin(a), d - 0.013))
	b.poly(ring, K.S("#6a5a47"), Vector3(0, 0, 1))


## sill board proud of the wall, its top lit by the lamp
func _sill(b, x0: float, x1: float, y0: float) -> void:
	var d := K.D_BACK
	b.box_d(x0 - 0.1, x1 + 0.1, y0 - 0.06, y0, d - 0.08, d + 0.02,
		{"all": "#151c1d", "front": "#151c1d", "top": "#6a5d4c", "bottom": "#0b1012", "fog": 0.0, "light": 0.0})
