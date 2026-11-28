// Alpha-blended painted overlay (soft gradients, light pools on surfaces, haze sheets).
// Vertex data contract (scripts/builder.gd overlay* functions):
//   COLOR.rgb : sRGB color, COLOR.a : opacity
//   CUSTOM0   : (intensity, fog_weight, 0, 0)
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

#include "res://shaders/fog.gdshaderinc"

varying vec3 v_world;
varying vec4 v_p;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_p = CUSTOM0;
}

void fragment() {
	ALBEDO = srgb2lin(COLOR.rgb) * v_p.x;
	ALPHA = COLOR.a;
	FOG = deco_fog(v_world, CAMERA_POSITION_WORLD, v_p.y);
}
