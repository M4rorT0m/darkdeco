extends "res://mailyard/kit.gd"
## TERRITORY hq: the HQ (battered keep, tower, control head with the amber band), the gate court
## with the visitor pad, the gatehouse with its gate, the customs house, the gate bridge stub and
## its piers. Numbers: mailyard/plan.gd. Helpers: mailyard/kit.gd.


func build(p_b) -> void:
	begin_my(p_b, 15)
	_gate()
	_hq()


# -------------------------------------------------------------------------------------------
# 11  visitor pad, gatehouse with its gate, the gate bridge stub

func _gate() -> void:
	var y := P.deck_y()
	var s := P.SINK
	c = P.PAD_C
	prism(chamfered(P.PAD_R, P.PAD_R * (2.0 - sqrt(2.0))), y - s, y + P.PAD_H, wall)
	c = Vector2.ZERO
	var gh: Array = P.GATEHOUSE
	var yt := y + P.GATEHOUSE_H
	box(gh[0], gh[1], y - s, yt, gh[2], P.GATE_D[0], wall)
	box(gh[0], gh[1], y - s, yt, P.GATE_D[1], gh[3], wall)
	box(gh[0], gh[1], y + P.GATE_H, yt, P.GATE_D[0] - s, P.GATE_D[1] + s, wall)
	box(P.X1 - 10.0, P.gate_bridge_x1(), y - P.GATE_BRIDGE_T, y, P.GATE_D[0], P.GATE_D[1], wall)
	for x in P.link_pier_xs(P.gate_bridge_x1()):
		link_pier(x, P.GATE_D[0], P.GATE_D[1], y - P.GATE_BRIDGE_T)


# -------------------------------------------------------------------------------------------
# 12 / 13  HQ (battered keep, tower, control head with the amber band), the customs house

func _hq() -> void:
	var y := P.deck_y()
	var s := P.SINK
	var y4 := P.layer_y(P.L4)
	var y6 := P.layer_y(P.L6)
	frustum(P.HQ_KEEP, P.HQ_BATTER, y - s, y4)
	rbox(P.HQ_TOWER, y4 - s, P.layer_y(P.L7))
	var hh: Array = P.HQ_HEAD
	rbox(hh, y6, y6 + P.HQ_HEAD_H)
	var b0 := y6 + P.HQ_STRIP_Y
	var b1 := b0 + P.HQ_STRIP_H
	var o := P.HQ_STRIP_PROUD
	lit_box(hh[0] - o, hh[1] + o, b0, b1, hh[2] - o, hh[2] + 0.5)      # south
	lit_box(hh[0] - o, hh[1] + o, b0, b1, hh[3] - 0.5, hh[3] + o)      # north
	lit_box(hh[0] - o, hh[0] + 0.5, b0, b1, hh[2] - o + 0.01, hh[3] + o - 0.01)   # west
	lit_box(hh[1] - 0.5, hh[1] + o, b0, b1, hh[2] - o + 0.01, hh[3] + o - 0.01)   # east
	box(P.CUSTOMS[0], P.CUSTOMS[1] + s, y - s, y + P.CUSTOMS_H, P.CUSTOMS[2], P.CUSTOMS[3], wall)   # 1 m into the east wall
