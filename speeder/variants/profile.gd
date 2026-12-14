extends RefCounted
## Body panels, trim and running gear all sample the same longitudinal curves.
## Each station holds x followed by three measurements at that cross section.


## Interpolate with shared tangents even where adjacent stations are unevenly spaced.
static func sample(curve: Array, x: float) -> Vector4:
	for i in curve.size() - 1:
		var a: Vector4 = curve[i]
		var c: Vector4 = curve[i + 1]
		if x <= c.x:
			var before: Vector4 = curve[maxi(i - 1, 0)]
			var after: Vector4 = curve[mini(i + 2, curve.size() - 1)]
			var t := clampf((x - a.x) / (c.x - a.x), 0.0, 1.0)
			var m := (c - before) * ((c.x - a.x) / (c.x - before.x))
			var n := (after - a) * ((c.x - a.x) / (after.x - a.x))
			return a + t * (m + t * (3.0 * (c - a) - 2.0 * m - n + t * (2.0 * (a - c) + m + n)))
	return curve[-1]


## Sweep a closed superellipse. Stations hold x, height and vertical/lateral radii.
static func sweep(b, stops: Array, z: float, shade, power := 2.0) -> void:
	var last := PackedVector3Array()
	var steps := (stops.size() - 1) * 10
	for i in steps + 1:
		var x := lerpf(stops[0].x, stops[-1].x, float(i) / steps)
		var s := sample(stops, x)
		var ring := PackedVector3Array()
		for j in 40:
			var a := TAU * float(j) / 40.0
			var cy := signf(sin(a)) * pow(absf(sin(a)), 2.0 / power)
			var cz := signf(cos(a)) * pow(absf(cos(a)), 2.0 / power)
			ring.append(Vector3(x, s.y + s.z * cy, z + s.w * cz))
		if i == 0:
			b.poly(ring, shade, Vector3.LEFT)
		else:
			b.loft(last, ring, shade, false)
		last = ring
	b.poly(last, shade, Vector3.RIGHT)


## Outer cheek point at a given elevation on the same superellipse as the door.
static func cheek(stops: Array, x: float, y: float, centre: float, power: float) -> Vector3:
	var s := sample(stops, x)
	var u := minf(1.0, absf(y - s.y) / s.z)
	var w := s.w * pow(1.0 - pow(u, power), 1.0 / power)
	return Vector3(x, y, centre + signf(centre) * (w + 0.003))
