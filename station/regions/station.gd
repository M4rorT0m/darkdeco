extends "res://station/kit.gd"
## Part "station" of scene "station": the station hall at L1 (the building's foot) and its front. Plan: station/plan.gd.
##
## FORM
##   colonnade  the front (south) face of the hall: one giant framed composition. Two broad pylons
##              (HALL_HX .. PYLON_X) and a deep head band carrying the sign stand proud to
##              FRONT_OUT; between the pylons OPEN_N very tall openings (OPEN_W x sill .. head, a
##              stepped head) between broad piers whose fronts stand at FRONT_PIER; a solid parapet
##              under the openings (SILL_UP above the platform: the barrier of the platform's open
##              front, so no railing); a two-step crown on the head band.
##   sign       "STATION" in lit block capitals (press/letters.gd) on the head band, with a warm
##              painted glow on the band round it.
##   platforms  two side platforms (S.platforms()) PLAT_H above the deck, between the colonnade
##              and the back wall; the tracks run between them (portals.gd lays the rails).
##   back wall  the hall's north wall is one great glowing glass wall (clean glass, a few thin
##              bars, brighter low) behind dark stone mullion piers: the building's ONE warm focal
##              place; the train stands in front of it as a dark silhouette.
##   railings   only at the platform ends that open onto the tunnel (wall to platform edge); no
##              rail along the track edges or across the track.
## LIGHT: kit.gd hall_k (the glass wall as a tower/light.gd area source, a warm fill and the
##   painted reveal term) on every hall surface: platforms, floor, soffit, side walls, the
##   colonnade's reveals, sills and heads. No engine lights.
## Axes: x east, d north (world z = -d), y up. Faces 0 north, 1 south (front), 2 east, 3 west.

const Letters = preload("res://press/letters.gd")

const HEAD_STEP_W := 1.4
const HEAD_STEP_H := 3.2
const MULL_X := [-24.0, -12.0, 0.0, 12.0, 24.0]
const MULL_W := 1.4
const MULL_OUT := 1.2
const GLASS_HEAD := 3.5          ## stone band above the glass under the ceiling
const RAIL_COL := Color("#141b1f")
const CROWN := [[24.0, 4.0], [13.0, 4.0]]   ## [half width, height] above the head band


func build(p_b) -> void:
	start(p_b, 4402, [S.frame_y0(), S.frame_top(), S.head_y() - HEAD_STEP_H, S.head_y() - HEAD_STEP_H * 2.0])
	c = Vector2.ZERO
	_colonnade()
	_sign()
	_platforms()
	_back_wall()
	_railings()


# -------------------------------------------------------------------------------------------
# the colonnade

func _colonnade() -> void:
	var psh := Callable(self, "pier_col")
	var wsh := Callable(self, "wall_col")
	var hx := S.HALL_HX
	var px := S.PYLON_X
	var y0 := S.frame_y0()
	var yt := S.frame_top()
	var ys := S.sill_y()
	var yh := S.head_y()
	# the pylons
	for sx in [-1.0, 1.0]:
		var xa: float = hx if sx > 0 else -px
		var xb: float = px if sx > 0 else -hx
		sbox(xa, xb, y0, yt, S.FRONT_OUT, S.FRONT_IN, psh, 2.0)
		pier_edges(1, -xb, -xa, -S.FRONT_OUT, y0, yt)
	# the parapet under the openings and the head band over them
	sbox(-hx, hx, y0, ys, S.FRONT_PIER, S.FRONT_IN, psh, 2.0)
	sbox(-hx, hx, yh, yt, S.FRONT_OUT, S.FRONT_IN, wsh, 2.0)
	# the piers between the openings, and the stepped heads
	var ops := S.openings()
	for i in ops.size():
		var o: Vector2 = ops[i]
		if i + 1 < ops.size():
			var x0 := o.y
			var x1: float = (ops[i + 1] as Vector2).x
			sbox(x0, x1, ys, yh, S.FRONT_PIER, S.FRONT_IN, psh, 1.5)
			pier_edges(1, -x1, -x0, -S.FRONT_PIER, ys, yh)
		for k in 2:
			# step k: HEAD_STEP_W x (k + 1) in from each side, from (2 - k) step heights below the head
			var w := HEAD_STEP_W * float(k + 1)
			var ya := yh - HEAD_STEP_H * float(2 - k)
			sbox(o.x, o.x + w, ya, yh, S.FRONT_PIER + 0.4, S.FRONT_IN, psh, 1.5)
			sbox(o.y - w, o.y, ya, yh, S.FRONT_PIER + 0.4, S.FRONT_IN, psh, 1.5)
	# the crown on the head band
	var y := yt
	for s in CROWN:
		var hw: float = s[0]
		var hh: float = s[1]
		sbox(-hw, hw, y, y + hh, S.FRONT_OUT, S.FRONT_IN, psh, 3.0)
		pier_edges(1, -hw, hw, -S.FRONT_OUT, y, y + hh)
		y += hh


# -------------------------------------------------------------------------------------------
# the sign

func _sign() -> void:
	var yh := S.head_y()
	var yt := S.frame_top()
	var h := S.SIGN_H
	var opts := {"wide": 1.15, "track": 0.26}
	var w := Letters.width(S.SIGN_TEXT, h, opts)
	var maxw := S.HALL_HX * 2.0 - 6.0
	if w > maxw:
		h *= maxw / w
		w = maxw
	var base := yh + (yt - yh - h) * 0.5
	var zf := -S.FRONT_OUT
	b.view_origin = Vector3(0, base, zf + 1000.0)
	# the warm glow painted on the band round the letters
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.42)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var m := 4.5
	var inner := [Vector3(-w * 0.5, base - 0.6, zf + 0.04), Vector3(w * 0.5, base - 0.6, zf + 0.04), Vector3(w * 0.5, base + h + 0.6, zf + 0.04), Vector3(-w * 0.5, base + h + 0.6, zf + 0.04)]
	var outer := [Vector3(-w * 0.5 - m, base - m, zf + 0.04), Vector3(w * 0.5 + m, base - m, zf + 0.04), Vector3(w * 0.5 + m, base + h + m, zf + 0.04), Vector3(-w * 0.5 - m, base + h + m, zf + 0.04)]
	b.overlay_poly(PackedVector3Array(inner), [warm, warm, warm, warm], 1.0, 0.0)
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)
	Letters.emit(b, S.SIGN_TEXT, Vector3(0.0, base, zf + 0.1), Vector3(0, 0, 1), h, Plan.LIT_HOT, opts)
	b.view_origin = Vector3(0, base, zf + 1000.0)


# -------------------------------------------------------------------------------------------
# the platforms and the back wall

func _platforms() -> void:
	var fl := Callable(self, "floor_col")
	for p in S.platforms():
		sbox(p[0], p[1], S.deck_y(), S.plat_y(), p[2], p[3], fl, 2.0)


func _back_wall() -> void:
	var psh := Callable(self, "pier_col")
	var hx := S.HALL_HX
	var dn := S.HALL_N
	var y0 := S.plat_y()
	var y1 := S.hall_top() - GLASS_HEAD
	# the stone band above the glass and the mullion piers
	sbox(-hx, hx, y1, S.hall_top(), dn - 0.8, dn + 0.2, psh, 2.0)
	for x in MULL_X:
		sbox(x - MULL_W * 0.5, x + MULL_W * 0.5, y0, y1, dn - MULL_OUT, dn + 0.2, psh, 2.0)
	# the glass, bay by bay between the mullions
	var xs: Array = [-hx]
	for x in MULL_X:
		xs.append(x - MULL_W * 0.5)
		xs.append(x + MULL_W * 0.5)
	xs.append(hx)
	var zg := -(dn - 0.06)
	for i in range(0, xs.size(), 2):
		var xa: float = xs[i]
		var xb: float = xs[i + 1]
		b.view_origin = Vector3((xa + xb) * 0.5, (y0 + y1) * 0.5, zg + 1000.0)
		b.window(Vector3(xa, y0, zg), Vector3(xb, y0, zg), Vector3(xb, y1, zg), Vector3(xa, y1, zg), {
			"color": Plan.LIT, "cols": 1, "rows": 2, "bar": 0.008, "intensity": 0.95,
			"bottom_boost": 0.5, "top_dim": 0.35, "mullion": 0.15, "fog": 0.0})
		_heart(xa, xb, y0, y1, zg + 0.08)
	b.view_origin = Vector3(0, y0, 1000.0)


## A hot heart low in the middle of a glass bay (additive, soft on all sides; press/regions/hall.gd).
func _heart(xa: float, xb: float, y0: float, y1: float, z: float) -> void:
	var xm := (xa + xb) * 0.5
	var ym := y0 + (y1 - y0) * 0.18
	var yt := y0 + (y1 - y0) * 0.6
	var hot := Color(Plan.LIT_HOT.r, Plan.LIT_HOT.g, Plan.LIT_HOT.b, 0.45)
	var off := Color(hot, 0.0)
	for sd in [[xa, xm, off, hot], [xm, xb, hot, off]]:
		var ca: Color = sd[2]
		var cb: Color = sd[3]
		b.glow_poly(PackedVector3Array([Vector3(sd[0], y0, z), Vector3(sd[1], y0, z), Vector3(sd[1], ym, z), Vector3(sd[0], ym, z)]),
			[Color(ca, ca.a * 0.6), Color(cb, cb.a * 0.6), cb, ca], 1.0, 0.0)
		b.glow_poly(PackedVector3Array([Vector3(sd[0], ym, z), Vector3(sd[1], ym, z), Vector3(sd[1], yt, z), Vector3(sd[0], yt, z)]),
			[ca, cb, Color(cb, 0.0), Color(ca, 0.0)], 1.0, 0.0)


func _railings() -> void:
	var y := S.plat_y()
	var pl: Array = S.platforms()
	var ends := [[S.tun_d0(), float(pl[0][3])], [float(pl[1][2]), S.tun_d1()]]
	for sx in [-1.0, 1.0]:
		var x: float = sx * (S.HALL_HX - 0.15)
		for e in ends:
			b.railing(PackedVector3Array([Vector3(x, y, -float(e[0])), Vector3(x, y, -float(e[1]))]), RAIL_COL,
				{"height": 1.1, "spacing": 1.6, "post_w": 0.09, "rail_w": 0.1, "rail_h": 0.08})
