extends RefCounted
## Empty 48 x 56 m studio. Interior floor y=0; origin reserved for the speeder.
## Deliberately solid colours: no tiles, grid, markings, gradient or props.

func build(b) -> void:
	b.fog = 0.0
	b.light = 0.0
	_block(b, Vector3(-25, -1, -25), Vector3(25, 0, 33), "#283840")  # floor
	_block(b, Vector3(-25, 0, -25), Vector3(25, 16, -24), "#1e2c32")  # rear wall
	_block(b, Vector3(-25, 0, -24), Vector3(-24, 16, 32), "#223238")  # west wall
	_block(b, Vector3(24, 0, -24), Vector3(25, 16, 32), "#223238")  # east wall
	_block(b, Vector3(-25, 0, 32), Vector3(25, 16, 33), "#1e2c32")  # wall behind camera
	_block(b, Vector3(-25, 16, -25), Vector3(25, 17, 33), "#10181d")  # ceiling


func _block(b, a: Vector3, z: Vector3, colour: String) -> void:
	b.box(a, z, colour)
	b.solid_between(a, z)
