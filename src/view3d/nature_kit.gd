extends RefCounted
## What the plants, rocks and boats of all battles share: blades of grass that sway, boulders, palm leaves, and a plain
## crew. A man of a crew costs about 150 triangles (a soldier of his own model 450): one beam to a limb, no face, no feet.
## He has the joints of figure_kit.gd, so toon.gdshader rows, aims and throws him overboard like the others.
## Nothing here is a source: clothes of a crew follow the sheets in docs/research/3d-*.md, see each model's own head.

const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Ship := preload("res://src/view3d/ship_kit.gd")
const IRON := Color("dcdacb")
const INK := Color("241512")
const ROPE := Color("c9ae7c")
const CREW := 1.45   # people are drawn larger than life on boats


# ---------------------------------------------------------------- people

## look, all optional: {skin, coat, legs: Color, hem: 0.62, plates: Color (armour over the chest), sash: Color, sleeve: Color,
##   hat: "band" | "helmet" | "cap" | "four" | "felt" | "fur" | "cone" | "leaf" | "kepi" | "boater" | "bare", hat_tone, tuft: Color,
##   held: "spear" | "bow" | "crossbow" | "musket" | "pole" | "oar" | "none" (rows), shield: Color}
static func man(k: MeshKit, look: Dictionary) -> void:
	var skin: Color = look.get("skin", Color("dfa671"))
	var coat: Color = look.get("coat", skin)
	var what := str(look.get("held", "none"))
	var hem := float(look.get("hem", 0.62))
	k.stance = {"musket": 3, "pole": 2}.get(what, Figure.STANCE.get(what, 4))
	var wide := Basis.from_scale(Figure.WIDE)
	k.tone = look.get("legs", skin)
	for s: float in [-1.0, 1.0]:
		k.part(MeshKit.P_LEG_L if s < 0.0 else MeshKit.P_LEG_R, Vector3(0.15 * s, 0.85, 0.0))
		k.beam(Vector3(0.17 * s, 0.0, 0.0), Vector3(0.14 * s, 0.86, 0.0), 0.24, 0.27, Vector3.FORWARD)
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = coat
	k.lathe(PackedVector2Array([Vector2(0.30 + (0.85 - hem) * 0.4, hem), Vector2(0.29, 0.95), Vector2(0.36, 1.3), Vector2(0.17, 1.5)]), 6, Vector3.ZERO, wide)
	if look.get("plates") is Color:
		k.tone = look["plates"]
		k.lathe(PackedVector2Array([Vector2(0.40, 0.74), Vector2(0.40, 1.26)]), 6, Vector3.ZERO, wide)
	if look.get("sash") is Color:
		k.tone = look["sash"]
		k.lathe(PackedVector2Array([Vector2(0.35, 0.82), Vector2(0.34, 0.97)]), 6, Vector3.ZERO, wide)
	k.tone = look.get("sleeve", coat)
	for s: float in [-1.0, 1.0]:
		var at := Figure.SHOULDER_L if s < 0.0 else Figure.SHOULDER_R
		k.part(MeshKit.P_ARM_L if s < 0.0 else MeshKit.P_ARM_R, at)
		k.beam(at + Vector3(-0.05 * s, 0.1, 0), at + Figure.HAND, 0.2, 0.2, Vector3.FORWARD)
	k.part(MeshKit.P_HEAD, Vector3(0, 1.45, 0))
	k.tone = skin
	k.lathe(PackedVector2Array([Vector2(0.2, 1.42), Vector2(0.3, 1.86)]), 6)
	_hat(k, str(look.get("hat", "bare")), look.get("hat_tone", INK), look.get("tuft"))
	if look.get("shield") is Color:
		k.part(MeshKit.P_HELD, Figure.SHOULDER_L)
		k.tone = look["shield"]
		k.box(Vector3(0.7, 1.15, 0.1), Figure.HAND_L + Vector3(0.05, 0.0, -0.18))
	_held(k, what)
	k.part(MeshKit.P_BODY)


static func _hat(k: MeshKit, kind: String, tone: Color, tuft: Variant) -> void:
	k.tone = tone
	match kind:
		"band":     # hair in a knot, a cloth round the brow
			k.lathe(PackedVector2Array([Vector2(0.35, 1.74), Vector2(0.34, 1.9)]), 6)
			k.tone = INK
			k.lathe(PackedVector2Array([Vector2(0.3, 1.88), Vector2(0.13, 2.18)]), 5)
		"helmet":
			k.lathe(PackedVector2Array([Vector2(0.38, 1.68), Vector2(0.33, 1.96), Vector2(0.06, 2.16)]), 6)
		"cap":
			k.lathe(PackedVector2Array([Vector2(0.34, 1.74), Vector2(0.27, 2.08)]), 6)
		"four":     # the leather cap with four corners: wide below, narrow and flat on top
			k.lathe(PackedVector2Array([Vector2(0.43, 1.74), Vector2(0.24, 2.12)]), 4)
		"cone":     # wide, low and blunt
			k.lathe(PackedVector2Array([Vector2(0.58, 1.78), Vector2(0.5, 1.87), Vector2(0.16, 2.06)]), 7)
		"leaf":     # the pointed hat of palm leaf, 19th century and later only
			k.lathe(PackedVector2Array([Vector2(0.6, 1.72), Vector2(0.02, 2.22)]), 8)
		"kepi":
			k.lathe(PackedVector2Array([Vector2(0.34, 1.76), Vector2(0.28, 2.08)]), 6)
			k.tone = INK
			k.box(Vector3(0.42, 0.05, 0.2), Vector3(0, 1.79, -0.36))
		"felt":     # a round hat with a narrow brim
			k.lathe(PackedVector2Array([Vector2(0.5, 1.76), Vector2(0.47, 1.84)]), 7)
			k.lathe(PackedVector2Array([Vector2(0.33, 1.82), Vector2(0.22, 2.1)]), 6)
		"fur":      # a round iron or felt cap in a brim of fur
			k.lathe(PackedVector2Array([Vector2(0.42, 1.7), Vector2(0.42, 1.88)]), 6)
			k.tone = Color("3c4650")
			k.lathe(PackedVector2Array([Vector2(0.32, 1.86), Vector2(0.06, 2.22)]), 6)
		"boater":   # a sailor's straw hat: flat brim, low flat crown, black band
			k.lathe(PackedVector2Array([Vector2(0.52, 1.78), Vector2(0.52, 1.84)]), 7)
			k.lathe(PackedVector2Array([Vector2(0.32, 1.84), Vector2(0.3, 2.06)]), 5)
			k.tone = INK
			k.lathe(PackedVector2Array([Vector2(0.36, 1.83), Vector2(0.355, 1.93)]), 5)
		_:          # short hair
			k.tone = INK
			k.lathe(PackedVector2Array([Vector2(0.32, 1.74), Vector2(0.29, 1.9), Vector2(0.15, 1.98)]), 6)
	if tuft is Color:
		k.tone = tuft
		k.lathe(PackedVector2Array([Vector2(0.13, 2.1), Vector2(0.04, 2.42)]), 4)


static func _held(k: MeshKit, what: String) -> void:
	var h := Figure.HAND_R
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	match what:
		"spear", "pole":
			k.tone = Color("8a5a30") if what == "spear" else Color("d8b56a")
			k.beam(h + Vector3(0, -0.85 if what == "spear" else -1.5, 0), h + Vector3(0, 1.45, 0), 0.08, 0.08, Vector3.FORWARD)
			if what == "spear":
				k.tone = IRON
				k.lathe(PackedVector2Array([Vector2(0.14, 1.4), Vector2(0.01, 2.0)]), 4, h)
		"oar":
			k.tone = Color("a8763e")
			k.beam(h + Vector3(0, -0.55, 0), h + Vector3(0, 0.9, 0), 0.08, 0.08, Vector3.FORWARD)
			k.beam(h + Vector3(0, 0.8, 0), h + Vector3(0, 1.65, 0), 0.34, 0.07, Vector3.FORWARD)
		"crossbow":
			k.tone = Color("7a4a26")
			k.beam(h + Vector3(0, -0.3, 0), h + Vector3(0, 0.75, 0), 0.12, 0.13, Vector3.FORWARD)
			k.tone = INK
			k.beam(h + Vector3(-0.6, 0.5, 0), h + Vector3(0.6, 0.5, 0), 0.1, 0.09, Vector3.FORWARD)
		"musket":
			k.tone = Color("6b3f22")
			k.beam(h + Vector3(0, -0.45, 0), h + Vector3(0, 0.7, 0), 0.13, 0.11, Vector3.FORWARD)
			k.tone = Color("8f959c")
			k.beam(h + Vector3(0, 0.7, 0), h + Vector3(0, 1.75, 0), 0.06, 0.06, Vector3.FORWARD)
		"bow":
			k.part(MeshKit.P_HELD, Figure.SHOULDER_L)
			h = Figure.HAND_L
			k.tone = Color("d4682f")
			k.tube(PackedVector3Array([h + Vector3(0, -0.85, 0.28), h + Vector3(0, -0.4, -0.05), h + Vector3(0, 0.4, -0.05), h + Vector3(0, 0.85, 0.28)]), 0.06, -1.0, 3)


## Several of them: each place is [x, y, z, eighths of a turn, look].
static func crew(k: MeshKit, places: Array, size := CREW) -> void:
	for i in places.size():
		var p: Array = places[i]
		k.place(man.bind(p[4]), Vector3(p[0], p[1], p[2]), size, int(p[3]), fposmod(0.37 * i, 0.99))


## Pairs of rowers on the thwarts at `zs`, each with his oar (`y` = the deck they sit on).
static func rowers(k: MeshKit, s: Ship, zs: Array, look: Dictionary, y: float, long := 2.0, apart := 0.0) -> void:
	for i in zs.size():
		var z: float = zs[i]
		if apart <= 0.0:
			k.place(man.bind(look), Vector3(0, y, z), CREW, 0, 0.1 * i)
		for d: float in [-1.0, 1.0]:
			if apart > 0.0:
				k.place(man.bind(look), Vector3(apart * d, y, z), CREW, 0, 0.1 * i)
			oar(k, s.gun(z - 0.6, d, 0.04), d, long, 0.1 * i)


## As light_boat.gd draws it, two beams.
static func oar(k: MeshKit, lock: Vector3, s: float, long: float, phase := 0.0) -> void:
	k.part(MeshKit.P_OAR_L if s < 0.0 else MeshKit.P_OAR_R, lock, phase)
	k.tone = Color("b98a4e")
	var out := Vector3(s * 0.93, -0.36, 0.0)
	k.beam(lock - out * 0.5, lock + out * long, 0.1, 0.1)
	k.tone = Color("d9b273")
	k.beam(lock + out * (long - 0.6), lock + out * (long + 0.3), 0.36, 0.07)
	k.part(MeshKit.P_BODY)


# ---------------------------------------------------------------- ships

## One colour over the whole deck, so that the planks do not lie on the black of the hull.
static func floor_(s: Ship, z0: float, z1: float, tone: Color) -> void:
	for a: Array in s.pieces(z0, z1):
		var p := s.rib(a[0])
		var q := s.rib(a[1])
		s.patch(tone, Vector3(-p[1] + 0.12, p[2] - s.deck, a[0]), Vector3(p[1] - 0.12, p[2] - s.deck, a[0]), Vector3(q[1] - 0.12, q[2] - s.deck, a[1]), Vector3(-q[1] + 0.12, q[2] - s.deck, a[1]), Vector3.UP, 0.01)


## A flat fin from `at` towards `to`, narrow at the root, `w` wide and cut slantwise at the end.
static func fin(k: MeshKit, at: Vector3, to: Vector3, w: float, thick := 0.14) -> void:
	var d := (to - at).normalized()
	var up := Vector3.RIGHT.cross(d).normalized()
	var x := Vector3.RIGHT * thick * 0.5
	var ribs := []
	for q: Array in [[at, 0.25, 0.25], [at.lerp(to, 0.6), 0.42, 0.42], [to, 0.5, 0.12]]:
		var c: Vector3 = q[0]
		ribs.append(PackedVector3Array([c - x - up * w * q[2], c + x - up * w * q[2], c + x + up * w * q[1], c - x + up * w * q[1]]))
	k.loft(ribs)

## A pennant on a pole: `wide` along +Z, `tall` down.
static func pennant(k: MeshKit, at: Vector3, h: float, tone: Color, wide: float, tall: float, phase := 0.0) -> void:
	k.tone = Color("5e3d17")
	k.cylinder(0.08, h, at, 4, 0.05)
	k.part(MeshKit.P_FLAG, Vector3.ZERO, phase)
	k.tone = tone
	k.cloth(at + Vector3(0.05, h - 0.1, 0.05), Vector3(0.16 * wide, -0.06 * wide, wide), Vector3(0, -tall, 0), 3, 1)
	k.part(MeshKit.P_BODY)


## A mast and what holds it, falling when the ship breaks. `stays` = where its ropes end.
static func mast(k: MeshKit, foot: Vector3, top: float, r: float, stays: Array, tone := Color("7a5230")) -> Vector3:
	var head := Vector3(foot.x, top, foot.z)
	k.part(MeshKit.P_FLAG, head)
	k.tone = tone
	k.cylinder(r, top - foot.y, foot, 6, r * 0.5)
	var was := k.line
	k.line = 0.45
	k.tone = ROPE
	for to: Vector3 in stays:
		k.tube(PackedVector3Array([head - Vector3(0, 0.3, 0), to]), 0.045, -1.0, 3)
	k.line = was
	k.part(MeshKit.P_BODY)
	return head


## A sail of matting stiffened with battens, narrower at the top, the upper edge peaked: the lug sail of a junk.
## `head` = masthead, `half` = half its width at the foot, `down` its height, its top `drop` below the head.
static func battened(k: MeshKit, head: Vector3, half: float, down: float, drop: float, tone: Color, stick: Color, rows := 5) -> void:
	k.part(MeshKit.P_SAIL, head)
	var z := -0.28
	var at := func(u: float, v: float, off: float) -> Vector3:
		var w := half * lerpf(0.72, 1.0, minf(v * 1.6, 1.0))
		return head + Vector3(w * u + half * 0.18, -drop - down * v + (1.0 - v) * 0.16 * half * (u + 1.0), z - 0.35 * (1.0 - u * u) * sin(v * PI) + off)
	var pts := PackedVector3Array()
	var t := PackedInt32Array()
	for off: float in [0.0, 0.07]:
		for j in rows + 1:
			for u: float in [-1.0, 0.0, 1.0]:
				pts.append(at.call(u, float(j) / rows, off))
	var n := (rows + 1) * 3
	for j in rows:
		for i in 2:
			var a := j * 3 + i
			t.append_array([a, a + 1, a + 4, a, a + 4, a + 3, n + a, n + a + 4, n + a + 1, n + a, n + a + 3, n + a + 4])
		var e := j * 3
		t.append_array([e, e + 3, n + e + 3, e, n + e + 3, n + e, e + 5, e + 2, n + e + 2, e + 5, n + e + 2, n + e + 5])
	for i in 2:
		var b := rows * 3 + i
		t.append_array([i + 1, i, n + i, i + 1, n + i, n + i + 1, b, b + 1, n + b + 1, b, n + b + 1, n + b])
	MeshKit._outward(pts, t)
	k.tone = tone
	var was := k.line
	k.solid(pts, t)
	# before and behind: panels of matting of different age, the seams between their strips, one patch of new cloth
	k.line = 0.0
	for side: float in [-1.0, 1.0]:
		for j in rows:
			for u: float in [-1.0, -0.5, 0.0, 0.5]:
				var age := (j * 3 + int(u * 2.0 + 2.0) * 2) % 5
				k.tone = tone.lerp(Color("a8642e"), 0.6) if j == rows - 2 and u == 0.0 else tone.darkened([0.02, 0.10, 0.0, 0.15, 0.06][age])
				var q := PackedVector3Array()
				for c: Vector2 in [Vector2(u + 0.015, j + 0.08), Vector2(u + 0.485, j + 0.08), Vector2(u + 0.485, j + 0.92), Vector2(u + 0.015, j + 0.92)]:
					q.append((at.call(c.x, c.y / rows, 0.035 + 0.06 * side) as Vector3))
				var w := PackedInt32Array([0, 1, 2, 0, 2, 3])
				if ((q[2] - q[0]).cross(q[1] - q[0]).z > 0.0) != (side > 0.0):
					w = PackedInt32Array([0, 2, 1, 0, 3, 2])
				k.solid(q, w)
	k.line = 0.4      # the sheets: a rope from the end of each batten, gathered at the deck
	k.tone = ROPE
	for j in range(1, rows + 1):
		k.beam(at.call(1.06, float(j) / rows, 0.03), at.call(0.82, 1.0, 0.03) + Vector3(0, -1.1, 1.3), 0.045, 0.045)
	k.line = was
	k.tone = stick
	for j in rows + 1:
		k.line = was if j == 0 or j == rows else 0.5
		var v := float(j) / rows
		k.beam(at.call(-1.06, v, 0.03), at.call(0.0, v, 0.03), 0.16, 0.16)
		k.beam(at.call(0.0, v, 0.03), at.call(1.06, v, 0.03), 0.16, 0.16)
	k.line = was
	k.part(MeshKit.P_BODY)


## An arched roof of matting from z0 to z1 (never across 0), `w` half wide, its foot at y, `h` high.
static func mat_roof(k: MeshKit, s: Ship, z0: float, z1: float, w: float, y: float, h: float, tone: Color, weave: Color, hoops := 2) -> void:
	k.tone = tone
	k.loft([_arch(z0, w, y, h), _arch(z1, w, y, h)])
	var step := (z1 - z0) / (hoops * 2 + 1)
	for j in hoops:
		var a := _arch(z0 + step * (2 * j + 1), w, y, h)
		var b := _arch(z0 + step * (2 * j + 2), w, y, h)
		for i in range(1, a.size() - 1):
			s.patch(weave, a[i], a[i + 1], b[i + 1], b[i], Vector3(a[i].x + a[i + 1].x, 0.6, 0), 0.03)


static func _arch(z: float, w: float, y: float, h: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-w, y, z), Vector3(w, y, z), Vector3(w * 0.95, y + h * 0.5, z), Vector3(w * 0.52, y + h, z), Vector3(-w * 0.52, y + h, z), Vector3(-w * 0.95, y + h * 0.5, z)])


## A parasol on a pole: `tiers` cloths one above the other.
static func parasol(k: MeshKit, at: Vector3, h: float, r: float, tone: Color, trim: Color, tiers := 1) -> void:
	k.tone = Color("8a5a30")
	k.cylinder(0.08, h, at, 4)
	for i in tiers:
		var q := r * (1.0 - 0.28 * i)
		k.tone = trim
		k.lathe(PackedVector2Array([Vector2(q, -0.35), Vector2(q, -0.05)]), 8, at + Vector3(0, h + 0.55 * i, 0))
		k.tone = tone
		k.lathe(PackedVector2Array([Vector2(q * 1.04, -0.06), Vector2(0.06, 0.5)]), 8, at + Vector3(0, h + 0.55 * i, 0))


# ---------------------------------------------------------------- plants and stones

## One blade of grass standing at `foot`, `w` wide: 4 triangles. Its tip sways by `sway` metres; call inside part(P_SAIL).
static func blade(k: MeshKit, foot: Vector3, tip: Vector3, w: float, sway := 0.12) -> void:
	var d := tip - foot
	var out := Vector3(d.x, 0, d.z)
	out = out.normalized() if out.length() > 0.01 else Vector3.BACK
	var side := out.cross(Vector3.UP)
	var pts := PackedVector3Array([foot - side * w * 0.5 - out * w * 0.2, foot + side * w * 0.5 - out * w * 0.2, foot + out * w * 0.5, tip])
	var t := PackedInt32Array([0, 1, 2, 0, 3, 1, 1, 3, 2, 2, 3, 0])
	MeshKit._outward(pts, t)
	k.solid(pts, t, PackedFloat32Array([0, 0, 0, sway]))


## A plume, a cob, a fruit: two pyramids foot to foot, 8 triangles.
static func spindle(k: MeshKit, a: Vector3, b: Vector3, w: float, sway := 0.0, at := 0.4) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized() * w * 0.5
	var v := d.cross(u)
	var m := a.lerp(b, at)
	var pts := PackedVector3Array([a, m + u, m + v, m - u, m - v, b])
	var t := PackedInt32Array()
	for i in 4:
		t.append_array([0, 1 + i, 1 + (i + 1) % 4, 5, 1 + (i + 1) % 4, 1 + i])
	MeshKit._outward(pts, t)
	k.solid(pts, t, PackedFloat32Array([sway, sway, sway, sway, sway, sway]))


## A boulder: uneven rings, flat faces. `profile` = (radius, height) from below; no corner lies outside the widest radius.
static func boulder(k: MeshKit, at: Vector3, profile: PackedVector2Array, sides: int, salt: float, lean := Vector3.ZERO) -> void:
	var rings := []
	for j in profile.size():
		var q := profile[j]
		var ring := PackedVector3Array()
		for i in sides:
			var a := TAU * i / sides + salt
			var w := q.x * (0.89 + 0.11 * sin(i * 2.7 + salt * 3.0 + j * 0.6))
			ring.append(at + lean * q.y + Vector3(cos(a) * w, q.y * (1.0 + (0.10 * sin(i * 1.9 + salt) if j > 0 else 0.0)), sin(a) * w))
		rings.append(ring)
	k.loft(rings)


## A long leaf with a fold down its middle, from `from` over `mid` to `tip`: 14 triangles.
static func leaf(k: MeshKit, from: Vector3, mid: Vector3, tip: Vector3, w: float, thick := 0.12) -> void:
	var out := Vector3(tip.x - from.x, 0, tip.z - from.z)
	out = out.normalized() if out.length() > 0.01 else Vector3.BACK
	var side := out.cross(Vector3.UP)
	var ribs := []
	for q: Array in [[from, 0.16], [mid, 0.5], [tip, 0.08]]:
		var h: float = w * q[1]
		ribs.append(PackedVector3Array([q[0] - side * h - Vector3(0, thick * 1.6, 0), q[0] + side * h - Vector3(0, thick * 1.6, 0), q[0] + Vector3(0, thick * 0.4, 0)]))
	k.loft(ribs)


# ---------------------------------------------------------------- what a painter does with leaves

## Leaves as one sees them: thin, both sides, each corner its own colour. `up` = how much every side turns to the sky (light
## goes through a leaf: none of them is black from below). No ink line. Triangles: twice as many as in `t`.
static func sheet(k: MeshKit, pts: PackedVector3Array, t: PackedInt32Array, tones: PackedColorArray, up := 0.6, sway := PackedFloat32Array()) -> void:
	var both := t.duplicate()
	for i in range(0, t.size(), 3):
		both.append_array([t[i], t[i + 2], t[i + 1]])
	var was := [k.line, k.soft]
	k.line = 0.0
	k.soft = 0.0
	var at := k._v.size()
	k.solid(pts, both, sway)
	k.line = was[0]
	k.soft = was[1]
	for i in both.size():
		var n := k._n[at + i]
		var under := n.y < 0.0
		k._n[at + i] = (n * (-0.35 if under else 1.0) + Vector3.UP * up).normalized()
		var c := tones[both[i]]
		k._c[at + i] = c * Color(0.74, 0.84, 0.88) if under else c


## A wash over everything built since `from`: times `low` at height y0, times `high` at y1. The ink line keeps its colour.
static func wash(k: MeshKit, from: int, y0: float, y1: float, low: Color, high: Color) -> void:
	for i in range(from, k._v.size()):
		if k._c0[i * 4 + 3] < 50.0:
			var c := k._c[i]
			var w := low.lerp(high, clampf((k._v[i].y - y0) / (y1 - y0), 0.0, 1.0))
			k._c[i] = Color(c.r * w.r, c.g * w.g, c.b * w.b, c.a)


## The white plume of "lau" at the end of a stem that leans towards `out`: light goes through it, it has no dark side.
static func lau(k: MeshKit, tip: Vector3, out: Vector3, w: float, sway: float) -> void:
	var from := k._v.size()
	k.tone = Color("fbf0d2")
	k.soft = 1.0
	spindle(k, tip + Vector3(0, -0.45, 0) - out * 0.28, tip + Vector3(0, 0.95, 0) + out * 0.28, w, sway, 0.35)
	k.soft = 0.0
	wash(k, from, tip.y - 0.4, tip.y + 0.7, Color(0.84, 0.74, 0.62), Color(1.05, 1.02, 0.98))
	for i in range(from, k._v.size()):
		k._n[i] = (k._n[i] * 0.5 + Vector3.UP).normalized()


const UNDER := Color(0.70, 0.80, 0.88)   # the foot of a cloud of leaves: cool
const OVER := Color(1.12, 1.15, 0.96)    # its head: the sun in it

## A cloud of leaves with its underside at `at`: uneven, flat below, dark and cool there, warm on its head. 4 x `sides` triangles.
static func puff(k: MeshKit, at: Vector3, r: float, h: float, tone: Color, salt := 0.0, sides := 7, made := MeshKit.M_LEAF) -> void:
	var was := [k.made, k.soft, k.line]
	k.made = made
	k.soft = 1.0
	k.line = 0.0
	k.tone = tone
	var from := k._v.size()
	var pts := PackedVector3Array([at + Vector3(0, h * 0.04, 0)])
	for j in 2:
		for i in sides:
			var a := TAU * (i + 0.5 * j) / sides + salt
			var w := r * (1.0 if j == 0 else 0.76) * ((1.04 if (i + j) % 2 == 0 else 0.84) + 0.08 * sin(i * 2.9 + salt * 5.0 + j))
			pts.append(at + Vector3(cos(a) * w, h * ((0.30 if j == 0 else 0.76) + 0.05 * sin(i * 1.7 + salt)), sin(a) * w))
	pts.append(at + Vector3(0, h, 0))
	var t := PackedInt32Array()
	var top := pts.size() - 1
	for i in sides:
		var i2 := (i + 1) % sides
		t.append_array([0, 1 + i, 1 + i2, 1 + i, 1 + sides + i, 1 + i2, 1 + i2, 1 + sides + i, 1 + sides + i2, top, 1 + sides + i2, 1 + sides + i])
	MeshKit._outward(pts, t)
	k.solid(pts, t)
	wash(k, from, at.y + h * 0.08, at.y + h * 0.92, UNDER, OVER)
	k.made = was[0]
	k.soft = was[1]
	k.line = was[2]


## A bough of bamboo: thin, along four points, narrow leaves hanging from it in tufts, paler towards the tip.
## 8 x `tufts` triangles.
static func plume(k: MeshKit, path: PackedVector3Array, w: float, tone: Color, sway := 0.1, tufts := 2) -> void:
	var out := path[3] - path[0]
	out.y = 0.0
	out = out.normalized()
	var side := out.cross(Vector3.UP)
	var pts := PackedVector3Array()
	var t := PackedInt32Array()
	var tones := PackedColorArray()
	var far := PackedFloat32Array()
	for j in range(3 - tufts, 3):
		var a := path[j]
		var b := path[j + 1]
		for s: float in [-1.0, 1.0]:
			for l in 2:   # one leaf goes out, one hangs
				var n := pts.size()
				var at := a.lerp(b, 0.15 + 0.4 * l)
				var tip := at.lerp(b, 0.6) + side * s * w * (0.62 if l == 0 else 0.30) + out * w * 0.16 - Vector3(0, w * (0.30 if l == 0 else 0.72), 0)
				var wide := (b - a).normalized() * w * 0.17
				pts.append_array([at - wide, at + wide, tip])
				t.append_array([n, n + 1, n + 2] if s > 0.0 else [n, n + 2, n + 1])
				var c := tone * (0.86 + 0.13 * j + (0.0 if l else 0.10))
				tones.append_array([c * 0.86, c, c.lerp(Color("dbe07c"), 0.35)])
				far.append_array([sway * j * 0.4, sway * j * 0.4, sway * (j * 0.4 + 0.5)])
	sheet(k, pts, t, tones, 0.6, far)


## A feathered palm leaf, `long` metres: up by `rise`, over, down by `drop`; leaflets hang from both sides of its rib like a comb.
## 4 x `segs` triangles.
static func feather(k: MeshKit, from: Vector3, out: Vector3, long: float, rise: float, drop: float, w: float, tone: Color, segs := 5, sway := 0.0) -> void:
	var side := out.cross(Vector3.UP).normalized()
	var rib := func(u: float) -> Vector3: return from + out * long * u * (1.0 - 0.12 * u) + Vector3(0, rise * sin(minf(u * 1.35, 1.0) * PI * 0.5) * (1.0 - u * u) - drop * u * u * u, 0)
	var pts := PackedVector3Array()
	var t := PackedInt32Array()
	var tones := PackedColorArray()
	var far := PackedFloat32Array()
	for i in segs:
		var a: Vector3 = rib.call(0.10 + 0.90 * i / segs)
		var b: Vector3 = rib.call(0.10 + 0.90 * (i + 1.0) / segs)
		var u := (i + 0.7) / segs
		var wide := w * (0.45 + 1.1 * sin(u * PI) * 0.9) * (1.0 if i < segs - 1 else 0.5)
		for s: float in [-1.0, 1.0]:
			var n := pts.size()
			pts.append_array([a, b, b + (b - a) * 0.55 + side * s * wide - Vector3(0, wide * 0.62, 0)])
			t.append_array([n, n + 1, n + 2] if s > 0.0 else [n, n + 2, n + 1])
			tones.append_array([tone * 1.28, tone * 1.34, tone.lerp(Color("a7b24e"), 0.25) * (0.80 + 0.12 * (i % 2))])
			far.append_array([sway * u, sway * u, sway * u * 1.4])
	sheet(k, pts, t, tones, 0.55, far)


## A fan of `n` stiff fingers on a stalk; `out` its direction. 4 x n triangles.
static func fan(k: MeshKit, c: Vector3, out: Vector3, long: float, tone: Color, n := 6, wide := 1.15) -> void:
	var side := out.cross(Vector3.UP).normalized()
	var up := side.cross(out).normalized()
	var hub := c + out * long * 0.30
	var pts := PackedVector3Array([hub])
	var tones := PackedColorArray([tone * 1.35])
	var t := PackedInt32Array()
	for i in n * 2 + 1:
		var a := lerpf(-wide, wide, i / (n * 2.0)) * 1.25
		var tip := i % 2 == 1
		var d := (out * cos(a) + side * sin(a)) * long * (0.78 if tip else 0.46)
		pts.append(hub + d + up * (0.05 if tip else -0.05) * long - Vector3(0, 0.16 * long * absf(sin(a)) if tip else 0.0, 0))
		tones.append(tone * (1.12 if tip else 0.78))
		if i > 0:
			t.append_array([0, i, i + 1])
	sheet(k, pts, t, tones, 0.5)


## A banana leaf: a pale rib, broad to the end, torn by the wind. 8 x `segs` triangles.
static func paddle(k: MeshKit, from: Vector3, out: Vector3, long: float, rise: float, drop: float, w: float, tone: Color, segs := 3, salt := 0.0) -> void:
	var side := out.cross(Vector3.UP).normalized()
	var rib := func(u: float) -> Vector3: return from + out * long * u + Vector3(0, rise * sin(u * PI * 0.62) - drop * u * u, 0)
	var pts := PackedVector3Array()
	var t := PackedInt32Array()
	var tones := PackedColorArray()
	for i in segs:
		var u0 := 0.16 + 0.84 * i / segs
		var u1 := 0.16 + 0.84 * (i + 1) / segs
		var a: Vector3 = rib.call(u0)
		var b: Vector3 = rib.call(u1)
		for s: float in [-1.0, 1.0]:
			var n := pts.size()
			var tear := 0.10 + 0.10 * sin(i * 2.3 + s + salt)
			var w0 := w * (0.45 if i == 0 else 1.0)
			var w1 := w * (0.16 if i == segs - 1 else 1.0)
			pts.append_array([a, b, a.lerp(b, tear) + side * s * w0 - Vector3(0, w0 * 0.42, 0), a.lerp(b, 1.0 - tear) + side * s * w1 - Vector3(0, w1 * (0.42 + tear), 0)])
			t.append_array([n, n + 1, n + 3, n, n + 3, n + 2] if s > 0.0 else [n, n + 3, n + 1, n, n + 2, n + 3])
			tones.append_array([tone.lerp(Color("dfe09a"), 0.55), tone.lerp(Color("dfe09a"), 0.55), tone * (0.86 + 0.08 * s), tone * (0.94 + 0.08 * s)])
	sheet(k, pts, t, tones, 0.5)


## A blade that bends over at its tip, one of a tall clump: 6 triangles. Call inside part(P_SAIL).
static func bent(k: MeshKit, foot: Vector3, tip: Vector3, w: float, sway: float, tone: Color) -> void:
	var d := tip - foot
	var out := Vector3(d.x, 0, d.z)
	out = out.normalized() if out.length() > 0.01 else Vector3.BACK
	var side := out.cross(Vector3.UP) * w * 0.5
	var mid := foot + d * Vector3(0.30, 0.72, 0.30)
	var low := tone * Color(0.62, 0.72, 0.76)
	sheet(k, PackedVector3Array([foot - side * 0.7, foot + side * 0.7, mid - side, mid + side, tip]), PackedInt32Array([0, 2, 1, 1, 2, 3, 2, 4, 3]),
		PackedColorArray([low, low, tone, tone, tone.lerp(Color("f0e2a0"), 0.45) * 1.08]), 0.7, PackedFloat32Array([0, 0, sway * 0.45, sway * 0.45, sway]))


## A stone cut by rain and by the knife: broad planes that meet in edges, a ledge, a head cut off at a slant; grey below, pale
## above. No corner lies farther than `r` from its middle (`lean` metres to the side at the top come on top of that).
static func crag(k: MeshKit, at: Vector3, r: float, h: float, tone: Color, salt: float, lean := Vector3.ZERO, sides := 7, ledge := 0.45, soft := 0.12) -> void:
	var was := [k.made, k.soft]
	k.made = MeshKit.M_STONE
	k.soft = soft
	k.tone = tone
	var from := k._v.size()
	var ribs := []
	# radius, height, how far the ring tilts
	for q: Array in [[1.0, -0.12, 0.0], [0.96, ledge * 0.55, 0.05], [0.86, ledge, 0.10], [0.70, ledge + 0.05, 0.12], [0.60, 0.84, 0.13], [0.34, 1.0, 0.10]]:
		var ring := PackedVector3Array()
		for i in sides:
			var a := TAU * (i + 0.26 * sin(i * 4.1 + salt * 3.0)) / sides + salt
			var w: float = r * q[0] * (0.88 + 0.12 * sin(i * 2.6 + salt * 2.0))
			var y: float = h * (float(q[1]) + float(q[2]) * sin(a - salt * 1.7))
			ring.append(at + Vector3(cos(a) * w, y, sin(a) * w) + lean * maxf(0.0, q[1]))
		ribs.append(ring)
	k.loft(ribs)
	wash(k, from, at.y, at.y + h, Color(0.84, 0.86, 0.93), Color(1.16, 1.12, 1.02))
	k.made = was[0]
	k.soft = was[1]
