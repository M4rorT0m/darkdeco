extends RefCounted
## PAINTED LIGHT for scene "tower" (and its open-world install): the colour of a surface point
## given a few warm sources. No engine lights: regions call this from their shade callables
## (Builder Callable(p, n) -> Color), so the light ends up in the vertex colours.
##
## The model, in two sentences: every source is a glowing rectangle (a window, a door, a lit
## slot) that sends warm light out of its front side; a surface point receives
## intensity x facing (its normal toward the source, slightly wrapped) x emission (how squarely it
## sits in front of the source) x a soft falloff 1 / (1 + (d / reach)^2)^2 that really ends.
## That irradiance k is added in LINEAR light to the surface's own (unlit) colour as k x WARM,
## with a soft knee so hot spots saturate to the light's colour instead of clipping.
##
## Stone tone (independent of the sources): stone() gives the unlit stone its soft gradient,
## a lift toward the top and toward the sky side (SKY), darker low down; weight w (0..1) lets a
## band fade it out at its seams so the shared wall colours meet exactly.
##
## Self-contained (no project preloads): any band may use it.
##   var srcs := [Light.area(centre, normal, half_u, half_v, intensity, reach)]
##   var c := Light.lit(base, p, n, srcs)          # base + the sources' light
##   var c2 := Light.lit(Light.stone(base, p, n, w), p, n, srcs)

const WARM := Color("#f2a04e")       ## the light's colour (sRGB): lamp amber
const WRAP := 0.1                    ## facing wrap: faces turned just past 90 deg still get a little
## the falloff ends between CUT_A and CUT_B reaches: on near-black stone even a little light
## shows strongly, so the pool must really end
const CUT_A := 2.5
const CUT_B := 4.5
const KNEE := 0.75                   ## linear level above which lit colour rolls off toward WARM_HOT
const WARM_HOT := Color("#ffd08a")   ## what over-exposed light tends to (never white)
## The sky side: direction the open sky / canyon light comes from (south-east, a little up), as
## in the reference, where faces turned to the open canyon are a step lighter.
const SKY := Vector3(0.55, 0.35, 0.76)


## A rectangular source. centre: its middle; n: the side it shines to (unit); half_u / half_v:
## half extents in its plane (vectors); intensity (1 = full); reach (m, the falloff's half point).
## core (per axis u, v; 0..1): which point the light seems to come FROM for the angles: 0 = the
## centre (a broad window: a floor point far away sees the whole pane), 1 = the nearest point (a
## long slot: each point along it lights its own neighbourhood). ep: emission exponent (<1 =
## also sideways). The distance for the falloff is always to the nearest point.
static func area(centre: Vector3, n: Vector3, half_u: Vector3, half_v: Vector3, intensity: float, reach: float, core := Vector2.ZERO, ep := 0.5) -> Dictionary:
	return {"c": centre, "n": n.normalized(), "u": half_u, "v": half_v, "i": intensity, "r": reach, "core": core, "ep": ep}


## Irradiance k (0..~1.5) at point p with unit normal n from the sources.
static func k_at(srcs: Array, p: Vector3, n: Vector3, wrap := WRAP) -> float:
	var k := 0.0
	for s: Dictionary in srcs:
		var c: Vector3 = s["c"]
		var sn: Vector3 = s["n"]
		var d := p - c
		if d.dot(sn) <= 0.0:
			continue     # behind the source's plane
		var hu: Vector3 = s["u"]
		var hv: Vector3 = s["v"]
		var lu := hu.length()
		var lv := hv.length()
		var au := Vector3.ZERO if lu < 1e-6 else hu / lu
		var av := Vector3.ZERO if lv < 1e-6 else hv / lv
		var a := clampf(d.dot(au), -lu, lu)
		var bb := clampf(d.dot(av), -lv, lv)
		var q := c + au * a + av * bb
		var core: Vector2 = s["core"]
		var qd := c + au * (a * core.x) + av * (bb * core.y)
		var dist := maxf((q - p).length(), 0.05)
		var l := (qd - p)
		var ll := l.length()
		if ll < 1e-4:
			continue
		l /= ll
		var emit := clampf(-l.dot(sn), 0.0, 1.0)
		if emit <= 0.0:
			continue
		var facing := clampf((n.dot(l) + wrap) / (1.0 + wrap), 0.0, 1.0)
		if facing <= 0.0:
			continue
		var r: float = s["r"]
		var att := 1.0 / (1.0 + (dist / r) * (dist / r))
		att *= att * (1.0 - smoothstep(CUT_A * r, CUT_B * r, dist))
		k += float(s["i"]) * facing * pow(emit, float(s["ep"])) * att
	return k


## base (sRGB, unlit) plus k of the warm light, added in linear light with a soft knee.
static func add(base: Color, k: float, warm := WARM) -> Color:
	if k <= 0.0005:
		return base
	var b := base.srgb_to_linear()
	var w := warm.srgb_to_linear()
	var hot := WARM_HOT.srgb_to_linear()
	var o := Color(b.r + w.r * k, b.g + w.g * k, b.b + w.b * k)
	var m := maxf(o.r, maxf(o.g, o.b))
	if m > KNEE:
		# roll the excess off toward the hot colour, never past 1
		var t := clampf((m - KNEE) / (1.6 - KNEE), 0.0, 1.0)
		var sc := (KNEE + (1.0 - KNEE) * (1.0 - (1.0 - t) * (1.0 - t))) / m
		o = Color(o.r * sc, o.g * sc, o.b * sc).lerp(hot, t * 0.35)
	var res := Color(clampf(o.r, 0.0, 1.0), clampf(o.g, 0.0, 1.0), clampf(o.b, 0.0, 1.0)).linear_to_srgb()
	res.a = base.a
	return res


## base lit by the sources at (p, n).
static func lit(base: Color, p: Vector3, n: Vector3, srcs: Array, gain := 1.0, wrap := WRAP) -> Color:
	return add(base, k_at(srcs, p, n, wrap) * gain)


## The unlit stone's soft tone: multiply in linear light by 1 + w x (lift(y) + sky facing).
## lift: a vertical ramp given as [[y, m], ...] (m = extra brightness, may be negative),
## linear between the stops, flat outside. w: the band's seam weight (0 = untouched).
static func stone(base: Color, n: Vector3, y: float, lift: Array, w: float, sky_k := 0.22) -> Color:
	if w <= 0.0:
		return base
	var m := _ramp(lift, y) + sky_k * maxf(0.0, n.dot(SKY))
	var f := 1.0 + w * m
	var l := base.srgb_to_linear()
	var o := Color(l.r * f, l.g * f, l.b * f).linear_to_srgb()
	o.a = base.a
	return o


static func _ramp(stops: Array, y: float) -> float:
	if stops.is_empty():
		return 0.0
	if y <= float(stops[0][0]):
		return float(stops[0][1])
	for i in range(1, stops.size()):
		var y1 := float(stops[i][0])
		if y <= y1:
			var y0 := float(stops[i - 1][0])
			var t := (y - y0) / maxf(y1 - y0, 1e-6)
			return lerpf(float(stops[i - 1][1]), float(stops[i][1]), t)
	return float(stops[stops.size() - 1][1])
