extends RefCounted
## MIST: the haze rising from the canyon floor. Soft frontal sheets between the depth layers,
## opaque-ish at street level and fading out upward, so every layer's foot dissolves into the
## glowing mist (the painting's chasm haze brightens toward the bottom). Painted overlays,
## colors final.

const B = preload("res://scripts/builder.gd")

const MIST := Color("#4b6974")


func build(b) -> void:
	# [depth, height of the fade (m), opacity at the ground]
	for s in [[47.0, 7.0, 0.30], [100.0, 16.0, 0.3], [200.0, 32.0, 0.35], [400.0, 60.0, 0.4], [800.0, 120.0, 0.5]]:
		_sheet(b, s[0], s[1], s[2])


func _sheet(b, d: float, h: float, a: float) -> void:
	var x0: float = -2.0 * d
	var x1: float = 2.0 * d
	var c0 := Color(MIST, a)
	var c1 := Color(MIST, 0.0)
	var mid := Color(MIST, a * 0.45)
	var pts := PackedVector3Array([B.Wd(x0, -2.0, d), B.Wd(x1, -2.0, d), B.Wd(x1, h * 0.4, d), B.Wd(x0, h * 0.4, d)])
	b.overlay_poly(pts, [c0, c0, mid, mid], 1.0, 0.0)
	pts = PackedVector3Array([B.Wd(x0, h * 0.4, d), B.Wd(x1, h * 0.4, d), B.Wd(x1, h, d), B.Wd(x0, h, d)])
	b.overlay_poly(pts, [mid, mid, c1, c1], 1.0, 0.0)
