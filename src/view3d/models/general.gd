extends RefCounted
## The commanders of the other side up to 1789 (docs/research/3d-co-dai.md, 3d-trung-dai.md, 3d-can-hien-dai.md): one body
## (era_kit.lord), sixteen heads, coats and weapons. Nobody knows how any of them looked; faces, colours and plumes are
## invented, most after their portraits in the game. Dignified, never grotesque.
##   0 commander of Nam Việt, 1 his vanguard (both fiction): bowls of leather and iron, laced leather; the ji, a straight sword
##   2 Tô Định: an official of Han, small cap tied under the chin, dark robe with wide sleeves. No winged hat, no dragon badge
##   3 Lục Dận of Wu   4 Dương Sàn of Liang, the two boards of his time   5 Cao Chính Bình of Tang: soft black cap, two soft ends
##   6 Trần Bảo of Southern Han   7 Đỗ Cảnh Thạc, a Vietnamese warlord (collar to the left, leather)
##   8 Hầu Nhân Bảo, 9 Quách Quỳ of Song: laced armour down to the shin   10 Toa Đô, 11 Ô Mã Nhi of Yuan: fur, pointed iron, sabres
##   12 Trương Phụ, 13 Liễu Thăng of Ming   14 Tôn Sĩ Nghị: hat and beads of a Qing official; his badge is left out (its shape is
##   still a question for the teachers)   15 Chiêu Tăng of Siam: tall pointed court hat and brocade are a guess from later pictures.
## 10 and 13 ride in their battles: their coats end higher.
## Sure by period: armour of laced plates, the two boards, the long pole blade only from the 10th century on (6, 7, 13).
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Era := preload("res://src/view3d/era_kit.gd")
const SIZE := Vector3(1.2, 2.8, 1.4)
const TRIS := 1500
const VARIANTS := 16

const GOLD := Color("dfa53a")
const PALE_GOLD := Color("dcb868")
const RED := Color("c22f1c")
const INDIGO := Color("2b3a67")
const GREEN := Color("3f6b3a")
const LEATHER := Color("7d4c2c")
const BLACK := Color("231a1c")
const CREAM := Color("efe0bd")
const GREY_HAIR := Color("cfcabb")
const WOOD := Color("5e3d17")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0: _nam_viet(k)
		1: _vanguard(k)
		2: _to_dinh(k)
		3: _luc_dan(k)
		4: _duong_san(k)
		5: _cao_chinh_binh(k)
		6: _tran_bao(k)
		7: _do_canh_thac(k)
		8: _hau_nhan_bao(k)
		9: _quach_quy(k)
		10: _toa_do(k)
		11: _o_ma_nhi(k)
		12: _truong_phu(k)
		13: _lieu_thang(k)
		14: _ton_si_nghi(k)
		_: _chieu_tang(k)
	Figure.grow_head(k, 1.1)
	k.part(MeshKit.P_BODY)


static func _nam_viet(k: MeshKit) -> void:
	Era.lord(k, {"chest": 0.33, "stance": "spear", "coat": Color("8a5a2b"), "hem": 0.4, "flare": 0.5, "trim": GOLD, "beard": Era.INK, "cape": INDIGO, "knot": RED, "sleeve": INDIGO, "cuff": LEATHER})
	Era.lamellar(k, LEATHER, 3, 0.62, 1.36, 0.45, 0.35, 8, 1.08)
	Era.girdle(k, RED, GOLD, 1.08, 0.9, 0.465)
	Era.mirror(k, GOLD, Color("6a4a32"), 0.14)
	Era.shoulders(k, LEATHER, 0.22, 0.27, 6, GOLD)
	Era.bowl(k, "round", Color("6a4a32"), GOLD)
	Era.curtain(k, Color("6a4a32"))
	Era.brow(k, GOLD)
	Era.plume(k, RED)
	Era.ji(k, WOOD, Era.BRONZE, 1.45)


static func _vanguard(k: MeshKit) -> void:
	Era.lord(k, {"chest": 0.33, "coat": Color("6b4a8a"), "hem": 0.5, "flare": 0.47, "trim": GOLD, "cape": Color("56633f"), "knot": RED, "cuff": GOLD})
	Era.lamellar(k, Color("a0592e"), 2, 0.8, 1.36, 0.4, 0.35, 8, 1.08, 0.25)
	Era.girdle(k, INDIGO, GOLD, 1.08, 0.9, 0.45)
	Era.shoulders(k, Color("a0592e"), 0.18, 0.26, 6, GOLD)
	Era.bowl(k, "round", RED, GOLD)
	Era.brow(k, GOLD, RED)
	Era.feather(k, GOLD, -0.36, 2.1, 0.9, 0.42)
	Era.feather(k, RED, 0.0, 2.12, 1.15, 0.75)
	Era.feather(k, GOLD, 0.36, 2.1, 0.9, 0.42)
	Troop.blade(k, 1.35)


static func _to_dinh(k: MeshKit) -> void:
	var robe := Color("2a3150")
	Era.lord(k, {"coat": robe, "hem": 0.14, "flare": 0.58, "girth": 1.1, "trim": Color("7f9a6a"), "lapel": Color("7f9a6a"), "wide": true, "cuff": robe.darkened(0.2), "beard": Era.INK})
	Era.girdle(k, RED, GOLD, 1.1)
	k.tone = RED   # the ribbon of his office, hanging from the belt
	k.box(Vector3(0.17, 0.56, 0.06), Vector3(0.16, 0.56, -0.48))
	k.tone = Color("7f9a6a")
	for s: float in [-1.0, 1.0]:
		k.part(MeshKit.P_ARM_L if s < 0.0 else MeshKit.P_ARM_R, Figure.SHOULDER_L if s < 0.0 else Figure.SHOULDER_R)
		Era.turned(k, PackedVector2Array([Vector2(0.3, -0.29), Vector2(0.265, -0.2)]), 6, (Figure.SHOULDER_L if s < 0.0 else Figure.SHOULDER_R) + Figure.ELBOW)
	# the cap: a band round the head, a board leaning back over it, ties under the chin
	Era.head(k)
	k.tone = BLACK
	Era.turned(k, PackedVector2Array([Vector2(0.325, 1.74), Vector2(0.325, 1.9), Vector2(0.24, 1.98)]), 8)
	k.loft([PackedVector3Array([Vector3(-0.2, 1.88, -0.3), Vector3(0.2, 1.88, -0.3), Vector3(0.2, 1.98, -0.3), Vector3(-0.2, 1.98, -0.3)]),
		PackedVector3Array([Vector3(-0.25, 1.9, 0.3), Vector3(0.25, 1.9, 0.3), Vector3(0.25, 2.3, 0.26), Vector3(-0.25, 2.3, 0.26)])])
	k.tone = GOLD
	k.box(Vector3(0.44, 0.07, 0.07), Vector3(0, 1.84, -0.3))
	k.tone = RED
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(0.31 * s, 1.82, -0.05), Vector3(0.07 * s, 1.46, -0.2), 0.05, 0.05, Vector3.FORWARD)
	Figure.sword(k, _hand(k), 1.3)


## The right hand, ready to hold something.
static func _hand(k: MeshKit) -> Vector3:
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	return Figure.HAND_R


static func _luc_dan(k: MeshKit) -> void:
	Era.lord(k, {"calm": true, "chest": 0.33, "coat": Color("2e5a4f"), "hem": 0.34, "flare": 0.52, "trim": PALE_GOLD, "beard": Era.INK, "cape": RED, "sleeve": INDIGO, "cuff": PALE_GOLD})
	Era.lamellar(k, PALE_GOLD, 3, 0.74, 1.36, 0.42, 0.35, 8, 1.08, 0.18)
	Era.girdle(k, GREEN, GOLD, 1.08, 0.9, 0.465)
	Era.hips(k, PALE_GOLD, 0.48, GREEN)
	Era.shoulders(k, PALE_GOLD, 0.24, 0.26, 6, INDIGO)
	Era.bowl(k, "round", INDIGO, GOLD)
	Era.brow(k, GOLD, INDIGO)
	Era.plume(k, RED)
	Figure.sword(k, _hand(k), 1.4)


static func _duong_san(k: MeshKit) -> void:
	Era.lord(k, {"stance": "spear", "coat": INDIGO, "hem": 0.52, "flare": 0.48, "trim": GOLD, "legs": CREAM, "shin": CREAM.darkened(0.2), "thick": 0.3, "beard": Era.INK, "cape": Color("8e2a22"), "cape_end": 0.4, "cuff": Color("8e2a22")})
	Era.two_boards(k, GOLD, RED, INDIGO, 0.7)
	Era.girdle(k, RED, GOLD, 1.04, 0.88)
	Era.shoulders(k, Color("8e2a22"), 0.14, 0.25, 6)
	Era.bowl(k, "round", INDIGO, GOLD)
	Era.curtain(k, INDIGO.lightened(0.08))
	Era.brow(k, GOLD)
	Era.plume(k, RED)
	Troop.spear(k, WOOD, RED, 1.6)


static func _cao_chinh_binh(k: MeshKit) -> void:
	var robe := Color("b32d1e")
	Era.lord(k, {"coat": robe, "hem": 0.16, "flare": 0.56, "girth": 1.24, "trim": Color("7d1d17"), "wide": true, "cuff": CREAM, "beard": Era.INK})
	k.tone = GREEN   # the round collar
	Era.turned(k, PackedVector2Array([Vector2(0.3, 1.41), Vector2(0.18, 1.57)]), 8, Vector3.ZERO, Era.wide(1.24))
	Era.girdle(k, BLACK, GOLD, 1.24, 0.86)
	k.tone = GOLD
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.1, 0.12, 0.07), Vector3(0.22 * s, 0.86, -0.38))
	# the soft black cap: low in front, two lobes behind, two soft ends down his back
	Era.head(k)
	k.tone = BLACK
	Era.turned(k, PackedVector2Array([Vector2(0.33, 1.75), Vector2(0.33, 1.92), Vector2(0.24, 2.0)]), 8)
	for s: float in [-1.0, 1.0]:
		Era.turned(k, PackedVector2Array([Vector2(0.15, 1.9), Vector2(0.18, 2.1), Vector2(0.07, 2.24)]), 5, Vector3(0.1 * s, 0, 0.13))
		Figure.ribbon(k, PackedVector3Array([Vector3(0.08 * s, 1.84, 0.32), Vector3(0.14 * s, 1.6, 0.46), Vector3(0.18 * s, 1.2, 0.5)]), 0.09, 0.13)
		Era.head(k)
	Figure.sword(k, _hand(k), 1.25)


static func _tran_bao(k: MeshKit) -> void:
	Era.lord(k, {"chest": 0.33, "stance": "spear", "coat": Color("8b2f3c"), "hem": 0.32, "flare": 0.53, "trim": GOLD, "beard": Era.INK, "cape": INDIGO, "knot": INDIGO.lightened(0.12), "cuff": Color("4b4a52")})
	Era.lamellar(k, Color("5c5a62"), 4, 0.58, 1.36, 0.47, 0.35, 8, 1.08, 0.28)
	Era.girdle(k, GOLD, RED, 1.08, 0.9, 0.465)
	Era.shoulders(k, Color("5c5a62"), 0.25, 0.27, 6, GOLD)
	Era.bowl(k, "round", Color("4b4a52"), GOLD)
	Era.curtain(k, Color("5c5a62"))
	Era.brow(k, GOLD)
	Era.tuft(k, RED, 2.12, 0.19, 0.55, 6)
	Era.glaive(k, WOOD, RED)


static func _do_canh_thac(k: MeshKit) -> void:
	# seen from above a wide rim is all there is of him: the cap of his men, narrow on top, so that face, collar and coat show
	Era.lord(k, {"chest": 0.33, "stance": "spear", "skin": Color("dfab78"), "coat": GREEN, "hem": 0.56, "flare": 0.43, "trim": PALE_GOLD, "lapel": PALE_GOLD, "left": true, "beard": Era.INK, "cape": Color("b8321f"), "cape_end": 0.42, "cuff": LEATHER})
	Era.lamellar(k, Color("9a6236"), 2, 0.8, 1.22, 0.385, 0.345, 8, 1.06, 0.28)
	Era.girdle(k, Color("3b2416"), PALE_GOLD, 1.06, 0.92, 0.425)
	Era.shoulders(k, LEATHER, 0.14, 0.23, 6, PALE_GOLD)
	Era.square_cap(k, BLACK, PALE_GOLD)
	Era.plume(k, RED, 2.1, 0.8)
	Era.glaive(k, WOOD, RED, 0.9, 1.0)


static func _hau_nhan_bao(k: MeshKit) -> void:
	Era.lord(k, {"calm": true, "chest": 0.33, "coat": Color("9a2a2a"), "hem": 0.2, "flare": 0.55, "trim": INDIGO, "beard": Era.INK, "cape": Color("b8321f"), "cuff": GOLD})
	Era.lamellar(k, GOLD, 4, 0.34, 1.36, 0.52, 0.35, 8, 1.08, 0.16)
	Era.girdle(k, INDIGO, PALE_GOLD, 1.08, 0.9, 0.465)
	Era.shoulders(k, GOLD, 0.28, 0.27, 6, INDIGO)
	Era.bowl(k, "cone", INDIGO, GOLD)
	Era.curtain(k, GOLD.darkened(0.12), 1.44, 1.84, 0.44)
	Era.brow(k, GOLD)
	Era.plume(k, RED, 2.38)
	Figure.sword(k, _hand(k), 1.45)


static func _quach_quy(k: MeshKit) -> void:
	Era.lord(k, {"calm": true, "chest": 0.33, "coat": Color("a8402c"), "hem": 0.2, "flare": 0.55, "trim": BLACK, "beard": GREY_HAIR, "cape": Color("7a2a20"), "knot": CREAM, "cuff": Color("8f8a7d")})
	Era.lamellar(k, Color("bdb8a8"), 4, 0.34, 1.36, 0.52, 0.35, 8, 1.08, 0.24)
	Era.girdle(k, BLACK, GOLD, 1.08, 0.9, 0.465)
	Era.shoulders(k, Color("bdb8a8"), 0.3, 0.27, 6, Color("a8402c"))
	Era.bowl(k, "round", Color("c9c4b4"), Color("a8402c"))
	Era.curtain(k, Color("a5a091"), 1.38, 1.86, 0.48, 0.35)
	Era.brow(k, GOLD)
	Era.tuft(k, RED, 2.14, 0.17, 0.42, 6)
	Figure.sword(k, _hand(k), 1.4)


static func _fur_helmet(k: MeshKit, iron: Color, fur: Color) -> void:
	Era.bowl(k, "cone", iron)
	k.tone = fur
	Era.turned(k, PackedVector2Array([Vector2(0.37, 1.73), Vector2(0.47, 1.83), Vector2(0.35, 1.95)]), 8)


static func _toa_do(k: MeshKit) -> void:
	Era.lord(k, {"chest": 0.33, "coat": Color("2f6591"), "hem": 0.46, "flare": 0.5, "trim": Color("6b4428"), "moustache": true, "beard": Era.INK, "cape": Color("b8321f"), "knot": Color("6b4428"), "cuff": Color("20364f")})
	Era.lamellar(k, Color("8c5f38"), 3, 0.7, 1.36, 0.43, 0.35, 8, 1.08, 0.24)
	Era.girdle(k, GOLD, RED, 1.08, 0.9, 0.465)
	Era.hips(k, Color("8c5f38"), 0.44, Color("20364f"))
	Era.shoulders(k, Color("8c5f38"), 0.26, 0.27, 6, Color("20364f"))
	_fur_helmet(k, Color("b5b0a0"), Color("6b4428"))
	Era.curtain(k, Color("6b4428"), 1.46, 1.8, 0.44)
	Era.tuft(k, RED, 2.38, 0.1, 0.42, 5)
	Era.sabre(k, 1.5)


static func _o_ma_nhi(k: MeshKit) -> void:
	Era.lord(k, {"calm": true, "chest": 0.33, "coat": Color("1f7a6d"), "hem": 0.24, "flare": 0.55, "trim": CREAM, "beard": GREY_HAIR, "cape": Color("20304f"), "knot": CREAM, "cuff": Color("14453f")})
	Era.lamellar(k, Color("a9a595"), 3, 0.66, 1.36, 0.45, 0.35, 8, 1.08, 0.26)
	Era.girdle(k, GOLD, Color("1f7a6d"), 1.08, 0.9, 0.465)
	Era.shoulders(k, Color("a9a595"), 0.24, 0.27, 6, Color("14453f"))
	Era.bowl(k, "cone", Color("cfcabb"), GOLD)
	Era.curtain(k, Color("7b776c"))
	Era.brow(k, GOLD)
	Era.tassel(k, Color("8f2f24"), 2.46, 0.2, 0.3)   # not two long white plumes: from above they read as horns
	Era.sabre(k, 1.5)


static func _truong_phu(k: MeshKit) -> void:
	Era.lord(k, {"calm": true, "chest": 0.33, "stance": "spear", "coat": Color("a8362a"), "hem": 0.3, "flare": 0.53, "trim": Color("3f6a58"), "beard": Era.INK, "cape": INDIGO, "cuff": GOLD})
	Era.lamellar(k, Color("a39d8d"), 3, 0.66, 1.36, 0.45, 0.35, 8, 1.08, 0.24)
	Era.girdle(k, Color("3f6a58"), GOLD, 1.08, 0.9, 0.465)
	Era.mirror(k, Color("f4efdc"), GOLD, 0.19)
	Era.hips(k, Color("a39d8d"), 0.46, GOLD)
	Era.shoulders(k, Color("a39d8d"), 0.24, 0.27, 6, GOLD)
	Era.bowl(k, "cone", Color("c9c4b4"), GOLD)
	Era.curtain(k, Color("a8362a"))
	Era.brow(k, GOLD)
	Era.tassel(k, RED, 2.56, 0.24, 0.34, 7)
	Troop.spear(k, WOOD, RED, 1.65)


static func _lieu_thang(k: MeshKit) -> void:
	Era.lord(k, {"chest": 0.33, "stance": "spear", "coat": Color("8e1f17"), "hem": 0.5, "flare": 0.48, "trim": GOLD, "moustache": true, "cape": Color("d8452c"), "knot": INDIGO, "cuff": INDIGO})
	Era.lamellar(k, GOLD, 3, 0.74, 1.36, 0.42, 0.35, 8, 1.08, 0.2)
	Era.girdle(k, INDIGO, GOLD, 1.08, 0.9, 0.465)
	Era.hips(k, GOLD, 0.5, INDIGO)
	Era.shoulders(k, GOLD, 0.24, 0.27, 6, INDIGO)
	Era.bowl(k, "cone", Color("8e1f17"), GOLD)
	Era.curtain(k, INDIGO)
	Era.brow(k, GOLD)
	Era.plume(k, RED, 2.38, 1.12)
	Era.glaive(k, WOOD, RED)


static func _ton_si_nghi(k: MeshKit) -> void:
	var robe := Color("3b5f8f")
	Era.lord(k, {"calm": true, "coat": robe, "hem": 0.14, "flare": 0.54, "girth": 1.14, "trim": GOLD, "cuff": CREAM, "sleeve": Color("26324a"), "beard": Era.INK})
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = Color("26324a")   # the dark long jacket over the robe
	Era.turned(k, PackedVector2Array([Vector2(0.48, 0.5), Vector2(0.42, 0.9), Vector2(0.4, 1.3), Vector2(0.18, 1.54)]), 8, Vector3.ZERO, Era.wide(1.14))
	k.tone = Color("6f5a3a")   # fur at the hem: it is the coldest month
	Era.turned(k, PackedVector2Array([Vector2(0.52, 0.46), Vector2(0.475, 0.57)]), 8, Vector3.ZERO, Era.wide(1.14))
	k.tone = Color("6f5a3a")
	Era.turned(k, PackedVector2Array([Vector2(0.27, 1.43), Vector2(0.17, 1.56)]), 8, Vector3.ZERO, Era.wide(1.1))
	_beads(k)
	Era.qing_hat(k, 1.12)
	k.tone = Color("e8684a")   # the knob on top
	Era.turned(k, PackedVector2Array([Vector2(0.03, 2.18), Vector2(0.09, 2.27), Vector2(0.02, 2.37)]), 5)
	k.part(MeshKit.P_CAPE, Vector3(0, 2.1, 0.1))   # one feather down his back
	k.tone = Color("2e7a5a")
	k.loft([_strip(Vector3(0, 2.16, 0.12), 0.04), _strip(Vector3(0, 2.0, 0.56), 0.1), _strip(Vector3(0, 1.66, 0.84), 0.13), _strip(Vector3(0, 1.5, 0.9), 0.03)])
	Era.sabre(k, 1.35)


static func _strip(c: Vector3, w: float) -> PackedVector3Array:
	return PackedVector3Array([c + Vector3(-w, 0, 0), c + Vector3(0, 0.03, 0.02), c + Vector3(w, 0, 0), c + Vector3(0, -0.03, -0.02)])


## The long string of beads on his chest.
static func _beads(k: MeshKit) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	var was := k.line
	k.line = 0.4
	k.tone = Color("e8684a")
	k.tube(PackedVector3Array([Vector3(-0.2, 1.47, -0.22), Vector3(-0.2, 1.2, -0.4), Vector3(0, 0.98, -0.43), Vector3(0.2, 1.2, -0.4), Vector3(0.2, 1.47, -0.22)]), 0.035, -1.0, 4)
	k.tone = GOLD
	k.box(Vector3(0.1, 0.1, 0.08), Vector3(0, 0.95, -0.44))
	k.line = was


static func _chieu_tang(k: MeshKit) -> void:
	var cloth := Color("8e1f17")
	Era.lord(k, {"calm": true, "skin": Color("dba270"), "coat": cloth, "hem": 0.62, "flare": 0.43, "trim": GOLD, "legs": Color("c4952b"), "boots": Color("c98c58"), "thick": 0.3, "moustache": true, "cape": Color("2f6b5f"), "knot": GOLD, "cuff": GOLD})
	Era.girdle(k, GOLD, CREAM)
	k.tone = GOLD   # brocade down the front
	k.beam(Vector3(0, 1.4, -0.33), Vector3(0, 0.66, -0.45), 0.15, 0.06, Vector3.BACK)
	Era.shoulders(k, GOLD, 0.08, 0.28, 6)
	# the tall pointed court hat, of the same brocade, with bands of gold
	Era.head(k)
	k.tone = cloth
	Era.turned(k, PackedVector2Array([Vector2(0.325, 1.84), Vector2(0.25, 2.08), Vector2(0.13, 2.34)]), 8)
	k.tone = GOLD
	Era.turned(k, PackedVector2Array([Vector2(0.39, 1.77), Vector2(0.4, 1.86), Vector2(0.33, 1.93)]), 8)
	Era.turned(k, PackedVector2Array([Vector2(0.29, 2.06), Vector2(0.245, 2.14)]), 8)
	Era.turned(k, PackedVector2Array([Vector2(0.17, 2.3), Vector2(0.1, 2.42), Vector2(0.06, 2.55), Vector2(0.005, 2.84)]), 7)
	Era.sabre(k, 1.35)
