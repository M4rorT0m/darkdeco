extends RefCounted
## LETTERS for scene "press" (THE COURIER): flat 1930s deco block capitals and a 5x7 dot-matrix
## font, built from quads into a DecoBuilder (scripts/builder.gd). Statics only.
##
## Usage (preload, then call into the builder `b` of a region's build(b)):
##   const Letters = preload("res://press/letters.gd")
##   # solid capitals standing on the south face, centred on x 0, baseline at y 470, 0.1 m proud:
##   Letters.emit(b, "THE COURIER", Vector3(0, 470, 42.1), Vector3(0, 0, 1), 11.0, Plan.LIT_HOT)
##   # open "skeleton" letters (thin even tubes), extruded 0.4 m, darker sides:
##   Letters.emit(b, "THE COURIER", pos, n, 11.0, col, {"style": "skeleton", "depth": 0.4, "side": dark})
##   # a vertical stack, top to bottom, each letter centred on the anchor's x (top of the first):
##   Letters.emit_column(b, "COURIER", top_pos, n, 9.0, col, {"gap": 1.8, "wide": 0.8})
##   # dot-matrix headline (7 dots tall at pitch p; unlit dots drawn in off_col if given):
##   Letters.dots(b, "MURDER AT THE CASINO", pos, n, 0.5, lit, {"off": dim_col, "align": "left"})
##   Letters.width(text, h, opts) / Letters.dots_width(text, pitch) measure without drawing.
##   Letters.shapes(text, h, opts) returns the solid letters as 2D convex polygons (x right from 0,
##   y up from the baseline) for your own placement (glow underlays, outlines ...).
##
## anchor : a point on the baseline (where "align" puts it: "center" (default), "left", "right").
## normal : the outward normal of the surface the letters face (world); reading direction is
##          UP x normal (south face n (0,0,1) -> reads toward +x). opts.up overrides UP.
## col    : a Color, a colour string, or a builder shade Callable(p, n) -> Color.
## opts   : style "solid" (default, stroke 0.17 h) | "skeleton" (stroke 0.065 h); stroke (fraction
##          of h, overrides the style); wide (x scale, default 1); track (letter gap, fraction of
##          h, default 0.16); align; depth (0 = a flat quad layer; > 0 = closed extruded letters
##          from the anchor plane outward); side (side colour of extruded letters, default col);
##          o (extra offset along the normal, default 0).
## Supported: A-Z 0-9 space - . , ! ? ' : + / * (the dot font has the same set). Unknown
## characters are drawn as a space.

const SOLID_STROKE := 0.17
const SKELETON_STROKE := 0.065
const TRACK := 0.16
const ARC_SEGS := 20

## Glyphs on a centreline grid: height 1, [width, primitives...]. Primitives:
##   ["l", u0, v0, u1, v1]               straight stroke (axis lines get square caps; diagonals
##                                        get horizontal cut ends, flush with the base / cap line)
##   ["a", cu, cv, ru, rv, deg0, deg1]   elliptical arc stroke, CCW from deg0 to deg1
const G := {
	" ": [0.42],
	"A": [0.64, ["l", 0.0, 0.0, 0.25, 1.0], ["l", 0.39, 1.0, 0.64, 0.0], ["l", 0.25, 1.0, 0.39, 1.0], ["l", 0.12, 0.36, 0.52, 0.36]],
	"B": [0.58, ["l", 0.0, 0.0, 0.0, 1.0], ["l", 0.0, 1.0, 0.36, 1.0], ["l", 0.0, 0.54, 0.38, 0.54], ["l", 0.0, 0.0, 0.38, 0.0],
		["a", 0.36, 0.77, 0.2, 0.23, -90.0, 90.0], ["a", 0.38, 0.27, 0.2, 0.27, -90.0, 90.0]],
	"C": [0.54, ["a", 0.29, 0.5, 0.29, 0.5, 52.0, 308.0]],
	"D": [0.6, ["l", 0.0, 0.0, 0.0, 1.0], ["l", 0.0, 1.0, 0.2, 1.0], ["l", 0.0, 0.0, 0.2, 0.0], ["a", 0.2, 0.5, 0.4, 0.5, -90.0, 90.0]],
	"E": [0.5, ["l", 0.0, 0.0, 0.0, 1.0], ["l", 0.0, 1.0, 0.5, 1.0], ["l", 0.0, 0.52, 0.4, 0.52], ["l", 0.0, 0.0, 0.5, 0.0]],
	"F": [0.5, ["l", 0.0, 0.0, 0.0, 1.0], ["l", 0.0, 1.0, 0.5, 1.0], ["l", 0.0, 0.52, 0.4, 0.52]],
	"G": [0.6, ["a", 0.3, 0.5, 0.3, 0.5, 45.0, 360.0], ["l", 0.6, 0.5, 0.6, 0.0], ["l", 0.6, 0.46, 0.34, 0.46]],
	"H": [0.56, ["l", 0.0, 0.0, 0.0, 1.0], ["l", 0.56, 0.0, 0.56, 1.0], ["l", 0.0, 0.52, 0.56, 0.52]],
	"I": [0.0, ["l", 0.0, 0.0, 0.0, 1.0]],
	"J": [0.5, ["l", 0.5, 1.0, 0.5, 0.3], ["a", 0.25, 0.3, 0.25, 0.3, 180.0, 360.0]],
	"K": [0.56, ["l", 0.0, 0.0, 0.0, 1.0], ["l", 0.0, 0.42, 0.56, 1.0], ["l", 0.18, 0.6, 0.56, 0.0]],
	"L": [0.48, ["l", 0.0, 0.0, 0.0, 1.0], ["l", 0.0, 0.0, 0.48, 0.0]],
	"M": [0.72, ["l", 0.0, 0.0, 0.0, 1.0], ["l", 0.72, 0.0, 0.72, 1.0], ["l", 0.0, 1.0, 0.36, 0.28], ["l", 0.36, 0.28, 0.72, 1.0]],
	"N": [0.58, ["l", 0.0, 0.0, 0.0, 1.0], ["l", 0.58, 0.0, 0.58, 1.0], ["l", 0.0, 1.0, 0.58, 0.0]],
	"O": [0.62, ["a", 0.31, 0.5, 0.31, 0.5, 0.0, 360.0]],
	"P": [0.54, ["l", 0.0, 0.0, 0.0, 1.0], ["l", 0.0, 1.0, 0.3, 1.0], ["l", 0.0, 0.46, 0.3, 0.46], ["a", 0.3, 0.73, 0.24, 0.27, -90.0, 90.0]],
	"Q": [0.62, ["a", 0.31, 0.5, 0.31, 0.5, 0.0, 360.0], ["l", 0.36, 0.26, 0.66, 0.0]],
	"R": [0.56, ["l", 0.0, 0.0, 0.0, 1.0], ["l", 0.0, 1.0, 0.3, 1.0], ["l", 0.0, 0.46, 0.3, 0.46], ["a", 0.3, 0.73, 0.24, 0.27, -90.0, 90.0],
		["l", 0.24, 0.46, 0.56, 0.0]],
	"S": [0.56, ["a", 0.28, 0.75, 0.28, 0.25, 20.0, 270.0], ["a", 0.28, 0.25, 0.28, 0.25, -160.0, 90.0]],
	"T": [0.56, ["l", 0.0, 1.0, 0.56, 1.0], ["l", 0.28, 0.0, 0.28, 1.0]],
	"U": [0.56, ["l", 0.0, 1.0, 0.0, 0.3], ["l", 0.56, 1.0, 0.56, 0.3], ["a", 0.28, 0.3, 0.28, 0.3, 180.0, 360.0]],
	"V": [0.6, ["l", 0.0, 1.0, 0.25, 0.0], ["l", 0.35, 0.0, 0.6, 1.0], ["l", 0.25, 0.0, 0.35, 0.0]],
	"W": [0.8, ["l", 0.0, 1.0, 0.17, 0.0], ["l", 0.17, 0.0, 0.4, 0.72], ["l", 0.4, 0.72, 0.63, 0.0], ["l", 0.63, 0.0, 0.8, 1.0]],
	"X": [0.58, ["l", 0.0, 1.0, 0.58, 0.0], ["l", 0.0, 0.0, 0.58, 1.0]],
	"Y": [0.6, ["l", 0.0, 1.0, 0.3, 0.46], ["l", 0.6, 1.0, 0.3, 0.46], ["l", 0.3, 0.46, 0.3, 0.0]],
	"Z": [0.52, ["l", 0.0, 1.0, 0.52, 1.0], ["l", 0.0, 0.0, 0.52, 0.0], ["l", 0.52, 1.0, 0.0, 0.0]],
	"0": [0.52, ["a", 0.26, 0.5, 0.26, 0.5, 0.0, 360.0]],
	"1": [0.3, ["l", 0.3, 0.0, 0.3, 1.0], ["l", 0.0, 0.78, 0.3, 1.0]],
	"2": [0.54, ["a", 0.27, 0.73, 0.27, 0.27, -35.0, 175.0], ["l", 0.49, 0.58, 0.0, 0.0], ["l", 0.0, 0.0, 0.54, 0.0]],
	"3": [0.52, ["a", 0.26, 0.76, 0.24, 0.24, -90.0, 160.0], ["a", 0.26, 0.26, 0.26, 0.26, -160.0, 90.0]],
	"4": [0.56, ["l", 0.42, 0.0, 0.42, 1.0], ["l", 0.42, 1.0, 0.0, 0.3], ["l", 0.0, 0.3, 0.56, 0.3]],
	"5": [0.54, ["l", 0.5, 1.0, 0.0, 1.0], ["l", 0.0, 1.0, 0.0, 0.58], ["l", 0.0, 0.58, 0.25, 0.58],
		["a", 0.25, 0.29, 0.29, 0.29, -90.0, 90.0], ["l", 0.25, 0.0, 0.0, 0.0]],
	"6": [0.54, ["a", 0.27, 0.29, 0.27, 0.29, 0.0, 360.0], ["l", 0.02, 0.36, 0.38, 1.0]],
	"7": [0.54, ["l", 0.0, 1.0, 0.54, 1.0], ["l", 0.54, 1.0, 0.16, 0.0]],
	"8": [0.52, ["a", 0.26, 0.76, 0.22, 0.24, 0.0, 360.0], ["a", 0.26, 0.26, 0.26, 0.26, 0.0, 360.0]],
	"9": [0.54, ["a", 0.27, 0.71, 0.27, 0.29, 0.0, 360.0], ["l", 0.52, 0.64, 0.16, 0.0]],
	"-": [0.32, ["l", 0.0, 0.46, 0.32, 0.46]],
	".": [0.0, ["l", 0.0, 0.0, 0.0, 0.0]],
	",": [0.0, ["l", 0.0, 0.0, 0.0, -0.12]],
	"!": [0.0, ["l", 0.0, 0.3, 0.0, 1.0], ["l", 0.0, 0.0, 0.0, 0.0]],
	"?": [0.5, ["a", 0.25, 0.75, 0.25, 0.25, -60.0, 170.0], ["l", 0.25, 0.3, 0.25, 0.48], ["l", 0.25, 0.0, 0.25, 0.0]],
	"'": [0.0, ["l", 0.0, 0.78, 0.0, 1.0]],
	":": [0.0, ["l", 0.0, 0.0, 0.0, 0.0], ["l", 0.0, 0.6, 0.0, 0.6]],
	"+": [0.44, ["l", 0.0, 0.46, 0.44, 0.46], ["l", 0.22, 0.24, 0.22, 0.68]],
	"/": [0.44, ["l", 0.0, 0.0, 0.44, 1.0]],
	"*": [0.4, ["l", 0.2, 0.3, 0.2, 0.62], ["l", 0.04, 0.46, 0.36, 0.46]],
}

## 5x7 dot font, rows top to bottom.
const D := {
	" ": [".....", ".....", ".....", ".....", ".....", ".....", "....."],
	"A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
	"C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
	"D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
	"E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
	"F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
	"G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".####"],
	"H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
	"J": ["..###", "...#.", "...#.", "...#.", "...#.", "#..#.", ".##.."],
	"K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
	"L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
	"M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
	"N": ["#...#", "#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#"],
	"O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
	"Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
	"R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
	"S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
	"T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
	"U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
	"W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "#.#.#", ".#.#."],
	"X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
	"Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
	"Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
	"0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
	"1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
	"2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
	"3": ["#####", "...#.", "..#..", "...#.", "....#", "#...#", ".###."],
	"4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
	"5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
	"6": ["..##.", ".#...", "#....", "####.", "#...#", "#...#", ".###."],
	"7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
	"8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
	"9": [".###.", "#...#", "#...#", ".####", "....#", "...#.", ".##.."],
	"-": [".....", ".....", ".....", ".###.", ".....", ".....", "....."],
	".": [".....", ".....", ".....", ".....", ".....", ".....", "..#.."],
	",": [".....", ".....", ".....", ".....", ".....", "..#..", ".#..."],
	"!": ["..#..", "..#..", "..#..", "..#..", "..#..", ".....", "..#.."],
	"?": [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."],
	"'": ["..#..", "..#..", ".....", ".....", ".....", ".....", "....."],
	":": [".....", "..#..", ".....", ".....", ".....", "..#..", "....."],
	"+": [".....", "..#..", "..#..", "#####", "..#..", "..#..", "....."],
	"/": ["....#", "....#", "...#.", "..#..", ".#...", "#....", "#...."],
	"*": [".....", "..#..", ".###.", "#####", ".###.", "..#..", "....."],
}


# =====================================================================================
# block capitals
# =====================================================================================

static func _stroke(h: float, opts: Dictionary) -> float:
	if opts.has("stroke"):
		return float(opts["stroke"]) * h
	return (SKELETON_STROKE if String(opts.get("style", "solid")) == "skeleton" else SOLID_STROKE) * h


static func _glyph(ch: String) -> Array:
	return G.get(ch, G[" "])


## Advance of one glyph (without the track).
static func _adv(ch: String, h: float, opts: Dictionary) -> float:
	var s := _stroke(h, opts)
	var k := float(opts.get("wide", 1.0))
	return float(_glyph(ch)[0]) * (h - s) * k + s


## Width of a string of block capitals.
static func width(text: String, h: float, opts := {}) -> float:
	var w := 0.0
	var tr := float(opts.get("track", TRACK)) * h
	for i in text.length():
		w += _adv(text[i], h, opts)
		if i < text.length() - 1:
			w += tr
	return w


## One glyph as convex 2D polygons, x from 0 (left of the stroke), y from 0 (baseline).
static func glyph_shapes(ch: String, h: float, opts := {}) -> Array:
	var s := _stroke(h, opts)
	var k := float(opts.get("wide", 1.0))
	var sc := h - s
	var out: Array = []
	var g := _glyph(ch)
	for i in range(1, g.size()):
		var pr: Array = g[i]
		if String(pr[0]) == "l":
			var p := Vector2(s * 0.5 + float(pr[1]) * sc * k, s * 0.5 + float(pr[2]) * sc)
			var q := Vector2(s * 0.5 + float(pr[3]) * sc * k, s * 0.5 + float(pr[4]) * sc)
			out.append(_line_poly(p, q, s, h, float(pr[2]), float(pr[4])))
		else:
			var c := Vector2(s * 0.5 + float(pr[1]) * sc * k, s * 0.5 + float(pr[2]) * sc)
			var r := Vector2(float(pr[3]) * sc * k, float(pr[4]) * sc)
			var a0 := deg_to_rad(float(pr[5]))
			var a1 := deg_to_rad(float(pr[6]))
			var n := maxi(4, int(ceil(float(ARC_SEGS) * absf(a1 - a0) / TAU * 2.0)))
			var pts: Array = []
			var nrm: Array = []
			for j in n + 1:
				var t := lerpf(a0, a1, float(j) / float(n))
				pts.append(c + Vector2(r.x * cos(t), r.y * sin(t)))
				# outward normal of the ellipse
				nrm.append(Vector2(r.y * cos(t), r.x * sin(t)).normalized())
			for j in n:
				var o0: Vector2 = pts[j] + nrm[j] * s * 0.5
				var o1: Vector2 = pts[j + 1] + nrm[j + 1] * s * 0.5
				var i1: Vector2 = pts[j + 1] - nrm[j + 1] * s * 0.5
				var i0: Vector2 = pts[j] - nrm[j] * s * 0.5
				out.append(PackedVector2Array([i0, o0, o1, i1]))
	return out


static func _line_poly(p: Vector2, q: Vector2, s: float, h: float, v0: float, v1: float) -> PackedVector2Array:
	var d := q - p
	var hs := s * 0.5
	if d.length() < 1e-5:
		return PackedVector2Array([p + Vector2(-hs, -hs), p + Vector2(hs, -hs), p + Vector2(hs, hs), p + Vector2(-hs, hs)])
	if absf(d.x) < 1e-4 or absf(d.y) < 1e-4:
		# axis stroke, square caps
		var u := d.normalized()
		var nn := Vector2(-u.y, u.x) * hs
		var a := p - u * hs
		var c := q + u * hs
		return PackedVector2Array([a - nn, c - nn, c + nn, a + nn])
	# diagonal: horizontal cut ends; ends on the base / cap line reach it
	if v0 <= 0.001:
		p = p + d * ((0.0 - p.y) / d.y)
	elif v0 >= 0.999:
		p = p + d * ((h - p.y) / d.y)
	if v1 <= 0.001:
		q = q + d * ((0.0 - q.y) / d.y)
	elif v1 >= 0.999:
		q = q + d * ((h - q.y) / d.y)
	var sin_t := absf(d.y) / d.length()
	var hw := minf(hs / maxf(sin_t, 0.2), s * 1.6)
	return PackedVector2Array([p - Vector2(hw, 0), q - Vector2(hw, 0), q + Vector2(hw, 0), p + Vector2(hw, 0)])


## A string as convex 2D polygons, x from 0 at the left end, y from 0 at the baseline.
static func shapes(text: String, h: float, opts := {}) -> Array:
	var out: Array = []
	var x := 0.0
	var tr := float(opts.get("track", TRACK)) * h
	for i in text.length():
		var ch := text[i]
		for poly: PackedVector2Array in glyph_shapes(ch, h, opts):
			var moved := PackedVector2Array()
			for v in poly:
				moved.append(v + Vector2(x, 0.0))
			out.append(moved)
		x += _adv(ch, h, opts) + tr
	return out


## Draw a string of block capitals. Returns its width.
static func emit(b, text: String, anchor: Vector3, normal: Vector3, h: float, col, opts := {}) -> float:
	var w := width(text, h, opts)
	var align := String(opts.get("align", "center"))
	var x0 := 0.0
	if align == "center":
		x0 = -w * 0.5
	elif align == "right":
		x0 = -w
	var polys: Array = []
	for poly: PackedVector2Array in shapes(text, h, opts):
		var moved := PackedVector2Array()
		for v in poly:
			moved.append(v + Vector2(x0, 0.0))
		polys.append(moved)
	_draw(b, polys, anchor, normal, col, opts)
	return w


## A vertical stack read top to bottom; anchor = the top centre of the first letter. Each letter
## is centred. opts.gap (m, default 0.2 h) between letters. Returns the stack's height.
static func emit_column(b, text: String, anchor: Vector3, normal: Vector3, h: float, col, opts := {}) -> float:
	var gap := float(opts.get("gap", 0.2 * h))
	var y := 0.0
	var n := text.length()
	var polys: Array = []
	for i in n:
		var ch := text[i]
		var w := _adv(ch, h, opts)
		y -= h
		for poly: PackedVector2Array in glyph_shapes(ch, h, opts):
			var moved := PackedVector2Array()
			for v in poly:
				moved.append(v + Vector2(-w * 0.5, y))
			polys.append(moved)
		if i < n - 1:
			y -= gap
	_draw(b, polys, anchor, normal, col, opts)
	return -y


static func _frame(normal: Vector3, opts: Dictionary) -> Array:
	var up: Vector3 = opts.get("up", Vector3.UP)
	var n := normal.normalized()
	var right := up.cross(n).normalized()
	up = n.cross(right).normalized()
	return [right, up, n]


static func _draw(b, polys: Array, anchor: Vector3, normal: Vector3, col, opts: Dictionary) -> void:
	var fr := _frame(normal, opts)
	var right: Vector3 = fr[0]
	var up: Vector3 = fr[1]
	var n: Vector3 = fr[2]
	var o := float(opts.get("o", 0.0))
	var depth := float(opts.get("depth", 0.0))
	var side = opts.get("side", col)
	for poly: PackedVector2Array in polys:
		var front := PackedVector3Array()
		for v in poly:
			front.append(anchor + right * v.x + up * v.y + n * (o + depth))
		if front.size() == 4:
			b.quad(front[0], front[1], front[2], front[3], col, n)
		else:
			b.poly(front, col, n)
		if depth <= 0.0:
			continue
		var m := poly.size()
		var cen := Vector2.ZERO
		for v in poly:
			cen += v
		cen /= float(m)
		for i in m:
			var a: Vector2 = poly[i]
			var c: Vector2 = poly[(i + 1) % m]
			var e := c - a
			if e.length() < 1e-5:
				continue
			var en := Vector2(-e.y, e.x).normalized()
			if en.dot((a + c) * 0.5 - cen) < 0.0:
				en = -en
			var nw := (right * en.x + up * en.y).normalized()
			var pa := anchor + right * a.x + up * a.y + n * o
			var pc := anchor + right * c.x + up * c.y + n * o
			b.quad(pa, pc, pc + n * depth, pa + n * depth, side, nw)


# =====================================================================================
# dot matrix
# =====================================================================================

## Columns (dots) a string takes: 5 per glyph + 1 gap.
static func dots_cols(text: String) -> int:
	return maxi(0, text.length() * 6 - 1)


static func dots_width(text: String, pitch: float) -> float:
	return float(dots_cols(text)) * pitch


## The 7 rows of a glyph (top to bottom), "#" lit.
static func dot_rows(ch: String) -> Array:
	return D.get(ch, D[" "])


## Is the dot at column c (0 .. dots_cols-1), row r (0 = top) of the string lit?
static func dot_on(text: String, c: int, r: int) -> bool:
	if c < 0 or r < 0 or r > 6:
		return false
	var gi := floori(float(c) / 6.0)
	var gc := c - gi * 6
	if gi >= text.length() or gc == 5:
		return false
	return String(dot_rows(text[gi])[r])[gc] == "#"


## Draw a dot-matrix string. anchor = the bottom row's dot centre line (baseline), aligned by
## opts.align ("left" default here, "center", "right"). pitch = dot spacing (m); opts.dot = dot
## size as a fraction of the pitch (default 0.72); opts.off = colour of unlit dots (default:
## none drawn); opts.o = offset along the normal. Returns the width.
static func dots(b, text: String, anchor: Vector3, normal: Vector3, pitch: float, col, opts := {}) -> float:
	var fr := _frame(normal, opts)
	var right: Vector3 = fr[0]
	var up: Vector3 = fr[1]
	var n: Vector3 = fr[2]
	var cols := dots_cols(text)
	var w := float(cols) * pitch
	var align := String(opts.get("align", "left"))
	var x0 := 0.0
	if align == "center":
		x0 = -w * 0.5
	elif align == "right":
		x0 = -w
	var hd := float(opts.get("dot", 0.72)) * pitch * 0.5
	var off = opts.get("off", null)
	var o := float(opts.get("o", 0.0))
	for c in cols:
		for r in 7:
			var on := dot_on(text, c, r)
			if not on and off == null:
				continue
			var cx := x0 + (float(c) + 0.5) * pitch
			var cy := (6.0 - float(r)) * pitch
			var p := anchor + right * cx + up * cy + n * o
			b.quad(p - right * hd - up * hd, p + right * hd - up * hd, p + right * hd + up * hd, p - right * hd + up * hd,
				col if on else off, n)
	return w
