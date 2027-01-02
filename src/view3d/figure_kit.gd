extends RefCounted
## One person, about 1.95 m tall with his big head, for every model that needs one: soldier_*, officer_han, hero, boss
## and the crews. Feet at the origin, looking along -Z. A man is about 30 px tall in a battle, seen from 50 degrees up:
## what reads is his head-dress, shoulders, cape, weapon and the colour of each; the rest is for the close look.
## The parts are the ones toon.gdshader moves (walk, row, aim, strike, hurt, fall). Knees are at 0.43,
## elbows 0.34 below the shoulder, and what he holds turns about his hand, so keep arms and weapons to the points below.

const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const HIP := Vector3(0.0, 0.85, 0.0)
const SHOULDER_L := Vector3(-0.34, 1.36, 0.0)
const SHOULDER_R := Vector3(0.34, 1.36, 0.0)
const ELBOW := Vector3(0.0, -0.34, -0.03)    # from the shoulder, arm hanging
const HAND := Vector3(0.0, -0.60, -0.06)
const HAND_R := SHOULDER_R + HAND            # where a weapon is held
const HAND_L := SHOULDER_L + HAND
const STANCE := {"sword": 0, "bow": 1, "spear": 2, "crossbow": 3, "none": 4, "drum": 5, "oar": 0}   # how the shader poses his arms
const WIDE := Vector3(1.14, 1.0, 0.86)       # a body is wider than it is deep

const STEEL := Color("e4e2d4")
const WOOD := Color("8a5a2e")
const GOLD := Color("e0a92e")
const INK := Color("241512")


# ---------------------------------------------------------------- shapes people are made of

## A limb or a sleeve through `pts`, as thick at each as `radii` says; round to the light, whatever its sides.
## 6 sides, two points: 20 triangles; 4 sides: 12, as many as a beam.
static func pipe(k: MeshKit, pts: PackedVector3Array, radii: Array, sides := 6, soft := 0.9) -> void:
	var was := k.soft
	k.soft = maxf(soft, was)
	var ribs := []
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var u := d.cross(Vector3.FORWARD if absf(d.z) < 0.8 else Vector3.UP).normalized()
		var w := d.cross(u)
		var rib := PackedVector3Array()
		for j in sides:
			var a := TAU * (j + 0.5) / sides
			rib.append(pts[i] + (u * cos(a) + w * sin(a)) * float(radii[i]))
		ribs.append(rib)
	k.loft(ribs)
	k.soft = was


## A foot or a boot pointing ahead: high at the heel, low and wide at the toes. 12 triangles.
static func foot(k: MeshKit, at: Vector3, high := 0.16, w := 0.2, long := 0.4) -> void:
	var was := k.soft
	k.soft = maxf(0.55, was)
	var ribs := []
	for q: Array in [[long * 0.34, w * 0.42, high], [-long * 0.66, w * 0.54, high * 0.55]]:
		var c := at + Vector3(0, 0, q[0])
		ribs.append(PackedVector3Array([c + Vector3(-q[1], 0, 0), c + Vector3(q[1], 0, 0), c + Vector3(q[1] * 0.8, q[2], 0), c + Vector3(-q[1] * 0.8, q[2], 0)]))
	k.loft(ribs)
	k.soft = was


## A coat: `rings` = [radius, height, depth of the folds 0..0.15] from the hem up, twelve sides, so that the hem falls in six folds.
static func gown(k: MeshKit, rings: Array, size := WIDE, sides := 12) -> void:
	var was := k.soft
	k.soft = maxf(0.4, was)
	var ribs := []
	for q: Array in rings:
		var rib := PackedVector3Array()
		for i in sides:
			var a := TAU * (i + 0.5) / sides
			var r: float = q[0] * (1.0 + (q[2] if i % 2 == 0 else -q[2]))
			rib.append(Vector3(cos(a) * r, q[1], sin(a) * r) * size)
		ribs.append(rib)
	k.loft(ribs)
	k.soft = was


## A flat mark painted on something that looks ahead: `w` x `h` metres, `turn` = to his right (+) or left, `corners` 4 or more.
## It has no back, so no ink line either: corners - 2 triangles.
static func mark(k: MeshKit, at: Vector3, w: float, h: float, turn := 0.0, lean := 0.0, corners := 6) -> void:
	var was := k.line
	k.line = 0.0
	var b := Basis(Vector3.UP, -turn) * Basis(Vector3.BACK, lean)
	var pts := PackedVector3Array()
	var t := PackedInt32Array()
	for i in corners:
		var a := TAU * (i + 0.5) / corners
		pts.append(at + b * Vector3(cos(a) * w * 0.5, sin(a) * h * 0.5, 0.0))
		if i > 1:
			t.append_array([0, i - 1, i])
	k.solid(pts, t)
	k.line = was


## A head, its chin at 1.43 and its crown at 1.86 (hair or a hat goes over that).
static func skull(k: MeshKit, skin: Color, sides := 8) -> void:
	var was := k.soft
	k.soft = 0.9
	k.tone = skin
	k.lathe(PackedVector2Array([Vector2(0.15, 1.42), Vector2(0.265, 1.50), Vector2(0.31, 1.66), Vector2(0.285, 1.88)]), sides)
	k.soft = was


## The head of the figure just drawn, with all that is on it, `big` times as large about the neck: call it last. People in the
## old stories and prints are two parts head, and a face is what the eye looks for.
static func grow_head(k: MeshKit, big := 1.1) -> void:
	var neck := k.xf * Vector3(0, 1.45, 0)
	for i in k._v.size():
		var part := int(k._c0[i * 4 + 3] + 0.5) % 100
		if part == MeshKit.P_HEAD or (part == MeshKit.P_CAPE and k._c1[i * 4 + 1] > neck.y + 0.15):
			k._v[i] = neck + (k._v[i] - neck) * big
			if part == MeshKit.P_CAPE:
				for j in 3:
					k._c1[i * 4 + j] = neck[j] + (k._c1[i * 4 + j] - neck[j]) * big


# ---------------------------------------------------------------- a whole person

## look, all optional: {skin, coat, belt, legs, shins, shoes: Color (boots) or null (bare feet), sleeve, cuff: Color,
##   hem: 0.62 (height of the coat's hem; lower = longer and wider),
##   trim: Color of a band round the hem,
##   armor: Color (rows of small plates on the chest), cord: Color between the rows, rows: 3, pads: Color (shoulder guards),
##   hat, hat_kind: "scarf" | "cone" | "helmet" | "crown" | "flat" (tuft = its badge) | "bare" (hair in a knot) | "none" (your own), tuft: Color,
##   face: bool (eyes), mild: bool (level brows), big: size of the head, beard: bool, cape: Color, cape_end: height of its hem, cape_trim: Color of its border,
##   held: "spear" | "bow" | "crossbow" | "oar" | "sword" | "drum" | "none" (rows), blade: length of the sword, shield: bool or Color}
## Cost: about 400 triangles bare; armor 28 a row + cord, trim 48, pads 50, face 24, beard 20, cape 68, its border 32.
static func person(k: MeshKit, look: Dictionary, legs := true) -> void:
	var skin: Color = look.get("skin", Color("e3b081"))
	var coat: Color = look.get("coat", Color("8a5a2e"))
	var hem := float(look.get("hem", 0.62))
	var what := str(look.get("held", "none"))
	k.stance = STANCE.get(what, 4)
	var wide := Basis.from_scale(WIDE)
	if legs:
		var shoes: Variant = look.get("shoes")
		for s: float in [-1.0, 1.0]:
			k.part(MeshKit.P_LEG_L if s < 0.0 else MeshKit.P_LEG_R, Vector3(0.15 * s, 0.85, 0.0))
			k.tone = look.get("legs", Color("4a3626"))
			pipe(k, PackedVector3Array([Vector3(0.14 * s, 0.92, 0.0), Vector3(0.155 * s, 0.40, 0.0)]), [0.14, 0.15])   # trousers, wide at the knee
			k.tone = look.get("shins", shoes if shoes is Color else k.tone)
			pipe(k, PackedVector3Array([Vector3(0.155 * s, 0.45, 0.0), Vector3(0.16 * s, 0.07, 0.01)]), [0.125, 0.09] if not shoes is Color else [0.135, 0.11])
			k.tone = shoes if shoes is Color else skin.darkened(0.06)
			foot(k, Vector3(0.165 * s, 0.0, 0.0), 0.2 if shoes is Color else 0.15, 0.23 if shoes is Color else 0.2, 0.42)
	# ---- body
	k.part(MeshKit.P_TORSO, HIP)
	k.tone = coat
	var flare := 0.32 + (0.85 - hem) * 0.36
	gown(k, [[flare, hem, 0.12], [0.275, 0.92, 0.0], [0.34, 1.26, 0.0], [0.27, 1.43, 0.0], [0.13, 1.52, 0.0]])
	if look.get("armor") is Color:
		plates(k, look["armor"], look.get("cord", look["armor"].darkened(0.45)), 0.96, 1.34, int(look.get("rows", 3)))
	if look.get("trim") is Color:
		k.tone = look["trim"]
		k.line = 0.5
		gown(k, [[flare + 0.03, hem - 0.03, 0.12], [lerpf(flare, 0.275, 0.08 / (0.92 - hem)) + 0.014, hem + 0.08, 0.11]])
		k.line = 1.0
	k.tone = look.get("belt", Color("b8321f"))
	var was := k.soft
	k.soft = 0.8
	k.lathe(PackedVector2Array([Vector2(0.305, 0.84), Vector2(0.32, 0.9), Vector2(0.305, 0.97)]), 8, Vector3.ZERO, wide)
	k.soft = was
	if look.get("cape") is Color:
		cape(k, look["cape"], float(look.get("cape_end", 0.5)))
		if look.get("cape_trim") is Color:
			cape_border(k, look["cape_trim"], float(look.get("cape_end", 0.5)))
	# ---- head, `big` times life size about the neck
	var whole := k.xf
	var big := float(look.get("big", 1.0))
	if big != 1.0:
		k.xf = whole * Transform3D(Basis.from_scale(Vector3.ONE * big), Vector3(0, 1.45 * (1.0 - big), 0))
	k.part(MeshKit.P_HEAD, Vector3(0, 1.45, 0))
	skull(k, skin)
	if bool(look.get("face", false)):
		face(k, skin, bool(look.get("mild", false)))
	if bool(look.get("beard", false)):
		beard(k)
	hat(k, str(look.get("hat_kind", "scarf")), look.get("hat", INK), look.get("tuft", Color("c8351f")))
	k.xf = whole
	# ---- arms
	var sleeve: Color = look.get("sleeve", coat)
	var cuff: Color = look.get("cuff", skin)
	for s: float in [-1.0, 1.0]:
		var at := SHOULDER_L if s < 0.0 else SHOULDER_R
		k.part(MeshKit.P_ARM_L if s < 0.0 else MeshKit.P_ARM_R, at)
		k.tone = sleeve
		pipe(k, PackedVector3Array([at + Vector3(-0.1 * s, 0.1, 0), at + Vector3(0.0, 0.0, 0), at + ELBOW]), [0.085, 0.135, 0.13])
		k.tone = cuff
		pipe(k, PackedVector3Array([at + ELBOW + Vector3(0, 0.05, 0), at + HAND + Vector3(0, 0.06, 0)]), [0.1, 0.08])
		k.tone = skin
		pipe(k, PackedVector3Array([at + HAND + Vector3(0, 0.1, 0), at + HAND + Vector3(0, 0.0, -0.01), at + HAND + Vector3(0, -0.1, -0.01)]), [0.07, 0.105, 0.06], 5)
		if look.get("pads") is Color:
			was = k.soft
			k.soft = 0.6
			k.tone = look["pads"]
			k.lathe(PackedVector2Array([Vector2(0.24, -0.16), Vector2(0.21, 0.03), Vector2(0.06, 0.16)]), 7, at + Vector3(0.02 * s, 0.03, 0), Basis(Vector3.BACK, 0.35 * -s))
			k.soft = was
	var shield_: Variant = look.get("shield", false)
	if shield_ is Color or shield_ == true:
		shield(k, shield_ if shield_ is Color else Color("8a2416"))
	held(k, what, float(look.get("blade", 1.15)))
	k.part(MeshKit.P_BODY)


## Rows of small plates laced together, as strips of colour: armour of the time, not studs and not scales.
static func plates(k: MeshKit, tone: Color, cord: Color, from: float, to: float, rows := 3, grow := 0.0) -> void:
	var was := k.line
	var wide := Basis.from_scale(WIDE)
	var step := (to - from) / rows
	for i in rows:
		var y := from + step * i
		var r := lerpf(0.31, 0.355, clampf((y - 0.9) / 0.35, 0.0, 1.0)) + grow
		k.line = was * 0.6
		k.tone = tone if i % 2 == 0 else tone.darkened(0.16)
		k.lathe(PackedVector2Array([Vector2(r + 0.025, y), Vector2(r, y + step * 0.98)]), 8, Vector3.ZERO, wide)
	if cord.a > 0.0:
		k.line = 0.0
		k.tone = cord
		k.box(Vector3(0.05, to - from, 0.05), Vector3(0, (from + to) * 0.5, -0.33 - grow))
	k.line = was


## Eyes large enough to be seen from the camera of a battle, a brow over each, a little red on the cheeks. 22 triangles.
static func face(k: MeshKit, skin := Color("e3b081"), mild := false) -> void:
	for s: float in [-1.0, 1.0]:
		k.tone = skin.lerp(Color("d8563a"), 0.34)
		mark(k, Vector3(0.175 * s, 1.58, -0.268), 0.11, 0.075, 0.6 * s, 0.0, 5)
		k.tone = INK
		mark(k, Vector3(0.115 * s, 1.665, -0.297), 0.085, 0.14, 0.35 * s)
		mark(k, Vector3(0.12 * s, 1.765, -0.298), 0.19, 0.06, 0.35 * s, (0.02 if mild else 0.26) * s, 4)


static func beard(k: MeshKit) -> void:
	var was := k.line
	k.line = 0.0
	k.tone = INK
	for s: float in [-1.0, 1.0]:
		mark(k, Vector3(0.07 * s, 1.575, -0.30), 0.16, 0.055, 0.2 * s, 0.25 * -s, 4)
	k.lathe(PackedVector2Array([Vector2(0.01, 1.33), Vector2(0.085, 1.47), Vector2(0.06, 1.53)]), 4, Vector3(0, 0, -0.235))
	k.line = was


static func hat(k: MeshKit, kind: String, tone: Color, tuft := Color("c8351f")) -> void:
	k.tone = tone
	match kind:
		"scarf":       # cloth wound round the head, its knot and ends behind
			k.lathe(PackedVector2Array([Vector2(0.3, 1.76), Vector2(0.33, 1.88), Vector2(0.12, 2.06)]), 8)
			k.box(Vector3(0.22, 0.12, 0.16), Vector3(0.0, 1.82, 0.34))
		"cone":        # woven bamboo, wide and blunt
			k.lathe(PackedVector2Array([Vector2(0.56, 1.8), Vector2(0.5, 1.87), Vector2(0.16, 2.06)]), 8)
		"helmet":      # round iron cap with a neck guard and a tuft
			k.lathe(PackedVector2Array([Vector2(0.33, 1.74), Vector2(0.31, 1.92), Vector2(0.06, 2.12)]), 8)
			k.box(Vector3(0.5, 0.26, 0.12), Vector3(0, 1.66, 0.27))
			k.tone = tuft
			k.lathe(PackedVector2Array([Vector2(0.03, 2.1), Vector2(0.11, 2.2), Vector2(0.01, 2.36)]), 5)
		"flat":        # the flat-topped cap of the Southern Han court: round and low (a tall one is a top hat, a square lid a graduate), two soft ends
			k.lathe(PackedVector2Array([Vector2(0.325, 1.76), Vector2(0.37, 2.0)]), 8)
			k.tone = tone.lightened(0.16)   # the flat top, seen from above
			k.lathe(PackedVector2Array([Vector2(0.3, 1.97), Vector2(0.27, 2.04)]), 6)
			k.tone = tone
			ribbon(k, PackedVector3Array([Vector3(0.0, 1.9, 0.3), Vector3(0.0, 1.5, 0.52)]), 0.14, 0.34)
			k.tone = tuft
			k.box(Vector3(0.18, 0.13, 0.05), Vector3(0, 1.89, -0.36))
		"crown":
			k.lathe(PackedVector2Array([Vector2(0.32, 1.78), Vector2(0.33, 1.92), Vector2(0.18, 2.04)]), 8)
			k.tone = GOLD
			k.box(Vector3(0.14, 0.26, 0.1), Vector3(0, 2.04, -0.18))
		"bare":        # his own hair, in a knot on top
			k.lathe(PackedVector2Array([Vector2(0.305, 1.8), Vector2(0.3, 1.9), Vector2(0.12, 2.03)]), 8)
			k.ball(0.13, Vector3(0, 2.1, 0.06), 6, 3, 0.95)


## A cape from the shoulders, flared, in deep folds; `end` = height of its hem. It sways by itself.
static func cape(k: MeshKit, tone: Color, end := 0.5, wide := 0.0) -> void:
	k.part(MeshKit.P_CAPE, Vector3(0, 1.42, 0.2))
	k.tone = tone
	var was := k.soft
	k.soft = maxf(0.5, was)
	k.loft([_cape_row(0.0, end, wide), _cape_row(0.3, end, wide), _cape_row(1.0, end, wide)])
	k.soft = was
	k.part(MeshKit.P_TORSO, HIP)


## A border along the hem of that cape, seen from behind.
static func cape_border(k: MeshKit, tone: Color, end := 0.5, wide := 0.0) -> void:
	k.part(MeshKit.P_CAPE, Vector3(0, 1.42, 0.2))
	k.tone = tone
	var line := k.line
	k.line = 0.0
	k.loft([_cape_row(0.86, end, wide, 0.014), _cape_row(1.02, end, wide, 0.014)])
	k.line = line
	k.part(MeshKit.P_TORSO, HIP)


## The cape cut across at `t` (0 shoulders, 1 hem): seven points of folds, and its thickness.
static func _cape_row(t: float, end: float, wide: float, out := 0.0) -> PackedVector3Array:
	var c := Vector3(0.31 + wide, 1.48, 0.1).lerp(Vector3(0.60 + wide, end, 0.54), t)
	var bow := 0.19 * (1.0 - t * 0.35)
	var row := PackedVector3Array()
	for i in 7:
		var u := (i - 3) / 3.0
		row.append(Vector3(c.x * u * (1.0 + out), c.y, c.z + bow * (1.0 - u * u) + (0.065 if i % 2 == 0 else -0.065) * t + out))
	for i: int in [6, 0]:
		row.append(row[i] + Vector3(0, 0, -0.07))
	return row


## A ribbon or plume tied at `from`: `path` are the points after it. It sways.
static func ribbon(k: MeshKit, path: PackedVector3Array, w0: float, w1: float) -> void:
	k.part(MeshKit.P_CAPE, path[0])
	var ribs := []
	for i in path.size():
		var w := lerpf(w0, w1, float(i) / (path.size() - 1)) * 0.5
		var p := path[i]
		ribs.append(PackedVector3Array([p + Vector3(-w, 0, 0), p + Vector3(0, 0.045, 0.02), p + Vector3(w, 0, 0), p + Vector3(0, -0.045, -0.02)]))
	k.loft(ribs)
	k.part(MeshKit.P_TORSO, HIP)


static func shield(k: MeshKit, tone: Color) -> void:
	k.part(MeshKit.P_HELD, SHOULDER_L)
	k.tone = tone
	k.box(Vector3(0.66, 1.1, 0.09), HAND_L + Vector3(0.02, 0.02, -0.16), 0.08)
	k.tone = GOLD
	k.box(Vector3(0.2, 0.2, 0.07), HAND_L + Vector3(0.02, 0.06, -0.23))


## What is in his hand, drawn standing straight up from it (+Y = where it points); the shader tips it. The bow is in the
## left hand, everything else in the right.
static func held(k: MeshKit, what: String, blade := 1.15) -> void:
	var was := k.line
	if what == "bow":
		k.part(MeshKit.P_HELD, SHOULDER_L)
		k.tone = Color("d4682f")
		var arc := PackedVector3Array()
		for i in 5:
			var a := lerpf(-1.2, 1.2, i / 4.0)
			arc.append(HAND_L + Vector3(0, sin(a) * 0.86, -0.02 + (1.0 - cos(a)) * 0.6))
		arc[0] += Vector3(0, 0, -0.06)   # the tips curl forward
		arc[4] += Vector3(0, 0, -0.06)
		k.tube(arc, 0.06, 0.045, 4)
		k.line = 0.0
		k.tone = Color("f3e7c4")
		k.beam(arc[0], arc[4], 0.025, 0.025, Vector3.RIGHT)
		k.part(MeshKit.P_HELD, SHOULDER_R)   # the arrow is in the other hand; the shader lets it go
		k.line = 0.5
		k.tone = Color("f3e7c4")
		k.beam(HAND_R, HAND_R + Vector3(0, 0.85, 0), 0.05, 0.05, Vector3.RIGHT)
		k.line = was
		return
	if what == "drum":
		for hand: Vector3 in [HAND_L, HAND_R]:
			k.part(MeshKit.P_HELD, SHOULDER_L if hand.x < 0.0 else SHOULDER_R)
			k.tone = Color("e6c88a")
			k.beam(hand + Vector3(0, -0.1, 0), hand + Vector3(0, 0.55, 0), 0.08, 0.08, Vector3.RIGHT)
		return
	k.part(MeshKit.P_HELD, SHOULDER_R)
	match what:
		"spear":
			k.tone = Color("a9743a")
			k.beam(HAND_R + Vector3(0, -0.8, 0), HAND_R + Vector3(0, 1.45, 0), 0.065, 0.065, Vector3.FORWARD)
			k.tone = STEEL
			k.lathe(PackedVector2Array([Vector2(0.03, 1.4), Vector2(0.11, 1.56), Vector2(0.005, 2.0)]), 4, HAND_R)
		"sword":
			sword(k, HAND_R, blade)
		"crossbow":    # stock along +Y, the bow across its front
			k.tone = WOOD
			k.beam(HAND_R + Vector3(-0.04, -0.2, 0), HAND_R + Vector3(-0.04, 0.75, 0), 0.1, 0.12, Vector3.FORWARD)
			k.tone = Color("3b2416")
			k.tube(PackedVector3Array([HAND_R + Vector3(-0.56, 0.42, 0), HAND_R + Vector3(-0.3, 0.64, 0), HAND_R + Vector3(0.22, 0.64, 0), HAND_R + Vector3(0.48, 0.42, 0)]), 0.045, -1.0, 4)
		"oar":         # a paddle, blade up, as a weapon
			k.tone = Color("a8763e")
			k.beam(HAND_R + Vector3(0, -0.55, 0), HAND_R + Vector3(0, 0.85, 0), 0.08, 0.08, Vector3.FORWARD)
			k.tone = Color("d8a055")
			k.lathe(PackedVector2Array([Vector2(0.05, 0.75), Vector2(0.2, 0.98), Vector2(0.19, 1.5), Vector2(0.06, 1.66)]), 6, HAND_R, Basis.from_scale(Vector3(1.0, 1.0, 0.3)))
	k.line = was


## A straight two-edged sword standing on its hilt at `at`, `long` metres of blade.
static func sword(k: MeshKit, at: Vector3, long: float) -> void:
	k.tone = STEEL
	k.lathe(PackedVector2Array([Vector2(0.075, 0.1), Vector2(0.07, long - 0.12), Vector2(0.005, long + 0.1)]), 4, at, Basis.from_scale(Vector3(0.5, 1.0, 1.25)))
	k.tone = GOLD
	k.box(Vector3(0.1, 0.07, 0.3), at + Vector3(0, 0.1, 0))
	k.box(Vector3(0.09, 0.09, 0.09), at + Vector3(0, -0.16, 0))
