shader_type spatial;
// Everything see-through that is one quad: blob shadows, rings, wakes, the trail of an arrow, and the sheet with the
// warnings (ground_canvas.gd). One program for all of them: every further shader costs half a second of loading.
// Two sorts of colours: COLOR is darkened (to the power 2.2), the constants below are what is seen; fx3d.gd _shown() turns one
// into the other.
// INSTANCE_CUSTOM: x = shape (0 disc, 1 ring, 2 wake, 3 foam round a stake, 4 the warnings, 5 a trail, 6 a health bar, 7 the long shadow of a person;
//   in the air, fx3d.gd: 8 the stroke of a weapon, 9 the sun of the bronze drum, 10 the cut of a chisel;
//   on the ground: 11 the ring of an enemy, 12 of the hero, 13 of a friend, 14 his dash coming back, 15 the brush stroke of a dash,
//   16 dust, 17 a warning circle, 18 a warning lane, 19 an aim;
//   in the air, world/air.gd: 20 the glow round a light, 21 a beam of the sun or the moon, 22 a bank of mist; what y, z and w mean is said at each), y = inner radius of a ring / how far a wake has spread 0..1
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, ambient_light_disabled, fog_disabled, shadows_disabled;
uniform sampler2D canvas : filter_linear, repeat_disable;   // the warnings, colour times alpha
uniform vec4 mound_at[4];     // low hills people walk on (world/field.gd): x, z of both ends, metres
uniform vec2 mound_size[4];   // radius, height
varying flat vec4 v_what;
varying vec4 v_color;
varying vec2 v_at;     // on the ground, metres
const vec3 INK = vec3(0.16, 0.09, 0.055);
const vec3 PAPER = vec3(0.99, 0.95, 0.84);

float hill(vec2 p) {   // the same as field.gd _hill()
	float y = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 a = mound_at[i].xy, d = mound_at[i].zw - a;
		float far = distance(p, a + d * clamp(dot(p - a, d) / max(dot(d, d), 0.0001), 0.0, 1.0));
		y = max(y, mound_size[i].y * (1.0 - smoothstep(0.3, 1.0, far / max(mound_size[i].x, 0.1))));
	}
	return y;
}

void vertex() {
	v_what = INSTANCE_CUSTOM;   // of a bar: y = what is left, z = what it was before this blow, w = a gold keyline
	vec2 mid = MODEL_MATRIX[3].xz;
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	if ((v_what.x < 4.5 || (v_what.x > 10.5 && v_what.x < 19.5) || (v_what.x > 6.5 && v_what.x < 7.5)) && mound_size[0].y > 0.0) {   // what lies on the ground follows its hills
		VERTEX.y += hill(v_at) - (v_what.x > 3.5 && v_what.x < 4.5 ? 0.0 : hill(mid));   // the sheet lies at the foot of them, the rest where somebody stands
	}
	v_color = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
}

// 1 where x > 0, with a soft edge `w` wide: what x changes by from one pixel to the next. No fwidth() inside a shape: Direct3D
// then works out every shape for every pixel. d, e and g at the top of fragment() are all the derivatives there are.
float over(float x, float w) {
	return clamp(x / max(w, 0.0001) + 0.5, 0.0, 1.0);
}

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// The cuts of a gouge in the red of a warning: slanted, each swelling and ending. About 1 in them, less between.
float gouged(vec2 at, float w_) {
	float s = (at.x + at.y) * 0.62, n = floor(s);
	float w = 0.34 + 0.13 * sin((at.x - at.y) * 1.3 + hash(n) * 6.28);
	return over(w - abs(fract(s) - 0.5), w_);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float e = fwidth(r) + 0.001;
	vec2 d = fwidth(p) + 0.0001;
	float g = dot(fwidth(v_at), vec2(0.62)) + 0.001;
	float a;
	vec3 tone = v_color.rgb;
	if (v_what.x > 21.5) {        // mist as the block cutters lay it: three long pills with round ends, thin below. y = its own
		a = 0.0;
		for (int i = 0; i < 3; i++) {
			float k = float(i);
			vec2 mid = vec2(0.34 * sin(v_what.y * 17.0 + k * 2.3), 0.52 - 0.50 * k);
			vec2 half_ = vec2(0.62 - 0.14 * k, 0.30) * vec2(1.0, 1.0 + 0.2 * k);
			vec2 q = (p - mid) * vec2(half_.y / 0.075, 1.0);
			float pill = length(vec2(max(abs(q.x) - (half_.x * half_.y / 0.075 - half_.y), 0.0), q.y)) / half_.y;
			a = max(a, (1.0 - smoothstep(0.55, 1.0, pill)) * (1.0 - 0.18 * k));
		}
	} else if (v_what.x > 20.5) { // from -y down to +y: bright where it comes in, gone at the ground; y = its own, strands in it
		float x = p.x * (1.25 - 0.25 * p.y);
		a = (1.0 - smoothstep(0.35, 1.0, abs(x))) * smoothstep(-1.0, -0.55, p.y) * (1.0 - smoothstep(-0.2, 1.0, p.y));
		a *= 0.62 + 0.38 * sin(x * 7.0 + v_what.y * 19.0) * sin(x * 3.1 + v_what.y * 7.0);
	} else if (v_what.x > 19.5) {
		a = pow(max(1.0 - r, 0.0), 2.0) * 0.75 + 0.25 * (1.0 - smoothstep(0.40, 0.52, r)) * (1.0 - r);
	} else if (v_what.x > 7.5) {
		int what = int(v_what.x + 0.5);
		vec3 body = tone;
		a = 0.0;
		if (what == 8) {          // y = how far the blow is 0..1, z = half the angle it covers, w = 1 or -1: which way round
			float turn = atan(p.x, -p.y) * v_what.w;
			float s = (turn + v_what.z) / (2.0 * v_what.z);          // 0 where it began, 1 where it ends
			float tip = min(v_what.y * 2.6, 1.0), gone = clamp(v_what.y * 1.5 - 0.5, 0.0, 1.0);
			float run = clamp((s - gone * 0.9) / max(tip - gone * 0.9, 0.01), 0.0, 1.0);   // along what is there: 0 tail, 1 tip
			float fat = 0.46 * pow(run, 1.3) * (1.0 - smoothstep(0.90, 1.0, run)) * (1.0 - 0.55 * gone);
			float in_ = (0.965 - r) / max(fat, 0.001);               // 0 at the edge of the blade, 1 inside
			a = over(0.965 - r, e) * over(r - 0.965 + fat, e) * step(s, tip) * step(0.0, s);
			float hair = hash(floor(r * 34.0) + 3.0);                // the brush runs dry from the inside and from the tail
			a *= 1.0 - smoothstep(0.0, 0.25, in_ * 0.75 + (1.0 - run) * 0.75 + gone * 0.5 - hair * 0.9 - 0.42);
			a *= mix(0.95, 0.55, in_);
			tone = mix(PAPER, body, smoothstep(0.10, 0.55, in_));
			float ink = over(1.0 - r, e) * over(r - 0.965, e) * smoothstep(0.25, 0.7, run) * step(s, tip) * step(0.0, s) * (1.0 - gone);
			tone = mix(tone, INK, ink);
			a = max(a, ink * 0.85);
		} else if (what == 9) {   // y = age 0..1: twelve rays jump out, then the middle opens and they run away
			float t = v_what.y, out_ = 1.0 - pow(1.0 - min(t * 2.2, 1.0), 3.0), gone = smoothstep(0.55, 1.0, t);
			float ray = abs(fract(atan(p.x, p.y) / 6.2832 * 12.0) - 0.5) * 2.0;     // 0 in the middle of a gap .. 1 on a ray
			ray = 1.0 - ray;                                                        // 0 on a ray .. 1 between
			float core = 0.34 * out_, far = mix(0.5, 0.94, out_);
			float edge = mix(far, core, pow(ray, 0.55)) - r;
			float hole = gone > 0.0 ? r - core * 0.55 - gone * 0.72 : 1.0;   // opens at the ring of the drum: an empty disc would look like an eye
			float lit_ = over(edge, e * 3.0) * over(hole, e);
			float ink = over(edge + 0.055, e * 3.0) * over(hole, e);
			tone = mix(body, PAPER, over(core * 0.82 - r, e));
			tone = mix(tone, body, over(0.03 - abs(r - core * 0.56), e));
			tone = mix(tone, PAPER, over(0.16 - ray - r * 0.10, e * 3.8 / max(r, 0.05)) * step(core, r) * 0.8);
			tone = mix(INK, tone, lit_);
			a = max(ink * 0.9, lit_);
		} else if (what == 10) {  // along +y, y = age, a lozenge with its belly near the point; it shoots forward and thins
			float t = v_what.y, tip = 0.25 + 0.72 * (1.0 - pow(1.0 - min(t * 3.0, 1.0), 2.0)), tail = mix(-0.95, tip - 0.1, smoothstep(0.25, 1.0, t));
			float y = (-p.y - tail) / (tip - tail);
			float w = (y < 0.68 ? y / 0.68 : (1.0 - y) / 0.32) * mix(1.0, 0.45, t);
			float lit_ = over(w * 0.72 - abs(p.x), d.x), ink = over(w * 0.72 + 0.15 - abs(p.x), d.x) * over(y + 0.05, d.y / (tip - tail)) * over(1.07 - y, d.y / (tip - tail));
			tone = mix(body, PAPER, over(w * 0.44 - abs(p.x + 0.06), d.x));
			tone = mix(INK, tone, lit_);
			a = max(lit_, ink * 0.85) * step(0.0, y + 0.05);
		} else if (what == 11) {  // the ring of an enemy: ink below, and eight thorns outwards. y = half a line, of the radius
			float w = v_what.y, turn = abs(fract(atan(p.y, p.x) / 6.2832 * 8.0) - 0.5) * 2.0;
			float thorn = 1.0 - w * 3.2 + w * 3.2 * max(1.0 - (1.0 - turn) * 3.4, 0.0);
			float line = over(thorn - r, e * 1.7) * over(r - 1.0 + w * 5.0, e * 1.7);
			float ink = over(thorn + w * 0.9 - r, e * 1.7) * over(r - 1.0 + w * 6.0, e * 1.7);
			tone = mix(INK, body, line);
			a = max(line, ink * 0.55);
		} else if (what == 12) {  // the hero: a broad line, a fine one inside, and a point where he looks (-y). y as above
			float w = v_what.y, c = 1.0 - w * 7.0;            // where the broad line lies
			float line = over(w * 1.25 - abs(r - c), e * 1.3);
			float nose = over(w * 3.6 - abs(p.x) - (-p.y - c - w * 1.2) * 0.85, e * 1.3) * step(c, -p.y);
			float fine = over(w * 0.45 - abs(r - c + w * 3.3), e * 1.3);
			line = max(line, nose);
			float ink = max(over(w * 2.6 - abs(r - c), e * 1.3), over(w * 5.4 - abs(p.x) - (-p.y - c - w * 1.2) * 0.85, e * 1.3) * step(c, -p.y));
			tone = mix(INK, body, max(line, fine));
			a = max(max(line, fine * 0.9), ink * 0.62);
		} else if (what == 13) {  // a friend: a plain line in six long strokes. y as above
			float w = v_what.y, turn = abs(fract(atan(p.y, p.x) / 6.2832 * 6.0) - 0.5) * 2.0;
			float cut = over(turn - 0.14, e * 1.9 / max(r, 0.05));
			float line = over(w * 1.1 - abs(r - 1.0 + w * 3.0), e) * cut, ink = over(w * 2.0 - abs(r - 1.0 + w * 3.0), e) * over(turn - 0.08, e * 1.9 / max(r, 0.05));
			tone = mix(INK, body, line);
			a = max(line, ink * 0.5);
		} else if (what == 14) {  // y = how much of the dash is back 0..1, z = half a line
			float turn = fract(atan(p.x, -p.y) / 6.2832);
			float band = abs(r - 1.0 + v_what.z * 2.0);
			float line = over(v_what.z - band, e) * over(v_what.y - turn, e * 0.16 / max(r, 0.05));
			tone = mix(INK, body, line);
			a = max(line, 0.30 * over(v_what.z * 1.7 - band, e));
		} else if (what == 15) {  // from the tail (+y) to him (-y), y = age: strokes of a dry brush, which let go of the ground from behind
			float back = (p.y + 1.0) * 0.5;
			for (int i = 0; i < 6; i++) {
				float n = float(i), h = hash(n * 3.1 + 1.0), x0 = (n - 2.5) * 0.31 + (h - 0.5) * 0.12;
				float y0 = 0.05 + abs(n - 2.5) * 0.07, y1 = mix(0.55, 1.0, hash(n + 7.0)) * (1.0 - v_what.y * 0.95);   // from near him to where it ends
				float t = (back - y0) / max(y1 - y0, 0.02);
				a = max(a, over((0.05 + 0.10 * h) * sqrt(clamp(t * 6.0, 0.0, 1.0)) * (1.0 - clamp(t, 0.0, 1.0)) - abs(p.x - x0), d.x) * step(0.0, t) * step(t, 1.0));
			}
		} else if (what == 16) {  // y = age, z = its own: a torn round of dust that opens
			float turn = atan(p.y, p.x), lobes = 0.10 * abs(sin(turn * 3.5 + v_what.z * 9.0)) + 0.06 * sin(turn * 5.0 + v_what.z * 23.0);
			float t = v_what.y, q = r + lobes;
			a = over(0.92 - q, e * 1.3) * over(mix(r, q, t) - mix(0.0, 0.94, smoothstep(0.10, 1.0, t)), e * 1.3);
			tone = mix(body * 0.72, body, over(0.80 - q + 0.10 * p.y, e * 1.3));
		} else if (what == 17) {  // everything in it is hit when the inner red meets the rim. y = how far, z = 1 once it stands still, w = metres to the rim
			float R = v_what.w, m = r * (R + 0.4), px = e * (R + 0.4);                  // the quad is 0.4 m larger
			float n = clamp(floor(R * 0.6 + 0.5) * 2.0, 8.0, 20.0);
			float turn = abs(fract(atan(p.y, p.x) / 6.2832 * n) - 0.5) * 2.0;
			float inside = over(R - m, px * 1.4), full = over(R * v_what.y - m, px * 1.4);
			float cut = gouged(v_at, g);
			a = inside * (mix(0.16, 0.26, cut) + full * mix(0.16, 0.34, cut));
			float line = mix(0.20, 0.30, v_what.z);
			float tooth = R - line - (1.0 - (1.0 - turn) * 2.2) * 1.25;   // teeth point inwards: it hurts
			float ink = max(over(m - min(R - line, tooth) + 0.24, px * 1.4) * over(R + 0.34 - m, px * 1.4), 0.0);
			float red = over(m - min(R - line, tooth), px * 1.4) * over(R + 0.12 - m, px * 1.4);
			tone = mix(mix(body * mix(1.0, 0.80, cut), INK, ink * (1.0 - red)), body, red);   // the cuts are darker, not only redder: seen without colours too
			a = max(a, max(ink * 0.95, red));
			float core = over(0.07 - abs(m - R + 0.06), px * 1.4) * v_what.z;
			tone = mix(tone, PAPER, core);
			a = max(a, core);
			tone = mix(tone, mix(body, PAPER, 0.35), over(0.07 - abs(m - R * v_what.y), px * 1.4) * inside * (1.0 - red) * (1.0 - ink));
		} else if (what == 18) {  // y = how far, z = half its width, w = half its length in metres (+ 1000 once it stands still); it runs to -y
			float still = step(500.0, v_what.w), L = v_what.w - 1000.0 * still, W = v_what.z;
			vec2 m = p * vec2(W + 0.4, L + 0.4);
			float px = max(d.x * (W + 0.4), d.y * (L + 0.4));             // metres for one pixel
			float side = W - abs(m.x), end = L - abs(m.y), rim = min(side, end), from = L - m.y;   // metres from where it starts
			float inside = over(rim, px), cut = gouged(v_at, g);
			a = inside * (mix(0.16, 0.26, cut) + over(L * 2.0 * v_what.y - from, px) * mix(0.16, 0.34, cut));
			float line = mix(0.20, 0.30, still);
			float ahead = L * 2.0 - from - abs(m.x) * 0.75;                 // points that lie in a row behind the end
			float gap = clamp(W * 0.8, 1.1, 2.4), in_ = fract(ahead / gap), nth = floor(ahead / gap);
			float chev = step(0.5, nth) * step(nth, 3.5) * over(0.36 - abs(in_ - 0.5), px * 1.4 / gap) * over(W * 0.66 - abs(m.x), px);
			float chev_ink = step(0.5, nth) * step(nth, 3.5) * over(0.47 - abs(in_ - 0.5), px * 1.4 / gap) * over(W * 0.66 + 0.14 - abs(m.x), px);
			float red = max(over(line - rim, px) * over(rim + 0.12, px), chev * inside);
			float ink = max(over(line + 0.24 - rim, px) * over(rim + 0.34, px), chev_ink * inside);
			tone = mix(mix(body * mix(1.0, 0.80, cut), INK, ink * (1.0 - red)), body, red);   // the cuts are darker, not only redder: seen without colours too
			a = max(a, max(ink * 0.95, red));
			float core = over(0.07 - abs(rim - 0.06), px) * still;
			tone = mix(tone, PAPER, core);
			a = max(a, core);
		} else {                  // an aim: points in a row, one line with a head once it stands still (z = 1). w = half its length in metres
			vec2 m = p * vec2(1.1, v_what.w);
			float px = max(d.x * 1.1, d.y * v_what.w);
			float left = m.y + v_what.w, x = abs(m.x);                     // metres to what it aims at
			float head = over(0.85 - x - max(left - 1.5, 0.0) * 9.0, px * 1.5) * over(left * 0.55 - x, px * 1.5);
			float in_ = fract((left - x * 0.9) / 1.9);
			float dots = over(0.34 - abs(in_ - 0.5), px * 1.0) * over(0.36 - x, px * 1.5);
			float solid = max(over(0.20 - x, px * 1.5) * step(1.4, left), head);
			float red = mix(dots, solid, v_what.z);
			float ink = mix(over(0.43 - abs(in_ - 0.5), px * 1.0) * over(0.52 - x, px * 1.5), max(over(0.38 - x, px * 1.5) * step(1.4, left), over(1.05 - x - max(left - 1.7, 0.0) * 9.0, px * 1.5) * over(left * 0.55 + 0.22 - x, px * 1.5)), v_what.z);
			tone = mix(INK, body, red);
			a = max(red, ink * 0.8);
			float core = over(0.06 - x, px * 1.5) * v_what.z * step(1.2, left);
			tone = mix(tone, PAPER, core);
		}
	} else if (v_what.x < 0.5) {
		a = 1.0 - smoothstep(0.55, 1.0, r);
	} else if (v_what.x < 1.5) {
		a = (1.0 - smoothstep(1.0 - e * 2.0, 1.0, r)) * smoothstep(v_what.y - e, v_what.y + e, r);
	} else if (v_what.x > 6.5) {  // legs, chest, head, a little softer the farther from his feet
		float t = (p.y + 0.78) / 1.78, x = abs(p.x), soft_ = 0.10 + 0.16 * max(t, 0.0);   // his feet stand at y = -0.78, in a round dark spot
		float wide = mix(0.36, 0.74, smoothstep(0.05, 0.45, t)) * (1.0 - 0.55 * smoothstep(0.58, 0.72, t));
		a = (1.0 - smoothstep(wide - soft_ * 0.5, wide + soft_, x)) * step(0.0, t) * step(t, 0.80);
		a = max(a, 1.0 - smoothstep(0.80, 1.15, length(vec2(p.x / 0.56, (t - 0.80) / 0.17))));
		a *= 1.0 - 0.45 * max(t, 0.0);
		a = max(a, 1.25 * (1.0 - smoothstep(0.45, 1.0, length(vec2(p.x / 0.98, (p.y + 0.76) / 0.24)))));
	} else if (v_what.x > 5.5) {
		vec2 q = vec2(UV.x * (1.0 + 2.0 * 0.05) - 0.05, UV.y * 1.5 - 0.25);   // the inside is 0..1
		vec2 in_ = min(UV, 1.0 - UV) / (d * 0.5);   // pixels from the nearest sides: the corners are cut
		a = clamp(in_.x + in_.y - 1.5, 0.0, 1.0);
		tone = q.x < v_what.y ? v_color.rgb * (q.y < 0.34 ? 1.35 : (q.y > 0.8 ? 0.72 : 1.0)) : (q.x < v_what.z ? vec3(0.96, 0.90, 0.73) : vec3(0.060, 0.022, 0.013));
		if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) {
			tone = v_what.w > 0.5 ? vec3(0.76, 0.43, 0.06) : vec3(0.030, 0.009, 0.005);
		}
	} else if (v_what.x > 4.5) {  // thin and gone at the tail (+1), full behind the arrow; y = 1: theirs, torn into pieces
		float back = (p.y + 1.0) * 0.5, x = abs(p.x);
		a = over(1.0 - back * 0.92 - x, d.x);
		a *= mix(1.0, over(0.70 - back * 0.45 - fract(back * 3.0), d.y * 1.5), v_what.y);
		tone = mix(tone, PAPER, over(0.42 - back * 0.5 - x, d.x) * 0.8);
		a *= 1.0 - back * 0.55;
	} else if (v_what.x > 3.5) {
		vec4 c = textureLod(canvas, UV, 0.0);
		tone = pow(clamp(c.rgb / max(c.a, 0.004), 0.0, 1.0), vec3(1.6));
		a = c.a * mix(0.62, 1.1, smoothstep(0.45, 0.8, c.a));   // a fill lets the water through, an edge is printed solid
		float fill = smoothstep(0.17, 0.21, c.a) * (1.0 - smoothstep(0.52, 0.60, c.a)) * step(max(c.g, c.b), c.r);   // the red of a warning is cut like the others, a shoal is not
		a *= mix(1.0, mix(0.8, 1.45, gouged(v_at, g)), fill);
	} else if (v_what.x > 2.5) {  // a scalloped collar, open and torn on the side the water runs to (+1)
		float turn = atan(p.y + 0.35, p.x);
		float q = length(vec2(p.x, (p.y + 0.35) * (p.y > -0.35 ? 0.72 : 1.35))) + 0.05 * abs(sin(turn * 4.0 + v_what.y * 6.28));
		float tail = smoothstep(0.1, 1.0, p.y + 0.35);
		float band = mix(0.15, 0.06, tail);
		a = 1.0 - smoothstep(band, band + e, abs(q - 0.72));
		a = max(a, 1.0 - smoothstep(0.05, 0.05 + e, abs(q - 0.72 + 0.34) + 0.3 * tail));
		a *= step(0.45, fract(p.y * 1.5 - v_what.y) + 1.0 - tail);
	} else {                     // a wake (-1 = the bow): two arms of brush strokes that swell and thin out as they run back (y = how far), a churned middle, a pale wash between
		float back = (p.y + 1.0) * 0.5;
		float x = abs(p.x);
		float at = mix(0.13, 0.88, pow(back, 0.80));
		float beat = fract(back * 4.0 - v_what.y);
		float fat = mix(0.075, 0.030, back) * sin(3.1416 * beat);
		float off = x - at + 0.10 * (beat - 0.5) * back;
		e = d.x + 0.004;
		a = smoothstep(0.0, e, fat - abs(off)) * step(0.01, fat);
		beat = fract(back * 3.0 - v_what.y + 0.5 * step(0.0, p.x));
		fat = 0.085 * sin(3.1416 * beat) * (1.0 - 0.6 * back);
		a = max(a, 0.8 * smoothstep(0.0, e, fat - abs(x - 0.10 - 0.16 * back)) * step(0.01, fat) * smoothstep(0.30, 0.42, back));
		a = max(a, 0.26 * smoothstep(0.0, 0.12, at - x) * smoothstep(0.02, 0.2, back));
		a *= (1.0 - back) * (1.0 + back);
	}
	ALBEDO = tone;
	ALPHA = min(v_color.a * a, 1.0);
}
