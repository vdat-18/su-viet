extends RefCounted
## What the people of 1858-2007 wear and carry (models/soldier_west.gd, soldier_vm.gd, people_new.gd): hats, belts, packs,
## firearms and tools. Limbs, chest and head come from troop_kit.gd, so toon.gdshader moves everybody alike.
## A firearm stands straight up from the right hand (+Y = muzzle, +Z = its upper side, like the crossbow of troop_kit):
## stance "crossbow" fires it, stance "spear" charges with the bayonet.

const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const STEEL := Color("4a4c52")
const BRIGHT := Color("dcdacb")
const WOOD := Color("8a5228")
const INK := Color("241512")
const GRIP := Vector3(-0.05, 0.0, 0.04)   # where a stock lies in the right hand


# ---------------------------------------------------------------- small marks

## A long thin lozenge laid on a surface: a seam, a stripe, a patch. `out` points away from the surface. 4 triangles.
static func mark(k: MeshKit, a: Vector3, b: Vector3, w: float, out: Vector3, lift := 0.02) -> void:
	var was := k.line
	k.line = 0.0
	var side := (b - a).cross(out).normalized() * w * 0.5
	var mid := (a + b) * 0.5 + out * lift
	_four(k, a, b, mid + side, mid - side)
	k.line = was


## A leaf from `base` to `tip`, its two edges raised. 4 triangles, with its ink line.
static func leaf(k: MeshKit, base: Vector3, tip: Vector3, w: float, up := Vector3.UP) -> void:
	var side := (tip - base).cross(up).normalized() * w * 0.5
	var mid := base.lerp(tip, 0.45) + up * w * 0.22
	_four(k, base, tip, mid + side, mid - side)


static func _four(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var p := PackedVector3Array([a, b, c, d])
	var t := PackedInt32Array([0, 1, 2, 0, 3, 1, 1, 3, 2, 2, 3, 0])
	MeshKit._outward(p, t)
	k.solid(p, t)


## On the chest: `turn` radians from straight ahead (left is positive), `y` high, for a body of radius `r` there.
static func on_chest(y: float, turn: float, r: float) -> Vector3:
	return Vector3(-sin(turn) * r * Figure.WIDE.x, y, -cos(turn) * r * Figure.WIDE.z)


# ---------------------------------------------------------------- hats (the head part must be in hand: after Troop.head)

## Rings of a hat from the brim up: [radius, height, how much higher at the sides, how much lower in front and behind].
static func hat(k: MeshKit, rings: Array, sides := 10, deep := 1.0) -> void:
	var out := []
	for r: Array in rings:
		var ring := PackedVector3Array()
		for i in sides:
			var a := TAU * (i + 0.5) / sides
			var lift: float = (r[2] if r.size() > 2 else 0.0) * absf(cos(a)) - (r[3] if r.size() > 3 else 0.0) * absf(sin(a))
			ring.append(Vector3(cos(a) * r[0], r[1] + lift, sin(a) * r[0] * deep))
		out.append(ring)
	k.loft(out)


## The palm-leaf cone of the countryside, wide and low enough to leave the face free.
static func cone_hat(k: MeshKit, tone := Color("ecd9a0"), r := 0.6) -> void:
	k.tone = tone
	k.lathe(PackedVector2Array([Vector2(r, 1.79), Vector2(r * 0.5, 2.03), Vector2(0.02, 2.26)]), 10)
	k.tone = tone.darkened(0.28)
	var was := k.line
	k.line = 0.0
	k.lathe(PackedVector2Array([Vector2(r * 0.66, 1.972), Vector2(r * 0.6, 2.005)]), 10)
	k.line = was


## Campaign cap of 1858: round, with a peak, under a white cover that falls on the neck.
static func covered_cap(k: MeshKit, cover: Color, peak: Color) -> void:
	k.tone = cover
	hat(k, [[0.335, 1.8], [0.325, 1.94], [0.27, 2.1]], 8)
	k.loft([_bar(0.27, 1.9, 0.26, 0.07), _bar(0.33, 1.46, 0.36, 0.05)])
	k.tone = peak
	k.loft([_bar(0.24, 1.86, -0.3, 0.05), _bar(0.2, 1.79, -0.5, 0.04)])


static func _bar(half: float, y: float, z: float, t: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-half, y, z - t), Vector3(half, y, z - t), Vector3(half, y, z + t), Vector3(-half, y, z + t)])


## A sailor's straw hat: flat crown, flat brim, black ribbon with its two ends behind.
static func straw_hat(k: MeshKit) -> void:
	k.tone = Color("ecd48c")
	hat(k, [[0.54, 1.84], [0.53, 1.9], [0.31, 1.91], [0.29, 2.09]], 10)
	k.tone = INK
	k.lathe(PackedVector2Array([Vector2(0.325, 1.9), Vector2(0.318, 1.99)]), 10)
	k.box(Vector3(0.16, 0.34, 0.04), Vector3(0.05, 1.72, 0.44))


## Headcloth wound over the knot of hair, and on it the small flat lacquered hat of the native riflemen, 1884-1912.
static func flat_hat(k: MeshKit) -> void:
	k.tone = INK
	k.lathe(PackedVector2Array([Vector2(0.325, 1.77), Vector2(0.34, 1.86), Vector2(0.26, 1.95)]), 8)
	k.ball(0.13, Vector3(0, 1.72, 0.34), 5, 3)
	k.tone = Color("dda23c")
	k.lathe(PackedVector2Array([Vector2(0.43, 1.94), Vector2(0.43, 1.99), Vector2(0.1, 2.08)]), 10)
	k.tone = Color("f2d37a")
	k.cone(0.07, 0.12, Vector3(0, 2.06, 0), 4)
	k.tone = Color("c8351f")   # its ribbons, tied behind
	k.box(Vector3(0.2, 0.3, 0.05), Vector3(0, 1.6, 0.4))


## Sun helmet of cork and cloth: high crown, a brim that slopes, longest behind.
static func sun_helmet(k: MeshKit, tone: Color, band: Color) -> void:
	var was := k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(0, -0.02, 0.03))
	k.tone = tone
	hat(k, [[0.49, 1.76, 0.0, 0.05], [0.36, 1.88], [0.325, 2.04], [0.2, 2.18]], 10, 1.16)
	k.cone(0.06, 0.1, Vector3(0, 2.17, 0), 5)
	k.tone = band
	var ink := k.line
	k.line = 0.0
	hat(k, [[0.385, 1.865], [0.36, 1.95]], 10, 1.16)
	k.line = ink
	k.xf = was


## Cotton bush hat of 1949: wide soft brim, turned up at the sides, creased crown.
static func bush_hat(k: MeshKit, tone: Color, up := 0.14) -> void:
	k.tone = tone
	hat(k, [[0.56, 1.8, up, 0.03], [0.33, 1.88], [0.3, 2.07], [0.19, 2.1]], 10)
	k.tone = tone.darkened(0.35)
	var was := k.line
	k.line = 0.0
	hat(k, [[0.345, 1.89], [0.33, 1.95]], 10)
	k.line = was


## The small soft hat with a floppy brim of the southern roads and the youth volunteers.
static func floppy_hat(k: MeshKit, tone: Color) -> void:
	k.tone = tone
	hat(k, [[0.49, 1.74, -0.02, 0.0], [0.34, 1.89], [0.3, 2.04], [0.17, 2.1]], 9)


## American M1 steel helmet: deep round shell with a short lip, chin strap hanging.
static func steel_helmet(k: MeshKit, tone: Color) -> void:
	k.tone = tone
	hat(k, [[0.4, 1.72, -0.02, -0.03], [0.375, 1.86], [0.29, 2.07], [0.1, 2.18]], 9, 1.12)
	k.tone = tone.lightened(0.22)
	var was := k.line
	k.line = 0.0
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(0.3 * s, 1.74, -0.1), Vector3(0.2 * s, 1.5, -0.2), 0.05, 0.04, Vector3.FORWARD)
	k.line = was


## The woven bamboo helmet of the Viet Minh under cloth and net, twigs stuck into it, small round red badge.
static func woven_helmet(k: MeshKit, tone: Color, leaves: int, green := Color("5f8a3a")) -> void:
	k.tone = tone
	hat(k, [[0.45, 1.77], [0.355, 1.86], [0.31, 2.02], [0.13, 2.13]], 9, 1.06)
	for i in 6:   # the net: threads from the crown to the brim
		var a := TAU * (i + 0.25) / 6.0
		var d := Vector3(cos(a), 0, sin(a))
		k.tone = Color("e6d2a5")
		mark(k, d * 0.14 + Vector3(0, 2.135, 0), d * 0.35 + Vector3(0, 1.9, 0), 0.045, (d + Vector3.UP).normalized(), 0.07)
	k.tone = Color("c8281e")
	Troop.chip(k, Vector3(0, 1.94, -0.36), 0.13, 0.14)
	for i in leaves:
		var a := 0.5 + TAU * i / leaves
		var d := Vector3(cos(a), 0, sin(a))
		k.tone = green if i % 2 == 0 else green.darkened(0.22)
		leaf(k, d * 0.2 + Vector3(0, 1.98, 0), d * (0.6 + 0.08 * (i % 3)) + Vector3(0, 2.16 + 0.1 * (i % 2), 0), 0.24)


# ---------------------------------------------------------------- on the body

## Belt with pouches in front, and braces over the shoulders if `braces`.
static func webbing(k: MeshKit, tone: Color, braces := true, pouches := 2) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = tone
	k.lathe(PackedVector2Array([Vector2(0.325, 0.85), Vector2(0.325, 0.95)]), 6, Vector3.ZERO, Basis.from_scale(Figure.WIDE))
	for i in pouches:
		var s := -1.0 if i % 2 == 0 else 1.0
		k.box(Vector3(0.17, 0.17, 0.1), Vector3(0.18 * s, 0.9, -0.3))
	if braces:
		var was := k.line
		k.line = 0.0
		for s: float in [-1.0, 1.0]:
			mark(k, Vector3(0.17 * s, 1.47, -0.16), Vector3(0.17 * s, 0.94, -0.285), 0.1, Vector3(0, 0.1, -1).normalized(), 0.055)
			mark(k, Vector3(0.17 * s, 1.47, 0.16), Vector3(0.12 * s, 0.94, 0.285), 0.1, Vector3(0, 0.1, 1).normalized(), 0.055)
		k.line = was


## A strap across the chest, from his right shoulder to the left hip (`s` = -1 the other way).
static func sash(k: MeshKit, tone: Color, s := 1.0, w := 0.12) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = tone
	var was := k.line
	k.line = 0.0
	for z: float in [-1.0, 1.0]:
		k.beam(Vector3(0.24 * s, 1.47, 0.12 * z), Vector3(0.06 * s, 1.22, 0.315 * z), w, 0.05, Vector3(0, 0, z))
		k.beam(Vector3(0.06 * s, 1.22, 0.315 * z), Vector3(-0.3 * s, 0.9, 0.2 * z), w, 0.05, Vector3(0, 0, z))
	k.line = was


static func pack(k: MeshKit, tone: Color, roll: Variant = null, size := Vector3(0.48, 0.5, 0.22)) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = tone
	k.box(size, Vector3(0, 1.18, 0.3 + size.z * 0.5), 0.05)
	if roll is Color:
		k.tone = roll
		k.beam(Vector3(-0.34, 1.5, 0.38), Vector3(0.34, 1.5, 0.38), 0.17, 0.17)


## Foot wraps or leggings are the shins of Troop.legs; sandals cut from a tyre leave the foot bare.
static func sandals(k: MeshKit, skin: Color) -> void:
	var was := k.line
	for s: float in [-1.0, 1.0]:
		k.part(MeshKit.P_LEG_L if s < 0.0 else MeshKit.P_LEG_R, Vector3(0.15 * s, 0.85, 0.0))
		k.tone = INK
		k.box(Vector3(0.24, 0.05, 0.44), Vector3(0.17 * s, 0.025, -0.07))
		k.line = 0.0
		k.tone = INK
		k.box(Vector3(0.215, 0.05, 0.06), Vector3(0.17 * s, 0.11, -0.12))
		k.line = was
	k.tone = skin


# ---------------------------------------------------------------- firearms and tools

static func _hold(k: MeshKit, stance: String) -> Vector3:
	k.stance = Figure.STANCE[stance]
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	return Figure.HAND_R + GRIP


## A long gun: stock to `fore`, barrel to `long` above the hand; `bayonet` metres of spike or blade (0 = none).
static func rifle(k: MeshKit, stance: String, long := 1.1, fore := 0.85, bayonet := 0.0, wood := WOOD, blade := false) -> void:
	var h := _hold(k, stance)
	k.tone = wood
	k.loft([_slab(h, -0.62, -0.17, 0.02, 0.11), _slab(h, -0.2, -0.07, 0.05, 0.1), _slab(h, fore, -0.05, 0.04, 0.085)])
	k.tone = STEEL
	k.beam(h + Vector3(0, -0.1, 0.055), h + Vector3(0, long, 0.03), 0.06, 0.06, Vector3.FORWARD)
	var was := k.line
	k.line = 0.0
	k.box(Vector3(0.18, 0.05, 0.05), h + Vector3(0.1, 0.0, 0.06))      # the bolt, or the lock
	k.beam(h + Vector3(-0.055, fore * 0.55, -0.06), h + Vector3(-0.055, fore * 0.62, 0.06), 0.02, 0.1, Vector3.FORWARD)
	k.line = was
	if bayonet > 0.0:
		k.tone = BRIGHT
		k.lathe(PackedVector2Array([Vector2(0.055 if blade else 0.035, long - 0.06), Vector2(0.05 if blade else 0.03, long + bayonet * 0.7), Vector2(0.004, long + bayonet)]), 4,
			h + Vector3(0, 0, -0.03 if blade else 0.06), Basis.from_scale(Vector3(0.5, 1, 1.3)) if blade else Basis())


## A cross cut of a stock at height y: from z0 (belly) to z1 (back), `w` wide.
static func _slab(h: Vector3, y: float, z0: float, z1: float, w: float) -> PackedVector3Array:
	return PackedVector3Array([h + Vector3(-w * 0.5, y, z0), h + Vector3(w * 0.5, y, z0), h + Vector3(w * 0.5, y, z1), h + Vector3(-w * 0.5, y, z1)])


## MAT 49: square steel body, wire stock, long straight magazine in front of the grip.
static func mat49(k: MeshKit) -> void:
	var h := _hold(k, "crossbow")
	k.tone = STEEL
	k.box(Vector3(0.12, 0.46, 0.13), h + Vector3(0, 0.16, 0.03))
	k.beam(h + Vector3(0, 0.36, 0.03), h + Vector3(0, 0.68, 0.03), 0.07, 0.07, Vector3.FORWARD)
	k.beam(h + Vector3(0, 0.3, 0.0), h + Vector3(0, 0.27, -0.42), 0.085, 0.1, Vector3.UP)
	k.beam(h + Vector3(0, -0.02, 0.0), h + Vector3(0, -0.1, -0.2), 0.08, 0.1, Vector3.UP)
	k.line = 0.6
	k.beam(h + Vector3(0, -0.06, 0.05), h + Vector3(0, -0.5, 0.03), 0.09, 0.035, Vector3.FORWARD)
	k.beam(h + Vector3(0, -0.47, 0.05), h + Vector3(0, -0.5, -0.2), 0.11, 0.04, Vector3.UP)
	k.line = 1.0


## The Soviet and Chinese submachine gun with its drum: wooden stock, pierced jacket round the barrel.
static func drum_gun(k: MeshKit) -> void:
	var h := _hold(k, "crossbow")
	k.tone = Color("9c5f2e")
	k.loft([_slab(h, -0.56, -0.19, 0.0, 0.1), _slab(h, -0.14, -0.07, 0.04, 0.09), _slab(h, 0.26, -0.05, 0.03, 0.09)])
	k.tone = STEEL
	k.box(Vector3(0.1, 0.84, 0.1), h + Vector3(0, 0.34, 0.06))
	k.lathe(PackedVector2Array([Vector2(0.17, 0.22), Vector2(0.17, 0.33)]), 9, h + Vector3(0, 0, -0.17))


## Light machine gun of 1924-29: wooden butt, magazine standing on top, two legs under the muzzle.
static func machine_gun(k: MeshKit) -> void:
	var h := _hold(k, "crossbow")
	k.tone = WOOD
	k.loft([_slab(h, -0.68, -0.2, 0.03, 0.12), _slab(h, -0.14, -0.09, 0.05, 0.11)])
	k.beam(h + Vector3(0, 0.28, -0.05), h + Vector3(0, 0.62, -0.05), 0.13, 0.1, Vector3.FORWARD)
	k.tone = STEEL
	k.box(Vector3(0.13, 0.52, 0.17), h + Vector3(0, 0.1, 0.02))
	k.beam(h + Vector3(0, 0.34, 0.03), h + Vector3(0, 1.28, 0.03), 0.075, 0.075, Vector3.FORWARD)
	k.cone(0.07, 0.14, h + Vector3(0, 1.22, 0.03), 5)
	k.tone = INK.lightened(0.1)
	k.beam(h + Vector3(0, 0.2, 0.08), h + Vector3(0, 0.26, 0.42), 0.085, 0.17, Vector3.UP)
	k.tone = STEEL
	for s: float in [-1.0, 1.0]:
		k.beam(h + Vector3(0.02 * s, 1.08, 0.0), h + Vector3(0.2 * s, 1.0, -0.42), 0.05, 0.05, Vector3.UP)


## Boarding sabre of a landing party: short, broad, a black bowl over the hand.
static func cutlass(k: MeshKit, long := 1.0) -> void:
	k.stance = Figure.STANCE["sword"]
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	var h := Figure.HAND_R
	k.tone = BRIGHT
	k.loft([_slab(h, 0.08, -0.07, 0.07, 0.05), _slab(h, long * 0.65, -0.12, 0.04, 0.05), _slab(h, long, -0.07, -0.05, 0.02)])
	k.tone = INK
	k.lathe(PackedVector2Array([Vector2(0.1, -0.1), Vector2(0.16, 0.06), Vector2(0.03, 0.12)]), 6, h)


## A shovel for trenches and roads, blade up, used like a spear.
static func shovel(k: MeshKit, stance := "spear") -> void:
	k.stance = Figure.STANCE[stance]
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	var h := Figure.HAND_R
	k.tone = Color("c08a4a")
	k.beam(h + Vector3(0, -0.7, 0), h + Vector3(0, 0.85, 0), 0.075, 0.075, Vector3.FORWARD)
	k.box(Vector3(0.26, 0.07, 0.07), h + Vector3(0, -0.72, 0))
	k.tone = Color("8f949a")
	k.loft([_slab(h, 0.74, -0.03, 0.03, 0.34), _slab(h, 1.12, -0.05, 0.0, 0.34), _slab(h, 1.34, -0.03, 0.02, 0.1)])
