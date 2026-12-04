extends "res://backdrop/base.gd"
## THE MAIL YARD's shared kit: every region of the scene (mailyard/regions/*.gd) extends this file.
## A region only needs:  extends "res://mailyard/kit.gd"  and  func build(p_b): begin_my(p_b, <seed>)
## The plan is P (mailyard/plan.gd); all numbers live there, never in two region files.
##
## Inherited from backdrop/base.gd (Plan there = the shared stone palette: WALL, WALL_X, PIER, DEEP,
## EDGE, GLASS, LIT; Kit = openworld/gen/kit.gd with the normals N_NORTH .. N_DOWN):
##   box(x0, x1, y0, y1, d0, d1, sh)      closed axis-aligned box in plan coordinates (d north, z = -d);
##                                        sides cut at the gradient stops; top / bottom DEEP
##   block(hx, hd, y0, y1, sh)            a box hx x hd round the centre `c` (Vector2 x, d)
##   face_box / face_quad                 boxes / quads in a face frame (0 N, 1 S, 2 E, 3 W) of `c`
##   prism(pts, y0, y1, sh)               closed prism over a convex footprint (points relative to `c`)
##   chamfered(h, ch)                     a square with chamfered corners (points for prism())
##   corner_edges / pier_edges / pier     lighter edge strips and piers on a block's faces
##   dark_run / lit_run                   a dark or lit window strip with its warm falloff (budget LIT_MAX)
##   wall_col / pier_col / band_col / flute_col / recess_col / edge_col / glass_col   stone colours (p, n)
## Added here:
##   begin_my(b, seed)                    call first in build(): builder, stone gradient, wall / pier_sh
##   wall, pier_sh                        Callables of wall_col / pier_col (the two stones of the blockout)
##   rbox(r, y0, y1, sh = wall)           box over a plan rect r = [x0, x1, d0, d1]
##   lit_box(x0, x1, y0, y1, d0, d1)      a box in the light colour LIT on every face (lamps, bands)
##   frustum(r, inset, y0, y1)            battered block: rect r at y0, inset on every side at y1
##   frustum2(r0, r1, y0, y1)             closed tapered block from rect r0 at y0 to rect r1 at y1
##   support(x, d, w, y_top)              square pier w x w from the ground up into a slab (underside y_top)
##   link_pier(x, d0, d1, y_top)          heavy pier under a link outside the wall (P.LINK_PIER.x along x)
## Rule: solids that meet overlap by P.SINK so no two faces share a plane (the inside check stays 0).

const P = preload("res://mailyard/plan.gd")
const Builder = preload("res://scripts/builder.gd")

var wall: Callable
var pier_sh: Callable


func begin_my(p_b, seed_value: int) -> void:
	begin(p_b, P.layer_y(P.L4), seed_value)
	wall = Callable(self, "wall_col")
	pier_sh = Callable(self, "pier_col")


func rbox(r: Array, y0: float, y1: float, sh = null) -> void:
	box(r[0], r[1], y0, y1, r[2], r[3], wall if sh == null else sh)


## A box in the light colour on every face (lamps, the HQ band): unshaded, barely fogged.
func lit_box(x0: float, x1: float, y0: float, y1: float, d0: float, d1: float) -> void:
	var s := {"all": P.LIT, "light": 0.0, "fog": 0.3}
	var z0 := -d0
	var z1 := -d1
	b.quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), s, Kit.N_NORTH)
	b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), s, Kit.N_SOUTH)
	b.quad(Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), s, Kit.N_EAST)
	b.quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), s, Kit.N_WEST)
	b.quad(Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), s, Kit.N_UP)
	b.quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), s, Kit.N_DOWN)


## A battered block: footprint r at y0, inset by `inset` on every side at y1 (a frustum).
func frustum(r: Array, inset: float, y0: float, y1: float) -> void:
	frustum2(r, [r[0] + inset, r[1] - inset, r[2] + inset, r[3] - inset], y0, y1)


## A closed tapered block: footprint r [x0, x1, d0, d1] at y0 turning into r1 at y1.
func frustum2(r: Array, r1: Array, y0: float, y1: float) -> void:
	var lo := [Vector2(r[0], r[2]), Vector2(r[1], r[2]), Vector2(r[1], r[3]), Vector2(r[0], r[3])]
	var hi := [Vector2(r1[0], r1[2]), Vector2(r1[1], r1[2]), Vector2(r1[1], r1[3]), Vector2(r1[0], r1[3])]
	var mid := Vector2((r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5)
	for i in 4:
		var j := (i + 1) % 4
		var q := PackedVector3Array([Vector3(lo[i].x, y0, -lo[i].y), Vector3(lo[j].x, y0, -lo[j].y),
			Vector3(hi[j].x, y1, -hi[j].y), Vector3(hi[i].x, y1, -hi[i].y)])
		var n: Vector3 = Builder.newell(q).normalized()
		var o: Vector2 = (lo[i] + lo[j]) * 0.5 - mid
		if Vector2(n.x, -n.z).dot(o) < 0.0:
			n = -n
		b.quad(q[0], q[1], q[2], q[3], wall, n)
	var top := PackedVector3Array()
	var bot := PackedVector3Array()
	for k in 4:
		top.append(Vector3(hi[k].x, y1, -hi[k].y))
		bot.append(Vector3(lo[k].x, y0, -lo[k].y))
	b.poly(top, Plan.DEEP, Kit.N_UP)
	b.poly(bot, Plan.DEEP, Kit.N_DOWN)


## A square support pier centred (x, d), from the ground up into a slab whose underside is y_top.
func support(x: float, d: float, w: float, y_top: float) -> void:
	box(x - w * 0.5, x + w * 0.5, P.ground_y(), y_top + P.SINK, d - w * 0.5, d + w * 0.5, pier_sh)


## A heavy plain pier under a link outside the wall: LINK_PIER.x along x, the link's width d0..d1
## less 1 m each side (so its faces stay inside the link's edges).
func link_pier(x: float, d0: float, d1: float, y_top: float) -> void:
	var hx := P.LINK_PIER.x * 0.5
	box(x - hx, x + hx, P.ground_y(), y_top + P.SINK, d0 + 1.0, d1 - 1.0, pier_sh)
