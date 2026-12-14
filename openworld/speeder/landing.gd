extends RefCounted
## Discover landing places from real nearby surfaces instead of a destination whitelist.
## Ground parking needs a supported hull footprint and standing space. Narrow walkways
## can provide an adjacent hover berth, with an actual supported exit inside the edge.
## No bounds rectangle is treated as a floor: every support check queries the geometry.

const FLIGHT_MASK := 8
const FLOOR_MASK := 9
const STANDING_MASK := 13
const HOVER_HEIGHT := 0.576
const SIDE_HOVER_OFFSET := -0.38
const PIVOT := Vector3(0.3428, 0.93, 0.0)
const HULL_LENGTH := 6.7
const HULL_RADIUS := 1.31
const RANGE := 14.0
const HEIGHT_RANGE := 6.0
const FLOOR_TOLERANCE := 0.10
const UP_NORMAL := 0.92
const EXIT_DISTANCE := 2.15
const EDGE_EXIT_DISTANCE := 2.35

var vehicle: CharacterBody3D
var last_query_us := 0
var last_floor_rays := 0
var last_shape_queries := 0
var _floor_query := PhysicsRayQueryParameters3D.new()
var _body_query := PhysicsShapeQueryParameters3D.new()
var _standing_query := PhysicsShapeQueryParameters3D.new()
var _space: PhysicsDirectSpaceState3D
var _hull := CylinderShape3D.new()
var _footprint := PackedVector2Array()
var _exit_extra := 0.0


func setup(p_vehicle: CharacterBody3D) -> void:
	vehicle = p_vehicle
	_space = vehicle.get_world_3d().direct_space_state
	_floor_query.collision_mask = FLOOR_MASK
	_floor_query.hit_from_inside = false
	_floor_query.hit_back_faces = true
	set_envelope(Vector2(HULL_LENGTH, HULL_RADIUS))
	_body_query.shape = _hull
	# A parked speeder blocks the hull and the walker, but never provides a floor.
	_body_query.collision_mask = FLIGHT_MASK | 4
	_body_query.margin = 0.035
	var standing := CapsuleShape3D.new()
	standing.radius = 0.26
	standing.height = 1.8
	_standing_query.shape = standing
	_standing_query.collision_mask = STANDING_MASK
	_standing_query.margin = 0.01
	var excludes: Array[RID] = [vehicle.get_rid()]
	if is_instance_valid(vehicle.pilot) and is_instance_valid(vehicle.pilot.walker):
		excludes.append(vehicle.pilot.walker.get_rid())
	_body_query.exclude = excludes
	_standing_query.exclude = excludes
	_floor_query.exclude = excludes


func set_envelope(size: Vector2) -> void:
	_hull.height = size.x
	_hull.radius = size.y
	_exit_extra = maxf(0.0, size.y - HULL_RADIUS)
	# Preserve the roadster's clearance at each end, adding intermediate probes
	# for a longer model so narrow holes are still detected.
	var extension := (size.x - HULL_LENGTH) * 0.5
	var front := -3.02 - extension
	var rear := 3.71 + extension
	_footprint = PackedVector2Array([
		Vector2(front, -size.y), Vector2(rear, -size.y),
		Vector2(rear, size.y), Vector2(front, size.y), Vector2.ZERO,
	])
	var side := size.y / HULL_RADIUS
	for x in range(ceili(front + 0.1), floori(rear - 0.1) + 1):
		for z: float in [-side, 0.0, side]:
			_footprint.append(Vector2(x, z))


func hover_height() -> float:
	return clearance_for(_hull.radius)


static func clearance_for(radius: float) -> float:
	# Leave clearance for the hull query's 3.5 cm margin above a solid deck.
	return maxf(HOVER_HEIGHT, radius - PIVOT.y + 0.05)


func find(at: Vector3, heading: float) -> Dictionary:
	var started := Time.get_ticks_usec()
	last_floor_rays = 0
	last_shape_queries = 0
	var best: Dictionary = {}
	var best_score := INF
	var angles := _headings(heading)
	# Search from near to far. Ground under the vehicle normally succeeds on the first seed.
	# Rings also find a real platform when the hull is beside an edge or over its void.
	for radius: float in [0.0, 2.0, 4.0, 7.0, 10.0, 12.5]:
		var samples := 1 if radius == 0.0 else 16
		for i in samples:
			var angle := heading + TAU * float(i) / float(samples)
			var sample := at + Vector3(sin(angle), 0.0, cos(angle)) * radius
			var hit := _floor(sample, at.y + HEIGHT_RANGE, at.y - HEIGHT_RANGE - hover_height())
			if hit.is_empty() or hit.normal.y < UP_NORMAL:
				continue
			var point: Vector3 = hit.position
			# Skinny rail tops and small ornaments cannot act as standing platforms.
			if not _standing_clear(point):
				continue
			for yaw: float in angles:
				var ground := _ground_candidate(point, yaw, hit)
				if not ground.is_empty():
					var score := _score(at, ground, heading)
					if score < best_score:
						best = ground
						best_score = score
					# At the first seed a fitting current heading is exactly the desired pose.
					if radius == 0.0 and absf(wrapf(yaw - heading, -PI, PI)) < 0.01:
						last_query_us = Time.get_ticks_usec() - started
						return best
				for side: float in [1.0, -1.0]:
					var edge := _edge_candidate(point, yaw, side, hit)
					if edge.is_empty() or Vector2(edge.position.x - at.x, edge.position.z - at.z).length() > RANGE:
						continue
					var score := _score(at, edge, heading)
					if score < best_score:
						best = edge
						best_score = score
		# A farther ring cannot improve a sufficiently close berth; it would only add cost.
		if not best.is_empty() and best_score < pow(radius + 1.0, 2.0):
			break
	last_query_us = Time.get_ticks_usec() - started
	return best


func exits(candidate: Dictionary, _heading: float) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for point: Vector3 in candidate.get("exits", []):
		if _standing_clear(point):
			result.append(point)
	return result


func validate(candidate: Dictionary) -> bool:
	if candidate.is_empty() or not candidate.has("position"):
		return false
	var at: Vector3 = candidate.position
	var yaw := float(candidate.heading)
	if not _hull_clear(at, yaw):
		return false
	if bool(candidate.get("ground", false)) and not _footprint_supported(at, yaw):
		return false
	var points := exits(candidate, yaw)
	if points.is_empty():
		return false
	# Refresh the source identity too: a live building rebuild replaces collider nodes.
	var support: Vector3 = points[0]
	var hit := _floor(support, support.y + 0.15, support.y - 0.2)
	if hit.is_empty():
		return false
	candidate["surface_id"] = int(hit.collider_id)
	return true


func _ground_candidate(floor_point: Vector3, heading: float, hit: Dictionary) -> Dictionary:
	var at := floor_point + Vector3.UP * hover_height()
	if not _footprint_supported(at, heading) or not _hull_clear(at, heading):
		return {}
	var basis := Basis(Vector3.UP, heading - PI / 2.0)
	var points: Array[Vector3] = []
	for side: float in [1.0, -1.0]:
		for offset: float in [EXIT_DISTANCE, 1.95]:
			var point := at + basis * Vector3(1.17, 0.0, side * (offset + _exit_extra))
			point.y = floor_point.y
			if _standing_clear(point):
				points.append(point)
	if points.is_empty():
		return {}
	var normal := (at - points[0]) * Vector3(1, 0, 1)
	return _candidate(at, heading, floor_point.y, points, normal.normalized(), true, hit)


func _edge_candidate(exit_point: Vector3, heading: float, side: float, hit: Dictionary) -> Dictionary:
	var basis := Basis(Vector3.UP, heading - PI / 2.0)
	var at := exit_point - basis * Vector3(1.17, 0.0, side * (EDGE_EXIT_DISTANCE + _exit_extra))
	at.y = exit_point.y + SIDE_HOVER_OFFSET
	if not _hull_clear(at, heading):
		return {}
	# Do not invent a side berth through a solid slab. The cabin-to-exit separation is
	# small and fixed; the exit itself was checked for full standing-room support.
	var normal := (at - exit_point) * Vector3(1, 0, 1)
	var points: Array[Vector3] = [exit_point]
	return _candidate(at, heading, exit_point.y, points, normal.normalized(), false, hit)


func _candidate(at: Vector3, heading: float, floor_y: float, points: Array[Vector3],
		normal: Vector3, ground: bool, hit: Dictionary) -> Dictionary:
	return {
		"id": "surface_%d_%.1f_%.1f" % [int(hit.collider_id), at.x, at.z],
		"label": "Freie Bodenfläche" if ground else "Terrasse / Steg",
		"position": at, "heading": heading, "deck_y": floor_y,
		"exit": points[0], "exits": points, "normal": normal,
		"depart": Vector3.UP * 4.0 if ground else normal * 8.0 + Vector3.UP * 3.2,
		"surface_id": int(hit.collider_id), "support": hit.position,
		"dynamic": true, "ground": ground,
	}


func _footprint_supported(at: Vector3, heading: float) -> bool:
	var basis := Basis(Vector3.UP, heading - PI / 2.0)
	var y := at.y - hover_height()
	# Start with corners and centre, then test the intermediate footprint. This catches
	# the city's open courtyards/bridge holes rather than treating an outer AABB as solid.
	for local: Vector2 in _footprint:
		if not _supported(at + basis * Vector3(local.x, 0, local.y), y):
			return false
	return true


func _supported(point: Vector3, y: float) -> bool:
	var hit := _floor(point, y + 0.14, y - 0.2)
	return not hit.is_empty() and hit.normal.y >= UP_NORMAL and absf(hit.position.y - y) <= FLOOR_TOLERANCE


func _standing_clear(at: Vector3) -> bool:
	# Enough continuous floor for a person, not a narrow top bar or a single lucky ray.
	for offset: Vector2 in [Vector2.ZERO, Vector2(-0.4, -0.4), Vector2(0.4, -0.4),
		Vector2(0.4, 0.4), Vector2(-0.4, 0.4)]:
		if not _supported(at + Vector3(offset.x, 0, offset.y), at.y):
			return false
	_standing_query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.94)
	last_shape_queries += 1
	return _space.intersect_shape(_standing_query, 1).is_empty()


func _hull_clear(at: Vector3, heading: float) -> bool:
	_body_query.transform = Transform3D(Basis(Vector3.UP, heading - PI / 2.0), at) * \
		Transform3D(Basis(Vector3.BACK, PI / 2.0), PIVOT)
	last_shape_queries += 1
	return _space.intersect_shape(_body_query, 1).is_empty()


func _floor(point: Vector3, top: float, bottom: float) -> Dictionary:
	_floor_query.from = Vector3(point.x, top, point.z)
	_floor_query.to = Vector3(point.x, bottom, point.z)
	last_floor_rays += 1
	return _space.intersect_ray(_floor_query)


func _headings(incoming: float) -> Array[float]:
	var result: Array[float] = [incoming]
	var axis := roundf(incoming / (PI / 2.0)) * PI / 2.0
	for angle: float in [axis, axis + PI / 2.0, axis - PI / 2.0, axis + PI,
		incoming + PI / 2.0, incoming - PI / 2.0, incoming + PI]:
		var unique := true
		for existing: float in result:
			if absf(wrapf(existing - angle, -PI, PI)) < 0.01:
				unique = false
				break
		if unique:
			result.append(wrapf(angle, -PI, PI))
	return result


func _score(at: Vector3, candidate: Dictionary, heading: float) -> float:
	var d: Vector3 = Vector3(candidate.position) - at
	var turn := absf(wrapf(float(candidate.heading) - heading, -PI, PI))
	return d.x * d.x + d.z * d.z + absf(d.y) * 0.25 + turn * 0.15 + (0.0 if candidate.ground else 1.0)
