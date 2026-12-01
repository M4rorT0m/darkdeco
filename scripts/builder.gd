extends RefCounted
## DecoBuilder — the authoring API handed to every region script (regions/*.gd) and to actors.
##
## WORLD CONVENTIONS
##   Units are meters, +Y is up. The fixed camera sits at CAM and looks straight down -Z
##   (zero pitch / yaw / roll). Its lens is shifted so that the vanishing point of all
##   depth-parallel lines lands on concept pixel (U0, V0) and the focal length is F px
##   (in the 1672x941 concept frame).
##   DEPTH d = distance in front of the camera along -Z  (world z = CAM.z - d = -d).
##   Most API calls take depth d instead of world z. Main walkway + left bridge deck = Y 0.
##
## PIXEL SPACE ("px")
##   (u, v) pixel coordinates in reference/concept.jpg (1672 x 941, v grows downward).
##   P(u, v, d) is the world point that renders exactly at pixel (u, v) at depth d.
##
## SHADE SPECS — the `shade` argument of every surface primitive:
##   Color or "#rrggbb"           -> all faces that color (sRGB, as seen in the concept)
##   Dictionary:
##     all/front/back/left/right/top/bottom : color per facing direction
##        front = normal +Z (faces the camera), back = -Z,
##        right = normal +X (faces screen-right), left = -X, top = +Y, bottom = -Y.
##        Slanted faces blend the axis colors by squared normal components.
##     vmul  : [y0, y1, mul_at_y0, mul_at_y1]           vertical brightness ramp (world Y)
##     vgrad : [y0, y1, color_y0, color_y1, amount]     vertical tint ramp (world Y)
##     umul  : [u0, u1, mul_at_u0, mul_at_u1]           horizontal ramp in screen px
##     dmul  : [d0, d1, mul_at_d0, mul_at_d1]           ramp along depth
##     fog   : fog weight 0..1 (default b.fog)          0 = color is final, unaffected by fog
##     light : lamp receptivity (default b.light)       how much lights paint the surface
##   Callable(p: Vector3, n: Vector3) -> Color          full per-vertex control
##
## Everything is flat shaded: color comes from the shade spec (EMISSION) and real lights
## (omni/spot) add warm light on top, scaled by the lamp receptivity.

const GeoBuffer = preload("res://scripts/geo_buffer.gd")
const LP = preload("res://scripts/look_params.gd")

const W := 1672.0
const H := 941.0
const F := 1000.0
const U0 := 530.0
const V0 := 440.0
const CAM := Vector3(0.0, 5.2, 0.0)
## Godot treats clockwise triangles (seen from the side the normal points to) as front faces.
const FRONT_CW := true
## Fog parameters of the scene being built (the active scene's look FOG; set by look.gd
## before the world is built). The fog math helpers below use it.
static var fog_params: Dictionary = LP.FOG

const _FACINGS := [
	["right", Vector3(1, 0, 0)], ["left", Vector3(-1, 0, 0)],
	["top", Vector3(0, 1, 0)], ["bottom", Vector3(0, -1, 0)],
	["front", Vector3(0, 0, 1)], ["back", Vector3(0, 0, -1)],
]

var root: Node3D
var region: String = ""
var mats: Dictionary = {}
var registry: Dictionary = {}

var surf: GeoBuffer = GeoBuffer.new()     ## opaque painted surfaces (deco_surface)
var win: GeoBuffer = GeoBuffer.new()      ## lit windows (deco_window)
var glowbuf: GeoBuffer = GeoBuffer.new()  ## additive glows (deco_glow)
var over: GeoBuffer = GeoBuffer.new()     ## alpha overlays (deco_overlay)
var target: GeoBuffer                     ## surface primitives write here (defaults to surf)
var _extra: Array = []

## default fog weight for new surfaces
var fog: float = 1.0
## default lamp receptivity for new surfaces
var light: float = 0.35
## Point used to decide which side of a single-sided surface faces the viewer (auto normals).
## World-space builders keep CAM. Actors that build meshes in LOCAL space must set this to the
## camera position in their local frame (or simply a point far in front of the visible side,
## e.g. Vector3(0, 2, 1000)).
var view_origin: Vector3 = CAM


func _init(p_root: Node3D, p_region: String = "", p_mats: Dictionary = {}, p_registry: Dictionary = {}) -> void:
	root = p_root
	region = p_region
	mats = p_mats
	registry = p_registry
	target = surf


# =====================================================================================
# Camera math
# =====================================================================================

## World point that renders at concept pixel (u, v) at depth d.
static func P(u: float, v: float, d: float) -> Vector3:
	return CAM + Vector3((u - U0) * d / F, -(v - V0) * d / F, -d)


## World point from (x, y, depth).
static func Wd(x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, CAM.z - d)


## Concept pixel where world point p renders.
static func proj(p: Vector3) -> Vector2:
	var r: Vector3 = p - CAM
	var d: float = -r.z
	if d <= 1e-5:
		return Vector2(INF, INF)
	return Vector2(U0 + F * r.x / d, V0 - F * r.y / d)


## Depth (distance along -Z from the camera) of world point p.
static func depth(p: Vector3) -> float:
	return CAM.z - p.z


## Intersect the ray through pixel (u, v) with the horizontal plane Y = y.
static func on_y(u: float, v: float, y: float) -> Vector3:
	var k: float = -(v - V0) / F
	if absf(k) < 1e-9:
		return Vector3(INF, INF, INF)
	return P(u, v, (y - CAM.y) / k)


## Intersect the ray through pixel (u, v) with the vertical plane X = x.
static func on_x(u: float, v: float, x: float) -> Vector3:
	var k: float = (u - U0) / F
	if absf(k) < 1e-9:
		return Vector3(INF, INF, INF)
	return P(u, v, (x - CAM.x) / k)


## Depth at which a horizontal plane Y = y appears at screen row v.
static func depth_for_row(v: float, y: float) -> float:
	var k: float = -(v - V0) / F
	if absf(k) < 1e-9:
		return INF
	return (y - CAM.y) / k


## meters spanned by px_len pixels at depth d
static func m_at(px_len: float, d: float) -> float:
	return px_len * d / F


## pixels spanned by m meters at depth d
static func px_at(m: float, d: float) -> float:
	return m * F / d


## Unproject a list of pixel points (Vector2) to world points at depth d.
static func pts_px(pts, d: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for q in pts:
		out.append(P(q.x, q.y, d))
	return out


## Pixel polygon -> world XY polygon at depth d (for prism_z).
static func xy_px(pts, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		var p: Vector3 = P(q.x, q.y, d)
		out.append(Vector2(p.x, p.y))
	return out


static func C(c) -> Color:
	if c is Color:
		return c
	if c is String or c is StringName:
		return Color(String(c))
	if c is Array:
		return Color(float(c[0]), float(c[1]), float(c[2]), float(c[3]) if c.size() > 3 else 1.0)
	if c is Vector3:
		return Color(c.x, c.y, c.z)
	return Color.MAGENTA


# =====================================================================================
# Fog math (identical to shaders/fog.gdshaderinc)
# =====================================================================================

## Fog amount 0..1 at world point p for a surface with the given fog weight.
static func fog_amount(p: Vector3, weight: float = 1.0) -> float:
	var fp: Dictionary = fog_params
	var dist: float = (p - CAM).length()
	var d: float = maxf(dist - float(fp["start"]), 0.0)
	if float(fp.get("dquant", 0.0)) > 0.0:
		var q := float(fp["dquant"])
		var dh: float = maxf(Vector2(p.x - CAM.x, p.z - CAM.z).length() - float(fp["start"]), 0.0)
		if dh > 1.0:
			d *= exp((floor(log(dh) / q) + 0.5) * q) / dh
	var od: float = float(fp["density"]) * d
	var k: float = 1.0 / maxf(float(fp["hfalloff"]), 0.001)
	var a0: float = clampf(-(CAM.y - float(fp["href"])) * k, -60.0, 60.0)
	var a1: float = clampf(-(p.y - float(fp["href"])) * k, -60.0, 60.0)
	var da: float = a1 - a0
	var integ: float = exp(a0) if absf(da) < 1e-3 else (exp(a1) - exp(a0)) / da
	od += float(fp["hdensity"]) * d * integ
	if fp.has("below"):
		od += _below_od(fp["below"], CAM.y, p.y, d)
	return minf((1.0 - exp(-od)) * weight, float(fp["max"]))


## The open world's haze below the viewer (fog.gdshaderinc deco_below_od); only scenes whose FOG
## has a "below" Vector4 use it.
static func _below_od(bl: Vector4, y0: float, y1: float, d: float) -> float:
	if bl.x <= 0.0:
		return 0.0
	var r := maxf(bl.z, 0.001)
	var u0 := -bl.y
	var u1 := y0 - bl.y - y1
	var du := u1 - u0
	var mean: float
	if absf(du) > 0.05:
		mean = (_ramp_int(u1, r) - _ramp_int(u0, r)) / du
	else:
		mean = clampf(0.5 * (u0 + u1) / r, 0.0, 1.0)
	return bl.x * maxf(mean, 0.0) * d


static func _ramp_int(u: float, r: float) -> float:
	if u <= 0.0:
		return 0.0
	if u <= r:
		return u * u / (2.0 * r)
	return u - 0.5 * r


## Fog color (LINEAR) at world point p.
static func fog_color_lin(p: Vector3) -> Color:
	var fp: Dictionary = fog_params
	var lo: Color = Color(String(fp["color_low"])).srgb_to_linear()
	var hi: Color = Color(String(fp["color_high"])).srgb_to_linear()
	return lo.lerp(hi, _t(float(fp["color_y0"]), float(fp["color_y1"]), p.y))


## What an sRGB surface color c will look like at point p after fog (sRGB result).
static func fogged(c, p: Vector3, weight: float = 1.0) -> Color:
	var a: float = fog_amount(p, weight)
	var lin: Color = C(c).srgb_to_linear().lerp(fog_color_lin(p), a)
	return Color(lin.r, lin.g, lin.b).linear_to_srgb()


## The sRGB base color to author so that, after fog at point p, the surface shows the
## sRGB color `target` (e.g. sampled from the concept). Clamped at black if the fog is
## already lighter than the target there (then lower the fog weight instead).
static func unfog(target, p: Vector3, weight: float = 1.0) -> Color:
	var a: float = fog_amount(p, weight)
	var t: Color = C(target).srgb_to_linear()
	if a >= 0.999:
		return C(target)
	var f: Color = fog_color_lin(p)
	var r := Color((t.r - a * f.r) / (1.0 - a), (t.g - a * f.g) / (1.0 - a), (t.b - a * f.b) / (1.0 - a))
	r = Color(maxf(r.r, 0.0), maxf(r.g, 0.0), maxf(r.b, 0.0))
	return r.linear_to_srgb()


static func newell(pts: PackedVector3Array) -> Vector3:
	var n := Vector3.ZERO
	var cnt: int = pts.size()
	for i in cnt:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % cnt]
		n.x += (a.y - b.y) * (a.z + b.z)
		n.y += (a.z - b.z) * (a.x + b.x)
		n.z += (a.x - b.x) * (a.y + b.y)
	return n.normalized()


static func centroid(pts: PackedVector3Array) -> Vector3:
	var c := Vector3.ZERO
	for p in pts:
		c += p
	return c / maxf(float(pts.size()), 1.0)


# =====================================================================================
# Shading helpers
# =====================================================================================

func _shade(shade, p: Vector3, n: Vector3) -> Color:
	var c: Color
	if shade is Callable:
		c = (shade as Callable).call(p, n)
	elif shade is Dictionary:
		var d: Dictionary = shade
		c = _dict_color(d, n)
		if d.has("vmul"):
			var g: Array = d["vmul"]
			var m: float = lerpf(float(g[2]), float(g[3]), _t(float(g[0]), float(g[1]), p.y))
			c = Color(c.r * m, c.g * m, c.b * m, c.a)
		if d.has("dmul"):
			var g4: Array = d["dmul"]
			var m4: float = lerpf(float(g4[2]), float(g4[3]), _t(float(g4[0]), float(g4[1]), depth(p)))
			c = Color(c.r * m4, c.g * m4, c.b * m4, c.a)
		if d.has("umul"):
			var g3: Array = d["umul"]
			var m3: float = lerpf(float(g3[2]), float(g3[3]), _t(float(g3[0]), float(g3[1]), proj(p).x))
			c = Color(c.r * m3, c.g * m3, c.b * m3, c.a)
		if d.has("vgrad"):
			var g2: Array = d["vgrad"]
			var gc: Color = C(g2[2]).lerp(C(g2[3]), _t(float(g2[0]), float(g2[1]), p.y))
			var amt: float = float(g2[4]) if g2.size() > 4 else 1.0
			c = c.lerp(gc, amt)
	else:
		c = C(shade)
	return c


static func _t(a: float, b: float, x: float) -> float:
	if absf(b - a) < 1e-9:
		return 0.0
	return clampf((x - a) / (b - a), 0.0, 1.0)


func _dict_color(d: Dictionary, n: Vector3) -> Color:
	var base: Color = C(d.get("all", Color.MAGENTA))
	var acc := Color(0, 0, 0, 0)
	var wsum := 0.0
	for f in _FACINGS:
		var w: float = maxf(n.dot(f[1]), 0.0)
		w *= w
		if w <= 0.0:
			continue
		var cc: Color = C(d[f[0]]) if d.has(f[0]) else base
		acc += cc * w
		wsum += w
	if wsum <= 0.0:
		return base
	return acc / wsum


func _fw(shade) -> float:
	if shade is Dictionary and shade.has("fog"):
		return float(shade["fog"])
	return fog


func _lw(shade) -> float:
	if shade is Dictionary and shade.has("light"):
		return float(shade["light"])
	return light


func _tri(buf: GeoBuffer, a: Vector3, b: Vector3, c: Vector3, n: Vector3, shade, fw: float, lw: float) -> void:
	if (((b - a).cross(c - a)).dot(n) > 0.0) == FRONT_CW:
		var t: Vector3 = b
		b = c
		c = t
	for p in [a, b, c]:
		var col: Color = _shade(shade, p, n)
		col.a = fw
		buf.add_vertex(p, n, col, Vector2.ZERO, Vector2(lw, 0.0))


# =====================================================================================
# Surface primitives (write into `target`, default the opaque painted buffer)
# =====================================================================================

## Single triangle. n = facing normal (zero = auto, oriented toward the camera).
func tri(a: Vector3, b: Vector3, c: Vector3, shade, n: Vector3 = Vector3.ZERO) -> void:
	if n == Vector3.ZERO:
		n = (b - a).cross(c - a).normalized()
		if n.dot(view_origin - (a + b + c) / 3.0) < 0.0:
			n = -n
	_tri(target, a, b, c, n, shade, _fw(shade), _lw(shade))


## Quad a-b-c-d (in order around the edge). n = facing normal (zero = auto, toward camera).
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, shade, n: Vector3 = Vector3.ZERO) -> void:
	var pts := PackedVector3Array([a, b, c, d])
	if n == Vector3.ZERO:
		n = newell(pts)
		if n.dot(view_origin - centroid(pts)) < 0.0:
			n = -n
	var fw := _fw(shade)
	var lw := _lw(shade)
	_tri(target, a, b, c, n, shade, fw, lw)
	_tri(target, a, c, d, n, shade, fw, lw)


## Planar simple polygon (concave ok). n = facing normal (zero = auto, toward camera).
func poly(pts: PackedVector3Array, shade, n: Vector3 = Vector3.ZERO) -> void:
	if pts.size() < 3:
		return
	var nn: Vector3 = newell(pts)
	if nn == Vector3.ZERO:
		return
	if n == Vector3.ZERO:
		n = nn
		if n.dot(view_origin - centroid(pts)) < 0.0:
			n = -n
	else:
		n = n.normalized()
	var tx: Vector3 = nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized()
	var ty: Vector3 = nn.cross(tx).normalized()
	var p2 := PackedVector2Array()
	for p in pts:
		p2.append(Vector2(p.dot(tx), p.dot(ty)))
	var idx: PackedInt32Array = Geometry2D.triangulate_polygon(p2)
	if idx.is_empty():
		push_warning("[%s] poly(): triangulation failed for %d points" % [region, pts.size()])
		return
	var fw := _fw(shade)
	var lw := _lw(shade)
	for i in range(0, idx.size(), 3):
		_tri(target, pts[idx[i]], pts[idx[i + 1]], pts[idx[i + 2]], n, shade, fw, lw)


## Frontal polygon (faces the camera) given in concept pixels at depth d.
func poly_px(pts, d: float, shade) -> void:
	poly(pts_px(pts, d), shade, Vector3(0, 0, 1))


## Frontal rectangle x0..x1, y0..y1 at depth d, facing the camera.
func rect_d(x0: float, x1: float, y0: float, y1: float, d: float, shade) -> void:
	quad(Wd(x0, y0, d), Wd(x1, y0, d), Wd(x1, y1, d), Wd(x0, y1, d), shade, Vector3(0, 0, 1))


## Generic extrusion between two caps with equal vertex counts (vertex i of capf joins
## vertex i of capb). Caps must be planar simple polygons. Side normals point outward.
func loft(capf: PackedVector3Array, capb: PackedVector3Array, shade, caps: bool = true) -> void:
	var cnt: int = capf.size()
	if cnt < 3 or capb.size() != cnt:
		push_error("[%s] loft(): caps need >= 3 and equal vertex counts" % region)
		return
	var nf: Vector3 = newell(capf)
	var cf: Vector3 = centroid(capf)
	var cb: Vector3 = centroid(capb)
	var sgn: float = 1.0 if nf.dot(cf - cb) >= 0.0 else -1.0
	if caps:
		poly(capf, shade, nf * sgn)
		var nb: Vector3 = newell(capb)
		if nb.dot(cb - cf) < 0.0:
			nb = -nb
		poly(capb, shade, nb)
	var fw := _fw(shade)
	var lw := _lw(shade)
	for i in cnt:
		var j: int = (i + 1) % cnt
		var a: Vector3 = capf[i]
		var b: Vector3 = capf[j]
		var c: Vector3 = capb[j]
		var d: Vector3 = capb[i]
		var n: Vector3 = ((d - a).cross(b - a)) * sgn
		if n.length_squared() < 1e-14:
			n = ((c - b).cross(b - a)) * sgn
		if n.length_squared() < 1e-14:
			continue
		n = n.normalized()
		_tri(target, a, b, c, n, shade, fw, lw)
		_tri(target, a, c, d, n, shade, fw, lw)


## Extrude a front profile (world x,y pairs) along depth from d0 to d1.
func prism_z(xy, d0: float, d1: float, shade, caps: bool = true) -> void:
	var f := PackedVector3Array()
	var bk := PackedVector3Array()
	for q in xy:
		f.append(Wd(q.x, q.y, d0))
		bk.append(Wd(q.x, q.y, d1))
	loft(f, bk, shade, caps)


## Extrude a plan polygon (Vector2(x, depth) pairs) vertically from y0 to y1.
func prism_y(xd, y0: float, y1: float, shade, caps: bool = true) -> void:
	var top := PackedVector3Array()
	var bot := PackedVector3Array()
	for q in xd:
		top.append(Wd(q.x, y1, q.y))
		bot.append(Wd(q.x, y0, q.y))
	loft(top, bot, shade, caps)


## Extrude a side profile (Vector2(depth, y) pairs) along X from x0 to x1.
func prism_x(dy, x0: float, x1: float, shade, caps: bool = true) -> void:
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for q in dy:
		a.append(Wd(x0, q.y, q.x))
		b.append(Wd(x1, q.y, q.x))
	loft(a, b, shade, caps)


## Axis-aligned box from world-ish bounds: x0..x1, y0..y1, depth d0..d1.
func box_d(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, shade) -> void:
	prism_z(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]), d0, d1, shade)


## Axis-aligned box between two world corners.
func box(a: Vector3, b: Vector3, shade) -> void:
	box_d(minf(a.x, b.x), maxf(a.x, b.x), minf(a.y, b.y), maxf(a.y, b.y), depth(Vector3(0, 0, maxf(a.z, b.z))), depth(Vector3(0, 0, minf(a.z, b.z))), shade)


## Box whose FRONT face renders exactly on the pixel rect (u0,v0)-(u1,v1) at depth d0,
## extending straight back to depth d1.
func box_px(u0: float, v0: float, u1: float, v1: float, d0: float, d1: float, shade) -> void:
	var a: Vector3 = P(u0, v1, d0)
	var b: Vector3 = P(u1, v0, d0)
	box_d(a.x, b.x, a.y, b.y, d0, d1, shade)


## Prism whose FRONT face renders exactly on the pixel polygon at depth d0, extruded to d1.
func prism_px(pts, d0: float, d1: float, shade, caps: bool = true) -> void:
	prism_z(xy_px(pts, d0), d0, d1, shade, caps)


## Forced-perspective loft: front polygon in px at depth d0, back polygon in px at depth d1.
func loft_px(front_px, d0: float, back_px, d1: float, shade, caps: bool = true) -> void:
	loft(pts_px(front_px, d0), pts_px(back_px, d1), shade, caps)


## Oriented bar (box) from a to b with cross-section w (horizontal) x h (vertical-ish).
func beam(a: Vector3, b: Vector3, w: float, h: float, shade) -> void:
	var dirv: Vector3 = b - a
	if dirv.length_squared() < 1e-12:
		return
	var dn: Vector3 = dirv.normalized()
	var side: Vector3 = dn.cross(Vector3.UP)
	if side.length_squared() < 1e-6:
		side = dn.cross(Vector3.BACK)
	side = side.normalized()
	var up: Vector3 = side.cross(dn).normalized()
	var hw: Vector3 = side * (w * 0.5)
	var hh: Vector3 = up * (h * 0.5)
	var capa := PackedVector3Array([a - hw - hh, a + hw - hh, a + hw + hh, a - hw + hh])
	var capb := PackedVector3Array([b - hw - hh, b + hw - hh, b + hw + hh, b - hw + hh])
	loft(capa, capb, shade)


## Vertical post (square cross-section) from base point up by height.
func post(base: Vector3, height: float, w: float, shade) -> void:
	box(base + Vector3(-w * 0.5, 0, -w * 0.5), base + Vector3(w * 0.5, height, w * 0.5), shade)


## Railing along a base polyline (world points at walking-surface level).
## opts: height (1.05), spacing (2.15), post_w (0.06), rail_w (0.07), rail_h (0.05),
##       mid (true: add a mid rail), mid_frac (0.5), bottom (false: add a kick rail at 0.08 m)
func railing(path: PackedVector3Array, shade, opts: Dictionary = {}) -> void:
	var height: float = opts.get("height", 1.05)
	var spacing: float = opts.get("spacing", 2.15)
	var pw: float = opts.get("post_w", 0.06)
	var rw: float = opts.get("rail_w", 0.07)
	var rh: float = opts.get("rail_h", 0.05)
	var mid: bool = opts.get("mid", true)
	var mid_frac: float = opts.get("mid_frac", 0.5)
	var bottom: bool = opts.get("bottom", false)
	for i in range(path.size() - 1):
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		beam(a + Vector3(0, height, 0), b + Vector3(0, height, 0), rw, rh, shade)
		if mid:
			beam(a + Vector3(0, height * mid_frac, 0), b + Vector3(0, height * mid_frac, 0), rw * 0.6, rh * 0.6, shade)
		if bottom:
			beam(a + Vector3(0, 0.08, 0), b + Vector3(0, 0.08, 0), rw * 0.6, rh * 0.6, shade)
		var seg_len: float = a.distance_to(b)
		var nseg: int = maxi(1, int(round(seg_len / spacing)))
		for k in range(nseg + (1 if i == path.size() - 2 else 0)):
			var p: Vector3 = a.lerp(b, float(k) / float(nseg))
			post(p, height, pw, shade)


## Straight stair flight. base = world point at the bottom-front-left corner of the first
## step, run_dir = horizontal unit-ish direction of travel, width_dir = horizontal direction
## across the flight (length = width), n steps of (rise x run).
## Draws solid steps (tread + riser) down to `base.y - skirt`.
func stairs(base: Vector3, run_dir: Vector3, width_vec: Vector3, n: int, rise: float, run: float, shade, skirt: float = 0.3) -> void:
	var rd: Vector3 = Vector3(run_dir.x, 0, run_dir.z).normalized()
	for i in n:
		var p0: Vector3 = base + rd * (run * i)
		var y_top: float = base.y + rise * (i + 1)
		var cap := PackedVector3Array([
			Vector3(p0.x, base.y - skirt, p0.z),
			Vector3(p0.x, y_top, p0.z),
			Vector3(p0.x, y_top, p0.z) + rd * run,
			Vector3(p0.x, base.y - skirt, p0.z) + rd * run,
		])
		var cap2 := PackedVector3Array()
		for q in cap:
			cap2.append(q + width_vec)
		loft(cap, cap2, shade)


## Pyramid from a planar base polygon to an apex.
func pyramid(base_pts: PackedVector3Array, apex: Vector3, shade) -> void:
	var cnt := base_pts.size()
	var c: Vector3 = centroid(base_pts)
	var fw := _fw(shade)
	var lw := _lw(shade)
	for i in cnt:
		var a: Vector3 = base_pts[i]
		var b: Vector3 = base_pts[(i + 1) % cnt]
		var n: Vector3 = (b - a).cross(apex - a).normalized()
		if n.dot((a + b + apex) / 3.0 - (c + apex) * 0.5) < 0.0:
			n = -n
		_tri(target, a, b, apex, n, shade, fw, lw)
	var nb: Vector3 = newell(base_pts)
	if nb.dot(c - apex) < 0.0:
		nb = -nb
	poly(base_pts, shade, nb)


## Square spire: centered at (x, depth d), base at y_base with half width hw, tip at y_tip.
func spire(x: float, d: float, y_base: float, hw: float, y_tip: float, shade) -> void:
	var base := PackedVector3Array([
		Wd(x - hw, y_base, d - hw), Wd(x + hw, y_base, d - hw),
		Wd(x + hw, y_base, d + hw), Wd(x - hw, y_base, d + hw),
	])
	pyramid(base, Wd(x, y_tip, d), shade)


# =====================================================================================
# Windows (emissive)
# =====================================================================================

## Lit window on an arbitrary planar quad (bl, br, tr, tl = bottom-left, bottom-right,
## top-right, top-left as seen from outside). style keys:
##   color "#e9a45c", cols 1, rows 1, bar 0.035 (mullion half-width, uv), intensity 1.0,
##   bottom_boost 0.15, top_dim 0.1, frame 0.0 (frame width, uv), mullion 0.12 (mullion
##   brightness relative to glass), fog (default b.fog * 0.85)
func window(bl: Vector3, br: Vector3, tr: Vector3, tl: Vector3, style: Dictionary = {}) -> void:
	var col: Color = C(style.get("color", "#e9a45c"))
	col.a = float(style.get("fog", fog * 0.85))
	var cu0 := Color(float(style.get("cols", 1)), float(style.get("rows", 1)), float(style.get("bar", 0.035)), float(style.get("intensity", 1.0)))
	var cu1 := Color(float(style.get("bottom_boost", 0.15)), float(style.get("frame", 0.0)), float(style.get("top_dim", 0.1)), float(style.get("mullion", 0.12)))
	var n: Vector3 = (br - bl).cross(tl - bl).normalized()
	if n.dot(view_origin - (bl + tr) * 0.5) < 0.0:
		n = -n
	_wtri(bl, br, tr, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), n, col, cu0, cu1)
	_wtri(bl, tr, tl, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), n, col, cu0, cu1)


func _wtri(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, n: Vector3, col: Color, cu0: Color, cu1: Color) -> void:
	if (((b - a).cross(c - a)).dot(n) > 0.0) == FRONT_CW:
		var t: Vector3 = b
		b = c
		c = t
		var tu: Vector2 = ub
		ub = uc
		uc = tu
	win.add_vertex(a, n, col, ua, Vector2.ZERO, cu0, cu1)
	win.add_vertex(b, n, col, ub, Vector2.ZERO, cu0, cu1)
	win.add_vertex(c, n, col, uc, Vector2.ZERO, cu0, cu1)


## Frontal lit window covering the pixel rect (u0,v0) top-left .. (u1,v1) bottom-right at depth d.
## (d slightly less than the facade depth so it sits in front of the wall.)
func window_px(u0: float, v0: float, u1: float, v1: float, d: float, style: Dictionary = {}) -> void:
	window(P(u0, v1, d), P(u1, v1, d), P(u1, v0, d), P(u0, v0, d), style)


## Lit window on a receding wall plane X = x (wall faces -X or +X), spanning depth d0..d1
## and heights y0..y1.
func window_on_x(x: float, d0: float, d1: float, y0: float, y1: float, style: Dictionary = {}) -> void:
	window(Wd(x, y0, d1), Wd(x, y0, d0), Wd(x, y1, d0), Wd(x, y1, d1), style)


# =====================================================================================
# Glows & overlays (painted light)
# =====================================================================================

## Radial additive halo parallel to the image plane (renders as a circle). radius in meters.
## sx / sy stretch it horizontally / vertically (1 = round).
func glow(pos: Vector3, radius: float, color, intensity: float = 1.0, falloff: float = 2.0, fog_att: float = 1.0, sx: float = 1.0, sy: float = 1.0) -> void:
	var view: Vector3 = Vector3(0, 0, -1)
	var right: Vector3 = Vector3(sx, 0, 0)
	var up: Vector3 = Vector3(0, sy, 0)
	var col: Color = C(color)
	col.a = 1.0
	var cu0 := Color(intensity, 1.0, falloff, fog_att)
	var a: Vector3 = pos - right * radius - up * radius
	var b: Vector3 = pos + right * radius - up * radius
	var c: Vector3 = pos + right * radius + up * radius
	var d: Vector3 = pos - right * radius + up * radius
	var n: Vector3 = -view
	for t in [[a, b, c, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [a, c, d, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		glowbuf.add_vertex(t[0], n, col, t[3], Vector2.ZERO, cu0)
		glowbuf.add_vertex(t[1], n, col, t[4], Vector2.ZERO, cu0)
		glowbuf.add_vertex(t[2], n, col, t[5], Vector2.ZERO, cu0)


## Halo at concept pixel (u, v), depth d, radius in px.
func glow_px(u: float, v: float, d: float, radius_px: float, color, intensity: float = 1.0, falloff: float = 2.0, fog_att: float = 1.0, sx: float = 1.0, sy: float = 1.0) -> void:
	glow(P(u, v, d), m_at(radius_px, d), color, intensity, falloff, fog_att, sx, sy)


## Additive polygon with per-vertex colors (alpha = strength). Light cones, beams, spill.
func glow_poly(pts: PackedVector3Array, cols: Array, intensity: float = 1.0, fog_att: float = 1.0) -> void:
	_colored_poly(glowbuf, pts, cols, Color(intensity, 0.0, 1.0, fog_att))


## Alpha-blended polygon with per-vertex colors (alpha = opacity). Soft painted gradients.
func overlay_poly(pts: PackedVector3Array, cols: Array, intensity: float = 1.0, fog_w: float = 1.0) -> void:
	_colored_poly(over, pts, cols, Color(intensity, fog_w, 0.0, 0.0))


func _colored_poly(buf: GeoBuffer, pts: PackedVector3Array, cols: Array, cu0: Color) -> void:
	if pts.size() < 3:
		return
	var nn: Vector3 = newell(pts)
	var tx: Vector3 = nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized()
	var ty: Vector3 = nn.cross(tx).normalized()
	var p2 := PackedVector2Array()
	for p in pts:
		p2.append(Vector2(p.dot(tx), p.dot(ty)))
	var idx: PackedInt32Array = Geometry2D.triangulate_polygon(p2)
	var n: Vector3 = nn if nn.dot(view_origin - centroid(pts)) >= 0.0 else -nn
	for i in idx:
		var c: Color = C(cols[i % cols.size()]) if cols.size() > 0 else Color.WHITE
		buf.add_vertex(pts[i], n, c, Vector2.ZERO, Vector2.ZERO, cu0)


# =====================================================================================
# Lights
# =====================================================================================

func omni(pos: Vector3, color, energy: float = 1.0, rng: float = 8.0, atten: float = 1.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = C(color)
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = atten
	l.light_specular = 0.0
	l.shadow_enabled = false
	root.add_child(l)
	return l


func spot(pos: Vector3, aim: Vector3, color, energy: float = 1.0, rng: float = 10.0, angle_deg: float = 45.0, atten: float = 1.0, angle_atten: float = 1.0) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = C(color)
	l.light_energy = energy
	l.spot_range = rng
	l.spot_angle = angle_deg
	l.spot_attenuation = atten
	l.spot_angle_attenuation = angle_atten
	l.light_specular = 0.0
	l.shadow_enabled = false
	root.add_child(l)
	var dirv: Vector3 = (aim - pos).normalized()
	var upv: Vector3 = Vector3.UP if absf(dirv.dot(Vector3.UP)) < 0.98 else Vector3.BACK
	l.transform = Transform3D(Basis.looking_at(dirv, upv), pos)
	return l


# =====================================================================================
# Collision, navigation, anchors
# =====================================================================================

## Static collision box (walkable floors, blocking railings/walls). Invisible.
func solid_box(center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	body.transform = Transform3D(basis, center)
	root.add_child(body)
	return body


## Static collision box between two world corners (axis aligned).
func solid_between(a: Vector3, b: Vector3) -> StaticBody3D:
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	return solid_box((lo + hi) * 0.5, hi - lo)


## Walkable slab whose top surface runs from p0 to p1 (centers of the start/end edges),
## width across, thickness below. Works for ramps and stairs (as a smooth ramp).
func solid_ramp(p0: Vector3, p1: Vector3, width: float, thickness: float = 0.4) -> StaticBody3D:
	var fwd: Vector3 = p1 - p0
	var length: float = fwd.length()
	var zf: Vector3 = fwd / length
	var xs: Vector3 = zf.cross(Vector3.UP)
	if xs.length_squared() < 1e-6:
		xs = Vector3.RIGHT
	xs = xs.normalized()
	var ys: Vector3 = xs.cross(zf).normalized()
	if ys.y < 0.0:
		ys = -ys
		xs = -xs
	var basis := Basis(xs, ys, zf)
	var center: Vector3 = (p0 + p1) * 0.5 - ys * (thickness * 0.5)
	return solid_box(center, Vector3(width, thickness, length), basis)


## Register a named path (for NPC walkers). points are world positions at floor level.
func path(name: String, points: PackedVector3Array, props: Dictionary = {}) -> void:
	if not registry.has("paths"):
		registry["paths"] = {}
	registry["paths"][name] = {"points": points, "props": props, "region": region}


## Register a named anchor (any Variant) for other systems (actors, lights...).
func anchor(name: String, value) -> void:
	if not registry.has("anchors"):
		registry["anchors"] = {}
	registry["anchors"][name] = value


# =====================================================================================
# Custom materials & commit
# =====================================================================================

## A new geometry buffer that will be committed with `material`. Set `b.target = buf`
## to route surface primitives into it, and `b.target = b.surf` to go back.
func custom_buffer(material: Material) -> GeoBuffer:
	var g := GeoBuffer.new()
	_extra.append([g, material])
	return g


## Debug: small emissive square marker at concept pixel (u, v) and depth d.
func marker(u: float, v: float, d: float, color = "#ff00ff", size_px: float = 6.0) -> void:
	var s: float = m_at(size_px * 0.5, d)
	var c: Vector3 = P(u, v, d)
	var prev_fog := fog
	fog = 0.0
	rect_d(c.x - s, c.x + s, c.y - s, c.y + s, d, {"all": color, "fog": 0.0, "light": 0.0})
	fog = prev_fog


func commit() -> void:
	_commit_buf(surf, mats.get("surface"), "surfaces")
	_commit_buf(win, mats.get("window"), "windows")
	_commit_buf(glowbuf, mats.get("glow"), "glows")
	_commit_buf(over, mats.get("overlay"), "overlays")
	var i := 0
	for e in _extra:
		_commit_buf(e[0], e[1], "custom_%d" % i)
		i += 1


func _commit_buf(g: GeoBuffer, mat: Material, nm: String) -> void:
	if g == null or g.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = g.to_mesh()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
