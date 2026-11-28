extends Node3D
## PEOPLE of the interior: the game's own figures (scripts/actors/person_rig.gd).
##   * the player: the same detective as in the city (same cfg, colors, gait), standing in the
##     dark beside the lamp's pool, looking at the body
##   * the victim: the same rig with a woman's colors (a slate-blue evening dress with a white collar, belt and trim (painted: victim.gd), a cloche hat, pale
##     skin), laid on her back across the floor, head to the left, one arm flung out
## Indoors there is no fog, so the "as seen" colors are used directly; the figures take no
## lamp light (all light here is painted), so they read as flat graphic silhouettes.
##   --player-test=SCRIPT   drive the player in shot mode (see scripts/actors/player.gd)

const Sim = preload("res://scripts/sim.gd")
const Builder = preload("res://scripts/builder.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const PlayerScript = preload("res://scripts/actors/player.gd")
const K = preload("res://interior/regions/kit.gd")

const PLAYER_FEET := Vector3(0.05, K.FLOOR, -6.3)

var world
var player: CharacterBody3D


func setup(p_world, opts: Dictionary) -> void:
	world = p_world
	_make_player(String(opts.get("player-test", "")))
	_make_victim()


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
	# the city's player cfg (scripts/actors/people.gd _make_player); no fog indoors, no lamp
	var cfg := PersonRig.detective_look({
		"coat": "#16191c", "hat": "#18140f", "skin": "#5e5650", "hand": "#544c47", "hair": "#16120e",
		"trousers": "#1a1512", "shoes": "#120d0a",
		"sweater": "#35242a", "shirt": "#7d7a74", "tie": "#4d1b1d",
		"rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0, "fog": 0.0,
		"stride": 0.92, "arm_swing": 9.0, "lean": 3.0, "toe_off": 20.0, "head_pitch": 16.0,
		# painted light from the pendant lamp (to his right, above)
		"key": Vector3(0.6, 0.62, 0.5),
	})
	var rig := _new_rig(cfg, 1.0)
	player = PlayerScript.new()
	player.name = "Player"
	player.add_to_group("player")
	add_child(player)
	player.stride_world = 0.92
	player.setup_player(rig, {"pos": PLAYER_FEET, "yaw": atan2(1.0, 1.1), "phase": 0.5}, test_script)


func _make_victim() -> void:
	var cfg := {
		"coat": "#43505f", "hat": "#1c2026", "skin": "#b8a493", "hand": "#a8937f", "hair": "#1a110d",
		"trousers": "#2e2724", "shoes": "#120c0a",
		"rx_coat": 0.0, "rx_hat": 0.0, "rx_skin": 0.0, "rx_legs": 0.0, "fog": 0.0,
		"legs_w": 0.0, "brim_scale": 0.62, "torso_w": 0.88, "torso_f": 0.95, "hem_front": 0.2, "hem_back": 0.2, "hem_side": 0.27,
	}
	var rig := _new_rig(cfg, 0.96)
	rig.pose_walk(0.0, 0.0, 0.0)
	# the near arm (the rig's right, local -x, toward the camera) thrown up over her head onto
	# the boards, the far arm at her side, the head rolled toward us
	rig._set_arm(0, deg_to_rad(-8.0), deg_to_rad(28.0), deg_to_rad(150.0))
	rig._set_arm(1, deg_to_rad(0.0), deg_to_rad(10.0), deg_to_rad(4.0))
	rig.neck.rotation = Vector3(deg_to_rad(-6.0), deg_to_rad(-12.0), 0.0)
	# lay it down: local +Y (head) -> world -X, local +Z (face) -> world +Y, local +X -> world -Z
	var holder := Node3D.new()
	holder.name = "Victim"
	holder.add_child(rig)
	holder.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)),
		Vector3(K.BODY_FEET_X, K.FLOOR + 0.16, -K.BODY_D))
	add_child(holder)
