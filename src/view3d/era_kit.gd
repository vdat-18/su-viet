extends RefCounted
## What the armies of the north, the warlords, the bandits and the generals up to 1789 are made of: coats, armour, hats,
## helmets, shields and weapons by period, on the joints of figure_kit.gd and troop_kit.gd (toon.gdshader moves them all).
## Used by models/soldier_north, _lord, _song, _yuan, _ming, _qing, bandit, general. What is known, guessed or invented
## stands at the top of each of those files. A hat or a helmet is drawn round the head: its foot at 1.76, its top 2.1-2.5.

const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")

const INK := Color("241512")
const STEEL := Color("dcdacb")
const IRON := Color("8f8a7d")
const DARK_IRON := Color("5d5a55")
const BRONZE := Color("b98a45")
const GOLD := Color("e0a92e")
const RED := Color("c8351f")
const WOOD := Color("7a4a26")
const SKIN := Color("dcae80")


static func wide(x := 1.0) -> Basis:
	return Basis.from_scale(Vector3(Figure.WIDE.x * x, 1.0, Figure.WIDE.z * x))


## MeshKit.lathe, round to the light: cloth, felt, iron bowls. What has four or five sides keeps its edges: a blade, a square cap.
static func turned(k: MeshKit, profile: PackedVector2Array, sides := 8, at := Vector3.ZERO, lean := Basis(), soft := 0.85) -> void:
	var was := k.soft
	if sides > 5:
		k.soft = soft
		sides = maxi(sides, 9 if profile[0].x > 0.3 else 7)
	k.lathe(profile, sides, at, lean)
	k.soft = was


## A coat from (radius, height) pairs, hem first; the hem falls in six folds, `top` = how much of them is left at the second pair.
static func gown(k: MeshKit, profile: PackedVector2Array, g := 1.0, fold := 0.07, top := 0.0) -> void:
	var was := k.soft
	k.soft = 0.7
	var b := wide(g)
	var ribs := []
	for j in profile.size():
		var rib := PackedVector3Array()
		for i in 12:
			var a := TAU * (i + 0.5) / 12.0
			var r := profile[j].x * (1.0 + (fold if i % 2 == 0 else -fold) * (1.0 if j == 0 else (top if j == 1 else 0.0)))
			rib.append(b * Vector3(cos(a) * r, profile[j].y, sin(a) * r))
		ribs.append(rib)
	k.loft(ribs)
	k.soft = was


## A band painted on the front of a chest along `path` (x, height), lying on it: 2 triangles a piece, no ink.
static func stripe(k: MeshKit, path: Array, w: float, g := 1.0, out := 0.022) -> void:
	var was := k.line
	k.line = 0.0
	var pts := PackedVector3Array()
	var t := PackedInt32Array()
	for i in path.size():
		var d: Vector2 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized().orthogonal() * w * 0.5
		for s: float in [-1.0, 1.0]:
			pts.append(breast(path[i] + d * s, g, out))
		if i > 0:
			var a := i * 2 - 2
			for f: Array in [[a, a + 1, a + 2], [a + 1, a + 3, a + 2]]:
				if (pts[f[2]] - pts[f[0]]).cross(pts[f[1]] - pts[f[0]]).z > 0.0:
					f.reverse()
				t.append_array(f)
	k.solid(pts, t)
	k.line = was


## The point of a coat in front at (x, height).
static func breast(p: Vector2, g := 1.0, out := 0.02) -> Vector3:
	var r := 0.36
	if p.y > 1.3:
		r = lerpf(0.36, 0.18, clampf((p.y - 1.3) / 0.22, 0.0, 1.0))
	else:
		r = lerpf(0.3, 0.36, clampf((p.y - 0.92) / 0.38, 0.0, 1.0))
	var x := p.x / (Figure.WIDE.x * g)
	return Vector3(p.x, p.y, -sqrt(maxf(r * r - x * x, 0.004)) * Figure.WIDE.z * g - out)


# ---------------------------------------------------------------- the man

## look: {stance: name of Figure.STANCE, skin, coat, hem (0.48), flare (width of the hem), girth (1), chest (0.36; less under armour), trim, belt, lapel: Color of a
##   crossed collar (`left` = it closes to the left, as the Viet wore it; `half` = only its long edge), thigh, shin, shoe: Color or null, thick, sleeve, cuff,
##   moustache: bool}. Ends on the head, for the hat. About 300 triangles.
static func man(k: MeshKit, look: Dictionary) -> void:
	k.stance = Figure.STANCE[look.get("stance", "none")]
	var skin: Color = look.get("skin", SKIN)
	var coat: Color = look["coat"]
	var thigh: Color = look.get("thigh", INK.lightened(0.14))
	var g := float(look.get("girth", 1.0))
	var hem := float(look.get("hem", 0.48))
	var flare := float(look.get("flare", 0.47 if hem < 0.6 else 0.41))
	Troop.legs(k, thigh, look.get("shin", thigh), look.get("shoe"), float(look.get("thick", 0.21)))
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = coat
	gown(k, PackedVector2Array([Vector2(flare, hem), Vector2(0.3, 0.92), Vector2(float(look.get("chest", 0.36)), 1.3), Vector2(0.18, 1.52)]), g)
	if look.get("trim") is Color:
		k.tone = look["trim"]
		gown(k, PackedVector2Array([Vector2(flare + 0.028, hem - 0.03), Vector2(flare + 0.012 - 0.1 * (flare - 0.3) / (0.92 - hem), hem + 0.1)]), g, 0.07, 0.1 if hem > 0.8 else 1.0 - 0.1 / (0.92 - hem))
	if look.get("belt") is Color:
		k.tone = look["belt"]
		turned(k, PackedVector2Array([Vector2(0.345, 0.85), Vector2(0.34, 0.96)]), 8, Vector3.ZERO, wide(g))
	if look.get("lapel") is Color:
		lapel(k, look["lapel"], -1.0 if look.get("left", false) else 1.0, g, look.get("half", false))
	Troop.arms(k, look.get("sleeve", coat), look.get("cuff", coat.darkened(0.2)), skin, 0.215 if g < 1.05 else 0.24)
	Troop.head(k, skin, look.get("moustache", false))


## A crossed collar: the long edge comes from his left shoulder and closes under his right arm (side 1), or the other way.
static func lapel(k: MeshKit, tone: Color, side := 1.0, g := 1.0, half := false) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = tone
	if not half:
		stripe(k, [Vector2(0.17 * side, 1.47), Vector2(0.09 * side, 1.32), Vector2(-0.02 * side, 1.18)], 0.1, g, 0.018)
	stripe(k, [Vector2(-0.17 * side, 1.47), Vector2(-0.08 * side, 1.3), Vector2(0.08 * side, 1.12), Vector2(0.24 * side, 0.97)], 0.1, g, 0.026)


# ---------------------------------------------------------------- a commander

## The body of a general or a chief: broader than his men, a skirt split in front, boots, face, cloak. look: {stance, skin, coat,
##   hem (0.3), flare (0.54), girth (1.08), trim, belt, buckle, lapel, left, legs, boots, thick, sleeve, cuff, wide (sleeves of a robe),
##   beard: Color or null, moustache, calm (level brows), chest, cape: Color, cape_end, knot: Color of the cloak's collar}. Ends on the head. 300-450 triangles.
static func lord(k: MeshKit, look: Dictionary) -> void:
	k.stance = Figure.STANCE[look.get("stance", "sword")]
	var skin: Color = look.get("skin", Color("e6b98a"))
	var coat: Color = look["coat"]
	var g := float(look.get("girth", 1.08))
	var hem := float(look.get("hem", 0.3))
	var flare := float(look.get("flare", 0.54))
	Troop.legs(k, look.get("legs", INK.lightened(0.12)), look.get("shin", look.get("boots", INK.lightened(0.05))), look.get("boots", INK.lightened(0.05)), float(look.get("thick", 0.22)))
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = coat
	gown(k, PackedVector2Array([Vector2(flare, hem), Vector2(0.31, 0.92), Vector2(float(look.get("chest", 0.37)), 1.3), Vector2(0.18, 1.53)]), g)
	if look.get("trim") is Color:
		k.tone = look["trim"]
		gown(k, PackedVector2Array([Vector2(flare + 0.03, hem - 0.03), Vector2(flare + 0.012 - 0.11 * (flare - 0.31) / (0.92 - hem), hem + 0.11)]), g, 0.07, 1.0 - 0.11 / (0.92 - hem))
	if look.get("lapel") is Color:
		lapel(k, look["lapel"], -1.0 if look.get("left", false) else 1.0, g)
	if look.get("cape") is Color:
		Figure.cape(k, look["cape"], float(look.get("cape_end", 0.24)), 0.2)
		k.tone = look["cape"]
		if look.get("knot") is Color:
			k.tone = look["knot"]
		turned(k, PackedVector2Array([Vector2(0.39, 1.35), Vector2(0.18, 1.57)]), 8, Vector3.ZERO, wide(1.06))
		k.box(Vector3(0.18, 0.15, 0.1), Vector3(0, 1.33, -0.33 * g))
	# arms
	var sleeve: Color = look.get("sleeve", coat)
	Troop.arms(k, sleeve, look.get("cuff", coat.darkened(0.25)), skin, 0.235)
	if look.get("wide", false):
		for s: float in [-1.0, 1.0]:
			k.part(MeshKit.P_ARM_L if s < 0.0 else MeshKit.P_ARM_R, Figure.SHOULDER_L if s < 0.0 else Figure.SHOULDER_R)
			k.tone = sleeve
			turned(k, PackedVector2Array([Vector2(0.27, -0.24), Vector2(0.13, 0.06)]), 6, (Figure.SHOULDER_L if s < 0.0 else Figure.SHOULDER_R) + Figure.ELBOW)
	# face
	head(k)
	k.tone = skin
	turned(k, PackedVector2Array([Vector2(0.15, 1.42), Vector2(0.285, 1.57), Vector2(0.3, 1.86)]), 8)
	_brows(k, 0.005 if look.get("calm", false) else 0.045)
	if look.get("beard") is Color or look.get("moustache", false):
		beard(k, look.get("beard"), look.get("moustache", false))


## Eyes and brows in one stroke each; `slope` 0 = calm, more = stern.
static func _brows(k: MeshKit, slope: float) -> void:
	var was := k.line
	k.line = 0.0
	k.tone = INK
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(0.05 * s, 1.72 - slope, -0.28), Vector3(0.17 * s, 1.72 + slope * 0.3, -0.26), 0.055, 0.05, Vector3.BACK)
	k.line = was


## A moustache, and a pointed beard unless `tone` is null.
static func beard(k: MeshKit, tone: Variant, only_lip := false) -> void:
	var was := k.line
	k.line = 0.0
	k.tone = tone if tone is Color else INK
	k.box(Vector3(0.27, 0.055, 0.06), Vector3(0, 1.6, -0.28))
	if not only_lip:
		k.line = was * 0.5
		turned(k, PackedVector2Array([Vector2(0.015, 1.24), Vector2(0.11, 1.45), Vector2(0.07, 1.56)]), 4, Vector3(0, 0, -0.29))
	k.line = was


## The belt of a commander, with its buckle; `r` 0.47 over laced armour.
static func girdle(k: MeshKit, tone: Color, buckle: Color, g := 1.08, y := 0.9, r := 0.37) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = tone
	turned(k, PackedVector2Array([Vector2(r, y - 0.065), Vector2(r - 0.01, y + 0.065)]), 8, Vector3.ZERO, wide(g))
	k.tone = buckle
	k.box(Vector3(0.19, 0.18, 0.08), Vector3(0, y, -(r * 0.795 + 0.025) * g))


## A plate of polished metal on the chest.
static func mirror(k: MeshKit, tone: Color, rim: Color, r := 0.16, at := Vector3(0, 1.16, -0.36)) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	var face := Basis(Vector3.RIGHT, -PI * 0.5)
	k.tone = rim
	turned(k, PackedVector2Array([Vector2(r, -0.03), Vector2(r, 0.04)]), 8, at, face)
	k.tone = tone
	turned(k, PackedVector2Array([Vector2(r * 0.68, 0.03), Vector2(r * 0.4, 0.075)]), 6, at, face)


## The badge and the two side flaps that make a general's helmet out of a bowl.
static func brow(k: MeshKit, tone: Color, flaps: Variant = null) -> void:
	head(k)
	k.tone = tone
	k.box(Vector3(0.14, 0.17, 0.08), Vector3(0, 1.97, -0.33))
	if flaps is Color:
		k.tone = flaps
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.07, 0.32, 0.22), Vector3(0.335 * s, 1.64, -0.04))


## The upturned hat of Qing officials and soldiers: black brim, red fringe over the crown.
static func qing_hat(k: MeshKit, size := 1.0) -> void:
	head(k)
	k.tone = INK
	turned(k, PackedVector2Array([Vector2(0.31, 1.78), Vector2(0.5 * size, 1.98), Vector2(0.36, 1.94)]), 8)
	k.tone = RED
	turned(k, PackedVector2Array([Vector2(0.375, 1.92), Vector2(0.05, 2.22)]), 7)


# ---------------------------------------------------------------- armour

## Small plates laced in rows, from `low` up to `high`: each row laps over the one below, every other one darker.
static func lamellar(k: MeshKit, tone: Color, rows: int, low: float, high: float, r0: float, r1: float, _sides := 8, g := 1.0, step_tone := 0.2) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	var was := k.line
	var step := (high - low) / rows
	var pts := PackedVector3Array()   # every other plate, a shade lighter than its neighbour
	var t := PackedInt32Array()
	for i in rows:
		k.line = was * (1.0 if i == 0 else 0.6)
		k.tone = tone.darkened(step_tone)
		var a := lerpf(r0, r1, float(i) / rows) + 0.045
		var b := lerpf(r0, r1, float(i + 1) / rows) + 0.005
		var y := low + step * i
		turned(k, PackedVector2Array([Vector2(a, y), Vector2(b, y + step)]), 10, Vector3.ZERO, wide(g), 0.7)
		for j in 10:
			var n := pts.size()
			for c: Vector3 in [Vector3(-0.4, a, y + step * 0.07), Vector3(0.4, a, y + step * 0.07), Vector3(0.4, lerpf(a, b, 0.86), y + step * 0.86), Vector3(-0.4, lerpf(a, b, 0.86), y + step * 0.86)]:
				var w := TAU * (j + 1.0 + c.x) / 10.0
				pts.append(wide(g) * Vector3(cos(w) * (c.y * 0.974 + 0.016), c.z, sin(w) * (c.y * 0.974 + 0.016)))
			t.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	k.line = 0.0
	k.tone = tone.lightened(0.06)
	if (pts[2] - pts[0]).cross(pts[1] - pts[0]).dot(pts[0] * Vector3(1, 0, 1)) < 0.0:
		for i in range(0, t.size(), 3):
			var q := t[i + 1]
			t[i + 1] = t[i + 2]
			t[i + 2] = q
	k.solid(pts, t)
	k.line = was


## A guard over each shoulder, `drop` metres down the arm.
static func shoulders(k: MeshKit, tone: Color, drop := 0.24, r := 0.24, sides := 5, rim: Variant = null) -> void:
	for s: float in [-1.0, 1.0]:
		k.part(MeshKit.P_ARM_L if s < 0.0 else MeshKit.P_ARM_R, Figure.SHOULDER_L if s < 0.0 else Figure.SHOULDER_R)
		var at := Vector3(0.37 * s, 1.38, 0.0)
		var tilt := Basis(Vector3.BACK, -0.32 * s)
		if rim is Color:
			k.tone = rim
			turned(k, PackedVector2Array([Vector2(r + 0.05, -drop - 0.07), Vector2(r + 0.01, -drop + 0.05)]), sides, at, tilt)
		k.tone = tone
		turned(k, PackedVector2Array([Vector2(r + 0.02, -drop), Vector2(r - 0.02, 0.04), Vector2(0.07, 0.17)]), sides, at, tilt)
	k.part(MeshKit.P_TORSO, Figure.HIP)


## Two boards, one on the chest and one on the back, hung from straps over the shoulders ("lưỡng đang", 4th-6th century).
static func two_boards(k: MeshKit, tone: Color, strap: Color, band: Variant = null, back := 1.0) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	for z: float in [-1.0, back]:   # `back` under 1: closer to him, under a cloak
		k.tone = tone
		k.loft([_board(0.3, 0.84, 0.275 * z), _board(0.37, 1.1, 0.33 * z), _board(0.27, 1.43, 0.25 * z)])
		if band is Color:
			k.tone = band
			k.box(Vector3(0.7, 0.07, 0.1), Vector3(0, 1.1, 0.35 * z))
	k.tone = strap
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(0.2 * s, 1.49, -0.27), Vector3(0.2 * s, 1.49, 0.27), 0.11, 0.09)


static func _board(w: float, y: float, z: float) -> PackedVector3Array:
	var t := 0.05
	return PackedVector3Array([Vector3(-w, y, z - t), Vector3(-w, y, z + t), Vector3(w, y, z + t), Vector3(w, y, z - t)])


## A flap of plates over each hip, for riders and generals.
static func hips(k: MeshKit, tone: Color, low := 0.45, rim: Variant = null) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	for s: float in [-1.0, 1.0]:
		k.tone = tone
		k.loft([_flap(s, 0.94, 0.33, 0.18), _flap(s, low, 0.5, 0.27)])
		if rim is Color:
			k.tone = rim
			k.loft([_flap(s, low + 0.05, 0.495, 0.28), _flap(s, low - 0.05, 0.52, 0.29)])


static func _flap(s: float, y: float, out: float, half: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(out * s, y, -half), Vector3((out + 0.08) * s, y, -half * 0.55), Vector3((out + 0.08) * s, y, half * 0.55), Vector3(out * s, y, half)])


# ---------------------------------------------------------------- on his head

static func head(k: MeshKit) -> void:
	k.part(MeshKit.P_HEAD, Vector3(0, 1.45, 0))


## Cloth or mail round the back of the neck from cheek to cheek, open at the face.
static func curtain(k: MeshKit, tone: Color, low := 1.46, high := 1.84, r0 := 0.41, r1 := 0.335, open := 1.0) -> void:
	head(k)
	k.tone = tone
	var rings := []
	for y: float in [0.0, 1.0]:
		var ring := PackedVector3Array()
		for side in 2:
			for j in 5:
				var i := j if side == 0 else 4 - j
				var a := lerpf(open, TAU - open, i / 4.0)   # 0 = ahead
				var r := lerpf(r0, r1, y) - 0.07 * side
				ring.append(Vector3(-sin(a) * r, lerpf(low + (0.07 if i % 4 == 0 else 0.0), high, y), -cos(a) * r))
		rings.append(ring)
	k._rings(rings, true)


## A bowl of iron: "round", "cone" (drawn up to a point) or "low".
static func bowl(k: MeshKit, kind: String, tone: Color, rim: Variant = null, sides := 8) -> void:
	head(k)
	k.tone = tone
	match kind:
		"round": turned(k, PackedVector2Array([Vector2(0.355, 1.8), Vector2(0.325, 1.98), Vector2(0.09, 2.18)]), sides)
		"cone": turned(k, PackedVector2Array([Vector2(0.36, 1.8), Vector2(0.3, 2.01), Vector2(0.035, 2.42)]), sides)
		"low": turned(k, PackedVector2Array([Vector2(0.36, 1.8), Vector2(0.28, 1.98), Vector2(0.04, 2.12)]), sides)
	if rim is Color:
		k.tone = rim
		turned(k, PackedVector2Array([Vector2(0.41, 1.78), Vector2(0.335, 1.92)]), sides)   # sloping, so that it shows from above


## A tuft standing on the helmet.
static func tuft(k: MeshKit, tone: Color, y := 2.12, r := 0.13, h := 0.34, sides := 5) -> void:
	head(k)
	k.tone = tone
	turned(k, PackedVector2Array([Vector2(0.035, y), Vector2(r, y + h * 0.4), Vector2(0.01, y + h)]), sides)


## Horsehair hanging down all round from the point of the helmet.
static func tassel(k: MeshKit, tone: Color, y := 2.36, r := 0.2, h := 0.26, sides := 6) -> void:
	head(k)
	k.tone = tone
	turned(k, PackedVector2Array([Vector2(r, y - h), Vector2(0.04, y)]), sides)


## A plume from `y` up, over and down his back; it sways.
static func plume(k: MeshKit, tone: Color, y := 2.28, size := 1.0) -> void:
	k.part(MeshKit.P_CAPE, Vector3(0, y, 0.02))
	k.tone = tone
	var ribs := []
	for p: Array in [[0.0, 0.0, 0.05], [0.26, 0.32, 0.15], [0.66, 0.3, 0.2], [0.96, -0.02, 0.17], [1.14, -0.44, 0.02]]:
		var c := Vector3(0, y + p[1] * size, p[0] * size)
		var r: float = p[2] * size
		ribs.append(PackedVector3Array([c + Vector3(-r, 0, 0), c + Vector3(0, r * 0.8, r * 0.5), c + Vector3(r, 0, 0), c + Vector3(0, -r * 0.8, -r * 0.5)]))
	k.loft(ribs)
	head(k)


## One long feather standing up and back.
static func feather(k: MeshKit, tone: Color, x := 0.0, y := 2.1, h := 0.75, back := 0.5) -> void:
	k.part(MeshKit.P_CAPE, Vector3(x * 0.3, y, 0.05))
	k.tone = tone
	var was := k.line
	k.line = 0.45
	var ribs := []
	for p: Array in [[0.0, 0.03], [0.45, 0.13], [0.8, 0.1], [1.0, 0.01]]:
		var t: float = p[0]
		var c := Vector3(x * (0.3 + 0.7 * t), y + h * (t - 0.28 * t * t), 0.05 + back * t * t)
		ribs.append(PackedVector3Array([c + Vector3(-p[1], 0, 0), c + Vector3(0, 0.03, 0.03), c + Vector3(p[1], 0, 0), c + Vector3(0, -0.03, -0.03)]))
	k.loft(ribs)
	k.line = was
	head(k)


## His own hair and a knot, `aside` metres off the middle (the men of Nam Việt tied it to one side).
static func hair(k: MeshKit, aside := 0.0, band: Variant = null) -> void:
	head(k)
	k.tone = INK
	turned(k, PackedVector2Array([Vector2(0.315, 1.66), Vector2(0.315, 1.86), Vector2(0.16, 2.03)]), 6, Vector3(0, 0, 0.04))
	turned(k, PackedVector2Array([Vector2(0.07, 1.95), Vector2(0.15, 2.1), Vector2(0.06, 2.24)]), 5, Vector3(aside, 0, 0.06), Basis.IDENTITY)
	if band is Color:
		k.tone = band
		turned(k, PackedVector2Array([Vector2(0.365, 1.76), Vector2(0.345, 1.88)]), 7, Vector3(0, 0, 0.01))


## Cloth wound round the head, tied behind; `lean` tips it over one ear.
static func wrap(k: MeshKit, tone: Color, lean := 0.0, ends := true, top := 2.03) -> void:
	head(k)
	k.tone = tone
	var b := Basis(Vector3.BACK, lean)
	var at := Vector3(0, 1.8, 0) - b * Vector3(0, 1.8, 0)
	turned(k, PackedVector2Array([Vector2(0.335, 1.75), Vector2(0.35, 1.89), Vector2(0.14, top)]), 8, at, b)
	if ends:
		Figure.ribbon(k, PackedVector3Array([Vector3(0.1, 1.82, 0.3), Vector3(0.24, 1.72, 0.58), Vector3(0.3, 1.46, 0.72)]), 0.12, 0.22)
		head(k)


## The leather cap of the 10th century laws (974): four-sided, narrow and flat on top, wider below.
static func square_cap(k: MeshKit, tone: Color, band: Color) -> void:
	head(k)
	k.tone = tone
	turned(k, PackedVector2Array([Vector2(0.43, 1.82), Vector2(0.27, 2.22)]), 4, Vector3(0, 0, 0.01))
	k.tone = band
	turned(k, PackedVector2Array([Vector2(0.475, 1.78), Vector2(0.44, 1.88)]), 4, Vector3(0, 0, 0.01))


# ---------------------------------------------------------------- in his hands

## The ji: a spear with a second blade across it, the long arm of Nam Việt and Han.
static func ji(k: MeshKit, wood: Color, metal: Color, up := 1.3) -> void:
	_pole(k, wood, up)
	var h := Figure.HAND_R
	k.tone = metal
	turned(k, PackedVector2Array([Vector2(0.05, up - 0.02), Vector2(0.11, up + 0.14), Vector2(0.005, up + 0.6)]), 4, h, Basis.from_scale(Vector3(1.0, 1.0, 0.7)))
	k.solid(PackedVector3Array([h + Vector3(0.02, up + 0.1, 0.035), h + Vector3(0.02, up - 0.14, 0.035), h + Vector3(0.56, up - 0.2, 0), h + Vector3(0.02, up - 0.02, -0.05)]), _tetra())
	k.tone = RED
	turned(k, PackedVector2Array([Vector2(0.1, up - 0.34), Vector2(0.05, up - 0.14)]), 4, h)


static func _tetra() -> PackedInt32Array:
	return PackedInt32Array([0, 2, 1, 0, 1, 3, 0, 3, 2, 1, 2, 3])


static func _pole(k: MeshKit, wood: Color, up: float, thick := 0.075) -> void:
	k.stance = Figure.STANCE["spear"]
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	k.tone = wood
	k.beam(Figure.HAND_R + Vector3(0, -0.85, 0), Figure.HAND_R + Vector3(0, up + 0.05, 0), thick, thick, Vector3.FORWARD)


## A long curved blade on a pole with a tassel: only from the 10th century on.
static func glaive(k: MeshKit, wood: Color, cloth: Color, up := 0.95, long := 1.05) -> void:
	_pole(k, wood, up, 0.085)
	var h := Figure.HAND_R + Vector3(0, up, 0)
	k.tone = STEEL
	_curved(k, h, long, 0.13, 0.3, 0.06)
	k.tone = GOLD
	k.box(Vector3(0.16, 0.1, 0.24), h)
	k.tone = cloth
	turned(k, PackedVector2Array([Vector2(0.13, -0.3), Vector2(0.05, -0.05)]), 5, h)


## A single-edged blade bent backwards: edge to the front (-Z), the point to the back.
static func _curved(k: MeshKit, h: Vector3, long: float, w0: float, bend: float, t := 0.05) -> void:
	var ribs := []
	for p: Array in [[0.04, 1.0], [0.5, 1.15], [0.82, 1.35], [1.0, 0.12]]:
		var z: float = bend * p[0] * p[0]
		var w: float = w0 * p[1]
		ribs.append(PackedVector3Array([h + Vector3(0, long * p[0], z - w * 0.7), h + Vector3(t * 0.5, long * p[0], z), h + Vector3(0, long * p[0], z + w * 0.3), h + Vector3(-t * 0.5, long * p[0], z)]))
	k.loft(ribs)


## The sabre of the steppe and after: slightly curved, for one hand.
static func sabre(k: MeshKit, long := 1.15, hilt := GOLD) -> void:
	k.stance = Figure.STANCE["sword"]
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	var h := Figure.HAND_R
	k.tone = STEEL
	_curved(k, h + Vector3(0, 0.06, 0), long, 0.17, 0.3, 0.07)
	k.tone = hilt
	k.box(Vector3(0.16, 0.07, 0.26), h + Vector3(0, 0.11, 0))


## The straight one-edged sword of Han and after, with a ring at the end of its hilt.
static func ring_sword(k: MeshKit, long := 1.1) -> void:
	Troop.blade(k, long)
	k.tone = BRONZE
	turned(k, PackedVector2Array([Vector2(0.12, -0.04), Vector2(0.12, 0.04)]), 6, Figure.HAND_R + Vector3(0, -0.24, 0), Basis(Vector3.BACK, PI * 0.5))


## Straight, broad, two hands of blade: the bandits' sword.
static func broad_sword(k: MeshKit, long := 0.95, w := 0.13, notch := true) -> void:
	k.stance = Figure.STANCE["sword"]
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	var h := Figure.HAND_R
	k.tone = STEEL.darkened(0.08)
	k.loft([_slab(h, 0.08, w * 0.85), _slab(h, long * 0.8, w * 1.15), _slab(h, long, w * 0.35)])
	k.tone = INK.lightened(0.1)
	k.box(Vector3(0.12, 0.08, 0.34 if notch else 0.28), h + Vector3(0, 0.1, 0))


static func _slab(h: Vector3, y: float, w: float) -> PackedVector3Array:
	return PackedVector3Array([h + Vector3(0, y, -w), h + Vector3(0.035, y, 0), h + Vector3(0, y, w), h + Vector3(-0.035, y, 0)])


static func club(k: MeshKit, wood: Color) -> void:
	k.stance = Figure.STANCE["sword"]
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	k.tone = wood
	turned(k, PackedVector2Array([Vector2(0.06, -0.15), Vector2(0.08, 0.35), Vector2(0.19, 0.85), Vector2(0.14, 1.12)]), 6, Figure.HAND_R)


# ---------------------------------------------------------------- shields (on his left arm)

## A round shield, domed forward: colours from the rim in.
static func round_shield(k: MeshKit, r: float, tones: Array, sides := 9, at := Vector3(0.04, 0.05, -0.18)) -> void:
	k.part(MeshKit.P_HELD, Figure.SHOULDER_L)
	var c := Figure.HAND_L + at
	var face := Basis(Vector3.RIGHT, -PI * 0.5)
	for i in tones.size():
		var t := 1.0 - float(i) / tones.size()
		k.tone = tones[i]
		turned(k, PackedVector2Array([Vector2(r * t, 0.045 * i), Vector2(r * (t - 0.55 / tones.size()), 0.045 * i + 0.075)]), sides, c, face)


## A tall board, `peak` metres of point on top; `mark` = its bands: one along the top and one along the foot, or both across
## the middle, and a round boss unless it is `plain`. Never a cross: that would tell a wrong story.
static func tall_shield(k: MeshKit, tone: Color, half := 0.34, low := -0.62, high := 0.5, peak := 0.2, mark: Variant = null, plain := false) -> void:
	var c := Troop.shield(k, tone, PackedVector2Array([Vector2(-half, low), Vector2(-half, high), Vector2(0.0, high + peak), Vector2(half, high), Vector2(half, low)]))
	if mark is Color:
		k.tone = mark
		for y: float in [lerpf(low, high, 0.1), lerpf(low, high, 0.9)]:
			k.box(Vector3(half * 2.0 + 0.05, 0.1, 0.07), c + Vector3(0, y, -0.055))
		if not plain:
			turned(k, PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.07, 0.11)]), 6, c + Vector3(0, (low + high) * 0.5, -0.04), Basis(Vector3.RIGHT, -PI * 0.5))


## An oval one.
static func oval_shield(k: MeshKit, tone: Color, w := 0.34, h := 0.58, boss: Variant = null) -> void:
	var out := PackedVector2Array()
	for i in 8:
		var a := -TAU * (i + 0.5) / 8.0
		out.append(Vector2(cos(a) * w, sin(a) * h))
	var c := Troop.shield(k, tone, out)
	if boss is Color:
		k.tone = boss
		turned(k, PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.06, 0.1)]), 6, c + Vector3(0, 0, -0.04), Basis(Vector3.RIGHT, -PI * 0.5))
