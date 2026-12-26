extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "dep_loan" (ep12 Dinh Bo Linh, c. 965-968): ending the chaos of the warlords.
##
## The history lesson (docs/research/ep12_dinhbolinh.md): the land was split among many
## warlords (su quan); Dinh Bo Linh ended the chaos by force and by negotiated submission, and
## took Do Canh Thac's fortress last of the cases the notes mention (en Wikipedia: about a year).
## In the game, which is a simplification and NOT history:
## - three rival camps stand on the map. Each fills a "won over" meter on its own, slowly,
##   much faster while the hero stands in its gold ring, and a bit when a wave is cleared;
## - every camp won makes the enemy a little slower;
## - the last wave (Do Canh Thac and his escort) only comes once all camps are won.
## The camp places and numbers are game design, not history.

var run

const CAMPS := [Vector2(0.3, 0.25), Vector2(0.42, 0.75), Vector2(0.62, 0.3)]
const FORT := Vector2(0.86, 0.5)       # Do Canh Thac's fortress (maps.json, ep12)
const RING := 120.0                    # stand this close to a camp to win it over
const BASE_RATE := 0.016               # per second, on its own
const HERO_RATE := 0.09                # extra per second while the hero is in the ring
const WAVE_BONUS := 0.3
const SLOW_PER_CAMP := 0.08            # enemy speed lost per camp won
const WIN_AT := 1.0

const RED := Color("7a3a1a")

var pts: Array = []
var prog: Array = []
var won: Array = []
var fort := Vector2.ZERO
var open := false
var _said := {}
var _own: Dictionary = {}
var _t := 0.0


func setup(r) -> void:
	run = r
	var ws := Vector2(run.WW, run.WH)
	for q in CAMPS:
		pts.append(q * ws)
		prog.append(0.0)
		won.append(false)
	fort = FORT * ws


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "rule_dep_loan_intro", UI.GREEN)
	elif run.boss_cycle and not open:
		_say("wait", "rule_dep_loan_wait", UI.GOLD)


func on_cycle_done(_cycle: int) -> void:
	# a cleared wave brings the camp that is furthest along a little closer
	var best := -1
	for i in pts.size():
		if not won[i] and (best < 0 or float(prog[i]) > float(prog[best])):
			best = i
	if best >= 0:
		prog[best] = minf(WIN_AT, float(prog[best]) + WAVE_BONUS)
	if run.bot:
		print("BOT dep_loan camps=%d/%d t=%.1f" % [count(), pts.size(), run.time_total])


func count() -> int:
	var n := 0
	for w in won:
		if w:
			n += 1
	return n


func on_spawn(u) -> void:
	if u.is_boss:
		u.position = fort


func update(delta: float) -> void:
	_t += delta
	var pp: Vector2 = run.player.position
	for i in pts.size():
		if won[i]:
			continue
		var rate := BASE_RATE
		if pp.distance_to(pts[i]) < RING:
			rate += HERO_RATE
		prog[i] = minf(WIN_AT, float(prog[i]) + rate * delta)
		if float(prog[i]) >= WIN_AT:
			won[i] = true
			Sfx.play("horn", 0.9, 1.1)
			run._float_text(pts[i], _s("rule_dep_loan_label") + " " + str(count()) + "/" + str(pts.size()), UI.GOLD)
			run._particle(pts[i], UI.GOLD, 10)
	if not open and count() >= pts.size():
		open = true
		_say("done", "rule_dep_loan_done", UI.GREEN)
		if run.bot:
			print("BOT dep_loan all camps won t=%.1f" % run.time_total)
	# the last wave waits until every camp is won
	if run.boss_cycle and not open:
		run.spawn_timer = maxf(run.spawn_timer, 0.4)


func enemy_speed_mul(_e) -> float:
	return 1.0 - SLOW_PER_CAMP * float(count())


func hud_text() -> String:
	if open:
		return _s("rule_dep_loan_hud_done")
	return _s("rule_dep_loan_hud") % [count(), pts.size()]


func hud_icon() -> String:
	return "flag"


func hud_ratio() -> float:
	return float(count()) / float(maxi(pts.size(), 1))


func _s(key: String) -> String:
	var v := Loc.t(key)
	if v != key:
		return v
	if _own.is_empty():
		var f := FileAccess.open("res://src/data/ui/rule_dep_loan.json", FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_own = parsed
	return Loc.pick(_own.get(key, key))


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id):
		return
	_said[id] = true
	if Fx.main:
		Say.tell(run, key, col)


func draw_world(c: Node2D) -> void:
	for i in pts.size():
		var p: Vector2 = pts[i]
		var is_won: bool = won[i]
		var pulse := 0.5 + 0.5 * sin(_t * 3.0 + float(i))
		# camp: a palisade square with a flag (red while rival, gold once won)
		var flag := UI.GOLD if is_won else RED
		var r := Rect2(p + Vector2(-44, -30), Vector2(88, 60))
		DrawKit.rect(c, r, Color("a88858"))
		DrawKit.rect(c, r, UI.INK, false, 3.0)
		DrawKit.line(c, p + Vector2(0, -30), p + Vector2(0, -80), UI.INK, 4.0)
		DrawKit.poly(c, PackedVector2Array([p + Vector2(0, -80), p + Vector2(38, -68), p + Vector2(0, -56)]), flag)
		if not is_won:
			DrawKit.circle_line(c, p, RING, Color(UI.GOLD, 0.4 + 0.3 * pulse), 4.0, 40)
			DrawKit.disc(c, p, RING, Color(UI.GOLD, 0.07))
			# progress arc around the camp
			DrawKit.arc(c, p, RING - 10.0, -PI * 0.5, -PI * 0.5 + TAU * float(prog[i]), 40, UI.GREEN, 6.0)
	# the fortress: closed (red ring) until every camp is won
	var col := Color(UI.GOLD, 0.5 + 0.3 * sin(_t * 4.0)) if open else Color(RED, 0.6)
	DrawKit.circle_line(c, fort, 190.0, col, 5.0, 48)
