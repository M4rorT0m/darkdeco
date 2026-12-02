extends CharacterBody3D
## Scene-local flight / berth controller. Geometry and the established seated fit stay intact.
const Sim = preload("res://scripts/sim.gd")
const Model = preload("res://speeder/model.gd")
const Driver = preload("res://speeder/driver.gd")
const Pilot = preload("res://speeder/pilot.gd")
const Dock = preload("res://speeder/actors/dock.gd")
enum State { Flight, Docking, Docked, Undocking, Walking }
const HOVER_HEIGHT := 0.72 * Model.SCALE
const MAX_SPEED := 18.0
const REVERSE_SPEED := 3.2
const STRAFE_SPEED := 5.0
const CLIMB_SPEED := 5.0
const DOCK_SPEED := 2.5
const DOCK_SECONDS := 1.8
const UNDOCK_SECONDS := 1.7

var assembly: Node3D
var driver: Node3D
var pilot: Node3D
var dock: Node3D
var rear_lights: Node3D
var rear_light_on := true
var state := State.Docked
var heading := PI / 2.0
var aim_yaw := PI / 2.0
var aim_pitch := 0.0
var inspection := false
var _shadow_node: Node3D
var _space_held := false
var _space_armed := true
var _transition_time := 0.0
var _transition_from := Vector3.ZERO
var _transition_yaw := 0.0
var _notice := ""
var _notice_time := 0.0
var _show_driver := true
var _visual_pitch := 0.0
var _visual_bank := 0.0


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-speeder"):
		set_physics_process(false)
		return
	add_to_group("speeder_vehicle")
	inspection = opts.has("inspect") or opts.has("pose") or opts.has("free")
	_show_driver = not opts.has("no-driver")
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0 if inspection else 4
	collision_mask = 0 if inspection else 1
	safe_margin = 0.025
	assembly = Node3D.new()
	assembly.name = "Speeder"
	add_child(assembly)
	var geometry := Node3D.new()
	geometry.name = "Model"
	assembly.add_child(geometry)
	geometry.scale = Vector3.ONE * Model.SCALE
	rear_lights = Model.build(world, geometry)
	driver = Driver.build(world, assembly, geometry)
	driver.visible = _show_driver
	set_rear_light(not opts.has("no-rear-light"))
	_shadow(world)
	if not inspection:
		# Broad hull envelope; only the visual child banks, so contacts stay predictable.
		var shape := CollisionShape3D.new()
		shape.name = "HullCollision"
		var hull := BoxShape3D.new()
		hull.size = Vector3(6.6, 1.65, 2.5)
		shape.shape = hull
		shape.position = Vector3(0.35, 0.93, 0.0)
		add_child(shape)
		pilot = Pilot.new()
		pilot.name = "PilotOnFoot"
		# The walker must not inherit the moving vehicle transform.
		get_parent().add_child(pilot)
		pilot.setup(world)
		dock = get_tree().get_first_node_in_group("speeder_dock")
		reset_at_dock()
		if opts.has("start-flight"):
			state = State.Flight
			global_position = Dock.BERTH + Vector3(13.0, 0.0, 0.0)
			dock.set_berthed(false)
		if opts.has("start-walking"):
			_exit_vehicle()
	else:
		position.y = HOVER_HEIGHT
		set_physics_process(false)
	if opts.has("inside-check"):
		load("res://tower/regions/env.gd")._inside_check(assembly)
	_update_visual(0.0)


func reset_at_dock() -> void:
	state = State.Docked
	global_position = Dock.BERTH
	heading = PI / 2.0
	aim_yaw = heading
	aim_pitch = 0.0
	rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	_visual_pitch = 0.0
	_visual_bank = 0.0
	assembly.rotation = Vector3.ZERO
	_space_armed = not _space_held and not Input.is_physical_key_pressed(KEY_SPACE)
	if is_instance_valid(pilot):
		pilot.hide_pilot()
	if is_instance_valid(driver):
		driver.visible = _show_driver
	if is_instance_valid(dock):
		dock.set_berthed(true)
	_notice_time = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if Sim.shot_mode or not is_instance_valid(assembly):
		return
	if event is InputEventKey:
		if event.physical_keycode == KEY_SPACE:
			_space_held = event.pressed
			if not event.pressed:
				_space_armed = true
		if not event.pressed or event.echo:
			return
		if event.physical_keycode == KEY_L:
			set_rear_light(not rear_light_on)
		if inspection or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			return
		match event.physical_keycode:
			KEY_F: interact()
			KEY_SPACE:
				if state == State.Docked and _space_armed:
					begin_undock()
				_space_armed = false


func _physics_process(delta: float) -> void:
	if inspection or Sim.shot_mode:
		return
	var command := Vector3.ZERO  # right, vertical, forward
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if captured:
		command.x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		command.y = float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
		command.z = float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	if not Input.is_physical_key_pressed(KEY_SPACE):
		_space_held = false
		_space_armed = true
	advance(delta, command, Input.is_physical_key_pressed(KEY_SPACE) or not captured)


## Explicit command input keeps physics independent of keyboard layout and test frame rate.
func advance(delta: float, command: Vector3, brake: bool) -> void:
	_notice_time = maxf(0.0, _notice_time - delta)
	match state:
		State.Flight: _fly(delta, command, brake)
		State.Docking, State.Undocking: _berth_transition(delta)
		State.Docked, State.Walking:
			velocity = Vector3.ZERO
			global_position = Dock.BERTH
			rotation.y = 0.0
			if is_walking() and pilot.walker.global_position.y < Dock.DECK_Y - 0.65:
				pilot.show_at(Dock.EXIT, PI / 2.0)
	_update_visual(delta)


func _fly(delta: float, command: Vector3, brake: bool) -> void:
	var old_heading := heading
	var turn := clampf(wrapf(aim_yaw - heading, -PI, PI) * 4.0, -1.65, 1.65) * delta
	var proposed := global_transform
	proposed.basis = Basis(Vector3.UP, heading + turn - PI / 2.0)
	# Rotating a long hull beside the jetty must not sweep its tail through a rail.
	if not test_move(proposed, Vector3.ZERO, null, safe_margin, true):
		heading = wrapf(heading + turn, -PI, PI)
	rotation.y = heading - PI / 2.0
	var forward := Vector3(-sin(heading), 0.0, -cos(heading))
	var right := Vector3(cos(heading), 0.0, -sin(heading))
	var old_velocity := velocity
	var pitched_forward := forward * cos(aim_pitch) + Vector3.UP * sin(aim_pitch)
	var want := pitched_forward * command.z * (MAX_SPEED if command.z >= 0.0 else REVERSE_SPEED)
	want += right * command.x * STRAFE_SPEED + Vector3.UP * command.y * CLIMB_SPEED
	want = want.limit_length(MAX_SPEED)
	var rate := 1.15 if command.length_squared() > 0.0 else 0.85
	if command.z < 0.0 and velocity.dot(forward) > 0.1:
		# S first opposes forward travel, then reaches a deliberately slow reverse.
		rate = 2.0
	if brake:
		want = Vector3.ZERO
		rate = 5.5
	velocity = velocity.lerp(want, 1.0 - exp(-rate * delta))
	if want == Vector3.ZERO and velocity.length() < 0.06:
		velocity = Vector3.ZERO
	move_and_slide()
	if global_position.y < HOVER_HEIGHT:
		global_position.y = HOVER_HEIGHT
		velocity.y = maxf(0.0, velocity.y)
	var acceleration := (velocity - old_velocity) / maxf(delta, 0.001)
	var yaw_rate := wrapf(heading - old_heading, -PI, PI) / maxf(delta, 0.001)
	_visual_pitch = lerpf(_visual_pitch, -aim_pitch * minf(1.0, velocity.length() / 4.0)
		+ clampf(acceleration.dot(forward) * 0.008, -0.10, 0.10), 1.0 - exp(-4.0 * delta))
	_visual_bank = lerpf(_visual_bank, clampf(yaw_rate * velocity.length() * 0.018
		- command.x * 0.10, -0.24, 0.24), 1.0 - exp(-4.0 * delta))


func interact() -> void:
	match state:
		State.Flight:
			var reason := docking_obstacle()
			if reason.is_empty():
				state = State.Docking
				_transition_from = global_position
				_transition_yaw = heading
				_transition_time = 0.0
				velocity = Vector3.ZERO
				_space_armed = false
			else:
				_notice = reason
				_notice_time = 3.0
		State.Docked: _exit_vehicle()
		State.Walking:
			if pilot.walker.global_position.distance_to(Dock.EXIT) < 1.6:
				pilot.hide_pilot()
				driver.visible = _show_driver
				state = State.Docked
				aim_yaw = heading
				aim_pitch = 0.0
				_space_armed = false


func docking_obstacle() -> String:
	var offset := global_position - Dock.BERTH
	if offset.length() > 8.0 or offset.x < -0.8:
		return "Dem Steg von hinten nähern · Pfeilrichtung folgen"
	if absf(offset.y) > 0.7:
		return "Auf Höhe der Anlegestelle gehen · Q / E"
	if absf(offset.z) > 0.65:
		return "Seitlich zur Anlegestelle ausrichten · A / D"
	if absf(wrapf(heading - PI / 2.0, -PI, PI)) > deg_to_rad(25.0):
		return "Nase in Pfeilrichtung drehen"
	if velocity.length() > DOCK_SPEED:
		return "Zum Anlegen abbremsen · Leertaste"
	# Validate the complete assisted sweep before accepting F, including hull orientation.
	for i in range(1, 17):
		var t := float(i) / 16.0
		var pose := Transform3D(Basis(Vector3.UP, lerp_angle(heading, PI / 2.0, t) - PI / 2.0),
			global_position.lerp(Dock.BERTH, t))
		if test_move(pose, Vector3.ZERO, null, safe_margin, true):
			return "Anflug freihalten · etwas vom Steg abrücken"
	return ""


func begin_undock() -> void:
	if state != State.Docked:
		return
	state = State.Undocking
	_transition_time = 0.0
	_transition_from = global_position
	_transition_yaw = heading
	aim_yaw = heading
	aim_pitch = 0.0
	_space_armed = false
	dock.set_berthed(false)


func _berth_transition(delta: float) -> void:
	_transition_time += delta
	var docking := state == State.Docking
	var duration := DOCK_SECONDS if docking else UNDOCK_SECONDS
	var t := clampf(_transition_time / duration, 0.0, 1.0)
	var blend := t * t * (3.0 - 2.0 * t)
	var target := Dock.BERTH if docking else Dock.BERTH + Vector3(-4.0, 0.4, -3.0)
	var next := _transition_from.lerp(target, blend)
	heading = lerp_angle(_transition_yaw, PI / 2.0, blend)
	rotation.y = heading - PI / 2.0
	var hit := move_and_collide(next - global_position)
	velocity = Vector3.ZERO
	_visual_pitch = lerpf(_visual_pitch, 0.0, 1.0 - exp(-5.0 * delta))
	_visual_bank = lerpf(_visual_bank, 0.0, 1.0 - exp(-5.0 * delta))
	if hit != null:
		state = State.Flight
		aim_yaw = heading
		_notice = "Anlegehilfe unterbrochen · Weg ist versperrt"
		_notice_time = 3.0
		return
	if t >= 1.0:
		global_position = target
		state = State.Docked if docking else State.Flight
		aim_yaw = heading
		aim_pitch = 0.0
		_space_armed = false
		dock.set_berthed(docking)


func _exit_vehicle() -> void:
	state = State.Walking
	driver.visible = false
	pilot.show_at(Dock.EXIT, PI / 2.0)
	aim_yaw = 0.25
	aim_pitch = 0.0


func is_walking() -> bool:
	return state == State.Walking


func is_flying() -> bool:
	return state == State.Flight


func focus_position() -> Vector3:
	if is_walking():
		return pilot.get_focus()
	return global_position + Vector3.UP * 1.0


func status_text() -> String:
	if _notice_time > 0.0:
		return _notice
	match state:
		State.Docked: return "ANGELEGT · TESTSTEG 01"
		State.Docking: return "ANLEGEN · Speeder richtet sich aus"
		State.Undocking: return "ABLEGEN · Abstand zum Steg herstellen"
		State.Walking: return "ZU FUSS · TESTSTEG 01"
	return "FREIER FLUG" if velocity.length() > 0.3 else "SCHWEBEN"


func prompt_text() -> String:
	match state:
		State.Docked: return "Leertaste · Ablegen     F · Aussteigen"
		State.Walking:
			return "F · Einsteigen" if pilot.walker.global_position.distance_to(Dock.EXIT) < 1.6 else "Zum Speeder gehen, um einzusteigen"
		State.Flight:
			var reason := docking_obstacle()
			if reason.is_empty():
				return "F · Anlegen"
			return reason if global_position.distance_to(Dock.BERTH) < 15.0 else "R · Zurück zum Teststeg"
	return ""


func _process(_delta: float) -> void:
	if is_instance_valid(assembly):
		_update_visual(0.0)


func _update_visual(_delta: float) -> void:
	# The body and occupant share the same small visual hover; berth coordinates stay fixed.
	assembly.position.y = 0.032 * sin(Sim.t * 1.1) if inspection or state == State.Flight else 0.0
	assembly.rotation = Vector3(_visual_bank, 0.0, _visual_pitch)
	if is_instance_valid(_shadow_node):
		_shadow_node.global_position = Vector3(global_position.x, 0.008, global_position.z)
		_shadow_node.rotation.y = rotation.y
		_shadow_node.visible = global_position.y < 20.0


func set_rear_light(on: bool) -> void:
	rear_light_on = on
	if is_instance_valid(rear_lights):
		rear_lights.visible = on


func _shadow(world) -> void:
	_shadow_node = Node3D.new()
	_shadow_node.name = "GroundShadow"
	add_child(_shadow_node)
	_shadow_node.top_level = true
	_shadow_node.scale = Vector3(Model.SCALE, 1.0, Model.SCALE)
	var b = world.new_builder(_shadow_node, "speeder_shadow")
	var centre := Color("#10181d", 0.28)
	var edge := Color("#10181d", 0.0)
	var origin := Vector3(0.40, 0.0, 0.0)
	for i in 32:
		var a := TAU * float(i) / 32.0
		var c := TAU * float(i + 1) / 32.0
		var p := origin + Vector3(cos(a) * 3.65, 0.0, sin(a) * 1.12)
		var q := origin + Vector3(cos(c) * 3.65, 0.0, sin(c) * 1.12)
		b.overlay_poly(PackedVector3Array([origin, p, q]), [centre, centre, centre])
		b.overlay_poly(PackedVector3Array([p, origin + (p - origin) * Vector3(1.25, 1.0, 1.5),
			origin + (q - origin) * Vector3(1.25, 1.0, 1.5), q]), [centre, edge, edge, centre])
	b.commit()
