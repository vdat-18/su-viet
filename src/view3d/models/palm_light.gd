extends RefCounted
## Palms for a whole grove on a coast or in a delta (ep04b, ep04c): no ink line, like tree_light.gd, so each is drawn once.
## 0 coconut: a leaning trunk thick at its foot, long feathers that hang; 1 sugar palm: a straight thick trunk, a round head of fans.
## Plain observation of today's plants; that they stood there then is inferred (sugar palms round Oc Eo: research sheet).
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(5.0, 7.4, 5.0)
const TRIS := 280
const VARIANTS := 2


static func build(k: MeshKit, variant := 0) -> void:
	k.line = 0.0
	k.tone = Color("a3825a") if variant == 0 else Color("85705a")
	var top := Vector3(0.55, 5.9, 0.1) if variant == 0 else Vector3(0, 5.4, 0)
	var from := k._v.size()
	k.tube(PackedVector3Array([Vector3(-0.75, -0.3, 0), Vector3(-0.35, 1.9, 0), Vector3(0.2, 4.3, 0.05), top] if variant == 0 else [Vector3(0, -0.3, 0), Vector3(0, 2.6, 0), top]), 0.36 if variant == 0 else 0.44, 0.17 if variant == 0 else 0.3, 4)
	Nature.wash(k, from, 0.0, 5.4, Color(1.05, 1.0, 0.95), Color(0.66, 0.66, 0.74))
	if variant == 0:
		for i in 3:
			var a := i * TAU / 3.0 + 0.9
			k.tone = [Color("b98a3a"), Color("8fa043"), Color("c99a44")][i]
			k.ball(0.33, top + Vector3(cos(a) * 0.36, -0.42, sin(a) * 0.36), 4, 2)
	else:
		k.tone = Color("3a2c22")
		k.ball(0.34, top + Vector3(0.25, -0.4, 0.3), 4, 2)
		Nature.puff(k, top - Vector3(0, 0.15, 0), 0.75, 0.75, Color("6a9a44"), 0.0, 6)   # where the stalks meet
	k.part(MeshKit.P_SAIL)
	var n := 10 if variant == 0 else 9
	for i in n:
		var a := i * 2.4 + 0.2
		var out := Vector3(cos(a), 0, sin(a))
		var tone: Color = [Color("7fab46"), Color("4f8340"), Color("98b850")][i % 3]
		if variant == 0:
			var young := i < 3
			Nature.feather(k, top, out, 2.3 if young else 2.75, 1.7 if young else 0.85, 0.5 if young else 2.0, 0.72, tone, 5, 0.12)
		else:
			Nature.fan(k, top, (out + Vector3(0, [1.7, 0.75, 0.1, -0.35][mini(i / 2, 3)], 0)).normalized(), 2.0, tone, 5)
	k.part(MeshKit.P_BODY)
	k.line = 1.0
