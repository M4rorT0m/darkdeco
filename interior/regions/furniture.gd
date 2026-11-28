extends RefCounted
## FURNITURE: very few things, each a big simple silhouette.
##   * the round café table under the lamp (x 0.9, d 5.9): a lit oval top (the brightest
##     surface in the room), a dark rim, one slim pedestal on a round foot, a cup and saucer
##   * a deco chair beside it, seen from the front (frontal slats, legs, the seat's lit top)
##   * the pendant lamp: a stepped deco cone hanging on its cord, its glowing lens underneath
##   * the wall sconce: a small dark shell on the wall (its fans of light: light.gd)
## Colors final, warm where the lamp falls, near-black elsewhere.

const B = preload("res://scripts/builder.gd")
const K = preload("res://interior/regions/kit.gd")

const TOP_Y := K.FLOOR + 0.74
const TOP_R := 0.42
const CHAIR_X := 2.72      ## chair center
const CHAIR_D := 6.12      ## chair front legs


func build(b) -> void:
	_table(b)
	_chair(b)
	_lamp(b)
	_sconce(b)


func _table(b) -> void:
	var c: Vector3 = K.TABLE
	# pedestal: a slim frontal column, flaring at the top and into the foot
	var d: float = -c.z
	var pts := [Vector2(-0.035, K.FLOOR + 0.06), Vector2(0.035, K.FLOOR + 0.06), Vector2(0.028, TOP_Y - 0.12),
		Vector2(0.07, TOP_Y - 0.04), Vector2(-0.07, TOP_Y - 0.04), Vector2(-0.028, TOP_Y - 0.12)]
	var p3 := PackedVector3Array()
	for q in pts:
		p3.append(B.Wd(c.x + q.x, q.y, d))
	b.poly(p3, K.S("#120c09"), Vector3(0, 0, 1))
	# round foot: a low flat disc on the floor
	var foot_top := K.ellipse_y(Vector3(c.x, K.FLOOR + 0.06, c.z), 0.24, 0.24, 28)
	var foot_bot := K.ellipse_y(Vector3(c.x, K.FLOOR + 0.0, c.z), 0.26, 0.26, 28)
	b.loft(foot_bot, foot_top, {"all": "#0f0a08", "top": "#3a2818", "fog": 0.0, "light": 0.0}, true)
	# top: a 4 cm thick disc, lit warm top, dark rim
	var top_hi := K.ellipse_y(Vector3(c.x, TOP_Y, c.z), TOP_R, TOP_R, 48)
	var top_lo := K.ellipse_y(Vector3(c.x, TOP_Y - 0.04, c.z), TOP_R, TOP_R, 48)
	b.loft(top_lo, top_hi, K.S("#3b2414"), false)
	var top_col := func(u: float, _v: float) -> Color:
		return K.ramp(u, [[740.0, "#7e5c40"], [800.0, "#a17752"], [840.0, "#ab805a"], [900.0, "#93704f"]])
	b.poly(top_hi, K.field(top_col), Vector3.UP)
	b.poly(top_lo, K.S("#0d0907"), Vector3.DOWN)
	# a thin bright line on the rim's top edge, toward the camera
	var rim_hi := PackedVector3Array()
	var rim_lo := PackedVector3Array()
	for i in 25:
		var a3: float = PI * float(i) / 24.0
		rim_hi.append(Vector3(c.x + cos(a3) * (TOP_R + 0.002), TOP_Y, c.z + sin(a3) * (TOP_R + 0.002)))
		rim_lo.append(Vector3(c.x + cos(a3) * (TOP_R + 0.002), TOP_Y - 0.01, c.z + sin(a3) * (TOP_R + 0.002)))
	for i in 24:
		b.quad(rim_lo[i], rim_lo[i + 1], rim_hi[i + 1], rim_hi[i], K.S("#6a4c34"))
	# cup and saucer, left of center (toward the victim): flat shapes
	var cc := Vector3(c.x - 0.16, TOP_Y, c.z + 0.12)
	b.poly(K.ellipse_y(cc + Vector3(0, 0.006, 0), 0.075, 0.06, 20), K.S("#cbbb9c"), Vector3.UP)
	var dc: float = -cc.z
	b.poly(PackedVector3Array([B.Wd(cc.x - 0.04, cc.y + 0.01, dc), B.Wd(cc.x + 0.04, cc.y + 0.01, dc),
		B.Wd(cc.x + 0.046, cc.y + 0.075, dc), B.Wd(cc.x - 0.046, cc.y + 0.075, dc)]), {"all": "#d8c9a9", "front": "#d8c9a9", "fog": 0.0, "light": 0.0}, Vector3(0, 0, 1))
	b.poly(PackedVector3Array([B.Wd(cc.x - 0.046, cc.y + 0.01, dc - 0.001), B.Wd(cc.x - 0.02, cc.y + 0.01, dc - 0.001),
		B.Wd(cc.x - 0.024, cc.y + 0.075, dc - 0.001), B.Wd(cc.x - 0.046, cc.y + 0.075, dc - 0.001)]), K.S("#8f8068"), Vector3(0, 0, 1))
	b.poly(K.ellipse_y(Vector3(cc.x, cc.y + 0.076, cc.z), 0.046, 0.035, 16), K.S("#3a2618"), Vector3.UP)


## A deco side chair seen from the front: everything a frontal shape except the seat (a thin
## box whose top shows, lit by the lamp). Back panel with three vertical slats.
func _chair(b) -> void:
	var x0: float = CHAIR_X - 0.22
	var x1: float = CHAIR_X + 0.22
	var df: float = CHAIR_D
	var db: float = CHAIR_D + 0.42
	var sy: float = K.FLOOR + 0.45
	var leg := K.S("#120b08")
	var leg_bk := K.S("#0c0806")
	# back legs + back posts (one piece each, at the back), the backrest frame and slats
	for x in [x0, x1 - 0.035]:
		b.rect_d(x, x + 0.035, K.FLOOR, K.FLOOR + 0.98, db, leg_bk)
	b.rect_d(x0, x1, K.FLOOR + 0.9, K.FLOOR + 0.98, db - 0.001, K.S("#1a110b"))
	b.rect_d(x0, x1, K.FLOOR + 0.977, K.FLOOR + 0.985, db - 0.002, K.S("#6e4a2c"))
	b.rect_d(x0, x1, K.FLOOR + 0.6, K.FLOOR + 0.635, db - 0.001, K.S("#160f0a"))
	for f in [0.3, 0.5, 0.7]:
		var xs: float = lerpf(x0, x1, f)
		b.rect_d(xs - 0.014, xs + 0.014, K.FLOOR + 0.635, K.FLOOR + 0.9, db - 0.001, K.S("#170f0a"))
	# seat: thin box, lit top, dark front apron
	b.box_d(x0 - 0.01, x1 + 0.01, sy - 0.05, sy, df - 0.01, db, {"all": "#1c130d", "front": "#1c130d", "top": "#6a4529", "fog": 0.0, "light": 0.0})
	b.rect_d(x0 - 0.01, x1 + 0.01, sy - 0.006, sy, df - 0.012, K.S("#7f5634"))
	# front legs (slightly tapered)
	for x in [x0, x1 - 0.035]:
		b.poly(PackedVector3Array([B.Wd(x + 0.005, K.FLOOR, df), B.Wd(x + 0.03, K.FLOOR, df), B.Wd(x + 0.035, sy - 0.05, df), B.Wd(x, sy - 0.05, df)]), leg, Vector3(0, 0, 1))


## Pendant lamp: cord from the ceiling, a stepped cone shade (frontal), its glowing lens seen
## from below (we are lower than the lamp), a halo.
func _lamp(b) -> void:
	var L: Vector3 = K.LAMP
	var d: float = -L.z
	# everything on the lamp's own plane (depth d): cord, rose, shade, lens line up exactly
	b.rect_d(L.x - 0.006, L.x + 0.006, L.y + 0.32, K.CEIL + 0.1, d, K.S("#0b0f11"))
	b.rect_d(L.x - 0.07, L.x + 0.07, K.CEIL - 0.03, K.CEIL + 0.05, d, K.S("#151c1f"))
	# shade: stepped deco cone (three flat steps), dark, warmer toward its lit rim
	var pts := [Vector2(-0.05, 0.33), Vector2(0.05, 0.33), Vector2(0.065, 0.28), Vector2(0.11, 0.28),
		Vector2(0.13, 0.2), Vector2(0.18, 0.2), Vector2(0.27, 0.0), Vector2(-0.27, 0.0),
		Vector2(-0.18, 0.2), Vector2(-0.13, 0.2), Vector2(-0.11, 0.28), Vector2(-0.065, 0.28)]
	var p3 := PackedVector3Array()
	for q in pts:
		p3.append(B.Wd(L.x + q.x, L.y + q.y, d))
	b.poly(p3, {"all": "#10171b", "vgrad": [L.y, L.y + 0.33, Color("#2e2820"), Color("#121a1e"), 1.0], "fog": 0.0, "light": 0.0}, Vector3(0, 0, 1))
	# thin light top edges of the steps (the city's highlight lines)
	for st in [[0.05, 0.33], [0.11, 0.28], [0.18, 0.2]]:
		b.rect_d(L.x - st[0], L.x + st[0], L.y + st[1] - 0.008, L.y + st[1], d - 0.001, K.S("#2c3133"))
	# rim
	b.rect_d(L.x - 0.27, L.x + 0.27, L.y - 0.004, L.y + 0.016, d - 0.002, K.S("#5c4632"))
	# the glowing opening, seen from just below: a thin bright lens INSIDE the rim (narrower
	# than the rim, hanging only a few px under it), brightest in the middle
	var lens := PackedVector3Array()
	var n := 24
	for i in n + 1:
		var t: float = PI * float(i) / n
		lens.append(B.Wd(L.x + cos(t) * 0.24, L.y - 0.004 - sin(t) * 0.035, d - 0.003))
	b.poly(lens, {"all": K.LAMP_CORE, "vgrad": [L.y - 0.04, L.y, Color("#f6d9a6"), Color("#e9b878"), 1.0], "fog": 0.0, "light": 0.0}, Vector3(0, 0, 1))
	b.glow(B.Wd(L.x, L.y - 0.02, d - 0.05), 0.42, "#f0b070", 0.4, 2.4, 0.0, 1.5, 0.6)


## Sconce: a small art-deco shell on the wall (frontal fan shape), glowing slits top and bottom.
func _sconce(b) -> void:
	var u := K.SCONCE_U
	var v := K.SCONCE_V
	var d := K.D_BACK - 0.03
	b.poly_px([Vector2(u - 22, v - 10), Vector2(u + 22, v - 10), Vector2(u + 14, v + 8), Vector2(u + 6, v + 14),
		Vector2(u - 6, v + 14), Vector2(u - 14, v + 8)], d, K.S("#1a1612"))
	# stepped ribs
	for k in [-12.0, 0.0, 12.0]:
		K.rpx(b, u + k - 1.0, v - 10.0, u + k + 1.0, v + 8.0, d - 0.002, K.S("#2c241b"))
	# glowing top lip and a smaller bottom slit
	K.rpx(b, u - 22.0, v - 13.0, u + 22.0, v - 10.0, d - 0.003, K.S("#f3c78a"))
	K.rpx(b, u - 5.0, v + 14.0, u + 5.0, v + 16.0, d - 0.003, K.S("#e7b278"))
	b.glow_px(u, v - 12.0, d - 0.01, 46.0, "#f0b070", 0.35, 2.4, 0.0, 1.3, 0.8)
