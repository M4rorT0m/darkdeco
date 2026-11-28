// Flat "painted" surface used by all static architecture and actors.
// Vertex data contract (written by scripts/builder.gd):
//   COLOR.rgb : sRGB base color of the face (what you see with no fog / no lamps)
//   COLOR.a   : fog weight (0 = ignore fog, 1 = full fog)
//   UV2.x     : lamp receptivity (how strongly OmniLight/SpotLight paint this surface)
//   UV2.y     : unused
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled, ambient_light_disabled;

#include "res://shaders/fog.gdshaderinc"

uniform float lamp_wrap = 0.25;

varying vec3 v_world;
varying vec2 v_aux;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_aux = UV2;
}

void fragment() {
	vec3 base = srgb2lin(COLOR.rgb);
	EMISSION = base;
	ALBEDO = vec3(v_aux.x);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	FOG = deco_fog(v_world, CAMERA_POSITION_WORLD, COLOR.a);
}

void light() {
	float w = clamp((dot(NORMAL, LIGHT) + lamp_wrap) / (1.0 + lamp_wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += w * ATTENUATION * LIGHT_COLOR / PI;
}
