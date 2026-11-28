extends RefCounted
## SLOTS: the tall ornate slot machines by the east piers (concept u 1490..1610, v 494..668),
## and a third in the same style at the hall end of the row (where the gambler plays).
##
## Each machine is a few closed prisms in flat tones: a base cabinet on a plinth, a shelf with
## a sloped button deck, a sloped front with the lit amber reel window, an arched crown with a
## lit amber panel (barrel roof), a lever with a knob on its side, a small finial. No chrome.
##
## Measured on the concept (px -> m at d 38: 68 px per m):
##   * fronts are turned TURN = 50 deg from the camera toward the hall's center: the base front
##     is 38 px wide and the side 33 px, and the crown (set back 0.22 m) starts 9.4 px further
##     right than the base; that fits a cabinet 0.70 wide x 0.77 deep
##   * right machine: base front (1537, 661) .. (1575, 664) -> front edge center (7.11, d 37.9)
##   * left machine: 46 px further left -> 0.85 m along the row (a 0.15 m gap between cabinets)
##   * heights: plinth 0.07, base to 0.82, shelf to 0.97, deck to 1.17, reel window 1.23..1.66,
##     crown from 1.72, top of the arch 2.235, finial to 2.43
##
## Machine-local coordinates: a = along the row (+a is the side the camera sees), y = up,
## s = back from the base's front plane.

const K = preload("res://casino/regions/kit.gd")

const TURN := 50.0
const W := 0.70
const D := 0.77
const STEP := 0.85
const COUNT := 3
## front edge center of the concept's right machine: world (x, z)
const O_RIGHT := Vector3(7.11, 0.0, -37.9)

# flat tones, sampled on the concept
const BODY_F := "#181d22"      ## base cabinet front (1510, 630)
const BODY_S := "#0d1318"      ## the side the camera sees (1597, 620)
const BODY_T := "#10161b"
const UPPER_F := "#11171c"     ## sloped front and crown front around the lit panels (1545, 540)
const APRON := "#2a2523"       ## shelf front, warmed by the screen above (1505, 600)
const DECK := "#1f1b1e"        ## (1508, 586)
const TRIM := "#4b3628"        ## frames (1521, 511), (1536, 525)
const TRIM_LO := "#3a2a21"     ## (1510, 654), (1521, 541)
const EDGE := "#7a5030"        ## the lit edge of the shelf
const KNOB := "#8f522a"        ## finial (1528, 498)
const REEL_TOP := "#e2954f"    ## reel window (1518, 553) .. (1568, 572)
const REEL_BOT := "#f6a24e"
const CROWN_TOP := "#b16431"   ## crown panel (1522, 520) .. (1516, 528)
const CROWN_BOT := "#d58540"
const MARK := "#6a3f22"

# the sloped front, as (s, y) at its foot and head
const SL0 := Vector2(0.06, 1.17)
const SL1 := Vector2(0.22, 1.72)
const Y_BASE := 0.82          ## top of the base cabinet
const Y_SHELF := 0.97         ## top of the shelf's front


## the machines' local frames, right to left as the entry camera sees them:
## [{o: front edge center on the floor, w: unit along the row, n: unit front normal}]
static func frames() -> Array:
	var t: float = deg_to_rad(TURN)
	var w := Vector3(cos(t), 0.0, sin(t))
	var n := Vector3(-sin(t), 0.0, cos(t))
	var out: Array = []
	for i in COUNT:
		out.append({"o": O_RIGHT - w * STEP * i, "w": w, "n": n})
	return out


## local (a, y, s) -> world
static func lp(m: Dictionary, a: float, y: float, s: float) -> Vector3:
	return m.o + m.w * a + Vector3(0.0, y, 0.0) - m.n * s


static func _ln(m: Dictionary, v: Vector3) -> Vector3:
	return (m.w * v.x + Vector3(0.0, v.y, 0.0) - m.n * v.z).normalized()


func build(b) -> void:
	K.begin(b)
	for m in frames():
		_machine(b, m)


func _machine(b, m: Dictionary) -> void:
	var hw: float = W * 0.5
	# plinth and base cabinet
	_box(b, m, -hw - 0.012, hw + 0.012, 0.0, 0.07, -0.012, D + 0.012, "#0c1116", "#090e12", "#12181d")
	_box(b, m, -hw, hw, 0.07, Y_BASE, 0.0, D, BODY_F, BODY_S, BODY_T)
	# the base door: a thin lighter outline, a short pull, the warm line along the foot
	_rect_f(b, m, -0.25, 0.25, 0.20, 0.74, -0.004, "#14191e")
	_rect_f(b, m, -0.25, 0.25, 0.728, 0.74, -0.006, "#2a2422")
	_rect_f(b, m, -0.13, 0.13, 0.66, 0.672, -0.006, "#2c2624")
	_rect_f(b, m, -hw, hw, 0.075, 0.105, -0.004, TRIM_LO)
	# shelf + sloped deck + sloped front: one side profile (s, y) swept across the cabinet
	var prof := [Vector2(-0.10, Y_BASE), Vector2(-0.10, Y_SHELF), SL0, SL1, Vector2(D, SL1.y), Vector2(D, Y_BASE)]
	_prism_a(b, m, prof, -hw, hw, [APRON, DECK, UPPER_F, BODY_T, BODY_S, "#0a0f13"], BODY_S)
	# the lit upper edge of the shelf, and the buttons on the deck
	_rect_f(b, m, -hw, hw, Y_SHELF - 0.022, Y_SHELF, -0.104, EDGE)
	for i in 4:
		var a: float = -0.20 + 0.133 * i
		_on_plane(b, m, Vector2(-0.10, Y_SHELF), SL0, a - 0.032, a + 0.032, 0.42, 0.60, "#a56b3c")
	# the reel window on the sloped front: frame, lit panes, dark mullions (3 reels, 2 rows)
	_on_plane(b, m, SL0, SL1, -0.28, 0.28, 0.04, 0.93, TRIM, 0.004)
	_on_plane(b, m, SL0, SL1, -0.25, 0.25, 0.10, 0.89, K.SG(REEL_TOP, REEL_BOT, 1.66, 1.23), 0.008)
	for a in [-0.083, 0.083]:
		_on_plane(b, m, SL0, SL1, a - 0.006, a + 0.006, 0.10, 0.89, "#c07c42", 0.011)
	_on_plane(b, m, SL0, SL1, -0.25, 0.25, 0.487, 0.503, "#c07c42", 0.011)
	# crown: an arched front swept back as a barrel roof
	var y_sp := 1.925
	var chw := 0.31
	var s_c: float = SL1.x
	var outer: Array = _arch(chw, SL1.y, y_sp, 14)
	_prism_s(b, m, outer, s_c, D, UPPER_F, BODY_S, BODY_T)
	# its frame (a thin arched band) and the lit panel with a small dark emblem
	var inner: Array = _arch(chw - 0.04, SL1.y + 0.04, y_sp, 14)
	for i in range(outer.size() - 1):
		_poly_s(b, m, [outer[i], outer[i + 1], inner[i + 1], inner[i]], s_c - 0.004, TRIM)
	_poly_s(b, m, [outer[0], inner[0], inner[inner.size() - 1], outer[outer.size() - 1]], s_c - 0.004, TRIM)
	_poly_s(b, m, _arch(0.235, 1.82, y_sp, 14), s_c - 0.008, K.SG(CROWN_TOP, CROWN_BOT, 2.16, 1.82))
	_poly_s(b, m, [Vector2(-0.008, 1.96), Vector2(0.008, 1.96), Vector2(0.008, 2.12), Vector2(-0.008, 2.12)], s_c - 0.011, MARK)
	_poly_s(b, m, [Vector2(-0.055, 1.90), Vector2(0.055, 1.90), Vector2(0.055, 2.02), Vector2(0.042, 2.02), Vector2(0.042, 1.913),
		Vector2(-0.042, 1.913), Vector2(-0.042, 2.02), Vector2(-0.055, 2.02)], s_c - 0.011, MARK)
	# the band under the crown
	_rect_f(b, m, -chw, chw, SL1.y, SL1.y + 0.035, s_c - 0.006, TRIM_LO)
	# finial: a short stem and a small knob on the roof
	_box(b, m, -0.015, 0.015, 2.21, 2.35, 0.365, 0.395, "#7c4d30", "#5e3a25", "#7c4d30")
	_ball(b, lp(m, 0.0, 2.385, 0.38), 0.045, KNOB)
	# lever on the side the camera sees: a pivot plate, a thin rod leaning back, a knob
	_prism_a(b, m, _disc2(Vector2(0.42, 1.06), 0.05, 8), hw, hw + 0.02, ["#2a211d"], "#2a211d")
	b.beam(lp(m, hw + 0.035, 1.06, 0.42), lp(m, hw + 0.035, 1.56, 0.52), 0.024, 0.024, K.S("#352a22"))
	_ball(b, lp(m, hw + 0.04, 1.60, 0.53), 0.05, "#5a3d28")
	# painted light: a small tight halo on the reel window
	b.glow(lp(m, 0.0, 1.45, 0.10), 0.45, K.AMBER_HOT, 0.10, 2.2, 0.0)


# ---- local-space primitives (machine frame m) ----

func _shade(c):
	return c if c is Dictionary else K.S(c)


## a polygon from local points (a, y, s) with the local outward normal nl
func _face(b, m: Dictionary, pts: Array, nl: Vector3, col) -> void:
	var w := PackedVector3Array()
	for q in pts:
		w.append(lp(m, q.x, q.y, q.z))
	b.poly(w, _shade(col), _ln(m, nl))


## a closed box; cf front / back, cs the two sides, ct top
func _box(b, m: Dictionary, a0: float, a1: float, y0: float, y1: float, s0: float, s1: float, cf, cs, ct) -> void:
	_face(b, m, [Vector3(a0, y0, s0), Vector3(a1, y0, s0), Vector3(a1, y1, s0), Vector3(a0, y1, s0)], Vector3(0, 0, -1), cf)
	_face(b, m, [Vector3(a0, y0, s1), Vector3(a1, y0, s1), Vector3(a1, y1, s1), Vector3(a0, y1, s1)], Vector3(0, 0, 1), cs)
	_face(b, m, [Vector3(a1, y0, s0), Vector3(a1, y0, s1), Vector3(a1, y1, s1), Vector3(a1, y1, s0)], Vector3(1, 0, 0), cs)
	_face(b, m, [Vector3(a0, y0, s0), Vector3(a0, y0, s1), Vector3(a0, y1, s1), Vector3(a0, y1, s0)], Vector3(-1, 0, 0), cs)
	_face(b, m, [Vector3(a0, y1, s0), Vector3(a1, y1, s0), Vector3(a1, y1, s1), Vector3(a0, y1, s1)], Vector3(0, 1, 0), ct)


## a flat rect on a frontal plane of the machine (s = const), facing front
func _rect_f(b, m: Dictionary, a0: float, a1: float, y0: float, y1: float, s: float, col) -> void:
	_face(b, m, [Vector3(a0, y0, s), Vector3(a1, y0, s), Vector3(a1, y1, s), Vector3(a0, y1, s)], Vector3(0, 0, -1), col)


## a polygon (a, y) on a frontal plane s = const, facing front
func _poly_s(b, m: Dictionary, outline: Array, s: float, col) -> void:
	var pts: Array = []
	for q in outline:
		pts.append(Vector3(q.x, q.y, s))
	_face(b, m, pts, Vector3(0, 0, -1), col)


## a rect lying on the sloped plane through the side-profile points p0 -> p1 (s, y): from a0
## to a1 across, from t0 to t1 up the slope, lifted off the surface
func _on_plane(b, m: Dictionary, p0: Vector2, p1: Vector2, a0: float, a1: float, t0: float, t1: float, col, lift: float = 0.004) -> void:
	var e: Vector2 = (p1 - p0).normalized()
	var nn := Vector2(-e.y, e.x)          # (s, y): toward the front and up
	var q0: Vector2 = p0.lerp(p1, t0) + nn * lift
	var q1: Vector2 = p0.lerp(p1, t1) + nn * lift
	_face(b, m, [Vector3(a0, q0.y, q0.x), Vector3(a1, q0.y, q0.x), Vector3(a1, q1.y, q1.x), Vector3(a0, q1.y, q1.x)], Vector3(0.0, nn.y, nn.x), col)


## a side profile (s, y) swept from a0 to a1; cols = one color per profile edge (the last one
## repeats), c_cap = the two end caps
func _prism_a(b, m: Dictionary, prof: Array, a0: float, a1: float, cols: Array, c_cap) -> void:
	var c := Vector2.ZERO
	for q in prof:
		c += q
	c /= float(prof.size())
	for i in prof.size():
		var p: Vector2 = prof[i]
		var q: Vector2 = prof[(i + 1) % prof.size()]
		var nn := Vector2(q.y - p.y, -(q.x - p.x)).normalized()
		if nn.dot((p + q) * 0.5 - c) < 0.0:
			nn = -nn
		_face(b, m, [Vector3(a0, p.y, p.x), Vector3(a1, p.y, p.x), Vector3(a1, q.y, q.x), Vector3(a0, q.y, q.x)], Vector3(0.0, nn.y, nn.x), cols[mini(i, cols.size() - 1)])
	var lo: Array = []
	var hi: Array = []
	for q in prof:
		lo.append(Vector3(a0, q.y, q.x))
		hi.append(Vector3(a1, q.y, q.x))
	_face(b, m, lo, Vector3(-1, 0, 0), c_cap)
	_face(b, m, hi, Vector3(1, 0, 0), c_cap)


## a frontal outline (a, y) swept back from s0 to s1; cf = front cap, cs = sides and back,
## ct = the faces that look up
func _prism_s(b, m: Dictionary, outline: Array, s0: float, s1: float, cf, cs, ct) -> void:
	var c := Vector2.ZERO
	for q in outline:
		c += q
	c /= float(outline.size())
	var f: Array = []
	var bk: Array = []
	for q in outline:
		f.append(Vector3(q.x, q.y, s0))
		bk.append(Vector3(q.x, q.y, s1))
	_face(b, m, f, Vector3(0, 0, -1), cf)
	_face(b, m, bk, Vector3(0, 0, 1), cs)
	for i in outline.size():
		var p: Vector2 = outline[i]
		var q: Vector2 = outline[(i + 1) % outline.size()]
		var nn := Vector2(q.y - p.y, -(q.x - p.x)).normalized()
		if nn.dot((p + q) * 0.5 - c) < 0.0:
			nn = -nn
		_face(b, m, [Vector3(p.x, p.y, s0), Vector3(q.x, q.y, s0), Vector3(q.x, q.y, s1), Vector3(p.x, p.y, s1)], Vector3(nn.x, nn.y, 0.0),
			ct if nn.y > 0.75 else cs)


## arched outline (a, y): a rect from y0 to the spring line with a semicircle on top
static func _arch(hw: float, y0: float, y_sp: float, n: int) -> Array:
	var out: Array = [Vector2(-hw, y0), Vector2(-hw, y_sp)]
	for k in range(1, n):
		var ang: float = PI - PI * float(k) / n
		out.append(Vector2(hw * cos(ang), y_sp + hw * sin(ang)))
	out.append(Vector2(hw, y_sp))
	out.append(Vector2(hw, y0))
	return out


## a small ball in one flat tone (it reads as a disc from everywhere): 3 bands of 8 facets
func _ball(b, c: Vector3, r: float, col) -> void:
	var rings: Array = []
	for lat in [-60.0, -20.0, 20.0, 60.0]:
		var ring := PackedVector3Array()
		var rr: float = r * cos(deg_to_rad(lat))
		for k in 8:
			var ang: float = TAU * float(k) / 8.0
			ring.append(c + Vector3(cos(ang) * rr, r * sin(deg_to_rad(lat)), sin(ang) * rr))
		rings.append(ring)
	for i in range(rings.size() - 1):
		b.loft(rings[i + 1], rings[i], K.S(col), false)
	b.poly(rings[0], K.S(col), Vector3.DOWN)
	b.poly(rings[rings.size() - 1], K.S(col), Vector3.UP)


## a small disc as an outline (a, y)
static func _disc(c: Vector2, r: float, n: int) -> Array:
	var out: Array = []
	for k in n:
		var ang: float = TAU * float(k) / n
		out.append(c + Vector2(cos(ang), sin(ang)) * r)
	return out


## a small disc as a side profile (s, y)
static func _disc2(c: Vector2, r: float, n: int) -> Array:
	return _disc(c, r, n)
