extends RefCounted
## Hover assistance fades with real travel speed. The wheel setting alone never
## grants manoeuvre authority. All tuning uses m/s internally and km/h here.
const HOVER_KMH := 15.0
const FREE_FLIGHT_KMH := 60.0
const FULL_RATE_KMH := 250.0
const CURVE := 1.7
const LEVEL_RESPONSE := 2.8
const HOVER_INPUT_GRACE := 0.8
const HOVER_LEVEL_FADE := 0.6
const HOVER_AIM_CATCHUP := 2.5
const HOVER_MANUAL_RATE := 55.0 * PI / 180.0
const MAX_SPEED_KMH := 350.0
const DIVE_SPEED_KMH := MAX_SPEED_KMH + 30.0
const LAUNCH_CLIMB := 42.0 * PI / 180.0
const FULL_PULL_OUT_KMH := 100.0
const YAW_RESISTANCE := 1.4
const YAW_RATE_RESISTANCE := 0.7


static func authority(speed: float) -> float:
	var t := clampf(speed * 3.6 / FULL_RATE_KMH, 0.0, 1.0)
	return (exp(CURVE * t) - 1.0) / (exp(CURVE) - 1.0)


static func manoeuvres(speed: float) -> float:
	return smoothstep(HOVER_KMH, FREE_FLIGHT_KMH, speed * 3.6)


static func roll_speed_reached(speed: float) -> bool:
	var kmh := speed * 3.6
	return kmh >= FREE_FLIGHT_KMH or is_equal_approx(kmh, FREE_FLIGHT_KMH)


static func climb_limit(speed: float, recent_descent: float) -> float:
	# Both inputs are measured in m/s. A dive grants a brief steeper pull-out,
	# bounded by the speed the pilot has actually retained.
	var cruise := smoothstep(HOVER_KMH, FULL_RATE_KMH, speed * 3.6)
	var pull_out := smoothstep(40.0, FULL_PULL_OUT_KMH, minf(speed, recent_descent) * 3.6)
	return lerpf(LAUNCH_CLIMB, PI / 2.0, maxf(cruise, pull_out))


static func stability(speed: float) -> float:
	return 1.0 - manoeuvres(speed)


static func high_speed_fraction(speed: float) -> float:
	return clampf((speed * 3.6 - FREE_FLIGHT_KMH) / (MAX_SPEED_KMH - FREE_FLIGHT_KMH), 0.0, 1.0)


static func yaw_gain(speed: float) -> float:
	# More mouse travel is needed as actual flight speed rises. Parking yaw stays
	# gentle. Pitch and the classic profile's manual roll have separate gains.
	var hover_gain := lerpf(0.35, 0.65, smoothstep(0.0, FREE_FLIGHT_KMH, speed * 3.6))
	return hover_gain * exp(-YAW_RESISTANCE * high_speed_fraction(speed))


static func yaw_rate(speed: float) -> float:
	return deg_to_rad(35.0) * exp(-YAW_RATE_RESISTANCE * high_speed_fraction(speed))


static func yaw_lead(speed: float) -> float:
	return deg_to_rad(lerpf(40.0, 15.0, high_speed_fraction(speed)))


static func level_frame(frame: Basis, fallback_heading: float) -> Basis:
	return Basis(Vector3.UP, horizontal_heading(frame, fallback_heading))


static func horizontal_heading(frame: Basis, fallback_heading: float) -> float:
	var forward := -frame.z
	var heading := fallback_heading
	if Vector2(forward.x, forward.z).length_squared() > 0.0025:
		heading = atan2(-forward.x, -forward.z)
	return heading
