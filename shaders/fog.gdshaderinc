// Shared atmospheric fog for every Dark Deco material.
// All fog parameters are global shader uniforms (declared in project.godot,
// authoritative values set at runtime by scripts/look.gd).
// Colors are LINEAR.

global uniform vec3 fog_color_low;
global uniform vec3 fog_color_high;
global uniform float fog_color_y0;
global uniform float fog_color_y1;
global uniform float fog_density;
global uniform float fog_start;
global uniform float fog_hdensity;
global uniform float fog_href;
global uniform float fog_hfalloff;
global uniform float fog_max;

vec3 srgb2lin(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

// Returns vec4(fog_rgb_linear, amount). weight scales the amount (0 = no fog).
vec4 deco_fog(vec3 wp, vec3 cam, float weight) {
	vec3 r = wp - cam;
	float dist = length(r);
	float d = max(dist - fog_start, 0.0);
	// uniform fog
	float od = fog_density * d;
	// exponential height fog: density(y) = fog_hdensity * exp(-(y - fog_href) / fog_hfalloff)
	float k = 1.0 / max(fog_hfalloff, 0.001);
	float a0 = clamp(-(cam.y - fog_href) * k, -60.0, 60.0);
	float a1 = clamp(-(wp.y - fog_href) * k, -60.0, 60.0);
	float da = a1 - a0;
	float integ = abs(da) < 1e-3 ? exp(a0) : (exp(a1) - exp(a0)) / da;
	od += fog_hdensity * d * integ;
	float amt = min((1.0 - exp(-od)) * weight, fog_max);
	float t = clamp((wp.y - fog_color_y0) / max(fog_color_y1 - fog_color_y0, 0.001), 0.0, 1.0);
	return vec4(mix(fog_color_low, fog_color_high, t), amt);
}
