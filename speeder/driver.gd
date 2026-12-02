extends RefCounted
## One static occupant preview, using the game's detective at his normal scale.
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const Seated = preload("res://casino/actors/players.gd")
const GRIPS := [Vector3(0.98, 1.52, 0.27), Vector3(0.98, 1.52, 0.83)]


static func build(world, vehicle: Node3D) -> Node3D:
	var rig := PersonRig.new()
	rig.name = "Driver"
	vehicle.add_child(rig)
	rig.position = Vector3(1.47, 0.46, 0.55)
	rig.rotation.y = -PI * 0.5  # rig +Z faces the vehicle's nose (-X)
	var cfg := PersonRig.detective_look({
		"seat_h": 0.528, "thigh_fwd": 78.0, "knee_flex": 75.0,
		"lean": 7.0, "head_pitch": 7.0, "head_yaw": 0.0,
		"hem_front": 0.40, "hem_back": 0.17, "hem_side": 0.235,
		# The established player palette from scripts/actors/people.gd.
		"coat": "#16191c", "hat": "#18140f", "skin": "#8a8076", "hand": "#4b4140",
		"hair": "#16120e", "sweater": "#35242a", "shirt": "#7d7a74", "tie": "#4d1b1d",
		"trousers": "#1a1512", "shoes": "#120d0a",
		"fog": 0.0, "rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0,
		"key": Vector3(-0.4, 0.8, 0.4),
	})
	rig.setup(world, cfg)
	# Reuse the seated coat drape and arm reach; the pose stays fixed for inspection.
	Seated.sit(rig, 0.0)
	for hand in 2:
		var target := rig.to_local(vehicle.to_global(GRIPS[hand]))
		Seated.reach(rig, hand, target, 20.0)
	return rig
