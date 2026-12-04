extends RefCounted
## THE PLAZA, part "square": the public square at L2 (Plan.plaza_y(), the level of STATION WEST)
## on the podium's top: paving, parapets on its open edges, a low basin of water, street lamps,
## benches, a kiosk and a clock post. Everyday things at a public square's size; nothing opulent.
## Plan: plaza/plan.gd. The podium's top lid stays DEEP; the paving is a dark floor quad a hair
## above it, all light on it an additive spill grid.
## LIGHT (painted): each street lamp lights a soft patch of floor round its foot and its own head's
## neighbourhood; the basin's water glows faintly; the kiosk's window lights the floor before it.
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://plaza/plan.gd")
const Solid = preload("res://plaza/solid.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")
const Kit = preload("res://openworld/gen/kit.gd")

const LIGHT_FOG := 0.45
const WATER_MID := Color("#3a3129")
const WATER_EDGE := Color("#161a1c")
const LAMP_GLASS := Color("#f3b96f")
const WINDOW := Color("#d39858")
const DIAL := Color("#c99a62")
const FIELD := 14.5            ## paving field size (m): the joints run on this grid from the centre

var b
var Y := 80.0
var floor_srcs: Array = []
var near_srcs: Array = []      ## lamp heads lighting their own posts and nearby stone


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	b.light = 0.0
	Y = Plan.plaza_y()
	_sources()
	_paving()
	for r in Plan.plaza_parapets():
		_parapet(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	_basin()
	for l in Plan.LAMPS:
		_lamp(float(l[0]), float(l[1]))
	for bn in Plan.BENCHES:
		_bench(float(bn[0]), float(bn[1]), String(bn[2]))
	_kiosk()
	_clock()
	var h: float = Plan.HALF
	Paint.spill(b, Vector3(-h, Y, h), Vector3(2.0 * h, 0, 0), Vector3(0, 0, -2.0 * h), 116, 116, Vector3.UP,
		floor_srcs, 0.045, LIGHT_FOG, 1.0)


func _sources() -> void:
	floor_srcs = []
	near_srcs = []
	for l in Plan.LAMPS:
		var x: float = l[0]
		var d: float = l[1]
		floor_srcs.append(Paint.point(Vector3(x, Y + 3.0, -d), 9.0, 0.42, Light.WARM, 0.6))
		near_srcs.append(Paint.point(Vector3(x, Y + Plan.LAMP_H - 0.8, -d), 3.0, 0.8, Light.WARM, 0.5))
	var bs: Array = Plan.BASIN
	var cd := (float(bs[2]) + float(bs[3])) * 0.5
	floor_srcs.append(Paint.segment(Vector3(float(bs[0]) + 2.0, Y + 0.8, -cd), Vector3(float(bs[1]) - 2.0, Y + 0.8, -cd), 8.0, 0.18, Light.WARM, 0.6))
	var k: Array = Plan.KIOSK
	var ks: Array = Plan.KIOSK_SIZE
	floor_srcs.append(Paint.point(Vector3(float(k[0]) + float(ks[0]) * 0.5 + 0.5, Y + 1.7, -float(k[1])), 7.0, 0.45, Light.WARM, 0.6))


func stone_sh(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(Plan.stone_col(Plan.wall_base(n), p, n), 1.0, near_srcs, p, n)


func pier_sh(p: Vector3, n: Vector3) -> Color:
	return Paint.shade(Plan.stone_col(Plan.PIER, p, n), 1.0, near_srcs, p, n)


func cap_sh(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.42)


# =====================================================================================
# paving and parapets
# =====================================================================================

func _paving() -> void:
	var h: float = Plan.HALF
	var y := Y + 0.01
	b.quad(Vector3(-h, y, h), Vector3(h, y, h), Vector3(h, y, -h), Vector3(-h, y, -h), Plan.FLOOR, Kit.N_UP)
	var yj := Y + 0.02
	var jw := 0.08
	var n := int(floor(h / FIELD))
	for i in range(-n, n + 1):
		var c := float(i) * FIELD
		b.quad(Vector3(c - jw, yj, h), Vector3(c + jw, yj, h), Vector3(c + jw, yj, -h), Vector3(c - jw, yj, -h), Plan.JOINT, Kit.N_UP)
		b.quad(Vector3(-h, yj, -(c - jw)), Vector3(h, yj, -(c - jw)), Vector3(h, yj, -(c + jw)), Vector3(-h, yj, -(c + jw)), Plan.JOINT, Kit.N_UP)


func _parapet(x0: float, x1: float, d0: float, d1: float) -> void:
	var y1: float = Y + Plan.PARAPET_H
	var ct: float = Plan.CAP_T
	var co: float = Plan.CAP_O
	Solid.box(b, x0, x1, Y, y1 - ct, d0, d1, Callable(self, "stone_sh"), false, false, 0.0, 6.0)
	Solid.box(b, x0 - co, x1 + co, y1 - ct, y1, d0 - co, d1 + co, Callable(self, "cap_sh"), true, true, 0.0, 6.0)


# =====================================================================================
# the basin
# =====================================================================================

func water_sh(p: Vector3, _n: Vector3) -> Color:
	var bs: Array = Plan.BASIN
	var cx := (float(bs[0]) + float(bs[1])) * 0.5
	var cd := (float(bs[2]) + float(bs[3])) * 0.5
	var t := clampf(Vector2((p.x - cx) / ((float(bs[1]) - float(bs[0])) * 0.5), (-p.z - cd) / ((float(bs[3]) - float(bs[2])) * 0.5)).length(), 0.0, 1.0)
	return WATER_MID.lerp(WATER_EDGE, t * t)


func _basin() -> void:
	var bs: Array = Plan.BASIN
	var x0: float = bs[0]
	var x1: float = bs[1]
	var d0: float = bs[2]
	var d1: float = bs[3]
	var kt: float = Plan.KERB[0]
	var kh: float = Plan.KERB[1]
	var ksh := Callable(self, "cap_sh")
	Solid.box(b, x0, x1, Y, Y + kh, d0, d0 + kt, ksh, true, false, 0.0, 3.0)
	Solid.box(b, x0, x1, Y, Y + kh, d1 - kt, d1, ksh, true, false, 0.0, 3.0)
	Solid.box(b, x0, x0 + kt, Y, Y + kh, d0 + kt, d1 - kt, ksh, true, false, 0.0, 3.0, "ew")
	Solid.box(b, x1 - kt, x1, Y, Y + kh, d0 + kt, d1 - kt, ksh, true, false, 0.0, 3.0, "ew")
	b.fog = LIGHT_FOG
	var wy: float = Y + Plan.WATER_Y
	var xs: Array = Solid._splits(x0 + kt, x1 - kt, 2.0)
	var ds: Array = Solid._splits(d0 + kt, d1 - kt, 2.0)
	var sh := Callable(self, "water_sh")
	for i in xs.size() - 1:
		for k in ds.size() - 1:
			b.quad(Vector3(xs[i], wy, -float(ds[k])), Vector3(xs[i + 1], wy, -float(ds[k])),
				Vector3(xs[i + 1], wy, -float(ds[k + 1])), Vector3(xs[i], wy, -float(ds[k + 1])), sh, Kit.N_UP)
	b.fog = 1.0
	# a low stone drum in the middle with a short spout
	var cx := (x0 + x1) * 0.5
	var cd := (d0 + d1) * 0.5
	Solid.drum(b, cx, cd, 0.0, 1.1, Y, Y + 0.7, Callable(self, "pier_sh"), null, true, false, 20)
	Solid.drum(b, cx, cd, 0.0, 0.35, Y + 0.7, Y + 1.5, Callable(self, "pier_sh"), null, true, false, 12)


# =====================================================================================
# furniture
# =====================================================================================

## A street lamp: a stepped plinth, a slim post, a lit lantern head under a dark cap.
func _lamp(x: float, d: float) -> void:
	var h: float = Plan.LAMP_H
	var psh := Callable(self, "pier_sh")
	Solid.box(b, x - 0.5, x + 0.5, Y, Y + 0.7, d - 0.5, d + 0.5, psh, true, false)
	Solid.box(b, x - 0.14, x + 0.14, Y + 0.7, Y + h - 1.4, d - 0.14, d + 0.14, psh, false, false)
	Solid.box(b, x - 0.26, x + 0.26, Y + h - 1.4, Y + h - 1.28, d - 0.26, d + 0.26, psh)
	b.fog = LIGHT_FOG
	var glass := func(_p: Vector3, _n: Vector3) -> Color: return LAMP_GLASS
	Solid.box(b, x - 0.24, x + 0.24, Y + h - 1.28, Y + h - 0.42, d - 0.24, d + 0.24, glass, false, false)
	b.fog = 1.0
	Solid.box(b, x - 0.38, x + 0.38, Y + h - 0.42, Y + h - 0.2, d - 0.38, d + 0.38, psh)
	Solid.box(b, x - 0.1, x + 0.1, Y + h - 0.2, Y + h, d - 0.1, d + 0.1, psh, true, false)
	b.glow(Vector3(x, Y + h - 0.85, -d), 1.6, Plan.LIT, 0.35, 2.0, LIGHT_FOG)


## A plain stone bench: a seat on two end blocks.
func _bench(x: float, d: float, along: String) -> void:
	var sh := Callable(self, "pier_sh")
	var hl: float = Plan.BENCH_HALF
	if along == "x":
		Solid.box(b, x - hl, x + hl, Y + 0.38, Y + 0.48, d - 0.3, d + 0.3, sh)
		for s in [-1.0, 1.0]:
			var xc: float = x + s * (hl - 0.25)
			Solid.box(b, xc - 0.18, xc + 0.18, Y, Y + 0.38, d - 0.26, d + 0.26, sh, false, false)
	else:
		Solid.box(b, x - 0.3, x + 0.3, Y + 0.38, Y + 0.48, d - hl, d + hl, sh)
		for s in [-1.0, 1.0]:
			var dc: float = d + s * (hl - 0.25)
			Solid.box(b, x - 0.26, x + 0.26, Y, Y + 0.38, dc - 0.18, dc + 0.18, sh, false, false)


## The kiosk: a dark box with a warm window toward the east, a counter, a roof and an awning.
func _kiosk() -> void:
	var k: Array = Plan.KIOSK
	var ks: Array = Plan.KIOSK_SIZE
	var x: float = k[0]
	var d: float = k[1]
	var hx: float = float(ks[0]) * 0.5
	var hd: float = float(ks[1]) * 0.5
	var h: float = ks[2]
	var sh := Callable(self, "pier_sh")
	Solid.box(b, x - hx, x + hx, Y, Y + h, d - hd, d + hd, sh, false, false, 0.0, 1.0)
	Solid.box(b, x - hx - 0.3, x + hx + 0.3, Y + h, Y + h + 0.24, d - hd - 0.3, d + hd + 0.3, Callable(self, "cap_sh"))
	b.fog = LIGHT_FOG
	var xf := x + hx + 0.03
	b.quad(Vector3(xf, Y + 1.05, -(d - hd + 0.6)), Vector3(xf, Y + 1.05, -(d + hd - 0.6)), Vector3(xf, Y + 2.4, -(d + hd - 0.6)),
		Vector3(xf, Y + 2.4, -(d - hd + 0.6)), WINDOW, Kit.N_EAST)
	b.fog = 1.0
	Solid.box(b, x + hx, x + hx + 0.45, Y + 0.95, Y + 1.05, d - hd + 0.4, d + hd - 0.4, sh)
	Solid.box(b, x + hx, x + hx + 1.4, Y + 2.65, Y + 2.78, d - hd - 0.1, d + hd + 0.1, Callable(self, "cap_sh"))


## The clock post: a square shaft with a four-faced clock head (faintly lit dials, two hands each).
func _clock() -> void:
	var c: Array = Plan.CLOCK
	var x: float = c[0]
	var d: float = c[1]
	var h: float = Plan.CLOCK_H
	var sh := Callable(self, "pier_sh")
	Solid.box(b, x - 0.7, x + 0.7, Y, Y + 0.6, d - 0.7, d + 0.7, sh, true, false)
	Solid.box(b, x - 0.28, x + 0.28, Y + 0.6, Y + h - 1.6, d - 0.28, d + 0.28, sh, false, false)
	Solid.box(b, x - 0.75, x + 0.75, Y + h - 1.6, Y + h, d - 0.75, d + 0.75, sh)
	Solid.box(b, x - 0.85, x + 0.85, Y + h, Y + h + 0.2, d - 0.85, d + 0.85, Callable(self, "cap_sh"))
	var yc := Y + h - 0.8
	b.fog = LIGHT_FOG
	for f in [[Kit.N_SOUTH, Vector3(1, 0, 0)], [Kit.N_NORTH, Vector3(-1, 0, 0)], [Kit.N_EAST, Vector3(0, 0, -1)], [Kit.N_WEST, Vector3(0, 0, 1)]]:
		var nrm: Vector3 = f[0]
		var u: Vector3 = f[1]
		var cc := Vector3(x, yc, -d) + nrm * 0.77
		var pts := PackedVector3Array()
		for i in 16:
			var a := TAU * float(i) / 16.0
			pts.append(cc + u * cos(a) * 0.6 + Vector3(0, sin(a) * 0.6, 0))
		b.poly(pts, DIAL, nrm)
		for hd in [[0.45, deg_to_rad(150.0)], [0.32, deg_to_rad(30.0)]]:
			var dirv: Vector3 = u * cos(float(hd[1])) + Vector3(0, sin(float(hd[1])), 0)
			var pv: Vector3 = (u * -sin(float(hd[1])) + Vector3(0, cos(float(hd[1])), 0)) * 0.03
			var p0: Vector3 = cc + nrm * 0.01
			var p1: Vector3 = p0 + dirv * float(hd[0])
			b.quad(p0 - pv, p1 - pv, p1 + pv, p0 + pv, Plan.DEEP, nrm)
	b.fog = 1.0
