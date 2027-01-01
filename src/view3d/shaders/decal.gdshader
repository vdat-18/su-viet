shader_type spatial;
// The ground canvas (ground_canvas.gd): warning circles, lanes, aim lines, laid on the water or the ground.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, ambient_light_disabled, fog_disabled, shadows_disabled;
uniform sampler2D canvas : filter_linear, repeat_disable;

void fragment() {
	vec4 c = texture(canvas, UV);
	if (c.a < 0.004) {
		discard;
	}
	ALBEDO = pow(clamp(c.rgb / c.a, 0.0, 1.0), vec3(2.2));   // a transparent viewport holds colour times alpha
	ALPHA = min(c.a * 1.35, 1.0);   // the water is livelier than the painted one: the warnings a little stronger
}
