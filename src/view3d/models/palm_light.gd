extends RefCounted
## Palms for a whole grove on a coast or in a delta (ep04b, ep04c): no ink line, like tree_light.gd, so each is drawn once.
## 0 areca and coconut kind: a leaning trunk, long leaves that hang; 1 sugar palm: a straight thick trunk, a round head of fans.
## Plain observation of today's plants; that they stood there then is inferred (sugar palms round Oc Eo: research sheet).
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(5.0, 7.4, 5.0)
const TRIS := 120
const VARIANTS := 2
const SHADE := Color("2c3a20")


static func build(k: MeshKit, variant := 0) -> void:
	k.line = 0.0
	k.tone = Color("8a6a45")
	var top := Vector3(0.55, 5.9, 0.1) if variant == 0 else Vector3(0, 5.4, 0)
	k.tube(PackedVector3Array([Vector3(-0.35, -0.3, 0), Vector3(-0.2, 3.0, 0), top] if variant == 0 else [Vector3(0, -0.3, 0), top]), 0.3 if variant == 0 else 0.42, 0.2 if variant == 0 else 0.3, 4)
	k.tone = SHADE
	Nature.boulder(k, top - Vector3(0, 0.55, 0), PackedVector2Array([Vector2(1.5, 0.0), Vector2(1.2, 0.15)]), 6, 0.4)
	var n := 9 if variant == 0 else 11
	for i in n:
		var a := TAU * i / n + 0.2
		var out := Vector3(cos(a), 0, sin(a))
		k.tone = [Color("7fa04a"), Color("587f3c"), Color("93b058")][i % 3]
		if variant == 0:
			var mid := top + out * 1.35 + Vector3(0, 0.45 if i % 2 == 0 else 0.1, 0)
			Nature.spindle(k, top, mid + out * 1.15 - Vector3(0, 1.0 + 0.3 * (i % 2), 0), 0.95, 0.0, 0.5)
		else:
			var up := 0.9 if i % 2 == 0 else -0.15
			Nature.spindle(k, top, top + out * 1.9 + Vector3(0, up, 0), 1.25, 0.0, 0.75)
	k.tone = Color("c98a3c") if variant == 0 else Color("3a2c22")
	k.ball(0.34, top + Vector3(0.2, -0.45, 0.25), 4, 2)
