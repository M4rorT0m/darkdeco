extends Node3D
## SNOW of the undercity: falling flakes (undercity/shaders/snowfall.gdshader).
## Deterministic (fixed seeds, driven by Sim.t), so shots at any --time are reproducible.
## Sparse on purpose: a few flakes drifting down through the mist, not a blizzard.

const Sim = preload("res://scripts/sim.gd")

const N_FLAKES := 700

var _flake_mat: ShaderMaterial


func setup(_world, _opts: Dictionary) -> void:
	_flake_mat = ShaderMaterial.new()
	_flake_mat.shader = load("res://undercity/shaders/snowfall.gdshader")
	_flake_mat.render_priority = 3
	_add(_flakes(), _flake_mat, "Flakes")
	_process(0.0)


func _process(_delta: float) -> void:
	_flake_mat.set_shader_parameter("sim_t", Sim.t)


func _add(mesh: ArrayMesh, mat: Material, nm: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## quads whose 4 corners share a center and CUSTOM0/1 (4 floats per quad each)
func _quads(centers: PackedVector3Array, c0: PackedFloat32Array, c1: PackedFloat32Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var cu0 := PackedFloat32Array()
	var cu1 := PackedFloat32Array()
	var idx := PackedInt32Array()
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for i in centers.size():
		var base := v.size()
		for k in 4:
			v.append(centers[i])
			uv.append(corners[k])
			for j in 4:
				cu0.append(c0[i * 4 + j])
				cu1.append(c1[i * 4 + j] if c1.size() > 0 else 0.0)
		idx.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_CUSTOM0] = cu0
	arr[Mesh.ARRAY_CUSTOM1] = cu1
	arr[Mesh.ARRAY_INDEX] = idx
	var fmt: int = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	fmt |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	m.custom_aabb = AABB(Vector3(-5000, -5000, -5000), Vector3(10000, 10000, 10000))
	return m


func _flakes() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311
	var centers := PackedVector3Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	for i in N_FLAKES:
		# depth: most flakes in the street's air (d 16-60), fewer far away
		var d: float = 16.0 + pow(rng.randf(), 1.8) * 160.0
		var x: float = rng.randf_range(-0.62, 1.18) * d
		var y: float = 5.2 + rng.randf_range(-0.56, 0.52) * d
		centers.append(Vector3(x, y, -d))
		c0.append_array([x, y, d, rng.randf()])
		c1.append_array([rng.randf_range(0.45, 0.9), rng.randf_range(0.1, 0.45), rng.randf_range(0.4, 1.1), rng.randf_range(0.035, 0.07)])
	return _quads(centers, c0, c1)

