extends "res://mailyard/kit.gd"
## TERRITORY base: the deck slab, what carries it (plinth or stilts, plan UNDER), the outer wall
## with the rail gate lintel, the four corner pylons. The deck's walking surface belongs here; any
## paving on it goes here too (none yet). Numbers: mailyard/plan.gd. Helpers: mailyard/kit.gd.


func build(p_b) -> void:
	begin_my(p_b, 11)
	_deck()
	_walls()


# -------------------------------------------------------------------------------------------
# 2  the deck and its piers

func _deck() -> void:
	var y := P.deck_y()
	rbox(P.DECK, y - P.DECK_T, y)
	if P.UNDER == "stilts":
		for x in P.PIER_XS:
			for d in P.PIER_DS:
				support(x, d, P.PIER_W, y - P.DECK_T)
		return
	# the plinth: stepped closed solids from the slab's underside down to the ground, each step
	# wider than the one above, with broad buttress fins on the north and south faces
	var top := y - P.DECK_T + P.SINK
	var h := top - P.ground_y()
	var ya := top
	var dk: Array = P.DECK
	for i in P.PLINTH_FRACS.size():
		var yb: float = top - h * float(P.PLINTH_FRACS[i])
		var w := P.PLINTH_STEP * i
		var r := [dk[0] - w, dk[1] + w, dk[2] - w, dk[3] + w]
		var ytop := ya + (P.SINK if i > 0 else 0.0)   # each step runs 1 m up into the one above
		rbox(r, yb, ytop)
		var fw := P.FIN_W * 0.5
		for x in P.FINS_SOUTH_X:
			box(x - fw, x + fw, yb, ytop, r[2] - P.FIN_PROUD, r[2] + P.SINK, pier_sh)
		for x in P.FINS_NORTH_X:
			box(x - fw, x + fw, yb, ytop, r[3] - P.SINK, r[3] + P.FIN_PROUD, pier_sh)
		ya = yb


# -------------------------------------------------------------------------------------------
# 1 / 18  the outer wall, the rail gate lintel, the corner pylons

func _walls() -> void:
	var y0 := P.deck_y() - P.SINK
	var y1 := P.deck_y() + P.WALL_H
	var t := P.WALL_T
	var s := P.SINK
	var cw := P.CORNER_W
	# north, between the NW and NE pylons
	box(P.X0 + cw - s, P.X1 - cw + s, y0, y1, P.D_NORTH - t, P.D_NORTH, wall)
	# west, between the SW and NW pylons
	box(P.X0, P.X0 + t, y0, y1, P.D_QUAY + cw - s, P.D_NORTH - cw + s, wall)
	# east: SE pylon .. rail gate .. gatehouse .. NE pylon
	var g0: float = P.RAIL_GATE_D - P.RAIL_W * 0.5
	var g1: float = P.RAIL_GATE_D + P.RAIL_W * 0.5
	var e0 := P.X1 - t
	box(e0, P.X1, y0, y1, P.D_QUAY + cw - s, g0, wall)
	box(e0, P.X1, y0, y1, g1, P.GATEHOUSE[2] + s, wall)
	box(e0, P.X1, y0, y1, P.GATEHOUSE[3] - s, P.D_NORTH - cw + s, wall)
	box(e0, P.X1, P.deck_y() + P.RAIL_GATE_H, y1, g0 - s, g1 + s, wall)   # rail gate lintel
	for r in P.CORNERS:
		rbox(r, y0, P.deck_y() + P.CORNER_H)
