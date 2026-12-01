extends RefCounted
## Band "crown" of the casino tower: Plan.crown_y0() .. Plan.mast_y(). The right tower of
## tower/reference/concept_exterior.png from its shoulder up (crop ~ (1330,0)-(1672,620)).
## Bottom to top, the same on all four faces:
##   flanks     at each corner a square grid of 5 x 5 piers with ROUNDED (domical) heads, running
##              from the portal roof up; the outer rows step DOWN outward like organ pipes (height
##              by min(i, j), so each face shows 5 pipes stepping down from the arch to the corner);
##              warm strips in the slots between the pipes, a warm band on the pipe beside the arch;
##   shoulder   between the flanks: a recessed panel framed by a cornice band, a plinth band and
##              jambs, with four small round-arched windows between slim pilasters;
##   niche      the tier +-HALF_NICHE: one tall round-arched niche per face, two nested reveal rings
##              standing proud, a dark back, ribs, two strips and a warm rim round the intrados;
##   fan        per face a TALL sunburst of 9 separate blades (broad flat wedges, each with its own
##              round head) splaying +-FAN_SPLAY from a hub hidden behind the arch crown, the
##              outline stepping down from the tall centre blade; a dark back plate fills the slots;
##              the lower half of every blade carries a broad amber band (LIT_HOT at the heart),
##              the upper half stays dark teal with a lighter edge; a stepped core inside;
##   lantern    a scalloped tier of round-headed stubs, the lit lantern (organ-pipe fins), cap,
##              spire, mast and a small halo.
## Axes: x east, d north (world z = -d), y up. Face frame (s, o, y): s left -> right seen from
## outside the face, o out from the face plane. Faces: 0 south (front), 1 east, 2 north, 3 west.
## The scene has no fog: colours are final screen values (shared names from tower/plan.gd).
## Every solid is closed and carries outward normals.
## LIGHT (painted, tower/paint.gd, the same model as the dock and the shaft): the stone takes a
## soft sky gradient (Plan colours at crown_y0, a step lighter toward the fan, _amb) plus the
## warm light of the crown's sources by distance and facing (_sources: the fan's blaze above each
## arch, the lit bands beside the arches, the strips between the flank pipes, the two strips in
## each niche, the lantern). Long faces are cut in rows (ROW m) so the falloff shows.

const Plan = preload("res://tower/plan.gd")
const Paint = preload("res://tower/paint.gd")

# ---- palette (shared constants in tower/plan.gd; a few derived shades) -------------------------
const WALL := Plan.WALL
const WALL_X := Plan.WALL_X
const PIER := Plan.PIER
const PIER_X := Color("#2d3d44")      # Plan.PIER, a step lighter for faces looking east / west
const DEEP := Plan.DEEP
const LIT := Plan.LIT
const LIT_HOT := Plan.LIT_HOT
const EDGE := Color("#3b474b")        # lighter edge of the fan blades' dark upper halves
const WIN_DIM := Color("#8a5834")     # shoulder windows (dim warm)
const WARM_DARK := Color("#4d3a2e")   # the scalloped tier under the lantern (ref 1590,120)
const WARM_DARK_TOP := Color("#5e432e")
const HALO := Color("#e8a865")
## the blades' light by t = position along the visible part of a blade (0 = where it clears the
## arch, 1 = its head); t < 0 lies behind the arch
## (the lower half a broad blaze of amber, the upper half warm grey going to stone at the head)
const BLADE_RAMP := [
	[-1.0, LIT_HOT],
	[0.0, LIT_HOT],
	[0.3, Color("#eda457")],
	[0.5, LIT],
	[0.66, Color("#94603a")],
	[0.82, Color("#54473c")],
	[1.0, Color("#384346")],
]

# ---- dimensions (m) -----------------------------------------------------------------------------
const FLANK_IN := 17.3                ## inner edge of the corner pier grids (just outside the arch)
const FLANK_OUT := Plan.HALF_SHOULDER + 1.0
const FLANK_N := 5
const FLANK_H := [68.0, 56.0, 46.0, 38.0, 31.0]   ## pipe tops above niche_y0, arch side -> corner
const SH_IN := Plan.HALF_SHOULDER - 1.0           ## the shoulder's recessed core
const PANEL_JAMB := 14.3
const FRAME_R := 17.0                 ## outer ring of the arch (half width = radius)
const FRAME_O := 2.5
const OPEN_R := 13.5
const REVEAL_R := 11.5
const REVEAL_O := 1.3
const ARC_SEG := 28
const FAN_N := 4                      ## blades each side of the centre one
const FAN_STEP := 4.6                 ## deg between blade axes (outer blade at 18.4 deg)
const FAN_GAP := 0.6                  ## deg of dark slot between blades
const FAN_OUTER := 0.7                ## outer blade length / centre blade length
const HUB_UP := -14.0                 ## hub height above the springing line (low, hidden: near-vertical blades)
const BLADE_O := [-1.4, 0.4]
const PLATE_O := [-3.0, -1.2]
const DOME_SEG := 7
const ROW := 3.0                      ## row height (m) of long faces, for the light's falloff
const AMB_TOP := 1.14                 ## the sky gradient: x1 at crown_y0, xAMB_TOP at the fan top
const FAN_COL := Color("#f2a24c")     ## the light the sources throw (hue)
const STRIP_COL := Color("#e99a4c")
const LANTERN_COL := Color("#f6b86a")

var b
var SRCS: Array = []
var _y0 := 0.0
var _ytop := 1.0


func build(p_b) -> void:
	b = p_b
	var y0 := Plan.crown_y0()
	var yn := Plan.niche_y0()
	var yf := Plan.fan_y0()
	var ys := yf - FRAME_R            # springing line of the arch
	_y0 = y0
	_ytop = yf + Plan.FAN_R
	_sources(yn, ys, yf)
	_shoulder(y0, yn)
	_flanks(y0, yn, ys)
	_niche_tier(yn, ys)
	var yh := ys + HUB_UP
	_fan(ys, yh, yf)
	_lantern(yh, yf)


# =====================================================================================
# face frame and helpers
# =====================================================================================

static func _n(f: int) -> Vector2:     # outward normal in plan (x, d)
	match f:
		0: return Vector2(0, -1)
		1: return Vector2(1, 0)
		2: return Vector2(0, 1)
	return Vector2(-1, 0)


## World point on face f: plane at half width e, s along (left -> right seen from outside), o out.
static func fp(f: int, e: float, s: float, o: float, y: float) -> Vector3:
	var nn := _n(f)
	var r := Vector2(-nn.y, nn.x)
	var x := r.x * s + nn.x * (e + o)
	var d := r.y * s + nn.y * (e + o)
	return Vector3(x, y, -d)


static func fn3(f: int) -> Vector3:
	var nn := _n(f)
	return Vector3(nn.x, 0, -nn.y)


static func sd3(f: int) -> Vector3:      # world direction of +s on face f
	return fp(f, 0.0, 1.0, 0.0, 0.0) - fp(f, 0.0, 0.0, 0.0, 0.0)


## The crown's warm sources (tower/paint.gd), per face.
func _sources(yn: float, ys: float, yf: float) -> void:
	SRCS = []
	var pitch := (FLANK_OUT - FLANK_IN) / float(FLANK_N)
	for f in 4:
		# the fan's blaze: a broad source over the arch crown, between the blades and the ring front
		var fan := Paint.segment(fp(f, Plan.HALF_NICHE, -9.0, 0.8, yf + 4.0), fp(f, Plan.HALF_NICHE, 9.0, 0.8, yf + 4.0), 34.0, 1.1, FAN_COL, 0.15)
		fan.d0 = 7.0
		SRCS.append(fan)
		for sg in [-1.0, 1.0]:
			# the lit band on the pipe face beside the arch: bright at its foot, weaker up
			var o_mid: float = 0.5 * (FLANK_OUT - 0.6 + Plan.HALF_NICHE + FRAME_O + 0.4) - Plan.HALF_NICHE
			var s_band: float = sg * (FLANK_IN - 0.6)
			var band := Paint.segment(fp(f, Plan.HALF_NICHE, s_band, o_mid, yn), fp(f, Plan.HALF_NICHE, s_band, o_mid, ys), 11.0, 1.0, STRIP_COL, 0.2)
			band.d0 = 2.2
			band.sb = 0.35
			SRCS.append(band)
			# the strips between the outer flank pipes
			for k in range(1, FLANK_N):
				var s: float = sg * (FLANK_IN + pitch * k)
				var hk: float = float(FLANK_H[k])
				var st := Paint.segment(fp(f, FLANK_OUT, s, 0.6, yn), fp(f, FLANK_OUT, s, 0.6, yn + hk * 0.55), 5.0, 0.6, STRIP_COL, 0.4)
				st.d0 = 1.0
				st.sb = 0.12
				SRCS.append(st)
			# the two strips inside the niche
			var ns := Paint.segment(fp(f, Plan.HALF_NICHE, sg * 3.1, 0.6, yn), fp(f, Plan.HALF_NICHE, sg * 3.1, 0.6, ys + REVEAL_R * 0.72), 8.0, 0.55, STRIP_COL, 0.4)
			ns.d0 = 1.6
			ns.sb = 0.2
			SRCS.append(ns)
	var y_fan := yf + Plan.FAN_R
	var lan := Paint.segment(Vector3(0, y_fan + 4.0, 0), Vector3(0, Plan.lantern_y1() - 8.0, 0), 22.0, 1.0, LANTERN_COL, 0.4)
	lan.d0 = Plan.HALF_LANTERN + 2.0
	SRCS.append(lan)


## The sky gradient on the stone: Plan colours at crown_y0, lighter toward the top.
func _amb(y: float) -> float:
	return lerpf(1.0, AMB_TOP, clampf((y - _y0) / (_ytop - _y0), 0.0, 1.0))


## Base colour of a stone face by its facing (north / south ns, east / west ew, up / down DEEP).
static func _face_base(n: Vector3, ns: Color, ew: Color) -> Color:
	if absf(n.y) > 0.7:
		return DEEP
	var wx := n.x * n.x
	var wz := n.z * n.z
	return ns.lerp(ew, wx / maxf(wx + wz, 1e-6))


func lit(base: Color, p: Vector3, n: Vector3) -> Color:
	return Paint.shade(base, _amb(p.y), SRCS, p, n)


func _shade_box() -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		return lit(_face_base(n, WALL, WALL_X), p, n)


func _shade_pier() -> Callable:
	return func(p: Vector3, n: Vector3) -> Color:
		return lit(_face_base(n, PIER, PIER_X), p, n)


## Axis-aligned closed box (x, y, depth d) whose four sides are cut in rows (lquad), lit stone.
func lbox(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, ns: Color, ew: Color) -> void:
	var z0 := -d0
	var z1 := -d1
	lquad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3(0, 0, -1), ns)
	lquad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3(0, 0, 1), ns)
	lquad(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(1, 0, 0), ew)
	lquad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), Vector3(-1, 0, 0), ew)
	var up := Vector3(0, 1, 0)
	var dn := Vector3(0, -1, 0)
	var t := [Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1)]
	var bt := [Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1)]
	ctri(t[0], t[1], t[2], up, lit(DEEP, t[0], up), lit(DEEP, t[1], up), lit(DEEP, t[2], up))
	ctri(t[0], t[2], t[3], up, lit(DEEP, t[0], up), lit(DEEP, t[2], up), lit(DEEP, t[3], up))
	cquad(bt[0], bt[1], bt[2], bt[3], dn, DEEP)


## A quad with per-vertex light, cut in rows of ~ROW m between its bottom (a, bq) and top (d, c).
func lquad(a: Vector3, bq: Vector3, c: Vector3, d: Vector3, n: Vector3, base: Color) -> void:
	var rows := maxi(1, int(ceil(maxf(absf(d.y - a.y), absf(c.y - bq.y)) / ROW)))
	for i in rows:
		var v0 := float(i) / rows
		var v1 := float(i + 1) / rows
		var p0 := a.lerp(d, v0)
		var p1 := bq.lerp(c, v0)
		var p2 := bq.lerp(c, v1)
		var p3 := a.lerp(d, v1)
		ctri(p0, p1, p2, n, lit(base, p0, n), lit(base, p1, n), lit(base, p2, n))
		ctri(p0, p2, p3, n, lit(base, p0, n), lit(base, p2, n), lit(base, p3, n))


## Closed prism of a polygon (s, y) on face f, between o0 and o1.
func fprism(f: int, e: float, poly: PackedVector2Array, o0: float, o1: float, shade) -> void:
	var a := PackedVector3Array()
	var c := PackedVector3Array()
	for p in poly:
		a.append(fp(f, e, p.x, o1, p.y))
		c.append(fp(f, e, p.x, o0, p.y))
	b.loft(a, c, shade)


## Axis-aligned closed box (world x, y, depth d).
func box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float, shade) -> void:
	b.box_d(minf(x0, x1), maxf(x0, x1), y0, y1, minf(d0, d1), maxf(d0, d1), shade)


## Lit quad (window shader) with an explicit outward normal.
func wquad(bl: Vector3, br: Vector3, tr: Vector3, tl: Vector3, n: Vector3, style: Dictionary) -> void:
	var col: Color = Color(style.get("color", LIT))
	col.a = 1.0
	var cu0 := Color(float(style.get("cols", 1)), float(style.get("rows", 1)), float(style.get("bar", 0.035)), float(style.get("intensity", 1.0)))
	var cu1 := Color(float(style.get("bottom_boost", 0.15)), float(style.get("frame", 0.0)), float(style.get("top_dim", 0.1)), float(style.get("mullion", 0.12)))
	b._wtri(bl, br, tr, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), n, col, cu0, cu1)
	b._wtri(bl, tr, tl, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), n, col, cu0, cu1)


## Lit strip on face f (plane e, standing o off it), s0..s1, y0..y1.
func strip(f: int, e: float, o: float, s0: float, s1: float, y0: float, y1: float, style: Dictionary) -> void:
	wquad(fp(f, e, s0, o, y0), fp(f, e, s1, o, y0), fp(f, e, s1, o, y1), fp(f, e, s0, o, y1), fn3(f), style)


## Triangle with per-vertex colours (opaque surface buffer, no lamp light).
func ctri(p0: Vector3, p1: Vector3, p2: Vector3, n: Vector3, c0: Color, c1: Color, c2: Color) -> void:
	if ((p1 - p0).cross(p2 - p0)).dot(n) > 0.0:
		var t := p1
		p1 = p2
		p2 = t
		var tc := c1
		c1 = c2
		c2 = tc
	for pc in [[p0, c0], [p1, c1], [p2, c2]]:
		var c: Color = pc[1]
		c.a = 1.0
		b.target.add_vertex(pc[0], n, c, Vector2.ZERO, Vector2(0.0, 0.0))


func cquad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, c: Color) -> void:
	ctri(p0, p1, p2, n, c, c, c)
	ctri(p0, p2, p3, n, c, c, c)


## Arc points from angle a0 to a1 (radians, 0 = +s, PI/2 = up) around (cs, cy).
static func arc(out: PackedVector2Array, cs: float, cy: float, r: float, a0: float, a1: float, segs: int) -> void:
	for i in segs + 1:
		var t := lerpf(a0, a1, float(i) / float(segs))
		out.append(Vector2(cs + r * cos(t), cy + r * sin(t)))


## A square pier (plan centre cx, cd; half width w) from y0 to y1 with a ROUNDED head: a domical
## cap (stacked shrinking squares) whose outline is a half circle seen from each of its faces.
func pipe(cx: float, cd: float, w: float, y0: float, y1: float, ns: Color, ew: Color, bottom := true) -> void:
	# the shaft without its top
	var x0 := cx - w
	var x1 := cx + w
	var z0 := -(cd - w)
	var z1 := -(cd + w)
	lquad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3(0, 0, -1), ns)
	lquad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3(0, 0, 1), ns)
	lquad(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(1, 0, 0), ew)
	lquad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), Vector3(-1, 0, 0), ew)
	if bottom:
		cquad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3(0, -1, 0), DEEP)
	# the domical head
	for k in DOME_SEG:
		var p0 := float(k) / DOME_SEG * PI * 0.5
		var p1 := float(k + 1) / DOME_SEG * PI * 0.5
		var r0 := w * cos(p0)
		var r1 := w * cos(p1)
		var h0 := y1 + w * sin(p0)
		var h1 := y1 + w * sin(p1)
		var tilt := float(k) / DOME_SEG
		# four sides: (axis, sign)
		for side in [[0, 1.0], [0, -1.0], [1, 1.0], [1, -1.0]]:
			var ax: int = side[0]
			var sg: float = side[1]
			var a: Vector3
			var bq: Vector3
			var c: Vector3
			var d: Vector3
			if ax == 0:   # +-x face
				a = Vector3(cx + sg * r0, h0, -(cd - r0))
				bq = Vector3(cx + sg * r0, h0, -(cd + r0))
				c = Vector3(cx + sg * r1, h1, -(cd + r1))
				d = Vector3(cx + sg * r1, h1, -(cd - r1))
			else:         # +-d face
				a = Vector3(cx - r0, h0, -(cd + sg * r0))
				bq = Vector3(cx + r0, h0, -(cd + sg * r0))
				c = Vector3(cx + r1, h1, -(cd + sg * r1))
				d = Vector3(cx - r1, h1, -(cd + sg * r1))
			var n := (bq - a).cross(d - a)
			if n.length_squared() < 1e-10:
				n = (c - bq).cross(a - bq)
			n = n.normalized()
			var outv := ((a + bq) * 0.5 - Vector3(cx, h0, -cd))
			if n.dot(outv) < 0.0:
				n = -n
			var base: Color = ew if ax == 0 else ns
			var col := base.lerp(DEEP, tilt * 0.45)
			ctri(a, bq, c, n, lit(col, a, n), lit(col, bq, n), lit(col, c, n))
			ctri(a, c, d, n, lit(col, a, n), lit(col, c, n), lit(col, d, n))


# =====================================================================================
# shoulder: recessed core, framed panel with arched windows between pilasters
# =====================================================================================

func _shoulder(y0: float, yn: float) -> void:
	lbox(-SH_IN, SH_IN, y0, yn, -SH_IN, SH_IN, WALL, WALL_X)
	var e := SH_IN
	var po := FLANK_OUT - SH_IN           # the frame stands flush with the flank pipes
	for f in 4:
		# cornice band, plinth band, jambs: the recessed panel's frame
		var top := PackedVector2Array([Vector2(-FLANK_IN, yn - 5.0), Vector2(FLANK_IN, yn - 5.0), Vector2(FLANK_IN, yn), Vector2(-FLANK_IN, yn)])
		fprism(f, e, top, -0.3, po, _shade_pier())
		var plinth := PackedVector2Array([Vector2(-FLANK_IN, y0), Vector2(FLANK_IN, y0), Vector2(FLANK_IN, y0 + 5.0), Vector2(-FLANK_IN, y0 + 5.0)])
		fprism(f, e, plinth, -0.3, po, _shade_pier())
		for sg in [-1.0, 1.0]:
			var j := PackedVector2Array([Vector2(sg * PANEL_JAMB, y0 + 4.9), Vector2(sg * FLANK_IN, y0 + 4.9),
				Vector2(sg * FLANK_IN, yn - 4.9), Vector2(sg * PANEL_JAMB, yn - 4.9)])
			fprism(f, e, j, -0.3, po, _shade_pier())
		# slim pilasters between the windows
		for s in [-7.0, 0.0, 7.0]:
			var pl := PackedVector2Array([Vector2(s - 0.6, y0 + 4.9), Vector2(s + 0.6, y0 + 4.9), Vector2(s + 0.6, yn - 4.9), Vector2(s - 0.6, yn - 4.9)])
			fprism(f, e, pl, -0.3, 0.9, _shade_pier())
		for s in [-10.6, -3.5, 3.5, 10.6]:
			_arched_window(f, e, s, 1.5, y0 + 11.0, y0 + 21.0)


## Arched window (painted flat warm polygon, just proud of the wall).
func _arched_window(f: int, e: float, sc: float, hw: float, y0: float, ys: float) -> void:
	var pts := PackedVector2Array([Vector2(sc + hw, y0)])
	arc(pts, sc, ys, hw, 0.0, PI, 10)
	pts.append(Vector2(sc - hw, y0))
	var p3 := PackedVector3Array()
	for p in pts:
		p3.append(fp(f, e, p.x, 0.06, p.y))
	b.poly(p3, {"all": WIN_DIM, "light": 0.0, "vmul": [y0, ys + hw, 1.2, 0.8]}, fn3(f))


# =====================================================================================
# flanks: organ-pipe pier grids at the corners
# =====================================================================================

func _flanks(y0: float, yn: float, ys: float) -> void:
	var pitch := (FLANK_OUT - FLANK_IN) / float(FLANK_N)
	var w := pitch * 0.5
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			for i in FLANK_N:
				for j in FLANK_N:
					var cx: float = sx * (FLANK_IN + pitch * (i + 0.5))
					var cd: float = sd * (FLANK_IN + pitch * (j + 0.5))
					var top: float = yn + float(FLANK_H[mini(i, j)])
					var outer := i == FLANK_N - 1 or j == FLANK_N - 1
					# hidden inner pipes start in the shoulder core
					var yb: float = y0 if outer else yn - 1.0
					pipe(cx, cd, w, yb, top, PIER, PIER_X, outer)
	# warm strips in the slots between the outer pipes (lower part), on every face
	var st := {"color": LIT, "intensity": 0.85, "bottom_boost": 0.55, "top_dim": 0.75}
	for f in 4:
		for sg in [-1.0, 1.0]:
			for k in range(1, FLANK_N):
				var s: float = sg * (FLANK_IN + pitch * k)
				var hk: float = float(FLANK_H[k])
				strip(f, FLANK_OUT, 0.04, s - 0.22, s + 0.22, yn, yn + hk * 0.55, st)
			# the warm band on the pipe face beside the arch (the reference's flank strips)
			var s0: float = sg * FLANK_IN
			# the inner side face of the outer-row pipe nearest the arch, facing the axis
			var nn := _n(f)
			var r := Vector2(-nn.y, nn.x)
			var n3: Vector3 = Vector3(r.x, 0, -r.y) * -sg
			var a := Vector3(r.x * s0 + nn.x * (FLANK_OUT - 0.6), yn, -(r.y * s0 + nn.y * (FLANK_OUT - 0.6)))
			var bb := Vector3(r.x * s0 + nn.x * (Plan.HALF_NICHE + FRAME_O + 0.4), yn, -(r.y * s0 + nn.y * (Plan.HALF_NICHE + FRAME_O + 0.4)))
			var off: Vector3 = n3 * 0.04
			wquad(a + off, bb + off, bb + off + Vector3(0, ys - yn, 0), a + off + Vector3(0, ys - yn, 0), n3,
				{"color": LIT, "intensity": 0.8, "bottom_boost": 0.5, "top_dim": 0.6})


# =====================================================================================
# niche tier: core block, nested arch rings, ribs, lit strips
# =====================================================================================

func _niche_tier(yn: float, ys: float) -> void:
	var e := Plan.HALF_NICHE
	lbox(-e, e, yn - 0.5, ys, -e, e, WALL, WALL_X)
	for f in 4:
		_arch_ring(f, e, FRAME_R, OPEN_R, yn, ys, 0.0, FRAME_O, _shade_pier())
		_arch_ring(f, e, OPEN_R + 0.4, REVEAL_R, yn, ys, 0.0, REVEAL_O, _shade_box())
		# the niche's back: a dark painted panel under the inner arch
		var back := PackedVector2Array([Vector2(REVEAL_R, yn)])
		arc(back, 0.0, ys, REVEAL_R, 0.0, PI, ARC_SEG)
		back.append(Vector2(-REVEAL_R, yn))
		var bp := PackedVector3Array()
		for p in back:
			bp.append(fp(f, e, p.x, 0.02, p.y))
		b.poly(bp, {"all": DEEP, "light": 0.0}, fn3(f))
		for s in [-7.2, -1.5, 1.5, 7.2]:
			var hw := 0.7
			var so: float = absf(s) + hw
			var top := ys + sqrt(maxf(REVEAL_R * REVEAL_R - so * so, 0.0)) - 0.8
			var poly := PackedVector2Array([Vector2(s - hw, yn), Vector2(s + hw, yn)])
			var rows := maxi(1, int(ceil((top - yn) / ROW)))
			for i in range(1, rows):
				poly.append(Vector2(s + hw, lerpf(yn, top, float(i) / rows)))
			poly.append(Vector2(s + hw, top))
			poly.append(Vector2(s - hw, top))
			for i in range(rows - 1, 0, -1):
				poly.append(Vector2(s - hw, lerpf(yn, top, float(i) / rows)))
			fprism(f, e, poly, -0.2, 0.8, _shade_pier())
		var st := {"color": LIT, "intensity": 0.85, "bottom_boost": 0.45, "top_dim": 0.6}
		for sg in [-1.0, 1.0]:
			strip(f, e, 0.05, sg * 3.1 - 0.55, sg * 3.1 + 0.55, yn, ys + REVEAL_R * 0.72, st)
		_rim(f, e, REVEAL_O + 0.04, REVEAL_R + 0.15, REVEAL_R + 1.25, yn, ys)


## The warm rim along the arch's intrados: up both sides and round the top, brighter at the foot.
func _rim(f: int, e: float, o: float, r0: float, r1: float, yn: float, ys: float) -> void:
	var nf := fn3(f)
	var hot := Color("#e0a05a")
	var cool := Color("#9a6a40")
	var yhi := ys + r1
	var cf := func(y: float) -> Color:
		return hot.lerp(cool, clampf((y - yn) / (yhi - yn), 0.0, 1.0))
	for sg in [-1.0, 1.0]:
		var a := fp(f, e, sg * r0, o, yn)
		var bq := fp(f, e, sg * r1, o, yn)
		var c := fp(f, e, sg * r1, o, ys)
		var d := fp(f, e, sg * r0, o, ys)
		ctri(a, bq, c, nf, cf.call(yn), cf.call(yn), cf.call(ys))
		ctri(a, c, d, nf, cf.call(yn), cf.call(ys), cf.call(ys))
	for i in ARC_SEG:
		var t0 := PI * float(i) / float(ARC_SEG)
		var t1 := PI * float(i + 1) / float(ARC_SEG)
		var p00 := Vector2(r0 * cos(t0), ys + r0 * sin(t0))
		var p01 := Vector2(r1 * cos(t0), ys + r1 * sin(t0))
		var p10 := Vector2(r0 * cos(t1), ys + r0 * sin(t1))
		var p11 := Vector2(r1 * cos(t1), ys + r1 * sin(t1))
		var w00 := fp(f, e, p00.x, o, p00.y)
		var w01 := fp(f, e, p01.x, o, p01.y)
		var w10 := fp(f, e, p10.x, o, p10.y)
		var w11 := fp(f, e, p11.x, o, p11.y)
		ctri(w00, w01, w11, nf, cf.call(p00.y), cf.call(p01.y), cf.call(p11.y))
		ctri(w00, w11, w10, nf, cf.call(p00.y), cf.call(p11.y), cf.call(p10.y))


## One arch ring on face f: outer radius ro (= half width), opening radius ri, springing at ys,
## standing on y0, between o0 and o1. Two closed halves (left, right).
func _arch_ring(f: int, e: float, ro: float, ri: float, y0: float, ys: float, o0: float, o1: float, shade) -> void:
	for side in [-1.0, 1.0]:
		var poly := PackedVector2Array([Vector2(side * ri, y0), Vector2(side * ro, y0)])
		# the straight legs in rows, so the light's falloff shows on the long sides
		var rows := maxi(1, int(ceil((ys - y0) / ROW)))
		for i in range(1, rows):
			poly.append(Vector2(side * ro, lerpf(y0, ys, float(i) / rows)))
		var a_out0 := 0.0 if side > 0.0 else PI
		var outer := PackedVector2Array()
		arc(outer, 0.0, ys, ro, a_out0, PI * 0.5, ARC_SEG / 2)
		poly.append_array(outer)
		var inner := PackedVector2Array()
		arc(inner, 0.0, ys, ri, PI * 0.5, a_out0, ARC_SEG / 2)
		poly.append_array(inner)
		for i in range(rows - 1, 0, -1):
			poly.append(Vector2(side * ri, lerpf(y0, ys, float(i) / rows)))
		fprism(f, e, poly, o0, o1, shade)


# =====================================================================================
# sunburst fan: separate tall blades with round heads, a dark back plate, a stepped core
# =====================================================================================

static func _dir(th: float) -> Vector2:      # angle from vertical, + toward +s
	return Vector2(sin(th), cos(th))


## Blade i (-FAN_N..FAN_N): [axis angle, length from the hub, half angle].
func _blade_spec(i: int, l0: float) -> Array:
	var th := deg_to_rad(FAN_STEP * i)
	var k := pow(absf(float(i)) / float(FAN_N), 1.5)
	var l := l0 * (1.0 - (1.0 - FAN_OUTER) * k)
	var ha := deg_to_rad((FAN_STEP - FAN_GAP) * 0.5)
	return [th, l, ha]


func _fan(ys: float, yh: float, yf: float) -> void:
	var e := Plan.HALF_NICHE
	var l0 := yf + Plan.FAN_R - yh
	var hub := Vector2(0.0, yh)
	for f in 4:
		# back plate: through the blades' head centres, closed along the springing line
		var plate := PackedVector2Array([Vector2(FLANK_IN + 0.2, ys)])
		for i in range(FAN_N, -FAN_N - 1, -1):
			var sp := _blade_spec(i, l0)
			var c: float = float(sp[1]) / (1.0 + sin(float(sp[2])))
			plate.append(hub + _dir(float(sp[0])) * c)
		plate.append(Vector2(-FLANK_IN - 0.2, ys))
		fprism(f, e, plate, PLATE_O[0], PLATE_O[1], {"all": DEEP})
		for i in range(-FAN_N, FAN_N + 1):
			_blade(f, e, hub, _blade_spec(i, l0))
	# the stepped core inside the four fans (hidden behind them from every side)
	var core := [[12.0, yh + 40.0], [7.0, yh + 54.0]]
	for c in core:
		var hw: float = c[0]
		box(-hw, hw, ys, float(c[1]), -hw, hw, _shade_box())
	# a lid over the hollow behind the plates, just above the niche top
	box(-e + 3.2, e - 3.2, ys, ys + 2.0, -e + 3.2, e - 3.2, _shade_box())


## Where a blade's axis clears the arch frame's round top (distance from the hub).
static func _clear_r(th: float, hub_up: float, rad: float) -> float:
	var c := cos(th)
	return -hub_up * c + sqrt(hub_up * hub_up * c * c + rad * rad - hub_up * hub_up)


static func _blade_col(r: float, rv: float, l: float, u: float) -> Color:
	var t := (r - rv) / maxf(l - rv, 0.1)
	var c: Color = BLADE_RAMP[BLADE_RAMP.size() - 1][1]
	for k in range(1, BLADE_RAMP.size()):
		var k1: float = BLADE_RAMP[k][0]
		if t <= k1:
			var k0: float = BLADE_RAMP[k - 1][0]
			c = (BLADE_RAMP[k - 1][1] as Color).lerp(BLADE_RAMP[k][1], clampf((t - k0) / maxf(k1 - k0, 1e-5), 0.0, 1.0))
			break
	if absf(u) > 0.99 and t > 0.5:
		c = c.lerp(EDGE, clampf((t - 0.5) / 0.2, 0.0, 1.0))
	return c


func _blade(f: int, e: float, hub: Vector2, sp: Array) -> void:
	var th: float = sp[0]
	var l: float = sp[1]
	var ha: float = sp[2]
	var c := l / (1.0 + sin(ha))         # head centre (distance from the hub)
	var rr := c * sin(ha)                # head radius
	var rt := c * cos(ha)                # tangent points along the edges
	var r0 := _clear_r(th - ha, HUB_UP, OPEN_R + 1.0)
	var rv := _clear_r(th, HUB_UP, FRAME_R)
	var da := _dir(th - ha)
	var db := _dir(th + ha)
	var cen := hub + _dir(th) * c
	# outline (convex): edge A up, head arc, edge B down
	var outl := PackedVector2Array([hub + da * r0, hub + da * rt])
	var arcp := PackedVector2Array()
	var segs := 10
	for k in range(1, segs):
		var phi: float = lerpf(th - ha - PI * 0.5, th + ha + PI * 0.5, float(k) / segs)
		arcp.append(cen + _dir(phi) * rr)
	outl.append_array(arcp)
	outl.append(hub + db * rt)
	outl.append(hub + db * r0)
	var o0: float = BLADE_O[0]
	var o1: float = BLADE_O[1]
	var nf := fn3(f)
	# front: rows along the blade, three columns (two edge columns carry the lighter edge)
	var rows := [r0, rv - 2.0, rv, rv + (rt - rv) * 0.2, rv + (rt - rv) * 0.4, rv + (rt - rv) * 0.55,
		rv + (rt - rv) * 0.7, rv + (rt - rv) * 0.85, rt]
	var us := [-1.0, -0.8, 0.8, 1.0]
	var prev: Array = []
	var prev_c: Array = []
	for r in rows:
		var rr_: float = maxf(float(r), r0)
		var pa := hub + da * rr_
		var pb := hub + db * rr_
		var pts: Array = []
		var cols: Array = []
		for u in us:
			var q: Vector2 = pa.lerp(pb, (float(u) + 1.0) * 0.5)
			pts.append(fp(f, e, q.x, o1, q.y))
			cols.append(_blade_col(rr_, rv, l, float(u)))
		if not prev.is_empty():
			for k in us.size() - 1:
				ctri(prev[k], prev[k + 1], pts[k + 1], nf, prev_c[k], prev_c[k + 1], cols[k + 1])
				ctri(prev[k], pts[k + 1], pts[k], nf, prev_c[k], cols[k + 1], cols[k])
		prev = pts
		prev_c = cols
	# head: fan from its centre over the last row and the arc
	var wc := fp(f, e, cen.x, o1, cen.y)
	var cc := _blade_col(c, rv, l, 0.0)
	var ring: Array = [prev[1], prev[0]]
	var ring_c: Array = [prev_c[1], prev_c[0]]
	for p in arcp:
		ring.append(fp(f, e, p.x, o1, p.y))
		ring_c.append(_blade_col(l, rv, l, 0.0))
	ring.append(prev[3])
	ring_c.append(prev_c[3])
	ring.append(prev[2])
	ring_c.append(prev_c[2])
	ring.append(prev[1])
	ring_c.append(prev_c[1])
	for k in ring.size() - 1:
		ctri(wc, ring[k], ring[k + 1], nf, cc, ring_c[k], ring_c[k + 1])
	# back and sides
	var bp := PackedVector3Array()
	for p in outl:
		bp.append(fp(f, e, p.x, o0, p.y))
	b.poly(bp, {"all": DEEP, "light": 0.0}, -nf)
	var sdv := sd3(f)
	var ctr := Vector2.ZERO
	for p in outl:
		ctr += p
	ctr /= float(outl.size())
	for k in outl.size():
		var p0: Vector2 = outl[k]
		var p1: Vector2 = outl[(k + 1) % outl.size()]
		var dv := p1 - p0
		if dv.length_squared() < 1e-8:
			continue
		var n2 := Vector2(-dv.y, dv.x).normalized()
		if n2.dot((p0 + p1) * 0.5 - ctr) < 0.0:
			n2 = -n2
		var nw := (sdv * n2.x + Vector3.UP * n2.y).normalized()
		var col: Color = DEEP if n2.y > 0.5 else (WALL_X if f % 2 == 0 else WALL)
		var m := maxi(1, int(ceil(dv.length() / ROW)))
		for q in m:
			var qa := p0.lerp(p1, float(q) / m)
			var qb := p0.lerp(p1, float(q + 1) / m)
			var w0 := fp(f, e, qa.x, o1, qa.y)
			var w1 := fp(f, e, qb.x, o1, qb.y)
			var w2 := fp(f, e, qb.x, o0, qb.y)
			var w3 := fp(f, e, qa.x, o0, qa.y)
			ctri(w0, w1, w2, nw, lit(col, w0, nw), lit(col, w1, nw), lit(col, w2, nw))
			ctri(w0, w2, w3, nw, lit(col, w0, nw), lit(col, w2, nw), lit(col, w3, nw))


# =====================================================================================
# lantern: scalloped tier, lit fins, cap, mast, halo
# =====================================================================================

func _lantern(yh: float, yf: float) -> void:
	var y_fan := yf + Plan.FAN_R
	var y1 := Plan.lantern_y1()
	var hw := Plan.HALF_LANTERN
	# the scalloped tier: 5 x 5 round-headed stubs, taller toward the middle
	var t0 := yh + 54.0                  # starts hidden behind the fans
	var sw := 1.5
	for i in range(-2, 3):
		for j in range(-2, 3):
			var ring := maxi(absi(i), absi(j))
			var top := y_fan + 3.5 - 1.6 * float(ring)
			pipe(float(i) * 3.0, float(j) * 3.0, sw, t0, top, WARM_DARK, WARM_DARK_TOP, false)
	var lb1 := y_fan + 3.5
	var lt := y1 - 7.0
	box(-hw, hw, lb1 - 0.5, lt, -hw, hw, _shade_box())
	var lit := {"all": LIT_HOT, "top": WIN_DIM, "bottom": DEEP, "light": 0.0,
		"vgrad": [lb1, lt + 3.0, LIT_HOT, Color("#d4843a"), 1.0]}
	for f in 4:
		for fin in [[0.0, 1.5, lt + 2.6], [-3.0, 0.75, lt + 0.6], [3.0, 0.75, lt + 0.6]]:
			var sc: float = fin[0]
			var r: float = fin[1]
			var top: float = fin[2]
			var pts := PackedVector2Array([Vector2(sc - r, lb1), Vector2(sc + r, lb1)])
			arc(pts, sc, top - r, r, 0.0, PI, 12)
			fprism(f, hw, pts, -0.3, 0.7, lit)
	for sx in [-1.0, 1.0]:
		for sd in [-1.0, 1.0]:
			box(sx * (hw - 0.6), sx * (hw + 0.6), lb1 - 0.5, lt, sd * (hw - 0.6), sd * (hw + 0.6), _shade_pier())
	box(-hw + 0.8, hw - 0.8, lt - 0.2, lt + 1.6, -hw + 0.8, hw - 0.8, _shade_pier())
	box(-hw + 2.4, hw - 2.4, lt + 1.6, lt + 4.0, -hw + 2.4, hw - 2.4, _shade_pier())
	b.spire(0.0, 0.0, lt + 4.0, hw - 2.6, y1, _shade_pier())
	box(-0.35, 0.35, y1 - 1.0, Plan.mast_y(), -0.35, 0.35, _shade_pier())
	_halo(Vector3(0.0, 0.5 * (lb1 + lt), 0.0), 13.0, HALO, 0.45)
	# a wide soft second halo: the lantern's glow in the air round it
	_halo(Vector3(0.0, 0.5 * (lb1 + lt) - 2.0, 0.0), 32.0, HALO, 0.16)


func _halo(pos: Vector3, radius: float, col: Color, inten: float) -> void:
	b.glow(pos, radius, col, inten, 2.2, 0.6, 1.0, 1.0)
	var c := col
	c.a = 1.0
	var cu0 := Color(inten, 1.0, 2.2, 0.6)
	var right := Vector3(0, 0, radius)
	var up := Vector3(0, radius, 0)
	var qa := pos - right - up
	var qb := pos + right - up
	var qc := pos + right + up
	var qd := pos - right + up
	var n := Vector3(1, 0, 0)
	for t in [[qa, qb, qc, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], [qa, qc, qd, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]]:
		b.glowbuf.add_vertex(t[0], n, c, t[3], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[1], n, c, t[4], Vector2.ZERO, cu0)
		b.glowbuf.add_vertex(t[2], n, c, t[5], Vector2.ZERO, cu0)
