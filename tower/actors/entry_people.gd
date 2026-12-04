extends Node3D
## Three static guests at the casino's EAST GRAND ENTRY (tower/regions/entry_east.gd), for scale,
## from the game's own rig (scripts/actors/person_rig.gd), faceless dark silhouettes: a couple
## walking in toward the doors and a doorman beside them, facing the stub. Built as
## tower/actors/terrace_people.gd: each figure has its own people material with the painted key
## aimed at the glass (a thin warm rim, scaled by the light at the figure) and a long painted
## shadow on the floor, away from the glass, clipped to the entry's floor.
## --no-figures skips them.

const Plan = preload("res://tower/plan.gd")
const Entry = preload("res://tower/regions/entry_east.gd")
const Terrace = preload("res://tower/actors/terrace_people.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")
const Light = preload("res://tower/light.gd")

const SHADOW_COL := Color("#141a1b")
const SHADOW_A := 0.8
const LAMP_H := 6.0
const SHADOW_MAX := 7.0

var world


func setup(p_world, opts: Dictionary) -> void:
	world = p_world
	if opts.has("no-figures"):
		return
	var y := Plan.entry_y()
	var gx := Plan.ENTRY_BACK + Entry.GLASS_O
	# [cfg, feet (x, y, z = -d), yaw (the model faces +Z at 0; -PI/2 faces west, to the doors)]
	var placements := [
		[Terrace.WOMAN, Vector3(gx + 5.2, y, -0.9), -1.45],
		[Terrace.MAN, Vector3(gx + 5.6, y, 0.4), -1.62],
		[Terrace.MAN, Vector3(gx + 1.6, y, 4.3), 1.2],
	]
	var srcs: Array = Entry.new().light_sources()
	var glass := Vector3(gx, y + Plan.ENTRY_GLASS_H * 0.3, 0.0)
	var shadows := Node3D.new()
	shadows.name = "entry_shadows"
	add_child(shadows)
	var sb = world.new_builder(shadows, "entry_shadows")
	var tp = Terrace.new()
	var i := 0
	for p in placements:
		var feet: Vector3 = p[1]
		var chest := feet + Vector3(0.0, 1.3, 0.0)
		var key := (glass - chest).normalized()
		var k := clampf(Light.k_at(srcs, chest, key, 0.0), 0.0, 1.0)
		var cfg: Dictionary = (p[0] as Dictionary).duplicate()
		cfg["detail"] = 1
		cfg["key"] = key
		var rig: Node3D = PersonRig.new()
		rig.name = "entry_figure_%d" % i
		var had: bool = world.mats.has("person")
		var saved = world.mats.get("person")
		world.mats["person"] = tp._rim_material(clampf(Terrace.RIM_MIN + k, 0.0, 1.0))
		rig.setup(world, cfg)
		if had:
			world.mats["person"] = saved
		else:
			world.mats.erase("person")
		rig.position = feet
		rig.rotation.y = float(p[2])
		add_child(rig)
		_shadow(sb, feet, glass, k)
		i += 1
	tp.free()
	sb.commit()
	print("[entry_people] %d figures at the east grand entry (y %.1f)" % [i, y])


## The figure's long shadow on the floor, straight away from the glass, clipped to the entry's floor.
func _shadow(sb, feet: Vector3, glass: Vector3, k: float) -> void:
	if k < 0.03:
		return
	var away := Vector2(feet.x - glass.x, feet.z - glass.z)
	var dist := away.length()
	if dist < 0.1:
		return
	away /= dist
	var side := Vector2(-away.y, away.x)
	var ln := minf(SHADOW_MAX, 1.84 * dist / maxf(LAMP_H - 1.84, 0.5))
	var f2 := Vector2(feet.x, feet.z)
	var poly := PackedVector2Array([f2 + side * 0.2, f2 + away * ln + side * 0.3, f2 + away * ln - side * 0.3, f2 - side * 0.2])
	var hw := Plan.STUB_HW - Plan.STUB_PARAPET_T - 0.05
	var fl := PackedVector2Array([Vector2(Plan.ENTRY_BACK + 0.2, hw), Vector2(Plan.STUB_X1, hw), Vector2(Plan.STUB_X1, -hw), Vector2(Plan.ENTRY_BACK + 0.2, -hw)])
	var y := feet.y + 0.05
	var a0 := SHADOW_A * clampf(k * 1.6, 0.0, 1.0)
	for part: PackedVector2Array in Geometry2D.intersect_polygons(poly, fl):
		var pts := PackedVector3Array()
		var cols: Array = []
		for q in part:
			pts.append(Vector3(q.x, y, q.y))
			var t := clampf((q - f2).dot(away) / ln, 0.0, 1.0)
			cols.append(Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, a0 * (1.0 - t) * (1.0 - 0.5 * t)))
		sb.overlay_poly(pts, cols, 1.0, 0.45)
