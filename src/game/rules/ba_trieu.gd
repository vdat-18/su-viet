extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "ba_trieu" (ep05, Ba Trieu 248): forest guerrilla, morale, elephant charge.
##
## What the sources say (docs/research/ep05_batrieu.md): the 248 uprising began in Cuu Chan and spread to
## Giao Chi; Wu sent Luc Dan, who used both troops and persuasion (gifts and promises to chiefs); the revolt
## was put down after a few months. TRUE.
## LEGEND (labelled in text): the war elephant. Early records do not mention it.
## GAME DESIGN, NOT HISTORY: the morale meter, forest ambush bonus, charge cooldown, relief force timing and size.
## - defeating enemies while the hero stands in forest raises morale (more than in the open);
## - morale lowers the damage the hero takes; at MORALE_NEED the dash becomes an elephant charge
##   (damage and knock-back along the path, then a cooldown);
## - a Wu relief force arrives RELIEF_AT seconds after the first wave starts; ambush kills delay it a little;
## - when Luc Dan's wave starts, morale drops (persuasion), to teach the real way the revolt ended.

const STR_PATH := "res://src/data/ui/rule_ba_trieu.json"
const MORALE_NEED := 30.0
const CHARGE_COST := 20.0
const CHARGE_CD := 12.0
const CHARGE_R := 85.0
const CHARGE_DMG := 28.0
const KILL_OPEN := 3.0
const KILL_FOREST := 8.0
const ALLY_KILL := 1.5
const HURT_AT_FULL := 0.25            # damage reduction at 100 morale
const FOREST_HURT := 0.92
const DECAY_AFTER := 8.0
const DECAY := 0.6
const LURE_DROP := 25.0
const RELIEF_AT := 55.0
const RELIEF_WARN := 10.0
const DELAY_PER_AMBUSH := 2.0
const DELAY_MAX := 20.0
const ELEPHANT := Color("8d8a86")
const GOLD_ROBE := Color("e0b43a")

var run
var S: Dictionary = {}
var morale := 0.0
var idle := 0.0
var charge_cd := 0.0
var charging := false
var hit_set := {}
var _prev_dash := false
var relief_t := -1.0                  # < 0: not started; 0: already came
var relief_done := false
var delayed := 0.0
var in_forest := false
var trail: Array = []                 # {p, age}
var _said := {}
var _t := 0.0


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


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or not Fx.main:
		return
	_said[id] = true
	Say.tell(run, key, col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "bt_rule_intro", UI.GREEN)
		relief_t = RELIEF_AT
	if run.boss_cycle and not _said.has("lure"):
		morale = maxf(0.0, morale - LURE_DROP)
		_say("lure", "bt_rule_lure", UI.GOLD)


func _gain(v: float) -> void:
	morale = minf(100.0, morale + v)
	idle = 0.0


func on_kill(e, from_ally) -> void:
	if not is_instance_valid(run.player):
		return
	if from_ally:
		_gain(ALLY_KILL)
		return
	if in_forest:
		_gain(KILL_FOREST)
		if relief_t > 0.0 and delayed < DELAY_MAX:
			relief_t += DELAY_PER_AMBUSH
			delayed += DELAY_PER_AMBUSH
		if not e.is_boss:
			run._float_text(e.position + Vector2(0, -50), _s("bt_rule_float_gain") % int(KILL_FOREST), UI.GREEN)
	else:
		_gain(KILL_OPEN)


func update(delta: float) -> void:
	_t += delta
	var pp: Vector2 = run.player.position
	in_forest = run.terrain != null and run.terrain.is_hidden(pp)
	idle += delta
	if idle > DECAY_AFTER:
		morale = maxf(0.0, morale - DECAY * delta)
	var was_ready := charge_cd <= 0.0 and morale >= MORALE_NEED
	charge_cd = maxf(0.0, charge_cd - delta)
	# the relief force
	if relief_t > 0.0 and not relief_done:
		relief_t -= delta
		if relief_t <= RELIEF_WARN:
			_say("warn", "bt_rule_relief_warn", UI.RED)
		if relief_t <= 0.0:
			relief_t = 0.0
			relief_done = true
			_spawn_relief()
	# the charge starts with a dash
	var dashing: bool = run.dash_t > 0.0
	if dashing and not _prev_dash and charge_cd <= 0.0 and morale >= MORALE_NEED:
		charging = true
		hit_set.clear()
		charge_cd = CHARGE_CD
		morale = maxf(0.0, morale - CHARGE_COST)
		Sfx.play("horn", 0.7, 0.8)
		run._float_text(pp + Vector2(0, -80), _s("bt_rule_float_charge"), UI.GOLD)
		_say("charge", "bt_rule_charge_first", UI.GOLD)
	if not dashing:
		charging = false
	_prev_dash = dashing
	if charging:
		trail.append({"p": pp, "age": 0.0})
		for e in run.enemies.duplicate():
			if not is_instance_valid(e) or e.hp <= 0.0 or hit_set.has(e.get_instance_id()):
				continue
			if e.position.distance_to(pp) < CHARGE_R + e.radius:
				hit_set[e.get_instance_id()] = true
				var d: float = CHARGE_DMG * (0.6 if e.is_boss else 1.0)
				e.knock += (e.position - pp).normalized() * (260.0 if e.is_boss else 650.0)
				run._damage_enemy(e, d)
				run._particle(e.position, UI.GOLD, 5)
	for t in trail:
		t["age"] = float(t["age"]) + delta
	trail = trail.filter(func(t): return float(t["age"]) < 0.5)
	if not was_ready and charge_cd <= 0.0 and morale >= MORALE_NEED and _said.has("charge"):
		_said.erase("ready")  # may be said again after a later cooldown
		_say("ready", "bt_rule_charge_ready", UI.GREEN)
	if run.boss_cycle and run.boss_spawned and not _said.has("lesson") and run.boss != null and is_instance_valid(run.boss) and run.boss.hp < run.boss.max_hp * 0.5:
		_say("lesson", "bt_rule_lesson", UI.PAPER)


func _spawn_relief() -> void:
	_say("came", "bt_rule_relief_come", UI.RED)
	Sfx.play("horn", 0.8, 0.9)
	for k in ["heavy", "archer", "light", "light"]:
		run._spawn(k)


func hurt_mul(_dmg: float, _src) -> float:
	var m := 1.0 - HURT_AT_FULL * morale / 100.0
	if in_forest:
		m *= FOREST_HURT
	return m


func hud_text() -> String:
	if relief_t > 0.0 and relief_t <= RELIEF_WARN:
		return _s("bt_rule_hud_relief") % int(ceil(relief_t))
	if charge_cd > 0.0:
		return _s("bt_rule_hud_cd") % int(ceil(charge_cd))
	return _s("bt_rule_hud_ready") if morale >= MORALE_NEED else _s("bt_rule_hud") % int(morale)


func hud_icon() -> String:
	return "elephant"


func hud_ratio() -> float:
	return 1.0 - charge_cd / CHARGE_CD if charge_cd > 0.0 else clampf(morale / MORALE_NEED, 0.0, 1.0)


# ---------------------------------------------------------------- drawing
## Something quick is on the ground: draw_world runs 30 times a second instead of 20.
func world_fast() -> bool:
	return charging or not trail.is_empty() or (charge_cd <= 0.0 and morale >= MORALE_NEED)


func draw_world(c: Node2D) -> void:
	for t in trail:
		var a := 1.0 - float(t["age"]) / 0.5
		DrawKit.disc(c, t["p"], CHARGE_R * (0.5 + 0.5 * a), Color(GOLD_ROBE, 0.16 * a))
	if charging and is_instance_valid(run.player):
		_elephant(c, run.player.position, run.player.vel)
	elif is_instance_valid(run.player) and charge_cd <= 0.0 and morale >= MORALE_NEED:
		var k := 0.5 + 0.5 * sin(_t * 5.0)
		DrawKit.circle_line(c, run.player.position, 46.0 + 3.0 * k, Color(GOLD_ROBE, 0.5 + 0.3 * k), 3.0, 32)


func _elephant(c: Node2D, p: Vector2, v: Vector2) -> void:
	var dir := v.normalized() if v.length() > 1.0 else Vector2.RIGHT
	var side := dir.orthogonal()
	var body := p - dir * 6.0
	DrawKit.disc(c, body, 44.0, Color(UI.INK, 0.35))
	DrawKit.disc(c, body, 40.0, Color(ELEPHANT, 0.55))
	DrawKit.disc(c, body + dir * 38.0, 22.0, Color(ELEPHANT, 0.6))
	DrawKit.line(c, body + dir * 50.0, body + dir * 78.0 + side * 8.0, Color(ELEPHANT, 0.7), 9.0)
	DrawKit.line(c, body + dir * 50.0 + side * 12.0, body + dir * 70.0 + side * 18.0, Color("f1e4bc"), 4.0)
	DrawKit.line(c, body + dir * 50.0 - side * 12.0, body + dir * 70.0 - side * 18.0, Color("f1e4bc"), 4.0)
	DrawKit.circle_line(c, body, 40.0, Color(GOLD_ROBE, 0.8), 3.0, 32)


func draw_edge(o: Node2D) -> void:
	var view: Rect2 = run.view_rect()
	# morale bar, bottom centre: a mark shows the level at which the elephant can charge
	var w := 260.0
	var pos := view.position + Vector2(view.size.x * 0.5 - w * 0.5, view.size.y - 26.0)
	DrawKit.rect(o, Rect2(pos - Vector2(3, 3), Vector2(w + 6, 14)), UI.INK)
	var col := UI.GOLD if morale >= MORALE_NEED else UI.GREEN
	DrawKit.rect(o, Rect2(pos, Vector2(w * morale / 100.0, 8)), col)
	DrawKit.line(o, pos + Vector2(w * MORALE_NEED / 100.0, -4), pos + Vector2(w * MORALE_NEED / 100.0, 12), UI.PAPER, 2.0)
