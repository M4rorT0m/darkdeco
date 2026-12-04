extends RefCounted
## Haze: base fog density, the two haze banks (Plan.bank: the deep bank far below the lowest
## layer that hides the ground, and the thin veil above the top layer; global shader params read by
## shaders/fog.gdshaderinc), the sky (openworld/shaders/sky.gdshader on the scene's Environment)
## and the cloud decks (openworld/gen/clouds.gd, one full-screen pass). apply() is cheap: the Sky,
## its material and the cloud node are created once, afterwards only parameters change, so it is
## safe to call every frame while a tuning key is held.

const Plan = preload("res://openworld/plan.gd")
const LookParams = preload("res://openworld/look_params.gd")
const Clouds = preload("res://openworld/gen/clouds.gd")
const SKY_SHADER := "res://openworld/shaders/sky.gdshader"
const OUTSKIRTS := "res://openworld/gen/outskirts.gd"

static var _sky: Sky
static var _mat: ShaderMaterial
static var _clouds: Node
static var _outskirts: Node
## outskirts factor of the current camera (Plan.outskirts), set every frame by gen/outskirts.gd
static var _out_t := 0.0


static func apply(host: Node, opts: Dictionary) -> void:
	var base := _set_fog(_out_t)
	var b0 := Plan.bank(0)
	var b1 := Plan.bank(1)
	RenderingServer.global_shader_parameter_set("fog_bank0", b0)
	RenderingServer.global_shader_parameter_set("fog_bank1", b1)
	_ensure_outskirts(host)
	var gap_test := opts.has("gap-color")   # the hole test needs the flat background colour
	_apply_clouds(host, b0, b1, base, not gap_test and bool(Plan.tune["clouds"]))
	if gap_test:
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
	var c := _lin(LookParams.FOG["color_low"])
	_mat.set_shader_parameter("haze_color", c)
	_mat.set_shader_parameter("base_density", float(LookParams.SKY_HAZE_DENSITY))
	_mat.set_shader_parameter("base_height", float(LookParams.SKY_BASE_HEIGHT))
	_mat.set_shader_parameter("bank0", b0)
	_mat.set_shader_parameter("bank1", b1)
	_mat.set_shader_parameter("streak_high", _lin(LookParams.STREAKS[0]))
	_mat.set_shader_parameter("streak_mid", _lin(LookParams.STREAKS[1]))
	_mat.set_shader_parameter("streak_low", _lin(LookParams.STREAKS[2]))
	if _clouds != null and is_instance_valid(_clouds):
		_clouds.sky_mat = _mat


## OUTSKIRTS: the fog terms that thin out away from the city, blended by t (Plan.outskirts of the
## camera): t = 0 sets exactly the city values (Plan.tune base_density, below_*, LookParams FOG
## max), t = 1 the outskirts values (x tune.out_density, x tune.out_below, tune.out_max).
## Returns the base density.
static func _set_fog(t: float) -> float:
	var base := float(Plan.tune["base_density"])
	var below := float(Plan.tune["below_density"])
	var cap := float(LookParams.FOG["max"])
	if t > 0.0:
		base *= lerpf(1.0, float(Plan.tune["out_density"]), t)
		below *= lerpf(1.0, float(Plan.tune["out_below"]), t)
		cap = lerpf(cap, float(Plan.tune["out_max"]), t)
	RenderingServer.global_shader_parameter_set("fog_density", base)
	RenderingServer.global_shader_parameter_set("fog_below", Vector4(below,
		float(Plan.tune["below_off"]), float(Plan.tune["below_ramp"]), 0.0))
	RenderingServer.global_shader_parameter_set("fog_max", cap)
	return base


## Called every frame by gen/outskirts.gd with the camera's outskirts factor; only writes the
## globals (and the clouds' base density) when t changed.
static func set_outskirts(t: float) -> void:
	if t == _out_t:
		return
	_out_t = t
	var base := _set_fog(t)
	if _clouds != null and is_instance_valid(_clouds) and _clouds.visible:
		_clouds.configure({"base_density": base})


static func _ensure_outskirts(host: Node) -> void:
	if _outskirts != null and is_instance_valid(_outskirts):
		return
	_outskirts = null
	if host == null:
		return
	_outskirts = load(OUTSKIRTS).new()
	_outskirts.name = "outskirts_fog"
	host.add_child(_outskirts)


## Create the cloud node once (under the host, which survives rebuilds), then only set parameters.
static func _apply_clouds(host: Node, b0: Vector4, b1: Vector4, base: float, on: bool) -> void:
	if _clouds == null or not is_instance_valid(_clouds):
		_clouds = null
		if host == null:
			return
		_clouds = Clouds.new()
		_clouds.perf = bool(Plan.tune["perf"])
		host.add_child(_clouds)
	_clouds.visible = on
	var cl: Dictionary = LookParams.CLOUDS
	var ld: Vector3 = cl["light"]
	_clouds.configure({
		# the cloud decks sit on the bank centres but keep their own (thin) body: the fog bank
		# round the deep deck is much thicker, so the towers fade long before they reach it
		"deck0": Vector4(b0.x, minf(b0.y, float(cl["half"])), 0.0, 1.0),
		"deck1": Vector4(b1.x, minf(b1.y, float(cl["half"])), 0.0, 1.0),
		"cover": float(Plan.tune["cloud_cover"]),
		"lobe_height": float(Plan.tune["cloud_height"]),
		"lobe_scale": float(Plan.tune["cloud_scale"]),
		"sigma": float(Plan.tune["cloud_density"]),
		"base_density": base,
		"fog_start": float(LookParams.FOG["start"]),
		"haze_color": _lin(LookParams.FOG["color_low"]),
		"col_top": _lin(cl["top"]),
		"col_fold": _lin(cl["fold"]),
		"col_under": _lin(cl["under"]),
		"light_dir": ld.normalized(),
	})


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
