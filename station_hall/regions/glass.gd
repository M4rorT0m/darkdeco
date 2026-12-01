extends RefCounted
## GLASS: the hall's north wall, ONE great glowing glass wall (the scene's warm focal place):
## clean glowing glass, brighter at the bottom, a few thin bars, behind five dark stone mullion
## piers (station/regions/station.gd MULL_*), under a stone band at the ceiling. Painted light
## falls on the piers' sides, the band's underside and the platform in front (kit.gd sources,
## plus a soft warm wash on the north platform's floor and a hot heart low in each bay).

const K = preload("res://station_hall/regions/kit.gd")
const Plan = preload("res://station_hall/plan.gd")

const HEART := Color("#f6c27a")
## the glass tiers: [y0, y1, intensity, bottom_boost, top_dim]
const TIERS := [[0.45, 11.0, 0.72, 0.8, 0.25], [11.5, 23.0, 0.42, 0.25, 0.35], [23.5, 35.4, 0.26, 0.2, 0.45]]
const TRANSOM := 0.5


func build(b) -> void:
	K.begin(b)
	var hx := Plan.HALL_HX
	var dn := Plan.HALL_N
	var y1 := Plan.GLASS_TOP
	var pier := K.paint_f(K.PIER, K.SLATE_X)
	# the stone band over the glass and the mullion piers
	K.sbox(b, -hx - 1.0, hx + 1.0, y1, Plan.CEIL_Y + 1.0, dn - 0.8, dn + 0.3, pier, 2.5)
	for x in Plan.MULL_X:
		K.sbox(b, x - Plan.MULL_W * 0.5, x + Plan.MULL_W * 0.5, 0.0, y1, dn - Plan.MULL_OUT, dn + 0.3, pier, 2.0, "sewu")
	# a dark sill under the glass (the glass starts a little above the platform)
	K.sbox(b, -hx - 1.0, hx + 1.0, Plan.DECK_Y, 0.45, dn - 0.25, dn + 0.3, pier, 2.5, "su")
	# the glass, bay by bay
	var xs: Array = [-hx]
	for x in Plan.MULL_X:
		xs.append(x - Plan.MULL_W * 0.5)
		xs.append(x + Plan.MULL_W * 0.5)
	xs.append(hx)
	var zg := -(dn - 0.02)
	# three tiers, each its own pane: bright low, dimmer and dimmer up (the glass is "brighter
	# at the bottom" as a whole), with a slim stone transom between them
	var trans := K.paint_f(K.PIER, K.SLATE_X)
	for i in range(0, xs.size(), 2):
		var xa: float = xs[i]
		var xb: float = xs[i + 1]
		b.view_origin = Vector3((xa + xb) * 0.5, 10.0, zg + 1000.0)
		for tier in TIERS:
			b.window(Vector3(xa, tier[0], zg), Vector3(xb, tier[0], zg), Vector3(xb, tier[1], zg), Vector3(xa, tier[1], zg), {
				"color": K.GLASS, "cols": 2, "rows": 1, "bar": 0.004, "intensity": tier[2],
				"bottom_boost": tier[3], "top_dim": tier[4], "mullion": 0.12, "fog": 0.0})
		_heart(b, xa, xb, 0.45, TIERS[0][1], zg + 0.06)
	K.begin(b)
	for tier in TIERS:
		if float(tier[1]) < y1 - 0.1:
			K.sbox(b, -hx - 1.0, hx + 1.0, tier[1], float(tier[1]) + TRANSOM, dn - 0.35, dn + 0.3, trans, 2.5, "sub")
	K.begin(b)
	_floor_wash(b)


## a hot heart low in a bay (additive, soft on all sides)
func _heart(b, xa: float, xb: float, y0: float, y1: float, z: float) -> void:
	var xm := (xa + xb) * 0.5
	var ym := y0 + (y1 - y0) * 0.14
	var yt := y0 + (y1 - y0) * 0.55
	var hot := Color(HEART, 0.42)
	var off := Color(HEART, 0.0)
	for sd in [[xa, xm, off, hot], [xm, xb, hot, off]]:
		var ca: Color = sd[2]
		var cb: Color = sd[3]
		b.glow_poly(PackedVector3Array([Vector3(sd[0], y0, z), Vector3(sd[1], y0, z), Vector3(sd[1], ym, z), Vector3(sd[0], ym, z)]),
			[Color(ca, ca.a * 0.7), Color(cb, cb.a * 0.7), cb, ca], 1.0, 0.0)
		b.glow_poly(PackedVector3Array([Vector3(sd[0], ym, z), Vector3(sd[1], ym, z), Vector3(sd[1], yt, z), Vector3(sd[0], yt, z)]),
			[ca, cb, Color(cb, 0.0), Color(ca, 0.0)], 1.0, 0.0)


## the warm light lying on the north platform in front of the glass: strongest at the sill,
## gone at the platform edge; dark gaps behind the mullion piers (their shadows fall south)
func _floor_wash(b) -> void:
	var y := 0.012
	var d1 := Plan.HALL_N - 0.25
	var d0 := Plan.PLAT_N[0] + 0.3
	var xs: Array = [-Plan.HALL_HX]
	for x in Plan.MULL_X:
		xs.append(x - Plan.MULL_W * 0.5 - 0.6)
		xs.append(x + Plan.MULL_W * 0.5 + 0.6)
	xs.append(Plan.HALL_HX)
	var warm := Color("#c98a4e")
	for i in range(0, xs.size(), 2):
		var xa: float = xs[i]
		var xb: float = xs[i + 1]
		K.spill(b, [K.W(xa, y, d1), K.W(xb, y, d1), K.W(xb, y, d0), K.W(xa, y, d0)], warm, [0.16, 0.16, 0.0, 0.0])
