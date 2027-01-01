shader_type spatial;
// Flat marks that lie on the water or the ground: blob shadows, rings, wakes. One quad each, crisp edges like a print.
// INSTANCE_CUSTOM: x = shape (0 disc, 1 ring, 2 wake), y = inner radius of a ring / how far a wake has spread 0..1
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
