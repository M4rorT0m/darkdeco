extends RefCounted
## SERAPHINE • the residents' entrance
## FORM   Four nested, pointed stone reveals. Their keystone is a long lozenge with
##        upswept wings, like the pendant in the opening of the tower.
## LIGHT  Amber from the doors, the tall light over them and the canopy soffit.
##        The grille throws narrow, tapering shadows across the threshold.
## LIMITS The foundation supplies the floor. The front wall stands behind the doors.
##        Everything is measured up and out from its foot, looking north from +z.
##        The east and west ends of the court stay clear for arrivals by air.

const Plan = preload("res://seraphine/plan.gd")
const Light = preload("res://tower/light.gd")
const Paint = preload("res://tower/paint.gd")

const GLASS := 5.4
const GLASS_Z := 0.18
const SHOULDER := 22.0
const PEAK := 35.0
const COURT := Plan.BASE - Plan.FRONT
const RAIL := 1.17
const COLUMN := 7.9
const COLUMN_Z := 9.5
const LINTEL := 5.35
const METAL := Color("#40525a")
const INK := Color("#0c1419")

var b
var foot: Vector3
var sources: Array


func build(builder) -> void:
	b = builder
	b.fog = 1.0
	foot = Vector3(0, Plan.entry_y(), Plan.FRONT)
	b.view_origin = foot + Vector3.BACK * 1000.0
	sources = [
		Light.area(_at(0, 2.4, 0), Vector3.BACK, Vector3.RIGHT * GLASS, Vector3.UP * 2.4,
			1.12, 8.6, Vector2(0.65, 0.12), 0.2),
		Light.area(_at(0, 15, 0), Vector3.BACK, Vector3.RIGHT * GLASS, Vector3.UP * 10,
			0.96, 7.0, Vector2(0.7, 0.86), 0.22),
		Light.area(_at(0, LINTEL, 6), Vector3.DOWN, Vector3.RIGHT * 5.5, Vector3.BACK * 3.0,
			0.58, 6.0),
	]
	# The whole deck and the wall at its back. Closed entrance, no interior yet.
	_block(-Plan.BASE, Plan.BASE, -0.8, 0, 0, COURT)
	_block(-Plan.BASE, Plan.BASE, 0, 4, -1.0, 0)
	_block(-GLASS, GLASS, 0, 4, 0, GLASS_Z + 0.14)
	_glass()
	_gate()
	_crest()
	_canopy()
	_floor()
	_balustrade()
	for s: float in [-1.0, 1.0]:
		_standard(s)
		_palm(s * 4.18, 1.46)
		_torchere(s * 22, 12.5)


func _at(x: float, y: float, z: float) -> Vector3:
	return foot + Vector3(x, y, z)


func _block(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	b.solid_between(_at(x0, y0, z0), _at(x1, y1, z1))


func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, shade) -> void:
	b.box(_at(x0, y0, z0), _at(x1, y1, z1), shade)


## Closed relief cut to an elevation, mirrored in the centre of the doors.
func _panel(s: float, outline: Array, back: float, front: float, shade) -> void:
	var points := PackedVector2Array()
	for q: Vector2 in outline:
		points.append(Vector2(q.x * s, foot.y + q.y))
	b.prism_z(points, -foot.z - front, -foot.z - back, shade)


func _stone(p: Vector3, n: Vector3, base: Color, strength: float) -> Color:
	var c := Plan.stone_col(base, p, n)
	if n.y > 0.95:
		return c
	return Light.lit(c, p, n, sources, strength, 0.32)


func _shade(c: Color, gain := 1.0) -> Callable:
	return _stone.bind(c, gain)


func _glass_col(p: Vector3, _n: Vector3) -> Color:
	var h := p.y - foot.y
	if h < LINTEL:
		return Light.WARM_HOT.lerp(Color("#b5753a"), smoothstep(1, LINTEL, h))
	return Plan.LIT_HOT.lerp(Color("#805534"), smoothstep(LINTEL, PEAK, h))


## Lozenge tracery over a transom and paired doors. The folds are broad enough to
## read above the canopy, the brass-edged handles are sized to a hand.
func _glass() -> void:
	for h: Vector2 in [Vector2(0, 1), Vector2(1, 3), Vector2(3, LINTEL - 0.1),
			Vector2(LINTEL - 0.1, LINTEL + 0.5), Vector2(LINTEL + 0.5, 15), Vector2(15, SHOULDER)]:
		_box(-GLASS, GLASS, h.x, h.y, 0, GLASS_Z, _glass_col)
	_panel(1, [Vector2(-GLASS, SHOULDER), Vector2(GLASS, SHOULDER), Vector2(0, PEAK)],
		0, GLASS_Z, _glass_col)
	var metal := _shade(INK, 0.08)
	var z := GLASS_Z + 0.12
	for s: float in [-1.0, 1.0]:
		# The two sidelights and the uprights at the doors.
		for x in [1.65, 3.25]:
			_box(s * (x - 0.086), s * (x + 0.086), 0, LINTEL + 0.1, GLASS_Z, z, metal)
		_box(s * 0.21, s * 0.266, 0.72, 1.65, z, z + 0.085, _shade(METAL))
		for h in [0.79, 1.58]:
			_box(s * 0.2, s * 0.28, h, h + 0.055, GLASS_Z, z, metal)
		# Fine nested V cuts in the lower transom.
		for h in [3.1, 3.55]:
			b.beam(_at(0, h, z), _at(s * GLASS, h + 1.55, z), 0.1, 0.068, metal)
		# One tall diamond between the two fan blades above the awning.
		var elbow := _at(s * 2.35, 18, z)
		b.beam(_at(0, 7.3, z), elbow, 0.18, 0.18, metal)
		b.beam(elbow, _at(0, 30, z), 0.18, 0.18, metal)
		b.beam(_at(s * 2.35, 6.1, z), elbow, 0.18, 0.19, metal)
		b.beam(elbow, _at(s * GLASS, SHOULDER, z), 0.18, 0.18, metal)
		b.beam(elbow, _at(0, 15.0, z), 0.15, 0.13, metal)
	_box(-GLASS, GLASS, 0, 0.16, GLASS_Z, z + 0.02, metal)
	_box(-GLASS, GLASS, 3.0, 3.13, GLASS_Z, z + 0.02, metal)
	_box(-GLASS, GLASS, LINTEL - 0.1, LINTEL + 0.14, GLASS_Z, z + 0.02, metal)
	_box(-0.055, 0.055, 0, 3.13, GLASS_Z, z, metal)
	_box(-0.085, 0.085, 15.0, PEAK, GLASS_Z, z, metal)


## [half-width, shoulder, apex, depth]. Each step is its own pair of jambs
## and a mitred head. The depth of each one is also its blocking footprint.
func _gate() -> void:
	var steps := [
		[GLASS, SHOULDER, PEAK, 1.15],
		[6.15, 22.3, 36.6, 2.45],
		[7.7, 23.2, 39.9, 3.85],
		[9.9, 24.7, 44.0, 5.25],
		[12.6, 26.0, 49.0, 0],
	]
	for s: float in [-1.0, 1.0]:
		for i in steps.size() - 1:
			var a: Array = steps[i]
			var c: Array = steps[i + 1]
			var sh := _shade([METAL, Plan.DEEP, Plan.PIER, Plan.WALL][i])
			var x0: float = a[0]
			var x1: float = c[0]
			var z: float = a[3]
			var h := 0.0
			for y: float in [LINTEL, 8.0, 16.0, a[1]]:
				_box(s * x0, s * x1, h, y, -0.03, z, sh)
				h = y
			_block(s * x0, s * x1, 0, 4.0, 0, z + 0.08)
			_panel(s, [Vector2(x0, h), Vector2(x1, h), Vector2(x1, c[1]),
				Vector2(0, c[2]), Vector2(0, a[2])], -0.03, z, sh)
			# One edge picks up the light on the way round the reveal.
			var edge := _shade(METAL, 1.4)
			_box(s * x0, s * (x0 + 0.14), 0, h, z, z + 0.08, edge)
			b.beam(_at(s * x0, h, z), _at(0, a[2], z), 0.17, 0.15, edge)
		# Tapering shoulders and two sconces on the outer piers.
		for i in 3:
			var x := 12.6 + i * 4.1
			var h := 35.0 - i * 6.0
			var z := 4.2 - i * 1.1
			var front := _shade(Plan.PIER if i != 1 else Plan.WALL)
			_panel(s, [Vector2(x, 0), Vector2(x + 4.1, 0), Vector2(x + 4.1, h - 4.8),
				Vector2(x, h)], 0, z, front)
			_block(s * x, s * (x + 4.1), 0, 4, 0, z)
		_sconce(s)


func _sconce(s: float) -> void:
	var x := s * 14.65
	_box(x - 0.82, x + 0.82, 3.4, 25.8, 4.2, 4.46, Plan.DEEP)
	_box(x - 0.46, x + 0.46, 4.2, 19.4, 4.46, 4.8, _sconce_glass)
	var src := Paint.segment(_at(x, 4.3, 5.0), _at(x, 19.3, 5.0), 6.0, 0.92, Plan.LIT)
	src.sb = 0.28
	Paint.spill(b, _at(x - 2.05, 0, 4.2), Vector3.RIGHT * 4.1, Vector3.UP * 26,
		8, 16, Vector3.BACK, [src])
	Paint.spill(b, _at(x - 0.82, 3.4, 4.46), Vector3.RIGHT * 1.64, Vector3.UP * 22.4,
		4, 10, Vector3.BACK, [src])
	Paint.spill(b, _at(x - 5, 0, 4.2), Vector3.RIGHT * 10, Vector3.BACK * 6,
		8, 6, Vector3.UP, [src], 0.04)


func _sconce_glass(p: Vector3, _n: Vector3) -> Color:
	return Plan.LIT_HOT.lerp(Color("#995f34"), smoothstep(4, 19, p.y - foot.y))


## Wide, swept wings folded behind the diamond keystone.
func _crest() -> void:
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var x := 31.5 - i * 4.15
			var h := 65.0 - i * 6.8
			var z := 0.6 + i * 0.58
			var y0 := 52.0 - i * 5.5
			_panel(s, [Vector2(0, y0), Vector2(x, h), Vector2(x, h - 4.6),
				Vector2(0, y0 - 4.8)], 0, z, _feather)
			b.beam(_at(0, y0, z), _at(x * s, h, z), 0.24, 0.36, _shade(METAL))
	var y := 55.0
	var cuts := [Vector3(7, 16, 5.45), Vector3(5.4, 13.5, 5.83),
			Vector3(3.1, 8.5, 6.1), Vector3(1.35, 4.85, 6.36)]
	var colors := [Plan.PIER, Plan.DEEP, METAL, Plan.LIT_HOT]
	for i in cuts.size():
		var cut: Vector3 = cuts[i]
		var outline := [Vector2(0, y - cut.y), Vector2(cut.x, y),
			Vector2(0, y + cut.y), Vector2(-cut.x, y)]
		_panel(1.0, outline, 0, cut.z, colors[i])
	b.glow(_at(0, y, 6.54), 9, Plan.LIT, 0.65, 2.6, 1, 0.8, 1.65)


func _feather(p: Vector3, n: Vector3) -> Color:
	var c := Plan.stone_col(Plan.PIER, p, n)
	var k := 1.0 - smoothstep(0.0, 19.0, absf(p.x))
	return Light.add(c, k * 0.12)


## A shallow, chamfered canopy with a luminous lip and stepped soffit.
func _canopy() -> void:
	for tier in [[0, 0.36, 0], [0.36, 0.53, 0.12], [0.53, 1.30, 0.26], [1.3, 1.6, 0.58]]:
		var o: float = tier[2]
		var rim := [Vector2(-10 - o, 0), Vector2(-10 - o, -9 - o),
			Vector2(-7.6 - o, -11.4 - o), Vector2(7.6 + o, -11.4 - o),
			Vector2(10 + o, -9 - o), Vector2(10 + o, 0)]
		for i in rim.size():
			rim[i].y -= foot.z
		var base := LINTEL + foot.y
		b.prism_y(rim, base + tier[0], base + tier[1], _fascia.bind(tier[0] == 0.36))
	# Three opaline ceiling panels.
	var lamps := []
	for i in 3:
		var x := (i - 1) * 3.25
		_box(x - 1.16, x + 1.16, LINTEL - 0.09, LINTEL, 0.48, 9.9, Plan.LIT_HOT)
		lamps.append(Paint.segment(_at(x, LINTEL - 0.32, 0.8), _at(x, LINTEL - 0.32, 9.6),
			7.0, 1.45, Plan.LIT, 0.8))
		for j in 4:
			var z := 2.5 + j * 2.0
			_box(x - 1.2, x + 1.2, LINTEL - 0.13, LINTEL, z, z + 0.07, _shade(INK, 0.08))
	Paint.spill(b, _at(-7.6, LINTEL, 0), Vector3.RIGHT * 15.2, Vector3.BACK * 11.4,
		28, 8, Vector3.DOWN, lamps, 0.02)
	# The crest is repeated at a scale legible from a car.
	for s: float in [-1, 1]:
		for i in 3:
			var h := LINTEL + 1.32 - 0.25 * i
			var reach := 4.5 - i * 0.72
			_panel(s, [Vector2(0, h - 0.17), Vector2(reach, h), Vector2(reach, h - 0.08),
				Vector2(0, h - 0.28)], 11.59, 11.77, _shade(METAL))
	var y := LINTEL + 0.9
	_panel(1, [Vector2(0, y - 1.1), Vector2(0.55, y), Vector2(0, y + 1.1),
		Vector2(-0.55, y)], 11.38, 12.06, _shade(Plan.DEEP))
	_panel(1, [Vector2(0, y - 0.74), Vector2(0.35, y), Vector2(0, y + 0.74),
		Vector2(-0.35, y)], 12.06, 12.13, Plan.LIT_HOT)
	b.glow(_at(0, y, 12.16), 1.65, Plan.LIT, 0.55, 2.6, 1, 0.8, 1.4)


func _fascia(p: Vector3, n: Vector3, lit: bool) -> Color:
	var y := p.y - foot.y - LINTEL
	if absf(n.y) < 0.5 and lit:
		return Plan.LIT_HOT
	var spill := 0.18 * (1.0 - smoothstep(0.0, 0.68, absf(y - 0.45)))
	if n.y < -0.5:
		spill *= 0.35
	return Light.add(Plan.stone_col(INK, p, n), spill if n.y < 0.5 else 0.0)


func _standard(s: float) -> void:
	var x := s * COLUMN
	var z := COLUMN_Z
	var src := Paint.segment(_at(x, 1.55, z), _at(x, 4.1, z), 4.5, 0.85, Plan.LIT)
	var sh := func(p: Vector3, n: Vector3) -> Color:
		var start := _stone(p, n, Plan.DEEP, 0.1)
		var dist := maxf(p.y - foot.y - 4.18, foot.y + 1.42 - p.y)
		return Light.add(start, 0.24 * (1.0 - smoothstep(0, 0.65, dist)))
	# Shaped luminous uprights carrying the two outer corners of the canopy.
	for section in [[0, 0.22, 0.63, 0.63], [0.22, 1.36, 0.56, 0.32],
			[1.36, 1.45, 0.44, 0.44], [1.45, 4.18, 0.31, 0.31], [4.18, 4.3, 0.4, 0.4],
			[4.3, LINTEL, 0.34, 0.68]]:
		var low := PackedVector3Array()
		var high := PackedVector3Array()
		for c in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
			low.append(_at(x, section[0], z) + c * section[2])
			high.append(_at(x, section[1], z) + c * section[3])
		if section[0] == 1.45:
			b.loft(low, high, Plan.LIT_HOT)
		else:
			b.loft(low, high, sh)
	for a: float in [-0.31, 0.31]:
		for d: float in [-0.31, 0.31]:
			_box(x + a - 0.04, x + a + 0.04, 1.45, 4.18, z + d - 0.04, z + d + 0.04, INK)
	_block(x - 0.63, x + 0.63, 0, 1.45, z - 0.63, z + 0.63)
	_block(x - 0.35, x + 0.35, 1.45, 4.18, z - 0.35, z + 0.35)
	b.glow(_at(x, 2.8, z + 0.4), 2.2, Plan.LIT, 0.24, 2.3, 1, 0.7, 1.6)
	_side_halo(_at(x, 2.8, z), 1.5, 3.5)
	Paint.spill(b, _at(x - 4.5, 0, z - 4.5), Vector3.RIGHT * 9, Vector3.BACK * 9,
		10, 10, Vector3.UP, [src], 0.04)


## The court lights repeat the winged lozenge. Three cut-glass blades rise
## from each fluted pedestal, framed against the dark bays beyond the gate.
func _torchere(x: float, z: float) -> void:
	var src := Paint.segment(_at(x - 1.25, 3.6, z), _at(x + 1.25, 3.6, z),
		7.4, 1.8, Plan.LIT, 0.75)
	var sh := func(p: Vector3, n: Vector3) -> Color:
		var rise := p.y - foot.y
		var k := 0.42 * smoothstep(0.5, 3.1, rise) * (1.0 - smoothstep(3.1, 5.2, rise))
		var stone := Plan.stone_col(Plan.PIER if n.x > 0 else Plan.WALL, p, n)
		return Light.add(stone, k)
	for step in [[0, 0.22, 1.24, 1.24], [0.22, 0.41, 1.08, 1.08],
			[0.41, 2.12, 0.82, 0.62], [2.12, 2.5, 0.62, 1.14],
			[2.5, 3.08, 1.14, 1.78], [3.08, 3.24, 1.9, 1.9]]:
		var a := PackedVector3Array()
		var c := PackedVector3Array()
		for i in 8:
			var angle := TAU * (i + 0.5) / 8.0
			var axis := Vector3(cos(angle), 0, sin(angle) * 0.66)
			a.append(_at(x, step[0], z) + axis * step[2])
			c.append(_at(x, step[1], z) + axis * step[3])
		b.loft(a, c, sh)
	_block(x - 1.15, x + 1.15, 0, 2.5, z - 0.76, z + 0.76)
	_block(x - 1.75, x + 1.75, 2.5, 3.24, z - 1.16, z + 1.16)
	for i in range(-1, 2):
		var mid := x + i * 0.96
		var peak := 7.24 if i == 0 else 5.58
		var profile := [Vector2(mid - 0.41, 3.24), Vector2(mid - 0.41, peak - 0.95),
			Vector2(mid, peak), Vector2(mid + 0.41, peak - 0.95), Vector2(mid + 0.41, 3.24)]
		var hue := func(p: Vector3, n: Vector3) -> Color:
			var t := smoothstep(3.24, peak, p.y - foot.y)
			return Light.WARM_HOT.lerp(Plan.LIT, t * 0.85 + 0.15 * absf(n.x))
		_panel(1, profile, z - 0.32, z + 0.32, hue)
		_box(mid - 0.042, mid + 0.042, 3.24, peak, z + 0.32, z + 0.36, sh)
	var centre := _at(x, 4.6, z + 0.42)
	b.glow(centre, 4.3, Plan.LIT, 0.47, 2.6, 1, 0.94, 1.22)
	_side_halo(_at(x, 4.6, z), 3.4, 5.2)
	Paint.spill(b, _at(x - 7.4, 0, z - 7.4), Vector3.RIGHT * 14.8, Vector3.BACK * 14.8,
		12, 10, Vector3.UP, [src], 0.034)


## A second, narrower halo for a freestanding lamp seen along the court.
func _side_halo(c: Vector3, width: float, height: float) -> void:
	var clear := Color(Plan.LIT, 0.0)
	var prev := c + Vector3.BACK * width
	for i in range(1, 17):
		var a := TAU * i / 16.0
		var next := c + Vector3.BACK * width * cos(a) + Vector3.UP * height * sin(a)
		b.glow_poly(PackedVector3Array([c, prev, next]), [Plan.LIT, clear, clear], 0.14)
		prev = next


## Door light on near-black paving. Project bright stripes between the actual
## mullions, widening on the walk and fading well before the outer rail.
func _floor() -> void:
	var cuts := [-GLASS, -3.4, -3.1, -1.78, -1.52, -0.1, 0.1, 1.52, 1.78, 3.1, 3.4, GLASS]
	var zs := [GLASS_Z, 1.0, 3.0, 5.0, 7.0, 10.0, 13.5, 17.0, COURT]
	for i in cuts.size() - 1:
		var gain := 0.78 if i % 2 == 0 else 0.19
		var sh := func(p: Vector3, n: Vector3) -> Color:
			var fade := 1.0 - smoothstep(9.0, COURT, p.z - foot.z)
			return Light.lit(Plan.DEEP, p, n, sources, gain * fade)
		for j in zs.size() - 1:
			var near_z: float = zs[j]
			var far_z: float = zs[j + 1]
			b.quad(_floor_point(cuts[i], near_z), _floor_point(cuts[i + 1], near_z),
				_floor_point(cuts[i + 1], far_z), _floor_point(cuts[i], far_z), sh, Vector3.UP)


func _floor_point(x: float, z: float) -> Vector3:
	return _at(x * (1.0 + z * 0.105), 0.018, z)


func _balustrade() -> void:
	var a := Plan.BASE - 0.19
	var z := COURT - 0.19
	var edge := PackedVector3Array([_at(-a, 0, 0), _at(-a, 0, z), _at(a, 0, z), _at(a, 0, 0)])
	# Enough cross section for the slimmer middle bar to keep both of
	# its end caps when L4 rises above 600 m at maximum layer spacing.
	var thickness := 0.125
	b.railing(edge, _shade(Plan.PIER, 0.3), {"height": RAIL, "post_w": 0.11, "rail_h": thickness,
		"rail_w": 0.16, "spacing": 2.8, "mid_frac": 0.65})
	for i in edge.size() - 1:
		var start := edge[i]
		var end := edge[i + 1]
		var ext := Vector3(0.19, 0, 0.19)
		var low := start.min(end) - ext
		var high := start.max(end) + ext
		low.z = maxf(foot.z, low.z)
		b.box(low, high + Vector3.UP * 0.22, _shade(Plan.WALL))
		b.solid_between(low, high + Vector3.UP * (RAIL + thickness * 0.5))


## A pair of clipped palms in tapered octagonal urns. Each leaf is a closed,
## curved blade, staggered round the stem so it reads in profile as well.
func _palm(x: float, z: float) -> void:
	var urn := _shade(INK, 0.25)
	var a := PackedVector3Array()
	var c := PackedVector3Array()
	for i in 8:
		var direction := Vector3(cos(TAU * i / 8), 0, sin(TAU * i / 8))
		a.append(_at(x, 0, z) + direction * 0.29)
		c.append(_at(x, 1.05, z) + direction * 0.47)
	b.loft(a, c, urn)
	_block(x - 0.45, x + 0.45, 0, 1.05, z - 0.45, z + 0.45)
	for i in 15:
		var angle := 2.4 * i
		var axis := Vector3(cos(angle), 0, sin(angle))
		var side := axis.cross(Vector3.UP)
		var w := lerpf(1.26, 0.16, i / 14.0)
		var h := lerpf(0.44, 2.0, i / 14.0)
		var top := _at(x, 1.03, z)
		var points := PackedVector3Array([top,
			top + axis * w * 0.35 + Vector3.UP * (h * 0.8 + 0.32),
			top + axis * w * 0.72 + Vector3.UP * (h + 0.21),
			top + axis * w + Vector3.UP * h,
			top + axis * w * 0.65 + Vector3.UP * (h - 0.08),
			top + axis * w * 0.37 + Vector3.UP * h * 0.71])
		var back := PackedVector3Array()
		for p in points:
			back.append(p + side * 0.055)
		b.loft(points, back, _shade(INK, 0.1))
