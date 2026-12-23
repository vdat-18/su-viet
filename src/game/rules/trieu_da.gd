extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
## Episode rule "trieu_da" (ep03, Trieu Da and Nam Viet): border tension, force versus diplomacy.
##
## What the sources say (docs/research/ep03_trieuda.md, codex c03_*): relations between Nam Viet
## and Han swung between tense and calm. 196 BCE the Han envoy Lu Jia won Trieu Da's nominal
## submission; after Empress Lu's embargo he declared himself emperor and attacked Changsha; in
## 179 BCE, under Emperor Wen, he submitted again. Whether Trieu Da was a Vietnamese ruler or a
## foreign conqueror is read differently by historians. The vanguard commander is fiction.
## Not used (no source in the repo): the hostage-prince story.
## GAME DESIGN, NOT HISTORY: a tension meter 0..100. Each kill raises it; standing at the envoy
## post lowers it. When tense, enemies are faster and hit harder; when calm they are slower.
## All numbers are game rules.

const STR_PATH := "res://src/data/ui/rule_trieu_da.json"
const POST_FRAC := Vector2(0.16, 0.5)
const POST_R := 110.0
const START := 35.0
const KILL_UP := 3.0
const POST_DOWN := 9.0          # per second at the post
const DRIFT_DOWN := 0.4         # per second away from the post
const TENSE_ON := 70.0
const TENSE_OFF := 45.0
const CALM_ON := 20.0
const CALM_OFF := 30.0
const TENSE_SPEED := 1.12
const TENSE_HURT := 1.15
const CALM_SPEED := 0.9
const BOT_GO := 70.0
const BOT_LEAVE := 40.0
const INK := UI.INK

var run
var S: Dictionary = {}
var tension := START
var state := "mid"
var post := Vector2.ZERO
var at_post := false
var _t := 0.0
var _bot_stay := false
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
	post = Vector2(run.WW, run.WH) * POST_FRAC


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Fx.main.toast(_s(key), col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "tdd_rule_intro", UI.GREEN)
	elif run.boss_cycle:
		_say("boss", "tdd_rule_boss", UI.GOLD)


func on_kill(e, _from_ally: bool) -> void:
	if e == null:
		return
	if e.is_boss:
		if not run.bot and Fx.main:
			get_tree().create_timer(2.5, false).timeout.connect(func():
				if is_inside_tree() and Fx.main:
					Fx.main.toast(_s("tdd_rule_boss_dead"), UI.GOLD))
		return
	tension = minf(tension + KILL_UP, 100.0)


func update(delta: float) -> void:
	_t += delta
	if run.tut >= 0 or run.player == null:
		return
	at_post = (run.player.position as Vector2).distance_to(post) < POST_R
	if at_post:
		tension = maxf(tension - POST_DOWN * delta, 0.0)
	else:
		tension = maxf(tension - DRIFT_DOWN * delta, 0.0)
	match state:
		"mid":
			if tension >= TENSE_ON:
				state = "tense"
				_say("tense", "tdd_rule_tense", UI.RED)
			elif tension <= CALM_ON:
				state = "calm"
				_say("calm", "tdd_rule_calm", UI.GREEN)
		"tense":
			if tension <= TENSE_OFF:
				state = "mid"
		"calm":
			if tension >= CALM_OFF:
				state = "mid"


func enemy_speed_mul(_e) -> float:
	match state:
		"tense":
			return TENSE_SPEED
		"calm":
			return CALM_SPEED
	return 1.0


func hurt_mul(_dmg: float, _src) -> float:
	return TENSE_HURT if state == "tense" else 1.0


## test bot: walk to the post when tension is high and stay until it is low
func bot_goal() -> Vector2:
	if tension >= BOT_GO:
		_bot_stay = true
	elif tension <= BOT_LEAVE:
		_bot_stay = false
	return post if _bot_stay else Vector2.INF


func hud_text() -> String:
	var k := "tdd_rule_s_tense" if state == "tense" else ("tdd_rule_s_calm" if state == "calm" else "tdd_rule_s_mid")
	return _s("tdd_rule_hud") % [int(tension), _s(k)]


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	var ring := Color(UI.GREEN, 0.7) if at_post else Color(UI.PAPER, 0.35 + 0.3 * pulse)
	DrawKit.disc(c, post, POST_R, Color(UI.GREEN, 0.14 if at_post else 0.06))
	DrawKit.circle_line(c, post, POST_R, ring, 4.0, 48)
	var tent := PackedVector2Array([post + Vector2(-46, 26), post + Vector2(0, -34), post + Vector2(46, 26)])
	c.draw_colored_polygon(tent, Color("c9b27a"))
	c.draw_polyline(PackedVector2Array([tent[0], tent[1], tent[2], tent[0]]), INK, 3.0)
	var top := post + Vector2(0, -34)
	c.draw_line(top, top + Vector2(0, -34), INK, 5.0)
	var wave := sin(_t * 5.0) * 4.0
	var cloth := PackedVector2Array([top + Vector2(0, -34), top + Vector2(30, -28 + wave), top + Vector2(0, -20)])
	c.draw_colored_polygon(cloth, UI.GREEN)
	c.draw_polyline(PackedVector2Array([cloth[0], cloth[1], cloth[2], cloth[0]]), INK, 2.0)
	var f: Font = UI.FONT_STRONG
	var title := _s("tdd_rule_post")
	var at := post + Vector2(-150, 62)
	c.draw_string_outline(f, at, title, HORIZONTAL_ALIGNMENT_CENTER, 300.0, 24, 7, INK)
	c.draw_string(f, at, title, HORIZONTAL_ALIGNMENT_CENTER, 300.0, 24, UI.PAPER)


func draw_overlay(o: Node2D) -> void:
	if run.player == null:
		return
	var pp: Vector2 = run.player.position
	var w := 90.0
	var base := pp + Vector2(-w * 0.5, -70.0)
	var frac := clampf(tension / 100.0, 0.0, 1.0)
	var col := UI.GREEN if state == "calm" else (UI.RED if state == "tense" else UI.GOLD)
	o.draw_rect(Rect2(base - Vector2(2, 2), Vector2(w + 4, 12)), INK)
	o.draw_rect(Rect2(base, Vector2(w, 8)), Color(UI.PAPER, 0.9))
	o.draw_rect(Rect2(base, Vector2(w * frac, 8)), col)
	if tension >= 50.0 and pp.distance_to(post) > POST_R * 1.6:
		var dir: Vector2 = (post - pp).normalized()
		var b: Vector2 = pp + dir * 78.0
		var tri := PackedVector2Array([b + dir * 22.0, b + dir.orthogonal() * 13.0, b - dir.orthogonal() * 13.0])
		o.draw_colored_polygon(tri, Color(UI.GREEN, 0.9))
		o.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), INK, 2.5)
