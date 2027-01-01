shader_type spatial;
// Banks and fields: flat colours cut by height, facets from the real slope, a wet edge that follows the water.
render_mode unshaded, cull_back, ambient_light_disabled, fog_disabled, shadows_disabled;
uniform vec3 grass : source_color = vec3(0.62, 0.66, 0.38);
uniform vec3 grass2 : source_color = vec3(0.55, 0.61, 0.34);
uniform vec3 earth : source_color = vec3(0.72, 0.53, 0.32);
uniform vec3 mud : source_color = vec3(0.56, 0.42, 0.28);
uniform vec3 bed : source_color = vec3(0.30, 0.38, 0.34);
uniform vec3 sun = vec3(-0.42, 0.78, 0.46);
uniform float level = -100.0;     // of the water, metres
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
	c = mix(earth, c, step(turf, h));
	c = mix(c, mud, 1.0 - step(level + 1.5, h));
	c = mix(c, mud * 0.66, 1.0 - step(level + 0.45, h));
	c = mix(c, bed, 1.0 - step(level - 0.9, h));
	vec3 nrm = normalize(cross(dFdy(v_at), dFdx(v_at)));
	if (nrm.y < 0.0) {
		nrm = -nrm;
	}
	float d = dot(nrm, normalize(sun));
	c *= mix(0.80, 1.0, smoothstep(0.55, 0.62, d));
	ALBEDO = c;
}
