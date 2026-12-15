extends SceneTree
## Native workshop review in one run. Omit filters for every model and angle.
## godot --path . --position -2500,-2500 --script res://speeder/variants/views.gd -- --variants=tourer,streamliner --views=quarter,side
## Add --inside-check --gap-color=#00ff00 for magenta back faces against green.
const Sim = preload("res://scripts/sim.gd")
const Session = preload("res://speeder/variants/session.gd")
const Main = preload("res://scenes/main.tscn")
# Yaw in degrees and vertical lens shift as a slope. Zero selects the higher
# three-quarter composition shared by the front and rear.
const VIEWS := {
	"quarter": Vector2(-42, 0), "side": Vector2(0, 0.044),
	"rear": Vector2(138, 0), "under": Vector2(164, -0.55), "front": Vector2(-90, 0.06),
	"high": Vector2(-28, 1.15), "opposite": Vector2(180, 0.065),
}


func _initialize() -> void:
	run.call_deferred()


func _selection(key: String, choices: Array) -> Array:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(key):
			var items := Array(arg.trim_prefix(key).split(",", false))
			for item in items:
				if not choices.has(item):
					printerr("Unknown choice ", item, " for ", key, " expected ", choices)
					return []
			return items
	return choices


func _points(assembly: Node3D) -> PackedVector3Array:
	var points := PackedVector3Array()
	for mesh: MeshInstance3D in assembly.find_children("*", "MeshInstance3D", true, false):
		if not mesh.is_visible_in_tree() or mesh.name == &"inside_check" or not mesh.mesh:
			continue
		for i in mesh.mesh.get_surface_count():
			var local: PackedVector3Array = mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			points.append_array(mesh.global_transform * local)
	return points


func _quarter(camera: Camera3D, points: PackedVector3Array, axes: Basis) -> void:
	# Pull back towards the nose (or tail) until both intakes are in view.
	# Centre the projection by shifting the lens, leaving that viewpoint fixed.
	var bounds := AABB(points[0], Vector3.ZERO)
	for p in points:
		bounds = bounds.expand(p)
	var distance := bounds.size.x * 0.63 + bounds.size.z * 0.80
	var eye := bounds.get_center() + axes * Vector3(-0.25 * distance, 1.55, distance)
	camera.global_transform = Transform3D(axes, eye)
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for p: Vector3 in camera.global_transform.affine_inverse() * points:
		var ray := Vector2(p.x, p.y) / -p.z
		lo = lo.min(ray)
		hi = hi.max(ray)
	camera.frustum_offset = (lo + hi) * 0.5 * camera.near


func _frame(camera: Camera3D, points: PackedVector3Array, view: Vector2) -> void:
	var axes := Basis(Vector3.UP, deg_to_rad(view.x))
	if view.y == 0.0:
		_quarter(camera, points, axes)
		return
	# Fit the actual projected vertices between the four frustum planes with a
	# 10% margin per side, keeping the workshop focal length for every body.
	var size := root.get_visible_rect().size
	var half_span := size / size.y * (0.40 * camera.size / camera.near)
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for p: Vector3 in Transform3D(axes.transposed(), Vector3.ZERO) * points:
		var xy := Vector2(p.x, p.y - view.y * p.z)
		lo = lo.min(xy - half_span * p.z)
		hi = hi.max(xy + half_span * p.z)
	var fit := (hi - lo) * 0.5 / half_span
	var distance := maxf(fit.x, fit.y)
	var centre := (lo + hi) * 0.5
	var eye := Vector3(centre.x, centre.y + view.y * distance, distance)
	camera.global_transform = Transform3D(axes, axes * eye)
	camera.frustum_offset = Vector2(0, -view.y * camera.near)


func run() -> void:
	var ids := _selection("--variants=", Session.IDS)
	var views := _selection("--views=", VIEWS.keys())
	var inside := OS.get_cmdline_user_args().has("--inside-check")
	var folder := "res://screenshots/coachwork/" + ("inside" if inside else "views")
	if ids.is_empty() or views.is_empty() or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) != OK:
		quit(1)
		return
	Sim.scene = "coachwork"
	Sim.shot_mode = true
	Sim.frozen = true
	Session.initialized = true
	Session.flight = false
	for id in ids:
		Session.selected = Session.IDS.find(id)
		var main = Main.instantiate()
		root.add_child(main)
		current_scene = main
		await process_frame
		var vehicle = get_first_node_in_group("speeder_vehicle")
		main.rig.controller.set_process(false)
		main.rig.selector.hide()
		vehicle.set_process(false)
		var floor_node := main.world.get_node_or_null("floor") as Node3D
		var points := _points(vehicle.assembly)
		for angle in views:
			if floor_node:
				floor_node.visible = angle != "under"
			vehicle.get_node("GroundShadow").visible = floor_node != null and floor_node.visible
			_frame(main.look.camera, points, VIEWS[angle])
			for i in 2:
				await RenderingServer.frame_post_draw
			var path := "%s/%s_%s.png" % [folder, id, angle]
			if root.get_texture().get_image().save_png(path) != OK:
				printerr("Could not save ", path)
				quit(1)
				return
			print("SHOT_SAVED ", path)
		main.queue_free()
		await process_frame
	quit(0)
