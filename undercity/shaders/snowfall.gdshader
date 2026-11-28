// Falling snow of the undercity (undercity/actors/snow.gd). Each flake is a camera-facing quad
// whose 4 corners share its parameters; the vertex shader moves it, so the field is endless
// and a pure function of sim_t (shot mode freezes it).
//   CUSTOM0 : (x0, y0, depth d, phase)    CUSTOM1 : (fall m/s, sway m, sway rad/s, size m)
//   UV      : corner in -1..1
// The flake wraps inside the frame at its depth (plus drift margins). Size is clamped in
// concept px (far flakes 1 px and fainter, near ones up to px_max). The scene fog applies.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, world_vertex_coords, shadows_disabled;

#include "res://shaders/fog.gdshaderinc"

uniform float sim_t = 0.0;
uniform float wind = 0.25;
uniform vec3 col = vec3(0.31, 0.35, 0.37);   // soft blue-gray, never white
uniform float px_min = 1.1;
uniform float px_max = 4.0;
uniform float opacity = 0.85;

varying vec3 v_world;
varying float v_alpha;
varying vec2 v_uv;

void vertex() {
	vec4 a = CUSTOM0;
	vec4 b = CUSTOM1;
	float d = a.z;
	// visible extent at depth d (concept frame, F = 1000, VP (530, 440)), with margins
	float y_top = 5.2 + 520.0 * d / 1000.0;
	float y_span = 1080.0 * d / 1000.0;
	float x_l = -620.0 * d / 1000.0;
	float x_span = 1800.0 * d / 1000.0;
	float y = y_top - mod(y_top - a.y + b.x * sim_t, y_span);
	float x = x_l + mod(a.x - x_l + wind * sim_t + b.y * sin(b.z * sim_t + a.w * 6.2832), x_span);
	float size_px = b.w * 1000.0 / d;
	float s_px = clamp(size_px, px_min, px_max);
	float s = s_px * d / 1000.0;
	vec3 c = vec3(x, y, -d);
	VERTEX = c + vec3(UV.x, UV.y, 0.0) * s * 0.5;
	v_world = c;
	v_alpha = opacity * clamp(size_px / px_min, 0.35, 1.0);
	v_uv = UV;
}

void fragment() {
	float r = length(v_uv);
	float m = 1.0 - smoothstep(0.55, 1.0, r);
	ALBEDO = col;
	ALPHA = m * v_alpha;
	FOG = deco_fog(v_world, CAMERA_POSITION_WORLD, 1.0);
}
