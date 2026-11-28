extends RefCounted
## The reference architecture is authoritative. Reuse its authored faces directly,
## at the original world coordinates, instead of substituting generic facade details.
## Closed new massing and return faces are provided separately by buildings.gd.
const B = preload("res://scripts/builder.gd")

class JunctionWalkway extends "res://regions/walkway.gd":
	func build_railing() -> void:
		var first: int = b.surf.verts.size()
		super.build_railing()
		# Open the bridge mouth without altering the original floor or facade.
		b.surf = preload("res://cornertest_b/junction/regions/paths.gd").clip_rail_tail(b.surf, first, 2, -57.5, true)
		b.target = b.surf


func build(b) -> void:
	for region in ["left_building", "right_upper", "walkway", "shop"]:
		var node := Node3D.new()
		node.name = "Reference_" + region
		b.root.add_child(node)
		var original = B.new(node, region, b.mats, b.registry)
		if region == "walkway":
			JunctionWalkway.new().build(original)
		else:
			load("res://regions/" + region + ".gd").new().build(original)
		original.commit()
