extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "luy_thay" (ep19b, the divided country; the fictional village, Luy Thay as a lesson).
##
## What the sources say (docs/research/ep19b_trinhnguyen.md, episode JSON, card c19b_luythay):
## - TRUE: around 1630-1631, on Dao Duy Tu's advice, the Nguyen lord had long earth ramparts built
##   in Quang Binh (Truong Duc, Nhat Le / Tran Ninh), together called Luy Thay. The Trinh army
##   did not break the whole system in the 17th century. Books give different lengths.
## - TRUE: the Trinh-Nguyen war ran 1627-1672, seven major campaigns, no clear winner;
##   ordinary people suffered most. The game takes no side: the enemy is a fictional bandit band
##   and the village is fictional. The player never fights for either lord.
## In the game: a long earth rampart cuts the world in two with three gates. Bandits can only
## cross at the gates and only a few at a time; those waiting press on the gate and wear it down.
## The hero reinforces a gate by standing next to it. A gate at 0 is breached (more pass).
## GAME DESIGN, NOT HISTORY: the number of gates, strengths, rates, repair, capacities.
## No legend is used here.

const STR_PATH := "res://src/data/ui/rule_luy_thay.json"
const WALL_X := 0.44                   # fraction of the world width
const GATES := [0.2, 0.5, 0.8]         # fractions of the world height
const GAP := 150.0
const HALF := 18.0                     # half thickness of the rampart
const MEND_R := 140.0
const MEND := 0.22                     # strength per second while the hero stands there
const PRESS := 0.02                    # strength lost per second per waiting enemy
const WAIT_DIST := 150.0
const WEAK_AT := 0.3
const CAP_FIRM := 2
const CAP_WORN := 3
const CAP_BREACH := 6
const WAVE_MEND := 0.5
const INK := UI.INK
const EARTH := Color("8a6a43")
const EARTH_TOP := Color("a98a5a")

var run
var S: Dictionary = {}
var wx := 0.0
var gys: Array = []
var gstr: Array = [1.0, 1.0, 1.0]
var breached: Array = [false, false, false]
var waiting: Array = [0, 0, 0]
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
	wx = WALL_X * run.WW
	for g in GATES:
		gys.append(float(g) * run.WH)


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Say.tell(run, key, col)


func entry_point() -> Vector2:
	return Vector2(run.WW - 140.0, randf_range(160.0, run.WH - 160.0))


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "lt_rule_intro", UI.GREEN)


func on_cycle_done(c: int) -> void:
	for i in GATES.size():
		gstr[i] = maxf(float(gstr[i]), WAVE_MEND)
		breached[i] = false
	if c == 0:
		_say("lesson", "lt_rule_lesson", UI.GREEN)
	elif c == 1:
		_say("cost", "lt_rule_cost", UI.GOLD)
	if c == 0:
		_say("rebuilt", "lt_rule_rebuilt", UI.GOLD)


func _cap(i: int) -> int:
	if breached[i]:
		return CAP_BREACH
	return CAP_FIRM if float(gstr[i]) > 0.5 else CAP_WORN


func _gate_of(e) -> int:
	if e.has_meta("lt_gate"):
		return int(e.get_meta("lt_gate"))
	var best := 0
	var bd := 1e9
	for i in gys.size():
		var d: float = absf(float(gys[i]) - e.position.y) + float(waiting[i]) * 60.0
		if d < bd:
			bd = d
			best = i
	e.set_meta("lt_gate", best)
	return best


func _in_gap(i: int, y: float) -> bool:
	return absf(y - float(gys[i])) < GAP * 0.5 - 14.0


func _passing(i: int) -> int:
	var n := 0
	for e in run.enemies:
		if is_instance_valid(e) and e.hp > 0.0 and absf(e.position.x - wx) < 50.0 and _in_gap(i, e.position.y) and float(e.get_meta("lt_band", 0.0)) < 4.0:
			n += 1  # one that lingers in the gap (an archer shooting) stops counting after 4 s
	return n


func update(delta: float) -> void:
	_t += delta
	var pp: Vector2 = run.player.position
	for i in GATES.size():
		waiting[i] = 0
	# enemies: block the rampart, count those pressing on a gate
	for e in run.enemies:
		if not is_instance_valid(e) or e.hp <= 0.0:
			continue
		var east: bool = e.position.x >= wx
		if e.has_meta("lt_east"):
			east = bool(e.get_meta("lt_east"))
		if absf(e.position.x - wx) >= HALF + 14.0:
			east = e.position.x > wx
		e.set_meta("lt_east", east)
		if absf(e.position.x - wx) < 50.0:
			e.set_meta("lt_band", float(e.get_meta("lt_band", 0.0)) + delta)
		else:
			e.set_meta("lt_band", 0.0)
		var in_gap := false
		for i in GATES.size():
			if _in_gap(i, e.position.y):
				in_gap = true
		if absf(e.position.x - wx) < HALF + 10.0 and not in_gap:
			e.position.x = wx + (HALF + 10.0) * (1.0 if east else -1.0)
		if east and e.position.x < wx + WAIT_DIST + 40.0:
			var g := _gate_of(e)
			if absf(e.position.y - float(gys[g])) < GAP:
				waiting[g] = int(waiting[g]) + 1
	for i in GATES.size():
		var gp := Vector2(wx, float(gys[i]))
		var s := float(gstr[i])
		if pp.distance_to(gp) < MEND_R:
			s = minf(1.0, s + (MEND * 0.5 if breached[i] else MEND) * delta)
			if breached[i] and s > 0.35:
				breached[i] = false
		s -= PRESS * float(waiting[i]) * delta
		if s <= 0.0:
			s = 0.0
			if not breached[i]:
				breached[i] = true
				_say("breach", "lt_rule_breach", UI.RED)
				run._particle(gp, Color("a98a5a"), 14)
		elif s < WEAK_AT:
			_say("weak", "lt_rule_weak", UI.GOLD)
		elif s > 0.9 and _said.has("weak"):
			_say("mend", "lt_rule_mend", UI.GREEN)
		gstr[i] = s


func enemy_desired(e, desired: Vector2, _delta: float) -> Vector2:
	var east: bool = bool(e.get_meta("lt_east")) if e.has_meta("lt_east") else e.position.x > wx
	if not east:
		return desired
	var pl: Vector2 = run.player.position
	if e.position.distance_to(pl) < 220.0 and pl.x > wx:
		return desired  # fighting the hero on this side
	var g := _gate_of(e)
	var gp := Vector2(wx, float(gys[g]))
	if e.position.x > wx + WAIT_DIST and absf(e.position.y - gp.y) > 30.0:
		return _toward(e, Vector2(wx + WAIT_DIST, gp.y)) * e.speed
	if e.position.x > wx + 30.0 and _passing(g) >= _cap(g):
		return _toward(e, Vector2(wx + WAIT_DIST * 0.7, gp.y)) * e.speed * 0.2
	return _toward(e, gp + Vector2(-80.0, 0.0)) * e.speed


## Direction to a point, going round map obstacles like run.gd does.
func _toward(e, goal: Vector2) -> Vector2:
	if run.terrain and e.position.distance_to(goal) > 90.0 and not e.is_boss:
		return run.terrain.path_dir(e.position, goal)
	return (goal - e.position).normalized()


func bot_goal() -> Vector2:
	var wi := -1
	var lo := 0.6
	for i in GATES.size():
		if float(gstr[i]) < lo:
			lo = float(gstr[i])
			wi = i
	if wi >= 0:
		return Vector2(wx + 30.0, float(gys[wi]))
	return Vector2.INF


func hud_text() -> String:
	var line := _s("lt_rule_hud") % [int(round(float(gstr[0]) * 100.0)), int(round(float(gstr[1]) * 100.0)), int(round(float(gstr[2]) * 100.0))]
	if breached.has(true):
		line += "\n" + _s("lt_rule_hud_breach")
	return line


func hud_icon() -> String:
	return "gate"


func hud_ratio() -> float:
	return minf(float(gstr[0]), minf(float(gstr[1]), float(gstr[2])))


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	var h: float = run.WH
	var y0 := 0.0
	var segs: Array = []
	for g in gys:
		segs.append([y0, float(g) - GAP * 0.5])
		y0 = float(g) + GAP * 0.5
	segs.append([y0, h])
	for sg in segs:
		var a := float(sg[0])
		var b := float(sg[1])
		DrawKit.rect(c, Rect2(wx - HALF - 6.0, a, HALF * 2.0 + 12.0, b - a), Color(0.2, 0.14, 0.08, 0.35))
		DrawKit.rect(c, Rect2(wx - HALF, a, HALF * 2.0, b - a), EARTH)
		DrawKit.rect(c, Rect2(wx - HALF * 0.45, a, HALF * 0.9, b - a), EARTH_TOP)
		DrawKit.rect(c, Rect2(wx - HALF, a, HALF * 2.0, b - a), INK, false, 2.5)
		var y := a + 30.0
		while y < b - 10.0:
			DrawKit.line(c, Vector2(wx - HALF - 4.0, y), Vector2(wx - HALF - 4.0, y - 22.0), Color("5a3b1e"), 4.0)
			y += 46.0
	for i in GATES.size():
		_draw_gate(c, i)


func _draw_gate(c: Node2D, i: int) -> void:
	var gp := Vector2(wx, float(gys[i]))
	var s := float(gstr[i])
	var col := UI.GREEN if s > 0.5 else (UI.GOLD if s > 0.0 else UI.RED)
	for sy in [-1.0, 1.0]:
		var p := gp + Vector2(0.0, sy * GAP * 0.5)
		DrawKit.rect(c, Rect2(p.x - 14.0, p.y - 16.0, 28.0, 32.0), Color("5a3b1e"))
		DrawKit.rect(c, Rect2(p.x - 14.0, p.y - 16.0, 28.0, 32.0), INK, false, 2.5)
	var k := 0.5 + 0.5 * sin(_t * 3.0)
	DrawKit.circle_line(c, gp, MEND_R, Color(col, 0.18 + 0.12 * k), 4.0, 40)
	var bw := 90.0
	var bp := gp + Vector2(-bw * 0.5, -GAP * 0.5 - 44.0)
	DrawKit.rect(c, Rect2(bp, Vector2(bw, 12.0)), Color(INK, 0.8))
	DrawKit.rect(c, Rect2(bp + Vector2(2, 2), Vector2((bw - 4.0) * s, 8.0)), col)
	if breached[i]:
		for j in 5:
			var q := gp + Vector2(-20.0 + 10.0 * j, -8.0 + 6.0 * float(j % 2))
			DrawKit.disc(c, q, 6.0, Color("5a3b1e"))
	elif int(waiting[i]) > 0:
		DrawKit.disc(c, gp + Vector2(WAIT_DIST * 0.5, 0.0), 8.0 + float(waiting[i]), Color(UI.RED, 0.25))
