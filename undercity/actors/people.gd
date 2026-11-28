extends Node3D
## PEOPLE of the undercity: the game's own figures (scripts/actors/person_rig.gd), the same
## player as in the city (same colors and gait), alone on the abandoned street.
## Colors are the city's "as seen" colors, unfogged at each figure's
## position, so they look the same here as up there.
##   --player-test=SCRIPT   drive the player in shot mode (see scripts/actors/player.gd)

const Sim = preload("res://scripts/sim.gd")
const Builder = preload("res://scripts/builder.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const NpcWalker = preload("res://scripts/actors/npc_walker.gd")
const PlayerScript = preload("res://scripts/actors/player.gd")

## street at d 36, concept-frame px ~(899, 584): 50 px tall like the city walker
const PLAYER_FEET := Vector3(13.3, 0.0, -36.0)
const PLAYER_SCALE := 1.01
const NPC_D := 42.5

var world
var player: CharacterBody3D


func setup(p_world, opts: Dictionary) -> void:
	world = p_world
	_make_player(String(opts.get("player-test", "")))



static func _cfg_colors(cfg: Dictionary, at: Vector3) -> Dictionary:
	for k in ["coat", "hat", "skin", "hand", "hair", "trousers", "shoes", "sweater", "shirt", "tie"]:
		if cfg.has(k):
			cfg[k] = Builder.unfog(cfg[k], at)
	return cfg


func _new_rig(cfg: Dictionary, scl: float) -> Node3D:
	var r: Node3D = PersonRig.new()
	r.name = "Rig"
	r.setup(world, cfg)
	r.scale = Vector3.ONE * scl
	return r


## yaw (model faces +Z) for an exact profile facing screen-right at p (as in the city)
static func profile_yaw(p: Vector3) -> float:
	var view := Vector3(p.x - Builder.CAM.x, 0.0, p.z - Builder.CAM.z).normalized()
	var right := Vector3(-view.z, 0.0, view.x)
	if right.x < 0.0:
		right = -right
	return atan2(right.x, right.z)


func _make_player(test_script: String) -> void:
	# the city's player cfg (scripts/actors/people.gd _make_player), unchanged
	var cfg := PersonRig.detective_look(_cfg_colors({
		"coat": "#16191c", "hat": "#18140f", "skin": "#8a8076", "hand": "#4b4140", "hair": "#16120e",
		"sweater": "#35242a", "shirt": "#7d7a74", "tie": "#4d1b1d",
		"trousers": "#1a1512", "shoes": "#120d0a",
		"rx_coat": 0.03, "rx_hat": 0.04, "rx_skin": 0.12, "rx_legs": 0.10,
		"stride": 0.92, "arm_swing": 9.0, "lean": 1.0, "toe_off": 20.0,
	}, PLAYER_FEET + Vector3(0, 1.1, 0)))
	var rig := _new_rig(cfg, PLAYER_SCALE)
	player = PlayerScript.new()
	player.name = "Player"
	player.add_to_group("player")
	add_child(player)
	player.stride_world = 0.92 * PLAYER_SCALE
	player.setup_player(rig, {"pos": PLAYER_FEET, "yaw": profile_yaw(PLAYER_FEET), "phase": 0.5}, test_script)


func _make_walker() -> void:
	# a dark passer-by crossing the street through the sun strip, colors of the city's bridge NPC
	var feet := Vector3(2.0, 0.0, -NPC_D)
	var cfg := _cfg_colors({
		"coat": "#101920", "hat": "#0e1821", "skin": "#1c2228", "hair": "#0e1418",
		"trousers": "#10171c", "shoes": "#0c1014",
		"rx_coat": 0.05, "rx_hat": 0.05, "rx_skin": 0.1, "rx_legs": 0.05,
		"stride": 0.95, "arm_swing": 14.0, "lean": 2.0,
	}, feet + Vector3(0, 1.1, 0))
	var rig := _new_rig(cfg, 1.0)
	var w: Node3D = NpcWalker.new()
	w.name = "Walker"
	add_child(w)
	# from behind the left tower's plinth to just short of the old machine
	var path := PackedVector3Array([Vector3(-11.0, 0.0, -NPC_D), Vector3(17.0, 0.0, -NPC_D)])
	w.setup_walker(rig, path, feet.x - path[0].x, -1.0, {
		"speed": 1.1, "stride": 0.95, "phase0": 0.2, "pause_end": 6.0, "pause_start": 5.0, "turn_sign": 1.0,
	})

