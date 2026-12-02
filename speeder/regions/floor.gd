extends RefCounted
## Open workshop: only a broad solid-colour floor, y=0, origin reserved for the speeder.
## Closed slab with matching collision. No walls, ceiling, tiles, grid or markings.

func build(b) -> void:
	b.fog = 0.0
	b.light = 0.0
	var a := Vector3(-1000, -1, -1000)
	var z := Vector3(1000, 0, 1000)
	b.box(a, z, "#283840")
	b.solid_between(a, z)
