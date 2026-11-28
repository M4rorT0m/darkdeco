extends Node
## Like casino/camera_rail.gd: spatial progress drives a damped rail, not elapsed time.
## Fixed original lens; zero pitch keeps verticals vertical. No zoom, fade or reload.
const Route = preload("res://cornertest_b/path.gd")
const Builder = preload("res://scripts/builder.gd")
const Sim = preload("res://scripts/sim.gd")
var look
var camera: Camera3D
var s_cam := 0.0
var s_vel := 0.0
var fixed := false
var shift := Vector3.ZERO
var log_frames := 0
var frames := 0

func setup(p_look, _cfg: GDScript, opts: Dictionary) -> void:
	look = p_look
	camera = look.camera
	camera.set_meta("walk_yaw", true)
	add_to_group("corner_camera")
	if opts.has("cam-shift"):
		var v := String(opts["cam-shift"]).split(",")
		shift = Vector3(float(v[0]), float(v[1]), float(v[2]))
	if opts.has("rail-log"):
		log_frames = 60 if String(opts["rail-log"]) == "1" else maxi(1, int(opts["rail-log"]))
	if opts.has("rail"):
		set_debug_progress(float(opts["rail"]))
	else:
		_apply(0.0)
	print("[corner] one world; route=%.3fm; s=%.4f camera=%s" % [Route.length_m(), s_cam, camera.position])

static func yaw_at(s: float) -> float:
	# Start turning late enough to retain the recognizable opening vista.
	return -PI * 0.5 * smoothstep(0.26, 0.76, s)

static func pose_at(s: float) -> Transform3D:
	if s <= 0.0:
		return Transform3D(Basis.IDENTITY, Builder.CAM)
	var basis := Basis(Vector3.UP, yaw_at(s))
	var relative := Vector3(19.293, -5.2, -34.667)
	var position := Route.point(s) - basis * relative
	# As the camera passes the cross-bridge, lower the eye instead of showing a broad
	# bright deck top. Zero pitch retains the painted verticals; both endpoints are exact.
	var dip := smoothstep(0.20, 0.375, s) * (1.0 - smoothstep(0.375, 0.55, s))
	position.y -= 2.8 * dip
	return Transform3D(basis, position)

func set_debug_progress(s: float) -> void:
	fixed = true
	s_cam = clampf(s, 0.0, 1.0)
	s_vel = 0.0
	var player = get_tree().get_first_node_in_group("player")
	if player:
		player.global_position = Route.point(s_cam)
		player.velocity = Vector3.ZERO
		if s_cam > 0.0:
			player.yaw = Route.heading(s_cam)
			player.phase = 0.5 + Route.length_m() * s_cam / player.stride_world
			player._apply_pose()
	_apply(s_cam)

func _process(delta: float) -> void:
	if not fixed:
		var player = get_tree().get_first_node_in_group("player")
		var target: float = Route.progress(player.global_position) if player else 0.0
		# Exact critically damped spring, reversible and settled when the walker stops.
		var w := 4.0
		var diff := s_cam - target
		var j := s_vel + w * diff
		var decay := exp(-w * delta)
		s_cam = clampf(target + (diff + j * delta) * decay, 0.0, 1.0)
		s_vel = (s_vel - w * j * delta) * decay
		_apply(s_cam)
	frames += 1
	if log_frames > 0 and frames % log_frames == 0:
		var pl = get_tree().get_first_node_in_group("player")
		print("[corner] s=%.5f camera=%s yaw=%.2f player=%s" % [s_cam, camera.position, rad_to_deg(camera.rotation.y), pl.global_position if pl else Vector3.ZERO])

func _apply(s: float) -> void:
	camera.transform = pose_at(s)
	camera.position += shift
