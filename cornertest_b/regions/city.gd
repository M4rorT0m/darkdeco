extends RefCounted
## Invoke the original region builders with their original materials and anchors.
## No copy of their artwork; no runtime replacement or scene switch.
const City = preload("res://scripts/scenes/city.gd")
const Builder = preload("res://scripts/builder.gd")

func build(b) -> void:
	for region in City.REGIONS:
		var node := Node3D.new()
		node.name = region
		b.root.add_child(node)
		var original := Builder.new(node, region, b.mats, b.registry)
		load(City.REGION_DIR + region + ".gd").new().build(original)
		original.commit()
		if region == "nav":
			# Open the original dead end only in this newly built scene instance.
			for body in node.get_children():
				if body is StaticBody3D and body.position.distance_to(Vector3(15.85, 1.8, -90.2)) < 0.02:
					body.free()
