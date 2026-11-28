extends Node
## Corner test (throwaway): a camera that travels and turns with the walker, no scene switch.
##
## The frame starts as scene 1 exactly (RAIL's first knot = the city camera). The pose is a
## function of WHERE THE WALKER IS on his route (ROUTE: the walkway, the junction, up the
## stairs, across the landing and into the street behind the right building), not of time:
## his position is projected onto the route, the meters along it (s) pick a point on the rail.
## If he stops, the camera settles; if he walks back, it glides back. The lens never changes
## (scene 1's shift lens, scripts/look.gd); only position and yaw are keyed, the camera never
## pitches, so verticals stay vertical all the way.
##
## Debug args (after `--`, or --extra= with tools/shot.py):
##   --rail=S               put the walker S meters along ROUTE (or "end") and the camera where it belongs
##   --pose=x,y,z,yaw[,pitch]  a fixed camera pose (yaw to the RIGHT, pitch DOWN, degrees), the rail is off
##   --inside-check         paint every BACK face of the world magenta: from outside, a closed
##                          solid never shows one, so any magenta is a missing face
##   --par=mx,my            fixed mouse parallax, -1..1 each
##   --rail-dump            print the route length and the knots

const Builder = preload("res://scripts/builder.gd")
const Sim = preload("res://scripts/sim.gd")

## The walker's route (floor points). s = meters along it.
const ROUTE := [
	Vector3(19.293, 0.0, -34.667),   # scene 1's start pose (people.gd PLAYER_FEET)
	Vector3(18.6, 0.0, -62.0),       # the walkway's far end, at the bridge
	Vector3(16.2, 0.0, -79.0),       # across the junction plaza
	Vector3(17.0, 0.0, -82.95),      # foot of the stairs
	Vector3(24.3, 5.85, -82.95),     # top of the stairs
	Vector3(34.0, 5.85, -82.95),     # across the landing, the corner of the right building
	Vector3(72.0, 5.85, -82.95),     # down the street behind it
]

## Rail knots: [s (m along ROUTE), camera x, y, z, yaw to the right (deg)]
const RAIL := [
	[0.0, 0.0, 5.2, 0.0, 0.0],
	[27.3, 4.0, 5.2, -24.0, 4.0],
	[48.5, 1.0, 6.2, -52.0, 12.0],
	[58.0, -3.0, 9.0, -72.0, 52.0],
	[67.0, -6.0, 11.05, -84.5, 90.0],
	[104.6, 32.0, 11.05, -84.5, 90.0],
]

const FOLLOW_W := 2.2           ## 1/s: natural frequency of the progress spring
const PARALLAX_SMOOTH := 3.0

var camera: Camera3D
var look
var parallax_amp := Vector2.ZERO
var parallax := Vector2.ZERO
var s_cam := 0.0
var s_vel := 0.0
var _fixed: Array = []
var _free := false             ## F3: free flying camera, the rail is off
var _free_pos := Vector3.ZERO
var _free_yaw := 0.0
var _free_pitch := 0.0
var _lens: Array = []          ## the rail's lens, put back when the free camera ends
var _s_forced := -1.0          ## --rail without a walker (--no-actors): the camera's progress
var _par_fixed := false
var _mouse_in := true
var _cum: PackedFloat32Array = PackedFloat32Array()


func setup(p_look, cfg: GDScript, opts: Dictionary) -> void:
	look = p_look
	camera = look.camera
	camera.set_meta("walk_yaw", true)   # scripts/actors/player.gd: walk relative to this camera's yaw
	parallax_amp = cfg.PARALLAX
	_measure()
	if opts.has("par"):
		var c: Array = Array(String(opts["par"]).split(",")).map(func(v): return float(v))
		parallax = Vector2(clampf(c[0], -1.0, 1.0) * parallax_amp.x, -clampf(c[1], -1.0, 1.0) * parallax_amp.y)
		_par_fixed = true
	if opts.has("pose"):
		_fixed = Array(String(opts["pose"]).split(",")).map(func(v): return float(v))
		if _fixed.size() < 4:
			push_error("[cornertest] --pose needs x,y,z,yaw")
			_fixed = []
	if opts.has("inside-check"):
		_inside_check()
	if opts.has("rail"):
		var r := String(opts["rail"])
		var s_arg: float = length() if r == "end" else clampf(float(r), 0.0, length())
		_place_walker(s_arg)
		if _player() == null:
			_s_forced = s_arg
	if opts.has("rail-dump"):
		print("[rail] route length %.2f m, corner points at %s" % [length(), str(_cum)])
	s_cam = _target_s()
	s_vel = 0.0
	_apply(0.0)
	var pl := _player()
	var px := Vector2.ZERO
	if pl != null:
		px = camera.unproject_position(pl.global_position + Vector3(0, 0.9, 0))
	var vp: Vector2 = get_viewport().get_visible_rect().size
	print("[rail] s=%.2f cam=(%.2f, %.2f, %.2f) yaw=%.1f walker px=(%.0f, %.0f)" % [s_cam, camera.position.x,
		camera.position.y, camera.position.z, -rad_to_deg(camera.rotation.y), px.x * Builder.W / vp.x, px.y * Builder.H / vp.y])


## Debug: draw the back side of every painted surface in flat magenta.
func _inside_check() -> void:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_front, fog_disabled, shadows_disabled;\nvoid fragment() { ALBEDO = vec3(1.0, 0.0, 1.0); }\n"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var world := get_tree().current_scene.get_node_or_null("World")
	if world == null:
		return
	var todo: Array = [world]
	var count := 0
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		for c in n.get_children():
			todo.append(c)
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or mi.has_meta("inside_check"):
			continue
		var m: Material = mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(0)
		var path := ""
		if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
			path = (m as ShaderMaterial).shader.resource_path
		if not (path.ends_with("deco_surface.gdshader") or path.ends_with("deco_window.gdshader")):
			continue
		var twin := MeshInstance3D.new()
		twin.mesh = mi.mesh
		twin.material_override = mat
		twin.set_meta("inside_check", true)
		mi.add_child(twin)
		count += 1
	print("[rail] inside check: %d meshes" % count)


func length() -> float:
	return _cum[_cum.size() - 1]


func _measure() -> void:
	_cum = PackedFloat32Array([0.0])
	for i in ROUTE.size() - 1:
		_cum.append(_cum[i] + (ROUTE[i + 1] as Vector3).distance_to(ROUTE[i]))


func route_point(s: float) -> Vector3:
	for i in ROUTE.size() - 1:
		if s <= _cum[i + 1] or i == ROUTE.size() - 2:
			var t: float = clampf((s - _cum[i]) / maxf(_cum[i + 1] - _cum[i], 1e-4), 0.0, 1.0)
			return (ROUTE[i] as Vector3).lerp(ROUTE[i + 1], t)
	return ROUTE[ROUTE.size() - 1]


## meters along the route of the route point nearest to p
func route_s(p: Vector3) -> float:
	var best := 0.0
	var best_d := INF
	for i in ROUTE.size() - 1:
		var a: Vector3 = ROUTE[i]
		var c: Vector3 = ROUTE[i + 1]
		var ab: Vector3 = c - a
		var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		var d: float = p.distance_squared_to(a + ab * t)
		if d < best_d:
			best_d = d
			best = _cum[i] + ab.length() * t
	return best


## [x, y, z, yaw right deg] at s: a monotone cubic through the knots (exact at every knot)
func pose_at(s: float) -> Array:
	var n := RAIL.size()
	s = clampf(s, RAIL[0][0], RAIL[n - 1][0])
	var i := 0
	while i < n - 2 and s > RAIL[i + 1][0]:
		i += 1
	var k0: Array = RAIL[maxi(i - 1, 0)]
	var k1: Array = RAIL[i]
	var k2: Array = RAIL[i + 1]
	var k3: Array = RAIL[mini(i + 2, n - 1)]
	var t: float = (s - k1[0]) / maxf(k2[0] - k1[0], 1e-4)
	var out: Array = []
	var span: float = k2[0] - k1[0]
	for ch in range(1, 5):
		var m1: float = _tangent(k0, k1, k2, ch, i == 0) * span
		var m2: float = _tangent(k1, k2, k3, ch, i + 1 == n - 1) * span
		var t2: float = t * t
		var t3: float = t2 * t
		out.append((2.0 * t3 - 3.0 * t2 + 1.0) * k1[ch] + (t3 - 2.0 * t2 + t) * m1 + (-2.0 * t3 + 3.0 * t2) * k2[ch] + (t3 - t2) * m2)
	return out


## Slope of channel ch at knot b (between a and c): zero at the rail's ends and wherever the
## channel rests or turns round, so the curve never overshoots a knot (monotone cubic).
func _tangent(a: Array, b: Array, c: Array, ch: int, at_end: bool) -> float:
	if at_end:
		return 0.0
	var s0: float = (b[ch] - a[ch]) / maxf(b[0] - a[0], 1e-4)
	var s1: float = (c[ch] - b[ch]) / maxf(c[0] - b[0], 1e-4)
	if s0 * s1 <= 0.0:
		return 0.0
	return 2.0 * s0 * s1 / (s0 + s1)


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D


func _place_walker(s: float) -> void:
	var pl := _player()
	if pl == null:
		return
	var p: Vector3 = route_point(s)
	var ahead: Vector3 = route_point(minf(s + 0.5, length())) - route_point(maxf(s - 0.5, 0.0))
	pl.global_position = p
	if "yaw" in pl:
		pl.yaw = atan2(ahead.x, ahead.z)
	if "phase" in pl:
		pl.phase = 0.5 + s / 1.5
	if pl.has_method("_apply_pose"):
		pl._apply_pose()


func _target_s() -> float:
	var pl := _player()
	if pl == null:
		return maxf(_s_forced, 0.0)
	return route_s(pl.global_position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_mouse_in = false
	elif what == NOTIFICATION_WM_MOUSE_ENTER or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_mouse_in = true


## F3: leave the rail and fly. Mouse looks, W A S D moves, Q / E down / up, Shift fast.
## The walker stands still meanwhile; F3 again returns to the rail.
func _unhandled_input(event: InputEvent) -> void:
	if camera == null or Sim.shot_mode:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		_set_free(not _free)
	elif _free and event is InputEventMouseMotion:
		_free_yaw -= event.relative.x * 0.0022
		_free_pitch = clampf(_free_pitch - event.relative.y * 0.0022, -1.5, 1.5)


func _set_free(on: bool) -> void:
	_free = on
	var pl := _player()
	if pl != null and "_active" in pl:
		pl._active = not on
	if on:
		_free_pos = camera.global_position
		_free_yaw = camera.rotation.y
		_free_pitch = 0.0
		_lens = [camera.projection, camera.size, camera.frustum_offset]
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 55.0
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		camera.projection = _lens[0]
		camera.size = _lens[1]
		camera.frustum_offset = _lens[2]
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("[rail] free camera ", "on" if on else "off")


func _fly(delta: float) -> void:
	var basis := Basis.from_euler(Vector3(_free_pitch, _free_yaw, 0.0))
	var move := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): move -= basis.z
	if Input.is_physical_key_pressed(KEY_S): move += basis.z
	if Input.is_physical_key_pressed(KEY_A): move -= basis.x
	if Input.is_physical_key_pressed(KEY_D): move += basis.x
	if Input.is_physical_key_pressed(KEY_E): move += Vector3.UP
	if Input.is_physical_key_pressed(KEY_Q): move -= Vector3.UP
	var speed: float = 40.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 10.0
	if move.length() > 0.01:
		_free_pos += move.normalized() * speed * delta
	camera.global_position = _free_pos
	camera.rotation = Vector3(_free_pitch, _free_yaw, 0.0)


func _process(delta: float) -> void:
	if camera == null:
		return
	if _free:
		_fly(delta)
	else:
		_apply(delta)


func _apply(delta: float) -> void:
	var comparing: bool = look != null and look.compare_mode != 0
	var target: float = 0.0 if comparing else _target_s()
	var live: bool = delta > 0.0 and not comparing and not (Sim.shot_mode and Sim.frozen and _player_frozen())
	if live:
		# critically damped spring on the progress (exact step, frame-rate independent)
		var x: float = s_cam - target
		var e: float = exp(-FOLLOW_W * delta)
		var tmp: float = (s_vel + FOLLOW_W * x) * delta
		s_vel = (s_vel - FOLLOW_W * tmp) * e
		s_cam = target + (x + tmp) * e
	else:
		s_cam = target
		s_vel = 0.0
	var p: Array = pose_at(s_cam)
	if not _fixed.is_empty():
		p = _fixed
	if not _par_fixed:
		var pt := Vector2.ZERO
		if _mouse_in and not Sim.shot_mode and not comparing:
			var vp := get_viewport()
			var size: Vector2 = vp.get_visible_rect().size
			var mp: Vector2 = vp.get_mouse_position()
			if Rect2(Vector2.ZERO, size).has_point(mp):
				var m: Vector2 = (mp / size * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
				pt = Vector2(m.x * parallax_amp.x, -m.y * parallax_amp.y)
		parallax = pt if delta <= 0.0 else parallax.lerp(pt, 1.0 - exp(-PARALLAX_SMOOTH * delta))
	var yaw: float = -deg_to_rad(float(p[3]))
	var pitch: float = -deg_to_rad(float(p[4])) if p.size() > 4 else 0.0
	camera.rotation = Vector3(pitch, yaw, 0.0)
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	camera.position = Vector3(p[0], p[1], p[2]) + right * parallax.x + Vector3.UP * parallax.y


## in a still shot the walker stands where --rail put him: no spring, the exact pose
func _player_frozen() -> bool:
	var pl := _player()
	return pl == null or not ("_active" in pl) or not pl._active
