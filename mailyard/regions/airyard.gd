extends "res://mailyard/kit.gd"
## TERRITORY airyard: the five finger piers (with their fin walls or stilts), the gantry cranes,
## the beacon pylons with their shafts and amber lamps, the crate yard, the quay road (nothing
## built yet). Numbers: mailyard/plan.gd. Helpers: mailyard/kit.gd.


func build(p_b) -> void:
	begin_my(p_b, 13)
	_crates()
	_fingers()


# -------------------------------------------------------------------------------------------
# 4  the crate yard: rows of crates in three sizes, stacked 1..4 high

func _crates() -> void:
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = P.CRATE_SEED
	var pitch := P.CRATE_ROW + P.CRATE_GAP
	for blk in P.CRATE_BLOCKS:
		var d0 := P.CRATE_D0
		while d0 + P.CRATE_ROW <= P.CRATE_D1 + 0.01:
			var x: float = blk[0]
			while true:
				var sz: float = P.CRATE_SIZES[rng2.randi_range(0, P.CRATE_SIZES.size() - 1)]
				if x + sz > blk[1] + 0.01:
					sz = P.CRATE_SIZES[0]
					if x + sz > blk[1] + 0.01:
						break
				var n := rng2.randi_range(1, maxi(1, mini(P.CRATE_MAX_STACK, int(54.0 / sz))))
				var y := P.deck_y() - 0.5
				for k in n:
					var ins := 0.4 * k
					box(x + ins, x + sz - ins, y, y + sz + 0.2, d0 + ins, d0 + P.CRATE_ROW - ins, wall)
					y += sz
				x += sz + P.CRATE_GAP
			d0 += pitch


# -------------------------------------------------------------------------------------------
# 5 / 6  finger piers, gantry cranes, beacon pylons

func _fingers() -> void:
	var y := P.deck_y()
	var yb := y - P.FINGER_T
	for i in P.FINGER_XS.size():
		var xc: float = P.FINGER_XS[i]
		var hw := P.FINGER_W * 0.5
		box(xc - hw, xc + hw, yb, y, P.FINGER_D[0], P.FINGER_D[1] + 5.0, wall)   # 5 m into the deck
		if P.UNDER == "stilts":
			for d in P.FINGER_PIER_DS:
				for sx in [-1.0, 1.0]:
					support(xc + sx * P.FINGER_PIER_OFF, d, P.FINGER_PIER_W, yb)
		else:
			# one fin wall under the centre line, down to the ground, battered in x
			var ft := P.PIER_FIN_T * 0.5
			var fb := ft + P.PIER_FIN_BATTER
			var fd0: float = P.FINGER_D[0] + 5.0
			var fd1: float = P.FINGER_D[1] + 5.0
			frustum2([xc - fb, xc + fb, fd0, fd1], [xc - ft, xc + ft, fd0, fd1], P.ground_y(), yb + P.SINK)
		# gantry crane: two legs either side of the pier, a sill under the slab, the boom on top
		var dc: float = P.CRANE_DS[i]
		var hd := P.CRANE_LEG.y * 0.5
		var top := y + P.CRANE_TOP
		var boom0 := top - P.CRANE_BOOM_H
		var sill0 := yb - P.CRANE_SILL_H
		for sx in [-1.0, 1.0]:
			var lx: float = xc + sx * P.CRANE_LEG_SPAN * 0.5
			box(lx - P.CRANE_LEG.x * 0.5, lx + P.CRANE_LEG.x * 0.5, sill0 + P.SINK, boom0 + P.SINK, dc - hd, dc + hd, pier_sh)
		var sx0: float = xc - P.CRANE_LEG_SPAN * 0.5 - P.CRANE_LEG.x * 0.5
		box(sx0, -sx0 + 2.0 * xc, sill0, yb + P.SINK, dc - hd + 1.0, dc + hd - 1.0, pier_sh)
		box(xc - P.CRANE_BOOM_L * 0.5, xc + P.CRANE_BOOM_L * 0.5, boom0, top, dc - P.CRANE_BOOM_D * 0.5, dc + P.CRANE_BOOM_D * 0.5, pier_sh)
		var cx: float = xc + P.CRANE_CAB_X
		box(cx - P.CRANE_CAB.x * 0.5, cx + P.CRANE_CAB.x * 0.5, boom0 - P.CRANE_CAB.y, boom0 + P.SINK,
			dc - P.CRANE_CAB.z * 0.5, dc + P.CRANE_CAB.z * 0.5, wall)
		# beacon pylon on the pier head, one amber lamp on its flat top
		var bh := P.BEACON * 0.5
		var y3 := P.layer_y(P.L3)
		var by0 := y - P.SINK if P.UNDER == "stilts" else P.ground_y()   # a solid shaft down into the haze
		box(xc - bh, xc + bh, by0, y3, P.BEACON_D[0], P.BEACON_D[1], wall)
		var lc: float = (P.BEACON_D[0] + P.BEACON_D[1]) * 0.5
		var l := P.LAMP * 0.5
		lit_box(xc - l, xc + l, y3 - 0.2, y3 + P.LAMP, lc - l, lc + l)
