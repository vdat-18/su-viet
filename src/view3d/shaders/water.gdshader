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

float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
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
		vec4 near = texture(brush, p / vec2(26.0, 11.0) + vec2(0.0, clock * 0.006));
		float dry = near.g - 0.5;
		float shoal = (wide.r - 0.5) * 2.6;
		float d = depth - 1.25 * shoal * smoothstep(1.0, 2.2, depth) + 0.06 * wob + dry * 0.9 * smoothstep(0.5, 1.5, depth);
		float s1 = smoothstep(0.45, 0.65, d), s2 = smoothstep(1.0, 1.7, d), s3 = smoothstep(2.3, 3.5, d);
		vec3 c = mix(mix(shallow, silt, 0.35), mix(shallow, mid, 0.55 * smoothstep(1.4, 2.2, depth)), s1);
		c = mix(c, mid, s2);
		c = mix(c, deep, s3);
		c = mix(c, mix(deep, ink, 0.35), 0.7 * smoothstep(3.7, 4.6, d));
		c = mix(c, silt, 0.16 * (1.0 - smoothstep(-1.0, 1.2, level)));
		c *= (1.0 + 0.24 * dry) * mix(vec3(1.0), day, 0.4);        // the river keeps its blue, its foam and glints take all the gold
		vec3 lit = foam * day;
		float a = 0.58 + 0.16 * s1 + 0.12 * s2 + 0.03 * s3;
		// swells: long soft backs that lean to the light and away from it
		float n1 = texture(brush, p * vec2(0.0125, 0.031) + vec2(clock * 0.0035, clock * 0.009)).r;
		c = mix(c * vec3(0.85, 0.90, 0.96), c, smoothstep(0.34, 0.52, n1 + dry * 0.10));
		c = mix(c, mix(c, shallow, 0.22) * 1.07, smoothstep(0.54, 0.66, n1 + dry * 0.10));
		// drifts of scales, tone on tone; the brush leaves gaps in them
		float band = smoothstep(0.55, 0.64, texture(brush, p / vec2(72.8, 45.0) + 0.55).r + dry * 0.08) * s2;
		vec2 sc = scales(p + vec2(0.25 * sin(v_at.z * 0.5 + clock * 0.5), 0.16 * sin(v_at.x * 0.35 + clock * 0.9)), 2.6, px);
		c = mix(c, c * 0.84, band * 0.7 * sc.y);
		c = mix(c, mix(shallow, lit, 0.45), 0.36 * band * sc.x * smoothstep(0.34, 0.50, near.a) * rich);
		// crests: long strokes across the wind, thin at both ends, few
		float torn = soft(p * vec2(0.11, 0.30) + vec2(17.0 + clock * 0.05, 3.0));
		float front = p.y * 0.26 + 1.5 * soft(p * vec2(0.060, 0.090) + 5.0) + 0.10 * sin(p.x * 0.41 + 1.2 * sin(p.y * 0.23)) - clock * 0.05;
		float ridge = abs(fract(front) - 0.5) / 0.26;
		float fat = 0.20 * smoothstep(0.64, 0.86, torn) * (1.0 - 0.7 * band);
		c = mix(c, ink, 0.30 * (1.0 - smoothstep(fat, fat + px + 0.04, abs(ridge - fat * 0.9 - 0.03))) * step(0.01, fat) * s1);
		c = mix(c, lit, 0.62 * (1.0 - smoothstep(fat * 0.55, fat * 0.55 + px, ridge)) * step(0.01, fat) * s1);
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
			vec2 s = (SCREEN_UV - vec2(0.24, 0.34)) * vec2(1.0, 1.25);
			float path = exp(-dot(s, s) * 7.0) * smoothstep(0.40, 0.60, n1);
			float on = max(0.0, sin(clock * (1.2 + h) + h * 40.0)) * step(0.96 - 0.46 * path, h);
			c = mix(c, lit * 1.25, step(abs(f.x) * 0.50 + abs(f.y) * 1.7, 0.36 * on - 0.03) * 0.95);
			c += lit * 0.12 * path;
		}
		float shade = max(0.9 * smoothstep(0.24, 0.62, cast_at(v_at) + dry * 0.25), 0.72 * cloud_at(v_at.xz, dry * 0.06));
		c *= mix(mix(vec3(1.0), sun_tone, 0.45), mix(shade_tone, vec3(0.72), 0.25), shade);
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
	float fog = fog_ring.w * 0.8 * smoothstep(-3.0, 25.0, off);
	ALBEDO = mix(ALBEDO, mist * mix(vec3(1.0), day, 0.7), fog);
	ALBEDO = frame(ALBEDO, SCREEN_UV, -VERTEX.z, mix(mist, mid, 0.35), day);
}
