extends RefCounted
## Towers: every spec's solids as closed boxes, spires (pyramid needles, masts, stepped spires),
## the outer filler rings around the grid and a few lit windows for scale.

const Kit = preload("res://openworld/gen/kit.gd")
const Plan = preload("res://openworld/plan.gd")
const Massing = preload("res://openworld/gen/massing.gd")

const PROUD := 0.05                     # windows stand 5 cm off the wall
const SLIT_COLOR := Color("#d08e4d")    # near slab pairs (style bible section 6)
const STRIP_COLOR := Color("#a08066")   # far tower strips, warm feet


static func emit(ctx: Dictionary) -> void:
	var b = ctx["b"]
	for spec in ctx["specs"]:
		for s in spec["solids"]:
			Kit.box(b, s["x0"], s["x1"], s["y0"], s["y1"], s["d0"], s["d1"], Kit.MASS, null, Kit.MASS_X)
		for sp in spec.get("spires", []):
			_spire(b, sp)
	_filler(b)
	_windows(b, ctx["specs"])


# ---------------------------------------------------------------------------------------------
# Spires

static func _spire(b, sp: Dictionary) -> void:
	var x: float = sp["x"]
	var d: float = sp["d"]
	var y0: float = sp["y0"]
	var y1: float = sp["y1"]
	var hw: float = sp["hw"]
	match String(sp.get("kind", "needle")):
		"mast":
			# a short plinth, then a thin mast with a fine tip
			var ph := minf(6.0, (y1 - y0) * 0.1)
			Kit.box(b, x - hw * 2.5, x + hw * 2.5, y0, y0 + ph, d - hw * 2.5, d + hw * 2.5, Kit.MASS, null, Kit.MASS_X)
			var ym := y1 - (y1 - y0) * 0.15
			Kit.box(b, x - hw, x + hw, y0 + ph, ym, d - hw, d + hw, Kit.MASS, null, Kit.MASS_X)
			_pyramid(b, x, d, ym, hw, y1)
		"stepped":
			# three ribbed tiers, then a needle
			var h := y1 - y0
			var y := y0
			var w := hw
			for i in 3:
				var th := h * (0.12 - i * 0.02)
				Kit.box(b, x - w, x + w, y, y + th, d - w, d + w, Kit.MASS, null, Kit.MASS_X)
				y += th
				w *= 0.72
			_pyramid(b, x, d, y, w, y1)
		_:
			_pyramid(b, x, d, y0, hw, y1)


## Square pyramid (no base face: it always sits on a roof) with outward normals.
static func _pyramid(b, x: float, d: float, y0: float, hw: float, y1: float) -> void:
	var z := -d
	var apex := Vector3(x, y1, z)
	var c := [Vector3(x - hw, y0, z + hw), Vector3(x + hw, y0, z + hw), Vector3(x + hw, y0, z - hw), Vector3(x - hw, y0, z - hw)]
	var mid := Vector3(x, y0, z)
	for i in 4:
		var p: Vector3 = c[i]
		var q: Vector3 = c[(i + 1) % 4]
		var n := (q - p).cross(apex - p).normalized()
		if n.dot((p + q) * 0.5 - mid) < 0.0:
			n = -n
		var col: Color = Kit.MASS if absf(n.z) > absf(n.x) else Kit.MASS_X
		b.tri(p, q, apex, col, n)


# ---------------------------------------------------------------------------------------------
# Outer filler: plain boxes on the same pitch, OUTER_RINGS rings around the grid. The main
# canyon continues by itself (lot_rect keeps its 90 m gap between rows 2 and 3 for any column).

static func _filler(b) -> void:
	var g := float(Plan.tune["gap"])
	var yg := Plan.level_y(0)
	var R := Plan.OUTER_RINGS
	for r in range(-R, Plan.ROWS + R):
		for c in range(-R, Plan.COLS + R):
			if c >= 0 and c < Plan.COLS and r >= 0 and r < Plan.ROWS:
				continue
			var rng := RandomNumberGenerator.new()
			rng.seed = Plan.lot_seed(c, r) ^ 0x68E31DA4
			if rng.randf() < 0.1:
				continue
			var ring := maxi(maxi(-c, c - Plan.COLS + 1), maxi(-r, r - Plan.ROWS + 1))
			var rc := Plan.lot_rect(c, r)
			var x0 := rc.position.x + rng.randf_range(4.0, 14.0)
			var x1 := rc.end.x - rng.randf_range(4.0, 14.0)
			var d0 := rc.position.y + rng.randf_range(4.0, 14.0)
			var d1 := rc.end.y - rng.randf_range(4.0, 14.0)
			# ring 1 continues the city's height, the outer rings fall off toward the haze
			var lo: float = [0.9, 0.6, 0.4][clampi(ring - 1, 0, 2)]
			var hi: float = [2.6, 2.0, 1.4][clampi(ring - 1, 0, 2)]
			var h := g * rng.randf_range(lo, hi)
			if rng.randf() < 0.15:
				# twin slabs
				if rng.randf() < 0.5:
					var m := (x0 + x1) * 0.5
					var gp := rng.randf_range(14.0, 24.0) * 0.5
					Kit.box(b, x0, m - gp, yg, yg + h, d0, d1, Kit.MASS, null, Kit.MASS_X)
					Kit.box(b, m + gp, x1, yg, yg + h * rng.randf_range(0.8, 1.0), d0, d1, Kit.MASS, null, Kit.MASS_X)
				else:
					var m := (d0 + d1) * 0.5
					var gp := rng.randf_range(14.0, 24.0) * 0.5
					Kit.box(b, x0, x1, yg, yg + h, d0, m - gp, Kit.MASS, null, Kit.MASS_X)
					Kit.box(b, x0, x1, yg, yg + h * rng.randf_range(0.8, 1.0), m + gp, d1, Kit.MASS, null, Kit.MASS_X)
				continue
			Kit.box(b, x0, x1, yg, yg + h, d0, d1, Kit.MASS, null, Kit.MASS_X)
			if rng.randf() < 0.4:
				# one plain setback on top
				var ix := (x1 - x0) * rng.randf_range(0.1, 0.25)
				var iz := (d1 - d0) * rng.randf_range(0.1, 0.25)
				Kit.box(b, x0 + ix, x1 - ix * rng.randf_range(0.5, 1.5), yg + h, yg + h + g * rng.randf_range(0.15, 0.4), d0 + iz, d1 - iz, Kit.MASS, null, Kit.MASS_X)


# ---------------------------------------------------------------------------------------------
# Lit windows (sparse): slit pairs just above each level's deck on about a third of the
# towers, and groups of 3-4 tall strips high on some shafts just under the crown.

static func _windows(b, specs: Array) -> void:
	var fw: float = float(b.fog) * 0.85
	var slit := _style(SLIT_COLOR, fw, Color(1, 2, 0.04, 1.0), Color(0.25, 0.0, 0.25, 0.12))
	var strip := _style(STRIP_COLOR, fw, Color(1, 1, 0.0, 0.7), Color(0.3, 0.0, 0.45, 0.12))
	for spec in specs:
		if (spec["solids"] as Array).is_empty():
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = Plan.lot_seed(int(spec["c"]), int(spec["r"])) ^ 0x5BD1E995
		if rng.randf() < 0.36:
			for i in 3:
				var ly := Plan.level_y(i)
				for f in Massing.footprint_at(spec, ly + 3.0):
					var rect: Rect2 = f
					for face in 4:
						if rng.randf() > 0.4:
							continue
						var pairs := rng.randi_range(1, 2)
						for k in pairs:
							var ph := rng.randf_range(1.5, 3.0)
							_slit_pair(b, rng, rect, face, ly + 3.0, ly + 3.0 + ph, slit)
		if spec["type"] != "short" and rng.randf() < 0.3:
			_crown_strips(b, rng, spec, strip)


## [Color, cu0, cu1] for _pane (the window shader's per-vertex parameters, as Builder.window).
static func _style(col: Color, fw: float, cu0: Color, cu1: Color) -> Array:
	var c := col
	c.a = fw
	return [c, cu0, cu1]


static func _face_len(rect: Rect2, face: int) -> float:
	return rect.size.x if face < 2 else rect.size.y


## Two 0.3 m panes 0.4 m apart at a random spot of one face (0 north, 1 south, 2 east, 3 west).
static func _slit_pair(b, rng: RandomNumberGenerator, rect: Rect2, face: int, y0: float, y1: float, st: Array) -> void:
	var L := _face_len(rect, face)
	if L < 16.0:
		return
	var t := rng.randf_range(6.0, L - 7.0)
	_pane(b, rect, face, t, 0.3, y0, y1, st)
	_pane(b, rect, face, t + 0.7, 0.3, y0, y1, st)


## Groups of 3-4 strips (2.5-4 m wide, 50-70 m tall) just under the top of the highest shaft.
static func _crown_strips(b, rng: RandomNumberGenerator, spec: Dictionary, st: Array) -> void:
	var shaft = null
	for s in spec["solids"]:
		if s.get("role", "") == "shaft" and (shaft == null or float(s["y1"]) > float(shaft["y1"])):
			shaft = s
	if shaft == null:
		return
	# half the time on the first crown tier (when it is tall enough), else high on the shaft
	var host = shaft
	var top: float = float(shaft["y1"]) - 4.0
	var h := rng.randf_range(50.0, 70.0)
	if rng.randf() < 0.5:
		for s in spec["solids"]:
			if s.get("role", "") == "crown" and absf(float(s["y0"]) - float(shaft["y1"])) < 0.01 and float(s["y1"]) - float(s["y0"]) >= 30.0:
				host = s
				top = float(s["y1"]) - 4.0
				h = minf(h, float(s["y1"]) - float(s["y0"]) - 8.0)
				break
	h = minf(h, top - (Plan.level_y(2) + 16.0))
	if h < 22.0:
		return
	var rect := Rect2(float(host["x0"]), float(host["d0"]), float(host["x1"]) - float(host["x0"]), float(host["d1"]) - float(host["d0"]))
	var faces := [0, 1, 2, 3]
	var nf := rng.randi_range(1, 2)
	for i in nf:
		var face: int = faces.pop_at(rng.randi_range(0, faces.size() - 1))
		var n := rng.randi_range(3, 4)
		var w := rng.randf_range(2.5, 4.0)
		var sp := rng.randf_range(2.0, 5.0)
		var total := n * w + (n - 1) * sp
		var L := _face_len(rect, face)
		if total > L - 8.0:
			continue
		var t0 := (L - total) * 0.5 + rng.randf_range(-0.25, 0.25) * (L - total - 8.0)
		for k in n:
			_pane(b, rect, face, t0 + k * (w + sp), w, top - h, top, st)


## One lit pane on a face of rect, PROUD off the wall, from t to t + w along the face
## (x for north/south faces, d for east/west), with an explicit outward normal.
static func _pane(b, rect: Rect2, face: int, t: float, w: float, y0: float, y1: float, st: Array) -> void:
	var a: Vector3
	var c: Vector3
	var n: Vector3
	match face:
		0:
			var z := -(rect.end.y + PROUD)
			a = Vector3(rect.position.x + t, 0, z)
			c = Vector3(rect.position.x + t + w, 0, z)
			n = Kit.N_NORTH
		1:
			var z := -(rect.position.y - PROUD)
			a = Vector3(rect.position.x + t + w, 0, z)
			c = Vector3(rect.position.x + t, 0, z)
			n = Kit.N_SOUTH
		2:
			var x := rect.end.x + PROUD
			a = Vector3(x, 0, -(rect.position.y + t))
			c = Vector3(x, 0, -(rect.position.y + t + w))
			n = Kit.N_EAST
		_:
			var x := rect.position.x - PROUD
			a = Vector3(x, 0, -(rect.position.y + t + w))
			c = Vector3(x, 0, -(rect.position.y + t))
			n = Kit.N_WEST
	var bl := Vector3(a.x, y0, a.z)
	var br := Vector3(c.x, y0, c.z)
	var tr := Vector3(c.x, y1, c.z)
	var tl := Vector3(a.x, y1, a.z)
	b._wtri(bl, br, tr, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), n, st[0], st[1], st[2])
	b._wtri(bl, tr, tl, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), n, st[0], st[1], st[2])
