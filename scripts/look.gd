extends Node
## The global "look": camera lens, environment, fog (global shader params) and the final
## painted-print filter. Everything that affects ALL regions at once lives here.

const Builder = preload("res://scripts/builder.gd")

const LP = preload("res://scripts/look_params.gd")

## the active scene's look (a script with FOG / POST / BACKGROUND, like look_params.gd)
var fog: Dictionary = LP.FOG
var post: Dictionary = LP.POST
var background: String = LP.BACKGROUND
var concept_path: String = "res://reference/concept.jpg"   ## F1/F2 compare image ("" = none)

var camera: Camera3D
var env: Environment
var post_mat: ShaderMaterial
var post_rect: ColorRect
var compare_mode: int = 0   # 0 off, 1 split, 2 crossfade
var _concept_loaded := false


func setup(parent: Node, params: GDScript = null, concept: String = "res://reference/concept.jpg") -> void:
	if params != null:
		fog = params.FOG
		post = params.POST
		background = params.BACKGROUND
	concept_path = concept
	Builder.fog_params = fog
	_apply_fog()
	camera = make_camera()
	parent.add_child(camera)
	camera.make_current()

	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(background)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	env.fog_enabled = false
	env.glow_enabled = true
	env.glow_normalized = false
	env.glow_intensity = 0.35
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.15
	env.glow_hdr_scale = 2.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	for i in 7:
		env.set_glow_level(i, 0.0)
	env.set_glow_level(0, 0.35)
	env.set_glow_level(1, 0.5)
	env.set_glow_level(2, 0.35)
	env.set_glow_level(3, 0.15)
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	parent.add_child(we)

	var layer := CanvasLayer.new()
	layer.name = "PostFX"
	layer.layer = 100
	parent.add_child(layer)
	post_rect = ColorRect.new()
	post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://shaders/postfx.gdshader")
	for k in post:
		post_mat.set_shader_parameter(k, post[k])
	post_rect.material = post_mat
	layer.add_child(post_rect)


static func make_camera() -> Camera3D:
	var cam := Camera3D.new()
	cam.name = "Camera"
	cam.projection = Camera3D.PROJECTION_FRUSTUM
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.near = 0.1
	cam.far = 20000.0
	var s: float = cam.near / Builder.F   # near-plane meters per concept pixel
	cam.size = Builder.H * s
	cam.frustum_offset = Vector2((Builder.W * 0.5 - Builder.U0) * s, (Builder.V0 - Builder.H * 0.5) * s)
	cam.position = Builder.CAM
	return cam


static func _lin(hex: String) -> Vector3:
	var c := Color(hex).srgb_to_linear()
	return Vector3(c.r, c.g, c.b)


func _apply_fog() -> void:
	RenderingServer.global_shader_parameter_set("fog_color_low", _lin(fog["color_low"]))
	RenderingServer.global_shader_parameter_set("fog_color_high", _lin(fog["color_high"]))
	RenderingServer.global_shader_parameter_set("fog_color_y0", fog["color_y0"])
	RenderingServer.global_shader_parameter_set("fog_color_y1", fog["color_y1"])
	RenderingServer.global_shader_parameter_set("fog_density", fog["density"])
	RenderingServer.global_shader_parameter_set("fog_start", fog["start"])
	RenderingServer.global_shader_parameter_set("fog_hdensity", fog["hdensity"])
	RenderingServer.global_shader_parameter_set("fog_href", fog["href"])
	RenderingServer.global_shader_parameter_set("fog_hfalloff", fog["hfalloff"])
	RenderingServer.global_shader_parameter_set("fog_max", fog["max"])
	RenderingServer.global_shader_parameter_set("fog_bank0", fog.get("bank0", Vector4.ZERO))
	RenderingServer.global_shader_parameter_set("fog_bank1", fog.get("bank1", Vector4.ZERO))
	RenderingServer.global_shader_parameter_set("fog_below", fog.get("below", Vector4.ZERO))
	RenderingServer.global_shader_parameter_set("fog_dquant", fog.get("dquant", 0.0))


## In-game comparison with the concept art: 0 off, 1 split screen (mouse x), 2 crossfade.
func set_compare_mode(mode: int) -> void:
	compare_mode = mode
	if mode != 0 and not _concept_loaded and concept_path != "":
		var p := ProjectSettings.globalize_path(concept_path)
		if FileAccess.file_exists(concept_path) or FileAccess.file_exists(p):
			var img := Image.load_from_file(p)
			if img != null and not img.is_empty():
				post_mat.set_shader_parameter("concept_tex", ImageTexture.create_from_image(img))
				_concept_loaded = true
	if not _concept_loaded:
		compare_mode = 0
	post_mat.set_shader_parameter("split_x", 0.5 if compare_mode == 1 else -1.0)
	post_mat.set_shader_parameter("concept_mix", 0.5 if compare_mode == 2 else 0.0)


func update_compare(mouse_frac: Vector2) -> void:
	if compare_mode == 1:
		post_mat.set_shader_parameter("split_x", clampf(mouse_frac.x, 0.0, 1.0))
	elif compare_mode == 2:
		post_mat.set_shader_parameter("concept_mix", clampf(mouse_frac.x, 0.0, 1.0))
