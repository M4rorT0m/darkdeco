extends RefCounted
## HALL: the shell of the station hall at true scale (station_hall/plan.gd): the WEST and EAST
## end walls with the TUNNEL MOUTHS (dark stepped portals: two nested frames standing proud of
## the wall, as the exterior's portal rings) and the tunnels themselves out to the building's
## outer faces (x -+130.5), the stubs beyond them, the ceiling with its five deep ribs, and the
## recess in the west wall that the MERIDIAN stair climbs into (its walls and ceiling; the
## flight, landing and door are stair.gd's).
## All closed solids or faces seen from inside only; painted with the hall's light (kit.gd).

const K = preload("res://station_hall/regions/kit.gd")
const Plan = preload("res://station_hall/plan.gd")

const WALL_T := 4.0           ## end wall thickness (hall face at x -+36)
## the mouth's frames: [grow in d, grow in y, proud of the wall]
const RINGS := [[2.2, 2.2, 0.9], [5.0, 4.6, 1.8]]
const RIB_W := 1.6
const RIB_H := 2.6
## end wall relief: pilaster centres (d) on the west and east faces, half width, how proud
const PIL_W := [-47.5, -40.5, 18.0]
const PIL_E := [-47.5, -40.5, -33.5, -26.5, 18.0]
const PIL_HW := 0.8
const PIL_OUT := 0.6
const CORNICE_Y := 34.5


func build(b) -> void:
	K.begin(b)
	var wall := K.paint_f(K.SLATE, K.SLATE_X)
	var pier := K.paint_f(K.PIER, K.PIER)
	var hx := Plan.HALL_HX
	var y0 := Plan.DECK_Y
	var yt := Plan.CEIL_Y
	var th := Plan.TUN_TOP
	var tw := Plan.TUN_HW
	for sx in [-1.0, 1.0]:
		var xa: float = -hx - WALL_T if sx < 0 else hx
		var xb: float = -hx if sx < 0 else hx + WALL_T
		# south of the tunnel (the west wall keeps the stair recess open)
		if sx < 0:
			var r0: float = Plan.MS_D[0]
			var r1: float = Plan.MS_D[1]
			K.sbox(b, xa, xb, y0, yt, Plan.FRONT_PIER - 1.0, r0, wall, 3.0)
			K.sbox(b, xa, xb, Plan.MS_HEAD_Y, yt, r0, r1, wall, 3.0)
			K.sbox(b, xa, xb, y0, yt, r1, -tw, wall, 3.0)
		else:
			K.sbox(b, xa, xb, y0, yt, Plan.FRONT_PIER - 1.0, -tw, wall, 3.0)
		# over the tunnel and north of it
		K.sbox(b, xa, xb, th, yt, -tw, tw, wall, 3.0)
		K.sbox(b, xa, xb, y0, yt, tw, Plan.HALL_N + 1.5, wall, 3.0)
		_portal(b, sx, pier)
		_tunnel(b, sx)
	_recess(b, wall)
	_relief(b)
	_ceiling(b)


## the nested frames round a mouth, standing proud of the hall face into the hall
func _portal(b, sx: float, sh) -> void:
	var face: float = sx * Plan.HALL_HX
	var prev_t := 0.0
	var prev_y := 0.0
	for r in RINGS:
		var gt: float = r[0]
		var gy: float = r[1]
		var pr: float = r[2]
		var xa: float = face - sx * pr
		var x0 := minf(xa, face)
		var x1 := maxf(xa, face)
		var tw := Plan.TUN_HW
		var th := Plan.TUN_TOP
		# legs (from the platform / deck up to the head) and the head
		K.sbox(b, x0, x1, Plan.DECK_Y, th + gy, -tw - gt, -tw - prev_t, sh, 2.5)
		K.sbox(b, x0, x1, Plan.DECK_Y, th + gy, tw + prev_t, tw + gt, sh, 2.5)
		K.sbox(b, x0, x1, th + prev_y, th + gy, -tw - prev_t, tw + prev_t, sh, 2.5)
		prev_t = gt
		prev_y = gy


## the tunnel: its two walls and its vault, from the hall out to the building's face, darker
## inside, catching the sky light toward the far mouth; then the stub deck outside
func _tunnel(b, sx: float) -> void:
	var tw := Plan.TUN_HW
	var th := Plan.TUN_TOP
	var x_in: float = sx * Plan.HALL_HX
	var x_out: float = sx * Plan.CORE_X
	var sh := func(p: Vector3, n: Vector3) -> Color:
		var t: float = clampf((absf(p.x) - Plan.HALL_HX) / (Plan.CORE_X - Plan.HALL_HX), 0.0, 1.0)
		var c: Color = K.BLACK.lerp(K.DARK, 0.5)
		# the last stretch before the far mouth catches the sky: lighter, haze teal
		c = c.lerp(Color("#33434c"), pow(t, 5.0) * 0.75)
		if n.y < -0.5:
			c = c.lerp(K.BLACK, 0.3)
		return K.stone(c, Vector3(p.x * 0.2, p.y, p.z), n) if t < 0.02 else c
	var step := 6.0
	var n_seg := int(ceil(absf(x_out - x_in) / step))
	for i in n_seg:
		var xa: float = lerpf(x_in, x_out, float(i) / n_seg)
		var xb: float = lerpf(x_in, x_out, float(i + 1) / n_seg)
		# south wall (faces north), north wall (faces south), vault (faces down)
		b.quad(Vector3(xa, Plan.DECK_Y - 0.5, tw), Vector3(xb, Plan.DECK_Y - 0.5, tw), Vector3(xb, th, tw), Vector3(xa, th, tw), sh, Vector3(0, 0, -1))
		b.quad(Vector3(xa, Plan.DECK_Y - 0.5, -tw), Vector3(xb, Plan.DECK_Y - 0.5, -tw), Vector3(xb, th, -tw), Vector3(xa, th, -tw), sh, Vector3(0, 0, 1))
		b.quad(Vector3(xa, th, -tw), Vector3(xb, th, -tw), Vector3(xb, th, tw), Vector3(xa, th, tw), sh, Vector3(0, -1, 0))
	# the building's outer face round the far mouth, seen from outside only (closes the solid
	# for a view back in; nothing in this scene looks at it, so one dark frame)
	var fo := K.S(K.DARK)
	var o: float = x_out
	var nn := Vector3(sx, 0, 0)
	b.quad(Vector3(o, Plan.DECK_Y - 6.0, -tw - 40.0), Vector3(o, Plan.DECK_Y - 6.0, -tw), Vector3(o, th + 40.0, -tw), Vector3(o, th + 40.0, -tw - 40.0), fo, nn)
	b.quad(Vector3(o, Plan.DECK_Y - 6.0, tw), Vector3(o, Plan.DECK_Y - 6.0, tw + 40.0), Vector3(o, th + 40.0, tw + 40.0), Vector3(o, th + 40.0, tw), fo, nn)
	b.quad(Vector3(o, th, -tw), Vector3(o, th, tw), Vector3(o, th + 40.0, tw), Vector3(o, th + 40.0, -tw), fo, nn)


## the relief of the end walls' hall faces: a few tall pilasters on the broad wall south of the
## tunnel (and the stair recess), one north of it, and a deep cornice band across the whole
## face above the portal; big simple verticals, a step lighter than the wall
func _relief(b) -> void:
	var pil := K.paint_f(K.PIER, K.SLATE_X)
	for sx in [-1.0, 1.0]:
		var face: float = sx * Plan.HALL_HX
		var ds: Array = PIL_W if sx < 0 else PIL_E
		for d in ds:
			var x0 := minf(face, face - sx * PIL_OUT)
			var x1 := maxf(face, face - sx * PIL_OUT)
			K.sbox(b, x0, x1, 0.0, CORNICE_Y, float(d) - PIL_HW, float(d) + PIL_HW, pil, 3.0, "nsewu")
		var xa := minf(face, face - sx * 0.7)
		var xb := maxf(face, face - sx * 0.7)
		K.sbox(b, xa, xb, CORNICE_Y, CORNICE_Y + 1.4, Plan.FRONT_IN, Plan.HALL_N - 0.8, pil, 3.0, "nsewub")
		var xc := minf(face, face - sx * 0.35)
		var xd := maxf(face, face - sx * 0.35)
		K.sbox(b, xc, xd, CORNICE_Y - 2.6, CORNICE_Y, Plan.FRONT_IN, Plan.HALL_N - 0.8, pil, 3.0, "nsewb")


## the recess the MERIDIAN stair climbs into: two side walls, the back wall, the ceiling
func _recess(b, wall) -> void:
	var r0: float = Plan.MS_D[0]
	var r1: float = Plan.MS_D[1]
	var xb := Plan.MS_BACK_X
	var xf := -Plan.HALL_HX
	var yh := Plan.MS_HEAD_Y
	K.sbox(b, xb - 1.0, xf - 0.01, 0.0, yh + 1.0, r0 - 1.0, r0, wall, 2.5)
	K.sbox(b, xb - 1.0, xf - 0.01, 0.0, yh + 1.0, r1, r1 + 1.0, wall, 2.5)
	K.sbox(b, xb - 1.0, xb, 0.0, yh + 1.0, r0, r1, wall, 2.5)
	K.sbox(b, xb - 1.0, xf - 0.01, yh, yh + 1.0, r0, r1, K.paint(K.DEEP), 2.5)


## the ceiling, a dark soffit, and five deep ribs over the mullion piers of the glass wall
func _ceiling(b) -> void:
	var hx := Plan.HALL_HX
	var sh := K.paint(K.DEEP, 0.7)
	K.sbox(b, -hx - 1.0, hx + 1.0, Plan.CEIL_Y, Plan.CEIL_Y + 2.0, Plan.FRONT_PIER - 1.0, Plan.HALL_N + 1.5, sh, 4.0, "b")
	var rib := K.paint_f(K.SLATE, K.SLATE_X, 0.8)
	for x in Plan.MULL_X:
		K.sbox(b, x - RIB_W * 0.5, x + RIB_W * 0.5, Plan.CEIL_Y - RIB_H, Plan.CEIL_Y, Plan.FRONT_IN, Plan.HALL_N - 0.5, rib, 3.0, "sewb")
	# two cross ribs: over the colonnade's inner face and over the north platform edge
	for d in [Plan.FRONT_IN + RIB_W * 0.5 + 0.01, 6.2]:
		K.sbox(b, -hx, hx, Plan.CEIL_Y - RIB_H, Plan.CEIL_Y, d - RIB_W * 0.5, d + RIB_W * 0.5, rib, 3.0, "nsb")
