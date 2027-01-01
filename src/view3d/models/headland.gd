extends RefCounted
## Wooded granite mountain that runs into the sea, for the horizon of Da Nang (ep22): Son Tra, called Tien Sa by the fleet of 1858.
## Long round ridges under forest, a skirt of pale rocks and a strip of sand at the foot; unlike the sheer limestone of hill.gd.
## 0 the long ridge with its high shoulder, 1 a low spur; 2 and 3 the same far inland, without rocks and sand: the wooded earth
## hills of Yen The, the rim of the basin of Dien Bien Phu, the Truong Son (limestone towers would be wrong there). Inferred: every outline (no view of 1858 was traced).
## y = 0 is the water, the foot goes on 2 m below. Looks the same from both sides, runs along X. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(96, 21, 26)
const SIZES := [Vector3(96, 21, 26), Vector3(44, 9, 16), Vector3(96, 21, 26), Vector3(44, 9, 16)]
const TRIS := 700
const VARIANTS := 4
const WOOD := [Color("2f5a37"), Color("3c6a3c"), Color("4a7740")]
const ROCK := Color("b9ab8c")
const SAND := Color("ecd59a")


static func build(k: MeshKit, look := 0) -> void:
	var variant := look % 2
	var inland := look >= 2
	var long := 46.0 if variant == 0 else 20.0
	# [x, height, half depth] of the crest from west to east
	var crest := [[-1.0, 0.0, 2.0], [-0.84, 4.0, 6.0], [-0.62, 9.0, 9.0], [-0.42, 13.5, 11.0], [-0.24, 20.0, 12.0], [-0.06, 16.0, 11.5], [0.14, 17.5, 12.0], [0.34, 11.5, 10.0], [0.55, 9.0, 8.5], [0.78, 4.2, 6.0], [1.0, 0.0, 2.0]]
	if variant == 1:
		crest = [[-1.0, 0.0, 1.5], [-0.6, 4.5, 5.0], [-0.15, 8.6, 7.0], [0.3, 5.4, 6.0], [0.65, 3.2, 4.0], [1.0, 0.0, 1.5]]
	var skirt := []
	var body := []
	for q: Array in crest:
		var x: float = q[0] * long
		var d: float = q[2]
		var h: float = q[1]
		var wob := 0.6 * sin(x * 0.7)
		skirt.append(PackedVector3Array([Vector3(x * 1.03, -2.0, d + 1.6), Vector3(x * 1.03, 0.7, d + 1.0 + wob), Vector3(x * 1.03, 0.9, -d - 1.0 + wob), Vector3(x * 1.03, -2.0, -d - 1.6)]))
		body.append(PackedVector3Array([Vector3(x, 0.4, d + wob), Vector3(x + 0.6, 0.4 + h * 0.42, d * 0.78 + wob), Vector3(x - 0.8, 0.4 + h * 0.80, d * 0.42), Vector3(x, 0.45 + h, 0.1),
			Vector3(x + 0.8, 0.4 + h * 0.74, -d * 0.5), Vector3(x, 0.4, -d + wob)]))
	if not inland:
		k.tone = ROCK
		k.loft(skirt)
	k.tone = WOOD[1]
	k.loft(body)
	# spurs that come down towards the water, in two greens: the folds of the mountain
	for i in crest.size() - 2:
		var a: Array = crest[i + 1]
		var x: float = a[0] * long
		for s: float in [1.0, -1.0]:
			k.tone = WOOD[(i + (1 if s > 0.0 else 0)) % 3]
			var h: float = a[1]
			var w := 2.6 + h * 0.16
			k.loft([PackedVector3Array([Vector3(x - w * 0.25, h * 0.9, 0.5 * s), Vector3(x + w * 0.25, h * 0.9, 0.5 * s), Vector3(x, h * 0.95, 1.1 * s)]),
				PackedVector3Array([Vector3(x - w * 0.9, h * 0.35, a[2] * 0.55 * s), Vector3(x + w * 0.9, h * 0.35, a[2] * 0.55 * s), Vector3(x + 1.2, h * 0.55, a[2] * 0.72 * s)]),
				PackedVector3Array([Vector3(x - w, 0.3, a[2] * 0.9 * s), Vector3(x + w, 0.3, a[2] * 0.9 * s), Vector3(x + 1.6, 0.6, (a[2] + 0.9) * s)])])
	if inland:
		return
	k.tone = SAND        # a cove
	k.line = 0.4
	k.loft([PackedVector3Array([Vector3(long * 0.42, 0.9, 8.4), Vector3(long * 0.42, 0.9, 10.5), Vector3(long * 0.42, -0.5, 11.5), Vector3(long * 0.42, -0.5, 8.0)]),
		PackedVector3Array([Vector3(long * 0.62, 0.8, 6.9), Vector3(long * 0.62, 0.8, 10.0), Vector3(long * 0.62, -0.5, 11.0), Vector3(long * 0.62, -0.5, 6.8)])])
	k.line = 1.0
