extends RefCounted
## Original bridge mesh, frame, deck height, piers and fence: no translation or rescaling.
const Viaduct = preload("res://regions/train_bridge.gd")
const Train = preload("res://scripts/actors/train.gd")
const Builder = preload("res://scripts/builder.gd")

func build(b) -> void:
	var original := Viaduct.new()
	original.build(b)
	# The original models the rail bed and train's rail-top datum, but no running-rail
	# profiles. Complete this hidden pair for the newly visible top view; the original
	# geometry above stays untouched. Gauge is an explicit model assumption (1.435 m).
	var layout: Dictionary = original.layout()
	var frame: Dictionary = Viaduct.frame()
	_original_pier_collision(b, original, layout)
	b.fog = 0.0
	b.light = 0.0
	for across in [Train.W_C - 0.7175, Train.W_C + 0.7175]:
		var a := Viaduct.fpos(frame, layout["s_l"], Viaduct.Y_DECK + Train.RAIL - 0.045, across)
		var z := Viaduct.fpos(frame, layout["s_r"], Viaduct.Y_DECK + Train.RAIL - 0.045, across)
		b.beam(a, z, 0.09, 0.09, {"all": "#253640", "top": "#51616a"})
	b.anchor("junction_rail_gauge", 1.435)


func _original_pier_collision(b, original, layout: Dictionary) -> void:
	# The orbit can enter the original arcade: those painted piers had no collider
	# in the fixed-camera city. Reuse their exact authored geometry, including the
	# central pilasters, without adding floors, fences or a guessed enclosing box.
	var scratch := Node3D.new()
	var probe = Builder.new(scratch)
	var previous = original.b
	original.b = probe
	original.build_piers(layout)
	original.b = previous
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(probe.surf.verts)
	var body := StaticBody3D.new()
	body.name = "OriginalViaductPiers"
	body.collision_layer = 2
	body.collision_mask = 0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	b.root.add_child(body)
	scratch.free()
