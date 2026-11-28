extends Node3D
## FOREGROUND of the table stage (casino/DESIGN.md section 10, concept_table.png): the dark
## architecture that frames the close view of the poker table on the left. Owner: left.
##
## The hall's real staircase cannot do this (its rails lie 3 to 4 m under the sight line of
## the table view), so these are STAGE FLATS: real closed geometry at true positions a few
## meters in front of the final camera, standing on the floor, that exist only while the
## camera is in (or on its way to) the table stage.
##   * a stair balustrade crossing the lower left corner on a diagonal: a thick handrail with
##     a warm lit top, square balusters, a stringer and the dark flank under it
## (A first draft also had three piers at the left edge; the user had them removed.)
## It is laid out in the frame of the table pose (camera_rail.gd TABLE_VIEW), in pixels of
## that frame, on a vertical plane square to the camera's heading:
##   point(s, y, d) = camera foot + right * s + up * y + heading * d
## and kept clear of the felt, the board cards, the players, the detective and his chair.
##
## How it appears: the rig's stage blend (group "casino_camera", stage_b: 0 = walk, 1 = table)
## drives one slide of the balustrade along its own plane, from the left. The slide is solved
## every frame in SCREEN space: its leading (lower right) end travels from just outside the left
## frame edge (blend B_IN) to its place (blend 1), whatever the camera does meanwhile, so
## nothing can appear inside the frame. Below B_IN the group is hidden; at blend 1 the offset
## is exactly zero. The pieces reach down to the floor, so no loose end shows on the way.
## They are on the visual layer the mirrored floor's cameras skip (20, like the detective's
## shadow in people.gd): flats this close to the lens would mirror as nonsense.
##
## Debug args:
##   --pose=table       shows the foreground in place (the fixed pose has no stage blend)
##   --no-foreground    do not build it

const K = preload("res://casino/regions/kit.gd")
const Rail = preload("res://casino/camera_rail.gd")

const B_IN := 0.38            ## stage blend at which the leading edge starts to enter
const U_OUT := -70.0          ## where the leading edge waits: this far left of the frame (px)
const D_BAL := 4.4            ## the balustrade's plane: meters in front of the table camera
## the handrail's front top edge runs through these two frame pixels (a 38 degree diagonal
## that enters at the left frame edge near row 470 and leaves at the bottom near u 620, left
## of the detective's chair at u 680). Its upper end lies far outside the frame, so it never
## shows an end in the picture, not on the way in either.
const RAIL_A := Vector2(-900.0, -236.0)
const RAIL_B := Vector2(700.0, 1020.0)
const RAIL_H := 0.15          ## handrail: height of its face, and its depth
const RAIL_D := 0.11
const STR_DROP := 0.92        ## stringer top below the handrail top
const STR_H := 0.22
const BAL_W := 0.11           ## square balusters
const BAL_STEP := 0.235

# tones of the second concept's foreground (near-black slate, deep brown faces, one warm edge)
const C_DARK := "#0d1216"
const C_RAIL := "#221c1c"
const C_RAIL_TOP := "#74382a"
const C_BALUSTER := "#1c1819"
const C_BALUSTER_LIT := "#33221e"
const C_STRINGER := "#1a1718"
const C_STRINGER_TOP := "#5a2e24"
const C_FLANK := "#0e1317"

var world
var group: Node3D
var _rig: Node
var _force := false            ## --pose=table
var _foot := Vector3.ZERO      ## the table camera's foot point
var _hd := Vector3.FORWARD     ## its heading (horizontal)
var _rt := Vector3.RIGHT       ## its right (horizontal)
var _lead: Array = []          ## world points on the group's leading (right) edge
var _u_final := 0.0            ## where that edge sits in the table frame


func setup(p_world, opts: Dictionary) -> void:
	world = p_world
	if opts.has("no-foreground"):
		return
	_force = String(opts.get("pose", "")) == "table"
	var pose: Array = Rail.table_pose()
	var yaw: float = deg_to_rad(float(pose[3]))
	_foot = Vector3(pose[0], 0.0, pose[2])
	_hd = Vector3(sin(yaw), 0.0, -cos(yaw))
	_rt = Vector3(cos(yaw), 0.0, sin(yaw))
	group = Node3D.new()
	group.name = "ForegroundFlats"
	add_child(group)
	var b = world.new_builder(group, "foreground")
	b.fog = 0.0
	b.light = 0.0
	b.view_origin = Vector3(pose[0], pose[1], pose[2])
	_balustrade(b, pose)
	b.commit()
	for c in group.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).layers = 1 << 19      # not for the mirrored floor's cameras
	_u_final = _lead_u(pose, 0.0)
	process_priority = 100      # after the camera rig has moved (its stage_b is this frame's)
	group.visible = false
	_place()


func _process(_delta: float) -> void:
	_place()


# ---- where the group is ----

func _place() -> void:
	if group == null:
		return
	var b := 0.0
	var pose: Array = []
	if _force:
		b = 1.0
		pose = Rail.table_pose()
	else:
		if _rig == null and is_inside_tree():
			_rig = get_tree().get_first_node_in_group("casino_camera")
		if _rig != null:
			var comparing: bool = _rig.look != null and _rig.look.compare_mode != 0
			b = 0.0 if comparing else clampf(float(_rig.stage_b), 0.0, 1.0)
			pose = Rail.stage_pose(Rail.ease_s(float(_rig.s_cam)), b)
	var g: float = smoothstep(B_IN, 1.0, b)
	if g <= 0.0 or pose.is_empty():
		group.visible = false
		return
	group.visible = true
	if b >= 0.9999:
		group.position = Vector3.ZERO
		return
	# slide left along the plane until the leading edge sits where the schedule wants it
	var want: float = lerpf(U_OUT, _u_final, g)
	var lo := 0.0
	var hi := 60.0
	for _i in 22:
		var mid: float = (lo + hi) * 0.5
		if _lead_u(pose, mid) > want:
			lo = mid
		else:
			hi = mid
	group.position = -_rt * hi


## the rightmost frame column of the leading edge, with the group slid `off` meters to the left
func _lead_u(pose: Array, off: float) -> float:
	var u := -1.0e9
	for p in _lead:
		var q: Vector2 = Rail.project(pose, p - _rt * off)
		if q.is_finite():
			u = maxf(u, q.x)
	return u


# ---- layout helpers (the table camera's frame) ----

func _pt(s: float, y: float, d: float) -> Vector3:
	return _foot + _rt * s + Vector3(0.0, y, 0.0) + _hd * d


## frame pixel of the table pose -> (s, y) on the plane d
func _sy(pose: Array, u: float, v: float, d: float) -> Vector2:
	var basis := Basis.from_euler(Vector3(deg_to_rad(-float(pose[4])), deg_to_rad(-float(pose[3])), 0.0))
	var f: float = pose[5]
	var dirv: Vector3 = basis * Vector3((u - float(pose[6])) / f, -(v - float(pose[7])) / f, -1.0)
	var cam := Vector3(pose[0], pose[1], pose[2])
	var p: Vector3 = cam + dirv * (d / dirv.dot(_hd))
	return Vector2((p - _foot).dot(_rt), p.y)


## a closed slab: profile (s, y) on the plane d0, pushed back to d1
func _slab(b, prof: Array, d0: float, d1: float, shade) -> void:
	var ca := PackedVector3Array()
	var cb := PackedVector3Array()
	for q in prof:
		ca.append(_pt(q.x, q.y, d0))
		cb.append(_pt(q.x, q.y, d1))
	b.loft(ca, cb, shade)


## one flat tone per facing: front (toward the camera), side (toward the table's light, the
## right), top, and the rest
func _tones(front: String, side: String, top: String, rest: String = C_DARK) -> Callable:
	var c_front := Color(front)
	var c_side := Color(side)
	var c_top := Color(top)
	var c_rest := Color(rest)
	var nf: Vector3 = -_hd
	var nr: Vector3 = _rt
	return func(_p: Vector3, n: Vector3) -> Color:
		if n.y > 0.5:
			return c_top
		if n.dot(nf) > 0.7:
			return c_front
		if n.dot(nr) > 0.7:
			return c_side
		return c_rest


# ---- the pieces ----

func _balustrade(b, pose: Array) -> void:
	var a: Vector2 = _sy(pose, RAIL_A.x, RAIL_A.y, D_BAL)
	var c: Vector2 = _sy(pose, RAIL_B.x, RAIL_B.y, D_BAL)
	var k: float = (c.y - a.y) / (c.x - a.x)        # the handrail's slope (it descends to the right)
	var top := func(s: float) -> float: return a.y + k * (s - a.x)
	var s0: float = a.x
	var s1: float = c.x
	# handrail: dark face, warm lit top
	_slab(b, [Vector2(s0, top.call(s0) - RAIL_H), Vector2(s1, top.call(s1) - RAIL_H), Vector2(s1, top.call(s1)), Vector2(s0, top.call(s0))],
		D_BAL - 0.03, D_BAL - 0.03 + RAIL_D, _tones(C_RAIL, C_RAIL, C_RAIL_TOP))
	# stringer: the same line lower down, a duller lit top
	var st := func(s: float) -> float: return top.call(s) - STR_DROP
	_slab(b, [Vector2(s0, st.call(s0) - STR_H), Vector2(s1, st.call(s1) - STR_H), Vector2(s1, st.call(s1)), Vector2(s0, st.call(s0))],
		D_BAL - 0.02, D_BAL + 0.13, _tones(C_STRINGER, C_STRINGER, C_STRINGER_TOP))
	# the flank under it, down to the floor
	_slab(b, [Vector2(s0, 0.0), Vector2(s1, 0.0), Vector2(s1, st.call(s1) - STR_H + 0.01), Vector2(s0, st.call(s0) - STR_H + 0.01)],
		D_BAL, D_BAL + 0.11, _tones(C_FLANK, C_FLANK, C_FLANK, C_FLANK))
	# square balusters between stringer and handrail
	var bal: Callable = _tones(C_BALUSTER, C_BALUSTER_LIT, C_BALUSTER)
	var s: float = s0 + 0.06
	while s + BAL_W < s1:
		var e: float = s + BAL_W
		_slab(b, [Vector2(s, st.call(s) - 0.01), Vector2(e, st.call(e) - 0.01), Vector2(e, top.call(e) - RAIL_H + 0.01), Vector2(s, top.call(s) - RAIL_H + 0.01)],
			D_BAL + 0.01, D_BAL + 0.01 + BAL_W, bal)
		s += BAL_STEP
	for y in [0.0, st.call(s1) - STR_H, st.call(s1), top.call(s1) - RAIL_H, top.call(s1)]:
		_lead.append(_pt(s1, y, D_BAL - 0.03))
		_lead.append(_pt(s1, y, D_BAL + 0.14))
