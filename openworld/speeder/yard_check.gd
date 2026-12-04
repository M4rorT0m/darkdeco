extends SceneTree
## The speeder at the Mail Yard (openworld/lots/handbuilt.gd YARD_AT).
## Windows: python tools/hidden_run.py --timeout 400 -- GODOT --path . --script res://openworld/speeder/yard_check.gd -- --scene=openworld --no-hud --buildings-watch=0 --dropin-actors=0 --yard-start
## Checks the --yard-start spawn on the visitor pad, real assisted landings on the pad, the gate
## court, a pier deck and the hall roof, and a straight flight in through a south hall door.

const Sim = preload("res://scripts/sim.gd")
const Vehicle = preload("res://speeder/actors/vehicle.gd")
const YPlan = preload("res://mailyard/plan.gd")
const DT := 1.0 / 60.0
var main: Node
var vehicle: CharacterBody3D
var city: Node
var yard: Node3D
var failures: PackedStringArray = []
var checks := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
	print("PASS: " if ok else "FAIL: ", label)


func tick(frames: int, command := Vector3.ZERO) -> void:
	for i in frames:
		await physics_frame
		vehicle.advance(DT, command, false)


## World point of a yard plan point (x, d) at height y.
func at(x: float, d: float, y: float) -> Vector3:
	return yard.to_global(Vector3(x, y, -d))


func run() -> void:
	Engine.physics_ticks_per_second = 600
	Engine.time_scale = 10.0
	Engine.max_physics_steps_per_frame = 64
	Sim.scene = "openworld"
	Sim.shot_mode = true
	Sim.frozen = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	vehicle = get_first_node_in_group("speeder_vehicle")
	city = get_first_node_in_group("openworld_city")
	yard = city._handbuilt.get_node_or_null("mailyard") if city != null else null
	if vehicle == null or yard == null:
		push_error("speeder or Mail Yard missing")
		quit(1)
		return
	vehicle.set_physics_process(false)
	await physics_frame
	await physics_frame
	check(vehicle.berth.get("id", "") == "mailyard_pad", "--yard-start parks the speeder on the yard's visitor pad")
	check(vehicle.is_walking(), "--yard-start: the detective stands beside it")
	var walker: CharacterBody3D = vehicle.pilot.walker
	walker._active = true
	await tick(45)
	check(walker.is_on_floor(), "the detective stands on the pad (real floor)")
	print("walker at ", walker.global_position, " pad deck y ", vehicle.berth.get("deck_y", 0.0))
	var deck := YPlan.deck_y()
	var places := {
		"visitor pad": at(YPlan.PAD_C.x + 8.0, YPlan.PAD_C.y, deck + YPlan.PAD_H),
		"gate court": at(380.0, 40.0, deck),
		"pier deck x 95": at(95.0, -340.0, deck),
		"hall roof": at(-200.0, 140.0, YPlan.layer_y(YPlan.L4)),
	}
	for label in places:
		await _land(places[label], label)
	await _fly_through()
	print("YARD CHECKS ", checks, " / FAILURES ", failures.size())
	for f in failures:
		print("FAILED: ", f)
	main.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)


func _place_flight(p: Vector3, yaw: float) -> void:
	vehicle.pilot.hide_pilot()
	vehicle.driver.visible = true
	vehicle.state = Vehicle.State.Flight
	vehicle.global_position = p
	vehicle.velocity = Vector3.ZERO
	vehicle.heading = yaw
	vehicle.aim_yaw = yaw
	vehicle.aim_pitch = 0.0
	vehicle.rotation = Vector3(0, yaw - PI / 2.0, 0)
	vehicle._visual_pitch = 0.0
	vehicle._visual_bank = 0.0
	vehicle.roll.reset()
	vehicle.reset_attitude()
	vehicle._invalidate_candidate()


func _land(floor_point: Vector3, label: String) -> void:
	_place_flight(floor_point + Vector3.UP * 4.0, yard.global_rotation.y)
	await physics_frame
	await tick(2)
	var reason: String = vehicle.docking_obstacle()
	check(reason.is_empty() and not vehicle._candidate.is_empty(), "landing spot found over the " + label)
	if vehicle._candidate.is_empty():
		print("  obstacle: ", reason)
		return
	vehicle.interact()
	for i in 900:
		if vehicle.state not in [Vehicle.State.Docking, Vehicle.State.Undocking]:
			break
		await tick(1)
	check(vehicle.state == Vehicle.State.Docked, "assisted landing completes on the " + label)
	check(absf(float(vehicle.berth.get("deck_y", 0.0)) - floor_point.y) < 0.6, "landed at the %s's height (%.1f vs %.1f)" % [label, float(vehicle.berth.get("deck_y", 0.0)), floor_point.y])


## Fly north at door height through the middle south door (x -185) into the hall.
func _fly_through() -> void:
	var start := at(-185.0, -80.0, YPlan.deck_y() + 40.0)
	_place_flight(start, yard.global_rotation.y)   # heading 0 = north (forward = -z)
	var t0 := Time.get_ticks_msec()
	var frames := 0
	for i in 1200:
		await tick(1, Vector3(0, 0, 1))
		frames += 1
		if -yard.to_local(vehicle.global_position).z > 120.0:
			break
	var local := yard.to_local(vehicle.global_position)
	print("fly-through: at plan (%.1f, %.1f), y %.1f after %d frames, %.0f km/h" % [local.x, -local.z, local.y, frames, vehicle.velocity.length() * 3.6])
	check(-local.z > 120.0, "flies in through a south hall door and on inside the hall (no invisible wall)")
	check(absf(local.x + 185.0) < 5.0, "the flight stays on its line through the door")
	print("fly-through wall time %d ms" % (Time.get_ticks_msec() - t0))

