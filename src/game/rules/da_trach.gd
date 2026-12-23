extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
## Episode rule "da_trach" (ep06, Van Xuan 544 and Trieu Quang Phuc in the Da Trach marsh).
##
## The history lesson (docs/research/ep06_lynamde.md, codex c06_da_trach): the marsh had reed
## beds and water that made it hard for large armies to enter, and, according to many books, the
## troops hid by day and raided Liang camps by night in small boats. In the game:
## - the hero starts on a reed island (the base); enemies inside the island move slowly;
## - Liang supply camps stand in the open water. Raids work only at night: stand near a camp
##   until the ring fills and it burns. Each burned camp makes the Liang weaker (slower);
## - a raid alerts the Liang: for a few seconds they chase faster. Fall back to the island to
##   end the chase and rest ("strike and withdraw");
## - General Duong San only comes once enough camps have burned, or after a wait.
## The number and place of camps, the day/night length and all rates are GAME DESIGN, not history.
## Nothing legendary (the dragon claw, Chu Dong Tu) is used here.

const STR_PATH := "res://src/data/ui/rule_da_trach.json"
const ISLAND := Vector2(0.134, 0.5)          # fractions of the world (hero start is 300, WH/2)
const ISLAND_R := 170.0
const CAMPS := [[0.45, 0.38], [0.62, 0.66], [0.8, 0.4]]
const NEED := 2                              # burned camps before the general comes
const RAID_R := 115.0
const RAID_TIME := 2.4
const DAY := 9.0
const NIGHT := 13.0
const START_AT := 4.0                        # the clock starts 4 s into the day
const ALERT := 9.0
const SLOW_IN_MARSH := 0.55
const WEAK := 0.92                           # enemy speed multiplier per burned camp
const ALERT_FAST := 1.2
const NIGHT_HURT := 0.85
const REST_HEAL := 0.03                      # of max hp per second on the island
const WAIT_BOSS := 40.0

var run
var S: Dictionary = {}
var camps: Array = []                        # {p, prog, burned, t}
var island := Vector2.ZERO
var burned := 0
var alert := 0.0
var boss_wait := 0.0
var _clock := START_AT
var _night := false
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
	island = ISLAND * ws
	for q in CAMPS:
		camps.append({"p": Vector2(float(q[0]), float(q[1])) * ws, "prog": 0.0, "burned": false, "t": randf() * 6.0})


func _say(id: String, text: String, col: Color) -> void:
	if _said.has(id) or not Fx.main:
		return
	_said[id] = true
	Fx.main.toast(text, col)


func _in_island(p: Vector2, extra := 0.0) -> bool:
	return p.distance_to(island) < ISLAND_R + extra


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", _s("dt_intro"), UI.GREEN)
	elif run.boss_cycle and burned < NEED:
		_say("wait", _s("dt_wait"), UI.GOLD)


func update(delta: float) -> void:
	_t += delta
	_clock = fmod(_clock + delta, DAY + NIGHT)
	var was_night := _night
	_night = _clock >= DAY
	if _night != was_night:
		_say("night" if _night else "day", _s("dt_night" if _night else "dt_day"), UI.GOLD)
	var pp: Vector2 = run.player.position
	# raids: only at night, hero near an unburned camp
	for c in camps:
		c["t"] = float(c["t"]) + delta
		if c["burned"]:
			continue
		if _night and pp.distance_to(c["p"]) < RAID_R:
			c["prog"] = float(c["prog"]) + delta / RAID_TIME
			if float(c["prog"]) >= 1.0:
				_burn(c)
		else:
			c["prog"] = maxf(0.0, float(c["prog"]) - delta * (0.15 if _night else 0.4))
	# strike and withdraw
	if alert > 0.0:
		if _in_island(pp):
			alert = 0.0
			_say("safe", _s("dt_safe"), UI.GREEN)
		else:
			alert = maxf(0.0, alert - delta)
	if _in_island(pp) and is_instance_valid(run.player) and run.player.hp < run.player.max_hp:
		run.player.hp = minf(run.player.max_hp, run.player.hp + run.player.max_hp * REST_HEAL * delta)
	# the general waits for the Liang supply problems
	if run.boss_cycle and not run.boss_spawned and burned < NEED:
		boss_wait += delta
		if boss_wait < WAIT_BOSS:
			run.spawn_timer = maxf(run.spawn_timer, 0.4)


func _burn(c: Dictionary) -> void:
	c["burned"] = true
	c["prog"] = 1.0
	burned += 1
	alert = ALERT
	var p: Vector2 = c["p"]
	run._particle(p, Color("e8782a"), 22)
	run._particle(p, UI.GOLD, 10)
	Sfx.play("horn", 0.9, 1.1)
	run._float_text(p + Vector2(0, -80), _s("dt_raided"), UI.GOLD)
	_say("lesson", _s("dt_lesson"), UI.GREEN)
	if burned >= NEED:
		_say("enough", _s("dt_enough"), UI.GOLD)
	elif not _in_island(run.player.position):
		_say("retreat", _s("dt_retreat"), UI.RED)
	if run.bot:
		print("BOT da_trach burned=%d t=%.1f" % [burned, run.time_total])


func enemy_speed_mul(e) -> float:
	var m := pow(WEAK, float(burned))
	if alert > 0.0:
		m *= ALERT_FAST
	if _in_island(e.position, 30.0):
		m *= SLOW_IN_MARSH
	return m


func hurt_mul(_dmg: float, _src) -> float:
	return NIGHT_HURT if _night else 1.0


func bot_goal() -> Vector2:
	if alert > 0.0 and not _in_island(run.player.position, -40.0):
		return island
	var best := Vector2.INF
	var bd := 1e9
	for c in camps:
		if c["burned"]:
			continue
		var d: float = (c["p"] as Vector2).distance_to(run.player.position)
		if d < bd:
			bd = d
			best = c["p"]
	if best != Vector2.INF:
		return best
	return Vector2.INF


func hud_text() -> String:
	var line := _s("dt_hud") % [CAMPS.size() - burned, CAMPS.size()]
	if alert > 0.0:
		line += "\n" + _s("dt_hud_alert") % int(ceilf(alert))
	else:
		line += "\n" + _s("dt_hud_night" if _night else "dt_hud_day")
	if run.boss_cycle and burned < NEED:
		line += "\n" + _s("dt_hud_need") % NEED
	elif burned >= NEED:
		line += "\n" + _s("dt_hud_ok")
	return line


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	_draw_island(c)
	for cp in camps:
		_draw_camp(c, cp)


func _draw_island(c: Node2D) -> void:
	var p := island
	var k := 0.5 + 0.5 * sin(_t * 1.5)
	DrawKit.disc(c, p, ISLAND_R, Color(0.24, 0.33, 0.16, 0.38))
	DrawKit.circle_line(c, p, ISLAND_R, Color(UI.GREEN, 0.3 + 0.15 * k), 4.0, 48)
	for i in 22:
		var a := float(i) * 2.399
		var r := ISLAND_R * (0.25 + 0.7 * fmod(float(i) * 0.37, 1.0))
		var q := p + Vector2(cos(a), sin(a)) * r
		var sway := sin(_t * 1.8 + float(i)) * 5.0
		c.draw_line(q, q + Vector2(sway, -30.0 - float(i % 4) * 6.0), Color("a39a4a"), 3.0)
		c.draw_line(q + Vector2(0.0, -26.0), q + Vector2(sway * 1.2, -42.0), Color("f1e4bc"), 5.0)


func _draw_camp(c: Node2D, cp: Dictionary) -> void:
	var p: Vector2 = cp["p"]
	var t: float = float(cp["t"])
	if cp["burned"]:
		DrawKit.disc(c, p, 46.0, Color(0.1, 0.07, 0.05, 0.35))
		for i in 3:
			var fl := 10.0 + 8.0 * sin(t * 7.0 + float(i) * 2.0)
			DrawKit.disc(c, p + Vector2(-18.0 + 18.0 * i, -6.0), fl, Color(0.9, 0.4, 0.1, 0.5))
		return
	var pr := float(cp["prog"])
	var pulse := 0.5 + 0.5 * sin(t * 4.0)
	var ring := Color(UI.GOLD, 0.3 + 0.3 * pulse) if _night else Color(0.55, 0.55, 0.55, 0.35)
	DrawKit.disc(c, p, RAID_R, Color(ring, 0.06))
	DrawKit.circle_line(c, p, RAID_R, ring, 4.0, 40)
	if pr > 0.0:
		c.draw_arc(p, RAID_R - 8.0, -PI * 0.5, -PI * 0.5 + TAU * pr, 40, UI.RED, 7.0)
	# tent and supply sacks
	var tent := PackedVector2Array([p + Vector2(-34, 14), p + Vector2(0, -34), p + Vector2(34, 14)])
	c.draw_colored_polygon(tent, Color("c7a96a"))
	var edge := tent.duplicate()
	edge.append(edge[0])
	c.draw_polyline(edge, UI.INK, 2.5)
	for i in 3:
		var q := p + Vector2(-44.0 + 20.0 * i, 30.0)
		DrawKit.disc(c, q, 11.0, UI.INK)
		DrawKit.disc(c, q, 8.5, Color("d9b774"))
	c.draw_line(p + Vector2(40, 14), p + Vector2(40, -40), UI.INK, 4.0)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(40, -40), p + Vector2(66, -32), p + Vector2(40, -22)]), Color("2d5aa0"))


func draw_overlay(o: Node2D) -> void:
	if not _night:
		return
	var low := bool(Save.get_v("low_fx", false))
	var view := Rect2(Vector2.ZERO, Vector2(run.W, run.H))
	if run.cam:
		view = Rect2(run.cam.get_screen_center_position() - Vector2(run.W, run.H) * 0.5, Vector2(run.W, run.H))
	o.draw_rect(view.grow(20.0), Color(0.04, 0.07, 0.2, 0.2 if low else 0.27))
	# small moon, bottom-left of the view
	var m := view.position + Vector2(46.0, view.size.y - 150.0)
	DrawKit.disc(o, m, 15.0, Color("f1e4bc"))
	DrawKit.disc(o, m + Vector2(7.0, -4.0), 13.0, Color(0.04, 0.07, 0.2, 0.9))
