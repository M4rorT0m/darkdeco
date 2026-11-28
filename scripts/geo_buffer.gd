extends RefCounted
## Accumulates flat-shaded triangle soup (non-indexed) and turns it into an ArrayMesh.
## Attribute contract (see shaders/*.gdshader headers):
##   COLOR   : sRGB color + alpha (meaning depends on material)
##   UV      : material specific
##   UV2     : material specific (deco_surface: x = lamp receptivity)
##   CUSTOM0 : RGBA float, material specific
##   CUSTOM1 : RGBA float, material specific

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var uvs := PackedVector2Array()
var uv2s := PackedVector2Array()
var c0 := PackedFloat32Array()
var c1 := PackedFloat32Array()


func size() -> int:
	return verts.size()


func is_empty() -> bool:
	return verts.is_empty()


func add_vertex(p: Vector3, n: Vector3, col: Color, uv: Vector2 = Vector2.ZERO, uv2: Vector2 = Vector2.ZERO, cu0: Color = Color(0, 0, 0, 0), cu1: Color = Color(0, 0, 0, 0)) -> void:
	verts.append(p)
	normals.append(n)
	colors.append(col)
	uvs.append(uv)
	uv2s.append(uv2)
	c0.append(cu0.r)
	c0.append(cu0.g)
	c0.append(cu0.b)
	c0.append(cu0.a)
	c1.append(cu1.r)
	c1.append(cu1.g)
	c1.append(cu1.b)
	c1.append(cu1.a)


func to_mesh() -> ArrayMesh:
	if verts.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_CUSTOM0] = c0
	arrays[Mesh.ARRAY_CUSTOM1] = c1
	var fmt: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, fmt)
	return m
