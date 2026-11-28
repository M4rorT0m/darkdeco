extends Node3D
## The existing detective and player controller, with no NPCs or automatic movement.
## Debug only: --junction-player=x,y,z overrides the config's PLAYER_HOME.

const Builder = preload("res://scripts/builder.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const PlayerScript = preload("res://scripts/actors/player.gd")
const CameraRig = preload("res://cornertest_b/junction/camera.gd")
const PLAYER_SCALE := 1.01

var player: CharacterBody3D


func setup(world, opts: Dictionary) -> void:
	var scene_cfg: GDScript = world.get_parent().get("cfg")
	var home: Vector3 = scene_cfg.PLAYER_HOME
	var view_name := String(opts.get("junction-view", "entry"))
	if view_name == "corner":
		home = CameraRig.corner_point()
	elif view_name in ["across", "reverse"]:
		home = CameraRig.route_points()[-1]
	if opts.has("junction-player"):
		var parts := String(opts["junction-player"]).split(",")
		if parts.size() == 3:
			home = Vector3(float(parts[0]), float(parts[1]), float(parts[2]))
	var colors := {
		"coat": "#16191c", "hat": "#18140f", "skin": "#8a8076", "hand": "#4b4140", "hair": "#16120e",
		"sweater": "#35242a", "shirt": "#7d7a74", "tie": "#4d1b1d",
		"trousers": "#1a1512", "shoes": "#120d0a",
	}
	for key in colors:
		colors[key] = Builder.unfog(colors[key], home + Vector3(0, 1.1, 0))
	colors.merge({
		"rx_coat": 0.03, "rx_hat": 0.04, "rx_skin": 0.12, "rx_legs": 0.10,
		"stride": 0.92, "arm_swing": 9.0, "lean": 1.0, "toe_off": 20.0,
		"key": Vector3(0.7, 0.55, 0.3),
	})
	var rig := PersonRig.new()
	rig.name = "Rig"
	rig.setup(world, PersonRig.detective_look(colors))
	rig.scale = Vector3.ONE * PLAYER_SCALE
	player = PlayerScript.new()
	player.name = "Player"
	player.collision_mask = 3   # walkable paths on layer 1, solid buildings on layer 2
	player.add_to_group("player")
	add_child(player)
	player.stride_world = 0.92 * PLAYER_SCALE
	var initial_heading := "123.65" if view_name in ["across", "reverse"] else "180"
	var heading := deg_to_rad(float(opts.get("junction-heading", initial_heading)))
	player.setup_player(rig, {"pos": home, "yaw": heading, "phase": 0.5}, String(opts.get("player-test", "")))
	# An idle stance, not a frozen walking stride. The original controller owns movement.
	player.gait = 0.0
	player._apply_pose(0.0)
	print("[junction] detective home=%s original_rig scale=%.2f" % [home, PLAYER_SCALE])
