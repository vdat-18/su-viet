extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "rach_gam" (ep20, Rach Gam - Xoai Mut, January 1785): the river ambush.
##
## What the sources say (docs/research/ep20_taysonraygam.md, episode text): Nguyen Hue lured the
## Siamese with small raids and feigned peace talks; he chose a stretch of the Tien River about
## 7 km long from Rach Gam to Xoai Mut; two naval units hidden in the Rach Gam and Xoai Mut
## branches rushed out to block the head and the tail of the fleet while cannon on both banks fired.
## The research gives NO tide, no ship counts we can trust and no position of the two branches
## relative to each other, so none are claimed: the picture is a diagram.
## GAME DESIGN, NOT HISTORY: the meter, the lookout ring, the damage and slow numbers, the fire
## and ram effects, and which creek mouth is drawn where.
## How it plays: every wave, the fleet sails in. The meter shows how much of the fleet is inside
## the stretch between the two creek mouths. Stand in the lookout ring to signal the two hidden
## wings; the fuller the stretch, the harder the blow. Too early = a weak blow. Waiting too
## long = the wings spring by themselves, weaker.
## Test bot: it never walks to the lookout (enemies are always near it), so with --bot the wings
## spring by themselves at the "perfect" moment (no run.gd change needed).

const STR_PATH := "res://src/data/ui/rule_rach_gam.json"
const REACH := [0.30, 0.82]            # x fractions of the world: the ambush stretch
const GATE_A_X := 0.30                 # creek mouth on the top bank
const GATE_B_X := 0.82                 # creek mouth on the bottom bank
const RING := Vector2(0.255, 0.27)     # lookout, fractions of the world
const RING_R := 85.0
const RING_TIME := 0.6                 # seconds in the ring to give the signal
const READY := 0.7                     # fleet fraction that counts as "perfect"
const MIN_IN := 3                      # at least this many boats in the stretch for "perfect"
const AUTO_AFTER := 18.0               # wings spring by themselves this long after the first boat entered
const TRAVEL := 0.9                    # seconds for the wings to reach the fleet
const SLOW_MUL := 0.5
const SLOW_TIME := 7.0
const BOSS_FRAC := 0.12                # the commander only takes this much of his hp
const INK := UI.INK

var run
var S: Dictionary = {}
var sprung := false
var spring_t := 0.0
var quality := 0.0
var meter := 0.0
var in_count := 0
var ring_prog := 0.0
var first_in_t := -1.0
var wave_t := 0.0
var slowed: Dictionary = {}            # instance id -> seconds left
var burning: Dictionary = {}           # instance id -> {u, t}
var applied := false
var wings: Array = []                  # {from, to}
var splashes: Array = []               # {p, age, ram}
var hits := 0
var _t := 0.0
var _said := {}
var _cycle := 0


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
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Say.tell(run, key, col)


func _toast(key: String, col: Color) -> void:
	if not run.bot and Fx.main:
		Say.tell(run, key, col)


func _x0() -> float:
	return float(REACH[0]) * run.WW


func _x1() -> float:
	return float(REACH[1]) * run.WW


func _ring() -> Vector2:
	return Vector2(RING.x * run.WW, RING.y * run.WH)


func _gate_a() -> Vector2:
	return Vector2(GATE_A_X * run.WW, run._bank_top())


func _gate_b() -> Vector2:
	return Vector2(GATE_B_X * run.WW, run._bank_bot())


func on_wave_start(cycle: int) -> void:
	_cycle = cycle
	sprung = false
	applied = false
	first_in_t = -1.0
	wave_t = 0.0
	ring_prog = 0.0
	meter = 0.0
	in_count = 0
	wings.clear()
	if cycle == 0:
		_say("intro", "rg_intro", UI.GREEN)


func _fleet_stats() -> void:
	var total: int = run.wave_queue.size()
	in_count = 0
	for e in run.enemies:
		if not is_instance_valid(e) or e.hp <= 0.0:
			continue
		total += 1
		if e.position.x >= _x0() and e.position.x <= _x1():
			in_count += 1
	meter = float(in_count) / float(maxi(total, 1))


func update(delta: float) -> void:
	_t += delta
	wave_t += delta
	for k in slowed.keys():
		slowed[k] = float(slowed[k]) - delta
		if float(slowed[k]) <= 0.0:
			slowed.erase(k)
	for k in burning.keys():
		burning[k]["t"] = float(burning[k]["t"]) - delta
		if float(burning[k]["t"]) <= 0.0 or not is_instance_valid(burning[k]["u"]):
			burning.erase(k)
	for s in splashes:
		s["age"] = float(s["age"]) + delta
	splashes = splashes.filter(func(s): return float(s["age"]) < 0.6)
	if sprung:
		spring_t += delta
		if not applied and spring_t >= TRAVEL:
			_strike()
		if spring_t > TRAVEL + 3.0:
			wings.clear()
		return
	_fleet_stats()
	if in_count > 0 and first_in_t < 0.0:
		first_in_t = wave_t
	if in_count >= MIN_IN and meter >= READY:
		_say("ready", "rg_ready", UI.GOLD)
	var pp: Vector2 = run.player.position
	if pp.distance_to(_ring()) < RING_R and in_count > 0:
		ring_prog += delta / RING_TIME
		if ring_prog >= 1.0:
			_spring(false)
			return
	else:
		ring_prog = maxf(0.0, ring_prog - delta * 0.5)
	if run.bot and in_count >= MIN_IN and meter >= READY:
		_spring(false)
	elif first_in_t >= 0.0 and wave_t - first_in_t > AUTO_AFTER:
		_spring(true)


func _spring(auto: bool) -> void:
	sprung = true
	spring_t = 0.0
	applied = false
	hits = 0
	quality = clampf((meter - 0.3) / (READY - 0.3), 0.0, 1.0)
	if auto:
		quality = minf(quality, 0.5)
	var perfect := in_count >= MIN_IN and meter >= READY and not auto
	Sfx.play("horn", 0.7, 0.9)
	var ym: float = (run._bank_top() + run._bank_bot()) * 0.5
	wings = [
		{"from": _gate_a(), "to": Vector2(_x0() + 70.0, ym)},
		{"from": _gate_b(), "to": Vector2(_x1() - 70.0, ym)},
	]
	if auto:
		_toast("rg_late", UI.RED)
	elif perfect:
		_toast("rg_perfect", UI.GOLD)
	elif meter >= 0.45:
		_toast("rg_good", UI.GOLD)
	else:
		_toast("rg_early", UI.RED)
	_say("lesson", "rg_lesson", UI.INDIGO)
	if run.bot:
		print("BOT rach_gam spring cycle=%d meter=%.2f in=%d q=%.2f auto=%s t=%.1f" % [_cycle, meter, in_count, quality, str(auto), run.time_total])


func _strike() -> void:
	applied = true
	var frac := lerpf(0.12, 0.5, quality)
	for e in run.enemies.duplicate():
		if not is_instance_valid(e) or e.hp <= 0.0:
			continue
		if e.position.x < _x0() or e.position.x > _x1():
			continue
		var d: float = e.max_hp * (BOSS_FRAC * lerpf(0.5, 1.0, quality) if e.is_boss else frac)
		var id: int = e.get_instance_id()
		slowed[id] = SLOW_TIME
		burning[id] = {"u": e, "t": SLOW_TIME * 0.6}
		var ram: bool = e.position.x < _x0() + 140.0 or e.position.x > _x1() - 140.0
		splashes.append({"p": e.position, "age": 0.0, "ram": ram})
		hits += 1
		run._particle(e.position, Color(1.0, 0.55, 0.2, 0.95), 8)
		run._float_text(e.position + Vector2(0, -e.radius - 16.0), _s("rg_ram") if ram else _s("rg_fire"), UI.RED)
		run._damage_enemy(e, maxf(d, 1.0), true)
	Sfx.play("boom", 0.6, 1.0)
	Fx.shake(4.0)
	if run.bot:
		print("BOT rach_gam strike hit=%d" % hits)


func enemy_speed_mul(e) -> float:
	if slowed.has(e.get_instance_id()):
		return SLOW_MUL
	return 1.0


func hud_text() -> String:
	if sprung:
		return _s("rg_hud_done")
	if in_count == 0:
		return _s("rg_hud_wait")
	var line := _s("rg_hud") % int(round(meter * 100.0))
	if in_count >= MIN_IN and meter >= READY:
		line += "\n" + _s("rg_hud_go")
	return line


func hud_icon() -> String:
	return "boat"


func hud_ratio() -> float:
	return -1.0 if sprung else clampf(meter, 0.0, 1.0)


# ---------------------------------------------------------------- drawing
func _label(c: Node2D, at: Vector2, txt: String, size: int, col: Color) -> void:
	var f: Font = UI.FONT_STRONG
	c.draw_string_outline(f, at, txt, HORIZONTAL_ALIGNMENT_CENTER, 220, size, 6, INK)
	c.draw_string(f, at, txt, HORIZONTAL_ALIGNMENT_CENTER, 220, size, col)


func draw_world(c: Node2D) -> void:
	var top: float = run._bank_top()
	var bot: float = run._bank_bot()
	# the two ends of the stretch: dashed lines across the river
	for x in [_x0(), _x1()]:
		var y := top
		while y < bot:
			DrawKit.line(c, Vector2(x, y), Vector2(x, minf(y + 16.0, bot)), Color(UI.GOLD, 0.45), 3.0)
			y += 30.0
	_inlet(c, _gate_a(), -1.0, _s("rg_gate_a"))
	_inlet(c, _gate_b(), 1.0, _s("rg_gate_b"))
	_label(c, Vector2((_x0() + _x1()) * 0.5 - 110.0, top + 34.0), _s("rg_stretch"), 18, Color(UI.GOLD, 0.85))
	# lookout ring
	var rp := _ring()
	var ready_now := (not sprung) and in_count >= MIN_IN and meter >= READY
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	var col := UI.GREEN if ready_now else UI.GOLD
	if sprung:
		col = Color(UI.GOLD, 0.35)
	DrawKit.disc(c, rp, RING_R, Color(col, 0.08 + (0.1 * pulse if ready_now else 0.0)))
	DrawKit.circle_line(c, rp, RING_R, Color(col, 0.4 + 0.4 * pulse if ready_now else 0.45), 4.0, 40)
	if ring_prog > 0.0 and not sprung:
		DrawKit.arc(c, rp, RING_R - 8.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(ring_prog, 0.0, 1.0), 40, UI.GREEN, 7.0)
	# small watch tower
	DrawKit.line(c, rp + Vector2(-12, 14), rp + Vector2(-8, -18), INK, 5.0)
	DrawKit.line(c, rp + Vector2(12, 14), rp + Vector2(8, -18), INK, 5.0)
	DrawKit.rect(c, Rect2(rp + Vector2(-18, -28), Vector2(36, 12)), Color("7a4a26"))
	DrawKit.rect(c, Rect2(rp + Vector2(-18, -28), Vector2(36, 12)), INK, false, 2.5)
	_label(c, rp + Vector2(-110, RING_R + 26.0), _s("rg_lookout"), 16, UI.PAPER)
	# the two wings rushing out
	if sprung and not wings.is_empty():
		var k := clampf(spring_t / TRAVEL, 0.0, 1.0)
		var fade := 1.0 - clampf((spring_t - TRAVEL - 1.5) / 1.5, 0.0, 1.0)
		for w in wings:
			var dir: Vector2 = (w["to"] as Vector2) - (w["from"] as Vector2)
			var p: Vector2 = (w["from"] as Vector2).lerp(w["to"], k)
			var n := dir.normalized().orthogonal()
			for j in 3:
				_boat(c, p + n * (j - 1) * 46.0 - dir.normalized() * absf(j - 1) * 30.0, dir.angle(), fade)


## a creek mouth cutting into the bank; dir = -1 top bank, +1 bottom bank
func _inlet(c: Node2D, g: Vector2, dir: float, label: String) -> void:
	var depth := 42.0 * dir
	var bank := PackedVector2Array([g + Vector2(-34, 0), g + Vector2(34, 0), g + Vector2(24, depth), g + Vector2(-24, depth)])
	DrawKit.poly(c, bank, Color("3f7f8c", 0.9))
	var edge := bank.duplicate()
	edge.append(edge[0])
	DrawKit.pline(c, edge, INK, 2.5)
	if not sprung:
		# reed tufts hide the waiting boats
		for i in 5:
			var rx := g.x - 30.0 + i * 15.0
			var base := g + Vector2(rx - g.x, depth * 0.3)
			DrawKit.line(c, base, base + Vector2(sin(_t * 2.0 + i) * 4.0, -24.0), Color("5c7a3a"), 4.0)
	var ty := g.y + (-70.0 if dir < 0.0 else 84.0)
	_label(c, Vector2(g.x - 110.0, ty), label, 18, UI.PAPER)


func _boat(c: Node2D, p: Vector2, ang: float, alpha: float) -> void:
	var f := Vector2.from_angle(ang)
	var s := f.orthogonal()
	var hull := PackedVector2Array([p + f * 30.0, p + f * 10.0 + s * 12.0, p - f * 26.0 + s * 10.0, p - f * 26.0 - s * 10.0, p + f * 10.0 - s * 12.0])
	DrawKit.poly(c, hull, Color(UI.GOLD.darkened(0.2), alpha))
	var edge := hull.duplicate()
	edge.append(edge[0])
	DrawKit.pline(c, edge, Color(INK, alpha), 2.5)
	DrawKit.line(c, p, p + Vector2(0, -22), Color(INK, alpha), 3.0)
	DrawKit.poly(c, PackedVector2Array([p + Vector2(0, -22), p + Vector2(18, -15), p + Vector2(0, -8)]), Color(UI.RED, alpha))


func draw_spot(o: Node2D) -> void:
	# fleet meter just under the top bank, along the stretch
	if not sprung:
		var w := _x1() - _x0()
		var r := Rect2(_x0(), run._bank_top() + 46.0, w, 14.0)
		DrawKit.rect(o, r, Color(INK, 0.55))
		DrawKit.rect(o, Rect2(r.position, Vector2(w * clampf(meter, 0.0, 1.0), r.size.y)), Color(UI.GREEN if meter >= READY else UI.GOLD, 0.9))
		var sweet := r.position.x + w * READY
		DrawKit.rect(o, Rect2(sweet, r.position.y - 4.0, r.end.x - sweet, r.size.y + 8.0), Color(UI.GREEN, 0.25))
		DrawKit.line(o, Vector2(sweet, r.position.y - 6.0), Vector2(sweet, r.end.y + 6.0), UI.PAPER, 3.0)
		DrawKit.rect(o, r, INK, false, 2.5)


func overlay_active() -> bool:
	return not burning.is_empty() or not splashes.is_empty()


func draw_overlay(o: Node2D) -> void:
	# fire on the hit boats
	for id in burning:
		var u: Variant = burning[id]["u"]
		if not is_instance_valid(u):
			continue
		var up: Vector2 = (u as Node2D).position
		var rad: float = (u as Unit).radius
		for j in 4:
			var ph := _t * 7.0 + j * 1.7 + float(int(id) % 7)
			var fp := up + Vector2((j - 1.5) * rad * 0.35, -rad * 0.2 - 8.0 * absf(sin(ph)))
			var hgt := 14.0 + 8.0 * sin(ph * 1.3)
			DrawKit.poly(o, PackedVector2Array([fp + Vector2(-6, 0), fp + Vector2(6, 0), fp + Vector2(0, -hgt)]), Color(1.0, 0.45, 0.12, 0.85))
			DrawKit.poly(o, PackedVector2Array([fp + Vector2(-3, 0), fp + Vector2(3, 0), fp + Vector2(0, -hgt * 0.55)]), Color(1.0, 0.85, 0.3, 0.9))
	for s in splashes:
		var a := float(s["age"]) / 0.6
		var rr := 30.0 + 60.0 * a
		var cc: Color = UI.RED if bool(s["ram"]) else Color("f08a24")
		DrawKit.circle_line(o, s["p"], rr, Color(cc, 0.8 * (1.0 - a)), 4.0, 28)
		DrawKit.disc(o, s["p"], rr * 0.6, Color(1.0, 0.85, 0.5, 0.35 * (1.0 - a)))
