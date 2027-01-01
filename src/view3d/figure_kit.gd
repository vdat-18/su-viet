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


## look, all optional: {skin, coat, belt, legs, shins, shoes: Color (boots) or null (bare feet), sleeve, cuff: Color,
##   hem: 0.62 (height of the coat's hem; lower = longer and wider),
##   trim: Color of a band round the hem,
##   armor: Color (rows of small plates on the chest), cord: Color between the rows, rows: 3, pads: Color (shoulder guards),
##   hat, hat_kind: "scarf" | "cone" | "helmet" | "crown" | "flat" (tuft = its badge) | "bare" (hair in a knot) | "none" (your own), tuft: Color,
##   face: bool (eyes), beard: bool, cape: Color, cape_end: height of its hem,
##   held: "spear" | "bow" | "crossbow" | "oar" | "sword" | "drum" | "none" (rows), blade: length of the sword, shield: bool or Color}
## Cost: about 250 triangles bare; armor 28 a row + cord, trim 28, pads 52, face 24, beard 20, cape 38.
static func person(k: MeshKit, look: Dictionary, legs := true) -> void:
	var skin: Color = look.get("skin", Color("d9a06b"))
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
			k.beam(Vector3(0.14 * s, 0.9, 0.0), Vector3(0.15 * s, 0.43, 0.0), 0.22, 0.25, Vector3.FORWARD)
			k.tone = look.get("shins", shoes if shoes is Color else k.tone)
			k.beam(Vector3(0.15 * s, 0.43, 0.0), Vector3(0.16 * s, 0.1, 0.0), 0.19, 0.21, Vector3.FORWARD)
			k.tone = shoes if shoes is Color else skin.darkened(0.12)
			k.box(Vector3(0.21, 0.16, 0.4), Vector3(0.16 * s, 0.08, -0.07))
	# ---- body
	k.part(MeshKit.P_TORSO, HIP)
	k.tone = coat
	k.lathe(PackedVector2Array([Vector2(0.30 + (0.85 - hem) * 0.34, hem), Vector2(0.27, 0.9), Vector2(0.33, 1.28), Vector2(0.15, 1.5)]), 8, Vector3.ZERO, wide)
	if look.get("armor") is Color:
		plates(k, look["armor"], look.get("cord", look["armor"].darkened(0.45)), 0.96, 1.34, int(look.get("rows", 3)))
	if look.get("trim") is Color:
		k.tone = look["trim"]
		var r := 0.30 + (0.85 - hem) * 0.34
		k.line = 0.5
		k.lathe(PackedVector2Array([Vector2(r + 0.03, hem - 0.03), Vector2(r + 0.005, hem + 0.07)]), 8, Vector3.ZERO, wide)
		k.line = 1.0
	k.tone = look.get("belt", Color("b8321f"))
	k.lathe(PackedVector2Array([Vector2(0.30, 0.84), Vector2(0.31, 0.96)]), 8, Vector3.ZERO, wide)
	if look.get("cape") is Color:
		cape(k, look["cape"], float(look.get("cape_end", 0.5)))
	# ---- head
	k.part(MeshKit.P_HEAD, Vector3(0, 1.45, 0))
	k.tone = skin
	k.lathe(PackedVector2Array([Vector2(0.14, 1.42), Vector2(0.27, 1.56), Vector2(0.29, 1.86)]), 8)
	if bool(look.get("face", false)):
		face(k)
	if bool(look.get("beard", false)):
		beard(k)
	hat(k, str(look.get("hat_kind", "scarf")), look.get("hat", INK), look.get("tuft", Color("c8351f")))
	# ---- arms
	var sleeve: Color = look.get("sleeve", coat)
	var cuff: Color = look.get("cuff", skin)
	for s: float in [-1.0, 1.0]:
		var at := SHOULDER_L if s < 0.0 else SHOULDER_R
		k.part(MeshKit.P_ARM_L if s < 0.0 else MeshKit.P_ARM_R, at)
		k.tone = sleeve
		k.beam(at + Vector3(-0.05 * s, 0.1, 0), at + ELBOW, 0.2, 0.2, Vector3.FORWARD)
		k.tone = cuff
		k.beam(at + ELBOW, at + HAND + Vector3(0, 0.08, 0), 0.17, 0.17, Vector3.FORWARD)
		k.tone = skin
		k.box(Vector3(0.17, 0.17, 0.19), at + HAND)
		if look.get("pads") is Color:
			k.tone = look["pads"]
			k.lathe(PackedVector2Array([Vector2(0.23, -0.16), Vector2(0.2, 0.05), Vector2(0.05, 0.17)]), 5, at + Vector3(0.02 * s, 0.02, 0), Basis(Vector3.BACK, 0.35 * -s))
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


## Eyes and brows, dark and a little stern; only for a close look.
static func face(k: MeshKit) -> void:
	var was := k.line
	k.line = 0.0
	k.tone = INK
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(0.045 * s, 1.685, -0.275), Vector3(0.16 * s, 1.72, -0.255), 0.05, 0.045, Vector3.BACK)
	k.line = was


static func beard(k: MeshKit) -> void:
	var was := k.line
	k.line = 0.0
	k.tone = INK
	k.box(Vector3(0.24, 0.045, 0.06), Vector3(0, 1.6, -0.265))
	k.lathe(PackedVector2Array([Vector2(0.01, 1.34), Vector2(0.085, 1.54)]), 3, Vector3(0, 0, -0.24))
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


## A cape from the shoulders, flared and folded; `end` = height of its hem. It sways by itself.
static func cape(k: MeshKit, tone: Color, end := 0.5, wide := 0.0) -> void:
	k.part(MeshKit.P_CAPE, Vector3(0, 1.42, 0.2))
	k.tone = tone
	var top := Vector3(0.33 + wide, 1.47, 0.12)
	var low := Vector3(0.52 + wide, end, 0.5)
	var ribs := []
	for y: float in [0.0, 0.35, 1.0]:   # shoulders, shoulder blades, hem; five folds across
		var c := top.lerp(low, y)
		var bow := 0.16 * (1.0 - y * 0.4)
		var fold := 0.07 * y
		var out := PackedVector3Array()
		for i in 5:
			var u := (i - 2) / 2.0
			out.append(Vector3(c.x * u, c.y, c.z + bow * (1.0 - u * u) + (fold if i % 2 == 0 else -fold)))
		for i: int in [4, 0]:
			out.append(out[i] + Vector3(0, 0, -0.07))
		ribs.append(out)
	k.loft(ribs)
	k.part(MeshKit.P_TORSO, HIP)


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
