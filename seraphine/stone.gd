extends RefCounted
## Stonework shared by the upper storeys. Face coordinates are metres right,
## up and out, as seen from outside. This keeps ornament handed on all sides.
const Plan = preload("res://seraphine/plan.gd")
const Paint = preload("res://tower/paint.gd")
const Light = preload("res://tower/light.gd")
const UP := Vector3.UP
const SOUTH := Vector3.BACK
const NORTH := Vector3.FORWARD
const EAST := Vector3.RIGHT
const WEST := Vector3.LEFT
const DEEP := Plan.DEEP
const WALL := Plan.WALL
const PIER := Plan.PIER
const GLASS := Color("#121f26")
const SILVER := Color("#3d525a")
const RIM := Color("#4c646b")
const HOT := Plan.LIT_HOT
const AMBER := Plan.LIT

var b
var face := SOUTH
var right := EAST


func turn(n: Vector3) -> void:
	face = n
	right = UP.cross(n)


func at(x: float, y: float, out: float) -> Vector3:
	return right * x + UP * y + face * out


func stone(p: Vector3, n: Vector3, base: Color) -> Color:
	var color := Plan.wall_base(n) if base == WALL else base
	return Plan.stone_col(color, p, n)


## Flat-backed relief. Its profile runs anticlockwise in the face plane.
func relief(profile: Array, back: float, front: float, color: Color, shade = null) -> void:
	var a := PackedVector3Array()
	var c := PackedVector3Array()
	for v: Vector2 in profile:
		a.append(at(v.x, v.y, back))
		c.append(at(v.x, v.y, front))
	var sh = stone.bind(color) if shade == null else shade
	b.poly(a, sh, -face)
	b.poly(c, sh, face)
	for i in a.size():
		var n := (a[i] - a[i - 1]).cross(face).normalized()
		b.quad(a[i - 1], a[i], c[i], c[i - 1], sh, n)


func block(x: float, width: float, lo: float, hi: float, back: float, front: float, color := WALL, shade = null) -> void:
	var left := x - width * 0.5
	var end := x + width * 0.5
	relief([Vector2(left, lo), Vector2(end, lo), Vector2(end, hi), Vector2(left, hi)], back, front, color, shade)


## A hexagonal flute, finished with a peaked head and an inverted foot.
func blade(x: float, w: float, lo: float, hi: float, bevel: float, back: float, front: float, color: Color, shade = null) -> void:
	var r := w * 0.5
	relief([Vector2(x, lo), Vector2(x+r, lo+bevel), Vector2(x+r, hi-bevel),
			Vector2(x, hi), Vector2(x-r, hi-bevel), Vector2(x-r, lo+bevel)], back, front, color, shade)


## A cut-corner drum in world XZ. The plan is wound from south toward east.
func drum(x: float, z: float, rx: float, rz: float, cut: float, lo: float, hi: float, color: Color, taper := 1.0, shade = null) -> void:
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	for v in [Vector2(-rx+cut,rz), Vector2(rx-cut,rz), Vector2(rx,rz-cut), Vector2(rx,-rz+cut),
			Vector2(rx-cut,-rz), Vector2(-rx+cut,-rz), Vector2(-rx,-rz+cut), Vector2(-rx,rz-cut)]:
		low.append(Vector3(x + v.x, lo, z + v.y))
		high.append(Vector3(x + v.x*taper, hi, z + v.y*taper))
	var sh = stone.bind(color) if shade == null else shade
	for i in low.size():
		var n := (low[i] - low[i-1]).cross(high[i] - low[i]).normalized()
		b.quad(low[i-1], low[i], high[i], high[i-1], sh, n)
	b.poly(low, DEEP, -UP)
	b.poly(high, DEEP, UP)


## One length of glass and the warm reflection on its reveals. The glass
## itself is a skin against solid stone. Its jambs and sill have real depth.
func pane(x: float, out: float, y: float, width: float, h: float, rows: int, cols := 1, level := 1.0) -> void:
	var half := width * 0.5
	var bl := at(x-half, y, out+0.07)
	var br := bl + right * width
	b.view_origin = bl + face * 1000.0
	b.window(bl, br, br + UP*h, bl + UP*h, {"color": AMBER, "rows": rows, "cols": cols,
			"bar": 0.027, "bottom_boost": 0.38, "top_dim": 0.32, "mullion": 0.18,
			"intensity": level, "fog": 0.55})
	var reach := minf(6.0, width * 1.65)
	var src := Paint.segment(at(x,y,out+0.9), at(x,y+h,out+0.9), reach, level*0.52, HOT)
	src.sb = level * 0.12
	var sh := func(p: Vector3, n: Vector3) -> Color:
		return Paint.shade(stone(p, n, PIER), 1.0, [src], p, n)
	for side in [-1, 1]:
		block(x+side*(half+0.16), 0.32, y-0.42, y+h+0.4, out-0.24, out+0.58, PIER, sh)
	block(x, width, y-0.42, y, out-0.24, out+0.58, PIER, sh)
	Paint.spill(b, at(x-half-1.6,y-2.0,out), right*(width+3.2), UP*(h+4.0), 8, 10, face, [src], 0.1, 1.0, 0.55)


## House device on the stone. Stepped feathers, a dark bevel, a diamond of
## bevelled glass. The scale is the half-height of the complete device.
func crest(x: float, y: float, out: float, size: float, glowing := false) -> void:
	for s in [-1.0, 1.0]:
		for i in 3:
			var dx: float = x + s * (0.46 + i*0.25) * size
			blade(dx, size*0.21, y+(-0.55+i*0.19)*size, y+(0.26+i*0.19)*size, size*0.16, out-0.1, out+0.28, SILVER)
	blade(x, size*0.8, y-size, y+size, size*0.97, out-0.15, out+0.5, RIM)
	blade(x, size*0.66, y-size*0.86, y+size*0.86, size*0.83, out+0.42, out+0.58, DEEP)
	if glowing:
		var shine := func(p: Vector3, _n: Vector3) -> Color:
			return HOT.lerp(AMBER, absf(p.y - y) / size)
		blade(x, size*0.34, y-size*0.55, y+size*0.55, size*0.54, out+0.52, out+0.67, HOT, shine)
		halo(at(x,y,out+0.72), size*1.25, 0.18)
	else:
		blade(x, size*0.42, y-size*0.61, y+size*0.61, size*0.6, out+0.52, out+0.67, SILVER)


## Two planes, so a light can still be seen end-on.
func halo(c: Vector3, radius: float, gain: float) -> void:
	b.glow(c, radius, HOT, gain, 2.8)
	for i in 16:
		var a := TAU*i/16.0
		var d := TAU*(i+1)/16.0
		var p := c + (SOUTH*cos(a) + UP*sin(a))*radius
		var q := c + (SOUTH*cos(d) + UP*sin(d))*radius
		b.glow_poly(PackedVector3Array([c, p, q]), [HOT, Color(HOT,0.0), Color(HOT,0.0)], gain*0.45)
