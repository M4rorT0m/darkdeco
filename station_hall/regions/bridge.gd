extends RefCounted
## BRIDGE: the footbridge over both tracks, one big simple form: a slim stone deck across the
## hall (along d, x BR_X0..BR_X1) on two square piers, one on each platform, and on each
## platform one straight flight along the platform, both landing on the deck's EAST side: the
## south flight rises WEST from its foot, the north flight descends EAST to its foot. A flight
## is a stepped stone band (FL_SOFFIT deep under the steps); the space under it stays open.
## Barriers (project rule: derived from the walkable boundary): a solid stone parapet on every
## open side, continuous and joined at the corners:
##   south flight  both sides (d FL_S[0] and FL_S[1]), from a foot block to the deck
##   deck          west side full length; east side between the two flight openings; both ends
##   north flight  both sides (d FL_N[0] and FL_N[1]), from the deck to a foot block
## Openings only where the flights meet the deck. Colliders agree (nav.gd).

const K = preload("res://station_hall/regions/kit.gd")
const Plan = preload("res://station_hall/plan.gd")

const TREAD := Color("#24313a")
const RISER := Color("#17222a")
const NEWEL := 0.7            ## the foot block's length along x
const NEWEL_H := 1.3


static func foot_x() -> float:
	return Plan.BR_X1 + Plan.FL_RUN


static func slope() -> float:
	return Plan.BR_TOP / Plan.FL_RUN


## walking height of a flight at x (0 at its foot, BR_TOP at the deck)
static func flight_y(x: float) -> float:
	return clampf((foot_x() - x) / Plan.FL_RUN, 0.0, 1.0) * Plan.BR_TOP


## the flight body's underside at x (FL_SOFFIT below the walking line, 0 at the foot)
static func soffit_y(x: float) -> float:
	return maxf(flight_y(x) - Plan.FL_SOFFIT, 0.0)


func build(b) -> void:
	K.begin(b)
	_deck(b)
	for fl in [Plan.FL_S, Plan.FL_N]:
		_flight(b, fl)
	_parapets(b)


func _deck(b) -> void:
	var sh := K.paint_f(K.SLATE, K.SLATE_X)
	K.sbox(b, Plan.BR_X0, Plan.BR_X1, Plan.BR_UNDER, Plan.BR_TOP, Plan.BR_D[0], Plan.BR_D[1], sh, 2.0)
	# the two piers under the landings
	var pier := K.paint_f(K.PIER, K.SLATE_X)
	for fl in [Plan.FL_S, Plan.FL_N]:
		K.sbox(b, Plan.BR_X0 + 0.3, Plan.BR_X1 - 0.3, 0.0, Plan.BR_UNDER, float(fl[0]) + 0.3, float(fl[1]) - 0.3, pier, 2.0, "nsew")
	# a thin lighter line along the deck's lower edges facing the hall (east and west)
	var ec := K.S(K.EDGE.lerp(K.SLATE, 0.6))
	for x in [Plan.BR_X0 - 0.02, Plan.BR_X1 + 0.02]:
		b.beam(Vector3(x, Plan.BR_UNDER + 0.04, -Plan.BR_D[0]), Vector3(x, Plan.BR_UNDER + 0.04, -Plan.BR_D[1]), 0.03, 0.05, ec)


## a flight: the stepped profile in (x, y) rising west to the deck, with its stone body under
## it, extruded across d between the parapets
func _flight(b, fl: Array) -> void:
	var n := Plan.FL_STEPS
	var x0 := foot_x()
	var run := Plan.FL_RUN / n
	var rise := Plan.BR_TOP / n
	var prof := PackedVector2Array()
	prof.append(Vector2(x0, 0.0))
	for i in n:
		var xa := x0 - run * i
		prof.append(Vector2(xa, rise * (i + 1)))
		prof.append(Vector2(xa - run, rise * (i + 1)))
	prof.append(Vector2(Plan.BR_X1, Plan.BR_TOP - Plan.FL_SOFFIT))
	prof.append(Vector2(x0 - Plan.FL_SOFFIT / slope(), 0.0))
	var sh := func(p: Vector3, nn: Vector3) -> Color:
		var base: Color = TREAD if nn.y > 0.5 else RISER
		if nn.y < -0.3:
			base = K.DEEP
		var c := K.stone(base, p, nn if absf(nn.y) < 0.5 else Vector3(0, 0, 1))
		var k := K.k_at(p, nn if nn.y < 0.5 else Vector3(0, 0.7, -0.7).normalized())
		return c if k < 0.0005 else K.Light.add(c, k)
	b.prism_z(prof, float(fl[0]) + Plan.PARA_T, float(fl[1]) - Plan.PARA_T, sh)


func _parapets(b) -> void:
	var sh := K.paint_f(K.PIER, K.SLATE_X)
	var ec := K.S(K.EDGE.lerp(K.SLATE, 0.6))
	var t := Plan.PARA_T
	var ph := Plan.PARA_H
	var top := Plan.BR_TOP
	var x0 := Plan.BR_X0
	var x1 := Plan.BR_X1
	var d0: float = Plan.BR_D[0]
	var d1: float = Plan.BR_D[1]
	# the deck: west side full length, east side between the openings, both ends
	K.sbox(b, x0, x0 + t, top, top + ph, d0, d1, sh, 2.0)
	K.sbox(b, x1 - t, x1, top, top + ph, Plan.FL_S[1], Plan.FL_N[0], sh, 2.0)
	K.sbox(b, x0 + t, x1, top, top + ph, d0, d0 + t, sh, 2.0)
	K.sbox(b, x0 + t, x1, top, top + ph, d1 - t, d1, sh, 2.0)
	for x in [x0 + t * 0.5]:
		b.beam(Vector3(x, top + ph + 0.01, -d0), Vector3(x, top + ph + 0.01, -d1), t + 0.02, 0.03, ec)
	# the flights: both sides, a sloped band from the foot block up to the deck's end parapets
	# and its east parapet (joined corners)
	var xf := foot_x()
	var sl := slope()
	for fl in [Plan.FL_S, Plan.FL_N]:
		for side in [[fl[0], float(fl[0]) + t], [float(fl[1]) - t, fl[1]]]:
			var prof := PackedVector2Array([
				Vector2(xf + 0.1, 0.0), Vector2(xf + 0.1, NEWEL_H), Vector2(xf - NEWEL, NEWEL_H),
				Vector2(x1, top + ph), Vector2(x1, top - Plan.FL_SOFFIT), Vector2(xf - Plan.FL_SOFFIT / sl, 0.0)])
			b.prism_z(prof, side[0], side[1], sh)
			var zc := -(float(side[0]) + float(side[1])) * 0.5
			b.beam(Vector3(xf - NEWEL, flight_y(xf - NEWEL) + ph + 0.01, zc), Vector3(x1, top + ph + 0.01, zc), t + 0.02, 0.03, ec)
