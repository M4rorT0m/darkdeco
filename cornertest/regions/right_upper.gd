extends RefCounted
## RIGHT UPPER (corner test): the big building on the right as closed solids.
## Colors, proportions and motifs are the samples of regions/right_upper.gd (scene 1); the shapes
## are real volumes on one plan (cornertest/plan.gd). Units: x east, d = depth north (z = -d), y up.
##
##   BANK      the building proper: x 23.15 .. 96, d 14.3 .. 61, y -0.6 .. 130 (plus a foot down into
##             the fog behind the walkway's bank wall). Its walkway wall carries the fins as boxes
##             0.25 m deep (faces x 22.9), the broad panel and the plinth block above the shop, the
##             shop's door and window as real openings into a dark room the shop builder fills.
##             North of d 54.4 the wall stands at x 23.6 (tall window W4 in a shallow bay, corner
##             pilaster). North / east / south faces: the same pilaster rhythm in the shaded tones.
##   TOWER     rotated 19.16 deg (scene 1's planes RC / R / RB), standing on the bank and on the
##             north block. Its underside (y 18.4) is the ceiling of the junction recess; west
##             return x 14.055, north face d 116, east face x 36.05. On the facade: four pilasters
##             1.2 m proud, the window bay (two recessed channels with lit panes), the pale fin,
##             blade A, and the CANTILEVER band (y 15.95 .. 20.45, 2.7 m proud, free north end).
##   WING      the slate-pilaster block left of the cantilever (x 8.7 .. 14.4, d 88 .. 100,
##             y 18.4 .. 33 / 39, sloped roof): it hangs over the junction's ramp instead of
##             standing in it. Slots are 0.5 m recesses.
##   NORTH     the block under the tower north of the landing: recess wall d 93 (x 20.6 .. 36.04),
##             west wall along the ramp (12.6 deg west of north, slate pilasters), north face
##             d 115.5, down into the fog. W3 sits on the recess wall above the landing's back wall.
## The camera corridor (plan RAIL_CORRIDOR) stays free: nothing of this file is nearer than
## 4.6 m to the rail line (the cantilever's soffit above it).
## Frames: a "frame" is {o, t, n}: origin, direction along the wall, outward normal; a point is
## o + t * a - n * w (w = depth behind the frame's plane) + up * y.
## Faces the scene 1 camera can see are un-fogged for that camera, so they show the sampled
## colors from there; all other faces carry their color as it is.

const B = preload("res://scripts/builder.gd")

const PXS := 0.5
const X_FIN := 22.9          ## fin faces (plan X_WALK_WALL)
const X_BASE := 23.15        ## the wall behind the fins
const X_LOW := 23.6          ## the wall under the cantilever (d > D_STEP)
const D_STEP := 54.4
const D_S := 14.3            ## south end, 0.2 m inside the right-edge tower
const D_N := 61.0            ## north face (plan D_BANK_N)
const X_E := 96.0
const Y_FOOT := -0.6
const Y_TOP := 130.0
const Y_DEEP := -600.0
const Y_C := 18.4            ## recess ceiling = underside of the tower
const Y_B0 := 15.95          ## cantilever band
const Y_B1 := 20.45
const X_RET := 14.055        ## the tower's west return
const X_ST := 36.0           ## plan X_STREET_W
const D_NN := 116.0          ## the tower's north face
const D_REC := 93.0          ## recess wall
const K := Vector2(20.6, 93.0)           ## south-west corner of the north block (x, d)
const K2 := Vector2(15.555, 115.5)       ## its north-west corner: the wall runs along the ramp

const C_RECESS := "#111a21"
const C_DARK := "#10181e"
const C_UNDER := "#0e151b"
const C_SIDE := "#0f171c"

## lit pane colors of scene 1's upper windows (top, middle, bottom)
const PANES := [
	["#744f3a", "#9a6749", "#a67a5e"], ["#785940", "#925e3e", "#b3795f"], ["#775a46", "#87553c", "#c1906f"],
	["#715341", "#986240", "#bb8259"], ["#a16f4d", "#b9814e", "#b98b66"], ["#8a6243", "#ba814e", "#cb8c56"],
	["#7d5a40", "#9c6846", "#c28a56"], ["#8d613e", "#b37348", "#c58557"],
]

## the walkway wall's dark tone by depth (columns) and height (rows): scene 1's dark stripes
const WALL_Y := [0.0, 2.2, 4.6, 6.6, 9.0, 12.0, 17.0, 22.0]
const WALL_D := [33.0, 33.5, 34.6, 36.1, 37.8, 40.0, 47.0, 56.0]
const WALL_C := [
	["#121b20", "#121b20", "#121b20", "#121b20", "#121b20", "#121b20", "#121b20", "#121b20"],
	["#262d2e", "#262d2e", "#242b2c", "#1c2528", "#141d22", "#121b20", "#121b20", "#121b20"],
	["#262d2e", "#262d2e", "#252c2d", "#1f282a", "#172024", "#162024", "#151d24", "#121b21"],
	["#22292a", "#22292a", "#202729", "#1b2527", "#192324", "#182224", "#162023", "#131c21"],
	["#1d2224", "#1d2224", "#171f22", "#172023", "#172023", "#182125", "#162023", "#131b1f"],
	["#1d2426", "#1d2426", "#182125", "#162024", "#151f23", "#141f23", "#151f24", "#151f24"],
	["#151d21", "#151d21", "#131c21", "#131c21", "#121b20", "#121a20", "#11191f", "#11191e"],
	["#141d22", "#141d22", "#131b20", "#12191f", "#12191f", "#11181e", "#11181e", "#10181e"],
]

var b
var FT: Dictionary      ## tower facade, plane RC (the cantilever's front)
var FL: Dictionary      ## the north block's wall along the ramp
var FW: Dictionary      ## walkway wall: a = d, w = x
var a_corner: float     ## a of the tower's north-west corner on RB


func build(builder) -> void:
	b = builder
	b.fog = 1.0
	var n_t := Vector3(-1.0, 0.0, 0.3475).normalized()
	FT = {"o": Vector3(21.575, 0.0, -50.0), "t": Vector3(n_t.z, 0.0, -n_t.x), "n": n_t}
	var t_l := Vector3(K2.x - K.x, 0.0, -(K2.y - K.y)).normalized()
	FL = {"o": Vector3(K.x, 0.0, -K.y), "t": t_l, "n": Vector3(t_l.z, 0.0, -t_l.x)}
	FW = {"o": Vector3.ZERO, "t": Vector3(0, 0, -1), "n": Vector3(-1, 0, 0)}
	a_corner = (X_RET - FT["o"].x + FT["n"].x * 2.7) / FT["t"].x

	b.light = 0.35
	bank_body()
	walkway_wall()
	low_wall()
	blade_b()
	b.light = 0.0
	bank_facades()
	tower_body()
	tower_facade()
	cantilever()
	blade_a()
	wing()
	north_block()
	recess_window()
	tower_faces()
	b.light = 0.35
	b.view_origin = B.CAM


# =====================================================================================
# frames, scene 1 pixel measures
# =====================================================================================

func fpt(F: Dictionary, a: float, w: float, y: float) -> Vector3:
	return (F["o"] as Vector3) + (F["t"] as Vector3) * a - (F["n"] as Vector3) * w + Vector3(0.0, y, 0.0)


func fa(F: Dictionary, p: Vector3) -> float:
	return (p - (F["o"] as Vector3)).dot(F["t"])


## depth at which the scene 1 camera's column u meets the frame's plane w
func d_at(F: Dictionary, u: float, w: float) -> float:
	var r := Vector3((u + PXS - B.U0) / B.F, 0.0, -1.0)
	var n: Vector3 = F["n"]
	return ((F["o"] as Vector3).dot(n) - w) / r.dot(n)


## a of that point
func a_at(F: Dictionary, u: float, w: float) -> float:
	var r := Vector3((u + PXS - B.U0) / B.F, 0.0, -1.0)
	return (r * d_at(F, u, w) - (F["o"] as Vector3)).dot(F["t"])


## world height of scene 1's row v at depth d
static func yv(v: float, d: float) -> float:
	return B.CAM.y + (B.V0 - (v + PXS)) * d / B.F


## depth where column u meets the plane X = x
static func dx(u: float, x: float) -> float:
	return x * B.F / (u + PXS - B.U0)


## scene 1 color stops along the screen row [[v, color], ...] at depth d -> stops along world y
static func vy(stops: Array, d: float) -> Array:
	var out: Array = []
	for i in range(stops.size() - 1, -1, -1):
		out.append([yv(float(stops[i][0]), d), stops[i][1]])
	return out


# =====================================================================================
# color
# =====================================================================================

static func hexc(c) -> Color:
	return c if c is Color else Color(String(c))


static func stop_lerp(stops: Array, x: float) -> Color:
	if x <= float(stops[0][0]):
		return hexc(stops[0][1])
	for i in range(1, stops.size()):
		if x <= float(stops[i][0]):
			var t: float = (x - float(stops[i - 1][0])) / maxf(float(stops[i][0]) - float(stops[i - 1][0]), 1e-6)
			return hexc(stops[i - 1][1]).lerp(hexc(stops[i][1]), t)
	return hexc(stops[stops.size() - 1][1])


## Fog compensation for the scene 1 camera, capped: the vertex color never drops below 0.6 of the
## final color, so a dark wall does not turn black when the travelling camera comes close.
static func comp(target: Color, p: Vector3) -> Color:
	var u: Color = B.unfog(target, p).srgb_to_linear()
	var t: Color = target.srgb_to_linear()
	return Color(maxf(u.r, 0.6 * t.r), maxf(u.g, 0.6 * t.g), maxf(u.b, 0.6 * t.b)).linear_to_srgb()


## final color -> vertex color: compensated where the scene 1 camera looks at the face
func tone(target: Color, p: Vector3, n: Vector3) -> Color:
	if n.dot(B.CAM - p) > 0.0:
		return comp(target, p)
	return target


func val(v, p: Vector3) -> Color:
	if v is Callable:
		return (v as Callable).call(p)
	if v is Array:
		return stop_lerp(v, p.y)
	return hexc(v)


## Paint for a solid. spec: "lit" (faces along "dir", default -X: toward the canyon), "s" (faces
## along "sdir", default +Z: toward the viewer), "o" (the other walls), "top", "bot". A value is
## a color, stops along world y [[y, color], ...] or a Callable(p) -> Color.
func paint(spec: Dictionary) -> Dictionary:
	var lit: Vector3 = spec.get("dir", Vector3(-1, 0, 0))
	var sd: Vector3 = spec.get("sdir", Vector3(0, 0, 1))
	var cuts: Array = []
	for k in spec:
		if spec[k] is Array:
			for s in spec[k]:
				cuts.append(float(s[0]))
	var other = spec.get("o", spec.get("s", C_DARK))
	var deep: bool = spec.get("deep", false)     # recess family: every face compensated alike
	var fn := func(p: Vector3, n: Vector3) -> Color:
		var v = other
		if n.y > 0.5:
			v = spec.get("top", C_UNDER)
		elif n.y < -0.5:
			v = spec.get("bot", C_UNDER)
		elif n.dot(lit) > 0.7:
			v = spec.get("lit", other)
		elif n.dot(sd) > 0.5:
			v = spec.get("s", other)
		if deep:
			return comp(val(v, p), p)
		return tone(val(v, p), p, n)
	return {"fn": fn, "cuts": cuts}


func flat(c, deep: bool = false) -> Dictionary:
	return paint({"lit": c, "s": c, "o": c, "top": c, "bot": c, "deep": deep})


## color ramp along a frame: stops [[a, color], ...]
func aramp(F: Dictionary, stops: Array) -> Callable:
	return func(p: Vector3) -> Color: return stop_lerp(stops, fa(F, p))


## scene 1 color stops along the screen column [[u, color], ...] on the frame's plane w -> along a
func ua(F: Dictionary, stops: Array, w: float) -> Array:
	var out: Array = []
	for s in stops:
		out.append([a_at(F, float(s[0]), w), s[1]])
	return out


## the walkway wall's dark tone at depth d, height y
static func wall_dark(d: float, y: float) -> Color:
	var i := 0
	while i < WALL_D.size() - 2 and d > float(WALL_D[i + 1]):
		i += 1
	var j := 0
	while j < WALL_Y.size() - 2 and y > float(WALL_Y[j + 1]):
		j += 1
	var td: float = clampf((d - float(WALL_D[i])) / (float(WALL_D[i + 1]) - float(WALL_D[i])), 0.0, 1.0)
	var ty: float = clampf((y - float(WALL_Y[j])) / (float(WALL_Y[j + 1]) - float(WALL_Y[j])), 0.0, 1.0)
	var c0: Color = Color(String(WALL_C[i][j])).lerp(Color(String(WALL_C[i + 1][j])), td)
	var c1: Color = Color(String(WALL_C[i][j + 1])).lerp(Color(String(WALL_C[i + 1][j + 1])), td)
	return c0.lerp(c1, ty)


func wall_fn() -> Callable:
	return func(p: Vector3) -> Color: return wall_dark(-p.z, p.y)


# =====================================================================================
# solids
# =====================================================================================

static func bands(y0: float, y1: float, cuts: Array) -> Array:
	var ys: Array = [y0]
	for c in cuts:
		if float(c) > y0 + 0.02 and float(c) < y1 - 0.02:
			ys.append(float(c))
	var y: float = ceilf(y0 / 12.0) * 12.0
	while y < y1:
		var dense: bool = y > -30.0 and y < 66.0
		if y > y0 + 0.5 and y < y1 - 0.5 and (dense or absf(fmod(y, 60.0)) < 0.01):
			ys.append(y)
		y += 12.0
	ys.sort()
	var out: Array = [ys[0]]
	for v in ys:
		if float(v) - float(out[out.size() - 1]) > 0.02:
			out.append(v)
	out.append(y1)
	return out


static func at_y(p: Vector3, y: float) -> Vector3:
	return Vector3(p.x, y, p.z)


## Vertical extrusion of a plan polygon (world points, y ignored) from y0 to y1: walls cut into
## bands (the paint's stops) and segments, top and bottom caps. skip: edges left open because
## another piece of the same solid closes them.
func ext(pts: Array, y0: float, y1: float, sh: Dictionary, top: bool = true, bot: bool = true, seg: float = 8.0, skip: Array = []) -> void:
	var cnt: int = pts.size()
	var area := 0.0
	for i in cnt:
		var p: Vector3 = pts[i]
		var q: Vector3 = pts[(i + 1) % cnt]
		area += p.x * q.z - q.x * p.z
	var sgn: float = 1.0 if area > 0.0 else -1.0
	var ys: Array = bands(y0, y1, sh["cuts"])
	for i in cnt:
		if skip.has(i):
			continue
		var p: Vector3 = pts[i]
		var q: Vector3 = pts[(i + 1) % cnt]
		var e := Vector3(q.x - p.x, 0.0, q.z - p.z)
		var length: float = e.length()
		if length < 1e-5:
			continue
		var nn: Vector3 = Vector3(e.z, 0.0, -e.x).normalized() * sgn
		var ns: int = maxi(1, int(ceil(length / seg)))
		for k in ns:
			var pa: Vector3 = p.lerp(q, float(k) / ns)
			var pb: Vector3 = p.lerp(q, float(k + 1) / ns)
			for j in range(ys.size() - 1):
				b.quad(at_y(pa, ys[j]), at_y(pb, ys[j]), at_y(pb, ys[j + 1]), at_y(pa, ys[j + 1]), sh["fn"], nn)
	if top or bot:
		var ring_t := PackedVector3Array()
		var ring_b := PackedVector3Array()
		for p in pts:
			ring_t.append(at_y(p, y1))
			ring_b.append(at_y(p, y0))
		if top:
			b.poly(ring_t, sh["fn"], Vector3.UP)
		if bot:
			b.poly(ring_b, sh["fn"], Vector3.DOWN)


## box in a frame: a0 .. a1 along, w0 .. w1 behind the plane
func fbox(F: Dictionary, a0: float, a1: float, w0: float, w1: float, y0: float, y1: float, sh: Dictionary,
		top: bool = true, bot: bool = true, skip: Array = []) -> void:
	ext([fpt(F, a0, w0, 0.0), fpt(F, a1, w0, 0.0), fpt(F, a1, w1, 0.0), fpt(F, a0, w1, 0.0)], y0, y1, sh, top, bot, 8.0, skip)


## axis-aligned box
func xbox(x0: float, x1: float, d0: float, d1: float, y0: float, y1: float, sh: Dictionary, top: bool = true, bot: bool = true) -> void:
	ext([Vector3(x0, 0, -d0), Vector3(x1, 0, -d0), Vector3(x1, 0, -d1), Vector3(x0, 0, -d1)], y0, y1, sh, top, bot)


## Wall face on the frame's plane w with rectangular openings: holes [[a0, a1, y0, y1], ...]
func hface(F: Dictionary, w: float, a0: float, a1: float, y0: float, y1: float, holes: Array, sh: Dictionary,
		flip: bool = false, seg: float = 4.0) -> void:
	var az: Array = [a0, a1]
	var cuts: Array = (sh["cuts"] as Array).duplicate()
	for h in holes:
		az.append(clampf(float(h[0]), a0, a1))
		az.append(clampf(float(h[1]), a0, a1))
		cuts.append(float(h[2]))
		cuts.append(float(h[3]))
	var ns: int = maxi(1, int(ceil((a1 - a0) / seg)))
	for i in range(1, ns):
		az.append(lerpf(a0, a1, float(i) / ns))
	az.sort()
	var ys: Array = bands(y0, y1, cuts)
	var n: Vector3 = F["n"]
	if flip:
		n = -n
	for i in range(az.size() - 1):
		if float(az[i + 1]) - float(az[i]) < 1e-4:
			continue
		var am: float = (float(az[i]) + float(az[i + 1])) * 0.5
		for j in range(ys.size() - 1):
			var ym: float = (float(ys[j]) + float(ys[j + 1])) * 0.5
			var open := false
			for h in holes:
				if am > float(h[0]) and am < float(h[1]) and ym > float(h[2]) and ym < float(h[3]):
					open = true
			if open:
				continue
			b.quad(fpt(F, az[i], w, ys[j]), fpt(F, az[i + 1], w, ys[j]), fpt(F, az[i + 1], w, ys[j + 1]), fpt(F, az[i], w, ys[j + 1]), sh["fn"], n)


## the four reveals and the back of an opening a0 .. a1, y0 .. y1 between the planes w0 (front) and w1
func niche(F: Dictionary, w0: float, w1: float, a0: float, a1: float, y0: float, y1: float, col, back: bool = true, deep: bool = false) -> void:
	var c: Color = hexc(col)
	var fn := func(p: Vector3, n: Vector3) -> Color: return comp(c, p) if deep else tone(c, p, n)
	var t: Vector3 = F["t"]
	b.quad(fpt(F, a0, w0, y0), fpt(F, a0, w1, y0), fpt(F, a0, w1, y1), fpt(F, a0, w0, y1), fn, t)
	b.quad(fpt(F, a1, w0, y0), fpt(F, a1, w1, y0), fpt(F, a1, w1, y1), fpt(F, a1, w0, y1), fn, -t)
	b.quad(fpt(F, a0, w0, y0), fpt(F, a1, w0, y0), fpt(F, a1, w1, y0), fpt(F, a0, w1, y0), fn, Vector3.UP)
	b.quad(fpt(F, a0, w0, y1), fpt(F, a1, w0, y1), fpt(F, a1, w1, y1), fpt(F, a0, w1, y1), fn, Vector3.DOWN)
	if back:
		b.quad(fpt(F, a0, w1, y0), fpt(F, a1, w1, y0), fpt(F, a1, w1, y1), fpt(F, a0, w1, y1), fn, F["n"])


## Lit pane on the frame's plane w (scene 1's painted pane field: vertical color stops times a
## horizontal profile, drawn as window cells with per-cell gradients)
func pane(F: Dictionary, w: float, a0: float, a1: float, y0: float, y1: float, cols: Array, dim: float = 1.0, nu: int = 3) -> void:
	var n: Vector3 = F["n"]
	var right: Vector3 = Vector3.UP.cross(n)
	var al: float = a0
	var ar: float = a1
	if (F["t"] as Vector3).dot(right) < 0.0:
		al = a1
		ar = a0
	var hprof: Array = [[0.0, 0.8], [0.25, 0.97], [0.7, 1.05], [1.0, 0.95]]
	b.view_origin = fpt(F, (a0 + a1) * 0.5, w, (y0 + y1) * 0.5) + n * 500.0
	for i in nu:
		var f0: float = float(i) / nu
		var f1: float = float(i + 1) / nu
		var fm: float = (f0 + f1) * 0.5
		var h: float = 1.0
		for k in range(1, hprof.size()):
			if fm <= float(hprof[k][0]):
				var t: float = (fm - float(hprof[k - 1][0])) / (float(hprof[k][0]) - float(hprof[k - 1][0]))
				h = lerpf(float(hprof[k - 1][1]), float(hprof[k][1]), t)
				break
		h *= dim
		for j in 2:
			# j = 0: lower half
			var ct: Color = stop_lerp([[0.0, cols[0]], [0.5, cols[1]], [1.0, cols[2]]], 0.5 - j * 0.5 + 0.0).srgb_to_linear()
			var cb: Color = stop_lerp([[0.0, cols[0]], [0.5, cols[1]], [1.0, cols[2]]], 1.0 - j * 0.5).srgb_to_linear()
			ct = Color(ct.r * h, ct.g * h, ct.b * h)
			cb = Color(cb.r * h, cb.g * h, cb.b * h)
			var td: float = 1.0 - (ct.r + ct.g + ct.b) / maxf(cb.r + cb.g + cb.b, 1e-5)
			var ya: float = lerpf(y0, y1, j * 0.5)
			var yb: float = lerpf(y0, y1, j * 0.5 + 0.5)
			var xa: float = lerpf(al, ar, f0)
			var xb: float = lerpf(al, ar, f1)
			b.window(fpt(F, xa, w, ya), fpt(F, xb, w, ya), fpt(F, xb, w, yb), fpt(F, xa, w, yb), {
				"color": Color(cb.r, cb.g, cb.b).linear_to_srgb(), "cols": 1, "rows": 1, "intensity": 1.0,
				"bottom_boost": 0.0, "top_dim": td, "frame": 0.0, "fog": 0.0})
	b.view_origin = B.CAM


# =====================================================================================
# BANK: the building proper
# =====================================================================================

func bank_paint() -> Dictionary:
	var fn := func(p: Vector3, n: Vector3) -> Color:
		var c: Color = hexc(C_DARK)
		if n.x < -0.9:
			c = wall_dark(-p.z, p.y)
		elif absf(n.y) > 0.5:
			c = hexc(C_UNDER)
		elif n.z > 0.9:
			c = hexc("#0f161c")
		elif n.z < -0.9 and p.x < X_ST:
			return comp(hexc(C_RECESS), p)      # south wall of the junction recess
		return tone(c, p, n)
	return {"fn": fn, "cuts": WALL_Y.duplicate()}


## shop openings in the walkway wall [d0, d1, y0, y1] (scene 1: window u 1249.5 .. 1384.5 below
## y 3.4, door u 1195 .. 1217.5 below y 2.62)
func shop_holes() -> Array:
	return [[dx(1384.5, 23.03), dx(1249.5, 23.03), Y_FOOT + 0.1, 3.4], [dx(1217.5, X_FIN), dx(1195.0, X_FIN), Y_FOOT + 0.1, 2.62]]


func bank_body() -> void:
	var sh: Dictionary = bank_paint()
	var pts: Array = [Vector3(X_BASE, 0, -D_S), Vector3(X_E, 0, -D_S), Vector3(X_E, 0, -D_N), Vector3(X_LOW, 0, -D_N),
		Vector3(X_LOW, 0, -D_STEP), Vector3(X_BASE, 0, -D_STEP)]
	ext(pts, Y_FOOT, Y_TOP, sh, true, true, 8.0, [5])
	var holes: Array = shop_holes()
	hface(FW, X_BASE, D_S, D_STEP, Y_FOOT, Y_TOP, holes, sh, false, 1.5)
	# the room behind the openings (the shop builder's interior stands inside it): wall 0.1 m thick
	var rx := 29.0
	var rd0 := 25.5
	var rd1 := 36.5
	var ry := 4.6
	var rf: float = Y_FOOT + 0.1
	var xi: float = X_BASE + 0.1
	var dark: Dictionary = flat("#121b20")
	var fn: Callable = dark["fn"]
	for h in holes:
		niche(FW, X_BASE, xi, h[0], h[1], h[2], h[3], "#121b20", false)
	hface(FW, xi, rd0, rd1, rf, ry, holes, dark, true, 4.0)
	b.quad(Vector3(rx, rf, -rd0), Vector3(rx, rf, -rd1), Vector3(rx, ry, -rd1), Vector3(rx, ry, -rd0), fn, Vector3(-1, 0, 0))
	b.quad(Vector3(xi, rf, -rd0), Vector3(rx, rf, -rd0), Vector3(rx, ry, -rd0), Vector3(xi, ry, -rd0), fn, Vector3(0, 0, -1))
	b.quad(Vector3(xi, rf, -rd1), Vector3(rx, rf, -rd1), Vector3(rx, ry, -rd1), Vector3(xi, ry, -rd1), fn, Vector3(0, 0, 1))
	b.quad(Vector3(xi, rf, -rd0), Vector3(rx, rf, -rd0), Vector3(rx, rf, -rd1), Vector3(xi, rf, -rd1), fn, Vector3.UP)
	b.quad(Vector3(xi, ry, -rd0), Vector3(rx, ry, -rd0), Vector3(rx, ry, -rd1), Vector3(xi, ry, -rd1), fn, Vector3.DOWN)
	# foot: the block goes on down into the fog behind the walkway's bank wall
	ext([Vector3(27.0, 0, -D_S), Vector3(X_E, 0, -D_S), Vector3(X_E, 0, -D_N), Vector3(27.0, 0, -D_N)], -160.0, Y_FOOT + 0.1,
		paint({"lit": C_RECESS, "s": "#0f161c", "o": C_DARK}), false, true)


## the fins and panels of the walkway wall: boxes on the wall (faces x 22.9 / 23.03 / 23.02)
func walkway_wall() -> void:
	var wf: Callable = wall_fn()
	var xb: float = X_BASE + 0.05
	var holes: Array = shop_holes()
	# [left edge u, right edge u (scene 1, at mid height), color stops along v]
	var fins: Array = [
		[1059.9, 1093.6, [[0, "#344245"], [200, "#354346"], [380, "#364447"], [450, "#344245"], [520, "#364244"]]],
		[1114.0, 1131.3, [[0, "#494e4b"], [80, "#4a4f4b"], [150, "#434b48"], [200, "#3f4845"], [250, "#3d4644"], [300, "#3a4342"], [350, "#363f3e"], [400, "#333c3c"], [450, "#323a39"], [520, "#343a38"]]],
		[1141.2, 1159.1, [[0, "#4c524d"], [80, "#4c524c"], [150, "#484d4a"], [200, "#444b46"], [250, "#404946"], [300, "#3c4542"], [350, "#394240"], [400, "#353e3b"], [450, "#353b39"], [520, "#373b38"]]],
		[1169.0, 1187.0, [[0, "#4a4f49"], [100, "#49504a"], [150, "#464c49"], [200, "#424b48"], [250, "#404948"], [300, "#3e4745"], [380, "#3c4544"], [430, "#3c4240"], [520, "#3c4240"]]],
		[1196.5, 1214.3, [[0, "#484e4a"], [100, "#434c4a"], [150, "#424b48"], [250, "#414a48"], [350, "#404848"], [400, "#3f4545"], [430, "#3e433f"], [520, "#3e433f"]]],
	]
	for i in fins.size():
		var f: Array = fins[i]
		var d0: float = dx(f[1], X_FIN)
		var d1: float = dx(f[0], X_FIN)
		var y0: float = Y_FOOT
		if i == 4:
			y0 = 2.62      # the fin above the shop door
		xbox(X_FIN, xb, d0, d1, y0, Y_TOP, paint({"lit": vy(f[2], (d0 + d1) * 0.5), "s": wf, "o": C_SIDE}))
	# lower light fin under blade B (its top follows the blade) and the upper fin standing behind it
	var lf := paint({"lit": "#354346", "s": wf, "o": C_SIDE})
	var l0: float = dx(1021.7, X_FIN)
	var l1: float = dx(983.4, X_FIN)
	b.prism_x([Vector2(l0, Y_FOOT), Vector2(l1, Y_FOOT), Vector2(l1, 20.72), Vector2(l0, 20.15)], X_FIN, xb, lf["fn"])
	xbox(X_FIN, xb, dx(1034.7, X_FIN), dx(1003.6, X_FIN), 20.35, Y_TOP, paint({"lit": "#344245", "s": wf, "o": C_SIDE}))
	# broad panel above the shop
	var m0: float = dx(1349.0, 23.03)
	var m1: float = dx(1274.85, 23.03)
	xbox(23.03, xb, m0, m1, 3.4, Y_TOP, paint({"lit": vy([[0, "#212c30"], [340, "#212c30"], [375, "#232d31"], [410, "#242e32"]], (m0 + m1) * 0.5),
		"s": "#111a1f", "o": C_SIDE}))
	# plinth block south of the shop window, with its light coping
	var k1: float = dx(1355.8, 23.02)
	var blk := paint({"lit": vy([[250, "#222d31"], [300, "#232e32"], [380, "#212c30"], [410, "#222d32"]], 27.2), "s": "#111a1f", "o": C_SIDE, "top": "#141d22"})
	xbox(23.02, xb, D_S, float(holes[0][0]), Y_FOOT, 10.6, blk)
	xbox(23.02, xb, float(holes[0][0]) - 0.02, k1, 3.4, 10.6, blk)
	xbox(22.97, xb, D_S, k1, 10.57, 10.67, paint({"lit": "#3a464b", "s": "#1a2429", "o": "#1a2429", "top": "#1a2429", "bot": "#141d22"}))


## the wall under the cantilever (x 23.6): tall window W4 in a shallow bay, the corner pilaster
func low_wall() -> void:
	# bay: apron below the window, dark frame round it; the opening is a real recess
	var x_f := 23.52
	var a0: float = dx(960.6, X_LOW) - 0.06
	var a1: float = dx(942.5, X_LOW) + 0.08
	var h: Array = [dx(960.6, X_LOW), dx(942.5, X_LOW), 7.52, 13.45]
	var apron: Array = vy([[400, "#262c2f"], [440, "#292d2f"], [470, "#2c3031"], [500, "#2c3032"], [525, "#292e31"]], 56.0)
	var frame_c := hexc("#1b130d")
	var fn := func(p: Vector3, n: Vector3) -> Color:
		var c: Color = hexc("#11191f")
		if n.x < -0.9:
			c = frame_c if p.y > 7.5 else stop_lerp(apron, p.y)
		elif n.y > 0.5:
			c = hexc(C_UNDER)
		return tone(c, p, n)
	var cuts: Array = [7.5]
	for s in apron:
		cuts.append(float(s[0]))
	var sh := {"fn": fn, "cuts": cuts}
	fbox(FW, a0, a1, x_f, X_LOW + 0.05, Y_FOOT, 13.52, sh, true, true, [0])
	# front face: apron cells below 7.5 carry the ramp, the frame band above is flat
	hface(FW, x_f, a0, a1, Y_FOOT, 7.5, [], sh)
	hface(FW, x_f, a0, a1, 7.5, 13.52, [h], sh)
	niche(FW, x_f, X_LOW - 0.015, h[0], h[1], h[2], h[3], frame_c)
	var cols: Array = [
		[dx(949.5, X_LOW), dx(942.5, X_LOW), [["#654d3d", "#614432", "#6c4a3a"], ["#6f4b36", "#7e553c", "#af774c"], ["#9b6942", "#af7144", "#d19158"]]],
		[dx(960.6, X_LOW), dx(954.5, X_LOW), [["#6b4e3b", "#6c4d36", "#6b4837"], ["#794e38", "#8a5838", "#b77d4c"], ["#a36c3f", "#b27846", "#d79154"]]],
	]
	var rows: Array = [[12.1, 13.45], [9.85, 12.0], [7.52, 9.75]]
	for c in cols:
		for k in 3:
			pane(FW, X_LOW - 0.025, c[0], c[1], rows[k][0], rows[k][1], c[2][k])
	# corner pilaster, warm where the alcove lamp reaches it (scene 1's light strip u 913.5 .. 924.8)
	var ls: Array = vy([[355, "#1c2528"], [380, "#212a2d"], [393, "#2a2c2c"], [403, "#36332f"], [420, "#393532"], [432, "#33312e"], [442, "#2b2f2f"], [460, "#252d2f"], [480, "#262e31"], [520, "#242c2f"]], 60.6)
	xbox(23.45, X_LOW + 0.05, dx(924.8, X_LOW), D_N - 0.05, Y_FOOT, 10.56, paint({"lit": ls, "s": "#12191f", "o": C_SIDE}))


## Blade B: the light wedge over the fin tops, a plate 0.1 m proud of the fins
func blade_b() -> void:
	var px: Array = [Vector2(984.0, 130.8), Vector2(986, bladeb_top(986)), Vector2(1004, bladeb_top(1004)), Vector2(1022, bladeb_top(1022)),
		Vector2(1040, bladeb_top(1040)), Vector2(1058, bladeb_top(1058)), Vector2(1060.5, bladeb_top(1060.5)),
		Vector2(1060.5, 93.9), Vector2(1057, 96.0), Vector2(1048, 103.4), Vector2(1039, 109.9), Vector2(1030, 116.7), Vector2(1024, 121.4),
		Vector2(1021.6, 123.6), Vector2(1012, 125.8), Vector2(1003, 127.7), Vector2(995, 129.6), Vector2(988, 130.8)]
	var x_f := 22.8
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for q in px:
		var d: float = dx(q.x, x_f)
		var y: float = yv(q.y, d)
		front.append(Vector3(x_f, y, -d))
		back.append(Vector3(X_BASE + 0.1, y, -d))
	var stops: Array = [[dx(1058.0, x_f), "#3a4348"], [dx(1040.0, x_f), "#4a5358"], [dx(1003.0, x_f), "#4a5557"], [dx(990.0, x_f), "#414e51"]]
	var fn := func(p: Vector3, n: Vector3) -> Color:
		if n.x < -0.9:
			return tone(stop_lerp(stops, -p.z), p, n)
		return tone(wall_dark(-p.z, p.y), p, n)
	b.loft(front, back, fn)


static func bladeb_top(u: float) -> float:
	return 128.91 - 0.4935 * (u - 986.0)


static func cant_top(u: float) -> float:
	return 254.6 - 0.4163 * (u - 664.0)


# =====================================================================================
# facades the scene 1 camera never saw: the building's pilaster rhythm in its shaded tones
# =====================================================================================

## elements along a wall a0 .. a1: [a_start, a_end, kind] with kind 0 broad pilaster, 1 thin fin,
## 2 window bay (between two broad pilasters)
static func layout(a0: float, a1: float) -> Array:
	var out: Array = []
	var unit: Array = [[0.0, 3.2, 0], [3.2, 5.6, 2], [5.6, 8.8, 0], [10.0, 10.9, 1], [11.7, 12.6, 1]]
	var a: float = a0
	var a_end: float = a1 - 3.2
	while a < a_end:
		for e in unit:
			if a + float(e[1]) <= a_end - 0.6 or (int(e[2]) == 2 and a + float(e[1]) <= a_end + 0.01):
				out.append([a + float(e[0]), a + float(e[1]), int(e[2])])
		a += 13.6
	out.append([a_end, a1, 0])
	return out


## Pilasters (and lit panes in the window bays) on a wall whose plane is w = relief of frame F.
## o: relief, y_win (first window row), y_win_top, pil / thin / side colors, lit (pane rows per bay)
func facade(F: Dictionary, els: Array, y0: float, y1: float, o: Dictionary = {}) -> void:
	var relief: float = o.get("relief", 0.4)
	var c_pil = o.get("pil", "#1d282d")
	var c_thin = o.get("thin", "#222d31")
	var c_side = o.get("side", C_UNDER)
	var dir: Vector3 = F["n"]
	var sdir: Vector3 = F["t"]
	var deep: bool = o.get("deep", false)
	var p_pil := paint({"lit": c_pil, "s": c_side, "o": c_side, "dir": dir, "sdir": sdir, "deep": deep})
	var p_thin := paint({"lit": c_thin, "s": c_side, "o": c_side, "dir": dir, "sdir": sdir, "deep": deep})
	var bay := 0
	for e in els:
		var kind: int = e[2]
		if kind == 2:
			if o.has("y_win"):
				bay_windows(F, relief - 0.02, (float(e[0]) + float(e[1])) * 0.5, float(o["y_win"]), minf(float(o.get("y_win_top", 110.0)), y1 - 6.0), bay)
			bay += 1
			continue
		fbox(F, e[0], e[1], 0.0, relief + 0.05, y0, y1, p_pil if kind == 0 else p_thin)


## two columns of tall panes in a bay, a few of them lit (stacked pairs, as on the tower)
func bay_windows(F: Dictionary, w: float, a_mid: float, y0: float, y1: float, bay: int) -> void:
	var row := 0
	var y: float = y0
	while y + 1.95 < y1:
		for c in 2:
			var k: int = (row * 7 + bay * 5 + c * 3) % 11
			var on: bool = k == 0 or k == 5 or (k == 8 and c == 0)
			if on:
				var ac: float = a_mid + (-0.52 if c == 0 else 0.52)
				pane(F, w, ac - 0.31, ac + 0.31, y, y + 1.95, PANES[(row + bay * 3 + c * 4) % PANES.size()], 0.92)
		y += 2.2 if row % 2 == 0 else 3.1
		row += 1


func bank_facades() -> void:
	# north face: under the tower it is the south wall of the recess (above the junction's terrace);
	# east of x 36 the street builder's row stands against it, the pilasters show above that row
	var fn := {"o": Vector3(0, 0, -(D_N + 0.25)), "t": Vector3(1, 0, 0), "n": Vector3(0, 0, -1)}
	facade(fn, [[X_LOW, 25.2, 0], [28.6, 31.0, 0], [33.6, 35.9, 0]], 5.3, Y_C + 0.2, {"relief": 0.25, "pil": "#18242c", "side": "#0e151b", "deep": true})
	facade(fn, layout(36.3, X_E), 5.3, Y_TOP - 0.5, {"relief": 0.25, "y_win": 66.0})
	# east face
	var fe := {"o": Vector3(X_E + 0.4, 0, 0), "t": Vector3(0, 0, -1), "n": Vector3(1, 0, 0)}
	facade(fe, layout(D_S, D_N), 10.6, Y_TOP - 0.5, {"y_win": 24.0})
	fbox(fe, D_S, D_N, 0.0, 0.45, -160.0, 10.6, paint({"lit": "#141d22", "s": "#0f161c", "o": C_UNDER, "top": C_UNDER, "dir": Vector3(1, 0, 0)}), true, false)
	# south face: the right-edge tower covers it west of x 60
	var fs := {"o": Vector3(0, 0, -(D_S - 0.4)), "t": Vector3(1, 0, 0), "n": Vector3(0, 0, 1)}
	facade(fs, layout(60.4, X_E), Y_FOOT, Y_TOP - 0.5, {"y_win": 30.0, "pil": "#18232a", "thin": "#1b262c"})


# =====================================================================================
# TOWER
# =====================================================================================

func tower_body() -> void:
	var n_t: Vector3 = FT["n"]
	var back: Array = ua(FT, [[745, "#10171e"], [800, "#10171d"], [835, "#111b21"], [865, "#111c22"], [900, "#101a1f"], [990, "#10181e"]], 2.7)
	var fn := func(p: Vector3, n: Vector3) -> Color:
		var c: Color = hexc(C_DARK)
		if n.y < -0.5:
			return comp(hexc(C_RECESS), p)     # the recess ceiling
		elif n.y > 0.5:
			c = hexc(C_UNDER)
		elif n.dot(n_t) > 0.9:
			c = stop_lerp(back, fa(FT, p))     # the dark wall between the pilasters
		elif n.x < -0.9:
			c = stop_lerp([[34.2, "#111a21"], [38.3, "#162129"]], p.y)   # west return (scene 1's dark mass)
		return tone(c, p, n)
	var sh := {"fn": fn, "cuts": [34.2, 38.3]}
	var t0: Vector3 = fpt(FT, 0.5, 2.7, 0.0)
	var pts: Array = [t0, fpt(FT, a_corner, 2.7, 0.0), Vector3(X_RET, 0, -(D_NN - 0.4)), Vector3(X_ST + 0.05, 0, -(D_NN - 0.4)),
		Vector3(X_ST + 0.05, 0, -(D_N - 0.5)), Vector3(t0.x, 0, -(D_N - 0.5))]
	ext(pts, Y_C, Y_TOP + 6.0, sh, true, true, 3.0)


func tower_facade() -> void:
	var dir: Vector3 = FT["n"]
	var sdir: Vector3 = FT["t"]
	var y0: float = Y_B1 - 0.3
	var y1: float = Y_TOP + 6.0
	# light pilasters, 1.2 m proud of the wall (scene 1: fronts on plane R)
	var pils: Array = [
		[708.9, 741.3, [[0, "#334247"], [40, "#344348"], [100, "#36454a"], [130, "#37464b"], [180, "#37464b"], [230, "#36454a"]]],
		[804.6, 830.0, [[0, "#344348"], [100, "#354449"], [130, "#36454a"], [160, "#36454a"], [190, "#344248"]]],
		[837.9, 860.6, [[0, "#344348"], [110, "#354449"], [160, "#334247"]]],
		[868.0, 875.8, [[0, "#233237"], [60, "#243338"], [100, "#253439"]]],
	]
	for p in pils:
		var d_mid: float = d_at(FT, (float(p[0]) + float(p[1])) * 0.5, 1.5)
		fbox(FT, a_at(FT, p[0], 1.5), a_at(FT, p[1], 1.5), 1.5, 2.75, y0, y1,
			paint({"lit": vy(p[2], d_mid), "s": C_DARK, "o": C_SIDE, "dir": dir, "sdir": sdir}))
	# pale fin standing on the cantilever's south end, 2.7 m proud
	fbox(FT, a_at(FT, 936.8, 0.0), a_at(FT, 968.2, 0.0), 0.0, 2.75, Y_B1 - 0.2, y1,
		paint({"lit": "#324145", "s": C_DARK, "o": C_SIDE, "dir": dir, "sdir": sdir}))
	# window bay: a panel 0.7 m proud with two recessed channels; the lit panes sit in the channels
	var ap0: float = a_at(FT, 756.4, 2.0)
	var ap1: float = a_at(FT, 793.5, 2.0)
	var c1a: float = a_at(FT, 759.5, 2.0)
	var c1b: float = a_at(FT, 769.0, 2.0)
	var c2a: float = a_at(FT, 777.4, 2.0)
	var c2b: float = a_at(FT, 786.6, 2.0)
	fbox(FT, ap0, ap1, 2.12, 2.75, y0, y1, paint({"lit": "#131d24", "s": C_DARK, "o": C_SIDE, "dir": dir, "sdir": sdir}))
	var panel: Callable = aramp(FT, ua(FT, [[757, "#1a242d"], [775, "#1b272e"], [788, "#1e292f"], [793, "#1f2a30"]], 2.0))
	var strip := paint({"lit": panel, "s": "#0f1a20", "o": "#0f1a20", "dir": dir, "sdir": sdir})
	fbox(FT, ap0, c1a, 2.0, 2.16, y0, y1, strip)
	fbox(FT, c1b, c2a, 2.0, 2.16, y0, y1, strip)
	fbox(FT, c2b, ap1, 2.0, 2.16, y0, y1, strip)
	# pane rows (scene 1's lit rows, then the same stacked pairs on up the tower)
	var rows: Array = [[22.84, 24.72], [24.97, 26.88], [30.2, 32.22], [34.9, 36.9], [43.6, 45.5], [45.75, 47.7],
		[56.0, 57.9], [62.4, 64.3], [64.55, 66.5], [77.0, 78.9]]
	var lit_a: Array = [0, 1, 2, 3, 5, 6, 8]
	var lit_b: Array = [0, 1, 2, 3, 4, 5, 7, 9]
	var p1a: float = a_at(FT, 759.5, 1.95)
	var p1b: float = a_at(FT, 766.5, 1.95)
	var p2a: float = a_at(FT, 779.5, 1.95)
	var p2b: float = a_at(FT, 786.5, 1.95)
	for i in rows.size():
		if lit_a.has(i):
			pane(FT, 2.11, p1a, p1b, rows[i][0], rows[i][1], PANES[(3 - i + 8) % 4] if i < 4 else PANES[i % 4], 1.0 if i < 4 else 0.85)
		if lit_b.has(i):
			pane(FT, 2.11, p2a, p2b, rows[i][0], rows[i][1], PANES[4 + (3 - i + 8) % 4] if i < 4 else PANES[4 + i % 4], 1.0 if i < 4 else 0.85)


## The cantilever: a band 2.7 m proud of the tower wall, y 15.95 .. 20.45, from the bank wall
## north past the tower's corner (free end). Front face: scene 1's ramp along the facade.
func cantilever() -> void:
	var front: Callable = aramp(FT, ua(FT, [[660, "#2a383e"], [680, "#28373c"], [705, "#26353c"], [740, "#25343a"], [800, "#243138"], [900, "#233036"], [960, "#233036"]], 0.0))
	var sh := paint({"lit": front, "s": C_DARK, "o": C_RECESS, "bot": C_RECESS, "top": "#1a262d", "dir": FT["n"], "sdir": FT["t"], "deep": true})
	var a0: float = a_at(FT, 655.5, 0.0)
	ext([fpt(FT, a0, 0.0, 0.0), fpt(FT, 0.0, 0.0, 0.0), fpt(FT, 0.0, 2.75, 0.0), fpt(FT, a0, 2.75, 0.0)], Y_B0, Y_B1, sh, true, true, 2.5)


## Blade A: the light wedge standing on the cantilever (0.3 m behind its front), growing to
## 0.8 m and running on south as a spike into the bank wall
func blade_a() -> void:
	var top_px: Array = [Vector2(803, cant_top(803)), Vector2(808, 192.5), Vector2(822, 183.5), Vector2(834, 175.5),
		Vector2(861, 161.5), Vector2(878, 152.1), Vector2(890, 146.5), Vector2(902, 140.1), Vector2(914, 135.4),
		Vector2(926, 130.4), Vector2(934, 127.6), Vector2(969, 117.2), Vector2(984, 111.9), Vector2(1004, 104.2)]
	var bot_px: Array = [Vector2(1004, 106.1), Vector2(984, 117.5), Vector2(969, 126.4)]
	var w0 := 0.3
	var w1 := 1.55
	var y_end: float = yv(cant_top(961.6), d_at(FT, 961.6, w0))
	var ay: Array = []      # [a, y]
	for q in top_px:
		var d: float = d_at(FT, q.x, w0)
		var ref: float = yv(cant_top(minf(q.x, 961.6)), d_at(FT, minf(q.x, 961.6), w0))
		ay.append(Vector2(a_at(FT, q.x, w0), Y_B1 + yv(q.y, d) - ref))
	for q in bot_px:
		ay.append(Vector2(a_at(FT, q.x, w0), Y_B1 + yv(q.y, d_at(FT, q.x, w0)) - y_end))
	ay.append(Vector2(a_at(FT, 961.6, w0), Y_B1 - 0.25))
	ay.append(Vector2(a_at(FT, 803.0, w0) - 0.3, Y_B1 - 0.25))
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	for q in ay:
		front.append(fpt(FT, q.x, w0, q.y))
		back.append(fpt(FT, q.x, w1, q.y))
	var n_t: Vector3 = FT["n"]
	var stops: Array = ua(FT, [[840, "#3a484d"], [930, "#38454a"], [975, "#333f45"], [1000, "#363f45"]], w0)
	var fn := func(p: Vector3, n: Vector3) -> Color:
		if n.dot(n_t) > 0.9:
			return tone(stop_lerp(stops, fa(FT, p)), p, n)
		return tone(hexc(C_DARK), p, n)
	b.loft(front, back, fn)


# =====================================================================================
# WING: the slate-pilaster block left of the cantilever, overhanging the ramp
# =====================================================================================

func wing() -> void:
	var d0 := 88.0
	var vc: float = B.V0 - (Y_C - B.CAM.y) * B.F / d0 - PXS      # screen row of the wing's underside
	var slab_px: Array = [Vector2(628.5, vc), Vector2(628.5, 126), Vector2(640, 101.5), Vector2(646, 95.5), Vector2(693, 53.2),
		Vector2(693, vc), Vector2(673.2, vc), Vector2(673.2, 107.3), Vector2(665.9, 113.9), Vector2(665.9, vc),
		Vector2(661.0, vc), Vector2(661.0, 115.3), Vector2(656.9, 119.0), Vector2(656.9, vc),
		Vector2(651.9, vc), Vector2(651.9, 122.3), Vector2(646.5, 127.2), Vector2(646.5, vc)]
	var body_px: Array = [Vector2(632.0, vc), Vector2(632.0, 118.5), Vector2(640, 101.5), Vector2(646, 95.5), Vector2(699, 47.8), Vector2(699, vc)]
	var slate: Array = [[17.5, "#22323a"], [26.3, "#20303a"], [36.0, "#1f2e35"]]
	var west: Array = [[18.0, "#2a3a41"], [33.0, "#26363d"]]
	var fn := func(p: Vector3, n: Vector3) -> Color:
		var c: Color = hexc("#141f27")                # north, east
		if n.y < -0.5:
			return comp(hexc(C_RECESS), p)
		elif n.y > 0.3:
			c = hexc("#1b2930")                        # roof slopes
		elif n.z > 0.9:
			c = stop_lerp(slate, p.y)
		elif n.x < -0.9:
			c = stop_lerp(west, p.y)
		elif n.x > 0.9:
			c = hexc("#122028")                        # slot jambs
		return tone(c, p, n)
	var fn_body := func(p: Vector3, n: Vector3) -> Color:
		var c: Color = hexc("#141f27")
		if n.y < -0.5:
			return comp(hexc(C_RECESS), p)
		elif n.y > 0.3:
			c = hexc("#1b2930")
		elif n.z > 0.9 or n.x < -0.9:
			c = hexc("#122028")                        # the wall in the slots
		return tone(c, p, n)
	b.prism_z(xy(slab_px, d0), d0, d0 + 0.5, fn)
	b.prism_z(xy(body_px, d0), d0 + 0.45, 100.0, fn_body)
	# west face: the same pilasters and slots
	var x0: float = (628.5 + PXS - B.U0) * d0 / B.F
	var x1: float = (632.0 + PXS - B.U0) * d0 / B.F + 0.05
	var p_w := paint({"lit": west, "s": "#122028", "o": "#122028", "top": "#1b2930", "bot": C_RECESS})
	for e in [[88.4, 90.0], [90.5, 90.95], [91.3, 91.75], [92.4, 95.6], [96.25, 96.7], [97.05, 97.5], [98.0, 100.0]]:
		xbox(x0, x1, e[0], e[1], Y_C, 32.75, p_w)


static func xy(px: Array, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in px:
		out.append(Vector2((q.x + PXS - B.U0) * d / B.F, yv(q.y, d)))
	return out


# =====================================================================================
# NORTH BLOCK under the tower: recess wall, the wall along the ramp, W3
# =====================================================================================

func north_block() -> void:
	var n_l: Vector3 = FL["n"]
	var fn := func(p: Vector3, n: Vector3) -> Color:
		var c: Color = hexc(C_DARK)
		if n.dot(n_l) > 0.9:
			c = hexc("#121e26")            # the wall in the slots between the slate pilasters
		elif n.z > 0.9:
			c = hexc(C_RECESS)             # the recess wall behind the landing
		return comp(c, p)
	var pts: Array = [Vector3(K.x, 0, -K.y), Vector3(K2.x, 0, -K2.y), Vector3(X_ST + 0.04, 0, -K2.y), Vector3(X_ST + 0.04, 0, -K.y)]
	ext(pts, Y_DEEP, Y_C + 0.4, {"fn": fn, "cuts": []}, false, false)
	# slate pilasters along the ramp (scene 1's light column colors: darker under the ceiling)
	var col: Array = vy([[320, "#16222a"], [340, "#18242c"], [360, "#19262e"], [380, "#1b2a31"], [400, "#1f2e35"], [420, "#223036"], [440, "#263339"], [460, "#2d3638"], [500, "#2f3839"]], 91.2)
	col.insert(0, [-30.0, "#24333b"])
	var p_s := paint({"lit": col, "s": "#15212a", "o": "#121e26", "dir": n_l, "sdir": Vector3(0, 0, 1), "deep": true})
	var length: float = K.distance_to(K2)
	for e in [[0.0, 1.6], [2.1, 2.55], [2.95, 3.4], [4.05, 5.8], [7.0, 8.6], [9.1, 9.55], [9.95, 10.4], [11.05, 12.8],
			[14.0, 15.6], [16.1, 16.55], [16.95, 17.4], [18.05, 19.8], [21.0, length]]:
		fbox(FL, e[0], e[1], -0.22, 0.05, Y_DEEP, Y_C + 0.3, p_s, false, false)


## W3: the small dim window on the recess wall above the landing's back wall
func recess_window() -> void:
	var fr := {"o": Vector3(0, 0, -D_REC), "t": Vector3(1, 0, 0), "n": Vector3(0, 0, 1)}
	var frame_c := hexc("#1c1512")
	var x0: float = (825.5 + PXS - B.U0) * D_REC / B.F
	var x1: float = (838.5 + PXS - B.U0) * D_REC / B.F
	var h: Array = [x0 - 0.05, x1 + 0.05, 14.78, 17.62]
	var sh: Dictionary = flat(frame_c, true)
	fbox(fr, h[0] - 0.07, h[1] + 0.07, -0.1, 0.05, h[2] - 0.07, h[3] + 0.07, sh, true, true, [0])
	hface(fr, -0.1, h[0] - 0.07, h[1] + 0.07, h[2] - 0.07, h[3] + 0.07, [h], sh)
	niche(fr, -0.1, -0.02, h[0], h[1], h[2], h[3], frame_c, true, true)
	var xm0: float = (830.5 + PXS - B.U0) * D_REC / B.F
	var xm1: float = (833.5 + PXS - B.U0) * D_REC / B.F
	pane(fr, -0.03, x0, xm0, 16.25, 17.62, ["#6c594b", "#52453d", "#5c4940"], 1.0, 2)
	pane(fr, -0.03, x0, xm0, 14.78, 16.15, ["#5d4941", "#60473f", "#6a4f48"], 1.0, 2)
	pane(fr, -0.03, xm1, x1, 16.25, 17.62, ["#745845", "#6d5042", "#544836"], 1.0, 2)
	pane(fr, -0.03, xm1, x1, 14.78, 16.15, ["#62503f", "#684a39", "#675240"], 1.0, 2)


## the tower's and the north block's faces nobody has seen yet: east (street), north, west return
func tower_faces() -> void:
	var y1: float = Y_TOP + 5.5
	var dark := {"pil": "#1b262d", "thin": "#1e292f", "y_win": Y_C + 5.0}
	# east face, north of the street builder's row (d > 76): wall x 36.05, pilasters 0.25 m proud
	var fe := {"o": Vector3(X_ST + 0.3, 0, 0), "t": Vector3(0, 0, -1), "n": Vector3(1, 0, 0)}
	var els: Array = layout(76.2, D_NN - 0.4)
	facade(fe, els, Y_C, y1, {"pil": "#1b262d", "thin": "#1e292f", "y_win": Y_C + 5.0, "relief": 0.25})
	var low: Array = []
	for e in els:
		if int(e[2]) != 2 and float(e[1]) > K.y + 0.6:
			low.append([maxf(float(e[0]), K.y + 0.05), e[1], e[2]])
	facade(fe, low, -160.0, Y_C + 0.2, {"relief": 0.3, "pil": "#18232a", "thin": "#1b262c"})
	# north face
	var fnn := {"o": Vector3(0, 0, -D_NN), "t": Vector3(1, 0, 0), "n": Vector3(0, 0, -1)}
	els = layout(X_RET, X_ST + 0.05)
	facade(fnn, els, Y_C, y1, dark)
	low = []
	for e in els:
		if int(e[2]) != 2 and float(e[1]) > K2.x + 0.6:
			low.append([maxf(float(e[0]), K2.x + 0.05), e[1], e[2]])
	facade(fnn, low, -160.0, Y_C + 0.2, {"relief": 0.5, "pil": "#18232a", "thin": "#1b262c"})
	# west return north of the wing: two slim pilasters in the dark mass
	var fr := {"o": Vector3(X_RET - 0.3, 0, 0), "t": Vector3(0, 0, -1), "n": Vector3(-1, 0, 0)}
	facade(fr, [[102.0, 104.4, 0], [108.0, 110.4, 0], [113.2, D_NN - 0.4, 0]], Y_C, y1, {"relief": 0.3, "pil": [[34.2, "#18242c"], [38.3, "#1c2a32"]], "side": "#0f171c"})
