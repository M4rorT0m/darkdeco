extends RefCounted
## VALMONT, part "court": what stands on the grand terrace (L4) between the body's parapet and
## the ballroom block: two open COLONNADES on the court's east and west ends (Plan.FP_COLONNADES)
## and a FOUNTAIN on the axis (Plan.GRAND_FOUNTAIN). Plan: valmont/plan.gd (DESIGN block, the
## part's own section at its end). Not built here: parapet, lamps, torcheres, urns (body);
## figures and searchlights (life). The terrace floor is the base's quad and stays DEEP: all the
## light on it is an additive spill grid a few cm above it.
##
## FORM
##   colonnade (one per end, mirror images; built in WEST coordinates, x < 0, and mirrored):
##     two rows of five giant piers (cruciform plan: stepped corners read as broad flutes) on
##     square plinths, stepped capitals; an architrave of beams along the rows and across over
##     every pier pair (deep coffers between them); a frieze band a little behind the
##     architrave's faces with a relief of layered fans; a blunt cornice; a low attic step; the
##     flat DEEP roof at searchlight_y() (the searchlights stand on it, life's part).
##   fountain: a low stepped round basin (a many-sided prism), a glowing water surface, a
##     stepped stem and a fan of flat stepped blades ("a frozen jet"), slim and open at the top.
## LIGHT (painted, tower/light.gd area sources; no engine lights): the coffers hold lit glass
##   ceilings (hottest in the middle bays); they light the beams' sides, the piers' faces toward
##   the hall (warm at the top, fading down), and the floor under and beside the hall. The water
##   lights the blades from below, the basin's inner wall and the floor round the basin.
## Axes: x east, d north (world z = -d), y up.

const Plan = preload("res://valmont/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Light = preload("res://tower/light.gd")

# ---- the colonnade (west coordinates; heights above grand_y()) ------------------------------------
const PLINTH := [1.7, 0.6]            ## half size, height
const SHAFT_ARM := [1.4, 0.62]        ## the cruciform shaft: half long arm, half short arm
const SHAFT_CORE := 1.08              ## its core square (half): the corners step twice
const CAPS := [[1.6, 16.4, 17.2], [1.8, 17.2, 18.0]]   ## capital steps [half size, y0, y1]
const BEAM_Y := [18.0, 20.5]          ## architrave / beams
const ROW_BEAM_HW := 1.8
const CROSS_BEAM_HW := 1.5
const ENT := [-51.3, -38.0, -53.3, -20.0]    ## the architrave's outline [x0, x1, d0, d1]
const FRIEZE_IN := 0.3                ## the frieze band stands this far behind the architrave
const FRIEZE_Y := [20.5, 23.5]
const CORNICE_OUT := 0.5
const CORNICE_Y := [23.5, 24.6]
const ATTIC_IN := 0.5                 ## the attic step stands this far behind the architrave
const SEARCH_R := 3.0
const FAN_R := [2.7, 1.95, 1.2]        ## the frieze fans' layered half discs: radii ...
const FAN_T := 0.22                    ## ... each this much proud of the one behind
const FAN_REACH := 1.9                 ## their uplight's falloff
const FAN_LIT := [0.0, 0.5, 1.05, 0.0] ## uplight strength per face: outer, court, south, north
const KEY_W := 0.36                    ## the vertical keys over the piers: bar width ...
const KEY_O := 0.2                     ## ... and how proud

# ---- light ---------------------------------------------------------------------------------------
const GLASS_HOT := Color("#ffcd7c")
const GLASS_MID := Color("#eb9a44")
const GLASS_LOW := Color("#a8662e")
const LIGHT_FOG := 0.45
const BAY_I := [0.95, 1.25, 1.25, 0.95]   ## the coffers' intensity, south to north
const FLOOR_GAIN := 1.0

var b
var YG := 244.0
var mir := 1.0                         ## 1: west colonnade, -1: the east one (x -> -x)
var src_cof: Array = []                ## the coffer glass of the current colonnade (world)
var src_floor: Array = []              ## the same, with the long reach that lights the floor
var src_fan: Array = []                ## the frieze fans' uplights: [foot point, strength, face normal]
var fans: Array = []                   ## the frieze fans: [centre on the face (world), u, normal, radius, lit]


func build(p_b) -> void:
	b = p_b
	b.fog = 1.0
	b.light = 0.0
	YG = Plan.grand_y()
	for m in [1.0, -1.0]:
		mir = m
		_sources()
		_colonnade()
	_fountain()


# =====================================================================================
# helpers: mirroring, boxes cut fine so painted light shows
# =====================================================================================

func _X(x: float) -> float:
	return x * mir


func _row_x() -> Array:
	return [-float(Plan.COURT_COL_X[0]), -float(Plan.COURT_COL_X[1])]   # outer, inner (west)


## A closed box (west coords x0..x1, heights y0..y1 above YG, d0..d1), its sides cut into cells
## of at most step_h (along) x step_v (up) so vertex light shows; top / bottom DEEP single quads.
func _box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, sh, top := true, bottom := true, step_v := 1.0, step_h := 1.5) -> void:
	var xa := minf(_X(x0), _X(x1))
	var xb := maxf(_X(x0), _X(x1))
	var ya := YG + y0
	var yb := YG + y1
	var za := -d0
	var zb := -d1
	var ny := maxi(1, int(ceil((yb - ya) / step_v)))
	var nx := maxi(1, int(ceil((xb - xa) / step_h)))
	var nd := maxi(1, int(ceil((d1 - d0) / step_h)))
	for j in ny:
		var y0j := lerpf(ya, yb, float(j) / ny)
		var y1j := lerpf(ya, yb, float(j + 1) / ny)
		for i in nx:
			var x0i := lerpf(xa, xb, float(i) / nx)
			var x1i := lerpf(xa, xb, float(i + 1) / nx)
			b.quad(Vector3(x0i, y0j, zb), Vector3(x1i, y0j, zb), Vector3(x1i, y1j, zb), Vector3(x0i, y1j, zb), sh, Kit.N_NORTH)
			b.quad(Vector3(x0i, y0j, za), Vector3(x1i, y0j, za), Vector3(x1i, y1j, za), Vector3(x0i, y1j, za), sh, Kit.N_SOUTH)
		for i in nd:
			var z0i := lerpf(za, zb, float(i) / nd)
			var z1i := lerpf(za, zb, float(i + 1) / nd)
			b.quad(Vector3(xb, y0j, z0i), Vector3(xb, y0j, z1i), Vector3(xb, y1j, z1i), Vector3(xb, y1j, z0i), sh, Kit.N_EAST)
			b.quad(Vector3(xa, y0j, z0i), Vector3(xa, y0j, z1i), Vector3(xa, y1j, z1i), Vector3(xa, y1j, z0i), sh, Kit.N_WEST)
	if top:
		b.quad(Vector3(xa, yb, za), Vector3(xb, yb, za), Vector3(xb, yb, zb), Vector3(xa, yb, zb), Plan.DEEP, Kit.N_UP)
	if bottom:
		b.quad(Vector3(xa, ya, za), Vector3(xb, ya, za), Vector3(xb, ya, zb), Vector3(xa, ya, zb), Plan.DEEP, Kit.N_DOWN)


# =====================================================================================
# shading
# =====================================================================================

func _k(p: Vector3, n: Vector3) -> float:
	return Light.k_at(src_cof, p, n)


func pier_sh(p: Vector3, n: Vector3) -> Color:
	return Light.add(Plan.stone_col(Plan.PIER, p, n), _k(p, n))


## The frieze and its relief: stone, the coffers' light, and the concealed uplights at the
## lit fans' feet (warm at the foot, fading up and out).
func frieze_sh(p: Vector3, n: Vector3) -> Color:
	return Light.add(Plan.stone_col(Plan.wall_base(n), p, n), _k(p, n) + _fan_k(p, n))


func relief_sh(p: Vector3, n: Vector3) -> Color:
	# the relief's thin edges looking up or down: a step darker than its front, not DEEP (DEEP
	# edges a few cm wide read as dark notches)
	if absf(n.y) > 0.5:
		var flat := Plan.stone_col(Plan.PIER, p, Vector3(0, 0, 1)).lerp(Plan.DEEP, 0.3)
		return Light.add(flat, _fan_k(p, Vector3(0, 0, 0)) * 0.5)
	return Light.add(Plan.stone_col(Plan.PIER, p, n), _k(p, n) + _fan_k(p, n))


func _fan_k(p: Vector3, n: Vector3) -> float:
	if absf(n.y) > 0.5:
		return 0.0
	var any_n := n == Vector3.ZERO
	var k := 0.0
	for s in src_fan:
		var q: Vector3 = s[0]
		var dn: Vector3 = s[2]
		if not any_n and n.dot(dn) < -0.2:
			continue
		var dd := (p - q).length() / FAN_REACH
		if dd > 4.0:
			continue
		var a := 1.0 / (1.0 + dd * dd)
		k += float(s[1]) * a * a
	return k


func wall_sh(p: Vector3, n: Vector3) -> Color:
	return Light.add(Plan.stone_col(Plan.wall_base(n), p, n), _k(p, n))


func edge_sh(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	return Light.add(Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.35), _k(p, n))


# =====================================================================================
# the colonnade
# =====================================================================================

## The coffers between the beams [x0, x1, d0, d1] (west coords).
func _coffers() -> Array:
	var rx := _row_x()
	var xa: float = float(rx[0]) + ROW_BEAM_HW
	var xb: float = float(rx[1]) - ROW_BEAM_HW
	var out: Array = []
	var cd: Array = Plan.COURT_COL_D
	for i in cd.size() - 1:
		out.append([xa, xb, float(cd[i]) + CROSS_BEAM_HW, float(cd[i + 1]) - CROSS_BEAM_HW])
	return out


func _sources() -> void:
	src_cof = []
	src_floor = []
	var cof := _coffers()
	for i in cof.size():
		var c: Array = cof[i]
		var cx := _X((float(c[0]) + float(c[1])) * 0.5)
		var cd := (float(c[2]) + float(c[3])) * 0.5
		var hu := Vector3((float(c[1]) - float(c[0])) * 0.5, 0, 0)
		var hv := Vector3(0, 0, (float(c[3]) - float(c[2])) * 0.5)
		var pos := Vector3(cx, YG + BEAM_Y[1] - 0.03, -cd)
		src_cof.append(Light.area(pos, Vector3.DOWN, hu, hv, float(BAY_I[i]), 7.0, Vector2.ZERO, 0.35))
		src_floor.append(Light.area(pos, Vector3.DOWN, hu, hv, float(BAY_I[i]) * 0.9, 13.0, Vector2.ZERO, 0.6))


func _colonnade() -> void:
	var pier := Callable(self, "pier_sh")
	var wall := Callable(self, "wall_sh")
	# the piers
	for x in _row_x():
		for d in Plan.COURT_COL_D:
			_column(float(x), float(d), pier)
	# the beams: along the rows and across over every pier pair
	var e := ENT
	for x in _row_x():
		_box(float(x) - ROW_BEAM_HW, float(x) + ROW_BEAM_HW, BEAM_Y[0], BEAM_Y[1], e[2], e[3], pier, true, true, 0.5, 1.5)
	for d in Plan.COURT_COL_D:
		_box(e[0], e[1], BEAM_Y[0], BEAM_Y[1], float(d) - CROSS_BEAM_HW, float(d) + CROSS_BEAM_HW, pier, false, true, 0.5, 1.0)
	# the frieze band, the cornice, the attic step (its top is the roof: searchlight_y())
	var fi := FRIEZE_IN
	_fan_sources()
	_box(e[0] + fi, e[1] - fi, FRIEZE_Y[0], FRIEZE_Y[1], e[2] + fi, e[3] - fi, Callable(self, "frieze_sh"), false, true, 0.5, 0.6)
	_frieze()
	var co := CORNICE_OUT
	_box(e[0] - co, e[1] + co, CORNICE_Y[0], CORNICE_Y[1], e[2] - co, e[3], Callable(self, "edge_sh"), true, true, 1.1, 2.0)
	var ai := ATTIC_IN
	_box(e[0] + ai, e[1] - ai, CORNICE_Y[1], Plan.COLONNADE_H, e[2] + ai, e[3] - ai, wall, true, false, 1.4, 2.0)
	_coffer_glass()
	_floor_light()


## One giant pier at (x, d): plinth, cruciform stepped shaft, two capital steps.
func _column(x: float, d: float, sh: Callable) -> void:
	var ph: float = PLINTH[0]
	_box(x - ph, x + ph, 0.0, PLINTH[1], d - ph, d + ph, sh, true, false, 0.6, 1.7)
	var y0: float = PLINTH[1]
	var y1: float = CAPS[0][1]
	var la: float = SHAFT_ARM[0]
	var sa: float = SHAFT_ARM[1]
	_box(x - la, x + la, y0, y1, d - sa, d + sa, sh, false, false, 1.2, 3.0)
	_box(x - sa, x + sa, y0, y1, d - la, d + la, sh, false, false, 1.2, 3.0)
	var c := SHAFT_CORE
	_box(x - c, x + c, y0, y1, d - c, d + c, sh, false, false, 1.2, 3.0)
	for cp in CAPS:
		var h: float = cp[0]
		_box(x - h, x + h, float(cp[1]), float(cp[2]), d - h, d + h, sh, false, true, 0.4, 1.2)


## The lit glass ceiling of each coffer, a few cm under the frieze's soffit, facing down:
## hottest in its middle, the middle bays hotter; one thin bar along and across.
func _coffer_glass() -> void:
	var cof := _coffers()
	var y := YG + BEAM_Y[1] - 0.03
	b.fog = LIGHT_FOG
	for i in cof.size():
		var c: Array = cof[i]
		var x0 := _X(float(c[0]))
		var x1 := _X(float(c[1]))
		var d0: float = c[2]
		var d1: float = c[3]
		var cx := (x0 + x1) * 0.5
		var cd := (d0 + d1) * 0.5
		var hx := absf(x1 - x0) * 0.5
		var hd := (d1 - d0) * 0.5
		var heat: float = (float(BAY_I[i]) - 0.95) / 0.3
		var col := func(q: Vector3, _n: Vector3) -> Color:
			var u := Vector2((q.x - cx) / hx, (-q.z - cd) / hd).length() / 1.41
			var hot: Color = GLASS_MID.lerp(GLASS_HOT, heat)
			return hot.lerp(GLASS_LOW, clampf(u, 0.0, 1.0))
		var nx := 6
		var nd := 4
		for a in nx:
			for k in nd:
				var xa := lerpf(minf(x0, x1), maxf(x0, x1), float(a) / nx)
				var xb := lerpf(minf(x0, x1), maxf(x0, x1), float(a + 1) / nx)
				var za := -lerpf(d0, d1, float(k) / nd)
				var zb := -lerpf(d0, d1, float(k + 1) / nd)
				b.quad(Vector3(xa, y, za), Vector3(xb, y, za), Vector3(xb, y, zb), Vector3(xa, y, zb), col, Kit.N_DOWN)
		# bars
		var yb := y - 0.02
		var bw := 0.12
		b.quad(Vector3(cx - bw, yb, -d0), Vector3(cx + bw, yb, -d0), Vector3(cx + bw, yb, -d1), Vector3(cx - bw, yb, -d1), Color("#2a1f15"), Kit.N_DOWN)
		b.quad(Vector3(minf(x0, x1), yb, -cd + bw), Vector3(maxf(x0, x1), yb, -cd + bw), Vector3(maxf(x0, x1), yb, -cd - bw), Vector3(minf(x0, x1), yb, -cd - bw), Color("#2a1f15"), Kit.N_DOWN)
	b.fog = 1.0


## The coffers' light on the floor under and beside the hall: an additive grid a few cm above
## the base's DEEP floor quad.
func _floor_light() -> void:
	var cu0 := Color(1.0, 0.0, 1.0, LIGHT_FOG)
	var hue := Light.WARM
	var xa := _X(-51.3)
	var xb := _X(-26.0)
	var x0 := minf(xa, xb)
	var x1 := maxf(xa, xb)
	var d0 := -53.4
	var d1 := -8.0
	var cell := 0.7
	var nx := int(ceil((x1 - x0) / cell))
	var nd := int(ceil((d1 - d0) / cell))
	var y := YG + 0.045
	var grid: Array = []
	for j in nd + 1:
		var row: Array = []
		for i in nx + 1:
			var p := Vector3(lerpf(x0, x1, float(i) / nx), YG, -lerpf(d0, d1, float(j) / nd))
			var k := _floor_k(p.x * mir, -p.z) * FLOOR_GAIN
			if _in_plinth(p):
				k = 0.0
			row.append([Vector3(p.x, y, p.z), Color(hue.r, hue.g, hue.b, clampf(k, 0.0, 1.0))])
		grid.append(row)
	for j in nd:
		for i in nx:
			var q00: Array = grid[j][i]
			var q10: Array = grid[j][i + 1]
			var q11: Array = grid[j + 1][i + 1]
			var q01: Array = grid[j + 1][i]
			if (q00[1] as Color).a + (q10[1] as Color).a + (q11[1] as Color).a + (q01[1] as Color).a < 1e-3:
				continue
			for t in [[q00, q10, q11], [q00, q11, q01]]:
				for vv in t:
					b.glowbuf.add_vertex(vv[0], Vector3.UP, vv[1], Vector2.ZERO, Vector2.ZERO, cu0)


## The painted light on the floor at (x, d) in west coordinates: hottest on the hall's centre
## line under the middle bays, soft across the rows, fading out a few metres past the colonnade.
func _floor_k(x: float, d: float) -> float:
	var rx := _row_x()
	var xc := (float(rx[0]) + float(rx[1])) * 0.5
	var ax := (x - xc) / 6.5
	var kx := 1.0 / (1.0 + ax * ax)
	kx *= kx
	var cd: Array = Plan.COURT_COL_D
	var da: float = float(cd[0]) - 0.5
	var db: float = float(cd[cd.size() - 1]) + 0.5
	var od := maxf(maxf(da - d, d - db), 0.0) / 6.0
	var kd := 1.0 / (1.0 + od * od)
	kd *= kd
	var mid := (da + db) * 0.5
	var along := 1.0 - 0.25 * pow(absf(d - mid) / ((db - da) * 0.5), 2.0)
	var k := 0.5 * kx * kd * along
	# the shadow each pier throws outward from the hall
	for px in rx:
		for pd in cd:
			var vx := x - float(px)
			var vd := d - float(pd)
			var away := vx * signf(float(px) - xc)
			if away > 1.7:
				var spread := 1.7 + away * 0.35
				var t := absf(vd) / spread
				if t < 1.0:
					k *= lerpf(0.35, 1.0, smoothstep(0.55, 1.0, t))
	return k if k > 0.004 else 0.0


func _in_plinth(p: Vector3) -> bool:
	for r in Plan.COURT_COLUMNS:
		if p.x > float(r[0]) - 0.05 and p.x < float(r[1]) + 0.05 and -p.z > float(r[2]) - 0.05 and -p.z < float(r[3]) + 0.05:
			return true
	return false


# =====================================================================================
# the fountain
# =====================================================================================

const F_SEG := 40                      ## sides of the basin's round prisms
const F_STEP := [7.0, 0.35]            ## the low outer step: radius, height
const F_WALL := [5.7, 6.5, 1.1]        ## the basin wall: inner, outer radius, top above the floor
const F_CAP := [5.6, 6.6, 0.12]        ## its lighter cap strip
const F_WATER := 0.8                   ## the water surface above the floor
const F_STEM := [[1.7, 0.8, 1.7], [1.2, 1.7, 3.3], [0.8, 3.3, 5.0], [1.55, 5.0, 5.5]]   ## [radius, y0, y1]
const F_FAN_Y := 5.5                   ## the blades spring from here
## the big fan facing south / north: [angle deg, length]; the small one across it
const F_FAN := [[18.0, 3.6], [40.0, 4.6], [65.0, 5.4], [90.0, 5.8], [115.0, 5.4], [140.0, 4.6], [162.0, 3.6]]
const F_BLADE_W := [0.3, 0.95]         ## a blade's width at its foot and its end
const F_BLADE_T := 0.45                ## its thickness
const WATER_HOT := Color("#b8773e")
const WATER_RIM := Color("#5e3d24")

var FC := Vector3.ZERO                 ## the fountain's centre on the floor (world)


## The fountain's light at p: from the water, warm at the foot of the blades and stem, fading
## upward; faces turned down take none, faces turned up (only DEEP tops) none either.
func fountain_k(p: Vector3, n: Vector3) -> float:
	if absf(n.y) > 0.5:
		return 0.0
	var r := Vector2(p.x - FC.x, p.z - FC.z).length()
	if r > F_WALL[0]:
		return 0.0
	# the water lights the stem's foot ...
	var h := maxf(p.y - (FC.y + F_WATER), 0.0) / 2.2
	var a := 1.0 / (1.0 + h * h)
	var k := 0.55 * a * a
	# ... and a lit dish under the fan lights the blades from their roots, fading out along them
	var sp := FC + Vector3(0, F_FAN_Y, 0)
	if p.y > sp.y - 0.6:
		var dd := (p - sp).length() / 3.6
		var c := 1.0 / (1.0 + dd * dd)
		k += 1.0 * c * c
	return k


func fstone_sh(p: Vector3, n: Vector3) -> Color:
	return Light.add(Plan.stone_col(Plan.WALL, p, n), fountain_k(p, n))


func fwall_sh(p: Vector3, n: Vector3) -> Color:
	# the basin wall: its inner face lit by the water, its outer face plain stone
	var inward := Vector2(FC.x - p.x, FC.z - p.z).normalized().dot(Vector2(n.x, n.z)) > 0.0
	var base := Plan.stone_col(Plan.wall_base(n), p, n)
	if inward:
		return Light.add(base, 0.75)
	return base


func fcap_sh(p: Vector3, n: Vector3) -> Color:
	if absf(n.y) > 0.5:
		return Plan.DEEP
	var base := Plan.stone_col(Plan.PIER, p, n).lerp(Plan.EDGE, 0.4)
	var inward := Vector2(FC.x - p.x, FC.z - p.z).normalized().dot(Vector2(n.x, n.z)) > 0.0
	return Light.add(base, 0.9 if inward else 0.12)


func water_sh(p: Vector3, _n: Vector3) -> Color:
	var r := Vector2(p.x - FC.x, p.z - FC.z).length() / F_WALL[0]
	return WATER_HOT.lerp(WATER_RIM, clampf(r, 0.0, 1.0))


## A closed round ring (a prism between radii r0 < r1, y0..y1 world); r0 = 0: a disc.
func _ring(r0: float, r1: float, y0: float, y1: float, side_sh, top := true, bottom := false) -> void:
	for i in F_SEG:
		var a0 := TAU * float(i) / F_SEG
		var a1 := TAU * float(i + 1) / F_SEG
		var e0 := Vector3(cos(a0), 0, sin(a0))
		var e1 := Vector3(cos(a1), 0, sin(a1))
		var em := (e0 + e1).normalized()
		var o0 := FC + e0 * r1
		var o1 := FC + e1 * r1
		var i0 := FC + e0 * r0
		var i1 := FC + e1 * r0
		var dy0 := Vector3(0, y0 - FC.y, 0)
		var dy1 := Vector3(0, y1 - FC.y, 0)
		b.quad(o0 + dy0, o1 + dy0, o1 + dy1, o0 + dy1, side_sh, em)
		if r0 > 0.0:
			b.quad(i0 + dy0, i1 + dy0, i1 + dy1, i0 + dy1, side_sh, -em)
		if top:
			if r0 > 0.0:
				b.quad(i0 + dy1, i1 + dy1, o1 + dy1, o0 + dy1, Plan.DEEP, Vector3.UP)
			else:
				b.tri(FC + dy1, o0 + dy1, o1 + dy1, Plan.DEEP, Vector3.UP)
		if bottom:
			if r0 > 0.0:
				b.quad(i0 + dy0, i1 + dy0, o1 + dy0, o0 + dy0, Plan.DEEP, Vector3.DOWN)
			else:
				b.tri(FC + dy0, o0 + dy0, o1 + dy0, Plan.DEEP, Vector3.DOWN)


## A closed flat plate: the polygon (u, y) in the vertical plane through c spanned by the
## horizontal unit u and up, thickness t along n = u x up (both faces, all sides).
func _plate(poly: PackedVector2Array, c: Vector3, u: Vector3, t: float, sh) -> void:
	var n := u.cross(Vector3.UP).normalized()
	var h := n * (t * 0.5)
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for q in poly:
		var p := c + u * q.x + Vector3(0, q.y, 0)
		front.append(p + h)
		back.append(p - h)
	b.poly(front, sh, n)
	b.poly(back, sh, -n)
	var m := poly.size()
	var area := 0.0
	for i in m:
		area += poly[i].x * poly[(i + 1) % m].y - poly[(i + 1) % m].x * poly[i].y
	for i in m:
		var j := (i + 1) % m
		var dv: Vector2 = poly[j] - poly[i]
		var n2 := Vector2(dv.y, -dv.x).normalized() if area > 0.0 else Vector2(-dv.y, dv.x).normalized()
		var nw := (u * n2.x + Vector3(0, n2.y, 0)).normalized()
		# cut long sides so the light's fade shows
		var steps := maxi(1, int(ceil(dv.length() / 1.0)))
		for s in steps:
			var ta := float(s) / steps
			var tb := float(s + 1) / steps
			b.quad(front[i].lerp(front[j], ta), front[i].lerp(front[j], tb), back[i].lerp(back[j], tb), back[i].lerp(back[j], ta), sh, nw)


## One blade of a fan: from the spring point along the angle, tapering out, its end stepped.
func _blade(ang: float, length: float, c: Vector3, u: Vector3, sh) -> void:
	var th := deg_to_rad(ang)
	var dir := Vector2(cos(th), sin(th))
	var perp := Vector2(-dir.y, dir.x)
	var r0 := 0.6
	var w0: float = F_BLADE_W[0] * 0.5
	var w1: float = F_BLADE_W[1] * 0.5
	var r1 := length - 0.7
	var poly := PackedVector2Array()
	var segs := maxi(2, int(ceil((r1 - r0) / 1.0)))
	# one side out, the stepped end, the other side back
	for i in segs + 1:
		var r := lerpf(r0, r1, float(i) / segs)
		poly.append(dir * r - perp * lerpf(w0, w1, float(i) / segs))
	poly.append(dir * r1 - perp * w1 * 0.55)
	poly.append(dir * length - perp * w1 * 0.55)
	poly.append(dir * length + perp * w1 * 0.55)
	poly.append(dir * r1 + perp * w1 * 0.55)
	for i in range(segs, -1, -1):
		var r := lerpf(r0, r1, float(i) / segs)
		poly.append(dir * r + perp * lerpf(w0, w1, float(i) / segs))
	_plate(poly, c, u, F_BLADE_T, sh)


func _fountain() -> void:
	var fo: Array = Plan.GRAND_FOUNTAIN
	FC = Vector3(float(fo[0]), YG, -float(fo[1]))
	var stone := Callable(self, "fstone_sh")
	var wall := Callable(self, "fwall_sh")
	var cap := Callable(self, "fcap_sh")
	# the low step, the wall and its cap
	_ring(0.0, F_STEP[0], YG, YG + F_STEP[1], Callable(self, "fwall_sh"), true, false)
	_ring(F_WALL[0], F_WALL[1], YG + F_STEP[1], YG + F_WALL[2] - F_CAP[2], wall, false, false)
	_ring(F_CAP[0], F_CAP[1], YG + F_WALL[2] - F_CAP[2], YG + F_WALL[2], cap, true, true)
	# the water: a calm glowing disc
	b.fog = LIGHT_FOG
	var wsh := Callable(self, "water_sh")
	for i in F_SEG:
		var a0 := TAU * float(i) / F_SEG
		var a1 := TAU * float(i + 1) / F_SEG
		var rr := [0.0, 1.5, 3.0, 4.5, F_WALL[0] + 0.02]
		for k in rr.size() - 1:
			var ra: float = rr[k]
			var rb: float = rr[k + 1]
			var p00 := FC + Vector3(cos(a0) * ra, F_WATER, sin(a0) * ra)
			var p01 := FC + Vector3(cos(a1) * ra, F_WATER, sin(a1) * ra)
			var p10 := FC + Vector3(cos(a0) * rb, F_WATER, sin(a0) * rb)
			var p11 := FC + Vector3(cos(a1) * rb, F_WATER, sin(a1) * rb)
			if k == 0:
				b.tri(p00, p10, p11, wsh, Vector3.UP)
			else:
				b.quad(p00, p01, p11, p10, wsh, Vector3.UP)
	b.fog = 1.0
	# the stem
	# (each drum closes its underside too: a wider drum on a narrower one shows it from the floor)
	for st in F_STEM:
		_ring(0.0, float(st[0]), YG + float(st[1]), YG + float(st[2]), stone, true, true)
	# the fans: the big one in the plane facing south, the small one across it
	var c := FC + Vector3(0, F_FAN_Y, 0)
	for bl in F_FAN:
		_blade(float(bl[0]), float(bl[1]), c, Vector3.RIGHT, stone)
	# the hub: a half disc over the blades' roots, thicker than they are
	var hub := PackedVector2Array()
	for i in 13:
		var th := PI * float(i) / 12.0
		hub.append(Vector2(cos(th), sin(th)) * 1.5)
	_plate(hub, c, Vector3.RIGHT, 1.1, stone)
	# the light round the basin on the floor
	_fountain_floor()


func _fountain_floor() -> void:
	var cu0 := Color(1.0, 0.0, 1.0, LIGHT_FOG)
	var hue := Light.WARM
	var r_in: float = F_STEP[0] - 0.02
	var r_out := F_STEP[0] + 7.0
	var nr := 10
	for i in F_SEG * 2:
		var a0 := TAU * float(i) / (F_SEG * 2)
		var a1 := TAU * float(i + 1) / (F_SEG * 2)
		for k in nr:
			var ra := lerpf(r_in, r_out, float(k) / nr)
			var rb := lerpf(r_in, r_out, float(k + 1) / nr)
			var ka := _ffloor_k(ra)
			var kb := _ffloor_k(rb)
			var ca := Color(hue.r, hue.g, hue.b, ka)
			var cb := Color(hue.r, hue.g, hue.b, kb)
			var p00 := FC + Vector3(cos(a0) * ra, 0.045, sin(a0) * ra)
			var p01 := FC + Vector3(cos(a1) * ra, 0.045, sin(a1) * ra)
			var p10 := FC + Vector3(cos(a0) * rb, 0.045, sin(a0) * rb)
			var p11 := FC + Vector3(cos(a1) * rb, 0.045, sin(a1) * rb)
			for t in [[[p00, ca], [p10, cb], [p11, cb]], [[p00, ca], [p11, cb], [p01, ca]]]:
				for vv in t:
					b.glowbuf.add_vertex(vv[0], Vector3.UP, vv[1], Vector2.ZERO, Vector2.ZERO, cu0)


func _ffloor_k(r: float) -> float:
	var t := (r - F_STEP[0]) / 3.2
	var a := 1.0 / (1.0 + t * t)
	return 0.26 * a * a * (1.0 - smoothstep(4.0, 7.0, r - F_STEP[0]))


# =====================================================================================
# the frieze relief: layered fans in the bays, vertical keys over the piers
# =====================================================================================

## The frieze's four faces: [origin on the face at the frieze's foot (world), u along (world),
## outward normal, the positions of the fans along u, the positions of the keys along u, lit].
func _frieze_faces() -> Array:
	var e := ENT
	var fi := FRIEZE_IN
	var y := YG + float(FRIEZE_Y[0])
	var x_out := _X(e[0] + fi)
	var x_in := _X(e[1] - fi)
	var d_s: float = e[2] + fi
	var d_n: float = e[3] - fi
	var cd: Array = Plan.COURT_COL_D
	var bays: Array = []
	for i in cd.size() - 1:
		bays.append((float(cd[i]) + float(cd[i + 1])) * 0.5)
	var rx := _row_x()
	var xm := (float(rx[0]) + float(rx[1])) * 0.5
	var out: Array = []
	# long faces: u runs along world -z (north) on the east-facing one, +z on the west-facing one
	for side in [0, 1]:
		var xf: float = x_out if side == 0 else x_in
		var nx: float = -mir if side == 0 else mir
		var n := Vector3(nx, 0, 0)
		var u := Vector3(0, 0, -1) if nx > 0.0 else Vector3(0, 0, 1)
		var o := Vector3(xf, y, 0)
		var fpos: Array = []
		var kpos: Array = []
		for d in bays:
			fpos.append((Vector3(0, 0, -float(d))).dot(u))
		for d in cd:
			kpos.append((Vector3(0, 0, -float(d))).dot(u))
		out.append([o, u, n, fpos, kpos, FAN_LIT[side]])
	# end faces: south (u = +x) and north (u = -x)
	for side in [2, 3]:
		var n := Kit.N_SOUTH if side == 2 else Kit.N_NORTH
		var u := Vector3.RIGHT if side == 2 else Vector3.LEFT
		var df: float = d_s if side == 2 else d_n
		var o := Vector3(0, y, -df)
		var fpos: Array = [Vector3(_X(xm), 0, 0).dot(u)]
		var kpos: Array = []
		for x in rx:
			kpos.append(Vector3(_X(float(x)), 0, 0).dot(u))
		out.append([o, u, n, fpos, kpos, FAN_LIT[side]])
	return out


func _fan_sources() -> void:
	src_fan = []
	for f in _frieze_faces():
		if float(f[5]) <= 0.0:
			continue
		var o: Vector3 = f[0]
		var u: Vector3 = f[1]
		var n: Vector3 = f[2]
		for t in f[3]:
			src_fan.append([o + u * float(t) + n * 0.9 + Vector3(0, -0.2, 0), float(f[5]), n])


func _frieze() -> void:
	var sh := Callable(self, "relief_sh")
	var fh: float = float(FRIEZE_Y[1]) - float(FRIEZE_Y[0])
	for f in _frieze_faces():
		var o: Vector3 = f[0]
		var u: Vector3 = f[1]
		var n: Vector3 = f[2]
		# the fans: a sunburst of wedge blades with gaps, a half disc on it, a small hub on that
		for t in f[3]:
			var base := o + u * float(t)
			var nb := 7
			var gap := deg_to_rad(5.0)
			for i in nb:
				var t0 := PI * float(i) / nb + gap * 0.5
				var t1 := PI * float(i + 1) / nb - gap * 0.5
				var wedge := PackedVector2Array()
				var ri: float = FAN_R[1] - 0.3
				var ro: float = FAN_R[0]
				for k in 5:
					var th := lerpf(t0, t1, float(k) / 4.0)
					wedge.append(Vector2(cos(th), sin(th)) * ro)
				wedge.append(Vector2(cos(t1), sin(t1)) * ri)
				wedge.append(Vector2(cos(t0), sin(t0)) * ri)
				wedge.reverse()
				_plate(wedge, base + n * (FAN_T * 0.5), u, FAN_T, sh)
			for li in [1, 2]:
				var r: float = FAN_R[li]
				var poly := PackedVector2Array()
				var seg := 16
				for i in seg + 1:
					var th := PI * float(i) / seg
					poly.append(Vector2(cos(th) * r, sin(th) * r))
				_plate(poly, base + n * (FAN_T * (float(li) + 0.5)), u, FAN_T, sh)
		# the keys over the piers: three vertical bars, full frieze height
		for t in f[4]:
			for kk in [-1.0, 0.0, 1.0]:
				var tc := float(t) + float(kk) * KEY_W * 2.0
				var bar := PackedVector2Array([Vector2(-KEY_W * 0.5, 0.0), Vector2(KEY_W * 0.5, 0.0), Vector2(KEY_W * 0.5, fh - 0.25), Vector2(-KEY_W * 0.5, fh - 0.25)])
				_plate(bar, o + u * tc + n * (KEY_O * 0.5), u, KEY_O, sh)
