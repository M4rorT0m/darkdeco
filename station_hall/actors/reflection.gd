extends Node3D
## REFLECTION of scene "station_hall": a copy of casino/actors/reflection.gd (read its notes
## below) for the platforms' polished stone. Changes: the kit, and the gloss layers lie over the
## two platforms only (the floor plane y = 0 is the platform top; the track trough below it is in
## floor.gd, which lies wholly under FLOOR_PAINT_Y and so is kept out of the mirror's sight).
##
## (casino notes) REFLECTION: the mirrored floor of the casino. The concept's floor is polished stone: the
## lights mirror in it as long soft vertical amber streaks and the detective has a reflection.
## Painted reflections would break as soon as the rail camera moves, so this one is real, and
## then stylized so it still reads as paint.
##
## How it works
##   * A mirrored camera (the main camera reflected about the floor plane y = 0, same off-axis
##     lens, a little overscan) renders the same world into two half-size SubViewports:
##       color   what the floor mirrors
##       height  how high above the floor each mirrored point is (from the depth buffer)
##     The floor and the backstop slab face up and are back-face culled, so the camera below
##     the floor looks straight through them.
##   * Two 2D SubViewports: one keeps only the amber lights of the color image, the next
##     (quarter size) smears them vertically. The smear grows with a light's height above the
##     floor: a lantern gives a short streak, the chandelier a long column. Those are the streaks.
##   * Two gloss layers lie 8 mm above the floor (above the inlay) and sample those images in
##     screen space:
##       mirror   (blend mix) the crisp reflection. Dark things fade out with their height above
##                the floor (H_DARK), so a figure's reflection is strongest at the feet and
##                everything stays grounded; amber lights keep mirroring from any height.
##       streaks  (blend add) the long soft vertical glow under every amber light.
##   Nothing is lit: both layers only mix final colors, like every other surface here.
##
## The mirrored cameras have their own Environment, so --gap-color never shows in the floor
## and the hole tests compare identical reflections. Layers: 19 = the height pass's screen
## quad (hidden from the main camera), 20 = the gloss layers and all paint that lies ON the
## floor (hidden from the mirror).
##
## Paint on the floor (light pools, painted shadows: overlay / glow triangles lying within
## FLOOR_PAINT_Y of the floor) is double sided, so the mirror camera would see it from below
## and the floor would mirror its own paint. setup() moves those triangles of every region
## into separate meshes on layer 20, and every region mesh that lies on the floor as a whole. The gloss is drawn after them (render priority 3 and 4),
## so a figure's dark reflection cuts into a light pool, as in the concept.
##
## Debug args:
##   --no-reflection            do not build it
##   --reflection-debug=mirror  the floor as a perfect mirror (alignment check)
##   --reflection-debug=height  the height image          --reflection-debug=streaks  the streaks
##   --refl=key:value,...       override PARAMS for a render (tuning), e.g. --refl=streak_gain:2,a_dark:0.6

const K = preload("res://station_hall/regions/kit.gd")
const Plan = preload("res://station_hall/plan.gd")

const STREAK_SCALE := 0.25    ## size of the streak image relative to the frame; the mirror images are twice that
const OVERSCAN := 1.3         ## the mirror sees this much more than the frame (lights just outside it still streak in)
const Y_GLOSS := 0.008        ## above the floor (0) and its inlay (0.004)
const H_RANGE := 40.0         ## m: heights are stored as h / H_RANGE
const LAYER_HEIGHT_QUAD := 19
const LAYER_GLOSS := 20
const FLOOR_PAINT_Y := 0.06   ## overlay / glow triangles entirely below this are paint on the floor
## the gloss covers the backstop's slab (casino/regions/backstop.gd), which lies under everything
const X0 := -108.0
const X1 := 88.0
const Z0 := 12.0
const Z1 := -418.0

## look of the reflection (shader parameters)
const PARAMS := {
	"a_dark": 0.5,          # opacity of the crisp reflection at the contact with the floor
	"h_dark": 2.4,          # m: ... and the height over which it fades
	"a_light": 0.3,         # opacity of mirrored amber lights
	"h_light": 20.0,        # m: lights fade more slowly with height
	"warm0": 0.2,           # r - b (display values) where "amber" starts ...
	"warm1": 0.45,          # ... and is fully a light
	"dim": 0.7,             # the mirror image is this much darker than the thing itself
	"light_h0": 0.1,        # m: lit things this close to the floor (stair nosings, the dais' lit
	"light_h1": 1.4,        # edges) are no lamps; they only count as lights above this height
	"streak_gain": 1.2,     # strength of the vertical streaks
	"soft_px": 5.0,         # px per m of height: the crisp reflection softens away from the contact
	"soft_max": 12.0,       # px
	"streak_len": 45.0,     # px of smear (at a 941 px frame) per meter of a light's height above the floor
	"streak_len_min": 6.0,  # px
	"streak_len_max": 300.0,  # px
	"streak_down": 0.45,    # the smear toward the viewer, relative to the one toward the light's foot
}

const SH_HEIGHT := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float h_range = 40.0;
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}
void fragment() {
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	view.xyz /= view.w;
	float h = (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).y;
	float hit = d > 0.0000001 ? 1.0 : 0.0;
	ALBEDO = vec3(clamp(h / h_range, 0.0, 1.0) * hit, hit, 0.0);
}
"""

const SH_LIGHT := """
shader_type canvas_item;
render_mode blend_disabled;
uniform sampler2D mirror_tex : filter_linear, repeat_disable;
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform float h_range = 40.0;
uniform float h_light = 12.0;
uniform float warm0 = 0.16;
uniform float warm1 = 0.40;
uniform float light_h0 = 0.1;
uniform float light_h1 = 1.4;
float s2l(float c) {
	return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4);
}
void fragment() {
	// the amber lights of the mirror image, alone (per texel, so the smear after it only
	// averages light and thin lit lines do not break up). Alpha carries each light's height,
	// weighted by its brightness, so the smear can ask "how high is the light here" without
	// mixing in the dark things around it.
	vec3 c = texture(mirror_tex, UV).rgb;
	float h = s2l(texture(height_tex, UV).r) * h_range;
	float light = smoothstep(warm0, warm1, c.r - c.b) * smoothstep(light_h0, light_h1, h) * exp(-h / h_light);
	vec3 l = pow(pow(c, vec3(2.2)) * light, vec3(1.0 / 2.2));
	COLOR = vec4(l, pow(clamp(h / h_range, 0.0, 1.0), 1.0 / 3.0) * max(l.r, max(l.g, l.b)));
}
"""

const SH_STREAK := """
shader_type canvas_item;
render_mode blend_disabled;
uniform sampler2D light_tex : filter_linear, repeat_disable;
uniform float h_range = 40.0;
uniform int taps = 64;         // per side, one texel apart (= 2 x 2 texels of the light image)
uniform float len_per_m = 10.0;   // texels of smear per meter of the light's height
uniform float len_min = 1.5;
uniform float len_max = 55.0;
uniform float down = 0.45;        // the smear toward the viewer is this much shorter than toward the light's foot
void fragment() {
	// every lit texel of the column spreads its light up and down over a length that grows
	// with its height above the floor: low lights give short streaks, high ones long columns.
	// The long side runs from the mirror image toward the light's foot (up the frame).
	vec3 acc = vec3(0.0);
	for (int i = -taps; i <= taps; i++) {
		vec2 s = UV + vec2(0.0, float(i) * SCREEN_PIXEL_SIZE.y);
		if (s.y < 0.0 || s.y > 1.0) {
			continue;
		}
		vec4 l = texture(light_tex, s);
		float m = max(l.r, max(l.g, l.b));
		if (m < 0.004) {
			continue;
		}
		float hn = l.a / m;
		float len = clamp(hn * hn * hn * h_range * len_per_m, len_min, len_max);
		// this image is upside down: i < 0 = the source lies lower in the frame than this pixel
		float side = i < 0 ? len : len * down;
		acc += pow(l.rgb, vec3(2.2)) * exp(-abs(float(i)) / side) / (len * (1.0 + down));
	}
	COLOR = vec4(pow(acc, vec3(1.0 / 2.2)), 1.0);
}
"""

const SH_GLOSS_COMMON := """
uniform sampler2D mirror_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D height_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D streak_tex : filter_linear, repeat_disable;
uniform float overscan = 1.3;
uniform float h_range = 40.0;
uniform float a_dark = 0.5;
uniform float h_dark = 2.2;
uniform float a_light = 0.62;
uniform float h_light = 60.0;
uniform float warm0 = 0.07;
uniform float warm1 = 0.26;
uniform float dim = 0.82;
uniform float streak_gain = 0.5;
uniform float soft_px = 5.0;
uniform float soft_max = 9.0;
uniform float light_h0 = 0.1;
uniform float light_h1 = 1.4;
uniform int debug_mode = 0;

// frame uv -> uv in the mirrored images (the mirrored camera's picture is upside down)
vec2 mirror_uv(vec2 uv) {
	vec2 m = (uv - 0.5) / overscan + 0.5;
	return vec2(m.x, 1.0 - m.y);
}
vec3 l2s(vec3 c) {
	return mix(c * 12.92, 1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}
"""

const SH_MIRROR := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
%s
void fragment() {
	vec2 m = mirror_uv(SCREEN_UV);
	float h0 = texture(height_tex, m).r * h_range;
	// soften away from the contact: a small vertical smear that grows with the height
	float r = clamp(h0 * soft_px, 1.5, soft_max) * (VIEWPORT_SIZE.y / 941.0) / (VIEWPORT_SIZE.y * overscan);
	vec3 acc = vec3(0.0);
	float aacc = 0.0;
	float wsum = 0.0;
	for (int i = -2; i <= 2; i++) {
		vec2 s = m + vec2(0.0, float(i) * 0.5 * r);
		vec3 c = texture(mirror_tex, s).rgb;
		float h = texture(height_tex, s).r * h_range;
		vec3 cs = l2s(c);
		float light = smoothstep(warm0, warm1, cs.r - cs.b);
		// h near 0: an underside lying on the floor (the mirror looks up from below), not a
		// reflection; the fade-in also keeps hairline reflections at a contact from flickering
		float a = a_dark * exp(-h / h_dark) * smoothstep(0.03, 0.14, h) + a_light * light * exp(-h / h_light) * smoothstep(light_h0, light_h1, h);
		float w = 1.0 - 0.3 * abs(float(i));
		acc += w * a * c * dim;
		aacc += w * a;
		wsum += w;
	}
	ALBEDO = acc / max(aacc, 0.00001);
	ALPHA = clamp(aacc / wsum, 0.0, 0.95);
	if (debug_mode == 1) {
		ALBEDO = texture(mirror_tex, m).rgb;
		ALPHA = 1.0;
	} else if (debug_mode == 2) {
		ALBEDO = vec3(h0 / 12.0, texture(height_tex, m).g * 0.25, 0.0);
		ALPHA = 1.0;
	} else if (debug_mode == 3) {
		ALBEDO = pow(texture(streak_tex, m).rgb, vec3(2.2));
		ALPHA = 1.0;
	}
}
"""

const SH_STREAKS := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
%s
void fragment() {
	vec2 m = mirror_uv(SCREEN_UV);
	ALBEDO = debug_mode != 0 ? vec3(0.0) : pow(texture(streak_tex, m).rgb, vec3(2.2)) * streak_gain;
}
"""

var _main: Camera3D
var _vp_color: SubViewport
var _vp_height: SubViewport
var _vp_light: SubViewport
var _vp_streak: SubViewport
var _cams: Array = []
var _mats: Array = []
var _streak_mat: ShaderMaterial
var _p: Dictionary = {}       ## PARAMS with the --refl overrides


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-reflection"):
		return
	_hide_floor_paint(world)
	_p = PARAMS.duplicate()
	for item in String(opts.get("refl", "")).split(",", false):
		var kv := item.split(":")
		if kv.size() == 2 and _p.has(kv[0]):
			_p[kv[0]] = float(kv[1])
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = K.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = false
	env.glow_enabled = false

	_vp_color = _new_viewport("MirrorColor", false)
	_vp_color.msaa_3d = Viewport.MSAA_4X
	_vp_height = _new_viewport("MirrorHeight", false)
	var mask_scene: int = 0xFFFFF & ~(1 << (LAYER_GLOSS - 1)) & ~(1 << (LAYER_HEIGHT_QUAD - 1))
	_cams.append(_new_camera(_vp_color, env, mask_scene))
	_cams.append(_new_camera(_vp_height, env, mask_scene | (1 << (LAYER_HEIGHT_QUAD - 1))))

	# height pass: a screen quad in front of the second mirror camera turns depth into height
	var quad := MeshInstance3D.new()
	quad.name = "HeightQuad"
	var qm := QuadMesh.new()
	qm.size = Vector2(2.0, 2.0)
	quad.mesh = qm
	quad.material_override = _material(SH_HEIGHT, 0, {"h_range": H_RANGE})
	quad.layers = 1 << (LAYER_HEIGHT_QUAD - 1)
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.custom_aabb = AABB(Vector3.ONE * -1.0e5, Vector3.ONE * 2.0e5)
	(_cams[1] as Camera3D).add_child(quad)

	# light pass (2D): the amber lights of the mirror image alone
	_vp_light = _new_viewport("MirrorLights", true)
	_vp_light.transparent_bg = true     # its alpha channel carries the lights' heights
	var lm: ShaderMaterial = _canvas_pass(_vp_light, SH_LIGHT)
	lm.set_shader_parameter("mirror_tex", _vp_color.get_texture())
	lm.set_shader_parameter("height_tex", _vp_height.get_texture())
	lm.set_shader_parameter("h_range", H_RANGE)
	for k in ["h_light", "warm0", "warm1", "light_h0", "light_h1"]:
		lm.set_shader_parameter(k, _p[k])
	# streak pass (2D, half that size): smear them vertically
	_vp_streak = _new_viewport("MirrorStreaks", true)
	_streak_mat = _canvas_pass(_vp_streak, SH_STREAK)
	_streak_mat.set_shader_parameter("light_tex", _vp_light.get_texture())
	_streak_mat.set_shader_parameter("h_range", H_RANGE)
	_streak_mat.set_shader_parameter("down", _p["streak_down"])

	# the gloss layers on the floor
	var dbg: int = {"mirror": 1, "height": 2, "streaks": 3}.get(String(opts.get("reflection-debug", "")), 0)
	var i := 0
	for src in [SH_MIRROR, SH_STREAKS]:
		var mat: ShaderMaterial = _material(src % SH_GLOSS_COMMON, 3 + i, _p)
		mat.set_shader_parameter("mirror_tex", _vp_color.get_texture())
		mat.set_shader_parameter("height_tex", _vp_height.get_texture())
		mat.set_shader_parameter("streak_tex", _vp_streak.get_texture())
		mat.set_shader_parameter("overscan", OVERSCAN)
		mat.set_shader_parameter("h_range", H_RANGE)
		mat.set_shader_parameter("debug_mode", dbg)
		for pl in [Plan.PLAT_S, Plan.PLAT_N]:
			var plane := PlaneMesh.new()
			plane.size = Vector2(Plan.HALL_HX * 2.0, float(pl[1]) - float(pl[0]))
			var mi := MeshInstance3D.new()
			mi.name = "Gloss%d" % i
			mi.mesh = plane
			mi.material_override = mat
			mi.position = Vector3(0.0, Y_GLOSS, -(float(pl[0]) + float(pl[1])) * 0.5)
			mi.layers = 1 << (LAYER_GLOSS - 1)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
		i += 1

	# run after the camera rig has placed the main camera this frame
	process_priority = 1000
	_sync()


## Move the paint that lies on the floor out of the mirror's sight (see the header).
func _hide_floor_paint(world) -> void:
	if world == null or not ("mats" in world):
		return
	var paint_mats: Array = [world.mats.get("overlay"), world.mats.get("glow")]
	for region in world.get_children():
		for child in region.get_children():
			var mi := child as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			# a whole mesh that lies on the floor (also one with a material of its own, like a
			# painted shadow in a custom buffer): out of the mirror's sight as it is
			if mi.mesh.get_aabb().end.y < FLOOR_PAINT_Y:
				mi.layers = 1 << (LAYER_GLOSS - 1)
				continue
			if not paint_mats.has(mi.material_override) or mi.mesh.get_surface_count() != 1:
				continue
			var arrays: Array = mi.mesh.surface_get_arrays(0)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if arrays[Mesh.ARRAY_INDEX] != null or verts.size() % 3 != 0:
				continue
			var on_floor := PackedByteArray()
			on_floor.resize(verts.size() / 3)
			var n_floor := 0
			for t in on_floor.size():
				var low: bool = verts[t * 3].y < FLOOR_PAINT_Y and verts[t * 3 + 1].y < FLOOR_PAINT_Y and verts[t * 3 + 2].y < FLOOR_PAINT_Y
				on_floor[t] = 1 if low else 0
				n_floor += 1 if low else 0
			if n_floor == 0:
				continue
			if n_floor == on_floor.size():
				mi.layers = 1 << (LAYER_GLOSS - 1)
				continue
			var fmt: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
			var parts: Array = [_filter_arrays(arrays, on_floor, 0), _filter_arrays(arrays, on_floor, 1)]
			var rest := ArrayMesh.new()
			rest.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts[0], [], {}, fmt)
			var paint := ArrayMesh.new()
			paint.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts[1], [], {}, fmt)
			mi.mesh = rest
			var fm := MeshInstance3D.new()
			fm.name = String(mi.name) + "_on_floor"
			fm.mesh = paint
			fm.material_override = mi.material_override
			fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fm.layers = 1 << (LAYER_GLOSS - 1)
			region.add_child(fm)


## the triangles of a non-indexed surface whose flag equals `keep` (scripts/geo_buffer.gd layout)
func _filter_arrays(arrays: Array, flags: PackedByteArray, keep: int) -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for slot in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1]:
		var src = arrays[slot]
		if src == null:
			continue
		var per: int = src.size() / (flags.size() * 3)      # elements per vertex (4 for the custom floats)
		var dst = src.duplicate()
		dst.clear()
		for t in flags.size():
			if flags[t] == keep:
				dst.append_array(src.slice(t * 3 * per, (t + 1) * 3 * per))
		out[slot] = dst
	return out


func _new_viewport(vp_name: String, is_2d: bool) -> SubViewport:
	var vp := SubViewport.new()
	vp.name = vp_name
	vp.size = Vector2i(16, 16)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.disable_3d = is_2d
	vp.transparent_bg = false
	vp.handle_input_locally = false
	vp.gui_disable_input = true
	add_child(vp)
	return vp


## a full-rect shader pass in a 2D viewport
func _canvas_pass(vp: SubViewport, code: String) -> ShaderMaterial:
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = code
	var mat := ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	vp.add_child(rect)
	return mat


func _new_camera(vp: SubViewport, env: Environment, mask: int) -> Camera3D:
	var cam := Camera3D.new()
	cam.name = "MirrorCamera"
	cam.environment = env
	cam.cull_mask = mask
	vp.add_child(cam)
	cam.current = true
	return cam


func _material(code: String, priority: int, params: Dictionary) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.render_priority = priority
	for k in params:
		mat.set_shader_parameter(k, params[k])
	_mats.append(mat)
	return mat


func _process(_delta: float) -> void:
	_sync()


## Copy the main camera, mirrored about the floor, into the mirror cameras.
func _sync() -> void:
	if _cams.is_empty():
		return
	var main := get_viewport().get_camera_3d()
	if main == null:
		return
	if main != _main:
		_main = main
		main.cull_mask &= ~(1 << (LAYER_HEIGHT_QUAD - 1))   # the height pass's quad is not for the main view
	# the streak image; the mirror images are exactly twice its size, so each streak tap
	# averages 2 x 2 mirror texels and the smear has no gaps
	var full: Vector2 = Vector2(get_viewport().size)
	var small := Vector2i(maxi(int(round(full.x * STREAK_SCALE * OVERSCAN)), 8), maxi(int(round(full.y * STREAK_SCALE * OVERSCAN)), 8))
	if _vp_streak.size != small:
		_vp_streak.size = small
		_vp_color.size = small * 2
		_vp_height.size = small * 2
		_vp_light.size = small * 2
		# streak lengths: px of the 941 px frame -> texels of the streak image
		var tex_per_px: float = small.y / OVERSCAN / 941.0
		_streak_mat.set_shader_parameter("len_per_m", float(_p["streak_len"]) * tex_per_px)
		_streak_mat.set_shader_parameter("len_min", float(_p["streak_len_min"]) * tex_per_px)
		_streak_mat.set_shader_parameter("len_max", float(_p["streak_len_max"]) * tex_per_px)
		_streak_mat.set_shader_parameter("taps", int(ceil(2.3 * float(_p["streak_len_max"]) * tex_per_px)))
	var t: Transform3D = main.global_transform
	# reflect the camera about y = 0; flipping its up axis as well keeps the basis right-handed
	# (the picture then comes out upside down, which the gloss shader undoes)
	var mirror := Vector3(1.0, -1.0, 1.0)
	var mt := Transform3D(Basis(t.basis.x * mirror, -(t.basis.y * mirror), t.basis.z * mirror), t.origin * mirror)
	for c in _cams:
		var cam: Camera3D = c
		cam.projection = main.projection
		cam.keep_aspect = main.keep_aspect
		cam.near = main.near
		cam.far = main.far
		if main.projection == Camera3D.PROJECTION_PERSPECTIVE:
			# widen the field of view by the overscan (in tangent space)
			cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(main.fov) * 0.5) * OVERSCAN))
		else:
			cam.size = main.size * OVERSCAN
			cam.frustum_offset = Vector2(main.frustum_offset.x, -main.frustum_offset.y)
		cam.global_transform = mt
