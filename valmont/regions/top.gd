extends RefCounted
## VALMONT, part "top": block D (L7 .. L8), the gargoyle ledge, the roof terrace, the penthouse and the halo.
## MASSING ONLY so far (plain closed tiers from valmont/plan.gd top_tiers()); the part's owner
## replaces this header with the part's design (FORM, LIGHT, KEEP-OUTS) and details it.
## Axes: x east, d north (world z = -d), y up. The front is the SOUTH face (world +z).

const Plan = preload("res://valmont/plan.gd")
const Solid = preload("res://valmont/solid.gd")
const Kit = preload("res://openworld/gen/kit.gd")

var b


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0              # the open world fogs it like every building; the design scene has no fog
	for t in Plan.top_tiers():
		Solid.tier(b, t, Callable(self, "wall_col"), Callable(self, "edge_col"))
	# THE HALO: two crossed rings round the penthouse (massing; the inner rims get the light)
	var c: Vector3 = Plan.halo_centre()
	var cw := Vector3(c.x, c.y, -c.z)
	for u in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		Solid.ring(b, cw, u, Plan.HALO_R - Plan.HALO_BAND, Plan.HALO_R, Plan.HALO_T, Callable(self, "edge_col"), Plan.LIT_HOT)


func wall_col(p: Vector3, n: Vector3) -> Color:
	return Solid.wall_col(p, n)


func edge_col(p: Vector3, n: Vector3) -> Color:
	return Solid.edge_col(p, n)
