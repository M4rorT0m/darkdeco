extends "res://lysandre/kit.gd"
## The private court at L6. A long mirror between two pairs of clipped parterres.
## Two broad aisles flank the basin. The gaps beside the doors at z = 0 let
## arriving guests see the falls and walk either way round the pool.
## The continuous roof and its outside parapet belong to the house.

const WATER := Color("#172e36")
const POOL_X := 4.2
const POOL_Z := 19.8
const WATER_H := 0.62
const FALLS := 8
const BOWLS := [
	# lip height, radius, depth and outward travel of each fall
	[3.45, 3.04, 0.88, 0.62],
	[5.85, 2.03, 0.63, 0.53],
	[7.82, 1.15, 0.45, 0.42],
]

var floor_y: float


func build(builder) -> void:
	start(builder)
	floor_y = P.garden_y()
	_mirror()
	_fountain()
	for sx in SIGNS:
		for sz in SIGNS:
			_parterre(sx * 11.6, sz)


func _mirror() -> void:
	var y := floor_y
	block(0, 0, POOL_X, POOL_Z, 2.0, y, y + 0.21, stone(P.PIER))
	block(0, 0, POOL_X - 0.18, POOL_Z - 0.18, 1.9, y + 0.21, y + 0.46, stone())
	block(0, 0, POOL_X - 0.05, POOL_Z - 0.05, 2.0, y + 0.46, y + 0.58, stone(TRIM))
	y += WATER_H
	block(0, 0, POOL_X - 0.4, POOL_Z - 0.4, 1.8, y - 0.04, y, WATER)
	# The reflection breaks into a few long slivers, shrinking towards the
	# ends of the pool. Keep all reflections in the paint layer.
	for s in SIGNS:
		var glint := Color(P.LIT_HOT, 0.33)
		var clear := Color(P.LIT, 0)
		for line in [[-0.64, -0.02, 4, 12], [0.09, 0.45, 4, 17], [0.52, 0.71, 5, 11]]:
			var a := Vector3(line[0], y + 0.02, s * line[2])
			var c := Vector3(line[1], y + 0.02, s * line[3])
			b.overlay_poly(PackedVector3Array([a, Vector3(c.x, a.y, a.z), c, Vector3(a.x, c.y, c.z)]),
				[glint, glint, clear, clear])
		for line in [[4.7, 1.6], [5.2, 1.1], [6.8, 1.3], [9.6, 0.7]]:
			var p := Vector3(0, y + 0.025, line[0] * s)
			var v := X * float(line[1])
			b.overlay_poly(PackedVector3Array([p - v, p + Z * 0.06, p + v, p - Z * 0.06]),
				[clear, glint, clear, glint])


func _fountain() -> void:
	var base := floor_y + WATER_H
	for tier in BOWLS:
		var y: float = floor_y + tier[0]
		var r: float = tier[1]
		var depth: float = tier[2]
		# A concealed light below each lip washes the water and the stem.
		var lit := func(p: Vector3, n: Vector3) -> Color:
			if n.y > 0.99:
				return WATER
			var k := clampf((y - p.y) / depth, 0, 2.5)
			return P.Light.add(_stone(p, n, P.PIER), 0.64 / (1.0 + 5.0 * k * k))
		drum(0, 0, base, y - depth, r * 0.36, r * 0.25, lit, 8)
		drum(0, 0, y - depth, y - 0.24, r * 0.25, r * 0.92, lit, 16)
		drum(0, 0, y - 0.24, y - 0.13, r * 0.92, r * 0.92, P.LIT_HOT, 16)
		drum(0, 0, y - 0.13, y, r, r, lit, 16)
		for i in FALLS:
			var angle := TAU * i / FALLS
			_fall(X * sin(angle) + Z * cos(angle), y, base, r, tier[3])
		base = y
	# A matching crystal mirrors the one suspended over the court.
	drum(0, 0, base, base + 0.38, 0.38, 0.24, stone(TRIM), 8)
	crystal(U * (base + 1.42), 0.62, 2.52, 0.55)
	var glow := Paint.segment(Vector3(0, floor_y + 2.75, -2.7), Vector3(0, floor_y + 2.75, 2.7), 12, 0.75, P.LIT)
	Paint.spill(b, Vector3(-3.7, floor_y + WATER_H, -12), X * 7.4, Z * 24, 10, 22, U, [glow], 0.01)
	for s in SIGNS:
		Paint.spill(b, Vector3(POOL_X * s, floor_y, -10), X * 7 * s, Z * 20, 7, 16, U, [glow], 0.03)


## Edge of a water sheet. Horizontal motion is even while vertical travel
## increases quadratically. The sheet narrows as it accelerates.
func _fall(out: Vector3, y: float, base: float, radius: float, reach: float) -> void:
	var right := U.cross(out)
	var previous: Vector3
	var half_span: Vector3
	var tint: Color
	for k in 6:
		var t := k / 5.0
		var centre := out * (radius * cos(PI / 16.0) + reach * t) + U * lerpf(y, base, t * t)
		var w := right * radius * (0.18 - 0.095 * t)
		var c := Color("#ffcd84ca").lerp(Color("#87adba60"), smoothstep(0.1, 0.8, t))
		if k > 0:
			b.overlay_poly(PackedVector3Array([previous - half_span, previous + half_span, centre + w, centre - w]),
				[tint, tint, c, c])
			var glint := Color("#c0d7d79c")
			b.overlay_poly(PackedVector3Array([previous - half_span, previous - half_span * 0.89, centre - w * 0.89, centre - w]),
				[glint])
		previous = centre
		half_span = w
		tint = c


func _parterre(x: float, s: float) -> void:
	var y := floor_y
	var z := s * 15.6
	block(x, z, 1.55, 5.9, 0.8, y, y + 0.49, stone(P.PIER))
	block(x, z, 1.58, 5.94, 0.8, y + 0.49, y + 0.64, stone(TRIM))
	block(x, z, 1.26, 5.62, 0.7, y + 0.64, y + 1.24, stone(LEAVES))
	block(x, z, 0.82, 5.18, 0.6, y + 1.24, y + 1.55, stone(LEAVES))
	cypress(x, y, z - s * 8.15, 11.4)
	cypress(x, y, z + s * 8.15, 8.2)
