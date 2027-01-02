shader_type spatial;
// Banks and fields: flat colours cut by height, facets from the real slope, a wet edge that follows the water. The same
// program prints what lies on a field (world/field.gd): roads, streams, marsh, trenches, the floor of a wood.
render_mode unshaded, cull_back, ambient_light_disabled, fog_disabled, shadows_disabled;
uniform vec3 grass : source_color = vec3(0.64, 0.66, 0.37);
uniform vec3 grass2 : source_color = vec3(0.53, 0.59, 0.32);
uniform vec3 earth : source_color = vec3(0.72, 0.53, 0.32);
uniform vec3 mud : source_color = vec3(0.57, 0.44, 0.31);
uniform vec3 ink : source_color = vec3(0.24, 0.15, 0.09);
uniform vec3 mist : source_color = vec3(0.90, 0.84, 0.68);
uniform vec3 day = vec3(1.0);     // the light of the hour
uniform vec3 bed : source_color = vec3(0.30, 0.38, 0.34);
uniform vec3 road : source_color = vec3(0.82, 0.72, 0.48);
uniform vec3 stream : source_color = vec3(0.25, 0.49, 0.53);
uniform vec3 sun = vec3(-0.70, 0.66, 0.16);
uniform float level = -100.0;     // of the water, metres
uniform float east = 1000.0;      // metres: beyond it the mist of the sea
uniform float turf = 2.75;        // above this height grows grass
uniform float haze = 0.0;         // 1 = a field (no turf) with mist beyond its edges too
uniform float clock = 0.0;        // seconds, for streams; stands still under reduced motion
uniform vec4 fog_ring = vec4(0.0);    // fog round the hero: x, z, clear radius in metres, strength
uniform vec4 lamp[6];              // lights in the dark (world/field.gd lamp()): x, z, radius in metres, strength
uniform int lamps = 0;
uniform vec3 lamplight = vec3(1.38, 1.02, 0.62);
varying vec3 v_at;
varying vec2 v_on;                // what this is: 0 ground, 1 road, 2 stream, 3 marsh, 4 trench, 5 sandbank, 6 wood, 7 reeds and grass, 8 trodden; metres in from its edge
varying vec2 v_run;               // metres along it, across it

// Clouds pass over the whole picture, and the picture is darker towards its corners: one light for ground, water and models.
float drift(vec2 p, float t) {   // 0 = under a cloud, 1 = in the sun
	p = p * 0.045 - vec2(t * 0.035, t * 0.012);
	float a = sin(p.x + 1.3 * sin(p.y * 0.9 + 0.4)) + sin(p.y * 1.25 + 1.1 * sin(p.x * 0.7 + 2.0)) + 0.45 * sin(p.x * 2.3 + p.y * 1.7);
	return smoothstep(-1.15, -0.45, a);
}

vec3 frame(vec3 c, vec2 uv, float away, vec3 air, vec3 hour) {   // away = metres from the camera
	c = mix(c, air * mix(vec3(1.0), hour, 0.8), 0.62 * smoothstep(74.0, 175.0, away));   // far things go into the air
	vec2 q = (uv - vec2(0.5, 0.52)) * vec2(1.0, 0.86);
	return c * mix(vec3(1.0), vec3(0.50, 0.52, 0.64), smoothstep(0.36, 0.82, length(q)));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5);
}

float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// short carved strokes, one in some of the cells
float dash(vec2 p, vec2 cell, float few, float thick) {
	vec2 i = floor(p / cell);
	vec2 f = p / cell - i - 0.5;
	float h = hash(i + 3.0);
	f.y += (h - 0.5) * 0.5 - 0.5 * f.x * f.x;
	return step(few, hash(i)) * step(abs(f.x), 0.2 + 0.2 * h) * step(abs(f.y) * cell.y, thick);
}

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_on = UV2;
	v_run = UV;
}

void fragment() {
	vec2 at = v_at.xz + haze * 2.6 * vec2(sin(v_at.z * 0.31) + 0.4 * sin(v_at.z * 0.83), sin(v_at.x * 0.27 + 1.0) + 0.4 * sin(v_at.x * 0.71));   // on a wide field the squares of the noise would show
	float n = soft(at * 0.16);
	float fine = soft(v_at.xz * 0.9);
	float h = v_at.y + (fine - 0.5) * 0.35;
	float on = floor(v_on.x + 0.5);
	float e = v_on.y;
	// a wash of two greens with a soft edge, then strokes of a dry brush along the lie of the land
	float wash = smoothstep(0.30, 0.74, 0.5 + 0.19 * sin(at.x * 0.083 + 1.9 * sin(at.y * 0.061)) + 0.15 * sin(at.y * 0.107 + 1.4 * sin(at.x * 0.047 + 2.0)) + 0.36 * (n - 0.5));
	vec3 c = mix(grass, grass2, wash * 0.9);
	vec2 comb = vec2(v_at.x * 0.62 + v_at.z * 0.35, v_at.z * 1.15 - v_at.x * 0.28 + 1.2 * sin(v_at.x * 0.17));
	float brush = soft(comb) * 0.68 + fine * 0.32;
	c *= mix(vec3(0.93, 0.95, 0.99), vec3(1.07, 1.05, 0.97), smoothstep(0.40, 0.60, brush));
	if (haze > 0.5) {   // a wide field: here and there the earth comes through
		c = mix(c, mix(earth, grass, 0.5), 0.55 * smoothstep(0.66, 0.84, soft(at * 0.075 + 31.0) + (brush - 0.5) * 0.3));
	}
	// tufts: short carved strokes on the grass, in drifts
	vec2 g = v_at.xz * vec2(1.1, 1.7);
	vec2 gf = fract(g) - 0.5;
	float tuft = step(0.70, hash(floor(g))) * step(abs(gf.x + gf.y * 0.5), 0.07) * step(abs(gf.y), 0.26) * step(0.5, n);
	c = mix(c, c * 0.80, tuft);
	// trodden earth: a path along the bank, as wide as the noise lets it
	float path = step(0.030 + 0.022 * fine, abs(v_at.y - turf - 0.435 - 0.05 * (n - 0.5)));
	c = mix(mix(earth, grass, 0.25), c, turf > 0.0 ? path : 1.0);
	// the cut edge of the turf, with an ink line under it
	float w = fwidth(h) * 1.3;
	c = mix(earth, c, step(turf, h));
	c = mix(c, ink, step(abs(h - turf + w), w) * step(0.0, turf));
	// the mud the tide lays bare: bands by height, creeks that wind down to the river, a shine at the water's edge
	vec3 m = mix(mud, mud * 0.68, 1.0 - step(level + 0.55, h));
	float creek = abs(soft(vec2(v_at.x * 0.34 + sin(v_at.z * 1.1) * 0.25, v_at.z * 0.10)) - 0.5);
	float below = 1.0 - step(level + 1.5, h);
	m = mix(m, mud * 0.52, step(creek, 0.022) * step(-90.0, level));
	m = mix(m, mix(mud, mist, 0.45), step(abs(creek - 0.034), 0.006) * step(-90.0, level));
	c = mix(c, m, below);
	c = mix(c, bed, 1.0 - step(level - 0.9, h));
	if (on > 0.5) {
		float line = max(fwidth(e), 0.02);
		float torn = (fine - 0.5) * 0.9 + (n - 0.5) * 0.8;   // no edge is a ruler's
		vec2 run = v_run;
		if (on < 1.5) {            // road: a worn verge, two ruts, stones
			e += torn * 0.7;
			if (e < 0.0) discard;
			c = mix(mix(earth, c, 0.62), road * 0.92, smoothstep(0.25, 0.95, e + (brush - 0.5) * 0.7));
			c = mix(c, road * 1.09, smoothstep(0.9, 2.2, e + torn));
			c *= 0.94 + 0.12 * soft(run * vec2(0.35, 2.6));
			float rut = abs(abs(run.y) - 1.05 - 0.12 * sin(run.x * 0.35));
			c = mix(c, earth * 0.86, 0.5 * step(rut, 0.16) * step(0.3, soft(run * vec2(0.5, 3.0))));
			c = mix(c, earth * 0.7, 0.7 * dash(run, vec2(3.1, 1.3), 0.86, 0.07));
		} else if (on < 2.5) {     // stream: earth, wet sand, an ink line, then water in two tones that runs
			e += torn * 0.35;
			if (e < -1.5) discard;
			vec3 sand = mix(road, mud, 0.35);
			c = mix(mix(earth, mud, 0.5), sand * 0.9, step(-0.75, e));
			float stir = 0.10 * sin(clock * 1.1 + run.x * 0.6);
			vec3 wet = mix(stream * 1.28, stream, step(0.9 + torn * 0.5, e));
			wet = mix(wet, stream * 0.84, step(2.3 + torn, e));
			vec2 q = vec2(run.x - clock * 1.5, run.y);
			wet = mix(wet, stream * 0.62, 0.75 * dash(q, vec2(5.3, 1.5), 0.62, 0.08));
			wet = mix(wet, vec3(0.92, 0.88, 0.74), 0.8 * dash(q + vec2(1.3, 0.42), vec2(4.1, 1.5), 0.64, 0.07));
			wet = mix(wet, vec3(0.92, 0.88, 0.74), 0.85 * step(abs(e - 0.28 - stir), 0.07) * step(0.35, fract(run.x * 0.21 + n)));
			c = mix(c, wet, step(0.0, e));
			c = mix(c, ink, 0.75 * step(abs(e), line * 1.1));
		} else if (on < 3.5) {     // marsh: dark wet ground, pools that hold the sky
			e += torn * 1.3;
			if (e < 0.0) discard;
			c = mix(mix(mud, grass2, 0.35), mix(mud, grass2, 0.55) * 0.68, step(0.7, e));
			float pool = soft(v_at.xz * vec2(0.24, 0.42) + 9.0);
			float in_ = step(0.60, pool) * step(1.1, e);
			c = mix(c, ink, 0.5 * step(0.585, pool) * step(1.0, e));
			c = mix(c, mix(stream, bed, 0.35), in_);
			c = mix(c, vec3(0.85, 0.84, 0.70), 0.6 * in_ * dash(v_at.xz + vec2(clock * 0.15, 0.0), vec2(3.7, 1.2), 0.6, 0.06));
			c = mix(c, grass * 0.9, (1.0 - in_) * tuft);
		} else if (on < 4.5) {     // trench: two banks of thrown-up earth, a dark floor with duckboards
			c = mix(earth * 0.96, earth * 1.1, step(0.45, h));
			c = mix(c, earth * 0.7, dash(v_at.xz, vec2(1.7, 0.9), 0.7, 0.07));
			float floor_ = 1.0 - step(0.12, v_at.y) ;
			floor_ *= step(1.2, e);
			c = mix(c, ink * 1.25, floor_);
			c = mix(c, earth * 0.62, floor_ * step(0.62, fract(run.x * 0.8)) * step(abs(run.y), 0.95));
		} else if (on < 5.5) {     // a bank of sand in the river
			c = mix(road * 0.84, road, step(0.16 + torn * 0.1, v_at.y - max(level, -5.0)));
			c = mix(c, earth, 0.6 * dash(v_at.xz, vec2(4.3, 1.1), 0.7, 0.06));
			c = mix(c, vec3(0.97, 0.94, 0.84), step(abs(v_at.y - max(level, -5.0) - 0.05 - 0.02 * sin(clock * 1.2 + v_at.x)), 0.035));
		} else if (on < 6.5) {     // under the trees: cool shade, fallen leaves
			e += torn * 2.0;
			if (e < 0.0) discard;
			c = mix(grass2 * 0.86, mix(grass2, bed, 0.35) * 0.66, step(0.8, e));
			c = mix(c, mix(earth, road, 0.4), 0.75 * step(0.86, hash(floor(v_at.xz * 1.6))) * step(length(fract(v_at.xz * 1.6) - 0.5), 0.17));
			c = mix(c, c * 0.72, tuft);
		} else if (on < 7.5) {     // where reeds and tall grass stand
			e += torn * 1.6;
			if (e < 0.0) discard;
			c = mix(grass2 * 0.92, grass2 * 0.74, step(0.6, e));
			c = mix(c, grass2 * 0.5, 0.8 * step(0.45, hash(floor(v_at.xz * vec2(1.6, 1.0)))) * step(abs(fract(v_at.x * 1.6) - 0.5), 0.10));
		} else {                   // bare, trodden: round the foot of rocks, huts and big trees
			e += torn * 0.5;
			if (e < 0.0) discard;
			c = mix(c, mix(earth, c, 0.25) * 0.94, 0.85 * smoothstep(0.1, 1.3, e + (brush - 0.5) * 0.9));
		}
	}
	vec3 nrm = normalize(cross(dFdy(v_at), dFdx(v_at)));
	if (nrm.y < 0.0) {
		nrm = -nrm;
	}
	vec2 tilt = nrm.xz / max(nrm.y, 0.2);
	if (on < 0.5 && haze > 0.5) tilt = -v_run;   // a field brings its own smooth slope (world/land.gd)
	if (haze > 0.5) {   // low swells in the light only: everybody still stands on flat ground
		tilt += 0.30 * vec2(cos(v_at.x * 0.115 + 1.4 * sin(v_at.z * 0.07)), 0.8 * cos(v_at.z * 0.14 + 1.1 * sin(v_at.x * 0.06 + 1.0)));
	}
	float d = dot(normalize(vec3(tilt.x, 1.0, tilt.y)), normalize(sun)) + (brush - 0.5) * 0.10;
	c *= mix(vec3(0.58, 0.64, 0.74), vec3(0.96, 0.95, 0.93), smoothstep(0.36, 0.62, d));
	c *= mix(vec3(1.0), vec3(1.20, 1.10, 0.86), smoothstep(0.64, 0.86, d));
	// morning mist over the land behind: it takes the far bank in two flat steps, as a printer would
	float far = max(-v_at.z, v_at.x - east) + (n - 0.5) * 5.0 - 1.0;
	c = mix(c, mist, (0.18 * step(0.0, far) + 0.2 * step(9.0, far) + 0.22 * step(30.0, far) + 0.2 * step(60.0, far)) * max(step(0.0, turf), haze));
	float glow = 0.0;                 // it fades outwards, with one torn step like a second printing
	for (int i = 0; i < lamps; i++) {
		float q = distance(v_at.xz, lamp[i].xy) / lamp[i].z + (n - 0.5) * 0.14 + (fine - 0.5) * 0.05;
		glow = max(glow, lamp[i].w * (0.85 * smoothstep(1.05, 0.15, q) + 0.15 * step(q, 0.62)));
	}
	c *= mix(day, max(day, lamplight), glow);
	c *= mix(vec3(0.56, 0.62, 0.80), vec3(1.0), max(max(drift(v_at.xz, clock), glow), 1.7 - day.g * 1.7));
	// fog: the same flat steps, all round him
	float out_ = distance(v_at.xz, fog_ring.xy) - fog_ring.z + (n - 0.5) * 6.0;
	c = mix(c, mist * mix(vec3(1.0), day, 0.7), (1.0 - 0.8 * glow) * fog_ring.w * (0.22 * step(0.0, out_) + 0.22 * step(6.0, out_) + 0.2 * step(13.0, out_) + 0.16 * step(21.0, out_)));
	ALBEDO = frame(c, SCREEN_UV, -VERTEX.z, mist, day);
}
