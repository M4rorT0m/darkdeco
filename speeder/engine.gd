extends RefCounted
## Slim longitudinal nacelles below the bonnet; only their mouths show through its notches.
const HEIGHT := 0.57
const SIDE_OFFSET := 0.70
const RADIUS_SCALE := 0.80


static func build(b, side: float) -> void:
	var z := side * SIDE_OFFSET
	var sections := [[-3.52, 0.34], [-3.35, 0.43], [-2.90, 0.43], [-2.67, 0.30],
		[2.62, 0.30], [3.04, 0.27]]
	for i in sections.size() - 1:
		b.loft(_ring(float(sections[i][0]), z, float(sections[i][1])),
			_ring(float(sections[i + 1][0]), z, float(sections[i + 1][1])), _paint)
	for x in [-3.35, -2.93, -2.67]:
		var radius := 0.445 if x < -2.8 else 0.35
		b.loft(_ring(x - 0.035, z, radius), _ring(x + 0.035, z, radius), "#344c57")
	b.loft(_ring(-3.535, z, 0.275), _ring(-3.51, z, 0.275), "#10181d")
	b.loft(_ring(3.045, z, 0.20), _ring(3.065, z, 0.20), "#815934")
	b.loft(_ring(3.068, z, 0.12), _ring(3.078, z, 0.12), "#d08e4d")


static func _ring(x: float, z: float, radius: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in 64:
		var angle := TAU * float(i) / 64.0
		pts.append(Vector3(x, HEIGHT + sin(angle) * radius * RADIUS_SCALE,
			z + cos(angle) * radius * RADIUS_SCALE))
	return pts


static func _paint(_p: Vector3, n: Vector3) -> Color:
	return Color("#152128").lerp(Color("#30464f"), maxf(0.0, n.y) * 0.60)
