extends "res://openworld/lots/kreuzung/world_shim.gd"
## One hand-built BUILDING in the open world, taken from its own single-building scene (scene
## "tower" = the casino tower, scene "press" = THE COURIER, ...). The list of buildings, their lots
## and front directions: openworld/lots/handbuilt.gd BUILDINGS (their lots are Plan.HANDBUILT_LOTS).
##
## ONE source of truth: the open world builds the SAME region and actor files as the building's
## scene (its scene config's REGIONS / ACTORS, without "env": the open world supplies sky, haze and
## ground), under this node, which only moves (and turns) them. Every building scene models its
## building round x 0, d 0 with the front on the SOUTH face and its heights already on the open
## world's layer stack (its plan reads openworld/plan.gd), so placing it is a translation to the
## lot's centre plus a turn about y for the front direction ("south" = no turn).
##
## TONE (open-world install only; the building scenes are untouched): the building scenes have no
## fog, so their colours are final screen values, a good step lighter than the open world's
## near-black walls (gen/kit.gd MASS), which rely on the city's fog to lift them. Here the building
## takes the city's fog like every other building, so its dark surface colours are pulled down
## before commit: linear rgb x TONE for dark colours, fading to x 1 for bright ones and for warm
## ones (painted light, lit windows and glows, and the warm falloff of painted pools on dark stone
## (tower/light.gd) are not touched).
##
## LIVE UPDATE: while the open world runs (not in shot mode), the building's script files (every
## .gd in its scene folder except tools/ and the scene-only NO_RELOAD files) are checked about once
## a second (content hash). When they changed and then stayed the same for about a second, the
## scripts are re-read from disk and recompiled IN PLACE (Script.source_code + reload(true)), in
## dependency order (scene config, plan, helpers, regions, actors), so a changed plan constant also
## reaches the regions that inline it; then the building is rebuilt and swapped in. GDScript's
## preloads go through its own script cache, which ResourceLoader's cache modes (even the *_DEEP
## ones) do not refresh, hence the explicit recompile. Every file is first compiled as a throwaway
## copy: if one does not compile (an agent saved mid-edit), nothing is touched, the old building
## stays, one line is printed, and the next change tries again. Key U forces a rebuild of every
## installed building (scripts re-read). The HUD shows the last rebuild (Engine meta NOTE_META;
## not a static var: a static var here kept resources alive at exit, Godot reported leaks).
##
## Game args (all optional), <name> = the building's name in BUILDINGS:
##   --<name>=0           build nothing (its lot stays empty)
##   --<name>-tone=<k>    tone factor for dark surface colours (default: the entry's "tone" in
##                        handbuilt.gd BUILDINGS, else TONE; 1 = the scene's colours)
##   --buildings-watch=0|1  live update off / on (default: on unless in shot mode)
##   --buildings-shots=DIR  (test) save a frame at start and after every live rebuild into DIR
##   --no-figures         no figures (the buildings' own actors honour it)

const Plan = preload("res://openworld/plan.gd")
const Sim = preload("res://scripts/sim.gd")

const SKIP := ["env"]                ## a building scene's own sky / haze / backdrop
## scene-only scripts that the open world never builds: not watched, not recompiled
const NO_RELOAD := ["fly_cam.gd", "haze.gd", "look_params.gd", "env.gd"]
const FRONTS := {"south": 0.0, "east": PI * 0.5, "north": PI, "west": -PI * 0.5}
const POLL_S := 1.0                  ## file check interval
const SETTLE_MS := 1000              ## a change must stay unchanged this long before a rebuild
const TONE := 0.7
## luma (linear) below TONE_LO gets the full factor, above TONE_HI none
const TONE_LO := 0.06
const TONE_HI := 0.2
## warm colours (linear r - b above WARM_HI) are painted light: they keep their value
const WARM_LO := 0.006
const WARM_HI := 0.03

## Engine meta with the last live rebuild / failure of any building, for openworld/hud.gd.
const NOTE_META := "ow_buildings_note"

var bname := ""
var scene_path := ""
var lot := Vector2i(-1, -1)
var at = null                        ## Vector3 world position instead of a lot (test buildings)
var front := "south"
var opts: Dictionary = {}
var tone := TONE
var timings: Dictionary = {}
var content: Node3D
var _built_key := ""
var _watch := false
var _hash := {}                      ## path -> md5 of the source the running scripts were compiled from
var _seen := {}                      ## path -> md5 at the last poll
var _dirty_ms := -1                  ## when the last change was seen (-1 = nothing pending)
var _poll := 0.0
var _shots_dir := ""
var _shot_n := 0
var _shot_wait := -1


## cfg = {"name", "scene", "lot": "F3" | "at": Vector3, "front": "south"|"east"|"north"|"west", "tone" (optional)}
func setup(p_mats: Dictionary, p_opts: Dictionary, cfg: Dictionary) -> void:
	mats = p_mats
	opts = p_opts
	bname = String(cfg["name"])
	name = bname
	scene_path = String(cfg["scene"])
	front = String(cfg.get("front", "south"))
	if cfg.has("at"):
		at = cfg["at"]
	else:
		set_lot(String(cfg["lot"]))
	tone = float(opts.get(bname + "-tone", cfg.get("tone", TONE)))
	_place()
	for f in _files():
		_hash[f] = FileAccess.get_md5(f)
	_seen = _hash.duplicate()
	_rebuild("start")
	_watch = not Sim.shot_mode
	if opts.has("buildings-watch"):
		_watch = String(opts["buildings-watch"]) != "0"
	_shots_dir = String(opts.get("buildings-shots", ""))
	if _shots_dir != "":
		DirAccess.make_dir_recursive_absolute(_shots_dir)
		_shot_wait = 6
	set_process(_watch or _shots_dir != "")
	if _watch:
		print("[buildings] %s: watching %d files in %s" % [bname, _hash.size(), scene_path.get_base_dir()])


## Stand in lot ln ("E2"); the caller places the node (_place) or rebuilds the city, which does.
func set_lot(ln: String) -> void:
	lot = Vector2i(Plan.LETTERS.find(ln[0]), int(ln.substr(1)) - 1)


## The lot centre (or the test position): world (x, 0, -d). Heights are absolute.
func origin() -> Vector3:
	if at != null:
		return at
	var c := Plan.lot_rect(lot.x, lot.y).get_center()
	return Vector3(c.x, 0.0, -c.y)


func _place() -> void:
	position = origin()
	rotation = Vector3(0.0, float(FRONTS.get(front, 0.0)), 0.0)


## Heights are baked from the layer stack at build time: rebuild when it changed.
func on_city_rebuilt() -> void:
	_place()
	if _key() != _built_key:
		_rebuild("layer stack changed")


func _key() -> String:
	return "%.3f|%.3f" % [float(Plan.tune["layer_gap"]), float(Plan.tune["depth"])]


# ---------------------------------------------------------------------------------------------
# Build

## Builds the building into a fresh node and swaps it in for the old one.
func _rebuild(why: String) -> bool:
	var cfg = load(scene_path)
	if cfg == null or not (cfg is GDScript) or not cfg.can_instantiate():
		push_error("[buildings] %s: scene config %s failed to load" % [bname, scene_path])
		return false
	_built_key = _key()
	var t0 := Time.get_ticks_msec()
	timings = {}
	var node := Node3D.new()
	node.name = "build"
	for r in cfg.REGIONS:
		if SKIP.has(r):
			continue
		var path: String = cfg.REGION_DIR + "%s.gd" % r
		if not FileAccess.file_exists(path):
			continue
		var scr = load(path)
		if scr == null or not (scr is GDScript) or not scr.can_instantiate():
			push_error("[buildings] %s: region '%s' failed to load - skipped" % [bname, r])
			continue
		var rn := Node3D.new()
		rn.name = r
		node.add_child(rn)
		var b: Builder = new_builder(rn, r)
		var t := Time.get_ticks_msec()
		scr.new().build(b)
		if not is_equal_approx(tone, 1.0):
			b.surf.colors = _tone(b.surf.colors)
		b.commit()
		timings[r] = Time.get_ticks_msec() - t
		if opts.has("buildings-extent"):
			_print_extent(r, rn)
	var old := content
	content = node
	add_child(node)
	for a in cfg.ACTORS:
		var scr = load(cfg.ACTOR_DIR + "%s.gd" % a)
		if scr == null or not scr.can_instantiate():
			push_error("[buildings] %s: actor '%s' failed to load - skipped" % [bname, a])
			continue
		var n = scr.new()
		n.name = String(a)
		node.add_child(n)
		n.setup(self, opts)
	if old != null and is_instance_valid(old):
		remove_child(old)
		old.queue_free()
	var ms := Time.get_ticks_msec() - t0
	print("[buildings] %s built in %d ms (%s) at %s, front %s, tone %.2f: %s" % [
		bname, ms, why, position, front, tone, timings])
	if why != "start":
		Engine.set_meta(NOTE_META, "%s rebuilt %s (%s, %d ms)" % [bname, Time.get_time_string_from_system(), why, ms])
		if _shots_dir != "":
			_shot_wait = 6
	return true


## Pull the dark surface colours down (in linear light); bright colours (painted light) keep theirs.
## The alpha channel (fog weight) is left alone.
func _tone(cols: PackedColorArray) -> PackedColorArray:
	for i in cols.size():
		var c: Color = cols[i]
		var l := c.srgb_to_linear()
		var luma := 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
		# painted light is warm (amber only as light): a warm cast keeps its value too, so the
		# falloff of a painted pool (dark brown at its rim) is not cut short by the toning
		var warm := smoothstep(WARM_LO, WARM_HI, l.r - l.b)
		var k := lerpf(tone, 1.0, maxf(smoothstep(TONE_LO, TONE_HI, luma), warm))
		var o := Color(l.r * k, l.g * k, l.b * k).linear_to_srgb()
		cols[i] = Color(o.r, o.g, o.b, c.a)
	return cols


# ---------------------------------------------------------------------------------------------
# Live update

func _process(delta: float) -> void:
	if _shot_wait > 0:
		_shot_wait -= 1
		if _shot_wait == 0:
			_save_shot()
	if not _watch:
		return
	_poll += delta
	var now := Time.get_ticks_msec()
	if _poll >= POLL_S:
		_poll = 0.0
		var changed := false
		for f in _files():
			var h := FileAccess.get_md5(f)
			if String(_seen.get(f, "")) != h:
				_seen[f] = h
				changed = true
		if changed:
			_dirty_ms = now
	if _dirty_ms >= 0 and now - _dirty_ms >= SETTLE_MS:
		_dirty_ms = -1
		reload_and_rebuild(false)


func _unhandled_input(event: InputEvent) -> void:
	if Sim.shot_mode:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_U:
		reload_and_rebuild(true)


## Re-read the building's scripts from disk and rebuild. force: recompile every file even if unchanged.
## Returns false (old building kept) when a file does not compile.
func reload_and_rebuild(force: bool) -> bool:
	var files := _files()
	var cur := {}
	var any := force
	for f in files:
		cur[f] = FileAccess.get_md5(f)
		if String(_hash.get(f, "")) != String(cur[f]):
			any = true
	if not any:
		return false
	# 1) every file must compile as a throwaway copy (against the scripts already reloaded before it)
	# 2) then the real (cached) script is recompiled in place; dependents after it see the new one
	var upstream := force
	for f in files:
		var changed := String(_hash.get(f, "")) != String(cur[f])
		if not (changed or upstream):
			continue
		upstream = true
		var src := FileAccess.get_file_as_string(f)
		var test := GDScript.new()
		test.source_code = src
		if test.reload() != OK:
			_fail(f, "does not compile yet")
			return false
		var scr = load(f)
		if not (scr is GDScript):
			_fail(f, "is not a script")
			return false
		scr.source_code = src
		if scr.reload(true) != OK:
			_fail(f, "failed to reload")
			return false
		_hash[f] = cur[f]
	return _rebuild("files changed" if not force else "key U")


func _fail(f: String, what: String) -> void:
	print("[buildings] %s: %s %s - keeping the old building, retrying on the next change" % [bname, f.get_file(), what])
	Engine.set_meta(NOTE_META, "%s: %s %s, old building kept (%s)" % [bname, f.get_file(), what, Time.get_time_string_from_system()])


## The building's scripts in dependency order: scene config, plan, other helpers in its folder,
## then regions/, actors/, any other sub-folder (tools/ and NO_RELOAD files left out).
func _files() -> PackedStringArray:
	var root := scene_path.get_base_dir()
	var all := PackedStringArray()
	_collect(root, all)
	var order := func(p: String) -> int:
		var rel := p.substr(root.length() + 1)
		if rel == "scene.gd" or p == scene_path:
			return 0
		if rel == "plan.gd":
			return 1
		if not rel.contains("/"):
			return 2
		if rel.begins_with("regions/"):
			return 3
		if rel.begins_with("actors/"):
			return 4
		return 5
	var arr := Array(all)
	arr.sort_custom(func(a, b2):
		var oa: int = order.call(a)
		var ob: int = order.call(b2)
		return oa < ob if oa != ob else a < b2)
	return PackedStringArray(arr)


func _collect(dir: String, out: PackedStringArray) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd") and not NO_RELOAD.has(f):
			out.append(dir + "/" + f)
	for sub in d.get_directories():
		if sub == "tools" or sub.begins_with(".") or sub == "__pycache__":
			continue
		_collect(dir + "/" + sub, out)


func _save_shot() -> void:
	var img := get_viewport().get_texture().get_image()
	var p := _shots_dir.path_join("%s_%02d.png" % [bname, _shot_n])
	img.save_png(p)
	print("[buildings] %s: frame saved %s" % [bname, p])
	_shot_n += 1


## Debug (--buildings-extent): how far a region reaches past its lot, per height band, in world
## plan coordinates (x, d) after the move.
func _print_extent(r: String, node: Node3D) -> void:
	var lot_r := Plan.lot_rect(lot.x, lot.y) if at == null else Rect2(origin().x - 60.0, -origin().z - 60.0, 120.0, 120.0)
	var bands := {}   # band label -> [min x, max x, min d, max d]
	var xf := transform
	for c in node.get_children():
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				var w: Vector3 = xf * v
				var k := "below L1" if w.y < -1.0 else Plan.layer_label(Plan.layer_at(w.y))
				var e: Array = bands.get(k, [INF, -INF, INF, -INF])
				bands[k] = [minf(e[0], w.x), maxf(e[1], w.x), minf(e[2], -w.z), maxf(e[3], -w.z)]
	for k in bands:
		var e: Array = bands[k]
		print("[buildings] extent %s %-6s %-8s past the lot: W %5.1f E %5.1f S %5.1f N %5.1f" % [bname, r, k,
			lot_r.position.x - float(e[0]), float(e[1]) - lot_r.end.x, lot_r.position.y - float(e[2]), float(e[3]) - lot_r.end.y])
