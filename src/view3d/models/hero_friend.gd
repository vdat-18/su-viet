extends RefCounted
## The famous companions, each with his or her army. All INVENTED likenesses after the portraits of the game: nobody knows their faces.
## Bearing grave, no comic faces, no dragon robes in battle, nobody rides. The notes at each one say what stands on a source.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Own := preload("res://src/view3d/own_kit.gd")
const SIZE := Vector3(1.1, 2.4, 1.5)
const TRIS := 800
const VARIANTS := 13   # 0 Trưng Trắc, 1 Bà Triệu, 2 Triệu Quang Phục, 3 Phùng Hưng, 4 Đinh Bộ Lĩnh, 5 Lê Hoàn, 6 Lý Thường Kiệt,
# 7 Phạm Ngũ Lão, 8 Trần Hưng Đạo, 9 Hồ Nguyên Trừng, 10 Lê Lợi, 11 Nguyễn Huệ, 12 Nguyễn Tri Phương
const RED := Color("cf3a22")
const GOLD := Color("e9b233")
const INDIGO := Color("2f4377")
const GREEN := Color("3f6b3a")
const BROWN := Color("7a4a2c")


static func build(k: MeshKit, variant := 0) -> void:
	var look := {"skin": Color("dfa870"), "face": true, "hat_kind": "none", "legs": Color("4a3626"), "belt": GOLD, "held": "sword", "blade": 1.25}
	look.merge([
		{"coat": RED, "hem": 0.4, "trim": GOLD, "held": "spear", "skin": Color("efc08c")},
		{"coat": GOLD, "hem": 0.45, "trim": RED, "belt": RED, "cape": RED, "cape_end": 0.7, "skin": Color("efc08c")},
		{"coat": INDIGO, "armor": GOLD, "cape": RED, "belt": RED, "held": "spear"},
		{"coat": Color("a8482a"), "hem": 0.42, "belt": Color("4a2a1a"), "beard": true},
		{"coat": RED, "hem": 0.42, "beard": true, "belt": INDIGO},
		{"coat": RED, "armor": GOLD, "cape": INDIGO, "beard": true, "held": "bow"},
		{"coat": RED, "armor": Color("8d8a80"), "cape": GREEN},
		{"coat": Color("3a302e"), "armor": BROWN, "held": "spear", "belt": RED},
		{"coat": Color("a8331f"), "hem": 0.3, "cape": INDIGO, "beard": true, "shoes": Color("2a2422")},
		{"coat": Color("35707a"), "hem": 0.34, "shield": Color("8a5a2e"), "beard": true, "shoes": Color("2a2422")},
		{"coat": Color("c98f3a"), "hem": 0.45, "cape": GREEN, "beard": true, "belt": RED},
		{"coat": RED, "armor": BROWN, "cape": RED, "belt": INDIGO},
		{"coat": Color("28344a"), "hem": 0.26, "beard": true, "shoes": Color("2a2422"), "belt": Color("8a5a2e")},
	][variant], true)
	Figure.person(k, look)
	Own.hair(k)
	Own.headband(k, RED)
	k.part(MeshKit.P_BODY)
