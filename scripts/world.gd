extends Node3D
## Builds the static world of the active scene from its region scripts (scene config:
## REGION_DIR / REGIONS / OPTIONAL_REGIONS; without a config: the city in res://regions/).
## Each region script is a plain GDScript with `func build(b) -> void` where `b` is a
## DecoBuilder (scripts/builder.gd). Regions are built in REGIONS order into their own
## child Node3D (named after the region).

const Builder = preload("res://scripts/builder.gd")

const REGIONS := [
	"sky",
	"far_city",
	"train_bridge",
	"chasm",
	"left_bridge",
	"left_building",
	"right_upper",
	"junction",
	"walkway",
	"shop",
	"right_edge",
	"nav",
]
## Built only when explicitly requested with --only=...
const OPTIONAL_REGIONS := ["calib"]

var mats: Dictionary = {}
var registry: Dictionary = {"paths": {}, "anchors": {}}
var built: Array = []


func make_materials() -> void:
	for key in ["surface", "window", "glow", "overlay"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/deco_%s.gdshader" % key)
		mats[key] = m
	# draw transparent layers after opaque geometry
	(mats["overlay"] as ShaderMaterial).render_priority = 1
	(mats["glow"] as ShaderMaterial).render_priority = 2


func new_builder(node: Node3D, region_name: String) -> Builder:
	return Builder.new(node, region_name, mats, registry)


func build(opts: Dictionary, cfg: GDScript = null) -> void:
	make_materials()
	var region_dir := "res://regions/"
	var regions: Array = REGIONS
	var optional: Array = OPTIONAL_REGIONS
	if cfg != null:
		region_dir = cfg.REGION_DIR
		regions = cfg.REGIONS
		optional = cfg.OPTIONAL_REGIONS
	var only: PackedStringArray = PackedStringArray()
	var hide: PackedStringArray = PackedStringArray()
	if opts.has("only") and String(opts["only"]) != "":
		only = String(opts["only"]).split(",")
	if opts.has("hide") and String(opts["hide"]) != "":
		hide = String(opts["hide"]).split(",")
	var order: Array = regions.duplicate()
	for r in optional:
		if only.has(r):
			order.append(r)
	for r in order:
		if only.size() > 0 and not only.has(r):
			continue
		if hide.has(r):
			continue
		var path := region_dir + "%s.gd" % r
		if not FileAccess.file_exists(path):
			continue
		var scr = load(path)
		if scr == null or not (scr is GDScript) or not scr.can_instantiate():
			push_error("[world] region '%s' failed to load (parse error?) - skipped" % r)
			continue
		var inst = scr.new()
		if not inst.has_method("build"):
			push_error("[world] region '%s' has no build(b) method" % r)
			continue
		var node := Node3D.new()
		node.name = r
		add_child(node)
		var b: Builder = new_builder(node, r)
		var t0 := Time.get_ticks_msec()
		inst.build(b)
		b.commit()
		built.append(r)
		print("[world] built region %-14s %6d surf verts, %5d window verts  (%d ms)" % [r, b.surf.size(), b.win.size(), Time.get_ticks_msec() - t0])
