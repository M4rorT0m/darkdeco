extends RefCounted
## Walkable bodies around a T-shaped canyon mouth. No crossing of the 90m broad canyon.
## Floors and rail barriers occupy collision layer 1; building walls use layer 2.
const B = preload("res://scripts/builder.gd")
const L = preload("res://cornertest_b/junction/layout.gd")
const OldBridge = preload("res://regions/left_bridge.gd")
const OldJunction = preload("res://regions/junction.gd")
const OldNav = preload("res://regions/nav.gd")
const OldWalkway = preload("res://regions/walkway.gd")
const Geo = preload("res://scripts/geo_buffer.gd")
const BRIDGE_NEAR_D := OldBridge.D0 + 0.08
const BRIDGE_FAR_D := (OldBridge.D_KERB + OldBridge.D1) * 0.5
const FLOOR := {"all": "#394147", "fog": 0.0, "light": 0.0}
const BODY := {"all": "#18252d", "top": "#394147", "fog": 0.0, "light": 0.0}
const RAIL := {"all": "#132129", "fog": 0.0, "light": 0.0}
const RAIL_OPTS := {"height": 1.05, "spacing": 2.15, "post_w": 0.055, "rail_w": 0.065, "rail_h": 0.05}
var b
var _rail_posts: Dictionary = {}
var _access_edges := PackedVector3Array()

func build(builder) -> void:
	b = builder
	b.fog = 0.0
	b.light = 0.0
	_original_bridge()
	_original_junction()
	# Long sides of the original narrow approach. Their upper ends meet the oblique
	# bank strips exactly; the open edge turns into the bank rail without a load gate.
	_deck(PackedVector3Array([
		B.Wd(L.MAIN_X_EDGE, 0, 15), B.Wd(L.MAIN_X_WALL, 0, 15),
		B.Wd(L.MAIN_X_WALL, 0, OldJunction.STAIR_BASE_D0), B.Wd(L.MAIN_X_EDGE, 0, OldJunction.STAIR_BASE_D0),
	]), 1.05, -0.03)
	# The original painted stair-base floor stays exactly at y=0. Its supporting
	# extension sits slightly below it, avoiding coplanar repainting / z-fighting.
	_deck(PackedVector3Array([
		B.Wd(L.MAIN_X_EDGE, -0.025, OldJunction.STAIR_BASE_D0), B.Wd(L.MAIN_X_WALL, -0.025, OldJunction.STAIR_BASE_D0),
		B.Wd(L.MAIN_X_WALL, -0.025, OldJunction.DF), B.Wd(L.MAIN_X_EDGE, -0.025, OldJunction.DF),
	]))
	_deck(PackedVector3Array([
		B.Wd(L.MAIN_X_EDGE, 0, OldJunction.DF), B.Wd(L.MAIN_X_WALL, 0, OldJunction.DF),
		L.point_on_bank(L.MAIN_X_WALL, L.BANK_PATH_OUTER_W),
		L.point_on_bank(L.MAIN_X_EDGE, L.BANK_PATH_OUTER_W),
	]))
	_deck(PackedVector3Array([
		B.Wd(L.LEFT_X_WALL, 0, 15), B.Wd(L.LEFT_X_EDGE, 0, 15),
		L.point_on_bank(L.LEFT_X_EDGE, L.BANK_PATH_OUTER_W),
		L.point_on_bank(L.LEFT_X_WALL, L.BANK_PATH_OUTER_W),
	]))
	_bank_strip(-95.0, L.LEFT_X_WALL)
	_bank_strip(L.MAIN_X_WALL, 139.0)
	_railing_network()
	# Large supports only, continuing into the canyon. No miniature CG brackets.
	for d in [29.0, 48.0, 73.0]:
		b.box_d(L.MAIN_X_EDGE, L.MAIN_X_EDGE + 2.6, -125, -1.0, d, d + 2.5, BODY)
	for x in [-77.0, -45.0, 47.0, 87.0, 124.0]:
		var plan := PackedVector2Array()
		for q in [Vector2(x - 1.5, -25.0), Vector2(x + 1.5, -25.0), Vector2(x + 1.5, -23.0), Vector2(x - 1.5, -23.0)]:
			plan.append(Vector2(q.x, L.bank_depth(q.x, q.y)))
		b.prism_y(plan, -125, -1.0, BODY)
	_flush_rail_posts()
	b.anchor("junction_main_entry", B.Wd(19.293, 0, 34.667))
	b.anchor("junction_corner", L.point_on_bank(19.3, -26.0))
	b.anchor("junction_bank_mid", L.point_on_bank(65.0, -26.0))


func _bank_strip(x0: float, x1: float) -> void:
	_deck(PackedVector3Array([L.point_on_bank(x0), L.point_on_bank(x1),
		L.point_on_bank(x1, L.BANK_PATH_OUTER_W), L.point_on_bank(x0, L.BANK_PATH_OUTER_W)]))


func _railing_network() -> void:
	# One connected outline follows each exposed edge. Both bridge mouths stay open
	# across their full width; no rail crosses the floor at a side-path junction.
	_bridge_near_completion()
	var bridge_shade := {"all": OldBridge.RAIL, "fog": 0.0, "light": 0.0}
	_rail(PackedVector3Array([B.Wd(L.LEFT_X_EDGE, 0, BRIDGE_FAR_D),
		B.Wd(L.MAIN_X_EDGE, 0, BRIDGE_FAR_D)]), bridge_shade)
	_rail(PackedVector3Array([B.Wd(L.LEFT_X_WALL, 0, 15), B.Wd(L.LEFT_X_EDGE, 0, 15),
		B.Wd(L.LEFT_X_EDGE, 0, BRIDGE_NEAR_D)]))
	_rail(PackedVector3Array([B.Wd(L.LEFT_X_EDGE, 0, BRIDGE_FAR_D),
		L.point_on_bank(L.LEFT_X_EDGE, L.BANK_PATH_OUTER_W),
		L.point_on_bank(-95, L.BANK_PATH_OUTER_W), L.point_on_bank(-95)]))
	# The gallery access guard joins these two posts at its actual cliff crossing.
	var before_access := Vector3(_access_edges[0].x, 0, _access_edges[0].z)
	var after_access := Vector3(_access_edges[1].x, 0, _access_edges[1].z)
	_rail(PackedVector3Array([B.Wd(L.MAIN_X_EDGE, 0, BRIDGE_FAR_D), before_access]))
	_rail(PackedVector3Array([after_access, L.point_on_bank(L.MAIN_X_EDGE, L.BANK_PATH_OUTER_W),
		L.point_on_bank(139, L.BANK_PATH_OUTER_W), L.point_on_bank(139)]))
	# The approach's end rail meets the original outer rail and the actual wall,
	# rather than extending through the building to the underlying slab bounds.
	_rail(PackedVector3Array([B.Wd(OldWalkway.edge_x(15) - 0.03, 0, 15), B.Wd(22.9, 0, 15)]))
	b.anchor("junction_bridge_opening", Vector2(BRIDGE_NEAR_D, BRIDGE_FAR_D))
	b.anchor("junction_gallery_opening", _access_edges)


func _bridge_near_completion() -> void:
	var shade := {"all": OldBridge.RAIL, "fog": 0.0, "light": 0.0}
	var main_x: float = OldWalkway.edge_x(BRIDGE_NEAR_D) - 0.03
	var main_top := _walkway_rail_at(BRIDGE_NEAR_D, true)
	var main_mid := _walkway_rail_at(BRIDGE_NEAR_D, false)
	var top_start := B.Wd((736.5 - B.U0) * BRIDGE_NEAR_D / B.F,
		(OldBridge._y_at(509.0, BRIDGE_NEAR_D) + OldBridge._y_at(510.4, BRIDGE_NEAR_D)) * 0.5, BRIDGE_NEAR_D)
	var mid_start := B.Wd((745.5 - B.U0) * BRIDGE_NEAR_D / B.F,
		(OldBridge._y_at(516.0, BRIDGE_NEAR_D) + OldBridge._y_at(517.3, BRIDGE_NEAR_D)) * 0.5, BRIDGE_NEAR_D)
	b.beam(top_start, main_top, 0.06, 0.08, shade)
	b.beam(mid_start, main_mid, 0.05, 0.074, shade)
	var intermediate_x: float = (10.83875 + main_x) * 0.5
	var t: float = (intermediate_x - top_start.x) / (main_top.x - top_start.x)
	_remember_rail_post(B.Wd(intermediate_x, 0, BRIDGE_NEAR_D), top_start.lerp(main_top, t).y + 0.04, 0.10, shade)
	_remember_rail_post(B.Wd(L.LEFT_X_EDGE, 0, BRIDGE_NEAR_D), OldBridge._y_at(509.0, BRIDGE_NEAR_D), 0.10, shade)
	_remember_rail_post(B.Wd(main_x, 0, BRIDGE_NEAR_D), main_top.y + 0.04, 0.10, shade)
	_barrier(B.Wd(L.LEFT_X_EDGE, 0, BRIDGE_NEAR_D), B.Wd(main_x, 0, BRIDGE_NEAR_D))


func _walkway_rail_at(depth: float, top: bool) -> Vector3:
	var bases: PackedVector3Array = b.registry["anchors"]["walkway_railing_posts"]
	var heights: Array = OldWalkway.TOP_V if top else OldWalkway.MID_V
	for i in range(bases.size() - 1):
		var da: float = B.depth(bases[i])
		var dc: float = B.depth(bases[i + 1])
		if depth <= da and depth >= dc:
			var a: Vector3 = bases[i] + Vector3.UP * (B.CAM.y - (float(heights[i]) - B.V0) * da / B.F)
			var c: Vector3 = bases[i + 1] + Vector3.UP * (B.CAM.y - (float(heights[i + 1]) - B.V0) * dc / B.F)
			return a.lerp(c, (da - depth) / (da - dc))
	return B.Wd(OldWalkway.edge_x(depth) - 0.03, 1.05 if top else 0.525, depth)


func _gallery_navigation_and_rails(nav, anchors: Dictionary) -> void:
	var q: PackedVector3Array = anchors["upper_walkway_quad"]
	var access: PackedVector3Array = anchors["upper_walkway_access"]
	# The old fixed-camera cap at u604 was inside the visible deck. The model uses
	# the complete original quad and its real outer edge at u581 instead.
	var tris := PackedVector3Array()
	for i in 6:
		for j in 3:
			var p00: Vector3 = OldNav._bil(q[0], q[1], q[2], q[3], float(i) / 6, float(j) / 3)
			var p10: Vector3 = OldNav._bil(q[0], q[1], q[2], q[3], float(i + 1) / 6, float(j) / 3)
			var p01: Vector3 = OldNav._bil(q[0], q[1], q[2], q[3], float(i) / 6, float(j + 1) / 3)
			var p11: Vector3 = OldNav._bil(q[0], q[1], q[2], q[3], float(i + 1) / 6, float(j + 1) / 3)
			tris.append_array(PackedVector3Array([p00, p10, p11, p00, p11, p01]))
	nav._trimesh(tris)
	# Keep the authored front rail intact; only its collider now reaches its real end.
	nav._wall3(q[0], q[3], OldNav.RAIL_H, 0.25, 0.0)
	var t_access: float = clampf(OldNav._closest_t(q[0], q[1], access[1]), 0.1, 0.9)
	var gap: float = 0.8 / q[0].distance_to(q[1])
	var gap_near: Vector3 = q[0].lerp(q[1], t_access - gap)
	var gap_far: Vector3 = q[0].lerp(q[1], t_access + gap)
	var gallery_shade := {"all": OldJunction.C_POST, "fog": 0.0, "light": 0.0}
	var near_height: float = B.CAM.y - (OldJunction.lv(OldJunction.UW_T, OldJunction.UW_U0) - B.V0) * B.depth(q[0]) / B.F - q[0].y
	var far_height: float = B.CAM.y - (OldJunction.lv(OldJunction.UW_T, OldJunction.UW_U1) - B.V0) * B.depth(q[3]) / B.F - q[3].y
	_rail(PackedVector3Array([q[0], gap_near]), gallery_shade, [near_height, 1.05])
	_rail(PackedVector3Array([gap_far, q[1], q[2], q[3]]), gallery_shade, [1.05, 1.05, 1.05, far_height])
	# The existing access ramp already joins these anchors. Its exposed side guards
	# join the main cliff rail, with no guard crossing the ground-level route.
	var horizontal := Vector3(access[1].x - access[0].x, 0, access[1].z - access[0].z).normalized()
	var side := Vector3(-horizontal.z, 0, horizontal.x) * 0.65
	_access_edges.clear()
	for offset in [-side, side]:
		var start: Vector3 = access[0] + offset
		var end: Vector3 = access[1] + offset
		var t: float = (L.MAIN_X_EDGE - start.x) / (end.x - start.x)
		_access_edges.append(start.lerp(end, t))
	# Sort by depth: the near side joins the near opening post, far side the far one.
	if B.depth(_access_edges[0]) > B.depth(_access_edges[1]):
		var swap: Vector3 = _access_edges[0]
		_access_edges[0] = _access_edges[1]
		_access_edges[1] = swap
	_rail(PackedVector3Array([_access_edges[0], gap_near]), gallery_shade)
	_rail(PackedVector3Array([_access_edges[1], gap_far]), gallery_shade)
	# Only the exposed connecting patch needs a visible underside; the original
	# navigation already supplies the ramp and its unchanged approach on the plaza.
	var access_top := PackedVector3Array([_access_edges[0], _access_edges[1], gap_far, gap_near])
	var access_bottom := PackedVector3Array()
	for p in access_top:
		access_bottom.append(p - Vector3(0, 0.18, 0))
	b.loft(access_top, access_bottom, {"all": "#25343c", "top": "#615950", "fog": 0.0, "light": 0.0})
	b.anchor("junction_gallery_boundary", q)


func _original_junction() -> void:
	var node := Node3D.new()
	node.name = "OriginalJunction"
	b.root.add_child(node)
	var sub = B.new(node, "original_junction", b.mats, b.registry)
	# Reuse every original vertex, paint sample, lamp and published anchor, with no
	# transformation or replacement geometry. The recess belongs in the building.
	OldJunction.new().build(sub)
	var anchors: Dictionary = b.registry["anchors"]
	var nav = OldNav.new()
	nav.b = sub
	var nav_start: int = node.get_child_count()
	nav._walkway()
	# _walkway creates floor, then its near rail. Replace just that rail collider:
	# it must end at the same bridge corner as the locally clipped reference mesh.
	var blocked_mouth: Node = node.get_child(nav_start + 1)
	blocked_mouth.free()
	nav._wall(OldWalkway.edge_x(OldWalkway.D_NEAR) - 0.03, OldWalkway.D_NEAR,
		OldWalkway.edge_x(BRIDGE_NEAR_D) - 0.03, BRIDGE_NEAR_D, OldNav.RAIL_H, 0.25)
	_gallery_navigation_and_rails(nav, anchors)
	nav._stairs_and_landing(anchors)
	# Reuse the original access endpoints without the fixed-scene end cap at d=90.
	var access: PackedVector3Array = anchors["upper_walkway_access"]
	var access_direction := (access[1] - access[0]).normalized()
	sub.solid_ramp(access[0] - access_direction * 0.6,
		access[1] + access_direction * 0.6, 1.3, 0.3)
	nav._floor(14.6, OldJunction.X0, OldJunction.STAIR_BASE_D0, OldJunction.DF)
	sub.commit()
	# Fill below the ORIGINAL navigation ramp, never above it: exact riser solids
	# would snag the capsule while the original smooth ramp tries to move it upward.
	var stair_ramp: Array = anchors["stairs_ramp"]
	var p0: Vector3 = stair_ramp[0]
	var p1: Vector3 = stair_ramp[1]
	var half_width := Vector3(0, 0, float(stair_ramp[2]) * 0.5)
	var ramp_volume := PackedVector3Array([p0 - half_width, p0 + half_width,
		p1 + half_width, p1 - half_width])
	for p in ramp_volume.duplicate():
		ramp_volume.append(Vector3(p.x, -0.3, p.z))
	_collision_hull(ramp_volume)
	# Close only the previously unseen back / underside, leaving original treads and
	# painted near faces untouched. These backing faces have no separate riser collider.
	var backing := {"all": OldJunction.C_STRINGER, "fog": 0.0, "light": 0.0}
	for k in OldJunction.NR - 1:
		var x0: float = OldJunction.X0 + k * OldJunction.RUN
		var x1: float = x0 + OldJunction.RUN
		var hf: float = (k + 1) * OldJunction.rise_at(OldJunction.DF)
		b.quad(B.Wd(x0, -0.3, OldJunction.DF + 0.01), B.Wd(x1, -0.3, OldJunction.DF + 0.01),
			B.Wd(x1, hf, OldJunction.DF + 0.01), B.Wd(x0, hf, OldJunction.DF + 0.01), backing, Vector3(0, 0, -1))
	b.quad(B.Wd(OldJunction.X0, -0.3, OldJunction.DN), B.Wd(OldJunction.X_TOP, -0.3, OldJunction.DN),
		B.Wd(OldJunction.X_TOP, -0.3, OldJunction.DF + 0.01), B.Wd(OldJunction.X0, -0.3, OldJunction.DF + 0.01), backing, Vector3.DOWN)
	b.quad(B.Wd(OldJunction.X0, -0.3, OldJunction.DN), B.Wd(OldJunction.X_TOP, -0.3, OldJunction.DN),
		B.Wd(OldJunction.X_TOP, 0, OldJunction.DN), B.Wd(OldJunction.X0, 0, OldJunction.DN), backing, Vector3.BACK)
	for side_x in [OldJunction.X0, OldJunction.X_TOP]:
		var normal := Vector3.LEFT if side_x == OldJunction.X0 else Vector3.RIGHT
		b.quad(B.Wd(side_x, -0.3, OldJunction.DN), B.Wd(side_x, -0.3, OldJunction.DF + 0.01),
			B.Wd(side_x, 0, OldJunction.DF + 0.01), B.Wd(side_x, 0, OldJunction.DN), backing, normal)


func _deck(top: PackedVector3Array, thickness: float = 1.05, visual_offset_y: float = 0.0) -> void:
	var bottom := PackedVector3Array()
	var visible_top := PackedVector3Array()
	var visible_bottom := PackedVector3Array()
	for p in top:
		bottom.append(p - Vector3(0, thickness, 0))
		visible_top.append(p + Vector3(0, visual_offset_y, 0))
		visible_bottom.append(p + Vector3(0, visual_offset_y - thickness, 0))
	b.loft(visible_top, visible_bottom, BODY)
	# A convex solid makes the whole slab walkable and closes its sides/bottom.
	var vertices: PackedVector3Array = top.duplicate()
	vertices.append_array(bottom)
	_collision_hull(vertices)


func _collision_hull(vertices: PackedVector3Array) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 1
	var shape := ConvexPolygonShape3D.new()
	shape.points = vertices
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	b.root.add_child(body)


func _rail(path: PackedVector3Array, shade = RAIL, heights: Array = []) -> void:
	for i in range(path.size() - 1):
		var a: Vector3 = path[i]
		var c: Vector3 = path[i + 1]
		var ha: float = float(heights[i]) if not heights.is_empty() else 1.05
		var hc: float = float(heights[i + 1]) if not heights.is_empty() else 1.05
		b.beam(a + Vector3.UP * ha, c + Vector3.UP * hc, 0.065, 0.05, shade)
		b.beam(a + Vector3.UP * ha * 0.5, c + Vector3.UP * hc * 0.5, 0.039, 0.03, shade)
		var spans: int = maxi(1, int(round(a.distance_to(c) / 2.15)))
		for k in range(spans + 1):
			var t: float = float(k) / float(spans)
			_remember_rail_post(a.lerp(c, t), lerpf(ha, hc, t), 0.055, shade)
		_barrier(a, c)


func _remember_rail_post(base: Vector3, height: float, width: float, shade) -> void:
	# A meeting of two rails has one physical corner post, including changes of
	# height at the old bridge and the gallery access. No coincident doubled posts.
	var key := Vector2(roundf(base.x * 10000), roundf(base.z * 10000))
	if _rail_posts.has(key):
		var post: Dictionary = _rail_posts[key]
		post["low"] = minf(float(post["low"]), base.y)
		post["high"] = maxf(float(post["high"]), base.y + height)
		post["width"] = maxf(float(post["width"]), width)
	else:
		_rail_posts[key] = {"x": base.x, "z": base.z, "low": base.y,
			"high": base.y + height, "width": width, "shade": shade}


func _flush_rail_posts() -> void:
	for post in _rail_posts.values():
		b.post(Vector3(post["x"], post["low"], post["z"]),
			float(post["high"]) - float(post["low"]), float(post["width"]), post["shade"])


func _barrier(a: Vector3, c: Vector3) -> void:
	var tangent := Vector3(c.x - a.x, 0, c.z - a.z).normalized()
	var side := Vector3.UP.cross(tangent) * 0.08
	var points := PackedVector3Array([a - side - Vector3.UP * 0.1, a + side - Vector3.UP * 0.1,
		c + side - Vector3.UP * 0.1, c - side - Vector3.UP * 0.1])
	for p in points.duplicate():
		points.append(p + Vector3.UP * 1.4)
	_collision_hull(points)


func _original_bridge() -> void:
	var node := Node3D.new()
	node.name = "OriginalFootbridge"
	b.root.add_child(node)
	var sub = B.new(node, "original_footbridge", b.mats, b.registry)
	var original = OldBridge.new()
	original.build(sub)
	# Only the rail is trimmed at the new left side-path mouth. The original bridge
	# floor, paint and arch stay intact. Its rail method appends the last surface data.
	var probe_root := Node3D.new()
	var probe = B.new(probe_root)
	original._railing(probe)
	sub.surf = clip_rail_tail(sub.surf, sub.surf.verts.size() - probe.surf.verts.size(), 0, L.LEFT_X_EDGE, true)
	sub.target = sub.surf
	probe_root.free()
	sub.commit()
	# Original visible bridge geometry is untouched. Add a walkable collision slab.
	var floor_body = b.solid_between(B.Wd(-17, -0.5, OldBridge.D0), B.Wd(L.MAIN_X_EDGE, 0, OldBridge.D1))
	floor_body.collision_layer = 1
	floor_body.collision_mask = 1
	# Close the original thin deck underneath and along its rear fascia. Keep the
	# original arch opening and its deliberately skewed barrel geometry unchanged.
	b.quad(B.Wd(-17, -1.45, OldBridge.D0), B.Wd(L.MAIN_X_EDGE, -1.45, OldBridge.D0),
		B.Wd(L.MAIN_X_EDGE, -1.45, OldBridge.D1), B.Wd(-17, -1.45, OldBridge.D1), BODY, Vector3.DOWN)
	b.quad(B.Wd(-17, -1.45, OldBridge.D1), B.Wd(L.MAIN_X_EDGE, -1.45, OldBridge.D1),
		B.Wd(L.MAIN_X_EDGE, 0, OldBridge.D1), B.Wd(-17, 0, OldBridge.D1), BODY, Vector3(0, 0, -1))
	# Front silhouette triangles mirrored to the rear give the arch a painted back
	# face as well. Only the additional back-facing copy changes; the reused mesh
	# keeps every original position, normal and colour.
	var back = B.new(node, "footbridge_back", b.mats, b.registry)
	back.fog = 0.0
	back.light = 0.0
	OldBridge.new()._front_face(back)
	var offset := Vector3(0, 0, -(OldBridge.D1 - OldBridge.D0))
	for i in range(0, back.surf.verts.size(), 3):
		for k in [2, 1, 0]:
			var j: int = i + k
			b.surf.add_vertex(back.surf.verts[j] + offset, -back.surf.normals[j], back.surf.colors[j], back.surf.uvs[j], back.surf.uv2s[j])


## Clip only triangles appended by an original rail method. The prefix is copied
## byte-for-value; floors, painted facades and lamps never enter this operation.
## Shared by the local reference Walkway subclass, without touching city sources.
static func clip_rail_tail(buffer, first: int, axis: int, plane: float, keep_greater: bool):
	var result = Geo.new()
	for i in range(first):
		_append_rail_vertex(result, _rail_vertex(buffer, i))
	for i in range(first, buffer.verts.size(), 3):
		var polygon: Array = [_rail_vertex(buffer, i), _rail_vertex(buffer, i + 1), _rail_vertex(buffer, i + 2)]
		var clipped: Array = []
		var previous: Array = polygon[-1]
		var previous_value: float = previous[0][axis]
		var previous_inside: bool = previous_value >= plane if keep_greater else previous_value <= plane
		for current in polygon:
			var current_value: float = current[0][axis]
			var current_inside: bool = current_value >= plane if keep_greater else current_value <= plane
			if current_inside != previous_inside:
				var weight: float = (plane - previous_value) / (current_value - previous_value)
				var crossing: Array = []
				for attribute in range(7):
					crossing.append(previous[attribute].lerp(current[attribute], weight))
				clipped.append(crossing)
			if current_inside:
				clipped.append(current)
			previous = current
			previous_value = current_value
			previous_inside = current_inside
		for k in range(1, clipped.size() - 1):
			_append_rail_vertex(result, clipped[0])
			_append_rail_vertex(result, clipped[k])
			_append_rail_vertex(result, clipped[k + 1])
	return result


static func _rail_vertex(buffer, index: int) -> Array:
	var k: int = index * 4
	return [buffer.verts[index], buffer.normals[index], buffer.colors[index], buffer.uvs[index], buffer.uv2s[index],
		Color(buffer.c0[k], buffer.c0[k + 1], buffer.c0[k + 2], buffer.c0[k + 3]),
		Color(buffer.c1[k], buffer.c1[k + 1], buffer.c1[k + 2], buffer.c1[k + 3])]


static func _append_rail_vertex(buffer, vertex: Array) -> void:
	buffer.add_vertex(vertex[0], vertex[1], vertex[2], vertex[3], vertex[4], vertex[5], vertex[6])
