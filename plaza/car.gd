extends RefCounted
## THE FLYING CAR of Dark Deco (new, 2026-12-04; the game had none): a 1930s streamlined limousine
## body without wheels, a long bonnet, a low cabin with dark glass, a tail fin, and on each side a
## short stub wing carrying two ducted rotor rings (it hovers on them). About CAR_LEN m long. Built
## from a few big closed flat-shaded solids (an extruded side profile, plates, rings), the way the
## Kreuzung's train is a few big dark shapes with a lamp or two (cornertest/actors/train.gd). Two
## variants: 0 (the limousine, chrome belt line) and 1 (a shorter-finned coupe, darker).
## Statics only: build(b, pos, yaw, variant, lamps) draws one car standing at pos (the point under
## its middle, at the floor), its nose turned yaw radians from north (+d) toward east (+x).
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://plaza/plan.gd")
const Solid = preload("res://plaza/solid.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")

const BODY := [Color("#1d262b"), Color("#171d21")]
const BODY_TOP := Color("#11171a")
const BELT := Color("#7d9198")
const BELT_DARK := Color("#34444a")
const LIT_SIDE := Color("#56696f")
const SKY_EDGE := Color("#4f6872")
const CABIN := Color("#6a4a2e")
const GLASS := Color("#0b1114")
const GLASS_EDGE := Color("#2c3a40")
const LAMP := Color("#ffd08a")
const ROTOR := Color("#141a1d")
const HOVER := 0.45            ## the body's underside above the floor

## the side profile (u along the car, nose at +u; y above the floor), counter-clockwise
const PROFILE := [[-4.2, 0.85], [-3.7, HOVER], [3.5, HOVER], [4.2, 0.82], [4.15, 1.2], [3.5, 1.42], [0.95, 1.5],
	[0.25, 2.1], [-1.9, 2.15], [-3.1, 1.68], [-4.2, 1.5]]
const WINDOW := [[0.75, 1.56], [0.22, 2.02], [-1.8, 2.06], [-2.75, 1.62]]


## A car: pos (local, at the floor), yaw (rad, nose from north toward east), variant 0 / 1,
## lamps: its head lamps 0..1 (with a painted pool on the floor ahead when parked); key: the
## direction toward the nearest light (its side and bonnet facing it catch it); cabin: a dim warm
## glow behind the glass 0..1; flying: a soft downwash glow under the rotor rings, no pool.
static func build(b, pos: Vector3, yaw: float, variant := 0, lamps := 0.6, key := Light.SKY, cabin := 0.0, flying := false) -> void:
	var fwd := Vector3(sin(yaw), 0.0, -cos(yaw))     # world z = -d
	var side := Vector3(cos(yaw), 0.0, sin(yaw))     # to the car's right
	var hw: float = Plan.CAR_HALF_W
	var body: Color = BODY[variant % 2]
	var kk := key.normalized()
	var sh := func(p: Vector3, n: Vector3) -> Color:
		if n.y < -0.55:
			return Plan.DEEP
		var catch := clampf(n.dot(kk), 0.0, 1.0)
		if n.y > 0.55:
			# the bonnet ahead of the cabin catches a highlight; the roof stays dark
			var u := (p - pos).dot(fwd)
			return BODY_TOP.lerp(LIT_SIDE, 0.55 * catch + (0.25 if u > 1.0 else 0.0))
		return body.lerp(LIT_SIDE, 0.6 * catch + 0.15 * clampf(n.dot(Light.SKY), 0.0, 1.0))
	# the body: the profile extruded across the car
	var prof := PackedVector2Array()
	for q in PROFILE:
		prof.append(Vector2(float(q[0]), float(q[1])))
	if variant == 1:
		prof = _scaled(prof, 0.9)
	_extrude(b, prof, pos, fwd, side, hw, sh)
	# dark glass on both sides of the cabin, a hair proud of the body
	var win := PackedVector2Array()
	for q in WINDOW:
		win.append(Vector2(float(q[0]), float(q[1])))
	if variant == 1:
		win = _scaled(win, 0.9)
	for s in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		for q in win:
			pts.append(pos + fwd * q.x + Vector3(0, q.y, 0) + side * (s * (hw + 0.02)))
		b.poly(pts, GLASS.lerp(CABIN, 0.6 * cabin), side * s)
		# a faint sky reflection along the glass's upper edge
		var g0: Vector3 = pts[1] + side * (s * 0.005)
		var g1: Vector3 = pts[2] + side * (s * 0.005)
		b.quad(g0, g1, g1 - Vector3(0, 0.07, 0), g0 - Vector3(0, 0.07, 0), SKY_EDGE, side * s)
		# the belt line: a thin lighter strip along the body (bright on the side toward the light)
		var a: Vector3 = pos + fwd * (-3.9 if variant == 0 else -3.4) + Vector3(0, 1.32, 0) + side * (s * (hw + 0.015))
		var c: Vector3 = pos + fwd * (3.6 if variant == 0 else 3.2) + Vector3(0, 1.32, 0) + side * (s * (hw + 0.015))
		b.quad(a, c, c + Vector3(0, 0.07, 0), a + Vector3(0, 0.07, 0), BELT if (side * s).dot(kk) > -0.1 else BELT_DARK, side * s)
	# the tail fin on the centre line
	var fin := PackedVector2Array([Vector2(-4.2, 1.45), Vector2(-3.0, 1.66), Vector2(-3.7, 2.75 if variant == 0 else 2.35), Vector2(-4.35, 2.8 if variant == 0 else 2.4)])
	if variant == 1:
		fin = _scaled(fin, 0.9)
	_extrude(b, fin, pos, fwd, side, 0.09, sh)
	# stub wings with two ducted rotor rings each
	for s in [-1.0, 1.0]:
		for u in [-2.3, 2.1]:
			var rc: Vector3 = pos + fwd * u * (0.9 if variant == 1 else 1.0) + side * (s * (hw + 1.05))
			var plate := PackedVector2Array([Vector2(-0.45, 0.62), Vector2(0.45, 0.62), Vector2(0.45, 0.82), Vector2(-0.45, 0.82)])
			_extrude(b, plate, pos + fwd * u * (0.9 if variant == 1 else 1.0) + side * (s * (hw + 0.4)), fwd, side, 0.42, sh)
			_ring(b, rc, 0.62, 0.95, 0.5, 0.95, ROTOR)
			if flying:
				b.glow(rc + Vector3(0, 0.1, 0), 1.1, Plan.LIT, 0.18, 2.0, 0.6, 1.0, 0.5)
	# head lamps: two small lit lenses in the nose and a soft glow
	if lamps > 0.0:
		for s in [-0.65, 0.65]:
			var lp: Vector3 = pos + fwd * (4.17 if variant == 0 else 3.75) + Vector3(0, 0.98 if variant == 0 else 0.9, 0) + side * s
			var u := side * 0.16
			var v := Vector3(0, 0.1, 0)
			b.quad(lp - u - v, lp + u - v, lp + u + v, lp - u + v, LAMP.lerp(BODY[0], 1.0 - lamps), fwd)
			b.glow(lp + fwd * 0.1, 0.8, Plan.LIT, 0.35 * lamps, 2.0, 0.6)
		if lamps > 0.5 and not flying:
			var src := Paint.point(pos + fwd * 5.5 + Vector3(0, 1.0, 0), 5.0, 0.5 * lamps, Light.WARM, 0.5)
			Paint.spill(b, pos + fwd * 4.3 - side * 2.5 + Vector3(0, 0.02, 0), side * 5.0, fwd * 7.0, 10, 14, Vector3.UP, [src], 0.03, 0.6)


static func _scaled(poly: PackedVector2Array, k: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in poly:
		out.append(Vector2(q.x * k, q.y))
	return out


## A closed prism: the polygon (u, y) in the plane spanned by fwd and up through pos, extruded
## half_t to both sides along side.
static func _extrude(b, poly: PackedVector2Array, pos: Vector3, fwd: Vector3, side: Vector3, half_t: float, sh) -> void:
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for q in poly:
		var p := pos + fwd * q.x + Vector3(0, q.y, 0)
		front.append(p + side * half_t)
		back.append(p - side * half_t)
	b.poly(front, sh, side)
	b.poly(back, sh, -side)
	var m := poly.size()
	var area := 0.0
	for i in m:
		area += poly[i].x * poly[(i + 1) % m].y - poly[(i + 1) % m].x * poly[i].y
	for i in m:
		var j := (i + 1) % m
		var dv: Vector2 = poly[j] - poly[i]
		var n2 := Vector2(dv.y, -dv.x).normalized() if area > 0.0 else Vector2(-dv.y, dv.x).normalized()
		var nw := (fwd * n2.x + Vector3(0, n2.y, 0)).normalized()
		b.quad(front[i], front[j], back[j], back[i], sh, nw)


## A closed flat ring lying level (a ducted rotor housing): radii r0 < r1 round c, y0 .. y1.
static func _ring(b, c: Vector3, r0: float, r1: float, y0: float, y1: float, col: Color, seg := 20) -> void:
	for i in seg:
		var a0 := TAU * float(i) / seg
		var a1 := TAU * float(i + 1) / seg
		var e0 := Vector3(cos(a0), 0, sin(a0))
		var e1 := Vector3(cos(a1), 0, sin(a1))
		var em := (e0 + e1).normalized()
		var lo := Vector3(0, y0, 0)
		var hi := Vector3(0, y1, 0)
		b.quad(c + e0 * r1 + lo, c + e1 * r1 + lo, c + e1 * r1 + hi, c + e0 * r1 + hi, col, em)
		b.quad(c + e1 * r0 + lo, c + e0 * r0 + lo, c + e0 * r0 + hi, c + e1 * r0 + hi, col, -em)
		b.quad(c + e0 * r0 + hi, c + e1 * r0 + hi, c + e1 * r1 + hi, c + e0 * r1 + hi, BODY_TOP, Vector3.UP)
		b.quad(c + e0 * r0 + lo, c + e1 * r0 + lo, c + e1 * r1 + lo, c + e0 * r1 + lo, Plan.DEEP, Vector3.DOWN)
