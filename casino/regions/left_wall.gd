extends RefCounted
## LEFT WALL: the tall wall at the head of the stairs (dark recesses, lighter pilaster faces,
## the amber light strips, the sunburst emblem and the door under it), and the far bay seen
## between this wall and the great arch: a long gallery with a thin railing along a glazed
## side wall, the dark arch and the slit under it. Owner: left. Notes: casino/notes/left.md.
##
## The door wall stands square to the stairs (casino/regions/stairs.gd): it is the plane
## r = ST.R_WALL of the stair frame, 17.4 deg off the hall axis, so the hall narrows toward
## the great arch. Columns below are concept px (the entry frame); every strip keeps its
## concept column, and level edges get the mild slant the concept shows.
## The gallery wall is a true side wall (x = GX): the concept's balcony edge and rail run
## exactly through the vanishing point, which only a wall parallel to the axis gives.

const K = preload("res://casino/regions/kit.gd")
const ST = preload("res://casino/regions/stairs.gd")

const RW := ST.R_WALL
const PROUD := 0.12           ## pilaster faces stand this far in front of the recess plane
const RP := 6.08              ## the plane of the pilaster faces (RW - PROUD)
const Y_HI := 32.0
const Y_SPLIT := 12.2         ## above this nothing is in the entry frame: one flat piece

# ---- far bay ----
const GX := -20.6             ## the glazed side wall
const GE := -18.1             ## the gallery's edge (its rail)
const GY := 6.9               ## gallery floor (pinned: a figure's feet at (-19.4, 6.9, -104))
const G_D0 := 80.0
const G_D1 := 150.0
const WIN_D0 := 108.0         ## the glazing: concept u 572..688
const WIN_D1 := 140.9

# ---- the lighter faces of the wall: [u0, u1, color stops over the entry-frame rows] ----
const BANDS := [
	[53.0, 77.0, [[0.0, "#121a21"], [150.0, "#171e25"], [260.0, "#1e2327"], [340.0, "#252729"], [620.0, "#1e2328"]]],
	[103.0, 128.0, [[0.0, "#1d2327"], [120.0, "#1f2327"], [400.0, "#24272a"], [620.0, "#232629"]]],
	[174.0, 208.0, [[0.0, "#1f252a"], [142.0, "#2b2c2d"], [219.0, "#3a3330"], [260.0, "#523d31"], [290.0, "#6c4832"],
		[314.0, "#855333"], [330.0, "#a26035"], [342.0, "#b66c38"], [350.0, "#c4743a"], [358.0, "#d47e3e"], [364.0, "#e48b42"]]],
	[251.0, 273.0, [[0.0, "#25282b"], [198.0, "#2e2e2e"], [284.0, "#33312f"], [300.0, "#463931"], [320.0, "#5c4131"],
		[334.0, "#714a32"], [347.0, "#875433"], [358.0, "#9e5e33"], [369.0, "#b16936"], [376.0, "#c3733a"], [380.0, "#d8803b"]]],
	[393.0, 414.0, [[0.0, "#1a2227"], [122.0, "#2a2b2d"], [275.0, "#2e2e2f"], [295.0, "#433831"], [325.0, "#5e4231"],
		[343.0, "#794e33"], [355.0, "#905935"], [363.0, "#a36236"], [373.0, "#b86e39"], [384.0, "#cc7b3c"], [400.0, "#db8641"]]],
	[446.0, 465.0, [[0.0, "#1b2329"], [240.0, "#2c2d2e"], [270.0, "#353230"], [312.0, "#503c30"], [340.0, "#6a4731"],
		[359.0, "#865433"], [374.0, "#a06135"], [386.0, "#b86e37"], [395.0, "#cb7b3c"], [407.0, "#da843e"]]],
	[470.0, 481.0, [[0.0, "#1b2329"], [250.0, "#2a2b2d"], [282.0, "#34302e"], [331.0, "#4c3b31"], [375.0, "#654632"], [410.0, "#774f34"]]],
]
## where each lit strip ends (concept row at its middle) and the tone of the face below it
const STRIP_END := {174.0: [364.0, "#161e24"], 251.0: [380.0, "#343231"], 393.0: [401.0, "#272a2c"],
	446.0: [408.0, "#272a2a"], 470.0: [411.0, "#262c2f"]}


func build(b) -> void:
	K.begin(b)
	_recess(b)
	_bands(b)
	_strip_a(b)
	_warm_block(b)
	_panel(b)
	_sunburst(b)
	_parapet(b)
	_bay(b)


# ---- helpers ----

## a face on the vertical plane r between concept columns u0..u1 and heights y0..y1, cut
## into n pieces so a color field over the entry-frame rows reads as a smooth gradient
func _face(b, r: float, u0: float, u1: float, y0: float, y1: float, shade, n: int = 1) -> void:
	var wa: float = ST.w_at(u0, r)
	var wb: float = ST.w_at(u1, r)
	for i in n:
		var ya: float = lerpf(y0, y1, float(i) / n)
		var yb: float = lerpf(y0, y1, float(i + 1) / n)
		b.quad(ST.sp(r, wa, ya), ST.sp(r, wb, ya), ST.sp(r, wb, yb), ST.sp(r, wa, yb), shade, ST.NF)


## color = ramp over the entry-frame row
func _rows(stops: Array) -> Callable:
	return K.field(func(_u: float, v: float) -> Color: return K.ramp(v, stops))


## color = ramp over the entry-frame column
func _cols(stops: Array) -> Callable:
	return K.field(func(u: float, _v: float) -> Color: return K.ramp(u, stops))


## concept px polygon -> world points on the plane r
func _on(px: Array, r: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for q in px:
		out.append(ST.on_r(q.x, q.y, r))
	return out


# ---- the door wall ----

## the dark recess plane, from far left of the frame to the wall's end pier (u 513), and a
## closed back so it is a real slab
func _recess(b) -> void:
	var sh: Callable = _rows([[0.0, "#0d151b"], [250.0, "#10181e"], [330.0, "#182026"], [420.0, "#1c2328"], [640.0, "#151d23"]])
	_face(b, RW, -420.0, 513.0, 0.0, Y_SPLIT, sh, 30)
	_face(b, RW, -420.0, 513.0, Y_SPLIT, Y_HI, K.S("#0d151b"))
	var wl: float = ST.w_at(-420.0, RW)
	var wr: float = ST.w_at(513.0, RW)
	ST.obox(b, RW + 0.002, RW + 1.2, wr, wl, 0.0, Y_HI, K.S(K.BLACK))
	# the two recesses beside lit strips catch a little of their light low down
	_face(b, RW - 0.004, 209.0, 250.0, ST.y_on_r(230.0, 372.0, RW), ST.y_on_r(230.0, 250.0, RW),
		_rows([[250.0, "#10181e"], [300.0, "#1a2126"], [345.0, "#262828"], [372.0, "#2a2928"]]), 8)
	_face(b, RW - 0.004, 415.0, 445.0, ST.y_on_r(430.0, 400.0, RW), ST.y_on_r(430.0, 280.0, RW),
		_rows([[280.0, "#111a20"], [310.0, "#20262a"], [400.0, "#262a2c"]]), 8)


func _bands(b) -> void:
	for band in BANDS:
		var u0: float = band[0]
		var u1: float = band[1]
		var stops: Array = band[2]
		var y_lo := 0.0
		if STRIP_END.has(u0):
			var e: Array = STRIP_END[u0]
			y_lo = ST.y_on_r((u0 + u1) * 0.5, float(e[0]), RP)
			_face(b, RP, u0, u1, 0.0, y_lo, K.S(e[1]))
		_face(b, RP, u0, u1, y_lo, Y_SPLIT, _rows(stops), 34)
		_face(b, RP, u0, u1, Y_SPLIT, Y_HI, K.S(stops[0][1]))
		# the pilaster's side toward the camera: a slim dark return
		var w: float = ST.w_at(u0, RP)
		b.quad(ST.sp(RP, w, 0.0), ST.sp(RW, w, 0.0), ST.sp(RW, w, Y_HI), ST.sp(RP, w, Y_HI), K.S("#0c1319"), ST.NT)
		# and its other side (seen only from the head of the stairs)
		var wf: float = ST.w_at(u1, RP)
		b.quad(ST.sp(RP, wf, 0.0), ST.sp(RW, wf, 0.0), ST.sp(RW, wf, Y_HI), ST.sp(RP, wf, Y_HI), K.S("#0c1319"), -ST.NT)


## the leftmost strip sits inside its pilaster face: two lit pieces with a dark break
func _strip_a(b) -> void:
	var r: float = RP - 0.006
	var top: Callable = _rows([[121.0, "#905832"], [152.0, "#9c5e33"], [204.0, "#b06834"]])
	var low: Callable = _rows([[218.0, "#9b5e34"], [245.0, "#b46a35"], [270.0, "#c77639"], [294.0, "#d6813d"],
		[347.0, "#d6813d"], [365.0, "#c07238"], [397.0, "#b56b36"]])
	_face(b, r, 107.0, 127.5, ST.y_on_r(117.0, 204.5, r), ST.y_on_r(117.0, 121.0, r), top, 6)
	_face(b, r, 107.0, 127.5, ST.y_on_r(117.0, 398.0, r), ST.y_on_r(117.0, 217.5, r), low, 16)


## the low block beside the second strip: a face that catches its warm light
func _warm_block(b) -> void:
	var r: float = RP - 0.3
	var y1: float = ST.y_on_r(152.0, 134.0, r)
	_face(b, r, 142.0, 161.5, 0.0, y1, _rows([[134.0, "#262829"], [150.0, "#2a2a29"], [260.0, "#352e2a"],
		[470.0, "#352f2b"], [510.0, "#41332c"], [550.0, "#30302d"], [620.0, "#2a2b2c"]]), 30)
	var w: float = ST.w_at(142.0, r)
	b.quad(ST.sp(r, w, 0.0), ST.sp(RW, w, 0.0), ST.sp(RW, w, y1), ST.sp(r, w, y1), K.S("#0f161c"), ST.NT)
	var w2: float = ST.w_at(161.5, r)
	b.quad(ST.sp(r, w, y1), ST.sp(r, w2, y1), ST.sp(RW, w2, y1), ST.sp(RW, w, y1), K.S("#1c2126"), Vector3.UP)
	b.quad(ST.sp(r, w2, 0.0), ST.sp(RW, w2, 0.0), ST.sp(RW, w2, y1), ST.sp(r, w2, y1), K.S("#0f161c"), -ST.NT)


## the central panel with the door: the panel face, the dark door under a lit lintel
func _panel(b) -> void:
	var y_land: float = ST.Y_TOP
	var y_head: float = ST.y_on_r(331.0, 292.5, RP)       # underside of the lintel
	_face(b, RP, 280.0, 382.0, y_head, Y_SPLIT, _rows([[0.0, "#21262a"], [75.0, "#24272a"], [143.0, "#2c2c2d"], [280.0, "#2e2e2e"]]), 16)
	_face(b, RP, 280.0, 382.0, Y_SPLIT, Y_HI, K.S("#21262a"))
	var w: float = ST.w_at(280.0, RP)
	b.quad(ST.sp(RP, w, 0.0), ST.sp(RW, w, 0.0), ST.sp(RW, w, Y_HI), ST.sp(RP, w, Y_HI), K.S("#0c1319"), ST.NT)
	var wf: float = ST.w_at(382.0, RP)
	b.quad(ST.sp(RP, wf, 0.0), ST.sp(RW, wf, 0.0), ST.sp(RW, wf, Y_HI), ST.sp(RP, wf, Y_HI), K.S("#0c1319"), -ST.NT)
	# door surround and leaf (flat tones; the leaf is lighter low down, where the stairs' light reaches)
	_face(b, RP, 280.0, 382.0, 0.0, y_head, K.S("#1f2529"))
	var y_mid: float = ST.y_on_r(331.0, 380.5, RP)
	_face(b, RP - 0.004, 289.0, 370.5, y_mid, y_head, K.S("#1b2227"))
	_face(b, RP - 0.004, 289.0, 370.5, y_land, y_mid, K.S("#27292b"))
	# the lintel: a slim lit ledge, brightest at its middle (a small lamp sits there)
	var rl: float = RP - 0.05
	var wa: float = ST.w_at(287.0, rl)
	var wb: float = ST.w_at(376.0, rl)
	var amber: Callable = _cols([[287.0, "#5a4130"], [308.0, "#7a4e32"], [323.0, "#b9743b"], [331.0, "#ef9944"],
		[339.0, "#b9743b"], [354.0, "#74492f"], [376.0, "#5e4330"]])
	var nseg := 12
	for i in nseg:
		var w0: float = lerpf(wa, wb, float(i) / nseg)
		var w1: float = lerpf(wa, wb, float(i + 1) / nseg)
		b.quad(ST.sp(rl, w0, y_head), ST.sp(rl, w1, y_head), ST.sp(rl, w1, y_head + 0.115), ST.sp(rl, w0, y_head + 0.115), amber, ST.NF)
	b.quad(ST.sp(rl, wa, y_head), ST.sp(rl, wb, y_head), ST.sp(RP, wb, y_head), ST.sp(RP, wa, y_head), K.S("#12181d"), Vector3.DOWN)
	# closed: its top and two ends
	var yt: float = y_head + 0.115
	b.quad(ST.sp(rl, wa, yt), ST.sp(rl, wb, yt), ST.sp(RP, wb, yt), ST.sp(RP, wa, yt), K.S("#5e4330"), Vector3.UP)
	b.quad(ST.sp(rl, wa, y_head), ST.sp(RP, wa, y_head), ST.sp(RP, wa, yt), ST.sp(rl, wa, yt), K.S("#3a2e27"), ST.NT)
	b.quad(ST.sp(rl, wb, y_head), ST.sp(RP, wb, y_head), ST.sp(RP, wb, yt), ST.sp(rl, wb, yt), K.S("#3a2e27"), -ST.NT)


## the sunburst: five amber blades fanning up from one point, each on a dark outline
func _sunburst(b) -> void:
	var r: float = RP - 0.03
	var outer := [[125.0, "#8a5431"], [150.0, "#ac6433"], [200.0, "#c2743a"], [228.0, "#8a5a36"], [250.0, "#4a372b"]]
	var inner := [[104.0, "#6f472d"], [150.0, "#84502e"], [200.0, "#a8663a"], [228.0, "#7a5134"], [250.0, "#46352a"]]
	var mid := [[71.0, "#865332"], [113.0, "#9e6036"], [150.0, "#b46c38"], [177.0, "#d98340"], [202.0, "#d98340"],
		[214.0, "#ae6d3b"], [226.0, "#724d31"], [240.0, "#40322a"], [251.0, "#4f3629"]]
	# [apex or null, left shoulder, right shoulder, base left, base right, stops]
	var blades := [
		[Vector2(307.0, 125.6), Vector2(297.0, 132.0), Vector2(313.0, 135.0), Vector2(331.6, 250.0), Vector2(333.0, 252.0), outer],
		[Vector2(360.4, 140.6), Vector2(356.0, 144.0), Vector2(369.6, 153.0), Vector2(336.0, 252.0), Vector2(337.4, 250.0), outer],
		[null, Vector2(308.4, 103.6), Vector2(320.0, 108.0), Vector2(332.6, 251.0), Vector2(333.8, 252.0), inner],
		[null, Vector2(349.0, 116.6), Vector2(356.5, 121.0), Vector2(335.0, 252.0), Vector2(336.2, 251.0), inner],
		[Vector2(335.4, 71.0), Vector2(321.6, 87.0), Vector2(348.0, 95.0), Vector2(333.6, 258.0), Vector2(335.4, 258.0), mid],
	]
	var k := 0
	for bl in blades:
		var apex = bl[0]
		var sl: Vector2 = bl[1]
		var sr: Vector2 = bl[2]
		var bl0: Vector2 = bl[3]
		var br0: Vector2 = bl[4]
		var sh: Callable = _rows(bl[5])
		# dark outline: the same blade, a good px bigger all round, just behind it (and in
		# front of the blades drawn before: the thin dark gaps between the blades)
		var ring: Array = [sl + Vector2(-1.5, -1.0), sr + Vector2(1.5, -1.0), br0 + Vector2(1.3, 1.5), bl0 + Vector2(-1.3, 1.5)]
		if apex != null:
			ring.insert(1, apex + Vector2(0.0, -2.0))
		var rr: float = r - 0.004 * k + 0.002
		b.poly(_on(ring, rr), K.S("#161c21"), ST.NF)
		var rf: float = r - 0.004 * k
		var n := 8
		for i in n:
			var t0: float = float(i) / n
			var t1: float = float(i + 1) / n
			b.poly(_on([sl.lerp(bl0, t0), sr.lerp(br0, t0), sr.lerp(br0, t1), sl.lerp(bl0, t1)], rf), sh, ST.NF)
		if apex != null:
			b.poly(_on([apex, sr, sl], rf), sh, ST.NF)
		k += 1


## the low dark parapet at the left edge of the frame (concept u 0..173, v 618..683)
func _parapet(b) -> void:
	var x1: float = K.xu(173.0, 34.6)
	b.box_d(-32.0, x1, 0.0, 0.86, 34.6, 34.9, {"all": "#0e161c", "front": "#0e161c", "top": "#1c2227",
		"right": "#0c1319", "left": "#0c1319", "fog": 0.0, "light": 0.0})
	# its face is a shade lighter in front of the lit strip (concept u 103..173)
	K.rpx(b, 103.0, K.row(0.86, 34.6), 173.0, K.row(0.0, 34.6), 34.595, K.S("#161f25"))


# ---- the far bay ----

func _bay(b) -> void:
	# the side wall: solid before and after the glazing, and under the gallery
	var above: Callable = K.field(func(_u: float, v: float) -> Color:
		return K.ramp(v, [[0.0, "#101a22"], [150.0, "#141f27"], [230.0, "#1c262d"], [290.0, "#282d30"], [315.0, "#35322f"], [338.0, "#3f3632"]]))
	var below: Callable = K.field(func(_u: float, v: float) -> Color:
		return K.ramp(v, [[350.0, "#18242b"], [420.0, "#19242b"], [470.0, "#20292f"], [530.0, "#1c262d"]]))
	_xwall(b, G_D0, WIN_D0, GY, 24.0, above, 10, 18)
	_xwall(b, G_D0, WIN_D0, 24.0, Y_HI, K.S("#101a22"), 1, 1)
	_xwall(b, WIN_D1, G_D1, GY, Y_HI, K.S("#141f27"), 1, 1)
	_xwall(b, G_D0, G_D1, 0.0, GY, below, 14, 8)
	# mullions and two transoms of the glazing: thin dark bars (the city behind is outside.gd).
	# The glazing is a plain opening: no glass, no tint. No bar at u 616: that dark line in
	# the concept is the big spire itself.
	var bar: Dictionary = K.SG("#14212a", "#1f2c35", 22.0, 9.0)
	for u in [604.0, 627.5, 639.5, 666.0]:
		var d: float = GX * K.F / (u - K.U0)
		var wd: float = 0.09 if u != 604.0 else 0.05
		b.box_d(GX, GX + wd, GY, Y_HI, d, d + 0.12, bar)
	for y in [18.0, 22.8]:
		b.box_d(GX, GX + 0.09, y - 0.05, y + 0.05, WIN_D0, WIN_D1, bar)
	b.box_d(GX, GX + 0.09, GY, Y_HI, WIN_D0 - 0.3, WIN_D0, bar)
	# the gallery: a slab along the wall (dark fascia and soffit) and a thin railing
	b.box_d(GX, GE, GY - 0.4, GY, G_D0, G_D1, {"all": "#18242b", "right": "#18242b", "bottom": "#141e25",
		"top": "#222b30", "front": "#18242b", "fog": 0.0, "light": 0.0})
	var rail: Callable = func(p: Vector3, _n: Vector3) -> Color:
		var q: Vector2 = K.proj(p)
		if p.y > GY + 0.82:
			return K.ramp(q.x, [[514.0, "#5a4230"], [560.0, "#48392d"], [574.0, "#2a2f33"], [690.0, "#20292f"]])
		return Color("#17222a")
	b.railing(PackedVector3Array([Vector3(GE, GY, -G_D0), Vector3(GE, GY, -G_D1)]), rail,
		{"height": 0.9, "spacing": 5.0, "post_w": 0.05, "rail_w": 0.05, "rail_h": 0.05, "mid": true, "mid_frac": 0.5})
	# under the gallery: a tall arch and a slit, lighter and hazier (flat painted bays)
	var xa: float = GX + 0.03
	var arch := [Vector2(573.0, 520.0), Vector2(573.0, 418.0), Vector2(576.0, 410.0), Vector2(582.0, 405.0),
		Vector2(592.0, 403.0), Vector2(604.0, 406.0), Vector2(614.0, 412.0), Vector2(621.0, 421.0), Vector2(625.0, 432.0), Vector2(625.0, 520.0)]
	var haze: Callable = K.field(func(_u: float, v: float) -> Color:
		return K.ramp(v, [[404.0, "#243640"], [440.0, "#283a44"], [470.0, "#2b3d47"], [510.0, "#303f49"]]))
	b.poly(_on_x(arch, xa), haze, Vector3(1, 0, 0))
	b.poly(_on_x([Vector2(602.6, 520.0), Vector2(602.6, 406.0), Vector2(604.2, 406.0), Vector2(604.2, 520.0)], xa + 0.01), K.S("#22313a"), Vector3(1, 0, 0))
	b.poly(_on_x([Vector2(672.0, 520.0), Vector2(672.0, 418.0), Vector2(688.5, 418.0), Vector2(688.5, 520.0)], xa), haze, Vector3(1, 0, 0))
	# the dark pier that closes the bay on the right (it meets the arch wall, arch.gd)
	var dp: float = K.D_ARCH + 0.2
	b.rect_d(K.xu(689.0, dp), K.xu(745.0, dp), 0.0, Y_HI, dp, K.SG("#15222a", "#1d282d", 12.0, 0.0))


## a piece of the side wall x = GX between depths d0..d1 and heights y0..y1 (faces the hall)
func _xwall(b, d0: float, d1: float, y0: float, y1: float, shade, nd: int, ny: int) -> void:
	for i in nd:
		var da: float = lerpf(d0, d1, float(i) / nd)
		var db: float = lerpf(d0, d1, float(i + 1) / nd)
		for j in ny:
			var ya: float = lerpf(y0, y1, float(j) / ny)
			var yb: float = lerpf(y0, y1, float(j + 1) / ny)
			b.quad(Vector3(GX, ya, -da), Vector3(GX, ya, -db), Vector3(GX, yb, -db), Vector3(GX, yb, -da), shade, Vector3(1, 0, 0))


## concept px polygon -> world points on the side plane x (rows below the floor are held at y 0)
func _on_x(px: Array, x: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for q in px:
		var d: float = x * K.F / (q.x - K.U0)
		out.append(Vector3(x, maxf(K.yv(q.y, d), 0.0), -d))
	return out
