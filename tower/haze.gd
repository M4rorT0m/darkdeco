extends RefCounted
## Sky and fog of scene "tower". Default (user decision 2026-12-01): NO fog on the geometry, only
## the sky (tower/shaders/sky.gdshader with tower/look_params.gd SKY). The city-haze preview
## (game arg --tw-fog=1, key F in tower/fly_cam.gd) switches the fog globals to the open world's
## values (openworld/look_params.gd FOG + openworld/gen/haze.gd: base fog, banks, haze below the
## viewer, depth flats) and puts the open world's sky up; off restores the tower's.
## Note: Builder.fog_params stays the tower's (no fog), so the preview is only a preview: regions
## write their colours for the fog-free default.

const LookParams = preload("res://tower/look_params.gd")
const OpenLook = preload("res://openworld/look_params.gd")
const OpenHaze = preload("res://openworld/gen/haze.gd")
const SKY_SHADER := "res://tower/shaders/sky.gdshader"

static var fog_on := false
static var _sky: Sky
static var _mat: ShaderMaterial


static func init_from_args(opts: Dictionary) -> void:
	if opts.has("tw-fog"):
		fog_on = not (String(opts["tw-fog"]).to_lower() in ["0", "false", "off", "no"])


static func apply(host: Node, opts: Dictionary) -> void:
	if fog_on:
		_fog_globals(true)
		OpenHaze.apply(host, opts)
		return
	_fog_globals(false)
	if opts.has("gap-color"):
		return
	var env := _find_env(host)
	if env == null:
		return
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load(SKY_SHADER)
		_sky = Sky.new()
		_sky.sky_material = _mat
		_sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = _sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var s: Dictionary = LookParams.SKY
	_mat.set_shader_parameter("haze_color", _lin(s["haze"]))
	_mat.set_shader_parameter("below_color", _lin(s["below"]))
	_mat.set_shader_parameter("below_low", _lin(s["below_low"]))
	_mat.set_shader_parameter("base_density", float(s["haze_density"]))
	_mat.set_shader_parameter("base_height", float(LookParams.SKY_BASE_HEIGHT))
	_mat.set_shader_parameter("bank0", Vector4.ZERO)
	_mat.set_shader_parameter("bank1", Vector4.ZERO)
	_mat.set_shader_parameter("streak_high", _lin(s["streak_high"]))
	_mat.set_shader_parameter("streak_mid", _lin(s["streak_mid"]))
	_mat.set_shader_parameter("streak_low", _lin(s["streak_low"]))


## The fog globals: the tower's (none) or the open world's (the preview). The banks and the base
## density come from OpenHaze.apply in the preview.
static func _fog_globals(on: bool) -> void:
	var f: Dictionary = OpenLook.FOG if on else LookParams.FOG
	RenderingServer.global_shader_parameter_set("fog_density", float(f["density"]))
	RenderingServer.global_shader_parameter_set("fog_start", float(f["start"]))
	RenderingServer.global_shader_parameter_set("fog_max", float(f["max"]))
	RenderingServer.global_shader_parameter_set("fog_dquant", float(f.get("dquant", 0.0)))
	RenderingServer.global_shader_parameter_set("fog_below", f.get("below", Vector4.ZERO))
	if not on:
		RenderingServer.global_shader_parameter_set("fog_bank0", Vector4.ZERO)
		RenderingServer.global_shader_parameter_set("fog_bank1", Vector4.ZERO)


static func _lin(hex) -> Vector3:
	var c := Color(String(hex)).srgb_to_linear()
	return Vector3(c.r, c.g, c.b)


static func _find_env(host: Node) -> Environment:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var we: Node = null
	if tree.current_scene != null:
		we = tree.current_scene.get_node_or_null("WorldEnvironment")
	if we == null and host != null and host.is_inside_tree():
		we = host.get_tree().root.find_child("WorldEnvironment", true, false)
	if we is WorldEnvironment:
		return (we as WorldEnvironment).environment
	return null
