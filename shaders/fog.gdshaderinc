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
// haze banks (open world): vec4(y centre, half thickness, density per m, soft ramp); z = 0 is off
global uniform vec4 fog_bank0;
global uniform vec4 fog_bank1;
// haze below the VIEWER (open world): vec4(extra density per m at full strength, offset below the
// eye where it starts (m), ramp length (m), unused); x = 0 is off. The extra density grows
// linearly from 0 at (eye - offset) to x at (eye - offset - ramp) and stays there below, so the
// canyon under any layer fills with haze and far surfaces get lighter toward their bottom.
global uniform vec4 fog_below;
// depth flats (open world): > 0 quantises the fogged distance by steps of this size in
// ln(horizontal distance) (0.22 = each flat 25 % farther than the one in front), so depth reads as stage
// flats at discrete distances instead of a smooth ramp; 0 is off.
global uniform float fog_dquant;

vec3 srgb2lin(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

// Integral of the trapezoid bank profile from 0 to v (v >= 0): 1 inside h - s, linear ramp to 0 at h.
float deco_bank_half(float v, float h, float s) {
	float a = h - s;
	float w = clamp(v - a, 0.0, s);
	return min(v, a) + w - w * w / (2.0 * s);
}

// Optical depth of one bank along a segment of length d from height y0 to y1.
float deco_bank_od(vec4 bank, float y0, float y1, float d) {
	float h = max(bank.y, 0.001);
	float s = clamp(bank.w, 0.001, h);
	float u0 = y0 - bank.x;
	float u1 = y1 - bank.x;
	float dy = abs(u1 - u0);
	float mean;
	if (dy > 0.05) {
		mean = abs(sign(u1) * deco_bank_half(abs(u1), h, s) - sign(u0) * deco_bank_half(abs(u0), h, s)) / dy;
	} else {
		mean = clamp((h - abs(0.5 * (u0 + u1))) / s, 0.0, 1.0);
	}
	return bank.z * mean * d;
}

// Integral of clamp(u / r, 0, 1) from 0 to u.
float deco_ramp_int(float u, float r) {
	if (u <= 0.0) { return 0.0; }
	if (u <= r) { return u * u / (2.0 * r); }
	return u - 0.5 * r;
}

// Optical depth of the below-the-viewer haze along a segment of length d from height y0 (the eye) to y1.
float deco_below_od(vec4 bl, float y0, float y1, float d) {
	float r = max(bl.z, 0.001);
	float u0 = 0.0 - bl.y;            // depth below the start plane at the eye (eye - offset - y)
	float u1 = y0 - bl.y - y1;
	float du = u1 - u0;
	float mean;
	if (abs(du) > 0.05) {
		mean = (deco_ramp_int(u1, r) - deco_ramp_int(u0, r)) / du;
	} else {
		mean = clamp(0.5 * (u0 + u1) / r, 0.0, 1.0);
	}
	return bl.x * max(mean, 0.0) * d;
}

// Returns vec4(fog_rgb_linear, amount). weight scales the amount (0 = no fog).
vec4 deco_fog(vec3 wp, vec3 cam, float weight) {
	vec3 r = wp - cam;
	float dist = length(r);
	float d = max(dist - fog_start, 0.0);
	if (fog_dquant > 0.0) {
		// quantise by the HORIZONTAL distance, so every flat's edge is a vertical line
		float dh = max(length(r.xz) - fog_start, 0.0);
		if (dh > 1.0) {
			d *= exp((floor(log(dh) / fog_dquant) + 0.5) * fog_dquant) / dh;
		}
	}
	// uniform fog
	float od = fog_density * d;
	// exponential height fog: density(y) = fog_hdensity * exp(-(y - fog_href) / fog_hfalloff)
	float k = 1.0 / max(fog_hfalloff, 0.001);
	float a0 = clamp(-(cam.y - fog_href) * k, -60.0, 60.0);
	float a1 = clamp(-(wp.y - fog_href) * k, -60.0, 60.0);
	float da = a1 - a0;
	float integ = abs(da) < 1e-3 ? exp(a0) : (exp(a1) - exp(a0)) / da;
	od += fog_hdensity * d * integ;
	if (fog_bank0.z > 0.0) { od += deco_bank_od(fog_bank0, cam.y, wp.y, d); }
	if (fog_bank1.z > 0.0) { od += deco_bank_od(fog_bank1, cam.y, wp.y, d); }
	if (fog_below.x > 0.0) { od += deco_below_od(fog_below, cam.y, wp.y, d); }
	float amt = min((1.0 - exp(-od)) * weight, fog_max);
	float t = clamp((wp.y - fog_color_y0) / max(fog_color_y1 - fog_color_y0, 0.001), 0.0, 1.0);
	return vec4(mix(fog_color_low, fog_color_high, t), amt);
}
