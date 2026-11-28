extends RefCounted
## Throwaway corner set. These are painted vertical flats, not a general-purpose city.
## All coordinates are persistent world coordinates; nothing follows or fades with the camera.
## X points into the NEW canyon, Z runs across its image. Original city is left untouched.
## Palette: STYLE_BIBLE sections 4/6/9; fog and lamp receptivity are zero on new surfaces.

const VIEW := Vector3(25.333, 5.2, -123.293)
const Builder = preload("res://scripts/builder.gd")
const Right = preload("res://regions/right_upper.gd")
const SHELL_R := 9000.0
const SHELL_N := 96
var b

func build(builder) -> void:
	b = builder
	b.fog = 0.0
	b.light = 0.0
	b.view_origin = VIEW
	_shell()
	_far_city()
	_bridges()
	_near_frame()
	_rear_facade()
	_legacy_returns()


## Pixel authoring in the final east-looking frame, with the unchanged city lens.
static func p(u: float, v: float, d: float) -> Vector3:
	return VIEW + Vector3(d, -(v - 440.0) * d / 1000.0, (u - 530.0) * d / 1000.0)


func _rect(u0: float, v0: float, u1: float, v1: float, d: float, shade) -> void:
	b.quad(p(u0, v0, d), p(u1, v0, d), p(u1, v1, d), p(u0, v1, d), shade, Vector3.LEFT)


func _ramp(d: float, v0: float, v1: float, c0: String, c1: String) -> Dictionary:
	return {"all": c0, "fog": 0.0, "light": 0.0,
		"vgrad": [p(0, v0, d).y, p(0, v1, d).y, c0, c1, 1.0]}


## Closed, opaque distant panorama. It sits behind the existing sky and canyon.
## Unlike a changed Environment background, it is real geometry and survives --gap-color.
func _shell() -> void:
	var rows := [-10000.0, -3000.0, 0.0, 900.0, 1500.0, 2200.0, 3200.0, 4500.0, 10000.0]
	var colors := ["#3e5865", "#38525f", "#405a68", "#3e4e5a", "#685d63", "#78555c", "#7f4744", "#7b4441", "#7b4441"]
	for i in SHELL_N:
		var a0 := TAU * float(i) / SHELL_N
		var a1 := TAU * float(i + 1) / SHELL_N
		var q0 := Vector3(cos(a0) * SHELL_R, 0, sin(a0) * SHELL_R)
		var q1 := Vector3(cos(a1) * SHELL_R, 0, sin(a1) * SHELL_R)
		var inward := -(q0 + q1).normalized()
		for j in range(rows.size() - 1):
			var shade := {"all": colors[j], "vgrad": [rows[j], rows[j + 1], colors[j], colors[j + 1], 1.0]}
			b.quad(q0 + Vector3.UP * rows[j], q1 + Vector3.UP * rows[j],
				q1 + Vector3.UP * rows[j + 1], q0 + Vector3.UP * rows[j + 1], shade, inward)
		b.tri(Vector3(0, -10000, 0), q0 + Vector3.DOWN * 10000, q1 + Vector3.DOWN * 10000, "#3e5865", Vector3.UP)
		b.tri(Vector3(0, 10000, 0), q0 + Vector3.UP * 10000, q1 + Vector3.UP * 10000, "#7b4441", Vector3.DOWN)
	# Cut-paper cloud tongues with tapered, broken edges (not straight sky stripes).
	for j in 4:
		var y := 2200.0 + j * 650.0
		for i in range(0, SHELL_N, 4):
			var aa := TAU * float(i) / SHELL_N + 0.027 * j
			var span := 0.18 + float((i + j) % 3) * 0.07
			var radius := SHELL_R - 30.0
			for stroke in 3:
				var rr := radius - stroke * 4.0
				var base := y + stroke * 20.0
				var n := 16
				for k in n:
					var t0 := float(k) / n
					var t1 := float(k + 1) / n
					var a := aa + span * t0
					var z := aa + span * t1
					var lift0 := 150.0 * t0 + sin(t0 * 17.0 + i) * 15.0
					var lift1 := 150.0 * t1 + sin(t1 * 17.0 + i) * 15.0
					var thick0 := pow(sin(PI * t0), 0.7) * (95.0 + 24.0 * j - stroke * 15.0)
					var thick1 := pow(sin(PI * t1), 0.7) * (95.0 + 24.0 * j - stroke * 15.0)
					var q0 := Vector3(cos(a) * rr, base + lift0, sin(a) * rr)
					var q1 := Vector3(cos(z) * rr, base + lift1, sin(z) * rr)
					b.quad(q0, q1, q1 + Vector3.UP * thick1, q0 + Vector3.UP * thick0,
						["#634449", "#603d41", "#5c393d"][stroke])


## Seven bands, with deliberate gaps in the nearer layers. Shafts extend out of frame;
## there are no roof planes. Facets and slit columns are painted on the same flat.
func _far_city() -> void:
	_rect(-650, 325, 2300, 1800, 1600, _ramp(1600, 325, 1200, "#3c5461", "#3e5865"))
	_layer(1450, 31, -550, 2300, 290, 68, 0.92, "#35434f", "#3b5260", 7)
	_layer(875, 26, -500, 2200, 210, 95, 0.70, "#293843", "#384e5b", 13)
	_veil(760, 430, 1500, 0.16)
	_layer(475, 20, -400, 2100, 140, 150, 0.57, "#243642", "#334d5b", 19)
	_veil(400, 440, 1550, 0.13)
	_layer(255, 14, -350, 2050, 95, 190, 0.49, "#233742", "#324957", 29)
	_layer(135, 9, -300, 2000, 200, 260, 0.37, "#1c2c36", "#273b46", 41)
	# A tall off-centre crown rather than a repeated block grid.
	_tower(454, 587, 18, 255, "#1c2c36", "#2e424d", 3, 51)
	_tower(322, 380, 165, 75, "#18262e", "#1c2d36", 2, 61)
	_tower(775, 940, -130, 135, "#18262e", "#21333f", 2, 67)
	# Long pale strips on the large crown, warm only at their feet.
	for i in 4:
		var u := 490.0 + i * 9.0
		_rect(u, 34, u + 4.5, 141, 254.85, _ramp(254.85, 34, 141, "#3f4d55", "#a08066"))


func _layer(d: float, count: int, u0: float, u1: float, top: float, jitter: float,
	fill: float, c0: String, c1: String, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var step := (u1 - u0) / count
	for i in count:
		var u := u0 + i * step + rng.randf_range(-0.15, 0.15) * step
		var w := step * rng.randf_range(fill * 0.7, fill * 1.2)
		var v := top + rng.randf_range(0.0, jitter)
		_tower(u, u + w, v, d, c0, c1, rng.randi_range(1, 3), seed_value + i)


func _tower(u0: float, u1: float, top: float, d: float, c0: String, c1: String, tiers: int, variant: int) -> void:
	var shade := _ramp(d, top, 1100, c0, c1)
	_rect(u0, top, u1, 1600, d, shade)
	var l := u0
	var r := u1
	var v := top
	for k in tiers:
		var inset := (r - l) * (0.13 if (variant + k) % 2 == 0 else 0.2)
		var h := (r - l) * 0.30
		l += inset
		r -= inset
		_rect(l, v - h, r, v + 0.2, d, shade)
		v -= h
	if variant % 3 != 0:
		var center := (l + r) * 0.5
		var hw := maxf(0.65, (u1 - u0) * 0.025)
		var tip := v - (u1 - u0) * (0.7 if variant % 2 == 0 else 0.4)
		b.poly(PackedVector3Array([p(center - hw, v + 0.2, d), p(center, tip, d), p(center + hw, v + 0.2, d)]), shade, Vector3.LEFT)
	# One broad, slightly lighter fin and one darker facet, not extruded detail.
	var fw := (u1 - u0) * 0.09
	_rect(u0 + fw, top + 0.3, u0 + fw * 2.1, 1600, d - 0.04,
		_ramp(d, top, 1100, Color(c0).lightened(0.028).to_html(), Color(c1).lightened(0.018).to_html()))
	_rect(u1 - fw * 2.1, top + 0.3, u1, 1600, d - 0.03,
		_ramp(d, top, 1100, Color(c0).darkened(0.06).to_html(), Color(c1).darkened(0.04).to_html()))
	if variant % 3 == 0:
		_slits((u0 + u1) * 0.5, top + 35.0, d - 0.08, 7, variant)
	if variant % 4 == 1:
		_slits(u0 + (u1 - u0) * 0.62, 600.0 + (variant % 5) * 37.0, d - 0.08, 5, variant + 1)


func _slits(u: float, v: float, d: float, count: int, variant: int) -> void:
	for i in count:
		if (i + variant) % 5 == 0:
			continue
		var y := v + i * 13.0
		for col in 2:
			var x := u + col * 4.5
			_rect(x, y, x + 1.7, y + 7.0, d, _ramp(d, y, y + 7.0, "#4e606c", "#697a84"))


func _veil(d: float, v0: float, v1: float, strength: float) -> void:
	var c0 := Color("#3c5764")
	var c1 := c0
	c0.a = 0.0
	c1.a = strength
	b.overlay_poly(PackedVector3Array([p(-600, v0, d), p(2300, v0, d), p(2300, v1, d), p(-600, v1, d)]), [c0, c0, c1, c1], 1.0, 0.0)


## Thin cross-canyon bands, with open space below instead of roof/deck fields.
func _bridges() -> void:
	for row in [[120.0, 8.0, "#182931"], [310.0, -25.0, "#2a3f4d"]]:
		var d: float = row[0]
		var y: float = row[1]
		var v := 440.0 - 1000.0 * (y - VIEW.y) / d
		_rect(-450, v, 1900, v + 10, d, row[2])
		_rect(-450, v - 1.4, 1900, v, d - 0.01, "#43535b")
		_rect(-450, v - 7, 1900, v - 5.8, d - 0.02, "#1b2a32")
		for i in 70:
			var u := -450.0 + i * 34.0
			_rect(u, v - 7, u + 1.1, v, d - 0.03, "#1b2a32")
		for i in 8:
			var u := -350.0 + i * 320.0
			_rect(u, v + 10, u + 18, 1550, d + 0.05, _ramp(d, v, 1200, String(row[2]), "#253c48"))


func _near_frame() -> void:
	# Left proscenium is an unseen neighbour beyond the corner. It is fully occluded
	# by the original right building in the entry frame.
	_rect(-1200, -900, 215, 2100, 26, "#0e151b")
	_rect(215, -900, 258, 2100, 26.02, _ramp(26.02, 0, 941, "#16232b", "#18252d"))
	for pair in [[96.0, 130.0], [129.0, 635.0]]:
		for col in 2:
			for band in 3:
				var u: float = pair[0] + col * 19.0
				var v: float = pair[1] + band * 51.0
				_rect(u, v, u + 11.0, v + 46.0, 25.94, _ramp(25.94, v, v + 46.0, "#8a5834", "#d08e4d"))


## The city had no reverse facade. This is its only new architectural return: a single
## large north-facing flat plus broad pilasters. Back-face culling hides it at the start.
func _rear_facade() -> void:
	_rear(17.4, 94.0, 90.0, -350.0, 130.0, "#121b22")
	for x in [22.0, 38.0, 53.0, 69.0, 83.0]:
		_rear(x, 94.03, x + 2.1, -350.0, 130.0, {"all": "#26343b", "vgrad": [-80.0, 70.0, "#293a43", "#223139", 1.0]})
	# One painted doorway and its warm lintel. No engine lamp.
	_rear(61.5, 94.06, 65.3, -0.1, 4.4, "#0e151b")
	_rear(62.0, 94.08, 64.8, 0.0, 4.0, {"all": "#a16f4d", "vgrad": [0.0, 4.0, "#d19158", "#8a5834", 1.0]})
	_rear(63.32, 94.10, 63.46, 0.0, 4.0, "#1b262c")
	_rear(62.0, 94.10, 64.8, 2.65, 2.78, "#1b262c")
	_rear(62.1, 94.12, 64.7, 4.16, 4.28, "#e6bb84")
	for k in 2:
		_rear(73.0 + k * 0.85, 94.06, 73.46 + k * 0.85, 9.0, 15.0,
			{"all": "#634635", "vgrad": [9.0, 15.0, "#b88058", "#634635", 1.0]})


func _rear(x0: float, d: float, x1: float, y0: float, y1: float, shade) -> void:
	b.quad(Vector3(x0, y0, -d), Vector3(x1, y0, -d), Vector3(x1, y1, -d), Vector3(x0, y1, -d), shade, Vector3.FORWARD)


## Original city facades meet in the entry image, but are tens of metres apart in space.
## These side returns lie on the entry camera's rays: edge-on at entry, real walls in yaw.
## The most visible opening is between the stair recess at d93 and wall x23.6 at d61.5.
func _legacy_returns() -> void:
	_ray_wall(914.0, 23.6 / 0.384, 94.0, -100.0, 150.0, "#121b22")
	# Back the recess above the landing as well: the lower rail camera can see a
	# narrow wedge between the old cantilever and the upper return. Hidden at entry.
	b.quad(Vector3(16.7, 5.8, -94), Vector3(100, 5.8, -94),
		Vector3(100, 180, -94), Vector3(16.7, 180, -94), "#121b22", Vector3.BACK)
	# Complete the upper building behind its unaltered painted front. The source profile
	# is reused geometrically, with no front cap; all new edges run along entry rays.
	var original := Right.new()
	var normal := Vector3(-1.0, 0.0, 0.3475).normalized()
	var rc: Dictionary = original.plane(normal, Builder.P(961.5, 440.0, 50.0))
	var rb: Dictionary = original.shifted(rc, 2.7)
	var profile := [Vector2(706, -150), Vector2(1062, -150), Vector2(1062, 140), Vector2(961.6, 140),
		Vector2(961.6, Right.cant_top(961.6) + 12), Vector2(706, Right.cant_top(706) + 12)]
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for uv in profile:
		var q: Vector3 = original.hit(rb, uv.x, uv.y)
		front.append(q)
		back.append(Builder.CAM + (q - Builder.CAM) * (94.0 / -q.z))
	b.loft(front, back, "#111a21", false)
	b.poly(back, "#121b22", Vector3.FORWARD)


func _ray_wall(u: float, d0: float, d1: float, y0: float, y1: float, color: String) -> void:
	var k := (u - Builder.U0) / Builder.F
	b.quad(Vector3(k * d0, y0, -d0), Vector3(k * d1, y0, -d1),
		Vector3(k * d1, y1, -d1), Vector3(k * d0, y1, -d0), color, Vector3(-1, 0, -k).normalized())
