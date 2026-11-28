extends Node3D
## Deterministic NPC pedestrian. Walks a polyline back and forth with pauses at both ends
## (eased start/stop, turns around during the pause). Its whole state is a pure function of
## Sim.t, so t = 0 always reproduces the concept pose and any --time renders are exact.
##
## Schedule of one period T:
##   [0, Tw)                walk start -> end        (trapezoid speed profile)
##   [Tw, Tw + pause_end)   stand at the end, turn around
##   [.., 2 Tw + pause_end) walk end -> start
##   [.., T)                stand at the start, turn around
## t_off is chosen so that at Sim.t = 0 the walker is at arc length s0 walking `dir0`.

const Sim = preload("res://scripts/sim.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")

var rig: Node3D
var pts := PackedVector3Array()
var cum := PackedFloat32Array()
var length := 0.0
var speed := 1.3          ## cruise speed (m/s)
var accel_t := 0.8        ## seconds to reach cruise speed
var pause_end := 3.0
var pause_start := 4.0
var turn_t := 1.1         ## seconds for the 180 degree turn (inside the pause)
var turn_sign := 1.0      ## +1: turn through +yaw (counter-clockwise from above)
var stride := 1.0         ## world meters per gait cycle (2 steps)
var phase0 := 0.0         ## gait phase at t = 0
var yaw_bias := 0.0       ## extra yaw (rad) added to the walking direction
var t_off := 0.0
var _tw := 0.0
var _period := 1.0
var _d_at0 := 0.0
const TURN_R := 0.7       ## corner smoothing radius (m along the path)


## path: world points at floor level. s0: arc length of the concept position.
## dir0: +1 walking toward the last point at t = 0, -1 toward the first.
func setup_walker(p_rig: Node3D, path: PackedVector3Array, s0: float, dir0: float, params: Dictionary = {}) -> void:
	rig = p_rig
	add_child(rig)
	pts = path
	cum = PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		cum.append(cum[i - 1] + pts[i - 1].distance_to(pts[i]))
	length = cum[cum.size() - 1]
	for k in params:
		set(k, params[k])
	_tw = length / speed + accel_t
	_period = 2.0 * _tw + pause_end + pause_start
	var tau0: float = _time_for_s(clampf(s0, 0.0, length))
	if dir0 < 0.0:
		tau0 = _tw + pause_end + (_tw - tau0)
	t_off = tau0
	_d_at0 = _walked(0.0)
	update_pose(Sim.t)


func _process(_delta: float) -> void:
	update_pose(Sim.t)


# ---- trapezoid speed profile over one leg (0.._tw) -----------------------------------

func _s_of(tau: float) -> float:
	var a: float = speed / accel_t
	if tau <= 0.0:
		return 0.0
	if tau < accel_t:
		return 0.5 * a * tau * tau
	if tau < _tw - accel_t:
		return 0.5 * speed * accel_t + speed * (tau - accel_t)
	if tau < _tw:
		return length - 0.5 * a * (_tw - tau) * (_tw - tau)
	return length


func _v_of(tau: float) -> float:
	if tau <= 0.0 or tau >= _tw:
		return 0.0
	if tau < accel_t:
		return speed * tau / accel_t
	if tau > _tw - accel_t:
		return speed * (_tw - tau) / accel_t
	return speed


func _time_for_s(s: float) -> float:
	var a: float = speed / accel_t
	var s_acc: float = 0.5 * speed * accel_t
	if s < s_acc:
		return sqrt(2.0 * s / a)
	if s <= length - s_acc:
		return accel_t + (s - s_acc) / speed
	return _tw - sqrt(2.0 * maxf(length - s, 0.0) / a)


## Total distance walked (monotonic) at simulation time t.
func _walked(t: float) -> float:
	var x: float = t + t_off
	var k: float = floor(x / _period)
	var tau: float = x - k * _period
	var d: float = k * 2.0 * length
	if tau < _tw:
		return d + _s_of(tau)
	tau -= _tw
	if tau < pause_end:
		return d + length
	tau -= pause_end
	if tau < _tw:
		return d + length + _s_of(tau)
	return d + 2.0 * length


## Point + horizontal tangent at arc length s.
func _sample(s: float) -> Array:
	s = clampf(s, 0.0, length)
	for i in range(1, pts.size()):
		if s <= cum[i] or i == pts.size() - 1:
			var seg: float = maxf(cum[i] - cum[i - 1], 1e-6)
			var f: float = clampf((s - cum[i - 1]) / seg, 0.0, 1.0)
			var tan: Vector3 = pts[i] - pts[i - 1]
			tan.y = 0.0
			return [pts[i - 1].lerp(pts[i], f), tan.normalized()]
	return [pts[0], Vector3.FORWARD]


static func _yaw_of(dirv: Vector3) -> float:
	return atan2(dirv.x, dirv.z)


## Walking direction at arc length s, averaged over +-TURN_R so corners turn smoothly.
func _dir_at(s: float) -> Vector3:
	var a: Vector3 = _sample(s - TURN_R)[0]
	var c: Vector3 = _sample(s + TURN_R)[0]
	var dv: Vector3 = c - a
	dv.y = 0.0
	if dv.length_squared() < 1e-8:
		return _sample(s)[1]
	return dv.normalized()


func update_pose(t: float) -> void:
	var x: float = t + t_off
	var tau: float = x - floor(x / _period) * _period
	var s: float
	var v: float
	var yaw: float
	if tau < _tw:
		s = _s_of(tau)
		v = _v_of(tau)
		yaw = _yaw_of(_dir_at(s))
	elif tau < _tw + pause_end:
		s = length
		v = 0.0
		var a0: float = _yaw_of(_sample(length)[1])
		yaw = a0 + PI * turn_sign * smoothstep(0.25, 0.25 + turn_t, tau - _tw)
	elif tau < 2.0 * _tw + pause_end:
		var tb: float = tau - _tw - pause_end
		s = length - _s_of(tb)
		v = _v_of(tb)
		yaw = _yaw_of(-_dir_at(s))
	else:
		s = 0.0
		v = 0.0
		var a1: float = _yaw_of(-_sample(0.0)[1])
		yaw = a1 + PI * turn_sign * smoothstep(0.25, 0.25 + turn_t, tau - 2.0 * _tw - pause_end)
	var p: Vector3 = _sample(s)[0]
	position = p
	rotation = Vector3(0.0, yaw + yaw_bias, 0.0)
	var amount: float = clampf(v / speed, 0.0, 1.0)
	amount = amount * amount * (3.0 - 2.0 * amount)
	var phase: float = phase0 + (_walked(t) - _d_at0) / stride
	rig.pose_walk(phase, amount, amount)
