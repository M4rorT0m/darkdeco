// Open-world sky: the painting's sky gradient by view elevation, dimmed toward the haze
// colour by the haze banks ABOVE the camera (same trapezoid profile as fog.gdshaderinc)
// and by a thin base-density term so the horizon melts into the fog colour.
// No geometry, no clouds. Parameters are set by openworld/gen/haze.gd. Output is LINEAR.
shader_type sky;

uniform vec4 bank0 = vec4(0.0);          // (y centre, half thickness, density per m, soft ramp)
uniform vec4 bank1 = vec4(0.0);
uniform vec3 haze_color = vec3(0.045, 0.098, 0.127);   // linear #3c5764
uniform float base_density = 0.001;
uniform float base_height = 60.0;        // virtual thickness of the base haze, in m

vec3 s2l(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

float bank_half(float v, float h, float s) {
	float a = h - s;
	float w = clamp(v - a, 0.0, s);
	return min(v, a) + w - w * w / (2.0 * s);
}

// Optical depth of a bank along the ray from the camera (height y0) upward at sin(elevation) se.
float bank_od_up(vec4 bank, float y0, float se) {
	if (bank.z <= 0.0) {
		return 0.0;
	}
	float h = max(bank.y, 0.001);
	float s = clamp(bank.w, 0.001, h);
	float y1 = max(y0, bank.x + h);
	float u0 = y0 - bank.x;
	float u1 = y1 - bank.x;
	float dy = u1 - u0;
	if (dy <= 0.0) {
		return 0.0;
	}
	float integ = abs(sign(u1) * bank_half(abs(u1), h, s) - sign(u0) * bank_half(abs(u0), h, s));
	return bank.z * integ / se;
}

// Painting's sky stops (sRGB), by elevation in degrees.
vec3 sky_gradient(float el) {
	const float EL_STOP[7] = float[](0.0, 2.0, 5.0, 9.0, 14.0, 22.0, 45.0);
	const vec3 COL_STOP[7] = vec3[](
		vec3(0.243, 0.306, 0.353),   // #3e4e5a horizon
		vec3(0.318, 0.345, 0.408),   // #515868
		vec3(0.408, 0.365, 0.388),   // #685d63
		vec3(0.471, 0.333, 0.361),   // #78555c
		vec3(0.486, 0.310, 0.322),   // #7c4f52
		vec3(0.498, 0.278, 0.267),   // #7f4744
		vec3(0.482, 0.267, 0.255)    // #7b4441 zenith
	);
	vec3 c = COL_STOP[6];
	for (int i = 6; i >= 1; i--) {
		if (el < EL_STOP[i]) {
			float t = clamp((el - EL_STOP[i - 1]) / (EL_STOP[i] - EL_STOP[i - 1]), 0.0, 1.0);
			c = mix(COL_STOP[i - 1], COL_STOP[i], t);
		}
	}
	return c;
}

void sky() {
	float se = EYEDIR.y;
	float el = degrees(asin(clamp(se, -1.0, 1.0)));
	vec3 sky_c = s2l(sky_gradient(max(el, 0.0)));
	float sp = max(se, 1e-4);
	float od = base_density * base_height / sp;
	od += bank_od_up(bank0, POSITION.y, sp);
	od += bank_od_up(bank1, POSITION.y, sp);
	float tr = exp(-min(od, 60.0));
	// below the horizon: haze only (soft over half a degree, no hard line)
	tr *= smoothstep(-0.5, 0.0, el);
	COLOR = mix(haze_color, sky_c, tr);
}
