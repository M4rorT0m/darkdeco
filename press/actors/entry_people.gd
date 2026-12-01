extends Node3D
## Four static figures on THE COURIER's doorstep (press/regions/front.gd), from the game's own rig
## (scripts/actors/person_rig.gd): a man leaving through the left door, two men talking under the
## marquee, one at the newsstand. Feet, yaw and their painted floor shadows come from
## front.gd FIGURES ([s, o, yaw], s = x, o out from the south face of tier A).
## LIGHT: the rig's painted two-tone light (detail 1) as a warm RIM from the doors and the canopy
## behind them (as tower/actors/dock_people.gd): a high terminator, the lit tone warmed; each
## figure gets its own copy of the people material with its own key direction.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
## --no-figures skips them.

const Plan = preload("res://press/plan.gd")
const Front = preload("res://press/regions/front.gd")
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
	var y := Plan.entry_y()
	var h := Plan.HALF_BODY_A
	var cfgs := [MAN, MAN_LIGHT, MAN, MAN]
	var i := 0
	for f in Front.FIGURES:
		var feet := Vector3(float(f[0]), y, h + float(f[1]))
		# the light: the door opening behind the figure, a little above its chest
		var src := Vector3(clampf(float(f[0]), -6.0, 6.0), y + 3.2, h - 0.5)
		var key := (src - (feet + Vector3(0, 1.3, 0))).normalized()
		var rig: Node3D = PersonRig.new()
		rig.name = "entry_figure_%d" % i
		rig.setup(world, (cfgs[i % cfgs.size()] as Dictionary).duplicate())
		rig.position = feet
		rig.rotation.y = float(f[2])
		add_child(rig)
		_own_material(rig, key)
		i += 1
	print("[entry_people] %d figures on the doorstep (y %.1f)" % [i, y])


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
