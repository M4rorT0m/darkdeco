extends RefCounted
## SKY: what the hall sees of the outside, painted on big cards far away: the red sky with dark
## streaks high up, a grey-mauve fall to the teal-grey haze band at the horizon and the light
## backdrop below it (the tower scene's sky colours, tower/look_params.gd), with a few far tower
## silhouettes in the haze. Three cards: SOUTH (seen through the colonnade's openings) and WEST /
## EAST (seen at the ends of the tunnels). Red lives only here.

const K = preload("res://station_hall/regions/kit.gd")
const Plan = preload("res://station_hall/plan.gd")

const EYE := 5.0              ## the elevation of a card point is measured from this height
const D_SOUTH := 330.0        ## the south card (z = +330)
const X_END := 440.0          ## the west / east cards (x = -+440)

## the sky by elevation (degrees above the horizon seen from EYE)
const RAMP := [[-30.0, "#46545d"], [-8.0, "#4d5b64"], [-2.0, "#5f6f79"], [0.0, "#56636b"], [1.2, "#4f5c64"],
	[3.0, "#5d5458"], [6.0, "#74504a"], [10.0, "#8c4a3f"], [16.0, "#9a4a3c"], [40.0, "#a04c3d"]]
## dark streaks: [centre deg, half thickness deg, colour, strength]
const STREAKS := [[8.5, 0.9, "#633d3a", 0.55], [13.5, 1.6, "#5c3735", 0.7], [21.0, 2.2, "#5c3735", 0.75], [30.0, 3.0, "#5a4443", 0.6]]
## far towers in the haze: [x (along the card), width, top deg] per card
const TOWERS_S := [[-150.0, 34.0, 7.5], [-70.0, 22.0, 11.0], [10.0, 40.0, 5.0], [95.0, 26.0, 9.0], [170.0, 30.0, 6.0]]
const TOWERS_E := [[-60.0, 30.0, 6.5], [40.0, 24.0, 9.5]]


static func ramp(e: float) -> Color:
	if e <= float(RAMP[0][0]):
		return Color(RAMP[0][1])
	for i in range(1, RAMP.size()):
		if e <= float(RAMP[i][0]):
			var a: Array = RAMP[i - 1]
			var c: Array = RAMP[i]
			return Color(a[1]).lerp(Color(c[1]), (e - float(a[0])) / (float(c[0]) - float(a[0])))
	return Color(RAMP[RAMP.size() - 1][1])


static func sky_col(e: float, along: float) -> Color:
	var c := ramp(e)
	for s in STREAKS:
		# streaks wander a little along the card
		var cen: float = float(s[0]) + 0.6 * sin(along * 0.011 + float(s[0]))
		var t: float = 1.0 - smoothstep(0.0, float(s[1]), absf(e - cen))
		c = c.lerp(Color(s[2]), t * float(s[3]))
	return c


func build(b) -> void:
	K.begin(b)
	# south card: x across, faces north (+z toward the hall is -n ... the hall lies at z < D_SOUTH)
	_card(b, func(u, y): return Vector3(u, y, D_SOUTH), -420.0, 420.0, Vector3(0, 0, -1), D_SOUTH)
	_card(b, func(u, y): return Vector3(-X_END, y, u), -300.0, 300.0, Vector3(1, 0, 0), X_END)
	_card(b, func(u, y): return Vector3(X_END, y, u), -300.0, 300.0, Vector3(-1, 0, 0), X_END)
	for t in TOWERS_S:
		_tower(b, func(u, y): return Vector3(u, y, D_SOUTH - 40.0), t, Vector3(0, 0, -1), D_SOUTH - 40.0)
	for t in TOWERS_E:
		_tower(b, func(u, y): return Vector3(-X_END + 40.0, y, u), t, Vector3(1, 0, 0), X_END - 40.0)
		_tower(b, func(u, y): return Vector3(X_END - 40.0, y, -u), t, Vector3(-1, 0, 0), X_END - 40.0)


## a card: rows by elevation so the ramp has vertices where it bends
func _card(b, f: Callable, u0: float, u1: float, n: Vector3, dist: float) -> void:
	var es: Array = [-40.0, -8.0, -4.0, -2.0, -1.0, 0.0, 0.6, 1.2, 2.0, 3.0, 4.5, 6.0, 7.0, 7.8, 8.5, 9.2, 10.0, 11.0,
		12.0, 12.8, 13.5, 14.2, 15.0, 16.5, 18.0, 19.5, 21.0, 22.5, 24.0, 26.0, 28.0, 30.0, 32.0, 35.0, 40.0, 50.0]
	var nu := 24
	for j in es.size() - 1:
		var ya: float = EYE + tan(deg_to_rad(float(es[j]))) * dist
		var yb: float = EYE + tan(deg_to_rad(float(es[j + 1]))) * dist
		for i in nu:
			var ua: float = lerpf(u0, u1, float(i) / nu)
			var ub: float = lerpf(u0, u1, float(i + 1) / nu)
			var sh := func(p: Vector3, _n: Vector3) -> Color:
				var along: float = p.x if absf(n.z) > 0.5 else p.z
				return sky_col(rad_to_deg(atan2(p.y - EYE, dist)), along)
			b.quad(f.call(ua, ya), f.call(ub, ya), f.call(ub, yb), f.call(ua, yb), sh, n)


## a far tower: a flat slab in the haze, a step darker than the backdrop, with a stepped top
func _tower(b, f: Callable, t: Array, n: Vector3, dist: float) -> void:
	var x: float = t[0]
	var w: float = t[1]
	var top: float = EYE + tan(deg_to_rad(float(t[2]))) * dist
	var bot: float = EYE - tan(deg_to_rad(20.0)) * dist
	var col := K.S(Color("#46535b"))
	b.quad(f.call(x - w * 0.5, bot), f.call(x + w * 0.5, bot), f.call(x + w * 0.5, top), f.call(x - w * 0.5, top), col, n)
	b.quad(f.call(x - w * 0.25, top - 1.0), f.call(x + w * 0.25, top - 1.0), f.call(x + w * 0.25, top + w * 0.5), f.call(x - w * 0.25, top + w * 0.5), col, n)
	b.quad(f.call(x - w * 0.08, top + w * 0.4), f.call(x + w * 0.08, top + w * 0.4), f.call(x + w * 0.08, top + w * 1.0), f.call(x - w * 0.08, top + w * 1.0), col, n)
