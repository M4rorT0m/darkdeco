extends Node
## Camera-only obstruction bodies for the walk camera (openworld/walk/follow_cam.gd), built LAZILY
## near the walker. Scene 6's camera (cornertest_b/camera_transfer/camera.gd _build_camera_collision)
## copies every "surfaces" mesh of its regions once at start; the open world is far too big for that,
## so here only the hand-built content is used (openworld/lots/handbuilt.gd: the Kreuzung place and
## the installed buildings, e.g. MERIDIAN in F4), and only meshes whose bounds come within RADIUS of
## the walker get a body. The generated city (towers, decks) gets none.
##
## Live rebuilds: the buildings (openworld/lots/buildings/building.gd) swap in new meshes when their
## files change, and the place moves when the layer gap changes. Every SCAN_S the candidate list is
## re-read; a body whose mesh instance is gone or whose mesh changed is dropped (and rebuilt on demand),
## and every body takes its mesh's current global transform.

const MASK := 1 << 20      ## camera-only layer (scene 6: CAMERA_COLLISION_MASK); the walker never collides with it
const RADIUS := 90.0       ## m: meshes whose bounds come this close to the walker get a body
const SCAN_S := 1.0        ## s between candidate scans

var _bodies := {}          ## MeshInstance3D instance id -> [MeshInstance3D, Mesh, StaticBody3D]
var _cands: Array = []     ## MeshInstance3D named "surfaces" under the hand-built root
var _scan_t := 0.0
var _root: Node


func _handbuilt_root() -> Node:
	if _root != null and is_instance_valid(_root) and _root.is_inside_tree():
		return _root
	_root = null
	if not is_inside_tree():
		return null
	var city := get_tree().get_first_node_in_group("openworld_city")
	if city != null:
		_root = city.get_node_or_null("handbuilt")
	return _root


## Call every physics frame with the walker's position; force = rescan now (after a rebuild).
func update(center: Vector3, delta: float, force := false) -> void:
	_scan_t -= delta
	if not force and _scan_t > 0.0:
		return
	_scan_t = SCAN_S
	_rescan()
	for id in _bodies.keys():
		var e: Array = _bodies[id]
		var mi = e[0]
		if not is_instance_valid(mi) or not (mi as MeshInstance3D).is_inside_tree() or (mi as MeshInstance3D).mesh != e[1]:
			(e[2] as Node).queue_free()
			_bodies.erase(id)
			continue
		(e[2] as StaticBody3D).global_transform = (mi as MeshInstance3D).global_transform
	for mi in _cands:
		if not is_instance_valid(mi):
			continue
		var m := mi as MeshInstance3D
		if _bodies.has(m.get_instance_id()) or m.mesh == null or not m.is_visible_in_tree():
			continue
		var box: AABB = m.global_transform * m.get_aabb()
		if box.grow(RADIUS).has_point(center):
			_add_body(m)


func _rescan() -> void:
	_cands.clear()
	var root := _handbuilt_root()
	if root == null:
		return
	var todo: Array[Node] = [root]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		for c in n.get_children():
			todo.append(c)
		if n is MeshInstance3D and n.name == "surfaces":
			_cands.append(n)


func _add_body(m: MeshInstance3D) -> void:
	var shape := m.mesh.create_trimesh_shape() as ConcavePolygonShape3D
	if shape == null:
		return
	shape.backface_collision = true
	var body := StaticBody3D.new()
	body.name = "CameraOnly_%d" % m.get_instance_id()
	body.collision_layer = MASK
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	body.global_transform = m.global_transform
	_bodies[m.get_instance_id()] = [m, m.mesh, body]


func body_count() -> int:
	return _bodies.size()
