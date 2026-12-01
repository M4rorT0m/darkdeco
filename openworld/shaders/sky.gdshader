// Open-world sky: the painting's sky gradient by view elevation, dimmed toward the haze
// colour by the haze banks ABOVE the camera (same trapezoid profile as fog.gdshaderinc)
// and by a thin base-density term so the horizon melts into the fog colour.
// Flat maroon cloud streaks are painted into the sky before the haze dimming, so the banks dim
// them exactly like the sky. Parameters are set by openworld/gen/haze.gd. Output is LINEAR.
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

// ---- streaks: flat maroon cloud tongues, cut-paper layers, procedural in view-direction space ----
float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x),
			mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x),
			mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm3(vec3 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * vec3(2.03, 2.03, 2.11) + vec3(5.1, 1.7, 3.3);
		a *= 0.5;
	}
	return s / 0.9375;
}

// One streak layer. cs: (cos az, sin az); v: vertical coordinate (compressed toward the horizon).
// Long in azimuth (the cylinder radius is small), thin in v; torn edges from a finer field.
float streak_layer(vec2 cs, float v, float radius, float vscale, float seed, float cov) {
	vec3 p = vec3(cs * radius, v * vscale + seed);
	float n = fbm3(p + vec3(seed * 1.7, seed * 0.3, 0.0));
	float tear = vnoise(vec3(cs * radius * 4.0, v * vscale * 1.7 + seed * 3.1)) - 0.5;
	tear += 0.6 * (vnoise(vec3(cs * radius * 11.0, v * vscale * 3.3 + seed * 5.7)) - 0.5);
	n += 0.16 * tear;
	float thr = 1.0 - cov;
	return smoothstep(thr, thr + 0.045, n);
}

uniform vec3 streak_high = vec3(0.108, 0.041, 0.047);   // linear #5c393d
uniform vec3 streak_mid = vec3(0.117, 0.047, 0.053);
uniform vec3 streak_low = vec3(0.125, 0.057, 0.068);
uniform float drift_time = 0.0;

vec3 add_streaks(vec3 sky_c, vec3 dir, float el) {
	if (el <= 0.3) {
		return sky_c;
	}
	float az = atan(dir.x, -dir.z) + drift_time * 0.0015;
	vec2 cs = vec2(cos(az), sin(az));
	// vertical coordinate, mildly compressed toward the horizon: streaks are ~3x thinner there
	float v = pow(radians(el), 0.55);
	float fade_lo = smoothstep(0.5, 6.0, el);
	float fade_hi = 1.0 - smoothstep(60.0, 78.0, el);
	// coverage by elevation: dense high, thinning toward the horizon
	float w_hi = smoothstep(14.0, 34.0, el);
	float w_mid = smoothstep(6.0, 16.0, el) * (1.0 - 0.4 * smoothstep(30.0, 50.0, el));
	float w_lo = smoothstep(1.0, 5.0, el) * (1.0 - smoothstep(14.0, 24.0, el));
	float a_hi = streak_layer(cs, v, 0.75, 15.0, 0.0, 0.46 * w_hi * (1.0 - 0.35 * smoothstep(35.0, 60.0, el)));
	float a_mid = streak_layer(cs, v, 0.85, 19.0, 11.0, 0.5 * w_mid);
	float a_lo = streak_layer(cs, v, 1.0, 26.0, 23.0, 0.42 * w_lo);
	float k = fade_lo * fade_hi;
	vec3 c = sky_c;
	c = mix(c, streak_high, a_hi * k);
	c = mix(c, streak_mid, a_mid * k);
	c = mix(c, streak_low, a_lo * k);
	return c;
}

void sky() {
	float se = EYEDIR.y;
	float el = degrees(asin(clamp(se, -1.0, 1.0)));
	vec3 sky_c = s2l(sky_gradient(max(el, 0.0)));
	sky_c = add_streaks(sky_c, EYEDIR, el);
	float sp = max(se, 1e-4);
	float od = base_density * base_height / sp;
	od += bank_od_up(bank0, POSITION.y, sp);
	od += bank_od_up(bank1, POSITION.y, sp);
	float tr = exp(-min(od, 60.0));
	// below the horizon: haze only (soft over half a degree, no hard line)
	tr *= smoothstep(-0.5, 0.0, el);
	COLOR = mix(haze_color, sky_c, tr);
}
