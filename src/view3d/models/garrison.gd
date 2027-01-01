extends RefCounted
## The garrison of a strong point as ONE figure: when the rules let "the strongpoint" walk out to fight, a hill cannot walk,
## its men can. They come close together behind their machine gun. 0 Dong Khe 1950, 1 hill A1 1954. The fort itself stands
## still (models/fort.gd, put there by src/view3d/rules/duong_so_4.gd and vay_lan.gd). Nobody has a name, flag, badge or rank.
## Clothes and guns: models/soldier_west.gd. Invented: the number of men. Metres of the scene; they look along -Z.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const West := preload("res://src/view3d/models/soldier_west.gd")
const SIZE := Vector3(11.0, 7.0, 9.0)
const TRIS := 2900
const VARIANTS := 2
# who (0 submachine gun, 1 rifle, 2 machine gun of that year), where his feet are, how large
const MEN := [[2, Vector3(0.0, 0, -2.6), 3.3], [0, Vector3(-3.3, 0, -1.1), 2.7], [0, Vector3(3.4, 0, -0.9), 2.7], [1, Vector3(-1.7, 0, 1.5), 2.6],
	[1, Vector3(1.9, 0, 1.7), 2.6]]


static func build(k: MeshKit, variant := 0) -> void:
	var first := 6 if variant == 0 else 9
	for i in MEN.size():
		var m: Array = MEN[i]
		k.place(West.build.bind(first + int(m[0])), m[1], m[2], 0, fposmod(i * 0.37, 1.0))
	k.part(MeshKit.P_BODY)
