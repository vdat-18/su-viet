extends RefCounted
## One person, about 1.75 m tall, for every model that needs one: soldier_*, officer_han, hero, boss and the crews.
## Feet at the origin, looking along -Z, big head and hands so that he still reads from 90 m away.
## The parts (torso, head, arms, legs, what he holds) are the ones toon.gdshader moves: walk, row, aim, strike, hurt, fall.

const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const HIP := Vector3(0.0, 0.85, 0.0)
const SHOULDER_L := Vector3(-0.3, 1.36, 0.0)
const SHOULDER_R := Vector3(0.3, 1.36, 0.0)
const HAND_R := Vector3(0.36, 0.84, -0.06)   # where a weapon is held, arm hanging
const HAND_L := Vector3(-0.36, 0.84, -0.06)


## look: {skin, coat, belt, legs, hat, hat_kind: "scarf" | "cone" | "helmet" | "crown" | "bare", held: "spear" | "bow" |
##        "oar" | "sword" | "none", shield: bool, cape: Color or null}
static func person(k: MeshKit, look: Dictionary, legs := true) -> void:
	var skin: Color = look.get("skin", Color("d9a06b"))
	var coat: Color = look.get("coat", Color("8a5a2e"))
	var hat: Color = look.get("hat", Color("3b2416"))
	if legs:
		for s: float in [-1.0, 1.0]:
			k.part(MeshKit.P_LEG_L if s < 0.0 else MeshKit.P_LEG_R, Vector3(0.13 * s, 0.85, 0.0))
			k.tone = look.get("legs", Color("4a3626"))
			k.box(Vector3(0.2, 0.8, 0.24), Vector3(0.13 * s, 0.45, 0.0))
			k.tone = skin.darkened(0.15)
			k.box(Vector3(0.2, 0.12, 0.36), Vector3(0.13 * s, 0.06, -0.06))
	k.part(MeshKit.P_TORSO, HIP)
	k.tone = coat
	k.lathe(PackedVector2Array([Vector2(0.36, 0.62), Vector2(0.28, 0.92), Vector2(0.33, 1.3), Vector2(0.16, 1.48)]), 6)
	k.tone = look.get("belt", Color("b8321f"))
	k.cylinder(0.3, 0.12, Vector3(0, 0.88, 0), 6)
	if look.get("cape") is Color:
		k.tone = look["cape"]
		k.box(Vector3(0.62, 0.95, 0.06), Vector3(0, 0.95, 0.34))
	k.part(MeshKit.P_HEAD, Vector3(0, 1.45, 0))
	k.tone = skin
	k.ball(0.25, Vector3(0, 1.68, 0), 6, 4, 1.05)
	k.tone = hat
	match str(look.get("hat_kind", "scarf")):
		"scarf":
			k.lathe(PackedVector2Array([Vector2(0.27, 1.72), Vector2(0.29, 1.84), Vector2(0.12, 1.98)]), 6)
			k.box(Vector3(0.1, 0.12, 0.2), Vector3(0.0, 1.8, 0.32))
		"cone":
			k.lathe(PackedVector2Array([Vector2(0.48, 1.76), Vector2(0.44, 1.8), Vector2(0.02, 2.06)]), 8)
		"helmet":
			k.lathe(PackedVector2Array([Vector2(0.3, 1.66), Vector2(0.28, 1.88), Vector2(0.05, 2.1)]), 6)
			k.tone = Color("b8321f")
			k.ball(0.08, Vector3(0, 2.16, 0), 5, 2, 1.6)
		"crown":
			k.lathe(PackedVector2Array([Vector2(0.28, 1.76), Vector2(0.3, 1.9), Vector2(0.16, 2.0)]), 6)
			k.tone = Color("d9a12b")
			k.box(Vector3(0.14, 0.26, 0.1), Vector3(0, 2.02, -0.16))
		_:
			k.ball(0.2, Vector3(0, 1.83, 0.06), 6, 3, 0.8)
	for s: float in [-1.0, 1.0]:
		var at := SHOULDER_L if s < 0.0 else SHOULDER_R
		k.part(MeshKit.P_ARM_L if s < 0.0 else MeshKit.P_ARM_R, at)
		k.tone = coat.lightened(0.06)
		k.beam(at + Vector3(0, 0.06, 0), at + Vector3(0.05 * s, -0.34, -0.03), 0.17, 0.17, Vector3.FORWARD)
		k.tone = skin
		k.beam(at + Vector3(0.05 * s, -0.34, -0.03), at + Vector3(0.06 * s, -0.6, -0.06), 0.14, 0.14, Vector3.FORWARD)
	if bool(look.get("shield", false)):
		k.part(MeshKit.P_ARM_L, SHOULDER_L)
		k.tone = Color("8a2416")
		k.box(Vector3(0.1, 0.9, 0.6), Vector3(-0.48, 0.95, -0.14), 0.04)
	held(k, str(look.get("held", "none")))


## What is in his right hand. At rest it points up; the shader swings it with the arm.
static func held(k: MeshKit, what: String) -> void:
	k.part(MeshKit.P_HELD, SHOULDER_R)
	match what:
		"spear":
			k.tone = Color("6b4426")
			k.beam(HAND_R + Vector3(0, -0.75, 0.05), HAND_R + Vector3(0, 1.55, -0.1), 0.06, 0.06, Vector3.FORWARD)
			k.tone = Color("d8d8cf")
			k.cone(0.09, 0.36, HAND_R + Vector3(0, 1.5, -0.1), 4)
		"sword":
			k.tone = Color("d8d8cf")
			k.beam(HAND_R + Vector3(0, 0.05, -0.08), HAND_R + Vector3(0, 0.95, -0.42), 0.05, 0.13, Vector3.RIGHT)
			k.tone = Color("d9a12b")
			k.box(Vector3(0.1, 0.07, 0.26), HAND_R + Vector3(0, 0.05, -0.08))
		"bow":
			k.tone = Color("8a2f1c")
			var arc := PackedVector3Array()
			for i in 7:
				var a := lerpf(-1.25, 1.25, i / 6.0)
				arc.append(HAND_R + Vector3(0, sin(a) * 0.72, -0.5 + (1.0 - cos(a)) * 0.55))
			k.tube(arc, 0.045, -1.0, 4)
		"oar":
			k.tone = Color("a8763e")
			k.beam(HAND_R + Vector3(0, 1.1, 0.25), HAND_R + Vector3(0, -0.9, -0.55), 0.07, 0.07, Vector3.RIGHT)
			k.box(Vector3(0.07, 0.6, 0.26), HAND_R + Vector3(0, -1.05, -0.62))
