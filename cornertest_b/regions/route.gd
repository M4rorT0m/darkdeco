extends RefCounted
## Temporary continuation of the city's stair-base strip. All geometry exists at load;
## the city gallery / right facade occlude it from the calibrated entry camera.
## The original stair-base end cap at d=90 must be omitted by the local city wrapper.

const B = preload("res://scripts/builder.gd")

func build(b) -> void:
	var floor_shade := {"all": "#3a3d41", "fog": 0.0, "light": 0.0}
	var side_shade := {"all": "#1b262c", "fog": 0.0, "light": 0.0}
	var rail_shade := {"all": "#132129", "fog": 0.0, "light": 0.0}
	# L-shaped deck, with a broad square landing enclosing the six-metre turn arc.
	# One polygon avoids coplanar overlaps at the inside elbow.
	var plan := PackedVector2Array([
		Vector2(14.5, 89.8), Vector2(17.5, 89.8), Vector2(17.5, 101.0),
		Vector2(75.0, 101.0), Vector2(75.0, 107.0), Vector2(14.5, 107.0),
	])
	var top := PackedVector3Array()
	for p in plan:
		top.append(B.Wd(p.x, 0.0, p.y))
	b.poly(top, floor_shade, Vector3.UP)
	for i in range(1, top.size()):
		var a: Vector3 = top[i]
		var c: Vector3 = top[(i + 1) % top.size()]
		var out: Vector3 = (c - a).cross(Vector3.UP).normalized()
		b.quad(a, c, c - Vector3(0, 1.1, 0), a - Vector3(0, 1.1, 0), side_shade, out)
	# Slight overlap with existing nav floor removes a physics seam at d=90.
	b.solid_between(B.Wd(14.5, -0.5, 89.8), B.Wd(17.5, 0.0, 107.0))
	b.solid_between(B.Wd(17.5, -0.5, 101.0), B.Wd(75.0, 0.0, 107.0))
	var outer := PackedVector3Array([B.Wd(14.5, 0, 90), B.Wd(14.5, 0, 107), B.Wd(75, 0, 107)])
	var inner := PackedVector3Array([B.Wd(17.5, 0, 94), B.Wd(17.5, 0, 101), B.Wd(75, 0, 101)])
	var rail_opts := {"height": 1.05, "spacing": 2.15, "post_w": 0.055, "rail_w": 0.055, "rail_h": 0.045}
	# The rear rail uses the low parapet height of the original gallery. At 1.05m
	# it peeks over the gallery's back edge by two pixels in the entry view.
	var outer_opts: Dictionary = rail_opts.duplicate()
	outer_opts["height"] = 0.75
	b.railing(outer, rail_shade, outer_opts)
	var inner_opts: Dictionary = rail_opts.duplicate()
	inner_opts["height"] = 0.9
	b.railing(inner, rail_shade, inner_opts)
	for path in [outer, inner]:
		for i in range(path.size() - 1):
			_blocking_rail(b, path[i], path[i + 1])
	# End fence is outside the demonstrated x<=60 route; no portal or loading trigger.
	b.railing(PackedVector3Array([B.Wd(75, 0, 101), B.Wd(75, 0, 107)]), rail_shade, rail_opts)
	_blocking_rail(b, B.Wd(75, 0, 101), B.Wd(75, 0, 107))
	b.anchor("cornertest_b_route_end", B.Wd(60, 0, 104))


func _blocking_rail(b, a: Vector3, c: Vector3) -> void:
	var center: Vector3 = (a + c) * 0.5 + Vector3(0, 0.6, 0)
	var tangent: Vector3 = (c - a).normalized()
	var side: Vector3 = Vector3.UP.cross(tangent)
	b.solid_box(center, Vector3(0.12, 1.6, a.distance_to(c)), Basis(side, Vector3.UP, tangent))
