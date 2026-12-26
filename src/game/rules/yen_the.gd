extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "yen_the" (ep23a, the Yen The uprising, c. 1884-1913).
##
## What the sources say (docs/research/ep23a_yenthe.md, codex c23a_dacdiem): the fighters relied on
## the wooded hills of Yen The, built defences and dug ditches, struck by surprise and withdrew,
## which let a small force hold out for about 30 years. The number and place of woods and the
## numbers below are GAME DESIGN, not history; the sweep and the base battle are not a real battle.
## In the game:
## - three wooded hills: the hero takes less damage inside (hide and strike), and enemies pushing
##   through the trees move slower;
## - the base (where the hero starts): stand in its ring for a moment to dig a ditch; for a while
##   enemies crossing the ring are slowed. The ditch must be dug again after it wears off.

const STR_PATH := "res://src/data/ui/rule_yen_the.json"
const WOODS := [[0.34, 0.26], [0.4, 0.76], [0.64, 0.5]]   # fractions of the world
const WOOD_R := 170.0
const WOOD_HURT := 0.6                  # damage multiplier to the hero inside a wood
const WOOD_SLOW := 0.75                 # enemy speed multiplier inside a wood
const BASE_R := 210.0
const DIG_R := 130.0
const DIG_TIME := 2.0
const DITCH_TIME := 25.0
const DITCH_SLOW := 0.55
const INK := UI.INK

var run
var S: Dictionary = {}
var woods: Array = []
var base := Vector2.ZERO
var dig := 0.0
var ditch := 0.0                        # seconds of ditch left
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
	var ws := Vector2(run.WW, run.WH)
	for q in WOODS:
		woods.append(Vector2(float(q[0]), float(q[1])) * ws)
	base = run.player.position if run.player else Vector2(300.0, ws.y * 0.5)


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Say.tell(run, key, col)


func _in_wood(p: Vector2) -> bool:
	for w in woods:
		if p.distance_to(w) < WOOD_R:
			return true
	return false


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "yt_intro", UI.GREEN)
	elif run.boss_cycle:
		_say("boss", "yt_boss", UI.GOLD)


func hurt_mul(_dmg: float, _src) -> float:
	if run.player != null and _in_wood(run.player.position):
		_say("wood", "yt_wood", UI.GREEN)
		return WOOD_HURT
	return 1.0


func enemy_speed_mul(e) -> float:
	var m := 1.0
	if _in_wood(e.position):
		m *= WOOD_SLOW
	if ditch > 0.0 and (e.position as Vector2).distance_to(base) < BASE_R:
		m *= DITCH_SLOW
	return m


func update(delta: float) -> void:
	_t += delta
	if run.tut >= 0 or run.player == null:
		return
	var pp: Vector2 = run.player.position
	if ditch > 0.0:
		ditch = maxf(ditch - delta, 0.0)
		if ditch <= 0.0:
			_say("worn", "yt_worn", UI.INK)
	elif pp.distance_to(base) < DIG_R:
		dig = minf(dig + delta, DIG_TIME)
		if dig >= DIG_TIME:
			dig = 0.0
			ditch = DITCH_TIME
			run._particle(base, Color(0.62, 0.42, 0.2, 1.0), 18)
			Sfx.play("good")
			_say("ditch", "yt_ditch", UI.GREEN)
			if run.bot:
				print("BOT yen_the ditch dug t=%.1f" % run.time_total)
	else:
		dig = maxf(dig - delta * 0.5, 0.0)


## test bot: dig the ditch when it is not active, otherwise hold the wood nearest to the enemies
func bot_goal() -> Vector2:
	if ditch <= 0.0:
		return base
	var best := Vector2.INF
	var bd := 1.0e9
	for w in woods:
		var d: float = (w as Vector2).distance_to(base)
		if d < bd:
			bd = d
			best = w
	return best


func hud_text() -> String:
	var st := _s("yt_state_none")
	if ditch > 0.0:
		st = _s("yt_state_on") % int(ceil(ditch))
	elif dig > 0.0:
		st = _s("yt_state_dig")
	return _s("yt_hud") % st


func hud_icon() -> String:
	return "shield"


func hud_ratio() -> float:
	return clampf(ditch / DITCH_TIME, 0.0, 1.0)


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	for w in woods:
		DrawKit.disc(c, w, WOOD_R, Color(0.1, 0.35, 0.12, 0.22))
		DrawKit.circle_line(c, w, WOOD_R, Color(0.15, 0.5, 0.2, 0.6), 4.0, 48)
		for k in 5:
			var a := TAU * float(k) / 5.0 + 0.4
			_tree(c, w + Vector2(cos(a), sin(a)) * (WOOD_R * 0.45))
		_tree(c, w)
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	if ditch > 0.0:
		DrawKit.circle_line(c, base, BASE_R, Color(0.5, 0.33, 0.16, 0.9), 12.0, 64)
		DrawKit.circle_line(c, base, BASE_R, Color(UI.GOLD, 0.4 + 0.3 * pulse), 3.0, 64)
	else:
		DrawKit.circle_line(c, base, DIG_R, Color(UI.PAPER, 0.3 + 0.3 * pulse), 4.0, 48)
		if dig > 0.0:
			DrawKit.arc(c, base, DIG_R - 12.0, -PI * 0.5, -PI * 0.5 + TAU * dig / DIG_TIME, 40, UI.GREEN, 8.0)
	var f: Font = UI.FONT_STRONG
	var title := _s("yt_base")
	var at := base + Vector2(-150, DIG_R + 34)
	c.draw_string_outline(f, at, title, HORIZONTAL_ALIGNMENT_CENTER, 300.0, 22, 7, INK)
	c.draw_string(f, at, title, HORIZONTAL_ALIGNMENT_CENTER, 300.0, 22, UI.PAPER)


func _tree(c: Node2D, p: Vector2) -> void:
	DrawKit.line(c, p + Vector2(0, 18), p + Vector2(0, -4), INK, 8.0)
	DrawKit.disc(c, p + Vector2(0, -22), 24.0, INK)
	DrawKit.disc(c, p + Vector2(0, -22), 20.0, Color("2f7a3a"))


func draw_near(o: Node2D) -> void:
	if run.player == null or ditch > 0.0:
		return
	var pp: Vector2 = run.player.position
	if pp.distance_to(base) > DIG_R * 1.6:
		var dir: Vector2 = (base - pp).normalized()
		var b: Vector2 = pp + dir * 78.0
		var tri := PackedVector2Array([b + dir * 22.0, b + dir.orthogonal() * 13.0, b - dir.orthogonal() * 13.0])
		DrawKit.poly(o, tri, Color(UI.GOLD, 0.9))
		DrawKit.pline(o, PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), INK, 2.5)
