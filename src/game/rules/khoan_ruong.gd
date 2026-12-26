extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "khoan_ruong" (ep26b, the hard years 1976-1989; the rice field is a METAPHOR).
##
## What the sources say (docs/research/ep26b_1976_1989.md, codex c26b_khoan100 / c26b_khoan10):
## contract farming ("khoan") tied output to the families who farmed the land: under Directive 100
## (1981) farmers kept the part above their quota; under Resolution 10 (1988) the farm household
## became more independent. Many books say output rose after these changes (other factors also
## mattered). The level is not a battle: storms and pests stand for hard harvests.
## In the game: three household plots lie beside the village rice field. Stand on a plot for a
## moment to tend it; a tended plot keeps adding strength to the field for a while ("the more a
## family tends its own plot, the better the harvest"). Plots dry out again and need tending
## again. All numbers are GAME DESIGN, not history. Non-violent theme: no enemy is a person.

const STR_PATH := "res://src/data/ui/rule_khoan_ruong.json"
const OFFSETS := [Vector2(250.0, -210.0), Vector2(330.0, 10.0), Vector2(250.0, 230.0)]  # from the field
const TEND_R := 100.0
const TEND_TIME := 1.4
const TENDED_TIME := 40.0
const HEAL := 0.01              # of the field's max hp per second, per tended plot
const INK := UI.INK

var run
var S: Dictionary = {}
var plots: Array = []           # {p, prog, left}
var _t := 0.0
var _said := {}
var _count := 0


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
	var c := Vector2(150.0, run.WH * 0.5)
	if run.target != null:
		c = run.target.position
	for o in OFFSETS:
		var p: Vector2 = c + (o as Vector2)
		p.x = clampf(p.x, 100.0, run.WW - 300.0)
		p.y = clampf(p.y, 100.0, run.WH - 100.0)
		plots.append({"p": p, "prog": 0.0, "left": 0.0})


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Say.tell(run, key, col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "kr_intro", UI.GREEN)
	elif run.boss_cycle:
		_say("boss", "kr_boss", UI.GOLD)


func _tended() -> int:
	var n := 0
	for pl in plots:
		if float(pl["left"]) > 0.0:
			n += 1
	return n


func update(delta: float) -> void:
	_t += delta
	if run.tut >= 0 or run.player == null:
		return
	var pp: Vector2 = run.player.position
	for pl in plots:
		if float(pl["left"]) > 0.0:
			pl["left"] = maxf(float(pl["left"]) - delta, 0.0)
			if float(pl["left"]) <= 0.0:
				_say("dry", "kr_dry", UI.INK)
		elif pp.distance_to(pl["p"]) < TEND_R:
			pl["prog"] = minf(float(pl["prog"]) + delta, TEND_TIME)
			if float(pl["prog"]) >= TEND_TIME:
				pl["prog"] = 0.0
				pl["left"] = TENDED_TIME
				run._particle(pl["p"], Color("7fc060"), 14)
				Sfx.play("good")
				_count += 1
				_say("lesson", "kr_lesson", UI.GREEN)
				if run.bot:
					print("BOT khoan_ruong plot tended n=%d t=%.1f" % [_count, run.time_total])
		else:
			pl["prog"] = maxf(float(pl["prog"]) - delta * 0.5, 0.0)
	var n := _tended()
	if n > 0 and run.target != null and run.target.hp > 0.0 and run.target.hp < run.target.max_hp:
		run.target.hp = minf(run.target.max_hp, run.target.hp + run.target.max_hp * HEAL * float(n) * delta)


## test bot: tend a plot that is dry (nearest first) when no enemy is close
func bot_goal() -> Vector2:
	if run.player == null:
		return Vector2.INF
	var best := Vector2.INF
	var bd := 1.0e9
	for pl in plots:
		if float(pl["left"]) > 0.0:
			continue
		var d: float = (pl["p"] as Vector2).distance_to(run.player.position)
		if d < bd:
			bd = d
			best = pl["p"]
	return best


func hud_text() -> String:
	return _s("kr_hud") % [_tended(), plots.size()]


func hud_icon() -> String:
	return "sprout"


func hud_ratio() -> float:
	return float(_tended()) / float(maxi(plots.size(), 1))


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	for pl in plots:
		var p: Vector2 = pl["p"]
		var on: bool = float(pl["left"]) > 0.0
		var rect := Rect2(p + Vector2(-64, -44), Vector2(128, 88))
		DrawKit.rect(c, rect, INK, true)
		DrawKit.rect(c, rect.grow(-4.0), Color("5fa83e") if on else Color("b59a52"), true)
		for k in 4:
			var x := -48.0 + k * 32.0
			DrawKit.line(c, p + Vector2(x, -34), p + Vector2(x, 34), Color("3d7a28") if on else Color("8c733a"), 3.0)
		if not on:
			var pulse := 0.5 + 0.5 * sin(_t * 4.0)
			DrawKit.circle_line(c, p, TEND_R, Color(UI.PAPER, 0.3 + 0.3 * pulse), 4.0, 48)
			if float(pl["prog"]) > 0.0:
				DrawKit.arc(c, p, TEND_R - 12.0, -PI * 0.5, -PI * 0.5 + TAU * float(pl["prog"]) / TEND_TIME, 40, UI.GREEN, 8.0)
		var f: Font = UI.FONT_STRONG
		var title := _s("kr_name")
		var at := p + Vector2(-150, 74)
		c.draw_string_outline(f, at, title, HORIZONTAL_ALIGNMENT_CENTER, 300.0, 22, 7, INK)
		c.draw_string(f, at, title, HORIZONTAL_ALIGNMENT_CENTER, 300.0, 22, UI.GREEN if on else UI.PAPER)


func draw_near(o: Node2D) -> void:
	if run.player == null:
		return
	var g := bot_goal()
	if g == Vector2.INF:
		return
	var pp: Vector2 = run.player.position
	if pp.distance_to(g) > TEND_R * 1.6:
		var dir: Vector2 = (g - pp).normalized()
		var b: Vector2 = pp + dir * 78.0
		var tri := PackedVector2Array([b + dir * 22.0, b + dir.orthogonal() * 13.0, b - dir.orthogonal() * 13.0])
		DrawKit.poly(o, tri, Color(UI.GOLD, 0.9))
		DrawKit.pline(o, PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), INK, 2.5)
