extends Node3D
## Physics copies of the city's existing opaque geometry, without changing its generators.
## Generated surfaces carry floors, towers, bridges, docks and rails. Their exact triangle
## mesh supports both the walker and ship. The separate opaque decor mesh includes real
## viaducts, ledges and distant rooftops too; non-architectural sky/clouds stay non-solid.
## Hand-built meshes are flight-only except the casino / Courier service docks, which had
## no walk navigation. Existing MERIDIAN and Kreuzung walk ramps remain authoritative.
## Building swaps are checked once a second; city rebuilds refresh immediately.

const Handbuilt = preload("res://openworld/lots/handbuilt.gd")
const FLIGHT_LAYER := 1 << 3
const WALK_LAYER := 1
const SCAN_SECONDS := 1.0
const PILOT_MASK := WALK_LAYER | 4  # Existing walk navigation and the parked vehicle.
const NAV_PROBE_UP := 0.12
const NAV_PROBE_DOWN := 0.35

var _city: Node
var _bodies: Dictionary = {}  # mesh instance id -> {source, mesh, body, triangles}
var _scan_time := 0.0
var last_build_ms := 0
var triangle_count := 0


func setup(_world, _opts: Dictionary) -> void:
	name = "SpeederCityCollision"
	add_to_group("speeder_world_collision")
	_city = get_tree().get_first_node_in_group("openworld_city")
	if _city == null:
		set_physics_process(false)
		return
	_city.rebuilt.connect(refresh)
	refresh()


func _physics_process(delta: float) -> void:
	_scan_time -= delta
	if _scan_time <= 0.0:
		_scan_time = SCAN_SECONDS
		refresh()


func refresh() -> void:
	if not is_instance_valid(_city):
		return
	var started := Time.get_ticks_msec()
	var candidates: Dictionary = {}
	# Both opaque city meshes are solid: older decoration includes visible viaducts
	# and roof terraces that the freely flying ship can now visit.
	var generated = _city.get("_build")
	if is_instance_valid(generated):
		var mesh := generated.get_node_or_null("surfaces") as MeshInstance3D
		if mesh != null:
			candidates[mesh.get_instance_id()] = [mesh, FLIGHT_LAYER | WALK_LAYER]
		var decor := generated.get_node_or_null("decor/surfaces") as MeshInstance3D
		if decor != null:
			candidates[decor.get_instance_id()] = [decor, FLIGHT_LAYER]
	var handbuilt := _city.get_node_or_null("handbuilt")
	if handbuilt != null:
		_collect_handbuilt(handbuilt, candidates)
	var changed := false
	for id in _bodies.keys():
		var entry: Dictionary = _bodies[id]
		var source = entry["source"]
		if not candidates.has(id) or not is_instance_valid(source) or source.mesh != entry["mesh"]:
			var old: StaticBody3D = entry["body"]
			old.collision_layer = 0  # No stale blocker remains until the deferred deletion.
			old.queue_free()
			_bodies.erase(id)
			changed = true
	for id in candidates:
		var pair: Array = candidates[id]
		var source := pair[0] as MeshInstance3D
		if source.mesh == null:
			continue
		if not _bodies.has(id):
			_add_mesh(source, int(pair[1]))
			changed = true
		if _bodies.has(id):
			var body := _bodies[id]["body"] as StaticBody3D
			body.global_transform = source.global_transform
			body.collision_layer = int(pair[1]) if source.is_visible_in_tree() else 0
	if changed:
		triangle_count = 0
		for entry in _bodies.values():
			triangle_count += int(entry["triangles"])
		last_build_ms = Time.get_ticks_msec() - started
		print("[speeder collision] %d meshes, %d triangles, %d ms; opaque architecture, no duplicate walk ramps" % [
			_bodies.size(), triangle_count, last_build_ms])


func _collect_handbuilt(handbuilt: Node, out: Dictionary) -> void:
	for building in handbuilt.buildings:
		if not is_instance_valid(building) or not is_instance_valid(building.content):
			continue
		var cfg = load(building.scene_path)
		if cfg == null:
			continue
		for region in cfg.REGIONS:
			if String(region) in ["env", "nav"]:
				continue
			var node: Node = building.content.get_node_or_null(String(region))
			if node == null:
				continue
			var walkable_dock: bool = (building.bname == "casino" and region == "dock") or (building.bname == "press" and region == "hall")
			_collect_surfaces(node, FLIGHT_LAYER | (WALK_LAYER if walkable_dock else 0), out)
	if is_instance_valid(handbuilt.place):
		# Whitelist static regions; exclude the moving train, people and invisible nav.
		for region in Handbuilt.PLACE + ["link"]:
			var node: Node = handbuilt.place.get_node_or_null(String(region))
			if node != null:
				_collect_surfaces(node, FLIGHT_LAYER, out)


func _collect_surfaces(node: Node, layer: int, out: Dictionary) -> void:
	if node is MeshInstance3D and node.name == "surfaces":
		out[node.get_instance_id()] = [node, layer]
	for child in node.get_children():
		# Inside-check twins and any already-created physics proxies are never sources.
		if child.name == "inside_check" or child is CollisionObject3D:
			continue
		_collect_surfaces(child, layer, out)


func _add_mesh(source: MeshInstance3D, layer: int) -> void:
	var shape := source.mesh.create_trimesh_shape() as ConcavePolygonShape3D
	if shape == null:
		return
	shape.backface_collision = true
	var body := StaticBody3D.new()
	body.name = "CitySurface_%d" % source.get_instance_id()
	body.collision_layer = layer
	body.collision_mask = 0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	body.global_transform = source.global_transform
	_bodies[source.get_instance_id()] = {
		"source": source, "mesh": source.mesh, "body": body,
		"triangles": shape.get_faces().size() / 3,
	}


func body_count() -> int:
	return _bodies.size()


## Keep the authored smooth stair ramps when they actually support this walker. Else
## use the visible city's exact surfaces too, so newly visited roofs and terraces have
## a floor. A far-below nav slab must not switch off the roof the pilot stands on.
func walker_mask_at(feet: Vector3) -> int:
	var ray := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * NAV_PROBE_UP,
		feet - Vector3.UP * NAV_PROBE_DOWN, WALK_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	# The city's established walker accepts stairs up to 66 degrees (cos = .407).
	if not hit.is_empty() and hit.normal.y >= 0.4:
		return PILOT_MASK
	return PILOT_MASK | FLIGHT_LAYER
