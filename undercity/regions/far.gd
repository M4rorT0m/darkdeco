extends RefCounted
## FAR: the canyon beyond the street, seen through the gap (u ~340-640), built like the city's
## chasm: many tower bases in LAYERS at discrete depths, each layer lighter and bluer in the
## mist, with clear haze between them (separation). Every tower:
##   * front face dark, lit side face toward the vanishing point (the city's facet shading),
##   * vertical fins / a recessed center on the wider ones,
##   * a stepped art-deco crown when it ends inside the frame (+ a spire on a few),
##   * short columns of tiny lit slits (2-3 px, stacked), pale-warm and hazy, a few lit
##     crown streaks - the painting's far windows.
## Crowns in the middle of the gap stop below the top edge, so the dusk sliver shows behind
## them where the sun shaft starts. Thin walkway bands cross overhead.
## Deterministic (fixed seed).

const B = preload("res://scripts/builder.gd")
const Deco = preload("res://undercity/regions/deco.gd")

const DARK := "#131d23"
const LIT := "#1f2f38"
const FIN := "#0f181d"
const SLIT_NEAR := Color("#a88a64")
const SLIT_FAR := Color("#b4a58c")

## hand-placed like the city's chasm: [u0, u1, depth, crown row v (-999 = out of the frame)].
## Nearer layers darker, every tower separated from its neighbours by visible mist.
const TOWERS := [
	# A, d ~95: dark silhouettes framing the gap
	[338.0, 372.0, 95.0, -999.0], [592.0, 628.0, 92.0, -999.0],
	# B, d ~160
	[396.0, 440.0, 160.0, -999.0], [522.0, 566.0, 165.0, -999.0],
	# C, d ~260
	[372.0, 398.0, 260.0, -999.0], [456.0, 506.0, 255.0, -999.0], [566.0, 598.0, 270.0, -999.0],
	# D, d ~420
	[410.0, 448.0, 420.0, -999.0], [500.0, 528.0, 430.0, -999.0], [602.0, 640.0, 410.0, -999.0],
	# E, d ~700
	[350.0, 386.0, 700.0, -999.0], [440.0, 478.0, 690.0, -999.0], [530.0, 572.0, 720.0, -999.0],
	# F, d ~1200: ghosts in the haze
	[388.0, 420.0, 1200.0, -999.0], [478.0, 512.0, 1250.0, -999.0], [570.0, 606.0, 1150.0, -999.0],
]

var rng := RandomNumberGenerator.new()


func build(b) -> void:
	rng.seed = 4242
	for t in TOWERS:
		_tower(b, t[0], t[1], t[2], t[3])
	# the levels above: old girder trusses crossing the canyon [v_top, height px, depth]
	for w in [[150.0, 10.0, 140.0], [96.0, 7.0, 260.0], [250.0, 5.0, 420.0], [60.0, 5.0, 520.0]]:
		_truss(b, w[0], w[1], w[2], 200.0, 760.0)


func _tower(b, u0: float, u1: float, d: float, v_top: float) -> void:
	var x0: float = (u0 - B.U0) * d / B.F
	var x1: float = (u1 - B.U0) * d / B.F
	var t: float = 12.0 + d * 0.04
	var tone: float = rng.randf_range(0.9, 1.1)
	var front := Color(DARK) * tone
	front.a = 1.0
	# haze grows with depth, so every layer separates from the one behind it
	var fw: float = clampf(0.42 + d / 1500.0, 0.0, 1.0)
	var sh := {"all": front, "front": front, "left": LIT, "right": LIT, "top": LIT, "fog": fw, "light": 0.0}
	var y_top: float = 2500.0 if v_top < -900.0 else B.CAM.y - (v_top - B.V0) * d / B.F
	b.box_d(x0, x1, -10.0, y_top, d, d + t, sh)
	var w: float = x1 - x0
	var c: float = (x0 + x1) * 0.5
	var wpx: float = u1 - u0
	# fins / recessed center on wider towers
	if wpx > 34.0:
		var fin := {"all": FIN, "fog": fw, "light": 0.0}
		var k: float = rng.randf_range(0.18, 0.3)
		for f in [k, 1.0 - k]:
			var xf: float = x0 + w * f
			var fh: float = maxf(w * 0.035, 2.0 * d / B.F)
			b.box_d(xf - fh, xf + fh, -10.0, y_top - 0.5, d - 0.3, d, fin)
	# stepped crown (ziggurat) + optional spire
	if v_top > -900.0:
		var step: float = rng.randf_range(10.0, 20.0) * d / B.F
		b.box_d(c - w * 0.32, c + w * 0.32, y_top - 1.0, y_top + step, d + 0.4, d + t - 0.4, sh)
		b.box_d(c - w * 0.13, c + w * 0.13, y_top + step - 1.0, y_top + step * 2.0, d + 0.8, d + t - 0.8, sh)
		if rng.randf() < 0.35:
			b.spire(c, d + t * 0.5, y_top + step * 2.0 - 0.5, w * 0.06, y_top + step * (3.5 + rng.randf() * 2.5), sh)
		if rng.randf() < 0.3:
			# a lit crown streak (vertical warm slit high on the tower)
			var us: float = (u0 + u1) * 0.5 - 1.2
			var vs: float = v_top + rng.randf_range(4.0, 10.0)
			Deco.slits(b, us, vs, 1, 2.4, rng.randf_range(14.0, 26.0), 0.0, d - 0.05, SLIT_NEAR.lerp(SLIT_FAR, clampf(d / 900.0, 0.0, 1.0)))
	# window slit columns: short stacks of tiny slits, sparse
	var ncol: int = 1 if rng.randf() < 0.3 else 0   # abandoned: a rare far light
	var col: Color = SLIT_NEAR.lerp(SLIT_FAR, clampf((d - 100.0) / 800.0, 0.0, 1.0))
	var sw: float = clampf(2.6 - d / 600.0, 1.4, 2.6)
	var vmin: float = maxf(v_top + 25.0, 40.0) if v_top > -900.0 else 40.0
	for i in ncol:
		var us2: float = rng.randf_range(u0 + 3.0, u1 - 3.0 - sw)
		var vs2: float = rng.randf_range(vmin, 470.0)
		Deco.slits(b, us2, vs2, rng.randi_range(2, 4), sw, rng.randf_range(4.0, 8.0), rng.randf_range(3.0, 7.0), d - 0.05, col)


## a girder truss seen side-on: top and bottom chords, an X lattice between them. px, depth d
static func _truss(b, v0: float, h: float, d: float, u0: float, u1: float, fw: float = -1.0) -> void:
	if fw < 0.0:
		fw = clampf(0.42 + d / 1500.0, 0.0, 1.0)
	var sh := {"all": "#0e161b", "fog": fw, "light": 0.0}
	var t: float = maxf(h * 0.16, 1.2)
	b.poly_px([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v0 + t), Vector2(u0, v0 + t)], d, sh)
	b.poly_px([Vector2(u0, v0 + h - t), Vector2(u1, v0 + h - t), Vector2(u1, v0 + h), Vector2(u0, v0 + h)], d, sh)
	var lw: float = maxf(t * 0.6, 1.0)
	var u: float = u0
	var down := true
	while u < u1:
		var a := Vector2(u, v0 + t) if down else Vector2(u, v0 + h - t)
		var c := Vector2(u + h, v0 + h - t) if down else Vector2(u + h, v0 + t)
		b.poly_px([a, a + Vector2(lw, 0), c + Vector2(lw, 0), c], d - 0.01, sh)
		u += h
		down = not down
