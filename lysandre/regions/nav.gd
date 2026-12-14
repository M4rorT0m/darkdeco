extends RefCounted
## Foot traffic on the three terraces. Use the same triangles that flight sees,
## including the clipped corners, door reveals, planters and the parapet returns.
## The valet rail already has a continuous box blocker between each pair of posts.
## Run last, after the surfaces are committed. The other roofs use flight physics.
const P = preload("res://lysandre/plan.gd")


func build(b) -> void:
	var landings := [P.layer_y(1), P.entry_y(), P.garden_y()]
	var faces := PackedVector3Array()
	for region in ["foot", "house", "entrance", "garden", "wings"]:
		var mesh := b.root.get_parent().get_node_or_null(region+"/surfaces") as MeshInstance3D
		if mesh == null:
			continue
		var verts := mesh.mesh.get_faces()
		for i in range(0, verts.size(), 3):
			var a := verts[i]
			var c := verts[i + 1]
			var d := verts[i + 2]
			var lo := minf(a.y, minf(c.y, d.y))
			var hi := maxf(a.y, maxf(c.y, d.y))
			for y in landings:
				if hi >= y and lo <= y + 3.0:
					faces.append(a)
					faces.append(c)
					faces.append(d)
					break
	if faces.is_empty():
		return
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collision)
	b.root.add_child(body)
