extends RefCounted
## What the common soldiers of both sides are made of (models/soldier_viet.gd, models/soldier_han.gd): limbs with a knee and
## an elbow, a head, and their arms. Same joints as figure_kit.gd, so that toon.gdshader moves them all alike; thicker and
## plainer than the heroes, because a whole crew is on every boat. Weapons stand straight up from the hand (+Y = where they
## point); the shader tips them.

const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const DRUM := 5                 # MeshKit.stance, next to figure_kit.STANCE
const IRON := Color("dcdacb")
const INK := Color("241512")


## Two legs: `thigh` and `shin` colours, `shoe` a Color or null for bare feet.
static func legs(k: MeshKit, thigh: Color, shin: Color, shoe: Variant, thick := 0.22) -> void:
	for s: float in [-1.0, 1.0]:
		k.part(MeshKit.P_LEG_L if s < 0.0 else MeshKit.P_LEG_R, Vector3(0.15 * s, 0.85, 0.0))
		k.tone = thigh
		limb(k, Vector3(0.14 * s, 0.88, 0.0), Vector3(0.16 * s, 0.41, 0.0), thick + 0.07, thick + (0.05 if thigh != shin else 0.0))
		k.tone = shin
		limb(k, Vector3(0.16 * s, 0.46, 0.0), Vector3(0.165 * s, 0.05, 0.02), thick + 0.01, thick - 0.06)
		k.tone = shoe if shoe is Color else shin.darkened(0.05)
		Figure.foot(k, Vector3(0.17 * s, 0.0, 0.0), 0.15 if not shoe is Color else 0.22, 0.21, 0.4)


## A limb from `a` to `b`, `w0` and `w1` thick: four sides, round to the light. 12 triangles, like a beam.
static func limb(k: MeshKit, a: Vector3, b: Vector3, w0: float, w1: float) -> void:
	Figure.pipe(k, PackedVector3Array([a, b]), [w0 * 0.68, w1 * 0.68], 4, 0.8)


## The chest, from (radius, height) pairs, wider than deep.
static func chest(k: MeshKit, tone: Color, profile: PackedVector2Array, sides := 8) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = tone
	var was := k.soft
	k.soft = maxf(0.75, was)
	k.lathe(profile, sides, Vector3.ZERO, Basis.from_scale(Figure.WIDE))
	k.soft = was


static func arms(k: MeshKit, sleeve: Color, cuff: Color, skin: Color, thick := 0.21) -> void:
	for s: float in [-1.0, 1.0]:
		var at := Figure.SHOULDER_L if s < 0.0 else Figure.SHOULDER_R
		k.part(MeshKit.P_ARM_L if s < 0.0 else MeshKit.P_ARM_R, at)
		k.tone = sleeve
		limb(k, at + Vector3(-0.05 * s, 0.11, 0), at + Figure.ELBOW, thick, thick + (0.04 if sleeve != cuff else -0.01))
		k.tone = cuff
		limb(k, at + Figure.ELBOW + Vector3(0, 0.04, 0), at + Figure.HAND + Vector3(0, -0.08, 0), thick - 0.03, thick - 0.05)
		if cuff != skin:
			var was := k.soft
			k.soft = maxf(0.8, was)
			k.tone = skin
			k.box(Vector3(0.18, 0.16, 0.2), at + Figure.HAND + Vector3(0, -0.04, 0))
			k.soft = was


static func head(k: MeshKit, skin: Color, moustache := false) -> void:
	k.part(MeshKit.P_HEAD, Vector3(0, 1.45, 0))
	k.tone = skin
	var was := k.soft
	k.soft = 0.9
	k.lathe(PackedVector2Array([Vector2(0.2, 1.42), Vector2(0.31, 1.6), Vector2(0.285, 1.87)]), 8)
	k.soft = was
	k.tone = INK
	for s: float in [-1.0, 1.0]:   # eyes, large enough to be seen from above
		Figure.mark(k, Vector3(0.115 * s, 1.665, -0.3), 0.09, 0.14, 0.35 * s)
	if moustache:
		var line := k.line
		k.line = 0.0
		chip(k, Vector3(0, 1.575, -0.275), 0.22, 0.05)
		k.line = line


## A flat dark mark on something that faces ahead: 4 triangles.
static func chip(k: MeshKit, at: Vector3, w: float, h: float) -> void:
	_four(k, at + Vector3(-w * 0.5, h * 0.35, 0.02), at + Vector3(w * 0.5, h * 0.35, 0.02), at + Vector3(0, -h * 0.65, 0.02), at + Vector3(0, 0, -0.035))


## The least solid there is: four corners.
static func _four(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var p := PackedVector3Array([a, b, c, d])
	var t := PackedInt32Array([0, 1, 2, 0, 3, 1, 1, 3, 2, 2, 3, 0])
	MeshKit._outward(p, t)
	k.solid(p, t)


# ---------------------------------------------------------------- arms and tools

static func spear(k: MeshKit, wood: Color, tuft: Variant = null, up := 1.35) -> void:
	k.stance = Figure.STANCE["spear"]
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	var h := Figure.HAND_R
	k.tone = wood
	k.beam(h + Vector3(0, -0.85, 0), h + Vector3(0, up + 0.05, 0), 0.075, 0.075, Vector3.FORWARD)
	if tuft is Color:
		k.tone = tuft
		k.lathe(PackedVector2Array([Vector2(0.13, up - 0.2), Vector2(0.05, up + 0.03)]), 4, h)
	k.tone = IRON
	k.lathe(PackedVector2Array([Vector2(0.04, up), Vector2(0.14, up + 0.17), Vector2(0.005, up + 0.62)]), 4, h, Basis.from_scale(Vector3(1.0, 1.0, 0.7)))


## A javelin, short and thick, and two more on his back.
static func javelins(k: MeshKit, wood: Color) -> void:
	spear(k, wood, null, 0.85)
	k.part(MeshKit.P_TORSO, Figure.HIP)
	for s: float in [-1.0, 1.0]:
		k.tone = wood
		k.beam(Vector3(-0.2 * s, 0.75, 0.34), Vector3(0.26 * s, 1.95, 0.3), 0.06, 0.06)


static func bow(k: MeshKit, wood: Color, arrow: Color, fletch: Color) -> void:
	k.stance = Figure.STANCE["bow"]
	k.part(MeshKit.P_HELD, Figure.SHOULDER_L)
	var h := Figure.HAND_L
	k.tone = wood
	var arc := PackedVector3Array()
	for i in 5:
		var a := lerpf(-1.25, 1.25, i / 4.0)
		arc.append(h + Vector3(0, sin(a) * 0.86, -0.03 + (1.0 - cos(a)) * 0.52))
	arc[0].z -= 0.08
	arc[4].z -= 0.08
	k.tube(arc, 0.055, -1.0, 4)
	# the string: its middle goes with the other hand
	var was := k.line
	k.line = 0.0
	k.tone = Color("f3e7c4")
	k.beam(arc[0], arc[4], 0.022, 0.022, Vector3.RIGHT)
	k.line = 0.7
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	h = Figure.HAND_R
	k.tone = arrow
	k.beam(h, h + Vector3(0, 1.0, 0), 0.045, 0.045, Vector3.FORWARD)
	k.tone = IRON
	k.cone(0.075, 0.2, h + Vector3(0, 0.98, 0), 4)
	k.tone = fletch
	chip(k, h + Vector3(0, 0.12, 0), 0.2, 0.3)
	k.line = was


static func quiver(k: MeshKit, tone: Color, fletch: Color) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = tone
	k.beam(Vector3(-0.12, 0.82, 0.3), Vector3(0.2, 1.5, 0.37), 0.2, 0.17, Vector3.BACK)
	k.tone = fletch
	k.beam(Vector3(0.2, 1.5, 0.37), Vector3(0.28, 1.68, 0.385), 0.24, 0.13, Vector3.BACK)


## Stock along +Y, the bow across its front, +Z is its upper side.
static func crossbow(k: MeshKit, wood: Color, prod: Color, bolt: Color) -> void:
	k.stance = Figure.STANCE["crossbow"]
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	var h := Figure.HAND_R + Vector3(-0.05, 0, 0.04)
	k.tone = wood
	k.beam(h + Vector3(0, -0.4, 0), h + Vector3(0, 0.72, 0), 0.12, 0.13, Vector3.FORWARD)
	k.tone = prod
	k.tube(PackedVector3Array([h + Vector3(-0.66, 0.34, 0.02), h + Vector3(-0.38, 0.6, 0.02), h + Vector3(0.38, 0.6, 0.02), h + Vector3(0.66, 0.34, 0.02)]), 0.055, -1.0, 4)
	var was := k.line
	k.line = 0.0
	k.tone = Color("b9a27a")
	_four(k, h + Vector3(-0.64, 0.35, 0.03), h + Vector3(0.64, 0.35, 0.03), h + Vector3(0, 0.2, 0.06), h + Vector3(0, 0.24, 0.09))
	k.tone = bolt
	k.beam(h + Vector3(0, 0.05, 0.1), h + Vector3(0, 0.85, 0.1), 0.05, 0.05, Vector3.FORWARD)
	k.line = was


## A straight blade with one edge, and its guard.
static func blade(k: MeshKit, long := 1.05) -> void:
	k.stance = Figure.STANCE["sword"]
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	var h := Figure.HAND_R
	k.tone = IRON
	k.loft([PackedVector3Array([h + Vector3(-0.03, 0.1, -0.09), h + Vector3(0.03, 0.1, -0.09), h + Vector3(0.03, 0.1, 0.09), h + Vector3(-0.03, 0.1, 0.09)]),
		PackedVector3Array([h + Vector3(-0.02, long, -0.12), h + Vector3(0.02, long, -0.12), h + Vector3(0.02, long - 0.2, 0.08), h + Vector3(-0.02, long - 0.2, 0.08)])])
	k.tone = Color("3b2416")
	k.box(Vector3(0.12, 0.08, 0.28), h + Vector3(0, 0.1, 0))


## In front of his left hand, upright: `outline` (x, y) seen from ahead, going round.
static func shield(k: MeshKit, tone: Color, outline: PackedVector2Array, at := Vector3(0.06, 0.0, -0.2)) -> Vector3:
	k.part(MeshKit.P_HELD, Figure.SHOULDER_L)
	k.tone = tone
	var c := Figure.HAND_L + at
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for p in outline:
		var bend := p.x * p.x * 0.25   # a little round, like a roof tile
		a.append(c + Vector3(p.x, p.y, -0.05 + bend))
		b.append(c + Vector3(p.x, p.y, 0.05 + bend))
	k.loft([a, b])
	return c


## A war drum hung before him, skin up, and a stick in each hand.
static func drum(k: MeshKit, body: Color, skin: Color) -> void:
	k.stance = DRUM
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = body
	var c := Vector3(0, 0.62, -0.66)
	k.lathe(PackedVector2Array([Vector2(0.34, 0.0), Vector2(0.43, 0.2), Vector2(0.36, 0.42)]), 8, c)
	k.tone = skin
	k.lathe(PackedVector2Array([Vector2(0.4, 0.4), Vector2(0.37, 0.5)]), 8, c)
	for at: Vector3 in [Figure.HAND_L, Figure.HAND_R]:
		k.part(MeshKit.P_HELD, Figure.SHOULDER_L if at.x < 0.0 else Figure.SHOULDER_R)
		k.tone = Color("e6d2a5")
		k.beam(at + Vector3(0, -0.08, 0), at + Vector3(0, 0.5, 0), 0.085, 0.085, Vector3.FORWARD)
