extends RefCounted
## VALMONT, part "body": blocks B and C (L4 .. L7) and everything standing on the grand (L4) and upper (L6) terraces.
## MASSING ONLY so far (plain closed tiers from valmont/plan.gd body_tiers()); the part's owner
## replaces this header with the part's design (FORM, LIGHT, KEEP-OUTS) and details it.
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://valmont/plan.gd")
const Solid = preload("res://valmont/solid.gd")
const Kit = preload("res://openworld/gen/kit.gd")

var b


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0              # the open world fogs it like every building; the design scene has no fog
	for t in Plan.body_tiers():
		Solid.tier(b, t, Callable(self, "wall_col"), Callable(self, "edge_col"))


func wall_col(p: Vector3, n: Vector3) -> Color:
	return Solid.wall_col(p, n)


func edge_col(p: Vector3, n: Vector3) -> Color:
	return Solid.edge_col(p, n)
