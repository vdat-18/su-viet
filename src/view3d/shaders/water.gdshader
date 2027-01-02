shader_type spatial;
// The river, painted like a gouache: a deep wash that gets pale over the shallows and under the far sky, long swells whose
// crests catch the light, drifts of the old wave pattern (thủy ba: scales of arcs, as on robes and porcelain), drifts of glitter towards the sun, a hem of foam.
// One mesh, two sheets (world/water.gd builds it): the surface, which moves with the tide, and a skin on the banks
// (UV2.y = 1) that shows the wet mud the tide leaves behind. UV2.x = height of the ground in metres.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, ambient_light_disabled, fog_disabled, shadows_disabled;
uniform vec3 day = vec3(1.0);   // the light of the hour (world/land.gd)
uniform vec3 deep : source_color = vec3(0.125, 0.345, 0.455);
uniform vec3 mid : source_color = vec3(0.215, 0.465, 0.515);
uniform vec3 shallow : source_color = vec3(0.47, 0.62, 0.52);
uniform vec3 silt : source_color = vec3(0.62, 0.56, 0.38);   // the red-brown load of the river, seen when it runs low
uniform vec3 foam : source_color = vec3(0.97, 0.94, 0.84);
uniform vec3 ink : source_color = vec3(0.09, 0.22, 0.29);
uniform vec3 mud : source_color = vec3(0.27, 0.19, 0.135);
uniform float flow = 0.0;    // metres the water has run (east +): world/water.gd counts it from the tide
uniform float clock = 0.0;   // seconds; stands still under reduced motion
uniform float race = 0.0;    // how hard the tide runs, 0..1
uniform float wet = -100.0;  // the height to which the banks are still wet
uniform float flood = 0.0;   // 1 = it comes over fields that are flat in the model: hollows fill first (world/water.gd)
uniform float swell = 0.25;   // 0 = a pond, 0.25 a river, 1 the open sea (scene.water.swell)
uniform float gleam = 1.0;    // how much of the sun lies on it: little under rain
uniform float rich = 1.0;    // 0 = low effects: no glints, no current lines
uniform vec4 fog_ring = vec4(0.0);   // fog round the hero: x, z, clear radius in metres, strength (world/field.gd)
uniform vec3 mist : source_color = vec3(0.90, 0.84, 0.68);
uniform vec3 sun_tone = vec3(1.14, 1.08, 0.91);    // world/light.gd: what sunlight and shade make of a colour
uniform vec3 shade_tone = vec3(0.50, 0.57, 0.78);
uniform sampler2D still_map : filter_linear, repeat_disable, hint_default_transparent;   // what stands between here and the sun
uniform vec4 still_u = vec4(0.0);
uniform vec4 still_v = vec4(0.0);
uniform vec2 clouds = vec2(0.0);   // how far their shadows have drifted, how dark they are
uniform sampler2D brush : filter_linear_mipmap, repeat_enable, hint_default_white;   // paint.gd
uniform vec4 lamp[6];              // lights in the dark (world/field.gd lamp()): x, z, radius in metres, strength
uniform int lamps = 0;
uniform vec3 lamplight = vec3(1.62, 1.12, 0.60);
varying vec3 v_at;
varying vec2 v_ground;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

// One light for ground, water and models (the same lines in land, toon and water): shade of what stands still, clouds that
// pass round the hero and never over him, far things that go into the air, a picture that is quieter towards its corners.
float cast_at(vec3 p) {            // 0 in the sun .. 1 in the shade
	vec2 a = vec2(dot(still_u, vec4(p, 1.0)), dot(still_v, vec4(p, 1.0)));
	vec2 r = vec2(length(still_u.xyz), length(still_v.xyz)) * 0.26;
	return (texture(still_map, a + r * vec2(0.8, 0.5)).a + texture(still_map, a - r * vec2(0.8, 0.5)).a) * 0.5;   // one look fewer than on land: a sea fills the picture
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

// the wave pattern: rows of scales, each row in front of the next; every scale holds arcs one inside the other.
// Gives the line (1 = on it) and, in y, how near the top of its scale we are
vec2 scales(vec2 p, float r, float px) {
	float row = r * 0.52;
	float top = floor(p.y / row) + 2.0;
	for (int i = 0; i < 4; i++) {
		float j = top - float(i);
		vec2 f = vec2(p.x + r * mod(j, 2.0), p.y - j * row);
		f.x -= (floor(f.x / (2.0 * r)) + 0.5) * 2.0 * r;
		float q = length(f) / r;
		if (q < 1.0) {
			float ring = abs(fract(q * 3.4 + 0.08) - 0.5) * r / 3.4;        // metres from the nearest arc
			return vec2(1.0 - smoothstep(0.055, 0.055 + px, ring), q);
		}
	}
	return vec2(0.0);
}

void vertex() {
	v_ground = UV2;
	if (UV2.y > 0.5) {
		VERTEX.y = UV2.x + 0.05 - MODEL_MATRIX[3].y;
	}
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float px = fwidth(v_at.x);
	float level = MODEL_MATRIX[3].y;
	float depth = level - v_ground.x;
	if (flood > 0.5) {
		vec2 g = v_at.xz;
		float bed = 0.55 * sin(g.x * 0.17 + 1.6 * sin(g.y * 0.13)) * sin(g.y * 0.23 + 1.2 * sin(g.x * 0.11)) + 0.28 * sin(g.x * 0.41 + g.y * 0.23) * sin(g.y * 0.47 - g.x * 0.19);
		depth = (level - 0.42 * bed) * 4.5;
	}
	float wob = sin(v_at.x * 0.9 + clock * 1.3) * 0.5 + sin(v_at.x * 0.37 - clock * 0.8) * 0.5;
	// scallops of the foam, and the swash that runs up the bank and back
	float lobe = abs(sin(v_at.x * 1.05 + 0.6 * sin(v_at.x * 0.31)));
	float swash = 0.10 * sin(clock * 0.9 + v_at.x * 0.12);
	if (v_ground.y > 0.5) {
		// the skin: wet mud between the water and the mark of the last high tide, darkest at the water
		float h = -depth + swash * 0.5;
		float top = wet - level + 0.12 * wob + 0.1 * lobe;
		if (depth > 0.02 || h > top) {
			discard;
		}
		float dry = h / max(top, 0.3);
		vec2 q = v_at.xz;
		float line = step(0.86, fract(h * 2.1 + 0.25 * sin(q.x * 0.33) + 0.1 * sin(q.x * 1.3)));    // each pause of the falling water drew a line
		vec2 cell = floor(q / vec2(7.7, 1.1));
		vec2 f = q - (cell + 0.5) * vec2(7.7, 1.1);
		float salt = hash(cell);
		f.x += (salt - 0.5) * 2.0;
		float pool = step(0.70 + 0.3 * dry, salt) * step(length(f * vec2(0.18 + 0.25 * fract(salt * 7.0), 1.0)), 0.30);      // puddles that hold the sky
		vec3 c = mix(mud, mud * 0.6, line);
		c = mix(c, mix(mid, foam, 0.22), pool);
		ALBEDO = mix(c, foam, step(top - 0.09, h) * step(0.35, fract(q.x * 0.17 + wob * 0.1)) * 0.6);
		ALBEDO *= mix(vec3(1.0), day, 0.75);
		ALPHA = mix(0.78, 0.30, step(0.45, dry)) + 0.2 * max(pool, line * (1.0 - dry));
	} else {
		if (depth < -0.02) {
			discard;
		}
		// the bed is flat in the model but not in the picture: pools and shoals stay where they are, so that as the
		// water falls the dark pools shrink and the pale shoals come up
		vec2 p = v_at.xz - vec2(flow, 0.0);                            // `flow` starts again at 3640 m: whole turns of the sheet
		vec4 wide = texture(brush, v_at.xz / vec2(110.0, 70.0) + 0.13);
		vec4 near = texture(brush, p / vec2(26.0, 14.0) + vec2(0.0, clock * 0.006));
		float dry = near.g - 0.5;
		float shoal = (wide.r - 0.5) * mix(2.6, 1.6, swell);
		float d = depth - 1.25 * shoal * smoothstep(1.0, 2.2, depth) + 0.06 * wob + (near.a - 0.5) * 0.5 * smoothstep(0.5, 1.5, depth);
		float s1 = smoothstep(0.45, 0.75, d), s2 = smoothstep(1.0, 1.9, d), s3 = smoothstep(2.3, 3.7, d);
		vec3 c = mix(mix(shallow, silt, 0.35), mix(shallow, mid, 0.55 * smoothstep(1.4, 2.2, depth)), s1);
		c = mix(c, mid, s2);
		c = mix(c, deep, s3);
		c = mix(c, silt, 0.16 * (1.0 - smoothstep(-1.0, 1.2, level)));
		c *= mix(vec3(1.0), day, 0.4);        // the river keeps its blue, its foam and glints take all the gold
		vec3 lit = foam * day;
		// it lies under the sky: pale and quiet far off, full of its own colour at our feet
		float up = clamp(1.0 - SCREEN_UV.y, 0.0, 1.0);
		c = mix(c * vec3(0.86, 0.91, 0.97), mix(c, mist * day, 0.34), smoothstep(0.05, 1.05, up));
		float a = 0.62 + 0.16 * s1 + 0.12 * s2 + 0.03 * s3;
		// waves as the block cutters draw them: rows of low domes that meet in points, pale on the back, dark under the lip.
		// They come in sets with quiet water between them; `swell` makes them high and wide (the sea) or long and flat (a river)
		vec4 sets = texture(brush, p * vec2(0.0110, 0.022) + vec2(clock * 0.0015, -clock * 0.0045));
		float set_ = smoothstep(0.485, 0.66, sets.r + 0.10 * (near.a - 0.5)) * s2;
		float dome = abs(sin(p.x * mix(0.21, 0.36, swell) + p.y * 0.16 + 2.6 * sets.a));
		float gap = mix(3.1, 5.2, swell);
		float ph = (p.y + mix(0.55, 1.9, swell) * sqrt(dome) + 3.0 * (sets.r - 0.5)) / gap - clock * mix(0.05, 0.11, swell);
		float back = fract(ph);                                        // 0 = just under the crest, 1 = on top of the next one
		c = mix(c, mix(c, shallow, 0.42) * 1.06, set_ * mix(0.55, 0.9, swell) * smoothstep(0.45, 1.0, back + 0.2 * dry));
		c = mix(c, mix(deep, ink, 0.30) * mix(vec3(1.0), day, 0.4), set_ * mix(0.35, 0.72, swell) * smoothstep(0.55, 0.0, back + 0.2 * dry) * (0.35 + 0.65 * dome));
		float rim = min(back, 1.0 - back) * gap;                       // metres from the crest
		float fat = mix(0.055, 0.17, swell) * smoothstep(0.30, 0.95, dome) * smoothstep(0.25, 0.85, set_) * (0.55 + 0.9 * smoothstep(0.35, 0.65, near.a));
		float lip = (1.0 - smoothstep(fat, fat + px, rim)) * step(0.012, fat);
		c = mix(c, lit, mix(0.55, 0.92, swell) * lip);
		// an echo of the line under it, and on the sea the lace that a broken crest leaves behind
		c = mix(c, mix(shallow, lit, 0.5), 0.42 * (1.0 - smoothstep(0.03, 0.03 + px, abs(back * gap - 0.62))) * step(0.03, fat) * smoothstep(0.55, 0.9, dome));
		float lace = 0.0;
		if (depth < 2.0 || swell * set_ * back > 0.2) {
			lace = 1.0 - smoothstep(0.018, 0.034 + 0.2 * px, abs(textureLod(brush, p / vec2(44.0, 24.0) + 0.3, 0.0).a - 0.5));
		}
		c = mix(c, mix(mid, lit, 0.62), swell * 0.75 * lace * smoothstep(0.45, 1.0, back) * smoothstep(0.55, 0.9, set_) * smoothstep(0.45, 0.8, dome));
		// drifts of scales, tone on tone, where the water rests; the brush leaves gaps in them
		float band = 0.0;
		if (swell < 0.9) {
			band = smoothstep(0.57, 0.64, textureLod(brush, p / vec2(72.8, 45.0) + 0.55, 0.0).r + dry * 0.05) * s2 * (1.0 - set_) * (1.0 - 0.75 * swell);
		}
		if (band > 0.02) {
			vec2 sc = scales(p + vec2(0.25 * sin(v_at.z * 0.5 + clock * 0.5), 0.16 * sin(v_at.x * 0.35 + clock * 0.9)), 3.0, px);
			c = mix(c, c * 0.86, band * 0.7 * sc.y);
			c = mix(c, mix(shallow, lit, 0.45), 0.34 * band * sc.x * smoothstep(0.36, 0.56, near.a) * rich);
		}
		if (rich > 0.5) {
			// the race of the tide: long thin lines, faster than the swells
			vec2 q, f, cell;
			float h;
			if (race > 0.02) {
				q = v_at.xz - vec2(flow * 1.75, 0.0);
				cell = floor(q / vec2(18.2, 1.3));
				f = q - (cell + 0.5) * vec2(18.2, 1.3);
				h = hash(cell + 51.0);
				float w = 0.10 * race * step(0.72, h) * (1.0 - smoothstep(1.0, 8.0, abs(f.x))) - abs(f.y + (h - 0.86) * 2.0 + 0.18 * sin(v_at.x * 0.35 + h * 20.0));
				c = mix(c, lit, 0.5 * smoothstep(0.0, px, w) * s1);
			}
			// the road of the sun: short strokes of a full brush that come and go, close together in the middle, and nothing
			// anywhere else
			vec2 s = (SCREEN_UV - vec2(0.20 + 0.10 * SCREEN_UV.y, 0.30)) * vec2(2.3, 0.95);
			float path = exp(-dot(s, s) * 5.0);
			if (path > 0.02) {
				vec2 size_ = vec2(2.3, 0.62);
				float row = floor(v_at.z / size_.y);
				q = vec2(v_at.x / size_.x + 0.5 * mod(row, 2.0) + 0.37 * hash(vec2(row, 3.0)), v_at.z / size_.y - row);
				h = hash(vec2(floor(q.x), row) + 77.0);
				f = vec2(fract(q.x) - 0.5, q.y - 0.5);
				float on = (0.5 + 0.5 * sin(clock * (0.9 + 0.8 * h) + h * 40.0)) * smoothstep(0.30, 0.95, path - 0.30 * (1.0 - gleam) + 0.55 * (sets.r - 0.5) + 0.35 * (h - 0.5));
				vec3 gold = lit * (1.0 + 0.7 * (1.0 - smoothstep(0.5, 0.9, day.g))) * mix(vec3(1.0), sun_tone, 0.8) * vec3(1.05, 0.93, 0.74);
				gold = mix(lit * 0.86, gold, gleam);
				c += gold * 0.15 * path * (0.4 + 0.6 * gleam);
				c = mix(c, gold * 1.18, 0.95 * smoothstep(0.0, px / size_.x * 2.0, 0.47 * on - abs(f.x) - 1.4 * f.y * f.y * (1.0 + on)) * smoothstep(0.0, px / size_.y, 0.30 * on - abs(f.y)));
			}
		}
		float shade = max(0.9 * smoothstep(0.24, 0.62, cast_at(v_at) + dry * 0.25), 0.60 * cloud_at(v_at.xz, dry * 0.06));
		c *= mix(mix(vec3(1.0), sun_tone, 0.45), mix(shade_tone, vec3(0.72), 0.25), shade);
		for (int i = 0; i < lamps; i++) {   // a fire lies on the water twice: a warm round, and strokes that run from it towards us
			vec2 q = (v_at.xz - lamp[i].xy) / lamp[i].z;
			float near_ = lamp[i].w * smoothstep(1.0, 0.1, length(q) + 0.12 * dry);
			c = mix(c, c * lamplight * 1.25 + vec3(0.10, 0.045, 0.008), near_);
			float row = floor(v_at.z / 0.62);
			float h = hash(vec2(row, 9.0 + float(i)));
			float wide_ = 0.16 * (0.35 + 0.65 * (0.5 + 0.5 * sin(clock * (1.6 + h) + h * 40.0))) * (1.0 - 0.45 * q.y);
			float on = smoothstep(0.0, 0.03, wide_ - abs(q.x + 0.10 * (h - 0.5))) * step(abs(fract(v_at.z / 0.62) - 0.5), 0.30) * smoothstep(0.0, 0.12, q.y) * smoothstep(1.25, 0.5, q.y);
			c = mix(c, vec3(1.0, 0.56, 0.17), 0.80 * on * lamp[i].w * step(0.3, lamp[i].w));
		}
		// the hem: lobes of foam, a thin dark line behind them, then a broken line that runs in
		float hem = (0.16 + 0.17 * lobe + swash) * (1.0 - 0.6 * flood);
		float f1 = 1.0 - step(hem, depth);
		c = mix(c, ink, (0.45 - 0.2 * flood) * step(hem, depth) * (1.0 - step(hem + 0.07, depth)));
		float in2 = 0.72 + 0.14 * lobe + 2.0 * swash;
		float f2 = step(abs(depth - in2), 0.045) * step(0.3, fract(v_at.x * 0.13 + 0.1 * wob));
		f2 = max(f2, 0.7 * lace * step(hem, depth) * (1.0 - smoothstep(0.35, 0.95 + swell, depth)) * (1.0 - flood));
		float f = mix(max(f1, f2), 0.42 * f1, flood);   // over a field it creeps in without surf
		ALBEDO = mix(c, lit, f);
		ALPHA = max(a, f * 0.96);
	}
	float off = distance(v_at.xz, fog_ring.xy) - fog_ring.z;
	float fog = fog_ring.w * 0.8 * smoothstep(-3.0, 25.0, off);
	ALBEDO = mix(ALBEDO, mist * mix(vec3(1.0), day, 0.7), fog);
	ALBEDO = frame(ALBEDO, SCREEN_UV, -VERTEX.z, mix(mist, mid, 0.35), day);
}
