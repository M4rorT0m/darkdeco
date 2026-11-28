extends RefCounted
## SKY (corner test) — the sky all round, and the bottom of the world.
##
## One closed room about the world origin, seen from inside:
##  * 8 flat walls at R = 6000 m (scene 1's backdrop depth; the north wall IS scene 1's backdrop
##    plane z = -6000), from the fog floor up to V_TOP,
##  * a fog floor at Y_FLOOR (plan.gd Y_DEEP, 0.3 m above it so everything that "runs into the
##    deep fog" ends inside it),
##  * a lid.
## Painting: the wall color is a function of the VIEW DIRECTION from the scene 1 eye (0, 5.2, 0),
## so the corners of the room do not show:
##  * the tone ramps TONES (scene 1's, sampled from the concept) are read at the "row"
##    v_eq = 440 - 1000 * tan(elevation) / c(azimuth); toward north c = cos(azimuth), which makes
##    v_eq the scene 1 screen row exactly; the same toward east, south and west (level bands in a
##    frame that looks along an axis), with a smooth dip between (see _c).
##  * below row 325 the ramp runs into the canyon haze (HAZE = the far haze colors scene 1 shows
##    through the viaduct arches and at the bottom of the abyss), then into the fog teal #3c5764
##    straight down. The floor carries the same ramp radially, so wall and floor are one haze.
##  * the cloud streaks, CLOUDS, in scene 1's five tones. On the north wall, inside scene 1's
##    window (concept u 256..676, v 0..135), they are scene 1's traced streak map, re-traced
##    after the ghosts of the skyline were taken out of it (the old trace was an inpaint behind
##    the towers; once the camera moves, the towers no longer cover the same spots). Everywhere
##    else they are continued by a streak field per view direction (same streak slope, sizes and
##    tone steps, no period short of the full circle), blended into the traced map at the window.
##    The field is posterized and traced into rings per wall; rings are stacked LAYER_STEP toward
##    the inside by containment depth and filled with the tone just inside them, as in scene 1.
##    The streaks stop below row ~150 (the low sky is plain, as in scene 1) and thin out above
##    52 degrees; the lid is plain.
## CLOUDS is generated data: the field was posterized and traced offline (numpy + contourpy;
## the generator is not part of the repo for this throwaway test, see the builder's report).
## All colors are final: fog weight 0, no lamp receptivity.

const R := 6000.0            ## wall distance (m) from the origin, to the middle of each wall
const M_PX := 6.0            ## meters per painting px on a wall (lens focal 1000 px at 6000 m)
const NF := 8                ## walls; wall 0 faces north (-Z), then clockwise seen from above
const EYE_Y := 5.2
const V_TOP := -1500.0       ## planar row of the wall top (y = 11645 m, 62.7 degrees up)
const Y_FLOOR := -599.7      ## fog floor (plan.gd Y_DEEP + 0.3)
const LAYER_STEP := 2.0      ## depth step between stacked cloud layers (m)
const COLS := 8              ## ramp mesh columns per wall
## far haze below the sky, by row (scene 1's canyon backdrop, regions/chasm.gd haze()), ending in the fog teal
const HAZE := [[336, "3c5461"], [350, "3e5663"], [366, "415866"], [382, "425b68"], [398, "445e6b"],
	[420, "445e6c"], [450, "435f6d"], [500, "435f6d"], [530, "435f6d"], [556, "405a68"], [590, "405a69"],
	[614, "3e5968"], [638, "3d5766"], [662, "3b5562"], [686, "3a5461"], [710, "395360"], [734, "38525f"],
	[760, "38525f"], [800, "39505e"], [860, "3b5361"], [900, "3d5764"], [941, "3e5865"], [1100, "3c5764"]]
const SKY_END := 325.0       ## the sky ramp ends here and blends into HAZE[0]

var _tc: Array = []          ## TONES as Colors
var _hz: Array = []          ## HAZE colors


func build(b) -> void:
	var prev_fog: float = b.fog
	var prev_light: float = b.light
	b.fog = 0.0
	b.light = 0.0
	_tc.clear()
	for row in TONES:
		var cs: Array = []
		for h in row:
			cs.append(Color(String(h)))
		_tc.append(cs)
	_hz.clear()
	for st in HAZE:
		_hz.append(Color(String(st[1])))
	_room(b)
	_clouds_round(b)
	b.fog = prev_fog
	b.light = prev_light


# =====================================================================================
# painting math
# =====================================================================================

## Row scale of the ramp per azimuth (radians, 0 = north): cos (planar rows, so the bands lie
## level in a frame that looks north, east, south or west) within D0 of the four cardinal
## directions, a smooth dip to C45 at the diagonals.
const D0 := 0.27053        ## 15.5 degrees: covers scene 1's sky window
const C45 := 0.89484
static func _c(az: float) -> float:
	var d: float = absf(wrapf(az, -PI / 4.0, PI / 4.0))
	if d <= D0:
		return cos(d)
	var t: float = (d - D0) / (PI / 4.0 - D0)
	var m0: float = -sin(D0) * (PI / 4.0 - D0)
	return (2.0 * t * t * t - 3.0 * t * t + 1.0) * cos(D0) + (t * t * t - 2.0 * t * t + t) * m0 + (-2.0 * t * t * t + 3.0 * t * t) * C45


## The painting row of world point p (scene 1's screen row on the north wall).
static func _veq(p: Vector3) -> float:
	var hd: float = maxf(sqrt(p.x * p.x + p.z * p.z), 0.001)
	return 440.0 - 1000.0 * (p.y - EYE_Y) / (hd * _c(atan2(p.x, -p.z)))


## Tone ramp i (0 = base sky .. 4 = darkest streak core) at row v.
func _tone(i: int, v: float) -> Color:
	var cs: Array = _tc[i]
	var x: float = (v + 8.0) / 8.0
	if x <= 0.0:
		return cs[0]
	var k: int = int(x)
	if k >= cs.size() - 1:
		return cs[cs.size() - 1]
	return (cs[k] as Color).lerp(cs[k + 1], x - float(k))


## The wall / floor color at row v: sky ramp, canyon haze, fog teal.
func _base(v: float) -> Color:
	if v <= SKY_END:
		return _tone(0, v)
	var v0: float = float(HAZE[0][0])
	if v < v0:
		return _tone(0, SKY_END).lerp(_hz[0], (v - SKY_END) / (v0 - SKY_END))
	var n: int = HAZE.size()
	for k in range(1, n):
		var v1: float = float(HAZE[k][0])
		if v <= v1:
			var va: float = float(HAZE[k - 1][0])
			return (_hz[k - 1] as Color).lerp(_hz[k], (v - va) / (v1 - va))
	return _hz[n - 1]


## Point of wall f (middle azimuth azf) in direction az at painting row v.
static func _wall_pt(azf: float, az: float, v: float) -> Vector3:
	var hd: float = R / cos(az - azf)
	return Vector3(sin(az) * hd, EYE_Y + (440.0 - v) / 1000.0 * _c(az) * hd, -cos(az) * hd)


## Point of wall f in direction az at height y.
static func _wall_at(azf: float, az: float, y: float) -> Vector3:
	var hd: float = R / cos(az - azf)
	return Vector3(sin(az) * hd, y, -cos(az) * hd)


## Floor point in direction az at painting row v (v > 440).
static func _floor_pt(az: float, v: float) -> Vector3:
	var hd: float = (EYE_Y - Y_FLOOR) * 1000.0 / ((v - 440.0) * _c(az))
	return Vector3(sin(az) * hd, Y_FLOOR, -cos(az) * hd)


# =====================================================================================
# the room: walls, fog floor, lid, with the ramp as a mesh along rows of equal v_eq
# =====================================================================================

func _room(b) -> void:
	var shade: Callable = func(p: Vector3, _n: Vector3) -> Color:
		return _base(_veq(p))
	var rows: Array = []
	for v in TONE_V:
		if float(v) <= 320.0:
			rows.append(float(v))
	rows.append(SKY_END)
	for st in HAZE:
		if float(st[0]) <= 530.0:
			rows.append(float(st[0]))
	var frows: Array = []
	for st in HAZE:
		if float(st[0]) > 550.0:
			frows.append(float(st[0]))
	frows.append(2000.0)
	var y_top: float = EYE_Y + (440.0 - V_TOP) * M_PX
	var top_c := Vector3(0.0, y_top, 0.0)
	var bot_c := Vector3(0.0, Y_FLOOR, 0.0)
	for f in NF:
		var azf: float = TAU * float(f) / float(NF)
		var nin := Vector3(-sin(azf), 0.0, cos(azf))
		for j in COLS:
			var a0: float = azf + (float(j) / float(COLS) - 0.5) * TAU / float(NF)
			var a1: float = azf + (float(j + 1) / float(COLS) - 0.5) * TAU / float(NF)
			# wall: top band, then the ramp rows, then down to the floor
			var pa: Vector3 = _wall_at(azf, a0, y_top)
			var pb: Vector3 = _wall_at(azf, a1, y_top)
			for v in rows:
				var qa: Vector3 = _wall_pt(azf, a0, v)
				var qb: Vector3 = _wall_pt(azf, a1, v)
				b.quad(pa, pb, qb, qa, shade, nin)
				pa = qa
				pb = qb
			var ja: Vector3 = _wall_at(azf, a0, Y_FLOOR)
			var jb: Vector3 = _wall_at(azf, a1, Y_FLOOR)
			b.quad(pa, pb, jb, ja, shade, nin)
			# fog floor: from the wall inward along rows of equal v_eq, closing at the middle
			pa = ja
			pb = jb
			for v in frows:
				var fa: Vector3 = _floor_pt(a0, v)
				var fb: Vector3 = _floor_pt(a1, v)
				b.quad(pa, pb, fb, fa, shade, Vector3.UP)
				pa = fa
				pb = fb
			b.tri(pa, pb, bot_c, shade, Vector3.UP)
			# lid
			b.tri(_wall_at(azf, a0, y_top), _wall_at(azf, a1, y_top), top_c, shade, Vector3.DOWN)


# =====================================================================================
# clouds
# =====================================================================================

## The streaks: CLOUDS = [wall, base64(gzip(int16 stream))], the stream is
## [tone, layer, n, a0, h0, a1, h1, ...] per ring, a / h in quarter px on that wall
## (a to the right from the wall's middle, h = planar row).
func _clouds_round(b) -> void:
	for blob in CLOUDS:
		var f: int = blob[0]
		var azf: float = TAU * float(f) / float(NF)
		var nin := Vector3(-sin(azf), 0.0, cos(azf))
		var right := Vector3(cos(azf), 0.0, sin(azf))
		var mid := Vector3(sin(azf) * R, EYE_Y, -cos(azf) * R)
		var raw: PackedByteArray = Marshalls.base64_to_raw(String(blob[1])).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
		var n: int = raw.size() / 2
		var i: int = 0
		while i + 3 <= n:
			var tone: int = raw.decode_s16(i * 2)
			var layer: int = raw.decode_s16(i * 2 + 2)
			var cnt: int = raw.decode_s16(i * 2 + 4)
			i += 3
			var org: Vector3 = mid + nin * (LAYER_STEP * float(layer + 1))
			var pts := PackedVector3Array()
			for k in cnt:
				var a: float = float(raw.decode_s16((i + 2 * k) * 2)) * 0.25
				var h: float = float(raw.decode_s16((i + 2 * k + 1) * 2)) * 0.25
				pts.append(org + right * (a * M_PX) + Vector3(0.0, (440.0 - h) * M_PX, 0.0))
			i += 2 * cnt
			var shade: Callable = func(p: Vector3, _n: Vector3) -> Color:
				return _tone(tone, _veq(p))
			b.poly(pts, shade, nin)


# --- BEGIN SCENE 1 TONE RAMPS (regions/sky.gd, sampled from reference/concept.jpg) ---
#@OLD_DATA@# --- END SCENE 1 TONE RAMPS ---

# --- BEGIN GENERATED CLOUD DATA ---
#@GEN_DATA@# --- END GENERATED CLOUD DATA ---
