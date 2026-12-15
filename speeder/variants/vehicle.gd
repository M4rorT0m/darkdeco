extends "res://speeder/actors/roadster.gd"
## A different body around the exact same controller, controls, cockpit and detective.
const Session = preload("res://speeder/variants/session.gd")
const Coach = preload("res://speeder/variants/coach.gd")
const Cabriolet = preload("res://speeder/variants/cabriolet.gd")
const ATLAS_DECK_GAP := 0.10
var variant_index := 0
var atlas: Cabriolet
var _undock_pending := false
var _exit_pending := false
var _door_blocker: CollisionShape3D


func setup(world, opts: Dictionary) -> void:
	var local_opts := Session.options(opts)
	variant_index = Session.selected
	super.setup(world, local_opts)
	if is_instance_valid(assembly) and variant_index != 2:
		var envelope := measure_envelope(assembly)
		if inspection and (atlas or variant_index >= 3):
			position.y = ATLAS_DECK_GAP - envelope.z
		if is_instance_valid(hull_shape):
			var cylinder := hull_shape.shape as CylinderShape3D
			cylinder.height = envelope.x
			cylinder.radius = envelope.y
		if is_instance_valid(_shadow_node):
			_shadow_node.scale.x *= envelope.x / 6.7
			_shadow_node.scale.z *= 1.62
	if atlas:
		var roof := 1.0 if Session.atlas_roof_closed else 0.0
		var doors := 0.0
		if Sim.shot_mode:
			roof = float(opts.get("atlas-roof", roof))
			if inspection or state == State.Docked:
				doors = float(opts.get("atlas-doors", 0.0))
		atlas.set_pose(roof, doors)


func _build_model(world, geometry: Node3D) -> void:
	if variant_index == 2:
		super._build_model(world, geometry)
		return
	var id: String = Session.IDS[variant_index]
	if variant_index >= 3:
		rear_lights = Coach.new(id).build(world, geometry)
	else:
		rear_lights = load("res://speeder/variants/%s.gd" % id).build(world, geometry)
	if variant_index == 0:
		atlas = Cabriolet.new()
		atlas.setup(world, geometry)
	driver = Driver.build(world, assembly, geometry, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if atlas and not Sim.shot_mode and not get_tree().paused and event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_C:
				atlas.roof_closed = not atlas.roof_closed
				Session.atlas_roof_closed = atlas.roof_closed
				get_viewport().set_input_as_handled()
				return
			KEY_T:
				if can_move_doors():
					atlas.doors_open = not atlas.doors_open
				get_viewport().set_input_as_handled()
				return
	super._unhandled_input(event)


func can_move_doors() -> bool:
	return inspection or (state == State.Docked and not _undock_pending and not _exit_pending)


func _process(delta: float) -> void:
	super._process(delta)
	if atlas and not Sim.shot_mode:
		atlas.advance(delta)


func reset_at_dock() -> void:
	_undock_pending = false
	_exit_pending = false
	if _door_blocker:
		_door_blocker.disabled = true
	super.reset_at_dock()


func begin_undock() -> void:
	if atlas and state == State.Docked:
		_exit_pending = false
		atlas.doors_open = false
		if atlas.door_amount > 0.0:
			# The gate must stay down while the driver's door crosses the jetty.
			_undock_pending = true
			return
	super.begin_undock()


func interact() -> void:
	if atlas and state == State.Docked:
		# Do not place the walker inside the door's sweep.
		_undock_pending = false
		if atlas.door_moving():
			_exit_pending = true
			return
	super.interact()
	if _door_blocker and not is_walking():
		_door_blocker.disabled = true


func _exit_vehicle() -> void:
	super._exit_vehicle()
	if not atlas or not atlas.doors_open:
		return
	# Only the driver-side door projects over the walkable jetty. Attach its
	# blocker to the parked vehicle and retire it before moving the hinges.
	if not _door_blocker:
		var hinge := assembly.get_node("Model/DriverDoor") as Node3D
		# Follow the raised door shoulder as well as the low step.
		var leaf := hinge.get_node("Leaf/surfaces") as MeshInstance3D
		var bounds := leaf.get_aabb()
		var box := BoxShape3D.new()
		box.size = Vector3(1.79, bounds.size.y, 0.30) * Model.SCALE
		_door_blocker = CollisionShape3D.new()
		_door_blocker.name = "ParkedDoor"
		_door_blocker.shape = box
		add_child(_door_blocker)
		_door_blocker.position = to_local(hinge.to_global(Vector3(0.895, bounds.get_center().y, -0.164)))
		_door_blocker.rotation.y = hinge.rotation.y
	_door_blocker.disabled = false


func _physics_process(delta: float) -> void:
	if _undock_pending and not atlas.door_moving():
		_undock_pending = false
		super.begin_undock()
	elif _exit_pending and not atlas.door_moving():
		_exit_pending = false
		super.interact()
	super._physics_process(delta)


func prompt_text() -> String:
	if _undock_pending:
		return "Türen schließen · Ablegen"
	if _exit_pending:
		return "Tür bewegt sich · Aussteigen"
	return super.prompt_text()


func model_envelope() -> Vector2:
	var measured := measure_envelope(assembly)
	return Vector2(measured.x, measured.y)


## Length and radius about the flight pivot, plus the lowest vertex relative
## to the model origin for boarding with the suspension lowered.
static func measure_envelope(root: Node3D, frame: Node3D = null) -> Vector3:
	var half_length := 0.0
	var radius := 0.0
	var keel := INF
	# A parked car's shadow and deck offset are outside the scaled model.
	var inverse := (frame if frame else root).global_transform.affine_inverse()
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := child as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		var relative := inverse * mesh_node.global_transform
		for surface in mesh_node.mesh.get_surface_count():
			var arrays := mesh_node.mesh.surface_get_arrays(surface)
			for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
				var p := relative * vertex - BODY_PIVOT
				half_length = maxf(half_length, absf(p.x))
				radius = maxf(radius, Vector2(p.y, p.z).length())
				keel = minf(keel, p.y + BODY_PIVOT.y)
	return Vector3((half_length + 0.06) * 2.0, radius + 0.06, keel)
