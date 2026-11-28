extends "res://regions/nav.gd"
## Corner test: scene 1's colliders, with the landing opened on its right side and the street
## behind the right building added (floor y = the landing's, d 76 .. 90, running +X).

const STREET_X_END := 72.5     ## the walker's end stop down the street
const STREET_DN := 76.2         ## south side: the back of the right building
const STREET_DF := 89.8         ## north side: the street's parapet


## The rebuilt walkway is straight (anchor "walkway_straight") and ends in the portal of the
## right-edge block (anchor "right_edge_block"); scene 1's railing line was skewed and its south
## end was a wall along a view ray.
func _walkway() -> void:
	var anchors: Dictionary = b.registry.get("anchors", {})
	if not anchors.has("walkway_straight"):
		super._walkway()
		return
	var ws: Dictionary = anchors["walkway_straight"]
	var x_rail: float = float(ws["x_rail"])
	var d_s: float = float(ws["d_south"])
	var d_back: float = d_s
	if anchors.has("right_edge_block"):
		var re: Dictionary = anchors["right_edge_block"]
		var dn: float = float(re["d_north"])
		var px0: float = float(re["portal_x0"])
		var px1: float = float(re["portal_x1"])
		d_back = float(re["portal_d_back"])
		# the block's north face either side of the portal, and the portal's three walls
		_wall(float(re["x_west"]), dn, px0, dn, WALL_H, 0.6, -0.2, 1.0)
		_wall(px1, dn, 26.0, dn, WALL_H, 0.6, -0.2, 1.0)
		_wall(px0, d_back, px1, d_back, WALL_H, 0.6, -0.2, 1.0)
		_wall(px0, d_back, px0, dn, WALL_H, 0.6, -0.2, -1.0)
		_wall(px1, d_back, px1, dn, WALL_H, 0.6, -0.2, 1.0)
	else:
		_wall(x_rail - 1.0, d_s, 26.0, d_s, WALL_H, 0.6, -0.2, 1.0)
	_floor(float(ws["x_edge"]) - 0.5, 26.0, d_back - 0.5, float(ws["d_north"]))
	_wall(x_rail, float(ws["rail_d_south"]) - 0.3, x_rail, float(ws["rail_d_north"]), RAIL_H, 0.25)
	for w in WALLS:
		_wall(float(w[0]), float(w[1]), float(w[0]), float(w[2]), WALL_H, 0.6, -0.2, 1.0)


## The rebuilt left bridge (anchor "left_bridge_deck"): railings on both edges, the far edge
## 0.85 m nearer than scene 1's collider had it.
func _left_bridge() -> void:
	var anchors: Dictionary = b.registry.get("anchors", {})
	if not anchors.has("left_bridge_deck") or not anchors.has("walkway_straight"):
		super._left_bridge()
		return
	var lb: Dictionary = anchors["left_bridge_deck"]
	var x1: float = float(anchors["walkway_straight"]["x_rail"])
	var d0: float = float(lb.get("rail_d", lb["d0"]))
	var d1: float = float(lb["d1"]) + 0.1
	_floor(BRIDGE_X0 - 1.0, BRIDGE_X1 + 1.2, float(lb["d0"]), d1 + 0.3)
	_wall(BRIDGE_X0 - 1.0, d0, x1, d0, RAIL_H, 0.25, -0.2, 1.0)
	_wall(BRIDGE_X0 - 1.0, d1, X_PLATFORM_L, d1, RAIL_H, 0.25, -0.2, -1.0)
	_wall(BRIDGE_CAP_X, d0 - 0.5, BRIDGE_CAP_X, d1 + 0.5, WALL_H, 0.4, -0.2, -1.0)


## north end of the plaza's chasm-edge railing = the bridge's far railing
func _bridge_far_d(anchors: Dictionary) -> float:
	if anchors.has("left_bridge_deck"):
		return float(anchors["left_bridge_deck"]["d1"]) + 0.1
	return BRIDGE_D1


## The rebuilt junction publishes anchor "gallery_at_grade": its gallery is a plain ramp that
## continues the stair-base strip north, entered from the plaza without a hidden access ramp.
## "upper_walkway_quad" is then its floor [rail side south, wall side south, wall side north,
## rail side north]. Without that anchor the junction is still scene 1's and so are its colliders.
func _junction_plaza(anchors: Dictionary) -> void:
	if not anchors.has("gallery_at_grade"):
		super._junction_plaza(anchors)
		return
	var q: PackedVector3Array = anchors.get("upper_walkway_quad", PackedVector3Array(GALLERY_FALLBACK))
	# chasm edge of the plaza beyond the bridge, closed all the way
	_wall(X_PLATFORM_L, _bridge_far_d(anchors), X_PLATFORM_L, D_PLATFORM_END, RAIL_H, 0.25)
	# stair base strip x 14.6 .. 17.1 from d 77; open at its north end, where the ramp goes on
	var d_ramp: float = Builder.depth(q[0])
	_floor(J_BASE_X - 0.5, J_X0 + 0.5, D_PLATFORM_END - 1.0, maxf(J_DF, d_ramp) + 0.5)
	_wall(J_BASE_X, D_PLATFORM_END, J_BASE_X, d_ramp, RAIL_H, 0.25)
	_wall(J_BASE_X, d_ramp, q[0].x, d_ramp, RAIL_H, 0.25)


func _gallery(anchors: Dictionary) -> void:
	if not anchors.has("gallery_at_grade"):
		super._gallery(anchors)
		return
	var q: PackedVector3Array = anchors.get("upper_walkway_quad", PackedVector3Array(GALLERY_FALLBACK))
	if q.size() != 4:
		return
	var tris := PackedVector3Array()
	var nx := 8
	var ny := 3
	for i in nx:
		for j in ny:
			var p00: Vector3 = _bil(q[0], q[1], q[2], q[3], float(i) / nx, float(j) / ny)
			var p10: Vector3 = _bil(q[0], q[1], q[2], q[3], float(i + 1) / nx, float(j) / ny)
			var p01: Vector3 = _bil(q[0], q[1], q[2], q[3], float(i) / nx, float(j + 1) / ny)
			var p11: Vector3 = _bil(q[0], q[1], q[2], q[3], float(i + 1) / nx, float(j + 1) / ny)
			tris.append_array(PackedVector3Array([p00, p10, p11, p00, p11, p01]))
	_trimesh(tris)
	_wall3(q[0], q[3], RAIL_H, 0.25, 0.0)     # railing on the canyon side
	_wall3(q[1], q[2], WALL_H, 0.5, 0.0)      # the building along the ramp
	_wall3(q[3], q[2], WALL_H, 0.4, 0.0)      # the closed north end


func _stairs_and_landing(anchors: Dictionary) -> void:
	var dn: float = J_DN
	var df: float = J_DF
	var x_top: float = J_X_TOP
	var h: float = J_H
	var p0 := W(J_X0 - 0.1, (dn + df) * 0.5)
	var p1 := W(x_top, (dn + df) * 0.5, h)
	var width: float = df - dn - 0.4
	if anchors.has("stairs_ramp"):
		var r: Array = anchors["stairs_ramp"]
		p0 = r[0]
		p1 = r[1]
		width = float(r[2])
		h = p1.y
	_wall(J_X_STRINGER, dn, x_top + 0.2, dn, h + 1.2, 0.3, -0.2, 1.0)
	_wall(J_X0 + 0.3, df, x_top + 0.2, df, h + 1.2, 0.3, -0.2, -1.0)
	# Stairs, landing and street as ONE surface (a ramp over the steps, then the floor from the
	# top step to the end stop). Scene 1 uses a ramp box and a floor box; where the two boxes
	# meet at the top step the walker's capsule catches on the floor box's edge and he never
	# gets onto the landing. One mesh with shared corners has no such edge.
	var zn: float = -dn
	var zf: float = -df
	var a0 := Vector3(p0.x, p0.y, zn)
	var a1 := Vector3(p0.x, p0.y, zf)
	var t0 := Vector3(p1.x, h, zn)
	var t1 := Vector3(p1.x, h, zf)
	var e0 := Vector3(STREET_X_END + 1.0, h, zn)
	var e1 := Vector3(STREET_X_END + 1.0, h, zf)
	_trimesh(PackedVector3Array([a0, t0, t1, a0, t1, a1, t0, e0, e1, t0, e1, t1]))
	_wall(x_top, STREET_DN - 0.3, STREET_X_END, STREET_DN - 0.3, WALL_H, 0.6, h - 0.1, 1.0)
	_wall(x_top, STREET_DF + 0.2, STREET_X_END, STREET_DF + 0.2, WALL_H, 0.6, h - 0.1, -1.0)
	_wall(STREET_X_END, dn, STREET_X_END, df, WALL_H, 0.6, h - 0.1, 1.0)
