extends Node3D
## The cuckoo clock's pendulum (interior/regions/clock.gd): a brass rod with a carved leaf
## bob, swinging slowly in front of the wall. Deterministic (driven by Sim.t). Flat shapes in
## the pendulum's own frame (x right, y up, facing the camera), rotated about the pivot.

const Sim = preload("res://scripts/sim.gd")
const B = preload("res://scripts/builder.gd")
const K = preload("res://interior/regions/kit.gd")
const Clock = preload("res://interior/regions/clock.gd")

const PERIOD := 1.5
const AMP := 7.0     ## degrees

var arm: Node3D


func setup(world, _opts: Dictionary) -> void:
	var d: float = Clock.D - 0.008
	var pivot: Vector3 = B.P(Clock.CU + Clock.SHIFT_U, Clock.PIVOT_V, d)
	position = pivot
	arm = Node3D.new()
	arm.name = "Arm"
	add_child(arm)
	var b = world.new_builder(arm, "pendulum")
	b.view_origin = Vector3(0, 0, 1000)
	var m: float = d / B.F            # meters per px at the wall
	var L: float = 62.0 * m
	var S := {"all": "#7a5f3a", "fog": 0.0, "light": 0.0}
	b.quad(Vector3(-0.7 * m, -L, 0), Vector3(0.7 * m, -L, 0), Vector3(0.7 * m, 0, 0), Vector3(-0.7 * m, 0, 0), S, Vector3(0, 0, 1))
	# leaf-shaped bob, dark wood with a lit right half
	var r: float = 9.0 * m
	var leaf := PackedVector3Array([Vector3(0, -L + r * 1.3, 0.001), Vector3(r * 0.9, -L + r * 0.2, 0.001),
		Vector3(r * 0.6, -L - r * 0.9, 0.001), Vector3(0, -L - r * 1.4, 0.001), Vector3(-r * 0.6, -L - r * 0.9, 0.001),
		Vector3(-r * 0.9, -L + r * 0.2, 0.001)])
	b.poly(leaf, {"all": "#2a1b11", "fog": 0.0, "light": 0.0}, Vector3(0, 0, 1))
	b.poly(PackedVector3Array([Vector3(0, -L + r * 1.3, 0.002), Vector3(r * 0.9, -L + r * 0.2, 0.002),
		Vector3(r * 0.6, -L - r * 0.9, 0.002), Vector3(0, -L - r * 1.4, 0.002)]), {"all": "#5e3f25", "fog": 0.0, "light": 0.0}, Vector3(0, 0, 1))
	b.commit()
	_process(0.0)


func _process(_delta: float) -> void:
	arm.rotation = Vector3(0, 0, deg_to_rad(AMP) * sin(TAU * Sim.t / PERIOD))
