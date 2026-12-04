extends Node3D
## Scene 7's playable vehicle. The design workshop remains independent on key 1.
const Berths = preload("res://openworld/speeder/berths.gd")
const Collisions = preload("res://openworld/speeder/collisions.gd")
const Vehicle = preload("res://openworld/speeder/vehicle.gd")
const LEGACY_OPTIONS := ["no-speeder", "pose", "free", "fly", "fly-selftest", "walk-selftest", "walk-at"]

static func legacy(opts: Dictionary) -> bool:
	for key in LEGACY_OPTIONS:
		if opts.has(key):
			return true
	for key in opts:
		if String(key).begins_with("walk-"):
			return true
	return false

func setup(world, opts: Dictionary) -> void:
	if legacy(opts):
		return
	var berths := Berths.new()
	add_child(berths)
	berths.setup(world, opts)
	if berths.home().is_empty():
		push_warning("[speeder] MERIDIAN is disabled; keeping the existing walking camera")
		return
	var collision := Collisions.new()
	add_child(collision)
	collision.setup(world, opts)
	# Replace the old detective instance with the same rig's vehicle/walking pair.
	var city := get_tree().get_first_node_in_group("openworld_city")
	var handbuilt := city.get_node_or_null("handbuilt")
	if handbuilt != null and is_instance_valid(handbuilt.place):
		var old := handbuilt.place.find_child("Player", true, false) as CharacterBody3D
		if old != null:
			old.visible = false
			old.set_physics_process(false)
			old.collision_layer = 0
			old.collision_mask = 0
			old.remove_from_group("player")
	var vehicle := Vehicle.new()
	vehicle.name = "WorldSpeeder"
	add_child(vehicle)
	vehicle.registry = berths
	vehicle.setup(world, opts)
	# A start pad without authored walk colliders (--yard-start) only has the
	# collision service's copies, which the physics space sees from its next step; the exit check
	# at setup then finds no floor. Retry the spawn once the space has them.
	if opts.has("yard-start") and not opts.has("start-docked") and not opts.has("start-flight"):
		await get_tree().physics_frame
		await get_tree().physics_frame
		if is_instance_valid(vehicle) and not vehicle.is_walking():
			vehicle.reset_at_dock()
