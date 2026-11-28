extends Node3D
## Two existing city pedestrians at their real 1.0 rig scale, for spatial scale and life.
## PersonRig proportions/colours and NpcWalker are reused from people.gd. Their motion is
## a pure function of Sim.t, so frozen captures and gap-colour pairs remain identical.
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const People = preload("res://scripts/actors/people.gd")
const NpcWalker = preload("res://scripts/actors/npc_walker.gd")
const L = preload("res://cornertest_b/junction/layout.gd")

# The original bridge pedestrian's palette and proportions, without the painting's
# 1.25x forced-perspective enlargement. No new character design.
const BRIDGE_LOOK := {
	"coat": "#101920", "hat": "#0e1821", "skin": "#1c2228", "hair": "#0e1418",
	"trousers": "#10171c", "shoes": "#0c1014",
	"rx_coat": 0.03, "rx_hat": 0.03, "rx_skin": 0.1, "rx_legs": 0.05,
	"stride": 1.12, "arm_swing": 24.0, "lean": 1.0,
	"torso_f": 1.3, "torso_b": 1.12, "torso_dz": 0.02, "hem_dz": 0.06, "hem_back": 0.18,
}
# The original upper-gallery pedestrian's palette and proportions at the same human
# scale; his new route stays in the middle of the right bank's six-metre walkway.
const BANK_LOOK := {
	"coat": "#11171d", "hat": "#161a20", "skin": "#474a50", "hair": "#101418",
	"trousers": "#11161b", "shoes": "#0d1014",
	"rx_coat": 0.03, "rx_hat": 0.03, "rx_skin": 0.1, "rx_legs": 0.05,
	"stride": 0.6, "arm_swing": 10.0, "lean": 1.0, "toe_off": 20.0,
	"hem_back": 0.18, "hem_front": 0.17, "coat_flare": 0.0,
	"hem_margin_b": 0.03, "hem_margin_f": 0.04,
	"torso_f": 1.1, "torso_b": 1.1, "torso_w": 1.12,
}

func setup(world, opts: Dictionary) -> void:
	if opts.has("no-life"):
		return
	var bridge := PackedVector3Array([Vector3(-8, 0, -59.8), Vector3(10, 0, -59.8)])
	_spawn(world, "BridgePedestrian", BRIDGE_LOOK, bridge, 4.0, 1.0, {
		"speed": 1.15, "stride": 1.12, "phase0": 0.5,
		"pause_end": 4.0, "pause_start": 6.0, "turn_sign": -1.0,
	})
	var bank := PackedVector3Array([L.point_on_bank(85.0, -26.0), L.point_on_bank(112.0, -26.0)])
	_spawn(world, "BankPedestrian", BANK_LOOK, bank, 8.0, -1.0, {
		"speed": 0.9, "stride": 0.6, "phase0": 0.5,
		"pause_end": 7.0, "pause_start": 4.0, "turn_sign": 1.0,
	})
	print("[junction] two original city pedestrians, scale=1.0, deterministic paths")

func _spawn(world, label: String, original_look: Dictionary, path: PackedVector3Array,
	s0: float, direction: float, motion: Dictionary) -> void:
	var at: Vector3 = path[0].lerp(path[1], s0 / path[0].distance_to(path[1]))
	var cfg: Dictionary = People._cfg_colors(original_look.duplicate(true), at + Vector3.UP * 1.2)
	var rig := PersonRig.new()
	rig.name = "Rig"
	rig.setup(world, cfg)
	rig.scale = Vector3.ONE
	var walker := NpcWalker.new()
	walker.name = label
	add_child(walker)
	walker.setup_walker(rig, path, s0, direction, motion)
