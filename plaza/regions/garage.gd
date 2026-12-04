extends RefCounted
## THE PLAZA, part "garage": THE FLIGHT GARAGE, an L-shaped building on the plaza (L2) in the lot's
## north-west corner, up to L4, and its roof, THE FLIGHT DECK shared by the casino and VALMONT.
## Plan: plaza/plan.gd (W_ARM, N_ARM, BAYS, LIFT, PAD, PARKED, MARKERS, deck_parapets()).
##
## FORM
##   two arms of plain heavy stone; on the faces toward the plaza (the west arm's east face, the
##   north arm's south face) a few giant HANGAR BAYS (Plan.BAYS, BAY_DEPTH deep): dark mouths, two
##   of them dimly lit inside with a parked car half seen. A cornice band under the deck's edge all
##   round, lighter strips on the outer corners. At the inner corner the LIFT TOWER, from the plaza
##   up through the deck LIFT_TOP m, its doors on the plaza (south face) and on the deck (north).
##   The deck: dark paving, bay lines and the landing pad painted in thin dull lines, low marker
##   lamps at the pad's corners (short lit lines), solid parapets on every open edge (openings at
##   the two necks; the lift tower closes the inner corner).
## LIGHT (painted, tower/paint.gd): the lit bays light their own floor, cheeks and back wall from a
##   strip under their lintel, and spill a little onto the plaza in front; the lift doors light the
##   floor in front of them; the marker lamps light the deck round them.
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://plaza/plan.gd")
const Solid = preload("res://plaza/solid.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")
const Car = preload("res://plaza/car.gd")
const Kit = preload("res://openworld/gen/kit.gd")

const LIGHT_FOG := 0.45
const BAY_BACK := Color("#0b1215")
const BAY_LAMP := Color("#e6a560")
const DOOR := Color("#b9844d")
const MARKER := Color("#f2b56c")
const CORNER_W := 0.9

var b
var Y2 := 80.0
var Y4 := 244.0
var deck_srcs: Array = []


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	b.light = 0.0
	Y2 = Plan.plaza_y()
	Y4 = Plan.deck_y()
	_arms()
	_bays()
	_cornice()
	_lift()
	_deck()


# =====================================================================================
# the arms
# =====================================================================================

func _arms() -> void:
	var wall := Callable(Solid, "wall_col")
	var w: Array = Plan.W_ARM
	var n: Array = Plan.N_ARM
	var bd: float = Plan.BAY_DEPTH
	var xi: float = float(w[1]) - bd          # the west arm's core face (behind its bays)
	var di: float = float(n[2]) + bd          # the north arm's core face
	# west arm: the core (full length), the front layer toward the plaza (with the bays' holes)
	Solid.box(b, w[0], xi, Y2, Y4, w[2], w[3], wall, true, false)
	_front("w", xi, float(w[1]), float(w[2]), float(n[2]))
	# north arm: the core east of the west arm's core, the front layer
	Solid.box(b, xi, n[1], Y2, Y4, di, n[3], wall, true, false, 0.0, 0.0, "nse")
	_front("n", float(n[2]), di, xi, float(n[1]))
	# corner strips on the outer vertical corners: [x, d, sign x, sign d]
	var esh := Callable(Solid, "edge_col")
	var cs := [[w[0], w[2], -1.0, -1.0], [w[0], n[3], -1.0, 1.0], [n[1], n[3], 1.0, 1.0], [n[1], n[2], 1.0, -1.0], [w[1], w[2], 1.0, -1.0]]
	for c in cs:
		var x: float = c[0]
		var d: float = c[1]
		var sx: float = c[2]
		var sd: float = c[3]
		var xa: float = x - sx * CORNER_W
		var xb: float = x + sx * 0.08
		var da: float = d - sd * CORNER_W
		var db: float = d + sd * 0.08
		Solid.box(b, minf(xa, xb), maxf(xa, xb), Y2, Y4 - 1.4 - float(Plan.CORNICE[0]), minf(da, db), maxf(da, db), esh)


## The front layer of a face toward the plaza, with the hangar bays left open.
## face "w": the layer x v0 .. v1 (its face at v1, looking east), u = d from u0 to u1;
## face "n": the layer d v0 .. v1 (its face at v0, looking south), u = x from u0 to u1.
func _front(face: String, v0: float, v1: float, u0: float, u1: float) -> void:
	var wall := Callable(Solid, "wall_col")
	var bays: Array = []
	var cuts: Array = [u0, u1]
	for bay in Plan.BAYS:
		if bay[0] == face:
			bays.append(bay)
			cuts.append(float(bay[1]))
			cuts.append(float(bay[2]))
	cuts.sort()
	for i in cuts.size() - 1:
		var ua: float = cuts[i]
		var ub: float = cuts[i + 1]
		if ub - ua < 0.01:
			continue
		var um := (ua + ub) * 0.5
		var holes: Array = []
		for bay in bays:
			if um > float(bay[1]) and um < float(bay[2]):
				holes.append([Y2 + float(bay[3]), Y2 + float(bay[4])])
		holes.sort_custom(func(p, q): return p[0] < q[0])
		var y := Y2
		var spans: Array = []
		for hl in holes:
			if hl[0] > y + 0.01:
				spans.append([y, hl[0]])
			y = hl[1]
		if y < Y4 - 0.01:
			spans.append([y, Y4])
		for sp in spans:
			if face == "w":
				Solid.box(b, v0, v1, sp[0], sp[1], ua, ub, wall, true, true, 0.0, 0.0, "ensw")
			else:
				Solid.box(b, ua, ub, sp[0], sp[1], v0, v1, wall, true, true, 0.0, 0.0, "nsew")


# =====================================================================================
# the hangar bays
# =====================================================================================

func _bays() -> void:
	var w: Array = Plan.W_ARM
	var n: Array = Plan.N_ARM
	var bd: float = Plan.BAY_DEPTH
	for bay in Plan.BAYS:
		var face: String = bay[0]
		var u0: float = bay[1]
		var u1: float = bay[2]
		var y0: float = Y2 + float(bay[3])
		var y1: float = Y2 + float(bay[4])
		var lit: float = bay[5]
		# the back: a dark panel a hair in front of the core's face
		var nrm: Vector3
		var o: Vector3          # a point on the back plane
		var ua: Vector3         # unit along u (world)
		var into: Vector3       # unit into the bay from the mouth
		if face == "w":
			nrm = Kit.N_EAST
			o = Vector3(float(w[1]) - bd + 0.03, 0, 0)
			ua = Vector3(0, 0, -1)
			into = Vector3(-1, 0, 0)
		else:
			nrm = Kit.N_SOUTH
			o = Vector3(0, 0, -(float(n[2]) + bd - 0.03))
			ua = Vector3(1, 0, 0)
			into = Vector3(0, 0, -1)
		var p00 := _bay_pt(face, o, u0, y0)
		var p10 := _bay_pt(face, o, u1, y0)
		b.quad(p00, p10, p10 + Vector3(0, y1 - y0, 0), p00 + Vector3(0, y1 - y0, 0), BAY_BACK, nrm)
		if lit <= 0.0:
			continue
		# the lit strip under the lintel, a little inside the mouth, and its light
		var um := (u0 + u1) * 0.5
		var mouth := _bay_pt(face, o, um, y1) - into * (bd - 1.2)
		var srcs := [Paint.point(mouth + Vector3(0, -1.0, 0) + into * 1.5, 16.0, 0.75 * lit, Light.WARM, 0.5)]
		b.fog = LIGHT_FOG
		var su := ua * ((u1 - u0) * 0.5 - 1.0)
		var sd := into * 0.6
		var c0 := mouth - su - sd + Vector3(0, -0.02, 0)
		var c1 := mouth + su - sd + Vector3(0, -0.02, 0)
		b.quad(c0, c1, c1 + into * 1.2, c0 + into * 1.2, BAY_LAMP.lerp(Plan.DEEP, 0.4 * (1.0 - lit)), Vector3.DOWN)
		b.fog = 1.0
		var back0 := _bay_pt(face, o, u0, y0)
		var mouth0 := back0 - into * bd
		# floor, back wall, the two cheeks
		Paint.spill(b, mouth0 + Vector3(0, 0.01, 0), ua * (u1 - u0), into * bd, 20, 8, Vector3.UP, srcs, 0.04, LIGHT_FOG)
		Paint.spill(b, back0, ua * (u1 - u0), Vector3(0, y1 - y0, 0), 20, 16, nrm, srcs, 0.05, LIGHT_FOG)
		Paint.spill(b, mouth0, into * bd, Vector3(0, y1 - y0, 0), 8, 16, ua, srcs, 0.05, LIGHT_FOG)
		Paint.spill(b, mouth0 + ua * (u1 - u0), into * bd, Vector3(0, y1 - y0, 0), 8, 16, -ua, srcs, 0.05, LIGHT_FOG)
		# a soft spill on the floor in front of the mouth (the plaza-level bay)
		if bay[3] < 0.5:
			Paint.spill(b, mouth0 - into * 10.0 + Vector3(0, 0.012, 0), ua * (u1 - u0), into * 10.0, 20, 10, Vector3.UP,
				[Paint.point(mouth0 + ua * ((u1 - u0) * 0.5) + Vector3(0, 3.0, 0), 12.0, 0.35 * lit, Light.WARM, 0.5)], 0.03, LIGHT_FOG)
		# a parked machine half seen, nose toward the mouth
		var cp := _bay_pt(face, o, um - 2.5, y0) - into * (bd * 0.45)
		var yaw := PI * 0.5 if face == "w" else PI
		Car.build(b, cp, yaw, 1, 0.0)


func _bay_pt(face: String, o: Vector3, u: float, y: float) -> Vector3:
	if face == "w":
		return Vector3(o.x, y, -u)
	return Vector3(u, y, o.z)


# =====================================================================================
# cornice
# =====================================================================================

func _cornice() -> void:
	var esh := Callable(Solid, "edge_col")
	var o: float = Plan.CORNICE[1]
	var y1 := Y4 - 1.4
	var y0: float = y1 - float(Plan.CORNICE[0])
	var w: Array = Plan.W_ARM
	var n: Array = Plan.N_ARM
	Solid.box(b, float(w[0]) - o, float(w[1]) + o, y0, y1, float(w[2]) - o, float(n[2]) - 0.01, esh)
	Solid.box(b, float(w[0]) - o, float(n[1]) + o, y0, y1, float(n[2]) - o, float(n[3]) + o, esh)


# =====================================================================================
# the lift tower
# =====================================================================================

func _lift() -> void:
	var l: Array = Plan.LIFT
	var top: float = Y4 + Plan.LIFT_TOP
	var psh := Callable(Solid, "pier_col")
	var esh := Callable(Solid, "edge_col")
	Solid.box(b, l[0], l[1], Y2, top, l[2], l[3], psh, false, false)
	Solid.box(b, float(l[0]) - 0.4, float(l[1]) + 0.4, top, top + 0.8, float(l[2]) - 0.4, float(l[3]) + 0.4, esh)
	# a broad shallow flute up its south face
	Solid.box(b, -29.5, -25.5, Y2, top - 3.0, float(l[2]) - 0.5, float(l[2]), esh)
	# the doors: on the plaza (south face, beside the flute) and on the deck (north face)
	var dw: float = Plan.LIFT_DOOR[0]
	var dh: float = Plan.LIFT_DOOR[1]
	b.fog = LIGHT_FOG
	var xd := -27.5
	_door(Vector3(xd, Y2, -(float(l[2]) - 0.52)), Vector3(1, 0, 0), Kit.N_SOUTH, dw, dh)
	_door(Vector3(xd, Y4, -(float(l[3]) + 0.02)), Vector3(-1, 0, 0), Kit.N_NORTH, dw, dh)
	b.fog = 1.0
	for f in [[Vector3(xd, Y2, -(float(l[2]) - 0.52)), Vector3(0, 0, 1)], [Vector3(xd, Y4, -(float(l[3]) + 0.02)), Vector3(0, 0, -1)]]:
		var p: Vector3 = f[0]
		var out: Vector3 = f[1]
		Paint.spill(b, p - Vector3(5.0, 0, 0) + Vector3(0, 0.03, 0), Vector3(10.0, 0, 0), out * 7.0, 14, 10, Vector3.UP,
			[Paint.point(p + out * 0.4 + Vector3(0, 2.0, 0), 7.0, 0.55, Light.WARM, 0.5)], 0.03, LIGHT_FOG)


## A lift door: a dimly glowing panel, brighter low, in a dark frame.
func _door(foot: Vector3, u: Vector3, nrm: Vector3, hw: float, h: float) -> void:
	var a := foot - u * hw
	var c := foot + u * hw
	var f := nrm * 0.03
	b.quad(a - u * 0.35 + f * 0.5, c + u * 0.35 + f * 0.5, c + u * 0.35 + Vector3(0, h + 0.35, 0) + f * 0.5, a - u * 0.35 + Vector3(0, h + 0.35, 0) + f * 0.5, Plan.DEEP, nrm)
	b.quad(a + f, c + f, c + f + Vector3(0, h * 0.5, 0), a + f + Vector3(0, h * 0.5, 0), DOOR, nrm)
	b.quad(a + f + Vector3(0, h * 0.5, 0), c + f + Vector3(0, h * 0.5, 0), c + f + Vector3(0, h, 0), a + f + Vector3(0, h, 0), DOOR.lerp(Plan.DEEP, 0.35), nrm)
	# the gap between the two leaves
	var m := foot + f * 1.5
	b.quad(m - u * 0.04, m + u * 0.04, m + u * 0.04 + Vector3(0, h, 0), m - u * 0.04 + Vector3(0, h, 0), Plan.DEEP, nrm)


# =====================================================================================
# the deck
# =====================================================================================

func _deck() -> void:
	var w: Array = Plan.W_ARM
	var n: Array = Plan.N_ARM
	var y := Y4 + 0.01
	for r in [[w[0], w[1], w[2], n[2]], [w[0], n[1], n[2], n[3]]]:
		b.quad(Vector3(r[0], y, -float(r[2])), Vector3(r[1], y, -float(r[2])), Vector3(r[1], y, -float(r[3])), Vector3(r[0], y, -float(r[3])), Plan.FLOOR, Kit.N_UP)
	# painted lines: the landing pad's outline and centre line, the north row's bay dividers and front line
	var p: Array = Plan.PAD
	_rect_lines(float(p[0]), float(p[1]), float(p[2]), float(p[3]), 0.3)
	_line(Vector2((float(p[0]) + float(p[1])) * 0.5, float(p[2]) + 4.0), Vector2((float(p[0]) + float(p[1])) * 0.5, float(p[3]) - 4.0), 0.3)
	var bl: Array = Plan.BAY_LINES
	var d0: float = bl[1]
	for x in bl[0]:
		_line(Vector2(float(x), d0), Vector2(float(x), float(n[3]) - Plan.PARAPET_T), 0.2)
	_line(Vector2(-46.0, d0), Vector2(float(n[1]) - Plan.PARAPET_T, d0), 0.2)
	# the west arm's bay for the car parked across it
	_rect_lines(-57.3, -43.0, 34.0, 42.0, 0.2)
	# marker lamps at the pad's corners: short low lit bars, and their light on the deck
	deck_srcs = []
	for m in Plan.MARKERS:
		var a := Vector3(float(m[0]), Y4 + 0.12, -float(m[1]))
		var c := Vector3(float(m[2]), Y4 + 0.12, -float(m[3]))
		Solid.box(b, minf(a.x, c.x), maxf(a.x, c.x), Y4, Y4 + 0.12, minf(-a.z, -c.z) - 0.12, maxf(-a.z, -c.z) + 0.12, Callable(Solid, "pier_col"))
		b.fog = LIGHT_FOG
		b.quad(Vector3(a.x, Y4 + 0.125, a.z + 0.08), Vector3(c.x, Y4 + 0.125, c.z + 0.08), Vector3(c.x, Y4 + 0.125, c.z - 0.08), Vector3(a.x, Y4 + 0.125, a.z - 0.08), MARKER, Kit.N_UP)
		b.fog = 1.0
		deck_srcs.append(Paint.segment(a + Vector3(0, 0.4, 0), c + Vector3(0, 0.4, 0), 6.0, 0.5, Light.WARM, 0.5))
	Paint.spill(b, Vector3(-56.0, Y4, 14.0), Vector3(26.0, 0, 0), Vector3(0, 0, -44.0), 52, 88, Vector3.UP, deck_srcs, 0.03, LIGHT_FOG)
	# the parapets
	for r in Plan.deck_parapets():
		_parapet(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	# the parked cars (two with their lamps still on) and one coming down over the pad
	var i := 0
	for pc in Plan.PARKED:
		Car.build(b, Vector3(float(pc[0]), Y4, -float(pc[1])), deg_to_rad(float(pc[2])), i % 2, 0.5 if i in [0, 3] else 0.0)
		i += 1
	var ar: Array = Plan.ARRIVING
	Car.build(b, Vector3(float(ar[0]), Y4 + float(ar[2]), -float(ar[1])), deg_to_rad(float(ar[3])), 0, 1.0)


func _line(a: Vector2, c: Vector2, wd: float) -> void:
	var y := Y4 + 0.02
	var dv := (c - a).normalized()
	var pv := Vector2(-dv.y, dv.x) * (wd * 0.5)
	b.quad(Vector3(a.x + pv.x, y, -(a.y + pv.y)), Vector3(c.x + pv.x, y, -(c.y + pv.y)), Vector3(c.x - pv.x, y, -(c.y - pv.y)),
		Vector3(a.x - pv.x, y, -(a.y - pv.y)), Plan.LINE, Kit.N_UP)


func _rect_lines(x0: float, x1: float, d0: float, d1: float, wd: float) -> void:
	_line(Vector2(x0, d0), Vector2(x1, d0), wd)
	_line(Vector2(x0, d1), Vector2(x1, d1), wd)
	_line(Vector2(x0, d0), Vector2(x0, d1), wd)
	_line(Vector2(x1, d0), Vector2(x1, d1), wd)


func par_sh(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(Plan.stone_col(Plan.wall_base(n), p, n), 1.0, deck_srcs, p, n)


func cap_sh(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Paint.shade(Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.42), 1.0, deck_srcs, p, n)


func _parapet(x0: float, x1: float, d0: float, d1: float) -> void:
	var y1: float = Y4 + Plan.PARAPET_H
	var ct: float = Plan.CAP_T
	var co: float = Plan.CAP_O
	Solid.box(b, x0, x1, Y4, y1 - ct, d0, d1, Callable(self, "par_sh"), false, false, 0.0, 4.0)
	Solid.box(b, x0 - co, x1 + co, y1 - ct, y1, d0 - co, d1 + co, Callable(self, "cap_sh"), true, true, 0.0, 4.0)
