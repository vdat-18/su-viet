extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "tay_do" (ep17b, the Ho dynasty and Tay Do citadel, 1400-1407).
##
## What the sources say (docs/research/ep17b_nhaho1400.md, codex c17b_tay_do / c17b_long_dan /
## c17b_two_views / c17b_da_bang):
## - TRUE: Tay Do was a stone citadel, built from 1397, with huge blocks (many over 10 tonnes);
## - TRUE: Ho Nguyen Trung was skilled at making guns;
## - TRUE (Toan thu, translations differ): in 1405 he said he feared not the fighting but that the
##   people would not follow. Many historians say the reforms were bold but hasty and lost
##   popular support; that judgement is DEBATED;
## - TRUE: at Da Bang (Jan 1407) the Ming used guns and the Ho elephants panicked; the Ho lost.
## GAME DESIGN, NOT HISTORY: wall cover, four gun posts, how they load and fire, the support
## meter with its numbers and the way it falls. The meter is a teaching device, not a measurement.
## The level is winnable; the real defence failed (the toasts say so).

const STR_PATH := "res://src/data/ui/rule_tay_do.json"
const HALF := 175.0                  # half side of the stone square around the target
const GUN_R := 62.0                  # hero must be this close to load a gun
const GUN_RANGE := 300.0
const LOAD_T := 1.4
const COOL_T := 8.0
const GUN_DMG := 34.0
const SUP_START := 70.0
const SUP_DRAIN := 0.6               # per second
const SUP_KILL := 1.8
const SUP_LOW := 28.0
const WALL_HURT := 0.7
const GUNS := [Vector2(-HALF, -HALF), Vector2(HALF, -HALF), Vector2(HALF, HALF), Vector2(-HALF, HALF)]

var run
var S: Dictionary = {}
var center := Vector2.ZERO
var guns: Array = []                 # {p, load, cool, flash}
var support := SUP_START
var shots: Array = []                # {a, b, t}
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
	center = Vector2(run.WW, run.WH) * Vector2(0.3, 0.5)
	if run.target != null and is_instance_valid(run.target):
		center = run.target.position
	# keep the square inside the world
	center.x = clampf(center.x, HALF + 60.0, run.WW - HALF - 60.0)
	center.y = clampf(center.y, HALF + 60.0, run.WH - HALF - 60.0)
	for g in GUNS:
		guns.append({"p": center + (g as Vector2), "load": 0.0, "cool": 0.0, "flash": 0.0})


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Say.tell(run, key, col)


func _inside(p: Vector2, m := 0.0) -> bool:
	return absf(p.x - center.x) < HALF + m and absf(p.y - center.y) < HALF + m


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "td_rule_intro", UI.GREEN)
	elif cycle == 1:
		_say("wall", "td_rule_lesson_wall", UI.GOLD)
	if run.boss_cycle:
		_say("boss", "td_rule_boss", UI.RED)


func on_kill(_e, _from_ally) -> void:
	support = minf(100.0, support + SUP_KILL)


func update(delta: float) -> void:
	_t += delta
	support = maxf(0.0, support - SUP_DRAIN * delta)
	var low := support < SUP_LOW
	if low:
		_say("low", "td_rule_low", UI.RED)
		_say("support", "td_rule_lesson_support", UI.GOLD)
	var pp: Vector2 = run.player.position
	for g in guns:
		g["flash"] = maxf(0.0, float(g["flash"]) - delta)
		if float(g["cool"]) > 0.0:
			g["cool"] = maxf(0.0, float(g["cool"]) - delta)
			continue
		if (g["p"] as Vector2).distance_to(pp) < GUN_R:
			g["load"] = float(g["load"]) + delta / (LOAD_T * (2.0 if low else 1.0))
			if float(g["load"]) >= 1.0:
				_fire(g, low)
		else:
			g["load"] = maxf(0.0, float(g["load"]) - delta * 0.5)
	for i in range(shots.size() - 1, -1, -1):
		shots[i]["t"] = float(shots[i]["t"]) + delta
		if float(shots[i]["t"]) > 0.25:
			shots.remove_at(i)


func _fire(g: Dictionary, low: bool) -> void:
	g["load"] = 0.0
	g["cool"] = COOL_T
	g["flash"] = 0.25
	var p: Vector2 = g["p"]
	var dmg := GUN_DMG * (0.6 if low else 1.0)
	var n := 0
	for e in run.enemies.duplicate():
		if not is_instance_valid(e) or e.hp <= 0.0 or e.spawn_t > 0.0:
			continue
		if p.distance_to(e.position) <= GUN_RANGE:
			shots.append({"a": p, "b": e.position, "t": 0.0})
			run._damage_enemy(e, dmg, true)
			n += 1
	run._particle(p, Color("e8782a"), 14)
	run._float_text(p + Vector2(0, -50), _s("td_rule_fire"), UI.GOLD)
	Sfx.play("boom", 0.7, 1.0)
	_say("gun", "td_rule_lesson_gun", UI.GREEN)
	if run.bot:
		print("BOT tay_do fire hits=%d support=%.0f" % [n, support])


func hurt_mul(_dmg: float, _src) -> float:
	return WALL_HURT if _inside(run.player.position) else 1.0


func bot_goal() -> Vector2:
	var best := Vector2.INF
	var bd := 1e9
	for g in guns:
		if float(g["cool"]) > 0.0:
			continue
		var d: float = (g["p"] as Vector2).distance_to(run.player.position)
		if d < bd:
			bd = d
			best = g["p"]
	return best


func hud_text() -> String:
	var ready := 0
	for g in guns:
		if float(g["cool"]) <= 0.0:
			ready += 1
	var line := _s("td_rule_hud") % [ready, guns.size(), int(support)]
	if support < SUP_LOW:
		line += "\n" + _s("td_rule_hud_low")
	return line


func hud_icon() -> String:
	return "gun"


func hud_ratio() -> float:
	return support / 100.0


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	var r := Rect2(center - Vector2(HALF, HALF), Vector2(HALF, HALF) * 2.0)
	DrawKit.rect(c, r, Color(0.78, 0.74, 0.66, 0.16))
	# stone blocks along each side
	var stone := Color("b9b3a3")
	var edge := Color("6f6a5e")
	var step := 50.0
	var n := int(HALF * 2.0 / step)
	for i in n + 1:
		var o := -HALF + step * float(i)
		for q in [Vector2(o, -HALF), Vector2(o, HALF), Vector2(-HALF, o), Vector2(HALF, o)]:
			var rc := Rect2(center + (q as Vector2) - Vector2(23, 13), Vector2(46, 26))
			DrawKit.rect(c, rc, stone)
			DrawKit.rect(c, rc, edge, false, 2.0)
	for g in guns:
		_draw_gun(c, g)


func _draw_gun(c: Node2D, g: Dictionary) -> void:
	var p: Vector2 = g["p"]
	var ready: bool = float(g["cool"]) <= 0.0
	DrawKit.disc(c, p, GUN_R, Color(UI.GOLD, 0.07 if ready else 0.02))
	DrawKit.circle_line(c, p, GUN_R, Color(UI.GOLD, 0.45) if ready else Color(0.5, 0.5, 0.5, 0.3), 3.0, 32)
	DrawKit.disc(c, p, 17.0, UI.INK)
	DrawKit.disc(c, p, 13.0, Color("5b5148"))
	var dir := (p - center).normalized()
	DrawKit.line(c, p, p + dir * 34.0, UI.INK, 11.0)
	DrawKit.line(c, p, p + dir * 34.0, Color("7a6e60"), 7.0)
	if float(g["load"]) > 0.0 and ready:
		DrawKit.arc(c, p, GUN_R - 8.0, -PI * 0.5, -PI * 0.5 + TAU * float(g["load"]), 32, UI.RED, 6.0)
	if float(g["flash"]) > 0.0:
		DrawKit.disc(c, p + dir * 40.0, 16.0, Color(1.0, 0.7, 0.2, 0.8))


func overlay_active() -> bool:
	return not shots.is_empty()


func draw_overlay(o: Node2D) -> void:
	for s in shots:
		DrawKit.line(o, s["a"], s["b"], Color(1.0, 0.8, 0.3, 0.8 * (1.0 - float(s["t"]) / 0.25)), 3.0)
