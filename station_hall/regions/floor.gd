extends RefCounted
## FLOOR: the two platforms (top y = 0, the mirrored floor's plane), their edges toward the
## tracks, and the track trough with the rails, through the hall and both tunnels out onto the
## stubs.
##   * platform tops: dark stone with a calm large-scale pattern (broad slabs 6 m long, joints
##     as faint lines, a broad band along the edge), taking the hall's painted light;
##   * the platform edge toward the tracks has NO railing (it is a platform): a lighter painted
##     strip 0.45 m wide along it, and a collider (nav.gd);
##   * the trough: the deck 1.1 m below, near-black, the platform edge faces, and the rails as
##     thin light lines (two per track, gauge 1.5).
## Everything here lies at or below y 0.05: actors/reflection.gd keeps it out of the mirror.

const K = preload("res://station_hall/regions/kit.gd")
const Plan = preload("res://station_hall/plan.gd")

const SLAB := 6.0             ## slab length along x
const BAND := 2.4             ## the band along the platform edge (inside the white strip)
const STRIP := 0.45           ## the lighter edge strip
const STUB_X := 215.0         ## the deck and rails run out to here (station/plan.gd STUB_X)
const Y_LINE := 0.004


func build(b) -> void:
	K.begin(b)
	var hx := Plan.HALL_HX
	var top := K.paint(K.FLOOR, 1.0)
	# platform tops, cut in 3 m cells for the light
	for pl in [Plan.PLAT_S, Plan.PLAT_N]:
		K.sbox(b, -hx, hx, Plan.DECK_Y, 0.0, pl[0] - (1.0 if pl[0] < 0 else 0.0), pl[1] + (0.0 if pl[0] < 0 else 1.0), top, 3.0, "u")
	_edges(b)
	_pattern(b)
	_trough(b)


## the edge faces toward the trough and the platform ends inside the tunnel mouths, and the
## lighter strip along each track edge
func _edges(b) -> void:
	var hx := Plan.HALL_HX
	var face := K.paint(K.DARK, 0.8)
	var ds: float = Plan.PLAT_S[1]
	var dn: float = Plan.PLAT_N[0]
	K.face(b, Vector3(-hx, 0, -ds), Vector3(hx, 0, -ds), 3.0, face, Vector3(0, 0, -1), Plan.DECK_Y, 0.0)
	K.face(b, Vector3(-hx, 0, -dn), Vector3(hx, 0, -dn), 3.0, face, Vector3(0, 0, 1), Plan.DECK_Y, 0.0)
	# the ends (x -+36) between the tunnel wall and the edge: the platform stops at the mouth
	for sx in [-1.0, 1.0]:
		var x: float = sx * hx
		K.face(b, Vector3(x, 0, Plan.TUN_HW), Vector3(x, 0, -ds), 2.0, face, Vector3(sx, 0, 0), Plan.DECK_Y, 0.0)
		K.face(b, Vector3(x, 0, -dn), Vector3(x, 0, -Plan.TUN_HW), 2.0, face, Vector3(sx, 0, 0), Plan.DECK_Y, 0.0)
	# the strips
	var strip := func(p: Vector3, n: Vector3) -> Color:
		return K.stone(K.PLAT_EDGE, p, Vector3(0, 0, 1)).lerp(K.PLAT_EDGE, 0.5)
	for e in [[ds - STRIP, ds], [dn, dn + STRIP]]:
		var n_seg := 24
		for i in n_seg:
			var xa: float = lerpf(-hx, hx, float(i) / n_seg)
			var xb: float = lerpf(-hx, hx, float(i + 1) / n_seg)
			b.quad(K.W(xa, Y_LINE, e[0]), K.W(xb, Y_LINE, e[0]), K.W(xb, Y_LINE, e[1]), K.W(xa, Y_LINE, e[1]), strip, Vector3.UP)


## the large-scale pattern: slab joints across the platforms every SLAB m, a joint line along
## the inner side of the edge band, and the band itself a step lighter
func _pattern(b) -> void:
	var hx := Plan.HALL_HX
	var line := K.paint(K.FLOOR_LINE, 1.0)
	var band := K.paint(K.FLOOR.lerp(K.FLOOR_LINE, 0.55), 1.0)
	var y := Y_LINE * 0.5
	for pl in [[Plan.PLAT_S[0], Plan.PLAT_S[1] - STRIP, -1.0], [Plan.PLAT_N[0] + STRIP, Plan.PLAT_N[1], 1.0]]:
		var d0: float = pl[0]
		var d1: float = pl[1]
		var edge_d: float = d1 if pl[2] < 0 else d0
		var inner: float = edge_d - BAND if pl[2] < 0 else edge_d + BAND
		# the band
		var ba: float = minf(edge_d, inner)
		var bb: float = maxf(edge_d, inner)
		var nseg := 24
		for i in nseg:
			var xa: float = lerpf(-hx, hx, float(i) / nseg)
			var xb: float = lerpf(-hx, hx, float(i + 1) / nseg)
			b.quad(K.W(xa, y, ba), K.W(xb, y, ba), K.W(xb, y, bb), K.W(xa, y, bb), band, Vector3.UP)
		# a joint line along the band's inner side
		_line(b, Vector2(-hx, inner), Vector2(hx, inner), 0.08, line)
		# slab joints across
		var x := -hx + SLAB
		while x < hx - 0.1:
			var a := minf(d0, d1)
			var c := maxf(d0, d1)
			_line(b, Vector2(x, a), Vector2(x, c), 0.07, line)
			x += SLAB
		# long joints along x every 6 m on the deep south platform
		if pl[2] < 0:
			var d := inner - SLAB
			while d > d0 + 1.0:
				_line(b, Vector2(-hx, d), Vector2(hx, d), 0.07, line)
				d -= SLAB


## a thin joint line on the floor from a to c (plan x, d), width w
func _line(b, a: Vector2, c: Vector2, w: float, sh) -> void:
	var dirv := (c - a).normalized()
	var nrm := Vector2(-dirv.y, dirv.x) * w * 0.5
	var n := maxi(1, int(ceil(a.distance_to(c) / 3.0)))
	for i in n:
		var p0 := a.lerp(c, float(i) / n)
		var p1 := a.lerp(c, float(i + 1) / n)
		b.quad(K.W(p0.x - nrm.x, Y_LINE, p0.y - nrm.y), K.W(p1.x - nrm.x, Y_LINE, p1.y - nrm.y),
			K.W(p1.x + nrm.x, Y_LINE, p1.y + nrm.y), K.W(p0.x + nrm.x, Y_LINE, p0.y + nrm.y), sh, Vector3.UP)


## the deck (hall: between the platform edges; tunnels and stubs: the tunnel's width) and rails
func _trough(b) -> void:
	var deck := func(p: Vector3, n: Vector3) -> Color:
		var c: Color = K.TROUGH
		var t := clampf((absf(p.x) - Plan.HALL_HX) / (Plan.CORE_X - Plan.HALL_HX), 0.0, 1.0)
		c = c.lerp(Color("#2a363d"), pow(t, 6.0) * 0.6 + smoothstep(Plan.CORE_X, STUB_X, absf(p.x)) * 0.35)
		if absf(p.x) < Plan.HALL_HX + 1.0:
			c = K.stone(c, p, n)
			var k := K.k_at(p, n) * 0.8
			if k > 0.0005:
				c = K.Light.add(c, k)
		return c
	var yd := Plan.DECK_Y
	# in the hall
	K.sbox(b, -Plan.HALL_HX, Plan.HALL_HX, yd - 1.0, yd, Plan.PLAT_S[1], Plan.PLAT_N[0], deck, 3.0, "u")
	# the tunnels and the stubs
	for sx in [-1.0, 1.0]:
		var xa: float = sx * Plan.HALL_HX
		var xb: float = sx * STUB_X
		K.sbox(b, minf(xa, xb), maxf(xa, xb), yd - 1.0, yd, -Plan.TUN_HW, Plan.TUN_HW, deck, 6.0, "u")
	# the rails: thin light lines on low dark bars
	var rail := func(p: Vector3, n: Vector3) -> Color:
		var c: Color = K.RAIL_C if n.y > 0.5 else K.TROUGH.lerp(K.RAIL_C, 0.25)
		var t := clampf((absf(p.x) - Plan.HALL_HX) / 40.0, 0.0, 1.0)
		return c.lerp(K.TROUGH.lerp(K.RAIL_C, 0.4), t * 0.6)
	for td in Plan.TRACK_DS:
		for s in [-1.0, 1.0]:
			var d: float = float(td) + s * Plan.RAIL_GAUGE * 0.5
			K.sbox(b, -STUB_X, STUB_X, yd, Plan.RAIL_Y, d - 0.04, d + 0.04, rail, 12.0, "nsu")
