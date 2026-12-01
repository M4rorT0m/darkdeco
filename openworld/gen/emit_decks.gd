extends RefCounted
## Decks, rails, bridges, docks, stair doors, elevator shafts and the height pole: the walkable
## layers made readable. Deck tops are dark with a thin light lip along every open edge.
##
## Per walkable layer, every walkable rectangle (deck rings round the footprints of the lots that
## CARRY that layer, bridges, docks) and every footprint (wall) is rasterised on a compressed
## grid, one grid per connected cluster of walkable rectangles. Top faces are merged cell runs;
## slab edges, fascias and rails are derived from the boundary between walkable and empty cells,
## so rails follow the walkable outline, corners join, and wherever a bridge or a dock meets a
## deck band the rail simply opens. The way between two layers is inside the tower: outside, a
## "stair door" (a solid one-storey stair up to a lit doorway, the deck widened under it) on the
## lower deck and a lit doorway directly above it on the upper one. Stair doors and elevator
## shafts come from Massing (spec "stairs" / "lifts"); a shaft is a wall at every layer it
## passes, so the deck band wraps it. (K_STAIR / holes: optional deck cut-outs, unused now.)
## Axes: x east, d depth north (world z = -d), y up. All heights follow Plan.layer_y.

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
const P_SIDE := 0.45
const P_MAIN := 0.25
const POLE_H := 80.0
const POLE_W := 0.5
const POLE_OFF_D := 12.0   ## north of the spawn point, so the pole does not block the first view

# deck tops: a dark walking surface with a thin light lip along every open edge
const LIP := 0.3
const LIP_UP := 0.02
const DECK_WALK := Color("#3b4245")
const LIP_COL := Color("#5a6465")
# stair doors
const STEP_TOP := Color("#3b4245")
const STEP_RISER := Color("#4c5558")   # lighter risers: the painting's nosing lines
const STAIR_TOP := Color("#3b4245")
const DOOR_COL := Color("#e0a060")
# lifts
const PROUD := 0.05
const STRIP_W := 0.3
const DOOR_W := 1.5
const DOOR_H := 2.6

const KERB_TOP := Color("#27333a")
const KERB_SIDE := Color("#131c21")
const UNDER := Color("#0b1317")
const POLE := Color("#5a6465")
const COLLAR_LIGHT := Color("#c6cfcf")
const STRINGER := Color("#0e171b")
const LIFT := Color("#1f2d35")        # +-d faces (a little lighter than MASS)
const LIFT_X := Color("#27353c")      # +-x faces (a little lighter than MASS_X)
const LIFT_TOP := Color("#141d23")
const LAMP := Color("#d08e4d")

# cell kinds
const K_EMPTY := 0
const K_DECK := 1
const K_WALL := 2
const K_ROOF := 3            # walkable, lying on a roof at deck height: no slab of its own
const K_BRIDGE := 4
const K_DOCK := 5
const K_STAIR := 6           # stairwell: walkable for the rail logic, nothing drawn

static var stats := {}
static var _V := PackedVector3Array()
static var _N := PackedVector3Array()
static var _C := PackedColorArray()
static var _FW := 1.0


static func emit(ctx: Dictionary) -> void:
	var bld = ctx["b"]
	var specs: Array = ctx["specs"]
	var top := Plan.LAYER_COUNT - 1
	var br_count: Array = []
	br_count.resize(Plan.LAYER_COUNT)
	br_count.fill(0)
	stats = {"rings": 0, "bridges": br_count, "docks": 0, "kerbs": 0, "stairs": 0,
		"lifts": 0, "express": 0, "carriers": [] as Array}
	var carriers: Array = []
	carriers.resize(Plan.LAYER_COUNT)
	carriers.fill(0)
	var spawn_col := int(floor((Plan.SPAWN_X - Plan.X0) / Plan.PITCH))
	_begin(bld)

	# ---- ground: kerbs (never seen from the layers, but the ground is real)
	var gy := Plan.ground_y()
	var walk: Array = []
	var walls: Array = []
	for s in specs:
		for fp in Massing.footprint_at(s, gy + 1.0):
			walk.append([(fp as Rect2).grow(KERB_W), K_DECK])
			walls.append(fp)
			stats["kerbs"] += 1
	_build_level(bld, gy, walk, walls, [], true)

	# ---- the walkable layers: deck bands of the lots that carry them, bridges, docks, stairwells
	for li in Plan.LAYER_COUNT:
		var y := Plan.layer_y(li)
		walk = []
		walls = []
		var holes: Array = []
		var fps := {}       # carriers only: tower footprints + lift shafts (bridges avoid both)
		var towers := {}    # carriers only: tower footprints (docks sit on these)
		for s in specs:
			if not (s["layers"] as Array).has(li):
				continue
			carriers[li] += 1
			var key := Vector2i(int(s["c"]), int(s["r"]))
			var f: Array = Massing.footprint_at(s, y + 1.0)
			towers[key] = f.duplicate()
			f.append_array(Massing.lift_rects_at(s, y))
			fps[key] = f
			for fp in f:
				walk.append([(fp as Rect2).grow(BAND), K_DECK])
				walls.append(fp)
				stats["rings"] += 1
			for st in s["stairs"]:
				if int(st["lo"]) == li:
					walk.append([Massing.strip_rect(int(st["face"]), float(st["e"]), float(st["a0"]), float(st["a1"]), 0.0, float(st["widen"])), K_DECK])
		var bridges := _bridges(li, fps, spawn_col)
		if li == Plan.SPAWN_LAYER or li == top:
			bridges.append(_spawn_bridge(fps, spawn_col))
		stats["bridges"][li] = bridges.size()
		for br in bridges:
			walk.append([br, K_BRIDGE])
		_docks(li, towers, BAND, bridges, walk, walls)
		_build_level(bld, y, walk, walls, holes, false)

	# ---- stairs and elevator shafts
	var t_st := Time.get_ticks_usec()
	for s in specs:
		for st in s["stairs"]:
			_stair(bld, st)
		for lf in s["lifts"]:
			_lift(bld, lf)

	_pole(bld)
	_flush(bld)
	t_st = Time.get_ticks_usec() - t_st
	stats["carriers"] = carriers
	print("[decks] stairs+lifts %d ms, verts %d" % [t_st / 1000, bld.surf.size()])
	print("[decks] rings %d, bridges per layer %s, docks %d, stair doors %d, lifts %d (%d express), carriers per layer %s" % [
		stats["rings"], str(stats["bridges"]), stats["docks"], stats["stairs"],
		stats["lifts"], stats["express"], str(carriers)])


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
## Only between two lots that both carry the layer (fps holds carriers only).
static func _try_bridge(out: Array, li: int, a: Vector2i, b: Vector2i, axis: int, p: float, fps: Dictionary) -> void:
	if not fps.has(a) or not fps.has(b):
		return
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
				if f.grow(BAND).intersects(corridor):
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


## One 12 x 8 dock per district lot and district layer, outside the band, on the side facing the
## city centre (dominant axis), shifted along the face if a bridge lands there.
static func _docks(li: int, fps: Dictionary, off: float, bridges: Array, walk: Array, walls: Array) -> void:
	for r in Plan.ROWS:
		for c in Plan.COLS:
			if not Plan.district_layers(c, r).has(li) or Plan.is_handbuilt(c, r):
				continue
			var lot := Plan.lot_rect(c, r)
			var cc := lot.get_center()
			var dir := Vector2(0.0, -signf(cc.y)) if absf(cc.y) >= absf(cc.x) else Vector2(-signf(cc.x), 0.0)
			var f: Array = fps.get(Vector2i(c, r), [])
			var e: float
			var a0: float
			var a1: float
			var out_off := off
			if f.is_empty():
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
				push_warning("[decks] no room for the dock of %s at layer %d" % [Plan.lot_name(c, r), li])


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
# Stair doors: a solid one-storey stair along the facade up to a landing with a lit doorway
# (the painting's stair, regions/junction.gd proportions); a plain lit doorway on the deck above
# =====================================================================================

## Face-local point: s along the face, o out from the wall plane e, y up.
static func _fp(f: int, e: float, s: float, o: float, y: float) -> Vector3:
	match f:
		0: return Vector3(s, y, -(e + o))
		1: return Vector3(s, y, -(e - o))
		2: return Vector3(e + o, y, -s)
	return Vector3(e - o, y, -s)


## World direction of +s along face f and of "out" from it.
static func _sdir(f: int) -> Vector3:
	return Vector3(1, 0, 0) if f <= 1 else Vector3(0, 0, -1)


static func _odir(f: int) -> Vector3:
	match f:
		0: return Kit.N_NORTH
		1: return Kit.N_SOUTH
		2: return Kit.N_EAST
	return Kit.N_WEST


## Box over s0..s1 along face f, o0..o1 out from the wall, y0..y1; risers = the faces across the
## face's axis, sides = the faces parallel to the wall. No bottom.
static func _fbox(bld, f: int, e: float, s0: float, s1: float, o0: float, o1: float, y0: float, y1: float, top: Color, riser: Color, side: Color) -> void:
	var rc := Massing.strip_rect(f, e, minf(s0, s1), maxf(s0, s1), o0, o1)
	if f <= 1:
		_box(bld, rc.position.x, rc.end.x, y0, y1, rc.position.y, rc.end.y, side, top, riser, false)
	else:
		_box(bld, rc.position.x, rc.end.x, y0, y1, rc.position.y, rc.end.y, riser, top, side, false)


static func _stair(bld, st: Dictionary) -> void:
	var f := int(st["face"])
	var e := float(st["e"])
	var foot := float(st["foot"])
	var dir := float(st["dir"])
	var y0 := Plan.layer_y(int(st["lo"]))
	var y1 := Plan.layer_y(int(st["hi"]))
	var n := Massing.STAIR_STEPS
	var rise := Massing.STAIR_RISE / float(n)
	var tread := Massing.STAIR_RUN / float(n)
	var w := Massing.STAIR_W
	var top := y0 + Massing.STAIR_RISE
	var s_land := foot + dir * Massing.STAIR_RUN
	var s_end := s_land + dir * Massing.STAIR_LAND
	stats["stairs"] += 1
	# the solid stair: one column per step, down to the deck (its back half a metre in the wall)
	for i in n:
		_fbox(bld, f, e, foot + dir * tread * i, foot + dir * tread * (i + 1), -0.5, w, y0, y0 + rise * (i + 1), STEP_TOP, STEP_RISER, STRINGER)
	# the landing block against the facade
	_fbox(bld, f, e, s_land, s_end, -0.5, w, y0, top, STAIR_TOP, STRINGER, STRINGER)
	# light lip along the landing's open edges
	_lip(bld, f, e, s_land, s_end, w - LIP, w, top)
	_lip(bld, f, e, s_end - dir * LIP, s_end, 0.0, w - LIP, top)
	# rail on the open side (the foot stays open), along the landing and across its end, joined
	_prism(bld, f, e, foot, s_land, w - RAIL_W, w, y0 + RAIL_H, top + RAIL_H, y0 + RAIL_H - RAIL_T, top + RAIL_H - RAIL_T, Kit.RAIL, Kit.RAIL)
	_prism(bld, f, e, foot, s_land, w - RAIL_W, w, y0 + RAIL_MID + RAIL_T * 0.5, top + RAIL_MID + RAIL_T * 0.5, y0 + RAIL_MID - RAIL_T * 0.5, top + RAIL_MID - RAIL_T * 0.5, Kit.RAIL, Kit.RAIL)
	var r1 := Massing.strip_rect(f, e, minf(s_land, s_end), maxf(s_land, s_end), w - RAIL_W, w)
	_rail(bld, r1.position.x, r1.end.x, r1.position.y, r1.end.y, top)
	var r2 := Massing.strip_rect(f, e, minf(s_end, s_end - dir * RAIL_W), maxf(s_end, s_end - dir * RAIL_W), 0.0, w - RAIL_W)
	_rail(bld, r2.position.x, r2.end.x, r2.position.y, r2.end.y, top)
	# the two doorways: on the landing, and at deck level on the layer above, one above the other
	var od := _odir(f)
	var dc := float(st["door"])
	var fw: float = float(bld.fog) * 0.85
	var door := _wstyle(DOOR_COL, fw, Color(1, 1, 0.0, 1.0), Color(0.35, 0.0, 0.1, 0.0))
	var hw := Massing.DOOR_W * 0.5
	_wquad(bld, f, e, PROUD, dc - hw, dc + hw, top, top + Massing.DOOR_H, od, door)
	_wquad(bld, f, e, PROUD, dc - hw, dc + hw, y1, y1 + Massing.DOOR_H, od, door)


## A sloped closed beam along face f (s from sa to sb, o from l0 to l1), top ta..tb, bottom ba..bb.
static func _prism(bld, f: int, e: float, sa: float, sb: float, l0: float, l1: float, ta: float, tb: float, ba: float, bb: float, top_col: Color, side_col: Color) -> void:
	var sd := _sdir(f)
	var od := _odir(f)
	var sg := signf(sb - sa)
	var nt := Vector2(-(tb - ta), sb - sa).normalized()
	if nt.y < 0.0:
		nt = -nt
	var nb := Vector2(-(bb - ba), sb - sa).normalized()
	if nb.y > 0.0:
		nb = -nb
	var A0 := _fp(f, e, sa, l0, ta)
	var B0 := _fp(f, e, sb, l0, tb)
	var C0 := _fp(f, e, sb, l0, bb)
	var D0 := _fp(f, e, sa, l0, ba)
	var A1 := _fp(f, e, sa, l1, ta)
	var B1 := _fp(f, e, sb, l1, tb)
	var C1 := _fp(f, e, sb, l1, bb)
	var D1 := _fp(f, e, sa, l1, ba)
	_q(bld, A0, B0, B1, A1, top_col, (sd * nt.x + Vector3.UP * nt.y).normalized())
	_q(bld, D0, C0, C1, D1, side_col, (sd * nb.x + Vector3.UP * nb.y).normalized())
	_q(bld, A0, B0, C0, D0, side_col, -od)
	_q(bld, A1, B1, C1, D1, side_col, od)
	_q(bld, A0, A1, D1, D0, side_col, -sd * sg)
	_q(bld, B0, B1, C1, C0, side_col, sd * sg)


## Light lip: a thin quad a hair above the top at y, over s0..s1 along face f, o0..o1 out.
static func _lip(bld, f: int, e: float, s0: float, s1: float, o0: float, o1: float, y: float) -> void:
	var rc := Massing.strip_rect(f, e, minf(s0, s1), maxf(s0, s1), o0, o1)
	_hquad(bld, rc.position.x, rc.end.x, rc.position.y, rc.end.y, y + LIP_UP, LIP_COL, true)


# =====================================================================================
# Elevator shafts (indicators, not working lifts)
# =====================================================================================

static func _lift(bld, lf: Dictionary) -> void:
	var f := int(lf["face"])
	var e := float(lf["e"])
	var t0 := float(lf["t0"])
	var t1 := float(lf["t1"])
	var y0 := float(lf["y0"])
	var y1 := float(lf["y1"])
	stats["lifts"] += 1
	if bool(lf["express"]):
		stats["express"] += 1
	# the shaft, its back half a metre inside the wall
	var rc := Massing.strip_rect(f, e, t0, t1, -0.5, Massing.LIFT_OUT)
	_box(bld, rc.position.x, rc.end.x, y0, y1, rc.position.y, rc.end.y, LIFT, LIFT_TOP, LIFT_X, true)
	# lit strip down the outer face, broken by the door markers
	var od := _odir(f)
	var o := Massing.LIFT_OUT + PROUD
	var tc := (t0 + t1) * 0.5
	var fw: float = float(bld.fog) * 0.85
	var strip := _wstyle(LAMP, fw * 1.0, Color(1, 1, 0.0, 0.75), Color(0.2, 0.0, 0.2, 0.0))
	var door := _wstyle(LAMP, fw, Color(1, 2, 0.06, 1.0), Color(0.3, 0.0, 0.15, 0.1))
	var doors: Array = (lf["doors"] as Array).duplicate()
	doors.sort()
	var cur := y0 + 1.5
	for dy: float in doors:
		_wquad(bld, f, e, o, tc - DOOR_W * 0.5, tc + DOOR_W * 0.5, dy, dy + DOOR_H, od, door)
		if dy - 0.6 > cur + 0.5:
			_wquad(bld, f, e, o, tc - STRIP_W * 0.5, tc + STRIP_W * 0.5, cur, dy - 0.6, od, strip)
		cur = maxf(cur, dy + DOOR_H + 0.6)
	if y1 - 1.0 > cur + 0.5:
		_wquad(bld, f, e, o, tc - STRIP_W * 0.5, tc + STRIP_W * 0.5, cur, y1 - 1.0, od, strip)


static func _wstyle(col: Color, fw: float, cu0: Color, cu1: Color) -> Array:
	var c := col
	c.a = fw
	return [c, cu0, cu1]


## Lit window quad on a face-parallel plane o out from wall e, s from sa to sb, y0..y1, explicit
## outward normal (into b.win).
static func _wquad(bld, f: int, e: float, o: float, sa: float, sb: float, y0: float, y1: float, n: Vector3, st: Array) -> void:
	var bl := _fp(f, e, sa, o, y0)
	var br := _fp(f, e, sb, o, y0)
	var tr := _fp(f, e, sb, o, y1)
	var tl := _fp(f, e, sa, o, y1)
	bld._wtri(bl, br, tr, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), n, st[0], st[1], st[2])
	bld._wtri(bl, tr, tl, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), n, st[0], st[1], st[2])


# =====================================================================================
# Height pole at the spawn: one whole layer gap, marked every 10 m
# =====================================================================================

static func _pole(bld) -> void:
	var y := Plan.layer_y(Plan.SPAWN_LAYER)
	var x0 := Plan.SPAWN_X + Plan.SPAWN_BRIDGE_W * 0.5 + 0.08
	var x1 := x0 + POLE_W
	var d0 := (Plan.SPAWN_D + POLE_OFF_D) - POLE_W * 0.5
	var d1 := d0 + POLE_W
	_box(bld, x0, x1, y - FASCIA_BRIDGE, y + POLE_H, d0, d1, POLE, POLE, POLE, true)
	var cx := (x0 + x1) * 0.5
	for m in range(10, int(POLE_H) + 1, 10):
		var my := y + float(m)
		# dark band just below the mark, light band just above it: 3 m wide (along d)
		_box(bld, cx - 0.6, cx + 0.6, my - 0.6, my, (Plan.SPAWN_D + POLE_OFF_D) - 1.5, (Plan.SPAWN_D + POLE_OFF_D) + 1.5, Kit.FASCIA, Kit.FASCIA, Kit.FASCIA, true)
		_box(bld, cx - 0.6, cx + 0.6, my, my + 0.6, (Plan.SPAWN_D + POLE_OFF_D) - 1.5, (Plan.SPAWN_D + POLE_OFF_D) + 1.5, COLLAR_LIGHT, COLLAR_LIGHT, COLLAR_LIGHT, false)


# =====================================================================================
# Layer geometry from the compressed grid
# =====================================================================================

## walk: [[Rect2, kind], ...]; walls: [Rect2, ...]; holes: stairwells [Rect2, ...] (cut into
## walkable cells only). ground: kerb mode (low, no rails).
static func _build_level(bld, y: float, walk: Array, walls: Array, holes: Array, ground: bool) -> void:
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
		_cluster(bld, y, groups[key], walls, holes, ground)


static func _find(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i


static func _snap(v: float) -> float:
	return snappedf(v, 0.001)


static func _walkable(k: int) -> bool:
	return k == K_DECK or k == K_ROOF or k == K_BRIDGE or k == K_DOCK or k == K_STAIR


static func _fd(k: int, ground: bool) -> float:
	if ground:
		return KERB_H if k != K_ROOF and k != K_STAIR else 0.0
	match k:
		K_BRIDGE:
			return FASCIA_BRIDGE
		K_DECK, K_DOCK:
			return FASCIA_DECK
	return 0.0


static func _cluster(bld, y: float, rects: Array, walls: Array, holes: Array, ground: bool) -> void:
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
	var ch: Array = []
	for w: Rect2 in holes:
		if w.intersects(bbox):
			var c := w.intersection(bbox)
			ch.append(c)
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
	for rc: Rect2 in ch:
		_fill(g, nx, xi, di, rc, K_STAIR, true)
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


## only_walkable: overwrite only walkable cells (stairwell marking).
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
	var col: Color = Kit.WARM if k == K_DOCK else (KERB_TOP if ground else DECK_WALK)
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
				var ld0 := e if s > 0 else e - LIP
				_hquad(bld, xs[i0], xs[i1], ld0, ld0 + LIP, ytop + LIP_UP, LIP_COL, true)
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
				var lx0 := x if t > 0 else x - LIP
				_hquad(bld, lx0, lx0 + LIP, ds[j0], ds[j1], ytop + LIP_UP, LIP_COL, true)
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
	_box(bld, x0, x1, ytop + RAIL_H - RAIL_T, ytop + RAIL_H, d0, d1, Kit.RAIL, Kit.RAIL, Kit.RAIL, true)
	_box(bld, x0, x1, ytop + RAIL_MID - RAIL_T * 0.5, ytop + RAIL_MID + RAIL_T * 0.5, d0, d1, Kit.RAIL, Kit.RAIL, Kit.RAIL, true)


# =====================================================================================
# Quads (x east, d north, world z = -d)
# =====================================================================================

static func _hquad(bld, x0: float, x1: float, d0: float, d1: float, y: float, col: Color, up: bool) -> void:
	_q(bld, Vector3(x0, y, -d0), Vector3(x1, y, -d0), Vector3(x1, y, -d1), Vector3(x0, y, -d1), col, Kit.N_UP if up else Kit.N_DOWN)


## Vertical quad in the plane d = const.
static func _dquad(bld, d: float, x0: float, x1: float, y0: float, y1: float, col: Color, n: Vector3) -> void:
	_q(bld, Vector3(x0, y0, -d), Vector3(x1, y0, -d), Vector3(x1, y1, -d), Vector3(x0, y1, -d), col, n)


## Vertical quad in the plane x = const.
static func _xquad(bld, x: float, d0: float, d1: float, y0: float, y1: float, col: Color, n: Vector3) -> void:
	_q(bld, Vector3(x, y0, -d0), Vector3(x, y0, -d1), Vector3(x, y1, -d1), Vector3(x, y1, -d0), col, n)


# =====================================================================================
# Fast emitters (plain Color, explicit normal): straight into the builder's target buffer,
# skipping Builder.quad's per-vertex shade lookup. Same winding rule as Builder._tri.
# =====================================================================================

static func _q(_bld, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, n: Vector3) -> void:
	if ((b - a).cross(c - a)).dot(n) > 0.0:
		var t := b
		b = d
		d = t
	_V.append_array(PackedVector3Array([a, b, c, a, c, d]))
	_N.append_array(PackedVector3Array([n, n, n, n, n, n]))
	var cc := col
	cc.a = _FW
	_C.append_array(PackedColorArray([cc, cc, cc, cc, cc, cc]))


## Start a batch (emit() calls this first).
static func _begin(bld) -> void:
	_FW = bld.fog
	_V = PackedVector3Array()
	_N = PackedVector3Array()
	_C = PackedColorArray()


## Append the batch to the builder's surface buffer (fog weight b.fog, lamp receptivity b.light).
static func _flush(bld) -> void:
	var buf = bld.surf
	var n := _V.size()
	buf.verts.append_array(_V)
	buf.normals.append_array(_N)
	buf.colors.append_array(_C)
	var uv := PackedVector2Array()
	uv.resize(n)
	buf.uvs.append_array(uv)
	var uv2 := PackedVector2Array()
	uv2.resize(n)
	uv2.fill(Vector2(bld.light, 0.0))
	buf.uv2s.append_array(uv2)
	var z := PackedFloat32Array()
	z.resize(n * 4)
	buf.c0.append_array(z)
	buf.c1.append_array(z)
	_begin(bld)


## Kit.box through _q (col = +-d faces, x_col = +-x faces, top_col = top, bottom face optional).
static func _box(bld, x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, col: Color, top_col = null, x_col = null, bottom := false) -> void:
	var xc: Color = col if x_col == null else x_col
	var tc: Color = Kit.ROOF if top_col == null else top_col
	var z0 := -d0
	var z1 := -d1
	_q(bld, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), col, Kit.N_NORTH)
	_q(bld, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), col, Kit.N_SOUTH)
	_q(bld, Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), xc, Kit.N_EAST)
	_q(bld, Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), xc, Kit.N_WEST)
	_q(bld, Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), tc, Kit.N_UP)
	if bottom:
		_q(bld, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), tc, Kit.N_DOWN)
