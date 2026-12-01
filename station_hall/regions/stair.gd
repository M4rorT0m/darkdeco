extends RefCounted
## STAIR: the way up into MERIDIAN, the department store above the station. One broad straight
## flight at the hall's WEST end, south of the tunnel mouth, rising west into a tall recess cut
## into the west wall (hall.gd builds the recess's walls and ceiling), to a landing with a lit
## doorway in the recess's back wall (nothing beyond the door exists). A small lit sign
## "MERIDIAN" over the recess.
## Barriers: a solid stone parapet on each open side of the flight, from its foot to the hall
## face of the west wall, where it runs into the recess's side wall (inside the recess the walls
## enclose the flight and the landing: no second barrier). The flight's front is the route: open.
## Colliders: nav.gd.

const K = preload("res://station_hall/regions/kit.gd")
const Plan = preload("res://station_hall/plan.gd")
const Letters = preload("res://press/letters.gd")

const PARA_T := 0.4
const NEWEL := [0.9, 1.6]       ## the parapets' foot blocks: [length along x, height]
const SIGN_H := 1.2             ## letter height of the MERIDIAN sign (modest)
const SIGN_Y := 22.6            ## its baseline (the recess's head is at 21)
const TREAD := Color("#25323a")  ## treads a step lighter than the risers
const RISER := Color("#18232a")


## height of the flight's walking line at x (0 at the foot, MS_TOP at the last riser)
static func flight_y(x: float) -> float:
	return clampf((Plan.MS_FOOT_X - x) / (Plan.MS_FOOT_X - Plan.MS_TOP_X), 0.0, 1.0) * Plan.MS_TOP


func build(b) -> void:
	K.begin(b)
	_flight(b)
	_landing(b)
	_parapets(b)
	_door(b)
	_sign(b)


## the flight: a stepped profile in (x, y), extruded across d (one closed solid)
func _flight(b) -> void:
	var n := Plan.MS_STEPS
	var x0 := Plan.MS_FOOT_X
	var x1 := Plan.MS_TOP_X
	var run := (x0 - x1) / n
	var rise := Plan.MS_TOP / n
	var prof := PackedVector2Array()
	prof.append(Vector2(x0, 0.0))
	for i in n:
		var xa := x0 - run * i
		prof.append(Vector2(xa, rise * (i + 1)))
		prof.append(Vector2(xa - run, rise * (i + 1)))
	prof.append(Vector2(x1, 0.0))
	var sh := func(p: Vector3, nn: Vector3) -> Color:
		var base: Color = TREAD if nn.y > 0.5 else RISER
		var c := K.stone(base, p, Vector3(1, 0, 0) if nn.y > 0.5 else nn)
		var k := K.k_at(p, nn if nn.y < 0.5 else Vector3(0.6, 0.8, 0).normalized())
		return c if k < 0.0005 else K.Light.add(c, k)
	b.prism_z(prof, Plan.MS_D[0], Plan.MS_D[1], sh)


func _landing(b) -> void:
	var sh := K.paint_f(K.SLATE, K.SLATE_X)
	K.sbox(b, Plan.MS_BACK_X, Plan.MS_TOP_X, 0.0, Plan.MS_TOP, Plan.MS_D[0], Plan.MS_D[1], sh, 2.0, "eu")


## the two parapets, sloped with the flight, from a foot block to the hall face of the west wall
func _parapets(b) -> void:
	var sh := K.paint_f(K.PIER, K.SLATE_X)
	var xf := Plan.MS_FOOT_X + 0.4
	var xw := -Plan.HALL_HX
	var ph := Plan.PARA_H
	for side in [[Plan.MS_D[0] - 0.05, Plan.MS_D[0] + PARA_T], [Plan.MS_D[1] - PARA_T, Plan.MS_D[1] + 0.05]]:
		var prof := PackedVector2Array([
			Vector2(xf, 0.0), Vector2(xf, ph + 0.15), Vector2(xf - NEWEL[0], ph + 0.15),
			Vector2(xw, flight_y(xw) + ph), Vector2(xw, 0.0)])
		b.prism_z(prof, side[0], side[1], sh)
		# the foot block (newel), a little taller and wider than the parapet
		K.sbox(b, xf - NEWEL[0], xf, 0.0, NEWEL[1], side[0] - 0.1, side[1] + 0.1, sh, 1.0)
		# a thin lighter edge on the parapet's top (catches the door's and the hall's light)
		var e0 := Vector3(xf - NEWEL[0], NEWEL[1] + 0.01, -(side[0] + side[1]) * 0.5)
		var e1 := Vector3(xw, flight_y(xw) + ph + 0.01, e0.z)
		b.beam(e0, e1, PARA_T + 0.02, 0.03, K.S(K.EDGE.lerp(K.SLATE, 0.55)))


## the doorway at the head of the stair: warm glass in a deep stepped frame, its light on the
## landing, the recess's walls and the top treads
func _door(b) -> void:
	var xb := Plan.MS_BACK_X
	var y0 := Plan.MS_TOP
	var y1 := y0 + Plan.DOOR_H
	var d0: float = Plan.DOOR_D[0]
	var d1: float = Plan.DOOR_D[1]
	var fr := K.paint_f(K.PIER, K.PIER)
	# the nested frame: two steps proud of the back wall
	for k in 2:
		var g := 0.9 * (2 - k)
		var pr := 0.35 * (k + 1)
		K.sbox(b, xb, xb + pr, y0, y1 + g, d0 - g, d0 - g + 0.9, fr, 1.0, "nsewu")
		K.sbox(b, xb, xb + pr, y0, y1 + g, d1 + g - 0.9, d1 + g, fr, 1.0, "nsewu")
		K.sbox(b, xb, xb + pr, y1 + g - 0.9, y1 + g, d0 - g, d1 + g, fr, 1.0, "nsewb")
	# the glass (two leaves and a transom), faces east
	var xg := xb + 0.04
	b.view_origin = Vector3(xg + 100.0, y0 + 2.0, -(d0 + d1) * 0.5)
	b.window(Vector3(xg, y0, -d0), Vector3(xg, y0, -d1), Vector3(xg, y1, -d1), Vector3(xg, y1, -d0), {
		"color": K.LIT, "cols": 2, "rows": 1, "bar": 0.012, "intensity": 1.0, "bottom_boost": 0.5, "top_dim": 0.45,
		"mullion": 0.15, "fog": 0.0})
	K.begin(b)
	var dm := (d0 + d1) * 0.5
	K.halo(b, Vector3(xg + 0.6, y0 + 3.0, -dm), 4.5, K.AMBER, 0.32)
	# light spilling over the landing toward the stair head
	K.spill(b, [K.W(xb + 0.3, y0 + 0.012, d0 - 0.6), K.W(xb + 0.3, y0 + 0.012, d1 + 0.6),
		K.W(Plan.MS_TOP_X, y0 + 0.012, d1 + 3.0), K.W(Plan.MS_TOP_X, y0 + 0.012, d0 - 3.0)], K.AMBER, [0.45, 0.45, 0.08, 0.08])


## "MERIDIAN" in lit block capitals on the hall face of the west wall over the recess, with a
## warm painted glow on the stone round it
func _sign(b) -> void:
	var x := -Plan.HALL_HX + 0.06
	var dm: float = (Plan.MS_D[0] + Plan.MS_D[1]) * 0.5
	var opts := {"wide": 1.1, "track": 0.24}
	var w := Letters.width(Plan.STORE_NAME, SIGN_H, opts)
	var y := SIGN_Y
	# glow on the wall (overlay, soft edge)
	var warm := Color(K.LIT, 0.38)
	var clear := Color(K.LIT, 0.0)
	var m := 1.6
	var inner := [K.W(x, y - 0.4, dm - w * 0.5), K.W(x, y - 0.4, dm + w * 0.5), K.W(x, y + SIGN_H + 0.4, dm + w * 0.5), K.W(x, y + SIGN_H + 0.4, dm - w * 0.5)]
	var outer := [K.W(x, y - m, dm - w * 0.5 - m), K.W(x, y - m, dm + w * 0.5 + m), K.W(x, y + SIGN_H + m, dm + w * 0.5 + m), K.W(x, y + SIGN_H + m, dm - w * 0.5 - m)]
	b.view_origin = Vector3(x + 100.0, y, -dm)
	b.overlay_poly(PackedVector3Array(inner), [warm, warm, warm, warm], 1.0, 0.0)
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)
	Letters.emit(b, Plan.STORE_NAME, Vector3(x + 0.04, y, -dm), Vector3(1, 0, 0), SIGN_H, K.LIT_HOT, opts)
	K.begin(b)
