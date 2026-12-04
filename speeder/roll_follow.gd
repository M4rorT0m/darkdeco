extends RefCounted
## Chase-camera bank stays steady during small rolls. Beyond 45 degrees relative
## bank it follows until centred, keeping the view on the upper side of the ship.
## Angles are wrapped only for storage; shortest differences stay continuous over
## repeated full rolls in either direction.

const TRIGGER := PI / 4.0
const MAX_ERROR := PI / 3.0
const RESPONSE := 10.0
const SETTLE_ANGLE := 0.35 * PI / 180.0
const SETTLE_RATE := 0.5 * PI / 180.0

var angle := 0.0
var following := false
var _rate := 0.0


func reset(bank := 0.0) -> void:
	angle = wrapf(bank, -PI, PI)
	following = false
	_rate = 0.0


func step(delta: float, bank: float) -> float:
	if delta <= 0.0:
		return angle
	bank = wrapf(bank, -PI, PI)
	var error := wrapf(bank - angle, -PI, PI)
	if absf(error) >= TRIGGER:
		following = true
	if not following:
		return angle
	# Normal 95-degree/s rolls never reach this guard. An abrupt restored pose or
	# a long frame must still not leave the camera underneath the vehicle.
	if absf(error) > MAX_ERROR:
		error = signf(error) * MAX_ERROR
		angle = wrapf(bank - error, -PI, PI)
		_rate = 0.0
	# Exact critically damped spring for this target sample. Starting with zero
	# angular speed avoids an abrupt camera-rate jump at the follow threshold.
	var decay := exp(-RESPONSE * delta)
	var impulse := _rate - RESPONSE * error
	var offset := (-error + impulse * delta) * decay
	_rate = (_rate - RESPONSE * impulse * delta) * decay
	angle = wrapf(bank + offset, -PI, PI)
	var remaining := wrapf(bank - angle, -PI, PI)
	if absf(remaining) > MAX_ERROR:
		angle = wrapf(bank - signf(remaining) * MAX_ERROR, -PI, PI)
		_rate = 0.0
		remaining = wrapf(bank - angle, -PI, PI)
	if absf(remaining) < SETTLE_ANGLE and absf(_rate) < SETTLE_RATE:
		angle = bank
		_rate = 0.0
		following = false
	return angle
