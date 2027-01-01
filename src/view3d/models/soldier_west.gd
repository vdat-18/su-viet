extends RefCounted
## The expedition and the army of the colonial power, four dress states (docs/research/3d-can-hien-dai.md, 22 23a 24b 25).
## Sure: native riflemen of 1909 in a small flat hat, wound headcloth, red sash, loose indigo or field khaki; no pointed hat
## before 1912; cotton bush hat of 1949 and American M1 helmet in 1950-54; MAS 36 rifle, MAT 49, light machine gun 24/29.
## Inferred: 1858 (dark blue coat, off-white trousers, white cap cover, straw hat of the sailors; no source in words read).
## Invented: the commander of 1909 (from the 2D battle); he is nobody by name. No flag, badge, number or writing anywhere.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Modern := preload("res://src/view3d/modern_kit.gd")
const SIZE := Vector3(1.0, 2.2, 1.6)
const TRIS := 500
const TRIS_BOSS := 900   # variant 12
const VARIANTS := 13
# 1858: 0 sailor with cutlass, 1 marine firing, 2 marine with pack and bayonet (heavy). 1909: 3 native rifleman with bayonet,
# 4 native rifleman firing (khaki), 5 French soldier in a sun helmet (heavy). 1950: 6 submachine gun, 7 rifle, 8 machine gun (heavy).
# 1954: 9 submachine gun, camouflage, 10 rifle, 11 machine gun (heavy). 12 commander of the sweep (boss of 23a)

const PINK := Color("e9b48c")
const TAN := Color("cf9257")
const NAVY := Color("2c3a63")
const CREAM := Color("ece3c8")
const INDIGO := Color("2b3350")
const KHAKI := Color("cfae74")
const RED := Color("c8351f")
const OLIVE := Color("aaa468")    # 1950, sun-bleached
const GREEN := Color("8f8e55")    # 1954
const WEB := Color("e0d3a0")
const BOOT := Color("3a2a20")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:
			_body(k, NAVY, CREAM, CREAM, BOOT, PINK, 0.68)
			k.tone = CREAM    # the wide collar on his shoulders
			k.lathe(PackedVector2Array([Vector2(0.36, 1.33), Vector2(0.2, 1.53)]), 6, Vector3.ZERO, Basis.from_scale(Figure.WIDE))
			_belt(k, INK)
			Troop.head(k, PINK)
			Modern.straw_hat(k)
			Modern.cutlass(k)
		1:
			_body(k, NAVY, CREAM, CREAM, BOOT, PINK, 0.58)
			_belt(k, CREAM)
			Modern.sash(k, CREAM)
			Troop.head(k, PINK, true)
			Modern.covered_cap(k, CREAM, INK)
			Modern.rifle(k, "crossbow", 1.25, 1.02)
		2:
			_body(k, NAVY, CREAM, CREAM, BOOT, PINK, 0.52, 0.03)
			_belt(k, CREAM)
			Modern.sash(k, CREAM)
			Modern.pack(k, Color("6b4a2c"), Color("8c96ae"))
			_epaulettes(k, Color("e0a92e"), 12)
			Troop.head(k, PINK, true)
			Modern.covered_cap(k, CREAM, INK)
			Modern.rifle(k, "spear", 1.2, 0.98, 0.55)
		3, 4:
			var coat := INDIGO if variant == 3 else KHAKI
			_body(k, coat, coat, coat.darkened(0.25), null, TAN, 0.56, 0.02)
			k.tone = RED    # the red sash, its ends hanging in front
			k.lathe(PackedVector2Array([Vector2(0.325, 0.84), Vector2(0.335, 1.0)]), 7, Vector3.ZERO, Basis.from_scale(Figure.WIDE))
			k.box(Vector3(0.24, 0.44, 0.06), Vector3(0.05, 0.68, -0.33))
			if variant == 4:
				Modern.sash(k, BOOT, 1.0, 0.09)
			Troop.head(k, TAN)
			Modern.flat_hat(k)
			if variant == 3:
				Modern.rifle(k, "spear", 1.08, 0.9, 0.5)
			else:
				Modern.rifle(k, "crossbow", 1.15, 0.92)
		5:
			_body(k, KHAKI, KHAKI, Color("b08f5a"), BOOT, PINK, 0.5, 0.04)
			Modern.webbing(k, BOOT, true, 2)
			Modern.pack(k, Color("8a6a42"), Color("c8a86a"))
			Troop.head(k, PINK, true)
			Modern.sun_helmet(k, Color("dcc493"), Color("a8854c"))
			Modern.rifle(k, "spear", 1.2, 0.98, 0.55)
		6, 7, 8:
			_body(k, OLIVE, OLIVE, WEB, BOOT, PINK, 0.68 if variant < 8 else 0.6, 0.0 if variant < 8 else 0.04)
			Modern.webbing(k, WEB, true, 2)
			if variant == 8:
				Modern.pack(k, Color("8f8a58"))
			Troop.head(k, PINK)
			if variant == 8:
				Modern.steel_helmet(k, Color("6e7048"))
			else:
				Modern.bush_hat(k, Color("c2ba80"), 0.16 if variant == 6 else 0.06)
			[Modern.mat49, _mas36, Modern.machine_gun][variant - 6].call(k)
		9, 10, 11:
			_body(k, GREEN, GREEN, GREEN.darkened(0.12), BOOT, PINK, 0.6, 0.0 if variant < 11 else 0.04)
			if variant != 10:
				_camouflage(k)
			Modern.webbing(k, WEB, true, 2)
			if variant == 11:
				Modern.pack(k, Color("a39a63"))
			Troop.head(k, PINK)
			if variant == 10:
				Modern.bush_hat(k, Color("b5ad74"), 0.14)
			else:
				Modern.steel_helmet(k, Color("737548"))
			[Modern.mat49, _mas36, Modern.machine_gun][variant - 9].call(k)
		12:
			_commander(k)
	k.part(MeshKit.P_BODY)

const INK := Color("241512")


## Ends on the chest. `thick` makes the heavy ones broader.
static func _body(k: MeshKit, coat: Color, trousers: Color, shins: Color, shoe: Variant, skin: Color, hem: float, thick := 0.0) -> void:
	if k.stance == 0:
		k.stance = Figure.STANCE["crossbow"]
	Troop.legs(k, trousers, shins if shoe is Color else skin, shoe, 0.22 + thick)
	Troop.arms(k, coat, coat.darkened(0.12), skin, 0.21 + thick)
	Troop.chest(k, coat, PackedVector2Array([Vector2(0.3 + (0.85 - hem) * 0.36 + thick, hem), Vector2(0.29 + thick, 0.92), Vector2(0.355 + thick, 1.3), Vector2(0.18, 1.52)]))


static func _belt(k: MeshKit, tone: Color) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = tone
	k.lathe(PackedVector2Array([Vector2(0.33, 0.85), Vector2(0.33, 0.95)]), 6, Vector3.ZERO, Basis.from_scale(Figure.WIDE))


## Fringed shoulder pads.
static func _epaulettes(k: MeshKit, tone: Color, _fringe := 0) -> void:
	for s: float in [-1.0, 1.0]:
		k.part(MeshKit.P_ARM_L if s < 0.0 else MeshKit.P_ARM_R, Figure.SHOULDER_L if s < 0.0 else Figure.SHOULDER_R)
		k.tone = tone
		k.lathe(PackedVector2Array([Vector2(0.2, -0.09), Vector2(0.17, 0.06)]), 6, Vector3(0.38 * s, 1.44, 0))


static func _mas36(k: MeshKit) -> void:
	Modern.rifle(k, "crossbow", 1.02, 0.72, 0.0, Color("9c6234"))


## Brush strokes of brown and dark green on the smock of the parachute troops.
static func _camouflage(k: MeshKit) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	for i in 14:
		var y := 0.72 + 0.13 * (i % 6)
		var a := i * 2.4
		var r := 0.34 if y < 0.9 else lerpf(0.325, 0.365, clampf((y - 0.95) / 0.35, 0.0, 1.0))
		k.tone = Color("6a4526") if i % 2 == 0 else Color("47552c")
		var out := Modern.on_chest(0, a, 1.0).normalized()
		Modern.mark(k, Modern.on_chest(y - 0.03, a - 0.42, r), Modern.on_chest(y + 0.04, a + 0.42, r), 0.13, out, 0.055)


static func _commander(k: MeshKit) -> void:
	var blue := Color("3c5290")
	Figure.person(k, {"coat": blue, "hem": 0.5, "trim": Color("e0a92e"), "belt": CREAM, "legs": CREAM, "shoes": Color("2a1c1c"), "skin": PINK,
		"sleeve": blue, "cuff": blue, "face": true, "hat_kind": "none", "held": "none"})
	k.part(MeshKit.P_TORSO, Figure.HIP)
	var gold := Color("f0b62f")
	k.tone = gold     # two rows of buttons, a high collar
	k.line = 0.0
	for i in 6:
		k.box(Vector3(0.07, 0.07, 0.05), Vector3(0.11 * (-1.0 if i % 2 == 0 else 1.0), 1.06 + 0.13 * (i / 2), -0.3))
	k.line = 1.0
	k.tone = Color("2a3a6c")
	k.lathe(PackedVector2Array([Vector2(0.2, 1.43), Vector2(0.19, 1.54)]), 7)
	Modern.sash(k, CREAM, 1.0, 0.13)
	k.tone = Color("5a3a22")   # the scabbard at his left
	k.beam(Vector3(-0.38, 0.95, -0.1), Vector3(-0.48, 0.3, 0.52), 0.09, 0.07)
	for s: float in [-1.0, 1.0]:
		k.part(MeshKit.P_ARM_L if s < 0.0 else MeshKit.P_ARM_R, Figure.SHOULDER_L if s < 0.0 else Figure.SHOULDER_R)
		k.tone = gold
		k.lathe(PackedVector2Array([Vector2(0.27, -0.13), Vector2(0.23, 0.0), Vector2(0.06, 0.1)]), 8, Vector3(0.39 * s, 1.43, 0), Basis(Vector3.BACK, -0.2 * s))
		k.beam(Vector3(0.345 * s, 0.87, -0.05), Vector3(0.345 * s, 0.93, -0.05), 0.2, 0.2, Vector3.FORWARD)
	k.part(MeshKit.P_HEAD, Vector3(0, 1.45, 0))
	k.tone = Color("7a4a26")   # moustache, curled up at the ends
	k.line = 0.0
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(0.0, 1.61, -0.285), Vector3(0.17 * s, 1.64, -0.25), 0.07, 0.06, Vector3.BACK)
	k.line = 1.0
	Modern.sun_helmet(k, Color("f3ead0"), Color("b8934a"))
	Modern.cutlass(k, 1.35)
	k.tone = gold
	k.lathe(PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.17, 0.1)]), 6, Figure.HAND_R)
