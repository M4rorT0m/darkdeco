// Open-world cloud decks: one full-screen pass, raymarched against the depth buffer.
// Each deck sits on a haze bank (y centre, half thickness from Plan.bank(i)): a slab whose TOP
// is a billowing height field (Worley domes at three scales: big masses, bumps, small puffs),
// a solid murky floor between the lobes and a softly lumpy underside. Painterly shading without a
// sun: height in the lobe, one offset sample toward a soft light, darker with depth into the cloud.
// Samples fade into the haze colour with the same distance fog the geometry uses.
// Parameters are set by openworld/gen/haze.gd and openworld/gen/clouds.gd. Colours are LINEAR.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform, blend_mix;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D cell_tex : filter_linear_mipmap, repeat_enable;

uniform vec4 deck0 = vec4(-140.0, 45.0, 0.0, 1.0);   // (y centre, bank half thickness, -, on)
uniform vec4 deck1 = vec4(140.0, 45.0, 0.0, 1.0);
uniform float cover = 0.85;          // 0..1: how much of the deck rises into lobes
uniform float lobe_height = 70.0;    // m the billows rise above the bank centre
uniform float lobe_scale = 260.0;    // m, size of the big masses
uniform float drift_time = 0.0;
uniform float sigma = 0.06;          // extinction per m inside the cloud
uniform float base_density = 0.0007;
uniform float fog_start = 8.0;
uniform vec3 haze_color = vec3(0.045, 0.098, 0.127);
uniform vec3 col_top = vec3(0.22, 0.26, 0.30);
uniform vec3 col_fold = vec3(0.06, 0.075, 0.095);
uniform vec3 col_under = vec3(0.05, 0.068, 0.085);
uniform vec3 light_dir = vec3(-0.5, 0.6, -0.6);
uniform float cells_per_tile = 6.0;
uniform float tex_res = 128.0;

const int MAX_STEPS = 80;
const float MAX_DIST = 9000.0;
const float SOFT = 9.0;        // m, soft skin of the top surface
const float SOFT_B = 9.0;      // m, soft underside
const float SLOPE = 2.2;       // height-field slope bound for the skip steps
const float DEPTH_GAIN = 5.0;  // extra opacity per deck spacing of vertical distance from the camera
const float SEA_FOG = 1.6;     // the sea melts into the haze a little sooner than the geometry

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

vec2 cellf(vec2 p, float lod) {
	return textureLod(cell_tex, p, max(lod, 0.0)).rg;
}

// Worley sample -> round dome (1 at the lobe centre, 0 at the crease), scaled by the cell's own
// random height (amount var)
float dome(vec2 w, float var) {
	float f = clamp(w.x * 1.3, 0.0, 1.0);
	return sqrt(1.0 - f * f) * (1.0 - var + var * w.y);
}

const mat2 R1 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
const mat2 R2 = mat2(vec2(0.28, -0.96), vec2(0.96, 0.28));

// x: top surface y, y: underside y, z: crease term 0 (deep in a crease) .. 1 (lobe crown)
vec3 deck_shape(vec2 xz, vec4 deck, float lod) {
	float tile = lobe_scale * cells_per_tile;
	vec2 p = xz / tile;
	vec2 w = vec2(1.1, 0.4) * drift_time / tile;
	float big = dome(cellf(p + w, lod), 0.5);
	float med = dome(cellf(R1 * p * 3.7 + w * 1.5 + vec2(0.31, 0.73), lod + 1.89), 0.4);
	float sml = dome(cellf(R2 * p * 11.3 + w * 2.2 + vec2(0.57, 0.11), lod + 3.5), 0.3);
	float reg = cellf(R2 * p * 0.29 + vec2(0.41, 0.17), lod - 1.8).x;
	float h = 0.6 * big + 0.28 * med + 0.12 * sml;
	// whole regions thin out: open water between drifting rafts of cloud
	h *= mix(1.0, 0.6, smoothstep(0.3, 0.85, reg));
	float crease = clamp(0.45 * sqrt(big) + 0.35 * sqrt(med) + 0.2 * sqrt(sml), 0.0, 1.0);
	float c = max(cover, 0.05);
	// lobes rise up to lobe_height above the bank centre; where h < 1 - cover the top dips
	// below the underside and the deck has a gap (no floor: the gaps show the deep city)
	float surf = deck.x + lobe_height * (h - (1.0 - c)) / c;
	// underside: the big masses hang down as soft lumps, scaled by the bank half thickness
	float bottom = deck.x - deck.y * (0.2 + 0.7 * big + 0.15 * med);
	return vec3(surf, bottom, crease);
}

vec3 shade(vec3 p, vec3 sh, vec4 deck, float lod) {
	float y_lo = deck.x - 0.4 * deck.y;
	float e = clamp((p.y - y_lo) / (lobe_height + 0.4 * deck.y), 0.0, 1.0);
	vec3 q = p + light_dir * 38.0;
	float sq = deck_shape(q.xz, deck, lod).x - q.y;
	float lit = 1.0 - clamp(sq / 14.0, 0.0, 1.0);
	float depth_in = clamp((sh.x - p.y) / 25.0, 0.0, 1.0);
	e = smoothstep(0.25, 0.95, e);
	float l = clamp(-0.3 + 0.55 * e + 0.35 * lit + 0.45 * sh.z - 0.3 * depth_in, 0.0, 1.0);
	l = l * l * (3.0 - 2.0 * l);
	vec3 c = mix(col_fold, col_top, l);
	// underside: darker where it hangs low, a little lighter in the recesses between
	float under = 1.0 - clamp((p.y - sh.y) / max(deck.y, 10.0), 0.0, 1.0);
	float hang = clamp((deck.x - 0.2 * deck.y - sh.y) / max(0.85 * deck.y, 1.0), 0.0, 1.0);
	vec3 cu = col_under * mix(1.55, 0.6, hang);
	return mix(c, cu, under);
}

void march_deck(vec4 deck, vec3 ro, vec3 rd, float t_end, float jit, float pxa,
		inout vec3 acc, inout float tr) {
	if (deck.w < 0.5 || tr < 0.015) {
		return;
	}
	float ymin = deck.x - 1.1 * deck.y - SOFT_B;
	float ymax = deck.x + lobe_height + 6.0;
	float t0;
	float t1;
	if (abs(rd.y) < 1e-5) {
		if (ro.y < ymin || ro.y > ymax) {
			return;
		}
		t0 = 0.0;
		t1 = MAX_DIST;
	} else {
		float ta = (ymin - ro.y) / rd.y;
		float tb = (ymax - ro.y) / rd.y;
		t0 = max(min(ta, tb), 0.0);
		t1 = max(ta, tb);
	}
	t1 = min(t1, min(t_end, MAX_DIST));
	if (t1 <= t0) {
		return;
	}
	float tile = lobe_scale * cells_per_tile;
	float lod_k = pxa * tex_res / tile;
	float horiz = length(rd.xz);
	float inv_spacing = 1.0 / max(abs(deck1.x - deck0.x), 20.0);
	float t = t0 + jit * max(2.0, t0 * 0.008);
	for (int i = 0; i < MAX_STEPS; i++) {
		vec3 p = ro + rd * t;
		float lod = log2(max(t * lod_k, 1e-6));
		vec3 sh = deck_shape(p.xz, deck, lod);
		float s = sh.x - p.y;
		float b = p.y - sh.y;
		float shape = clamp(s / SOFT, 0.0, 1.0) * clamp(b / SOFT_B, 0.0, 1.0);
		// thin at the fringes, denser in the core: a veil, not a lid
		float core = clamp(min(s, b) / (0.35 * (lobe_height + deck.y)), 0.0, 1.0);
		shape *= 0.3 + 0.7 * core;
		// the farther a deck lies above / below the camera, the thicker it gets: the near deck is
		// a veil, the far one swallows where the city ends (in units of the deck spacing)
		shape *= 1.0 + DEPTH_GAIN * abs(ro.y - p.y) * inv_spacing;
		float dt_in = max(3.0, t * 0.012);
		float dt;
		if (shape > 0.001) {
			dt = dt_in * (0.75 + 0.5 * jit);
			float a = 1.0 - exp(-sigma * shape * dt);
			vec3 c = shade(p, sh, deck, lod);
			float fog = exp(-base_density * SEA_FOG * max(t - fog_start, 0.0));
			c = mix(haze_color, c, fog);
			acc += tr * a * c;
			tr *= 1.0 - a;
			if (tr < 0.015) {
				break;
			}
		} else {
			float gap = max(-s, -b);
			dt = max(gap / (abs(rd.y) + SLOPE * horiz), dt_in);
		}
		t += dt;
		if (t > t1) {
			break;
		}
	}
}

void fragment() {
	float depth = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec2 ndc_xy = SCREEN_UV * 2.0 - 1.0;
	vec4 vn = INV_PROJECTION_MATRIX * vec4(ndc_xy, 1.0, 1.0);
	vec3 dir_v = normalize(vn.xyz / vn.w);
	float t_end = MAX_DIST;
	if (depth > 1e-7) {
		vec4 vp = INV_PROJECTION_MATRIX * vec4(ndc_xy, depth, 1.0);
		t_end = length(vp.xyz / vp.w);
	}
	vec3 ro = INV_VIEW_MATRIX[3].xyz;
	vec3 rd = normalize(mat3(INV_VIEW_MATRIX) * dir_v);
	// interleaved gradient noise: per-pixel start offset that hides step banding
	float jit = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float pxa = 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);

	vec3 acc = vec3(0.0);
	float tr = 1.0;
	// nearer deck first: looking up, deck 0 unless the camera is above it; looking down, deck 1
	// unless the camera is below it
	bool first1;
	if (rd.y > 0.0) {
		first1 = ro.y > deck0.x + lobe_height;
	} else {
		first1 = ro.y > deck1.x - deck1.y;
	}
	if (first1) {
		march_deck(deck1, ro, rd, t_end, jit, pxa, acc, tr);
		march_deck(deck0, ro, rd, t_end, jit, pxa, acc, tr);
	} else {
		march_deck(deck0, ro, rd, t_end, jit, pxa, acc, tr);
		march_deck(deck1, ro, rd, t_end, jit, pxa, acc, tr);
	}
	float a = 1.0 - tr;
	if (a < 0.002) {
		discard;
	}
	ALBEDO = acc / a;
	ALPHA = a;
}
