extends RefCounted
## LIGHT: all light is painted, as hard-edged flat shapes (Hopper's light), never real lamps.
##   * the pendant's pool on the floor: an oval in two posterized steps (outer + core), with
##     the table's shadow cut out of it under the table
##   * a faint cone of light in the air from the lamp's lens down to the pool
##   * the sconce's two fans on the wall (up to the cornice, down to the dado): crisp wedges
##   * the city's cold light through the window: the four panes laid on the floor as pale
##     slanted parallelograms (the mullions cut them), reaching toward the room
## Overlays (alpha) sit a hair in front of the surface they paint.

const B = preload("res://scripts/builder.gd")
const K = preload("res://interior/regions/kit.gd")
const Furn = preload("res://interior/regions/furniture.gd")

const WARM := Color("#c08a5a")
const COLD := Color("#8fb0b6")


func build(b) -> void:
	_pool(b)
	_fans(b)
	_window_light(b)


func _pool(b) -> void:
	var y := K.FLOOR + 0.003
	var c := Vector3(K.TABLE.x, y, K.TABLE.z)
	# a soft pool, brightest under the lamp, fading to nothing at its rim (the city's walkway pool)
	_soft_disc(b, c, K.POOL_R, 0.36, 0.0)
	_soft_disc(b, c + Vector3(0, 0.001, 0), K.POOL_R * 0.55, 0.14, 0.0)
	# the table top's shadow: the rim projected from the lens onto the floor
	var k: float = (K.LAMP.y - K.FLOOR) / (K.LAMP.y - Furn.TOP_Y)
	K.light_shape(b, K.ellipse_y(c + Vector3(0, 0.002, 0), Furn.TOP_R * k, Furn.TOP_R * k, 48), Color("#0e0b09"), 0.4)


func _soft_disc(b, c: Vector3, r: float, a_in: float, a_out: float) -> void:
	var n := 48
	for i in n:
		var a0: float = TAU * i / n
		var a1: float = TAU * (i + 1) / n
		var p0 := c + Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := c + Vector3(cos(a1) * r, 0, sin(a1) * r)
		var m0 := c + Vector3(cos(a0) * r * 0.6, 0, sin(a0) * r * 0.6)
		var m1 := c + Vector3(cos(a1) * r * 0.6, 0, sin(a1) * r * 0.6)
		b.overlay_poly(PackedVector3Array([c, m0, m1]), [Color(WARM, a_in), Color(WARM, a_in * 0.8), Color(WARM, a_in * 0.8)], 1.0, 0.0)
		b.overlay_poly(PackedVector3Array([m0, p0, p1, m1]), [Color(WARM, a_in * 0.8), Color(WARM, a_out), Color(WARM, a_out), Color(WARM, a_in * 0.8)], 1.0, 0.0)


func _cone(b) -> void:
	var L: Vector3 = K.LAMP
	var d: float = -L.z - 0.4
	var e := Color(WARM, 0.0)
	var top := Color(WARM, 0.10)
	var bot := Color(WARM, 0.03)
	var r0 := 0.25
	var r1 := K.POOL_R
	# split in two halves so the cone is brightest on its axis and fades to its edges
	b.glow_poly(PackedVector3Array([B.Wd(L.x - r0, L.y, d), B.Wd(L.x, L.y, d), B.Wd(L.x, K.FLOOR, d), B.Wd(L.x - r1, K.FLOOR, d)]), [e, top, bot, e], 0.8, 0.0)
	b.glow_poly(PackedVector3Array([B.Wd(L.x, L.y, d), B.Wd(L.x + r0, L.y, d), B.Wd(L.x + r1, K.FLOOR, d), B.Wd(L.x, K.FLOOR, d)]), [top, e, e, bot], 0.8, 0.0)


func _fans(b) -> void:
	var u := K.SCONCE_U
	var v := K.SCONCE_V
	var d := K.D_BACK - 0.008
	var top_v: float = B.V0 + (B.CAM.y - K.CEIL) * B.F / K.D_BACK
	var floor_v: float = K.floor_v(K.D_BACK)
	# soft wash on the wall around the sconce (the light spills, it does not stop)
	var c: Vector3 = B.P(u, v, d + 0.002)
	_soft_wall(b, c, 2.1, 1.5, 0.16, d + 0.002)
	# up: crisp-sided deco fan to the ceiling line, then on across the ceiling toward us
	_fan(b, [Vector2(u - 22, v - 13), Vector2(u + 22, v - 13), Vector2(u + 84, top_v), Vector2(u - 84, top_v)], d, 0.3, 0.14)
	_fan(b, [Vector2(u - 14, v - 13), Vector2(u + 14, v - 13), Vector2(u + 44, top_v), Vector2(u - 44, top_v)], d - 0.001, 0.14, 0.06)
	# the fan carries over the cornice's face, then spreads as a soft splash on the ceiling
	var dc := K.D_BACK - 0.1 - 0.004
	var vc0: float = B.V0 + (B.CAM.y - (K.CEIL - 0.16)) * B.F / dc
	var vc1: float = B.V0 + (B.CAM.y - K.CEIL) * B.F / dc
	_fan(b, [Vector2(u - 84, vc0), Vector2(u + 84, vc0), Vector2(u + 92, vc1), Vector2(u - 92, vc1)], dc, 0.16, 0.12)
	var cc := Vector3(K.xu(u, K.D_BACK), K.CEIL - 0.003, -(K.D_BACK - 0.3))
	var m := 32
	for i in m:
		var a0: float = TAU * i / m
		var a1: float = TAU * (i + 1) / m
		var p0 := cc + Vector3(cos(a0) * 1.1, 0, sin(a0) * 0.6)
		var p1 := cc + Vector3(cos(a1) * 1.1, 0, sin(a1) * 0.6)
		b.overlay_poly(PackedVector3Array([cc, p0, p1]), [Color(WARM, 0.12), Color(WARM, 0.0), Color(WARM, 0.0)], 1.0, 0.0)
	# down: a narrower fan down the wall and the wainscot to the floor, fading
	_fan(b, [Vector2(u - 6, v + 16), Vector2(u + 6, v + 16), Vector2(u + 62, floor_v), Vector2(u - 62, floor_v)], d, 0.24, 0.05)
	# a soft warm spill on the floor at the wall's foot
	var fc := Vector3(K.xu(u, K.D_BACK), K.FLOOR + 0.003, -(K.D_BACK - 0.05))
	var n := 24
	for i in n:
		var a0: float = PI * i / n
		var a1: float = PI * (i + 1) / n
		var p0 := fc + Vector3(cos(a0) * 1.0, 0, sin(a0) * 0.8)
		var p1 := fc + Vector3(cos(a1) * 1.0, 0, sin(a1) * 0.8)
		b.overlay_poly(PackedVector3Array([fc, p0, p1]), [Color(WARM, 0.14), Color(WARM, 0.0), Color(WARM, 0.0)], 1.0, 0.0)


## soft elliptical wash on the frontal wall plane at depth d (radii in meters)
func _soft_wall(b, c: Vector3, rx: float, ry: float, a: float, d: float) -> void:
	var n := 40
	for i in n:
		var a0: float = TAU * i / n
		var a1: float = TAU * (i + 1) / n
		var p0 := B.Wd(c.x + cos(a0) * rx, c.y + sin(a0) * ry, d)
		var p1 := B.Wd(c.x + cos(a1) * rx, c.y + sin(a1) * ry, d)
		b.overlay_poly(PackedVector3Array([B.Wd(c.x, c.y, d), p0, p1]), [Color(WARM, a), Color(WARM, 0.0), Color(WARM, 0.0)], 1.0, 0.0)


func _fan(b, px: Array, d: float, a0: float, a1: float) -> void:
	b.overlay_poly(B.pts_px(px, d), [Color(WARM, a0), Color(WARM, a0), Color(WARM, a1), Color(WARM, a1)], 1.0, 0.0)


## The window panes projected onto the floor along the city light's direction (from high
## outside, right, falling toward the camera): world ray dir (-0.36, -1, 0.72) per meter drop.
func _window_light(b) -> void:
	var dirx := -0.55
	var dirz := 0.72
	var x0: float = K.xu(K.WIN_U[0], K.D_BACK) + 0.055
	var x1: float = K.xu(K.WIN_U[1], K.D_BACK) - 0.055
	var xm: float = (x0 + x1) * 0.5
	var y_sill: float = K.yv(K.WIN_V[1], K.D_BACK) + 0.055
	var y_top: float = K.yv(K.WIN_V[0], K.D_BACK)
	var ym: float = (y_sill + y_top) * 0.5
	var y_shade: float = K.yv(326.0, K.D_BACK)
	var z := -(K.D_BACK + 0.1)
	var panes := [[x0, xm - 0.022, y_sill, ym - 0.035], [xm + 0.022, x1, y_sill, ym - 0.035],
		[x0, xm - 0.022, ym + 0.035, y_shade], [xm + 0.022, x1, ym + 0.035, y_shade]]
	for p in panes:
		var pts := PackedVector3Array()
		for corner in [[p[0], p[2]], [p[1], p[2]], [p[1], p[3]], [p[0], p[3]]]:
			var drop: float = float(corner[1]) - K.FLOOR
			pts.append(Vector3(float(corner[0]) + dirx * drop, K.FLOOR + 0.004, z + dirz * drop))
		# clip at the wall: points behind the wall face are pulled onto it
		for i in pts.size():
			if -pts[i].z > K.D_BACK - 0.01:
				pts[i].z = -(K.D_BACK - 0.01)
		K.light_shape(b, pts, COLD, 0.07)
