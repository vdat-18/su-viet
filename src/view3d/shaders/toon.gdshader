shader_type spatial;
// Every model of the 3D view: flat colour in three steps of light, an ink line round it (the hull triangles that
// mesh_kit.gd adds to the same mesh), and limbs, oars and flags moved here, so a whole kind of unit is one draw call.
// No engine lights: the sun is a constant, which keeps the program small and quick to compile on the web.
render_mode unshaded, cull_back, skip_vertex_transform, ambient_light_disabled, fog_disabled, shadows_disabled;

// written by mesh_kit.gd:
//   COLOR.rgb colour, COLOR.a width of the ink line (hull vertices only)
//   CUSTOM0   smooth normal xyz of a hull vertex (0 0 0 on the body), w = part (mesh_kit.P_*), +100 on the hull
//   CUSTOM1   pivot of the part xyz, w = facing of the figure in eighths of a turn + its place in the beat 0..1
//   UV        x = size of the figure, or how far a cloth vertex may sway; y = height of the figure's feet
//   UV2       x, z of the figure's feet
// per instance (unit_batch.gd):
//   INSTANCE_CUSTOM  x = beat of walking / rowing 0..1, y = action + its progress 0..1, z = flash 0..1, w = sway seed,
//                    plus whole steps 0..10 of how far a ship hangs on a stake (its sail slips); action 7 = a ship breaks in two
uniform vec3 sun = vec3(-0.42, 0.78, 0.46);
uniform vec3 ink : source_color = vec3(0.16, 0.09, 0.055);
uniform vec3 paper : source_color = vec3(0.984, 0.953, 0.867);
uniform float ink_px = 2.0;
uniform vec3 day = vec3(1.0);   // the light of the hour (world/land.gd)
uniform float calm = 0.0;   // 1 = reduced motion: cloth hangs still

varying vec3 v_normal;
varying vec3 v_color;
varying vec2 v_flash;   // flash, 1 on the ink hull

vec3 rot_x(vec3 p, float a) {
	float c = cos(a), s = sin(a);
	return vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
}

vec3 rot_y(vec3 p, float a) {
	float c = cos(a), s = sin(a);
	return vec3(p.x * c + p.z * s, p.y, -p.x * s + p.z * c);
}

vec3 rot_z(vec3 p, float a) {
	float c = cos(a), s = sin(a);
	return vec3(p.x * c - p.y * s, p.x * s + p.y * c, p.z);
}

void vertex() {
	float id = CUSTOM0.w;
	bool hull = id > 50.0;
	if (hull) {
		id -= 100.0;
	}
	int part = int(id + 0.5);
	vec3 p = VERTEX;
	vec3 n = hull ? CUSTOM0.xyz : NORMAL;
	float seed = fract(INSTANCE_CUSTOM.w);
	float hung = floor(INSTANCE_CUSTOM.w) * 0.1;
	float wreck = INSTANCE_CUSTOM.y >= 7.0 ? INSTANCE_CUSTOM.y - 7.0 : 0.0;

	if (part >= 1 && part <= 7) {          // a figure
		vec3 feet = vec3(UV2.x, UV.y, UV2.y);
		float face = floor(CUSTOM1.w) * 0.7853982;
		float beat = (INSTANCE_CUSTOM.x + fract(CUSTOM1.w)) * 6.2831853;
		int act = int(INSTANCE_CUSTOM.y + 0.001);
		float k = INSTANCE_CUSTOM.y + 0.001 - float(act);
		if (act == 7) {                        // the crew of a breaking ship falls with it
			act = 6;
			k = min(wreck * 2.2, 0.98);
		}
		vec3 q = rot_y(p - feet, -face);
		vec3 o = rot_y(CUSTOM1.xyz - feet, -face);
		n = rot_y(n, -face);
		float limb = 0.0, side = 0.0, lean = 0.0, twist = 0.0, lift = 0.0;
		bool right = part == 4 || part == 7;   // the right arm and what it holds
		if (act == 0) {                        // standing: a breath
			lift = sin(beat) * 0.015 * (1.0 - calm);
			limb = (part == 3 || right) ? 0.12 : 0.0;
		} else if (act == 1) {                 // walking
			float s = sin(beat);
			if (part == 5) limb = s * 0.75;
			if (part == 6) limb = -s * 0.75;
			if (part == 3) limb = -s * 0.6;
			if (right) limb = 0.25 + s * 0.45;
			lift = abs(cos(beat)) * 0.07;
			lean = 0.08;
		} else if (act == 2) {                 // rowing, both arms on the oar
			float s = sin(beat);
			if (part == 3 || right) limb = 0.75 + s * 0.5;
			lean = 0.16 + s * 0.2;
		} else if (act == 3) {                 // taking aim: the arms come up and stay
			float a = smoothstep(0.0, 0.35, k);
			if (part == 3) limb = 1.5 * a;
			if (right) limb = 1.5 * a;
			twist = -0.35 * a;
		} else if (act == 4) {                 // a blow: far back, then down and through
			float a = smoothstep(0.0, 0.28, k), b = smoothstep(0.28, 0.55, k), c = smoothstep(0.65, 1.0, k);
			if (right) limb = mix(mix(0.15, 2.6, a), 0.35, b) * (1.0 - c) + 0.15 * c;
			if (part == 3) limb = mix(0.0, 1.0, a) * (1.0 - c);
			twist = (mix(0.5 * a, -0.55, b)) * (1.0 - c);
			lean = mix(-0.12 * a, 0.3, b) * (1.0 - c);
		} else if (act == 5) {                 // hurt: thrown back
			lean = -0.45 * sin(k * 3.1416);
			if (part == 3 || right) limb = -0.5 * sin(k * 3.1416);
		} else if (act == 6) {                 // falling over
			limb = (part == 3 || right) ? 1.2 * k : 0.0;
		}
		if (part >= 3) {
			q = rot_x(q - o, limb) + o;
			n = rot_x(n, limb);
		}
		if (part != 5 && part != 6) {          // everything above the hips
			vec3 hip = vec3(0.0, 0.85 * UV.x, 0.0);
			q = rot_y(rot_x(q - hip, -lean), twist) + hip;
			n = rot_y(rot_x(n, -lean), twist);
			q.y += lift * UV.x;
		}
		if (act == 6) {
			float a = 1.45 * k * k;
			q = rot_x(q, a);
			n = rot_x(n, a);
		}
		p = rot_y(q, face) + feet;
		n = rot_y(n, face);
	} else if (part == 8 || part == 9) {   // oars: 8 on the left (port), 9 on the right
		float beat = (INSTANCE_CUSTOM.x + fract(CUSTOM1.w)) * 6.2831853;
		float s = part == 8 ? 1.0 : -1.0;
		vec3 q = p - CUSTOM1.xyz;
		q = rot_y(rot_z(q, s * 0.16 * cos(beat)), s * 0.42 * sin(beat));
		p = q + CUSTOM1.xyz;
	} else if (part == 10) {               // flags and pennants: UV.x = free end
		float w = UV.x * (1.0 - calm);
		float a = TIME * 5.0 + seed * 6.28 - UV.x * 4.0;
		p.x += sin(a) * 0.22 * w;
		p.y += sin(a * 0.7 + 1.0) * 0.10 * w;
	} else if (part == 11) {               // sails and leaves: they only breathe
		float a = TIME * 1.3 + seed * 6.28 + CUSTOM1.w * 6.28;
		p += vec3(sin(a), 0.0, cos(a * 0.8)) * UV.x * (1.0 - calm);
	}

	if (part == 11 && CUSTOM1.y > 4.0) {   // a sail on its mast: the yard is braced round, so it never shows us its edge
		float yaw = atan(MODEL_MATRIX[2].x, MODEL_MATRIX[2].z);
		float brace = -sign(yaw) * 0.95 * smoothstep(0.0, 1.3, abs(yaw)) * (1.0 - smoothstep(1.75, 2.6, abs(yaw)));
		p = rot_y(p - CUSTOM1.xyz, brace) + CUSTOM1.xyz;
		n = rot_y(n, brace);
		if (!hull) n = normalize(n + vec3(0.0, 0.7, 0.0));   // light comes through matting: no hard shade on it
	}
	if (hung + wreck > 0.0) {              // ships only: what hangs on the mast (pivot above 4 m), and the two halves of the hull
		bool rig = (part == 10 || part == 11) && CUSTOM1.y > 4.0;
		float way = seed > 0.5 ? 1.0 : -1.0;
		if (rig) {
			if (part == 11) {              // the sail slips at its yard
				p = rot_z(p - CUSTOM1.xyz, way * 0.38 * hung) + CUSTOM1.xyz;
				n = rot_z(n, way * 0.38 * hung);
			}
			vec3 foot = vec3(CUSTOM1.x, 1.4, CUSTOM1.z);   // the mast goes over the side
			float a = way * 1.25 * smoothstep(0.0, 0.5, wreck);
			p = rot_z(p - foot, a) + foot;
			n = rot_z(n, a);
		}
		float z = part >= 1 && part <= 7 || part == 12 ? UV2.y : (rig || part == 8 || part == 9 ? CUSTOM1.z : p.z);
		float s = z < 0.0 ? -1.0 : 1.0;    // MeshKit solids of a ship never cross z = 0
		float open = smoothstep(0.0, 0.55, wreck);
		p = rot_z(rot_x(p, -s * 0.5 * open), s * way * 0.22 * open);
		n = rot_z(rot_x(n, -s * 0.5 * open), s * way * 0.22 * open);
		p.z += s * 1.1 * open;
	}

	vec3 world = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec3 view = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	v_normal = normalize(mat3(MODEL_MATRIX) * n);
	if (hull) {                            // pushed out by the same width on the screen, near or far
		float px = -view.z * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * 720.0);
		view += mat3(VIEW_MATRIX) * v_normal * px * ink_px * COLOR.a;
	}
	v_color = COLOR.rgb;
	v_flash = vec2(INSTANCE_CUSTOM.z, hull ? 1.0 : 0.0);
	VERTEX = view;
	NORMAL = mat3(VIEW_MATRIX) * v_normal;
}

void fragment() {
	float d = dot(normalize(v_normal), normalize(sun));
	// three blocks of colour; the shade is cooler, like a second woodblock printed over the first
	vec3 c = v_color * mix(vec3(0.47, 0.44, 0.55), vec3(0.80, 0.77, 0.80), smoothstep(-0.02, 0.02, d));
	c = mix(c, v_color * 1.06, smoothstep(0.44, 0.48, d));
	c = mix(c * day, ink, v_flash.y);
	ALBEDO = mix(c, paper, v_flash.x);
}
