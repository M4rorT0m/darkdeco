extends Node3D
## Figures on CENTRAL's doorstep (police/regions/front.gd), from the game's own rig
## (scripts/actors/person_rig.gd), copied from press/actors/entry_people.gd: two officers either
## side of the doors, people coming and going, a pair talking by the east pylon, one alone at the
## parapet looking out. Feet and yaw from FIGURES ([x, o, yaw], o out from the wing's end face;
## yaw 0 faces out, south).
## LIGHT: the rig's painted two-tone light as a warm RIM from the doors behind them (each figure
## its own copy of the people material with its own key direction). --no-figures skips them.

const Plan = preload("res://police/plan.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")

const MAN := {"coat": "#1b2125", "hat": "#121416", "skin": "#4a382c", "hand": "#4a382c", "hair": "#0e0c0b",
	"trousers": "#15191c", "shoes": "#0c0b0a", "hat_on": true, "detail": 1}
const MAN_LIGHT := {"coat": "#2a2a26", "hat": "#1a1a18", "skin": "#4a382c", "hand": "#4a382c", "hair": "#0e0c0b",
	"trousers": "#1c1e1e", "shoes": "#0c0b0a", "hat_on": true, "detail": 1}
const OFFICER := {"coat": "#141b22", "hat": "#0e1216", "skin": "#4a382c", "hand": "#4a382c", "hair": "#0e0c0b",
	"trousers": "#11161b", "shoes": "#0a0a0a", "hat_on": true, "detail": 1}
const RIM_MUL := Vector3(2.3, 1.7, 1.15)
const RIM_ADD := Vector3(0.26, 0.14, 0.04)
const SHADOW_MUL := Vector3(0.8, 0.82, 0.86)
const RIM_EDGE := 0.25

## [x, o, yaw, kind]
## (round 2: they use the doorstep's furniture, police/regions/front.gd _furniture())
const FIGURES := [
	[-7.4, 6.4, 0.0, "officer"],      # the officer in front of the sentry box
	[5.4, 1.3, 0.0, "officer"],       # the second officer beside the doors
	[1.6, 3.4, PI, "man"],            # going in
	[-2.2, 6.2, 0.35, "light"],       # coming out
	[-15.0, 9.1, 0.0, "man"],         # at the call box
	[9.0, 5.5, PI, "light"],          # reading the notices
	[7.4, 10.3, 1.5708, "man"],       # waiting at the news kiosk
	[-10.8, 5.6, 0.25, "man"],        # by the west bench
]


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-figures"):
		return
	var y := Plan.entry_y()
	var z0 := Plan.WING_OUT
	var cfgs := {"officer": OFFICER, "man": MAN, "light": MAN_LIGHT}
	var i := 0
	for f in FIGURES:
		var feet := Vector3(float(f[0]), y, z0 + float(f[1]))
		# the light: the doors behind the figure, a little above its chest
		var src := Vector3(clampf(float(f[0]), -5.0, 5.0), y + 3.5, z0 + 0.3)
		var key := (src - (feet + Vector3(0, 1.3, 0))).normalized()
		var rig: Node3D = PersonRig.new()
		rig.name = "entry_figure_%d" % i
		rig.setup(world, (cfgs[String(f[3])] as Dictionary).duplicate())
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
