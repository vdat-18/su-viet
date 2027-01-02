shader_type spatial;
// Every model of the 3D view: flat colour in three steps of light, an ink line round it (the hull triangles that
// mesh_kit.gd adds to the same mesh), and limbs, oars and flags moved here, so a whole kind of unit is one draw call.
// No engine lights: the sun is a constant, which keeps the program small and quick to compile on the web.
render_mode unshaded, cull_back, skip_vertex_transform, ambient_light_disabled, fog_disabled, shadows_disabled;

// written by mesh_kit.gd:
//   COLOR.rgb colour, COLOR.a width of the ink line (hull vertices only)
//   CUSTOM0   smooth normal xyz of a hull vertex (on the body x = what it is made of, mesh_kit.M_*), w = part (mesh_kit.P_*), +100 on the hull
//   CUSTOM1   pivot of the part xyz, w = facing of the figure in eighths of a turn + 8 x stance + its place in the beat 0..1
//   UV        on walls and roofs (made of 3, 5..9) metres across and up the face; else x = size of the figure, or how far a cloth vertex may sway; y = height of the figure's feet
//   UV2       x, z of the figure's feet
// per instance (unit_batch.gd):
//   INSTANCE_CUSTOM  x = beat of walking / rowing 0..1, y = action + its progress 0..1, z = flash 0..1 (+ 2 = a hull that opens up where it hides the hero), w = sway seed,
//                    plus whole steps 0..10 of how far a ship hangs on a stake (its sail slips); action 7 = a ship breaks in two,
//                    8 = he gives up (drops what he holds, kneels, thins out), 9 = he leaves (walks on, thins out);
//                    -1 = a thing of the field that opens up where it hides the hero (world/field.gd)
uniform vec3 sun = vec3(-0.70, 0.66, 0.16);   // low from the west: long shadows to the right (view3d.gd SHADE)
uniform vec3 sun_tone = vec3(1.14, 1.08, 0.91);    // world/light.gd: what sunlight and shade make of a colour
uniform vec3 shade_tone = vec3(0.50, 0.57, 0.78);
uniform sampler2D still_map : filter_linear, repeat_disable, hint_default_transparent;   // what stands between here and the sun
uniform vec4 still_u = vec4(0.0);
uniform vec4 still_v = vec4(0.0);
uniform vec2 clouds = vec2(0.0);   // how far their shadows have drifted, how dark they are
uniform sampler2D brush : filter_linear_mipmap, repeat_enable, hint_default_white;   // paint.gd: washes, dry strokes, grain, dabs
uniform vec3 ink : source_color = vec3(0.16, 0.09, 0.055);
uniform vec3 paper : source_color = vec3(0.984, 0.953, 0.867);
uniform float ink_px = 2.0;
uniform vec3 day = vec3(1.0);   // the light of the hour (world/land.gd)
uniform vec4 pose[36];       // how a man holds himself, troop_poses.gd
uniform float clock = 0.0;   // seconds, for the clouds (world/field.gd)
uniform float calm = 0.0;   // 1 = reduced motion: cloth hangs still
uniform vec4 hero = vec4(0.0);   // his chest in the world; w = 1 while there is one (world/field.gd)
uniform vec4 fog_ring = vec4(0.0);   // fog round him: x, z, clear radius in metres, strength
uniform vec3 mist : source_color = vec3(0.90, 0.84, 0.68);
uniform vec4 lamp[6];       // lights in the dark (world/field.gd lamp()): x, z, radius in metres, strength
uniform int lamps = 0;
uniform vec3 lamplight = vec3(1.38, 1.02, 0.62);

varying vec3 v_normal;
varying vec3 v_color;
varying vec3 v_at;
varying vec2 v_made;    // what it is made of; metres above its foot
varying vec2 v_lay;     // across and up a wall or a roof, metres
varying vec2 v_flash;   // flash, 1 on the ink hull
varying flat float v_shade;   // the shade it stands in
varying flat float v_who;     // 1 = a person, 0 = a thing
varying flat vec3 v_day;    // the light that falls on it: of the hour, or of a lamp
varying flat vec3 v_gone;   // how much of it has thinned out 0..1, 1 = opens up before the hero, fog 0..1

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

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5);
}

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
	float wreck = INSTANCE_CUSTOM.y >= 7.0 && INSTANCE_CUSTOM.y < 8.0 ? INSTANCE_CUSTOM.y - 7.0 : 0.0;
	int act = int(INSTANCE_CUSTOM.y + 0.001);
	float k = INSTANCE_CUSTOM.y + 0.001 - float(act);
	if (act == 7) {                        // the crew of a ship that breaks up falls in the first second
		act = 6;
		k = min(wreck * 2.4, 0.98);
	}
	v_gone = vec3(act == 8 ? smoothstep(0.62, 1.0, k) : (act == 9 ? smoothstep(0.3, 1.0, k) : 0.0), INSTANCE_CUSTOM.y < -0.5 || INSTANCE_CUSTOM.z > 1.5 ? hero.w : 0.0, 0.0);
	if (act == 9) {
		act = 1;
	}

	vec3 fling = vec3(0.0);                // in the world: where a man of a sinking ship is thrown
	float own = fract(CUSTOM1.w);          // his place in the beat, so that a crew never moves as one
	float beat = (INSTANCE_CUSTOM.x + own) * 6.2831853;
	if (act == 2 || act == 0) beat += 0.35 * sin(beat);   // a stroke: quick through the water, slow on the way back

	if (part >= 1 && part <= 7 && int(CUSTOM1.w) / 8 == 6) {   // an animal on four legs (stance 6): all four are leg parts, in
		float size = UV.x;                 // pairs half a beat apart; arms = trunk and tail, 7 = who or what it carries
		vec3 feet = vec3(UV2.x, UV.y, UV2.y);
		float face = floor(mod(CUSTOM1.w, 8.0)) * 0.7853982;
		vec3 q = rot_y(p - feet, -face) / size, o = rot_y(CUSTOM1.xyz - feet, -face) / size;
		n = rot_y(n, -face);
		float a = 0.0, side = 0.0, rear = 0.0, sink = 0.0, s = sin(beat), c = cos(beat);
		float go = act == 1 ? 1.0 : 0.0;
		float hit = act == 4 ? smoothstep(0.0, 0.25, k) * (1.0 - smoothstep(0.4, 1.0, k)) : (act == 3 ? 0.5 * smoothstep(0.0, 0.5, k) : 0.0);
		if (part == 5 || part == 6) {
			a = 0.5 * s * go;
			q.y += max(0.0, c) * go * 0.16 * clamp((o.y - q.y) / max(o.y, 0.1), 0.0, 1.0);
		} else if (part == 2) {
			a = 0.07 * sin(beat * 2.0) * go + 0.05 * s * (1.0 - go) * (1.0 - calm) + 0.35 * hit;
			side = 0.12 * sin(beat * 0.5 + seed * 6.0) * (1.0 - go) * (1.0 - calm);
		} else if (part == 3) {
			a = 0.16 * s + 1.1 * hit;
		} else if (part == 4) {
			side = 0.45 * sin(beat * 1.5 + seed * 6.0) * (1.0 - calm);
		}
		q = rot_y(rot_x(q - o, a), side) + o;
		n = rot_y(rot_x(n, a), side);
		if (act == 5) rear = 0.16 * sin(k * 3.1416);
		if (act == 4) rear = 0.22 * hit;
		if (act == 6 || act == 8) sink = smoothstep(0.0, 0.45, k);
		if (part != 5 && part != 6) q.y += 0.035 * abs(s) * go;
		q = rot_x(q - vec3(0.0, 0.0, 0.5), rear) + vec3(0.0, 0.0, 0.5);
		q.y *= 1.0 - 0.42 * sink;          // it lies down; the legs fold under it
		n = rot_x(n, rear);
		p = rot_y(q * size, face) + feet;
		n = rot_y(n, face);
	} else if ((part >= 1 && part <= 7) || part == 12) {   // a figure (12 = his cape, ribbons, plume), worked out life size and looking along -Z
		float size = UV.x;
		vec3 feet = vec3(UV2.x, UV.y, UV2.y);
		float face = floor(CUSTOM1.w) * 0.7853982;
		int st = int(CUSTOM1.w) / 8;       // what he does, MeshKit.stance: 0 sword, 1 bow, 2 spear, 3 crossbow, 4 oar, 5 drum
		vec3 q = rot_y(p - feet, -face) / size;
		vec3 o = rot_y(CUSTOM1.xyz - feet, -face) / size;
		n = rot_y(n, -face);
		float s = sin(beat), c = cos(beat);
		bool legs = part == 5 || part == 6, held = part == 7;
		float side = o.x > 0.0 ? 1.0 : -1.0;   // he may hold something in either hand
		int b0 = min(st, 3) * 9, a0 = b0 + (o.x > 0.0 ? 0 : 1);
		vec4 A = pose[a0], B = pose[b0 + 2];   // the arm on this side, the body
		float lunge = 0.0;
		if (act == 3 || act == 4) {        // drawn back slowly (or at once, if it was not aimed), then the blow, then home
			float a = act == 3 ? smoothstep(0.0, 0.45, k) : smoothstep(0.0, 0.25, k) * (1.0 - smoothstep(0.6, 1.0, k));
			float b = act == 4 ? smoothstep(0.25, 0.40, k) : 0.0;
			A = mix(A, mix(pose[a0 + 3], pose[a0 + 6], b), a);
			B = mix(B, mix(pose[b0 + 5], pose[b0 + 8], b), a);
			lunge = (st == 0 || st == 2) && act == 4 ? a * mix(-0.10, 0.34, b) : 0.0;   // a step back, and into the blow
		}
		if (st == 4) {                     // on the thwart: pushes the oar away as the blade goes aft
			A = vec4(0.8 + 0.30 * s, 0.0, 0.75 - 0.55 * s, 0.0);
			B = vec4(0.22 + 0.30 * s, 0.0, 0.0, 0.0);
		} else if (st == 5) {              // drummer: one stick after the other
			float t = TIME * 7.0 * (1.0 - calm) + own * 6.28, hit = sin(t);
			A = vec4(0.75 + 0.55 * hit * side, -0.25 * side, 0.9, -1.35 + 0.7 * sin(t - 0.5) * side);
			B = vec4(0.10, 0.10 * hit, 0.20, 0.0);
		}
		bool seat = st == 4 && act != 6;
		float nod = 0.20 + 0.35 * B.x, look = -0.85 * B.y, lift = 0.0, roll = 0.0;   // his chin is up: the camera sees a face, not a hat
		float thigh = B.z - side * B.w, knee = 2.0 * B.z + 0.15 * abs(B.w) * (1.0 + side);
		float low = 0.42 * B.z * B.z + 0.3 * B.w * B.w;   // how far the hips come down with it
		if (act == 1) {                    // walking: knees up, arms against the legs, a spring in the step
			thigh = -side * s * 0.7 + 0.12;
			knee = 0.15 + 1.1 * max(0.0, -side * c);
			lift = 0.13 * abs(c) - 0.04;
			roll = 0.07 * s;               // from one foot to the other
			B.xy += vec2(0.12, 0.20 * s);
			A.x += 0.5 * s * side;
		} else if (act == 0 || act == 2) { // waiting: a breath, a look round; on a boat he rides the swell
			if (!seat) {
				lift = 0.024 * s;
				roll = 0.03 * sin(beat * 0.5 + own * 11.0 + seed * 5.0) * (1.0 - calm);   // his weight on one leg, then on the other
				B.x += (act == 2 ? 0.07 : 0.045) * s;
				A.x += 0.06 * s;
				look += 0.45 * sin(beat * 0.5 + own * 17.0 + seed * 9.0) * (1.0 - calm);
			}
		} else if (act == 5) {             // hurt: knocked back at once, slowly upright
			float h = smoothstep(0.0, 0.18, k) * (1.0 - smoothstep(0.35, 1.0, k));
			B.x -= 0.6 * h;
			nod += 0.5 * h;
			A += vec4(0.95, -0.7 * side, 0.3, 0.5) * h;
			thigh -= side * 0.45 * h;
			low += 0.10 * h;
		} else if (act == 6) {             // falling: arms up, legs kicking
			float h = smoothstep(0.0, 0.3, k), w = 0.5 * sin(k * 17.0);
			A = mix(A, vec4(2.3 + w * side, -0.7 * side, 0.4, 0.8), h);
			thigh = mix(thigh, 0.5 - side * w, h);
			knee = mix(knee, 0.8, h);
			B.x = mix(B.x, -0.2, h);
		}
		float kneel = act == 8 ? smoothstep(0.08, 0.45, k) : 0.0;
		if (kneel > 0.0) {                 // on one knee, arms down, his head bowed
			A = mix(A, vec4(0.45, 0.0, 0.5, 0.3), kneel);
			B.x = mix(B.x, 0.3, kneel);
			B.y *= 1.0 - kneel;
			nod = mix(nod, -0.15, kneel);
			look *= 1.0 - kneel;
			thigh = mix(thigh, side > 0.0 ? 0.05 : 1.45, kneel);
			knee = mix(knee, side > 0.0 ? 1.6 : 1.5, kneel);
			low = mix(low, 0.40, kneel);
		}
		if (seat) {                        // sitting low, knees up
			thigh = 1.6;
			knee = 1.7;
			low = 0.42;
		}
		// one chain for every limb: bent at the knee or elbow, swung at the hip or shoulder, turned sideways
		vec3 mid = vec3(0.0, -0.34, -0.03), hand = vec3(0.0, -0.60, -0.06);
		float swing = A.x, aside = A.y, bend = A.z;
		if (legs) {
			mid = vec3(0.0, -0.42, 0.0);
			swing = thigh;
			aside = 0.0;
			bend = -knee;
		} else if (part == 2) {
			swing = nod;
			aside = look;
		} else if (part == 1 || part == 12) {
			swing = 0.0;
			aside = 0.0;
		}
		vec3 r = held ? hand : q - o, v = vec3(0.0);
		if (part < 3 || part == 12 || r.y > mid.y + 0.03) bend = 0.0;
		if (part == 12) {                  // cloth on him: the farther from where it is tied, the more it moves
			float d = length(r) * (1.0 - calm);
			float a = TIME * 4.2 + seed * 6.28 - d * 2.5;
			r.x += sin(a) * 0.11 * d;
			r.z += (0.5 + 0.5 * sin(a * 0.7)) * (act == 1 ? 0.3 : 0.13) * d;
		}
		r = rot_y(rot_x(rot_x(r - mid, bend) + mid, swing), aside);
		vec2 nn = vec2(swing + bend, aside);   // what the normal turns by: about x, then about y
		if (held) {                        // it points where he fights, however chest and arm are turned
			nn = vec2(A.w + B.x, -B.y * 0.9);
			v = rot_y(rot_x(q - o - hand, nn.x), nn.y);
			if (st == 1 && side > 0.0 && act == 4 && k > 0.27) v = vec3(0.0);   // the arrow has left
			v *= 1.0 - smoothstep(0.1, 0.3, act == 8 ? k : 0.0);                // what he held is on the ground and gone
		}
		q = r + v + o;
		vec3 hip = vec3(0.0, 0.85, 0.0);
		float turn = legs ? 0.0 : (part == 12 && o.y > 1.5 ? B.y * 0.2 : B.y), tilt = legs ? 0.0 : -B.x;   // what hangs from his head stays with it
		q = rot_x(rot_y(q - hip, turn), tilt) + hip;
		q.y += (legs ? 0.0 : lift) - low;
		q.z -= lunge;
		q = rot_z(q, roll);
		if (act == 6) {
			float a = k < 0.65 ? 3.55 * k * k : 1.5 - 0.14 * sin((k - 0.65) * 8.97), up = 0.0;   // on land: over on his back, and a last bounce
			if (dot(feet.xz, feet.xz) > 0.0025) {   // one of a crew: thrown overboard head over heels, to the side the ship rolls to
				float j = clamp(k * 1.25 - 0.2 * own, 0.0, 1.0);
				vec2 over = normalize(MODEL_MATRIX[0].xz) * (seed > 0.5 ? -1.0 : 1.0) * (1.5 + 2.5 * own) * j;
				fling = vec3(over.x, 4.0 * j - 7.0 * j * j, over.y) * size;
				a = (own > 0.12 ? 2.6 : -2.2) * j;
				up = 0.9;
			}
			q = rot_x(q - vec3(0.0, up, 0.0), a) + vec3(0.0, up, 0.0);
			tilt += a;
		}
		p = rot_y(q * size, face) + feet;
		n = rot_y(rot_x(rot_y(rot_x(n, nn.x), nn.y + turn), tilt), face);
	} else if (part == 8 || part == 9) {   // oars: 8 on the left (port), 9 on the right
		float s = part == 8 ? 1.0 : -1.0;
		vec3 q = p - CUSTOM1.xyz;
		q = rot_y(rot_z(q, s * 0.16 * cos(beat)), s * 0.42 * sin(beat));
		p = q + CUSTOM1.xyz;
	} else if (part == 10) {               // flags and pennants: UV.x = free end
		float w = UV.x * (1.0 - calm);
		float a = TIME * 5.0 + seed * 6.28 - UV.x * 4.0;
		p.x += sin(a) * 0.22 * w;
		p.y += sin(a * 0.7 + 1.0) * 0.10 * w;
		if (!hull) n = normalize(n + vec3(-0.25, 0.9, 0.1));   // light comes through the cloth
	} else if (part == 11) {               // sails and leaves: they only breathe
		float a = TIME * 1.3 + seed * 6.28 + CUSTOM1.w * 6.28;
		p += vec3(sin(a), 0.0, cos(a * 0.8)) * UV.x * (1.0 - calm);
	}

	if (part == 11 && CUSTOM1.y > 4.0) {   // a sail on its mast: the yard is braced round, so it never shows us its edge
		float yaw = atan(MODEL_MATRIX[2].x, MODEL_MATRIX[2].z);
		float brace = -sign(yaw) * 0.95 * smoothstep(0.0, 1.3, abs(yaw)) * (1.0 - smoothstep(1.75, 2.6, abs(yaw)));
		p = rot_y(p - CUSTOM1.xyz, brace) + CUSTOM1.xyz;
		n = rot_y(n, brace);
		if (!hull) n = normalize(n + vec3(-0.3, 1.1, 0.0));   // light comes through matting: no hard shade on it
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

	vec3 world = (MODEL_MATRIX * vec4(p, 1.0)).xyz + fling;
	vec3 view = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	v_normal = normalize(mat3(MODEL_MATRIX) * n);
	bool from_sun = PROJECTION_MATRIX[3][3] > 0.5;   // the picture of the shadows (world/light.gd): no line, nothing opened
	if (from_sun) v_gone.y = 0.0;
	v_who = part >= 1 && part <= 7 || part == 12 ? 1.0 : 0.0;
	if (hull && !from_sun) {                            // pushed out by the same width on the screen, near or far
		float px = -view.z * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * 720.0);
		view += mat3(VIEW_MATRIX) * v_normal * px * ink_px * COLOR.a * (v_who > 0.5 ? 1.0 : 0.80 + 0.45 * sin(VERTEX.x * 3.1 + VERTEX.y * 2.3 + VERTEX.z * 2.7));   // on things a line cut by hand: here fuller, there thin
	}
	float far = distance(MODEL_MATRIX[3].xz, fog_ring.xy) - fog_ring.z;
	v_gone.z = fog_ring.w * 0.8 * smoothstep(-3.0, 25.0, far);
	float glow = 0.0;
	for (int i = 0; i < lamps; i++) {
		glow = max(glow, lamp[i].w * smoothstep(1.05, 0.35, distance(MODEL_MATRIX[3].xz, lamp[i].xy) / lamp[i].z));
	}
	v_day = mix(day, max(day, lamplight), glow);
	v_gone.z *= 1.0 - 0.8 * glow;
	vec3 foot = MODEL_MATRIX[3].xyz;
	v_shade = 0.8 * cloud_at(foot.xz, 0.0);
	if (INSTANCE_CUSTOM.y > -0.1) {        // who walks into the shade of a tree gets dark with it
		vec4 chest = vec4(foot + vec3(0.0, 1.5, 0.0), 1.0);
		v_shade = max(v_shade, 0.85 * textureLod(still_map, vec2(dot(still_u, chest), dot(still_v, chest)), 0.0).a);
	}
	v_shade *= 1.0 - glow;
	v_color = COLOR.rgb;
	if (v_who > 0.5) {                     // people carry the strongest colours of the picture
		v_color = clamp(mix(vec3(dot(v_color, vec3(0.3, 0.59, 0.11))), v_color, 1.05) * 1.11 + 0.012, 0.0, 1.2);
	} else if (CUSTOM0.x > 0.5 && CUSTOM0.x < 1.5 && !hull) {   // no two trees of a wood are mixed from the same pot
		v_color *= mix(vec3(0.86, 0.93, 1.16), vec3(1.20, 1.02, 0.88), hash(floor(foot.xz * 4.0)));
	} else if (!hull && INSTANCE_CUSTOM.y < -0.5 && (abs(CUSTOM0.x - 4.0) > 0.5 && CUSTOM0.x > 2.5 && CUSTOM0.x < 5.5)) {   // nor two roofs equally old
		v_color *= mix(vec3(0.80, 0.84, 0.92), vec3(1.10, 1.05, 0.96), hash(floor(foot.xz * 4.0)));
	}
	v_at = CUSTOM0.x > 9.5 && !hull ? VERTEX : world;   // a boat carries its planks with it
	v_lay = UV;
	v_made = vec2(hull ? 0.0 : CUSTOM0.x, world.y - MODEL_MATRIX[3].y);
	v_flash = vec2(INSTANCE_CUSTOM.z > 1.5 ? INSTANCE_CUSTOM.z - 2.0 : INSTANCE_CUSTOM.z, hull ? 1.0 : 0.0);
	VERTEX = view;
	NORMAL = mat3(VIEW_MATRIX) * v_normal;
}

// an ordered screen: each of 16 neighbours goes at its own moment
float screen(vec2 at) {
	ivec2 q = ivec2(at) % 4;
	int a = q.x ^ q.y;
	return (float(((a & 1) << 3) | ((q.y & 1) << 2) | (a & 2) | ((q.y & 2) >> 1)) + 0.5) / 16.0;
}

void fragment() {
	if (v_gone.x + v_gone.y > 0.0) {
		float gone = v_gone.x;
		if (v_gone.y > 0.5) {              // nearer than he is, and over him in the picture
			vec3 he = (VIEW_MATRIX * vec4(hero.xyz, 1.0)).xyz;
			float off = length(VERTEX.xy / VERTEX.z - he.xy / he.z);
			gone = max(gone, 0.86 * (1.0 - smoothstep(0.055, 0.115, off)) * step(he.z + 0.8, VERTEX.z));
		}
		if (gone > screen(FRAGCOORD.xy)) {
			discard;
		}
	}
	vec3 n = normalize(v_normal);
	float d = dot(n, normalize(sun));
	vec3 c = v_color;
	int made = int(v_made.x + 0.5);
	if (made > 0) {                        // painted over, in the plane of the picture: the camera never turns
		vec2 q = vec2(v_at.x, v_at.y * 0.73 - v_at.z * 0.68);
		if (made == 1) {                   // leaves: short strokes of a round brush, each its own way, few in the shade; gaps at the rim
			vec2 g = q * vec2(1.25, 1.6) + vec2(0.6 * sin(q.y * 1.3), 0.5 * sin(q.x * 1.1));
			vec2 cell = floor(g);
			float h = hash(cell), h2 = fract(h * 17.0);
			vec2 f = g - cell - 0.5 - (vec2(h, h2) - 0.5) * 0.36;
			float turn = 0.5 + 1.5 * h2;
			f = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * f * vec2(1.0, 1.75);
			float dab = 1.0 - smoothstep(0.26, 0.32, length(f) + 0.08 * h2);
			d += dab * (h - 0.40) * 0.8;
			c *= mix(vec3(1.0), mix(vec3(0.76, 0.87, 0.92), vec3(1.24, 1.17, 0.82), h), dab * smoothstep(-0.35, 0.35, d));
			if (dot(n, normalize((INV_VIEW_MATRIX * vec4(-VERTEX, 0.0)).xyz)) < 0.24 - 0.40 * dab) discard;
		} else if (made == 2) {            // stone: each plane one wash, a few cuts of the knife in the shaded ones, moss wherever rain can lie
			vec4 wash = texture(brush, vec2(v_at.x + 0.7 * v_at.z, v_at.y + 0.35 * v_at.z) * vec2(0.07, 0.10));
			float dry = wash.g - 0.5;
			c *= (1.0 + 0.16 * dry) * mix(vec3(1.00, 1.00, 1.02), vec3(1.14, 1.05, 0.90), smoothstep(0.35, 0.65, wash.r));
			d += 0.16 * dry + 0.18;   // pale stone: a plane that only half sees the sun is not dark
			float cut = abs(fract(v_at.y * 0.62 + 1.1 * wash.r + 0.16 * v_at.x) - 0.5);
			c = mix(c, c * vec3(0.66, 0.66, 0.74), step(n.y, 0.80) * step(cut, 0.05) * smoothstep(0.50, 0.55, wash.a) * step(d, 0.5));
			float wool = smoothstep(0.0, 0.07, n.y * 0.85 + (wash.a - 0.5) * 1.0 + (wash.r - 0.5) * 0.7 + dry * 0.3 - 0.60);
			c = mix(c, mix(vec3(0.33, 0.44, 0.20), vec3(0.56, 0.64, 0.25), smoothstep(0.42, 0.62, wash.a + 0.4 * dry)), 0.88 * wool);
		} else if (made == 4) {            // grass: dark at the root, the sun in its tips
			c *= mix(0.72, 1.42, smoothstep(0.0, 0.95, v_made.y));
			d = max(d, 0.10) + 0.25;
		} else if (made == 10) {           // planks of a boat: seams that rise with the bow, grain along them, wet at the water line
			vec2 g = n.y < 0.75 ? vec2((v_at.y - 0.016 * v_at.z * v_at.z) * 2.1, v_at.z) : v_at.zx * vec2(0.4, 1.0);
			float dry = texture(brush, vec2(g.y * 0.045, g.x * 0.21)).g - 0.5;
			c *= 1.0 + 0.55 * dry;
			if (n.y < 0.75) {
				float row = floor(g.x), h = hash(vec2(row, 5.0));
				float seam = max(smoothstep(0.42, 0.47, abs(fract(g.x) - 0.5)), smoothstep(0.487, 0.493, abs(fract(g.y * 0.24 + h) - 0.5)));
				c *= (0.90 + 0.22 * h) * (1.0 - 0.42 * seam);
				c *= mix(vec3(0.66, 0.74, 0.74), vec3(1.0), smoothstep(0.05, 0.35, v_at.y + 0.12 * dry));
				d += 0.42;                 // the light the water throws up
			}
			d += 0.3 * dry;
		} else {                           // made by hand: laid out on the face itself
			float fine = 1.0 - smoothstep(0.10, 0.34, max(fwidth(v_lay.x), fwidth(v_lay.y)));   // far away only the large shapes stay
			if (made == 3) {               // thatch: combed down, one layer hanging over the next with a torn edge
				float dry = texture(brush, vec2(v_lay.y * 0.05, v_lay.x * 0.085)).g - 0.5;
				float t = fract(v_lay.y * 0.80 + 0.42 * dry + 0.05 * sin(v_lay.x * 1.9) + 0.03 * sin(v_lay.x * 7.3));
				float under = smoothstep(0.80, 0.93, t);
				c *= (1.0 + 0.60 * dry) * mix(vec3(1.0), vec3(0.70, 0.67, 0.72), under * fine) * (1.0 + 0.16 * (1.0 - smoothstep(0.0, 0.3, t)));
				d += 0.30 * dry - 0.12 * under;
			} else if (made == 5) {        // scale tiles, each row laid half a tile on
				vec2 g = vec2(v_lay.x * 1.55, v_lay.y * 2.35);
				float row = floor(g.y);
				vec2 f = vec2(fract(g.x + 0.5 * mod(row, 2.0)) - 0.5, g.y - row);
				float rim = 2.2 * f.x * f.x;   // its lower edge is round
				float over = step(rim, f.y);
				float h = hash(vec2(floor(g.x + 0.5 * mod(row, 2.0)) + 31.0 * over, row) + (1.0 - over) * vec2(floor(f.x + 0.5), 7.0));
				float line = 1.0 - smoothstep(0.07, 0.17, abs(f.y - rim));
				float wash = texture(brush, v_lay * 0.045).r;
				c *= mix(1.0, 0.85 + 0.30 * h, fine) * mix(vec3(0.84, 0.90, 0.94), vec3(1.14, 1.04, 0.94), wash);
				c *= mix(1.0, 0.55, line * fine);
				d += (0.16 - 0.3 * line) * fine;
			} else if (made == 6) {        // bricks: a few stand out, the joints come and go like in a worn woodblock
				vec2 g = vec2(v_lay.x * 0.72, v_lay.y * 1.75);
				float row = floor(g.y);
				g.x += 0.5 * mod(row, 2.0);
				vec2 f = abs(fract(g) - 0.5);
				float h = hash(vec2(floor(g.x), row));
				vec4 w = texture(brush, v_lay * vec2(0.05, 0.07));
				float joint = max(smoothstep(0.40, 0.46, f.y), smoothstep(0.455, 0.48, f.x));
				c *= mix(1.0, mix(0.90, 1.08, h) - 0.26 * step(0.88, h), fine) * mix(vec3(0.86, 0.88, 0.96), vec3(1.10, 1.03, 0.94), w.r);
				c *= 1.0 - 0.34 * joint * fine * smoothstep(0.42, 0.56, w.a);
				d += 0.3 * (w.g - 0.5);
			} else if (made == 7) {        // clay: a wash with water stains, layers where it was beaten, bits of straw
				vec4 w = texture(brush, v_lay * vec2(0.055, 0.16));
				c *= mix(vec3(0.86, 0.87, 0.90), vec3(1.09, 1.05, 0.98), smoothstep(0.34, 0.66, w.r)) * (1.0 + 0.30 * (w.g - 0.5));
				float layer = abs(fract(v_lay.y * 0.95 + 0.5 * w.r) - 0.5);
				c *= 1.0 - 0.20 * (1.0 - smoothstep(0.03, 0.08, layer)) * smoothstep(0.46, 0.56, w.a);
				vec2 cell = floor(v_lay * vec2(1.6, 3.1));
				vec2 f = fract(v_lay * vec2(1.6, 3.1)) - 0.5;
				c *= 1.0 + 0.22 * fine * step(0.80, hash(cell)) * step(abs(f.x), 0.28) * step(abs(f.y + f.x * (hash(cell + 3.0) - 0.5)), 0.13);
			} else if (made == 8) {        // planks: no two from the same tree, the grain runs along
				float g = v_lay.x * 1.35;
				float h = hash(vec2(floor(g), 3.0));
				float dry = texture(brush, vec2(v_lay.y * 0.035 + h, v_lay.x * 0.10)).g - 0.5;
				c *= mix(1.0, 0.80 + 0.36 * h, fine) * (1.0 + 0.55 * dry);
				c *= 1.0 - 0.50 * smoothstep(0.43, 0.47, abs(fract(g) - 0.5)) * fine;
				d += 0.3 * dry;
			} else {                       // woven bamboo: over two, under two
				vec2 g = v_lay * 1.9;
				float turn = mod(floor(g.x) + floor(g.y), 2.0);
				float slat = fract((turn > 0.5 ? g.x : g.y) * 2.0);
				c *= mix(1.0, mix(0.86, 1.10, turn) * (1.0 - 0.28 * step(0.78, slat)), fine);
			}
		}
	}
	// three blocks of colour; the shade is cool, like a second woodblock printed over the first, the light warm
	vec3 dark = mix(shade_tone * 0.72, mix(shade_tone, dot(shade_tone, vec3(0.34)) * vec3(1.24, 0.98, 1.02), 0.62), v_who);   // a face in the shade is still a face, and warm: skin and red cloth never turn grey
	vec3 half_ = mix(shade_tone, sun_tone, 0.50) * mix(0.90, 1.0, v_who);
	vec3 lit = mix(dark, half_, smoothstep(-0.10, 0.03, d));
	lit = mix(lit, sun_tone * mix(0.97, 1.04, v_who), smoothstep(0.32, 0.44, d));
	lit = mix(lit, min(lit, mix(dark, half_, 0.30)), v_shade * (1.0 - 0.45 * v_who));
	lit *= mix(mix(vec3(0.64, 0.66, 0.80), vec3(0.84, 0.82, 0.90), v_who), vec3(1.0), made == 4 ? 1.0 : smoothstep(-0.3, 1.5, max(v_made.y, v_at.y - 0.6)));   // darker at the foot: it stands on the ground
	// the sun catches the edge that is turned to it
	float rim = smoothstep(0.55, 0.82, 1.0 - abs(normalize(NORMAL).z)) * smoothstep(0.10, 0.45, d) * (1.0 - v_shade) * v_who;
	c = (c * lit + rim * (c * 0.55 + 0.06) * sun_tone) * v_day;
	c = mix(c, mix(ink, v_color * 0.22, 0.45) * mix(vec3(1.0), v_day, 0.5), v_flash.y);
	c = mix(c, mist * mix(vec3(1.0), day, 0.7), v_gone.z);
	c = frame(c, SCREEN_UV, -VERTEX.z, mist, day);
	ALBEDO = mix(c, paper, v_flash.x);
}
