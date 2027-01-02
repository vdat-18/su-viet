extends RefCounted
## The famous companions, each with his or her army. All INVENTED likenesses after the portraits of the game: nobody knows their faces.
## Bearing grave, no comic faces, no dragon robes in battle, nobody rides. The notes at each one say what stands on a source.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Own := preload("res://src/view3d/own_kit.gd")
const Era := preload("res://src/view3d/era_kit.gd")
const SIZE := Vector3(1.1, 2.4, 1.5)
const TRIS := 1100
const VARIANTS := 13   # 0 Trưng Trắc, 1 Bà Triệu, 2 Triệu Quang Phục, 3 Phùng Hưng, 4 Đinh Bộ Lĩnh, 5 Lê Hoàn, 6 Lý Thường Kiệt,
# 7 Phạm Ngũ Lão, 8 Trần Hưng Đạo, 9 Hồ Nguyên Trừng, 10 Lê Lợi, 11 Nguyễn Huệ, 12 Nguyễn Tri Phương
const RED := Color("d83c24")
const GOLD := Color("e2a63a")
const INDIGO := Color("30508e")
const GREEN := Color("2f7d52")
const FAIR := Color("f0b88c")


const INK := Color("241512")
const WHITE := Color("e8e4d8")
const LEATHER := Color("9a5c34")
const DARK := Color("332a34")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:   # the clan seals and tattoos of the time are unknown; the banner and the bronze bird on her chest are ours
			_person(k, {"coat": RED, "hem": 0.3, "trim": GOLD, "skin": FAIR, "legs": Color("f0dfb4"), "belt": GREEN, "mild": true, "held": "none"})
			Own.stand(k, "spear")
			_mantle(k, GOLD, 0.39)
			_bird(k)
			_hair(k, true)
			_diadem(k)
			_banner(k)
		1:   # golden coat and elephant are legend (15th century and later); her long hair is from her portrait
			_person(k, {"coat": Color("f0bc3c"), "hem": 0.42, "trim": RED, "belt": RED, "skin": FAIR, "mild": true, "cape": RED, "cape_end": 0.5})
			_mantle(k, RED, 0.37)
			_hair(k, false)
			_diadem(k)
			_long_hair(k)
		2:   # king of the marshes
			_person(k, {"coat": INDIGO, "armor": GOLD, "pads": INDIGO, "belt": RED, "trim": Color("f0dfb4"), "cape": RED, "cape_trim": GOLD, "held": "spear"})
			_hair(k, true)
			_scarf(k, RED)
		3:   # "strong enough to carry an ox and fight a tiger": the biggest of them, a staff and no armour
			var was := k.xf
			k.xf = was * Transform3D(Basis.from_scale(Vector3(1.14, 1.07, 1.14)), Vector3.ZERO)
			k.figure(k.xf.origin, 1.1)
			_person(k, {"coat": Color("b4543a"), "hem": 0.44, "trim": Color("f0c878"), "belt": INDIGO, "held": "none"})
			Own.stand(k, "spear")
			Own.collar(k, Color("f0c878"), 0.01)
			_hair(k, true)
			_scarf(k, RED)
			Own.beard(k, INK, 0.24)
			Own.pole(k, Color("8a5a2e"), 1.5, 0.85, 0.11)
			k.xf = was
			k.figure()
		4:   # red coat with a golden edge; his banner of reeds is a tale of his childhood
			_person(k, {"coat": RED, "hem": 0.42, "trim": GOLD, "belt": INDIGO, "pads": LEATHER, "cape": Color("d0a040"), "cape_trim": Color("8a3018"), "cape_end": 0.4})
			Own.collar(k, GOLD, 0.01)
			_hair(k, true)
			_scarf(k, RED)
			Own.beard(k, INK)
		5:   # general of the ten armies: the leather cap of 974, gold on it
			_person(k, {"coat": RED, "armor": GOLD, "pads": RED, "belt": INDIGO, "trim": GOLD, "cape": INDIGO, "cape_trim": GOLD, "held": "bow"})
			Own.leather_cap(k, Color("5e3d22"), GOLD)
			Own.beard(k, INK)
		6:   # nearly sixty, a eunuch: no beard. Helmets are in the books, their shape is not
			_person(k, {"coat": RED, "hem": 0.5, "trim": GOLD, "armor": Color("c4c2b4"), "cord": RED, "pads": GOLD, "belt": GOLD, "cape": GREEN, "cape_trim": GOLD})
			_helmet(k, Color("9c9a92"), GOLD)
		7:   # young, from a village; the spear of the story. Trần black
			_person(k, {"coat": Color("4a4058"), "trim": RED, "armor": LEATHER, "belt": RED, "held": "spear"})
			_hair(k, true)
			_scarf(k, RED)
			Own.sash(k, RED)
		8:   # about sixty: green-blue cloth of an officer (Trần Phu), a white beard, a long plain coat
			_person(k, {"coat": Color("c8402a"), "hem": 0.3, "trim": GOLD, "cape": INDIGO, "cape_trim": GOLD, "cape_end": 0.3, "shoes": DARK})
			Own.collar(k, Color("f0dfb4"), 0.01)
			Own.turban(k, Color("2f8a94"))
			Own.beard(k, WHITE, 0.3)
		9:   # the engineer of the guns; he shelters his friends behind a shield
			_person(k, {"coat": Color("3a8a92"), "hem": 0.34, "trim": Color("f0dfb4"), "shoes": DARK, "pads": LEATHER})
			Own.collar(k, Color("f0dfb4"), 0.01)
			_folds(k)
			Own.beard(k, INK, 0.12)
			Own.round_shield(k, Color("c9573a"), GOLD, 0.52)
		10:  # brown cloth of the hills, green cape, the sword with the golden hilt
			_person(k, {"coat": Color("a4623e"), "hem": 0.44, "trim": GOLD, "belt": RED, "cape": Color("3f8a50"), "cape_trim": GOLD, "cape_end": 0.34, "blade": 1.45})
			Own.collar(k, GOLD, 0.01)
			_hair(k, true)
			_scarf(k, RED)
			Own.beard(k, INK, 0.26)
		11:  # the red scarf of Tây Sơn over the whole head, leather on a red coat
			_person(k, {"coat": RED, "armor": LEATHER, "pads": GOLD, "belt": INDIGO, "trim": GOLD, "cape": INDIGO, "cape_trim": GOLD, "blade": 1.4})
			Own.headscarf(k, Color("dc3a20"))
			k.tone = GOLD
			k.box(Vector3(0.16, 0.15, 0.06), Vector3(0, 1.87, -0.34))
		12:  # a mandarin of fifty-eight: long dark coat, black turban, white beard
			_person(k, {"coat": Color("36589a"), "hem": 0.24, "trim": Color("c8a24a"), "belt": GOLD, "shoes": DARK, "legs": Color("36589a")})
			Own.collar(k, WHITE, 0.01)
			_folds(k)
			Own.beard(k, WHITE, 0.28)
	Figure.grow_head(k, 1.13)
	k.part(MeshKit.P_BODY)


static func _person(k: MeshKit, look: Dictionary) -> void:
	var all := {"skin": Color("e0a278"),  "face": true, "hat_kind": "none", "legs": Color("4a3626"), "belt": GOLD, "held": "sword", "blade": 1.25, "cape_end": 0.4}
	all.merge(look, true)
	Figure.person(k, all)


## A collar over the shoulders.
static func _mantle(k: MeshKit, tone: Color, r: float) -> void:
	Own.torso(k)
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(r, 1.33), Vector2(0.17, 1.55)]), 8, Vector3.ZERO, Own.wide())


static func _hair(k: MeshKit, up: bool) -> void:
	Own.hair(k, up)


static func _scarf(k: MeshKit, tone: Color) -> void:
	Own.headband(k, tone, false)
	Figure.ribbon(k, PackedVector3Array([Vector3(0.05, 1.87, 0.34), Vector3(0.2, 1.74, 0.62), Vector3(0.34, 1.42, 0.82)]), 0.1, 0.24)
	Figure.ribbon(k, PackedVector3Array([Vector3(-0.03, 1.85, 0.34), Vector3(-0.1, 1.45, 0.66)]), 0.1, 0.22)


## Red band, a small gold ornament on the brow; the tall crowns of the pictures are left out.
static func _diadem(k: MeshKit) -> void:
	_scarf(k, RED)
	Own.head(k)
	k.tone = GOLD
	Era.turned(k, PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.15, 0.14), Vector2(0.01, 0.34)]), 4, Vector3(0, 1.82, -0.32), Basis.from_scale(Vector3(1.0, 1.0, 0.4)))


## The bird of the bronze drums, spread on her chest.
static func _bird(k: MeshKit) -> void:
	Own.torso(k)
	k.line = 0.0
	k.tone = GOLD
	for s: float in [-1.0, 1.0]:
		Own.strip(k, [Vector2(0.0, 1.06), Vector2(0.13 * s, 1.2), Vector2(0.27 * s, 1.18)], 0.1, 0.03)
	Own.strip(k, [Vector2(0.0, 0.98), Vector2(0.0, 1.27)], 0.08, 0.04)
	k.line = 1.0


## A plain red banner with two tails, in her right hand.
static func _banner(k: MeshKit) -> void:
	var h := Own.held_right(k, "spear")
	k.tone = Color("8a5a2e")
	k.beam(h + Vector3(0, -0.85, 0), h + Vector3(0, 1.9, 0), 0.08, 0.08, Vector3.FORWARD)
	k.tone = Color("f04a2c")
	var ribs := []
	for p: Array in [[0.03, 1.8, 0.85], [0.5, 1.84, 0.95], [0.98, 1.66, 0.9], [1.35, 1.74, 1.1]]:
		var w := 0.06 if p[0] < 1.3 else 0.02
		ribs.append(PackedVector3Array([h + Vector3(-0.03, p[2], p[0]), h + Vector3(w, (p[1] + p[2]) * 0.5, p[0]), h + Vector3(-0.03, p[1], p[0]), h + Vector3(-w, (p[1] + p[2]) * 0.5, p[0])]))
	k.loft(ribs)
	k.tone = GOLD
	Era.turned(k, PackedVector2Array([Vector2(0.03, 1.86), Vector2(0.11, 2.0), Vector2(0.01, 2.3)]), 4, h)


## A black turban wound in many turns, one of them catching the light.
static func _folds(k: MeshKit) -> void:
	Own.turban(k, DARK, DARK)
	k.line = 0.0
	k.tone = Color("57504c")
	Era.turned(k, PackedVector2Array([Vector2(0.365, 1.9), Vector2(0.325, 1.97)]), 8)
	k.line = 1.0


## Black hair loose down her back, over the cape.
static func _long_hair(k: MeshKit) -> void:
	k.part(MeshKit.P_CAPE, Vector3(0, 1.8, 0.2))
	k.tone = INK
	var ribs := []
	for p: Array in [[1.9, 0.2, 0.28], [1.5, 0.42, 0.32], [1.05, 0.56, 0.27], [0.72, 0.64, 0.08]]:
		ribs.append(PackedVector3Array([Vector3(-p[2], p[0], p[1]), Vector3(0, p[0], p[1] + 0.14), Vector3(p[2], p[0], p[1]), Vector3(0, p[0], p[1] - 0.12)]))
	k.loft(ribs)


static func _helmet(k: MeshKit, iron: Color, rim: Color) -> void:
	Own.head(k)
	k.tone = iron
	Era.turned(k, PackedVector2Array([Vector2(0.34, 1.84), Vector2(0.28, 2.05), Vector2(0.08, 2.2)]), 8)
	k.box(Vector3(0.54, 0.38, 0.12), Vector3(0, 1.66, 0.27))
	k.tone = rim
	Era.turned(k, PackedVector2Array([Vector2(0.38, 1.78), Vector2(0.32, 1.9)]), 8)
	Era.turned(k, PackedVector2Array([Vector2(0.06, 2.17), Vector2(0.01, 2.42)]), 5)
	k.tone = RED
	Figure.ribbon(k, PackedVector3Array([Vector3(0, 2.3, 0.02), Vector3(0, 2.28, 0.4), Vector3(0, 1.95, 0.7)]), 0.1, 0.28)
