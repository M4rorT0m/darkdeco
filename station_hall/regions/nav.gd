extends RefCounted
## NAV: the invisible colliders of the walkable hall. The walker has:
##   * the SOUTH platform (y 0, d -51.5 .. -6.2, x -36 .. 36) and the NORTH platform (d 6.2 .. 22);
##   * the FOOTBRIDGE: the south flight (a smooth ramp over its steps, rising east), the deck
##     (y 7.2) and the north flight (descending west); the flights' bodies are solid wedges;
##   * the MERIDIAN stair (a ramp, rising west into the recess) and its landing (y 8).
## Blocking: the platform edges toward the tracks (a wall along each edge; the edge has no
## railing, a painted strip only), the platform ends inside the tunnel mouths (railings,
## fittings.gd), the end walls, the portal frames, the colonnade (its parapet is the barrier of
## the open front), the glass wall and its piers, every parapet, the recess walls, the door,
## and the fittings (lantern plinths, benches, kiosk, the board's legs: fittings.gd numbers).

const K = preload("res://station_hall/regions/kit.gd")
const Plan = preload("res://station_hall/plan.gd")
const Bridge = preload("res://station_hall/regions/bridge.gd")
const Hall = preload("res://station_hall/regions/hall.gd")

const H := 4.0          ## height of a blocking wall


func build(b) -> void:
	var hx := Plan.HALL_HX
	# floors (top at y 0)
	for pl in [Plan.PLAT_S, Plan.PLAT_N]:
		_box(b, -hx, hx, -1.0, 0.0, pl[0], pl[1])
	# platform edges toward the tracks, and the deck between them (nothing walks there)
	_box(b, -hx - 2.0, hx + 2.0, -1.0, H, Plan.PLAT_S[1], Plan.PLAT_S[1] + 1.0)
	_box(b, -hx - 2.0, hx + 2.0, -1.0, H, Plan.PLAT_N[0] - 1.0, Plan.PLAT_N[0])
	# the platform ends inside the tunnel mouths (the end railings stand there)
	for sx in [-1.0, 1.0]:
		var xa: float = sx * (hx - 0.12)
		var xb: float = sx * (hx + 2.0)
		_box(b, minf(xa, xb), maxf(xa, xb), -1.0, H, -Plan.TUN_HW - 6.0, Plan.TUN_HW + 6.0)
	# the end walls, the colonnade, the glass wall and its piers
	_box(b, -hx - 4.0, -hx, -1.0, H, Plan.FRONT_IN - 2.0, Plan.MS_D[0])
	_box(b, -hx - 4.0, -hx, -1.0, H, Plan.MS_D[1], Plan.HALL_N + 2.0)
	_box(b, hx, hx + 4.0, -1.0, H, Plan.FRONT_IN - 2.0, Plan.HALL_N + 2.0)
	_box(b, -hx - 2.0, hx + 2.0, -1.0, H, Plan.FRONT_IN - 3.0, Plan.FRONT_IN)
	_box(b, -hx - 2.0, hx + 2.0, -1.0, H, Plan.HALL_N - 0.25, Plan.HALL_N + 2.0)
	for x in Plan.MULL_X:
		_box(b, x - Plan.MULL_W * 0.5, x + Plan.MULL_W * 0.5, -1.0, H, Plan.HALL_N - Plan.MULL_OUT, Plan.HALL_N)
	# the portal frames' legs standing on the platforms
	var outer: Array = Hall.RINGS[Hall.RINGS.size() - 1]
	for sx in [-1.0, 1.0]:
		var xa: float = sx * hx
		var xb: float = sx * (hx - float(outer[2]))
		_box(b, minf(xa, xb), maxf(xa, xb), -1.0, H, -Plan.TUN_HW - float(outer[0]), -Plan.TUN_HW)
		_box(b, minf(xa, xb), maxf(xa, xb), -1.0, H, Plan.TUN_HW, Plan.TUN_HW + float(outer[0]))
	_bridge(b)
	_stair(b)


## axis-aligned blocking or floor box in plan coordinates
func _box(b, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float) -> void:
	b.solid_box(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, -(d0 + d1) * 0.5), Vector3(x1 - x0, y1 - y0, d1 - d0))


## a static body: the convex hull of the given points
func _convex(b, pts: PackedVector3Array) -> void:
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = sh
	var body := StaticBody3D.new()
	body.add_child(cs)
	b.root.add_child(body)


## a wedge under a straight flight: plan rectangle x0..x1, d0..d1; walking surface rising from
## y_a at x0 to y_b at x1 (the walker glides up it as up the casino's dais)
func _wedge(b, x0: float, x1: float, d0: float, d1: float, y_a: float, y_b: float) -> void:
	var pts := PackedVector3Array()
	for d in [d0, d1]:
		pts.append(Vector3(x0, -0.5, -d))
		pts.append(Vector3(x1, -0.5, -d))
		pts.append(Vector3(x0, y_a, -d))
		pts.append(Vector3(x1, y_b, -d))
	_convex(b, pts)


func _bridge(b) -> void:
	var xf := Bridge.foot_x()
	var x0 := Plan.BR_X0
	var x1 := Plan.BR_X1
	var top := Plan.BR_TOP
	var t := Plan.PARA_T
	var ph := Plan.PARA_H + 0.3
	var so := Plan.FL_SOFFIT
	# the deck (walk on it) and its two piers
	_box(b, x0, x1, Plan.BR_UNDER, top, Plan.BR_D[0], Plan.BR_D[1])
	for fl in [Plan.FL_S, Plan.FL_N]:
		_box(b, x0 + 0.3, x1 - 0.3, -1.0, Plan.BR_UNDER, float(fl[0]) + 0.3, float(fl[1]) - 0.3)
	for fl in [Plan.FL_S, Plan.FL_N]:
		# the flight's stone body: walk up its top; under its high end the platform stays open
		_band(b, xf + 0.05, x1 - 0.02, so, fl[0], fl[1], 0.0)
		# its parapets: the same band, rising PARA_H (+ 0.3) above the walking line
		for side in [[fl[0], float(fl[0]) + t], [float(fl[1]) - t, fl[1]]]:
			_band(b, xf + 0.1, x1, so, side[0], side[1], ph)
	_box(b, x0, x0 + t, top, top + ph, Plan.BR_D[0], Plan.BR_D[1])
	_box(b, x1 - t, x1, top, top + ph, Plan.FL_S[1], Plan.FL_N[0])
	_box(b, x0, x1, top, top + ph, Plan.BR_D[0], Plan.BR_D[0] + t)
	_box(b, x0, x1, top, top + ph, Plan.BR_D[1] - t, Plan.BR_D[1])


## a sloped band along a flight (convex): from its foot xa (y 0) to xb (y BR_TOP), between the
## soffit (so below the walking line) and up above the walking line, across d0..d1
func _band(b, xa: float, xb: float, so: float, d0: float, d1: float, up: float) -> void:
	var pts := PackedVector3Array()
	var sl := Plan.BR_TOP / (xa - xb)
	for d in [d0, d1]:
		pts.append(Vector3(xa, 0.0, -d))
		pts.append(Vector3(xa, up, -d))
		pts.append(Vector3(xb, Plan.BR_TOP + up, -d))
		pts.append(Vector3(xb, Plan.BR_TOP - so, -d))
		pts.append(Vector3(xa - so / sl, 0.0, -d))
	_convex(b, pts)


func _stair(b) -> void:
	var r0: float = Plan.MS_D[0]
	var r1: float = Plan.MS_D[1]
	# the flight's walking wedge (rising west) and the landing
	_wedge(b, Plan.MS_TOP_X - 0.02, Plan.MS_FOOT_X + 0.05, r0, r1, Plan.MS_TOP, 0.0)
	_box(b, Plan.MS_BACK_X, Plan.MS_TOP_X, -1.0, Plan.MS_TOP, r0, r1)
	# parapets (tall boxes) from the foot to the wall, and the recess walls, back wall and door
	var ph := Plan.MS_TOP + Plan.PARA_H + 0.5
	_box(b, -Plan.HALL_HX, Plan.MS_FOOT_X + 0.4, -1.0, ph, r0 - 0.15, r0 + 0.4)
	_box(b, -Plan.HALL_HX, Plan.MS_FOOT_X + 0.4, -1.0, ph, r1 - 0.4, r1 + 0.15)
	_box(b, Plan.MS_BACK_X - 1.0, -Plan.HALL_HX, -1.0, Plan.MS_HEAD_Y, r0 - 1.0, r0)
	_box(b, Plan.MS_BACK_X - 1.0, -Plan.HALL_HX, -1.0, Plan.MS_HEAD_Y, r1, r1 + 1.0)
	_box(b, Plan.MS_BACK_X - 1.0, Plan.MS_BACK_X + 0.7, -1.0, Plan.MS_HEAD_Y, r0, r1)
