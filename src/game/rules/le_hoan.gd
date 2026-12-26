extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
## Episode rule "le_hoan" (ep13, Le Hoan against the Song, 981): two routes, two fronts.
##
## What the sources say (docs/research/ep13_lehoan981.md, codex c13_routes / c13_bach_dang /
## c13_chi_lang / c13_hau_nhan_bao): the Song advanced by two routes, a fleet by water into the
## Bach Dang River and infantry by land; books describe the land route differently; Hou Renbao
## was killed but books differ on where (Chi Lang or Bach Dang); Chi Lang is a debated place;
## the Song-record story that Le Hoan feigned surrender is ONE source and is debated.
## So the game never says where the fighting was won. It only says: there were two routes.
## GAME DESIGN, NOT HISTORY: two fronts (river lane in the north, land lane in the south). Stand
## at a front's flag to prepare it: its ambush ground then wounds enemies inside it for a while
## and two allied soldiers come. Only one front is prepared at a time, so the player must choose.
## Enemies on the unprepared front push a little faster. All numbers are game rules.

const STR_PATH := "res://src/data/ui/rule_le_hoan.json"
const FRONTS := [Vector2(0.46, 0.3), Vector2(0.46, 0.74)]   # fractions of the world
const ENTRY_X := 40.0               # enemies enter this far beyond the right edge
const CAP_R := 120.0                # stand this close to prepare
const CAP_TIME := 1.5
const GROUND_R := 190.0             # ambush ground radius
const GROUND_TIME := 30.0
const TICK := 0.5
const TICK_DMG := 5.0
const BOSS_DMG_MUL := 0.5
const UNPREP_SPEED := 1.1
const MAX_EXTRA := 4
const INK := UI.INK

var run
var S: Dictionary = {}
var pts: Array = []
var cap: Array = [0.0, 0.0]
var left: Array = [0.0, 0.0]        # seconds of ambush ground left per front
var extra := 0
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
	for q in FRONTS:
		pts.append((q as Vector2) * ws)


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Fx.main.toast(_s(key), col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "lh_intro", UI.GREEN)
	elif run.boss_cycle:
		_say("boss", "lh_boss", UI.GOLD)


func on_kill(e, _from_ally: bool) -> void:
	if e != null and e.is_boss and not run.bot and Fx.main:
		get_tree().create_timer(2.5, false).timeout.connect(func():
			if is_inside_tree() and Fx.main:
				Fx.main.toast(_s("lh_boss_dead"), UI.GOLD))


func entry_point() -> Vector2:
	var i := randi() % 2
	var p: Vector2 = pts[i]
	return Vector2(run.WW + ENTRY_X, p.y + randf_range(-70.0, 70.0))


func _front_of(p: Vector2) -> int:
	return 0 if p.y < run.WH * 0.5 else 1


func _prepared() -> int:
	for i in 2:
		if float(left[i]) > 0.0:
			return i
	return -1


func enemy_speed_mul(e) -> float:
	var pr := _prepared()
	if pr >= 0 and _front_of(e.position) != pr and e.position.x > run.WW * 0.5:
		return UNPREP_SPEED
	return 1.0


func update(delta: float) -> void:
	_t += delta
	if run.tut >= 0 or run.player == null:
		return
	var pp: Vector2 = run.player.position
	for i in 2:
		if float(left[i]) > 0.0:
			left[i] = maxf(float(left[i]) - delta, 0.0)
			if float(left[i]) <= 0.0 and not run.bot and Fx.main:
				Fx.main.toast(_s("lh_expired"), UI.INK)
		elif pp.distance_to(pts[i]) < CAP_R:
			cap[i] = minf(float(cap[i]) + delta, CAP_TIME)
			if float(cap[i]) >= CAP_TIME:
				_prepare(i)
		else:
			cap[i] = maxf(float(cap[i]) - delta * 0.5, 0.0)
	var pr := _prepared()
	if pr < 0:
		return
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	for e in run.enemies.duplicate():
		if not is_instance_valid(e) or e.hp <= 0.0:
			continue
		if (e.position as Vector2).distance_to(pts[pr]) < GROUND_R:
			run._damage_enemy(e, TICK_DMG * (BOSS_DMG_MUL if e.is_boss else 1.0), true)


func _prepare(i: int) -> void:
	# only one front at a time: preparing one ends the other
	left[1 - i] = 0.0
	cap[1 - i] = 0.0
	left[i] = GROUND_TIME
	cap[i] = 0.0
	_tick = 0.0
	run._particle(pts[i], Color(1.0, 0.85, 0.3, 1.0), 16)
	Sfx.play("good")
	_say("prep%d" % i, "lh_prep_river" if i == 0 else "lh_prep_land", UI.GREEN)
	if run.army and run.army.has_method("_spawn_ally"):
		for k in 2:
			if extra >= MAX_EXTRA:
				break
			extra += 1
			run.army._spawn_ally(str(run.army._most_missing_type()), (pts[i] as Vector2) + Vector2(randf_range(-40.0, 40.0), randf_range(-40.0, 40.0)))


## test bot: go to the front with more enemies when nothing is prepared, then stay in its ground
func bot_goal() -> Vector2:
	var pr := _prepared()
	if pr >= 0:
		return pts[pr]
	var n := [0, 0]
	for e in run.enemies:
		if is_instance_valid(e):
			n[_front_of(e.position)] += 1
	return pts[0 if int(n[0]) >= int(n[1]) else 1]


func hud_text() -> String:
	var lines: Array = [_s("lh_hud_title")]
	for i in 2:
		var st := _s("lh_state_idle")
		if float(left[i]) > 0.0:
			st = _s("lh_state_on") % int(ceil(float(left[i])))
		elif float(cap[i]) > 0.0:
			st = _s("lh_cap")
		lines.append(_s("lh_hud_front") % [_s("lh_name_river" if i == 0 else "lh_name_land"), st])
	return "\n".join(lines)


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	if pts.is_empty():
		return
	for i in 2:
		var p: Vector2 = pts[i]
		var on: bool = float(left[i]) > 0.0
		var pulse := 0.5 + 0.5 * sin(_t * 4.0)
		if on:
			DrawKit.disc(c, p, GROUND_R, Color(UI.GOLD, 0.16))
			DrawKit.circle_line(c, p, GROUND_R, Color(UI.GOLD, 0.55 + 0.3 * pulse), 5.0, 64)
		else:
			DrawKit.circle_line(c, p, CAP_R, Color(UI.PAPER, 0.35 + 0.3 * pulse), 4.0, 48)
			if float(cap[i]) > 0.0:
				DrawKit.arc(c, p, CAP_R - 12.0, -PI * 0.5, -PI * 0.5 + TAU * float(cap[i]) / CAP_TIME, 40, UI.GREEN, 8.0)
		if i == 0:
			_stakes(c, p)
		else:
			_fence(c, p)
		_flag(c, p, on)
		_label(c, p + Vector2(0, 66), _s("lh_name_river" if i == 0 else "lh_name_land"), UI.PAPER)


func draw_spot(o: Node2D) -> void:
	if pts.is_empty():
		return
	var pr := _prepared()
	if pr >= 0:
		var cp: Vector2 = pts[pr] + Vector2(0, -120)
		var frac := clampf(float(left[pr]) / GROUND_TIME, 0.0, 1.0)
		DrawKit.disc(o, cp, 26.0, Color(UI.PAPER, 0.92))
		DrawKit.arc(o, cp, 20.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 32, UI.GREEN.lerp(UI.RED, 1.0 - frac), 7.0)
		DrawKit.circle_line(o, cp, 26.0, INK, 3.0, 32)


## Nothing prepared: arrow to the nearest flag.
func draw_near(o: Node2D) -> void:
	if pts.is_empty() or run.player == null or _prepared() >= 0:
		return
	var pp: Vector2 = run.player.position
	var best := 0 if pp.distance_to(pts[0]) <= pp.distance_to(pts[1]) else 1
	if pp.distance_to(pts[best]) > CAP_R * 1.6:
		var dir: Vector2 = (pts[best] - pp).normalized()
		var base: Vector2 = pp + dir * 78.0
		var tri := PackedVector2Array([base + dir * 22.0, base + dir.orthogonal() * 13.0, base - dir.orthogonal() * 13.0])
		DrawKit.poly(o, tri, Color(UI.GOLD, 0.9))
		DrawKit.pline(o, PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), INK, 2.5)


func _stakes(c: Node2D, p: Vector2) -> void:
	# a few wooden stakes in the water (the river front)
	for k in 5:
		var q := p + Vector2(-80.0 + k * 40.0, 30.0 + (k % 2) * 14.0)
		DrawKit.line(c, q + Vector2(0, 16), q + Vector2(0, -22), INK, 8.0)
		DrawKit.line(c, q + Vector2(0, 16), q + Vector2(0, -22), Color("7a4a26"), 4.0)


func _fence(c: Node2D, p: Vector2) -> void:
	# a log barricade on the road (the land front)
	for k in 3:
		var y := 26.0 + k * 12.0
		DrawKit.line(c, p + Vector2(-90, y), p + Vector2(90, y), INK, 11.0)
		DrawKit.line(c, p + Vector2(-90, y), p + Vector2(90, y), Color("8a5a30"), 6.0)


func _flag(c: Node2D, p: Vector2, on: bool) -> void:
	DrawKit.line(c, p + Vector2(0, 14), p + Vector2(0, -60), INK, 9.0)
	DrawKit.line(c, p + Vector2(0, 14), p + Vector2(0, -60), Color("7a4a26"), 5.0)
	var top := p + Vector2(0, -60)
	var wave := sin(_t * 5.0 + p.y) * 4.0
	var cloth := PackedVector2Array([top, top + Vector2(46, 9 + wave), top + Vector2(0, 28)])
	DrawKit.poly(c, cloth, UI.GOLD if on else UI.RED)
	DrawKit.pline(c, PackedVector2Array([cloth[0], cloth[1], cloth[2], cloth[0]]), INK, 2.5)


func _label(c: Node2D, at: Vector2, title: String, col: Color) -> void:
	var w := 300.0
	var f: Font = UI.FONT_STRONG
	c.draw_string_outline(f, at + Vector2(-w * 0.5, 0), title, HORIZONTAL_ALIGNMENT_CENTER, w, 24, 7, INK)
	c.draw_string(f, at + Vector2(-w * 0.5, 0), title, HORIZONTAL_ALIGNMENT_CENTER, w, 24, col)
