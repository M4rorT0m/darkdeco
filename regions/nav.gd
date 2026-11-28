extends RefCounted
## NAV - invisible gameplay colliders (built last): every walkable floor as a StaticBody,
## railings and building walls as blocking boxes, plus end caps so nobody walks out of the
## fixed camera's frame. Nothing here is drawn (run with `--nav-debug` to see the colliders
## as magenta overlays).
##
## Walkable areas (sources: WORLD_PLAN + the region scripts / their anchors):
##   main walkway   y 0, x edge_x(d) .. wall (x 22.9 / 23.6 / 23.8), d 15 .. 77  (walkway.gd)
##   left bridge    y 0, x -14.4 .. 14.8, d 57.8 .. 63.4; enters the junction at d 61.7 .. 63.4,
##                  past the walkway's last railing post (u 770.5)
##   stair base     y 0, x 14.6 .. 17.1, d 77 .. 90 (junction.gd)
##   stairs         ramp x 17.0 -> 24.3, y 0 -> 5.85, d 76.1 .. 89.8 (anchor "stairs_ramp")
##   landing        y ~5.85, x 24.3 .. view ray u 913, d 75.9 .. 90 (anchor "landing_poly")
##   gallery        the junction's raised "upper walkway" ramp, bilinear patch
##                  "upper_walkway_quad" (near edge d 64.5 .. 74, back edge d 87), reached from
##                  the plaza by the hidden access ramp "upper_walkway_access"

const Builder = preload("res://scripts/builder.gd")

# walkway floor near edge = concept line v = FE_M u + FE_C (regions/walkway.gd FE; the
# painter's edge is slightly skewed: x 14.97 at d 57.6 .. 16.2 at d 19)
const FE_M := 0.30959
const FE_C := 285.72
const RAIL_OFF := 0.03           # walkway posts sit just outside the trim
const D_RAIL_FAR := 61.7         # last (farthest) walkway railing post, concept u 770.5
const D_WALK_NEAR := 15.0
const D_PLATFORM_END := 77.0     # walkway.gd D_BACK: the upper walkway takes over here
const X_PLATFORM_L := 14.8       # chasm edge of the junction platform

# building walls along the walkway (faces -X): right_upper WALK x 22.9 (shop front x 23),
# LOWW x 23.6 under the cantilever (frontal pier face d 54.7), junction podium x 23.8
const WALLS := [[22.9, 15.0, 54.7], [23.6, 54.7, 61.0], [23.8, 61.0, 75.9]]

# junction (regions/junction.gd) fallbacks if its anchors are missing
const J_DN := 75.9               # stairs near face / landing front
const J_DF := 90.0               # stairs far side / landing back wall
const J_X0 := 17.1               # first riser
const J_X_STRINGER := 18.2       # the closed near stringer starts here
const J_X_TOP := 24.3            # landing nosing
const J_H := 5.85                # landing height
const J_RAY_K := 0.383           # landing's right side runs along the view ray u 913
const J_BASE_X := 14.6           # stair base chasm edge (d 77 .. 90)
const GALLERY_FALLBACK := [Vector3(12.126, 1.091, -64.5), Vector3(16.356, 1.691, -87.0),
	Vector3(4.437, 4.147, -87.0), Vector3(3.774, 3.505, -74.0)]
const ACCESS_FALLBACK := [Vector3(16.4, 0.0, -72.0), Vector3(13.6, 1.3, -72.4)]
## the gallery runs on behind the chasm towers (u 581); stop walkers at u 604
const GALLERY_CAP_U := 604.0

const BRIDGE_X0 := -14.4
const BRIDGE_X1 := 14.8
const BRIDGE_D0 := 57.8          # near edge (v 530)
const BRIDGE_D1 := 63.4          # far edge (v 522)
## left end cap: the left building hides x < -14.8 at the bridge (u ~ 283); keep the
## walker's whole body visible
const BRIDGE_CAP_X := -13.6

## right edge building (regions/right_edge.gd): its left wall follows the view ray through
## u = 1399.6, i.e. the building fills x >= K_RIGHT * d for d >= 16.2
const K_RIGHT := 0.8696

const RAIL_H := 1.3              # blocking height of railings (a capsule cannot step over)
const WALL_H := 4.0
const FLOOR_T := 0.5

var b
var _debug := false
var _boxes: Array = []           # [center, size, basis] for the debug overlay


func build(builder) -> void:
	b = builder
	_debug = OS.get_cmdline_user_args().has("--nav-debug")
	var anchors: Dictionary = b.registry.get("anchors", {})
	_walkway()
	_left_bridge()
	_junction_plaza(anchors)
	_gallery(anchors)
	_stairs_and_landing(anchors)
	if _debug:
		_draw_debug()


# =====================================================================================
# helpers
# =====================================================================================

## walkway floor edge x at depth d (y = 0)
static func edge_x(d: float) -> float:
	var k: float = 530.0 * FE_M + FE_C - 440.0
	return (5200.0 - k * d) / (1000.0 * FE_M)


## world point from plan coordinates (x, depth) and height
static func W(x: float, d: float, y: float = 0.0) -> Vector3:
	return Vector3(x, y, -d)


func _box(center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	b.solid_box(center, size, basis)
	_boxes.append([center, size, basis])


## static trimesh collider (walkable sloped floors)
func _trimesh(tris: PackedVector3Array) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(tris)
	cs.shape = sh
	body.add_child(cs)
	b.root.add_child(body)
	if _debug:
		for i in range(0, tris.size(), 3):
			b.overlay_poly(PackedVector3Array([tris[i], tris[i + 1], tris[i + 2]]), ["#00ffff60", "#00ffff60", "#00ffff60"], 1.0, 0.0)


## blocking wall standing on the (possibly sloped) 3D segment a -> c, height h above it
func _wall3(a: Vector3, c: Vector3, h: float, thick: float, outward: float) -> void:
	var dirv: Vector3 = c - a
	var length: float = dirv.length()
	if length < 1e-4:
		return
	var fwd: Vector3 = dirv / length
	var up: Vector3 = (Vector3.UP - fwd * fwd.dot(Vector3.UP)).normalized()
	var side: Vector3 = up.cross(fwd).normalized()
	var center: Vector3 = (a + c) * 0.5 + up * (h * 0.5 - 0.2) + side * (thick * 0.5 * outward)
	_box(center, Vector3(thick, h + 0.4, length), Basis(side, up, fwd))


## horizontal floor slab, top at y, between plan corners (x0, d0) .. (x1, d1)
func _floor(x0: float, x1: float, d0: float, d1: float, y: float = 0.0) -> void:
	var c := W((x0 + x1) * 0.5, (d0 + d1) * 0.5, y - FLOOR_T * 0.5)
	_box(c, Vector3(absf(x1 - x0), FLOOR_T, absf(d1 - d0)))


## vertical blocking wall along the plan segment (xa, da) -> (xb, db), height h above y0.
## `outward` pushes the thickness to one side so the face lies on the line:
## +1 = to the right of the direction a -> b seen from above, -1 = left, 0 = centred.
func _wall(xa: float, da: float, xb: float, db: float, h: float, thick: float = 0.3, y0: float = -0.2, outward: float = 0.0) -> void:
	var a := W(xa, da)
	var c := W(xb, db)
	var dirv: Vector3 = c - a
	var length: float = dirv.length()
	if length < 1e-4:
		return
	var fwd: Vector3 = dirv / length
	var side: Vector3 = fwd.cross(Vector3.UP).normalized()
	var center: Vector3 = (a + c) * 0.5 + side * (thick * 0.5 * outward) + Vector3(0, y0 + h * 0.5, 0)
	_box(center, Vector3(thick, h, length), Basis(side, Vector3.UP, fwd))


# =====================================================================================
# main walkway + junction platform (y 0)
# =====================================================================================

func _walkway() -> void:
	_floor(edge_x(D_WALK_NEAR) - 1.0, 26.0, D_WALK_NEAR, D_PLATFORM_END)
	# railing along the painted floor edge, from behind the right edge building to the last
	# post at the junction (u 770.5); open beyond it (bridge access d 61.7 .. 63.4)
	_wall(edge_x(D_WALK_NEAR) - RAIL_OFF, D_WALK_NEAR, edge_x(D_RAIL_FAR) - RAIL_OFF, D_RAIL_FAR, RAIL_H, 0.25)
	# building walls on the right (thickness pushed into the buildings, +X)
	for w in WALLS:
		_wall(float(w[0]), float(w[1]), float(w[0]), float(w[2]), WALL_H, 0.6, -0.2, 1.0)
	# right edge building: its edge-on left wall (x = K_RIGHT * d) ends the walkway toward the
	# camera exactly where the walker would disappear behind it
	_wall(K_RIGHT * 12.0, 12.0, K_RIGHT * 40.0, 40.0, WALL_H, 0.6, -0.2, 1.0)


# =====================================================================================
# left bridge
# =====================================================================================

func _left_bridge() -> void:
	# deck (overlaps the walkway slab at x 14.8 .. 16)
	_floor(BRIDGE_X0 - 1.0, BRIDGE_X1 + 1.2, BRIDGE_D0, BRIDGE_D1)
	# near railing up to the walkway railing, far railing up to the platform's chasm edge
	_wall(BRIDGE_X0 - 1.0, BRIDGE_D0, edge_x(BRIDGE_D0) - RAIL_OFF, BRIDGE_D0, RAIL_H, 0.25, -0.2, 1.0)
	_wall(BRIDGE_X0 - 1.0, BRIDGE_D1, X_PLATFORM_L, BRIDGE_D1, RAIL_H, 0.25, -0.2, -1.0)
	# left end cap (the walker stays visible right of the left building)
	_wall(BRIDGE_CAP_X, BRIDGE_D0 - 0.5, BRIDGE_CAP_X, BRIDGE_D1 + 0.5, WALL_H, 0.4, -0.2, -1.0)


# =====================================================================================
# junction plaza + stair base (y 0) and the gallery ("upper walkway") above the chasm
# =====================================================================================

func _junction_plaza(anchors: Dictionary) -> void:
	var acc: PackedVector3Array = anchors.get("upper_walkway_access", PackedVector3Array(ACCESS_FALLBACK))
	# where the hidden access ramp leaves the plaza across its chasm edge (x 14.8)
	var f: float = clampf((acc[0].x - X_PLATFORM_L) / maxf(acc[0].x - acc[1].x, 0.01), 0.0, 1.0)
	var d_acc: float = Builder.depth(acc[0].lerp(acc[1], f))
	# chasm edge of the plaza beyond the bridge, open for the access ramp
	_wall(X_PLATFORM_L, BRIDGE_D1, X_PLATFORM_L, d_acc - 0.8, RAIL_H, 0.25)
	_wall(X_PLATFORM_L, d_acc + 0.8, X_PLATFORM_L, D_PLATFORM_END, RAIL_H, 0.25)
	# stair base strip x 14.6 .. 17.1, d 77 .. 90 (overlaps the walkway slab)
	_floor(J_BASE_X - 0.5, J_X0 + 0.5, D_PLATFORM_END - 1.0, J_DF)
	_wall(J_BASE_X, D_PLATFORM_END, J_BASE_X, J_DF, RAIL_H, 0.25)
	_wall(J_BASE_X - 0.3, J_DF, J_X0 + 0.3, J_DF, WALL_H, 0.4, -0.2, -1.0)
	# hidden access ramp up to the gallery's near end
	var a0: Vector3 = acc[0] + (acc[0] - acc[1]).normalized() * 0.6
	var a1: Vector3 = acc[1] + (acc[1] - acc[0]).normalized() * 0.6
	b.solid_ramp(a0, a1, 1.3, 0.3)
	_boxes.append([(a0 + a1) * 0.5, Vector3(1.3, 0.3, a0.distance_to(a1)), Basis.looking_at(a1 - a0, Vector3.UP)])


## Gallery floor = trimesh of the bilinear patch [near0, back0, back1, near1] (exact slope +
## tilt), walls along its railing, back wall and far end; the near end stays open around the
## access ramp.
func _gallery(anchors: Dictionary) -> void:
	var q: PackedVector3Array = anchors.get("upper_walkway_quad", PackedVector3Array(GALLERY_FALLBACK))
	if q.size() != 4:
		q = PackedVector3Array(GALLERY_FALLBACK)
	var acc: PackedVector3Array = anchors.get("upper_walkway_access", PackedVector3Array(ACCESS_FALLBACK))
	# cut the patch at the cap column (it runs on behind the chasm towers)
	var n0: Vector3 = q[0]
	var b0: Vector3 = q[1]
	var n1: Vector3 = seg_at_u(q[0], q[3], GALLERY_CAP_U)
	var b1: Vector3 = seg_at_u(q[1], q[2], GALLERY_CAP_U)
	var tris := PackedVector3Array()
	var nx := 6
	var ny := 3
	for i in nx:
		for j in ny:
			var p00: Vector3 = _bil(n0, b0, b1, n1, float(i) / nx, float(j) / ny)
			var p10: Vector3 = _bil(n0, b0, b1, n1, float(i + 1) / nx, float(j) / ny)
			var p01: Vector3 = _bil(n0, b0, b1, n1, float(i) / nx, float(j + 1) / ny)
			var p11: Vector3 = _bil(n0, b0, b1, n1, float(i + 1) / nx, float(j + 1) / ny)
			tris.append_array(PackedVector3Array([p00, p10, p11, p00, p11, p01]))
	_trimesh(tris)
	# railing along the near edge, the building at the back, the cap at the far end
	_wall3(n0, n1, RAIL_H, 0.25, 0.0)
	_wall3(b0, b1, WALL_H, 0.5, 0.0)
	_wall3(n1, b1, WALL_H, 0.4, 0.0)
	# near end (u 718, a hidden 1.1-1.7 m drop to the stair base): open around the access
	var t_acc: float = clampf(_closest_t(n0, b0, acc[1]), 0.1, 0.9)
	var gap: float = 0.8 / maxf(n0.distance_to(b0), 0.01)
	_wall3(n0, n0.lerp(b0, t_acc - gap), RAIL_H, 0.25, 0.0)
	_wall3(n0.lerp(b0, t_acc + gap), b0, RAIL_H, 0.25, 0.0)


static func _bil(n0: Vector3, b0: Vector3, b1: Vector3, n1: Vector3, s: float, t: float) -> Vector3:
	return n0.lerp(n1, s).lerp(b0.lerp(b1, s), t)


static func _closest_t(a: Vector3, c: Vector3, p: Vector3) -> float:
	var ab: Vector3 = c - a
	return (p - a).dot(ab) / maxf(ab.length_squared(), 1e-6)


## point on the segment a -> c (world) that projects onto concept column u
static func seg_at_u(a: Vector3, c: Vector3, u: float) -> Vector3:
	var k: float = (u - Builder.U0) / Builder.F
	var da: float = Builder.depth(a)
	var dd: float = Builder.depth(c) - da
	var t: float = (k * da - a.x) / ((c.x - a.x) - k * dd)
	return a.lerp(c, t)


# =====================================================================================
# stairs + landing
# =====================================================================================

func _stairs_and_landing(anchors: Dictionary) -> void:
	var dn: float = J_DN
	var df: float = J_DF
	var x_top: float = J_X_TOP
	var h: float = J_H
	# walkable slope over the steps (anchor: [bottom centre, top centre, width])
	var p0 := W(J_X0 - 0.1, (dn + df) * 0.5)
	var p1 := W(x_top, (dn + df) * 0.5, h)
	var width: float = df - dn - 0.4
	if anchors.has("stairs_ramp"):
		var r: Array = anchors["stairs_ramp"]
		p0 = r[0]
		p1 = r[1]
		width = float(r[2])
		h = p1.y
	b.solid_ramp(p0, p1, width, 0.3)
	var lng: float = p0.distance_to(p1)
	_boxes.append([(p0 + p1) * 0.5, Vector3(width, 0.3, lng), Basis.looking_at(p1 - p0, Vector3.UP)])
	# the stair block's closed sides: near stringer (frontal d = DN) and far parapet (d = DF),
	# tall enough that nobody steps off the flight or walks underneath it
	_wall(J_X_STRINGER, dn, x_top + 0.2, dn, h + 1.2, 0.3, -0.2, 1.0)
	_wall(J_X0 + 0.3, df, x_top + 0.2, df, h + 1.2, 0.3, -0.2, -1.0)
	# landing floor (top ~5.85) from the top step to the view ray u 913
	var xr_n: float = J_RAY_K * dn
	var xr_f: float = J_RAY_K * df
	if anchors.has("landing_poly"):
		var lp: PackedVector3Array = anchors["landing_poly"]
		xr_n = lp[1].x
		xr_f = lp[2].x
		h = maxf(lp[0].y, lp[2].y)
	_floor(x_top - 0.3, maxf(xr_n, xr_f), dn, df, h)
	# landing railing (front, d = DN - 0.15), right side (along the view ray), back wall (door)
	_wall(x_top, dn - 0.15, xr_n, dn - 0.15, RAIL_H, 0.25, h - 0.1, 1.0)
	_wall(xr_n, dn, xr_f, df, WALL_H, 0.6, h - 0.1, 1.0)
	_wall(x_top, df, xr_f + 0.5, df, WALL_H, 0.6, h - 0.1, -1.0)


# =====================================================================================
# debug overlay (--nav-debug)
# =====================================================================================

func _draw_debug() -> void:
	for bx in _boxes:
		var c: Vector3 = bx[0]
		var s: Vector3 = bx[1] * 0.5
		var bs: Basis = bx[2]
		var corners: Array = []
		for k in 8:
			var o := Vector3(s.x * (1 if k & 1 else -1), s.y * (1 if k & 2 else -1), s.z * (1 if k & 4 else -1))
			corners.append(c + bs * o)
		var faces := [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]
		for f in faces:
			var pts := PackedVector3Array([corners[f[0]], corners[f[1]], corners[f[2]], corners[f[3]]])
			b.overlay_poly(pts, ["#ff00ff50", "#ff00ff50", "#ff00ff50", "#ff00ff50"], 1.0, 0.0)
