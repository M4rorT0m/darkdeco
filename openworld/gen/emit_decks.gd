extends RefCounted
## Decks, rails, bridges, docks, height pole: the three walkable levels made readable.
##
## Per level, every walkable rectangle (deck rings round the footprints, bridges, docks) and
## every footprint (wall) is rasterised on a compressed grid, one grid per connected cluster of
## walkable rectangles. Top faces are merged cell runs; slab edges, fascias and rails are derived
## from the boundary between walkable and empty cells, so rails follow the walkable outline,
## corners join, and wherever a bridge or a dock meets a deck band the rail simply opens.
## Axes: x east, d depth north (world z = -d), y up. All heights follow Plan.level_y.

const Kit = preload("res://openworld/gen/kit.gd")
const Plan = preload("res://openworld/plan.gd")
const Massing = preload("res://openworld/gen/massing.gd")

const BAND := 4.0            # deck band width round a footprint
const SLAB := 0.4            # deck slab thickness
const FASCIA_DECK := 1.2     # fascia below deck bands and docks
const FASCIA_BRIDGE := 1.4   # fascia below bridges
const PLATE := 0.3           # fascia plate thickness
const KERB_W := 3.0
const KERB_H := 0.2
const BRIDGE_W := 5.6
const DOCK_W := 12.0         # along the tower face
const DOCK_D := 8.0          # out from the deck band
const RAIL_H := 1.1
const RAIL_MID := 0.55
const RAIL_W := 0.07
const RAIL_T := 0.05
const P_SIDE := 0.35
const P_MAIN := 0.20
const POLE_H := 50.0
const POLE_W := 0.5
const POLE_OFF_D := 12.0   ## north of the spawn point, so the pole does not block the first view

const KERB_TOP := Color("#27333a")
const KERB_SIDE := Color("#131c21")
const UNDER := Color("#0b1317")
const POLE := Color("#5a6465")
const COLLAR_LIGHT := Color("#c6cfcf")

# cell kinds
const K_EMPTY := 0
const K_DECK := 1
const K_WALL := 2
const K_ROOF := 3            # walkable, lying on a roof at deck height: no slab of its own
const K_BRIDGE := 4
const K_DOCK := 5

static var stats := {}


static func emit(ctx: Dictionary) -> void:
	var bld = ctx["b"]
	var specs: Array = ctx["specs"]
	stats = {"rings": 0, "bridges": [0, 0, 0], "docks": 0, "kerbs": 0}
	var spawn_col := int(floor((Plan.SPAWN_X - Plan.X0) / Plan.PITCH))

	# ---- ground: kerbs and dock pads
	var gy := Plan.level_y(0)
	var walk: Array = []
	var walls: Array = []
	var fps0 := {}
	for s in specs:
		var f: Array = Massing.footprint_at(s, gy + 1.0)
		fps0[Vector2i(int(s["c"]), int(s["r"]))] = f
		for fp in f:
			walk.append([(fp as Rect2).grow(KERB_W), K_DECK])
			walls.append(fp)
			stats["kerbs"] += 1
	_docks(0, fps0, KERB_W, [], walk, walls)
	_build_level(bld, gy, walk, walls, [], true)

	# ---- mid and top: deck bands, bridges, docks, rails
	for li in [1, 2]:
		var y := Plan.level_y(li)
		walk = []
		walls = []
		var roofs: Array = []
		var fps := {}
		for s in specs:
			var f: Array = Massing.footprint_at(s, y + 1.0)
			fps[Vector2i(int(s["c"]), int(s["r"]))] = f
			for fp in f:
				walk.append([(fp as Rect2).grow(BAND), K_DECK])
				walls.append(fp)
				stats["rings"] += 1
			roofs.append_array(Massing.footprint_at(s, y - 0.01))
		var bridges := _bridges(li, fps, spawn_col)
		bridges.append(_spawn_bridge(fps, spawn_col))
		stats["bridges"][li] = bridges.size()
		for br in bridges:
			walk.append([br, K_BRIDGE])
		_docks(li, fps, BAND, bridges, walk, walls)
		_build_level(bld, y, walk, walls, roofs, false)

	_pole(bld)
	print("[decks] rings %d, kerbs %d, bridges mid %d top %d, docks %d" % [
		stats["rings"], stats["kerbs"], stats["bridges"][1], stats["bridges"][2], stats["docks"]])


# =====================================================================================
# Layout: bridges, the spawn bridge, docks
# =====================================================================================

static func _bridges(li: int, fps: Dictionary, spawn_col: int) -> Array:
	var out: Array = []
	for r in Plan.ROWS:
		for c in Plan.COLS:
			if c + 1 < Plan.COLS:
				_try_bridge(out, li, Vector2i(c, r), Vector2i(c + 1, r), 0, P_SIDE, fps)
			if r + 1 < Plan.ROWS:
				var main := r + 1 == Plan.MAIN_AFTER_ROW
				if main and c == spawn_col:
					continue
				_try_bridge(out, li, Vector2i(c, r), Vector2i(c, r + 1), 1, P_MAIN if main else P_SIDE, fps)
	return out


## axis 0: a west of b, bridge runs along x. axis 1: a north of b, bridge runs along d.
static func _try_bridge(out: Array, li: int, a: Vector2i, b: Vector2i, axis: int, p: float, fps: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([Plan.lot_seed(a.x, a.y), Plan.lot_seed(b.x, b.y), li, axis])
	if rng.randf() >= p:
		return
	var fa: Array = fps.get(a, [])
	var fb: Array = fps.get(b, [])
	var all: Array = fa + fb
	var cands: Array = []
	for ra: Rect2 in fa:
		for rb: Rect2 in fb:
			var lo: float
			var hi: float
			var s0: float
			var s1: float
			if axis == 0:
				lo = maxf(ra.position.y, rb.position.y)
				hi = minf(ra.end.y, rb.end.y)
				s0 = ra.end.x + BAND
				s1 = rb.position.x - BAND
			else:
				lo = maxf(ra.position.x, rb.position.x)
				hi = minf(ra.end.x, rb.end.x)
				s0 = rb.end.y + BAND
				s1 = ra.position.y - BAND
			if hi - lo < BRIDGE_W + 2.0 or s1 - s0 < 1.0:
				continue
			var corridor := _span_rect(axis, s0, s1, lo, hi)
			var blocked := false
			for f: Rect2 in all:
				if f.intersects(corridor):
					blocked = true
					break
			if not blocked:
				cands.append([lo, hi, s0, s1])
	if cands.is_empty():
		return
	var k: Array = cands[rng.randi() % cands.size()]
	var t := rng.randf_range(k[0] + 1.0 + BRIDGE_W * 0.5, k[1] - 1.0 - BRIDGE_W * 0.5)
	out.append(_span_rect(axis, k[2], k[3], t - BRIDGE_W * 0.5, t + BRIDGE_W * 0.5))


## A rect spanning s0..s1 along the bridge axis and lo..hi across it.
static func _span_rect(axis: int, s0: float, s1: float, lo: float, hi: float) -> Rect2:
	if axis == 0:
		return Rect2(s0, lo, s1 - s0, hi - lo)
	return Rect2(lo, s0, hi - lo, s1 - s0)


## Across the main canyon between D3 and D4 at x = SPAWN_X. Each end runs into the lot until it
## meets a deck band; with no band in its way it ends at the lot line (closed by the rail).
static func _spawn_bridge(fps: Dictionary, col: int) -> Rect2:
	var w := Plan.SPAWN_BRIDGE_W
	var bx0 := Plan.SPAWN_X - w * 0.5
	var bx1 := bx0 + w
	var n_lot := Plan.lot_rect(col, Plan.MAIN_AFTER_ROW - 1)
	var s_lot := Plan.lot_rect(col, Plan.MAIN_AFTER_ROW)
	var n_end := n_lot.position.y
	var best := INF
	for f: Rect2 in fps.get(Vector2i(col, Plan.MAIN_AFTER_ROW - 1), []):
		var g := f.grow(BAND)
		if g.position.x < bx1 and g.end.x > bx0:
			best = minf(best, g.position.y)
	if best < INF:
		n_end = best
	var s_end := s_lot.end.y
	best = -INF
	for f: Rect2 in fps.get(Vector2i(col, Plan.MAIN_AFTER_ROW), []):
		var g := f.grow(BAND)
		if g.position.x < bx1 and g.end.x > bx0:
			best = maxf(best, g.end.y)
	if best > -INF:
		s_end = best
	return Rect2(bx0, s_end, w, n_end - s_end)


## One 12 x 8 dock per district lot and walkable level, outside the band (or kerb), on the side
## facing the city centre (dominant axis), shifted along the face if a bridge lands there.
static func _docks(li: int, fps: Dictionary, off: float, bridges: Array, walk: Array, walls: Array) -> void:
	for r in Plan.ROWS:
		for c in Plan.COLS:
			if not Plan.district_levels(c, r).has(li):
				continue
			var lot := Plan.lot_rect(c, r)
			var cc := lot.get_center()
			var dir := Vector2(0.0, -signf(cc.y)) if absf(cc.y) >= absf(cc.x) else Vector2(-signf(cc.x), 0.0)
			var f: Array = fps.get(Vector2i(c, r), [])
			# the face: e = edge coordinate on the facing side, [a0, a1] its extent incl. band
			var e: float
			var a0: float
			var a1: float
			var out_off := off
			if f.is_empty():
				# no tower at this level: the dock stands just inside the lot line
				e = _edge(lot, dir)
				a0 = lot.position.x if dir.x == 0.0 else lot.position.y
				a1 = lot.end.x if dir.x == 0.0 else lot.end.y
				out_off = -DOCK_D
			else:
				var best: Rect2 = f[0]
				for fp: Rect2 in f:
					if _edge(fp, dir) * (dir.x + dir.y) > _edge(best, dir) * (dir.x + dir.y):
						best = fp
				e = _edge(best, dir)
				a0 = (best.position.x if dir.x == 0.0 else best.position.y) - off
				a1 = (best.end.x if dir.x == 0.0 else best.end.y) + off
			var mid := (a0 + a1) * 0.5
			var tries := [mid, a0 + DOCK_W * 0.5 + 1.0, a1 - DOCK_W * 0.5 - 1.0]
			var placed := false
			for t: float in tries:
				var rc := _dock_rect(dir, e, out_off, t)
				var ok := true
				for br: Rect2 in bridges:
					if br.grow(1.0).intersects(rc):
						ok = false
						break
				for w: Rect2 in walls:
					if w.intersects(rc):
						ok = false
						break
				if ok:
					walk.append([rc, K_DOCK])
					stats["docks"] += 1
					placed = true
					break
			if not placed:
				push_warning("[decks] no room for the dock of %s at level %d" % [Plan.lot_name(c, r), li])


## Coordinate of the rect's edge on the side dir points to.
static func _edge(rc: Rect2, dir: Vector2) -> float:
	if dir.x > 0.0:
		return rc.end.x
	if dir.x < 0.0:
		return rc.position.x
	if dir.y > 0.0:
		return rc.end.y
	return rc.position.y


static func _dock_rect(dir: Vector2, e: float, off: float, t: float) -> Rect2:
	var s := dir.x + dir.y   # +1 or -1
	var near := e + s * off
	var far := near + s * DOCK_D
	var lo := minf(near, far)
	if dir.x == 0.0:
		return Rect2(t - DOCK_W * 0.5, lo, DOCK_W, DOCK_D)
	return Rect2(lo, t - DOCK_W * 0.5, DOCK_D, DOCK_W)


# =====================================================================================
# Height pole at the spawn
# =====================================================================================

static func _pole(bld) -> void:
	var y := Plan.level_y(1)
	var x0 := Plan.SPAWN_X + Plan.SPAWN_BRIDGE_W * 0.5 + 0.08
	var x1 := x0 + POLE_W
	var d0 := (Plan.SPAWN_D + POLE_OFF_D) - POLE_W * 0.5
	var d1 := d0 + POLE_W
	Kit.box(bld, x0, x1, y - FASCIA_BRIDGE, y + POLE_H, d0, d1, POLE, POLE, POLE, true)
	var cx := (x0 + x1) * 0.5
	for m in range(10, int(POLE_H) + 1, 10):
		var my := y + float(m)
		# dark band just below the mark, light band just above it: 3 m wide (along d)
		Kit.box(bld, cx - 0.6, cx + 0.6, my - 0.6, my, (Plan.SPAWN_D + POLE_OFF_D) - 1.5, (Plan.SPAWN_D + POLE_OFF_D) + 1.5, Kit.FASCIA, Kit.FASCIA, Kit.FASCIA, true)
		Kit.box(bld, cx - 0.6, cx + 0.6, my, my + 0.6, (Plan.SPAWN_D + POLE_OFF_D) - 1.5, (Plan.SPAWN_D + POLE_OFF_D) + 1.5, COLLAR_LIGHT, COLLAR_LIGHT, COLLAR_LIGHT, false)


# =====================================================================================
# Level geometry from the compressed grid
# =====================================================================================

## walk: [[Rect2, kind], ...]; walls / roofs: [Rect2, ...]. ground: kerb mode (low, no rails).
static func _build_level(bld, y: float, walk: Array, walls: Array, roofs: Array, ground: bool) -> void:
	# union-find of touching walkable rects
	var n := walk.size()
	var parent := PackedInt32Array()
	parent.resize(n)
	for i in n:
		parent[i] = i
	var grown: Array = []
	for it in walk:
		grown.append((it[0] as Rect2).grow(0.01))
	for i in n:
		for j in range(i + 1, n):
			if (grown[i] as Rect2).intersects(walk[j][0]):
				var a := _find(parent, i)
				var c := _find(parent, j)
				if a != c:
					parent[a] = c
	var groups := {}
	for i in n:
		var root := _find(parent, i)
		if not groups.has(root):
			groups[root] = []
		groups[root].append(walk[i])
	for key in groups:
		_cluster(bld, y, groups[key], walls, roofs, ground)


static func _find(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i


static func _snap(v: float) -> float:
	return snappedf(v, 0.001)


static func _walkable(k: int) -> bool:
	return k == K_DECK or k == K_ROOF or k == K_BRIDGE or k == K_DOCK


static func _fd(k: int, ground: bool) -> float:
	if ground:
		return KERB_H if k != K_ROOF else 0.0
	match k:
		K_BRIDGE:
			return FASCIA_BRIDGE
		K_DECK, K_DOCK:
			return FASCIA_DECK
	return 0.0


static func _cluster(bld, y: float, rects: Array, walls: Array, roofs: Array, ground: bool) -> void:
	var bbox: Rect2 = rects[0][0]
	for it in rects:
		bbox = bbox.merge(it[0])
	var xs_set := {}
	var ds_set := {}
	for it in rects:
		_add_coords(xs_set, ds_set, it[0])
	var cw: Array = []
	for w: Rect2 in walls:
		if w.intersects(bbox):
			var c := w.intersection(bbox)
			cw.append(c)
			_add_coords(xs_set, ds_set, c)
	var cr: Array = []
	for w: Rect2 in roofs:
		if w.intersects(bbox):
			var c := w.intersection(bbox)
			cr.append(c)
			_add_coords(xs_set, ds_set, c)
	var xs: Array = xs_set.keys()
	xs.sort()
	var ds: Array = ds_set.keys()
	ds.sort()
	var xi := {}
	for i in xs.size():
		xi[xs[i]] = i
	var di := {}
	for i in ds.size():
		di[ds[i]] = i
	var nx := xs.size() - 1
	var nd := ds.size() - 1
	if nx <= 0 or nd <= 0:
		return
	var g := PackedByteArray()
	g.resize(nx * nd)
	g.fill(K_EMPTY)
	for it in rects:
		_fill(g, nx, xi, di, it[0], int(it[1]), false)
	for rc: Rect2 in cr:
		_fill(g, nx, xi, di, rc, K_ROOF, true)
	for rc: Rect2 in cw:
		_fill(g, nx, xi, di, rc, K_WALL, false)

	var ytop := y + KERB_H if ground else y
	_tops(bld, g, nx, nd, xs, ds, ytop, ground)
	_edges_x(bld, g, nx, nd, xs, ds, ytop, ground)
	_edges_d(bld, g, nx, nd, xs, ds, ytop, ground)


static func _add_coords(xs_set: Dictionary, ds_set: Dictionary, rc: Rect2) -> void:
	xs_set[_snap(rc.position.x)] = true
	xs_set[_snap(rc.end.x)] = true
	ds_set[_snap(rc.position.y)] = true
	ds_set[_snap(rc.end.y)] = true


## only_walkable: overwrite only walkable cells (roof marking).
static func _fill(g: PackedByteArray, nx: int, xi: Dictionary, di: Dictionary, rc: Rect2, k: int, only_walkable: bool) -> void:
	var i0: int = xi[_snap(rc.position.x)]
	var i1: int = xi[_snap(rc.end.x)]
	var j0: int = di[_snap(rc.position.y)]
	var j1: int = di[_snap(rc.end.y)]
	for j in range(j0, j1):
		var row := j * nx
		for i in range(i0, i1):
			if only_walkable and not _walkable(g[row + i]):
				continue
			g[row + i] = k


static func _at(g: PackedByteArray, nx: int, nd: int, i: int, j: int) -> int:
	if i < 0 or j < 0 or i >= nx or j >= nd:
		return K_EMPTY
	return g[j * nx + i]


## Merged top faces (and slab bottoms off the ground).
static func _tops(bld, g: PackedByteArray, nx: int, nd: int, xs: Array, ds: Array, ytop: float, ground: bool) -> void:
	var open := {}   # Vector3i(i0, i1, kind) -> first row
	for j in nd + 1:
		var spans := {}
		if j < nd:
			var i := 0
			var row := j * nx
			while i < nx:
				var k: int = g[row + i]
				if k == K_DECK or k == K_BRIDGE or k == K_DOCK:
					var i0 := i
					while i < nx and g[row + i] == k:
						i += 1
					spans[Vector3i(i0, i, k)] = true
				else:
					i += 1
		for key: Vector3i in open.keys():
			if not spans.has(key):
				_top_rect(bld, xs[key.x], xs[key.y], ds[open[key]], ds[j], ytop, key.z, ground)
				open.erase(key)
		for key in spans:
			if not open.has(key):
				open[key] = j


static func _top_rect(bld, x0: float, x1: float, d0: float, d1: float, ytop: float, k: int, ground: bool) -> void:
	var col: Color = Kit.WARM if k == K_DOCK else (KERB_TOP if ground else Kit.DECK_TOP)
	_hquad(bld, x0, x1, d0, d1, ytop, col, true)
	if not ground:
		_hquad(bld, x0, x1, d0, d1, ytop - SLAB, UNDER, false)


## Boundaries along x (lines of constant d), walkable on one side, empty on the other.
static func _edges_x(bld, g: PackedByteArray, nx: int, nd: int, xs: Array, ds: Array, ytop: float, ground: bool) -> void:
	for j in nd + 1:
		var i := 0
		while i < nx:
			var s := _side_x(g, nx, nd, i, j)
			if s == 0:
				i += 1
				continue
			var i0 := i
			while i < nx and _side_x(g, nx, nd, i, j) == s:
				i += 1
			var i1 := i
			var wrow := j if s > 0 else j - 1
			var erow := j - 1 if s > 0 else j
			var e: float = ds[j]
			var cc_start := _walkable(_at(g, nx, nd, i0 - 1, erow))
			var cc_end := _walkable(_at(g, nx, nd, i1, erow))
			var cv_start := not cc_start and _at(g, nx, nd, i0 - 1, wrow) == K_EMPTY
			var cv_end := not cc_end and _at(g, nx, nd, i1, wrow) == K_EMPTY
			if not ground:
				var rx0: float = xs[i0] - (RAIL_W if cc_start else 0.0)
				var rx1: float = xs[i1] + (RAIL_W if cc_end else 0.0)
				var rd0 := e if s > 0 else e - RAIL_W
				_rail(bld, rx0, rx1, rd0, rd0 + RAIL_W, ytop)
			# faces, split where the fascia depth changes
			var a := i0
			while a < i1:
				var fd := _fd(_at(g, nx, nd, a, wrow), ground)
				var bb := a
				while bb < i1 and is_equal_approx(_fd(_at(g, nx, nd, bb, wrow), ground), fd):
					bb += 1
				if fd > 0.0:
					var normal := Kit.N_SOUTH if s > 0 else Kit.N_NORTH
					_dquad(bld, e, xs[a], xs[bb], ytop - fd, ytop, KERB_SIDE if ground else Kit.FASCIA, normal)
					if not ground:
						var ext0 := a == i0 and cc_start
						var ext1 := bb == i1 and cc_end
						var px0: float = xs[a] - (PLATE if ext0 else 0.0)
						var px1: float = xs[bb] + (PLATE if ext1 else 0.0)
						var ein := e + s * PLATE
						_dquad(bld, ein, px0, px1, ytop - fd, ytop - SLAB, Kit.FASCIA, -normal)
						_hquad(bld, px0, px1, minf(e, ein), maxf(e, ein), ytop - fd, Kit.FASCIA, false)
						if not (a == i0 and cv_start):
							_xquad(bld, px0, minf(e, ein), maxf(e, ein), ytop - fd, ytop - SLAB, Kit.FASCIA, Kit.N_WEST)
						if not (bb == i1 and cv_end):
							_xquad(bld, px1, minf(e, ein), maxf(e, ein), ytop - fd, ytop - SLAB, Kit.FASCIA, Kit.N_EAST)
				a = bb


## +1: walkable north (row j), empty south; -1: the reverse; 0: no open edge.
static func _side_x(g: PackedByteArray, nx: int, nd: int, i: int, j: int) -> int:
	var south := _at(g, nx, nd, i, j - 1)
	var north := _at(g, nx, nd, i, j)
	if _walkable(north) and south == K_EMPTY:
		return 1
	if _walkable(south) and north == K_EMPTY:
		return -1
	return 0


## Boundaries along d (lines of constant x).
static func _edges_d(bld, g: PackedByteArray, nx: int, nd: int, xs: Array, ds: Array, ytop: float, ground: bool) -> void:
	for i in nx + 1:
		var j := 0
		while j < nd:
			var t := _side_d(g, nx, nd, i, j)
			if t == 0:
				j += 1
				continue
			var j0 := j
			while j < nd and _side_d(g, nx, nd, i, j) == t:
				j += 1
			var j1 := j
			var wcol := i if t > 0 else i - 1
			var ecol := i - 1 if t > 0 else i
			var x: float = xs[i]
			var cv_start := _at(g, nx, nd, wcol, j0 - 1) == K_EMPTY and not _walkable(_at(g, nx, nd, ecol, j0 - 1))
			var cv_end := _at(g, nx, nd, wcol, j1) == K_EMPTY and not _walkable(_at(g, nx, nd, ecol, j1))
			if not ground:
				var rd0: float = ds[j0] + (RAIL_W if cv_start else 0.0)
				var rd1: float = ds[j1] - (RAIL_W if cv_end else 0.0)
				var rx0 := x if t > 0 else x - RAIL_W
				if rd1 > rd0:
					_rail(bld, rx0, rx0 + RAIL_W, rd0, rd1, ytop)
			var a := j0
			while a < j1:
				var fd := _fd(_at(g, nx, nd, wcol, a), ground)
				var bb := a
				while bb < j1 and is_equal_approx(_fd(_at(g, nx, nd, wcol, bb), ground), fd):
					bb += 1
				if fd > 0.0:
					var normal := Kit.N_WEST if t > 0 else Kit.N_EAST
					_xquad(bld, x, ds[a], ds[bb], ytop - fd, ytop, KERB_SIDE if ground else Kit.FASCIA, normal)
					if not ground:
						var pd0: float = ds[a] + (PLATE if a == j0 and cv_start else 0.0)
						var pd1: float = ds[bb] - (PLATE if bb == j1 and cv_end else 0.0)
						if pd1 > pd0:
							var xin := x + t * PLATE
							_xquad(bld, xin, pd0, pd1, ytop - fd, ytop - SLAB, Kit.FASCIA, -normal)
							_hquad(bld, minf(x, xin), maxf(x, xin), pd0, pd1, ytop - fd, Kit.FASCIA, false)
							_dquad(bld, pd0, minf(x, xin), maxf(x, xin), ytop - fd, ytop - SLAB, Kit.FASCIA, Kit.N_SOUTH)
							_dquad(bld, pd1, minf(x, xin), maxf(x, xin), ytop - fd, ytop - SLAB, Kit.FASCIA, Kit.N_NORTH)
				a = bb


## +1: walkable east (col i), empty west; -1: the reverse; 0: no open edge.
static func _side_d(g: PackedByteArray, nx: int, nd: int, i: int, j: int) -> int:
	var west := _at(g, nx, nd, i - 1, j)
	var east := _at(g, nx, nd, i, j)
	if _walkable(east) and west == K_EMPTY:
		return 1
	if _walkable(west) and east == K_EMPTY:
		return -1
	return 0


## Top rail and mid rail over the footprint x0..x1, d0..d1, standing on the deck at ytop.
static func _rail(bld, x0: float, x1: float, d0: float, d1: float, ytop: float) -> void:
	Kit.box(bld, x0, x1, ytop + RAIL_H - RAIL_T, ytop + RAIL_H, d0, d1, Kit.RAIL, Kit.RAIL, Kit.RAIL, true)
	Kit.box(bld, x0, x1, ytop + RAIL_MID - RAIL_T * 0.5, ytop + RAIL_MID + RAIL_T * 0.5, d0, d1, Kit.RAIL, Kit.RAIL, Kit.RAIL, true)


# =====================================================================================
# Quads (x east, d north, world z = -d)
# =====================================================================================

static func _hquad(bld, x0: float, x1: float, d0: float, d1: float, y: float, col: Color, up: bool) -> void:
	bld.quad(Vector3(x0, y, -d0), Vector3(x1, y, -d0), Vector3(x1, y, -d1), Vector3(x0, y, -d1), col, Kit.N_UP if up else Kit.N_DOWN)


## Vertical quad in the plane d = const.
static func _dquad(bld, d: float, x0: float, x1: float, y0: float, y1: float, col: Color, n: Vector3) -> void:
	bld.quad(Vector3(x0, y0, -d), Vector3(x1, y0, -d), Vector3(x1, y1, -d), Vector3(x0, y1, -d), col, n)


## Vertical quad in the plane x = const.
static func _xquad(bld, x: float, d0: float, d1: float, y0: float, y1: float, col: Color, n: Vector3) -> void:
	bld.quad(Vector3(x, y0, -d0), Vector3(x, y0, -d1), Vector3(x, y1, -d1), Vector3(x, y1, -d0), col, n)
