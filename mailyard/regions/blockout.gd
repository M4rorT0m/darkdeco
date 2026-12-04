extends "res://backdrop/base.gd"
## THE MAIL YARD as a BLOCKOUT: every part of mailyard/plan.gd as plain closed stone boxes at true
## size (no windows, signs, figures, detail). The numbers live in the plan; this file only turns
## them into solids. Stone: the shared palette and height gradient of backdrop/base.gd
## (wall_col: WALL / WALL_X, DEEP on faces looking up or down). The only warm things are the five
## beacon lamps and the band round the HQ's control head (Plan LIT, unshaded).
## Every solid closes itself; solids that meet overlap by P.SINK so no two faces share a plane.

const P = preload("res://mailyard/plan.gd")
const Builder = preload("res://scripts/builder.gd")

var wall: Callable
var pier_sh: Callable


func build(p_b) -> void:
	begin(p_b, P.layer_y(P.L4), 1)
	wall = Callable(self, "wall_col")
	pier_sh = Callable(self, "pier_col")
	_deck()
	_walls()
	_hall()
	_crates()
	_fingers()
	_spine_and_sheds()
	_rail()
	_gate()
	_hq_and_others()


# -------------------------------------------------------------------------------------------
# helpers

func rbox(r: Array, y0: float, y1: float, sh = null) -> void:
	box(r[0], r[1], y0, y1, r[2], r[3], wall if sh == null else sh)


## A box in the light colour on every face (lamps, the HQ band): unshaded, barely fogged.
func lit_box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float) -> void:
	var s := {"all": P.LIT, "light": 0.0, "fog": 0.3}
	var z0 := -d0
	var z1 := -d1
	b.quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), s, Kit.N_NORTH)
	b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), s, Kit.N_SOUTH)
	b.quad(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), s, Kit.N_EAST)
	b.quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), s, Kit.N_WEST)
	b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), s, Kit.N_UP)
	b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), s, Kit.N_DOWN)


## A battered block: footprint r at y0, inset by `inset` on every side at y1 (a frustum).
func frustum(r: Array, inset: float, y0: float, y1: float) -> void:
	frustum2(r, [r[0] + inset, r[1] - inset, r[2] + inset, r[3] - inset], y0, y1)


## A closed tapered block: footprint r0 [x0, x1, d0, d1] at y0 turning into r1 at y1.
func frustum2(r: Array, r1: Array, y0: float, y1: float) -> void:
	var lo := [Vector2(r[0], r[2]), Vector2(r[1], r[2]), Vector2(r[1], r[3]), Vector2(r[0], r[3])]
	var hi := [Vector2(r1[0], r1[2]), Vector2(r1[1], r1[2]), Vector2(r1[1], r1[3]), Vector2(r1[0], r1[3])]
	var mid := Vector2((r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5)
	for i in 4:
		var j := (i + 1) % 4
		var q := PackedVector3Array([Vector3(lo[i].x, y0, -lo[i].y), Vector3(lo[j].x, y0, -lo[j].y),
			Vector3(hi[j].x, y1, -hi[j].y), Vector3(hi[i].x, y1, -hi[i].y)])
		var n: Vector3 = Builder.newell(q).normalized()
		var o: Vector2 = (lo[i] + lo[j]) * 0.5 - mid
		if Vector2(n.x, -n.z).dot(o) < 0.0:
			n = -n
		b.quad(q[0], q[1], q[2], q[3], wall, n)
	var top := PackedVector3Array()
	var bot := PackedVector3Array()
	for k in 4:
		top.append(Vector3(hi[k].x, y1, -hi[k].y))
		bot.append(Vector3(lo[k].x, y0, -lo[k].y))
	b.poly(top, Plan.DEEP, Kit.N_UP)
	b.poly(bot, Plan.DEEP, Kit.N_DOWN)


## A square support pier centred (x, d), from the ground up into a slab whose underside is y_top.
func support(x: float, d: float, w: float, y_top: float) -> void:
	box(x - w * 0.5, x + w * 0.5, P.ground_y(), y_top + P.SINK, d - w * 0.5, d + w * 0.5, pier_sh)


## A heavy plain pier under a link outside the wall: LINK_PIER.x along x, the link's full width.
func _link_pier(x: float, d0: float, d1: float, y_top: float) -> void:
	var hx := P.LINK_PIER.x * 0.5
	box(x - hx, x + hx, P.ground_y(), y_top + P.SINK, d0 + 1.0, d1 - 1.0, pier_sh)   # 1 m inside the deck edges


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
# 10  rail head, the run to the rail gate, the viaduct stub

func _rail() -> void:
	var y := P.deck_y()
	var s := P.SINK
	for r in P.PLATFORMS:
		rbox(r, y - s, y + P.PLATFORM_H)
	rbox(P.TRACK_BED, y - s, y + P.TRACK_BED_H, pier_sh)
	var g0: float = P.RAIL_GATE_D - P.RAIL_W * 0.5
	var g1: float = P.RAIL_GATE_D + P.RAIL_W * 0.5
	# the track bed from the rail head's east end through the gate to the viaduct's end
	box(P.RAIL_HEAD[1] - s, P.viaduct_x1(), y - s, y + P.TRACK_BED_H, g0 + 2.0, g1 - 2.0, pier_sh)
	# viaduct slab: from inside the deck edge out to the stub's end, on plain piers
	box(P.X1 - 10.0, P.viaduct_x1(), y - P.VIADUCT_T, y, g0, g1, wall)
	for x in P.link_pier_xs(P.viaduct_x1()):
		_link_pier(x, g0, g1, y - P.VIADUCT_T)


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
		_link_pier(x, P.GATE_D[0], P.GATE_D[1], y - P.GATE_BRIDGE_T)


# -------------------------------------------------------------------------------------------
# 12 / 13  HQ (battered keep, tower, control head with the amber band) and the rest

func _hq_and_others() -> void:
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
	rbox(P.EXCHANGE, y - s, P.layer_y(P.L3) + P.EXCHANGE_H)
	rbox(P.ROOST, y - s, P.layer_y(P.L5))
	rbox(P.SUBSTATION, y - s, y + P.SUBSTATION_H)
