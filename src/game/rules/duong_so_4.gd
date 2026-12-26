extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "duong_so_4" (ep24b, Route 4 and the Dong Khe strongpoint, Border Campaign 1950).
##
## What the sources say (docs/research/ep24b_khangchien1946.md, codex c24b_dongkhe / c24b_biengioi):
## Route 4 linked Cao Bang with Lang Son; after Dong Khe fell (18 Sept 1950) the French decided to
## leave Cao Bang, and the columns that retreated along Route 4 or came up it to meet them were
## stopped on the road (early October 1950). The posts, numbers and ranges below are GAME DESIGN,
## not a map or an account of the real battle.
## In the game: two roadblock posts stand on the road. Stand at a post for a moment to block the
## road there: for a while enemies near the post move slowly and take small damage. Both posts can
## be active at the same time, so cutting the road in two places pays off.

const STR_PATH := "res://src/data/ui/rule_duong_so_4.json"
const POSTS := [[0.36, 0.5], [0.66, 0.5]]   # fractions of the world, along the road
const CAP_R := 120.0
const CAP_TIME := 1.5
const BLOCK_R := 220.0
const BLOCK_TIME := 28.0
const TICK := 0.5
const TICK_DMG := 4.0
const BOSS_DMG_MUL := 0.5
const SLOW := 0.6
const INK := UI.INK

var run
var S: Dictionary = {}
var pts: Array = []
var cap: Array = [0.0, 0.0]
var left: Array = [0.0, 0.0]
var _tick := 0.0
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
	for q in POSTS:
		pts.append(Vector2(float(q[0]), float(q[1])) * ws)


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Say.tell(run, key, col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "d4_intro", UI.GREEN)
	elif run.boss_cycle:
		_say("boss", "d4_boss", UI.GOLD)


func _blocked(p: Vector2) -> bool:
	for i in 2:
		if float(left[i]) > 0.0 and p.distance_to(pts[i]) < BLOCK_R:
			return true
	return false


func enemy_speed_mul(e) -> float:
	return SLOW if _blocked(e.position) else 1.0


func update(delta: float) -> void:
	_t += delta
	if run.tut >= 0 or run.player == null:
		return
	var pp: Vector2 = run.player.position
	for i in 2:
		if float(left[i]) > 0.0:
			left[i] = maxf(float(left[i]) - delta, 0.0)
			if float(left[i]) <= 0.0:
				_say("expired", "d4_expired", UI.INK)  # once: the HUD counts the seconds
		elif pp.distance_to(pts[i]) < CAP_R:
			cap[i] = minf(float(cap[i]) + delta, CAP_TIME)
			if float(cap[i]) >= CAP_TIME:
				_block(i)
		else:
			cap[i] = maxf(float(cap[i]) - delta * 0.5, 0.0)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	for e in run.enemies.duplicate():
		if not is_instance_valid(e) or e.hp <= 0.0:
			continue
		if _blocked(e.position):
			run._damage_enemy(e, TICK_DMG * (BOSS_DMG_MUL if e.is_boss else 1.0), true)


func _block(i: int) -> void:
	left[i] = BLOCK_TIME
	cap[i] = 0.0
	run._particle(pts[i], Color(1.0, 0.85, 0.3, 1.0), 16)
	Sfx.play("good")
	_say("block", "d4_block", UI.GREEN)
	if run.bot:
		print("BOT duong_so_4 post %d blocked t=%.1f" % [i, run.time_total])


## test bot: go to a post that is not blocked (the nearer one), else stay at the one with time left
func bot_goal() -> Vector2:
	if run.player == null:
		return Vector2.INF
	var pp: Vector2 = run.player.position
	var best := -1
	var bd := 1.0e9
	for i in 2:
		if float(left[i]) > 0.0:
			continue
		var d: float = pp.distance_to(pts[i])
		if d < bd:
			bd = d
			best = i
	if best >= 0:
		return pts[best]
	return pts[0] if float(left[0]) >= float(left[1]) else pts[1]


func hud_text() -> String:
	var parts: Array = []
	for i in 2:
		var st := _s("d4_state_idle")
		if float(left[i]) > 0.0:
			st = _s("d4_state_on") % int(ceil(float(left[i])))
		elif float(cap[i]) > 0.0:
			st = _s("d4_cap")
		parts.append(st)
	return _s("d4_hud") % parts


func hud_icon() -> String:
	return "shield"


func hud_ratio() -> float:
	return maxf(float(left[0]), float(left[1])) / BLOCK_TIME


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	if pts.is_empty():
		return
	for i in 2:
		var p: Vector2 = pts[i]
		var on: bool = float(left[i]) > 0.0
		var pulse := 0.5 + 0.5 * sin(_t * 4.0)
		if on:
			DrawKit.disc(c, p, BLOCK_R, Color(UI.GOLD, 0.14))
			DrawKit.circle_line(c, p, BLOCK_R, Color(UI.GOLD, 0.5 + 0.3 * pulse), 5.0, 64)
		else:
			DrawKit.circle_line(c, p, CAP_R, Color(UI.PAPER, 0.35 + 0.3 * pulse), 4.0, 48)
			if float(cap[i]) > 0.0:
				DrawKit.arc(c, p, CAP_R - 12.0, -PI * 0.5, -PI * 0.5 + TAU * float(cap[i]) / CAP_TIME, 40, UI.GREEN, 8.0)
		# logs laid across the road
		for k in 3:
			var y := -30.0 + k * 22.0
			DrawKit.line(c, p + Vector2(-26, y), p + Vector2(26, y + 6), INK, 12.0)
			DrawKit.line(c, p + Vector2(-26, y), p + Vector2(26, y + 6), Color("8a5a30"), 7.0)
		var f: Font = UI.FONT_STRONG
		var title := _s("d4_name_w" if i == 0 else "d4_name_e")
		var at := p + Vector2(-150, 78)
		c.draw_string_outline(f, at, title, HORIZONTAL_ALIGNMENT_CENTER, 300.0, 22, 7, INK)
		c.draw_string(f, at, title, HORIZONTAL_ALIGNMENT_CENTER, 300.0, 22, UI.GOLD if on else UI.PAPER)


func draw_near(o: Node2D) -> void:
	if pts.is_empty() or run.player == null:
		return
	var g := bot_goal()
	if g == Vector2.INF:
		return
	var pp: Vector2 = run.player.position
	var unblocked := float(left[0]) <= 0.0 or float(left[1]) <= 0.0
	if unblocked and pp.distance_to(g) > CAP_R * 1.6:
		var dir: Vector2 = (g - pp).normalized()
		var b: Vector2 = pp + dir * 78.0
		var tri := PackedVector2Array([b + dir * 22.0, b + dir.orthogonal() * 13.0, b - dir.orthogonal() * 13.0])
		DrawKit.poly(o, tri, Color(UI.GOLD, 0.9))
		DrawKit.pline(o, PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), INK, 2.5)
