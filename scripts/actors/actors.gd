extends Node3D
## Spawns the dynamic actors. Each actor module is an independent script in this folder
## exposing `func setup(world, opts) -> void` (world = scripts/world.gd instance, which
## gives access to world.mats, world.registry and world.new_builder(node, name)).
##   train.gd   — the streamliner on the viaduct (owned by the train author)
##   people.gd  — walkers, the seated customer and the player-controlled walker

const MODULES := ["train", "people"]


func setup(world, opts: Dictionary, cfg: GDScript = null) -> void:
	var dir := "res://scripts/actors/"
	var modules: Array = MODULES
	if cfg != null:
		dir = cfg.ACTOR_DIR
		modules = cfg.ACTORS
	for m in modules:
		var p := dir + "%s.gd" % m
		if not FileAccess.file_exists(p):
			continue
		var scr = load(p)
		if scr == null or not scr.can_instantiate():
			push_error("[actors] %s.gd failed to load (parse error?) - skipped" % m)
			continue
		var n = scr.new()
		n.name = m.capitalize()
		add_child(n)
		if n.has_method("setup"):
			n.setup(world, opts)
		print("[actors] spawned ", m)
