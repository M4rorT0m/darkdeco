extends RefCounted
## Shared stonework, glass, lamps and parapets. All dimensions in world x,y,z.
const P = preload("res://lysandre/plan.gd")
const Paint = preload("res://tower/paint.gd")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const TRIM := Color("#405760")
const INK := Color("#0c1319")
const LEAVES := Color("#112724")
const SIGNS := [-1.0, 1.0]

var b
var lift: Array


func start(builder) -> void:
	b = builder
	b.fog = 1.0
	lift = P.stone_lift()


func _stone(p: Vector3, n: Vector3, base: Color) -> Color:
	if absf(n.y) > 0.55:
		return P.DEEP
	var c := P.wall_base(n) if base == Color.TRANSPARENT else base
	return P.Light.stone(c, n, p.y, lift, 1.0)


func stone(c := Color.TRANSPARENT) -> Callable:
	return _stone.bind(c)


## Square-ended or clipped footprint. Ordered around the outside for the parapet.
func outline(x: float, z: float, a: float, d: float, cut: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(x - a + cut, z + d), Vector2(x + a - cut, z + d), Vector2(x + a, z + d - cut),
		Vector2(x + a, z - d + cut), Vector2(x + a - cut, z - d), Vector2(x - a + cut, z - d),
		Vector2(x - a, z - d + cut), Vector2(x - a, z + d - cut)])


func block(x: float, z: float, a: float, d: float, cut: float, lo: float, hi: float, shade) -> void:
	var xd := PackedVector2Array()
	for q in outline(x, z, a, d, cut):
		xd.append(Vector2(q.x, -q.y))
	b.prism_y(xd, lo, hi, shade)


func drum(x: float, z: float, lo: float, hi: float, r: float, top: float, shade, steps := 24) -> void:
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	for i in steps:
		var theta := TAU * (i + 0.5) / steps
		var v := Vector3(sin(theta), 0, cos(theta))
		low.append(Vector3(x, lo, z) + v * r)
		high.append(Vector3(x, hi, z) + v * top)
	b.loft(high, low, shade)


## A face has a horizontal normal n, an origin o on the masonry, and a local
## 'right' direction U cross n. Front and back are measured outward from o.
func relief(o: Vector3, n: Vector3, profile: Array, back: float, front: float, shade) -> void:
	var a := PackedVector3Array()
	var c := PackedVector3Array()
	var t := U.cross(n)
	for q in profile:
		var v: Vector3 = o + t * q[0] + U * q[1]
		a.append(v + n * front)
		c.append(v + n * back)
	b.loft(a, c, shade)


func slab(o: Vector3, n: Vector3, l: float, r: float, lo: float, hi: float,
		back: float, front: float, shade) -> void:
	var t := U.cross(n)
	b.box(o + t * l + U * lo + n * back, o + t * r + U * hi + n * front, shade)


## A rising blade with a bevel catching the sky and a shallow recessed flute.
func fin(o: Vector3, n: Vector3, w: float, h: float, depth: float, rise: float) -> void:
	var a := w * 0.5
	var cap := minf(a * 0.42, 0.6)
	relief(o, n, [[-a, 0], [a, 0], [a, h - rise], [0, h], [-a, h - rise]], -0.3, depth, stone(P.PIER))
	relief(o, n, [[-a, 0], [-a + cap, 0], [-a + cap, h - rise * 0.6], [-a, h - rise]], depth - 0.1, depth + 0.12, stone(TRIM))
	if w > 2.5:
		var k := a * 0.46
		relief(o, n, [[-k, 0.12], [k, 0.12], [k, h - rise - 0.35], [0, h - 0.35], [-k, h - rise - 0.35]],
				depth - 0.08, depth + 0.06, stone(P.WALL))


func glass(o: Vector3, n: Vector3, w: float, h: float, cols: int, rows: int,
		power: float, tint := P.LIT, bar := 0.014) -> void:
	var a := o - U.cross(n) * w * 0.5
	var c := o + U.cross(n) * w * 0.5
	b.view_origin = o + n * 1000
	b.window(a, c, c + U * h, a + U * h, {"color": tint, "cols": cols, "rows": rows,
		"bar": bar, "intensity": power, "top_dim": 0.42, "bottom_boost": 0.45, "mullion": 0.08})


## A narrow strip within a dark channel. Warm light climbs the reveal and
## washes down over the sill. The strips themselves never wrap a corner.
func strip(o: Vector3, n: Vector3, w: float, h: float, power := 0.82, rows := 4) -> void:
	glass(o + n * 0.12, n, w, h, 1, rows, power)
	var t := U.cross(n)
	var a := w * 0.5
	var amber := Color(P.LIT, power * 0.56)
	var dim := Color(P.LIT, power * 0.22)
	var clear := Color(P.LIT, 0.0)
	var base := o + n * 0.105
	for s in SIGNS:
		var v: Vector3 = t * s
		var p := base + v * a
		b.overlay_poly([p, p + U * h, p + U * (h + 1.5) + v * w, p + v * w - U * 2], [amber, dim, clear, clear])
	b.overlay_poly([base - t * a, base + t * a, base + t * (a + w) - U * 2, base - t * (a + w) - U * 2], [amber, amber, clear, clear])
	var crown := base + U * h
	b.overlay_poly([crown - t * a, crown + t * a, crown + t * (a + w) + U * 1.5, crown - t * (a + w) + U * 1.5], [dim, dim, clear, clear])
	slab(o, n, -a - 0.25, a + 0.25, -0.32, 0, -0.05, 0.45, P.Light.add(P.PIER, power * 0.25))


## A continuous stone parapet. Each long side has an inset course with a
## contrasting cap. The mitres meet exactly at the clipped corners.
func parapet(path: PackedVector2Array, y: float) -> void:
	var inner := PackedVector2Array()
	for i in path.size():
		var a := (path[i] - path[i - 1]).normalized().orthogonal()
		var c := (path[(i + 1) % path.size()] - path[i]).normalized().orthogonal()
		inner.append(path[i] + (a + c) * 0.46 / (1.0 + a.dot(c)))
	for i in path.size():
		var j := (i + 1) % path.size()
		var points := PackedVector2Array()
		for q in [path[i], path[j], inner[j], inner[i]]:
			points.append(Vector2(q.x, -q.y))
		b.prism_y(points, y, y + P.PARAPET - 0.15, stone(P.PIER))
		b.prism_y(points, y + P.PARAPET - 0.15, y + P.PARAPET, stone(TRIM))


## The cut crystal motif. Its facets run from a short skirt into one long
## pear point, with one warm highlight on the face turned to the city.
func crystal(o: Vector3, r: float, h: float, power: float, facets := 8) -> void:
	var top := o + U * h * 0.5
	var bottom := o - U * h * 0.5
	for i in facets:
		var theta := TAU * i / facets
		var phi := TAU * (i + 1) / facets
		var a := o + Vector3(r * sin(theta), h * 0.15, r * cos(theta))
		var c := o + Vector3(r * sin(phi), h * 0.15, r * cos(phi))
		var n := Vector3(sin((theta + phi) * 0.5), 0.0, cos((theta + phi) * 0.5))
		var k := power * (0.66 + 0.23 * n.dot(P.Light.SKY) + 0.18 * (i % 2))
		b.tri(a, top, c, P.Light.add(P.DEEP, k * 1.6), n)
		b.tri(c, bottom, a, P.Light.add(P.DEEP, k), n)


func cypress(x: float, y: float, z: float, h: float) -> void:
	block(x, z, 1.31, 1.31, 0.43, y, y + 0.4, stone(P.PIER))
	drum(x, z, y + 0.4, y + 0.76, 1.12, 0.83, stone(TRIM), 12)
	# Fluted stone urn cut from a single alternating profile.
	var foot := PackedVector3Array()
	var rim := PackedVector3Array()
	for i in 24:
		var angle := TAU * i / 24
		var ray := (X * cos(angle) + Z * sin(angle)) * (1.0 if i % 2 == 0 else 0.87)
		foot.append(Vector3(x, y + 0.76, z) + ray * 0.83)
		rim.append(Vector3(x, y + 2.21, z) + ray * 1.52)
	b.loft(rim, foot, stone(P.PIER))
	drum(x, z, y + 2.21, y + 2.49, 1.63, 1.63, stone(TRIM), 12)
	drum(x, z, y + 2.49, y + 3.1, 0.26, 0.21, stone(INK), 8)
	var foliage := func(p: Vector3, n: Vector3) -> Color:
		var rim_light := maxf(0, n.dot(Vector3(-signf(x), 0.1, 0.55)))
		var sky := clampf((p.y - y - 3.1) / h, 0, 1)
		return INK.lerp(LEAVES, sky).lerp(Color("#365453"), rim_light * (0.2 + sky * 0.45))
	y += 3.1
	drum(x, z, y, y + h * 0.18, 0.83, 1.43, foliage, 10)
	drum(x, z, y + h * 0.18, y + h * 0.6, 1.43, 1.03, foliage, 10)
	drum(x, z, y + h * 0.6, y + h * 0.9, 1.03, 0.46, foliage, 10)
	drum(x, z, y + h * 0.9, y + h, 0.46, 0.06, foliage, 10)
