shader_type spatial;
// Everything see-through that is one quad: blob shadows, rings, wakes, the trail of an arrow, and the sheet with the
// warnings (ground_canvas.gd). One program for all of them: every further shader costs half a second of loading.
// INSTANCE_CUSTOM: x = shape (0 disc, 1 ring, 2 wake, 3 foam round a stake, 4 the warnings, 5 a trail, 6 a health bar, 7 the long shadow of a person;
//   in the air, world/air.gd: 20 the glow round a light, 21 a beam of the sun or the moon, 22 a bank of mist), y = inner radius of a ring / how far a wake has spread 0..1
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
	if (v_what.x < 19.5 && (v_what.x < 4.5 || v_what.x > 6.5) && mound_size[0].y > 0.0) {   // what lies on the ground follows its hills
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
	if (v_what.x > 21.5) {        // mist as the block cutters lay it: three long pills with round ends, thin below. y = its own
		a = 0.0;
		for (int i = 0; i < 3; i++) {
			float k = float(i);
			vec2 mid = vec2(0.34 * sin(v_what.y * 17.0 + k * 2.3), 0.52 - 0.50 * k);
			vec2 half_ = vec2(0.62 - 0.14 * k, 0.30) * vec2(1.0, 1.0 + 0.2 * k);
			vec2 q = (p - mid) * vec2(half_.y / 0.075, 1.0);
			float pill = length(vec2(max(abs(q.x) - (half_.x * half_.y / 0.075 - half_.y), 0.0), q.y)) / half_.y;
			a = max(a, (1.0 - smoothstep(0.55, 1.0, pill)) * (1.0 - 0.18 * k));
		}
	} else if (v_what.x > 20.5) { // from -y down to +y: bright where it comes in, gone at the ground; y = its own, strands in it
		float x = p.x * (1.25 - 0.25 * p.y);
		a = (1.0 - smoothstep(0.35, 1.0, abs(x))) * smoothstep(-1.0, -0.55, p.y) * (1.0 - smoothstep(-0.2, 1.0, p.y));
		a *= 0.62 + 0.38 * sin(x * 7.0 + v_what.y * 19.0) * sin(x * 3.1 + v_what.y * 7.0);
	} else if (v_what.x > 19.5) {
		a = pow(max(1.0 - r, 0.0), 2.0) * 0.75 + 0.25 * (1.0 - smoothstep(0.40, 0.52, r)) * (1.0 - r);
	} else if (v_what.x < 0.5) {
		a = 1.0 - smoothstep(0.55, 1.0, r);
	} else if (v_what.x < 1.5) {
		a = (1.0 - smoothstep(1.0 - e * 2.0, 1.0, r)) * smoothstep(v_what.y - e, v_what.y + e, r);
	} else if (v_what.x > 6.5) {  // legs, chest, head, a little softer the farther from his feet
		float t = (p.y + 0.78) / 1.78, x = abs(p.x), soft_ = 0.10 + 0.16 * max(t, 0.0);   // his feet stand at y = -0.78, in a round dark spot
		float wide = mix(0.36, 0.74, smoothstep(0.05, 0.45, t)) * (1.0 - 0.55 * smoothstep(0.58, 0.72, t));
		a = (1.0 - smoothstep(wide - soft_ * 0.5, wide + soft_, x)) * step(0.0, t) * step(t, 0.80);
		a = max(a, 1.0 - smoothstep(0.80, 1.15, length(vec2(p.x / 0.56, (t - 0.80) / 0.17))));
		a *= 1.0 - 0.45 * max(t, 0.0);
		a = max(a, 1.25 * (1.0 - smoothstep(0.45, 1.0, length(vec2(p.x / 0.98, (p.y + 0.76) / 0.24)))));
	} else if (v_what.x > 5.5) {
		vec2 q = vec2(UV.x * (1.0 + 2.0 * 0.05) - 0.05, UV.y * 1.5 - 0.25);   // the inside is 0..1
		vec2 in_ = min(UV, 1.0 - UV) / fwidth(UV);   // pixels from the nearest sides: the corners are cut
		a = clamp(in_.x + in_.y - 1.5, 0.0, 1.0);
		tone = q.x < v_what.y ? v_color.rgb * (q.y < 0.34 ? 1.35 : (q.y > 0.8 ? 0.72 : 1.0)) : (q.x < v_what.z ? vec3(0.96, 0.90, 0.73) : vec3(0.060, 0.022, 0.013));
		if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) {
			tone = v_what.w > 0.5 ? vec3(0.76, 0.43, 0.06) : vec3(0.030, 0.009, 0.005);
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
	} else {                     // a wake (-1 = the bow): two arms of brush strokes that swell and thin out as they run back (y = how far), a churned middle, a pale wash between
		float back = (p.y + 1.0) * 0.5;
		float x = abs(p.x);
		float at = mix(0.13, 0.88, pow(back, 0.80));
		float beat = fract(back * 4.0 - v_what.y);
		float fat = mix(0.075, 0.030, back) * sin(3.1416 * beat);
		float off = x - at + 0.10 * (beat - 0.5) * back;
		e = fwidth(x) + 0.004;
		a = smoothstep(0.0, e, fat - abs(off)) * step(0.01, fat);
		beat = fract(back * 3.0 - v_what.y + 0.5 * step(0.0, p.x));
		fat = 0.085 * sin(3.1416 * beat) * (1.0 - 0.6 * back);
		a = max(a, 0.8 * smoothstep(0.0, e, fat - abs(x - 0.10 - 0.16 * back)) * step(0.01, fat) * smoothstep(0.30, 0.42, back));
		a = max(a, 0.26 * smoothstep(0.0, 0.12, at - x) * smoothstep(0.02, 0.2, back));
		a *= (1.0 - back) * (1.0 + back);
	}
	ALBEDO = tone;
	ALPHA = min(v_color.a * a, 1.0);
}
