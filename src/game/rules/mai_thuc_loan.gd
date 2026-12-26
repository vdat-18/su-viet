extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "mai_thuc_loan" (ep07): the siege of Tong Binh (Phung Hung, late 8th century).
##
## The history lesson (docs/research/ep07_maithucloan_phunghung.md, codex c07_phung_hung):
## Phung Hung and his brother Phung Hai besieged the protectorate seat at Tong Binh; the governor
## Cao Chinh Binh fell ill and died during the siege, and Phung Hung entered the seat. TRUE.
## The sources say nothing about supply convoys or about the cause of the illness.
## GAME DESIGN, NOT HISTORY: supply convoys walk to the citadel gate; the hero (or allies)
## intercepting one tightens the siege; each convoy cut leaves the governor weaker when he
## appears; a convoy that gets in adds a guard to the garrison. Numbers are game numbers.
## The Mai Thuc Loan "lychee porters" story is a doubted legend and is NOT used here.

const CITADEL := Vector2(0.70, 0.27)      # world fractions
const GATE_OFF := Vector2(0.0, 95.0)      # gate below the citadel centre
const STARTS := [Vector2(0.97, 0.90), Vector2(0.55, 0.97), Vector2(0.97, 0.62)]
const CONVOY_SPEED := 52.0
const CATCH_R := 80.0
const FIRST_AT := 3.0
const EVERY := 13.0
const MAX_ACTIVE := 2
const WEAKEN := 0.09                      # boss health lost per convoy cut
const MAX_CUT := 5

var run
var convoys: Array = []                   # {p, from, t, id}
var cut := 0
var fed := 0
var cd := FIRST_AT
var _t := 0.0
var _said := {}
var _n := 0


func _gate() -> Vector2:
	return Vector2(run.WW, run.WH) * CITADEL + GATE_OFF


func setup(r) -> void:
	run = r


func _s(key: String) -> String:
	return Loc.t(key)


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id):
		return
	_said[id] = true
	if Fx.main:
		Say.tell(run, key, col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "mt_rule_intro", UI.GREEN)
	elif run.boss_cycle:
		_say("boss", "mt_rule_boss", UI.GOLD)


func entry_point() -> Vector2:
	# the garrison sorties from the gate
	return _gate() + Vector2(randf_range(-60.0, 60.0), randf_range(10.0, 50.0))


func on_spawn(u) -> void:
	if u.is_boss and run.boss_hp_saved < 0.0:
		u.hp = u.max_hp * (1.0 - WEAKEN * mini(cut, MAX_CUT))


func bot_goal() -> Vector2:
	var best := Vector2.INF
	var bd := 1e9
	for c in convoys:
		var d: float = (c["p"] as Vector2).distance_to(run.player.position)
		if d < bd:
			bd = d
			best = c["p"]
	return best


func update(delta: float) -> void:
	_t += delta
	var gate := _gate()
	if not run.boss_spawned:
		cd -= delta
		if cd <= 0.0 and convoys.size() < MAX_ACTIVE:
			cd = EVERY
			var from: Vector2 = (STARTS[_n % STARTS.size()] as Vector2) * Vector2(run.WW, run.WH)
			_n += 1
			convoys.append({"p": from, "id": _n})
	var pp: Vector2 = run.player.position
	for c in convoys.duplicate():
		var p: Vector2 = c["p"]
		p = p.move_toward(gate, CONVOY_SPEED * delta)
		c["p"] = p
		var caught := pp.distance_to(p) < CATCH_R
		if not caught and run.army:
			for a in run.army.allies:
				if is_instance_valid(a) and a.position.distance_to(p) < CATCH_R * 0.8:
					caught = true
					break
		if caught:
			convoys.erase(c)
			cut += 1
			run._particle(p, UI.GOLD, 14)
			Sfx.play("good", 0.9, 1.1)
			run._float_text(p + Vector2(0, -50), _s("mt_rule_cut"), UI.GOLD)
			run.player.hp = minf(run.player.max_hp, run.player.hp + run.player.max_hp * 0.08)
			if run.bot:
				print("BOT mai_thuc_loan cut=%d t=%.1f" % [cut, run.time_total])
		elif p.distance_to(gate) < 8.0:
			convoys.erase(c)
			fed += 1
			run._float_text(gate + Vector2(0, -40), _s("mt_rule_fed"), UI.RED)
			if not run.boss_spawned:
				run._spawn("light", entry_point())


func hud_text() -> String:
	var line := _s("mt_rule_hud") % [cut, fed]
	if not convoys.is_empty():
		line += "\n" + _s("mt_rule_hud_go")
	return line


func hud_icon() -> String:
	return "cart"


func hud_ratio() -> float:
	return -1.0


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	var ctr := Vector2(run.WW, run.WH) * CITADEL
	var wall := Color("8d7b5c")
	var r := Rect2(ctr - Vector2(130, 95), Vector2(260, 190))
	DrawKit.rect(c, r, Color(wall, 0.55))
	DrawKit.rect(c, r, UI.INK, false, 5.0)
	# battlements
	for i in 9:
		DrawKit.rect(c, Rect2(r.position + Vector2(8 + i * 28.0, -12), Vector2(16, 14)), Color(wall, 0.9))
	# gate
	var g := _gate()
	DrawKit.rect(c, Rect2(g + Vector2(-26, -14), Vector2(52, 20)), Color("3a2a1a"))
	DrawKit.rect(c, Rect2(g + Vector2(-26, -14), Vector2(52, 20)), UI.INK, false, 3.0)
	# flag of the garrison
	DrawKit.line(c, ctr + Vector2(0, -20), ctr + Vector2(0, -90), UI.INK, 5.0)
	DrawKit.poly(c, PackedVector2Array([ctr + Vector2(2, -90), ctr + Vector2(46, -76), ctr + Vector2(2, -62)]), Color("3b5a8c"))
	# siege ring: tighter with every convoy cut
	var rad := 330.0 - 26.0 * minf(cut, MAX_CUT)
	DrawKit.circle_line(c, ctr, rad, Color(UI.GOLD, 0.35), 3.0, 72)
	for k in MAX_CUT:
		var a := -PI * 0.5 + TAU * k / float(MAX_CUT)
		var q := ctr + Vector2.from_angle(a) * rad
		DrawKit.disc(c, q, 9.0, Color(UI.GOLD, 0.95) if k < cut else Color(UI.GOLD, 0.2))
		DrawKit.circle_line(c, q, 9.0, UI.INK, 2.0, 14)
	# convoys
	for cv in convoys:
		var p: Vector2 = cv["p"]
		var pulse := 0.5 + 0.5 * sin(_t * 5.0)
		DrawKit.disc(c, p, CATCH_R, Color(UI.GOLD, 0.08))
		DrawKit.circle_line(c, p, CATCH_R, Color(UI.GOLD, 0.4 + 0.4 * pulse), 4.0, 36)
		DrawKit.rect(c, Rect2(p + Vector2(-20, -10), Vector2(40, 20)), Color("8a5a2b"))
		DrawKit.rect(c, Rect2(p + Vector2(-20, -10), Vector2(40, 20)), UI.INK, false, 3.0)
		DrawKit.disc(c, p + Vector2(-12, 12), 6.0, UI.INK)
		DrawKit.disc(c, p + Vector2(12, 12), 6.0, UI.INK)
		DrawKit.disc(c, p + Vector2(-6, -16), 8.0, Color("d9c27a"))
		DrawKit.disc(c, p + Vector2(8, -16), 8.0, Color("d9c27a"))
