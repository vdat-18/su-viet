extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
## Episode rule "tong_khoi_nghia" (ep24, August Revolution 1945).
##
## The General Uprising was a mass movement, so the game is NOT about beating crowds.
## The places and dates come from docs/research/ep24_cachmang1945.md: Hanoi 19/8, Hue 23/8,
## Saigon and the South 25/8, and the ceremony at Ba Dinh Square on 2/9/1945 at 14:00.
## How it plays:
## - Four gathering places lie on a road, lit one at a time in date order.
## - Stand in the glowing ring: people join and the "momentum" bar fills (allies help).
## - A blocking squad inside the ring slows this a lot, so the hero pushes it back.
## - When Hanoi, Hue and Saigon have all risen, the last ring is Ba Dinh. Filling it starts the
##   ceremony beat (the Declaration, 2 September 1945) and the level is won.
## The positions, the rates and the "blocking squads" are game design, not history.
## The last wave (the "great whirlwind") waits and never comes if the ceremony is reached first.

const STR_PATH := "res://src/data/ui/rule_tong_khoi_nghia.json"
# id, position (fraction of the world), label key, name key; in date order (matches maps.json ep24)
const PLACES := [
	["hanoi", Vector2(0.3, 0.32), "tkn_place_hanoi", "tkn_name_hanoi"],
	["hue", Vector2(0.46, 0.68), "tkn_place_hue", "tkn_name_hue"],
	["saigon", Vector2(0.66, 0.32), "tkn_place_saigon", "tkn_name_saigon"],
	["badinh", Vector2(0.88, 0.5), "tkn_place_badinh", "tkn_name_badinh"],
]
const RING_R := 150.0
const RATE := 0.16          # progress/s with the hero in the ring (about 6 s)
const BLOCK_MUL := 0.25     # ... when an enemy stands in the ring
const ALLY_RATE := 0.015    # per ally in the ring (up to 4)
const SOFT_RATE := 0.012    # people also trickle in on their own at the lit place
const HURT_MUL := 0.75      # gentle for children
const END_DELAY := 3.2
const INK := UI.INK
const RED := UI.RED

var run
var S: Dictionary = {}
var idx := 0                          # index of the lit place
var prog: Array = [0.0, 0.0, 0.0, 0.0]
var blocked := false
var in_ring := false
var finished := false
var _end_t := 0.0
var _time := 0.0
var _told_block := false
var _told_wait := false


func _s(key: String) -> String:
	if S.has(key):
		return Loc.pick(S[key])
	return Loc.t(key)


func _w(f: Vector2) -> Vector2:
	return Vector2(f.x * run.WW, f.y * run.WH)


func _place(i: int) -> Vector2:
	return _w(PLACES[i][1])


func _toast(text: String, col: Color) -> void:
	if Fx.main and not run.bot:
		Fx.main.toast(text, col)


func setup(r) -> void:
	run = r
	if FileAccess.file_exists(STR_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STR_PATH))
		if parsed is Dictionary:
			S = parsed


func momentum() -> float:
	var t := 0.0
	for p in prog:
		t += float(p)
	return t / float(PLACES.size())


# ---------------------------------------------------------------- hooks
func on_wave_start(c: int) -> void:
	if c == 0:
		_toast(_s("tkn_intro"), UI.GREEN)
	elif run.boss_cycle and not finished and not _told_wait:
		_told_wait = true
		_toast(_s("tkn_wait_boss"), UI.GOLD)


func bot_goal() -> Vector2:
	if finished:
		return Vector2.INF
	return _place(idx)


func hurt_mul(_dmg: float, _src) -> float:
	return HURT_MUL


## Blocking squads come in from the side of the lit place, a good way off the hero.
func entry_point() -> Vector2:
	if finished:
		return Vector2.INF
	var c := _place(idx)
	var side := -1.0 if randf() < 0.5 else 1.0
	var p := c + Vector2(randf_range(-80.0, 80.0), side * randf_range(420.0, 520.0))
	p.x = clampf(p.x, 80.0, run.WW - 80.0)
	p.y = clampf(p.y, 80.0, run.WH - 80.0)
	if p.distance_to(run.player.position) < 450.0:
		return Vector2.INF
	return p


func update(delta: float) -> void:
	_time += delta
	if finished:
		_end_t += delta
		return
	var c := _place(idx)
	var pp: Vector2 = run.player.position
	in_ring = pp.distance_to(c) < RING_R
	blocked = false
	for e in run.enemies:
		if is_instance_valid(e) and e.hp > 0.0 and e.position.distance_to(c) < RING_R + 30.0:
			blocked = true
			break
	var rate := SOFT_RATE
	if in_ring:
		rate += RATE
	if run.army:
		var n := 0
		for a in run.army.allies:
			if is_instance_valid(a) and a.position.distance_to(c) < RING_R:
				n += 1
		rate += ALLY_RATE * mini(n, 4)
	if blocked:
		rate *= BLOCK_MUL
		if in_ring and not _told_block:
			_told_block = true
			_toast(_s("tkn_blocked"), UI.GOLD)
	prog[idx] = minf(1.0, float(prog[idx]) + rate * delta)
	if in_ring and int(_time * 3.0) != int((_time - delta) * 3.0):
		run._particle(c + Vector2.from_angle(randf() * TAU) * randf_range(20.0, RING_R * 0.8), UI.GOLD, 2)
	# keep the last wave (the whirlwind) waiting until the ceremony is done
	if run.boss_cycle:
		run.spawn_timer = maxf(run.spawn_timer, 0.4)
	if float(prog[idx]) >= 1.0:
		_place_done(c)


func _place_done(c: Vector2) -> void:
	var name_key: String = PLACES[idx][3]
	if idx < PLACES.size() - 1:
		_toast(_s("tkn_joined") % _s(name_key), UI.GREEN)
		run._float_text(c + Vector2(-70.0, -120.0), _s("tkn_ft_joined"), UI.GOLD)
		run.run_merit += 2
		Sfx.play("horn", 1.1, 1.3)
		run._particle(c, UI.GOLD, 16)
		idx += 1
		_toast(_s("tkn_next") % _s(PLACES[idx][3]), UI.GOLD)
		if run.bot:
			print("BOT tong_khoi_nghia joined %s t=%.1f" % [name_key, run.time_total])
	else:
		finished = true
		_end_t = 0.0
		run.run_merit += 5
		_toast(_s("tkn_ceremony"), UI.GOLD)
		run._float_text(c + Vector2(-70.0, -140.0), _s("tkn_ft_ceremony"), UI.GOLD)
		Sfx.play("horn", 0.9, 1.1)
		Fx.shake(6.0)
		run._particle(c, RED, 24)
		if run.bot:
			print("BOT tong_khoi_nghia ceremony t=%.1f" % run.time_total)


func end_check() -> int:
	if finished and _end_t >= END_DELAY:
		return 1
	return 0


func hud_text() -> String:
	if finished:
		return _s("tkn_hud_done")
	var pct := int(round(momentum() * 100.0))
	if blocked and in_ring:
		return _s("tkn_hud_block") % pct
	return _s("tkn_hud") % [pct, _s(PLACES[idx][3])]


# ---------------------------------------------------------------- drawing
func draw_spot(o: Node2D) -> void:
	if run == null:
		return
	for i in PLACES.size():
		_draw_place(o, i)


func _draw_place(o: Node2D, i: int) -> void:
	var c := _place(i)
	var lit := i == idx and not finished
	var done_i: bool = i < idx or finished
	var alpha := 0.9 if (lit or done_i) else 0.35
	if lit:
		var pulse := 0.5 + 0.5 * sin(_time * 4.0)
		DrawKit.disc(o, c, RING_R, Color(UI.GOLD, 0.08 + 0.05 * pulse))
		DrawKit.circle_line(o, c, RING_R, Color(UI.GOLD, 0.6 + 0.3 * pulse), 4.0, 48)
		# progress arc just inside the ring
		DrawKit.arc(o, c, RING_R - 12.0, -PI * 0.5, -PI * 0.5 + TAU * float(prog[i]), 48, UI.GREEN, 7.0)
	# flag on a pole; raised once the place has risen
	var base := c + Vector2(0.0, 16.0)
	var top := base + Vector2(0.0, -80.0)
	DrawKit.line(o, base, top, INK, 6.0)
	DrawKit.line(o, base, top, Color("7a4a26"), 3.0)
	var fy := 6.0 if done_i else 40.0
	var pts := PackedVector2Array()
	for k in 7:
		var x := 50.0 * k / 6.0
		pts.append(top + Vector2(x, fy + sin(_time * 5.0 - x * 0.1) * 4.0 * x / 50.0))
	for k in range(6, -1, -1):
		var x := 50.0 * k / 6.0
		pts.append(top + Vector2(x, fy + 32.0 + sin(_time * 5.0 - x * 0.1) * 4.0 * x / 50.0))
	DrawKit.strip(o, pts, Color(RED, alpha))
	pts.append(pts[0])
	DrawKit.pline(o, pts, Color(INK, alpha), 2.5)
	if done_i or lit:
		DrawKit.disc(o, top + Vector2(25.0, fy + 16.0), 6.0, Color(UI.GOLD, alpha))
	# name and date label
	var f: Font = UI.FONT_STRONG
	var txt := _s(PLACES[i][2])
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var tp := base + Vector2(-w * 0.5, 32.0)
	DrawKit.rect(o, Rect2(tp + Vector2(-8.0, -20.0), Vector2(w + 16.0, 28.0)), Color(0.96, 0.9, 0.74, alpha))
	DrawKit.rect(o, Rect2(tp + Vector2(-8.0, -20.0), Vector2(w + 16.0, 28.0)), Color(INK, alpha), false, 2.0)
	o.draw_string(f, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)
