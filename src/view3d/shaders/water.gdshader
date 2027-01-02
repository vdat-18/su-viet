shader_type spatial;
// The river, painted like a gouache: a deep wash that gets pale over the shallows and under the far sky, long swells whose
// crests catch the light, drifts of glitter towards the sun, a hem of foam.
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
uniform float rich = 1.0;    // 0 = low effects: no glints, no current lines
uniform vec4 fog_ring = vec4(0.0);   // fog round the hero: x, z, clear radius in metres, strength (world/field.gd)
uniform vec3 mist : source_color = vec3(0.90, 0.84, 0.68);
varying vec3 v_at;
varying vec2 v_ground;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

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
		float shoal = sin(v_at.x * 0.10 + 1.7 * sin(v_at.z * 0.12)) * sin(v_at.z * 0.24 + 0.9 * sin(v_at.x * 0.06) + 0.5);
		float d = depth - 1.25 * shoal * smoothstep(1.0, 2.2, depth) + 0.06 * wob;
		float s1 = step(0.55, d), s2 = step(1.35, d), s3 = step(3.0, d);
		vec3 c = mix(mix(shallow, silt, 0.35), mix(shallow, mid, 0.55 * smoothstep(1.4, 2.2, depth)), s1);
		c = mix(c, mid, s2);
		c = mix(c, deep, s3);
		c = mix(c, ink, 0.22 * step(6.1, d));
		c = mix(c, silt, 0.16 * (1.0 - smoothstep(-1.0, 1.2, level)));
		c *= mix(vec3(1.0), day, 0.4);        // the river keeps its blue, its foam and glints take all the gold
		vec3 lit = foam * day;
		float a = 0.58 + 0.16 * s1 + 0.12 * s2 + 0.03 * s3;
		// swells: a slow field that leans the water towards or away from the light, its crests drawn thin and broken
		vec2 p = v_at.xz - vec2(flow, 0.0);
		vec2 bent = p + vec2(sin(p.y * 0.31 + clock * 0.13 + 1.3 * sin(p.x * 0.11)), sin(p.x * 0.27 - clock * 0.11 + 1.1 * sin(p.y * 0.17)));
		float n1 = soft(bent * vec2(0.16, 0.40) + vec2(clock * 0.10, clock * 0.16));
		float n2 = soft(bent * vec2(0.42, 1.05) + vec2(-clock * 0.13, clock * 0.22));
		float swell = n1 * 0.62 + n2 * 0.38;
		c = mix(c * vec3(0.66, 0.74, 0.86), c, smoothstep(0.30, 0.44, swell));
		c = mix(c, mix(c, shallow, 0.34) * 1.08, smoothstep(0.55, 0.66, swell));
		float torn = soft(p * vec2(0.17, 0.62) + vec2(17.0 + clock * 0.05, 3.0));      // crests: long strokes across the wind, thin at both ends
		float front = p.y * 0.46 + 1.9 * soft(p * vec2(0.085, 0.13) + 5.0) + 0.24 * sin(p.x * 0.41 + 1.2 * sin(p.y * 0.23)) - clock * 0.07;
		float ridge = abs(fract(front) - 0.5) / 0.46;
		float wide = 0.20 * smoothstep(0.58, 0.82, torn);
		c = mix(c, ink, 0.34 * (1.0 - smoothstep(wide, wide + px + 0.04, abs(ridge - wide * 0.9 - 0.03))) * step(0.01, wide) * s1);
		c = mix(c, lit, 0.66 * (1.0 - smoothstep(wide * 0.55, wide * 0.55 + px, ridge)) * step(0.01, wide) * s1);
		if (rich > 0.5) {
			// the race of the tide: long thin lines, faster than the swells
			vec2 q = v_at.xz - vec2(flow * 1.75, 0.0);
			vec2 cell = floor(q / vec2(18.2, 1.3));
			vec2 f = q - (cell + 0.5) * vec2(18.2, 1.3);
			float h = hash(cell + 51.0);
			float w = 0.11 * race * step(0.5, h) * (1.0 - smoothstep(1.0, 8.0, abs(f.x))) - abs(f.y + (h - 0.75) * 1.2 + 0.18 * sin(v_at.x * 0.35 + h * 20.0));
			c = mix(c, lit, 0.6 * smoothstep(0.0, px, w) * s1);
			// the sun on it: lozenges that flash and go, thick in one broad path from the west
			cell = floor(v_at.xz / vec2(1.7, 1.1));
			f = v_at.xz - (cell + 0.5) * vec2(1.7, 1.1);
			h = hash(cell + 77.0);
			f += vec2(h - 0.5, fract(h * 13.0) - 0.5) * vec2(0.8, 0.5);
			vec2 s = SCREEN_UV - vec2(0.27, 0.40);
			float path = exp(-dot(s, s) * vec2(7.0, 7.0).x) * smoothstep(0.35, 0.6, n1);
			float on = max(0.0, sin(clock * (1.2 + h) + h * 40.0)) * step(0.94 - 0.50 * path, h);
			c = mix(c, lit * 1.25, step(abs(f.x) * 0.50 + abs(f.y) * 1.7, 0.36 * on - 0.03) * 0.95);
			c += lit * 0.10 * path;
		}
		c *= mix(vec3(0.60, 0.68, 0.84), vec3(1.0), max(drift(v_at.xz, clock), 1.7 - day.g * 1.7));
		// the hem: lobes of foam, a thin dark line behind them, then a broken line that runs in
		float hem = (0.16 + 0.17 * lobe + swash) * (1.0 - 0.6 * flood);
		float f1 = 1.0 - step(hem, depth);
		c = mix(c, ink, 0.45 * step(hem, depth) * (1.0 - step(hem + 0.07, depth)));
		float in2 = 0.72 + 0.14 * lobe + 2.0 * swash;
		float f2 = step(abs(depth - in2), 0.045) * step(0.3, fract(v_at.x * 0.13 + 0.1 * wob));
		float f = max(f1, f2);
		ALBEDO = mix(c, lit, f);
		ALPHA = max(a, f * 0.96);
	}
	float off = distance(v_at.xz, fog_ring.xy) - fog_ring.z;
	float fog = fog_ring.w * (0.22 * step(0.0, off) + 0.22 * step(6.0, off) + 0.2 * step(13.0, off) + 0.16 * step(21.0, off));
	ALBEDO = mix(ALBEDO, mist * mix(vec3(1.0), day, 0.7), fog);
	ALBEDO = frame(ALBEDO, SCREEN_UV, -VERTEX.z, mix(mist, mid, 0.35), day);
}
