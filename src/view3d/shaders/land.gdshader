shader_type spatial;
// Banks and fields, painted like gouache on rough paper: broad washes laid over each other with the dry edge a brush
// leaves, tufts of carved strokes, long cool shadows, a wet edge that follows the water. The same program paints what lies on a field (world/field.gd): roads, streams, marsh, trenches, the floor of a wood.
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
uniform sampler2D brush : filter_linear_mipmap, repeat_enable, hint_default_white;   // paint.gd: washes, dry strokes, grain, dabs
uniform vec3 sun_tone = vec3(1.14, 1.08, 0.91);    // world/light.gd: what sunlight and shade make of a colour
uniform vec3 shade_tone = vec3(0.50, 0.57, 0.78);
uniform sampler2D still_map : filter_linear, repeat_disable, hint_default_transparent;   // what stands between here and the sun
uniform vec4 still_u = vec4(0.0);
uniform vec4 still_v = vec4(0.0);
uniform vec2 clouds = vec2(0.0);   // how far their shadows have drifted, how dark they are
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
varying vec2 v_on;                // what this is: 0 ground, 1 road, 2 stream, 3 marsh, 4 trench, 5 sandbank, 6 wood, 7 reeds and grass, 8 trodden, 9-12 a rice field (waste, dry, green, ripe); metres in from its edge
varying vec2 v_run;               // metres along it, across it

// One light for ground, water and models (the same lines in land, toon and water): shade of what stands still, clouds that
// pass round the hero and never over him, far things that go into the air, a picture that is quieter towards its corners.
float cast_at(vec3 p) {            // 0 in the sun .. 1 in the shade
	vec2 a = vec2(dot(still_u, vec4(p, 1.0)), dot(still_v, vec4(p, 1.0)));
	vec2 r = vec2(length(still_u.xyz), length(still_v.xyz)) * 0.26;
	return (texture(still_map, a + r * vec2(0.9, 0.4)).a + texture(still_map, a + r * vec2(-0.8, 0.6)).a + texture(still_map, a - r * vec2(0.1, 1.0)).a) / 3.0;
}

float cloud_at(vec2 p, float torn) {
	float n = textureLod(brush, p / 230.0 + vec2(-clouds.x, clouds.x * 0.3), 2.0).r + torn;
	return clouds.y * smoothstep(0.50, 0.60, n) * mix(0.10, 1.0, smoothstep(14.0, 42.0, distance(p, fog_ring.xy)));
}

vec3 frame(vec3 c, vec2 uv, float away, vec3 air, vec3 hour) {   // away = metres from the camera
	c = mix(c, air * mix(vec3(1.0), hour, 0.8), 0.66 * smoothstep(70.0, 170.0, away));
	vec2 q = (uv - vec2(0.5, 0.50)) * vec2(1.0, 0.86);
	return c * mix(vec3(1.0), vec3(0.58, 0.61, 0.74), smoothstep(0.34, 0.80, length(q)));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5);
}

// short carved strokes, one in some of the cells
float dash(vec2 p, vec2 cell, float few, float thick) {
	vec2 i = floor(p / cell);
	vec2 f = p / cell - i - 0.5;
	float h = hash(i + 3.0);
	f.y += (h - 0.5) * 0.5 - 0.5 * f.x * f.x;
	return step(few, hash(i)) * step(abs(f.x), 0.2 + 0.2 * h) * step(abs(f.y) * cell.y, thick);
}

// grass as the wood blocks of Dong Ho cut it: three blades out of one root, in some of the cells
float tuft(vec2 p, vec2 cell, float few, float salt) {
	vec2 i = floor(p / cell);
	float h = hash(i + salt);
	vec2 f = p - (i + vec2(0.25 + 0.5 * h, 0.75)) * cell;
	float tall = (0.62 + 0.42 * fract(h * 7.0)) * step(few, hash(i + salt + 5.0));
	float up = clamp(-f.y / max(tall, 0.01), 0.0, 1.0);
	float open = 0.05 + 0.34 * up;
	float blade = clamp(floor(f.x / open + 0.5), -1.0, 1.0);
	return step(0.01, tall) * step(-f.y, tall) * step(0.0, -f.y) * step(abs(f.x - blade * open), 0.085 * (1.0 - up) + 0.014);
}

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_on = UV2;
	v_run = UV;
}

void fragment() {
	vec4 wide = texture(brush, v_at.xz / 92.0);              // where the light lies, where a wash ends
	vec4 near = texture(brush, v_at.xz / vec2(17.0, 11.0));  // strokes across the picture, as the hand went
	vec4 thin = texture(brush, v_at.xz * 0.19 + 0.37);
	float n = clamp(0.5 + (wide.r - 0.5) * 1.5, 0.0, 1.0);
	float fine = near.a;
	float dry = near.g - 0.5;
	float h = v_at.y + (fine - 0.5) * 0.35;
	float on = floor(v_on.x + 0.5);
	float e = v_on.y;
	// three washes, each thin enough to show the one below; where a wash ends its colour has gathered in a fine line
	float w1 = n + dry * 0.30 + (fine - 0.5) * 0.10 - 0.50;
	float w2 = wide.a * 0.7 + near.r * 0.5 + dry * 0.34 - 0.74;
	vec3 c = mix(grass, grass2, 0.68 * smoothstep(-0.04, 0.06, w1));
	c *= 1.0 - 0.07 * smoothstep(0.045, 0.0, abs(w1 - 0.02));
	c = mix(c, mix(grass, earth, 0.55) * 1.04, haze * 0.42 * smoothstep(0.0, 0.14, w2));
	// strokes one can count: the brush was full here and dry there
	c *= 1.0 + 0.06 * dry + 0.10 * (smoothstep(0.50, 0.56, near.g * 0.35 + thin.g * 0.40 + near.a * 0.25) - 0.5) * smoothstep(0.38, 0.58, near.r);
	c = mix(c, mix(grass, mist, 0.30), 0.42 * smoothstep(0.66, 0.70, fine * 0.75 + near.g * 0.25) * smoothstep(0.62, 0.44, n));
	// tufts in drifts: dark ones where the grass is deep, pale ones where the sun lies, here and there a flower
	float drift = smoothstep(0.50, 0.60, near.r * 0.55 + n * 0.45);
	float dark = tuft(v_at.xz, vec2(1.75, 1.3), 0.999 - 0.13 * drift, 0.0);
	float pale = tuft(v_at.xz + 0.6, vec2(1.9, 1.5), 0.995 - 0.13 * smoothstep(0.52, 0.60, wide.a), 11.0);
	vec3 deep = mix(grass2 * 0.52, ink, 0.18);
	float tuft_ = dark;
	c = mix(c, deep, 0.45 * dark);
	c = mix(c, mix(grass, mist, 0.42), 0.50 * pale);
	vec2 cell = floor(v_at.xz / 1.3);
	vec2 bud = fract(v_at.xz / 1.3) - 0.5 - 0.25 * vec2(hash(cell + 2.0) - 0.5, hash(cell + 4.0) - 0.5);
	c = mix(c, mix(mist, vec3(1.0, 0.93, 0.80), 0.6), haze * step(length(bud), 0.085) * step(0.90, hash(cell)) * step(0.58, wide.a));
	// trodden earth: a path along the bank, as wide as the noise lets it
	float path = step(0.030 + 0.022 * fine, abs(v_at.y - turf - 0.435 - 0.05 * (n - 0.5)));
	c = mix(mix(earth, grass, 0.25), c, turf > 0.0 ? path : 1.0);
	// the cut edge of the turf, with an ink line under it
	float w = fwidth(h) * 1.3;
	float lip_ = h + 0.34 * (thin.a - 0.5) + 0.30 * (texture(brush, v_at.xz * vec2(0.5, 0.07)).a - 0.5);   // blades of grass hang over it
	float under = turf - lip_;
	vec3 wall = mix(earth * vec3(1.06, 1.02, 0.96), mix(earth, mud, 0.60) * 0.86, smoothstep(0.5, 2.2, under + 0.6 * (near.g - 0.5)));   // drier above, wet and dark below
	wall *= (1.0 + 0.42 * (texture(brush, vec2(v_at.x / 11.0, v_at.y * 0.21 + v_at.x * 0.004)).g - 0.5)) * mix(0.62, 1.0, smoothstep(0.05, 0.50, under));
	c = mix(wall, c, step(under, 0.0));
	c = mix(c, mix(ink, grass2 * 0.5, 0.55), step(abs(under - w), w) * step(0.0, turf));
	// the mud the tide lays bare: bands by height, creeks that wind down to the river, a shine at the water's edge
	vec3 m = mix(mud, mud * 0.68, 1.0 - step(level + 0.55, h)) * (1.0 + 0.2 * dry);
	float creek = abs(texture(brush, vec2(v_at.x * 0.05 + sin(v_at.z * 1.1) * 0.03, v_at.z * 0.016)).r - 0.5);
	float below = 1.0 - step(level + 1.5, h);
	m = mix(m, mud * 0.52, step(creek, 0.022) * step(-90.0, level));
	m = mix(m, mix(mud, mist, 0.45), step(abs(creek - 0.034), 0.006) * step(-90.0, level));
	c = mix(c, m, below);
	c = mix(c, bed, 1.0 - step(level - 0.9, h));
	float glint = 0.0;                // light that is added after the shade: the sky in still water
	float cool = 0.0;                 // shade that an edge throws on what lies lower beside it
	// which way is inwards from the edge: so a bank knows whether it looks at us, or at the sun
	vec2 ax = dFdx(v_at.xz), ay = dFdy(v_at.xz);
	vec2 in_to = vec2(dFdx(e) * ay.y - dFdy(e) * ax.y, dFdy(e) * ax.x - dFdx(e) * ay.x) * sign(ax.x * ay.y - ax.y * ay.x);
	in_to /= max(length(in_to), 1e-6);
	float from_sun = smoothstep(0.1, 0.8, dot(in_to, -normalize(sun.xz)));
	if (on > 0.5) {
		float line = max(fwidth(e), 0.02);
		float torn = (fine - 0.5) * 1.1 + (n - 0.5) * 0.6 + dry * 0.9;   // no edge is a ruler's: the brush ran dry
		vec2 run = v_run;
		if (on < 1.5) {            // road: strokes along it, a worn verge, two ruts, stones
			vec4 way = texture(brush, run / vec2(19.0, 7.5));
			float pull = way.g - 0.5;
			e += torn * 0.55 + pull * 0.9;
			e += 0.55 * (texture(brush, v_at.xz * vec2(0.46, 0.16)).a - 0.5);   // blades of grass reach over its edge
			if (e < 0.0) discard;
			cool = 0.55 * from_sun * smoothstep(0.55, 0.25, e);
			c = mix(mix(earth, c, 0.50), road, smoothstep(0.35, 0.60, e));
			c *= 1.0 - 0.10 * step(e, 0.16);
			c = mix(c, mix(road, mist, 0.34), 0.85 * smoothstep(1.3, 1.8, e + torn + pull * 2.0));
			c *= 1.0 + 0.20 * pull;
			float rut = abs(abs(run.y) - 1.05 - 0.12 * sin(run.x * 0.35));
			c *= 1.0 - 0.17 * smoothstep(0.30, 0.12, rut + 0.30 * pull) * smoothstep(0.38, 0.56, way.r);
			c = mix(c, earth * 0.62, 0.55 * dash(run, vec2(3.7, 1.3), 0.90, 0.05));
		} else if (on < 2.5) {     // stream: turf that hangs over a cut bank, wet sand, then water with the wave lines of the prints
			torn = (n - 0.5) * 0.9 + (wide.a - 0.5) * 0.8;   // the line of a bank is long and quiet
			e += torn * 0.5 + 0.10 * sin(run.x * 0.9) + 0.06 * dry;
			float face = mix(0.30, 1.55, smoothstep(-0.35, 0.85, in_to.y));   // of the far bank one sees the whole cut, of the near one only the lip
			float lip = e + face + (fine - 0.5) * 0.75 + 0.25 * (thin.a - 0.5);
			if (lip < 0.0) discard;
			float low = clamp((e + face) / face, 0.0, 1.0);          // 0 under the turf .. 1 at the water
			vec3 cut = mix(mix(earth, mud, 0.35), mud * 0.74, low) * (1.0 + 0.5 * (texture(brush, vec2(run.x / 9.0, low * 0.45)).g - 0.5));
			cut *= mix(0.80, 1.16, 0.5 + 0.5 * dot(in_to, normalize(sun.xz)));
			cut = mix(cut, grass2 * 0.55, smoothstep(0.34, 0.14, lip));
			c = mix(cut, mix(road, mud, 0.25), smoothstep(0.74, 0.80, low + dry * 0.25) * step(0.6, face));
			float stir = 0.10 * sin(clock * 1.1 + run.x * 0.6);
			vec2 q = vec2(run.x - clock * 1.5, run.y);
			vec4 sway = texture(brush, q / vec2(23.0, 6.0));
			vec3 wet = mix(mix(stream, mix(road, mist, 0.5), 0.26), stream, smoothstep(0.4, 1.0, e + torn * 0.5));
			wet = mix(wet, stream * 0.78, smoothstep(0.0, 0.25, e - 1.9 - torn));
			wet = mix(wet, mix(stream, grass2, 0.55) * 0.66, 0.75 * smoothstep(1.35, 0.5, e + 0.9 * (sway.g - 0.5)) * smoothstep(0.1, 0.8, in_to.y));   // the far bank stands on its head in it
			wet *= 1.0 + 0.30 * (sway.g - 0.5);
			float wave = abs(fract(run.y * 0.55 + 0.26 * sin(q.x * 0.42) + sway.r * 0.4) - 0.5);
			wet = mix(wet, vec3(0.94, 0.91, 0.80), 0.55 * smoothstep(0.05, 0.03, wave) * smoothstep(0.52, 0.60, texture(brush, q / vec2(40.0, 9.0) + 0.3).r) * step(0.5, e));
			wet = mix(wet, vec3(0.94, 0.91, 0.80), 0.75 * step(abs(e - 0.28 - stir), 0.06) * step(0.35, fract(run.x * 0.21 + n)));
			c = mix(c, wet, step(0.0, e));
			c = mix(c, ink, 0.55 * step(abs(e), line));
			cool = 0.8 * from_sun * smoothstep(1.15, 0.65, e + dry * 0.5) * step(-0.05, e);
			glint = 0.17 * step(0.6, e) * smoothstep(0.60, 0.68, sway.r * 0.6 + wide.a * 0.4 + 0.25 * (sway.g - 0.5));   // the sky lies on it in patches
		} else if (on < 3.5) {     // marsh: dark wet ground, pools that hold the sky
			e += torn * 1.3;
			if (e < 0.0) discard;
			float pool = texture(brush, v_at.xz * vec2(0.019, 0.034) + 0.4).r + dry * 0.04 + (fine - 0.5) * 0.05;
			pool += 0.10 * smoothstep(1.5, 4.5, e) - 0.05;     // wetter towards its middle
			float in_ = smoothstep(0.555, 0.565, pool) * step(0.9, e);
			c = mix(c, mix(mix(mud, grass2, 0.72), mix(mud, grass2, 0.42) * 0.80, smoothstep(0.46, 0.55, pool)), smoothstep(0.0, 1.1, e)) * (1.0 + 0.2 * dry);
			vec3 wet = mix(mix(stream, mix(mud, mist, 0.3), 0.40), mix(stream, bed, 0.30), smoothstep(0.57, 0.66, pool)) * (1.0 + 0.3 * dry);
			vec2 pad = v_at.xz / vec2(1.05, 0.85);               // leaves of water lilies, in families
			vec2 at = floor(pad);
			float leaf = length(fract(pad) - 0.5 - 0.35 * (vec2(hash(at), hash(at + 7.0)) - 0.5)) - 0.16 - 0.16 * hash(at + 3.0);
			leaf = smoothstep(0.02, -0.02, leaf) * step(0.60, near.r * 0.6 + wide.a * 0.4 + 0.10 * hash(at + 5.0)) * step(0.585, pool);
			wet = mix(wet, mix(stream, mist, 0.7), 0.5 * dash(v_at.xz + vec2(clock * 0.15, 0.0), vec2(3.7, 1.2), 0.6, 0.06));
			wet = mix(wet, mix(grass, grass2, hash(at + 1.0)) * vec3(0.92, 1.05, 0.9), leaf);
			c = mix(c, mix(mud, road, 0.25), 0.55 * smoothstep(0.535, 0.55, pool) * step(0.9, e));
			c = mix(c, wet, in_);
			c = mix(c, deep, 0.7 * (1.0 - in_) * tuft_);
			glint = 0.16 * in_ * (1.0 - leaf) * smoothstep(0.60, 0.64, near.r);
		} else if (on < 4.5) {     // trench: two banks of thrown-up earth, a dark floor with duckboards
			e += torn * 0.45;
			if (e < 0.05) discard;
			float clod = texture(brush, v_at.xz / vec2(5.0, 4.0)).a;
			c = mix(c, mix(earth * 0.86, mix(earth, road, 0.45), smoothstep(0.42, 0.62, clod)), smoothstep(0.10, 0.75, e + 0.5 * (thin.a - 0.5))) * (1.0 + 0.25 * dry);
			float floor_ = (1.0 - smoothstep(0.12, 0.34, v_at.y + 0.06 * (fine - 0.5))) * step(1.2, e);
			c = mix(c, mix(ink, mud, 0.42) * (1.0 + 0.3 * dry), floor_);
			float plank = step(abs(run.y), 0.62) * step(0.05, abs(abs(run.y) - 0.21)) * step(0.035, abs(fract(run.x * 0.23 + 0.37 * step(0.21, run.y)) - 0.5));   // boards laid lengthwise where men walk
			c = mix(c, mix(earth, road, 0.25) * (0.72 + 0.5 * (texture(brush, run.yx / vec2(1.6, 9.0)).g - 0.5)), floor_ * plank * step(0.30, clod));
			cool = 0.9 * from_sun * floor_;
		} else if (on < 5.5) {     // a bank of sand in the river
			c = mix(road * 0.84, road, step(0.16 + torn * 0.1, v_at.y - max(level, -5.0))) * (1.0 + 0.16 * dry);
			c = mix(c, earth, 0.6 * dash(v_at.xz, vec2(4.3, 1.1), 0.7, 0.06));
			c = mix(c, vec3(0.97, 0.94, 0.84), step(abs(v_at.y - max(level, -5.0) - 0.05 - 0.02 * sin(clock * 1.2 + v_at.x)), 0.035));
		} else if (on < 6.5) {     // under the trees: cool shade, fallen leaves
			e += torn * 2.0;
			if (e < 0.0) discard;
			c = mix(c, mix(grass2, bed, 0.35) * 0.74 * (1.0 + 0.2 * dry), 0.45 + 0.5 * smoothstep(0.6, 1.0, e));
			c = mix(c, mix(earth, road, 0.4), 0.6 * step(0.88, hash(floor(v_at.xz * 1.6))) * step(length(fract(v_at.xz * 1.6) - 0.5), 0.15));
		} else if (on < 7.5) {     // where reeds and tall grass stand
			e += torn * 1.6;
			if (e < 0.0) discard;
			c = mix(c, grass2 * 0.76 * (1.0 + 0.2 * dry), 0.5 + 0.45 * smoothstep(0.4, 0.8, e));
			c = mix(c, deep, 0.7 * tuft(v_at.xz + 0.3, vec2(0.9, 0.8), 0.4, 21.0));
		} else if (on > 8.5) {     // a rice field: mud banks with grass on them, and what the season left between
			int stage = int(on) - 9;
			float edge = e + (fine - 0.5) * 0.22 + (wide.a - 0.5) * 0.30;
			if (edge < 0.05) discard;
			float row = run.y / 0.78 + 0.10 * sin(run.x * 1.3 + 4.0 * wide.r);      // planted in rows, by hand: never quite straight
			float comb = abs(fract(row) - 0.5);
			float near_row = smoothstep(0.34, 0.16, comb + 0.30 * (near.g - 0.5));
			float wash_ = texture(brush, v_at.xz / 31.0 + 0.2).r + dry * 0.12;
			vec3 f;
			if (stage == 0) {          // left alone: dark mud, a little old water, weeds
				f = mix(mix(mud, earth, 0.45), mix(mud, grass2, 0.60), smoothstep(0.42, 0.56, wash_)) * (1.0 + 0.3 * dry);
				float pool = step(0.60, wash_ + 0.10 * (fine - 0.5));
				f = mix(f, mix(stream, mist, 0.45), pool);
				f = mix(f, deep, 0.7 * (1.0 - pool) * tuft(v_at.xz + 0.3, vec2(0.95, 0.8), 0.45, 21.0));
			} else if (stage == 1) {   // dry: pale clods, cracks between them
				f = mix(earth, road, 0.50 + 0.9 * (wash_ - 0.5)) * (1.0 + 0.22 * dry);
				vec2 g = v_at.xz / 1.15 + 0.5 * (vec2(near.r, thin.r) - 0.5);
				vec2 id = floor(g);
				float d1 = 9.0, d2 = 9.0;
				for (int i = 0; i < 9; i++) {
					vec2 o = vec2(float(i % 3) - 1.0, float(i / 3) - 1.0);
					float r = length(g - id - o - vec2(hash(id + o), hash(id + o + 9.0)));
					if (r < d1) { d2 = d1; d1 = r; } else if (r < d2) { d2 = r; }
				}
				f = mix(f, mix(ink, earth, 0.45), 0.80 * smoothstep(0.11, 0.05, d2 - d1));
			} else if (stage == 2) {   // green: still water with the sky in it between the rows
				vec3 young = mix(vec3(0.44, 0.66, 0.20), grass, 0.35);
				f = mix(mix(stream, mist, 0.30), mix(stream, young, 0.50), smoothstep(0.36, 0.62, wash_)) * (1.0 + 0.12 * dry);
				f = mix(f, mix(young, stream, 0.25) * 0.72, 0.80 * near_row);      // the rows, mirrored
				f = mix(f, young * (1.06 + 0.4 * (thin.a - 0.5)), 0.80 * tuft(vec2(run.x + 0.4 * floor(row), fract(row)), vec2(0.70, 1.0), 0.12, floor(row) * 3.0));
				glint = 0.16 * (1.0 - near_row) * smoothstep(0.58, 0.66, near.r + 0.25 * (wash_ - 0.5)) * step(1.35, e);
			} else {                   // ripe: ears close together, gold, darker where one looks between the rows
				vec3 gold = mix(vec3(0.88, 0.66, 0.22), road, 0.18);
				f = gold * mix(1.08, 0.80, smoothstep(0.42, 0.60, wash_)) * (1.0 + 0.30 * dry);
				f = mix(f, mix(gold * 0.55, grass2 * 0.7, 0.35), 0.75 * smoothstep(0.26, 0.42, comb + 0.25 * (near.g - 0.5)));
				f = mix(f, vec3(1.0, 0.86, 0.46), 0.75 * step(0.66, thin.a + 0.12 * (near.g - 0.5)) * near_row);
			}
			vec3 bank = mix(mix(earth, mud, 0.30), mix(grass, grass2, 0.4), smoothstep(0.44, 0.56, fine * 0.55 + near.r * 0.45 + 0.04)) * (1.0 + 0.25 * dry);
			bank = mix(bank, mix(road, mist, 0.15), 0.70 * smoothstep(0.20, 0.13, abs(edge - 0.56 + 0.15 * dry)) * smoothstep(0.30, 0.42, near.r));   // where people walk
			bank = mix(bank, mud * 0.62, smoothstep(0.82, 0.96, edge));
			bank = mix(bank, mix(c, deep, 0.35), smoothstep(0.24, 0.10, edge));
			float inside = smoothstep(1.0, 1.05, edge);
			c = mix(bank, f, inside);
			c = mix(c, ink, 0.45 * smoothstep(0.07, 0.03, abs(edge - 1.0)));
			cool = from_sun * inside * smoothstep(1.62, 1.35, edge + dry * 0.3);
			glint *= inside;
		} else {                   // bare, trodden: round the foot of rocks, huts and big trees
			e += torn * 1.1;
			if (e < 0.0) discard;
			c = mix(mix(earth, c, 0.55), mix(earth, road, 0.35), smoothstep(0.2, 0.9, e)) * (1.0 + 0.2 * dry);
			c = mix(c, earth * 0.66, 0.6 * dash(v_at.xz, vec2(2.3, 1.2), 0.84, 0.05));
		}
	}
	c *= 1.0 + 0.11 * (thin.b - 0.5);        // the paper under it
	vec3 nrm = normalize(cross(dFdy(v_at), dFdx(v_at)));
	if (nrm.y < 0.0) {
		nrm = -nrm;
	}
	vec2 tilt = nrm.xz / max(nrm.y, 0.2);
	if (on < 0.5 && haze > 0.5) tilt = -v_run;   // a field brings its own smooth slope (world/land.gd)
	if (haze > 0.5) {   // low swells in the light only: everybody still stands on flat ground
		tilt += 0.20 * vec2(cos(v_at.x * 0.085 + 1.4 * sin(v_at.z * 0.07)), 0.8 * cos(v_at.z * 0.11 + 1.1 * sin(v_at.x * 0.06 + 1.0)));
	}
	float d = dot(normalize(vec3(tilt.x, 1.0, tilt.y)), normalize(sun)) + dry * 0.16;
	float glow = 0.0;                 // round a lamp it fades outwards, with one torn step like a second printing
	for (int i = 0; i < lamps; i++) {
		float q = distance(v_at.xz, lamp[i].xy) / lamp[i].z + (n - 0.5) * 0.12 + dry * 0.10;
		glow = max(glow, lamp[i].w * (0.85 * smoothstep(1.05, 0.15, q) + 0.15 * smoothstep(0.66, 0.60, q)));
	}
	// light: warm where it falls, long cool shadows with the edge of a brush, a cloud over part of the field
	float cast = smoothstep(0.24, 0.62, cast_at(v_at + vec3(dry * 1.1, 0.0, (fine - 0.5) * 0.7)) + dry * 0.25);
	float shade = max(max(max(cast, cool * 0.85) * 0.94, 0.80 * cloud_at(v_at.xz, dry * 0.06)), 0.55 * (1.0 - smoothstep(0.36, 0.60, d))) * (1.0 - glow);
	c *= mix(sun_tone * mix(0.90, 1.04, smoothstep(0.58, 0.84, d)), shade_tone * vec3(0.94, 1.03, 1.0), shade);   // on grass the shade is a little greener
	c += glint * (1.0 - 0.75 * shade) * mix(mist, vec3(1.0), 0.5);
	c *= mix(day, max(day, lamplight), glow);
	// morning mist over the far bank and the mouth of the river
	float far = max(-v_at.z, v_at.x - east) + (n - 0.5) * 5.0 + dry * 4.0;
	c = mix(c, mist * mix(vec3(1.0), day, 0.8), 0.50 * smoothstep(0.0, 62.0, far) * max(step(0.0, turf), haze));
	// fog, all round him
	float out_ = distance(v_at.xz, fog_ring.xy) - fog_ring.z + (n - 0.5) * 7.0 + dry * 3.0;
	c = mix(c, mist * mix(vec3(1.0), day, 0.7), (1.0 - 0.8 * glow) * fog_ring.w * 0.8 * smoothstep(-3.0, 25.0, out_));
	ALBEDO = frame(c, SCREEN_UV, -VERTEX.z, mist, day);
}
