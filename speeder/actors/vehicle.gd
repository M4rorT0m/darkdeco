extends Node3D
## Display actor only. The model is separate so entry / player flight can be added later.
const Sim = preload("res://scripts/sim.gd")
const Model = preload("res://speeder/model.gd")
const HOVER_HEIGHT := 0.72
var assembly: Node3D
var rear_lights: Node3D
var rear_light_on := true

func setup(world, opts: Dictionary) -> void:
	if opts.has("no-speeder"):
		return
	assembly = Node3D.new()
	assembly.name = "Speeder"
	add_child(assembly)
	rear_lights = Model.build(world, assembly)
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
		assembly.position.y = HOVER_HEIGHT + 0.04 * sin(Sim.t * 1.1)


func _shadow(world) -> void:
	var node := Node3D.new()
	node.name = "GroundShadow"
	add_child(node)
	var b = world.new_builder(node, "speeder_shadow")
	# A soft painted footprint remains on the ground while the speeder hovers above it.
	var centre := Color("#10181d", 0.28)
	var edge := Color("#10181d", 0.0)
	for i in 32:
		var a := TAU * float(i) / 32.0
		var c := TAU * float(i + 1) / 32.0
		var p := Vector3(cos(a) * 3.0, 0.008, sin(a) * 1.12)
		var q := Vector3(cos(c) * 3.0, 0.008, sin(c) * 1.12)
		b.overlay_poly(PackedVector3Array([Vector3(0, 0.008, 0), p, q]), [centre, centre, centre])
		b.overlay_poly(PackedVector3Array([p, Vector3(p.x * 1.25, 0.008, p.z * 1.5),
			Vector3(q.x * 1.25, 0.008, q.z * 1.5), q]), [centre, edge, edge, centre])
	b.commit()
