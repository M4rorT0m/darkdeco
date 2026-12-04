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
##   "decor": a SECOND Builder for decoration-only geometry (background buildings, anything
##            that is never walkable). It commits into the child node "decor" (group
##            "openworld_decor"), which set_decor_mode() can show, hide or highlight.
## }
## Only package 0's owner edits this file; other packages report what they need changed.

const Builder = preload("res://scripts/builder.gd")
const Plan = preload("res://openworld/plan.gd")
const Kit = preload("res://openworld/gen/kit.gd")
const Massing = preload("res://openworld/gen/massing.gd")
const EmitTowers = preload("res://openworld/gen/emit_towers.gd")
const EmitBackdrop = preload("res://openworld/gen/emit_backdrop.gd")
const EmitDecks = preload("res://openworld/gen/emit_decks.gd")
const EmitLabels = preload("res://openworld/gen/emit_labels.gd")
const Haze = preload("res://openworld/gen/haze.gd")
const Handbuilt = preload("res://openworld/lots/handbuilt.gd")

const GROUND_HALF := 15000.0

signal rebuilt

var mats: Dictionary = {}
var registry: Dictionary = {}
var opts: Dictionary = {}
var _build: Node3D
var _last_ms := 0
var _count := 0
var _inside_mat: ShaderMaterial
var _decor: Node3D
var _hi_mat: ShaderMaterial
var _handbuilt: Node3D


func setup(p_mats: Dictionary, p_registry: Dictionary, p_opts: Dictionary) -> void:
	mats = p_mats
	registry = p_registry
	opts = p_opts
	add_to_group("openworld_city")
	Plan.init_once()
	if not opts.has("no-handbuilt"):
		Handbuilt.claim_lots(opts)   # movable buildings' lots (Plan.extra_handbuilt) before the first build
	rebuild()
	# hand-built lots are built once, outside the rebuilt node (they can be slow to build)
	if not opts.has("no-handbuilt"):
		_handbuilt = Handbuilt.new()
		_handbuilt.name = "handbuilt"
		add_child(_handbuilt)
		_handbuilt.setup(mats, registry, opts)


func rebuild() -> void:
	var t0 := Time.get_ticks_usec()
	var node := Node3D.new()
	_count += 1
	node.name = "build_%d" % _count
	var b: Builder = Builder.new(node, "city", mats, registry)
	var specs: Array = Massing.generate()
	var decor := Node3D.new()
	decor.name = "decor"
	node.add_child(decor)
	decor.add_to_group("openworld_decor")
	var bd: Builder = Builder.new(decor, "decor", mats, registry)
	var ctx := {"b": b, "root": node, "specs": specs, "opts": opts, "decor": bd}

	var t1 := Time.get_ticks_usec()
	var gy := Plan.ground_y()
	var h := GROUND_HALF
	b.quad(Vector3(-h, gy, h), Vector3(h, gy, h), Vector3(h, gy, -h), Vector3(-h, gy, -h), Kit.GROUND, Vector3.UP)
	var t2 := Time.get_ticks_usec()
	EmitTowers.emit(ctx)
	var t2b := Time.get_ticks_usec()
	EmitBackdrop.emit(ctx)
	var t3 := Time.get_ticks_usec()
	EmitDecks.emit(ctx)
	var t4 := Time.get_ticks_usec()
	EmitLabels.emit(ctx)
	var t5 := Time.get_ticks_usec()
	var verts: int = b.surf.size()
	var dverts: int = bd.surf.size()
	b.commit()
	bd.commit()

	var old := _build
	add_child(node)
	_build = node
	if old != null:
		remove_child(old)
		old.queue_free()
	_decor = decor
	_apply_decor()
	if opts.has("inside-check"):
		_inside_check(node)
		_inside_check(decor)
	Haze.apply(self, opts)
	_last_ms = _ms(t0, Time.get_ticks_usec())
	print("[openworld] rebuild %d ms (specs %d, ground %d, towers %d, backdrop %d, decks %d, labels %d), %d surf verts, %d decor verts, %d window verts" % [
		_last_ms, _ms(t0, t1), _ms(t1, t2), _ms(t2, t2b), _ms(t2b, t3), _ms(t3, t4), _ms(t4, t5), verts, dverts, b.win.size() + bd.win.size()])
	if _handbuilt != null and is_instance_valid(_handbuilt):
		_handbuilt.on_city_rebuilt()
	rebuilt.emit()


func last_build_ms() -> int:
	return _last_ms


## Decoration-only buildings: 0 show, 1 hide, 2 highlight (tinted orange). Stored in
## Plan.tune.decor, so it survives rebuilds and scene reloads; --ow-decor=2 sets it at start.
func set_decor_mode(mode: int) -> void:
	Plan.tune["decor"] = posmod(mode, 3)
	_apply_decor()


func decor_mode() -> int:
	return int(Plan.tune["decor"])


func _apply_decor() -> void:
	if _decor == null or not is_instance_valid(_decor):
		return
	var mode := decor_mode()
	_decor.visible = mode != 1
	if mode == 2 and _hi_mat == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;
#include "res://shaders/fog.gdshaderinc"
varying vec3 v_world;
void vertex() { v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	ALBEDO = mix(srgb2lin(COLOR.rgb), srgb2lin(vec3(0.95, 0.42, 0.16)), 0.6);
	FOG = deco_fog(v_world, CAMERA_POSITION_WORLD, COLOR.a * 0.6);
}
"""
		_hi_mat = ShaderMaterial.new()
		_hi_mat.shader = sh
	for child in _decor.get_children():
		var mi := child as MeshInstance3D
		if mi == null or String(mi.name) != "surfaces":
			continue
		mi.material_override = _hi_mat if mode == 2 else mats.get("surface")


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
