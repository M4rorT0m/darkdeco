extends RefCounted
## FITTINGS: the few big simple things on the platforms (plan.gd numbers):
##   * LANTERNS on plinths (as the casino's): a dark plinth, a slim post, a tall glowing box
##     with a dark cap, a tight halo; their light falls on their own post and plinth and on
##     whatever stands near (kit.gd sources, vertical faces only: no round pools on the floor);
##   * BENCHES along the platforms: one dark stone seat on two end blocks, with a back;
##   * the TICKET BOOTH on the south platform: a dark block with a stepped deco top, a warm
##     window band on its east and north faces (the hall's second, smaller light), its light
##     falling on the platform in front (a soft painted wash);
##   * the platform-end RAILINGS inside the tunnel mouths, where a platform stops over the
##     tunnel's deck: from the portal frame's leg to the platform's edge (the only open edge
##     there; the track edge itself has no railing).
## Colliders: nav-like boxes here, so the visible things and their blockers stay together.

const K = preload("res://station_hall/regions/kit.gd")
const Plan = preload("res://station_hall/plan.gd")
const Letters = preload("res://press/letters.gd")

const RAIL_COL := Color("#141b1f")
const BENCH_L := 4.2
const SEAT_Y := 0.46


func build(b) -> void:
	K.begin(b)
	for l in Plan.LANTERNS:
		_lantern(b, l)
	for bp in Plan.BENCHES:
		_bench(b, bp)
	_kiosk(b)
	_end_rails(b)


func _box(b, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float) -> void:
	b.solid_box(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, -(d0 + d1) * 0.5), Vector3(x1 - x0, y1 - y0, d1 - d0))


func _lantern(b, l: Vector2) -> void:
	var sh := K.paint_f(K.PIER, K.SLATE_X)
	var cap := K.paint_f(K.SLATE, K.SLATE)
	var x := l.x
	var d := l.y
	K.sbox(b, x - 0.55, x + 0.55, 0.0, 1.1, d - 0.55, d + 0.55, sh, 1.0, "nsewu")
	K.sbox(b, x - 0.42, x + 0.42, 1.1, 1.3, d - 0.42, d + 0.42, sh, 1.0, "nsewu")
	K.sbox(b, x - 0.1, x + 0.1, 1.3, 3.0, d - 0.1, d + 0.1, sh, 1.0, "nsew")
	K.sbox(b, x - 0.34, x + 0.34, 2.95, 3.05, d - 0.34, d + 0.34, cap, 1.0)
	K.sbox(b, x - 0.38, x + 0.38, 4.15, 4.3, d - 0.38, d + 0.38, cap, 1.0)
	K.sbox(b, x - 0.16, x + 0.16, 4.3, 4.6, d - 0.16, d + 0.16, cap, 1.0, "nsewu")
	# the glowing panes: four faces, brightest low, with two thin bars
	var h := 0.3
	var y0 := 3.05
	var y1 := 4.15
	var faces := [
		[Vector3(x + h, 0, -(d - h)), Vector3(x + h, 0, -(d + h)), Vector3(1, 0, 0)],
		[Vector3(x - h, 0, -(d + h)), Vector3(x - h, 0, -(d - h)), Vector3(-1, 0, 0)],
		[Vector3(x - h, 0, -(d - h)), Vector3(x + h, 0, -(d - h)), Vector3(0, 0, 1)],
		[Vector3(x + h, 0, -(d + h)), Vector3(x - h, 0, -(d + h)), Vector3(0, 0, -1)],
	]
	for f in faces:
		var a: Vector3 = f[0]
		var c: Vector3 = f[1]
		var n: Vector3 = f[2]
		b.view_origin = (a + c) * 0.5 + n * 100.0 + Vector3(0, 3.6, 0)
		b.window(a + Vector3(0, y0, 0), c + Vector3(0, y0, 0), c + Vector3(0, y1, 0), a + Vector3(0, y1, 0),
			{"color": K.AMBER, "cols": 2, "rows": 1, "bar": 0.03, "intensity": 0.95, "bottom_boost": 0.4,
			"top_dim": 0.3, "mullion": 0.1, "fog": 0.0})
	K.begin(b)
	K.halo(b, Vector3(x, 3.6, -d), 1.6, K.AMBER, 0.4)
	_box(b, x - 0.6, x + 0.6, 0.0, 3.0, d - 0.6, d + 0.6)


## a bench along x at (x, d): faces north on the south platform, south on the north one
func _bench(b, p: Vector2) -> void:
	var sh := K.paint_f(K.SLATE, K.SLATE_X)
	var top := K.paint_f(Color("#1f2b33"), Color("#1f2b33"))
	var x0 := p.x - BENCH_L * 0.5
	var x1 := p.x + BENCH_L * 0.5
	var back: float = -1.0 if p.y < 0.0 else 1.0     # the back's side (d)
	var d := p.y
	K.sbox(b, x0, x0 + 0.35, 0.0, SEAT_Y, d - 0.3, d + 0.3, sh, 1.0, "nsewu")
	K.sbox(b, x1 - 0.35, x1, 0.0, SEAT_Y, d - 0.3, d + 0.3, sh, 1.0, "nsewu")
	K.sbox(b, x0, x1, SEAT_Y, SEAT_Y + 0.1, d - 0.32, d + 0.32, top, 1.0)
	var bd := d + back * 0.3
	K.sbox(b, x0, x1, SEAT_Y + 0.1, SEAT_Y + 0.6, minf(bd, bd + back * 0.1), maxf(bd, bd + back * 0.1), top, 1.0)
	_box(b, x0, x1, 0.0, 1.0, d - 0.4, d + 0.4)


## the ticket booth: a dark block, a stepped top, a warm window band (east and north faces)
func _kiosk(b) -> void:
	var k: Vector3 = Plan.KIOSK
	var s: Vector3 = Plan.KIOSK_SIZE
	var x0 := k.x - s.x * 0.5
	var x1 := k.x + s.x * 0.5
	var d0 := k.z - s.z * 0.5
	var d1 := k.z + s.z * 0.5
	var sh := K.paint_f(K.SLATE, K.SLATE_X)
	var pier := K.paint_f(K.PIER, K.SLATE_X)
	K.sbox(b, x0, x1, 0.0, s.y, d0, d1, sh, 1.2, "nsewu")
	K.sbox(b, x0 - 0.15, x1 + 0.15, s.y, s.y + 0.4, d0 - 0.15, d1 + 0.15, pier, 1.2)
	K.sbox(b, x0 + 0.8, x1 - 0.8, s.y + 0.4, s.y + 0.9, d0 + 0.5, d1 - 0.5, pier, 1.2)
	K.sbox(b, x0 + 1.8, x1 - 1.8, s.y + 0.9, s.y + 1.3, d0 + 1.0, d1 - 1.0, pier, 1.2)
	# a low counter shelf under the windows
	K.sbox(b, x0 - 0.25, x1 + 0.25, 0.95, 1.05, d1, d1 + 0.3, pier, 1.0)
	K.sbox(b, x1, x1 + 0.3, 0.95, 1.05, d0 - 0.25, d1 + 0.25, pier, 1.0)
	var wy0 := 1.1
	var wy1 := 2.5
	var st := {"color": K.LIT, "cols": 3, "rows": 1, "bar": 0.012, "intensity": 0.95, "bottom_boost": 0.45, "top_dim": 0.35, "mullion": 0.12, "fog": 0.0}
	# north face (faces the tracks): three panes
	var zn := -(d1 + 0.02)
	b.view_origin = Vector3(k.x, 2.0, zn - 100.0)
	b.window(Vector3(x0 + 0.5, wy0, zn), Vector3(x1 - 0.5, wy0, zn), Vector3(x1 - 0.5, wy1, zn), Vector3(x0 + 0.5, wy1, zn), st)
	# east face: one pane
	var xe := x1 + 0.02
	b.view_origin = Vector3(xe + 100.0, 2.0, -k.z)
	var st2 := st.duplicate()
	st2["cols"] = 1
	b.window(Vector3(xe, wy0, -(d0 + 0.6)), Vector3(xe, wy0, -(d1 - 0.6)), Vector3(xe, wy1, -(d1 - 0.6)), Vector3(xe, wy1, -(d0 + 0.6)), st2)
	K.begin(b)
	# TICKETS over the north window, small
	var lh := 0.32
	var zl := -(d1 + 0.03)
	b.view_origin = Vector3(k.x, 3.0, zl - 100.0)
	Letters.emit(b, "TICKETS", Vector3(k.x, 2.85, zl), Vector3(0, 0, -1), lh, K.LIT_HOT, {"track": 0.3})
	K.begin(b)
	# the light on the platform in front of the windows (soft, rectangular, fading out)
	var y := 0.012
	K.spill(b, [K.W(x0 + 0.3, y, d1 + 0.05), K.W(x1 - 0.3, y, d1 + 0.05), K.W(x1 + 1.5, y, d1 + 4.5), K.W(x0 - 1.5, y, d1 + 4.5)], K.AMBER, [0.22, 0.22, 0.0, 0.0])
	K.spill(b, [K.W(x1 + 0.05, y, d0 + 0.4), K.W(x1 + 0.05, y, d1 - 0.4), K.W(x1 + 3.5, y, d1 + 1.0), K.W(x1 + 3.5, y, d0 - 1.0)], K.AMBER, [0.18, 0.18, 0.0, 0.0])
	K.halo(b, Vector3(k.x, 1.9, -(d1 + 0.6)), 2.4, K.AMBER, 0.16)
	_box(b, x0 - 0.3, x1 + 0.35, 0.0, 3.0, d0 - 0.2, d1 + 0.35)


## the railings across the platform ends inside the tunnel mouths
func _end_rails(b) -> void:
	var opts := {"height": 1.1, "spacing": 1.3, "post_w": 0.07, "rail_w": 0.08, "rail_h": 0.06}
	for sx in [-1.0, 1.0]:
		var x: float = sx * (Plan.HALL_HX - 0.15)
		for e in [[-Plan.TUN_HW, Plan.PLAT_S[1]], [Plan.PLAT_N[0], Plan.TUN_HW]]:
			b.railing(PackedVector3Array([K.W(x, 0.0, e[0]), K.W(x, 0.0, e[1])]), K.S(RAIL_COL), opts)
