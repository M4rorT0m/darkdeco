extends RefCounted
## Unlimited rotation about the speeder's longitudinal (+X) axis. D rolls right
## (negative X angle because the nose faces -X); releasing a key stops angular
## motion at flight speed. Hover levelling acts on the combined attitude in vehicle.gd.

const MAX_RATE := 95.0 * PI / 180.0
const RESPONSE := 5.0
const BRAKE_RESPONSE := 14.0
const STOP_RATE := 0.0001

var angle := 0.0
var rate := 0.0


func reset(p_angle := 0.0) -> void:
	angle = wrapf(p_angle, -PI, PI)
	rate = 0.0


func step(delta: float, input_axis: float, brake := false, authority := 1.0) -> float:
	if delta <= 0.0:
		return angle
	var target := 0.0 if brake else -clampf(input_axis, -1.0, 1.0) * MAX_RATE * authority
	var response := BRAKE_RESPONSE if brake else RESPONSE
	var decay := exp(-response * delta)
	# Integrate the exponential rate response exactly, keeping turn distance the
	# same at different frame rates, including when a frame crosses +/- PI.
	angle = wrapf(angle + target * delta + (rate - target) * (1.0 - decay) / response, -PI, PI)
	rate = target + (rate - target) * decay
	if is_zero_approx(target) and absf(rate) < STOP_RATE:
		rate = 0.0
	return angle
