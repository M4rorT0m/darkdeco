// Undercity copy of shaders/deco_glow.gdshader with a "dim" uniform (the flickering bulb).
// Vertex data contract (scripts/builder.gd glow* functions):
//   COLOR.rgb : sRGB glow color, COLOR.a : per-vertex strength (0..1)
//   UV        : 0..1 (used by radial mode)
//   CUSTOM0   : (intensity, radial_mode(0/1), falloff_exponent, fog_attenuation)
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

#include "res://shaders/fog.gdshaderinc"

uniform float dim = 1.0;
varying vec3 v_world;
varying vec4 v_p;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_p = CUSTOM0;
}

void fragment() {
	vec3 c = srgb2lin(COLOR.rgb) * v_p.x;
	float shape = 1.0;
	if (v_p.y > 0.5) {
		float r = length(UV * 2.0 - 1.0);
		shape = pow(max(1.0 - r, 0.0), max(v_p.z, 0.01));
	}
	vec4 fg = deco_fog(v_world, CAMERA_POSITION_WORLD, 1.0);
	ALBEDO = c * shape * COLOR.a * (1.0 - fg.a * v_p.w) * dim;
}
