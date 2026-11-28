extends RefCounted
## NAV: invisible colliders. The walker has the hall floor (y = 0) between
##   * the view line where his feet would leave the entry frame (d 17.5),
##   * the east piers (x 8.1) and the slot machines with their gambler,
##   * the west side (x -12.6, the frame's left edge at d 30) and the grand staircase with its
##     balustrades, flare and plinths, as one solid block,
##   * the arch wall (d 62.6: the front of its plinths).
## He can step up onto the dais: its round steps are one smooth cone (34 deg) under the
## feet, and the table with its ring of chairs is an oval block on the platform.
## Numbers of other owners' pieces: casino/DESIGN.md section 3 and casino/regions/kit.gd.

const K = preload("res://casino/regions/kit.gd")
const Slots = preload("res://casino/regions/slots.gd")
const People = preload("res://casino/actors/people.gd")

const D_NEAR := 17.5
const D_FAR := 62.6           ## just in front of the arch piers' plinths (arch.gd: d 62.7)
const X_EAST := 8.1          ## right_wall.gd X_P
const X_WEST := -12.6
const WALL_H := 4.0

## The grand staircase, in the left owner's stair frame (numbers copied from
## casino/regions/stairs.gd, not preloaded, so a broken file there never takes the floor away):
## r = meters up the flight (0 = the first riser, which runs INTO depth), w = meters across it
## toward the camera; world = (F0X - TD r - TX w, y, -(F0D + TX r - TD w)).
const ST_TX := 0.29908
const ST_TD := 0.95423
const ST_F0X := -7.664
const ST_F0D := 49.448
const ST_R_WALL := 6.2        ## the door wall at the head of the stairs (the hall's west wall)
const ST_W_NEAR := 6.38       ## outer face of the upper near balustrade
const ST_W_FOOT := 11.5       ## near end of the first riser (the flare runs from here to r 1.86)
const ST_R_FLARE := 2.15
const ST_BAL := 0.37          ## far balustrade thickness
const ST_PLINTHS := [[0.05, 1.0, 11.6, 12.55], [0.0, 0.58, -0.6, 0.0]]   ## [r0, r1, w0, w1]

## table + chairs (centerpiece.gd: table 2.06 x 1.5, its ten chairs reach about 2.75 x 2.2)
const TABLE_RX := 2.8
const TABLE_RZ := 2.25


func build(b) -> void:
	K.begin(b)
	# the floor slab: top face at y = 0, from behind the entry camera to beyond the arch
	b.solid_box(Vector3(-5.0, -0.5, -40.0), Vector3(70.0, 1.0, 110.0))
	# near limit, arch wall, east piers, west side
	_wall(b, -30.0, 30.0, D_NEAR - 1.0, D_NEAR)
	_wall(b, -30.0, 30.0, D_FAR, D_FAR + 1.0)
	_wall(b, X_EAST, X_EAST + 4.0, 0.0, 70.0)
	_wall(b, X_WEST - 4.0, X_WEST, 0.0, 70.0)
	_stairs(b)
	_slots(b)
	_dais(b)


## an axis-aligned blocking wall over x0..x1, depth d0..d1
func _wall(b, x0: float, x1: float, d0: float, d1: float) -> void:
	b.solid_box(Vector3((x0 + x1) * 0.5, WALL_H * 0.5, -(d0 + d1) * 0.5), Vector3(x1 - x0, WALL_H, d1 - d0))


## a static body whose shape is the convex hull of a lower and an upper outline (a drum, or a
## cone when the upper outline is smaller)
func _convex(b, lo: PackedVector3Array, hi: PackedVector3Array) -> void:
	var pts := PackedVector3Array()
	pts.append_array(lo)
	pts.append_array(hi)
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = sh
	var body := StaticBody3D.new()
	body.add_child(cs)
	b.root.add_child(body)


func _oval(cx: float, cd: float, rx: float, rz: float, y: float, n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		var a: float = TAU * float(i) / n
		out.append(Vector3(cx + cos(a) * rx, y, -cd + sin(a) * rz))
	return out


## the dais: a cone from the foot of the lowest step to the edge of the platform (the walker
## glides up the 0.15 m steps), then the table and its chairs as one oval block
func _dais(b) -> void:
	var r0: float = K.DAIS_R[0]
	var r1: float = K.DAIS_R[K.DAIS_R.size() - 1]      # the platform
	_convex(b, _oval(0.0, K.D_DAIS, r0, r0, 0.0, 40), _oval(0.0, K.D_DAIS, r1, r1, K.DAIS_TOP, 40))
	_convex(b, _oval(0.0, K.D_DAIS, TABLE_RX, TABLE_RZ, K.DAIS_TOP - 0.1, 28), _oval(0.0, K.D_DAIS, TABLE_RX, TABLE_RZ, K.DAIS_TOP + 1.8, 28))


## the slot machines: one block turned with the row, and the gambler in front of them
func _slots(b) -> void:
	var fr: Array = Slots.frames()
	var m: Dictionary = fr[0]
	var w: Vector3 = m.w
	var n: Vector3 = m.n
	var row: float = Slots.STEP * (fr.size() - 1)
	var center: Vector3 = Slots.lp(m, -row * 0.5, 1.25, (Slots.D - 0.12) * 0.5)
	b.solid_box(center, Vector3(row + Slots.W + 0.06, 2.5, Slots.D + 0.16), Basis(w, Vector3.UP, n))
	var spot: Array = People.gambler_spot()
	b.solid_box((spot[0] as Vector3) + Vector3(0.0, 0.9, 0.0), Vector3(0.5, 1.8, 0.5), Basis(w, Vector3.UP, n))


## stair frame -> world
static func _sp(r: float, w: float, y: float = 0.0) -> Vector3:
	return Vector3(ST_F0X - ST_TD * r - ST_TX * w, y, -(ST_F0D + ST_TX * r - ST_TD * w))


## a blocking box given in the stair frame
func _sbox(b, r0: float, r1: float, w0: float, w1: float, h: float = WALL_H) -> void:
	var r_dir := Vector3(-ST_TD, 0.0, -ST_TX)
	var w_dir := Vector3(-ST_TX, 0.0, ST_TD)
	b.solid_box(_sp((r0 + r1) * 0.5, (w0 + w1) * 0.5, h * 0.5), Vector3(r1 - r0, h, w1 - w0), Basis(r_dir, Vector3.UP, -w_dir))


## The staircase is a solid block (the rail camera turns away from it, so it is not climbed):
## the flight between its balustrades, the flared lowest steps, the two lantern plinths, and
## the door wall behind it, which runs on as the hall's west wall.
func _stairs(b) -> void:
	_sbox(b, -0.03, ST_R_WALL, -ST_BAL, ST_W_NEAR)
	var lo := PackedVector3Array([_sp(-0.03, ST_W_NEAR, 0.0), _sp(-0.03, ST_W_FOOT + 0.25, 0.0), _sp(ST_R_FLARE, ST_W_NEAR, 0.0)])
	var hi := PackedVector3Array()
	for q in lo:
		hi.append(q + Vector3(0.0, WALL_H, 0.0))
	_convex(b, lo, hi)
	for q in ST_PLINTHS:
		_sbox(b, q[0] - 0.02, q[1] + 0.02, q[2] - 0.02, q[3] + 0.02)
	_sbox(b, ST_R_WALL, ST_R_WALL + 1.0, -14.0, 36.0)
