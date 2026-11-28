extends RefCounted
## A closed painted sky and a few distant mass silhouettes. No engine lights, no textures.
const SourceSky = preload("res://regions/sky.gd")
const CENTER := Vector3(0, 0, -120)
const RADIUS := 6000.0
const SEGMENTS := 72
## Uneven cut-paper boundaries, deliberately broad rather than texture/noise.
const CLOUD_EDGE := [0.0, 0.20, 0.46, 0.41, 0.64, 0.60, 0.86, 0.80, 1.0, 0.93, 0.98, 0.69, 0.74, 0.39, 0.25, 0.0]
const CLOUD_LIFT := [0.0, 0.04, 0.03, 0.09, 0.08, 0.18, 0.20, 0.19, 0.30, 0.32, 0.29, 0.38, 0.41, 0.42, 0.49, 0.52]

func build(b) -> void:
	b.fog = 0.0
	b.light = 0.0
	_sky(b)
	_distant_masses(b)

func _sky(b) -> void:
	var source := SourceSky.new()
	var heights: Array[float] = [-6000.0, -1200.0, 0.0]
	var colors: Array[Color] = [Color("#3c5764"), Color("#3c5764"), Color("#405966")]
	# Use the measured original sky's brick-to-mauve-to-slate transition. The source
	# remains untouched; its pixel row becomes an elevation on our closed panorama.
	for row in [344.0, 312.0, 280.0, 248.0, 216.0, 184.0, 152.0, 120.0, 88.0, 56.0, 24.0, -8.0]:
		heights.append(5.2 + (440.0 - row) * 6.0)
		colors.append(source._tone(0, row))
	heights.append(6000.0)
	colors.append(source._tone(0, -8.0))
	for i in SEGMENTS:
		var a := TAU * i / SEGMENTS
		var c := TAU * (i + 1) / SEGMENTS
		var p := CENTER + Vector3(cos(a) * RADIUS, 0, sin(a) * RADIUS)
		var q := CENTER + Vector3(cos(c) * RADIUS, 0, sin(c) * RADIUS)
		var inward := (CENTER * 2.0 - p - q).normalized()
		for j in range(heights.size() - 1):
			var paint := {"all": colors[j], "vgrad": [heights[j], heights[j + 1], colors[j], colors[j + 1], 1.0]}
			b.quad(p + Vector3.UP * heights[j], q + Vector3.UP * heights[j],
				q + Vector3.UP * heights[j + 1], p + Vector3.UP * heights[j + 1], paint, inward)
		b.tri(CENTER + Vector3.DOWN * 6000, p + Vector3.DOWN * 6000, q + Vector3.DOWN * 6000, colors[0], Vector3.UP)
		b.tri(CENTER + Vector3.UP * 6000, p + Vector3.UP * 6000, q + Vector3.UP * 6000, colors[-1], Vector3.DOWN)
	_clouds(b, source)


func _clouds(b, source) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 92041
	# Three broad irregular cloud layers. No identical sine-shaped pills or regular
	# horizontal stripes; darker nested shapes reproduce the original poster tones.
	for band in 3:
		for stroke in 10:
			var angle: float = TAU * stroke / 10.0 + band * 0.19 + rng.randf_range(-0.09, 0.09)
			var span: float = rng.randf_range(0.36, 0.69)
			var base: float = 1540.0 + band * 520.0 + rng.randf_range(-150.0, 120.0)
			var depth: float = rng.randf_range(135.0, 260.0)
			for tone in [1, 2, 4]:
				var radius: float = RADIUS - 40.0 - tone * 3.0
				var shrink: float = 1.0 - tone * 0.11
				var shade := func(p: Vector3, _n: Vector3) -> Color:
					return source._tone(tone, 440.0 - (p.y - 5.2) / 6.0)
				for part in range(CLOUD_EDGE.size() - 1):
					var t := float(part) / float(CLOUD_EDGE.size() - 1)
					var u := float(part + 1) / float(CLOUD_EDGE.size() - 1)
					var a := angle + span * t
					var c := angle + span * u
					var h0: float = depth * CLOUD_EDGE[part]
					var h1: float = depth * CLOUD_EDGE[part + 1]
					var y0: float = base + CLOUD_LIFT[part] * 380.0 + h0 * (1.0 - shrink) * 0.45
					var y1: float = base + CLOUD_LIFT[part + 1] * 380.0 + h1 * (1.0 - shrink) * 0.45
					var p := CENTER + Vector3(cos(a) * radius, y0, sin(a) * radius)
					var q := CENTER + Vector3(cos(c) * radius, y1, sin(c) * radius)
					var normal := Vector3(-cos((a + c) * 0.5), 0, -sin((a + c) * 0.5))
					b.quad(p, q, q + Vector3.UP * h1 * shrink, p + Vector3.UP * h0 * shrink, shade, normal)

func _distant_masses(b) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 24702
	for layer in 3:
		var radius: float = [480.0, 850.0, 1400.0][layer]
		var face: String = ["#283d49", "#314652", "#394e5b"][layer]
		var side: String = ["#304653", "#384f5d", "#3e5462"][layer]
		for index in 16:
			var angle := TAU * float(index) / 16.0 + 0.11 * layer
			var x: float = cos(angle) * radius
			var d: float = 120.0 + sin(angle) * radius
			var width: float = rng.randf_range(24.0, 57.0) * (layer + 1.0)
			var height: float = rng.randf_range(65.0, 150.0) * (layer * 0.8 + 1.0)
			var paint := {"front": face, "back": face, "left": side, "right": side,
				"top": side, "bottom": face, "vgrad": [-260.0, -15.0, "#3c5764", face, 0.8]}
			b.box_d(x - width * 0.5, x + width * 0.5, -350, height, d - width * 0.3, d + width * 0.3, paint)
			b.box_d(x - width * 0.31, x + width * 0.31, height, height + width * 0.34,
				d - width * 0.21, d + width * 0.21, paint)
			b.box_d(x - width * 0.1, x + width * 0.1, height + width * 0.34, height + width * 0.56,
				d - width * 0.11, d + width * 0.11, paint)
