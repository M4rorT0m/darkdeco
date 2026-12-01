extends RefCounted
## SIGNS: the hanging station CLOCK and the DEPARTURE BOARD (the MERIDIAN sign is stair.gd's).
##   clock  a dark drum hanging from the ceiling on a long thin rod over the south platform, a
##          lit dial on both faces (east and west) with dark marks and hands, a tight halo;
##   board  a dark housing hung on two thin rods under the clock, facing east (toward the camera's side), dot-matrix
##          lines in lit amber over unlit dots (press/letters.gd dots, the game's lettering):
##          a header and three departures; the bottom line is a moving text (actors/board.gd).
## Lettering stays modest (dot pitch 5.5 cm: a line is 0.39 m tall).

const K = preload("res://station_hall/regions/kit.gd")
const Plan = preload("res://station_hall/plan.gd")
const Letters = preload("res://press/letters.gd")

const DIAL := Color("#e4b277")
const MARK := Color("#2a2420")
const PITCH := 0.055
const LINE := 10                ## dot rows per line (7 + 3 gap)
const LINES := ["STATION WEST", "21:40 CENTRAL    2", "21:55 HARBOUR    1", "22:10 NORTH HILL 2"]
const DOT_OFF := Color("#18232a")
const DOT_ON := Color("#f2b56a")
const CLOCK_TIME := [9, 41]     ## h, min


## the board's frame (static, the actor uses it): its face plane x, centre d, top y, first
## column's left edge d (reading runs toward +d)
static func board_face_x() -> float:
	return Plan.BOARD.x + 0.31


static func board_line_y(i: int) -> float:
	# baseline (bottom dot row centre) of line i, from the top
	var top: float = Plan.BOARD.y + Plan.BOARD_H - 0.35
	return top - float(i) * LINE * PITCH - 6.5 * PITCH


static func board_left_d() -> float:
	return Plan.BOARD.z - Plan.BOARD_W * 0.5 + 0.45


static func board_cols() -> int:
	return int(floor((Plan.BOARD_W - 0.9) / PITCH))


func build(b) -> void:
	K.begin(b)
	_clock(b)
	_board(b)


func _clock(b) -> void:
	var c: Vector3 = Plan.CLOCK
	var x := c.x
	var y := c.y
	var d := c.z
	var r := Plan.CLOCK_R
	var dark := K.paint_f(K.SLATE, K.SLATE_X)
	# the rod and a small bracket
	b.beam(Vector3(x, y + r + 0.4, -d), Vector3(x, Plan.CEIL_Y, -d), 0.1, 0.1, K.S(K.BLACK))
	K.sbox(b, x - 0.2, x + 0.2, y + r - 0.1, y + r + 0.5, d - 0.25, d + 0.25, dark, 1.0)
	# the drum (rim) and the dial on both faces
	var ring := PackedVector2Array()
	var dial := PackedVector2Array()
	for i in 48:
		var a := TAU * float(i) / 48.0
		ring.append(Vector2(d + cos(a) * (r + 0.18), y + sin(a) * (r + 0.18)))
		dial.append(Vector2(d + cos(a) * r, y + sin(a) * r))
	b.prism_x(ring, x - 0.3, x + 0.3, dark)
	for sx in [-1.0, 1.0]:
		var xf: float = x + sx * 0.31
		var pts := PackedVector3Array()
		for q in dial:
			pts.append(K.W(xf, q.y, q.x))
		var dsh := func(p: Vector3, _n: Vector3) -> Color:
			# a little brighter at the centre, like a lit dial
			var t: float = Vector2(-p.z - d, p.y - y).length() / r
			return DIAL.lerp(DIAL.darkened(0.18), t * t)
		b.poly(pts, dsh, Vector3(sx, 0, 0))
		# marks and hands, a hair in front of the dial
		var xm: float = xf + sx * 0.02
		# the viewer's right on this face: east face (sx +1) looks west, right = north (+d)
		var rgt: float = sx
		for h in 12:
			var a2 := TAU * float(h) / 12.0
			var long: float = 0.28 if h % 3 == 0 else 0.16
			var p0 := Vector2(sin(a2) * (r - 0.12 - long), cos(a2) * (r - 0.12 - long))
			var p1 := Vector2(sin(a2) * (r - 0.12), cos(a2) * (r - 0.12))
			_hand(b, xm, d, y, p0, p1, rgt, 0.07 if h % 3 == 0 else 0.045, sx)
		var hh: float = (float(CLOCK_TIME[0]) + float(CLOCK_TIME[1]) / 60.0) / 12.0 * TAU
		var mm: float = float(CLOCK_TIME[1]) / 60.0 * TAU
		_hand(b, xm + sx * 0.01, d, y, Vector2(-sin(hh) * 0.2, -cos(hh) * 0.2), Vector2(sin(hh) * r * 0.55, cos(hh) * r * 0.55), rgt, 0.11, sx)
		_hand(b, xm + sx * 0.02, d, y, Vector2(-sin(mm) * 0.25, -cos(mm) * 0.25), Vector2(sin(mm) * r * 0.85, cos(mm) * r * 0.85), rgt, 0.07, sx)
	K.halo(b, Vector3(x, y, -d), r * 2.3, K.AMBER, 0.22)


## a flat dark bar on a dial face: from p0 to p1 in dial coordinates (right, up), width w
func _hand(b, xf: float, d: float, y: float, p0: Vector2, p1: Vector2, rgt: float, w: float, sx: float) -> void:
	var dirv := (p1 - p0).normalized()
	var nrm := Vector2(-dirv.y, dirv.x) * w * 0.5
	var q := [p0 - nrm, p1 - nrm, p1 + nrm, p0 + nrm]
	var pts := PackedVector3Array()
	for v in q:
		pts.append(K.W(xf, y + v.y, d + rgt * v.x))
	b.poly(pts, K.S(MARK), Vector3(sx, 0, 0))


func _board(b) -> void:
	var p: Vector3 = Plan.BOARD
	var x := p.x
	var d := p.z
	var w := Plan.BOARD_W
	var h := Plan.BOARD_H
	var dark := K.paint_f(K.SLATE, K.SLATE_X)
	var pier := K.paint_f(K.PIER, K.SLATE_X)
	# housing and a slim cap, hung from the ceiling on two thin rods (under the clock)
	K.sbox(b, x - 0.3, x + 0.3, p.y, p.y + h, d - w * 0.5, d + w * 0.5, dark, 1.2)
	K.sbox(b, x - 0.4, x + 0.4, p.y + h, p.y + h + 0.25, d - w * 0.5 - 0.15, d + w * 0.5 + 0.15, pier, 1.2)
	K.sbox(b, x - 0.35, x + 0.35, p.y - 0.12, p.y, d - w * 0.5 - 0.05, d + w * 0.5 + 0.05, pier, 1.2)
	for e in [-1.0, 1.0]:
		var dl: float = d + e * (w * 0.5 - 0.6)
		b.beam(Vector3(x, p.y + h + 0.25, -dl), Vector3(x, Plan.CEIL_Y, -dl), 0.07, 0.07, K.S(K.BLACK))
	# the dark face panel
	var xf := board_face_x()
	var face := [K.W(xf, p.y + 0.15, d - w * 0.5 + 0.15), K.W(xf, p.y + 0.15, d + w * 0.5 - 0.15),
		K.W(xf, p.y + h - 0.15, d + w * 0.5 - 0.15), K.W(xf, p.y + h - 0.15, d - w * 0.5 + 0.15)]
	b.poly(PackedVector3Array(face), K.S(Color("#0b1115")), Vector3(1, 0, 0))
	# the static lines (the last, moving line is the actor's)
	var n := Vector3(1, 0, 0)
	for i in LINES.size():
		var txt: String = LINES[i]
		var anchor := K.W(xf + 0.01, board_line_y(i), board_left_d())
		var opts := {"off": DOT_OFF, "align": "left"}
		if i == 0:
			# the header centred
			anchor = K.W(xf + 0.01, board_line_y(i), d)
			opts["align"] = "center"
		Letters.dots(b, txt, anchor, n, PITCH, DOT_ON if i > 0 else DOT_ON.darkened(0.15), opts)
	# a faint warm glow of the lit dots on the housing round the face, and a halo in the air
	K.halo(b, K.W(xf + 0.3, p.y + h * 0.55, d), w * 0.55, K.AMBER, 0.07)
