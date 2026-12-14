extends Node3D
## A late arrival under the canopy, a pair exchanging a few words, a porter
## beside the doors. Another couple stands outside the sky salon. The
## casino's evening clothes on the game's own rig.

const Plan = preload("res://seraphine/plan.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const Terrace = preload("res://tower/actors/terrace_people.gd")

## Wardrobe, x and distance out from the glass, yaw and stride phase (negative = standing).
const AT_DOOR := [
	[Terrace.MAN, 2.45, 1.15, -0.46, -1.0],
	[Terrace.WOMAN, -2.42, 3.78, 1.35, -1.0],
	[Terrace.MAN, -1.3, 3.9, -1.65, -1.0],
	[Terrace.MAN, 3.55, 7.65, -2.65, 0.1],
]
const AT_SALON := [
	[Terrace.WOMAN, -2.35, 2.25, 1.38, -1.0],
	[Terrace.MAN, -1.05, 2.48, -1.74, -1.0],
]


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-figures"):
		return
	var shadows = world.new_builder(self, "guest_shadows")
	_party(world, shadows, AT_DOOR, Vector3(0, Plan.entry_y(), Plan.FRONT))
	_party(world, shadows, AT_SALON, Vector3(0, Plan.salon_y(), Plan.LOGGIA))
	shadows.commit()


func _party(world, shadows, guests: Array, origin: Vector3) -> void:
	var shared := PersonRig.person_material(world)
	for guest: Array in guests:
		var feet := origin + Vector3(guest[1], 0, guest[2])
		var key := (origin + Vector3.UP * 1.3 - feet).normalized()
		var material: ShaderMaterial = shared.duplicate()
		material.set_shader_parameter("key_edge", Terrace.RIM_EDGE)
		material.set_shader_parameter("shadow_mul", Vector3.ONE * Terrace.SHADOW_SIDE)
		material.set_shader_parameter("lit_mul", Vector3.ONE)
		material.set_shader_parameter("lit_add", Vector3(0.52, 0.29, 0.1) / (1.0 + guest[2] * 0.12))
		# Actor setup may precede the building's transformation into its city lot.
		_orient.call_deferred(material, key)
		var cfg: Dictionary = guest[0].duplicate()
		cfg["detail"] = 2
		var rig := PersonRig.new()
		rig.name = "resident_%d" % get_child_count()
		world.mats["person"] = material
		rig.setup(world, cfg)
		world.mats["person"] = shared
		rig.position = feet
		rig.rotation.y = guest[3]
		add_child(rig)
		if guest[4] >= 0.0:
			rig.pose_walk(guest[4], 0.85, 0.32)
		_shadow(shadows, feet, origin)


func _orient(material: ShaderMaterial, key: Vector3) -> void:
	if is_inside_tree():
		material.set_shader_parameter("key_dir", (global_transform.basis * key).normalized())


func _shadow(builder, feet: Vector3, origin: Vector3) -> void:
	var away := feet - origin
	var side := away.cross(Vector3.UP).normalized() * 0.2
	var a := feet + Vector3.UP * 0.035
	var tip := a + away.limit_length(4.2)
	var dense := Color("#12191ddd")
	var clear := Color("#12191d00")
	builder.view_origin = feet + Vector3.UP * 100
	builder.overlay_poly(PackedVector3Array([a - side, a + side, tip + side * 1.6, tip - side * 1.6]),
		[dense, dense, clear, clear], 1.0, 0.55)
