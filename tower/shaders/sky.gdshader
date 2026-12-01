// Sky of scene "tower": the reference painting's (tower/reference/concept_exterior.png) strong
// red sky with dark maroon streaks high up, falling through grey-mauve to a teal haze band at the
// horizon. A copy of openworld/shaders/sky.gdshader with the tower's gradient stops, and haze banks
// only when the city-haze preview is on (tower/haze.gd sets the parameters). Below the horizon it
// is a flat light backdrop. Output is LINEAR.
shader_type sky;

uniform vec4 bank0 = vec4(0.0);          // (y centre, half thickness, density per m, soft ramp)
uniform vec4 bank1 = vec4(0.0);
uniform vec3 haze_color = vec3(0.078, 0.107, 0.125);
uniform vec3 below_color = vec3(0.114, 0.159, 0.191);   // the backdrop at the horizon
uniform vec3 below_low = vec3(0.074, 0.104, 0.127);     // ... and straight down
uniform float base_density = 0.0002;
uniform float base_height = 60.0;

vec3 s2l(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

float bank_half(float v, float h, float s) {
	float a = h - s;
	float w = clamp(v - a, 0.0, s);
	return min(v, a) + w - w * w / (2.0 * s);
}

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

// Reference sky stops (sRGB) by elevation in degrees (sampled down the open sky, x 700-1300).
vec3 sky_gradient(float el) {
	const float EL_STOP[10] = float[](0.0, 2.3, 4.6, 6.8, 8.6, 10.6, 13.5, 18.0, 24.0, 60.0);
	const vec3 COL_STOP[10] = vec3[](
		vec3(0.322, 0.365, 0.396),   // #525d65 horizon haze
		vec3(0.310, 0.341, 0.365),   // #4f575d
		vec3(0.318, 0.318, 0.341),   // #515157
		vec3(0.337, 0.294, 0.302),   // #564b4d
		vec3(0.384, 0.278, 0.275),   // #624746
		vec3(0.557, 0.263, 0.227),   // #8e433a the hot band
		vec3(0.588, 0.267, 0.227),   // #96443a
		vec3(0.545, 0.247, 0.208),   // #8b3f35
		vec3(0.478, 0.224, 0.200),   // #7a3933
		vec3(0.435, 0.208, 0.184)    // #6f352f zenith
	);
	vec3 c = COL_STOP[9];
	for (int i = 9; i >= 1; i--) {
		if (el < EL_STOP[i]) {
			float t = clamp((el - EL_STOP[i - 1]) / (EL_STOP[i] - EL_STOP[i - 1]), 0.0, 1.0);
			c = mix(COL_STOP[i - 1], COL_STOP[i], t);
		}
	}
	return c;
}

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

float streak_layer(vec2 cs, float v, float radius, float vscale, float seed, float cov) {
	vec3 p = vec3(cs * radius, v * vscale + seed);
	float n = fbm3(p + vec3(seed * 1.7, seed * 0.3, 0.0));
	float tear = vnoise(vec3(cs * radius * 4.0, v * vscale * 1.7 + seed * 3.1)) - 0.5;
	tear += 0.6 * (vnoise(vec3(cs * radius * 11.0, v * vscale * 3.3 + seed * 5.7)) - 0.5);
	n += 0.16 * tear;
	float thr = 1.0 - cov;
	return smoothstep(thr, thr + 0.045, n);
}

uniform vec3 streak_high = vec3(0.106, 0.038, 0.035);
uniform vec3 streak_mid = vec3(0.125, 0.047, 0.042);
uniform vec3 streak_low = vec3(0.102, 0.058, 0.056);

vec3 add_streaks(vec3 sky_c, vec3 dir, float el) {
	if (el <= 0.3) {
		return sky_c;
	}
	float az = atan(dir.x, -dir.z);
	vec2 cs = vec2(cos(az), sin(az));
	float v = pow(radians(el), 0.55);
	float fade_lo = smoothstep(2.0, 7.0, el);
	float fade_hi = 1.0 - smoothstep(60.0, 78.0, el);
	// the reference: dark streaks dense at the top, a few long ones through the hot band
	float w_hi = smoothstep(12.0, 26.0, el);
	float w_mid = smoothstep(8.0, 13.0, el) * (1.0 - 0.4 * smoothstep(30.0, 50.0, el));
	float w_lo = smoothstep(4.0, 7.0, el) * (1.0 - smoothstep(10.0, 14.0, el));
	float a_hi = streak_layer(cs, v, 0.75, 15.0, 0.0, 0.5 * w_hi * (1.0 - 0.35 * smoothstep(35.0, 60.0, el)));
	float a_mid = streak_layer(cs, v, 0.85, 19.0, 11.0, 0.46 * w_mid);
	float a_lo = streak_layer(cs, v, 1.0, 26.0, 23.0, 0.36 * w_lo);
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
	vec3 c = mix(haze_color, sky_c, tr);
	// below the horizon: the flat light backdrop (the reference's cloud sea value, a little darker
	// downward; the backdrop slab in tower/regions/env.gd carries the same ramp), soft over 0.25 deg
	vec3 below = mix(below_color, below_low, smoothstep(0.0, 60.0, -el));
	COLOR = mix(below, c, smoothstep(-0.25, 0.0, el));
}
