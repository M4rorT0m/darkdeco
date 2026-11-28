// Emissive lit window with procedural mullions.
// Vertex data contract (scripts/builder.gd window_* functions):
//   UV        : (0,0) bottom-left .. (1,1) top-right of the window
//   COLOR.rgb : sRGB glass color, COLOR.a : fog weight
//   CUSTOM0   : (cols, rows, bar_halfwidth_uv, intensity)
//   CUSTOM1   : (bottom_boost, frame_uv, top_dim, mullion_lum)
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back;

#include "res://shaders/fog.gdshaderinc"

varying vec3 v_world;
varying vec4 v_p;
varying vec4 v_q;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_p = CUSTOM0;
	v_q = CUSTOM1;
}

float grid_mask(float x, float n, float hw) {
	// mask of interior grid lines at k/n (k=1..n-1), half-width hw in uv units
	if (n < 1.5) return 0.0;
	float k = round(x * n);
	if (k < 0.5 || k > n - 0.5) return 0.0;
	float d = abs(x - k / n);
	float aa = max(fwidth(x), 1e-5) * 0.75;
	return 1.0 - smoothstep(hw - aa, hw + aa, d);
}

void fragment() {
	vec3 glass = srgb2lin(COLOR.rgb);
	float cols = max(v_p.x, 1.0);
	float rows = max(v_p.y, 1.0);
	float hw = v_p.z;
	float intensity = v_p.w;
	float bottom_boost = v_q.x;
	float frame = v_q.y;
	float top_dim = v_q.z;
	float mull_lum = v_q.w;

	vec3 c = glass * intensity * mix(1.0 + bottom_boost, 1.0 - top_dim, clamp(UV.y, 0.0, 1.0));

	float m = max(grid_mask(UV.x, cols, hw * (rows > 1.5 ? 1.0 : 1.0)), grid_mask(UV.y, rows, hw * 0.8));
	if (frame > 0.0) {
		vec2 e = min(UV, 1.0 - UV);
		float aa = max(fwidth(UV.x), 1e-5);
		m = max(m, 1.0 - smoothstep(frame - aa, frame + aa, min(e.x, e.y)));
	}
	vec3 mull = glass * mull_lum;
	ALBEDO = mix(c, mull, m);
	FOG = deco_fog(v_world, CAMERA_POSITION_WORLD, COLOR.a);
}
