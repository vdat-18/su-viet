extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
## Episode rule "nghe_tinh" (ep23b, 1930-1931): call the villagers to the communal-house yard.
##
## What the sources say (docs/research/ep23b_1930.md, codex c23b_xoviet): from September 1930 the
## soviets of Nghe An and Ha Tinh ran many villages; they shared communal land, abolished several
## taxes (poll, market, ferry, salt), cancelled debts, opened Quoc ngu literacy classes (for example
## in the communal house at Quynh Doi) and formed self-defence teams; the movement was suppressed
## during 1931 and left lessons. How far it was party-organised or spontaneous is discussed.
## FICTION: the episode is a metaphor (a fire in a village yard, enemies are rain). The villagers
## who walk to the yard, and the fire, are invented. The game shows no fighting between people
## and no casualties; the only "danger" is rain scattering a group.
## GAME DESIGN, NOT HISTORY: three hamlets with a lantern. Stand at a ready lantern to send a group
## of villagers to the yard. If rain (an enemy) comes near the group it hurries back and the hamlet
## rests a while. Villagers who arrive stay in the yard: each one slowly mends the fire and shelters
## the hero a little. All numbers are game rules.

const STR_PATH := "res://src/data/ui/rule_nghe_tinh.json"
const HAMLETS := [Vector2(0.4, 0.17), Vector2(0.37, 0.5), Vector2(0.4, 0.83)]   # fractions of the world
const CALL_R := 90.0
const CALL_TIME := 1.4
const GROUP_N := 3
const WALK_SPEED := 85.0
const SCARE_R := 80.0
const REST_TIME := 12.0
const REFILL_TIME := 14.0           # a hamlet that delivered its group has new villagers after this
const MAX_CROWD := 12
const MEND_PER_HEAD := 0.6          # fire hp per second per villager in the yard
const SHELTER_PER_HEAD := 0.02      # less damage to the hero per villager (max 24 percent)
const INK := UI.INK

var run
var S: Dictionary = {}
var hamlets: Array = []             # {p, state, prog, timer}   state: ready / walking / rest
var groups: Array = []              # {pos, home}
var crowd := 0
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
	for q in HAMLETS:
		var p: Vector2 = (q as Vector2) * ws
		if run.terrain:
			p = run.terrain.push_out(p, 70.0)
		hamlets.append({"p": p, "state": "ready", "prog": 0.0, "timer": 0.0})


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Fx.main.toast(_s(key), col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "nt_rule_intro", UI.GREEN)
	elif run.boss_cycle:
		_say("boss", "nt_rule_boss", UI.GOLD)


func on_kill(e, _from_ally: bool) -> void:
	if e != null and e.is_boss and not run.bot and Fx.main:
		get_tree().create_timer(2.5, false).timeout.connect(func():
			if is_inside_tree() and Fx.main:
				Fx.main.toast(_s("nt_rule_end"), UI.GOLD))


func hurt_mul(_dmg: float, _src) -> float:
	return 1.0 - minf(float(crowd) * SHELTER_PER_HEAD, 0.24)


func _yard() -> Vector2:
	return run.target.position if run.target else Vector2(150.0, run.WH * 0.5)


func update(delta: float) -> void:
	_t += delta
	if run.tut >= 0 or run.player == null:
		return
	var pp: Vector2 = run.player.position
	for h in hamlets:
		match str(h["state"]):
			"ready":
				if pp.distance_to(h["p"]) < CALL_R:
					h["prog"] = minf(float(h["prog"]) + delta, CALL_TIME)
					if float(h["prog"]) >= CALL_TIME:
						_send(h)
				else:
					h["prog"] = maxf(float(h["prog"]) - delta * 0.5, 0.0)
			"rest":
				h["timer"] = float(h["timer"]) - delta
				if float(h["timer"]) <= 0.0:
					h["state"] = "ready"
					h["prog"] = 0.0
	_walk(delta)
	if crowd > 0 and run.target and run.target.hp > 0.0:
		run.target.hp = minf(run.target.max_hp, run.target.hp + MEND_PER_HEAD * crowd * delta)


func _send(h: Dictionary) -> void:
	h["state"] = "walking"
	h["prog"] = 0.0
	groups.append({"pos": h["p"], "home": h})
	Sfx.play("good")


func _walk(delta: float) -> void:
	var yard := _yard()
	var arrive: float = (run.target.radius if run.target else 60.0) + 30.0
	for g in groups.duplicate():
		var home: Dictionary = g["home"]
		var scared := false
		for e in run.enemies:
			if is_instance_valid(e) and e.hp > 0.0 and (e.position as Vector2).distance_to(g["pos"]) < SCARE_R:
				scared = true
				break
		if scared:
			groups.erase(g)
			home["state"] = "rest"
			home["timer"] = REST_TIME
			_say("scatter", "nt_rule_scatter", UI.PAPER)
			run._particle(g["pos"], Color(0.6, 0.75, 0.9, 1.0), 8)
			continue
		var d: Vector2 = yard - (g["pos"] as Vector2)
		if d.length() <= arrive:
			groups.erase(g)
			crowd = mini(crowd + GROUP_N, MAX_CROWD)
			home["state"] = "rest"
			home["timer"] = REFILL_TIME
			run._particle(yard, Color(1.0, 0.85, 0.3, 1.0), 12)
			run._float_text(yard + Vector2(0, -90), "+%d" % GROUP_N, UI.GREEN)
			_say("first", "nt_rule_first", UI.GREEN)
		else:
			g["pos"] = (g["pos"] as Vector2) + d.normalized() * WALK_SPEED * delta


## test bot: fetch the nearest ready hamlet while the yard is not full
func bot_goal() -> Vector2:
	if run.player == null or crowd >= MAX_CROWD:
		return Vector2.INF
	var best := Vector2.INF
	var bd := 1e9
	for h in hamlets:
		if str(h["state"]) != "ready":
			continue
		var d: float = (h["p"] as Vector2).distance_to(run.player.position)
		if d < bd:
			bd = d
			best = h["p"]
	return best


func hud_text() -> String:
	var ready := 0
	for h in hamlets:
		if str(h["state"]) == "ready":
			ready += 1
	return "\n".join([
		_s("nt_rule_hud_title"),
		_s("nt_rule_hud_crowd") % [crowd, MAX_CROWD],
		_s("nt_rule_hud_hamlets") % [ready, groups.size()]])


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	for h in hamlets:
		var p: Vector2 = h["p"]
		var st := str(h["state"])
		var pulse := 0.5 + 0.5 * sin(_t * 4.0 + p.y)
		_hut(c, p)
		_lantern(c, p + Vector2(46, 0), st == "ready")
		if st == "ready":
			DrawKit.circle_line(c, p, CALL_R, Color(UI.PAPER, 0.35 + 0.3 * pulse), 4.0, 40)
			if float(h["prog"]) > 0.0:
				DrawKit.arc(c, p, CALL_R - 12.0, -PI * 0.5, -PI * 0.5 + TAU * float(h["prog"]) / CALL_TIME, 36, UI.GREEN, 8.0)
		_label(c, p + Vector2(0, 74), _s("nt_rule_hamlet"), UI.PAPER if st == "ready" else Color(UI.PAPER, 0.5))
	for g in groups:
		var gp: Vector2 = g["pos"]
		for k in GROUP_N:
			_person(c, gp + Vector2(-16.0 + k * 16.0, sin(_t * 8.0 + k) * 3.0 + (k % 2) * 8.0))
	# the villagers already in the yard sit in a ring around the fire
	var y := _yard()
	var ring: float = (run.target.radius if run.target else 60.0) + 22.0
	for k in crowd:
		var a := TAU * float(k) / float(MAX_CROWD) + 0.3
		_person(c, y + Vector2(cos(a), sin(a)) * ring)


func draw_near(o: Node2D) -> void:
	if run.player == null:
		return
	var pp: Vector2 = run.player.position
	var g := bot_goal()
	if g == Vector2.INF or pp.distance_to(g) < CALL_R * 1.6:
		return
	var dir: Vector2 = (g - pp).normalized()
	var base: Vector2 = pp + dir * 78.0
	var tri := PackedVector2Array([base + dir * 20.0, base + dir.orthogonal() * 12.0, base - dir.orthogonal() * 12.0])
	DrawKit.poly(o, tri, Color(UI.GREEN, 0.85))
	DrawKit.pline(o, PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), INK, 2.5)


func _person(c: Node2D, q: Vector2) -> void:
	DrawKit.disc(c, q, 8.5, INK)
	DrawKit.disc(c, q, 6.0, Color("d9b26f"))
	DrawKit.disc(c, q + Vector2(0, -10), 4.5, Color("8a5a30"))


func _hut(c: Node2D, p: Vector2) -> void:
	DrawKit.rect(c, Rect2(p + Vector2(-30, -6), Vector2(60, 36)), INK)
	DrawKit.rect(c, Rect2(p + Vector2(-26, -2), Vector2(52, 28)), Color("c8a46a"))
	var roof := PackedVector2Array([p + Vector2(-40, -4), p + Vector2(0, -38), p + Vector2(40, -4)])
	DrawKit.poly(c, roof, Color("8a5a30"))
	DrawKit.pline(c, PackedVector2Array([roof[0], roof[1], roof[2], roof[0]]), INK, 3.0)


func _lantern(c: Node2D, p: Vector2, on: bool) -> void:
	DrawKit.line(c, p + Vector2(0, 20), p + Vector2(0, -30), INK, 7.0)
	DrawKit.line(c, p + Vector2(0, 20), p + Vector2(0, -30), Color("7a4a26"), 4.0)
	var col: Color = UI.GOLD if on else Color("8c8c8c")
	DrawKit.disc(c, p + Vector2(0, -38), 11.0, INK)
	DrawKit.disc(c, p + Vector2(0, -38), 8.0, col)


func _label(c: Node2D, at: Vector2, title: String, col: Color) -> void:
	var w := 200.0
	var f: Font = UI.FONT_STRONG
	c.draw_string_outline(f, at + Vector2(-w * 0.5, 0), title, HORIZONTAL_ALIGNMENT_CENTER, w, 22, 7, INK)
	c.draw_string(f, at + Vector2(-w * 0.5, 0), title, HORIZONTAL_ALIGNMENT_CENTER, w, 22, col)
