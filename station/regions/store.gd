extends "res://station/kit.gd"
## Part "store" of scene "station": MERIDIAN's front on the south face between the two towers,
## from the base course under the entrance level (L4) up to the cornice under the eaves, and the
## arcade's walkways at L4. Plan: station/plan.gd (STORE_*, WALK_*, ARCH_*, SHOW_*, INNER_*,
## LEDGE_OUT, LANDING, LINK, SIDE_STUB_X, PAV_*, PIER_*, LIT_BAYS, BLADE_H, GARG_LEN).
## The body builds its core round the walk (S.walk_voids()); this part builds the rest.
##
## FORM (references: Wertheim Leipziger Platz's arcade, Tietz's portal, Karstadt's piers):
##   arcade      a public WALK at L4 (the city's walkway layer, as THE COURIER's entrance), WALK_D
##               deep, tower to tower and on through both towers' archways: its floor slab, its
##               soffit slab, in front the ARCH WALL with five OPEN round arches on heavy piers
##               (the centre one, the tallest, in the pavilion), behind it the INNER WALL, the
##               store's real front: a great arched portal (three hot doors, a lintel, warm glass
##               and a glazed arch) and two arched show windows each side, each behind an arch.
##   outside     a LEDGE along the front (LEDGE_OUT), a LANDING before the centre arch (THE LINK
##               to the Courier leaves it: regions/link.gd), a STUB HEAD on each side face beyond
##               the tower archway (for bridges along the side canyons); short stepped corbels.
##   railings    derived from the walkable edge: along the ledge's and landing's open edges from
##               each tower front to the link (whose railings continue them); one run round each side stub (both sides and its end) from
##               the tower / the passage's cheek wall. None across an arch, the walk or a route.
##   pavilion    the middle PAV_X stands forward to PAV_FRONT and rises above the eaves (the gable
##               and the globe on it: regions/top.gd): the centre arch in two layers, the sign
##               band with MERIDIAN, above it two broad pylons round a tall dark recessed window.
##   string      a string course over the side arches, the soffit's front; on it over each heavy
##               pier a plain GARGOYLE (seat block, tapering neck, blunt head) reaching over the
##               ledge; two more from the pavilion's shoulders.
##   pier front  above, through all storeys to the cornice: slim even stone piers, tower to tower
##               (behind the pavilion and the sign band left out), dark recessed glass, a few transoms; five bays
##               lit low (LIT_BAYS).
##   blade       MERIDIAN once more, stacked on the east tower's front: the quiet second sign.
## LIGHT (painted, no engine lights): the inner portal and show windows are tower/light.gd area
##   sources (arcade_k): their light falls on the walk's floor (weakly: no lit deck), the soffit,
##   the arch wall's inner face, piers and reveals; each arch mouth is a weak source for the ledge
##   in front of it. Every opening also lights its own reveals and sills (opening_k). The signs
##   paint a warm glow round their letters.
## Axes: x east, d north (world z = -d), y up. The front plane is o = -d = world z.

const Letters = preload("res://press/letters.gd")

const ARCH_SEGS := 14
const ARCH_BANDS := [0.0, 1.0, 2.5, 5.0, 9.0]   ## the spandrels' bands over each arch (m above it)
const DOOR_H := 7.0
const LINTEL_H := 1.2
const RAIL_COL := Color("#141b1f")
const SOFFIT_T := 0.4
const SIGN_BAND := [37.0, 46.0]     ## the sign band over the centre arch, above the entrance level
const SIGN_HX := 24.0               ## its half width (wider than the pavilion)
const RECESS_HW := 6.0              ## the pavilion's tall recessed window between its pylons
const GARG_SECTIONS := [[-1.0, 1.2, 1.4, 0.0], [3.8, 0.65, 0.75, 0.55], [3.8, 1.0, 1.1, 0.55], [6.0, 0.9, 0.95, 0.25]]

var ys := 0.0
var cc := 0.0
var hh := 0.0
var _ops: Array = []           ## [xc, hw (outer), y_sill, y_spring, o_in, o_front, strength]
var _asrcs: Array = []


func build(p_b) -> void:
	ys = S.store_y()
	start(p_b, 6161, [ys, ys - 0.5, S.shop_y0(), S.arc_top(), S.walk_top(), ys + S.SHOW_SPRING_UP,
		ys + S.CENTRE_SPRING_UP, ys + S.TOWER_ARCH_H, ys + SIGN_BAND[0], ys + SIGN_BAND[1]])
	c = Vector2.ZERO
	cc = S.core_d()
	hh = S.HALF_D
	_plan_light()
	_floor_and_soffit()
	_outside()
	_arch_wall_outer()
	_pavilion()
	_inner_wall()
	_inner_glass()
	_sign()
	_rails()
	_pier_front()
	_blade()
	_gargoyles()


# -------------------------------------------------------------------------------------------
# light

## The arches as [xc, half width (outer, inner wall), spring, sill] for the inner wall and the
## outer arches as [xc, hw, spring].
func _inner_openings() -> Array:
	var r: Array = [[0.0, float(S.INNER_PORTAL[1]), ys + float(S.INNER_PORTAL[2]), ys + float(S.INNER_PORTAL[3]), 1.0]]
	for sx in [-1.0, 1.0]:
		for xc in S.SHOW_C:
			r.append([sx * float(xc), float(S.INNER_SHOW[1]), ys + float(S.INNER_SHOW[2]), ys + float(S.INNER_SHOW[3]), 0.85])
	return r


func _outer_arches() -> Array:
	var r: Array = [[0.0, S.CENTRE_OUT_HW, ys + S.CENTRE_SPRING_UP, S.PAV_FRONT]]
	for sx in [-1.0, 1.0]:
		for xc in S.SHOW_C:
			r.append([sx * float(xc), S.SHOW_HW, ys + S.SHOW_SPRING_UP, S.ARCH_FRONT])
	return r


func _plan_light() -> void:
	_ops = []
	_asrcs = []
	for io in _inner_openings():
		var xc: float = io[0]
		var hw: float = io[1]
		var ysp: float = io[2]
		var ysl: float = io[3]
		var s: float = io[4]
		_ops.append([xc, hw, ysl, ysp, S.INNER_BACK, S.WALK_IN, s])
		var y0 := ysl
		var y1 := ysp + hw * 0.6
		_asrcs.append(Light.area(Vector3(xc, (y0 + y1) * 0.5, S.INNER_BACK + 0.1), Vector3(0, 0, 1),
			Vector3(hw, 0, 0), Vector3(0, (y1 - y0) * 0.5, 0), 0.55 * s, 9.0, Vector2(0.7, 0.6), 0.6))
	for oa in _outer_arches():
		var xc: float = oa[0]
		var hw: float = oa[1]
		var ysp: float = oa[2]
		_ops.append([xc, hw, ys, ysp, S.WALK_OUT, float(oa[3]), 0.55])
		# the arch mouth: a weak source that lights the ledge and landing in front of it
		_asrcs.append(Light.area(Vector3(xc, ys + 6.0, S.WALK_OUT + 0.2), Vector3(0, 0, 1),
			Vector3(hw * 0.8, 0, 0), Vector3(0, 6.0, 0), 0.4, 6.0, Vector2(0.6, 0.5), 0.5))


## Distance (in the front plane) from (x, y) to an arched opening's outline (0 inside).
static func _arch_dist(x: float, y: float, xc: float, hw: float, y0: float, ysp: float) -> float:
	if y <= ysp:
		return Vector2(maxf(absf(x - xc) - hw, 0.0), maxf(y0 - y, 0.0)).length()
	return maxf(Vector2(x - xc, y - ysp).length() - hw, 0.0)


## Painted light of the openings at p (normal n): reveals, sills, arch soffits, the inner layers'
## fronts inside the reveals and a short falloff on the stone round the outer edge.
func opening_k(p: Vector3, n: Vector3) -> float:
	var o := p.z
	var k := 0.0
	for op in _ops:
		var xc: float = op[0]
		var hw: float = op[1]
		var y0: float = op[2]
		var ysp: float = op[3]
		var og: float = op[4]
		var of: float = op[5]
		var s: float = op[6]
		if o < og - 0.25 or o > of + 0.2 or p.y < y0 - 3.5 or absf(p.x - xc) > hw + 3.0:
			continue
		var dist := _arch_dist(p.x, p.y, xc, hw, y0, ysp)
		var yk := 1.0 - 0.5 * clampf((p.y - y0) / maxf(ysp + hw - y0, 1.0), 0.0, 1.0)
		var dep := clampf((o - og) / maxf(of - og, 0.1), 0.0, 1.0)
		if dist < 0.2 and o < of + 0.1:
			if n.z > 0.5:
				k = maxf(k, s * (0.2 + 0.45 * (1.0 - dep)) * yk)
			elif n.y > 0.5 and absf(p.y - y0) < 0.25:
				k = maxf(k, s * (0.6 - 0.3 * dep))
			else:
				var tgt := Vector2(xc, clampf(p.y, y0, ysp))
				var v := tgt - Vector2(p.x, p.y)
				if v.length() > 0.01 and (n.x * v.x + n.y * v.y) / v.length() > 0.3:
					k = maxf(k, s * (0.25 + 0.65 * (1.0 - dep)) * yk)
		elif n.z > 0.5 and absf(o - of) < 0.15 and dist < 2.2:
			var f := 1.0 - dist / 2.2
			k = maxf(k, s * 0.32 * f * f * yk)
	return k


## The arcade's light at p: the area sources (inner windows, arch mouths), floors kept weak.
func arcade_k(p: Vector3, n: Vector3) -> float:
	if absf(p.x) > S.SIDE_STUB_X + 1.0 or p.y < ys - 9.0 or p.y > S.walk_top() + 1.0 \
			or p.z < S.INNER_BACK - 0.5 or p.z > float(S.LANDING[1]) + 1.0:
		return 0.0
	var k := Light.k_at(_asrcs, p, n)
	if n.y > 0.5:
		k *= 0.2
	return k


func _store_lit(base: Color, p: Vector3, n: Vector3) -> Color:
	var k := opening_k(p, n) + arcade_k(p, n)
	return Light.add(base, k) if k > 0.0005 else base


func wall_col(p: Vector3, n: Vector3) -> Color:
	return _store_lit(super.wall_col(p, n), p, n)


func pier_col(p: Vector3, n: Vector3) -> Color:
	return _store_lit(super.pier_col(p, n), p, n)


## Walkable tops: DEEP stone that takes the light (weakly, arcade_k).
func floor_col(p: Vector3, n: Vector3) -> Color:
	if n.y > 0.5:
		return _store_lit(Plan.DEEP.lerp(Plan.WALL, 0.3), p, n)
	return pier_col(p, n)


## A front box: x0..x1, y0..y1, out o0..o1 (o = -d).
func fbox(x0: float, x1: float, y0: float, y1: float, o0: float, o1: float, sh, step := 2.0) -> void:
	sbox(x0, x1, y0, y1, -o1, -o0, sh, step)


# -------------------------------------------------------------------------------------------
# the walk's floor and soffit, the base course

func _floor_and_soffit() -> void:
	var psh := Callable(self, "pier_col")
	var fl := Callable(self, "floor_col")
	var w := S.TOWER_X
	var wx := S.HALF_X + S.TOWER_OUT
	# the base course under the arch wall
	fbox(-w, w, S.shop_y0(), ys - 0.5, cc - 0.2, S.ARCH_FRONT, psh, 3.0)
	fbox(-S.PAV_X, S.PAV_X, S.shop_y0(), ys - 0.5, S.ARCH_FRONT - 0.1, S.PAV_FRONT, psh, 3.0)
	# the walk's floor: tower face to tower face through the archways, out to the arch wall's front
	fbox(-wx, wx, ys - 0.5, ys, S.INNER_BACK - 0.2, S.ARCH_FRONT + 0.1, fl, 2.0)
	# the soffit slab under the core over the walk
	fbox(-w, w, S.walk_top() - SOFFIT_T, S.walk_top(), S.INNER_BACK - 0.2, S.WALK_OUT + 0.1, Callable(self, "wall_col"), 2.0)
	# the cheek walls closing each passage's north side out to the tower's outer plane
	for sx in [-1.0, 1.0]:
		var xa: float = sx * (S.core_x() - 0.2)
		var xb: float = sx * wx
		fbox(minf(xa, xb), maxf(xa, xb), ys - 0.5, ys + S.TOWER_ARCH_H, S.INNER_BACK - 1.5, S.INNER_BACK, psh, 2.0)


# -------------------------------------------------------------------------------------------
# outside: ledge, landing, stubs and their corbels

func _outside() -> void:
	var psh := Callable(self, "pier_col")
	var fl := Callable(self, "floor_col")
	var w := S.TOWER_X
	var lo := S.LEDGE_OUT
	var lw: float = S.LANDING[0]
	var lout: float = S.LANDING[1]
	fbox(-w, w, ys - 2.0, ys, S.ARCH_FRONT, lo, fl, 2.0)
	fbox(-lw, lw, ys - 2.0, ys, S.PAV_FRONT - 0.1, lout, fl, 2.0)
	# corbels: under the ledge at every heavy pier, under the landing
	for xc in _pier_centres():
		fbox(xc - 2.0, xc + 2.0, ys - 7.0, ys - 2.0, S.ARCH_FRONT - 0.1, S.ARCH_FRONT + 3.0, psh, 1.5)
	for sx in [-1.0, 1.0]:
		for xc in [5.0, 11.0]:
			var a: float = sx * (xc - 2.0)
			var e: float = sx * (xc + 2.0)
			fbox(minf(a, e), maxf(a, e), ys - 9.0, ys - 2.0, S.PAV_FRONT - 0.1, S.PAV_FRONT + 4.0, psh, 1.5)
			fbox(minf(a, e), maxf(a, e), ys - 5.0, ys - 2.0, S.PAV_FRONT + 4.0, S.PAV_FRONT + 6.5, psh, 1.5)
	# the side stub heads: out of each tower archway to mid side canyon, with a stepped corbel
	for sx in [-1.0, 1.0]:
		var xa: float = sx * (S.HALF_X + S.TOWER_OUT - 0.1)
		var xb: float = sx * S.SIDE_STUB_X
		box(minf(xa, xb), maxf(xa, xb), ys - 2.0, ys, -S.WALK_OUT, -S.INNER_BACK, fl)
		var c0: float = sx * (S.HALF_X + S.TOWER_OUT - 0.1)
		var c1: float = sx * (S.HALF_X + S.TOWER_OUT + 4.0)
		box(minf(c0, c1), maxf(c0, c1), ys - 8.0, ys - 2.0, -S.WALK_OUT + 2.0, -S.INNER_BACK - 2.0, psh)


## The heavy piers' centres (x) of the arch wall: between the pavilion, the arches and the towers.
func _pier_centres() -> Array:
	var r: Array = []
	for sx in [-1.0, 1.0]:
		var edges: Array = [S.PAV_X]
		for xc in S.SHOW_C:
			edges.append(float(xc) - S.SHOW_HW)
			edges.append(float(xc) + S.SHOW_HW)
		edges.append(S.TOWER_X)
		for i in range(0, edges.size(), 2):
			r.append(sx * (float(edges[i]) + float(edges[i + 1])) * 0.5)
	return r


# -------------------------------------------------------------------------------------------
# the arch wall (outer) and the pavilion

func _arch_wall_outer() -> void:
	var psh := Callable(self, "pier_col")
	var w := S.TOWER_X
	var y1 := S.arc_top()
	var ssp := ys + S.SHOW_SPRING_UP
	for sx in [-1.0, 1.0]:
		var holes: Array = []
		var cs: Array = S.SHOW_C.duplicate()
		if sx < 0:
			cs.reverse()
		for xc in cs:
			holes.append([sx * float(xc), S.SHOW_HW, ys, ssp])
		var a: float = minf(sx * S.PAV_X, sx * w)
		var e: float = maxf(sx * S.PAV_X, sx * w)
		_arch_wall(a, e, ys, y1, S.WALK_OUT, S.ARCH_FRONT, holes, psh)
		# the string course over it, the soffit's front and the gargoyles' seat
		fbox(a, e, y1, S.walk_top(), S.WALK_OUT, S.ARCH_FRONT, Callable(self, "band_col"), 3.0)


func _pavilion() -> void:
	var psh := Callable(self, "pier_col")
	var px := S.PAV_X
	var csp := ys + S.CENTRE_SPRING_UP
	var yb0 := ys + SIGN_BAND[0]
	var yb1 := ys + SIGN_BAND[1]
	# the centre arch in two layers
	_arch_wall(-px, px, ys, yb0, S.WALK_OUT, S.ARCH_FRONT, [[0.0, S.CENTRE_HW, ys, csp]], psh)
	_arch_wall(-px, px, ys, yb0, S.ARCH_FRONT, S.PAV_FRONT, [[0.0, S.CENTRE_OUT_HW, ys, csp]], psh)
	# the sign band (the sign: _sign), wider than the pavilion, over the string course
	fbox(-SIGN_HX, SIGN_HX, yb0, yb1, S.WALK_OUT, S.PAV_FRONT + 0.6, Callable(self, "band_col"), 2.0)
	fbox(-px, px, S.walk_top(), yb0, S.WALK_OUT, S.PAV_FRONT, psh, 2.0)
	# above: two broad pylons round a tall recessed dark window, up to the eaves
	var ye := S.top_y0()
	var rw := RECESS_HW
	for sx in [-1.0, 1.0]:
		var a: float = minf(sx * rw, sx * px)
		var e: float = maxf(sx * rw, sx * px)
		fbox(a, e, yb1, ye, cc - 0.2, S.PAV_FRONT, psh, 6.0)
		pier_edges(1, -e, -a, S.PAV_FRONT, yb1, ye)
	var rb := S.PAV_FRONT - 2.5
	fbox(-rw, rw, yb1, ye, cc - 0.2, rb, Callable(self, "recess_col"), 6.0)
	var gl := Callable(self, "glass_col")
	face_quad(1, -rw + 1.0, rw - 1.0, rb + 0.05, yb1 + 2.0, ye - 6.0, gl)
	for mx in [-rw / 3.0, rw / 3.0]:
		fbox(mx - 0.6, mx + 0.6, yb1, ye, rb - 0.1, rb + 1.0, psh, 6.0)
	for f in [0.25, 0.5, 0.75]:
		var yt := lerpf(yb1 + 2.0, ye - 6.0, f)
		fbox(-rw, rw, yt - 0.5, yt + 0.5, rb - 0.1, rb + 0.6, Callable(self, "flute_col"), 4.0)
	# its head over the eaves (back into the roof), the gable stands on it (top part)
	fbox(-px, px, ye, S.pav_top(), 40.0, S.PAV_FRONT, Callable(self, "band_col"), 6.0)


## A wall x0..x1, y0..y1, out o0..o1 with round-arched holes [xc, hw, y_sill, y_spring] (sorted
## by xc): solid piers between the holes, a solid under each sill, and over each arch closed
## spandrel pieces (ARCH_SEGS strips across, cut into bands that follow the arch so its painted
## light has vertices to live on).
func _arch_wall(x0: float, x1: float, y0: float, y1: float, o0: float, o1: float, holes: Array, sh) -> void:
	var cur := x0
	for h in holes:
		var xc: float = h[0]
		var hw: float = h[1]
		var ysl: float = h[2]
		var ysp: float = h[3]
		if xc - hw > cur + 0.01:
			fbox(cur, xc - hw, y0, y1, o0, o1, sh, 1.5)
		if ysl > y0 + 0.01:
			fbox(xc - hw, xc + hw, y0, ysl, o0, o1, sh, 1.5)
		var hs: Array = ARCH_BANDS.duplicate()
		var top := float(hs[hs.size() - 1])
		while ysp + top < y1:
			top += 6.0
			hs.append(top)
		for i in ARCH_SEGS:
			var ta := PI * float(i) / float(ARCH_SEGS)
			var tb := PI * float(i + 1) / float(ARCH_SEGS)
			var xa := xc - hw * cos(ta)
			var xb := xc - hw * cos(tb)
			var ya := ysp + hw * sin(ta)
			var yb := ysp + hw * sin(tb)
			for k in hs.size() - 1:
				var a0 := minf(ya + float(hs[k]), y1)
				var b0 := minf(yb + float(hs[k]), y1)
				var a1 := minf(ya + float(hs[k + 1]), y1) if k < hs.size() - 2 else y1
				var b1 := minf(yb + float(hs[k + 1]), y1) if k < hs.size() - 2 else y1
				if a1 - a0 < 0.02 and b1 - b0 < 0.02:
					continue
				hexa([Vector3(xa, a0, o1), Vector3(xb, b0, o1), Vector3(xb, b1, o1), Vector3(xa, a1, o1),
					Vector3(xa, a0, o0), Vector3(xb, b0, o0), Vector3(xb, b1, o0), Vector3(xa, a1, o0)], sh)
		cur = xc + hw
	if x1 > cur + 0.01:
		fbox(cur, x1, y0, y1, o0, o1, sh, 1.5)


# -------------------------------------------------------------------------------------------
# the inner wall: the store's real front behind the walk

func _inner_wall() -> void:
	var psh := Callable(self, "pier_col")
	var w := S.TOWER_X
	var y1 := S.walk_top() - SOFFIT_T
	var o0 := S.INNER_BACK - 0.2
	var om := (S.INNER_BACK + S.WALK_IN) * 0.5
	for layer in 2:
		var holes: Array = []
		var cs: Array = S.SHOW_C.duplicate()
		cs.reverse()
		var ish: Array = S.INNER_SHOW
		var ip: Array = S.INNER_PORTAL
		for xc in cs:
			holes.append([-float(xc), float(ish[layer]), ys + float(ish[3]), ys + float(ish[2])])
		holes.append([0.0, float(ip[layer]), ys + float(ip[3]), ys + float(ip[2])])
		for xc in S.SHOW_C:
			holes.append([float(xc), float(ish[layer]), ys + float(ish[3]), ys + float(ish[2])])
		var oa := o0 if layer == 0 else om
		var ob := om if layer == 0 else S.WALK_IN
		_arch_wall(-w, w, ys, y1, oa, ob, holes, psh)


func _inner_glass() -> void:
	var psh := Callable(self, "pier_col")
	var ip: Array = S.INNER_PORTAL
	var hw: float = ip[0]
	var psp := ys + float(ip[2])
	_glass(-hw, hw, ys, ys + DOOR_H, Plan.LIT_HOT, 0.95, 3, 1, 0.3, 0.1)
	fbox(-hw, hw, ys + DOOR_H, ys + DOOR_H + LINTEL_H, S.INNER_BACK - 0.2, S.INNER_BACK + 0.6, psh, 1.0)
	_glass(-hw, hw, ys + DOOR_H + LINTEL_H, psp, Plan.LIT, 0.85, 3, 2, 0.35, 0.45)
	_fan(0.0, hw, psp, Plan.LIT, 0.45)
	var ish: Array = S.INNER_SHOW
	var sw: float = ish[0]
	var ssp := ys + float(ish[2])
	for sx in [-1.0, 1.0]:
		for xc in S.SHOW_C:
			var x: float = sx * float(xc)
			_glass(x - sw, x + sw, ys + float(ish[3]), ssp, Plan.LIT, 0.8, 2, 2, 0.4, 0.45)
			_fan(x, sw, ssp, Plan.LIT, 0.38)


## Clean lit glass on the inner wall's core plane: brighter low, a few thin bars.
func _glass(x0: float, x1: float, y0: float, y1: float, col: Color, inten: float, cols: int, rows: int, boost: float, dim: float) -> void:
	var z := S.INNER_BACK + 0.05
	b.view_origin = Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z + 1000.0)
	b.window(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), {
		"color": col, "cols": cols, "rows": rows, "bar": 0.03 / maxf(1.0, (x1 - x0) * 0.25), "intensity": inten,
		"bottom_boost": boost, "top_dim": dim, "mullion": 0.12, "fog": 0.0})


## The glass in an arch over the spring line: ARCH_SEGS vertical strips, an even dim glow.
func _fan(xc: float, hw: float, ysp: float, col: Color, inten: float) -> void:
	var z := S.INNER_BACK + 0.05
	b.view_origin = Vector3(xc, ysp, z + 1000.0)
	for i in ARCH_SEGS:
		var ta := PI * float(i) / float(ARCH_SEGS)
		var tb := PI * float(i + 1) / float(ARCH_SEGS)
		var xa := xc - hw * cos(ta)
		var xb := xc - hw * cos(tb)
		var ya := ysp + hw * sin(ta)
		var yb := ysp + hw * sin(tb)
		b.window(Vector3(xa, ysp, z), Vector3(xb, ysp, z), Vector3(xb, yb, z), Vector3(xa, ya, z), {
			"color": col, "cols": 1, "rows": 1, "bar": 0.0, "intensity": inten,
			"bottom_boost": 0.0, "top_dim": 0.0, "mullion": 0.0, "fog": 0.0})


# -------------------------------------------------------------------------------------------
# the signs

func _sign() -> void:
	var y0 := ys + SIGN_BAND[0]
	var y1 := ys + SIGN_BAND[1]
	var w0 := SIGN_HX - 1.0
	var h := S.STORE_SIGN_H
	var opts := {"wide": 1.1, "track": 0.24}
	var w := Letters.width(S.STORE_NAME, h, opts)
	var maxw := w0 * 2.0 - 4.0
	if w > maxw:
		h *= maxw / w
		w = maxw
	var base := y0 + (y1 - y0 - h) * 0.5
	var z := S.PAV_FRONT + 0.6
	_halo(Vector3(0.0, base + h * 0.5, z + 0.04), w * 0.5, h * 0.5 + 0.6, 2.5, 0.38)
	b.view_origin = Vector3(0, base, z + 1000.0)
	Letters.emit(b, S.STORE_NAME, Vector3(0.0, base, z + 0.1), Vector3(0, 0, 1), h, Plan.LIT_HOT, opts)
	print("[station store] sign %s: letters %.1f m tall, %.1f m wide" % [S.STORE_NAME, h, w])


## The blade: MERIDIAN stacked on the east tower's front, on a slim proud panel.
func _blade() -> void:
	var tb: Array = S.tower_box(1.0)
	var xc: float = (float(tb[0]) + float(tb[1])) * 0.5
	var of: float = -float(tb[2])
	var h := S.BLADE_H
	var gap := 1.0
	var n := S.STORE_NAME.length()
	var tall := h * n + gap * (n - 1)
	var y1 := S.pier_y0() + 12.0 + tall
	var y0 := y1 - tall
	var hw := h * 0.75
	fbox(xc - hw - 0.8, xc + hw + 0.8, y0 - 2.0, y1 + 2.0, of - 0.1, of + 0.8, Callable(self, "band_col"), 2.0)
	var z := of + 0.8
	_halo(Vector3(xc, (y0 + y1) * 0.5, z + 0.04), hw, tall * 0.5 + 0.6, 2.0, 0.3)
	b.view_origin = Vector3(xc, y0, z + 1000.0)
	Letters.emit_column(b, S.STORE_NAME, Vector3(xc, y1, z + 0.1), Vector3(0, 0, 1), h, Plan.LIT_HOT, {"wide": 1.0, "gap": gap})


## A soft warm halo on a front plane z round a lit rectangle (centre, half width, half height).
func _halo(cen: Vector3, hw: float, hv: float, m: float, alpha: float) -> void:
	var warm := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, alpha)
	var clear := Color(Plan.LIT.r, Plan.LIT.g, Plan.LIT.b, 0.0)
	var z := cen.z
	b.view_origin = Vector3(cen.x, cen.y, z + 1000.0)
	var inner := [Vector3(cen.x - hw, cen.y - hv, z), Vector3(cen.x + hw, cen.y - hv, z), Vector3(cen.x + hw, cen.y + hv, z), Vector3(cen.x - hw, cen.y + hv, z)]
	var outer := [Vector3(cen.x - hw - m, cen.y - hv - m, z), Vector3(cen.x + hw + m, cen.y - hv - m, z), Vector3(cen.x + hw + m, cen.y + hv + m, z), Vector3(cen.x - hw - m, cen.y + hv + m, z)]
	b.overlay_poly(PackedVector3Array(inner), [warm, warm, warm, warm], 1.0, 0.0)
	for i in 4:
		var j := (i + 1) % 4
		b.overlay_poly(PackedVector3Array([inner[i], inner[j], outer[j], outer[i]]), [warm, warm, clear, clear], 1.0, 0.0)


# -------------------------------------------------------------------------------------------
# railings (from the walkable edges)

## Two runs along the ledge and the landing, from each tower's front to the link's side, where
## the link's own railings (regions/link.gd) continue them (no rail across an arch: the arch wall
## is the walk's front; none across the link). One run round each side stub from the tower /
## the cheek wall, its end closed until a bridge exists.
func _rails() -> void:
	var r := 0.15
	var w := S.TOWER_X - r
	var tf := S.HALF_D + S.TOWER_OUT + 0.05
	var lo := S.LEDGE_OUT - r
	var lw: float = float(S.LANDING[0]) - r
	var lout: float = float(S.LANDING[1]) - r
	var bw: float = float(S.LINK[0]) - r
	# west half and east half: they stop where the link's railings (regions/link.gd) take over
	_rail([Vector2(-w, tf), Vector2(-w, lo), Vector2(-lw, lo), Vector2(-lw, lout), Vector2(-bw, lout)])
	_rail([Vector2(bw, lout), Vector2(lw, lout), Vector2(lw, lo), Vector2(w, lo), Vector2(w, tf)])
	for sx in [-1.0, 1.0]:
		var x0: float = sx * (S.HALF_X + S.TOWER_OUT + 0.05)
		var x1: float = sx * (S.SIDE_STUB_X - r)
		var zs := S.WALK_OUT - r
		var zn := S.INNER_BACK + r
		_rail([Vector2(x0, zs), Vector2(x1, zs), Vector2(x1, zn), Vector2(x0, zn)])


func _rail(pts: Array) -> void:
	var path := PackedVector3Array()
	for p in pts:
		path.append(Vector3(p.x, ys, p.y))
	b.railing(path, RAIL_COL, {"height": 1.1, "spacing": 1.6, "post_w": 0.09, "rail_w": 0.1, "rail_h": 0.08})
	var s := ""
	for p in pts:
		s += " (%.1f, %.1f)" % [p.x, -p.y]
	print("[station store] railing at y %.1f, (x, d):%s" % [ys, s])


# -------------------------------------------------------------------------------------------
# the pier front

func _pier_front() -> void:
	var y0 := S.pier_y0()
	var y1 := S.pier_y1()
	var w := S.TOWER_X
	var n := S.PIER_N
	var p := w * 2.0 / float(n)
	var pw := S.PIER_W
	var fsh := Callable(self, "flute_col")
	var px := S.PAV_X
	for i in n + 1:
		var x := -w + p * float(i)
		var a := maxf(x - pw * 0.5, -w)
		var e := minf(x + pw * 0.5, w)
		if e > -px and a < px:
			continue
		pier(1, -e, -a, cc, hh, y0, y1)
	for i in n:
		var ga := -w + p * float(i) + pw * 0.5
		var gb := -w + p * float(i + 1) - pw * 0.5
		if gb > -px and ga < px:
			continue
		var tc := -(ga + gb) * 0.5
		var gw := gb - ga
		var lit: Array = []
		for lb in S.LIT_BAYS:
			if int(lb[0]) == i:
				lit = [y0 + float(lb[1]), y0 + float(lb[1]) + float(lb[2])]
		if lit.is_empty():
			dark_run(1, tc, cc, y0, y1, gw)
		else:
			dark_run(1, tc, cc, y0, lit[0], gw)
			lit_run(1, tc, cc, lit[0], lit[1], gw)
			dark_run(1, tc, cc, lit[1], y1, gw)
		for f in S.TRANSOMS:
			var yt := lerpf(y0, y1, float(f))
			fbox(ga, gb, yt - 0.4, yt + 0.4, cc - 0.2, cc + 0.5, fsh, 4.0)


# -------------------------------------------------------------------------------------------
# the gargoyles

func _gargoyles() -> void:
	var yc := (S.arc_top() + S.walk_top()) * 0.5
	var of := S.ARCH_FRONT
	for xc in _pier_centres():
		_gargoyle(Vector3(xc, yc, of), Vector3(0, 0, 1))
	# two from the pavilion's shoulders, reaching sideways over the roof's foot
	var yp := S.pav_top() - 3.0
	for sx in [-1.0, 1.0]:
		_gargoyle(Vector3(sx * S.PAV_X, yp, S.PAV_FRONT - 2.0), Vector3(sx, 0, 0))


## One gargoyle rooted at `root` (on a wall face, world coordinates) reaching along the horizontal
## unit vector u: a plain seat block under it, a tapering square neck rising a little, a blunt
## head. Closed prisms only.
func _gargoyle(root: Vector3, u: Vector3) -> void:
	var v := Vector3(-u.z, 0, u.x)
	var up := Vector3.UP
	var sh := Callable(self, "garg_col")
	var k := S.GARG_LEN / 6.0
	var rings: Array = []
	for sc in GARG_SECTIONS:
		var cen: Vector3 = root + u * (float(sc[0]) * k) + up * float(sc[3])
		var a: float = sc[1]
		var hb: float = sc[2]
		rings.append([cen - v * a - up * hb, cen + v * a - up * hb, cen + v * a + up * hb, cen - v * a + up * hb])
	# neck (0 -> 1), head (2 -> 3); the jump 1 -> 2 is the head's back face
	for i in [0, 2]:
		var ra: Array = rings[i]
		var rb: Array = rings[i + 1]
		hexa([ra[0], ra[1], ra[2], ra[3], rb[0], rb[1], rb[2], rb[3]], sh)
	# the seat: a plain block under the neck's root
	var s0 := root - u * 1.0 - up * 1.4
	var s1 := root + u * 1.6 - up * 1.4
	var hw := 1.6
	hexa([s0 - v * hw - up * 2.6, s1 - v * hw - up * 2.6, s1 + v * hw - up * 2.6, s0 + v * hw - up * 2.6,
		s0 - v * hw, s1 - v * hw, s1 + v * hw, s0 + v * hw], Callable(self, "pier_col"))


## Plain stone: the upper faces catch the sky (a lighter edge), the lower ones are dark.
func garg_col(p: Vector3, n: Vector3) -> Color:
	var base := pier_col(p, n)
	if n.y > 0.5:
		return base.lerp(Plan.EDGE, 0.4)
	if n.y < -0.5:
		return Plan.DEEP.lerp(Plan.PIER, 0.35)
	return base
