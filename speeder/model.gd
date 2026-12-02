extends RefCounted
## Rounded speeder from the user's side sketch. Nose -X, tail +X; one reusable vehicle root.
const Body = preload("res://speeder/body.gd")
const Nacelle = preload("res://speeder/engine.gd")
const Windscreen = preload("res://speeder/windscreen.gd")
const RearLights = preload("res://speeder/rear_lights.gd")
const DEEP := Color("#10181d")


static func build(world, vehicle: Node3D) -> Node3D:
	var b = world.new_builder(vehicle, "speeder_body")
	b.light = 0.0
	Body.build(b)
	for side: float in [-1.0, 1.0]:
		Nacelle.build(b, side)
	_cockpit(b)
	RearLights.housings(b)
	b.commit()
	Windscreen.build(world, vehicle)
	return RearLights.build(world, vehicle)


static func _cockpit(b) -> void:
	# Two plain seats, no character or new character rig.
	for z in [-0.44, 0.44]:
		b.box(Vector3(-0.48, 1.13, z - 0.31), Vector3(0.12, 1.29, z + 0.31), "#16232b")
		b.prism_z(PackedVector2Array([Vector2(0.04, 1.24), Vector2(0.15, 1.83),
			Vector2(0.31, 1.83), Vector2(0.22, 1.24)]), -z - 0.31, -z + 0.31, "#1c2d35")
	b.box(Vector3(-0.95, 1.30, -0.84), Vector3(-0.81, 1.52, 0.84), "#233740")
	# A simple dark steering yoke makes the front of the cockpit readable.
	b.beam(Vector3(-0.86, 1.43, 0.44), Vector3(-0.61, 1.57, 0.44), 0.05, 0.05, DEEP)
	b.beam(Vector3(-0.61, 1.57, 0.22), Vector3(-0.61, 1.57, 0.66), 0.045, 0.045, "#526c76")
