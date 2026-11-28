extends RefCounted
## RIGHT EDGE (corner test): the near foreground tower on the right of the scene 1 frame, as a
## real building. Colors are the samples of regions/right_edge.gd (scene 1).
##
## Scene 1 built it as frontal faces behind a wall that followed the view ray (edge-on for the
## one camera). Here it is a block that stands at the walkway's south end and runs SOUTH from
## there, past the scene 1 camera:
##   * its WEST wall (x = X_W, toward the canyon) is what the scene 1 camera sees at u >= 1399.6:
##     a light corner pilaster, a dark recessed panel, a thin teal fin, then the dark mass - the
##     same four columns at the same screen positions, now stripes of one real wall;
##   * its NORTH face (d = D_N) closes the walkway: pilasters in the wall's language, and a dark
##     portal the walkway runs into, with a lintel and one tall lit window above it;
##   * east and south faces, roof and the shaft down into the deep fog complete the block.
## The west wall's bay (pilaster, panel, fin, mass) repeats every 8 m to the south.

const X_W := 12.609       # west wall plane (the silhouette u 1399.6 at d 14.5)
const X_E := 60.0
const D_N := 14.5         # north face = the walkway's south end (pilaster faces)
const D_NF := 14.4        # the wall between the pilasters
const D_S := -40.0        # south face, 40 m behind the scene 1 camera
const Y_TOP := 120.0
const Y_DEEP := -600.0
const RELIEF := 0.1       # panels lie this far behind the pilaster faces

const BAY := 8.0          # west wall rhythm
const PIL_W := 1.34       # corner pilaster (u 1399.6 .. 1488.1)
const PANEL_W := 1.27     # recessed panel (u 1488.1 .. 1590.6)

# portal the walkway runs into
const PORTAL_X0 := 16.0
const PORTAL_X1 := 21.7
const PORTAL_H := 4.6
const PORTAL_D := 11.3    # its back wall

const C_PIER_TOP := "#1f2c32"     # scene 1: u 1440, v 0..200
const C_PIER := "#222e34"         # u 1440, v 260..941
const C_PANEL := "#10171d"        # u 1540
const C_FIN := "#15282f"          # u 1593..1599
const C_FAR := "#0f161c"          # u 1630
const C_NORTH_PIL := "#18232a"    # pilasters on the faces turned away from the canyon
const C_PORTAL := "#0a0f14"

var b


func build(builder) -> void:
	b = builder
	var prev_light: float = b.light
	b.light = 0.0
	_mass()
	_fins()
	_north_face()
	_far_sides()
	# for the colliders (nav): the block's walls and the portal recess the walkway runs into
	b.anchor("right_edge_block", {"x_west": X_W, "x_east": X_E, "d_north": D_N, "d_south": D_S,
		"portal_x0": PORTAL_X0, "portal_x1": PORTAL_X1, "portal_d_back": PORTAL_D, "portal_h": PORTAL_H})
	b.light = prev_light


func flat(col) -> Callable:
	var c: Color = Color(String(col)) if col is String else col
	return func(p: Vector3, _n: Vector3) -> Color: return b.unfog(c, p)


## closed box, vertical faces cut at the given heights so the fog compensation holds
func tower(x0: float, x1: float, d0: float, d1: float, ys: Array, shade) -> void:
	for i in range(ys.size() - 1):
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		var capa := PackedVector3Array([b.Wd(x0, ya, d0), b.Wd(x1, ya, d0), b.Wd(x1, ya, d1), b.Wd(x0, ya, d1)])
		var capb := PackedVector3Array([b.Wd(x0, yb, d0), b.Wd(x1, yb, d0), b.Wd(x1, yb, d1), b.Wd(x0, yb, d1)])
		b.loft(capa, capb, shade, false)
	var yt: float = ys[0]
	var yl: float = ys[ys.size() - 1]
	b.quad(b.Wd(x0, yt, d0), b.Wd(x1, yt, d0), b.Wd(x1, yt, d1), b.Wd(x0, yt, d1), shade, Vector3.UP)
	b.quad(b.Wd(x0, yl, d0), b.Wd(x1, yl, d0), b.Wd(x1, yl, d1), b.Wd(x0, yl, d1), shade, Vector3.DOWN)


## the light pilaster tone: a touch darker toward the top, as sampled (rows 0 .. 260 of the frame)
static func pier_color(y: float) -> Color:
	return Color(C_PIER).lerp(Color(C_PIER_TOP), clampf((y - 7.7) / 3.9, 0.0, 1.0))


## north ends of the west wall's bays
func _bays() -> Array:
	var out: Array = []
	var d: float = D_N
	while d - PIL_W - PANEL_W - 0.5 > D_S:
		out.append(d)
		d -= BAY
	return out


## The block: plan polygon with the recessed panels of the west wall (and, at walkway level,
## the portal), extruded in slices from the roof into the deep fog.
func _mass() -> void:
	var shade := func(p: Vector3, n: Vector3) -> Color:
		var d: float = b.depth(p)
		if n.x < -0.5 and p.x < X_W + RELIEF * 0.5 + 20.0 and p.x < PORTAL_X0 - 1.0:
			if p.x > X_W + RELIEF * 0.5:
				return b.unfog(Color(C_PANEL), p)
			for dn in _bays():
				if d <= float(dn) + 0.001 and d >= float(dn) - PIL_W - 0.001:
					return b.unfog(pier_color(p.y), p)
			return b.unfog(Color(C_FAR), p)
		if n.z < -0.5 and d > D_N - 0.01:
			return b.unfog(Color(C_NORTH_PIL), p)      # the corner pilaster's north face
		if d < D_NF - 0.01 and d > PORTAL_D - 0.01 and p.x > PORTAL_X0 - 0.01 and p.x < PORTAL_X1 + 0.01 and p.y < PORTAL_H + 0.01 and p.y > -0.01:
			# inside the portal: darker toward the back
			return b.unfog(Color(C_FAR).lerp(Color(C_PORTAL), clampf((D_NF - d) / 2.0, 0.0, 1.0)), p)
		return b.unfog(Color(C_FAR), p)
	var ys: Array = [Y_TOP, 80.0, 50.0, 30.0, 18.0, 11.6, 7.7, PORTAL_H, 2.0, 0.0, -3.0, -8.0, -16.0, -30.0, -60.0, -120.0, -250.0, Y_DEEP]
	for i in range(ys.size() - 1):
		var ya: float = ys[i]
		var yb: float = ys[i + 1]
		var plan: PackedVector2Array = _plan(yb >= -0.001 and ya <= PORTAL_H + 0.001)
		b.prism_y(plan, yb, ya, shade, false)
	# roof and bottom
	var roof := PackedVector3Array()
	var foot := PackedVector3Array()
	for q in _plan(false):
		roof.append(b.Wd(q.x, Y_TOP, q.y))
		foot.append(b.Wd(q.x, Y_DEEP, q.y))
	b.poly(roof, flat(C_FAR), Vector3.UP)
	b.poly(foot, flat(C_FAR), Vector3.DOWN)
	# portal floor (continues the walkway's floor into the dark) and ceiling
	var fl := func(p: Vector3, _n: Vector3) -> Color:
		return b.unfog(Color("#3b3f42").lerp(Color(C_PORTAL), clampf((D_N - 0.3 - b.depth(p)) / 2.4, 0.0, 1.0)), p)
	for seg in [[D_N - 0.3, 13.2], [13.2, 12.2], [12.2, PORTAL_D]]:     # (the walkway's slab ends at D_N - 0.3)
		b.quad(b.Wd(PORTAL_X0, 0.0, seg[0]), b.Wd(PORTAL_X1, 0.0, seg[0]), b.Wd(PORTAL_X1, 0.0, seg[1]), b.Wd(PORTAL_X0, 0.0, seg[1]), fl, Vector3.UP)
	b.quad(b.Wd(PORTAL_X0, PORTAL_H, D_NF), b.Wd(PORTAL_X1, PORTAL_H, D_NF), b.Wd(PORTAL_X1, PORTAL_H, PORTAL_D), b.Wd(PORTAL_X0, PORTAL_H, PORTAL_D),
		flat(C_PORTAL), Vector3.DOWN)


func _plan(with_portal: bool) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.append(Vector2(X_W, D_N))
	for dn in _bays():
		var d0: float = float(dn) - PIL_W
		var d1: float = d0 - PANEL_W
		pts.append(Vector2(X_W, d0))
		pts.append(Vector2(X_W + RELIEF, d0))
		pts.append(Vector2(X_W + RELIEF, d1))
		pts.append(Vector2(X_W, d1))
	pts.append(Vector2(X_W, D_S))
	pts.append(Vector2(X_E, D_S))
	pts.append(Vector2(X_E, D_NF))
	if with_portal:
		pts.append(Vector2(PORTAL_X1, D_NF))
		pts.append(Vector2(PORTAL_X1, PORTAL_D))
		pts.append(Vector2(PORTAL_X0, PORTAL_D))
		pts.append(Vector2(PORTAL_X0, D_NF))
	# the corner pilaster stands RELIEF proud of the north wall
	pts.append(Vector2(X_W + PIL_W, D_NF))
	pts.append(Vector2(X_W + PIL_W, D_N))
	return pts


## The thin teal fin of every bay: a slim rib 5 cm proud of the wall, just south of the panel.
func _fins() -> void:
	var ys: Array = [Y_TOP, 60.0, 30.0, 14.0, 7.7, 2.0, -3.0, -10.0, -30.0, -80.0, -200.0, Y_DEEP]
	var shade := func(p: Vector3, n: Vector3) -> Color:
		return b.unfog(Color(C_FIN) if n.x < -0.5 else Color(C_FAR), p)
	for dn in _bays():
		# (west face u 1590.6 .. 1600 for the first bay)
		var d1: float = float(dn) - PIL_W - PANEL_W - 0.049
		tower(X_W - 0.05, X_W + 0.02, d1 - 0.104, d1, ys, shade)


## North face: pilasters, the lintel over the portal and a tall lit window above it.
func _north_face() -> void:
	var ys_full: Array = [Y_TOP, 60.0, 30.0, 14.0, 7.7, 2.0, -3.0, -10.0, -30.0, -80.0, -200.0, Y_DEEP]
	var ys_deck: Array = [Y_TOP, 60.0, 30.0, 14.0, 7.7, 2.0, 0.0]
	var pil := func(p: Vector3, n: Vector3) -> Color:
		if n.x < -0.5:
			return b.unfog(pier_color(p.y), p)      # canyon side: the light tone
		return b.unfog(Color(C_NORTH_PIL) if n.z < -0.5 else Color(C_FAR), p)
	# the corner pilaster (part of the block) wraps onto the north face; the others repeat along it
	for xp in [14.8, 21.7]:
		tower(float(xp), float(xp) + 1.2, D_NF - 0.02, D_N, ys_deck, pil)
	var x: float = 27.6
	while x < X_E - 2.0:
		tower(x, x + 1.2, D_NF - 0.02, D_N, ys_full, pil)
		x += 5.9
	# lintel
	tower(PORTAL_X0, PORTAL_X1, D_NF - 0.02, D_N, [5.4, PORTAL_H], pil)
	# tall window over the portal: dark frame, 2 x 3 dim lit panes (the right building's W4)
	var x0 := 17.75
	var x1 := 19.95
	var y0 := 6.6
	var y1 := 12.4
	tower(x0 - 0.12, x1 + 0.12, D_NF - 0.02, D_NF + 0.05, [y1 + 0.12, y0 - 0.12], {"all": Color("#1b130d"), "fog": 0.0})
	var prev_view: Vector3 = b.view_origin
	b.view_origin = Vector3(18.8, 9.0, -60.0)
	var dw: float = D_NF + 0.07
	var cols := [["#614432", "#7e553c", "#af7144"], ["#6c4d36", "#8a5838", "#b27846"]]
	for i in 2:
		var xa: float = x1 - (x1 - x0) * (float(i) * 0.54 + 0.46)     # seen from the north, east is left
		var xb: float = x1 - (x1 - x0) * (float(i) * 0.54)
		for j in 3:
			var ya: float = lerpf(y1, y0, float(j) / 3.0) - 0.06
			var yb: float = lerpf(y1, y0, float(j + 1) / 3.0) + 0.06
			b.window(b.Wd(xb, yb, dw), b.Wd(xa, yb, dw), b.Wd(xa, ya, dw), b.Wd(xb, ya, dw),
				{"color": String(cols[i][j]), "cols": 1, "rows": 1, "bottom_boost": 0.12, "top_dim": 0.12, "fog": 0.0, "frame": 0.0})
	b.view_origin = prev_view


## East and south faces (never seen from the walkway side) carry the same pilaster rhythm; the
## roof steps back twice, like the towers of the skyline.
func _far_sides() -> void:
	var ys: Array = [Y_TOP, 60.0, 30.0, 14.0, 7.7, 2.0, -3.0, -10.0, -30.0, -80.0, -200.0, Y_DEEP]
	var pil := func(p: Vector3, n: Vector3) -> Color:
		if n.x < -0.5:
			return b.unfog(pier_color(p.y), p)
		return b.unfog(Color(C_NORTH_PIL) if (n.z > 0.5 or n.x > 0.5) else Color(C_FAR), p)
	var x: float = X_W
	while x < X_E - 1.0:
		tower(x, x + PIL_W, D_S - RELIEF, D_S + 0.02, ys, pil)
		x += 5.9
	var d: float = D_N - 2.0
	while d > D_S + 1.0:
		tower(X_E - 0.02, X_E + RELIEF, d - 1.2, d, ys, pil)
		d -= BAY
	var crown := func(p: Vector3, n: Vector3) -> Color:
		return b.unfog(Color(C_PIER_TOP) if n.x < -0.5 else Color(C_FAR), p)
	tower(X_W + 6.0, X_E - 6.0, D_S + 6.0, D_N - 6.0, [Y_TOP + 14.0, Y_TOP - 0.02], crown)
	tower(X_W + 12.0, X_E - 12.0, D_S + 12.0, D_N - 12.0, [Y_TOP + 26.0, Y_TOP + 13.98], crown)
