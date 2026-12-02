extends RefCounted
## Hover assistance fades with real travel speed. The wheel setting alone never
## grants manoeuvre authority. All tuning uses m/s internally and km/h here.
const HOVER_KMH := 15.0
const FREE_FLIGHT_KMH := 60.0
const FULL_RATE_KMH := 250.0
const CURVE := 1.7
const LEVEL_RESPONSE := 2.8


static func authority(speed: float) -> float:
	var t := clampf(speed * 3.6 / FULL_RATE_KMH, 0.0, 1.0)
	return (exp(CURVE * t) - 1.0) / (exp(CURVE) - 1.0)


static func manoeuvres(speed: float) -> float:
	return smoothstep(HOVER_KMH, FREE_FLIGHT_KMH, speed * 3.6)


static func stability(speed: float) -> float:
	return 1.0 - manoeuvres(speed)


static func level_frame(frame: Basis, fallback_heading: float) -> Basis:
	return Basis(Vector3.UP, horizontal_heading(frame, fallback_heading))


static func horizontal_heading(frame: Basis, fallback_heading: float) -> float:
	var forward := -frame.z
	var heading := fallback_heading
	if Vector2(forward.x, forward.z).length_squared() > 0.0025:
		heading = atan2(-forward.x, -forward.z)
	return heading
