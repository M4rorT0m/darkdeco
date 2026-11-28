extends RefCounted
## OUTSIDE: the view through the window is scene 1 itself: a crop of the city render (the
## skyline, the central tower, the train viaduct; tools/shot.py --scene city --no-actors, crop
## u 200..712 / v 0..420 -> interior/textures/city_view.png), hung as a flat painted backdrop
## far behind the glass, like a matte painting. A faint teal haze over it pushes it back.

const B = preload("res://scripts/builder.gd")
const K = preload("res://interior/regions/kit.gd")

const TEX := "res://interior/textures/city_view.png"
const D := 60.0
## the window (u 1000..1290, v 352..528 below the shade) shows city u 272..640 / v 90..310;
## the texture is city u 200..712 / v 0..420 at the same scale (0.788), for drift margin
const U := [943.3, 1346.8]
const V := [281.1, 612.1]


func build(b) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(TEX))
	if img == null or img.is_empty():
		push_error("[outside] missing " + TEX)
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.disable_fog = true
	# the plane, at the back wall's px scale (so the crop fills the window with margin)
	var s: float = D / K.D_BACK
	# scale about the camera so the plane projects onto the same pixels
	var p0: Vector3 = B.CAM + (B.P(U[0], V[1], K.D_BACK) - B.CAM) * s
	var p1: Vector3 = B.CAM + (B.P(U[1], V[0], K.D_BACK) - B.CAM) * s
	var q := QuadMesh.new()
	q.size = Vector2(p1.x - p0.x, p1.y - p0.y)
	var mi := MeshInstance3D.new()
	mi.name = "city_view"
	mi.mesh = q
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = (p0 + p1) * 0.5
	b.root.add_child(mi)
	# night haze in front of it, slightly heavier low down (the canyon)
	var dh: float = D - 1.0
	var hz := Color("#2c4450")
	var pts := PackedVector3Array([B.P(900, 600, dh), B.P(1400, 600, dh), B.P(1400, 150, dh), B.P(900, 150, dh)])
	b.overlay_poly(pts, [Color(hz, 0.22), Color(hz, 0.22), Color(hz, 0.06), Color(hz, 0.06)], 1.0, 0.0)
