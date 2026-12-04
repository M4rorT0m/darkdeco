extends SceneTree
## Native integration check for full-speed 3D flight, hover recovery and follow-camera framing.
## godot --path . --script res://speeder/tools/pitch_check.gd -- --scene=speeder --no-hud
## macOS: add --position -2500,-2500 to keep the temporary test window offscreen.
## Windows: use the hidden-desktop runner required by AGENTS.md.

const Sim = preload("res://scripts/sim.gd")
const Vehicle = preload("res://speeder/actors/vehicle.gd")
const CameraRig = preload("res://speeder/camera.gd")
const DT := 1.0 / 60.0
var errors: PackedStringArray = []
var checks := 0
var vehicle: CharacterBody3D
var rig: Node
var main: Node


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors.append(label)
		print("FAIL: ", label)


func near_basis(a: Basis, b: Basis, tolerance := 0.001) -> bool:
	return a.get_rotation_quaternion().angle_to(b.get_rotation_quaternion()) < tolerance


func _initialize() -> void:
	Sim.scene = "speeder"
	Sim.shot_mode = true
	Sim.frozen = true
	call_deferred("run")


func place(pitch: float, yaw := PI / 2.0) -> void:
	vehicle.state = Vehicle.State.Flight
	vehicle.heading = yaw
	vehicle.aim_yaw = yaw
	vehicle.aim_pitch = pitch
	vehicle._visual_pitch = -pitch
	vehicle._visual_bank = 0.0
	vehicle.rotation = Vector3(0, yaw - PI / 2.0, 0)
	vehicle.global_position = Vector3(0, 1000, 0)
	vehicle.velocity = Vector3.ZERO
	vehicle.roll.reset()
	vehicle.reset_attitude()
	rig._update_view(0.0, true)


# Establish measured motion before posing a high-speed manoeuvre. Resetting the
# attitude is intentionally only done in place(), because it clears speed history.
func cruise(pitch := 0.0, yaw := PI / 2.0) -> void:
	place(0.0, yaw)
	vehicle.velocity = -vehicle.aim_basis().z * Vehicle.MAX_SPEED
	vehicle.advance(DT, Vector3(0, 0, 1), false)
	vehicle.aim_yaw = yaw
	vehicle.aim_pitch = pitch
	vehicle._visual_pitch = -pitch
	vehicle._flight_frame = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	vehicle.velocity = -vehicle._flight_frame.z * Vehicle.MAX_SPEED
	vehicle._update_visual(0.0)
	rig._update_view(0.0, true)


func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("PITCH CHECK requires a native display: headless does not capture mouse input.")
		quit(2)
		return
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await physics_frame
	await process_frame
	vehicle = get_first_node_in_group("speeder_vehicle")
	rig = main.rig
	vehicle.set_physics_process(false)
	rig.set_process(false)
	vehicle.dock.set_berthed(false)
	vehicle.pilot.hide_pilot()
	vehicle.adjust_speed_limit(100.0)
	# Sustain each complete pitch pose at full measured speed and a 60 Hz step.
	# Poses are in clear air; periodically sync physics for actual move_and_slide.
	for pitch in [0.0, PI / 2.0, -PI / 2.0, PI, -PI, PI * 1.5, -PI * 1.5, TAU, -TAU]:
		cruise(pitch)
		var expected := -(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, pitch)).z
		for i in 420:
			vehicle.advance(DT, Vector3(0, 0, 1), false)
			if i % 30 == 0:
				await physics_frame
		check(vehicle.velocity.distance_to(expected * Vehicle.MAX_SPEED) < .03, "350 km/h at pitch %s" % pitch)
		check((-vehicle._flight_frame.z).distance_to(expected) < .001, "body nose follows pitch %s" % pitch)
		var hull_axis: Vector3 = vehicle.hull_shape.global_basis.y.normalized()
		var nose: Vector3 = (vehicle.assembly.global_basis * Vector3.LEFT).normalized()
		check(absf(hull_axis.dot(nose)) > .9999, "hull cylinder and model share pitch %s" % pitch)
		check(nose.distance_to(expected) < .001, "model nose at pitch %s" % pitch)
		rig._update_view(0.0, true)
		check(near_basis(rig.camera.global_basis, vehicle.aim_basis(), .002), "camera complete pitch %s" % pitch)
		check(rig.camera.global_position.distance_to(rig._focus) > 11.0, "camera stays outside model at pitch %s" % pitch)
		var center: Vector2 = root.get_visible_rect().size * .5
		check(rig.camera.unproject_position(rig._focus).distance_to(center) < 1.0, "subject centered at pitch %s" % pitch)
	place(0.0)
	vehicle.aim_pitch = PI / 2.0
	for i in 300:
		vehicle.advance(DT, Vector3.ZERO, false)
	check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999 and (vehicle.aim_basis() * Basis(Vector3.BACK, vehicle.roll.angle)).y.dot(Vector3.UP) > .999, "stationary body and aim settle upright instead of holding a vertical stunt")
	# Check every step of complete loops, including both poles. Aggregate maxima so
	# a regression produces a bounded report instead of thousands of duplicate lines.
	for direction in [-1.0, 1.0]:
		cruise()
		var previous_aim: Basis = vehicle.aim_basis()
		var previous_visual: Basis = vehicle.assembly.global_basis
		var previous_pivot: Vector3 = vehicle.to_global(Vehicle.BODY_PIVOT)
		var max_aim_step := 0.0
		var max_model_step := 0.0
		var max_pivot_step := 0.0
		var min_camera_distance := INF
		var swept := 0.0
		var min_vertical := 1.0
		var max_vertical := -1.0
		for i in 1600:
			vehicle.steer_mouse(Vector2(0, direction * TAU / (1440.0 * CameraRig.SENS)), CameraRig.SENS)
			vehicle.advance(DT, Vector3(0, 0, 1), false)
			rig._update_view(0.0, true)
			var aim: Basis = vehicle.aim_basis()
			max_aim_step = maxf(max_aim_step, previous_aim.get_rotation_quaternion().angle_to(aim.get_rotation_quaternion()))
			max_model_step = maxf(max_model_step, previous_visual.get_rotation_quaternion().angle_to(vehicle.assembly.global_basis.get_rotation_quaternion()))
			var translation := vehicle.get_real_velocity() * vehicle.get_physics_process_delta_time()
			max_pivot_step = maxf(max_pivot_step, (vehicle.to_global(Vehicle.BODY_PIVOT) - previous_pivot - translation).length())
			swept += previous_aim.get_rotation_quaternion().angle_to(aim.get_rotation_quaternion())
			min_vertical = minf(min_vertical, -aim.z.y)
			max_vertical = maxf(max_vertical, -aim.z.y)
			min_camera_distance = minf(min_camera_distance, rig.camera.global_position.distance_to(rig._focus))
			previous_aim = aim
			previous_visual = vehicle.assembly.global_basis
			previous_pivot = vehicle.to_global(Vehicle.BODY_PIVOT)
		check(max_aim_step < .007, "continuous mouse loop %s" % direction)
		check(max_model_step < .01, "continuous model through poles %s" % direction)
		check(max_pivot_step < .001, "no extra pivot displacement through poles %s" % direction)
		check(min_camera_distance > 11.0, "camera distance throughout loop %s" % direction)
		check(swept > TAU and min_vertical < -.999 and max_vertical > .999, "mouse completes a full loop through both poles %s" % direction)
	cruise(PI / 2.0)
	var before: Vector3 = -vehicle.aim_basis().z
	vehicle.steer_mouse(Vector2(100, 0), CameraRig.SENS)
	check((-vehicle.aim_basis().z).distance_to(before) > .02, "horizontal mouse effective at vertical pole")
	cruise(PI / 2.0)
	var camera_before: Basis = rig.camera.global_basis
	for i in 600:
		vehicle.advance(DT, Vector3(0, 0, 1), false, 1.0)
		rig._update_view(0.0, true)
	check(rig.camera.global_basis.z.dot(camera_before.z) > .999 and rig.camera.global_basis.y.dot(vehicle.cockpit_transform().basis.y) > .999, "A/D camera follows bank while preserving forward aim")
	check((-vehicle._flight_frame.z).distance_to(Vector3.UP) < .001, "A/D roll preserves straight-up flight")
	for i in 360:
		vehicle.advance(DT, Vector3.ZERO, true, 1.0)
	check(vehicle.cockpit_transform().basis.y.dot(Vector3.UP) > .999, "Space brake returns the slowing speeder to upright hover")
	# At flying speed, a broad overhead solid still prevents a nose-up rotation.
	cruise()
	var ceiling := StaticBody3D.new()
	var ceiling_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1200, .2, 1200)
	ceiling_shape.shape = box
	ceiling.add_child(ceiling_shape)
	main.add_child(ceiling)
	ceiling.global_position = Vector3(0, 1003, 0)
	await physics_frame
	await physics_frame
	vehicle.aim_pitch = PI / 2.0
	for i in 300:
		vehicle.advance(DT, Vector3(0, 0, 1), false)
	var vertical_part: float = (-vehicle._flight_frame.z).dot(Vector3.UP)
	check(vertical_part > .05 and vertical_part < .8, "solid overhead limits hull rotation")
	# The moving hull can touch the ceiling's recovery margin while sliding. Check
	# physical overlap here; expanding it by safe_margin would reject valid contact.
	var contact := PhysicsShapeQueryParameters3D.new()
	contact.shape = vehicle.hull_shape.shape
	contact.transform = vehicle.hull_shape.global_transform
	contact.collision_mask = vehicle.collision_mask
	contact.exclude = [vehicle.get_rid()]
	contact.margin = 0.0
	check(root.world_3d.direct_space_state.intersect_shape(contact, 1).is_empty(), "angular sweep and ceiling slide leave the hull unpenetrated")
	ceiling.free()
	await physics_frame
	place(0.0)
	Sim.shot_mode = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var mouse := InputEventMouseMotion.new()
	mouse.relative = Vector2(100, -100)
	rig._unhandled_input(mouse)
	check(near_basis(vehicle.aim_basis(), Basis(Vector3.UP, PI / 2.0), .002), "released cursor ignores steering")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	rig._unhandled_input(mouse)
	check(not near_basis(vehicle.aim_basis(), Basis(Vector3.UP, PI / 2.0), .01), "captured cursor steers")
	Sim.shot_mode = true
	vehicle.reset_at_dock()
	vehicle._update_visual(0.0)
	vehicle._exit_vehicle()
	rig._update_view(0.0, true)
	check(is_zero_approx(rig.camera.global_rotation.x) and is_zero_approx(rig.camera.global_rotation.z), "walking returns to level style lens")
	check(near_basis(vehicle.hull_shape.basis, Basis(Vector3.BACK, PI / 2.0), .002), "parking resets whole hull attitude")
	print("FULL FLIGHT CHECK ", "PASS" if errors.is_empty() else "FAIL", ": ", checks, " checks, ", errors.size(), " failures")
	main.free()
	quit(0 if errors.is_empty() else 1)
