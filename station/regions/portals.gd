extends "res://station/kit.gd"
## Part "portals" of scene "station": the two mouths of the tunnel (west and east faces), the
## track stubs and the rails. Plan: station/plan.gd (PORTAL_RINGS, PORTAL_CROWN, STUB_*).
##
## FORM: round each mouth a GIANT nested portal so the hole reads from 600 m: three square rings
##   round the clear opening (TUN_HW x TUN_H), each wider, taller and further proud than the one
##   inside it (nested reveals stepping in toward the opening), every ring a closed U of two posts
##   and a lintel plus a sill bar under the deck band; above the outer ring a stepped crown of two
##   blocks. Lighter edge strips on the post fronts. All dark stone: no light on the portals.
## STUBS: the deck continues out of each mouth as a thin band (STUB_T deep) to x = +-STUB_X with a
##   slim lighter kerb along its top edges, on one slim pier mid canyon (STUB_PIER_X) that runs
##   down to the ground with a stepped head; the two tracks' rails run from stub end to stub end.
##   The track deck is not walkable: no railing.
## Axes: x east, d north (world z = -d), y up. Face 2 east (t = -d), face 3 west (t = d).

const STEEL := Color("#2b383d")


func build(p_b) -> void:
	start(p_b, 5503, [S.deck_y() - S.STUB_T, S.deck_y() - S.PORTAL_DOWN])
	c = Vector2.ZERO
	for face in [2, 3]:
		_portal(face)
	_stubs()
	_rails()


func _portal(face: int) -> void:
	var cc := S.core_x()
	var tc := S.portal_tc(face)
	var yd := S.deck_y()
	var yb := yd - S.PORTAL_DOWN
	var ys := yd - S.STUB_T
	var gt0 := 0.0
	var k := 0
	var gy0 := 0.0
	var proud := 0.0
	for r in S.PORTAL_RINGS:
		var gt: float = r[0]
		var gy: float = r[1]
		proud = r[2]
		var ti := S.TUN_HW + gt0
		var to := S.TUN_HW + gt
		var yi := S.tunnel_top() + gy0
		var yo := S.tunnel_top() + gy
		var o1 := cc + proud
		var psh := Callable(self, "ring_col").bind(face, k)
		face_box(face, tc - to, tc - ti, cc - 0.2, o1, yb, yo, psh)
		face_box(face, tc + ti, tc + to, cc - 0.2, o1, yb, yo, psh)
		face_box(face, tc - ti, tc + ti, cc - 0.2, o1, yi, yo, psh)
		face_box(face, tc - ti, tc + ti, cc - 0.2, o1, yb, ys, psh)
		pier_edges(face, tc - to, tc - ti, o1, yb, yo)
		pier_edges(face, tc + ti, tc + to, o1, yb, yo)
		gt0 = gt
		gy0 = gy
		k += 1
	# the stepped crown above the outer ring
	var psh := Callable(self, "ring_col").bind(face, k - 1)
	var y := S.tunnel_top() + gy0
	for s in S.PORTAL_CROWN:
		var hw: float = s[0]
		var hh: float = s[1]
		face_box(face, tc - hw, tc + hw, cc - 0.2, cc + proud, y, y + hh, psh)
		pier_edges(face, tc - hw, tc + hw, cc + proud, y, y + hh)
		y += hh


func _stubs() -> void:
	var cc := S.core_x()
	var yd := S.deck_y()
	var d0 := S.tun_d0()
	var d1 := S.tun_d1()
	for sx in [-1.0, 1.0]:
		var xa: float = cc - 0.2 if sx > 0 else -S.STUB_X
		var xb: float = S.STUB_X if sx > 0 else -cc + 0.2
		box(xa, xb, yd - S.STUB_T, yd, d0, d1, Callable(self, "band_col"))
		# the slim lighter kerb along both top edges
		for dd in [[d0 - 0.12, d0 + 0.5], [d1 - 0.5, d1 + 0.12]]:
			box(xa, xb, yd - 0.8, yd + 0.15, dd[0], dd[1], Callable(self, "edge_col"))
		# a slim pier mid canyon, down to the ground, with a stepped head under the band
		var px: float = sx * S.STUB_PIER_X
		var hw := S.STUB_PIER_W * 0.5
		var yb := yd - S.STUB_T
		box(px - hw, px + hw, S.ground_y(), yb - 6.0, d0 + 3.0, d1 - 3.0, Callable(self, "pier_col"))
		box(px - hw - 1.2, px + hw + 1.2, yb - 6.0, yb - 3.0, d0 + 1.5, d1 - 1.5, Callable(self, "pier_col"))
		box(px - hw - 2.4, px + hw + 2.4, yb - 3.0, yb, d0 + 0.5, d1 - 0.5, Callable(self, "pier_col"))


func _rails() -> void:
	var yd := S.deck_y()
	var sh := Callable(self, "rail_col")
	for dt in S.TRACK_DS:
		for s in [-0.5, 0.5]:
			var dr: float = float(dt) + s * S.RAIL_GAUGE
			box(-S.STUB_X, S.STUB_X, yd, yd + S.RAIL_TOP, dr - 0.08, dr + 0.08, sh)


## The rings: fronts a step lighter ring by ring outward, the reveals between them (faces looking
## along the face or toward the opening) a step darker, so the nested steps read from far.
func ring_col(p: Vector3, n: Vector3, face: int, k: int) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	if n.dot(_n3(face)) > 0.5:
		return pier_col(p, n).lerp(Plan.EDGE, 0.05 + 0.07 * float(k))
	return wall_col(p, n).lerp(Plan.DEEP, 0.4)


func rail_col(p: Vector3, n: Vector3) -> Color:
	if n.y < -0.5:
		return Plan.DEEP
	return hall_lit(STEEL.lerp(Plan.EDGE, 0.25) if n.y > 0.5 else STEEL, p, n)
