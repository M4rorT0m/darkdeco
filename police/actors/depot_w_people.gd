extends Node3D
## Static figures of the motor pool (police/regions/depot_w.gd), from the game's own rig
## (scripts/actors/person_rig.gd): one at a launch gap of the lit mouth (L2 south), one by the
## lift in the repair hall's door, two on the L4 terrace at the marshal's cabin.
## Feet, facing and light come from depot_w.gd figures() ([u, y, d, facing deg right of north,
## light Vector3(u, y, d)]); u is the distance from the axis (x = sx * u).
## LIGHT: as police/actors/deck_crew.gd: the rig's painted two-tone light used as a warm RIM, the
## key pointing at the lit opening behind each figure; each figure its own material copy.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
## --no-figures skips them; --police-depot=e|0 too.

const Plan = preload("res://police/plan.gd")
const DepotW = preload("res://police/regions/depot_w.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")

const MAN := {"coat": "#1b2125", "hat": "#121416", "skin": "#4a382c", "hand": "#4a382c", "hair": "#0e0c0b",
	"trousers": "#15191c", "shoes": "#0c0b0a", "hat_on": true, "detail": 1}
const MAN_LIGHT := {"coat": "#2a2a26", "hat": "#1a1a18", "skin": "#4a382c", "hand": "#4a382c", "hair": "#0e0c0b",
	"trousers": "#1c1e1e", "shoes": "#0c0b0a", "hat_on": true, "detail": 1}
const RIM_MUL := Vector3(2.3, 1.7, 1.15)
const RIM_ADD := Vector3(0.26, 0.14, 0.04)
const SHADOW_MUL := Vector3(0.8, 0.82, 0.86)
const RIM_EDGE := 0.25


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-figures") or not Plan.flank_on(DepotW.SIDE):
		return
	var sx := Plan.flank_sx(DepotW.SIDE)
	var i := 0
	for f in DepotW.figures():
		var feet := Vector3(sx * float(f[0]), float(f[1]), -float(f[2]))
		var s: Vector3 = f[4]
		var src := Vector3(sx * s.x, s.y, -s.z)
		var key := (src - (feet + Vector3(0, 1.3, 0))).normalized()
		var t := deg_to_rad(float(f[3]))
		var face := Vector3(sin(t), 0.0, -cos(t))
		var rig: Node3D = PersonRig.new()
		rig.name = "depot_w_people_%d" % i
		rig.setup(world, (MAN_LIGHT if i % 2 == 1 else MAN).duplicate())
		rig.position = feet
		rig.rotation.y = atan2(face.x, face.z)
		add_child(rig)
		_own_material(rig, key)
		i += 1
	print("[depot_w_people] %d figures in the motor pool" % i)


func _own_material(rig: Node, key: Vector3) -> void:
	var shared = PersonRig.person_material(rig.world)
	var mine: ShaderMaterial = shared.duplicate()
	mine.set_shader_parameter("key_dir", key)
	mine.set_shader_parameter("key_edge", RIM_EDGE)
	mine.set_shader_parameter("lit_mul", RIM_MUL)
	mine.set_shader_parameter("lit_add", RIM_ADD)
	mine.set_shader_parameter("shadow_mul", SHADOW_MUL)
	var stack: Array = [rig]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).material_override == shared:
			(n as MeshInstance3D).material_override = mine
		for c in n.get_children():
			stack.append(c)
