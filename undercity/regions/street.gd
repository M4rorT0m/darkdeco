extends RefCounted
## STREET: the snow-covered canyon floor (y = 0). Snow in shadow is the city's lower-haze
## value (#3d4f57 .. #4c5e65): it glows faintly, like the mist, and fades into it with depth.
## Darker near the camera (deep in the shade of the near piers and the wall), lighter toward
## the mist. Frontal bands only: the curb along the tower line and the trodden track the
## walkers keep to are thin horizontal strips, not a modeled road.

const B = preload("res://scripts/builder.gd")

const SNOW := "#4a5c63"


func build(b) -> void:
	var y := 0.0
	b.quad(B.Wd(-700, y, 14.6), B.Wd(700, y, 14.6), B.Wd(700, y, 2900.0), B.Wd(-700, y, 2900.0),
		{"all": SNOW, "dmul": [24.0, 48.0, 0.78, 1.0], "fog": 1.0, "light": 1.0}, Vector3.UP)
	# curb along the tower line: a low step, dark riser + thin snow top (2-3 px)
	b.box_d(-80.0, 80.0, -0.2, 0.16, 45.3, 46.3, {"all": "#1a252b", "front": "#1a252b", "top": "#56686e", "fog": 0.7, "light": 0.5})
	# the trodden track: a soft darker band where people walk (d ~41.5 .. 43.5)
	_band(b, 41.2, 43.8, Color("#2e3e45"), 0.35)
	# deep shade under the foreground wall (a painted band, darkest at the wall)
	_band(b, 24.0, 29.0, Color("#26343a"), 0.45)


## soft frontal band on the snow between depths d0..d1 (opaque in the middle, 0 at the edges)
func _band(b, d0: float, d1: float, col: Color, a: float) -> void:
	var dm: float = (d0 + d1) * 0.5
	var e := Color(col, 0.0)
	var c := Color(col, a)
	for seg in [[d0, dm, e, c], [dm, d1, c, e]]:
		var pts := PackedVector3Array([B.Wd(-200, 0.01, seg[0]), B.Wd(200, 0.01, seg[0]), B.Wd(200, 0.01, seg[1]), B.Wd(-200, 0.01, seg[1])])
		b.overlay_poly(pts, [seg[2], seg[2], seg[3], seg[3]], 1.0, 1.0)
