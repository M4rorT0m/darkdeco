// Final "painted print" filter applied over the whole frame.
// Works in display (sRGB) space on the composited screen texture.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

// softening (gaussian, in pixels of the current viewport)
uniform float blur_px = 0.0;
// grading
uniform vec3 lift = vec3(0.0);
uniform vec3 gamma_rgb = vec3(1.0);
uniform vec3 gain = vec3(1.0);
uniform float saturation = 1.0;
uniform float contrast = 1.0;
uniform float pivot = 0.25;
// texture
uniform float grain = 0.0;          // amplitude in 0..1 display units
uniform float grain_scale = 1.0;    // pixels per grain cell
uniform float mottle = 0.0;         // low-frequency paint mottling amplitude
uniform float mottle_scale = 90.0;  // pixels
uniform float vignette = 0.0;
uniform float vignette_power = 2.2;
uniform float time_seed = 0.0;
// debug compare (F1/F2 in game)
uniform sampler2D concept_tex : filter_linear;
uniform float concept_mix = 0.0;    // 0..1 crossfade to the concept art
uniform float split_x = -1.0;       // >= 0: left of split shows concept
uniform vec4 concept_rect = vec4(0.0, 0.0, 1.0, 1.0);  // visible part of the concept (zoom): xy origin, zw size

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

vec3 sample_soft(vec2 uv, vec2 px) {
	if (blur_px <= 0.01) {
		return texture(screen_tex, uv).rgb;
	}
	// 9-tap gaussian with sigma = blur_px
	float s = blur_px;
	vec3 acc = vec3(0.0);
	float wsum = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y)) * s;
			float w = exp(-0.5 * dot(o, o) / (s * s));
			acc += texture(screen_tex, uv + o * px).rgb * w;
			wsum += w;
		}
	}
	return acc / wsum;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c = sample_soft(uv, px);

	// lift / gamma / gain
	c = clamp(c * gain + lift * (1.0 - c), 0.0, 1.0);
	c = pow(max(c, vec3(0.0)), 1.0 / max(gamma_rgb, vec3(0.01)));
	// contrast around pivot
	c = (c - pivot) * contrast + pivot;
	// saturation
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(l), c, saturation);

	// paint mottling + grain (display space)
	vec2 fc = FRAGCOORD.xy;
	if (mottle > 0.0) {
		float m = vnoise(fc / mottle_scale + time_seed * 0.0) * 0.65 + vnoise(fc / (mottle_scale * 0.37) + 17.0) * 0.35;
		c += (m - 0.5) * mottle;
	}
	if (grain > 0.0) {
		float g = hash12(floor(fc / max(grain_scale, 1.0)) + fract(time_seed) * 113.0);
		c += (g - 0.5) * grain;
	}
	// vignette
	if (vignette > 0.0) {
		vec2 q = uv * 2.0 - 1.0;
		float v = pow(clamp(length(q * vec2(0.85, 1.0)) / 1.3, 0.0, 1.0), vignette_power);
		c *= 1.0 - vignette * v;
	}
	c = clamp(c, 0.0, 1.0);

	if (concept_mix > 0.0 || split_x >= 0.0) {
		vec3 k = texture(concept_tex, concept_rect.xy + uv * concept_rect.zw).rgb;
		if (split_x >= 0.0) {
			c = uv.x < split_x ? k : c;
			if (abs(uv.x - split_x) < px.x * 1.5) c = vec3(1.0, 0.85, 0.4);
		} else {
			c = mix(c, k, concept_mix);
		}
	}
	COLOR = vec4(c, 1.0);
}
