extends RefCounted
## Shared helpers of the undercity regions (static): the city's window language.
##
## The painting's lit windows (regions/left_building.gd, measured): a column is a dark brown
## frame (#170b03) with one narrow pane, split into 2-3 stacked sections by dark bars. Each
## section ramps from a dim amber at its top to a bright amber at its bottom (#8f5f3a ->
## #d08b4d), so every column reads brighter toward the bottom of each section. Columns come in
## pairs with a 1-2 pane-width gap. Far towers carry the same thing tiny: 2-3 px slits stacked
## in short columns, pale and hazy (#b4a58c .. #d39a5c).

const B = preload("res://scripts/builder.gd")

const FRAME := "#170b03"


static func S(c, fw: float) -> Dictionary:
	return {"all": c, "fog": fw, "light": 0.0}


## one pane column: px rect at depth d, `secs` sections, dark frame grown by `fr` px
static func column(b, u0: float, v0: float, u1: float, v1: float, d: float, secs: int, fw: float, k: float = 1.0, fr: float = 1.2) -> void:
	b.poly_px([Vector2(u0 - fr, v0 - fr), Vector2(u1 + fr, v0 - fr), Vector2(u1 + fr, v1 + fr), Vector2(u0 - fr, v1 + fr)], d + 0.02, S(FRAME, fw))
	var bar: float = maxf(1.2, (v1 - v0) * 0.05)
	var h: float = (v1 - v0 - bar * (secs - 1)) / secs
	for i in secs:
		var a: float = v0 + i * (h + bar)
		var top := Color("#8a5a37").lerp(Color("#a5693d"), float(i) / maxf(secs - 1, 1)) * k
		var bot := Color("#c98548").lerp(Color("#d8934f"), float(i) / maxf(secs - 1, 1)) * k
		top.a = 1.0
		bot.a = 1.0
		var ya: float = B.P(0, a, d).y
		var yb: float = B.P(0, a + h, d).y
		b.poly_px([Vector2(u0, a), Vector2(u1, a), Vector2(u1, a + h), Vector2(u0, a + h)], d,
			{"all": top, "vgrad": [yb, ya, bot, top, 1.0], "fog": fw, "light": 0.0})


## a window pair: two columns of width w px, gap g px
static func pair(b, u: float, v0: float, v1: float, w: float, g: float, d: float, secs: int, fw: float, k: float = 1.0) -> void:
	column(b, u, v0, u + w, v1, d, secs, fw, k)
	column(b, u + w + g, v0 + (v1 - v0) * 0.04, u + 2.0 * w + g, v1, d, secs, fw, k * 0.92)


## tiny far slit stack: n slits of w x h px with gap px, pale-warm, at depth d
static func slits(b, u: float, v: float, n: int, w: float, h: float, gap: float, d: float, col: Color) -> void:
	for i in n:
		var a: float = v + i * (h + gap)
		var c2 := col
		c2.a = 1.0
		var dim := Color(col.r * 0.72, col.g * 0.7, col.b * 0.72)
		b.poly_px([Vector2(u, a), Vector2(u + w, a), Vector2(u + w, a + h), Vector2(u, a + h)], d,
			{"all": c2, "vgrad": [B.P(0, a + h, d).y, B.P(0, a, d).y, c2, dim, 1.0], "fog": 0.55, "light": 0.0})


## a DEAD window column: same frame and sections, but unlit - dark glass that only catches a
## faint cold sheen of the mist at the bottom of each section (abandoned levels)
static func dead(b, u0: float, v0: float, u1: float, v1: float, d: float, secs: int, fw: float, fr: float = 1.2) -> void:
	b.poly_px([Vector2(u0 - fr, v0 - fr), Vector2(u1 + fr, v0 - fr), Vector2(u1 + fr, v1 + fr), Vector2(u0 - fr, v1 + fr)], d + 0.02, S("#0a0f12", fw))
	var bar: float = maxf(1.2, (v1 - v0) * 0.05)
	var h: float = (v1 - v0 - bar * (secs - 1)) / secs
	for i in secs:
		var a: float = v0 + i * (h + bar)
		b.poly_px([Vector2(u0, a), Vector2(u1, a), Vector2(u1, a + h), Vector2(u0, a + h)], d,
			{"all": "#131d22", "vgrad": [B.P(0, a + h, d).y, B.P(0, a, d).y, "#22323a", "#10181c", 1.0], "fog": fw, "light": 0.0})


static func dead_pair(b, u: float, v0: float, v1: float, w: float, g: float, d: float, secs: int, fw: float) -> void:
	dead(b, u, v0, u + w, v1, d, secs, fw)
	dead(b, u + w + g, v0 + (v1 - v0) * 0.04, u + 2.0 * w + g, v1, d, secs, fw)


## a recessed vertical window bay running up the facade (the city's windows sit in the
## structure, never pasted on a flat face): a darker strip, a thin lit reveal on the side
## facing the vanishing point, a sill line at its foot
static func bay(b, u0: float, u1: float, v_top: float, v_bot: float, d: float, fw: float) -> void:
	b.poly_px([Vector2(u0, v_top), Vector2(u1, v_top), Vector2(u1, v_bot), Vector2(u0, v_bot)], d - 0.01, S("#0b1216", fw))
	var lit_u: float = u0 if u0 > B.U0 else u1 - 1.6
	b.poly_px([Vector2(lit_u, v_top), Vector2(lit_u + 1.6, v_top), Vector2(lit_u + 1.6, v_bot), Vector2(lit_u, v_bot)], d - 0.015, S("#1c2a31", fw))
	b.poly_px([Vector2(u0 - 2.0, v_bot), Vector2(u1 + 2.0, v_bot), Vector2(u1 + 2.0, v_bot + 2.0), Vector2(u0 - 2.0, v_bot + 2.0)], d - 0.015, S("#1e2c33", fw))


## a bay with window pairs stacked up it every `pitch` px, from the lowest (v_bot) upward;
## `lit` = index (0 = lowest) of the one pair still burning (-1 none), k its brightness
static func bay_stack(b, u0: float, u1: float, v_bot: float, h: float, pitch: float, n: int, d: float, w: float, g: float, secs: int, fw: float, lit: int = -1, k: float = 0.55) -> void:
	var v_top: float = v_bot - pitch * (n - 1) - h - 40.0
	bay(b, u0, u1, minf(v_top, -80.0), v_bot + 10.0, d, fw)
	var uw: float = (u0 + u1) * 0.5 - (2.0 * w + g) * 0.5
	for i in n:
		var v1: float = v_bot - i * pitch
		if i == lit:
			pair(b, uw, v1 - h, v1, w, g, d - 0.02, secs, fw, k)
		else:
			dead_pair(b, uw, v1 - h, v1, w, g, d - 0.02, secs, fw)
