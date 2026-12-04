extends "res://mailyard/kit.gd"
## TERRITORY sheds: the six sheds S1..S6 with their roof strips, the conveyor spine with its legs and
## branches (to the sheds, and to the hall's north face, ending at that wall plane), the two sorting
## towers with their galleries and the link to the hall, the drone roost, the substation.
## Numbers: mailyard/plan.gd. Helpers: mailyard/kit.gd.


func build(p_b) -> void:
	begin_my(p_b, 14)
	_spine_and_sheds()
	_roost_and_substation()


# -------------------------------------------------------------------------------------------
# 7 / 8 / 9  conveyor spine with branches, the six sheds, the sorting towers and galleries

func _spine_and_sheds() -> void:
	var y := P.deck_y()
	var y3 := P.layer_y(P.L3)
	var s := P.SINK
	var sp: Array = P.SPINE
	rbox(sp, y3, y3 + P.SPINE_H)
	var dm: float = (sp[2] + sp[3]) * 0.5
	var lw := P.SPINE_LEG_W * 0.5
	for x in P.SPINE_LEG_XS:
		box(x - lw, x + lw, y - s, y3 + s, dm - lw, dm + lw, pier_sh)
	for x0 in P.SHED_X0S:
		var x1: float = x0 + P.SHED_W
		box(x0, x1, y - s, y3, P.SHED_D[0], P.SHED_D[1], wall)
		box(x0 + P.SHED_ROOF_INSET, x1 - P.SHED_ROOF_INSET, y3 - s, y3 + P.SHED_ROOF_H,
			P.SHED_D[0] + P.SHED_ROOF_INSET, P.SHED_D[1] - P.SHED_ROOF_INSET, wall)
		# branch from the spine to the shed's south face, centred on the shed roof line
		box(x0 + 25.0, x0 + 45.0, y3 - 10.0, y3 + 10.0, sp[3] - s, P.SHED_D[0] + s, wall)
	for xc in P.SPINE_HALL_BRANCH_XS:
		box(xc - 10.0, xc + 10.0, y3, y3 + P.SPINE_H, P.HALL[3] - s, sp[2] + s, wall)
	for r in P.SORT_TOWERS:
		rbox(r, y - s, P.layer_y(P.L5))
	for g in P.TOWER_GALLERIES:
		box(g[0], g[1], y3, y3 + P.GALLERY_H, g[2] - s, g[3] + s, wall)
	var hl: Array = P.HALL_LINK
	box(hl[0] - s, hl[1] + s, y + P.HALL_LINK_Y, y + P.HALL_LINK_Y + P.GALLERY_H, hl[2], hl[3], wall)


# -------------------------------------------------------------------------------------------
# 13  the drone roost and the substation

func _roost_and_substation() -> void:
	var y := P.deck_y()
	var s := P.SINK
	rbox(P.ROOST, y - s, P.layer_y(P.L5))
	rbox(P.SUBSTATION, y - s, y + P.SUBSTATION_H)
