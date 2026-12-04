extends "res://mailyard/kit.gd"
## TERRITORY hall: the Great Depot Hall (plan HALL), a hollow shell with seven doors, its own floor
## and roof, the roof monitor, the two crane bridges inside. The conveyor branches that reach its
## north face belong to sheds; trunks entering it belong to tubes. Numbers: mailyard/plan.gd.


func build(p_b) -> void:
	begin_my(p_b, 12)
	_hall()


# -------------------------------------------------------------------------------------------
# 3  the Great Depot Hall: a hollow shell with seven doors, roof monitor, two crane bridges

func _hall() -> void:
	var h: Array = P.HALL
	var t := P.HALL_SHELL
	var s := P.SINK
	var y0 := P.deck_y() - s
	var yr := P.layer_y(P.L4) - t           # underside of the roof slab
	var yd := P.deck_y() + P.HALL_DOOR_H    # door head
	var hw := P.HALL_DOOR_W * 0.5
	# roof slab over the whole footprint; walls run up into it
	rbox(h, yr, P.layer_y(P.L4))
	# south wall (d h2 .. h2 + t) with five doors: piers between doors, lintels above
	var xs: Array = [h[0]]
	for xc in P.HALL_DOORS_X:
		xs.append(xc - hw)
		xs.append(xc + hw)
	xs.append(h[1])
	for i in range(0, xs.size(), 2):
		box(xs[i], xs[i + 1], y0, yr + s, h[2], h[2] + t, wall)
	for xc in P.HALL_DOORS_X:
		box(xc - hw - s, xc + hw + s, yd, yr + s, h[2], h[2] + t, wall)
	# north wall, plain
	box(h[0], h[1], y0, yr + s, h[3] - t, h[3], wall)
	# end walls (between the long walls) with one door each
	var dd0 := P.HALL_END_DOOR_D - hw
	var dd1 := P.HALL_END_DOOR_D + hw
	for xr in [[h[0], h[0] + t], [h[1] - t, h[1]]]:
		box(xr[0], xr[1], y0, yr + s, h[2] + t - s, dd0, wall)
		box(xr[0], xr[1], y0, yr + s, dd1, h[3] - t + s, wall)
		box(xr[0], xr[1], yd, yr + s, dd0 - s, dd1 + s, wall)
	# the roof monitor
	rbox(P.MONITOR, P.layer_y(P.L4) - s, P.layer_y(P.L4) + P.MONITOR_H)
	# crane bridges: beams across the span, ends buried in the long walls
	var yc := P.deck_y() + P.CRANE_BRIDGE_Y
	for xc in P.CRANE_BRIDGE_XS:
		box(xc - P.CRANE_BRIDGE_W * 0.5, xc + P.CRANE_BRIDGE_W * 0.5, yc - P.CRANE_BRIDGE_H * 0.5,
			yc + P.CRANE_BRIDGE_H * 0.5, h[2] + t - s, h[3] - t + s, pier_sh)
