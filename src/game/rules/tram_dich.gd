extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "tram_dich" (ep21b, the Nguyen north-south official road).
##
## What the sources say (docs/research/ep21b_nhanguyen1802.md, codex c21b_thienly): the court
## repaired and extended the north-south official road; post stations along it carried state
## papers by horse or by runner. The number and place of stations in the game are GAME DESIGN,
## not history; the bandit chief and the survey party are fiction.
## In the game: three post stations stand along the road. Stand at a station for a moment to open
## it ("relay"). An opened station sends one helper, gives the hero some health once, and then
## keeps a small healing aura around it. Opening all three shows how a chain of stations works.

const STR_PATH := "res://src/data/ui/rule_tram_dich.json"
const STATIONS := [[0.3, 0.32], [0.5, 0.68], [0.72, 0.38]]   # fractions of the world
const OPEN_R := 110.0
const OPEN_TIME := 1.5
const AURA_R := 170.0
const AURA_HEAL := 0.012          # of max hp per second inside an opened station's aura
const OPEN_HEAL := 0.2            # of max hp once, when a station opens
const MAX_HELPERS := 3
const INK := UI.INK

var run
var S: Dictionary = {}
var st: Array = []                # {p, prog, open}
var opened := 0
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
	for q in STATIONS:
		st.append({"p": Vector2(float(q[0]), float(q[1])) * ws, "prog": 0.0, "open": false})


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Say.tell(run, key, col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "tdi_intro", UI.GREEN)
	elif run.boss_cycle:
		_say("boss", "tdi_boss", UI.GOLD)


func update(delta: float) -> void:
	_t += delta
	if run.tut >= 0 or run.player == null:
		return
	var pp: Vector2 = run.player.position
	for s in st:
		if s["open"]:
			if pp.distance_to(s["p"]) < AURA_R and run.player.hp < run.player.max_hp:
				run.player.hp = minf(run.player.max_hp, run.player.hp + run.player.max_hp * AURA_HEAL * delta)
		elif pp.distance_to(s["p"]) < OPEN_R:
			s["prog"] = minf(float(s["prog"]) + delta, OPEN_TIME)
			if float(s["prog"]) >= OPEN_TIME:
				_open(s)
		else:
			s["prog"] = maxf(float(s["prog"]) - delta * 0.5, 0.0)


func _open(s: Dictionary) -> void:
	s["open"] = true
	opened += 1
	var p: Vector2 = s["p"]
	run.player.hp = minf(run.player.max_hp, run.player.hp + run.player.max_hp * OPEN_HEAL)
	run._particle(p, Color(1.0, 0.85, 0.3, 1.0), 16)
	Sfx.play("good")
	_say("lesson", "tdi_lesson", UI.GREEN)
	if opened >= st.size():
		_say("all", "tdi_all", UI.GOLD)
	if run.army and run.army.has_method("_spawn_ally") and opened <= MAX_HELPERS:
		run.army._spawn_ally(str(run.army._most_missing_type()), p + Vector2(randf_range(-40.0, 40.0), randf_range(-40.0, 40.0)))
	if run.bot:
		print("BOT tram_dich opened=%d t=%.1f" % [opened, run.time_total])


## test bot: walk to the nearest station that is not open yet
func bot_goal() -> Vector2:
	if run.player == null:
		return Vector2.INF
	var best := Vector2.INF
	var bd := 1.0e9
	for s in st:
		if s["open"]:
			continue
		var d: float = (s["p"] as Vector2).distance_to(run.player.position)
		if d < bd:
			bd = d
			best = s["p"]
	return best


func hud_text() -> String:
	return _s("tdi_hud") % [opened, st.size()]


func hud_icon() -> String:
	return "flag"


func hud_ratio() -> float:
	return float(opened) / float(maxi(st.size(), 1))


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	for s in st:
		var p: Vector2 = s["p"]
		var on: bool = s["open"]
		var pulse := 0.5 + 0.5 * sin(_t * 4.0)
		if on:
			DrawKit.disc(c, p, AURA_R, Color(UI.GREEN, 0.12))
			DrawKit.circle_line(c, p, AURA_R, Color(UI.GREEN, 0.4 + 0.2 * pulse), 4.0, 48)
		else:
			DrawKit.circle_line(c, p, OPEN_R, Color(UI.PAPER, 0.35 + 0.3 * pulse), 4.0, 48)
			if float(s["prog"]) > 0.0:
				DrawKit.arc(c, p, OPEN_R - 12.0, -PI * 0.5, -PI * 0.5 + TAU * float(s["prog"]) / OPEN_TIME, 40, UI.GREEN, 8.0)
		_station(c, p, on)


func _station(c: Node2D, p: Vector2, on: bool) -> void:
	# a small post house with a flag
	DrawKit.rect(c, Rect2(p + Vector2(-38, -10), Vector2(76, 40)), INK, true)
	DrawKit.rect(c, Rect2(p + Vector2(-34, -6), Vector2(68, 32)), Color("a8743c"), true)
	var roof := PackedVector2Array([p + Vector2(-48, -8), p + Vector2(48, -8), p + Vector2(0, -42)])
	DrawKit.poly(c, roof, Color("5a3a1e"))
	DrawKit.pline(c, PackedVector2Array([roof[0], roof[1], roof[2], roof[0]]), INK, 3.0)
	DrawKit.line(c, p + Vector2(46, 30), p + Vector2(46, -50), INK, 6.0)
	var top := p + Vector2(46, -50)
	var wave := sin(_t * 5.0 + p.x) * 4.0
	var cloth := PackedVector2Array([top, top + Vector2(34, 7 + wave), top + Vector2(0, 22)])
	DrawKit.poly(c, cloth, UI.GREEN if on else UI.RED)
	DrawKit.pline(c, PackedVector2Array([cloth[0], cloth[1], cloth[2], cloth[0]]), INK, 2.0)
	var title := _s("tdi_name")
	var f: Font = UI.FONT_STRONG
	var at := p + Vector2(-150, 62)
	c.draw_string_outline(f, at, title, HORIZONTAL_ALIGNMENT_CENTER, 300.0, 22, 7, INK)
	c.draw_string(f, at, title, HORIZONTAL_ALIGNMENT_CENTER, 300.0, 22, UI.PAPER)


func draw_near(o: Node2D) -> void:
	if run.player == null:
		return
	var g := bot_goal()
	if g == Vector2.INF:
		return
	var pp: Vector2 = run.player.position
	if pp.distance_to(g) > OPEN_R * 1.6:
		var dir: Vector2 = (g - pp).normalized()
		var base: Vector2 = pp + dir * 78.0
		var tri := PackedVector2Array([base + dir * 22.0, base + dir.orthogonal() * 13.0, base - dir.orthogonal() * 13.0])
		DrawKit.poly(o, tri, Color(UI.GOLD, 0.9))
		DrawKit.pline(o, PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), INK, 2.5)
