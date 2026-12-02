extends Node3D
## Display actor only. The model is separate so entry / player flight can be added later.
const Sim = preload("res://scripts/sim.gd")
const Model = preload("res://speeder/model.gd")
const Driver = preload("res://speeder/driver.gd")
const HOVER_HEIGHT := 0.72 * Model.SCALE
var assembly: Node3D
var rear_lights: Node3D
var rear_light_on := true

func setup(world, opts: Dictionary) -> void:
	if opts.has("no-speeder"):
		return
	assembly = Node3D.new()
	assembly.name = "Speeder"
	add_child(assembly)
	# Resize the vehicle only; the normal-size driver shares its unscaled hover parent.
	var geometry := Node3D.new()
	geometry.name = "Model"
	assembly.add_child(geometry)
	geometry.scale = Vector3.ONE * Model.SCALE
	rear_lights = Model.build(world, geometry)
	if not opts.has("no-driver"):
		Driver.build(world, assembly, geometry)
	set_rear_light(not opts.has("no-rear-light"))
	_shadow(world)
	_process(0.0)
	if opts.has("inside-check"):
		load("res://tower/regions/env.gd")._inside_check(assembly)


func set_rear_light(on: bool) -> void:
	rear_light_on = on
	if is_instance_valid(rear_lights):
		rear_lights.visible = on


func _unhandled_input(event: InputEvent) -> void:
	if Sim.shot_mode or not is_instance_valid(assembly):
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_L:
		set_rear_light(not rear_light_on)


func _process(_delta: float) -> void:
	if is_instance_valid(assembly):
		assembly.position.y = HOVER_HEIGHT + 0.04 * Model.SCALE * sin(Sim.t * 1.1)


func _shadow(world) -> void:
	var node := Node3D.new()
	node.name = "GroundShadow"
	add_child(node)
	node.scale = Vector3(Model.SCALE, 1.0, Model.SCALE)
	var b = world.new_builder(node, "speeder_shadow")
	# A soft painted footprint remains on the ground while the speeder hovers above it.
	var centre := Color("#10181d", 0.28)
	var edge := Color("#10181d", 0.0)
	var origin := Vector3(0.40, 0.008, 0.0)
	for i in 32:
		var a := TAU * float(i) / 32.0
		var c := TAU * float(i + 1) / 32.0
		var p := origin + Vector3(cos(a) * 3.65, 0.0, sin(a) * 1.12)
		var q := origin + Vector3(cos(c) * 3.65, 0.0, sin(c) * 1.12)
		b.overlay_poly(PackedVector3Array([origin, p, q]), [centre, centre, centre])
		b.overlay_poly(PackedVector3Array([p, origin + (p - origin) * Vector3(1.25, 1.0, 1.5),
			origin + (q - origin) * Vector3(1.25, 1.0, 1.5), q]), [centre, edge, edge, centre])
	b.commit()
