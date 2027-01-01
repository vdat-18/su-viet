extends RefCounted
## Four-legged animals (models/elephant.gd, horse.gd, tiger.gd, beast.gd). An animal is one "figure" of toon.gdshader, with
## stance BEAST: trunk = P_TORSO, head = P_HEAD about the neck, legs = P_LEG_L / P_LEG_R about their own hips, tail = P_CAPE.
## The figure's size is the height of the hips / 0.85, so the knee of the shader (0.42 below the hip) is the middle of the leg.
## Hind legs carry half a beat of phase: the legs move in diagonal pairs without any help from the shader.

const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const BEAST := 6
const INK := Color("241512")


static func start(k: MeshKit, hips: float) -> void:
	k.figure(k.xf.origin, hips / 0.85 * k.xf.basis.get_scale().y, 0)
	k.stance = BEAST


## Skin over sections along z, from the front (-Z) back: [z, height of the middle, half width, half height].
## Corner 0 of a section is the spine, they go round by the left. More numbers: [.., how much the lower half is narrowed].
static func trunk(k: MeshKit, sections: Array, sides := 8) -> void:
	var ribs := []
	for s: Array in sections:
		ribs.append(ring(s, sides))
	k.loft(ribs)


static func ring(s: Array, sides := 8) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in sides:
		out.append(skin(s, TAU * i / sides))
	return out


## The point of a section at `turn` from the spine, left round.
static func skin(s: Array, turn: float) -> Vector3:
	var x := -sin(turn) * float(s[2])
	var y := cos(turn) * float(s[3])
	if s.size() > 4 and y < 0.0:
		x *= 1.0 - float(s[4]) * -cos(turn)
	return Vector3(x, float(s[1]) + y, float(s[0]))


## A point on the facets of a trunk (not on the round): z along it, `turn` from the spine; and the way out.
static func on(sections: Array, z: float, turn: float, sides := 8) -> Array:
	var j := 0
	while j < sections.size() - 2 and float(sections[j + 1][0]) < z:
		j += 1
	var u := clampf(inverse_lerp(float(sections[j][0]), float(sections[j + 1][0]), z), 0.0, 1.0)
	var step := TAU / sides
	var i := floorf(turn / step)
	var v := turn / step - i
	var a := skin(sections[j], i * step).lerp(skin(sections[j + 1], i * step), u)
	var b := skin(sections[j], (i + 1) * step).lerp(skin(sections[j + 1], (i + 1) * step), u)
	var p := a.lerp(b, v)
	var c := Vector3(0, lerpf(float(sections[j][1]), float(sections[j + 1][1]), u), z)
	return [p, (p - c).normalized()]


## A stripe lying on the trunk across corner `corner` (an eighth of the way round each), reaching `wide` of a facet to both sides.
static func stripe(k: MeshKit, sections: Array, z: float, corner: int, wide: float, w: float, slant := 0.0, sides := 8) -> void:
	var step := TAU / sides
	var a: Array = on(sections, z - slant, (corner - wide) * step + TAU, sides)
	var b: Array = on(sections, z + slant, (corner + wide) * step + TAU, sides)
	var m: Array = on(sections, z, corner * step + TAU, sides)
	var was := k.line
	k.line = 0.0
	var mid: Vector3 = m[0] + m[1] * 0.02
	var p := PackedVector3Array([a[0] + a[1] * 0.012, b[0] + b[1] * 0.012, mid + Vector3(0, 0, w * 0.5), mid - Vector3(0, 0, w * 0.5), m[0] - m[1] * 0.06])
	var t := PackedInt32Array([0, 2, 3, 1, 3, 2, 0, 4, 2, 2, 4, 1, 1, 4, 3, 3, 4, 0])
	MeshKit._outward(p, t)
	k.solid(p, t)
	k.line = was


## Four legs. `at` = hip of the left fore leg and of the left hind leg (x is mirrored), `r` = [thigh, knee, ankle, foot] radii.
## `low` is the colour from the knee down (socks), `foot` of the hoof or paw; `hock` bends the hind legs back.
static func legs(k: MeshKit, at: Array, r: Array, tone: Color, low: Color, foot: Color, hock := 0.0, paw := 0.0) -> void:
	for i in 4:
		var hind := i >= 2
		var s := -1.0 if i % 2 == 0 else 1.0
		var hip: Vector3 = at[1] if hind else at[0]
		hip.x = absf(hip.x) * s
		k.part(MeshKit.P_LEG_L if s < 0.0 else MeshKit.P_LEG_R, hip, 0.5 if hind else 0.0)
		var knee := hip * Vector3(1, 0.48, 1) + Vector3(0, 0, -hock * 0.6 if hind else 0.0)
		var ankle := Vector3(hip.x, hip.y * 0.11, hip.z + (hock if hind else 0.0))
		k.tone = tone
		k.tube(PackedVector3Array([hip + Vector3(0, hip.y * 0.08, 0), knee]), r[0], r[1], 6)
		k.tone = low
		k.tube(PackedVector3Array([knee + Vector3(0, hip.y * 0.03, 0), ankle]), r[1], r[2], 6)
		k.tone = foot
		if paw > 0.0:
			k.box(Vector3(float(r[3]) * 2.0, hip.y * 0.17, paw), Vector3(ankle.x, hip.y * 0.085, ankle.z - paw * 0.2), hip.y * 0.05)
		else:
			k.lathe(PackedVector2Array([Vector2(r[3], 0.0), Vector2(r[2], hip.y * 0.15)]), 6, Vector3(ankle.x, 0, ankle.z))


static func body(k: MeshKit, hips: float) -> void:
	k.part(MeshKit.P_TORSO, Vector3(0, hips, 0))


static func head(k: MeshKit, neck: Vector3) -> void:
	k.part(MeshKit.P_HEAD, neck)


## Everything that hangs: a tail, a trunk, a mane.
static func loose(k: MeshKit, from: Vector3) -> void:
	k.part(MeshKit.P_CAPE, from)


## A horn or tusk along `path`, from radius r to a point; `tip` colours the last piece.
static func horn(k: MeshKit, path: PackedVector3Array, r: float, tip: Variant = null, sides := 5) -> void:
	if not tip is Color:
		k.tube(path, r, r * 0.12, sides)
		return
	var n := path.size()
	var cut := lerpf(r, r * 0.1, float(n - 2) / (n - 1))
	k.tube(path.slice(0, n - 1), r, cut, sides)
	k.tone = tip
	k.tube(path.slice(n - 2), cut, r * 0.1, sides)


static func mirror(path: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in path:
		out.append(p * Vector3(-1, 1, 1))
	return out


## An eye: white with a dark pupil, or only dark. `s` = side.
static func eye(k: MeshKit, at: Vector3, r: float, out: Vector3, white: Variant = null) -> void:
	var was := k.line
	k.line = 0.0
	if white is Color:
		k.tone = white
		k.ball(r, at, 5, 3)
		at += out * r * 0.7
		r *= 0.6
	k.tone = INK
	k.ball(r, at, 4, 2)
	k.line = was
