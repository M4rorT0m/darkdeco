extends Node3D
## Static figures at the foot of CENTRAL (police/regions/foot.gd), from the game's own rig
## (scripts/actors/person_rig.gd): three on the sally port apron (north, L1) as dark silhouettes
## against the gate's glow, one on the coroner's dock (west, L1) at the lit door.
## Feet and yaw come from foot.gd FIGURES ([x, y above L1, d, yaw]).
## LIGHT: as press/actors/entry_people.gd: the rig's painted two-tone light as a warm RIM from the
## opening behind each figure; each figure gets its own copy of the people material.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
## --no-figures skips them.

const Plan = preload("res://police/plan.gd")
const Foot = preload("res://police/regions/foot.gd")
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
	if opts.has("no-figures"):
		return
	var y1 := Plan.custody_y()
	var h := Plan.HALF_CUSTODY
	var cfgs := [MAN, MAN_LIGHT, MAN, MAN]
	var i := 0
	for f in Foot.FIGURES:
		var x: float = f[0]
		var d: float = f[2]
		var feet := Vector3(x, y1 + float(f[1]), -d)
		var src: Vector3
		if d > h * 0.5:
			# the sally port: the gate's glowing mouth behind the figure
			src = Vector3(clampf(x, -Plan.SALLY_W * 0.4, Plan.SALLY_W * 0.4), y1 + 4.0, -(h - 2.0))
		else:
			# the coroner's door
			src = Vector3(-(h - Foot.PORTAL_DEEP - 1.0), y1 + 3.5, -clampf(d, -2.0, 2.0))
		var key := (src - (feet + Vector3(0, 1.3, 0))).normalized()
		var rig: Node3D = PersonRig.new()
		rig.name = "foot_figure_%d" % i
		rig.setup(world, (cfgs[i % cfgs.size()] as Dictionary).duplicate())
		rig.position = feet
		rig.rotation.y = float(f[3])
		add_child(rig)
		_own_material(rig, key)
		i += 1
	print("[foot_people] %d figures at the sally port and the coroner's dock" % i)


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
