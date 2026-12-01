extends Node3D
## The open-world city generator. Created by openworld/regions/city.gd; in group "openworld_city".
## rebuild() builds everything into a FRESH child Node3D, then swaps it in for the old one.
##
## EMITTER CONTRACT: every emitter (gen/emit_*.gd) has `static func emit(ctx: Dictionary) -> void`.
## ctx = {
##   "b":     Builder (scripts/builder.gd) for this build: use it for all opaque geometry
##            (b.quad / Kit.box -> b.surf) and lit windows (b.target = b.win ... then back to b.surf),
##   "root":  Node3D of this build: add child nodes (Label3D, ...) here; freed on the next rebuild,
##   "specs": Array from Massing.generate() (see gen/massing.gd for the spec format),
##   "opts":  Dictionary of game args ("--k=v" -> {"k": "v"}, a bare "--k" -> "1"),
## }
## Only package 0's owner edits this file; other packages report what they need changed.

const Builder = preload("res://scripts/builder.gd")
const Plan = preload("res://openworld/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Massing = preload("res://openworld/gen/massing.gd")
const EmitTowers = preload("res://openworld/gen/emit_towers.gd")
const EmitDecks = preload("res://openworld/gen/emit_decks.gd")
const EmitLabels = preload("res://openworld/gen/emit_labels.gd")
const Haze = preload("res://openworld/gen/haze.gd")

const GROUND_HALF := 15000.0

signal rebuilt

var mats: Dictionary = {}
var registry: Dictionary = {}
var opts: Dictionary = {}
var _build: Node3D
var _last_ms := 0
var _count := 0
var _inside_mat: ShaderMaterial


func setup(p_mats: Dictionary, p_registry: Dictionary, p_opts: Dictionary) -> void:
	mats = p_mats
	registry = p_registry
	opts = p_opts
	add_to_group("openworld_city")
	Plan.init_once()
	rebuild()


func rebuild() -> void:
	var t0 := Time.get_ticks_usec()
	var node := Node3D.new()
	_count += 1
	node.name = "build_%d" % _count
	var b: Builder = Builder.new(node, "city", mats, registry)
	var specs: Array = Massing.generate()
	var ctx := {"b": b, "root": node, "specs": specs, "opts": opts}

	var t1 := Time.get_ticks_usec()
	var gy := Plan.level_y(0)
	var h := GROUND_HALF
	b.quad(Vector3(-h, gy, h), Vector3(h, gy, h), Vector3(h, gy, -h), Vector3(-h, gy, -h), Kit.GROUND, Vector3.UP)
	var t2 := Time.get_ticks_usec()
	EmitTowers.emit(ctx)
	var t3 := Time.get_ticks_usec()
	EmitDecks.emit(ctx)
	var t4 := Time.get_ticks_usec()
	EmitLabels.emit(ctx)
	var t5 := Time.get_ticks_usec()
	var verts: int = b.surf.size()
	b.commit()

	var old := _build
	add_child(node)
	_build = node
	if old != null:
		remove_child(old)
		old.queue_free()
	if opts.has("inside-check"):
		_inside_check(node)
	Haze.apply(self, opts)
	_last_ms = _ms(t0, Time.get_ticks_usec())
	print("[openworld] rebuild %d ms (specs %d, ground %d, towers %d, decks %d, labels %d), %d surf verts, %d window verts" % [
		_last_ms, _ms(t0, t1), _ms(t1, t2), _ms(t2, t3), _ms(t3, t4), _ms(t4, t5), verts, b.win.size()])
	rebuilt.emit()


func last_build_ms() -> int:
	return _last_ms


static func _ms(a: int, b: int) -> int:
	return roundi(float(b - a) / 1000.0)


## Debug (--inside-check): a magenta back-face twin of every opaque mesh, so open shells and
## inside-out faces show as magenta.
func _inside_check(node: Node3D) -> void:
	if _inside_mat == null:
		var sh := Shader.new()
		# a tiny depth push away from the camera (reverse z: smaller = farther), so back faces
		# never win depth ties on silhouette edges they share with front faces
		sh.code = "shader_type spatial;\nrender_mode unshaded, cull_front, fog_disabled, shadows_disabled;\nvoid vertex() { POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0); POSITION.z -= 2e-6 * POSITION.w; }\nvoid fragment() { ALBEDO = vec3(1.0, 0.0, 1.0); }\n"
		_inside_mat = ShaderMaterial.new()
		_inside_mat.shader = sh
	for child in node.get_children():
		var mi := child as MeshInstance3D
		if mi == null or mi.mesh == null or not (String(mi.name) in ["surfaces", "windows"]):
			continue
		var twin := MeshInstance3D.new()
		twin.name = "inside_check"
		twin.mesh = mi.mesh
		twin.material_override = _inside_mat
		twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(twin)
