extends Node3D
## Paired front intake fans. Only the two blade assemblies turn on their shafts.
const Dynamics = preload("res://speeder/flight_dynamics.gd")
const IDLE := TAU * 0.12
# Fourteen blades pass the viewer per turn. Keep them below 15 passes per
# second so the tips still travel forward when viewed at 30 frames per second.
const FULL := TAU * 0.94

var angular_speed := 0.0
var _angle := 0.0
var _left: Node3D
var _right: Node3D


func setup(world, geometry: Node3D, hub: Vector3, blades: Callable, fog: float) -> void:
	name = "Rotors"
	geometry.add_child(self)
	_left = _fan(world, "Left", hub, -1.0, blades, fog)
	_right = _fan(world, "Right", hub, 1.0, blades, fog)


func _fan(world, label: String, hub: Vector3, side: float, blades: Callable, fog: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = Vector3(hub.x, hub.y, hub.z * side)
	add_child(pivot)
	var b = world.new_builder(pivot, "intake_fan")
	b.light = 0.0
	b.fog = fog
	blades.call(b, side)
	b.commit()
	return pivot


func advance(dt: float, occupied: bool, speed_mps: float) -> void:
	if dt <= 0.0 or (not occupied and angular_speed == 0.0):
		return
	var fraction := clampf(absf(speed_mps) * 3.6 / Dynamics.MAX_SPEED_KMH, 0.0, 1.0)
	var target := lerpf(IDLE, FULL, pow(fraction, 0.7)) if occupied else 0.0
	var response := 4.5 if target > angular_speed else 3.2
	# Integrate the exponential response so spin-up and coast-down travel the
	# same angle at any frame rate. Leave the blades where they come to rest.
	var change := (target - angular_speed) * (1.0 - exp(-response * dt))
	_angle = fposmod(_angle + target * dt - change / response, TAU)
	angular_speed += change
	if not occupied and angular_speed < 0.005:
		angular_speed = 0.0
	_left.rotation.x = _angle
	_right.rotation.x = -_angle
