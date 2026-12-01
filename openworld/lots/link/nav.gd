extends "res://cornertest/regions/nav.gd"
## THE WALK COLLIDERS of the Kreuzung in the open world, from the player's start on the walkway to
## MERIDIAN's west stub head: cornertest's colliders (scene 1's walkway, left bridge, junction
## plaza, gallery, junction stairs and landing) plus everything east of them that cornertest stops
## with an end stop (x 72.5): the east street's upper deck, its east stairs, the lower deck, the
## bridge to tower N2 (with an end stop at the tower), and THE LINK (openworld/lots/link/link.gd):
## terrace, stair, bridge to the stub head. Built by openworld/lots/handbuilt.gd after the regions
## (it reads their anchors), under the Kreuzung's node, in the Kreuzung's local frame (x, d = world
## d + 137, y from L4). Same collision layer and helpers as regions/nav.gd (StaticBody3D, layer 1).
## scene `cornertest` does not use this file; its own nav (cornertest/regions/nav.gd) is unchanged.
##
## Floors: flat ones are trimesh surfaces at the drawn floor height on top of a FLOOR_T1 thick box
## (its top 2 cm lower, so no box edge stands proud where a slope meets a floor); slopes (stairs)
## are trimesh ramps over a solid wedge, so nobody walks under a flight. Blockers: railings 1.3 m
## (RAIL_H), walls 4 m (WALL_H), each standing on the drawn line.
##
## --nav-show   also draw every collider of this file as a translucent flat mesh: magenta floors
##              (trimesh triangles, the tops of floor boxes and ramps), cyan blockers (all faces).

const Link = preload("res://openworld/lots/link/link.gd")
const Street = preload("res://cornertest/regions/east_street.gd")

const FLOOR_T1 := 1.0
const SHOW_FLOOR := "#ff00ff66"
const SHOW_WALL := "#00ffff55"
const SHOW_LIFT := 0.06         ## the floor overlays float this far above the drawn floor (no z-fighting)

var _show := false
var _kind := "wall"
var _shown: Array = []          ## [kind, center, size, basis] boxes for --nav-show
var _shown_tris := PackedVector3Array()


func build(builder) -> void:
	b = builder
	_debug = OS.get_cmdline_user_args().has("--nav-debug")
	_show = OS.get_cmdline_user_args().has("--nav-show")
	var anchors: Dictionary = b.registry.get("anchors", {})
	_walkway()
	_left_bridge()
	_junction_plaza(anchors)
	_gallery(anchors)
	_stairs_and_landing(anchors)
	_street_east()
	_link()
	if _debug:
		_draw_debug()
	if _show:
		_draw_show()


# =====================================================================================
# tagged helpers (floors vs blockers for --nav-show)
# =====================================================================================

func _box(center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	b.solid_box(center, size, basis)
	_boxes.append([center, size, basis])
	_shown.append([_kind, center, size, basis])


func _trimesh(tris: PackedVector3Array) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(tris)
	cs.shape = sh
	body.add_child(cs)
	b.root.add_child(body)
	_shown_tris.append_array(tris)


## horizontal floor slab FLOOR_T1 thick, top at y (scene 1's helper, thicker)
func _floor(x0: float, x1: float, d0: float, d1: float, y: float = 0.0) -> void:
	_kind = "floor"
	var c := W((x0 + x1) * 0.5, (d0 + d1) * 0.5, y - FLOOR_T1 * 0.5)
	_box(c, Vector3(absf(x1 - x0), FLOOR_T1, absf(d1 - d0)))
	_kind = "wall"


## flat walkable rectangles at height y as ONE trimesh, plus the thick box under each
## (top 2 cm lower). rects: [[x0, x1, d0, d1], ...]
func _flat(rects: Array, y: float) -> void:
	var tris := PackedVector3Array()
	for r in rects:
		var x0: float = r[0]
		var x1: float = r[1]
		var d0: float = r[2]
		var d1: float = r[3]
		tris.append_array(_quad_tris(Vector3(x0, y, -d0), Vector3(x1, y, -d0), Vector3(x1, y, -d1), Vector3(x0, y, -d1)))
		_floor(x0, x1, d0, d1, y - 0.02)
	_trimesh(tris)


static func _quad_tris(a: Vector3, c: Vector3, e: Vector3, f: Vector3) -> PackedVector3Array:
	return PackedVector3Array([a, c, e, a, e, f])


## A straight flight as a ramp: trimesh from the head edge (x_head, y_head) to the foot edge
## (x_foot, y_foot) across d0..d1, and a solid wedge under it (thick, top 3 cm lower) so the
## space under the steps is closed.
func _flight(x_head: float, y_head: float, x_foot: float, y_foot: float, d0: float, d1: float) -> void:
	_trimesh(_quad_tris(Vector3(x_head, y_head, -d0), Vector3(x_foot, y_foot, -d0), Vector3(x_foot, y_foot, -d1),
		Vector3(x_head, y_head, -d1)))
	var dm: float = (d0 + d1) * 0.5
	var p0 := Vector3(x_foot, y_foot - 0.03, -dm)
	var p1 := Vector3(x_head, y_head - 0.03, -dm)
	_kind = "floor"
	b.solid_ramp(p0, p1, absf(d1 - d0), 3.0)
	var fwd: Vector3 = (p1 - p0).normalized()
	var xs: Vector3 = fwd.cross(Vector3.UP).normalized()
	var ys: Vector3 = xs.cross(fwd).normalized()
	if ys.y < 0.0:
		ys = -ys
		xs = -xs
	_shown.append(["ramp", (p0 + p1) * 0.5 - ys * 1.5, Vector3(absf(d1 - d0), 3.0, p0.distance_to(p1)), Basis(xs, ys, fwd)])
	_kind = "wall"


# =====================================================================================
# junction stairs, landing, the east street's upper deck (open to the east stairs)
# =====================================================================================

func _stairs_and_landing(anchors: Dictionary) -> void:
	var dn: float = J_DN
	var df: float = J_DF
	var x_top: float = J_X_TOP
	var h: float = J_H
	var p0 := W(J_X0 - 0.1, (dn + df) * 0.5)
	var p1 := W(x_top, (dn + df) * 0.5, h)
	if anchors.has("stairs_ramp"):
		var r: Array = anchors["stairs_ramp"]
		p0 = r[0]
		p1 = r[1]
		h = p1.y
	# the junction stairs' closed sides (as cornertest)
	_wall(J_X_STRINGER, dn, x_top + 0.2, dn, h + 1.2, 0.3, -0.2, 1.0)
	_wall(J_X0 + 0.3, df, x_top + 0.2, df, h + 1.2, 0.3, -0.2, -1.0)
	# stairs + landing + upper deck as ONE surface (cornertest's fix for the top step), now running
	# on to the head of the east stairs (x 73.2) instead of the end stop
	var xe: float = Street.X_E
	var zn: float = -dn
	var zf: float = -df
	var a0 := Vector3(p0.x, p0.y, zn)
	var a1 := Vector3(p0.x, p0.y, zf)
	var t0 := Vector3(p1.x, h, zn)
	var t1 := Vector3(p1.x, h, zf)
	var tris := PackedVector3Array([a0, t0, t1, a0, t1, a1])
	# the deck in three strips across, so the east stairs' head edge (d 78 .. 88) has its own corners
	var dcuts: Array = [dn, 78.0, 88.0, df]
	for i in 3:
		var da: float = dcuts[i]
		var db: float = dcuts[i + 1]
		tris.append_array(_quad_tris(Vector3(p1.x, h, -da), Vector3(xe, h, -da), Vector3(xe, h, -db), Vector3(p1.x, h, -db)))
	_trimesh(tris)
	# thick floor under the landing and the deck; solid under the junction stairs
	_floor(p1.x, xe, dn, df, h - 0.02)
	_kind = "floor"
	b.solid_ramp(p0 + Vector3(0, -0.03, 0), p1 + Vector3(0, -0.03, 0), df - dn - 0.4, 1.0)
	_kind = "wall"
	# the deck's walls: the south row (d 76, the back of the right building and blocks A .. C) and
	# the north railing (d 90), then round the corner to the head of the east stairs on both sides
	_wall(x_top, Street.D_S - 0.1, xe, Street.D_S - 0.1, WALL_H, 0.6, h - 0.1, 0.0)
	_wall(x_top, Street.D_RAIL, xe - 0.2, Street.D_RAIL, RAIL_H, 0.25, h - 0.1, 0.0)
	_wall(xe - 0.2, 88.0, xe - 0.2, Street.D_RAIL, RAIL_H, 0.25, h - 0.1, 0.0)
	_wall(xe - 0.2, Street.D_S, xe - 0.2, 78.0, RAIL_H, 0.25, h - 0.1, 0.0)


# =====================================================================================
# the east stairs, the lower deck, the bridge to tower N2
# =====================================================================================

func _street_east() -> void:
	var y: float = Street.Y_LO
	var xe: float = Street.X_E
	var xs: float = Street.X_STAIR
	# east stairs: 18 risers from the deck (5.85) down to the lower deck (2.85), d 78 .. 88
	_flight(xe, Street.Y_ST, xs, y, 78.0, 88.0)
	# their closed parapets (d 77.72 .. 78 and 88 .. 88.28), sloping with the flight
	for d in [77.86, 88.14]:
		_wall3(Vector3(xe - 0.2, Street.Y_ST, -d), Vector3(xs + 0.3, y, -d), RAIL_H, 0.28, 0.0)
	# the lower deck (x 73.2 .. 105.2, d 75.6 .. 90.2) round the stairs' foot, the bridge to N2
	# (x 100 .. 105.2, d 90.2 .. 116) and the link's terrace (x 105.2 .. 129.6, d 72.5 .. 86.5)
	_flat([[xe, Street.X_LO_E, 75.6, 78.0], [xs, Street.X_LO_E, 78.0, 88.0], [xe, Street.X_LO_E, 88.0, Street.D_N],
		[Street.X_BR, Street.X_LO_E, Street.D_N, Street.D_BR_N],
		[Link.X_DECK, Link.X_BD, Link.D_BLOCK, Link.D_N], [Link.X_BD, Link.X_HEAD, Link.D_S, Link.D_N]], y)
	# the terrace's end wall under the upper deck (x 72.2 .. 73.2)
	_wall(xe - 0.2, 75.6, xe - 0.2, Street.D_N, Street.Y_ST - y - 0.1, 0.4, y - 0.1, 0.0)
	# the south row along the lower deck: blocks C and D (north faces d 76, pilasters 0.3 proud)
	_wall(xe - 1.0, Street.D_S, Link.X_BD, Street.D_S, WALL_H, 0.6, y - 0.1, 0.0)
	# the lower deck's north railing (d 90) to the bridge, up the bridge's west side (x 100.12)
	_wall(xe, Street.D_RAIL, Street.X_BR + 0.12, Street.D_RAIL, RAIL_H, 0.25, y - 0.1, 0.0)
	_wall(Street.X_BR + 0.12, Street.D_RAIL, Street.X_BR + 0.12, Street.D_BR_N, RAIL_H, 0.25, y - 0.1, 0.0)
	# the bridge's east side (x 104.9): north of the link's north railing only (the deck's east
	# edge is open for the link: east_street.gd open_east)
	_wall(Street.X_LO_E - 0.3, Street.OPEN_EAST_D, Street.X_LO_E - 0.3, Street.D_BR_N, RAIL_H, 0.25, y - 0.1, 0.0)
	# end stop at tower N2 (its portal frame stands 0.4 m proud of d 116)
	_wall(Street.X_BR - 0.5, Street.D_BR_N - 0.4, Street.X_LO_E + 0.5, Street.D_BR_N - 0.4, WALL_H, 0.6, y - 0.1, -1.0)


# =====================================================================================
# the link: terrace, stair, bridge to MERIDIAN's stub head
# =====================================================================================

func _link() -> void:
	var yt: float = Link.Y_T
	var yb: float = Link.Y_B
	var rn: float = Link.RAIL_N
	var rs: float = Link.RAIL_S
	# (the terrace floor is part of the lower deck's surface, _street_east)
	# terrace: north railing from the deck's corner post, block D's end face (x 112, pilasters
	# 0.3 proud), south railing from it; both end at the stair's parapets
	_wall(Link.X_RAIL_DECK, rn, Link.X_HEAD, rn, RAIL_H, 0.25, yt - 0.1, 0.0)
	_wall(Link.X_BD, Link.D_S, Link.X_BD, Street.D_S + 0.3, WALL_H, 0.6, yt - 0.1, 0.0)
	_wall(Link.X_BD, rs, Link.X_HEAD, rs, RAIL_H, 0.25, yt - 0.1, 0.0)
	# the two lanterns' plinths at the stair head
	for d in Link.LANTERN_D:
		_box(W(Link.LANTERN_X, float(d), yt + 0.65), Vector3(1.1, 1.5, 1.1))
	# the stair: one flight, full width between the parapets (d 72.8 .. 86.2)
	_flight(Link.X_HEAD, yt, Link.X_FOOT, yb, Link.D_S + Link.PARAPET, Link.D_N - Link.PARAPET)
	for d in [Link.D_S + Link.PARAPET * 0.5, Link.D_N - Link.PARAPET * 0.5]:
		_wall3(Vector3(Link.X_HEAD - 0.3, yt, -d), Vector3(Link.X_FOOT + 0.3, yb, -d), RAIL_H, Link.PARAPET + 0.05, 0.0)
	# the bridge, 0.6 m into the stub head (MERIDIAN's own floor collider takes over there)
	_flat([[Link.X_FOOT, Link.X_END + 0.6, Link.D_S, Link.D_N]], yb)
	for d in [rn, rs]:
		_wall(Link.X_FOOT, d, Link.X_RAIL_STUB, d, RAIL_H, 0.25, yb - 0.1, 0.0)


# =====================================================================================
# --nav-show
# =====================================================================================

func _draw_show() -> void:
	var vo: Vector3 = b.view_origin
	for i in range(0, _shown_tris.size(), 3):
		var lift := Vector3(0, SHOW_LIFT, 0)
		var t := PackedVector3Array([_shown_tris[i] + lift, _shown_tris[i + 1] + lift, _shown_tris[i + 2] + lift])
		b.view_origin = (t[0] + t[1] + t[2]) / 3.0 + Vector3(0, 100, 0)
		b.overlay_poly(t, [SHOW_FLOOR], 1.0, 0.0)
	for bx in _shown:
		var kind: String = bx[0]
		var c: Vector3 = bx[1]
		var s: Vector3 = bx[2] * 0.5
		var bs: Basis = bx[3]
		var corners: Array = []
		for k in 8:
			var o := Vector3(s.x * (1 if k & 1 else -1), s.y * (1 if k & 2 else -1), s.z * (1 if k & 4 else -1))
			corners.append(c + bs * o)
		var faces: Array = [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]
		var col: String = SHOW_WALL
		if kind != "wall":
			faces = [[2, 3, 7, 6]]        # floors and ramps: the top face only (+y side)
			col = SHOW_FLOOR
			c += Vector3(0, SHOW_LIFT + 0.03, 0)
			for k in 8:
				corners[k] += Vector3(0, SHOW_LIFT + 0.03, 0)
		for f in faces:
			var pts := PackedVector3Array([corners[f[0]], corners[f[1]], corners[f[2]], corners[f[3]]])
			b.view_origin = (pts[0] + pts[2]) * 0.5 + ((pts[0] + pts[2]) * 0.5 - c) * 100.0
			b.overlay_poly(pts, [col], 1.0, 0.0)
	b.view_origin = vo
