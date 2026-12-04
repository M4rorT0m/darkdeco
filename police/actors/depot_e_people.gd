extends Node3D
## Static figures at the east flank of CENTRAL's depot, THE HOLDING HOUSE (police/regions/depot_e.gd),
## from the game's own rig (scripts/actors/person_rig.gd): three at the intake dock (south, L1) as
## dark silhouettes against the gate's glow and the opening's lamps, one on the L4 terrace at the
## wing's police door. Feet, yaw and the light behind each come from depot_e.gd FIGURES
## ([x, y, d, yaw, light x, light y, light d]).
## LIGHT: as police/actors/foot_people.gd: the rig's painted two-tone light as a warm RIM from the
## light behind each figure; each figure gets its own copy of the people material.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
## --no-figures skips them; --police-depot=w|0 too (the flank is not built).

const Plan = preload("res://police/plan.gd")
const DepotE = preload("res://police/regions/depot_e.gd")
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
	if opts.has("no-figures") or not Plan.flank_on(DepotE.SIDE):
		return
	var cfgs := [MAN, MAN_LIGHT, MAN, MAN_LIGHT]
	var i := 0
	for f in DepotE.FIGURES:
		var feet := Vector3(float(f[0]), float(f[1]), -float(f[2]))
		var src := Vector3(float(f[4]), float(f[5]), -float(f[6]))
		var key := (src - (feet + Vector3(0, 1.3, 0))).normalized()
		var rig: Node3D = PersonRig.new()
		rig.name = "depot_e_figure_%d" % i
		rig.setup(world, (cfgs[i % cfgs.size()] as Dictionary).duplicate())
		rig.position = feet
		rig.rotation.y = float(f[3])
		add_child(rig)
		_own_material(rig, key)
		i += 1
	print("[depot_e_people] %d figures at the intake dock and the L4 terrace" % i)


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
