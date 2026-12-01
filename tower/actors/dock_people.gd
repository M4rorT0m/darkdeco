extends Node3D
## The dock worker (tower/regions/dock.gd, reference tower/reference/concept_service_dock.png):
## one static figure from the game's own rig (scripts/actors/person_rig.gd), standing beside the
## lift door and looking out to where the car docks. The rig has no work clothes (no cap, no
## overalls): this is the nearest existing look, the plain coat with the hat OFF (bare head),
## in dark work colours. Painted shadow: dock.gd _shadow() at the same feet (plan DOCK_MAN_*).
## LIGHT: the rig's painted two-tone light (detail 1, shaders/deco_person.gdshader) with its key
## toward the dock's wall lamp, as a RIM: a high terminator (key_edge) so only the surfaces turned
## to the lamp catch it, the lit tone warmed (lit_add), the rest a dark silhouette in the pool.
## The people material is shared per world, so the worker gets his own copy of it (the terrace
## figures keep theirs).
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
## --no-figures skips it.

const Plan = preload("res://tower/plan.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const Dock = preload("res://tower/regions/dock.gd")

const WORKER := {"coat": "#1f282c", "trousers": "#1a2024", "shoes": "#0c0b0a", "skin": "#5a4232",
	"hand": "#5a4232", "hair": "#120e0c", "hat_on": false, "detail": 1}
## rim of the wall lamp: lit tone = colour x RIM_MUL + RIM_ADD (sRGB), shadow tone = colour x SHADOW_MUL
const RIM_MUL := Vector3(1.9, 1.45, 1.05)
const RIM_ADD := Vector3(0.20, 0.10, 0.02)
const SHADOW_MUL := Vector3(0.78, 0.8, 0.82)
const RIM_EDGE := 0.35


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-figures"):
		return
	var x := Plan.HALF_SHAFT_A - Dock.SLOT + Plan.DOCK_MAN_O
	var feet := Vector3(x, Plan.dock_y(), -Plan.DOCK_MAN_D)
	# the wall lamp (dock.gd build(): o 1.55, t DOCK_DOOR_D, door top + 1.05), seen from his chest
	var lamp := Vector3(Plan.HALF_SHAFT_A - Dock.SLOT + 1.55, Plan.dock_y() + Plan.DOCK_DOOR_H + 1.05, -Plan.DOCK_DOOR_D)
	var key := (lamp - (feet + Vector3(0, 1.3, 0))).normalized()
	var cfg := WORKER.duplicate()     # no "key" here: it would turn the SHARED material's key
	var rig: Node3D = PersonRig.new()
	rig.name = "dock_worker"
	rig.setup(world, cfg)
	rig.position = feet
	rig.rotation.y = PI * 0.5 + 0.45     # faces out (east), turned a little north
	add_child(rig)
	_own_material(rig, key)
	print("[dock_people] the dock worker at y %.1f" % Plan.dock_y())


## Give the worker's meshes their own copy of the shared people material, with the rim settings.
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
		for ch in n.get_children():
			stack.append(ch)
