shader_type spatial;
// Everything see-through that is one quad: blob shadows, rings, wakes, the trail of an arrow, and the sheet with the
// warnings (ground_canvas.gd). One program for all of them: every further shader costs half a second of loading.
// INSTANCE_CUSTOM: x = shape (0 disc, 1 ring, 2 wake, 3 foam round a stake, 4 the warnings, 5 a trail, 6 a health bar, 7 the long shadow of a person, 8 of a tree, a stone, a house (y = where its crown begins), 9 of a wall), y = inner radius of a ring / how far a wake has spread 0..1
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, ambient_light_disabled, fog_disabled, shadows_disabled;
uniform sampler2D canvas : filter_linear, repeat_disable;   // the warnings, colour times alpha
uniform vec4 mound_at[4];     // low hills people walk on (world/field.gd): x, z of both ends, metres
uniform vec2 mound_size[4];   // radius, height
varying flat vec4 v_what;
varying vec4 v_color;

float hill(vec2 p) {   // the same as field.gd _hill()
	float y = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 a = mound_at[i].xy, d = mound_at[i].zw - a;
		float far = distance(p, a + d * clamp(dot(p - a, d) / max(dot(d, d), 0.0001), 0.0, 1.0));
		y = max(y, mound_size[i].y * (1.0 - smoothstep(0.3, 1.0, far / max(mound_size[i].x, 0.1))));
	}
	return y;
}

void vertex() {
	v_what = INSTANCE_CUSTOM;   // of a bar: y = what is left, z = what it was before this blow, w = a gold keyline
	if (v_what.x < 4.5 && mound_size[0].y > 0.0) {   // what lies on the ground follows its hills
		vec2 mid = MODEL_MATRIX[3].xz;
		vec2 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
		VERTEX.y += hill(at) - (v_what.x > 3.5 ? 0.0 : hill(mid));
	}
	v_color = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float e = fwidth(r) + 0.001;
	float a;
	vec3 tone = v_color.rgb;
	if (v_what.x < 0.5) {
		a = 1.0 - smoothstep(0.55, 1.0, r);
	} else if (v_what.x < 1.5) {
		a = (1.0 - smoothstep(1.0 - e * 2.0, 1.0, r)) * smoothstep(v_what.y - e, v_what.y + e, r);
	} else if (v_what.x > 8.5) {
		a = (1.0 - smoothstep(0.72, 1.0, abs(p.x))) * (1.0 - smoothstep(0.97, 1.0, abs(p.y)));
	} else if (v_what.x > 7.5) {  // foot at -1, top at +1; the rim is leaves or broken stone
		float t = (p.y + 1.0) * 0.5, crown = v_what.y;
		float mid = mix(0.5, 0.5 + crown * 0.5, step(0.01, crown));
		vec2 q = vec2(p.x, (t - mid) / max(1.0 - mid, 0.05));
		float rim = length(q) + 0.07 * sin(atan(q.y, q.x) * 7.0 + v_what.z * 9.0) + 0.04 * sin(atan(q.y, q.x) * 13.0);
		a = 1.0 - smoothstep(0.80, 0.97, rim);
		a = max(a, step(0.01, crown) * (1.0 - smoothstep(0.06, 0.10, abs(p.x))) * step(t, mid));
		a *= 1.0 - 0.35 * t;
	} else if (v_what.x > 6.5) {  // legs, chest, head, a little softer the farther from his feet
		float t = (p.y + 0.78) / 1.78, x = abs(p.x), soft_ = 0.10 + 0.16 * max(t, 0.0);   // his feet stand at y = -0.78, in a round dark spot
		float wide = mix(0.36, 0.74, smoothstep(0.05, 0.45, t)) * (1.0 - 0.55 * smoothstep(0.58, 0.72, t));
		a = (1.0 - smoothstep(wide - soft_ * 0.5, wide + soft_, x)) * step(0.0, t) * step(t, 0.80);
		a = max(a, 1.0 - smoothstep(0.80, 1.15, length(vec2(p.x / 0.56, (t - 0.80) / 0.17))));
		a *= 1.0 - 0.45 * max(t, 0.0);
		a = max(a, 1.25 * (1.0 - smoothstep(0.45, 1.0, length(vec2(p.x / 0.98, (p.y + 0.76) / 0.24)))));
	} else if (v_what.x > 5.5) {
		vec2 q = vec2(UV.x * (1.0 + 2.0 * 0.05) - 0.05, UV.y * 1.5 - 0.25);   // the inside is 0..1
		a = 1.0;
		tone = q.x < v_what.y ? v_color.rgb : (q.x < v_what.z ? vec3(0.96, 0.90, 0.73) : vec3(0.023, 0.014, 0.01));
		if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) {
			tone = v_what.w > 0.5 ? vec3(0.69, 0.36, 0.02) : vec3(0.023, 0.008, 0.004);
		}
	} else if (v_what.x > 4.5) {  // thin and gone at the tail (+1), full behind the arrow
		float back = (p.y + 1.0) * 0.5;
		a = (1.0 - back) * (1.0 - smoothstep(0.9 - back * 0.6, 1.0 - back * 0.6, abs(p.x)));
	} else if (v_what.x > 3.5) {
		vec4 c = textureLod(canvas, UV, 0.0);
		tone = pow(clamp(c.rgb / max(c.a, 0.004), 0.0, 1.0), vec3(2.2));
		a = c.a * mix(0.62, 1.1, smoothstep(0.45, 0.8, c.a));   // a fill lets the water through, an edge is printed solid
	} else if (v_what.x > 2.5) {  // a scalloped collar, open and torn on the side the water runs to (+1)
		float turn = atan(p.y + 0.35, p.x);
		float q = length(vec2(p.x, (p.y + 0.35) * (p.y > -0.35 ? 0.72 : 1.35))) + 0.05 * abs(sin(turn * 4.0 + v_what.y * 6.28));
		float tail = smoothstep(0.1, 1.0, p.y + 0.35);
		float band = mix(0.15, 0.06, tail);
		a = 1.0 - smoothstep(band, band + e, abs(q - 0.72));
		a = max(a, 1.0 - smoothstep(0.05, 0.05 + e, abs(q - 0.72 + 0.34) + 0.3 * tail));
		a *= step(0.45, fract(p.y * 1.5 - v_what.y) + 1.0 - tail);
	} else {                     // a wake: two arms torn into strokes that run back (y = how far), a churned middle; -1 = the bow
		float back = (p.y + 1.0) * 0.5;
		float x = abs(p.x);
		float w = mix(0.045, 0.02, back);
		a = 1.0 - smoothstep(w, w + e, abs(x - mix(0.16, 0.9, pow(back, 0.85))));
		a *= step(0.25 + back * 0.5, fract(back * 5.0 - v_what.y)) * step(0.1, back);
		float churn = step(x, 0.30 * (1.0 - back) + 0.05) * step(0.42, back) * step(0.62 + 0.3 * back, fract(back * 8.0 + x * 1.4 - v_what.y * 2.0));
		a = max(a, churn) * (1.0 - back * back);
	}
	ALBEDO = tone;
	ALPHA = min(v_color.a * a, 1.0);
}
