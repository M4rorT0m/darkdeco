extends RefCounted
## Towers: emits every spec's solids as closed boxes (package 0 stub; the "Towers" package
## adds crowns, spires, outer filler rings and window strips).

const Kit = preload("res://openworld/gen/kit.gd")


static func emit(ctx: Dictionary) -> void:
	var b = ctx["b"]
	for spec in ctx["specs"]:
		for s in spec["solids"]:
			Kit.box(b, s["x0"], s["x1"], s["y0"], s["y1"], s["d0"], s["d1"], Kit.MASS, null, Kit.MASS_X)
