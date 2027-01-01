shader_type spatial;
// Banks and fields: flat colours cut by height, facets from the real slope, a wet edge that follows the water.
render_mode unshaded, cull_back, ambient_light_disabled, fog_disabled, shadows_disabled;
uniform vec3 grass : source_color = vec3(0.64, 0.66, 0.37);
uniform vec3 grass2 : source_color = vec3(0.53, 0.59, 0.32);
uniform vec3 earth : source_color = vec3(0.72, 0.53, 0.32);
uniform vec3 mud : source_color = vec3(0.57, 0.44, 0.31);
uniform vec3 ink : source_color = vec3(0.24, 0.15, 0.09);
uniform vec3 mist : source_color = vec3(0.90, 0.84, 0.68);
uniform vec3 day = vec3(1.0);     // the light of the hour
uniform vec3 bed : source_color = vec3(0.30, 0.38, 0.34);
uniform vec3 sun = vec3(-0.42, 0.78, 0.46);
uniform float level = -100.0;     // of the water, metres
uniform float east = 1000.0;      // metres: beyond it the mist of the sea
uniform float turf = 2.75;        // above this height grows grass
varying vec3 v_at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5);
}

float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = soft(v_at.xz * 0.16);
	float fine = soft(v_at.xz * 0.9);
	float h = v_at.y + (fine - 0.5) * 0.35;
	vec3 c = mix(grass, grass2, step(0.52, n + (fine - 0.5) * 0.2));
	// tufts: short carved strokes on the grass
	vec2 g = v_at.xz * vec2(0.7, 1.1);
	vec2 gf = fract(g) - 0.5;
	float tuft = step(0.72, hash(floor(g))) * step(abs(gf.x + gf.y * 0.4), 0.05) * step(abs(gf.y), 0.22);
	c = mix(c, c * 0.72, tuft);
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
	vec3 nrm = normalize(cross(dFdy(v_at), dFdx(v_at)));
	if (nrm.y < 0.0) {
		nrm = -nrm;
	}
	float d = dot(nrm, normalize(sun));
	c *= mix(0.80, 1.0, smoothstep(0.55, 0.62, d));
	// morning mist over the land behind: it takes the far bank in two flat steps, as a printer would
	float far = max(-v_at.z, v_at.x - east) + (n - 0.5) * 5.0 - 1.0;
	c = mix(c, mist, (0.18 * step(0.0, far) + 0.2 * step(9.0, far) + 0.22 * step(30.0, far) + 0.2 * step(60.0, far)) * step(0.0, turf));
	ALBEDO = c * day;
}
