extends RefCounted
## Haze: base fog density, the two haze banks between the levels (global shader params read by
## shaders/fog.gdshaderinc) and the sky (openworld/shaders/sky.gdshader on the scene's
## Environment). apply() is cheap: the Sky and its material are created once, afterwards only
## parameters change, so it is safe to call every frame while a tuning key is held.

const Plan = preload("res://openworld/plan.gd")
const LookParams = preload("res://openworld/look_params.gd")
const SKY_SHADER := "res://openworld/shaders/sky.gdshader"

static var _sky: Sky
static var _mat: ShaderMaterial


static func apply(host: Node, opts: Dictionary) -> void:
	var base := float(Plan.tune["base_density"])
	var b0 := Plan.bank(0)
	var b1 := Plan.bank(1)
	RenderingServer.global_shader_parameter_set("fog_density", base)
	RenderingServer.global_shader_parameter_set("fog_bank0", b0)
	RenderingServer.global_shader_parameter_set("fog_bank1", b1)
	if opts.has("gap-color"):   # the hole test needs the flat background colour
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
	if env.sky != _sky:
		env.sky = _sky
	if env.background_mode != Environment.BG_SKY:
		env.background_mode = Environment.BG_SKY
	# the sky must not light the scene
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var c := Color(String(LookParams.FOG["color_low"])).srgb_to_linear()
	_mat.set_shader_parameter("haze_color", Vector3(c.r, c.g, c.b))
	_mat.set_shader_parameter("base_density", base)
	_mat.set_shader_parameter("base_height", float(LookParams.SKY_BASE_HEIGHT))
	_mat.set_shader_parameter("bank0", b0)
	_mat.set_shader_parameter("bank1", b1)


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
