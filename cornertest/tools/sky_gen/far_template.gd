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


#@SHAPES@

#@RAMPS@
