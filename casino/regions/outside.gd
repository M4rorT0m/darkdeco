extends RefCounted
## OUTSIDE: the night city behind ALL tall windows of the hall (the big window of the left
## bay, the pointed windows of the far zone). The same city as scene 1, but as the concept
## shows it through its windows: blue-slate towers with setback crowns and spires on a teal
## haze, no red. Flat frontal silhouettes in four layers (d 270 / 315 / 360 / 400), each
## lighter and more teal than the one in front, every tower dissolving into the haze toward
## its foot; a haze backdrop behind them (d 412) and along both sides. A few tiny pale slits.
## The towers the concept shows in its windows are traced (HEROES); the rest is a
## deterministic skyline (fixed seed). Colors are final, sampled from the concept's windows.

const K = preload("res://casino/regions/kit.gd")

const X0 := -109.5
const X1 := 89.5
const D_SKY := 412.0
const Y_SKY := 80.0

## the haze backdrop, final color by height (m): sampled down the concept's left window
const SKY := [[0.0, "#3c5360"], [20.0, "#405864"], [35.0, "#445c69"], [50.0, "#48626e"], [57.7, "#455e6b"],
	[62.0, "#415b68"], [66.5, "#3b5461"], [73.0, "#364e5b"], [80.0, "#324956"]]
const HAZE := Color("#3e5662")

## [depth, tower color, lowest / highest crown (m)]
const LAYERS := [
	[400.0, "#344b58", 18.0, 46.0],
	[360.0, "#2f4552", 16.0, 42.0],
	[315.0, "#293d49", 14.0, 36.0],
	[270.0, "#22343f", 12.0, 30.0],
]

## Every tower dissolves into the haze toward its foot: all haze below fade[0], its own tone
## above fade[1] (m). Behind the left bay the haze stands high (the concept's towers there
## are gone from a third down); behind the far windows on the right it lies low.
const FADE_L := [14.0, 34.0]
const FADE_R := [9.0, 22.0]

## The towers the concept shows (entry frame), traced: [center column u, depth, color,
## [[row v, half width px], ...] top to bottom]; below the last row the body runs to the ground.
const HEROES := [
	# the tall one in the left bay's window: needle, tapered crown, two shoulders
	[616.3, 300.0, "#22343f", [[8.0, 0.4], [50.0, 1.0], [56.0, 2.2], [64.0, 3.2], [72.0, 4.2], [80.0, 6.0], [88.0, 8.3],
		[94.0, 8.8], [95.0, 12.3], [103.0, 12.8], [104.0, 14.3]]],
	# its two neighbours, farther and hazier, with pyramid crowns
	[590.0, 345.0, "#2a3f4b", [[104.0, 0.4], [120.0, 1.6], [136.0, 5.0], [144.0, 6.0], [152.0, 8.0], [160.0, 10.0]]],
	[671.5, 345.0, "#2b404c", [[186.0, 0.4], [200.0, 1.2], [208.0, 3.0], [216.0, 5.0], [224.0, 7.0], [240.0, 10.0]]],
	[640.0, 380.0, "#2e4450", [[150.0, 3.0], [152.0, 4.5], [174.0, 4.5], [176.0, 9.0]]],
	# the spire in the right far window
	[1306.0, 330.0, "#263944", [[296.0, 0.4], [318.0, 1.0], [322.0, 3.0], [338.0, 3.6], [340.0, 6.0], [362.0, 6.5]]],
]

const SLIT := Color("#a98a66")

var rng := RandomNumberGenerator.new()


func build(b) -> void:
	K.begin(b)
	rng.seed = 5150
	_sky(b)
	for l in LAYERS:
		_layer(b, float(l[0]), Color(String(l[1])), float(l[2]), float(l[3]))
	for h in HEROES:
		_hero(b, float(h[0]), float(h[1]), Color(String(h[2])), h[3])
	# the tall tower's lit slits (the concept's few warm windows)
	for q in [[613.6, 139.0, 150.0], [617.6, 139.0, 150.0], [613.6, 155.0, 167.0], [617.6, 155.0, 167.0], [618.5, 190.0, 199.0]]:
		K.rpx(b, float(q[0]) - 0.7, float(q[1]), float(q[0]) + 0.7, float(q[2]), 299.9, K.S("#b28a5c"))


func _sky(b) -> void:
	var sh := func(p: Vector3, _n: Vector3) -> Color: return K.ramp(p.y, SKY)
	for j in SKY.size() - 1:
		var ya: float = SKY[j][0]
		var yb: float = SKY[j + 1][0]
		b.quad(Vector3(X0, ya, -D_SKY), Vector3(X1, ya, -D_SKY), Vector3(X1, yb, -D_SKY), Vector3(X0, yb, -D_SKY), sh, Vector3(0, 0, 1))
		# the haze closes the view on both sides too (windows seen at an angle)
		b.quad(Vector3(X0, ya, -150.0), Vector3(X0, ya, -D_SKY), Vector3(X0, yb, -D_SKY), Vector3(X0, yb, -150.0), sh, Vector3(1, 0, 0))
		b.quad(Vector3(X1, ya, -150.0), Vector3(X1, ya, -D_SKY), Vector3(X1, yb, -D_SKY), Vector3(X1, yb, -150.0), sh, Vector3(-1, 0, 0))
	# ... and above (the rail camera looks up through the left bay's window past the backdrop's
	# top edge): a haze lid just under the shell's ceiling, in the backdrop's top tone
	var yt: float = Y_SKY - 0.1
	b.quad(Vector3(X0, yt, -150.0), Vector3(X1, yt, -150.0), Vector3(X1, yt, -D_SKY), Vector3(X0, yt, -D_SKY), K.S(String(SKY[SKY.size() - 1][1])), Vector3(0, -1, 0))


## 0 = the part of the city behind the left bay's big window (seen from the rail: x / d below
## about -0.11), 1 = everywhere else (behind the far zone's windows)
static func _zone(x: float, d: float) -> float:
	return smoothstep(-0.115, -0.095, x / d)


## the foot fade there: the haze stands high behind the left bay, low elsewhere
static func _fade(x: float, d: float) -> Array:
	var k: float = _zone(x, d)
	return [lerpf(FADE_L[0], FADE_R[0], k), lerpf(FADE_L[1], FADE_R[1], k)]


## one layer of towers across the whole width
func _layer(b, d: float, col: Color, y_lo: float, y_hi: float) -> void:
	var x: float = X0 + rng.randf_range(0.0, 4.0)
	while x < X1 - 3.0:
		var w: float = rng.randf_range(3.0, 6.5)
		var top: float = rng.randf_range(y_lo, y_hi)
		var gap: float = rng.randf_range(1.0, 5.5)
		# the skyline rises behind the left bay's window (a dense far mass, as the concept
		# shows it) and stays low behind the far windows on the right
		if _zone(x, d) < 0.5:
			top = top * 1.15 + (6.0 if d > 350.0 else 0.0)
			gap *= 0.3 if d > 350.0 else 0.8
		else:
			top *= 0.56
		var tone: float = rng.randf_range(0.95, 1.05)
		var c := Color(col.r * tone, col.g * tone, col.b * tone)
		_tower(b, x + w * 0.5, d, w, top, c, rng.randi_range(1, 3), rng.randf() < 0.45)
		x += w + gap


## A tower silhouette: body, up to three setback tiers, an optional needle. y_tip is the top
## of the whole thing. One flat tone, fading into the haze toward its foot.
func _tower(b, xc: float, d: float, w: float, y_tip: float, col: Color, tiers: int, spire: bool) -> void:
	var fd: Array = _fade(xc, d)
	# the crown takes the top quarter or so
	var crown: float = y_tip * rng.randf_range(0.2, 0.32)
	var needle: float = crown * (0.45 if spire else 0.0)
	var step: float = (crown - needle) / float(tiers)
	var y_body: float = y_tip - crown
	_trap(b, xc, d, w * 0.5, w * 0.5, 0.0, y_body, col, fd)
	var ww: float = w
	var y: float = y_body
	for i in tiers:
		ww *= 0.68
		_trap(b, xc, d, ww * 0.5, ww * 0.5, y, y + step, col, fd)
		y += step
	if spire:
		var hw: float = maxf(ww * 0.22, 0.12)
		_trap(b, xc, d, hw, hw * 0.25, y, y_tip, col, fd)
	# a rare short column of tiny pale slits
	if rng.randf() < 0.3 and w > 3.4:
		var sx: float = xc + rng.randf_range(-0.3, 0.3) * w
		var sy: float = rng.randf_range(0.45, 0.8) * y_body
		var sc: Color = SLIT.lerp(col, clampf((d - 270.0) / 220.0, 0.0, 0.6))
		for k in rng.randi_range(1, 3):
			if sy > float(fd[0]) + 4.0:
				b.quad(Vector3(sx - 0.14, sy, -(d - 0.05)), Vector3(sx + 0.14, sy, -(d - 0.05)), Vector3(sx + 0.14, sy + 1.3, -(d - 0.05)), Vector3(sx - 0.14, sy + 1.3, -(d - 0.05)), K.S(sc), Vector3(0, 0, 1))
			sy -= 2.1


## a traced tower: profile rows in concept px (entry frame) at depth d, body to the ground
func _hero(b, uc: float, d: float, col: Color, rows: Array) -> void:
	var xc: float = K.xu(uc, d)
	var fd: Array = _fade(xc, d)
	var k: float = d / K.F
	for i in rows.size() - 1:
		_trap(b, xc, d, float(rows[i + 1][1]) * k, float(rows[i][1]) * k, K.yv(float(rows[i + 1][0]), d), K.yv(float(rows[i][0]), d), col, fd)
	var last: Array = rows[rows.size() - 1]
	_trap(b, xc, d, float(last[1]) * k, float(last[1]) * k, 0.0, K.yv(float(last[0]), d), col, fd)


## frontal trapezoid around xc: half width hw0 at y0 (bottom), hw1 at y1 (top), tone col
## fading into the haze toward the ground; split at the two fade heights (exact gradient)
func _trap(b, xc: float, d: float, hw0: float, hw1: float, y0: float, y1: float, col: Color, fd: Array) -> void:
	if y1 - y0 < 0.01:
		return
	var lo: float = fd[0]
	var hi: float = fd[1]
	var sh := func(p: Vector3, _n: Vector3) -> Color:
		return HAZE.lerp(col, clampf((p.y - lo) / (hi - lo), 0.0, 1.0))
	var cuts: Array = [y0]
	for yc in [lo, hi]:
		if yc > y0 + 0.05 and yc < y1 - 0.05:
			cuts.append(yc)
	cuts.append(y1)
	for j in cuts.size() - 1:
		var ya: float = cuts[j]
		var yb: float = cuts[j + 1]
		var ha: float = lerpf(hw0, hw1, (ya - y0) / (y1 - y0))
		var hb: float = lerpf(hw0, hw1, (yb - y0) / (y1 - y0))
		b.quad(Vector3(xc - ha, ya, -d), Vector3(xc + ha, ya, -d), Vector3(xc + hb, yb, -d), Vector3(xc - hb, yb, -d), sh, Vector3(0, 0, 1))
