shader_type spatial;
// Flat marks that lie on the water or the ground: blob shadows, rings, wakes. One quad each, crisp edges like a print.
// INSTANCE_CUSTOM: x = shape (0 disc, 1 ring, 2 wake, 3 foam round a stake), y = inner radius of a ring / how far a wake has spread 0..1
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, ambient_light_disabled, fog_disabled, shadows_disabled;
varying flat vec2 v_what;
varying vec4 v_color;

void vertex() {
	v_what = INSTANCE_CUSTOM.xy;
	v_color = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float e = fwidth(r) + 0.001;
	float a;
	if (v_what.x < 0.5) {
		a = 1.0 - smoothstep(1.0 - e * 2.0, 1.0, r);
	} else if (v_what.x < 1.5) {
		a = (1.0 - smoothstep(1.0 - e * 2.0, 1.0, r)) * smoothstep(v_what.y - e, v_what.y + e, r);
	} else if (v_what.x > 2.5) {  // a scalloped collar, open and torn on the side the water runs to (+1)
		float turn = atan(p.y + 0.35, p.x);
		float q = length(vec2(p.x, (p.y + 0.35) * (p.y > -0.35 ? 0.72 : 1.35))) + 0.05 * abs(sin(turn * 4.0 + v_what.y * 6.28));
		float tail = smoothstep(0.1, 1.0, p.y + 0.35);
		float band = mix(0.15, 0.06, tail);
		a = 1.0 - smoothstep(band, band + e, abs(q - 0.72));
		a = max(a, 1.0 - smoothstep(0.05, 0.05 + e, abs(q - 0.72 + 0.34) + 0.3 * tail));
		a *= step(0.45, fract(p.y * 1.5 - v_what.y) + 1.0 - tail);
	} else {                     // two arms that open behind the boat; -1 = its bow
		float back = (p.y + 1.0) * 0.5;
		float arm = mix(0.10, 0.95, pow(back, 0.8));
		float w = 0.10 * (1.0 - back) + 0.02;
		a = 1.0 - smoothstep(w, w + 0.03, abs(abs(p.x) - arm));
		a *= (1.0 - back) * step(0.35, fract(back * 5.0 - v_what.y * 5.0) + (1.0 - back));
	}
	ALBEDO = v_color.rgb;
	ALPHA = v_color.a * a;
}
