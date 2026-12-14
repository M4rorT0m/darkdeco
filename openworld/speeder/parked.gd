extends StaticBody3D
## The unattended car is a solid, unoccupied model. Boarding hands its geometry,
## berth and fittings to the city's one controller, keeping the walker and camera.
const Model = preload("res://speeder/model.gd")
const Vehicle = preload("res://speeder/actors/vehicle.gd")

var berth: Dictionary
var geometry: Node3D
var lights: Node3D
var hull := CollisionShape3D.new()
var shadow: Node3D
var speed_index := 7
var model_name := "Speedster"
var deck_drop := 0.0


func setup(world, car, pad: Dictionary, body: GDScript = Model) -> void:
	collision_layer = 4
	collision_mask = 0
	geometry = Node3D.new()
	geometry.name = "Model"
	add_child(geometry)
	geometry.scale = Vector3.ONE * Model.SCALE
	lights = body.build(world, geometry)
	lights.visible = car.rear_light_on
	hull.position = Vehicle.BODY_PIVOT
	hull.rotation.z = PI / 2.0
	var cylinder := CylinderShape3D.new()
	cylinder.height = 6.7
	cylinder.radius = 1.31
	hull.shape = cylinder
	add_child(hull)
	shadow = car._shadow_node.duplicate()
	add_child(shadow)
	shadow.top_level = false
	shadow.scale = Vector3.ONE * Model.SCALE
	move_to(pad)


func move_to(pad: Dictionary) -> void:
	berth = pad.duplicate()
	geometry.position.y = -deck_drop if berth.get("ground", false) else 0.0
	global_transform = Transform3D(Basis(Vector3.UP, float(berth.heading) - PI / 2.0), berth.position)
	shadow.position = Vector3.UP * (float(berth.deck_y) + 0.008 - global_position.y)
	shadow.rotation = Vector3.ZERO
	shadow.visible = bool(berth.get("ground", false))


func exchange(car) -> void:
	# Both use the same local origin, driver seat and cockpit eye point.
	var previous_model: Node3D = car._geometry
	previous_model.name = "Outgoing"
	geometry.reparent(car.assembly, false)
	previous_model.reparent(self, false)
	# The active assembly carries its own suspension and seated pilot.
	# Preserve the same deck clearance when leaving the empty car behind.
	geometry.position.y = 0.0
	var previous_name: String = car.model_name
	car.model_name = model_name
	model_name = previous_name
	var previous_drop: float = car.deck_drop
	car.deck_drop = deck_drop
	deck_drop = previous_drop
	car._geometry = geometry
	geometry = previous_model
	geometry.name = "Model"
	var previous_lights: Node3D = car.rear_lights
	car.rear_lights = lights
	car.rear_light_on = lights.visible
	lights = previous_lights
	var previous_shape: Shape3D = car.hull_shape.shape
	car.hull_shape.shape = hull.shape
	hull.shape = previous_shape
	var previous_scale: Vector3 = car._shadow_node.scale
	car._shadow_node.scale = shadow.scale
	shadow.scale = previous_scale
	var previous_index: int = car.speed_limit_index
	car.speed_limit_index = speed_index
	car._speed_scroll = 0.0
	speed_index = previous_index
	var previous_berth: Dictionary = car.berth
	car.berth = berth
	move_to(previous_berth)
	car.global_position = car.berth.position
	car.heading = car.berth.heading
	car.rotation = Vector3(0, car.heading - PI / 2.0, 0)
	car.aim_yaw = car.heading
	car.aim_pitch = 0.0
	car.reset_attitude()
	car._invalidate_candidate()
