extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "doi_do" (ep14, Ly Thai To moves the capital, 1010): survey the land of Dai La.
##
## What the sources say (docs/research/ep14_lythaito1010.md, episode JSON):
## - TRUE: the Edict on the Transfer of the Capital praises Dai La as lying at the centre of the
##   land, broad and flat, high and dry, safe from floods; Hoa Lu was judged too narrow. The move
##   was in the 7th lunar month of 1010 and Dai La was renamed Thang Long.
## - LEGEND: the golden dragon rising at Dai La (only named in the boss-wave toast, labelled legend).
## - FICTION: the raiders, the landing fights and the boy Ti (the episode already says so).
## In the game: three survey posts (flags) on the bank, one per quality named in the edict. The
## hero stands at a post, with no enemy close, until the bar fills; each finished post reads out
## the edict point, heals the hero and makes the court safer (less damage). Posts open one per wave.
## GAME DESIGN, NOT HISTORY: post positions, survey time, heal and damage numbers.

const STR_PATH := "res://src/data/ui/rule_doi_do.json"
const POSTS := [Vector2(0.5, 0.52), Vector2(0.22, 0.6), Vector2(0.74, 0.74)]
const KEYS := ["dd_rule_p1", "dd_rule_p2", "dd_rule_p3"]
const NAMES := ["dd_rule_n1", "dd_rule_n2", "dd_rule_n3"]
const POST_R := 80.0
const CLEAR_R := 230.0
const SURVEY_T := 3.5
const HEAL := 18.0
const DMG_CUT := 0.07           # each finished post cuts damage taken by 7 percent
const INK := UI.INK
const CLOTH := Color("d9a520")

var run
var S: Dictionary = {}
var pts: Array = []
var prog: Array = [0.0, 0.0, 0.0]
var done_n := 0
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
	for p in POSTS:
		pts.append(Vector2(p.x * run.WW, p.y * run.WH))


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Say.tell(run, key, col)


func _open(i: int) -> bool:
	return i <= run.cycle and prog[i] < SURVEY_T


func _enemy_near(p: Vector2) -> bool:
	for e in run.enemies:
		if is_instance_valid(e) and e.hp > 0.0 and e.spawn_t <= 0.0 and e.position.distance_to(p) < CLEAR_R:
			return true
	return false


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "dd_rule_intro", UI.GREEN)
	elif run.boss_cycle:
		_say("legend", "dd_rule_legend", UI.GOLD)


func update(delta: float) -> void:
	_t += delta
	if not is_instance_valid(run.player):
		return
	var pp: Vector2 = run.player.position
	for i in pts.size():
		if not _open(i):
			continue
		var inside := pp.distance_to(pts[i]) < POST_R
		if inside and not _enemy_near(pts[i]):
			prog[i] = float(prog[i]) + delta
			if prog[i] >= SURVEY_T:
				prog[i] = SURVEY_T
				done_n += 1
				run.player.hp = minf(run.player.max_hp, run.player.hp + HEAL)
				run._float_text(pts[i] + Vector2(0, -70), _s(NAMES[i]), UI.GOLD)
				run._particle(pts[i], Color(CLOTH, 0.9), 12)
				Sfx.play("coin", 0.9, 1.1)
				_say("p%d" % i, KEYS[i], UI.GOLD)
				if done_n >= pts.size():
					_say("all", "dd_rule_all", UI.GREEN)
		elif inside:
			_say("blocked", "dd_rule_blocked", UI.RED)


func hurt_mul(_dmg: float, _src) -> float:
	return 1.0 - DMG_CUT * done_n


func bot_goal() -> Vector2:
	for i in pts.size():
		if _open(i):
			return pts[i]
	return Vector2.INF


func hud_text() -> String:
	return _s("dd_rule_hud") % [done_n, pts.size()]


func hud_icon() -> String:
	return "flag"


func hud_ratio() -> float:
	return float(done_n) / float(maxi(pts.size(), 1))


func draw_world(c: Node2D) -> void:
	for i in pts.size():
		var p: Vector2 = pts[i]
		var fin: bool = prog[i] >= SURVEY_T
		var opened: bool = i <= run.cycle
		var a := 0.5 + 0.5 * sin(_t * 4.0)
		var col: Color = UI.GREEN if fin else (UI.GOLD if opened else Color(0.5, 0.5, 0.5))
		DrawKit.disc(c, p, POST_R, Color(col, 0.08 if fin or not opened else 0.14))
		DrawKit.circle_line(c, p, POST_R, Color(col, 0.35 if fin or not opened else 0.35 + 0.3 * a), 3.0, 36)
		# survey pole with a cloth flag
		DrawKit.line(c, p + Vector2(0, 18), p + Vector2(0, -44), INK, 6.0)
		DrawKit.line(c, p + Vector2(0, 18), p + Vector2(0, -44), Color("7a4a26"), 3.0)
		var flag := PackedVector2Array([p + Vector2(2, -44), p + Vector2(36, -34), p + Vector2(2, -22)])
		DrawKit.poly(c, flag, col if opened else Color(0.6, 0.6, 0.6, 0.7))
		DrawKit.pline(c, PackedVector2Array([flag[0], flag[1], flag[2], flag[0]]), INK, 2.0)


func draw_spot(o: Node2D) -> void:
	for i in pts.size():
		if not _open(i) or prog[i] <= 0.0:
			continue
		var p: Vector2 = pts[i]
		var w := 80.0
		var r := clampf(float(prog[i]) / SURVEY_T, 0.0, 1.0)
		var at := p + Vector2(-w * 0.5, -66.0)
		DrawKit.rect(o, Rect2(at - Vector2(2, 2), Vector2(w + 4, 14)), INK)
		DrawKit.rect(o, Rect2(at, Vector2(w * r, 10)), UI.GOLD)
