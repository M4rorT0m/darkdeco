extends RefCounted
## SKY: there is none at the canyon bottom. A far backdrop that is pure mist (fog weight 1:
## it takes the fog color, glowing low, going dark high up), so the towers rise into darkness.

const D_BACK := 3000.0


func build(b) -> void:
	# mist backdrop, much wider / taller than the frame (camera drift)
	b.poly_px([Vector2(-600, -600), Vector2(2300, -600), Vector2(2300, 1500), Vector2(-600, 1500)], D_BACK,
		{"all": "#3a5461", "fog": 1.0, "light": 0.0})


## (no sky down here: the towers rise into darkness)
