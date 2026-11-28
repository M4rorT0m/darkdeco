// Falling snow of the rooftops scene: deterministic camera-facing flakes (rooftops/actors/snow.gd).
// Every flake is a quad whose 4 corners share its parameters; the vertex shader moves it:
//   CUSTOM0 : (x0, y0, depth d, phase)        start position (world x, y), depth, sway phase 0..1
//   CUSTOM1 : (fall m/s, sway amp m, sway rad/s, size m)
//   UV      : corner in -1..1
// Positions wrap inside the frame volume of the fixed calibrated camera at each flake's depth
// (plus margins for the camera drift), so the field is endless and exactly reproducible from
// sim_t (shot mode freezes it). Size is clamped in pixels (px_min..px_max): far flakes stay 1 px
// and fade with their sub-pixel coverage, near ones grow to ~8 px. Colors are linear; the scene
// fog is applied like on every other surface; flakes inside a lamp's radius turn amber.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, world_vertex_coords, shadows_disabled;

#include "res://shaders/fog.gdshaderinc"

uniform float sim_t = 0.0;
uniform float wind = -0.3;
uniform vec3 cam0 = vec3(0.0, 5.2, 0.0);
uniform vec3 col_near = vec3(0.40, 0.48, 0.50);
uniform vec3 col_far = vec3(0.26, 0.34, 0.37);
uniform vec3 col_lamp = vec3(0.48, 0.25, 0.12);
uniform float near_d = 4.0;
uniform float far_d = 60.0;
uniform float px_min = 1.0;
uniform float px_max = 8.0;
uniform float opacity = 0.9;
uniform float px_scale = 1.0;      // viewport height / 941 (set by snow.gd): concept px -> screen px
uniform vec4 lamps[8];
uniform int n_lamps = 0;

varying vec3 v_world;
varying vec3 v_col;
varying float v_alpha;
varying vec2 v_uv;

void vertex() {
	vec4 a = CUSTOM0;
	vec4 b = CUSTOM1;
	float d = a.z;
	float t = sim_t;
	// frame volume at depth d (concept u -40..1712, v -40..980) + drift margins
	float y_hi = cam0.y + 0.48 * d + 1.2;
	float y_lo = cam0.y - 0.54 * d - 1.2;
	float x_lo = -0.57 * d - 3.0;
	float x_hi = 1.19 * d + 3.0;
	float y = y_hi - mod(y_hi - a.y + b.x * t, y_hi - y_lo);
	float sway = b.y * sin(b.z * t + a.w * 6.2831853);
	float x = x_lo + mod(a.x - x_lo + wind * t + sway, x_hi - x_lo);
	vec3 c = vec3(x, y, -d);
	float dist = length(c - CAMERA_POSITION_WORLD);
	float f_px = 1000.0 * px_scale;
	float size_px = b.w * f_px / max(dist, 0.1);
	float spx = clamp(size_px, px_min, px_max);
	float hs = 0.5 * spx * dist / f_px;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	VERTEX = c + (right * UV.x + up * UV.y) * hs;
	v_world = c;
	v_uv = UV;
	// sub-pixel flakes fade with their coverage; a little dimmer with depth
	v_alpha = clamp(size_px / spx, 0.22, 1.0);
	vec3 col = mix(col_near, col_far, smoothstep(near_d, far_d, d));
	float lw = 0.0;
	for (int i = 0; i < n_lamps; i++) {
		float r = lamps[i].w;
		lw = max(lw, 1.0 - smoothstep(0.0, r, length(c - lamps[i].xyz)));
	}
	v_col = mix(col, col_lamp, lw * lw * 0.9);
}

void fragment() {
	float r = length(v_uv);
	float shape = 1.0 - smoothstep(0.25, 1.0, r);
	ALBEDO = v_col;
	ALPHA = shape * v_alpha * opacity;
	FOG = deco_fog(v_world, CAMERA_POSITION_WORLD, 1.0);
}
