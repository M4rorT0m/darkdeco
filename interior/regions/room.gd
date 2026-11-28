extends RefCounted
## ROOM: the shell of the apartment. One frontal back wall (d 8) with two openings (a door to
## a dark adjoining room on the left, the window onto the city on the right), a dark wainscot
## with a dado rail, a cornice, the dark ceiling and the plank floor running toward the
## vanishing point. No side walls are visible through the doorway (the room is wider than the
## view), so the only receding planes are the floor and the ceiling, as in a Hopper interior.
## Hopper's wall color, pushed into the game's palette: a deep green-teal, warmer and lighter
## low down where the lamp reaches, darkest under the ceiling.

const B = preload("res://scripts/builder.gd")
const K = preload("res://interior/regions/kit.gd")

const X_L := -12.0
const X_R := 14.0


func build(b) -> void:
	_back_wall(b)
	_reveals(b)
	_trim(b)
	_next_room(b)
	_floor(b)
	_ceiling(b)


## wall color as seen (final): upper wall and wainscot, with the lamp's warm lift
static func wall_col(u: float, v: float) -> Color:
	var dado_v: float = B.V0 + (B.CAM.y - K.DADO_Y) * B.F / K.D_BACK
	# warm lift around the table lamp (u ~683) and low on the wall
	var k: float = exp(-pow((u - 830.0) / 450.0, 2.0) - pow((v - 600.0) / 260.0, 2.0))
	# darker toward the corners of the view (the light falls off)
	var edge: float = clampf((absf(u - 830.0) - 450.0) / 380.0, 0.0, 1.0)
	return _wall_base(u, v, dado_v, k).darkened(0.35 * edge)


static func _wall_base(_u: float, v: float, dado_v: float, k: float) -> Color:
	if v < dado_v:
		var c: Color = K.ramp(v, [[240.0, "#121c1f"], [330.0, "#17252a"], [450.0, "#1d2d30"], [546.0, "#223330"]])
		return c.lerp(Color("#3b3a2c"), 0.55 * k)
	var w: Color = K.ramp(v, [[546.0, "#141c1d"], [600.0, "#161e1e"], [665.0, "#131a1b"]])
	return w.lerp(Color("#2e2a21"), 0.6 * k)


func _wall_rect(b, x0: float, x1: float, y0: float, y1: float) -> void:
	if x1 <= x0 or y1 <= y0:
		return
	var shade: Callable = K.field(wall_col)
	var cuts: Array = [y0]
	if K.DADO_Y > y0 and K.DADO_Y < y1:
		cuts.append(K.DADO_Y)
	cuts.append(y1)
	for j in range(cuts.size() - 1):
		var ya: float = cuts[j]
		var yb: float = cuts[j + 1]
		var nx: int = maxi(1, ceili((x1 - x0) / 0.25))
		var ny: int = maxi(1, ceili((yb - ya) / 0.2))
		K.grid(b, x0, x1, ya, yb, K.D_BACK, nx, ny, shade)


func _back_wall(b) -> void:
	var d := K.D_BACK
	var dx0: float = K.xu(K.DOOR_U[0], d)
	var dx1: float = K.xu(K.DOOR_U[1], d)
	var dy: float = K.yv(K.DOOR_TOP_V, d)
	var wx0: float = K.xu(K.WIN_U[0], d)
	var wx1: float = K.xu(K.WIN_U[1], d)
	var wy1: float = K.yv(K.WIN_V[0], d)
	var wy0: float = K.yv(K.WIN_V[1], d)
	_wall_rect(b, X_L, dx0, K.FLOOR - 0.5, K.CEIL + 0.5)
	_wall_rect(b, dx0, dx1, dy, K.CEIL + 0.5)
	_wall_rect(b, dx1, wx0, K.FLOOR - 0.5, K.CEIL + 0.5)
	_wall_rect(b, wx0, wx1, K.FLOOR - 0.5, wy0)
	_wall_rect(b, wx0, wx1, wy1, K.CEIL + 0.5)
	_wall_rect(b, wx1, X_R, K.FLOOR - 0.5, K.CEIL + 0.5)


## the wall's thickness shows inside the openings: thin receding strips (built along the
## view rays, so they are only a few px wide)
func _reveals(b) -> void:
	var d0 := K.D_BACK
	var d1 := K.D_BACK + K.T_BACK
	# door: its left jamb (faces +X) and head (faces down)
	var dx0: float = K.xu(K.DOOR_U[0], d0)
	var dx1: float = K.xu(K.DOOR_U[1], d0)
	var dy: float = K.yv(K.DOOR_TOP_V, d0)
	b.quad(B.Wd(dx0, K.FLOOR - 0.2, d0), B.Wd(dx0, K.FLOOR - 0.2, d1), B.Wd(dx0, dy, d1), B.Wd(dx0, dy, d0), K.S("#1a2427"), Vector3(1, 0, 0))
	b.quad(B.Wd(dx0, dy, d0), B.Wd(dx1, dy, d0), B.Wd(dx1, dy, d1), B.Wd(dx0, dy, d1), K.S("#0e1517"), Vector3(0, -1, 0))
	# window: right jamb (faces -X, catches the city glow), head (faces down), sill top (up)
	var wx0: float = K.xu(K.WIN_U[0], d0)
	var wx1: float = K.xu(K.WIN_U[1], d0)
	var wy1: float = K.yv(K.WIN_V[0], d0)
	var wy0: float = K.yv(K.WIN_V[1], d0)
	b.quad(B.Wd(wx1, wy0, d0), B.Wd(wx1, wy0, d1), B.Wd(wx1, wy1, d1), B.Wd(wx1, wy1, d0),
		{"all": "#24343a", "vgrad": [wy0, wy1, Color("#2c3b3f"), Color("#1a262b"), 1.0], "fog": 0.0, "light": 0.0}, Vector3(-1, 0, 0))
	b.quad(B.Wd(wx0, wy1, d0), B.Wd(wx1, wy1, d0), B.Wd(wx1, wy1, d1), B.Wd(wx0, wy1, d1), K.S("#10181b"), Vector3(0, -1, 0))
	b.quad(B.Wd(wx0, wy0, d0), B.Wd(wx1, wy0, d0), B.Wd(wx1, wy0, d1), B.Wd(wx0, wy0, d1), K.S("#3e4c4c"), Vector3(0, 1, 0))


## baseboard, dado rail and cornice: proud bands with a thin lit top edge (the city's
## highlight lines on edges)
func _trim(b) -> void:
	var d := K.D_BACK
	b.box_d(X_L, X_R, K.FLOOR - 0.1, K.FLOOR + 0.13, d - 0.04, d,
		{"all": "#0e1416", "front": "#0e1416", "top": "#2b3433", "fog": 0.0, "light": 0.0})
	# dado rail (interrupted by the door opening)
	var dx0: float = K.xu(K.DOOR_U[0], d)
	var dx1: float = K.xu(K.DOOR_U[1], d)
	var rail := {"all": "#29312f", "front": "#29312f", "top": "#59605a", "bottom": "#0d1314", "fog": 0.0, "light": 0.0}
	b.box_d(X_L, dx0 - 0.06, K.DADO_Y - 0.035, K.DADO_Y + 0.03, d - 0.035, d, rail)
	b.box_d(dx1 + 0.06, X_R, K.DADO_Y - 0.035, K.DADO_Y + 0.03, d - 0.035, d, rail)
	# door casing: a flat dark frame with a light inner edge
	var dy: float = K.yv(K.DOOR_TOP_V, d)
	var cas := K.S("#0f1618")
	b.rect_d(dx0 - 0.08, dx0, K.FLOOR, dy + 0.08, d - 0.012, cas)
	b.rect_d(dx1, dx1 + 0.08, K.FLOOR, dy + 0.08, d - 0.012, cas)
	b.rect_d(dx0 - 0.08, dx1 + 0.08, dy, dy + 0.08, d - 0.012, cas)
	b.rect_d(dx1 + 0.065, dx1 + 0.08, K.FLOOR, dy + 0.08, d - 0.014, K.S("#2a3433"))
	# cornice under the ceiling: a stepped deco band (two flat steps) with a light lower edge
	b.box_d(X_L, X_R, K.CEIL - 0.16, K.CEIL + 0.2, d - 0.05, d, {"all": "#0d1417", "front": "#0d1417", "bottom": "#1d2a2e", "fog": 0.0, "light": 0.0})
	b.box_d(X_L, X_R, K.CEIL - 0.07, K.CEIL + 0.2, d - 0.1, d - 0.05, {"all": "#0a1013", "front": "#0a1013", "bottom": "#172226", "fog": 0.0, "light": 0.0})


## the door to the corridor: closed. A flat dark leaf set a little back in the opening, two
## tall recessed deco panels, a brass knob catching the lamp, and a thin line of warm light
## under it (someone, or something, out there). Walking into it leaves the room (scene.gd
## PORTALS).
func _next_room(b) -> void:
	var d: float = K.D_BACK + 0.06
	var x0: float = K.xu(K.DOOR_U[0], K.D_BACK)
	var x1: float = K.xu(K.DOOR_U[1], K.D_BACK)
	var top: float = K.yv(K.DOOR_TOP_V, K.D_BACK)
	# backstop behind the leaf (never seen)
	b.rect_d(x0 - 0.3, x1 + 0.3, K.FLOOR - 0.5, top + 0.3, K.D_BACK + 0.3, K.S("#070b0d"))
	# the leaf: lighter toward the lamp side (right), darker low down
	b.rect_d(x0, x1, K.FLOOR + 0.012, top, d,
		{"all": "#182226", "vgrad": [K.FLOOR, top, Color("#121a1d"), Color("#1b2629"), 1.0], "fog": 0.0, "light": 0.0})
	# two tall recessed panels: dark inset with a light lower/right edge
	var w: float = x1 - x0
	for f in [[0.14, 0.44], [0.56, 0.86]]:
		var pa: float = x0 + w * float(f[0])
		var pb: float = x0 + w * float(f[1])
		b.rect_d(pa, pb, K.FLOOR + 0.25, top - 0.22, d - 0.004, K.S("#11181b"))
		b.rect_d(pb - 0.012, pb, K.FLOOR + 0.25, top - 0.22, d - 0.005, K.S("#26302f"))
		b.rect_d(pa, pb, K.FLOOR + 0.25, K.FLOOR + 0.262, d - 0.005, K.S("#26302f"))
	# a deco chevron at the head of the leaf
	var xc: float = (x0 + x1) * 0.5
	b.poly(PackedVector3Array([B.Wd(xc - 0.18, top - 0.12, d - 0.004), B.Wd(xc, top - 0.05, d - 0.004), B.Wd(xc + 0.18, top - 0.12, d - 0.004),
		B.Wd(xc + 0.18, top - 0.1, d - 0.004), B.Wd(xc, top - 0.03, d - 0.004), B.Wd(xc - 0.18, top - 0.1, d - 0.004)]), K.S("#2a3433"), Vector3(0, 0, 1))
	# brass knob + its plate on the latch side (left; hinges on the right, by the casing)
	var kx: float = x0 + 0.09
	var ky: float = K.FLOOR + 0.98
	b.rect_d(kx - 0.022, kx + 0.022, ky - 0.09, ky + 0.07, d - 0.006, K.S("#3a3024"))
	var knob := PackedVector3Array()
	for i in 14:
		var t: float = TAU * i / 14.0
		knob.append(B.Wd(kx + cos(t) * 0.032, ky + sin(t) * 0.032, d - 0.008))
	b.poly(knob, K.S("#b08a55"), Vector3(0, 0, 1))
	b.rect_d(kx + 0.004, kx + 0.02, ky + 0.006, ky + 0.022, d - 0.009, K.S("#e8c98e"))
	# the light under the door: a thin warm line on the threshold, a faint spill on the floor
	b.rect_d(x0 + 0.04, x1 - 0.04, K.FLOOR, K.FLOOR + 0.012, d + 0.001, K.S("#d9a66a"))
	var y := K.FLOOR + 0.004
	b.overlay_poly(PackedVector3Array([B.Wd(x0 + 0.04, y, K.D_BACK), B.Wd(x1 - 0.04, y, K.D_BACK),
		B.Wd(x1 + 0.15, y, K.D_BACK - 0.55), B.Wd(x0 - 0.15, y, K.D_BACK - 0.55)]),
		[Color("#c08a5a", 0.3), Color("#c08a5a", 0.3), Color("#c08a5a", 0.0), Color("#c08a5a", 0.0)], 1.0, 0.0)


## the plank floor: dark warm wood, lighter toward the back wall (the lamp), board seams
## running to the vanishing point
func _floor(b) -> void:
	var y := K.FLOOR
	var col := func(_u: float, v: float) -> Color:
		return K.ramp(v, [[665.0, "#26211d"], [720.0, "#211c19"], [820.0, "#1b1715"], [941.0, "#141211"]])
	var shade: Callable = K.field(col)
	var ds := [0.8, 3.0, 3.6, 4.2, 4.8, 5.4, 6.0, 6.6, 7.2, K.D_BACK + 0.05]
	for j in range(ds.size() - 1):
		for i in 13:
			var xa: float = lerpf(-12.0, 14.0, float(i) / 13.0)
			var xb: float = lerpf(-12.0, 14.0, float(i + 1) / 13.0)
			b.quad(B.Wd(xa, y, ds[j]), B.Wd(xb, y, ds[j]), B.Wd(xb, y, ds[j + 1]), B.Wd(xa, y, ds[j + 1]), shade, Vector3.UP)
	# board seams (alpha lines, toward the VP), 0.17 m apart
	var seam := Color("#0d0a08")
	var x := -4.0
	while x < 8.0:
		var w := 0.011
		K.light_shape(b, PackedVector3Array([B.Wd(x, y + 0.002, 0.8), B.Wd(x + w, y + 0.002, 0.8), B.Wd(x + w, y + 0.002, K.D_BACK), B.Wd(x, y + 0.002, K.D_BACK)]), seam, 0.22)
		x += 0.17


func _ceiling(b) -> void:
	var y := K.CEIL
	var col := func(_u: float, v: float) -> Color:
		return K.ramp(v, [[0.0, "#090e10"], [180.0, "#0c1215"], [252.0, "#111a1d"]])
	var shade: Callable = K.field(col)
	var ds := [0.8, 3.0, 4.0, 5.0, 6.0, 7.0, K.D_BACK + 0.05]
	for j in range(ds.size() - 1):
		b.quad(B.Wd(-12.0, y, ds[j]), B.Wd(14.0, y, ds[j]), B.Wd(14.0, y, ds[j + 1]), B.Wd(-12.0, y, ds[j + 1]), shade, Vector3.DOWN)
