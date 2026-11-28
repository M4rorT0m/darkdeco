extends Node3D
## FOOTPRINTS: the player leaves small dark prints in the snow (left / right, one per step),
## which slowly fill in again. Painted overlays (shaders/deco_overlay.gdshader): flat ovals on
## the street, darker snow color, fogged like everything else. Nothing in shot mode unless
## a --player-test drives the walker.

const OVERLAY := preload("res://shaders/deco_overlay.gdshader")

const STEP := 0.46           ## m between prints (half the gait stride)
const SIDE := 0.11           ## m left / right of the walking line
const MAX := 120
const LIFE := 40.0           ## seconds until a print has filled in
const COL := Color("#0d1418")
const ALPHA := 0.95

var _mi: MeshInstance3D
var _mat: ShaderMaterial
var _prints: Array = []      ## [pos, yaw, born]
var _last := Vector3.INF
var _left := false
var _t := 0.0
var _dirty := false


func setup(_world, _opts: Dictionary) -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = OVERLAY
	_mat.render_priority = 1
	_mi = MeshInstance3D.new()
	_mi.name = "Prints"
	_mi.material_override = _mat
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mi)


func _process(delta: float) -> void:
	_t += delta
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null:
		return
	var p: Vector3 = pl.global_position
	if _last == Vector3.INF:
		_last = p
	var mv := Vector3(p.x - _last.x, 0.0, p.z - _last.z)
	if mv.length() >= STEP and absf(p.y) < 0.2:
		var dirv: Vector3 = mv.normalized()
		var side := Vector3(-dirv.z, 0.0, dirv.x) * (SIDE if _left else -SIDE)
		_left = not _left
		_prints.append([Vector3(p.x, 0.05, p.z) + side, atan2(dirv.x, dirv.z), _t])
		if _prints.size() > MAX:
			_prints.pop_front()
		_last = p
		_dirty = true
	if _dirty or (Engine.get_process_frames() % 30) == 0:
		_rebuild()


func _rebuild() -> void:
	_dirty = false
	while not _prints.is_empty() and _t - float(_prints[0][2]) > LIFE:
		_prints.pop_front()
	if _prints.is_empty():
		_mi.mesh = null
		return
	var v := PackedVector3Array()
	var cols := PackedColorArray()
	var cu := PackedFloat32Array()
	var idx := PackedInt32Array()
	var n := 8
	for pr in _prints:
		var c: Vector3 = pr[0]
		var yaw: float = pr[1]
		var a: float = ALPHA * (1.0 - clampf((_t - float(pr[2])) / LIFE, 0.0, 1.0))
		var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
		var rt := Vector3(fwd.z, 0.0, -fwd.x)
		var base := v.size()
		v.append(c)
		cols.append(Color(COL, a))
		cu.append_array([1.0, 1.0, 0.0, 0.0])
		for k in n:
			var ang: float = TAU * k / n
			v.append(c + fwd * cos(ang) * 0.17 + rt * sin(ang) * 0.10)
			cols.append(Color(COL, a * 0.85))
			cu.append_array([1.0, 1.0, 0.0, 0.0])
		for k in n:
			idx.append_array([base, base + 1 + k, base + 1 + (k + 1) % n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_CUSTOM0] = cu
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_mi.mesh = m
