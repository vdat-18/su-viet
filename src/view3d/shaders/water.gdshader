shader_type spatial;
// The river: one flat sheet that world/water.gd lifts and lowers with the tide. UV2.x = height of the ground below it,
// so depth, foam at the shore and how much shows through come from the real shape of the banks.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, ambient_light_disabled, fog_disabled, shadows_disabled;
uniform vec3 deep : source_color = vec3(0.235, 0.455, 0.49);
uniform vec3 shallow : source_color = vec3(0.56, 0.70, 0.62);
uniform vec3 foam : source_color = vec3(0.96, 0.93, 0.83);
uniform vec3 ink : source_color = vec3(0.13, 0.27, 0.34);
uniform float flow = 0.0;    // metres the water has run (east +): world/water.gd counts it from the tide
uniform float clock = 0.0;   // seconds; stands still under reduced motion
varying vec3 v_at;
varying float v_ground;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

// carved strokes: in every cell one short curved line, each with its own time to come and go
float strokes(vec2 p, float salt) {
	vec2 cell = floor(p);
	vec2 f = fract(p) - 0.5;
	float h = hash(cell + salt);
	float life = fract(clock * 0.16 + h);
	float show = smoothstep(0.0, 0.25, life) * (1.0 - smoothstep(0.55, 1.0, life)) * step(0.35, hash(cell + salt + 7.0));
	f.x += (h - 0.5) * 0.3;
	float bend = f.y - 0.16 + 0.55 * f.x * f.x + (h - 0.5) * 0.4;
	float width = 0.075 * show * (1.0 - smoothstep(0.1, 0.36, abs(f.x)));
	return smoothstep(0.0, fwidth(p.y) + 0.002, width - abs(bend));
}

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_ground = UV2.x;
}

void fragment() {
	float depth = v_at.y - v_ground;
	if (depth < -0.02) {
		discard;
	}
	vec2 p = v_at.xz - vec2(flow, 0.0);
	float wob = sin(v_at.x * 0.9 + clock * 1.3) * 0.5 + sin(v_at.x * 0.37 - clock * 0.8) * 0.5;
	// three flat tones from the shore to midstream
	vec3 c = mix(shallow, deep, 0.55 * step(0.9 + 0.15 * wob, depth) + 0.45 * step(2.0 + 0.3 * wob, depth));
	float a = mix(0.62, 0.86, step(0.9 + 0.15 * wob, depth));
	float dark = strokes(p / vec2(7.0, 2.6), 0.0);
	float light = strokes(p / vec2(5.2, 2.2) + vec2(0.4, 0.7), 3.0);
	c = mix(c, ink, dark * 0.5);
	c = mix(c, foam, light * 0.6);
	// foam: a solid hem, then one broken line that runs in
	float hem = 1.0 - step(0.24 + 0.08 * wob, depth);
	float run_in = 0.55 + 0.25 * sin(clock * 0.9 + v_at.x * 0.12);
	float second = step(abs(depth - run_in - 0.06 * wob), 0.045) * step(0.3, fract(v_at.x * 0.21 + 0.1 * wob));
	float f = max(hem, second);
	c = mix(c, foam, f);
	ALBEDO = c;
	ALPHA = max(a, f * 0.95);
}
