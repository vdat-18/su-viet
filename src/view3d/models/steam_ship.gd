extends RefCounted
## Ships of the French and Spanish fleet off Da Nang, September 1858, at anchor with furled sails (ep22 in
## docs/research/3d-can-hien-dai.md). Sure: wooden screw steamers under sail, the frigate Nemesis with three masts and 50
## guns. Inferred: the white band and the thin funnel. Shortened on purpose (a third of the real length).
## Not here: flags, armour, turrets, paddle wheels.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Ship := preload("res://src/view3d/ship_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(4.6, 12.5, 18.6)
const SIZES := [Vector3(4.6, 12.5, 18.6), Vector3(6.2, 16.5, 25.0)]
const TRIS := 2400
const VARIANTS := 2   # 0 = gunboat, two masts, 1 = flagship, three masts
const ST := [[-7.6, 0.14, 3.5, 0.05, 1.3], [-6.2, 1.2, 3.0, 0.3, -0.5], [-3.6, 2.05, 2.65, 0.95, -1.0], [0.0, 2.3, 2.45, 1.25, -1.1],
	[3.8, 2.15, 2.6, 1.0, -1.0], [6.6, 1.75, 3.0, 0.5, -0.1], [7.9, 1.4, 3.35, 0.7, 1.5]]
const BLACK := Color("2b2b30")
const BAND := Color("efe7d2")
const WOOD := Color("a9743a")
const SPAR := Color("c08a4a")
const CANVAS := Color("f0e6cc")
const SAILOR := {"skin": Color("dcae80"), "coat": Color("2a3350"), "legs": Color("e8e0cc"), "hat": "boater", "hat_tone": Color("d9b15a")}


static func build(k: MeshKit, variant := 0) -> void:
	var f := variant == 1
	var was := k.xf
	if f:
		k.xf = was * Transform3D(Basis.from_scale(Vector3(1.34, 1.2, 1.36)), Vector3.ZERO)
	var s := Ship.new(k, ST, 0.45)
	_hull(k, s, f)
	_deck(k, s, f)
	if f:
		_mast(k, Vector3(0, 2.0, -4.5), 12.2, 2.5, 3)
		_mast(k, Vector3(0, 2.0, 0.0), 13.2, 2.75, 3)
		_mast(k, Vector3(0, 2.3, 5.0), 11.0, 2.0, 2)
	else:
		_mast(k, Vector3(0, 2.0, -3.9), 11.2, 2.4, 2)
		_mast(k, Vector3(0, 2.0, 3.9), 11.8, 2.5, 2)
	k.xf = was
	var q := Vector3(1.34, 1.2, 1.36) if f else Vector3.ONE
	var men := [[-1.0, 2.25, -5.0, 1, SAILOR], [1.2, 2.1, -2.2, 6, SAILOR], [-1.3, 2.1, 2.6, 2, SAILOR], [0.0, 2.6, 6.6, 4, SAILOR]]
	for m: Array in men:
		m[0] *= q.x
		m[1] *= q.y
		m[2] *= q.z
	k.soft = 0.8
	Nature.crew(k, men, 1.25)
	k.soft = 0.0


static func _hull(k: MeshKit, s: Ship, f: bool) -> void:
	s.hull(BLACK)
	s.strake(Color("7a3f2c"), 0.0, 0.34, -7.2, 7.7)   # copper under the water line
	s.strake(BAND, 0.66, 0.84, -7.4, 7.8)
	s.strake(Color("c8922a"), 0.95, 1.0, -7.4, 7.8)
	var ports := [-5.4, -4.2, -3.0, -1.8, -0.6, 0.6, 1.8, 3.0, 4.2, 5.4, 6.5] if f else [-4.6, -2.9, -1.2, 1.2, 2.9, 4.6]
	for z: float in ports:
		for d: float in [-1.0, 1.0]:
			s.patch(Color("17161a"), s.side(z - 0.27, 0.665, d), s.side(z + 0.27, 0.665, d), s.side(z + 0.27, 0.835, d), s.side(z - 0.27, 0.835, d), Vector3(d, 0, 0), 0.07)
	Nature.floor_(s, -6.9, 7.7, Color("bd9056"))
	s.planks(-6.6, -0.05, 0.5, Color("cfa468"), Color("dcb478"))
	s.planks(0.05, 7.6, 0.5, Color("cfa468"), Color("dcb478"))
	for x: float in [-0.95, -0.25, 0.45]:   # windows of the captain's cabin, a gilded beam under them
		s.patch(Color("e8c46a"), Vector3(x, 2.45, 7.9), Vector3(x + 0.5, 2.45, 7.9), Vector3(x + 0.5, 2.95, 7.9), Vector3(x, 2.95, 7.9), Vector3.BACK, 0.05)
	s.patch(Color("c8922a"), Vector3(-1.2, 2.15, 7.9), Vector3(1.2, 2.15, 7.9), Vector3(1.2, 2.3, 7.9), Vector3(-1.2, 2.3, 7.9), Vector3.BACK, 0.05)
	s.flush()
	k.tone = BLACK
	s.rail(-7.3, 7.8, 0.18, 0.34, 0.14)
	k.tone = SPAR   # bowsprit
	k.beam(Vector3(0, 3.35, -6.6), Vector3(0, 4.7, -10.6), 0.24, 0.24)
	k.tone = Color("c8922a")
	k.beam(Vector3(0, 2.9, -7.6), Vector3(0, 3.45, -8.3), 0.16, 0.34)


static func _deck(k: MeshKit, s: Ship, f: bool) -> void:
	var z := 2.1 if f else 0.95
	k.tone = Color("3a3a40")   # the funnel, thin and straight
	k.cylinder(0.46 if not f else 0.42, 4.4, Vector3(0, 2.0, z), 8)
	k.tone = Color("6a6763")
	k.cylinder(0.56, 0.28, Vector3(0, 5.5, z), 8)
	k.tone = Color("17161a")
	k.line = 0.0
	k.cylinder(0.36, 0.06, Vector3(0, 6.38, z), 8)
	k.line = 1.0
	k.tone = WOOD   # engine house, hatch
	k.box(Vector3(1.6, 0.7, 1.5), Vector3(0, 2.3, z))
	k.box(Vector3(1.4, 0.35, 1.1), Vector3(0, 2.2, -2.3))
	s.patch(Color("5e3d17"), Vector3(-0.55, 2.38, -2.7), Vector3(0.55, 2.38, -2.7), Vector3(0.55, 2.38, -1.9), Vector3(-0.55, 2.38, -1.9), Vector3.UP, 0.02)
	s.flush()
	for d: float in [-1.0, 1.0]:   # boats hung out on the quarters
		k.tone = BAND
		var b: Vector3 = s.gun(5.6, d, 0.85, -0.35)
		k.loft([_boat(b, -1.25, 0.1), _boat(b, -0.5, 0.42), _boat(b, 0.5, 0.42), _boat(b, 1.15, 0.15)])
		k.tone = SPAR
		for e: float in [-0.7, 0.7]:
			k.beam(s.gun(5.6 + e, d, 0.1), s.gun(5.6 + e, d, 1.6, -0.35), 0.1, 0.1)


static func _boat(c: Vector3, z: float, w: float) -> PackedVector3Array:
	return PackedVector3Array([c + Vector3(-w * 0.4, -0.3, z), c + Vector3(w * 0.4, -0.3, z), c + Vector3(w, 0.22, z), c + Vector3(-w, 0.22, z)])


## A mast with its yards, the sails rolled up on them, and the shrouds as two dark nets.
static func _mast(k: MeshKit, foot: Vector3, top: float, half: float, yards: int) -> void:
	var head := Vector3(foot.x, top, foot.z)
	k.part(MeshKit.P_FLAG, head)
	k.tone = SPAR
	k.cylinder(0.24, (top - foot.y) * 0.62, foot, 6, 0.19)
	k.cylinder(0.13, (top - foot.y) * 0.40, Vector3(foot.x, lerpf(foot.y, top, 0.6), foot.z), 5, 0.06)
	k.tone = BLACK   # the fighting top
	k.box(Vector3(1.1, 0.16, 0.8), Vector3(foot.x, lerpf(foot.y, top, 0.6), foot.z))
	k.line = 0.35
	k.tone = Color("4a4038")
	for d: float in [-1.0, 1.0]:
		for e: float in [0.5, 1.2]:
			k.beam(Vector3(2.2 * d, 2.7, foot.z + e), Vector3(0.3 * d, lerpf(foot.y, top, 0.6), foot.z + 0.1), 0.05, 0.05)
		for v: float in [0.3, 0.6]:
			var up := lerpf(2.7, lerpf(foot.y, top, 0.6), v)
			var x := lerpf(2.2, 0.3, v) * d
			k.beam(Vector3(x, up, foot.z + lerpf(0.4, 0.1, v)), Vector3(x, up, foot.z + lerpf(1.3, 0.1, v)), 0.05, 0.05)
	k.beam(head, Vector3(0, 3.5, maxf(foot.z - 5.0, -7.6)), 0.05, 0.05)
	k.line = 1.0
	k.part(MeshKit.P_SAIL, head)
	for i in yards:
		var y := lerpf(foot.y, top, 0.5 + 0.38 * i / maxf(yards - 1, 1))
		var w := half * (1.0 - 0.24 * i)
		k.tone = SPAR
		k.beam(Vector3(-w, y, foot.z - 0.3), Vector3(w, y, foot.z - 0.3), 0.15, 0.15)
		k.tone = CANVAS
		k.loft([_roll(-w * 0.9, y, foot.z, 0.12), _roll(-w * 0.45, y, foot.z, 0.3), _roll(w * 0.45, y, foot.z, 0.3), _roll(w * 0.9, y, foot.z, 0.12)])
	k.part(MeshKit.P_BODY)


static func _roll(x: float, y: float, z: float, r: float) -> PackedVector3Array:
	var c := Vector3(x, y + 0.1 + r * 0.5, z - 0.34)
	return PackedVector3Array([c + Vector3(0, -r, 0), c + Vector3(0, 0, r), c + Vector3(0, r * 0.8, 0), c + Vector3(0, 0, -r)])
