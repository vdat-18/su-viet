extends RefCounted
## A peach tree in flower, the sign of Tet: it stands along the march of 1789 (ep21). Two sizes: 0 a garden tree, 1 a young one.
## 2 is the hoa ban (Bauhinia) of the north-west, white with a breath of violet, in flower in March and April: ep25.
## Sure: peach blossom belongs to Tet in the north; these trees on this road are ours. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(5.4, 6.4, 5.2)
const TRIS := 420
const VARIANTS := 3


static func build(k: MeshKit, variant := 0) -> void:
	var s := 1.0 if variant != 1 else 0.72
	k.tone = Color("5a3a26")
	k.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0.25, 1.2, 0) * s, Vector3(-0.05, 2.5, 0.1) * s]), 0.34 * s, 0.22 * s, 5)
	var arms := [Vector3(-1.5, 4.0, 0.3), Vector3(1.55, 4.1, 0.2), Vector3(0.1, 4.9, -0.5), Vector3(-0.5, 3.6, 1.4), Vector3(0.9, 3.4, 1.2)]
	for a: Vector3 in arms:
		k.tube(PackedVector3Array([Vector3(0, 2.2, 0.05) * s, a * s]), 0.16 * s, 0.07 * s, 3)
	var pinks := [Color("e07e96"), Color("ec98aa"), Color("f6bfc8"), Color("e78aa0"), Color("f2aab8")]
	if variant == 2:
		pinks = [Color("e6d6e4"), Color("f4ebf0"), Color("fdf8f4"), Color("ead4e6"), Color("f6eef2")]
	for i in arms.size():
		var r := (1.55 if i < 3 else 1.2) * s
		var at := (arms[i] as Vector3) * Vector3(0.82, 1.0, 0.82) * s - Vector3(0, r * 0.6, 0)
		_cloud(k, at, r, r * 1.15, pinks[i], 0.7 * i, 7, variant == 2)
		_cloud(k, at + Vector3(-r * 0.45, r * 0.55, r * 0.35), r * 0.58, r * 0.78, pinks[(i + 2) % 5].lerp(Color.WHITE, 0.2), 1.9 * i, 5, variant == 2)
	k.tone = Color("9cb25a")      # a few first leaves
	for a: Vector3 in [Vector3(-2.3, 3.5, 0.9), Vector3(2.3, 3.7, 0.9), Vector3(0.3, 2.9, 1.9)]:
		Nature.blade(k, a * s, (a + Vector3(0.3, 0.9, 0.2)) * s, 0.3 * s, 0.0)


## Petals, not leaves: the shade under them stays rosy.
static func _cloud(k: MeshKit, at: Vector3, r: float, h: float, tone: Color, salt: float, sides: int, pale := false) -> void:
	var from := k._v.size()
	Nature.puff(k, at, r, h, tone, salt, sides)
	Nature.wash(k, from, at.y, at.y + h * 0.9, Color(1.0, 1.0, 1.16) if pale else Color(1.45, 1.05, 0.98), Color(0.95, 0.96, 1.08))
