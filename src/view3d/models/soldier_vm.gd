extends RefCounted
## The soldiers of the Viet Minh (Vệ quốc đoàn, then Quân đội nhân dân) in 1950 and 1954, docs/research/3d-can-hien-dai.md 24b 25.
## Sure: woven helmet under a net, quilted sleeveless vest from the end of 1947, black sandals cut from tyres, no common
## uniform yet in 1950; long-sleeved padded jacket issued in 1954. Inferred: colours, which man has which gun (rifles of the
## Mauser kind, the Soviet and Chinese submachine gun with a drum in 1954). Never here: hard green sun helmet, AK, tank.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Modern := preload("res://src/view3d/modern_kit.gd")
const SIZE := Vector3(1.0, 2.2, 1.6)
const TRIS := 500
const VARIANTS := 5   # 1950: 0 storm trooper with bayonet, 1 rifle; 1954: 2 submachine gun, 3 rifle; 4 with a shovel

const SKIN := Color("cf9257")
const BROWN := Color("7c4a2a")
const INDIGO := Color("2f4468")
const VEST := Color("566b34")
const PADDED := Color("4f6338")
const NET := Color("7d6c3a")
const DARK := Color("3b2c20")


static func build(k: MeshKit, variant := 0) -> void:
	k.stance = Figure.STANCE["crossbow"] if variant % 2 == 1 or variant == 2 else Figure.STANCE["spear"]
	match variant:
		0:
			_vest(k, BROWN, INDIGO)
			_head(k, 3)
			Modern.rifle(k, "spear", 1.05, 0.88, 0.45, Modern.WOOD, true)
		1:
			_vest(k, Color("35507a"), BROWN)
			_head(k, 4)
			Modern.rifle(k, "crossbow", 1.1, 0.9)
		2:
			_jacket(k)
			_head(k, 5)
			Modern.drum_gun(k)
		3:
			_jacket(k)
			_head(k, 4)
			Modern.rifle(k, "crossbow", 1.1, 0.9)
		4:
			_jacket(k, true)
			_head(k, 3)
			Modern.shovel(k)
	k.part(MeshKit.P_BODY)


static func _head(k: MeshKit, leaves: int) -> void:
	Troop.head(k, SKIN)
	Modern.woven_helmet(k, NET, leaves)


static func _legs(k: MeshKit, trousers: Color) -> void:
	Troop.legs(k, trousers, trousers.darkened(0.15), null)
	Modern.sandals(k, SKIN)


## 1950: his own shirt and trousers, and the quilted vest, open at the arms, sewn in lozenges.
static func _vest(k: MeshKit, shirt: Color, trousers: Color) -> void:
	_legs(k, trousers)
	Troop.arms(k, shirt, shirt, SKIN)
	Troop.chest(k, VEST, PackedVector2Array([Vector2(0.37, 0.7), Vector2(0.325, 0.94), Vector2(0.385, 1.3), Vector2(0.2, 1.52)]))
	k.tone = Color("dccf96")   # the lozenges show in front, where the chest is flat
	for i in 2:
		for s: float in [-1.0, 1.0]:
			Modern.mark(k, Vector3(-0.14 * s, 0.97 + 0.17 * i, -0.262 - 0.022 * i), Vector3(0.14 * s, 1.14 + 0.17 * i, -0.284 - 0.022 * i), 0.045, Vector3.FORWARD, 0.03)
	_belt(k)


## 1954: padded jacket with long sleeves, seams running down it.
static func _jacket(k: MeshKit, rolled := false) -> void:
	var trousers := PADDED.darkened(0.12)
	_legs(k, trousers)
	Troop.arms(k, PADDED, SKIN if rolled else PADDED.lightened(0.08), SKIN, 0.235)
	Troop.chest(k, PADDED, PackedVector2Array([Vector2(0.385, 0.64), Vector2(0.325, 0.92), Vector2(0.385, 1.3), Vector2(0.2, 1.53)]), 7)
	k.tone = PADDED.darkened(0.4)
	for z: float in [-1.0, 1.0]:
		for i in 3:
			var x := -0.2 + 0.2 * i
			Modern.mark(k, Vector3(x, 0.97, z * 0.265), Vector3(x, 1.38, z * 0.27), 0.05, Vector3(0, 0, z), 0.08)
	_belt(k)


## Belt, and the cloth tube of rice across his chest: the line that tells him from the other side.
static func _belt(k: MeshKit) -> void:
	k.tone = DARK
	k.lathe(PackedVector2Array([Vector2(0.36, 0.85), Vector2(0.36, 0.95)]), 6, Vector3.ZERO, Basis.from_scale(Figure.WIDE))
	k.tone = Color("d8b878")
	k.tube(PackedVector3Array([Vector3(-0.3, 0.92, -0.22), Vector3(-0.02, 1.18, -0.38), Vector3(0.27, 1.5, -0.1), Vector3(0.05, 1.2, 0.38), Vector3(-0.3, 0.9, 0.22)]), 0.085, 0.085, 4)
