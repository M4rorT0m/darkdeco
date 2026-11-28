extends RefCounted
## CENTERPIECE: the heart of the hall, all on the axis x = 0 at depth K.D_DAIS.
##   * the dais: four round steps (K.DAIS_R, 0.15 m each, the last is the platform): cool slate risers, treads a little
##     lighter, an amber nosing line at the lit middle; on the platform the warm pool of
##     light inside the amber inlay ring, cool slate outside it
##   * the poker table: a large oval on a wide dark drum base. A raised padded rail whose lit
##     faces are the warm oval of the entry frame (from there the rail hides the felt); the
##     felt is the second concept's deep oxblood with a thin inlay line, and on it the table
##     dressing for the close view: the board, a deck, hands, chips, glasses
##   * ten chunky dark high-backed chairs, a thin warm rim where the light catches them
##   * the chandelier: four stepped drums of tall amber panes in dark frames, a glass stem
##     with dark rods going up out of the frame
##   * its painted light: the cone of haze (traced from the concept, it carries the tight glow
##     around the lowest tier), flat shadows under the chairs. No engine lights.
## The rail camera ends above this (--pose=end), so everything is real closed geometry.
## Notes, sizes and deviations: casino/notes/centerpiece.md.
## Angles: a = 0 is +x (screen right), a = PI/2 points at the entry camera.

const K = preload("res://casino/regions/kit.gd")

const CX := 0.0
const CD := K.D_DAIS
const PLAT := K.DAIS_TOP

# ---- dais ----
const SEG := 160                ## segments of the round steps (no faceting at the end pose)
const NOSE := 0.03              ## lit nosing line at the top of each riser (about 1.7 px)
const RING_R0 := 4.05           ## amber inlay ring on the platform (concept: a = 220 px)
const RING_R1 := 4.21
const POOL := [[0.0, "#cf8040"], [2.0, "#cc7d3e"], [2.5, "#a8683b"], [3.0, "#7a4f37"],
	[3.4, "#684636"], [3.8, "#614a37"], [4.05, "#5f4c38"]]
const RIM := [[4.21, "#353b3f"], [4.6, "#3d4042"], [5.0, "#47443f"]]   ## outside the ring: cool
const TONGUE := "#c97a3d"       ## the light on the axis in front of the table
## risers: cool blue-slate, a little warmer only at the lit middle (by |x| from the axis)
const RISER := [[0.0, "#322e2c"], [0.6, "#2f2c2b"], [1.3, "#25292d"], [3.2, "#20282d"], [5.9, "#1e272c"]]
## treads and the nosing line: the amber highlight on the front edge at the middle (concept
## u 1046..1090), brown beside it, then a slate only a little lighter than the risers
const TREAD := [[0.0, "#c47d40"], [0.42, "#bc773b"], [0.6, "#9a6338"], [1.5, "#7a5236"],
	[2.0, "#584232"], [2.6, "#433c39"], [3.2, "#3a3b3c"], [4.2, "#35393b"], [5.9, "#34383b"]]
## the flat of a tread: the same light, softer (from the end pose it is a wide surface)
const TREAD_TOP := [[0.0, "#a86c3b"], [0.5, "#9c643a"], [1.5, "#6f4d36"], [2.1, "#4f4036"],
	[2.8, "#3f3b3a"], [3.2, "#3a3b3c"], [4.2, "#35393b"], [5.9, "#34383b"]]

# ---- table ----
const T_RX := K.TABLE_RX        ## half length (pinned)
const T_RZ := 1.5               ## half width
const T_TOP := K.TABLE_TOP
const T_SLAB := 0.06            ## thickness of the top (its thin dark edge)
const BASE_RX := 1.2            ## the wide drum base (concept: u 1016..1120 at its foot)
const BASE_RZ := 0.86
const BASE_PANELS := 16         ## faint vertical panel lines around the base
const RAIL_W := 0.26            ## the padded rail around the felt
const FELT_Y := T_TOP - 0.045   ## the felt lies a little below the pinned table top, the rail's crown a little above it
const RAIL_H := 0.085           ## how far it stands above the felt: from the entry camera (2 deg
                                ## above the top) it just hides the felt, so the table stays
                                ## concept 1's warm oval there and turns red as the camera rises
## the felt (reference/concept_table.png), by distance from the middle (0) to the rail (1)
const FELT := [[0.0, "#74352a"], [0.5, "#632d27"], [1.0, "#4c2622"]]
const FELT_LINE := [0.78, 0.795]   ## the thin inlay line on the felt
# ---- table dressing (sizes are 1.5 x life, like the table, so they read from the close view) ----
const CARD_W := 0.12
const CARD_L := 0.17
const CHIP_R := 0.036
const CHIP_H := 0.013
## chips, four kinds with clear value steps: [top, side, edge inserts and inner ring, the line
## between two chips of a stack]
const CHIPS := [
	["#2b2422", "#1d1918", "#c98a45", "#4a3a30"],     # near-black, amber inserts
	["#8e3a2a", "#6e2a20", "#e2bd84", "#2a1512"],     # oxblood, cream inserts
	["#e2bd84", "#c9a36c", "#7a2c22", "#6a5238"],     # cream, oxblood inserts
	["#cf8a45", "#a8682e", "#2a2220", "#4e3018"],     # amber, near-black inserts
]
const CREAM := "#ecc48c"
const CARD_BACK := "#8a3d2c"
## seats (indices into CHAIRS) that hold a dealt hand besides the detective's: where the five
## seated players belong. Only these seats have chips, hands (and some a glass).
const HANDS := [0, 3, 5, 7, 8]
const GLASSES := [0, 3, 5, 8]      ## seats with a whisky glass

# ---- chairs ----
const CHAIR_W := 0.46
const CHAIR_H := 1.04           ## top of the back above the platform
const SEAT_Y := 0.48            ## top of the seat block
const LEG_H := 0.30             ## short sturdy legs: under a third of the chair
const CHAIR_OFF := 0.30         ## seat center outside the table's edge
## where they stand around the table (degrees), ten as in the concept: four on the near
## side with their backs to the entry camera (the middle of the near side stays open), six
## beyond the table (three on its left, the middle one, two on its right: concept backs at
## u 963, 983, 1016, 1068, 1120, 1166)
const CHAIRS := [27.0, 53.0, 127.0, 153.0, 205.0, 226.0, 244.4, 270.0, 295.6, 324.4]
## The detective's chair (index into CHAIRS): the near chair on the south-west of the table,
## toward where he arrives. build() skips it; casino/actors/seat.gd builds it as a moving
## node with build_chair() at chair_xform(PLAYER_CHAIR). See casino/DESIGN.md section 10.
const PLAYER_CHAIR := 2

# ---- chandelier (concept: tiers u 995..1143 / 1021..1117 / 1045..1093 / 1059..1079) ----
## Four nested drums, top to bottom. Each hangs out of the one above; the underside of a tier
## is a shallow rounded bowl that runs in to the next tier (the concept's lit ellipse), and
## the next tier's mullions run on across it as ribs, so the tiers read as nested.
## Re-traced on the concept: pane bottoms at v 238 / 276 / 318 / 353, the silhouette steps in
## at v 252 / 284 / 323.
## [circumradius, y bottom of the panes, y top, sides, half width of a mullion, top rim,
##  bottom rim, drop of the bowl under it]
const TIERS := [
	[1.416, 7.08, 8.487, 16, 0.044, 0.12, 0.024, 0.263],
	[0.933, 6.366, 6.83, 12, 0.036, 0.0, 0.022, 0.15],
	[0.488, 5.577, 6.23, 8, 0.028, 0.0, 0.02, 0.094],
	[0.194, 4.92, 5.50, 12, 0.0, 0.0, 0.016, 0.0],
]
## profile of a bowl: [how far in toward the next tier, how far down], both 0..1
const BOWL := [[0.0, 0.0], [0.21, 0.5], [0.46, 0.74], [1.0, 1.0]]
## glass of each tier, from its bottom (t 0, brightest) to its top (t 1, dimmer)
const GLASS := [
	[[0.0, "#f4a556"], [0.2, "#f6a95a"], [0.42, "#f0a052"], [0.6, "#d27e3e"], [0.78, "#a66335"], [1.0, "#8e5631"]],
	[[0.0, "#ef9c50"], [1.0, "#dd8a46"]],
	[[0.0, "#f7ab5b"], [0.5, "#f3a455"], [1.0, "#ea974d"]],
	[[0.0, "#f6ab5b"], [1.0, "#f2a558"]],
]
const LENS := ["#f09c4b", "#eda056", "#f1a457", "#e8a05a"]     ## the lit underside of each tier
const FRAME := "#2c2829"        ## mullions between lit panes
const FRAME_DK := "#1e252a"     ## top rim, the stem's rods
const STEM_R := 0.78            ## the glass stem (concept u 1027..1110), a hexagon
const STEM_TOP := 20.0
const STEM_GLASS := [[8.45, "#c87839"], [9.29, "#a66234"], [10.42, "#553e30"], [11.17, "#33302e"], [12.6, "#22272b"], [20.0, "#1c2328"]]

# ---- painted light ----
## The cone of haze under the chandelier, traced from the concept: opacity of the haze color
## HAZE_COL[row] at height HAZE_YS[row] and distance HAZE_XS[col] from the axis (the faint
## column under the top tier with its crisp edge, the bright core that starts under the second
## tier, the tight glow around the lowest one, the soft bell above the table).
const HAZE_D := CD + 0.22            ## upper sheet: just behind the lowest tier, never veils the glass
const HAZE_D2 := CD + T_RZ + CHAIR_OFF + 0.42   ## lower sheet: just behind the far chairs
const HAZE_SPLIT := [2.0, 2.65]      ## the upper sheet hands over to the lower one in this band
const HAZE_YS := [6.946, 6.758, 6.531, 6.305, 6.270, 6.079, 5.815, 5.551, 5.249, 4.948, 4.646, 4.307, 3.967, 3.590, 3.213, 2.836, 2.459, 2.120, 1.856, 1.650, 1.400, 1.150, 0.900]
const HAZE_XS := [0.00, 0.15, 0.30, 0.45, 0.60, 0.75, 0.90, 1.05, 1.20, 1.32, 1.42, 1.52, 1.70, 1.95, 2.25, 2.60, 3.00, 3.50]
const HAZE_COL := ["#754e33", "#754e33", "#754e33", "#754e33", "#744d33", "#744d33", "#714c33", "#744e34", "#7b5135", "#7a5135", "#754f35", "#6f4b34", "#644735", "#5c4536", "#564337", "#544338", "#574539", "#5f4b3b", "#6a503c", "#6a503c", "#6a503c", "#6a503c", "#6a503c"]
const HAZE_A := [
	[0.19, 0.19, 0.19, 0.19, 0.19, 0.19, 0.19, 0.19, 0.17, 0.14, 0.06, 0.03, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.19, 0.19, 0.19, 0.19, 0.19, 0.19, 0.19, 0.19, 0.17, 0.14, 0.06, 0.03, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.19, 0.19, 0.19, 0.19, 0.19, 0.19, 0.19, 0.19, 0.17, 0.14, 0.06, 0.03, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.16, 0.16, 0.16, 0.16, 0.16, 0.16, 0.16, 0.16, 0.14, 0.13, 0.06, 0.02, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.82, 0.82, 0.82, 0.82, 0.82, 0.75, 0.31, 0.13, 0.12, 0.11, 0.05, 0.02, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.82, 0.82, 0.82, 0.82, 0.82, 0.75, 0.31, 0.13, 0.12, 0.11, 0.05, 0.02, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.82, 0.82, 0.82, 0.82, 0.82, 0.69, 0.34, 0.13, 0.12, 0.11, 0.05, 0.02, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.69, 0.69, 0.69, 0.69, 0.69, 0.59, 0.32, 0.15, 0.10, 0.09, 0.04, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.82, 0.82, 0.82, 0.78, 0.52, 0.42, 0.26, 0.19, 0.07, 0.06, 0.04, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.73, 0.73, 0.73, 0.59, 0.47, 0.38, 0.23, 0.18, 0.07, 0.06, 0.03, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.79, 0.79, 0.70, 0.57, 0.43, 0.34, 0.25, 0.18, 0.11, 0.07, 0.02, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.81, 0.79, 0.70, 0.57, 0.43, 0.34, 0.27, 0.19, 0.15, 0.10, 0.02, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.80, 0.78, 0.72, 0.60, 0.46, 0.38, 0.30, 0.21, 0.19, 0.15, 0.04, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.79, 0.77, 0.71, 0.60, 0.50, 0.40, 0.31, 0.23, 0.20, 0.18, 0.07, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.76, 0.72, 0.67, 0.57, 0.51, 0.40, 0.31, 0.22, 0.19, 0.17, 0.11, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.69, 0.64, 0.60, 0.54, 0.48, 0.38, 0.30, 0.23, 0.19, 0.17, 0.14, 0.05, 0.02, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.62, 0.58, 0.56, 0.52, 0.44, 0.36, 0.32, 0.28, 0.24, 0.21, 0.18, 0.12, 0.07, 0.00, 0.00, 0.00, 0.00, 0.00],
	[0.60, 0.58, 0.57, 0.54, 0.46, 0.39, 0.36, 0.33, 0.28, 0.25, 0.23, 0.18, 0.13, 0.05, 0.04, 0.00, 0.00, 0.00],
	[0.60, 0.60, 0.56, 0.54, 0.48, 0.43, 0.39, 0.34, 0.28, 0.24, 0.23, 0.21, 0.18, 0.10, 0.07, 0.02, 0.00, 0.00],
	[0.60, 0.60, 0.56, 0.54, 0.48, 0.43, 0.39, 0.34, 0.28, 0.24, 0.23, 0.21, 0.18, 0.10, 0.07, 0.02, 0.00, 0.00],
	[0.48, 0.48, 0.45, 0.43, 0.39, 0.34, 0.31, 0.27, 0.23, 0.20, 0.18, 0.17, 0.14, 0.08, 0.06, 0.02, 0.00, 0.00],
	[0.24, 0.24, 0.22, 0.22, 0.19, 0.17, 0.15, 0.13, 0.11, 0.10, 0.09, 0.08, 0.07, 0.04, 0.03, 0.01, 0.00, 0.00],
	[0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
]


func build(b) -> void:
	K.begin(b)
	_dais(b)
	_table(b)
	_chairs(b)
	_chandelier(b)
	_light(b)


# =====================================================================================
# helpers: ovals around the axis
# =====================================================================================

## point on the oval (rx along x, rz along depth) around the axis, at height y
func _ov(a: float, rx: float, rz: float, y: float) -> Vector3:
	return Vector3(CX + cos(a) * rx, y, -CD + sin(a) * rz)


## horizontal distance from the axis
func _rad(p: Vector3) -> float:
	return Vector2(p.x - CX, p.z + CD).length()


## vertical band of an oval drum (faces outward)
func _wall(b, rx: float, rz: float, y0: float, y1: float, n: int, shade) -> void:
	for i in n:
		var a0: float = TAU * float(i) / n
		var a1: float = TAU * float(i + 1) / n
		var am: float = (a0 + a1) * 0.5
		var nrm := Vector3(cos(am) * rz, 0.0, sin(am) * rx).normalized()
		b.quad(_ov(a0, rx, rz, y0), _ov(a1, rx, rz, y0), _ov(a1, rx, rz, y1), _ov(a0, rx, rz, y1), shade, nrm)


## one segment a0..a1 of an oval drum's wall, in vertical bands between the heights ys
func _wall_seg(b, rx: float, rz: float, a0: float, a1: float, ys: Array, shade) -> void:
	var am: float = (a0 + a1) * 0.5
	var nrm := Vector3(cos(am) * rz, 0.0, sin(am) * rx).normalized()
	for j in ys.size() - 1:
		b.quad(_ov(a0, rx, rz, ys[j]), _ov(a1, rx, rz, ys[j]), _ov(a1, rx, rz, ys[j + 1]), _ov(a0, rx, rz, ys[j + 1]), shade, nrm)


## flat ring between two ovals at height y (faces up, or down)
func _ring(b, rx0: float, rz0: float, rx1: float, rz1: float, y: float, n: int, shade, up: bool = true) -> void:
	var nrm := Vector3.UP if up else Vector3.DOWN
	for i in n:
		var a0: float = TAU * float(i) / n
		var a1: float = TAU * float(i + 1) / n
		b.quad(_ov(a0, rx0, rz0, y), _ov(a1, rx0, rz0, y), _ov(a1, rx1, rz1, y), _ov(a0, rx1, rz1, y), shade, nrm)


## flat oval disc at height y (faces up, or down)
func _disc(b, rx: float, rz: float, y: float, n: int, shade, up: bool = true) -> void:
	var pts := PackedVector3Array()
	for i in n:
		pts.append(_ov(TAU * float(i) / n, rx, rz, y))
	b.poly(pts, shade, Vector3.UP if up else Vector3.DOWN)


# =====================================================================================
# the dais
# =====================================================================================

## A riser: cool dark slate, a little warmer only at the lit middle of the front.
func _riser_col(p: Vector3) -> Color:
	var ax: float = absf(p.x - CX)
	if p.z < -CD:
		ax = maxf(ax, 3.2)
	return K.ramp(ax, RISER)


## A tread and its nosing line: the amber highlight on the front edge at the middle, slate a
## little lighter than the risers everywhere else (and all around the back).
func _tread_col(p: Vector3, stops: Array) -> Color:
	var ax: float = absf(p.x - CX)
	if p.z < -CD:
		ax = maxf(ax, 3.2)
	return K.ramp(ax, stops)


func _dais(b) -> void:
	var riser := func(p: Vector3, _n: Vector3) -> Color: return _riser_col(p)
	var nose := func(p: Vector3, _n: Vector3) -> Color: return _tread_col(p, TREAD)
	var tread := func(p: Vector3, _n: Vector3) -> Color: return _tread_col(p, TREAD_TOP)
	var steps: int = K.DAIS_R.size()
	for i in steps:
		var r: float = float(K.DAIS_R[i])
		var y0: float = K.DAIS_STEP * i
		var y1: float = K.DAIS_STEP * (i + 1)
		_wall(b, r, r, y0, y1 - NOSE, SEG, riser)
		_wall(b, r, r, y1 - NOSE, y1, SEG, nose)
		if i < steps - 1:
			var r_in: float = float(K.DAIS_R[i + 1])
			_ring(b, r, r, r_in, r_in, y1, SEG, tread)
	# the platform: the warm pool of light stays inside the amber inlay ring (bright under
	# the table, brown toward the ring); outside the ring the stone is cool slate again.
	# On the axis in front of the table the light runs on to the platform's edge (concept
	# u 1010..1130, v 588..596) and from there down the steps as their amber lines.
	var pool := func(p: Vector3, _n: Vector3) -> Color: return K.ramp(_rad(p), POOL).lerp(Color(TONGUE), _tongue(p) * 0.6)
	var rim := func(p: Vector3, _n: Vector3) -> Color: return K.ramp(_rad(p), RIM).lerp(Color(TONGUE), _tongue(p) * 0.42)
	var radii := [2.0, 2.5, 3.0, 3.4, 3.8, RING_R0]
	_disc(b, 2.0, 2.0, PLAT, SEG, K.S(POOL[0][1]))
	for i in radii.size() - 1:
		_ring(b, radii[i + 1], radii[i + 1], radii[i], radii[i], PLAT, SEG, pool)
	_ring(b, RING_R1, RING_R1, RING_R0, RING_R0, PLAT, SEG, K.S("#b06c35"))
	var r_top: float = float(K.DAIS_R[steps - 1])
	_ring(b, 4.6, 4.6, RING_R1, RING_R1, PLAT, SEG, rim)
	_ring(b, r_top, r_top, 4.6, 4.6, PLAT, SEG, rim)


## how much of the light on the axis in front of the table reaches p on the platform (0..1)
func _tongue(p: Vector3) -> float:
	return (1.0 - smoothstep(0.5, 1.9, absf(p.x - CX))) * smoothstep(1.2, 2.4, p.z + CD)


# =====================================================================================
# the poker table
# =====================================================================================

func _table(b) -> void:
	var n := 96
	var y_slab: float = FELT_Y - T_SLAB
	# the base: one wide dark oval drum (two thirds of the top) with faint vertical panel
	# lines; a warm bounce at its foot, darker toward its flanks, the top's shadow under the rim
	var y_sh: float = y_slab - 0.13
	var body := func(p: Vector3, nr: Vector3) -> Color:
		var c: Color = K.ramp(p.y, [[PLAT, "#2e2724"], [PLAT + 0.25, "#212223"], [y_sh, "#191d20"]])
		return c.lerp(Color("#12171c"), nr.x * nr.x * 0.75)
	var line := func(p: Vector3, nr: Vector3) -> Color:
		var c: Color = K.ramp(p.y, [[PLAT, "#211d1c"], [PLAT + 0.25, "#16191b"], [y_sh, "#101518"]])
		return c.lerp(Color("#0e1317"), nr.x * nr.x * 0.75)
	var sub := 5                                   # round segments per panel
	var gap: float = 0.022 / BASE_RX               # a panel line, about 2 cm
	for k in BASE_PANELS:
		var a0: float = TAU * (float(k) + 0.5) / BASE_PANELS
		var a1: float = TAU * (float(k) + 1.5) / BASE_PANELS - gap
		for j in sub:
			_wall_seg(b, BASE_RX, BASE_RZ, lerpf(a0, a1, float(j) / sub), lerpf(a0, a1, float(j + 1) / sub), [PLAT, PLAT + 0.25, y_sh], body)
		_wall_seg(b, BASE_RX, BASE_RZ, a1, a1 + gap, [PLAT, PLAT + 0.25, y_sh], line)
	_wall(b, BASE_RX, BASE_RZ, y_sh, y_slab, n, K.S("#11161a"))
	_ring(b, T_RX, T_RZ, BASE_RX, BASE_RZ, y_slab, n, K.S("#0f1418"), false)
	# the top: a thin dark edge, then the padded rail. Its outer wall and its inner wall are
	# the lit faces (warm at the crown, darker below); its crown is the darker padded rim.
	var y_rail: float = FELT_Y + RAIL_H
	var fx: float = T_RX - RAIL_W
	var fz: float = T_RZ - RAIL_W
	_wall(b, T_RX, T_RZ, y_slab, FELT_Y, n, K.S("#2a2320"))
	_wall(b, T_RX, T_RZ, FELT_Y, y_rail, n, K.SG("#e2964e", "#b47036", y_rail, FELT_Y))
	_ring(b, T_RX, T_RZ, fx, fz, y_rail, n, K.S("#6e3f28"))
	# the inner wall faces the middle of the table: the brightest face of the rail
	for i in n:
		var a0: float = TAU * float(i) / n
		var a1: float = TAU * float(i + 1) / n
		var am: float = (a0 + a1) * 0.5
		var inward := -Vector3(cos(am) * fz, 0.0, sin(am) * fx).normalized()
		b.quad(_ov(a0, fx, fz, FELT_Y), _ov(a1, fx, fz, FELT_Y), _ov(a1, fx, fz, y_rail), _ov(a0, fx, fz, y_rail), K.SG("#f6ae60", "#e09648", y_rail, FELT_Y), inward)
	# the felt: deep oxblood, a little lighter under the lamp, with its thin inlay line
	var felt := func(p: Vector3, _n: Vector3) -> Color:
		return K.ramp(Vector2((p.x - CX) / fx, (p.z + CD) / fz).length(), FELT)
	var rho: Array = [0.5, float(FELT_LINE[0]), float(FELT_LINE[1]), 1.0]
	_disc(b, fx * 0.5, fz * 0.5, FELT_Y, n, felt)
	for i in rho.size() - 1:
		var shade = K.S("#9a5a3c") if i == 1 else felt
		_ring(b, fx * float(rho[i + 1]), fz * float(rho[i + 1]), fx * float(rho[i]), fz * float(rho[i]), FELT_Y, n, shade)
	_dressing(b)


# =====================================================================================
# the table dressing: small flat shapes and short prisms, readable from the close view
# =====================================================================================

func _dressing(b) -> void:
	var c := Vector3(CX, FELT_Y, -CD)
	# the board: five community cards face up in the middle, in a row that faces the
	# detective's seat (up = away from him, across = to his right), so he reads them
	var po: Vector3 = chair_xform(PLAYER_CHAIR).origin
	var up := Vector3(c.x - po.x, 0.0, c.z - po.z).normalized()
	var across := Vector3(-up.z, 0.0, up.x)
	var marks: Array = [[1, true], [3, false], [2, true], [1, false], [3, true]]
	for k in 5:
		_card_up(b, c + across * (float(k) - 2.0) * (CARD_W + 0.03), up, int(marks[k][0]), bool(marks[k][1]))
	# the deck beside it (a low block, a face-down card on top), and a few loose chips of
	# the pot on his side of the board
	var dk: Vector3 = c + across * 0.62 + up * 0.10
	var deck: Array = []
	for sg in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
		var q: Vector3 = dk + up * (CARD_L * 0.5 * sg[0]) + across * (CARD_W * 0.5 * sg[1])
		deck.append(Vector2(q.x, -q.z))
	b.prism_y(deck, FELT_Y, FELT_Y + 0.035, K.SF("#b8956a", "#9c7d58", CREAM))
	_card_down(b, dk + Vector3(0.0, 0.035, 0.0), up)
	for m in [[-0.24, 0.26, 2], [-0.11, 0.31, 1], [0.03, 0.27, 3], [0.15, 0.33, 0], [0.26, 0.26, 2]]:
		_stack(b, c + across * float(m[0]) - up * float(m[1]), 1, int(m[2]))
	# at the seats: chips everywhere but in front of the detective, hands and glasses where
	# the players sit; the detective gets only his two cards
	for i in CHAIRS.size():
		var t: Transform3D = chair_xform(i)
		var f: Vector3 = -t.basis.z
		var sd: Vector3 = t.basis.x
		var edge: Vector3 = Vector3(t.origin.x, FELT_Y, t.origin.z) + f * (CHAIR_OFF + RAIL_W)   # the felt's edge at this seat
		if i == PLAYER_CHAIR or HANDS.has(i):
			_card_down(b, edge + f * 0.20 - sd * 0.035, (f + sd * 0.25).normalized())
			_card_down(b, edge + f * 0.21 + sd * 0.05 + Vector3(0.0, 0.002, 0.0), (f - sd * 0.2).normalized())
		if not HANDS.has(i):
			continue                      # the detective's place and the empty seats stay clear
		var cnt: int = 2 + (i * 7) % 3
		for k in cnt:
			var pos: Vector3 = edge + f * (0.44 + 0.07 * float(k % 2)) + sd * (-0.13 + 0.09 * float(k))
			_stack(b, pos, 2 + (i * 5 + k * 3) % 5, (i + k) % 4)
		if GLASSES.has(i):
			# on the side away from the detective's place, which stays clear
			var away: float = -1.0 if (chair_xform(PLAYER_CHAIR).origin - t.origin).dot(sd) > 0.0 else 1.0
			_glass(b, edge + f * 0.17 + sd * 0.34 * away)


## a flat rectangle lying on the table: center c, half length along dir (unit), half width
func _flat(b, c: Vector3, dir: Vector3, hl: float, hw: float, col) -> void:
	var ax: Vector3 = dir * hl
	var az: Vector3 = Vector3(-dir.z, 0.0, dir.x) * hw
	b.quad(c - ax - az, c + ax - az, c + ax + az, c - ax + az, K.S(col), Vector3.UP)


## a face-up card at c (on the surface it lies on), its long side along dir: a flat cream
## card with tiny marks as simple shapes: n pips down the middle, a mark in two corners
func _card_up(b, c: Vector3, dir: Vector3, n: int, red: bool) -> void:
	var ink: String = "#9a3324" if red else "#2a2422"
	var side := Vector3(-dir.z, 0.0, dir.x)
	_flat(b, c + Vector3(0.0, 0.003, 0.0), dir, CARD_L * 0.5, CARD_W * 0.5, CREAM)
	for k in n:
		var off: float = (float(k) - float(n - 1) * 0.5) * 0.034
		# a pip: a small square stood on its corner
		_flat(b, c + dir * off + Vector3(0.0, 0.0045, 0.0), (dir + side).normalized(), 0.011, 0.011, ink)
	for sg in [-1.0, 1.0]:
		_flat(b, c + (dir * (CARD_L * 0.5 - 0.02) - side * (CARD_W * 0.5 - 0.017)) * sg + Vector3(0.0, 0.0045, 0.0), dir, 0.009, 0.006, ink)


## a face-down card: the cream edge, the red back, a small diamond in its middle
func _card_down(b, c: Vector3, dir: Vector3) -> void:
	var side := Vector3(-dir.z, 0.0, dir.x)
	_flat(b, c + Vector3(0.0, 0.003, 0.0), dir, CARD_L * 0.5, CARD_W * 0.5, CREAM)
	_flat(b, c + Vector3(0.0, 0.0045, 0.0), dir, CARD_L * 0.5 - 0.011, CARD_W * 0.5 - 0.011, CARD_BACK)
	_flat(b, c + Vector3(0.0, 0.006, 0.0), (dir + side).normalized(), 0.014, 0.014, "#b0603c")


## A stack of n chips at c (kind: index into CHIPS). Still flat and painted: a twelve-sided
## prism per chip, six of its sides in the insert color, a thin dark line under each chip so
## the stack reads as stacked chips; on the top chip the six inserts run on over the rim of
## the top face, and a thin inner ring. No bevels, no text.
func _stack(b, c: Vector3, n: int, kind: int) -> void:
	var col: Array = CHIPS[kind]
	var sides := 12
	var turn: float = fposmod(c.x * 7.3 + c.z * 3.1, 1.0) * TAU / sides     # every stack turned a little differently
	var pt := func(k: int, r: float, y: float) -> Vector3:
		var a: float = turn + TAU * float(k) / sides
		return Vector3(c.x + cos(a) * r, y, c.z + sin(a) * r)
	for j in n:
		var y0: float = c.y + CHIP_H * j
		var y1: float = y0 + CHIP_H * 0.24
		var y2: float = y0 + CHIP_H
		for k in sides:
			var am: float = turn + TAU * (float(k) + 0.5) / sides
			var nrm := Vector3(cos(am), 0.0, sin(am))
			b.quad(pt.call(k, CHIP_R, y0), pt.call(k + 1, CHIP_R, y0), pt.call(k + 1, CHIP_R, y1), pt.call(k, CHIP_R, y1), K.S(col[3]), nrm)
			b.quad(pt.call(k, CHIP_R, y1), pt.call(k + 1, CHIP_R, y1), pt.call(k + 1, CHIP_R, y2), pt.call(k, CHIP_R, y2), K.S(col[2] if k % 2 == 0 else col[1]), nrm)
	# the top face of the top chip, in rings: middle, inner ring, body, rim with the inserts
	var yt: float = c.y + CHIP_H * n
	var rings: Array = [0.0, 0.46, 0.60, 0.74, 1.0]
	for k in sides:
		for ri in rings.size() - 1:
			var r0: float = CHIP_R * float(rings[ri])
			var r1: float = CHIP_R * float(rings[ri + 1])
			var cc: String = col[0]
			if ri == 1 or (ri == 3 and k % 2 == 0):
				cc = col[2]
			if ri == 0:
				b.tri(Vector3(c.x, yt, c.z), pt.call(k, r1, yt), pt.call(k + 1, r1, yt), K.S(cc), Vector3.UP)
			else:
				b.quad(pt.call(k, r0, yt), pt.call(k + 1, r0, yt), pt.call(k + 1, r1, yt), pt.call(k, r1, yt), K.S(cc), Vector3.UP)


## a whisky glass: one short prism, amber where the drink is, paler glass above it
func _glass(b, c: Vector3) -> void:
	var r := 0.05
	b.prism_y(K.plan_circle(c.x, -c.z, r, 12), c.y, c.y + 0.055, K.SF("#c9782f", "#a55e26", "#c9782f"))
	b.prism_y(K.plan_circle(c.x, -c.z, r, 12), c.y + 0.055, c.y + 0.11, K.SF("#8a6a52", "#6e5442", "#8a6a52"))
	b.prism_y(K.plan_circle(c.x, -c.z, r - 0.012, 12), c.y + 0.11, c.y + 0.111, K.S("#dc9648"))


# =====================================================================================
# the chairs: a handful of boxes each
# =====================================================================================

func _chairs(b) -> void:
	for i in CHAIRS.size():
		if i == PLAYER_CHAIR:
			continue
		var t: Transform3D = chair_xform(i)
		_chair(b, t.origin, -t.basis.z, _chair_lit(t.origin))


## Where chair i of CHAIRS stands: its origin is the middle of its seat ON THE PLATFORM
## (y = K.DAIS_TOP); local -Z looks at the table, +X is the sitter's right, +Y is up.
static func chair_xform(i: int) -> Transform3D:
	var a: float = deg_to_rad(float(CHAIRS[i]))
	var rx: float = T_RX + CHAIR_OFF
	var rz: float = T_RZ + CHAIR_OFF
	var o := Vector3(CX + cos(a) * rx, PLAT, -CD + sin(a) * rz)
	var f: Vector3 = -Vector3(cos(a) * rz, 0.0, sin(a) * rx).normalized()     # toward the table
	return Transform3D(Basis(Vector3(-f.z, 0.0, f.x), Vector3.UP, -f), o)


## One chair in LOCAL space for a builder on a moving node: origin at the middle of the seat
## on the floor it stands on, facing local -Z (the frame of chair_xform). Colors are final and
## every face carries its own normal, so the builder needs no setup. lit (0..1) is how warm the
## inside of the back is; the default is what the player's chair has where it stands.
static func build_chair(b, lit: float = -1.0) -> void:
	if lit < 0.0:
		lit = _chair_lit(chair_xform(PLAYER_CHAIR).origin)
	_chair(b, Vector3.ZERO, Vector3(0.0, 0.0, -1.0), lit)


## how much of the chandelier's light the inside of a chair's back gets at o (0..1)
static func _chair_lit(o: Vector3) -> float:
	return 1.0 - clampf(absf(o.x - CX) / 1.3, 0.0, 1.0)


## One chair standing at o (the middle of its seat, on the platform), facing f (unit,
## horizontal). A chunky dark silhouette: four short sturdy legs, a thick seat block with a
## lit top, a tall solid back, slightly tapered and leaning. Near-black outside; the inside
## of the back is a dim warm; only its thin edges and top catch the light.
static func _chair(b, o: Vector3, f: Vector3, lit: float) -> void:
	var s := Vector3(-f.z, 0.0, f.x)
	var hw: float = CHAIR_W * 0.5
	var dark := "#161c21"
	var leg := "#10161a"
	for ff in [[-0.30, -0.23], [0.17, 0.24]]:
		for ss in [[-hw, -hw + 0.07], [hw - 0.07, hw]]:
			_slab(b, o, f, s, [ff[0], ff[1], ss[0], ss[1], 0.0], [ff[0], ff[1], ss[0], ss[1], LEG_H], [leg, leg, leg, leg, leg])
	_slab(b, o, f, s, [-0.24, 0.24, -hw, hw, LEG_H], [-0.24, 0.24, -hw, hw, SEAT_Y], ["#221e1d", dark, dark, "#96532a", "#0d1216"])
	# the back; its top 6 cm draws in on both sides, which reads as the concept's rounded top
	var lean := 0.05
	var hw_top: float = hw * 0.9
	var y_rim: float = CHAIR_H - 0.06
	var t: float = (y_rim - LEG_H) / (CHAIR_H - LEG_H)
	var lo: Array = [-0.31, -0.24, -hw, hw, LEG_H]
	var mid: Array = [-0.31 - lean * t, -0.24 - lean * t, -lerpf(hw, hw_top, t), lerpf(hw, hw_top, t), y_rim]
	var hi: Array = [-0.31 - lean, -0.24 - lean, -hw_top + 0.07, hw_top - 0.07, CHAIR_H]
	# the inside of the back: a dim warm, a little more of it close under the chandelier
	var inner: Color = Color("#3f2f27").lerp(Color("#5c3f2d"), lit)
	_slab(b, o, f, s, lo, mid, [inner, dark, "#6a4129", dark, dark])
	_slab(b, o, f, s, mid, hi, [inner.lerp(Color("#7a4c2e"), 0.5), dark, "#7a4c2e", "#a4653a", dark])


## A six-sided block in a chair's own frame, between a lower and an upper rectangle, each
## [f0, f1, s0, s1, y]: along its facing f, along its side s, height above o. The two may
## differ (taper, lean). cols = [face toward f, face away from f, both sides, top, underside].
static func _slab(b, o: Vector3, f: Vector3, s: Vector3, lo: Array, hi: Array, cols: Array) -> void:
	var c: Array = []
	for lv in [lo, hi]:
		for ff in [lv[0], lv[1]]:
			for ss in [lv[2], lv[3]]:
				c.append(o + f * float(ff) + s * float(ss) + Vector3(0.0, float(lv[4]), 0.0))
	var ctr := Vector3.ZERO
	for p in c:
		ctr += p / 8.0
	# c[4 * level + 2 * (along f) + (along s)]
	_face(b, [c[2], c[3], c[7], c[6]], cols[0], ctr)
	_face(b, [c[0], c[1], c[5], c[4]], cols[1], ctr)
	_face(b, [c[1], c[3], c[7], c[5]], cols[2], ctr)
	_face(b, [c[0], c[2], c[6], c[4]], cols[2], ctr)
	_face(b, [c[4], c[5], c[7], c[6]], cols[3], ctr)
	_face(b, [c[0], c[1], c[3], c[2]], cols[4], ctr)


## one flat face of a block, facing away from the block's center
static func _face(b, q: Array, col, ctr: Vector3) -> void:
	var nrm: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
	if nrm.dot((q[0] + q[2]) * 0.5 - ctr) < 0.0:
		nrm = -nrm
	b.quad(q[0], q[1], q[2], q[3], K.S(col), nrm)


# =====================================================================================
# the chandelier
# =====================================================================================

func _chandelier(b) -> void:
	for ti in TIERS.size():
		_tier(b, ti)
	_stem(b)


## corner k of an n-sided drum of circumradius r (plan point, y = 0); one face looks at the
## entry camera
func _corner(k: int, n: int, r: float) -> Vector3:
	var a: float = PI * 0.5 + (float(k) - 0.5) * TAU / n
	return Vector3(CX + cos(a) * r, 0.0, -CD + sin(a) * r)


## vertical quad over the plan segment p0-p1, from y0 to y1
func _vq(b, p0: Vector3, p1: Vector3, y0: float, y1: float, shade, nrm: Vector3) -> void:
	b.quad(Vector3(p0.x, y0, p0.z), Vector3(p1.x, y0, p1.z), Vector3(p1.x, y1, p1.z), Vector3(p0.x, y1, p0.z), shade, nrm)


## A lit pane over the plan segment p0-p1, ya..yb, cut into bands at the ramp's stops so the
## vertical gradient reads. stops are in t (0 at t0y, 1 at t1y); k scales the brightness.
func _pane(b, p0: Vector3, p1: Vector3, ya: float, yb: float, stops: Array, t0y: float, t1y: float, k: float, nrm: Vector3) -> void:
	var shade := func(p: Vector3, _n: Vector3) -> Color:
		var c: Color = K.ramp((p.y - t0y) / (t1y - t0y), stops)
		return Color(c.r * k, c.g * k, c.b * k)
	var ys: Array = [ya]
	for st in stops:
		var y: float = lerpf(t0y, t1y, float(st[0]))
		if y > ya + 0.001 and y < yb - 0.001:
			ys.append(y)
	ys.append(yb)
	for j in ys.size() - 1:
		_vq(b, p0, p1, ys[j], ys[j + 1], shade, nrm)


func _tier(b, ti: int) -> void:
	var t: Array = TIERS[ti]
	var r: float = t[0]
	var y0: float = t[1]
	var y1: float = t[2]
	var n: int = t[3]
	var mw: float = t[4]
	var ya: float = y0 + float(t[6])
	var yb: float = y1 - float(t[5])
	var top := PackedVector3Array()
	var bot := PackedVector3Array()
	for k in n:
		var p0: Vector3 = _corner(k, n, r)
		var p1: Vector3 = _corner(k + 1, n, r)
		var am: float = PI * 0.5 + float(k) * TAU / n
		var nrm := Vector3(cos(am), 0.0, sin(am))
		var e: Vector3 = (p1 - p0).normalized()
		# panes that look at the entry camera are the brightest, the ones on the flanks dimmer
		# (the lowest tier has no mullions: one smooth tube, one tone)
		var kf: float = 0.70 + 0.30 * pow(maxf(nrm.z, 0.0), 2.0) if mw > 0.0 else 1.0
		# the dark frame: bottom rim, top rim, half a mullion at each corner
		_vq(b, p0, p1, y0, ya, K.S(FRAME), nrm)
		if yb < y1:
			_vq(b, p0, p1, yb, y1, K.S(FRAME_DK), nrm)
		var g0: Vector3 = p0 + e * mw
		var g1: Vector3 = p1 - e * mw
		if mw > 0.0:
			_vq(b, p0, g0, ya, yb, K.S(FRAME), nrm)
			_vq(b, g1, p1, ya, yb, K.S(FRAME), nrm)
		# on the top tier the two panes beside the middle one carry a thin highlight line
		if ti == 0 and (k == 1 or k == n - 1):
			var hw := 0.034
			var yh0: float = lerpf(ya, yb, 0.16)
			var yh1: float = lerpf(ya, yb, 0.96)
			var h0: Vector3 = g0
			var h1: Vector3 = g0 + e * hw
			var hl: Array = [[0.0, "#f3b075"], [0.35, "#f8d2a2"], [0.8, "#f8d2a2"], [1.0, "#e9a66c"]]
			if k == 1:
				g0 = h1
			else:
				h0 = g1 - e * hw
				h1 = g1
				g1 = h0
				hl = [[0.0, "#f0aa6a"], [0.4, "#f6c48c"], [0.8, "#f6c48c"], [1.0, "#dc9658"]]
			_pane(b, h0, h1, ya, yh0, GLASS[ti], ya, yb, kf, nrm)
			_pane(b, h0, h1, yh0, yh1, hl, yh0, yh1, 1.0, nrm)
			_pane(b, h0, h1, yh1, yb, GLASS[ti], ya, yb, kf, nrm)
		_pane(b, g0, g1, ya, yb, GLASS[ti], ya, yb, kf, nrm)
		top.append(Vector3(p0.x, y1, p0.z))
		bot.append(Vector3(p0.x, y0, p0.z))
	b.poly(top, K.S(FRAME_DK), Vector3.UP)
	if ti < TIERS.size() - 1:
		_bowl(b, ti)
	else:
		b.poly(bot, K.S(LENS[ti]), Vector3.DOWN)


## radius of an n-sided drum (circumradius r, one face toward the entry camera) at angle a
func _ngon_r(a: float, n: int, r: float) -> float:
	var half: float = PI / n
	return r * cos(half) / cos(fposmod(a - PI * 0.5 + half, 2.0 * half) - half)


## The lit underside of tier ti: a shallow rounded bowl from its rim in and down to the wall
## of the next tier. Lens color at the rim, the next tier's glass where it meets it, and the
## next tier's mullions carried across it as dark ribs.
func _bowl(b, ti: int) -> void:
	var n0: int = TIERS[ti][3]
	var n1: int = TIERS[ti + 1][3]
	var r0: float = TIERS[ti][0]
	var r1: float = TIERS[ti + 1][0]
	var y0: float = TIERS[ti][1]
	var drop: float = TIERS[ti][7]
	var rib: float = 0.65 * float(TIERS[ti + 1][4]) / r0   # half angle of a rib (slimmer than a mullion)
	# angles: every corner of both drums, a fine grid between them, the edges of the ribs
	var angs: Array = []
	for k in 96:
		angs.append(TAU * float(k) / 96.0)
	if rib > 0.0:
		for k in n1:
			var ac: float = fposmod(PI * 0.5 + (float(k) - 0.5) * TAU / n1, TAU)
			angs.append(fposmod(ac - rib, TAU))
			angs.append(fposmod(ac + rib, TAU))
	angs.sort()
	var lens := Color(LENS[ti])
	var glass := Color(GLASS[ti + 1][GLASS[ti + 1].size() - 1][1])
	for i in angs.size():
		var a0: float = angs[i]
		var a1: float = angs[(i + 1) % angs.size()] + (TAU if i == angs.size() - 1 else 0.0)
		if a1 - a0 < 1e-5:
			continue
		var am: float = (a0 + a1) * 0.5
		var is_rib := false
		if rib > 0.0:
			var d: float = fposmod(am - PI * 0.5 + PI / n1, TAU / n1)     # angle past a corner of the next tier
			is_rib = minf(d, TAU / n1 - d) < rib
		var kf: float = 0.82 + 0.18 * pow(maxf(sin(am), 0.0), 2.0)
		for j in BOWL.size() - 1:
			var q: Array = []
			for c in [[a0, j], [a1, j], [a1, j + 1], [a0, j + 1]]:
				var f: float = float(BOWL[c[1]][0])
				var rr: float = lerpf(_ngon_r(c[0], n0, r0), _ngon_r(c[0], n1, r1), f)
				q.append(Vector3(CX + cos(c[0]) * rr, y0 - drop * float(BOWL[c[1]][1]), -CD + sin(c[0]) * rr))
			var nrm: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
			if nrm.y > 0.0:
				nrm = -nrm
			var shade
			if is_rib:
				shade = K.S(FRAME)
			else:
				var ca: Color = lens.lerp(glass, float(BOWL[j][0]))
				var cb: Color = lens.lerp(glass, float(BOWL[j + 1][0]))
				var yt: float = q[0].y
				var yl: float = q[2].y
				shade = func(pp: Vector3, _n: Vector3) -> Color:
					var cc: Color = cb.lerp(ca, clampf((pp.y - yl) / maxf(yt - yl, 1e-6), 0.0, 1.0))
					return Color(cc.r * kf, cc.g * kf, cc.b * kf)
			b.quad(q[0], q[1], q[2], q[3], shade, nrm)


## The stem: a hexagonal glass column from the top tier up out of the frame, lit at its foot
## and dying away upward, with a wide dark rod on each corner.
func _stem(b) -> void:
	var n := 6
	var y0: float = float(TIERS[0][2])
	var rod := 0.127
	var dark := Color("#1c2328")
	var ys: Array = []
	for st in STEM_GLASS:
		ys.append(float(st[0]))
	for k in n:
		var p0: Vector3 = _corner(k, n, STEM_R)
		var p1: Vector3 = _corner(k + 1, n, STEM_R)
		var am: float = PI * 0.5 + float(k) * TAU / n
		var nrm := Vector3(cos(am), 0.0, sin(am))
		var e: Vector3 = (p1 - p0).normalized()
		var kf: float = 0.52 + 0.48 * pow(maxf(nrm.z, 0.0), 2.0)
		# the rods beside the front pane are the wide ones (concept: dark u 1041..1054, 1082..1095)
		var r0: float = 0.24 if k == 1 else (0.03 if k == n - 1 else rod)
		var r1: float = 0.24 if k == n - 1 else (0.03 if k == 1 else rod)
		_vq(b, p0, p0 + e * r0, y0, STEM_TOP, K.S(FRAME_DK), nrm)
		_vq(b, p1 - e * r1, p1, y0, STEM_TOP, K.S(FRAME_DK), nrm)
		var shade := func(p: Vector3, _n: Vector3) -> Color:
			return dark.lerp(K.ramp(p.y, STEM_GLASS), kf)
		for j in ys.size() - 1:
			_vq(b, p0 + e * r0, p1 - e * r1, ys[j], ys[j + 1], shade, nrm)


# =====================================================================================
# painted light
# =====================================================================================

func _light(b) -> void:
	_shadows(b)
	# the cone of haze, far sheet first (overlays draw in the order they are added)
	_haze_sheet(b, HAZE_D2, false)
	_haze_sheet(b, HAZE_D, true)


## flat dark shapes on the platform under the chairs (the light comes from the middle)
func _shadows(b) -> void:
	var col := Color("#12181c")
	for i in CHAIRS.size():
		if i == PLAYER_CHAIR:
			continue                      # that chair moves; its shadow would stay behind
		var t: Transform3D = chair_xform(i)
		var out: Vector3 = t.basis.z
		var side := Vector3(-out.z, 0.0, out.x)
		var c: Vector3 = t.origin + Vector3(0.0, 0.004, 0.0) + out * 0.22
		var pts := PackedVector3Array()
		for k in 20:
			var ang: float = TAU * float(k) / 20.0
			pts.append(c + out * cos(ang) * 0.52 + side * sin(ang) * 0.34)
		K.light_shape(b, pts, col, 0.5)


## One sheet of the cone of haze (a frontal plane at depth d, colors and opacity from the
## HAZE tables). The cone is two sheets that hand over above the table: the upper one hangs on
## the axis under the chandelier and is gone before it could veil the table top from the end
## pose; the lower one stands behind the table, so the cone still lands on it and the far
## chairs sit in the haze. Seen from the entry camera the two add up to the traced cone.
func _haze_sheet(b, d: float, upper: bool) -> void:
	var nx: int = HAZE_XS.size()
	for j in HAZE_YS.size() - 1:
		for i in range(-(nx - 1), nx - 1):
			var pts := PackedVector3Array()
			var cols: Array = []
			var any := false
			for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var x: float = float(HAZE_XS[absi(c[0])]) * signf(float(c[0]))
				var y: float = float(HAZE_YS[c[1]])
				var a: float = float(HAZE_A[c[1]][absi(c[0])])
				var t: float = smoothstep(float(HAZE_SPLIT[0]), float(HAZE_SPLIT[1]), y)
				a = 1.0 - pow(1.0 - a, t if upper else 1.0 - t)
				any = any or a > 0.003
				# the top edge follows the far rim of the top tier's underside
				if upper and c[1] == 0:
					y = _under_tier(0, x)
				pts.append(Vector3(CX + x, y, -d))
				cols.append(Color(Color(HAZE_COL[c[1]]), a))
			if any:
				b.overlay_poly(pts, cols, 1.0, 0.0)


## the height on the upper haze sheet that the far rim of tier ti's underside covers, seen
## from the entry camera: the sheet starts right under it
func _under_tier(ti: int, x: float) -> float:
	var r: float = float(TIERS[ti][0])
	var y: float = float(TIERS[ti][1])
	return K.EYE + (y - K.EYE) * HAZE_D / (CD + sqrt(maxf(r * r - x * x, 0.0))) - 0.01
