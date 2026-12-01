extends RefCounted
## Part "nav" of scene "station": the invisible gameplay colliders of everything walkable at the
## entrance level (L4, S.store_y()), so the game's player (scripts/actors/player.gd, a
## CharacterBody3D capsule) walks on MERIDIAN unchanged. The same conventions as scene 1's
## regions/nav.gd: StaticBody3D boxes on the default collision layer 1 (b.solid_box), floors as
## thick slabs, railings and walls as blocking boxes. The open world installs this part with the
## building (turned with it), like every region but env. Plan: station/plan.gd.
##
## FLOORS (top at store_y(), FLOOR_T thick so a fast walker does not tunnel):
##   the walk, both tower archways and both stub heads (x +-SIDE_STUB_X, o INNER_BACK .. WALK_OUT),
##   the plaza (|x| <= PLAZA_HX, o WALK_OUT .. PLAZA_OUT, round the towers' front corners), THE
##   BRIDGE round THE OPENING (its two end bands, its two side strips, the chamfer, the narrow end)
##   to BRIDGE_END. No floor over the opening.
## BLOCKERS (agreeing with what is drawn, AGENTS.md "Railings and barriers"):
##   every railing run of regions/plaza.gd _rails() (one box per straight run, stretched past its
##   ends so the corners close; open at the STUB_OPEN stub head's end and across the bridge's
##   Courier end, as drawn), the opening's low parapet (drawn PARAPET[0] high, blocking RAIL_H:
##   a capsule cannot step over it), the inner wall (portal and show windows are not enterable),
##   the core and cheek walls behind the archways, the arch wall's piers and the pavilion's outer
##   layer, the towers' front walls beside the archways, the stand, the benches, the lantern
##   plinths, and an END STOP across the bridge's end at BRIDGE_END: THE COURIER's doorstep there
##   (press/regions/front.gd, same level) has no colliders of its own.
## Game arg --nav-show: also draws every collider, floors as flat translucent magenta (their top
##   face), blockers as translucent cyan boxes. Without it this part draws nothing.
## Axes: x east, o = -d out of the front (local z), y up.

const S = preload("res://station/plan.gd")

const FLOOR_T := 1.5           ## floor slab thickness below the walking surface
const RAIL_H := 1.3            ## blocking height of railings and the parapet
const RAIL_T := 0.3            ## their thickness, centred on the drawn rail line
const RAIL_R := 0.15           ## the drawn rails stand this far inside the walkable edge (plaza.gd)
const WALL_H := 8.0            ## blocking height of walls and piers
const FURN_H := 1.3            ## blocking height of benches, plinths (the stand: its own height)
const SHOW_FLOOR := Color(1.0, 0.0, 1.0, 0.38)
const SHOW_WALL := Color(0.0, 1.0, 1.0, 0.3)

var b
var ys := 0.0
var _show := false
var _floors := 0
var _walls := 0


func build(p_b) -> void:
	b = p_b
	ys = S.store_y()
	_show = OS.get_cmdline_user_args().has("--nav-show")
	_floors_all()
	_rails()
	_parapet()
	_building()
	_furniture()
	# the bridge's end: THE COURIER's doorstep has no floor collider, so stop the walker here
	_wall_box(-S.BRIDGE_HW - 0.3, S.BRIDGE_HW + 0.3, S.BRIDGE_END, S.BRIDGE_END + 0.4, WALL_H)
	print("[station nav] %d floors, %d blockers at y %.1f%s" % [_floors, _walls, ys, " (shown)" if _show else ""])


# -------------------------------------------------------------------------------------------
# helpers

## A floor slab x0..x1, o0..o1, its top at the entrance level.
func _floor(x0: float, x1: float, o0: float, o1: float) -> void:
	var c := Vector3((x0 + x1) * 0.5, ys - FLOOR_T * 0.5, (o0 + o1) * 0.5)
	var sz := Vector3(absf(x1 - x0), FLOOR_T, absf(o1 - o0))
	b.solid_box(c, sz)
	_floors += 1
	if _show:
		var y := ys + 0.04
		_poly([Vector3(x0, y, o0), Vector3(x1, y, o0), Vector3(x1, y, o1), Vector3(x0, y, o1)], Vector3.UP, SHOW_FLOOR)


## An axis-aligned blocker x0..x1, o0..o1 from just under the floor up h.
func _wall_box(x0: float, x1: float, o0: float, o1: float, h: float) -> void:
	_block(Vector3((x0 + x1) * 0.5, ys - 0.2 + (h + 0.2) * 0.5, (o0 + o1) * 0.5),
		Vector3(absf(x1 - x0), h + 0.2, absf(o1 - o0)), Basis.IDENTITY)


## A blocker along the plan segment a -> c ((x, o)), centred on it, thick t, h high, stretched
## by t / 2 past both ends so runs meeting at a corner close it.
func _seg(a: Vector2, c2: Vector2, h: float, t: float) -> void:
	var v := c2 - a
	var l := v.length()
	if l < 1e-4:
		return
	var f := Vector3(v.x, 0.0, v.y) / l
	var side := Vector3.UP.cross(f).normalized()
	var m := (a + c2) * 0.5
	_block(Vector3(m.x, ys - 0.2 + (h + 0.2) * 0.5, m.y), Vector3(t, h + 0.2, l + t), Basis(side, Vector3.UP, f))


func _block(c: Vector3, sz: Vector3, basis: Basis) -> void:
	b.solid_box(c, sz, basis)
	_walls += 1
	if not _show:
		return
	var h := sz * 0.5
	var corner := func(i: int) -> Vector3:
		return c + basis * Vector3(h.x * (1.0 if i & 1 else -1.0), h.y * (1.0 if i & 2 else -1.0), h.z * (1.0 if i & 4 else -1.0))
	for fc in [[0, 1, 3, 2, Vector3(0, 0, -1)], [4, 5, 7, 6, Vector3(0, 0, 1)], [0, 1, 5, 4, Vector3(0, -1, 0)],
			[2, 3, 7, 6, Vector3(0, 1, 0)], [0, 2, 6, 4, Vector3(-1, 0, 0)], [1, 3, 7, 5, Vector3(1, 0, 0)]]:
		_poly([corner.call(fc[0]), corner.call(fc[1]), corner.call(fc[2]), corner.call(fc[3])], basis * (fc[4] as Vector3), SHOW_WALL)


## A translucent debug face (alpha overlay, no fog), facing n.
func _poly(pts: Array, n: Vector3, col: Color) -> void:
	var cen := Vector3.ZERO
	for p in pts:
		cen += p
	cen /= float(pts.size())
	b.view_origin = cen + n * 1000.0
	b.overlay_poly(PackedVector3Array(pts), [col, col, col, col], 1.0, 0.0)


# -------------------------------------------------------------------------------------------
# floors

func _floors_all() -> void:
	var sx := S.SIDE_STUB_X
	var w := S.BRIDGE_WIDE_HW
	var hn := S.BRIDGE_HW
	var h := S.HOLE_HW
	var o0: float = S.HOLE_O[0]
	var o1: float = S.HOLE_O[1]
	var ow := S.BRIDGE_WIDE_O
	# the walk, the archways, the stub heads (one strip, stub head end to stub head end)
	_floor(-sx, sx, S.INNER_BACK, S.WALK_OUT)
	# the plaza, round the towers' front corners (the towers' feet stand on it: their walls block)
	_floor(-S.PLAZA_HX, S.PLAZA_HX, S.WALK_OUT, S.PLAZA_OUT)
	# the bridge round the opening: front band, side strips, back band with the chamfer, narrow end
	_floor(-w, w, S.PLAZA_OUT, o0)
	_floor(-w, -h, o0, o1)
	_floor(h, w, o0, o1)
	_floor(-w, w, o1, ow + (w - hn))
	_floor(-hn, hn, ow + (w - hn), S.BRIDGE_END)


# -------------------------------------------------------------------------------------------
# railings (= regions/plaza.gd _rails(), the same points)

func _rails() -> void:
	var r := RAIL_R
	var to := S.HALF_X + S.TOWER_OUT + 0.05
	var sxe := S.SIDE_STUB_X - r
	var hx := S.PLAZA_HX - r
	var front := S.PLAZA_OUT - r
	var bw := S.BRIDGE_WIDE_HW - r
	var bn := S.BRIDGE_HW - r
	var oc := S.BRIDGE_WIDE_O + r - r * sqrt(2.0)
	var o_end := S.BRIDGE_END + 0.3
	for sx in [-1.0, 1.0]:
		var pts := [Vector2(to, S.INNER_BACK + r), Vector2(sxe, S.INNER_BACK + r), Vector2(sxe, S.WALK_OUT - r),
			Vector2(hx, S.WALK_OUT - r), Vector2(hx, front), Vector2(bw, front), Vector2(bw, oc),
			Vector2(bn, oc + S.BRIDGE_WIDE_HW - S.BRIDGE_HW), Vector2(bn, o_end)]
		for i in pts.size() - 1:
			if i == 1 and S.STUB_OPEN.has(sx):
				continue   # the open stub head end: the link bridge lands here
			var a: Vector2 = pts[i]
			var c2: Vector2 = pts[i + 1]
			_seg(Vector2(sx * a.x, a.y), Vector2(sx * c2.x, c2.y), RAIL_H, RAIL_T)


## The opening's low parapet: one blocker per outline edge on the parapet's middle line.
func _parapet() -> void:
	var t: float = S.PARAPET[1]
	var ring := S.hole_outline()
	var cen := Vector2.ZERO
	for q in ring:
		cen += q
	cen /= float(ring.size())
	var n := ring.size()
	for i in n:
		var a: Vector2 = ring[i]
		var c2: Vector2 = ring[(i + 1) % n]
		var e := (c2 - a).normalized()
		var nn := Vector2(e.y, -e.x)
		if nn.dot((a + c2) * 0.5 - cen) < 0.0:
			nn = -nn
		_seg(a + nn * (t * 0.5), c2 + nn * (t * 0.5), RAIL_H, t)


# -------------------------------------------------------------------------------------------
# the building at the entrance level

func _building() -> void:
	var tx := S.TOWER_X
	var to := S.HALF_X + S.TOWER_OUT
	# the inner wall (the store's front with its portal and show windows: solid) and, behind the
	# archways, the core and the cheek walls
	_wall_box(-tx, tx, S.INNER_BACK - 2.0, S.WALK_IN, WALL_H)
	for sx in [-1.0, 1.0]:
		_wall_box(minf(sx * tx, sx * to), maxf(sx * tx, sx * to), S.INNER_BACK - 2.0, S.INNER_BACK, WALL_H)
		# the tower's front wall beside the archway (o WALK_OUT .. the tower's front)
		_wall_box(minf(sx * tx, sx * to), maxf(sx * tx, sx * to), S.WALK_OUT, S.HALF_D + S.TOWER_OUT, WALL_H)
		# the arch wall's heavy piers (between the pavilion's arch, the side arches and the tower)
		var edges: Array = [S.CENTRE_HW]
		for xc in S.SHOW_C:
			edges.append(float(xc) - S.SHOW_HW)
			edges.append(float(xc) + S.SHOW_HW)
		edges.append(tx)
		for i in range(0, edges.size(), 2):
			var a: float = sx * float(edges[i])
			var e: float = sx * float(edges[i + 1])
			_wall_box(minf(a, e), maxf(a, e), S.WALK_OUT, S.ARCH_FRONT, WALL_H)
		# the pavilion's outer layer round the centre arch
		var pa: float = sx * S.CENTRE_OUT_HW
		var pe: float = sx * S.PAV_X
		_wall_box(minf(pa, pe), maxf(pa, pe), S.ARCH_FRONT, S.PAV_FRONT, WALL_H)


# -------------------------------------------------------------------------------------------
# furniture (regions/plaza.gd)

func _furniture() -> void:
	# the stand
	var kx: float = S.KIOSK[0]
	var ko: float = S.KIOSK[1]
	var hwx: float = float(S.KIOSK_SIZE[0]) * 0.5
	var hd: float = float(S.KIOSK_SIZE[1]) * 0.5
	_wall_box(kx - hwx, kx + hwx, ko - hd, ko + hd, float(S.KIOSK_SIZE[2]))
	# the benches (seat and back, 3.2 m long)
	for bn in S.BENCHES:
		var x: float = bn[0]
		var o: float = bn[1]
		_wall_box(x - 1.6, x + 1.6, o - 0.34, o + 0.3, FURN_H)
	# the lantern plinths
	for l in S.LANTERNS:
		var x: float = l[0]
		var o: float = l[1]
		_wall_box(x - 0.55, x + 0.55, o - 0.55, o + 0.55, FURN_H)
