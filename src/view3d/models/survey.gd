extends RefCounted
## What the surveyors of 1010 leave on the ground of Dai La (ep14). 0 the post: a banded measuring pole, a cord on two pegs, a
## stack of grey bricks; 1 a peg with its cord wound round it; 2 two chests of books and papers on carrying poles.
## Sure: only that the court moved and that grey brick was the brick of Dai La. Invented: all of this, for the game.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(6.0, 6.2, 4.0)
const SIZES := [Vector3(6, 6.2, 4), Vector3(0.8, 1.5, 0.8), Vector3(3.6, 1.8, 2.4)]
const TRIS := 300
const VARIANTS := 3
const WOOD := Color("7a4a26")
const CORD := Color("e6d2a5")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:
			for i in 6:   # dark and light wood, to read heights from afar; red and white bands are a modern surveyor's
				k.tone = Color("5a3a22") if i % 2 == 0 else Color("efe2c0")
				k.cylinder(0.15, 1.0, Vector3(0, i, 0), 6)
			k.tone = WOOD
			k.beam(Vector3(-0.9, 4.6, 0), Vector3(0.9, 4.6, 0), 0.12, 0.12)
			for s: float in [-1.0, 1.0]:
				k.beam(Vector3(2.7 * s, 0, 1.4), Vector3(2.75 * s, 1.2, 1.4), 0.2, 0.2, Vector3.BACK)
			k.tone = CORD
			k.beam(Vector3(-2.7, 1.0, 1.4), Vector3(2.7, 1.0, 1.4), 0.07, 0.07)
			for i in 9:
				k.tone = Color("8a867c") if i % 2 == 0 else Color("75726a")
				var row := i / 4
				k.box(Vector3(0.78, 0.3, 0.42), Vector3(1.25 + 0.8 * (i % 2) + 0.1 * row, 0.15 + 0.3 * row, -1.2 + 0.46 * ((i / 2) % 2)))
		1:
			k.tone = WOOD
			k.beam(Vector3.ZERO, Vector3(0.05, 1.5, 0), 0.24, 0.24, Vector3.BACK)
			k.tone = CORD
			k.lathe(PackedVector2Array([Vector2(0.2, 0.8), Vector2(0.28, 0.95), Vector2(0.2, 1.1)]), 6)
		_:
			for s: float in [-1.0, 1.0]:
				k.tone = Color("8e2f1c") if s < 0.0 else Color("5e3d17")
				k.box(Vector3(1.4, 0.95, 1.1), Vector3(0.9 * s, 0.55, 0.12 * s), 0.05)
				k.tone = Color("d9a12b")
				k.box(Vector3(0.3, 0.25, 0.06), Vector3(0.9 * s, 0.7, 0.6 + 0.12 * s))
			k.tone = Color("c7a25a")
			k.beam(Vector3(-1.8, 1.25, 0), Vector3(1.8, 1.25, 0), 0.12, 0.12)
