extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "dai_la" (ep10, Duong Dinh Nghe 931): win back the citadel of Dai La.
##
## The history lesson (docs/research/ep10_duongdinhnghe931.md, Toan thu + Tu tri thong giam):
## Duong Dinh Nghe besieged Ly Tien in Dai La; the Southern Han king sent Tran Bao with a relief
## army, but the citadel fell BEFORE it arrived and Ly Tien fled. Tran Bao then besieged the
## citadel, Duong Dinh Nghe came out to fight, and Tran Bao was beaten and died.
## In the game:
## - the citadel wall has three gates (gaps in the palisade, src/data/maps.json ep10);
## - stand in a gate's ring to take it; enemies near the gate slow it down; allies help;
## - a "relief army" marches towards the city (a countdown in the HUD). The last wave
##   (Tran Bao) is held back until all three gates are taken, or until the relief arrives;
## - if the relief arrives first, the fight is harder (a few extra soldiers) and the lesson says
##   that in real history the citadel fell first.
## GAME DESIGN, NOT HISTORY: the number and place of the gates, the timings and the bonuses.
## The chronicles give no detail of the fighting (card c10_fiction).

var run

const GATES := [[0.60, 0.5], [0.72, 0.24], [0.72, 0.76]]   # centres of the three gaps in maps.json
const GATE_R := 95.0
const TAKE_TIME := 3.0                  # seconds in the ring with no enemy near
const ALLY_RATE := 0.3
const CONTEST := 0.3                    # enemies close to the gate: the ring fills this fast
const RELIEF_TIME := 130.0              # seconds until the relief army arrives
const MAX_ALLIES := 12
const POLE := Color("7a4a26")
const STONE := Color("8a7a62")
const FLAG := Color("8b2f3c")

var gates: Array = []                   # {p, prog, taken, pulse}
var taken := 0
var relief_t := 0.0
var relief_here := false
var _said := {}
var _own: Dictionary = {}
var _t := 0.0


func setup(r) -> void:
	run = r
	var ws := Vector2(run.WW, run.WH)
	for q in GATES:
		gates.append({"p": Vector2(float(q[0]), float(q[1])) * ws, "prog": 0.0, "taken": false, "pulse": 0.0})


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "dl_intro", UI.GREEN)
	elif run.boss_cycle and taken < gates.size() and not relief_here:
		_say("wait", "dl_wait", UI.GOLD)


func on_spawn(u) -> void:
	if u != null and u.get("is_boss") == true:
		var key := "dl_boss_after" if taken >= gates.size() else "dl_boss_early"
		_say("boss", key, UI.GOLD)


func update(delta: float) -> void:
	_t += delta
	var pp: Vector2 = run.player.position
	if taken < gates.size() and not relief_here:
		relief_t += delta
		if relief_t >= RELIEF_TIME:
			_relief_arrives()
	for i in gates.size():
		var g: Dictionary = gates[i]
		g["pulse"] = float(g["pulse"]) + delta
		if g["taken"]:
			continue
		var p: Vector2 = g["p"]
		var rate := 0.0
		if pp.distance_to(p) < GATE_R:
			rate = 1.0
		if run.army:
			var n := 0
			for a in run.army.allies:
				if is_instance_valid(a) and a.position.distance_to(p) < GATE_R:
					n += 1
			rate += ALLY_RATE * mini(n, 3)
		var foes := 0
		for e in run.enemies:
			if is_instance_valid(e) and not e.is_boss and e.position.distance_to(p) < GATE_R + 70.0:
				foes += 1
		if rate > 0.0:
			if foes > 0:
				rate *= CONTEST
				_say("contest", "dl_contest", UI.GOLD)
			g["prog"] = float(g["prog"]) + delta * rate / TAKE_TIME
			if float(g["prog"]) >= 1.0:
				_take(i)
		else:
			g["prog"] = maxf(0.0, float(g["prog"]) - delta * 0.15)
	# the last wave waits for the citadel to fall, unless the relief army has already arrived
	if run.boss_cycle and not run.boss_spawned and taken < gates.size() and not relief_here:
		run.spawn_timer = maxf(run.spawn_timer, 0.4)


func _take(i: int) -> void:
	var g: Dictionary = gates[i]
	g["taken"] = true
	g["prog"] = 1.0
	taken += 1
	var p: Vector2 = g["p"]
	run._particle(p, UI.GOLD, 14)
	Sfx.play("horn", 0.9, 1.1)
	run._float_text(p + Vector2(0, -80), _s("dl_taken_short"), UI.GOLD)
	if run.army and run.army.has_method("_spawn_ally") and run.army.alive_count() < MAX_ALLIES:
		for k in 2:
			var at := p + Vector2(randf_range(-50, 50), randf_range(-50, 50))
			run.army._spawn_ally("spear" if k == 0 else "archer", at)
	if is_instance_valid(run.player):
		run.player.hp = minf(run.player.max_hp, run.player.hp + run.player.max_hp * 0.12)
	if taken >= gates.size():
		_say("fell", "dl_fell" if not relief_here else "dl_fell_late", UI.GOLD)
	if run.bot:
		print("BOT dai_la gate %d taken total=%d relief=%.0f t=%.1f" % [i, taken, relief_t, run.time_total])


func _relief_arrives() -> void:
	relief_here = true
	_say("relief", "dl_relief", UI.RED)
	Sfx.play("horn", 0.7, 0.8)
	for k in 2:
		run._spawn("light", Vector2(run.WW - 40.0, run.WH * (0.35 + 0.3 * k)))
	if run.bot:
		print("BOT dai_la relief arrived taken=%d t=%.1f" % [taken, run.time_total])


func bot_goal() -> Vector2:
	var best := Vector2.INF
	var bd := 1e9
	for g in gates:
		if g["taken"]:
			continue
		var d: float = (g["p"] as Vector2).distance_to(run.player.position)
		if d < bd:
			bd = d
			best = g["p"]
	return best


func hud_text() -> String:
	var line := _s("dl_hud") % [taken, gates.size()]
	if taken >= gates.size():
		return line + "\n" + _s("dl_hud_fell")
	if relief_here:
		return line + "\n" + _s("dl_hud_here")
	return line + "\n" + _s("dl_hud_relief") % int(round(100.0 * relief_t / RELIEF_TIME))


func hud_icon() -> String:
	return "gate"


func hud_ratio() -> float:
	return float(taken) / float(maxi(gates.size(), 1))


## UI string: Loc first; fall back to our own file
func _s(key: String) -> String:
	var v := Loc.t(key)
	if v != key:
		return v
	if _own.is_empty():
		var f := FileAccess.open("res://src/data/ui/rule_dai_la.json", FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_own = parsed
	return Loc.pick(_own.get(key, key))


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id):
		return
	_said[id] = true
	if Fx.main and not run.bot:
		Say.tell(run, key, col)


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	for g in gates:
		var p: Vector2 = g["p"]
		var t: float = float(g["pulse"])
		if g["taken"]:
			DrawKit.circle_line(c, p, GATE_R * 0.6, Color(UI.GOLD, 0.35), 3.0, 28)
			_tower(c, p, t, 1.0)
		else:
			var pr := float(g["prog"])
			var pulse := 0.5 + 0.5 * sin(t * 4.0)
			DrawKit.disc(c, p, GATE_R, Color(UI.RED, 0.07))
			DrawKit.circle_line(c, p, GATE_R, Color(UI.RED, 0.35 + 0.3 * pulse), 4.0, 40)
			if pr > 0.0:
				DrawKit.arc(c, p, GATE_R - 8.0, -PI * 0.5, -PI * 0.5 + TAU * pr, 40, UI.GREEN, 7.0)
			_tower(c, p, t, 0.45)


func _tower(c: Node2D, p: Vector2, t: float, k: float) -> void:
	# a small gate tower: two stone posts, a lintel, and a banner on top
	for sx in [-34.0, 34.0]:
		DrawKit.rect(c, Rect2(p + Vector2(sx - 9.0, -34.0), Vector2(18.0, 44.0)), UI.INK)
		DrawKit.rect(c, Rect2(p + Vector2(sx - 6.5, -31.0), Vector2(13.0, 39.0)), Color(STONE, 0.5 + 0.5 * k))
	DrawKit.rect(c, Rect2(p + Vector2(-43.0, -46.0), Vector2(86.0, 14.0)), UI.INK)
	DrawKit.rect(c, Rect2(p + Vector2(-40.0, -43.0), Vector2(80.0, 8.0)), Color(POLE, 0.5 + 0.5 * k))
	var top := p + Vector2(0, -92)
	DrawKit.line(c, p + Vector2(0, -46), top, UI.INK, 6.0)
	var w := 6.0 * sin(t * 3.0)
	var cloth := PackedVector2Array([top, top + Vector2(38, 6 + w), top + Vector2(32, 20 + w), top + Vector2(0, 26)])
	DrawKit.poly(c, cloth, Color(FLAG if k > 0.9 else Color("5a5a5a"), 0.5 + 0.5 * k))
	var edge := cloth.duplicate()
	edge.append(edge[0])
	DrawKit.pline(c, edge, UI.INK, 2.5)
