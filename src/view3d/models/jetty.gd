extends RefCounted
## 0: a wooden landing stage, deck 1.2 m above the water, its far end towards -Z, its land end at +Z; on posts that go on
## 2.5 m below. 1: the mouth of a creek in a low bank (Rach Gam, ep20): open water 6.8 m wide runs in along +Z between two
## mud banks with reeds; 3.2 m of reeds hide the boats. The river is at -Z. Nothing here has a source but common sense.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Ship := preload("res://src/view3d/ship_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(6.0, 2.6, 11.0)
const SIZES := [Vector3(6.0, 2.6, 11.0), Vector3(14.0, 3.6, 8.0)]
const TRIS := 300
const VARIANTS := 2   # 0 = landing stage, 1 = mouth of a creek
const DECK := 1.2


static func build(k: MeshKit, variant := 0) -> void:
	if variant == 0:
		_stage(k)
	else:
		_creek(k)


static func _stage(k: MeshKit) -> void:
	var s := Ship.new(k, [[-5.5, 3.0, DECK, 3.0, 0.0], [5.5, 3.0, DECK, 3.0, 0.0]], 0.0)
	k.tone = Color("8a5a30")
	k.box(Vector3(5.6, 0.26, 11.0), Vector3(0, DECK - 0.13, 0))
	for i in 9:   # planks, no two alike
		var z := -5.4 + 1.2 * i
		s.patch([Color("b98a52"), Color("a9743a"), Color("c99a5b")][(i * 2) % 3], Vector3(-2.75, DECK, z), Vector3(2.75, DECK, z), Vector3(2.75, DECK, z + 1.05), Vector3(-2.75, DECK, z + 1.05), Vector3.UP, 0.02)
	s.flush()
	for i in 3:
		for d: float in [-1.0, 1.0]:
			k.tone = Color("5e3d17")
			var z := -4.9 + 4.9 * i
			k.cylinder(0.24, 4.6 + (0.5 if i == 0 else 0.0) + 0.2 * d, Vector3(2.75 * d, -2.5, z), 5, 0.2)
	k.tone = Color("7a5230")   # a beam to lie against, and a cord round two posts
	k.beam(Vector3(-2.9, 0.55, -5.55), Vector3(2.9, 0.55, -5.55), 0.3, 0.3)
	k.tone = Color("e6d2a5")
	for d: float in [-1.0, 1.0]:
		k.cylinder(0.32, 0.3, Vector3(2.75 * d, 1.6, -4.9), 5)
	k.tone = Color("c7963f")   # a basket and a jar left there
	k.cylinder(0.36, 0.5, Vector3(-1.9, DECK, 3.4), 6, 0.46)
	k.tone = Color("9a4f2e")
	k.lathe(PackedVector2Array([Vector2(0.24, 0.0), Vector2(0.44, 0.45), Vector2(0.22, 0.9)]), 6, Vector3(-1.0, DECK, 4.1))


static func _creek(k: MeshKit) -> void:
	for d: float in [-1.0, 1.0]:
		k.tone = Color("8a6a43")   # a tongue of mud, steep to the water
		var ribs := []
		for q: Array in [[-3.9, 4.6, 1.2, 0.35], [-2.0, 3.55, 2.9, 0.75], [1.5, 3.4, 3.5, 0.95], [4.0, 3.4, 3.6, 1.0]]:
			var x: float = q[1]
			var w: float = q[2]
			ribs.append(PackedVector3Array([Vector3((x - 0.25) * d, -0.8, q[0]), Vector3((x + w + 0.3) * d, -0.8, q[0]), Vector3((x + w) * d, q[3], q[0]), Vector3((x + 0.45) * d, q[3], q[0])]))
		k.loft(ribs)
		k.tone = Color("7c8244")   # grass on its back
		k.line = 0.0
		k.loft([_sod(4.9 * d, 1.1, -2.0, 0.68), _sod(5.15 * d, 1.45, 1.5, 0.9), _sod(5.2 * d, 1.5, 4.0, 0.95)])
		k.line = 1.0
		k.part(MeshKit.P_SAIL)
		k.line = 0.6
		for i in 17:
			var t := i / 16.0
			var x := (3.75 + 2.6 * fposmod(i * 0.618, 1.0) * (0.5 + 0.5 * t)) * d
			var foot := Vector3(x, 0.3, lerpf(-3.1, 3.7, t))
			var h := 2.5 + 0.5 * sin(i * 1.9)
			var tip := foot + Vector3(-0.35 * d + 0.3 * sin(i * 2.4), h, 0.3 * cos(i * 2.4))
			k.tone = [Color("a39a4a"), Color("7f8a3c"), Color("b8ae5c")][i % 3]
			Nature.blade(k, foot, tip, 0.5, 0.25)
			if i % 6 == 2:
				k.tone = Color("f1e4bc")
				Nature.spindle(k, tip - Vector3(0, 0.5, 0), tip + Vector3(0.1, 0.8, 0), 0.4, 0.25)
		k.line = 1.0
		k.part(MeshKit.P_BODY)


static func _sod(x: float, w: float, z: float, y: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(x - w, y, z), Vector3(x + w, y, z), Vector3(x, y + 0.22, z)])
