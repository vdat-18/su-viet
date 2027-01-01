extends RefCounted
## The animals of the fields: 0 wild boar and 1 gaur break into the rice (00), 2 water buffalo is at home there (26b).
## Sure: a boar's bristles, short tusks and wedge of a head; the gaur's ridge over the shoulders, pale brow, pale crescent
## horns and four white stockings; the buffalo's wide swept-back horns. Invented: that they attack in a herd.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Beast := preload("res://src/view3d/beast_kit.gd")
const Modern := preload("res://src/view3d/modern_kit.gd")
const SIZE := Vector3(1.3, 2.1, 3.1)
const SIZES: Array[Vector3] = [Vector3(0.7, 1.15, 1.8), Vector3(1.2, 2.1, 3.1), Vector3(1.3, 1.7, 2.8)]   # life size
const TRIS := 500
const VARIANTS := 3   # 0 wild boar, 1 gaur, 2 water buffalo

const IVORY := Color("f3e7c4")


static func build(k: MeshKit, variant := 0) -> void:
	[_boar, _gaur, _buffalo][variant].call(k)
	k.part(MeshKit.P_BODY)


static func _boar(k: MeshKit) -> void:
	var fur := Color("5e4632")
	Beast.start(k, 0.52)
	Beast.legs(k, [Vector3(0.17, 0.52, -0.38), Vector3(0.16, 0.52, 0.42)], [0.13, 0.075, 0.055, 0.07], fur, fur.darkened(0.3), Beast.INK, 0.05)
	Beast.body(k, 0.52)
	k.tone = fur
	Beast.trunk(k, [[-0.66, 0.68, 0.2, 0.24], [-0.36, 0.68, 0.29, 0.36], [0.1, 0.63, 0.27, 0.31], [0.5, 0.6, 0.22, 0.26], [0.66, 0.62, 0.1, 0.13]])
	k.tone = Color("2a1a12")   # bristles on end along the spine
	var comb := PackedVector3Array([Vector3(0, 0.9, -0.62), Vector3(0, 1.14, -0.56), Vector3(0, 1.0, -0.42), Vector3(0, 1.2, -0.3), Vector3(0, 1.0, -0.16), Vector3(0, 1.1, 0.0), Vector3(0, 0.92, 0.14), Vector3(0, 0.95, 0.3), Vector3(0, 0.8, 0.42)])
	_fin(k, comb, 0.06)
	Beast.head(k, Vector3(0, 0.68, -0.62))
	k.tone = fur.lightened(0.08)
	Beast.trunk(k, [[-1.14, 0.42, 0.09, 0.08], [-0.98, 0.48, 0.12, 0.13], [-0.72, 0.64, 0.22, 0.25], [-0.54, 0.7, 0.2, 0.22]], 7)
	k.tone = Color("d08a72")
	k.lathe(PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.095, 0.06)]), 7, Vector3(0, 0.42, -1.13), Basis(Vector3.RIGHT, -PI * 0.5))
	for s: float in [-1.0, 1.0]:
		k.tone = IVORY
		Beast.horn(k, PackedVector3Array([Vector3(0.09 * s, 0.4, -1.0), Vector3(0.18 * s, 0.44, -1.06), Vector3(0.2 * s, 0.6, -1.04)]), 0.04, null, 4)
		k.tone = fur.darkened(0.35)
		Modern.leaf(k, Vector3(0.14 * s, 0.84, -0.64), Vector3(0.3 * s, 1.1, -0.58), 0.2, Vector3(0, 0.2, 1))
		Beast.eye(k, Vector3(0.155 * s, 0.68, -0.84), 0.045, Vector3(s, 0.3, -0.6).normalized(), IVORY)
	Beast.loose(k, Vector3(0, 0.68, 0.64))
	k.tone = fur.darkened(0.3)
	k.tube(PackedVector3Array([Vector3(0, 0.68, 0.62), Vector3(0.03, 0.6, 0.78), Vector3(0.06, 0.46, 0.8)]), 0.035, 0.05, 4)


## A thin ridge standing on the spine; `edge` goes from front to back, every other point a tip.
static func _fin(k: MeshKit, edge: PackedVector3Array, thick: float) -> void:
	var pts := PackedVector3Array()
	var t := PackedInt32Array()
	for i in range(1, edge.size() - 1, 2):   # one tetrahedron and its mirror for each tuft
		pts = PackedVector3Array([edge[i - 1] + Vector3(0, -0.08, 0), edge[i], edge[i + 1] + Vector3(0, -0.08, 0), edge[i - 1].lerp(edge[i + 1], 0.5) + Vector3(thick, -0.08, 0), edge[i - 1].lerp(edge[i + 1], 0.5) + Vector3(-thick, -0.08, 0)])
		t = PackedInt32Array([0, 1, 3, 3, 1, 2, 2, 1, 4, 4, 1, 0, 0, 3, 2, 0, 2, 4])
		MeshKit._outward(pts, t)
		k.solid(pts, t)


static func _gaur(k: MeshKit) -> void:
	var fur := Color("4f3122")
	Beast.start(k, 1.0)
	Beast.legs(k, [Vector3(0.28, 1.0, -0.72), Vector3(0.27, 1.0, 0.82)], [0.25, 0.14, 0.1, 0.13], fur, Color("f0e3c0"), Beast.INK, 0.08)
	Beast.body(k, 1.0)
	k.tone = fur
	Beast.trunk(k, [[-1.15, 1.35, 0.26, 0.38, 0.2], [-0.72, 1.35, 0.46, 0.64, 0.3], [-0.2, 1.33, 0.5, 0.66, 0.2], [0.4, 1.2, 0.46, 0.48, 0.1], [0.92, 1.2, 0.38, 0.42, 0.1], [1.15, 1.22, 0.18, 0.24]])
	k.tone = Color("6e4a30")   # light along the back
	k.line = 0.0
	Modern.mark(k, Vector3(0, 1.97, -0.68), Vector3(0, 1.68, 0.5), 0.22, Vector3.UP, 0.05)
	k.line = 1.0
	Beast.head(k, Vector3(0, 1.4, -1.05))
	k.tone = fur.darkened(0.12)
	Beast.trunk(k, [[-1.72, 1.02, 0.15, 0.13], [-1.55, 1.12, 0.17, 0.18], [-1.28, 1.34, 0.26, 0.28], [-1.02, 1.42, 0.24, 0.26]], 7)
	k.tone = Color("d9c9a0")   # ash-pale brow
	k.ball(0.17, Vector3(0, 1.58, -1.24), 6, 3, 0.7)
	k.tone = Color("c9a88a")   # muzzle
	k.ball(0.15, Vector3(0, 0.99, -1.72), 6, 3, 0.75)
	for s: float in [-1.0, 1.0]:
		k.tone = IVORY
		Beast.horn(k, PackedVector3Array([Vector3(0.16 * s, 1.6, -1.18), Vector3(0.46 * s, 1.68, -1.2), Vector3(0.62 * s, 1.95, -1.26), Vector3(0.5 * s, 2.2, -1.34)]), 0.1, Color("3b2416"))
		k.tone = fur.darkened(0.25)
		Modern.leaf(k, Vector3(0.2 * s, 1.5, -1.1), Vector3(0.54 * s, 1.4, -1.0), 0.2)
		Beast.eye(k, Vector3(0.21 * s, 1.36, -1.42), 0.055, Vector3(s, 0.2, -0.7).normalized(), IVORY)
	_tail(k, Vector3(0, 1.36, 1.1), fur)


static func _buffalo(k: MeshKit) -> void:
	var hide := Color("6b666c")
	Beast.start(k, 0.85)
	Beast.legs(k, [Vector3(0.26, 0.85, -0.62), Vector3(0.26, 0.85, 0.72)], [0.22, 0.14, 0.11, 0.15], hide, hide.lightened(0.16), Beast.INK, 0.07)
	Beast.body(k, 0.85)
	k.tone = hide
	Beast.trunk(k, [[-1.05, 1.14, 0.24, 0.27], [-0.65, 1.1, 0.42, 0.4], [0.0, 1.04, 0.5, 0.44], [0.6, 1.07, 0.44, 0.41], [0.92, 1.1, 0.24, 0.3]])
	k.tone = Color("d8cdb8")   # the pale chevron under the neck
	Modern.mark(k, Vector3(-0.22, 1.05, -1.0), Vector3(0.22, 1.05, -1.0), 0.12, Vector3(0, -0.3, -1).normalized(), 0.1)
	Beast.head(k, Vector3(0, 1.2, -1.0))
	k.tone = hide.darkened(0.08)
	Beast.trunk(k, [[-1.62, 0.96, 0.15, 0.12], [-1.45, 1.04, 0.17, 0.16], [-1.18, 1.2, 0.23, 0.22], [-0.95, 1.24, 0.2, 0.2]], 7)
	k.tone = Color("3a3438")
	k.ball(0.14, Vector3(0, 0.95, -1.62), 6, 3, 0.75)
	for s: float in [-1.0, 1.0]:
		k.tone = Color("3f3a3c")   # wide, flat and swept back, tips turned in
		Beast.horn(k, PackedVector3Array([Vector3(0.14 * s, 1.36, -1.12), Vector3(0.52 * s, 1.4, -0.98), Vector3(0.74 * s, 1.52, -0.7), Vector3(0.62 * s, 1.66, -0.4)]), 0.1, Color("d8cdb8"))
		k.tone = hide.darkened(0.2)
		Modern.leaf(k, Vector3(0.18 * s, 1.22, -1.05), Vector3(0.5 * s, 1.12, -0.96), 0.2)
		Beast.eye(k, Vector3(0.19 * s, 1.2, -1.3), 0.05, Vector3(s, 0.2, -0.7).normalized(), IVORY)
	_tail(k, Vector3(0, 1.24, 0.88), hide)


static func _tail(k: MeshKit, at: Vector3, tone: Color) -> void:
	Beast.loose(k, at)
	k.tone = tone
	k.tube(PackedVector3Array([at, at + Vector3(0.02, -0.25, 0.16), at + Vector3(0.05, -0.68, 0.2)]), 0.05, 0.035, 4)
	k.tone = Beast.INK
	k.ball(0.085, at + Vector3(0.05, -0.78, 0.2), 5, 3, 1.6)
