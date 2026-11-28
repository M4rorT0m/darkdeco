extends RefCounted
## Calibration / API smoke test (only built with --only=calib).

func build(b) -> void:
	# stand-in main walkway: floor y=0, x 14.77..23, depth 17..61.3
	b.light = 1.0
	b.prism_y(PackedVector2Array([Vector2(14.77, 17), Vector2(23, 17), Vector2(23, 61.3), Vector2(14.77, 61.3)]), -1.2, 0.0, {"top": "#35393c", "left": "#1e272b", "front": "#1e272b", "light": 1.0})
	b.light = 0.35
	b.railing(PackedVector3Array([b.Wd(14.77, 0, 17), b.Wd(14.77, 0, 61.3)]), "#15191c")
	# wall along the walkway
	b.prism_y(PackedVector2Array([Vector2(23, 17), Vector2(40, 17), Vector2(40, 61.3), Vector2(23, 61.3)]), 0.0, 30.0, {"left": "#2a3233", "front": "#1f282d"})
	b.window_on_x(23.0 - 0.02, 40, 44, 3, 9, {"cols": 2, "rows": 3})
	# stand-in left bridge
	b.box_d(-14.4, 14.8, -1.45, 0.0, 57.8, 63.4, {"front": "#18252b", "top": "#5a6266"})
	b.railing(PackedVector3Array([b.Wd(-14.4, 0, 57.9), b.Wd(14.7, 0, 57.9)]), "#15191c", {"height": 1.2})
	# stairs test
	b.stairs(b.Wd(16, 0, 66), Vector3(1, 0, 0), Vector3(0, 0, -2.5), 12, 0.3, 0.45, {"top": "#4a4440", "front": "#2b3033", "left": "#2b3033"})
	# lamp + spill
	b.omni(b.Wd(21.5, 3.5, 31.0), "#ffb36b", 6.0, 9.0, 1.0)
	b.glow(b.Wd(21.5, 3.5, 31.0), 0.4, "#ffd29a", 1.5, 2.0)
	b.glow_poly(PackedVector3Array([b.Wd(21.2, 3.4, 31.0), b.Wd(21.8, 3.4, 31.0), b.Wd(23.0, 0.1, 31.0), b.Wd(20.0, 0.1, 31.0)]), ["#ffb36b80", "#ffb36b80", "#ffb36b00", "#ffb36b00"], 0.6)
	b.overlay_poly(PackedVector3Array([b.Wd(15, 0.02, 40), b.Wd(22, 0.02, 40), b.Wd(22, 0.02, 50), b.Wd(15, 0.02, 50)]), ["#00000000", "#00000000", "#000000a0", "#000000a0"])
	b.spire(-30, 300, 60, 6, 140, {"all": "#2e3c46"})
	b.marker(1088, 590, 34.7, "#ff00ff", 4)
