extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "nuoc_oceo" (ep04c, Funan / Oc Eo: living with the water).
##
## The history lesson (docs/research/ep04c_phunam_oceo.md, codex c04c_canals, c04c_stilt): Oc Eo lay
## in low, watery land. Aerial photographs show many ancient canals linking its settlements, and
## people lived in stilt houses on wooden posts, which suits flooded land.
## GAME DESIGN, NOT HISTORY: the battlefield floods and dries in turns (a game idea; there is no
## record of when it flooded). In the flood, anyone outside a stilt-house yard wades slowly (the
## raiders are slowed, which is the point), and the hero resting inside a yard takes less damage
## and recovers. In the dry season everyone moves normally. All numbers are game rules.

const STR_PATH := "res://src/data/ui/rule_nuoc_oceo.json"
const YARDS := [[0.17, 0.3], [0.17, 0.7], [0.36, 0.5]]    # fractions of the world
const YARD_R := 140.0
const DRY := 11.0
const FLOOD := 14.0
const START_AT := 4.0          # the clock starts 4 s into the dry season
const WADE := 0.6              # enemy speed multiplier in the flood, outside the yards
const YARD_HURT := 0.75        # damage multiplier to the hero inside a yard during the flood
const YARD_HEAL := 0.02        # of max hp per second inside a yard during the flood
const FACTS := ["nuocoe_fact0", "nuocoe_fact1", "nuocoe_fact2"]

var run
var S: Dictionary = {}
var yards: Array = []
var _clock := START_AT
var _flood := false
var _floods := 0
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
	for q in YARDS:
		yards.append(Vector2(float(q[0]), float(q[1])) * ws)


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Say.tell(run, key, col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "nuocoe_intro", UI.GREEN)


func _in_yard(p: Vector2, extra := 0.0) -> bool:
	for y in yards:
		if p.distance_to(y) < YARD_R + extra:
			return true
	return false


func on_cycle_done(cycle: int) -> void:
	if run.bot:
		print("BOT nuoc_oceo cycle=%d floods=%d" % [cycle, _floods])


func update(delta: float) -> void:
	_t += delta
	if run.tut >= 0 or run.player == null:
		return
	_clock = fmod(_clock + delta, DRY + FLOOD)
	var was := _flood
	_flood = _clock >= DRY
	if _flood and not was:
		_floods += 1
		_say("flood", "nuocoe_flood", UI.GOLD)  # once: the HUD counts the seconds
		if _floods - 1 < FACTS.size():
			_say("fact%d" % _floods, FACTS[_floods - 1], UI.GOLD)
	if _flood and _in_yard(run.player.position) and run.player.hp < run.player.max_hp:
		run.player.hp = minf(run.player.max_hp, run.player.hp + run.player.max_hp * YARD_HEAL * delta)


func enemy_speed_mul(e) -> float:
	if _flood and not _in_yard(e.position):
		return WADE
	return 1.0


func hurt_mul(_dmg: float, _src) -> float:
	if _flood and run.player and _in_yard(run.player.position):
		return YARD_HURT
	return 1.0


## test bot: in the flood, stay on the nearest yard
func bot_goal() -> Vector2:
	if not _flood:
		return Vector2.INF
	var best := Vector2.INF
	var bd := 1e9
	for y in yards:
		var d: float = (y as Vector2).distance_to(run.player.position)
		if d < bd:
			bd = d
			best = y
	return best


func hud_text() -> String:
	if _flood:
		return _s("nuocoe_hud_flood") % int(ceil(DRY + FLOOD - _clock))
	return _s("nuocoe_hud_dry") % int(ceil(DRY - _clock))


func hud_icon() -> String:
	return "wave"


func hud_ratio() -> float:
	return (DRY + FLOOD - _clock) / FLOOD if _flood else _clock / DRY


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	if _flood:
		var view := Rect2(Vector2.ZERO, Vector2(run.WW, run.WH))
		DrawKit.rect(c, view, Color(0.15, 0.35, 0.55, 0.22))
		for i in 14:
			var x := fmod(float(i) * 131.0 + _t * 14.0, run.WW)
			var y := fmod(float(i) * 97.0, run.WH)
			DrawKit.line(c, Vector2(x, y), Vector2(x + 26.0, y), Color(1, 1, 1, 0.22), 2.0)
	for y in yards:
		DrawKit.disc(c, y, YARD_R, Color(0.55, 0.42, 0.22, 0.28))
		DrawKit.circle_line(c, y, YARD_R, Color(UI.GOLD, 0.5 if _flood else 0.28), 4.0, 48)
		_house(c, y)


func _house(c: Node2D, p: Vector2) -> void:
	# a stilt house: posts, floor, roof
	for k in 4:
		var x := -34.0 + 22.0 * k
		DrawKit.line(c, p + Vector2(x, 8), p + Vector2(x, 36), UI.INK, 7.0)
		DrawKit.line(c, p + Vector2(x, 8), p + Vector2(x, 36), Color("7a4a26"), 4.0)
	DrawKit.rect(c, Rect2(p + Vector2(-44, -6), Vector2(88, 14)), UI.INK)
	DrawKit.rect(c, Rect2(p + Vector2(-41, -3), Vector2(82, 8)), Color("b08a50"))
	var roof := PackedVector2Array([p + Vector2(-54, -6), p + Vector2(0, -48), p + Vector2(54, -6)])
	DrawKit.poly(c, roof, Color("c7a96a"))
	DrawKit.pline(c, PackedVector2Array([roof[0], roof[1], roof[2], roof[0]]), UI.INK, 3.0)
