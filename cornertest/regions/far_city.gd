extends RefCounted
## FAR CITY (corner test) — the far skyline all round the horizon, as closed towers that rise
## out of the deep fog. Everything here stands 300 .. 2700 m from the scene 1 camera.
##
## How a tower is described: as scene 1 describes its skyline, by a frontal elevation in pixels
## of a 1000 px lens (principal point (530, 440), eye 5.2 m up) at a depth d. Here the outline is
## unprojected ONCE at depth d and extruded straight back by a real depth t (_solid): a closed
## prism with front, back, sides, top and a foot below the fog floor. No view-ray extrusion: the
## side that faces the view axis is a real wall and shows.
##  * _north():  scene 1's skyline (SHAPES, RAMPS: its traced outlines and measured ramps), in the
##               scene 1 frame. Tiers, crowns and needles are centered on their tower (key "o" =
##               setback of the front), facade details (t <= 0.45: pilasters, lit strips, panes)
##               are slabs that sit on their host's front and reach EMBED into it, every body
##               runs down into the fog, bridges end inside towers.
##  * _east():   the east horizon, composed in the frame of the travelling camera's east leg
##               (eye (20, 11.05, -84.5) looking +X): one landmark tower closing the street, the
##               big tower's kit mirrored, with crowned and needled towers stepping away from it.
##  * _ring():   the rest of the horizon in five distance layers (LAYERS: ramps measured on
##               scene 1's towers of that distance; each layer lighter and hazier, maroon only on
##               needle tips against the sky): stepped towers, crowns with pinnacles, shed roofs,
##               pairs joined by a sky bridge, a few lit slit strips and windows.
## Colors: per vertex from the tower's ramp at its painting row (soft vertical gradient), faces
## away from the view axis, backs and tops in the building's darker tone (DARK). Below row FADE0
## every tower dissolves into the far haze (HAZE, the same rows as the sky's lower wall), so the
## feet vanish in the fog. All colors are final: fog weight 0, no lamp receptivity.

const Y_BOT := -600.5        ## feet end here, below the sky region's fog floor (-599.7)
const FADE0 := 322.0         ## rows: the tower's own ramp ends ...
const FADE1 := 344.0         ## ... and the far haze begins
const EMBED := 0.3           ## facade details reach this far into their host (m)
const MIN_BAND := 4.0        ## rows: faces are cut at the ramp stops, but not finer than this
const BACK_BAND := 20.0      ## rows: band height on back faces
const DARK := 0.9            ## backs, tops, faces away from the view axis
const HAZE := [[336, "3c5461"], [350, "3e5663"], [366, "415866"], [382, "425b68"], [398, "445e6b"],
	[420, "445e6c"], [450, "435f6d"], [500, "435f6d"], [530, "435f6d"], [556, "405a68"], [590, "405a69"],
	[614, "3e5968"], [638, "3d5766"], [662, "3b5562"], [686, "3a5461"], [710, "395360"], [734, "38525f"],
	[760, "38525f"], [800, "39505e"], [860, "3b5361"], [900, "3d5764"], [941, "3e5865"], [1100, "3c5764"]]

## Ring layers: distance range (m), body ramp by row (measured: L0 big tower / dark front blocks,
## L1 towers A and C, L2 tower B, L3 the hazy gap towers, L4 the far spire tower), needle tip.
const LAYERS := [
	{"d": [360.0, 470.0], "tip": "2f4250", "v": [-80, 0, 64, 128, 176, 216, 256, 330],
		"c": ["1d2d37", "1d2c36", "1d2e38", "1f303b", "223440", "253843", "283c47", "2d414c"]},
	{"d": [540.0, 760.0], "tip": "4a2e34", "v": [-40, 20, 48, 64, 128, 176, 256, 330],
		"c": ["38313d", "36323d", "2b3440", "293542", "2c3c49", "314350", "364a57", "384e5b"]},
	{"d": [840.0, 1100.0], "tip": "56353a", "v": [60, 116, 144, 200, 256, 330],
		"c": ["3b3946", "383b48", "37414f", "35444f", "364a57", "394f5b"]},
	{"d": [1350.0, 1900.0], "tip": "6b4f58", "v": [100, 128, 200, 232, 280, 330],
		"c": ["3e3d48", "404650", "3f4856", "3d4a59", "3b4e5c", "384e5c"]},
	{"d": [2300.0, 2700.0], "tip": "4d3035", "v": [30, 96, 144, 200, 232, 256, 330],
		"c": ["38383d", "3a3c43", "3b414b", "3c4954", "3c4d57", "354753", "344652"]},
]
## the palest far towers, low against the pink of the horizon (scene 1: G_tower2)
const PALE := {"v": [150, 216, 232, 264, 300, 330], "c": ["5f5860", "5d5961", "505762", "525b68", "495866", "485867"]}
## lit slit strips, top to foot (scene 1: BT_lit / C_lit, B_lit): slate above, warm at the foot
const LIT := [["2a3b46", "3e4952", "646561", "7e756b", "4e504f"], ["2c3a47", "3e4a54", "5c5c5d", "73706e", "686a6f"],
	["3a4652", "4b5159", "656469", "777372", "676968"]]
## small window panes, top to bottom (scene 1: BT_win, C_win, B_win)
const PANE := [["4e5254", "675c5b", "88736a", "4c4548"], ["3e4851", "4c565c", "5b6160", "3c454c"], ["49555f", "616b75", "616e76", "47545c"]]

var b                        ## DecoBuilder
var _hz: Array = []
var _outlines: Dictionary = {}
var _f0: float = FADE0       ## rows between which the solids being built dissolve into the haze
var _f1: float = FADE1
var _pale := false           ## ring: the tower being built takes the pale far ramp (PALE)


func build(builder) -> void:
	b = builder
	var prev_fog: float = b.fog
	var prev_light: float = b.light
	b.fog = 0.0
	b.light = 0.0
	_hz.clear()
	for st in HAZE:
		_hz.append(Color(String(st[1])))
	_f0 = FADE0
	_f1 = FADE1
	_north()
	_east()
	_ring()
	b.fog = prev_fog
	b.light = prev_light


# =====================================================================================
# the solid
# =====================================================================================

func _haze(v: float) -> Color:
	var n: int = HAZE.size()
	if v <= float(HAZE[0][0]):
		return _hz[0]
	for k in range(1, n):
		var v1: float = float(HAZE[k][0])
		if v <= v1:
			var v0: float = float(HAZE[k - 1][0])
			return (_hz[k - 1] as Color).lerp(_hz[k], (v - v0) / (v1 - v0))
	return _hz[n - 1]


static func _ramp(vs: Array, cs: Array, v: float) -> Color:
	var n: int = vs.size()
	if n == 1 or v <= float(vs[0]):
		return cs[0]
	for k in range(1, n):
		if v <= float(vs[k]):
			var v0: float = float(vs[k - 1])
			var t: float = (v - v0) / maxf(float(vs[k]) - v0, 1e-6)
			return (cs[k - 1] as Color).lerp(cs[k], t)
	return cs[n - 1]


## Color of a tower at painting px (u, v) on its front (world point p): its ramp (times k),
## dissolving between rows f0 and f1 into the haze the sky paints behind p.
func _color_at(info: Dictionary, u: float, v: float, k: float, p: Vector3, f0: float, f1: float) -> Color:
	if v >= f1:
		return _haze(_veq(p))
	var vs: Array = info["v"]
	var c: Color = _ramp(vs, info["l"], v)
	if info["two"]:
		var u0: float = float(info["u"][0])
		var u1: float = float(info["u"][1])
		c = c.lerp(_ramp(vs, info["r"], v), clampf((u - u0) / maxf(u1 - u0, 1e-6), 0.0, 1.0))
	c = Color(c.r * k, c.g * k, c.b * k)
	if v > f0:
		c = c.lerp(_haze(_veq(p)), (v - f0) / (f1 - f0))
	return c


func _shade(info: Dictionary, d: float, inv: Transform3D, k: float) -> Callable:
	var f0: float = _f0
	var f1: float = _f1
	return func(p: Vector3, _n: Vector3) -> Color:
		var lp: Vector3 = inv * p
		return _color_at(info, 530.0 + 1000.0 * lp.x / d, 440.0 - 1000.0 * (lp.y - 5.2) / d, k, p, f0, f1)


## The sky's painting row of world point p (the same function as cornertest/regions/sky.gd _veq,
## so a tower's foot takes exactly the haze color of the sky wall / fog floor behind it).
const D0 := 0.27053
const C45 := 0.89484
static func _veq(p: Vector3) -> float:
	var hd: float = maxf(sqrt(p.x * p.x + p.z * p.z), 0.001)
	var dd: float = absf(wrapf(atan2(p.x, -p.z), -PI / 4.0, PI / 4.0))
	var c: float = cos(dd)
	if dd > D0:
		var t: float = (dd - D0) / (PI / 4.0 - D0)
		var m0: float = -sin(D0) * (PI / 4.0 - D0)
		c = (2.0 * t * t * t - 3.0 * t * t + 1.0) * cos(D0) + (t * t * t - 2.0 * t * t + t) * m0 + (-2.0 * t * t * t + 3.0 * t * t) * C45
	return 440.0 - 1000.0 * (p.y - 5.2) / (hd * c)


static func _pt(xf: Transform3D, q: Vector2, d: float, back: float) -> Vector3:
	return xf * Vector3((q.x - 530.0) * d / 1000.0, 5.2 - (q.y - 440.0) * d / 1000.0, -(d + back))


## One closed solid. px = frontal outline in painting px at depth d of the frame xf (the scene 1
## frame for xf = identity); it is extruded straight back by t. Outline points at row >= 329
## run down to Y_BOT. Every face is cut at the ramp stops so the vertex colors carry the ramp.
func _solid(xf: Transform3D, px: PackedVector2Array, d: float, t: float, info: Dictionary) -> void:
	var inv: Transform3D = xf.affine_inverse()
	var ly: float = (inv * Vector3(xf.origin.x, Y_BOT, xf.origin.z)).y
	var v_bot: float = 440.0 - 1000.0 * (ly - 5.2) / d
	var outline := PackedVector2Array()
	var deep := false
	var umin := INF
	var umax := -INF
	var vmin := INF
	var vmax := -INF
	for q in px:
		var qq: Vector2 = q
		if qq.y >= 329.0:
			qq.y = v_bot
			deep = true
		outline.append(qq)
		umin = minf(umin, qq.x)
		umax = maxf(umax, qq.x)
		vmin = minf(vmin, qq.y)
		vmax = maxf(vmax, qq.y)
	var stops: Array = []
	for sv in info["v"]:
		if float(sv) < _f0:
			stops.append(float(sv))
	if deep:
		stops.append(_f0)
		stops.append(_f1)
		for st in HAZE:
			if float(st[0]) > _f1:
				stops.append(float(st[0]))
	stops.sort()
	var cuts: Array = [vmin]
	for sv in stops:
		if sv > float(cuts[cuts.size() - 1]) + MIN_BAND and sv < vmax - 0.01:
			cuts.append(sv)
	cuts.append(vmax)
	var sh_f: Callable = _shade(info, d, inv, 1.0)
	var sh_d: Callable = _shade(info, d, inv, DARK)
	var nf: Vector3 = (xf.basis * Vector3(0, 0, 1)).normalized()
	# front and back, banded (the back in coarser bands)
	var cuts_b: Array = [vmin]
	for cv in cuts:
		if float(cv) > float(cuts_b[cuts_b.size() - 1]) + BACK_BAND and float(cv) < vmax - 0.01:
			cuts_b.append(cv)
	cuts_b.append(vmax)
	for side in 2:
		var cs: Array = cuts if side == 0 else cuts_b
		for k in range(cs.size() - 1):
			var band := PackedVector2Array([Vector2(umin - 1.0, cs[k]), Vector2(umax + 1.0, cs[k]),
				Vector2(umax + 1.0, cs[k + 1]), Vector2(umin - 1.0, cs[k + 1])])
			for part in Geometry2D.intersect_polygons(outline, band):
				if part.size() < 3:
					continue
				var face := PackedVector3Array()
				for q in part:
					face.append(_pt(xf, q, d, 0.0 if side == 0 else t))
				if side == 0:
					b.poly(face, sh_f, nf)
				else:
					b.poly(face, sh_d, -nf)
	# the walls along the outline (sides, tops, steps, foot)
	var n: int = outline.size()
	var area := 0.0
	for i in n:
		var a0: Vector2 = outline[i]
		var c0: Vector2 = outline[(i + 1) % n]
		area += a0.x * (-c0.y) - c0.x * (-a0.y)
	var sgn: float = 1.0 if area > 0.0 else -1.0
	for i in n:
		var a: Vector2 = outline[i]
		var c: Vector2 = outline[(i + 1) % n]
		var e := Vector2(c.x - a.x, -(c.y - a.y))
		if e.length_squared() < 1e-10:
			continue
		var nl: Vector3 = Vector3(e.y, -e.x, 0.0).normalized() * sgn
		var nw: Vector3 = (xf.basis * nl).normalized()
		var sh: Callable = sh_d
		if absf(nl.y) <= 0.7 and nl.x * ((a.x + c.x) * 0.5 - 530.0) < 0.0:
			sh = sh_f          # the wall that faces the view axis: the building's lighter tone
		var ts: Array = [0.0]
		if absf(c.y - a.y) > 1e-6:
			for cv in cuts:
				var tt: float = (float(cv) - a.y) / (c.y - a.y)
				if tt > 1e-4 and tt < 1.0 - 1e-4:
					ts.append(tt)
		ts.append(1.0)
		ts.sort()
		for j in range(ts.size() - 1):
			var q0: Vector2 = a.lerp(c, float(ts[j]))
			var q1: Vector2 = a.lerp(c, float(ts[j + 1]))
			b.quad(_pt(xf, q0, d, 0.0), _pt(xf, q1, d, 0.0), _pt(xf, q1, d, t), _pt(xf, q0, d, t), sh, nw)


## A facade detail: a slab `proud` m in front of its host's front (depth d) that reaches EMBED
## into it, and its twin on the host's back (th = the host's depth), so the back of a tower
## carries the same pilasters, lit strips and panes as its front.
func _slab(xf: Transform3D, px: PackedVector2Array, d: float, proud: float, info: Dictionary, th: float) -> void:
	_solid(xf, px, d - proud, proud + EMBED, info)
	if th > 0.0:
		_solid(xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -(th + proud - EMBED))), px, d - proud, proud + EMBED, info)


static func _poly(raw: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in range(0, raw.size() - 1, 2):
		out.append(Vector2(float(raw[k]), float(raw[k + 1])))
	return out


static func _rect(u0: float, v0: float, u1: float, v1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)])


static func _flat(c) -> Dictionary:
	var col: Color = c if c is Color else Color(String(c))
	return {"v": [0.0], "l": [col], "r": [col], "u": [0.0, 1.0], "two": false}


static func _grad(vs: Array, hexes: Array, mul: float = 1.0) -> Dictionary:
	var cs: Array = []
	for h in hexes:
		var c := Color(String(h))
		cs.append(Color(c.r * mul, c.g * mul, c.b * mul))
	return {"v": vs, "l": cs, "r": cs, "u": [0.0, 1.0], "two": false}


## Frame that looks from the scene 1 eye toward azimuth az (degrees, 0 = north, 90 = east).
static func _frame(az_deg: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -deg_to_rad(az_deg)), Vector3.ZERO)


## Inside a frame: turn about its eye by du px of the lens, scale about the eye by s, mirror
## left-right about the view axis.
static func _place(du: float, s: float, mirror: bool) -> Transform3D:
	var eye := Vector3(0.0, 5.2, 0.0)
	var bs := Basis(Vector3.UP, -atan(du / 1000.0)) * Basis.from_scale(Vector3(-s if mirror else s, s, s))
	return Transform3D(bs, eye - bs * eye)


# =====================================================================================
# scene 1's skyline (north)
# =====================================================================================

func _north() -> void:
	_kit(Transform3D.IDENTITY, SHAPES.keys(), true)


## Scene 1 put its skyline 300 .. 2400 m out, the big tower at 420 m. The canyon towers scene 1
## shows through the viaduct arches stand up to 700 m out (cornertest/regions/chasm.gd), in front
## of the far haze; a tower that rises from the fog at 420 m would stand in front of them. So the
## whole skyline is moved out along its view rays (each tower scaled about the scene 1 eye: the
## same outline in the frame, a larger tower farther away), keeping the order of the towers:
## everything out to 700 m by 1.5 (the big tower stands at 630 m), less beyond, the farthest unchanged.
static func _s_of(d: float) -> float:
	if d <= 700.5:
		return 1.5
	if d <= 1000.0:
		return 1.344
	if d <= 1550.0:
		return 1.127
	if d <= 1620.0:
		return 1.106
	if d <= 1700.0:
		return 1.097
	if d <= 1900.0:
		return 1.072
	return 1.0


## Build the named SHAPES pieces in frame xf (far = moved out along the view rays, see _s_of).
func _kit(xf0: Transform3D, names: Array, far: bool = false) -> void:
	for pname in names:
		var xf: Transform3D = xf0
		if far:
			xf = xf0 * _place(0.0, _s_of(float(SHAPES[pname]["d"])), false)
		var s: Dictionary = SHAPES[pname]
		var d: float = float(s["d"]) + float(s.get("o", 0.0))
		var t: float = float(s.get("t", 10.0))
		if t <= 0.45:
			var host: String = _host_of(pname, names)
			if host != "":
				var hs: Dictionary = SHAPES[host]
				var hd: float = float(hs["d"]) + float(hs.get("o", 0.0))
				_slab(xf, _outline(pname), hd, float(hs["d"]) - float(s["d"]), _shade_info(pname), float(hs.get("t", 10.0)))
				continue
			push_warning("[far_city] detail without a host: %s" % pname)
		_solid(xf, _outline(pname), d, t, _shade_info(pname))


func _outline(pname: String) -> PackedVector2Array:
	if not _outlines.has(pname):
		_outlines[pname] = _poly(SHAPES[pname]["px"])
	return _outlines[pname]


## The body a facade detail sits on: the nearest piece behind it whose outline holds its middle.
func _host_of(pname: String, names: Array) -> String:
	var s: Dictionary = SHAPES[pname]
	var mid := Vector2.ZERO
	var o: PackedVector2Array = _outline(pname)
	for q in o:
		mid += q
	mid /= float(o.size())
	var best := ""
	var best_d := INF
	for other in names:
		var hs: Dictionary = SHAPES[other]
		if other == pname or float(hs.get("t", 10.0)) <= 0.45:
			continue
		var gap: float = float(hs["d"]) - float(s["d"])
		if gap < -0.01 or gap >= best_d:
			continue
		if Geometry2D.is_point_in_polygon(mid, _outline(other)):
			best = other
			best_d = gap
	return best


## Ramp data of a piece: {"v": stops, "l": colors, "r": colors, "u": [u0, u1], "two": bool}.
func _shade_info(pname: String) -> Dictionary:
	var s: Dictionary = SHAPES[pname]
	var vs: Array = []
	var cl: Array = []
	var cr: Array = []
	var ur: Array = [0.0, 1.0]
	var rname: String = String(s.get("ramp", pname))
	if s.has("color"):
		vs = [0.0]
		cl = [Color(String(s["color"]))]
	elif s.has("grad"):
		for st in s["grad"]:
			vs.append(float(st[0]))
			cl.append(Color(String(st[1])))
	elif RAMPS.has(rname):
		var r: Dictionary = RAMPS[rname]
		vs = r["v"]
		if r.has("c"):
			for h in r["c"]:
				cl.append(Color(String(h)))
		else:
			for h in r["l"]:
				cl.append(Color(String(h)))
			for h in r["r"]:
				cr.append(Color(String(h)))
			ur = r["u"]
	else:
		vs = [0.0]
		cl = [Color("2a3a46")]
	var two: bool = not cr.is_empty()
	if not two:
		cr = cl
	return {"v": vs, "l": cl, "r": cr, "u": ur, "two": two}


# =====================================================================================
# the east horizon: the view of the camera's last leg, composed
# =====================================================================================

func _east() -> void:
	# frame of the east leg: eye (20, 11.05, -84.5), looking +X (the street behind the right building)
	var xe := Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(20.0, 5.85, -84.5))
	var bt: Array = []
	var ck: Array = []
	var bk: Array = []
	var ak: Array = []
	var fk: Array = []
	for pname in SHAPES:
		var nm := String(pname)
		if nm.begins_with("BT_"):
			bt.append(pname)
		elif nm.begins_with("C_"):
			ck.append(pname)
		elif nm.begins_with("B_"):
			bk.append(pname)
		elif nm.begins_with("A_"):
			ak.append(pname)
		elif nm.begins_with("F1_"):
			fk.append(pname)
	# the landmark: the big tower's kit, mirrored, 15 % larger, closing the street (483 m ahead)
	_f0 = 330.0
	_f1 = 430.0
	_kit(xe * _place(30.0, 1.15, true), bt)
	_f0 = FADE0
	_f1 = 370.0
	# the crowned tower north of it (left in the frame), the ribbed needle tower south of it
	_kit(xe * _place(-262.0, 1.35, true), ck)
	_kit(xe * _place(338.0, 0.9, false), bk)
	# far behind: the slate-violet spire with the maroon needle, and a needle tower to the north-east
	_kit(xe * _place(-188.0, 1.0, false), fk)
	_kit(xe * _place(-512.0, 1.2, true), ak)
	_f0 = FADE0
	_f1 = FADE1


# =====================================================================================
# the ring: the rest of the horizon, layer by layer
# =====================================================================================

## Sectors (degrees from north, clockwise) the ring leaves free: scene 1's skyline, and for the
## three nearer layers the composed east horizon.
static func _free(az: float, layer: int) -> bool:
	var a: float = wrapf(az, -180.0, 180.0)
	if a > -20.0 and a < 10.5:
		return false
	if layer <= 2 and a > 64.0 and a < 106.0:
		return false
	return true


func _ring() -> void:
	var rng := RandomNumberGenerator.new()
	var counts: Array = [28, 52, 50, 56, 18]
	for layer in LAYERS.size():
		rng.seed = 7001 + layer * 131
		var L: Dictionary = LAYERS[layer]
		var step: float = 360.0 / float(counts[layer])
		var az: float = rng.randf_range(0.0, step)
		while az < 360.0:
			var here: float = az + rng.randf_range(-0.3, 0.3) * step
			az += step
			if not _free(here, layer):
				# keep the random sequence independent of the free sectors
				rng.randf()
				continue
			var dist: float = rng.randf_range(float(L["d"][0]), float(L["d"][1]))
			_ring_tower(rng, layer, here, dist)


func _ring_tower(rng: RandomNumberGenerator, layer: int, az: float, dist: float) -> void:
	var xf: Transform3D = _frame(az)
	_pale = false
	# near layers stay visible deeper into the fog than far ones
	_f0 = [330.0, 326.0, 322.0, 320.0, 320.0][layer]
	_f1 = [430.0, 392.0, 362.0, 344.0, 344.0][layer]
	# width (m) and the row of the top, per layer: near layers low and broad, far layers tall
	var wm: float
	var vtop: float
	var kind: int = [0, 0, 1, 1, 1, 1, 2, 2, 3, 4, 4, 4][rng.randi_range(0, 11)]
	match layer:
		0:
			wm = rng.randf_range(24.0, 50.0)
			vtop = rng.randf_range(165.0, 265.0)
			# a few tall ones, but only to the south and west: toward north and east the big tower
			# and the landmark stay the tallest dark shapes
			var azw: float = wrapf(az, 0.0, 360.0)
			if rng.randf() < 0.14 and azw > 130.0 and azw < 320.0:
				vtop = rng.randf_range(70.0, 130.0)
		1:
			wm = rng.randf_range(18.0, 34.0)
			vtop = rng.randf_range(40.0, 170.0)
		2:
			wm = rng.randf_range(22.0, 40.0)
			vtop = rng.randf_range(84.0, 190.0)
		3:
			wm = rng.randf_range(26.0, 52.0)
			vtop = rng.randf_range(150.0, 236.0)
			kind = rng.randi_range(0, 1)
			_pale = rng.randf() < 0.35
		_:
			wm = rng.randf_range(60.0, 100.0)
			vtop = rng.randf_range(44.0, 120.0)
			kind = 1
	if layer <= 2 and rng.randf() < 0.22:
		# a pair joined by a sky bridge
		var w: float = 1000.0 * wm / dist
		var gap: float = w * rng.randf_range(0.9, 1.6)
		var tm: float = _tower(xf, rng, layer, dist, 530.0 - (gap + w) * 0.5, wm, vtop, kind)
		var v2: float = vtop + rng.randf_range(10.0, 50.0)
		_tower(xf, rng, layer, dist + 2.0, 530.0 + (gap + w) * 0.5, wm * 0.85, v2, rng.randi_range(0, 4))
		var vb: float = maxf(vtop, v2) + rng.randf_range(24.0, 70.0)
		var hb: float = maxf(1000.0 * 6.0 / dist, 5.0)
		var info: Dictionary = _layer_info(layer, 0.94, 0.94, 0.0, 1.0)
		_solid(xf, _rect(530.0 - gap * 0.5 - w * 0.4, vb, 530.0 + gap * 0.5 + w * 0.4, vb + hb), dist + tm * 0.3, tm * 0.3, info)
	else:
		_tower(xf, rng, layer, dist, 530.0, wm, vtop, kind)


func _layer_info(layer: int, jl: float, jr: float, u0: float, u1: float) -> Dictionary:
	var L: Dictionary = PALE if _pale else LAYERS[layer]
	var cl: Array = []
	var cr: Array = []
	for h in L["c"]:
		var c := Color(String(h))
		cl.append(Color(c.r * jl, c.g * jl, c.b * jl))
		cr.append(Color(c.r * jr, c.g * jr, c.b * jr))
	return {"v": L["v"], "l": cl, "r": cr, "u": [u0, u1], "two": absf(jl - jr) > 0.001}


## A needle: a slim shaft with a pointed tip (scene 1's needles), from row v1 up to v_tip.
func _needle(xf: Transform3D, layer: int, d: float, uc: float, w: float, v_tip: float, v1: float) -> void:
	var tip := Color(String(LAYERS[layer]["tip"]))
	if v_tip > 150.0:
		tip = _ramp(LAYERS[layer]["v"], _layer_info(layer, 1.0, 1.0, 0.0, 1.0)["l"], v_tip)   # not against the sky
	var sh: float = v_tip + (v1 - v_tip) * 0.35
	_solid(xf, PackedVector2Array([Vector2(uc - w * 0.5, v1), Vector2(uc - w * 0.5, sh), Vector2(uc, v_tip),
		Vector2(uc + w * 0.5, sh), Vector2(uc + w * 0.5, v1)]), d, w * d / 1000.0, _flat(tip))


## Three lit slit strips on a facade (front depth d): slate above, warm at the foot.
func _lit(xf: Transform3D, layer: int, d: float, th: float, uc: float, wtot: float, v0: float, v1: float) -> void:
	var hexes: Array = LIT[mini(layer, 2)]
	var vs: Array = [v0, lerpf(v0, v1, 0.45), lerpf(v0, v1, 0.78), lerpf(v0, v1, 0.96), v1]
	var info: Dictionary = _grad(vs, hexes)
	var sw: float = wtot / 3.0
	for i in 3:
		var u0: float = uc - wtot * 0.5 + sw * float(i) + sw * 0.16
		var dv: float = (v1 - v0) * 0.06 * float(absi(i - 1))
		_slab(xf, _rect(u0, v0 + dv, u0 + sw * 0.68, v1), d, 0.4, info, th)


## A column of small window panes on a facade.
func _panes(xf: Transform3D, layer: int, d: float, th: float, u: float, v: float, count: int) -> void:
	var hexes: Array = PANE[mini(layer, 2)]
	var pw: float = maxf(1000.0 * 1.8 / d, 1.6)
	var ph: float = maxf(1000.0 * 3.8 / d, 3.2)
	for i in count:
		var v0: float = v + float(i) * ph * 1.3
		_slab(xf, _rect(u, v0, u + pw, v0 + ph), d, 0.3, _grad([v0, v0 + ph * 0.3, v0 + ph * 0.75, v0 + ph], hexes), th)


## One deco tower of the ring: elevation about column uc at depth d (width wm meters, top row vtop).
## kind 0 slab with a raised middle, 1 setbacks and needle, 2 crown with pinnacled wings,
## 3 shed roof, 4 stepped shoulder. Returns the body depth (m).
func _tower(xf: Transform3D, rng: RandomNumberGenerator, layer: int, d: float, uc: float, wm: float, vtop: float, kind: int) -> float:
	var w: float = 1000.0 * wm / d
	var tm: float = wm * rng.randf_range(0.7, 1.0)
	var jl: float = rng.randf_range(0.95, 1.05)
	var jr: float = jl * (1.0 if rng.randf() < 0.5 else rng.randf_range(0.92, 1.08))
	var u0: float = uc - w * 0.5
	var u1: float = uc + w * 0.5
	var info: Dictionary = _layer_info(layer, jl, jr, u0, u1)
	var hv: float = 330.0 - vtop
	var flip: float = -1.0 if rng.randf() < 0.5 else 1.0
	# a pilaster on the body, lighter or darker than the wall (scene 1: A_rib, C_facet, BT_f_strip)
	var pil: float = 0.0
	if layer <= 2 and w > 14.0 and rng.randf() < 0.65:
		pil = rng.randf_range(0.14, 0.24) * w
	var pil_u: float = uc + flip * w * rng.randf_range(0.18, 0.32) - pil * 0.5
	var pil_k: float = 1.13 if rng.randf() < 0.6 else 0.9
	var pil_info: Dictionary = _layer_info(layer, jl * pil_k, jl * pil_k, 0.0, 1.0)
	var lit_p: float = [0.3, 0.4, 0.3, 0.0, 0.0][layer]
	match kind:
		0:
			var s: float = minf(hv * rng.randf_range(0.04, 0.1), w * 0.5)
			var m: float = w * rng.randf_range(0.2, 0.34)
			_solid(xf, PackedVector2Array([Vector2(u0, vtop + s), Vector2(uc - m, vtop + s), Vector2(uc - m, vtop),
				Vector2(uc + m, vtop), Vector2(uc + m, vtop + s), Vector2(u1, vtop + s), Vector2(u1, 330.0), Vector2(u0, 330.0)]), d, tm, info)
			if pil > 0.0:
				_slab(xf, _rect(pil_u, vtop + s + 1.0, pil_u + pil, 330.0), d, 0.3, pil_info, tm)
			if rng.randf() < lit_p:
				_lit(xf, layer, d, tm, uc, m * 1.5, vtop + s * 0.4, vtop + s + hv * rng.randf_range(0.2, 0.45))
			elif layer <= 2 and rng.randf() < 0.5:
				_panes(xf, layer, d, tm, uc + flip * w * 0.22, vtop + s + hv * rng.randf_range(0.15, 0.4), rng.randi_range(2, 3))
		1:
			var h2: float = hv * rng.randf_range(0.08, 0.16)
			var h1: float = hv * rng.randf_range(0.08, 0.18)
			var vb: float = vtop + h1 + h2
			var w1: float = w * rng.randf_range(0.6, 0.74)
			var w2: float = w * rng.randf_range(0.32, 0.44)
			_solid(xf, _rect(u0, vb, u1, 330.0), d, tm, info)
			if pil > 0.0:
				_slab(xf, _rect(pil_u, vb + 1.0, pil_u + pil, 330.0), d, 0.3, pil_info, tm)
			_solid(xf, _rect(uc - w1 * 0.5, vtop + h2, uc + w1 * 0.5, vb + 1.0), d + tm * (1.0 - w1 / w) * 0.5, tm * w1 / w, info)
			_solid(xf, _rect(uc - w2 * 0.5, vtop, uc + w2 * 0.5, vtop + h2 + 1.0), d + tm * (1.0 - w2 / w) * 0.5, tm * w2 / w, info)
			if layer == 4 or rng.randf() < 0.75:
				var nw: float = maxf(w * 0.07, 1.3)
				_needle(xf, layer, d + tm * 0.5 - nw * d / 2000.0, uc, nw, vtop - hv * rng.randf_range(0.1, 0.22), vtop + 1.0)
			if rng.randf() < lit_p:
				_lit(xf, layer, d, tm, uc, w1 * 0.7, vb + hv * 0.03, vb + hv * rng.randf_range(0.2, 0.4))
			elif layer <= 2 and rng.randf() < 0.4:
				_panes(xf, layer, d, tm, uc - flip * w * 0.3, vb + hv * rng.randf_range(0.1, 0.3), 2)
		2:
			var vb2: float = vtop + hv * rng.randf_range(0.2, 0.3)
			var wc: float = w * 0.38
			var vw: float = vtop + (vb2 - vtop) * 0.5
			var tc: float = tm * 0.5
			_solid(xf, _rect(u0, vb2, u1, 330.0), d, tm, info)
			if pil > 0.0:
				_slab(xf, _rect(pil_u, vb2 + 1.0, pil_u + pil, 330.0), d, 0.3, pil_info, tm)
			_solid(xf, _rect(uc - wc * 0.5, vtop, uc + wc * 0.5, vb2 + 1.0), d + (tm - tc) * 0.5, tc, info)
			for side in [-1.0, 1.0]:
				var ua: float = uc + side * wc * 0.5
				var ub: float = uc + side * w * 0.46
				var pin: float = maxf(w * 0.06, 1.4)
				var um: float = (ua + ub) * 0.5
				_solid(xf, PackedVector2Array([Vector2(minf(ua, ub), vw), Vector2(um - pin * 0.5, vw), Vector2(um - pin * 0.5, vw - (vb2 - vtop) * 0.26),
					Vector2(um + pin * 0.5, vw - (vb2 - vtop) * 0.26), Vector2(um + pin * 0.5, vw), Vector2(maxf(ua, ub), vw),
					Vector2(maxf(ua, ub), vb2 + 1.0), Vector2(minf(ua, ub), vb2 + 1.0)]), d + (tm - tc) * 0.5 + 1.0, tc - 2.0, info)
			var vs2: float = vtop - hv * 0.05
			_solid(xf, PackedVector2Array([Vector2(uc - wc * 0.2, vs2), Vector2(uc + wc * 0.2, vs2), Vector2(uc + wc * 0.36, vtop + 1.0),
				Vector2(uc - wc * 0.36, vtop + 1.0)]), d + tm * 0.5 - tc * 0.25, tc * 0.5, info)
			var nw2: float = maxf(w * 0.05, 1.3)
			_needle(xf, layer, d + tm * 0.5 - nw2 * d / 2000.0, uc, nw2, vs2 - hv * rng.randf_range(0.08, 0.16), vs2 + 1.0)
			if layer <= 2:
				_lit(xf, layer, d + (tm - tc) * 0.5, tc, uc, wc * 0.8, vtop + (vb2 - vtop) * 0.12, vb2 - 0.5)
			if layer <= 2 and rng.randf() < 0.5:
				_panes(xf, layer, d, tm, uc + flip * w * 0.2, vb2 + hv * rng.randf_range(0.1, 0.25), 3)
		3:
			var sl: float = minf(w * rng.randf_range(0.5, 0.8), hv * 0.3)
			var pts := PackedVector2Array([Vector2(uc - flip * w * 0.5, vtop + sl), Vector2(uc + flip * w * 0.2, vtop),
				Vector2(uc + flip * w * 0.5, vtop), Vector2(uc + flip * w * 0.5, 330.0), Vector2(uc - flip * w * 0.5, 330.0)])
			_solid(xf, pts, d, tm, info)
			if layer <= 2 and rng.randf() < 0.5:
				_panes(xf, layer, d, tm, uc + flip * w * 0.26, vtop + sl + hv * rng.randf_range(0.05, 0.3), rng.randi_range(2, 3))
		_:
			var st: float = minf(hv * rng.randf_range(0.06, 0.12), w * 0.45)
			var q := PackedVector2Array([Vector2(uc - flip * w * 0.5, vtop + 2.0 * st), Vector2(uc - flip * w * 0.17, vtop + 2.0 * st),
				Vector2(uc - flip * w * 0.17, vtop + st), Vector2(uc + flip * w * 0.17, vtop + st), Vector2(uc + flip * w * 0.17, vtop),
				Vector2(uc + flip * w * 0.5, vtop), Vector2(uc + flip * w * 0.5, 330.0), Vector2(uc - flip * w * 0.5, 330.0)])
			_solid(xf, q, d, tm, info)
			if pil > 0.0:
				_slab(xf, _rect(pil_u, vtop + 2.0 * st + 1.0, pil_u + pil, 330.0), d, 0.3, pil_info, tm)
			if rng.randf() < 0.5:
				var nw3: float = maxf(w * 0.05, 1.3)
				_needle(xf, layer, d + tm * 0.3, uc + flip * w * 0.33, nw3, vtop - hv * rng.randf_range(0.06, 0.14), vtop + 1.0)
			if rng.randf() < lit_p:
				_lit(xf, layer, d, tm, uc + flip * w * 0.33, w * 0.26, vtop + st * 0.5, vtop + 2.0 * st + hv * rng.randf_range(0.1, 0.3))
	return tm


## piece: d = front depth of its tower (m), o = setback of this piece's front behind d, t = depth
## of the solid (m; <= 0.45: a facade detail on its host), px = frontal outline [u0,v0, ...] in
## scene 1 pixels (rows >= 329 run down into the fog); ramp = use another piece's RAMPS entry,
## hg = left / right ramps, grad = [[v, hex], ...], color = flat hex.
## Traced from scene 1 (regions/far_city.gd); changed where a consistent solid needed it (see
## the header): centered tiers, bridges that end in towers, bodies cut at the frame edge closed.
const SHAPES := {
	# ---- far right spire tower, hazy slate-violet: needle tip (642.2,30.5), stepped spire
	# 639.5..645 at v 44, 636.5..648.2 at v 55.5, crown 629.8..652.5 from v 66, lower body from
	# u 622.5 below v 96.5 (concept). Its right side hides behind the right building.
	"F1_needle": {"d": 2400, "o": 19.5, "t": 1, "px": [641.6,44.5, 641.6,38, 642.2,30.5, 642.8,38, 642.8,44.5], "color": "4d3035"},
	"F1_spire": {"d": 2400, "o": 5, "t": 30, "px": [639.5,44, 645,44, 645,49, 646.5,52, 648.2,55.5, 648.4,63, 651.5,64.5, 652.5,66, 652.5,97, 629.8,97, 629.8,66, 631,64.5, 634,63, 636.5,55.5, 638,52, 639.5,49]},
	"F1_body": {"d": 2400, "t": 40, "px": [622.5,96.5, 660,96.5, 660,330, 622.5,330]},
	# ---- far hazy tower glimpsed between the left building and tower A (u 278..289, top v 106)
	"FL_haze": {"d": 1800, "t": 30, "px": [255,106, 289,106, 289,330, 255,330]},

	# ---- tower A: left spire tower (needle tip (304.6,5.5), crown 298..311, tier 294..315,
	# shaft 286.6..320.8 from v 64.6)
	"A_needle": {"d": 560, "o": 5.7, "t": 0.6, "px": [304.9,19, 304.9,10, 305.45,5.5, 306,10, 306,19], "color": "4a2e34"},
	"A_crown": {"d": 560, "o": 4, "t": 4, "px": [301.6,18.2, 309.2,18.2, 309.2,32.5, 309.8,32.5, 309.8,47, 298.9,47, 298.9,32.5, 301.6,32.5]},
	# dark corner pinnacle right of the crown (311.2..312.6 / 36.5..46)
	"A_pinR": {"d": 560, "o": 2.3, "t": 0.8, "px": [311.2,46, 311.2,38.5, 311.9,36.5, 312.6,38.5, 312.6,46], "color": "4c353b"},
	"A_tier": {"d": 560, "o": 2, "t": 8, "px": [294.3,45.7, 315.2,45.7, 315.2,65, 294.3,65]},
	"A_shaft": {"d": 560, "t": 12, "px": [287,64.1, 321.9,64.1, 321.9,330, 287,330], "hg": 1},
	# lighter pilaster on the shaft's left half (u 293.5..299.5)
	"A_rib": {"d": 559.7, "t": 0.3, "px": [293.5,64.1, 299.5,64.1, 299.5,166.5, 293.5,166.5]},

	# ---- lower-left blocks in front of tower A's base (u 270..336, v 134..300)
	# lighter block with a chamfered top-left corner (270.5,143.8)-(279,134.6)
	"LF1": {"d": 600, "t": 12, "px": [270.3,144, 278.6,134, 290,134, 290,330, 270.3,330]},
	# dark horizontal band (bridge) v 166.5..186 across u 266..336
	"DB_bridge": {"d": 518.5, "t": 9, "px": [240,166.5, 329.6,166.5, 329.6,186, 240,186]},
	# the tower the band runs into on its left (hidden behind the left building from scene 1)
	"L0": {"d": 512, "t": 18, "px": [236,152, 262,152, 262,330, 236,330], "ramp": "DB2"},
	# lighter block below the band, rounded top-right corner (304,190)
	"LB2": {"d": 470, "t": 10, "px": [250,186, 300,186, 303,187.5, 304.2,190.5, 304.2,330, 250,330]},
	# darker block right of it (u 304..330, from the band down), windows at (318..322, 245..270)
	"DB2": {"d": 520, "t": 12, "px": [313.5,145, 330,145, 330,330, 304.2,330, 304.2,186, 313.5,186]},
	# dark stepped little tower in front (spire tip (286.6,212))
	"LS_spire": {"d": 300, "o": 2.6, "t": 0.8, "px": [286.3,226, 286.3,216, 287.1,211.5, 287.9,216, 287.9,226], "grad": [[212, "2f4250"], [218, "283b49"], [225, "223543"]]},
	"LS_body": {"d": 300, "t": 6, "px": [283,224, 292,224, 292,236.4, 294.8,236.4, 294.8,254.5, 303.7,254.5, 303.7,265, 314.2,265, 314.2,330, 252,330, 252,253.4, 280,253.4, 280,236.4, 283,236.4]},

	# ---- tower B: needle tip (338,63.5), stepped spire 330.5..345 at v 113, body 327.4..358
	"B_needle": {"d": 900, "o": 7.6, "t": 0.8, "px": [337.1,84, 337.1,70, 337.9,63.5, 338.7,70, 338.7,84], "color": "56353a"},
	# ribbed stepped spire (dark ribs 334/337/340, lighter ribs between), hazier at its top
	"B_spire": {"d": 900, "o": 3, "t": 10, "px": [336.4,80, 339.4,80, 341.6,84.5, 341.8,95, 344.2,97, 345.4,115.4, 330.4,115.4, 331.4,97, 333.4,95, 333.8,84.5], "grad": [[84, "5c4348"], [92, "4b3e44"], [104, "453d45"], [113, "443d46"]]},
	"B_rib_a": {"d": 899.7, "t": 0.2, "px": [334.9,86, 336.7,86, 336.7,113.6, 334.9,113.6], "grad": [[86, "614c50"], [96, "554c56"], [112, "544e58"]]},
	"B_rib_b": {"d": 899.7, "t": 0.2, "px": [337.9,86, 339.6,86, 339.6,113.6, 337.9,113.6], "grad": [[86, "5d484c"], [96, "524b53"], [112, "514b52"]]},
	"B_rib_c": {"d": 899.7, "t": 0.2, "px": [340.8,88, 342.6,88, 342.6,113.6, 340.8,113.6], "grad": [[88, "664549"], [98, "5e5056"], [112, "5f5459"]]},
	"B_body": {"d": 900, "t": 16, "px": [326.3,114.6, 350,114.6, 350,122, 355.5,122, 355.5,127, 358.3,127, 358.3,330, 326.3,330], "hg": 1},

	# ---- sky bridge between tower B and tower C (u 340..410, v 177.5..193)
	"SB_bridge": {"d": 904, "t": 8, "px": [340,179, 412,179, 412,194.5, 340,194.5]},
	# the tower the sky bridge lands in, behind tower C (hidden from scene 1)
	"CX": {"d": 902, "t": 24, "px": [399,160, 446,160, 446,330, 399,330], "ramp": "B_body"},

	# ---- hazy far towers seen through the pink gap below the sky bridge (u 358..397, v 200..300)
	"G_spire": {"d": 1500, "o": 13, "t": 2, "px": [386.9,214, 386.9,206, 387.6,200.5, 388.4,206, 388.4,214], "grad": [[201, "6b4f58"], [207, "5e4650"], [213, "4a3f48"]]},
	"G_crown": {"d": 1500, "o": 8.5, "t": 11, "px": [384.2,213.5, 391.6,213.5, 391.6,225.5, 384.2,225.5]},
	"G_tower1": {"d": 1500, "t": 28, "px": [377.7,225, 397,225, 397,330, 377.7,330]},
	"G_tower2": {"d": 1600, "t": 20, "px": [359.3,218, 368.7,218, 368.7,330, 359.3,330]},
	"G_tower3": {"d": 1650, "t": 20, "px": [375.5,227.5, 392,227.5, 392,330, 375.5,330]},

	# faint hazy column under the sky bridge's right end (u 391.5..396.8 / v 195.5..226)
	"G_haze5": {"d": 1800, "t": 10, "px": [391.5,188, 396.8,188, 396.8,330, 391.5,330]},

	# ---- tower C: needle tip (431.2,50.7), spire shoulders v 80, crown core 424.3..437.9 with
	# lit strips, crown wings with pinnacles (417,95.7) and (444.8,100), body 421.4..453.6 from
	# v 128.6, lower-left wing 397.9..416.4 from v 143.6
	"C_needle": {"d": 640, "o": 6.6, "t": 0.7, "px": [430.9,69.5, 430.9,58, 431.45,50.5, 432,58, 432,69.5], "color": "472d30"},
	"C_spire": {"d": 640, "o": 3, "t": 8, "px": [429,66.8, 433.6,66.8, 434.2,72, 434.9,76, 435.6,80.4, 427.4,80.4, 427.8,76, 428.2,72]},
	"C_core": {"d": 640, "t": 14, "px": [424,79.6, 436.8,79.6, 437.2,100, 437,132.5, 424.3,132.5, 424,100]},
	"C_wingL": {"d": 645, "t": 12, "px": [410.1,105.7, 416,105.7, 416,95.7, 418,95.7, 418,105.7, 424.4,105.7, 424.4,145, 410.1,145]},
	"C_wingR": {"d": 645, "t": 12, "px": [437.8,106.4, 443.6,106.4, 443.6,100, 446,100, 446,106.4, 449.1,106.4, 449.1,140, 437.8,140]},
	"C_body": {"d": 630, "t": 30, "px": [421.6,129.3, 448.6,129.3, 448.6,133.6, 453.6,133.6, 453.6,330, 416.4,330, 416.4,140, 421.6,140], "hg": 1},
	"C_wingLow": {"d": 650, "t": 20, "px": [399,143.6, 402.6,143.6, 402.6,136.4, 406.6,136.4, 406.6,143.6, 417.2,143.6, 417.2,330, 395.2,330, 395.2,195, 396.2,195, 396.2,148, 397,146], "hg": 1},

	# ---- small spire tower right of tower C: needle tip (468.6,120), block 464.3..472.9 from v 128
	"D_spire": {"d": 600, "o": 5.6, "t": 0.8, "px": [468,128.8, 468,123, 468.75,119.5, 469.5,123, 469.5,128.8], "color": "553433"},
	"D_block": {"d": 600, "t": 12, "px": [464.3,128.5, 473.5,128.5, 473.5,330, 464.3,330]},
	# hazy lighter block behind (u 452..466 from v 155)
	"D_low": {"d": 610, "t": 20, "px": [452,155, 466,155, 466,330, 452,330]},
	# dark building with a slanted roof in front: roof (449.5,186.8)-(467,168.5)-(474,166.8),
	# left wall u 449.5 (concept), pilaster stripes, darker toward the big tower
	"D_slant": {"d": 590, "t": 14, "px": [449,187.2, 452,184.5, 456,182, 460,177.5, 464,173, 467,168.5, 474,166.8, 474,330, 449,330], "hg": 1},

	# ---- the big central tower: crown section 490.5..583.5 rising out of frame, slanted
	# shoulders to the body 473..606.5 (v 47 / 40), setback to 614 below v 127
	"BT_body": {"d": 420, "t": 60, "px": [491,-60, 583.8,-60, 583.8,18.9, 607.4,41.6, 607.4,127.7, 615,127.7, 615,330, 473.5,330, 473.5,50, 491,20.4], "hg": 1},
	# the big tower above the frame: setback crown tiers, spire and needle (never seen from scene 1)
	"BT_cr1": {"d": 420, "o": 9, "t": 42, "px": [505,-59.5, 505,-128, 569,-128, 569,-59.5], "ramp": "BT_f_dark"},
	"BT_cr2": {"d": 420, "o": 17, "t": 26, "px": [519,-127.5, 519,-186, 555,-186, 555,-127.5], "ramp": "BT_f_dark"},
	"BT_cr3": {"d": 420, "o": 24, "t": 12, "px": [530,-185.5, 531.5,-215, 533.5,-236, 540.5,-236, 542.5,-215, 544,-185.5], "ramp": "BT_f_dark"},
	# pilasters on the big tower's side walls (the front's rhythm continued; hidden from scene 1)
	"BT_sl0": {"d": 420, "o": 9.0, "t": 6, "px": [473.69,60, 475.39,60, 475.39,330, 473.69,330], "ramp": "BT_f_left"},
	"BT_sr0": {"d": 420, "o": 9.0, "t": 6, "px": [612.52,136, 614.22,136, 614.22,330, 612.52,330], "ramp": "BT_f_r3"},
	"BT_su0": {"d": 420, "o": 9.0, "t": 6, "px": [605.08,50, 606.78,50, 606.78,128.5, 605.08,128.5], "ramp": "BT_f_r3"},
	"BT_sl1": {"d": 420, "o": 27.0, "t": 6, "px": [475.91,60, 477.61,60, 477.61,330, 475.91,330], "ramp": "BT_f_left"},
	"BT_sr1": {"d": 420, "o": 27.0, "t": 6, "px": [609.17,136, 610.87,136, 610.87,330, 609.17,330], "ramp": "BT_f_r3"},
	"BT_su1": {"d": 420, "o": 27.0, "t": 6, "px": [602.02,50, 603.72,50, 603.72,128.5, 602.02,128.5], "ramp": "BT_f_r3"},
	"BT_sl2": {"d": 420, "o": 45.0, "t": 6, "px": [477.97,60, 479.67,60, 479.67,330, 477.97,330], "ramp": "BT_f_left"},
	"BT_sr2": {"d": 420, "o": 45.0, "t": 6, "px": [606.07,136, 607.77,136, 607.77,330, 606.07,330], "ramp": "BT_f_r3"},
	"BT_su2": {"d": 420, "o": 45.0, "t": 6, "px": [599.21,50, 600.91,50, 600.91,128.5, 599.21,128.5], "ramp": "BT_f_r3"},
	"BT_needle": {"d": 420, "o": 29.4, "t": 1.2, "px": [535.6,-235, 535.6,-290, 537,-318, 538.4,-290, 538.4,-235], "color": "472d30"},
	# facets of the big tower's front (shallow pilasters 0.1..0.4 m proud of the wall), each
	# with its own measured haze ramp; they follow the slanted shoulders
	# (left shoulder (491,20.4)-(473.5,50), right shoulder (583.8,18.9)-(607.4,41.6))
	"BT_f_left": {"d": 419.6, "t": 0.4, "px": [473.5,50, 484.4,31.56, 484.4,330, 473.5,330], "hg": 1},
	"BT_f_l2": {"d": 419.6, "t": 0.4, "px": [491,-60, 496.5,-60, 496.5,231, 484.4,231, 484.4,31.56, 491,20.4], "hg": 1},
	"BT_f_upstrip": {"d": 419.6, "t": 0.4, "px": [501.6,-60, 507.6,-60, 507.6,40.6, 501.6,45]},
	"BT_f_upline": {"d": 419.5, "t": 0.1, "px": [503.2,-60, 505,-60, 505,42.4, 503.2,43.8], "sample": [503, 0, 504, 42], "step": 2},
	"BT_f_strip": {"d": 419.6, "t": 0.4, "px": [496.5,58, 507.8,58, 507.8,229.5, 496.5,236], "step": 6},
	"BT_f_dark": {"d": 419.6, "t": 0.4, "px": [507.8,-60, 526,-60, 526,231, 507.8,231], "hg": 1},
	"BT_f_topmid": {"d": 419.6, "t": 0.4, "px": [526,-60, 545.7,-60, 545.7,56, 526,56], "hg": 1},
	"BT_f_mid": {"d": 419.6, "t": 0.4, "px": [526,56, 545,56, 545,330, 526,330], "hg": 1},
	"BT_f_low": {"d": 419.7, "t": 0.3, "px": [484.4,231, 526,231, 526,330, 484.4,330], "hg": 1},
	"BT_f_topr": {"d": 419.6, "t": 0.4, "px": [571,-60, 579.5,-60, 579.5,56, 571,56]},
	"BT_f_tr": {"d": 419.6, "t": 0.4, "px": [579.5,-60, 583.8,-60, 583.8,100, 579.5,100]},
	"BT_f_win": {"d": 419.6, "t": 0.4, "px": [545,180, 583.8,180, 583.8,330, 545,330], "hg": 1},
	"BT_f_r1": {"d": 419.6, "t": 0.4, "px": [583.8,18.9, 593.5,28.23, 593.5,330, 583.8,330]},
	"BT_f_r2": {"d": 419.6, "t": 0.4, "px": [593.5,28.23, 600.25,34.72, 600.25,330, 593.5,330]},
	"BT_f_r3": {"d": 419.6, "t": 0.4, "px": [600.25,34.72, 607.4,41.6, 607.4,330, 600.25,330], "hg": 1},
	# top lit strips (546..570 / 0..55): blue-grey above, warm light at their feet
	"BT_lit1": {"d": 419.2, "t": 0.3, "px": [545.7,-60, 551.8,-60, 551.8,51.5, 545.7,51.5], "sample": [546, 0, 551, 52], "step": 2, "pct": 60},
	"BT_lit2": {"d": 419.2, "t": 0.3, "px": [553.9,-60, 561.5,-60, 561.5,53.5, 553.9,53.5], "sample": [554, 0, 561, 54], "step": 2, "pct": 60},
	"BT_lit3": {"d": 419.2, "t": 0.3, "px": [563.5,-60, 571,-60, 571,55.5, 563.5,55.5], "sample": [564, 0, 570, 56], "step": 2, "pct": 60},
	# dark separators between the top strips (warm-dark toward their feet)
	"BT_gapT1": {"d": 419.3, "t": 0.2, "px": [551.8,-60, 553.9,-60, 553.9,54, 551.8,54], "sample": [552, 0, 553, 54], "step": 2},
	"BT_gapT2": {"d": 419.3, "t": 0.2, "px": [561.5,-60, 563.5,-60, 563.5,56, 561.5,56], "sample": [562, 0, 563, 56], "step": 2},
	# lower lit strips (546..583 / 56..179), brightening downward
	"BT_lit4": {"d": 419.2, "t": 0.3, "px": [546.2,56, 550.9,56, 550.9,175.5, 546.2,175.5], "sample": [546, 56, 550, 176], "step": 2, "pct": 60},
	"BT_lit5": {"d": 419.2, "t": 0.3, "px": [554.9,56, 563,56, 563,177.5, 554.9,177.5], "sample": [555, 56, 562, 178], "step": 2, "pct": 60},
	"BT_lit6": {"d": 419.2, "t": 0.3, "px": [567.5,56, 575,56, 575,178.5, 567.5,178.5], "sample": [568, 56, 574, 179], "step": 2, "pct": 60},
	"BT_lit7": {"d": 419.2, "t": 0.3, "px": [579.6,100, 583.4,100, 583.4,179.5, 579.6,179.5], "sample": [580, 100, 583, 180], "step": 2, "pct": 60},
	# separators between the lower strips
	"BT_gapL1": {"d": 419.3, "t": 0.2, "px": [550.9,56, 554.9,56, 554.9,178, 550.9,178], "sample": [551, 60, 554, 178], "step": 2},
	"BT_gapL2": {"d": 419.3, "t": 0.2, "px": [563,56, 567.5,56, 567.5,179, 563,179], "sample": [563, 60, 567, 179], "step": 2},
	"BT_gapL3": {"d": 419.3, "t": 0.2, "px": [575,100, 579.6,100, 579.6,180, 575,180], "sample": [575, 100, 579, 180], "step": 2},
	# small warm windows on the big tower: dark frames, panes cool at the top, warm below
	# column at u 521..527.6 / v 150..172.4
	"BT_frame1": {"d": 419.3, "t": 0.2, "px": [520.6,149.8, 527.6,149.8, 527.6,172.6, 520.6,172.6], "color": "262628"},
	"BT_win1": {"d": 419.2, "t": 0.1, "px": [522.5,150.4, 526.5,150.4, 526.5,159.4, 522.5,159.4], "grad": [[150.4, "4e5254"], [152.6, "655e58"], [157.4, "695f57"], [159.4, "4c4846"]]},
	"BT_mull1": {"d": 419.2, "t": 0.1, "px": [522.5,159.4, 526.5,159.4, 526.5,161.6, 522.5,161.6], "color": "3a3739"},
	"BT_win2": {"d": 419.2, "t": 0.1, "px": [522.5,161.6, 526.5,161.6, 526.5,171.8, 522.5,171.8], "grad": [[161.6, "4a4545"], [163.5, "675c5b"], [166.5, "88736a"], [169.5, "84726c"], [171.8, "4c4548"]]},
	# pair at u 555..561.4 / v 203.2..227.4
	"BT_frame2": {"d": 419.3, "t": 0.2, "px": [555,203.2, 561.4,203.2, 561.4,227.4, 555,227.4], "color": "29282a"},
	"BT_win3a": {"d": 419.2, "t": 0.1, "px": [555.6,203.8, 557.8,203.8, 557.8,213.6, 555.6,213.6], "grad": [[203.8, "525659"], [206, "656360"], [209, "6f6760"], [213.6, "4a474a"]]},
	"BT_win3b": {"d": 419.2, "t": 0.1, "px": [558.6,203.8, 560.8,203.8, 560.8,213.6, 558.6,213.6], "grad": [[203.8, "4f5352"], [206, "676059"], [209, "72675c"], [213.6, "504c4c"]]},
	"BT_win4": {"d": 419.2, "t": 0.1, "px": [555.8,216.6, 560.8,216.6, 560.8,226.6, 555.8,226.6], "grad": [[216.6, "4f4d4e"], [219, "625a53"], [223, "7a6f67"], [226.6, "4e4c4c"]]},
	# column at u 568.4..573.8 / v 205.2..241 with a pale sill below
	"BT_frame3": {"d": 419.3, "t": 0.2, "px": [568.4,205.2, 573.8,205.2, 573.8,241, 568.4,241], "color": "2b2c2e"},
	"BT_win5": {"d": 419.2, "t": 0.1, "px": [569.4,205.8, 572.8,205.8, 572.8,214.6, 569.4,214.6], "grad": [[205.8, "5a5a56"], [207.5, "6a6a65"], [211, "77726b"], [214.6, "494846"]]},
	"BT_win6": {"d": 419.2, "t": 0.1, "px": [569.4,217.8, 572.8,217.8, 572.8,228.4, 569.4,228.4], "grad": [[217.8, "3a3a38"], [220, "6c6763"], [224, "76695f"], [228.4, "55504b"]]},
	"BT_win7": {"d": 419.2, "t": 0.1, "px": [569.4,230.4, 572.8,230.4, 572.8,240.4, 569.4,240.4], "grad": [[230.4, "3e3a35"], [232, "847a70"], [236, "958272"], [240.4, "6a655c"]]},
	"BT_sill": {"d": 419.2, "t": 0.1, "px": [568.6,240.4, 573.6,240.4, 573.6,242.4, 568.6,242.4], "color": "565d5e"},

	# ---- tower C details: crown lit strips (427.6..436.4 / 108..129), window grid on the body
	# (431.5..437.5 / 160.5..184.5), light facet column on the body's left (416.5..421.5)
	"C_facet": {"d": 629.6, "t": 0.4, "px": [417.2,122, 421.5,122, 421.5,330, 417.2,330]},
	"C_lit1": {"d": 639.6, "t": 0.3, "px": [427.8,84, 430,84, 430,128.6, 427.8,128.6], "sample": [428, 84, 430, 128], "step": 2, "pct": 80},
	"C_lit2": {"d": 639.6, "t": 0.3, "px": [431.2,84, 433,84, 433,128.6, 431.2,128.6], "sample": [431, 84, 433, 128], "step": 2, "pct": 80},
	"C_lit3": {"d": 639.6, "t": 0.3, "px": [434.2,84, 436,84, 436,129.4, 434.2,129.4], "sample": [434, 84, 436, 129], "step": 2, "pct": 80},
	"C_frame": {"d": 629.5, "t": 0.1, "px": [431.2,159.6, 438.4,159.6, 438.4,185.6, 431.2,185.6], "color": "323a44"},
	"C_win1": {"d": 629.4, "t": 0.1, "px": [431.8,160.6, 433.8,160.6, 433.8,165.8, 431.8,165.8], "grad": [[160.6, "3e4851"], [162.5, "4c565c"], [165.8, "3c454c"]]},
	"C_win2": {"d": 629.4, "t": 0.1, "px": [435.8,160.6, 437.8,160.6, 437.8,165.8, 435.8,165.8], "grad": [[160.6, "454b56"], [162.5, "575b67"], [165.8, "474b57"]]},
	"C_win3": {"d": 629.4, "t": 0.1, "px": [431.8,170.6, 433.8,170.6, 433.8,175.6, 431.8,175.6], "grad": [[170.6, "3a454c"], [172.5, "4a575b"], [175.6, "343e46"]]},
	"C_win4": {"d": 629.4, "t": 0.1, "px": [435.8,170.6, 437.8,170.6, 437.8,175.6, 435.8,175.6], "grad": [[170.6, "4c535f"], [172.5, "5d636f"], [175.6, "3e4652"]]},
	"C_win5": {"d": 629.4, "t": 0.1, "px": [431.8,177.6, 433.8,177.6, 433.8,184.6, 431.8,184.6], "grad": [[177.6, "454e53"], [180.5, "5b6160"], [184.6, "3e464e"]]},
	"C_win6": {"d": 629.4, "t": 0.1, "px": [435.8,177.6, 437.8,177.6, 437.8,184.6, 435.8,184.6], "grad": [[177.6, "465055"], [180.5, "5f6869"], [184.6, "4a535c"]]},

	# ---- tower B details: crown ribs, three lit strips low on the body (335..348.5 / 179..209.5),
	# windows (342..343.5 / 235..254), small window (339..341 / 133..135)
	"B_rib1": {"d": 899.6, "t": 0.3, "px": [335.6,100, 336.6,100, 336.6,113.5, 335.6,113.5], "sample": [336, 104, 337, 113], "step": 2, "pct": 80},
	"B_rib2": {"d": 899.6, "t": 0.3, "px": [341.6,100, 342.6,100, 342.6,114.5, 341.6,114.5], "sample": [342, 104, 343, 114], "step": 2, "pct": 80},
	# projecting central bay of tower B (lighter, u 333.6..350.4 / v 138..211) carrying three
	# lit strips that brighten toward their feet at v 209.8
	"B_column": {"d": 899.8, "t": 0.2, "px": [333.6,138, 350.4,138, 350.4,211, 333.6,211], "hg": 1},
	# lighter right part of the body below the bay (u 337.5..359.2 / v 211+)
	"B_low_r": {"d": 899.8, "t": 0.2, "px": [337.5,211, 358.3,211, 358.3,330, 337.5,330], "hg": 1},
	"B_lit1": {"d": 899.6, "t": 0.2, "px": [336.4,170, 340,170, 340,209.8, 336.4,209.8], "sample": [337, 170, 340, 209], "step": 2, "pct": 80},
	"B_lit2": {"d": 899.6, "t": 0.2, "px": [341,174, 345,174, 345,209.8, 341,209.8], "sample": [341, 174, 345, 209], "step": 2, "pct": 80},
	"B_lit3": {"d": 899.6, "t": 0.2, "px": [346,170, 349,170, 349,209.8, 346,209.8], "sample": [346, 170, 349, 209], "step": 2, "pct": 80},
	"B_gap1": {"d": 899.5, "t": 0.2, "px": [340,176, 341,176, 341,209.8, 340,209.8], "grad": [[176, "33404b"], [186, "343e47"], [198, "3f3f43"], [204, "3c3836"], [209.8, "3b4244"]]},
	"B_gap2": {"d": 899.5, "t": 0.2, "px": [345,176, 346,176, 346,209.8, 345,209.8], "grad": [[176, "3a4652"], [186, "3b434d"], [198, "454345"], [204, "4a423e"], [209.8, "3e4244"]]},
	"B_win1": {"d": 899.6, "t": 0.2, "px": [342.4,234.6, 344,234.6, 344,243.6, 342.4,243.6], "grad": [[234.6, "49555f"], [237, "616b75"], [239, "646f77"], [241, "616e76"], [243.6, "47545c"]]},
	"B_win2": {"d": 899.6, "t": 0.2, "px": [342.4,246.4, 344,246.4, 344,254.6, 342.4,254.6], "grad": [[246.4, "5c6971"], [249, "616e76"], [251, "626f77"], [254.6, "42515c"]]},
	"B_win3": {"d": 899.6, "t": 0.3, "px": [338.8,132.6, 341.4,132.6, 341.4,135.6, 338.8,135.6], "sample": [339, 133, 341, 135], "step": 2},

	# ---- tower A details: crown ribs and dim windows on the shaft (299..313.5 / 84..98.5)
	"A_rib1": {"d": 559.6, "t": 0.3, "px": [302,52.6, 303.6,52.6, 303.6,63.6, 302,63.6], "sample": [302, 53, 303, 63], "step": 2, "pct": 80},
	"A_rib2": {"d": 559.6, "t": 0.3, "px": [305,59.6, 306.6,59.6, 306.6,63.6, 305,63.6], "sample": [305, 60, 306, 63], "step": 2, "pct": 80},
	"A_rib3": {"d": 559.6, "t": 0.3, "px": [303,38.6, 304.6,38.6, 304.6,44.6, 303,44.6], "sample": [303, 39, 304, 44], "step": 2, "pct": 80},
	"A_pinM": {"d": 560, "o": 2.3, "t": 0.8, "px": [309.8,46.2, 309.8,40.6, 311,40.6, 311,46.2], "color": "625a60"},
	"A_win1": {"d": 559.6, "t": 0.3, "px": [298.8,83.6, 301.6,83.6, 301.6,87.6, 298.8,87.6], "sample": [299, 84, 301, 87], "step": 2, "pct": 80},
	"A_win2": {"d": 559.6, "t": 0.3, "px": [298.8,93.6, 300.6,93.6, 300.6,98.6, 298.8,98.6], "sample": [299, 94, 300, 98], "step": 2, "pct": 80},
	"A_win3": {"d": 559.6, "t": 0.3, "px": [307.6,83.6, 308.8,83.6, 308.8,89.6, 307.6,89.6], "sample": [308, 84, 309, 89], "step": 2, "pct": 80},
	"A_win4": {"d": 559.6, "t": 0.3, "px": [311.8,83.6, 313.6,83.6, 313.6,89.6, 311.8,89.6], "sample": [312, 84, 313, 89], "step": 2, "pct": 80},

	# ---- lower-left lit windows (321..323.5 / 246..267.5) on DB2
	"L_win1": {"d": 519.6, "t": 0.2, "px": [321.4,246.2, 323.4,246.2, 323.4,254.6, 321.4,254.6], "grad": [[246.2, "4a575d"], [248, "646b73"], [250.5, "6a6e77"], [253, "656d76"], [254.6, "4e5a64"]]},
	"L_win2": {"d": 519.6, "t": 0.2, "px": [321.4,257.6, 323.4,257.6, 323.4,267.6, 321.4,267.6], "grad": [[257.6, "4f5d69"], [260, "69747b"], [262, "626b6e"], [264, "6c7577"], [266, "6a767b"], [267.6, "4f5c66"]]},

	# ---- narrow towers between the big tower and the right building: a lighter top block
	# (u 615..628.5 / v 131.5..186.5) over a dark shaft (u 615..623.6); the far spire's body shows
	# as the pale strip u 623.6..628 below it (concept)
	"R_far": {"d": 700, "t": 16, "px": [615,131.5, 628.5,131.5, 628.5,330, 615,330], "hg": 1},
	"R_dark": {"d": 375, "t": 10, "px": [615,186.5, 624.1,186.5, 624.1,330, 615,330]},
}


# --- BEGIN SCENE 1 RAMPS (regions/far_city.gd, measured on reference/concept.jpg) ---
## Measured color ramps per piece: v = row stops, c = colors (or l/r = left/right
## ramps across the piece's u range).
const RAMPS := {
	"F1_spire": {"v":[40,48,56,64,72,80,88,96,104],"c":["38383d","36373f","373741","383942","373a42","383a42","3a3b43","3a3c43","3a3c43"]},
	"F1_body": {"v":[96,104,112,120,128,136,144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"c":["393b45","393d47","383e48","393f48","3a3f49","3b404a","3b414b","3b424c","3a444d","3a454e","3a464f","3a4750","3b4852","3c4954","3b4954","3c4a55","3c4c56","3c4d57","3a4c57","384a55","354753","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652"]},
	"FL_haze": {"v":[104,112,120,128,136,144],"c":["3e3d48","3c404a","40454f","414751","3f4751","3f4751"]},
	"A_crown": {"v":[16,24,32,40,48],"c":["38313d","32323d","2e333c","2f323c","31333d"]},
	"A_tier": {"v":[40,48,56,64,72],"c":["2a343f","2a343f","2b3440","2c3641","2c3641"]},
	"A_shaft": {"v":[64,72,80,88,96,104,112,120,128,136,144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"l":["293542","283743","293945","2b3a47","2b3a47","2b3b47","2c3c49","2c3c49","2d3d49","2e3e4b","2f3f4c","30424e","324450","334551","334551","334652","334652","334652","334652","334652","334652","334652","334652","334652","334652","334652","334652","334652","334652","334652","334652","334652","334652","334652","334652"],"r":["293742","273642","283642","2a3843","2c3b47","2b3b48","2b3b48","2d3d4a","2e3f4b","2f404c","31434f","324450","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652"],"u":[287.0,321.9]},
	"A_rib": {"v":[64,72,80,88,96,104,112,120,128,136,144,152,160,168],"c":["283845","2a3946","2b3b48","2d3d49","2e3d49","2e3e4b","2f404d","30404d","31414e","334350","344551","354753","354753","354753"]},
	"LF1": {"v":[128,136,144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"c":["314048","314048","31404a","32414c","33434e","33444e","33444e","33444e","33444e","33444e","33444e","33444e","33444e","33444e","33444e","33444e","33444e","33444e","33444e","33444e","33444e","33444e","33444e","33444e","33444e","33444e","33444e"]},
	"DB_bridge": {"v":[160,168,176,184,192],"c":["263844","263844","263945","283a46","283a46"]},
	"LB2": {"v":[184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"c":["334652","334652","334654","354855","364957","374b58","384e5b","3a505d","3b515e","3b515e","3b515e","3b515e","3b515e","3b515e","3b515e","3b515e","3b515e","3b515e","3b515e","3b515e"]},
	"DB2": {"v":[144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"c":["2e3f4b","2b3c48","283a46","283a46","283b47","283b47","293c49","293c4a","293c4a","2b3e4c","2c414e","2d4350","2f4552","324753","334855","334956","344b59","354c5a","364d5a","374f5b","374f5b","374f5b","374f5b","374f5b","374f5b"]},
	"LS_body": {"v":[224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"c":["223542","233644","253846","253846","243745","243745","253845","253945","263944","273944","273944","283944","283944","283944","283944"]},
	"B_body": {"v":[112,120,128,136,144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"l":["353c4a","353e4b","363f4c","37404e","36414f","33414e","32404e","2f3e4b","2b3c48","283a46","283a47","283a48","293c4a","2a3e4c","2b404d","2c424f","2d4351","2f4553","314554","314655","324857","324958","344b59","354d59","354d59","354d59","354d59","354d59","354d59"],"r":["3b3946","393b47","393e49","393f4b","37404d","37414f","374250","364251","364451","364551","364653","384753","394651","394651","394651","394651","394651","394651","394651","394651","394651","394651","394651","394651","394651","394651","394651","394651","394651"],"u":[326.3,358.3]},
	"SB_bridge": {"v":[176,184,192,200],"c":["41434f","3e4551","3e4652","3e4652"]},
	"G_crown": {"v":[208,216,224,232],"c":["3f4751","3f4752","3f4855","3f4856"]},
	"G_tower1": {"v":[224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"c":["3d4a59","3c4959","3d4a59","3c4a59","3c4b5a","3c4d5b","3c4e5c","3b4e5c","3a4e5c","394e5c","394e5c","384e5c","384e5c","384e5c","384e5c"]},
	"G_tower2": {"v":[216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"c":["5d5961","555761","505762","4e5764","4f5865","515a67","525b68","525a68","515a67","4d5966","4a5866","495866","485867","485867","485867","485867"]},
	"G_tower3": {"v":[224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"c":["6f5d64","6e5d66","6b5e68","635d67","505763","43515f","3f4f5d","3e4e5d","3c4e5c","3c4e5c","3c4e5c","3c4e5c","3c4e5c","3c4e5c","3c4e5c"]},
	"G_haze5": {"v":[192,200,208,216,224,232],"c":["574d52","625459","6a5a61","695c65","655d65","645d65"]},
	"C_spire": {"v":[64,72,80],"c":["443238","35313b","2d303d"]},
	"C_core": {"v":[72,80,88,96,104,112,120,128,136],"c":["303543","313542","313440","2d353f","293641","283542","29353d","293438","293437"]},
	"C_wingL": {"v":[88,96,104,112,120,128,136,144,152],"c":["2c3844","2c3844","2c3844","2c3945","2d3a46","2f3b49","323c4a","313c48","313c48"]},
	"C_wingR": {"v":[96,104,112,120,128,136,144],"c":["313740","2f3741","2a3843","2a3a46","2e3e4a","2f3f4c","2f3f4c"]},
	"C_body": {"v":[128,136,144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"l":["293843","283844","283947","2a3c4a","2b3d4b","2b3d4b","2b3e4c","2c3f4d","2b414e","2c4250","2e4452","304553","314755","334856","344a57","364c59","384e5b","384e5b","384e5b","384e5b","384e5b","384e5b","384e5b","384e5b","384e5b","384e5b","384e5b"],"r":["273a47","293a47","2a3b49","2c3d4b","2c3d4b","2e3f4d","2f414f","2f414f","2f4250","304351","314452","324553","344755","354957","364b59","374d5a","394f5c","3a505d","3a505d","3a505d","3a505d","3a505d","3a505d","3a505d","3a505d","3a505d","3a505d"],"u":[416.4,453.6]},
	"C_wingLow": {"v":[136,144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"l":["3f383d","393c46","353f4b","34404c","32414e","30414e","2f414f","304250","324351","314351","304351","314452","334653","334654","344755","354856","374a58","384d5b","394f5c","3b515d","3c525e","3c525e","3c525e","3c525e","3c525e","3c525e"],"r":["2c3c48","2c3c48","2c3c49","2d3e4b","2d3f4c","2c3e4c","2d3f4d","2f414e","2f424e","2f4250","304351","334654","364957","394b58","394c57","384c58","394d5a","3d505c","41545e","41555e","41555f","41555f","40545f","40545f","40545f","40545f"],"u":[395.2,417.2]},
	"D_block": {"v":[128,136,144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"c":["3d3c48","363d4a","333e4c","33404d","34404e","34414f","34414f","34414f","34414f","34414f","34414f","34414f","34414f","34414f","34414f","34414f","34414f","34414f","34414f","34414f","34414f","34414f","34414f","34414f","34414f","34414f","34414f"]},
	"D_low": {"v":[152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"c":["464952","444954","424a55","404c57","404e5a","404e5b","404e5b","404e5b","404e5b","404e5b","404e5b","404e5b","404e5b","404e5b","404e5b","404e5b","404e5b","404e5b","404e5b","404e5b","404e5b","404e5b","404e5b","404e5b"]},
	"D_slant": {"v":[160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"l":["283742","283742","283742","263742","253743","263844","263844","263844","263844","263844","273945","283a46","283a46","283a46","283a46","283a46","283a46","283a46","283a46","283a46","283a46","283a46","283a46"],"r":["22313e","22313e","21313e","20313d","1f313d","1f313d","20323e","20323e","21333f","21333f","233541","233541","243542","243542","243542","243542","243542","243542","243542","243542","243542","243542","243542"],"u":[449,474]},
	"BT_body": {"v":[-64,-56,-48,-40,-32,-24,-16,-8,0,8,16,24,32,40,48,56,64,72,80,88,96,104,112,120,128,136,144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"l":["1d2d37","1d2d37","1d2d37","1d2d37","1d2d37","1d2d37","1d2d37","1d2d37","1d2c36","1e2c37","1f2d37","1e2c35","1d2a33","1d2b35","1d2d37","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38"],"r":["253641","253641","253641","253641","253641","253641","253641","253641","25353f","25343d","26343b","263339","263237","263135","253034","1f2f36","1c2d38","1b2d39","1b2d39","1b2d38","1b2c37","1d2d37","202f39","22303a","23323b","23333c","22333d","22333d","22333e","23333f","233440","243641","243642","263844","263844","263844","283a46","293b47","2a3d49","2b3f4a","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c"],"u":[473.5,615]},
	"BT_f_left": {"v":[24,32,40,48,56,64,72,80,88,96,104,112,120,128,136,144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"l":["29303b","29303b","29303b","29303b","29303b","28313d","28323e","2a313d","2a323d","27323b","25323b","25333d","25333e","25333e","24333f","233440","243441","233441","223440","20323e","20323e","243642","273945","283a46","283a46","293b47","293b47","2b3d49","2d3f4b","2d404b","2d404b","2d404b","2d404b","2d404b","2d404b","2d404b","2d404b","2d404b","2d404b","2d404b"],"r":["25313c","25313c","24313c","22323c","21323c","21323c","21323c","21323c","20323c","21323c","21323d","22323e","22333f","22333f","223440","223441","223541","223541","213440","20333f","223440","273945","2a3c48","2a3c48","293c47","293c48","293d48","2b3f4a","2c404b","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c"],"u":[473.5,484.4]},
	"BT_f_l2": {"v":[-64,-56,-48,-40,-32,-24,-16,-8,0,8,16,24,32,40,48,56,64,72,80,88,96,104,112,120,128,136,144,152,160,168,176,184,192,200,208,216,224,232],"l":["21323e","21323e","21323e","21323e","21323e","21323e","21323e","22313d","232f3a","262d37","282b34","282a32","232d36","202e39","1e2e39","1d2e38","1d2f39","1d2e38","1d2e38","1d2e38","1d2e38","1e2f3a","1e2f3b","1f2f3c","1f313d","1f313d","1f313d","20323e","21333f","21333f","21333f","223440","233541","223440","233541","233541","243642","243843"],"r":["1f303c","1f303c","1f303c","1f303c","1f303c","1f303c","1f303c","20313b","24323a","26333a","26313b","212d37","1c2c35","1b2b35","1b2c36","1c2d37","1d2e38","1c2d37","1c2d37","1c2d37","1c2d37","1c2d38","1e2e3a","1f2f3c","1f313d","1f313d","1f313d","20323e","21333f","223440","223440","223440","223440","233541","233541","233641","243743","243843"],"u":[484.4,496.5]},
	"BT_f_upstrip": {"v":[-64,-56,-48,-40,-32,-24,-16,-8,0,8,16,24,32,40,48],"c":["39464e","39464e","39464e","39464e","39464e","39464e","39464e","36434c","2f3d47","303e48","38454d","404c53","464f56","495157","495158"]},
	"BT_f_upline": {"v":[-60,-58,-56,-54,-52,-50,-48,-46,-44,-42,-40,-38,-36,-34,-32,-30,-28,-26,-24,-22,-20,-18,-16,-14,-12,-10,-8,-6,-4,-2,0,2,4,6,8,10,12,14,16,18,20,22,24,26,28,30,32,34,36,38,40,42,44],"c":["323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","323e44","2f3b43","2b3841","273540","273540","283641","2a3843","2a3843","2a3843","2b3944","2f3c42","323d43","323d43","333e44","39444a","39444a","39444a","39444a","404549","42474b","464b4f","484e54","484f56","484f56","484f56"]},
	"BT_f_strip": {"v":[54,60,66,72,78,84,90,96,102,108,114,120,126,132,138,144,150,156,162,168,174,180,186,192,198,204,210,216,222,228,234,240],"c":["1d2e38","1d2e38","1f303a","263741","293b45","293b47","293c48","2a3d48","2b3d49","2c3e4a","2d3f4b","2f414d","30424e","31434f","324450","324450","334551","344652","344652","354753","364853","374952","384a53","3b4d55","3e5057","415359","45555a","49575b","4d5a5c","4f5c5f","4f5e61","4f5e61"]},
	"BT_f_dark": {"v":[-64,-56,-48,-40,-32,-24,-16,-8,0,8,16,24,32,40,48,56,64,72,80,88,96,104,112,120,128,136,144,152,160,168,176,184,192,200,208,216,224,232],"l":["1d2f39","1d2f39","1d2f39","1d2f39","1d2f39","1d2f39","1d2f39","1d2e38","1b2d37","1b2c36","1a2b35","1a2a34","1a2b35","1b2c36","1d2e38","1e2f39","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e39","1d2f39","1e303a","1f313c","1f313d","20313e","21313f","20323e","21323e","223440","223441","233541","243642","243642","243742","243843"],"r":["1d2f39","1d2f39","1d2f39","1d2f39","1d2f39","1d2f39","1d2f39","1d2e38","1b2d37","1b2c36","1b2c36","1b2c36","1c2d37","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2e38","1d2f39","1e303a","1e303b","1f313d","20313d","20313e","20313e","21313f","223440","233541","233541","243642","243642","253743","243743","243843"],"u":[507.8,526]},
	"BT_f_topmid": {"v":[-64,-56,-48,-40,-32,-24,-16,-8,0,8,16,24,32,40,48,56],"l":["1e2f39","1e2f39","1e2f39","1e2f39","1e2f39","1e2f39","1e2f39","1e2f39","1d2e38","1d2e38","1e2f39","1e2f39","1e2f39","1f303a","20313b","21323c"],"r":["1e2f39","1e2f39","1e2f39","1e2f39","1e2f39","1e2f39","1e2f39","1e2f39","1d2e38","1d2e38","1e2f39","1e2f39","1e2f39","1f3039","20313b","20313b"],"u":[526,545.7]},
	"BT_f_mid": {"v":[56,64,72,80,88,96,104,112,120,128,136,144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"l":["21323c","20323e","20323e","20323d","21333e","223440","223440","223440","233541","233540","243641","253743","263844","283a46","273945","243642","233541","243642","243642","243642","253743","253843","253944","273b46","273b46","273b46","273b46","273b46","273b46","273b46","273b46","273b46","273b46","273b46","273b46","273b46"],"r":["20313c","20323d","20323e","22343e","223440","243642","243642","243642","243642","243641","253743","273945","273945","293a47","283946","243642","233541","233541","243642","243642","253743","253944","273b46","273b46","273b46","283c47","283c47","283c47","283c47","283c47","283c47","283c47","283c47","283c47","283c47","283c47"],"u":[526,545]},
	"BT_f_low": {"v":[224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"l":["253944","253944","253944","263a45","263a45","263a45","263a45","263a45","263a45","263a45","263a45","263a45","263a45","263a45","263a45"],"r":["2a3d48","2a3d48","2b3f4a","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c"],"u":[484.4,526]},
	"BT_f_topr": {"v":[-64,-56,-48,-40,-32,-24,-16,-8,0,8,16,24,32,40,48,56],"c":["1e2e39","1e2e39","1e2e39","1e2e39","1e2e39","1e2e39","1e2e39","1e2e39","1d2f38","1d2f39","1d2e3a","1e2d39","1e2d39","1f2e39","1f2e37","1e2d36"]},
	"BT_f_tr": {"v":[-64,-56,-48,-40,-32,-24,-16,-8,0,8,16,24,32,40,48,56,64,72,80,88,96,104],"c":["263642","263642","263642","263642","263642","263642","263642","25343f","233039","232e36","253138","273940","2b3d46","2d3f49","2c3d47","283943","22343f","22343f","233541","243642","263844","263844"]},
	"BT_f_win": {"v":[176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"l":["223543","223542","233541","233542","243642","253743","263845","273a46","273a47","283b49","283b49","283b49","283b49","283b49","283b49","283b49","283b49","283b49","283b49","283b49","283b49"],"r":["253641","233542","233541","233541","253743","253743","253743","273945","273a45","273a46","283b48","283b49","283b49","283b49","283b49","283b49","283b49","283b49","283b49","283b49","283b49"],"u":[545,583.8]},
	"BT_f_r1": {"v":[16,24,32,40,48,56,64,72,80,88,96,104,112,120,128,136,144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"c":["2c353d","2b353d","273740","263842","253741","263741","253742","253743","253743","253743","273844","283944","293b45","293b45","293b46","2b3d48","2b3d49","2b3d48","2a3c49","2b3c49","2b3b47","293a46","283946","283a46","293b47","2a3c48","2c3e4a","2c3e4a","2b3e49","2b3f4a","2c404b","2c404b","2c404b","2c404b","2c404b","2c404b","2c404b","2c404b","2c404b","2c404b","2c404b"]},
	"BT_f_r2": {"v":[24,32,40,48,56,64,72,80,88,96,104,112,120,128,136,144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"c":["2c323c","2a323c","23303b","212e3a","202d3a","1f2e3a","1f303a","1f313c","20323c","20313c","21323e","21333e","21333e","21333f","21333f","20323e","21333f","21333f","223440","233541","243642","243642","253743","253743","263844","263944","253944","253944","273b46","283c48","283c48","283c48","283c48","283c48","283c48","283c48","283c48","283c48","283c48","283c48"]},
	"BT_f_r3": {"v":[32,40,48,56,64,72,80,88,96,104,112,120,128,136,144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"l":["20313a","20313a","1f313a","1f303a","202e39","212f3a","222f3a","23313c","25333c","25333c","25353d","25353e","243540","243642","243642","243642","253743","253743","263844","283a46","2a3c48","2a3c48","2b3d49","2c3e4a","2c3f4b","2d404c","2c404b","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c"],"r":["242d36","242d36","242c36","242c37","242d37","242e38","232f38","232f38","233038","243139","26333b","27353d","25353f","243641","233541","233541","243642","263844","283a46","2a3c48","2b3d49","2b3d49","2b3d49","2c3e4a","2c3f4a","2c404b","2c404b","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c","2d414c"],"u":[600.2,607.4]},
	"BT_lit1": {"v":[-60,-58,-56,-54,-52,-50,-48,-46,-44,-42,-40,-38,-36,-34,-32,-30,-28,-26,-24,-22,-20,-18,-16,-14,-12,-10,-8,-6,-4,-2,0,2,4,6,8,10,12,14,16,18,20,22,24,26,28,30,32,34,36,38,40,42,44,46,48,50,52],"c":["535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","535657","434a4f","333e48","333f48","343f49","344049","37414a","3a434c","3b444b","3c454c","3e484b","414a4d","444d4f","474d51","4c5253","4f5454","515554","555755","5b5857","625a57","675e5c","6c605c","72625d","7a6964","7e6e66","7f6d66","7a7064","77716a","5a5a57"]},
	"BT_lit2": {"v":[-60,-58,-56,-54,-52,-50,-48,-46,-44,-42,-40,-38,-36,-34,-32,-30,-28,-26,-24,-22,-20,-18,-16,-14,-12,-10,-8,-6,-4,-2,0,2,4,6,8,10,12,14,16,18,20,22,24,26,28,30,32,34,36,38,40,42,44,46,48,50,52,54],"c":["595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","595957","454a4e","313b45","323c45","333e48","354047","374049","38434c","38454b","3c454c","41484a","42494d","454c4e","494d4d","4d5050","4f5555","535758","575a5a","605d54","675f53","6a625a","6f6459","79655b","79665f","7b6c60","866c61","847466","8a7b6e","877c71","5a5b55"]},
	"BT_lit3": {"v":[-60,-58,-56,-54,-52,-50,-48,-46,-44,-42,-40,-38,-36,-34,-32,-30,-28,-26,-24,-22,-20,-18,-16,-14,-12,-10,-8,-6,-4,-2,0,2,4,6,8,10,12,14,16,18,20,22,24,26,28,30,32,34,36,38,40,42,44,46,48,50,52,54,56],"c":["4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","4e5050","3e454a","2d3b44","2e3b43","2f3c45","303e47","334048","34414a","36434c","37454d","3a474f","3e4851","3f4952","414a52","444b51","474e54","4a5056","4d5256","515559","56575c","58575b","5a585a","5e5b57","635e58","6a645c","726b62","817165","8a7a6e","8b7d70","797065","4a4a46"]},
	"BT_gapT1": {"v":[-60,-58,-56,-54,-52,-50,-48,-46,-44,-42,-40,-38,-36,-34,-32,-30,-28,-26,-24,-22,-20,-18,-16,-14,-12,-10,-8,-6,-4,-2,0,2,4,6,8,10,12,14,16,18,20,22,24,26,28,30,32,34,36,38,40,42,44,46,48,50,52,54],"c":["20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","20292c","1f2a2f","1e2a31","1d2b34","1e2c35","202e36","1e2b33","1d2a32","1d2a30","1f2a30","1b262c","1c272c","1d282c","20292d","21292c","21292b","23282b","24292c","1f2a28","1e2925","1e2724","202622","272822","262721","27241d","272219","28190b","291e14","25241f","25241f"]},
	"BT_gapT2": {"v":[-60,-58,-56,-54,-52,-50,-48,-46,-44,-42,-40,-38,-36,-34,-32,-30,-28,-26,-24,-22,-20,-18,-16,-14,-12,-10,-8,-6,-4,-2,0,2,4,6,8,10,12,14,16,18,20,22,24,26,28,30,32,34,36,38,40,42,44,46,48,50,52,54,56],"c":["262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","262e33","242d33","212c32","1f2c32","212e34","222f35","212e34","222f35","233036","253238","222c35","232d36","262f36","273037","272e34","272e34","2a2f33","2a2f33","2a282d","2a2829","2a2829","2a2829","22211f","201f1d","221f1b","26221f","28231f","2e2522","332c26","353430","353430"]},
	"BT_lit4": {"v":[56,58,60,62,64,66,68,70,72,74,76,78,80,82,84,86,88,90,92,94,96,98,100,102,104,106,108,110,112,114,116,118,120,122,124,126,128,130,132,134,136,138,140,142,144,146,148,150,152,154,156,158,160,162,164,166,168,170,172,174,176],"c":["223742","223644","243744","283642","273844","273945","273945","273945","283a46","293b47","293b47","293b47","2a3c47","2b3c46","2b3c46","2c3d47","2d3e48","2e3f49","2e3f49","2f404a","30414b","32434d","33444e","33444e","354650","364751","374852","374852","384852","3c4952","3d4851","3e4851","3e4952","414b54","424d55","444e56","445058","445159","46535a","4a535c","4b555d","4c565d","4d565d","4e575d","50585d","52595f","555c5f","575d60","5c6063","5f6465","636567","666766","6a6864","6c6b63","706d65","736f66","777468","7c766d","7c756b","7e756b","4e504f"]},
	"BT_lit5": {"v":[56,58,60,62,64,66,68,70,72,74,76,78,80,82,84,86,88,90,92,94,96,98,100,102,104,106,108,110,112,114,116,118,120,122,124,126,128,130,132,134,136,138,140,142,144,146,148,150,152,154,156,158,160,162,164,166,168,170,172,174,176,178],"c":["273740","253743","253743","253544","243642","243642","243642","243642","253743","263844","273945","273945","293b46","2a3b45","2b3c46","2b3c46","2c3e48","2d3e48","2e3f49","2e3f49","2f4049","31424b","32434c","33444d","34454d","34454f","35464f","37464f","3a474f","3f484e","3f4a4f","3e4b51","414a4f","424c4e","454d4f","464f51","475053","4a5153","4c5252","4e5353","505554","525756","555855","575855","5a5955","5c5b59","605d58","615e59","656059","6a615a","6c645c","6f675f","73685e","7f685a","846c5d","89705e","8c735f","8c7361","937660","8d7d6e","73756d","333d3f"]},
	"BT_lit6": {"v":[56,58,60,62,64,66,68,70,72,74,76,78,80,82,84,86,88,90,92,94,96,98,100,102,104,106,108,110,112,114,116,118,120,122,124,126,128,130,132,134,136,138,140,142,144,146,148,150,152,154,156,158,160,162,164,166,168,170,172,174,176,178,180],"c":["26363e","243640","243742","263741","253742","263844","263844","263844","283a46","283a46","293b47","293b47","2a3c46","2a3c46","2b3d47","2b3d47","2c3e48","2d3f49","2d3f49","2e404a","2f404a","31424c","32434d","33444e","34454f","364751","374852","384953","3b4b53","3c4a53","3c4c51","3f4b52","3f4c52","3f4d54","414e53","444f53","455056","475159","485359","4b535a","4d565a","50585a","53595a","565b5b","575c5b","585c5d","5b5e5e","5d5f5e","5f615f","63625f","66645f","6a6761","6d6a63","736c5f","736e64","776f66","7e7061","847464","8a7766","8c7b6b","908375","86837b","86837b"]},
	"BT_lit7": {"v":[100,102,104,106,108,110,112,114,116,118,120,122,124,126,128,130,132,134,136,138,140,142,144,146,148,150,152,154,156,158,160,162,164,166,168,170,172,174,176,178,180],"c":["2a3b45","2b3c46","2d3e48","2e3f49","2e3f49","2e3f49","31424c","32434d","32434d","32434d","34454f","364751","374852","374751","3b4850","3f4b50","404c51","414d52","445055","455156","455156","455156","495056","4c535a","4f555c","51575d","545a61","575c63","575d64","585d63","5a6061","5a615f","5a6160","5b6260","5d6564","5e6665","606867","626a69","60696e","5d6975","525d69"]},
	"BT_gapL1": {"v":[56,58,60,62,64,66,68,70,72,74,76,78,80,82,84,86,88,90,92,94,96,98,100,102,104,106,108,110,112,114,116,118,120,122,124,126,128,130,132,134,136,138,140,142,144,146,148,150,152,154,156,158,160,162,164,166,168,170,172,174,176,178],"c":["1a2a39","1a2a39","1a2a39","1d2b38","1c2c39","1c2e3a","1c2e3a","1d2f3b","1a2c38","192b37","1a2c38","1a2c38","1a2b36","1a2b35","1a2b35","1b2c36","1b2c36","1b2c36","1c2d37","1c2d37","1b2c35","1b2c35","1b2c35","1c2d36","1c2d36","1c2d36","1d2e37","1d2e37","1e2e39","1f2e3b","1f2d3a","1f2d39","1e2a36","1f2b36","1f2b37","222c37","202d36","1f2d36","212f38","233138","222f37","212e35","212e34","202d33","202c34","222c34","242f35","273036","272f34","272e32","282d31","282d32","282d34","282d37","2a2c36","2a2c35","2b2b34","2a2b32","2a2a32","2b2b33","263139","223239"]},
	"BT_gapL2": {"v":[56,58,60,62,64,66,68,70,72,74,76,78,80,82,84,86,88,90,92,94,96,98,100,102,104,106,108,110,112,114,116,118,120,122,124,126,128,130,132,134,136,138,140,142,144,146,148,150,152,154,156,158,160,162,164,166,168,170,172,174,176,178,180],"c":["182a36","182a36","182a36","182936","182a36","192b37","192b37","192b37","1a2c38","1a2c38","1a2c38","1b2d39","1b2d38","1c2e38","1c2e38","1c2e38","1a2c36","1a2c36","1a2c36","1a2c36","1b2c36","1b2c36","1c2c36","1c2c36","1c2e38","1c2e38","1e2e38","1e2e38","1c2e39","1c2e3a","1c2e3a","1c2e38","1d2e38","1d2e37","1e2e36","1e2e37","1c2c38","1c2a3a","1c2c3a","1e2c38","202c39","242e3a","26303c","28323c","25323c","22323c","24323b","24323a","243038","243036","242f35","253036","232f36","233036","253035","282f35","282f33","282c2e","282a2c","28292c","282a30","283037","283037"]},
	"BT_gapL3": {"v":[100,102,104,106,108,110,112,114,116,118,120,122,124,126,128,130,132,134,136,138,140,142,144,146,148,150,152,154,156,158,160,162,164,166,168,170,172,174,176,178,180],"c":["1e2f39","1e303a","20323c","20323c","20323c","20323c","1f303a","1e303a","1e303a","1e303a","1f303a","20303a","20313b","20313b","20303c","20303c","22323e","23333e","22343f","22323f","22323f","22323f","22303e","23323e","24333e","263440","26343d","24343c","24343c","26343e","253338","253138","243038","243038","243033","223034","243236","263338","28383d","283641","26343e"]},
	"C_facet": {"v":[120,128,136,144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"c":["394956","3a4a56","3b4b57","3c4d5a","3e4f5c","3f515e","3d4f5d","3a4d5b","394c5a","374d5b","374d5b","364c5a","354b59","354b59","354b59","354b58","364c59","374d5a","374d5a","374d5a","374d5a","374d5a","374d5a","374d5a","374d5a","374d5a","374d5a","374d5a"]},
	"C_lit1": {"v":[84,86,88,90,92,94,96,98,100,102,104,106,108,110,112,114,116,118,120,122,124,126,128,130],"c":["2e3845","2f3945","2e3a45","2c3846","2c3948","2e3c4c","2e414d","2c424d","2c414c","2d3f4a","33434d","36454f","384450","394551","3e4a54","444e56","4c5358","525659","5c5c5d","646260","6f6a66","73706e","73706e","73706e"]},
	"C_lit2": {"v":[84,86,88,90,92,94,96,98,100,102,104,106,108,110,112,114,116,118,120,122,124,126,128,130],"c":["263642","273642","263742","283a46","2a3c4a","293b49","2c3e4c","2d404c","2c404b","2c404a","31434b","36444c","3d454d","41464e","444b50","495053","535659","5a5b5b","5f5d59","67605b","726960","7a7068","7a7068","7a7068"]},
	"C_lit3": {"v":[84,86,88,90,92,94,96,98,100,102,104,106,108,110,112,114,116,118,120,122,124,126,128,130],"c":["2b323c","2d333f","2c3440","2e353f","2f3641","2d3843","2f3c48","303d49","303c48","313c48","343e4a","38424e","3c4652","414b57","424c58","464f5a","4c535e","525760","5d5e64","676569","706d6e","777374","686a6f","686a6f"]},
	"B_rib1": {"v":[100,102,104,106,108,110,112,114],"c":["564e59","564e59","564e59","564e59","554e58","544e58","544e58","544e58"]},
	"B_rib2": {"v":[100,102,104,106,108,110,112,114,116],"c":["675a5e","675a5e","675a5e","675a5e","64595d","64595d","665a5e","665a5e","665a5e"]},
	"B_column": {"v":[136,144,152,160,168,176,184,192,200,208,216],"l":["36404b","35404c","36424e","374450","374450","33424e","2f404d","2d3f4d","2f414f","304250","304250"],"r":["353e48","343f4a","35414d","37434f","3a4652","3e4a56","3f4b57","3f4b57","3f4b57","3f4b57","3f4b57"],"u":[333.6,350.4]},
	"B_low_r": {"v":[208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"l":["364555","354755","344856","364856","394856","3a4957","394b59","3a4d5c","3a4f5d","3b505e","3d525f","3e5361","3e5361","3e5361","3e5361","3e5361","3e5361"],"r":["364453","354554","354756","354756","364857","384a58","394b5a","3a4c5b","3a4d5c","3a4e5c","3b505e","3b515f","3b515f","3b515f","3b515f","3b515f","3b515f"],"u":[337.5,358.3]},
	"B_lit1": {"v":[170,172,174,176,178,180,182,184,186,188,190,192,194,196,198,200,202,204,206,208,210],"c":["3a4652","3a4652","3a4652","3c4751","3e4852","414a53","434c55","464e57","494f58","4b5159","4e515a","4f535b","53555a","58585c","5b5a5c","636060","6b6664","726c68","75716d","676968","676968"]},
	"B_lit2": {"v":[174,176,178,180,182,184,186,188,190,192,194,196,198,200,202,204,206,208,210],"c":["404c58","404e58","425159","44525b","46545d","49555d","4b555e","4d5760","4f585f","575a60","5d5e64","656469","6a696c","6f6c6c","746f6e","797470","7d7875","7d7d7d","7d7d7d"]},
	"B_lit3": {"v":[170,172,174,176,178,180,182,184,186,188,190,192,194,196,198,200,202,204,206,208,210],"c":["3e4a56","3e4a56","3e4a56","3f4b57","404c58","444e5a","46505a","49515c","4b525d","4c535d","4b535d","525761","555a64","5a5c65","606169","6a696f","706f72","757274","797675","767a7c","767a7c"]},
	"B_win3": {"v":[132,134,136],"c":["474c59","474c59","474c59"]},
	"A_rib1": {"v":[52,54,56,58,60,62,64],"c":["3c424c","3c424c","3d404a","42454c","46484f","46484f","46484f"]},
	"A_rib2": {"v":[58,60,62,64],"c":["2a3a46","2a3a46","2a3a46","2a3a46"]},
	"A_rib3": {"v":[38,40,42,44,46],"c":["3c454f","3c454f","3e4852","3e4852","3e4852"]},
	"A_rib4": {"v":[40,42,44,46],"c":["625a60","625a60","625a60","625a60"]},
	"A_win1": {"v":[82,84,86,88],"c":["464e59","464e59","4a545f","4a545f"]},
	"A_win2": {"v":[92,94,96,98,100],"c":["3b4653","3b4653","3b4653","3b4653","3b4653"]},
	"A_win3": {"v":[82,84,86,88,90],"c":["414a52","414a52","414a52","414a52","414a52"]},
	"A_win4": {"v":[82,84,86,88,90],"c":["3d484f","3d484f","3d484f","3d484f","3d484f"]},
	"R_far": {"v":[128,136,144,152,160,168,176,184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"l":["564d50","49484f","424650","404652","3e4652","3c4652","3c4651","3a4651","3a4651","3c4954","3b4954","3c4a55","3c4c56","3c4d57","3a4c57","384a55","354753","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652"],"r":["3a414a","3a414c","3b414d","3d434e","3d4450","3c4550","3c4650","3b4751","3b4751","3c4954","3b4954","3c4a55","3c4c56","3c4d57","3a4c57","384a55","354753","344652","344652","344652","344652","344652","344652","344652","344652","344652","344652"],"u":[615,628.5]},
	"R_dark": {"v":[184,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336],"c":["293843","253742","243642","243642","243642","253743","263844","263945","283b46","283c47","283c47","283c47","283c47","283c47","283c47","283c47","283c47","283c47","283c47","283c47"]},
}
# --- END SCENE 1 RAMPS ---

