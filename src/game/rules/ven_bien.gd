extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "ven_bien" (ep22, Da Nang 1858): the coast under fire from ships.
##
## What the episode text says: on 1 September 1858 a French and Spanish fleet attacked the
## port of Da Nang; court troops under Nguyen Tri Phuong and local people stood their ground
## and the invaders could not advance deep inland. The research doc gives no details on guns,
## forts or fleet sizes, so none are claimed here.
## GAME DESIGN, NOT HISTORY: ships shell the shore from the sea at intervals (red warning
## circles), landing parties come in from the beach. Timings and damage are game numbers. The battle is fought
## from boats: terrain.gd keeps no trench on a water map, so nothing gives cover and no text may promise it.

const STR_PATH := "res://src/data/ui/rule_ven_bien.json"
const SEA_H := 0.16                  # top part of the world is sea (look only)
const SHELL_R := 78.0
const SHELL_DMG := 10.0
const SHELL_WARN := 1.7
const SHELL_EVERY := 6.0
const SHELL_EVERY_BOSS := 4.5
const INK := UI.INK
const SEA := Color("3b6f8c")
const FOAM := Color("e8f1f2")

var run
var S: Dictionary = {}
var shells: Array = []       # {p, t}
var booms: Array = []        # {p, age}
var cd := 5.0
var ships: Array = []        # x fractions of the ships drawn in the sea
var flash := {}              # ship index -> seconds of muzzle flash
var _t := 0.0
var _said := {}


func _s(key: String) -> String:
	if S.has(key):
		return Loc.pick(S[key])
	return Loc.t(key)


func setup(r) -> void:
	run = r
	if FileAccess.file_exists(STR_PATH):
		var f := FileAccess.open(STR_PATH, FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				S = parsed
	ships = [0.18, 0.42, 0.66, 0.88]


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Say.tell(run, key, col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "rule_ven_bien_intro", UI.GREEN)
	elif run.boss_cycle:
		_say("boss", "rule_ven_bien_boss", UI.GOLD)


func entry_point() -> Vector2:
	# landing parties come ashore on the beach just below the sea
	var x := randf_range(0.12, 0.88)
	return Vector2(x * run.WW, (SEA_H + 0.03) * run.WH)


func hurt_mul(_dmg: float, src) -> float:
	# blasts from the ships (src == self) are cut by cover (earthwork); other hits unchanged
	if src == self and run.terrain:
		return 1.0 - run.terrain.cover(run.player.position)
	return 1.0


func update(delta: float) -> void:
	_t += delta
	var pp: Vector2 = run.player.position
	for k in flash.keys():
		flash[k] = float(flash[k]) - delta
		if float(flash[k]) <= 0.0:
			flash.erase(k)
	for s in shells:
		s["t"] = float(s["t"]) - delta
		if float(s["t"]) <= 0.0:
			var p: Vector2 = s["p"]
			booms.append({"p": p, "age": 0.0})
			run._particle(p, Color(0.45, 0.35, 0.25, 0.9), 10)
			Sfx.play("boom", 0.5, 1.2)
			if pp.distance_to(p) < SHELL_R + run.player.radius * 0.5:
				run._hurt_player(SHELL_DMG, self)
	shells = shells.filter(func(s): return float(s["t"]) > 0.0)
	for b in booms:
		b["age"] = float(b["age"]) + delta
	booms = booms.filter(func(b): return float(b["age"]) < 0.45)
	cd -= delta
	if cd <= 0.0:
		var boss_here: bool = run.boss != null and is_instance_valid(run.boss) and run.boss.hp > 0.0
		cd = (SHELL_EVERY_BOSS if boss_here else SHELL_EVERY) * randf_range(0.85, 1.15)
		var at := pp + Vector2.from_angle(randf() * TAU) * randf_range(25.0, 130.0)
		at.x = clampf(at.x, 60.0, run.WW - 60.0)
		at.y = clampf(at.y, SEA_H * run.WH + 40.0, run.WH - 60.0)
		shells.append({"p": at, "t": SHELL_WARN})
		var k := int(randi() % ships.size())
		flash[k] = 0.3
		Sfx.play("boom", 0.3, 0.7)
		_say("shell", "rule_ven_bien_shell", UI.RED)


func hud_text() -> String:
	var cov: bool = run.terrain != null and run.terrain.cover(run.player.position) > 0.3
	return _s("rule_ven_bien_hud_in") if cov else _s("rule_ven_bien_hud_out")


func hud_icon() -> String:
	return "shield"


func hud_ratio() -> float:
	return -1.0


## Something quick is on the ground: draw_world runs 30 times a second instead of 20.
func world_fast() -> bool:
	return not (shells.is_empty() and booms.is_empty())


func draw_world(c: Node2D) -> void:
	var w: float = run.WW
	var h: float = run.WH * SEA_H
	DrawKit.rect(c, Rect2(0, 0, w, h), Color(SEA, 0.55))
	DrawKit.line(c, Vector2(0, h), Vector2(w, h), Color(FOAM, 0.8), 5.0)
	for i in ships.size():
		var p := Vector2(float(ships[i]) * w, h * 0.5)
		var hull := PackedVector2Array([p + Vector2(-60, -8), p + Vector2(60, -8), p + Vector2(40, 22), p + Vector2(-44, 22)])
		DrawKit.poly(c, hull, Color("3b3b44"))
		DrawKit.pline(c, PackedVector2Array([hull[0], hull[1], hull[2], hull[3], hull[0]]), INK, 3.0)
		DrawKit.line(c, p + Vector2(0, -8), p + Vector2(0, -50), INK, 4.0)
		DrawKit.poly(c, PackedVector2Array([p + Vector2(2, -48), p + Vector2(34, -34), p + Vector2(2, -20)]), Color("e8e0cc"))
		if flash.has(i):
			DrawKit.disc(c, p + Vector2(0, 28), 16.0, Color(1.0, 0.85, 0.4, 0.8))
	for s in shells:
		var q: Vector2 = s["p"]
		var k := clampf(1.0 - float(s["t"]) / SHELL_WARN, 0.0, 1.0)
		DrawKit.disc(c, q, SHELL_R * k, Color(UI.RED, 0.22))
		DrawKit.circle_line(c, q, SHELL_R, Color(UI.RED, 0.8), 3.0, 32)
		DrawKit.line(c, q + Vector2(-10, -10), q + Vector2(10, 10), Color(UI.RED, 0.8), 3.0)
		DrawKit.line(c, q + Vector2(-10, 10), q + Vector2(10, -10), Color(UI.RED, 0.8), 3.0)
	for b in booms:
		var a := float(b["age"]) / 0.45
		DrawKit.disc(c, b["p"], SHELL_R * (0.6 + 0.5 * a), Color(0.95, 0.85, 0.6, 0.5 * (1.0 - a)))
		DrawKit.circle_line(c, b["p"], SHELL_R * (0.6 + 0.5 * a), Color(INK, 0.7 * (1.0 - a)), 3.0, 28)
