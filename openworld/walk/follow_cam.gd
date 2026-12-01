extends Node
## Walk-mode follow camera of the open world, owned by openworld/walk/rig.gd (the scene's CAMERA_RIG).
##
## PORTED FROM cornertest_b/camera_transfer/camera.gd (scene 6's camera): the same follow damping,
## Q / E and right-drag orbit, wheel distance, Tab overview, R back to the auto view and wall
## avoidance. Changes for the open world:
##   * world coordinates: scene 6's local frame is the Kreuzung place's frame, which the open world
##     installs at origin() = (DROP_X, layer_y(SPAWN_LAYER), -DROP_D) (openworld/lots/handbuilt.gd);
##     it is read every frame, so a live layer-gap change moves the route with the place;
##   * the auto view: on the place's stair route the neutral offsets come from scene 6's rail
##     (cornertest/camera_rail.gd pose_at), exactly as in scene 6, so the start frame is the open
##     world's start pose (Plan.START_*). Off that route (east along the street, over the link to
##     MERIDIAN, its plaza) it blends within BLEND_FROM .. BLEND_FROM + BLEND_LEN m into a calm
##     follow view along the guide path (openworld/walk/guide.txt, or --walk-guide=FILE[,FILE...],
##     the files joined in order; "x d" per line, world plan coordinates): the camera stands ON the path PATH_BACK m behind the
##     walker's point on it, PATH_UP m above him, looking at the path PATH_AHEAD m ahead of him, so it
##     stays over walkable ground and shows the way on. Away from the path (GUIDE_NEAR, smooth from
##     GUIDE_SOFT) or without one: BEYOND_ARM behind him along his travel heading. The yaw turns
##     slowly (BEYOND_YAW_RATE), so the view does not swing with every step;
##   * the lens stays the game's shift lens (scripts/look.gd, verticals vertical, style rule 12): an
##     orbit pitch moves the camera up / down on its arm and becomes a vertical lens SHIFT instead
##     of tilting the camera (as openworld/fly_cam.gd's style lens). Only Tab's overview is a
##     perspective, tilted view (a debug map view);
##   * wall avoidance: camera-only copies of the hand-built meshes near the walker
##     (openworld/walk/cam_collide.gd), not of the whole world. Off the place's route the camera
##     keeps him in sight: it rises over an obstruction (e.g. the deck edge at the top of a down ramp
##     between it and the walker), compensated by a lens shift, or to come closer, so that his legs
##     stay in sight on every flight (SEE_CANDIDATES), before it pulls in (scene 6 only pulls in;
##     on the place's stair route that is unchanged).
## Game args: --walk-orbit=deg (turn the auto view right, as scene 6's --orbit),
## --walk-distance=m, --walk-guide=FILE[,FILE...] (x d per line), --walk-log (a line per second).

const Sim = preload("res://scripts/sim.gd")
const Builder = preload("res://scripts/builder.gd")
const Plan = preload("res://openworld/plan.gd")
const Handbuilt = preload("res://openworld/lots/handbuilt.gd")
const KreuzungRail = preload("res://cornertest/camera_rail.gd")
const CamCollide = preload("res://openworld/walk/cam_collide.gd")

const GUIDE_FILE := "res://openworld/walk/guide.txt"   ## the default guide (start -> MERIDIAN -> the Courier -> plaza)
const GUIDE_WINDOW := 40.0   ## m: his point on the guide moves on from the last one within this window (the path doubles back)
const WALK_TARGET_HEIGHT := 1.2
const TURN_SPEED := 0.96
const WALL_MARGIN := 0.35
const LENS_MAX := 1.3
const BEYOND_ARM := Vector3(0.0, 4.0, 24.0)   ## yaw frame: up, behind (the camera looks along -z)
const BLEND_FROM := 4.0                         ## m off the place's route where the blend starts ...
const BLEND_LEN := 14.0                         ## ... and how long it takes
const PATH_BACK := 22.0                         ## m along the guide path behind the walker: the camera ...
const PATH_UP := 4.0                            ## ... this high above his pivot (1.2 m) ...
const PATH_AHEAD := 20.0                        ## ... looking at the path this far ahead of him
const KEEP_LEFT := 20.0                         ## deg: the path view turns so he is never farther left ...
const KEEP_RIGHT := 40.0                        ## ... or right of its axis than this
const GUIDE_SOFT := 6.0                        ## m from the guide path: the path view starts to give way ...
const GUIDE_NEAR := 15.0                        ## ... to the travel-heading view, complete here
const BEYOND_YAW_RATE := 1.2                    ## 1/s: how fast the calm view turns to a new heading
## Keeping him in sight (more than OFF_SEARCH m off the place's stair route): candidates [arm scale,
## rise m] in order of preference; the first from which the arm is clear and his legs are seen wins.
## Closer / higher at SEE_FAST, back at SEE_SLOW (1/s).
const SEE_CANDIDATES := [[1.0, 0.0], [1.0, 2.0], [0.75, 0.0], [0.75, 2.0], [1.0, 4.0], [0.55, 0.0],
	[0.55, 2.0], [0.75, 4.0], [0.4, 0.0], [0.55, 4.0], [0.4, 2.0], [1.0, 7.0], [0.55, 7.0]]
const OFF_SEARCH := 1.0
const LEGS_UP := 0.5
const SEE_FAST := 5.0
const SEE_SLOW := 1.2
const WALK_PITCH_MIN := -40.0
const WALK_PITCH_MAX := 10.0

var camera: Camera3D
var player: CharacterBody3D
var active := false
var overview := false
var _walk_yaw := 0.0
var _walk_pitch := 0.0
var _walk_distance := 40.0
var _overview_yaw := deg_to_rad(-10.0)
var _overview_pitch := deg_to_rad(-72.0)
var _overview_distance := 400.0
var _yaw := 0.0
var _pitch := 0.0
var _distance := 40.0
var _arm_length := 40.0
var _pivot := Vector3.ZERO
var _dragging := false
var _frozen := false
var _manual_orbit := false
var _initialized := false
var s_cam := 0.0   ## m along the place's route (people_static.gd scales scene 1's painted NPCs by it)
var _rail: Node
var _neutral_arm := Vector3(0, 4, 40)
var _target_neutral_arm := Vector3(0, 4, 40)
var _zoom_factor := 1.0
var _b_yaw := 0.0
var _b_init := false
var _guide: PackedVector2Array = PackedVector2Array()   ## world (x, z)
var _guide_cum: PackedFloat32Array = PackedFloat32Array()
var _base_off := Vector2.ZERO
var _collide: Node
var _orbit_arg := 0.0
var _log := false
var _log_t := 0.0
var _guide_s := -1.0   ## his last point on the guide (m along it), -1 = none yet
var _off := 0.0      ## m off the place's stair route
var _kz := 1.0       ## arm scale while keeping him in sight (1 = the full arm)
var _wb := 0.0      ## weight of the off-route view (0 on the place's stair route)
var _lift := 0.0    ## m the camera is raised over an obstruction (off the place's route only)


func setup(look, opts: Dictionary, p_player: CharacterBody3D) -> void:
	camera = look.camera
	player = p_player
	_frozen = Sim.shot_mode
	_rail = KreuzungRail.new()
	_rail.call("_measure")
	_collide = CamCollide.new()
	_collide.name = "CameraCollision"
	add_child(_collide)
	_log = opts.has("walk-log")
	_orbit_arg = -deg_to_rad(float(opts.get("walk-orbit", "0")))
	_load_guide(String(opts.get("walk-guide", GUIDE_FILE)).split(",", false))
	if opts.has("walk-distance"):
		_zoom_factor = 1.0
		_update_auto_view(0.0)
		_set_target_distance(float(opts["walk-distance"]))


func _exit_tree() -> void:
	if is_instance_valid(_rail):
		_rail.free()


## Waypoint files (world plan "x d" per line, # comments) joined in order -> world (x, z) points.
## Shared with openworld/walk/selftest.gd. A repeated point where two files join is dropped.
static func load_points(paths: PackedStringArray) -> PackedVector2Array:
	var out := PackedVector2Array()
	for path in paths:
		var f := FileAccess.open(path.strip_edges(), FileAccess.READ)
		if f == null:
			push_warning("[walk] cannot read waypoint file %s" % path)
			continue
		while not f.eof_reached():
			var line := f.get_line().strip_edges()
			if line == "" or line.begins_with("#"):
				continue
			var parts := line.replace(",", " ").split(" ", false)
			if parts.size() >= 2 and parts[0].is_valid_float() and parts[1].is_valid_float():
				var q := Vector2(float(parts[0]), -float(parts[1]))   # plan (x, d) -> world (x, z)
				if out.is_empty() or out[out.size() - 1].distance_to(q) > 0.05:
					out.append(q)
	return out


## Kreuzung-local frame origin in the world (follows the layer gap).
static func origin() -> Vector3:
	return Vector3(Handbuilt.DROP_X, Plan.layer_y(Plan.SPAWN_LAYER), -Handbuilt.DROP_D)


func _load_guide(paths: PackedStringArray) -> void:
	_guide = load_points(paths)
	var path := ",".join(paths)
	_guide_cum = PackedFloat32Array([0.0])
	for i in range(1, _guide.size()):
		_guide_cum.append(_guide_cum[i - 1] + _guide[i].distance_to(_guide[i - 1]))
	print("[walk] guide path: %d points, %.0f m (%s)" % [_guide.size(), _guide_cum[_guide_cum.size() - 1] if _guide.size() > 0 else 0.0, path])


# =====================================================================================
# activation (rig.gd)
# =====================================================================================

func set_active(on: bool) -> void:
	active = on
	_dragging = false
	if not on:
		if camera.has_meta("walk_yaw"):
			camera.remove_meta("walk_yaw")
		return
	camera.set_meta("walk_yaw", true)   # scripts/actors/player.gd: walk relative to this camera's yaw
	reset_view()
	if _orbit_arg != 0.0:
		_manual_orbit = true
		_set_target_yaw(_target_yaw() + _orbit_arg)
		_snap_to_targets()


## R: the auto view behind the walker (he stays where he is).
func reset_view() -> void:
	overview = false
	_manual_orbit = false
	_zoom_factor = 1.0
	_b_init = false
	_guide_s = -1.0
	_update_auto_view(0.0)
	_apply_projection()
	_snap_to_targets()


func snap() -> void:
	_snap_to_targets()


func is_manual() -> bool:
	return _manual_orbit


# =====================================================================================
# input
# =====================================================================================

func _unhandled_input(event: InputEvent) -> void:
	if not active or _frozen:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = event.pressed
			get_viewport().set_input_as_handled()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var factor := 0.87 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.87
			_set_target_distance(_target_distance() * factor)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		if not overview:
			_manual_orbit = true
		_set_target_yaw(_target_yaw() - event.relative.x * 0.006)
		_set_target_pitch(_target_pitch() - event.relative.y * 0.004)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_TAB:
			overview = not overview
			_dragging = false
			_apply_projection()
			_snap_to_targets()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_R:
			reset_view()
			get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if not active or camera == null or player == null:
		return
	var loc := player.global_position - origin()
	var pr := _kreuz_progress(loc)
	_off = float(pr[1])
	var blend := 1.0 if _frozen else 1.0 - exp(-10.0 * delta)
	s_cam = lerpf(s_cam, float(pr[0]) * _rail.length(), blend)
	if not _frozen:
		var turn := float(Input.is_physical_key_pressed(KEY_Q)) - float(Input.is_physical_key_pressed(KEY_E))
		if turn != 0.0:
			if not overview:
				_manual_orbit = true
			_set_target_yaw(_target_yaw() + turn * TURN_SPEED * delta)
	if not overview and not _manual_orbit:
		_update_auto_view(0.0 if _frozen else delta)
	_yaw = lerp_angle(_yaw, _target_yaw(), blend)
	_pitch = lerpf(_pitch, _target_pitch(), blend)
	_distance = lerpf(_distance, _target_distance(), blend)
	var target := _target_pivot()
	_pivot = target if _frozen else _pivot.lerp(target, blend)
	_collide.update(_pivot, delta)
	_place_camera(delta)
	if _log:
		_log_t += delta
		if _log_t >= 1.0:
			_log_t = 0.0
			print("[walk] cam=%s yaw=%.1f arm=%.1f/%.1f walker=%s floor=%s s=%.1f off=%.1f manual=%s bodies=%d" % [
				camera.global_position, -rad_to_deg(_yaw), _arm_length, _distance, player.global_position,
				player.is_on_floor(), s_cam, float(pr[1]), _manual_orbit, _collide.body_count()])


# =====================================================================================
# the auto view
# =====================================================================================

## [progress 0..1 along the place's route, distance to it (m)] of a Kreuzung-local point.
func _kreuz_progress(point: Vector3) -> Array:
	var route: Array = KreuzungRail.ROUTE
	var along := 0.0
	var best := INF
	var answer := 0.0
	for index in range(1, route.size()):
		var a: Vector3 = route[index - 1]
		var ab: Vector3 = route[index] - a
		var t := clampf((point - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d2 := point.distance_squared_to(a + t * ab)
		if d2 < best:
			best = d2
			answer = along + t * ab.length()
		along += ab.length()
	return [answer / along, sqrt(best)]


## Sets the auto targets (_walk_yaw, _target_neutral_arm, _walk_distance) for the walker's place.
## delta 0 = snap the calm heading.
func _update_auto_view(delta: float) -> void:
	var loc := (player.global_position if player else origin()) - origin()
	var pr := _kreuz_progress(loc)
	var meters: float = float(pr[0]) * _rail.length()
	var pose: Array = _rail.pose_at(meters)
	var on_route: Vector3 = _rail.route_point(meters) + Vector3.UP * WALK_TARGET_HEIGHT
	var yaw_k := -deg_to_rad(float(pose[3]))
	var arm_k: Vector3 = Basis(Vector3.UP, yaw_k).inverse() * (Vector3(pose[0], pose[1], pose[2]) - on_route)
	var wb := smoothstep(BLEND_FROM, BLEND_FROM + BLEND_LEN, float(pr[1]))
	var arm_b := BEYOND_ARM
	if wb <= 0.0:
		_b_yaw = yaw_k
		_b_init = true
		_guide_s = -1.0
	else:
		var view := _beyond_view()
		if not _b_init or delta <= 0.0:
			_b_yaw = float(view[0])
			_b_init = true
		else:
			_b_yaw = lerp_angle(_b_yaw, float(view[0]), 1.0 - exp(-BEYOND_YAW_RATE * delta))
		# the camera position of the view, re-expressed in the smoothed yaw's frame
		arm_b = Basis(Vector3.UP, _b_yaw).inverse() * (view[1] as Vector3)
	_walk_yaw = lerp_angle(yaw_k, _b_yaw, wb)
	_walk_pitch = 0.0
	_target_neutral_arm = arm_k.lerp(arm_b, wb)
	_walk_distance = clampf(_target_neutral_arm.length() * _zoom_factor, 8.0, 90.0)
	_wb = wb


## The calm follow view off the place's route: [yaw, camera offset from the pivot (world)].
func _beyond_view() -> Array:
	var p := Vector2(player.global_position.x, player.global_position.z)
	# travel-heading view: BEYOND_ARM behind him
	var yaw_t := _b_yaw
	var v := Vector2(player.velocity.x, player.velocity.z)
	if v.length() > 0.6:
		yaw_t = atan2(-v.x, -v.y)
	var arm_t: Vector3 = Basis(Vector3.UP, yaw_t) * BEYOND_ARM
	if _guide.size() < 2:
		return [yaw_t, arm_t]
	var pr := _guide_project(p, _guide_s)
	if float(pr[1]) > GUIDE_NEAR and _guide_s >= 0.0:
		pr = _guide_project(p, -1.0)   # lost the thread: the nearest point anywhere
	var s: float = pr[0]
	_guide_s = s
	var wg := 1.0 - smoothstep(GUIDE_SOFT, GUIDE_NEAR, float(pr[1]))
	if wg <= 0.0:
		return [yaw_t, arm_t]
	# path view: on the path behind him, looking at the path ahead of him
	var c := _guide_at(s - PATH_BACK)
	var ahead := _guide_at(s + PATH_AHEAD) - c
	if ahead.length() < 1.0:
		return [yaw_t, arm_t]
	var yaw_p := atan2(-ahead.x, -ahead.y)
	# keep him in frame where the path turns hard (the bridge's end): the shift lens sees about 28 deg
	# left and 49 deg right of its axis, so he stays within KEEP_LEFT / KEEP_RIGHT of it
	var to_him := p - c
	if to_him.length() > 1.0:
		var yaw_w := atan2(-to_him.x, -to_him.y)
		var rel := wrapf(yaw_w - yaw_p, -PI, PI)   # + = he is left of the view axis
		yaw_p = yaw_w - clampf(rel, -deg_to_rad(KEEP_RIGHT), deg_to_rad(KEEP_LEFT))
	var arm_p := Vector3(c.x - p.x, PATH_UP, c.y - p.y)
	if arm_p.length() < 6.0:   # near the path's start: keep a sane distance
		arm_p = Basis(Vector3.UP, yaw_p) * BEYOND_ARM
	return [lerp_angle(yaw_t, yaw_p, wg), arm_t.lerp(arm_p, wg)]


## [s, distance] of the guide point nearest to p (world x, z). near_s >= 0: only segments within
## GUIDE_WINDOW of near_s along the path (the route doubles back on the plaza and the bridge).
func _guide_project(p: Vector2, near_s: float) -> Array:
	var best := INF
	var s := 0.0
	for i in range(1, _guide.size()):
		if near_s >= 0.0 and (_guide_cum[i] < near_s - GUIDE_WINDOW or _guide_cum[i - 1] > near_s + GUIDE_WINDOW):
			continue
		var a := _guide[i - 1]
		var ab := _guide[i] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		var d2 := p.distance_squared_to(a + ab * t)
		if d2 < best:
			best = d2
			s = _guide_cum[i - 1] + ab.length() * t
	return [s, sqrt(best)]


func _guide_at(s: float) -> Vector2:
	s = clampf(s, 0.0, _guide_cum[_guide_cum.size() - 1])
	for i in range(1, _guide.size()):
		if s <= _guide_cum[i] or i == _guide.size() - 1:
			var t := clampf((s - _guide_cum[i - 1]) / maxf(_guide_cum[i] - _guide_cum[i - 1], 1e-4), 0.0, 1.0)
			return _guide[i - 1].lerp(_guide[i], t)
	return _guide[_guide.size() - 1]


# =====================================================================================
# lens and placement
# =====================================================================================

## Walk: the game's shift lens (scripts/look.gd make_camera, as fly_cam.gd's style lens) with the
## orbit pitch as a vertical shift. Overview: perspective 55 degrees.
func _apply_projection() -> void:
	if overview:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 55.0
		camera.frustum_offset = Vector2.ZERO
		return
	camera.projection = Camera3D.PROJECTION_FRUSTUM
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	var s: float = camera.near / Builder.F
	camera.size = Builder.H * s
	_base_off = Vector2((Builder.W * 0.5 - Builder.U0) * s, (Builder.V0 - Builder.H * 0.5) * s)
	camera.frustum_offset = _base_off


func _target_pivot() -> Vector3:
	return player.global_position + Vector3.UP * WALK_TARGET_HEIGHT


func _snap_to_targets() -> void:
	_yaw = _target_yaw()
	_pitch = _target_pitch()
	_distance = _target_distance()
	_arm_length = _distance
	_neutral_arm = _target_neutral_arm
	if player:
		_pivot = _target_pivot()
	_initialized = false
	if active:
		_collide.update(_pivot, 0.0, true)
		_place_camera(0.0)


func _place_camera(delta: float) -> void:
	var yaw_b := Basis(Vector3.UP, _yaw)
	var arm_b := yaw_b * Basis(Vector3.RIGHT, _pitch)
	var blend := 1.0 if _frozen or not _initialized else 1.0 - exp(-10.0 * delta)
	_neutral_arm = _neutral_arm.lerp(_target_neutral_arm, blend)
	var local_arm := Vector3.BACK if overview else _neutral_arm.normalized()
	var offset := arm_b * local_arm * _distance
	var view_b := arm_b if overview else yaw_b
	if not overview:
		# off the place's stair route: keep him in sight (a deck edge between the camera and a walker
		# on a flight down): the first candidate [arm scale, rise] from which the arm is clear and his
		# legs are seen; closer / higher fast, back slowly
		var want_k := 1.0
		var want_lift := 0.0
		if _off > OFF_SEARCH:
			want_lift = float(SEE_CANDIDATES[SEE_CANDIDATES.size() - 1][1])
			for c in SEE_CANDIDATES:
				var d: Vector3 = offset * float(c[0]) + Vector3.UP * float(c[1])
				if _sees_him(d, view_b):
					want_k = float(c[0])
					want_lift = float(c[1])
					break
		if _frozen or not _initialized:
			_kz = want_k
			_lift = want_lift
		else:
			_kz = lerpf(_kz, want_k, 1.0 - exp(-(SEE_FAST if want_k < _kz else SEE_SLOW) * delta))
			_lift = lerpf(_lift, want_lift, 1.0 - exp(-(SEE_FAST if want_lift > _lift else SEE_SLOW) * delta))
		offset = offset * _kz + Vector3.UP * _lift
	var allowed := _safe_arm(_pivot, _pivot + offset, view_b)
	# retract at once before a wall; only extension is damped (no position lerp through walls)
	if _frozen or not _initialized or allowed < _arm_length:
		_arm_length = allowed
	else:
		_arm_length = lerpf(_arm_length, allowed, 1.0 - exp(-7.0 * delta))
	camera.global_transform = Transform3D(view_b, _pivot + offset.normalized() * _arm_length)
	if not overview:
		# orbit pitch and lift as a lens shift (the lift keeps the walker where he was in the frame)
		var flat := maxf(Vector2(offset.x, offset.z).length(), 1.0)
		var shift := clampf((tan(_pitch) - _lift / flat) * Builder.F / Builder.H, -LENS_MAX, LENS_MAX)
		camera.frustum_offset = _base_off + Vector2(0.0, shift * camera.size)
	_initialized = true


## From pivot + d: the arm is clear (wall avoidance would not pull in) and his legs are seen
## (a ray to LEGS_UP above his feet hits none of the camera-only copies).
func _sees_him(d: Vector3, basis: Basis) -> bool:
	if _safe_arm(_pivot, _pivot + d, basis) < 0.95 * d.length():
		return false
	var legs := player.global_position + Vector3.UP * LEGS_UP
	var q := PhysicsRayQueryParameters3D.create(_pivot + d, legs, CamCollide.MASK, [player.get_rid()])
	q.collide_with_areas = false
	return camera.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _safe_arm(pivot: Vector3, desired: Vector3, basis: Basis) -> float:
	var length := pivot.distance_to(desired)
	if overview:
		return length   # the map view ignores walls (as scene 6)
	var space := camera.get_world_3d().direct_space_state
	var excluded: Array[RID] = [player.get_rid()]
	var allowed := length
	# centre plus near-plane corners (the side rays protect the near clip plane at a corner)
	for corner in [Vector2.ZERO, Vector2(-0.22, -0.14), Vector2(0.22, -0.14), Vector2(-0.22, 0.14), Vector2(0.22, 0.14)]:
		var endpoint: Vector3 = desired + basis * Vector3(corner.x, corner.y, 0.0)
		var query := PhysicsRayQueryParameters3D.create(pivot, endpoint, CamCollide.MASK, excluded)
		query.collide_with_areas = false
		query.hit_from_inside = true
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			var hit_position: Vector3 = hit["position"]
			var fraction := pivot.distance_to(hit_position) / maxf(pivot.distance_to(endpoint), 0.001)
			allowed = minf(allowed, maxf(0.0, length * fraction - WALL_MARGIN))
	return allowed


# =====================================================================================
# targets (as scene 6)
# =====================================================================================

func _target_yaw() -> float:
	return _overview_yaw if overview else _walk_yaw


func _target_pitch() -> float:
	return _overview_pitch if overview else _walk_pitch


func _target_distance() -> float:
	return _overview_distance if overview else _walk_distance


func _set_target_yaw(value: float) -> void:
	if overview:
		_overview_yaw = wrapf(value, -PI, PI)
	else:
		_walk_yaw = wrapf(value, -PI, PI)


func _set_target_pitch(value: float) -> void:
	if overview:
		_overview_pitch = clampf(value, deg_to_rad(-75.0), deg_to_rad(-10.0))
	else:
		_walk_pitch = clampf(value, deg_to_rad(WALK_PITCH_MIN), deg_to_rad(WALK_PITCH_MAX))


func _set_target_distance(value: float) -> void:
	if overview:
		_overview_distance = clampf(value, 50.0, 400.0)
	else:
		_walk_distance = clampf(value, 8.0, 90.0)
		_zoom_factor = _walk_distance / maxf(_target_neutral_arm.length(), 0.01)
