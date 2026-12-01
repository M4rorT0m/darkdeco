extends RefCounted
## COLONNADE: the hall's south wall from inside: five very tall openings (station/plan.gd OPEN_*)
## between broad dark piers, a solid parapet under them (SILL_UP above the platform: the barrier
## of the open front, so no railing there), the stepped heads, and the head band up to the
## ceiling. Through the openings: the sky card (sky.gd). The reveals catch a little of the cool
## sky light toward the outside; the inner faces take the hall's warm light (kit.gd).

const K = preload("res://station_hall/regions/kit.gd")
const Plan = preload("res://station_hall/plan.gd")

const SKY_LIFT := Color("#3a4a54")    ## what a reveal tends to at the outer edge (cool, never red)


func build(b) -> void:
	K.begin(b)
	var hx := Plan.HALL_HX + 1.0
	var d_out := Plan.FRONT_PIER
	var d_in := Plan.FRONT_IN
	var pier := _reveal_shade(K.PIER, K.SLATE_X)
	var wall := K.paint_f(K.SLATE, K.SLATE_X)
	# parapet and head band, full length (their ends are buried in the end walls)
	K.sbox(b, -hx, hx, Plan.DECK_Y, Plan.SILL_Y, d_out, d_in, pier, 3.0)
	K.sbox(b, -hx, hx, Plan.HEAD_Y, Plan.CEIL_Y + 1.0, d_out, d_in, wall, 3.0)
	var ops: Array = Plan.openings()
	for i in ops.size():
		var o: Vector2 = ops[i]
		if i + 1 < ops.size():
			var x1: float = (ops[i + 1] as Vector2).x
			K.sbox(b, o.y, x1, Plan.SILL_Y, Plan.HEAD_Y, d_out, d_in, pier, 3.0)
		# stepped heads: two steps in from each side under the head
		for k in 2:
			var w: float = Plan.HEAD_STEP_W * float(k + 1)
			var ya: float = Plan.HEAD_Y - Plan.HEAD_STEP_H * float(2 - k)
			K.sbox(b, o.x, o.x + w, ya, Plan.HEAD_Y, d_out + 0.4, d_in, pier, 2.0)
			K.sbox(b, o.y - w, o.y, ya, Plan.HEAD_Y, d_out + 0.4, d_in, pier, 2.0)
	# the outer wall faces beyond the ends (the first and last opening's outer reveals are the
	# end walls' faces; hall.gd runs them out to the colonnade's outer face)


## pier and reveal shade: the hall's stone and light, and on faces turned east / west (the
## reveals) a cool lift toward the outer edge, where the sky light falls in
func _reveal_shade(ns: Color, ew: Color) -> Callable:
	var base := K.paint_f(ns, ew)
	return func(p: Vector3, n: Vector3) -> Color:
		var c: Color = base.call(p, n)
		var d := -p.z
		var t := clampf((Plan.FRONT_IN - d) / (Plan.FRONT_IN - Plan.FRONT_PIER), 0.0, 1.0)
		if absf(n.x) > 0.5 or n.y > 0.5:
			c = c.lerp(SKY_LIFT, 0.55 * pow(t, 1.5))
		elif n.z > 0.5:
			# the outer face (seen only from outside)
			c = c.lerp(SKY_LIFT, 0.3)
		return c
