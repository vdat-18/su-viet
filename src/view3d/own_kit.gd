extends RefCounted
## What our own people of the other battles are made of, next to troop_kit.gd (limbs, head) and figure_kit.gd (a hero):
## clothes, hats and arms of their centuries. Used by models/hero_young, hero_friend, soldier_lac, soldier_cham,
## soldier_dai, villager. Same joints as those kits. Every function starts its own part, so the order does not matter.
## Our side reads light and open: bare feet, bare shins and arms, no two alike; the enemy is the closed dark block.

const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Era := preload("res://src/view3d/era_kit.gd")
const INK := Color("241512")
const BRONZE := Color("d09a45")
const IRON := Color("dcdacb")
const RED := Color("c8402a")
const BAMBOO := Color("dcb468")
const RATTAN := Color("d9ab55")
const CREAM := Color("f3e7c4")


static func wide() -> Basis:
	return Basis.from_scale(Figure.WIDE)


## Gives the figure just drawn (from vertex `from` on, usually 0) another stance: Figure.person takes his from what he holds,
## and with nothing in his hands he would sit down and row.
static func stand(k: MeshKit, stance: String, from := 0) -> void:
	var step := 8 * (int(Figure.STANCE[stance]) - k.stance)
	for i in range(from * 4 + 3, k._c1.size(), 4):
		k._c1[i] += step
	k.stance = Figure.STANCE[stance]


static func torso(k: MeshKit) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)


static func head(k: MeshKit) -> void:
	k.part(MeshKit.P_HEAD, Vector3(0, 1.45, 0))


# ---------------------------------------------------------------- clothes

## Bare chest and a loincloth: wound round the hips, its ends hang in front and behind.
static func loincloth(k: MeshKit, skin: Color, cloth: Color, flap := 0.46) -> void:
	Troop.chest(k, skin, PackedVector2Array([Vector2(0.27, 0.86), Vector2(0.27, 1.0), Vector2(0.36, 1.3), Vector2(0.17, 1.5)]))
	k.tone = cloth
	Era.turned(k, PackedVector2Array([Vector2(0.27, 0.72), Vector2(0.32, 0.97)]), 7, Vector3.ZERO, wide())
	k.box(Vector3(0.24, flap, 0.06), Vector3(0, 0.92 - flap * 0.5, -0.29))
	k.box(Vector3(0.2, flap * 0.75, 0.06), Vector3(0, 0.92 - flap * 0.375, 0.29))


## A cloth with a hole for the head (Hậu Hán thư: "vải chui qua đầu mà mặc"), wide at the shoulders, tied at the waist.
static func pullover(k: MeshKit, tone: Color, edge: Color, sash: Color, skin: Color, hem := 0.6) -> void:
	Troop.chest(k, tone, PackedVector2Array([Vector2(0.38, hem), Vector2(0.28, 0.92), Vector2(0.38, 1.32), Vector2(0.17, 1.51)]), 8)
	band(k, sash, 0.3, 0.86, 0.97)
	k.line = 0.0
	k.tone = edge      # the slit at the neck, and the border of the hem
	Troop.chip(k, Vector3(0, 1.4, -0.31), 0.34, 0.34)
	k.tone = skin
	Troop.chip(k, Vector3(0, 1.43, -0.325), 0.22, 0.24)
	k.line = 1.0
	band(k, edge, 0.4, hem - 0.02, hem + 0.07, 0.0)


## A short jacket, closed right over left, and its sash. `hem` lower than 0.55 = a long coat.
static func jacket(k: MeshKit, tone: Color, edge: Color, sash: Color, hem := 0.62) -> void:
	Troop.chest(k, tone, PackedVector2Array([Vector2(0.31 + (0.85 - hem) * 0.3, hem), Vector2(0.28, 0.92), Vector2(0.36, 1.3), Vector2(0.17, 1.5)]))
	band(k, sash, 0.31, 0.86, 0.97)
	collar(k, edge, 0.025)


## The crossed edge of a jacket, seen from ahead.
static func collar(k: MeshKit, edge: Color, out := 0.0, w := 0.1) -> void:
	torso(k)
	k.tone = edge
	Era.stripe(k, [Vector2(0.17, 1.47), Vector2(0.09, 1.32), Vector2(-0.02, 1.18)], w, 1.0, out + 0.016)
	Era.stripe(k, [Vector2(-0.17, 1.47), Vector2(-0.08, 1.3), Vector2(0.08, 1.12), Vector2(0.22, 0.98)], w, 1.0, out + 0.024)


## A flat strip lying on a chest of the usual profile, along `path` (x, height); behind = on his back.
static func strip(k: MeshKit, path: Array, w: float, out := 0.0, behind := false) -> void:
	var ribs := []
	for i in path.size():
		var d: Vector2 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized().orthogonal() * w * 0.5
		var c: Vector2 = path[i]
		ribs.append(PackedVector3Array([_on_chest(c - d, out, behind), _on_chest(c + d, out, behind), _on_chest(c, -0.08, behind)]))
	k.loft(ribs)


## Where the chest of Troop.chest (waist 0.28 at 0.92, breast 0.36 at 1.3, neck 0.17 at 1.5) is at (x, height).
static func _on_chest(p: Vector2, out: float, behind: bool) -> Vector3:
	var r := 0.36
	if p.y > 1.3:
		r = lerpf(0.365, 0.17, clampf((p.y - 1.3) / 0.2, 0.0, 1.0))
	elif p.y > 0.97:
		r = lerpf(0.3, 0.365, (p.y - 0.97) / 0.33)
	else:
		r = lerpf(0.37, 0.325, clampf((p.y - 0.62) / 0.35, 0.0, 1.0))
	var flat := r * 0.924                       # an octagon: flat in front, slanting beside
	var z := flat - maxf(0.0, absf(p.x) / Figure.WIDE.x - r * 0.383)
	z = (z + 0.02) * Figure.WIDE.z + out
	return Vector3(p.x, p.y, z if behind else -z)


static func band(k: MeshKit, tone: Color, r: float, from: float, to: float, line := 0.6) -> void:
	torso(k)
	k.line = line
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(r + 0.01, from), Vector2(r, to)]), 8, Vector3.ZERO, wide())
	k.line = 1.0


## A wrap of cloth from the hips (Cham, Óc Eo, a woman's skirt), its border and a fold in front.
static func wrap(k: MeshKit, tone: Color, edge: Color, hem := 0.5, flare := 0.37) -> void:
	torso(k)
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(flare, hem), Vector2(0.3, 1.0)]), 6, Vector3.ZERO, wide())
	k.line = 0.0
	k.tone = edge
	Era.turned(k, PackedVector2Array([Vector2(flare + 0.012, hem - 0.01), Vector2(flare, hem + 0.1)]), 6, Vector3.ZERO, wide())
	k.line = 1.0


## A cloth over one shoulder, across the chest.
static func sash(k: MeshKit, tone: Color) -> void:
	torso(k)
	k.tone = tone
	k.line = 0.5
	for behind: bool in [false, true]:
		strip(k, [Vector2(0.2, 1.49), Vector2(0.06, 1.3), Vector2(-0.24, 0.94)], 0.15, 0.01, behind)
	k.line = 1.0


## Armour woven of split rattan, stiff and wide at the shoulders, a darker band across; instead of a chest.
static func rattan_armour(k: MeshKit) -> void:
	torso(k)
	k.tone = RATTAN
	Era.turned(k, PackedVector2Array([Vector2(0.38, 0.82), Vector2(0.325, 0.98), Vector2(0.395, 1.3), Vector2(0.22, 1.48)]), 8, Vector3.ZERO, wide())
	k.line = 0.0
	k.tone = Color("8f5f2a")   # a darker strand runs up and down through it
	var ribs := []
	for y: float in [1.06, 1.14]:
		var rib := PackedVector3Array()
		for i in 8:
			var a := TAU * (i + 0.5) / 8.0
			var up := y + (0.09 if i % 2 == 0 else -0.06)
			var r := lerpf(0.325, 0.395, clampf((up - 0.98) / 0.32, 0.0, 1.0)) + 0.016
			rib.append(wide() * Vector3(cos(a) * r, up, sin(a) * r))
		ribs.append(rib)
	k.loft(ribs)
	k.line = 1.0


# ---------------------------------------------------------------- heads

## His own hair and a knot of it: `up` on top, else at the nape.
static func hair(k: MeshKit, up := true, tone := INK) -> void:
	head(k)
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(0.315, 1.62), Vector2(0.315, 1.84), Vector2(0.18, 2.03)]), 6, Vector3(0, 0, 0.04))
	Era.turned(k, PackedVector2Array([Vector2(0.07, -0.13), Vector2(0.16, 0.0), Vector2(0.06, 0.14)]), 5, Vector3(0, 2.13, 0.08) if up else Vector3(0, 1.73, 0.38))


## A strip of cloth round the brow, its ends at the back.
static func headband(k: MeshKit, tone: Color, ends := true) -> void:
	head(k)
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(0.375, 1.79), Vector2(0.35, 1.92)]), 7, Vector3(0, 0, 0.035))
	if ends:
		k.beam(Vector3(0.0, 1.86, 0.37), Vector3(0.14, 1.52, 0.5), 0.15, 0.05, Vector3.BACK)


## Cloth wound round the head (khăn vấn), the hair showing above it.
static func turban(k: MeshKit, tone: Color, top := INK) -> void:
	head(k)
	k.tone = top
	Era.turned(k, PackedVector2Array([Vector2(0.29, 1.88), Vector2(0.2, 2.1), Vector2(0.09, 2.17)]), 6)
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(0.325, 1.78), Vector2(0.39, 1.87), Vector2(0.31, 1.98)]), 8)


## Cloth over the whole head, tied behind, two ends flying: the red scarf of Tây Sơn.
static func headscarf(k: MeshKit, tone: Color) -> void:
	head(k)
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(0.335, 1.72), Vector2(0.36, 1.85), Vector2(0.17, 2.08)]), 8)
	k.box(Vector3(0.2, 0.16, 0.14), Vector3(0, 1.8, 0.36))
	k.beam(Vector3(0.05, 1.8, 0.4), Vector3(0.2, 1.46, 0.56), 0.16, 0.05, Vector3.BACK)
	k.beam(Vector3(-0.05, 1.8, 0.4), Vector3(-0.12, 1.55, 0.6), 0.14, 0.05, Vector3.BACK)


## The leather cap of 974: four corners, flat on top, narrower above than below; a flap over the nape.
static func leather_cap(k: MeshKit, tone: Color, edge: Color) -> void:
	head(k)
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(0.455, 1.8), Vector2(0.33, 2.18)]), 4)
	k.box(Vector3(0.5, 0.34, 0.09), Vector3(0, 1.66, 0.3))
	k.tone = edge
	Era.turned(k, PackedVector2Array([Vector2(0.485, 1.79), Vector2(0.46, 1.88)]), 4)
	k.line = 0.0
	Era.turned(k, PackedVector2Array([Vector2(0.23, 2.17), Vector2(0.21, 2.2)]), 4)
	k.line = 1.0


## A lacquered hat: `r` wide, `h` high, a knob on top and the cord under the chin.
static func lacquer_hat(k: MeshKit, tone: Color, knob: Color, r := 0.52, h := 0.28, round_ := 0.55, cord := true) -> void:
	head(k)
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(r, 1.79), Vector2(r * round_, 1.79 + h * 0.72), Vector2(0.06, 1.79 + h)]), 9)
	k.tone = knob
	Era.turned(k, PackedVector2Array([Vector2(0.07, 1.77 + h), Vector2(0.01, 1.95 + h)]), 4)
	if not cord:
		return
	k.line = 0.0
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(0.3 * s, 1.84, -0.1), Vector3(0.1 * s, 1.47, -0.24), 0.05, 0.04, Vector3.BACK)
	k.line = 1.0


## A wide flat hat of woven leaf; no pointed cone before the last centuries.
static func flat_hat(k: MeshKit, tone := Color("e6c67c")) -> void:
	head(k)
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(0.57, 1.8), Vector2(0.53, 1.87), Vector2(0.22, 2.05)]), 7)


## A leaf: a thin folded blade of 4 triangles.
static func leaf(k: MeshKit, from: Vector3, to: Vector3, w: float, side := Vector3.RIGHT) -> void:
	var mid := from.lerp(to, 0.45) + Vector3(0, 0.03, 0.04)
	var p := PackedVector3Array([from, mid - side * w * 0.5, mid + side * w * 0.5, to])
	var t := PackedInt32Array([0, 1, 2, 3, 2, 1, 0, 3, 1, 0, 2, 3])
	MeshKit._outward(p, t)
	k.solid(p, t)


## Twigs stuck in the headband of a man in ambush.
static func sprigs(k: MeshKit) -> void:
	head(k)
	for i in 4:
		var a: float = [-1.5, -0.95, -0.35, 0.7, 2.3][i]
		var long: float = [0.34, 0.5, 0.42, 0.3, 0.38][i]
		k.tone = Color("8fb04a") if i % 2 == 0 else Color("4e7a35")
		var at := Vector3(sin(a) * 0.3, 1.9, 0.02 - cos(a) * 0.3)
		leaf(k, at, at + Vector3(sin(a) * 0.3, long, 0.12 - cos(a) * 0.1), 0.24, Vector3(cos(a), 0, sin(a)))


## Moustache and beard, black or white.
static func beard(k: MeshKit, tone: Color, long := 0.2) -> void:
	head(k)
	k.line = 0.0
	k.tone = tone
	k.box(Vector3(0.26, 0.05, 0.06), Vector3(0, 1.59, -0.265))
	Era.turned(k, PackedVector2Array([Vector2(0.01, 1.54 - long), Vector2(0.1, 1.55)]), 4, Vector3(0, 0, -0.235))
	k.line = 1.0


# ---------------------------------------------------------------- arms and tools, standing up from the hand like troop_kit's

static func held_right(k: MeshKit, stance: String) -> Vector3:
	k.stance = Figure.STANCE[stance]
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	return Figure.HAND_R


## A broad leaf-shaped head, `tone` bronze or iron.
static func spear(k: MeshKit, wood: Color, tone: Color, tuft: Variant = null, up := 1.3, broad := 0.15) -> void:
	var h := held_right(k, "spear")
	k.tone = wood
	k.beam(h + Vector3(0, -0.85, 0), h + Vector3(0, up + 0.05, 0), 0.075, 0.075, Vector3.FORWARD)
	if tuft is Color:
		k.tone = tuft
		Era.turned(k, PackedVector2Array([Vector2(0.14, up - 0.22), Vector2(0.05, up + 0.03)]), 4, h)
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(0.04, up), Vector2(broad, up + 0.2), Vector2(0.005, up + 0.64)]), 4, h, Basis.from_scale(Vector3(1.0, 1.0, 0.7)))


## A plain pole: a staff, or with `up` and `down` long the one that pushes a boat.
static func pole(k: MeshKit, wood: Color, up := 1.15, down := 0.85, thick := 0.085) -> void:
	var h := held_right(k, "spear")
	k.tone = wood
	k.beam(h + Vector3(0, -down, 0), h + Vector3(0, up, 0), thick, thick, Vector3.FORWARD)


## Joints of bamboo on a pole.
static func joints(k: MeshKit, tone: Color, at: Array, thick := 0.11) -> void:
	k.line = 0.0
	k.tone = tone
	for y: float in at:
		k.beam(Figure.HAND_R + Vector3(0, y, 0), Figure.HAND_R + Vector3(0, y + 0.06, 0), thick, thick, Vector3.FORWARD)
	k.line = 1.0


## A long gun of the 19th century.
static func rifle(k: MeshKit, wood: Color, steel: Color) -> void:
	var h := held_right(k, "crossbow") + Vector3(-0.05, 0, 0.04)
	k.tone = wood
	k.beam(h + Vector3(0, -0.5, -0.05), h + Vector3(0, -0.02, 0), 0.1, 0.17, Vector3.FORWARD)
	k.beam(h + Vector3(0, -0.04, 0), h + Vector3(0, 0.72, 0.01), 0.09, 0.1, Vector3.FORWARD)
	k.tone = steel
	k.beam(h + Vector3(0, 0.1, 0.07), h + Vector3(0, 1.3, 0.07), 0.055, 0.055, Vector3.FORWARD)


## A round shield before his left hand, `rim` its edge and its middle.
static func round_shield(k: MeshKit, tone: Color, rim: Color, r := 0.46) -> void:
	k.part(MeshKit.P_HELD, Figure.SHOULDER_L)
	var c := Figure.HAND_L + Vector3(0.04, 0.04, -0.14)
	var ahead := Basis(Vector3.RIGHT, -PI * 0.5)   # a lathe turned to face -Z
	k.tone = rim
	Era.turned(k, PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.94, 0.07)]), 7, c, ahead)
	k.line = 0.0
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(r * 0.84, 0.05), Vector2(r * 0.3, 0.17)]), 7, c, ahead)
	k.line = 1.0


## A tall wooden shield with bars of colour.
static func long_shield(k: MeshKit, tone: Color, bar: Color, w := 0.33, h := 0.58) -> void:
	var c := Troop.shield(k, tone, PackedVector2Array([Vector2(-w, -h * 0.9), Vector2(-w * 0.92, h * 0.85), Vector2(0, h), Vector2(w * 0.92, h * 0.85), Vector2(w, -h * 0.9)]))
	k.line = 0.0
	k.tone = bar
	for y: float in [-0.28, 0.3]:
		k.box(Vector3(w * 1.9, 0.1, 0.05), c + Vector3(0, y, -0.055))
	k.line = 1.0


## A pole over the right shoulder with a basket at each end; `load` = what is heaped in them.
static func baskets(k: MeshKit, load: Color) -> void:
	torso(k)
	k.tone = BAMBOO
	k.beam(Vector3(0.36, 1.53, -1.0), Vector3(0.36, 1.53, 1.0), 0.1, 0.06)
	for z: float in [-0.95, 0.95]:
		k.tone = Color("8a5a2e")
		Era.turned(k, PackedVector2Array([Vector2(0.3, 0.78), Vector2(0.02, 1.52)]), 3, Vector3(0.36, 0, z))
		k.tone = RATTAN
		Era.turned(k, PackedVector2Array([Vector2(0.2, 0.42), Vector2(0.34, 0.8)]), 6, Vector3(0.36, 0, z))
		k.tone = load
		Era.turned(k, PackedVector2Array([Vector2(0.3, 0.8), Vector2(0.08, 0.96)]), 4, Vector3(0.36, 0, z))
