extends RefCounted
## One continuous floor route, meters. Narrow dogleg skirts the existing stair/gallery.
const POINTS := [
	Vector3(19.293, 0, -34.667),
	Vector3(19.293, 0, -64),
	Vector3(16.8, 0, -76),
	Vector3(16.8, 0, -87.3),
	Vector3(15.6, 0, -90.5),
	Vector3(15.6, 0, -97),
	Vector3(16.0, 0, -100),
	Vector3(17.0, 0, -102.5),
	Vector3(19.0, 0, -104),
	Vector3(60.0, 0, -104),
]

static func length_m() -> float:
	var length := 0.0
	for i in range(1, POINTS.size()):
		length += POINTS[i - 1].distance_to(POINTS[i])
	return length

static func point(s: float) -> Vector3:
	var remaining := clampf(s, 0.0, 1.0) * length_m()
	for i in range(1, POINTS.size()):
		var a: Vector3 = POINTS[i - 1]
		var z: Vector3 = POINTS[i]
		var length := a.distance_to(z)
		if remaining <= length:
			return a.lerp(z, remaining / length)
		remaining -= length
	return POINTS[-1]

static func progress(p: Vector3) -> float:
	var along := 0.0
	var best := INF
	var answer := 0.0
	for i in range(1, POINTS.size()):
		var a: Vector3 = POINTS[i - 1]
		var ab: Vector3 = POINTS[i] - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var ds := p.distance_squared_to(a + t * ab)
		if ds < best:
			best = ds
			answer = along + t * ab.length()
		along += ab.length()
	return answer / along

static func heading(s: float) -> float:
	var delta := point(minf(s + 0.001, 1.0)) - point(maxf(s - 0.001, 0.0))
	return atan2(delta.x, delta.z)
