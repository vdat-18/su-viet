extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "tien_nhanh" (ep26, Spring 1975 and reunification): reconnect the roads fast.
##
## The level is a metaphor (docs/research/ep26_thongnhat1975.md: "the bridge/landslide level is a
## metaphor"), so this rule is game design, not a battle. Three road posts sit in the west, on
## three roads that all lead to one bridge (the defended object). Each post has a clock that starts
## when it opens. Stand at an open post for a moment to connect it: a column of helpers walks along
## that road to the bridge (on time: two helpers, late: one). Connecting a post also opens the next
## one at once; otherwise it opens when its wave starts. Being late never loses: it only makes the
## column smaller and costs the speed reward.
## Only the three toast facts are history, and they come from the episode text: the Central Highlands
## campaign (4-24 March), the Ho Chi Minh Campaign (17:00 on 26 April), 30 April 1975 and 1976.
## The roads, clocks, columns and numbers are game rules, not real figures.

const POSTS := [Vector2(0.55, 0.15), Vector2(0.62, 0.5), Vector2(0.5, 0.88)]  # fractions of the world
const BRIDGE := Vector2(0.2, 0.4)
const TIMES := [30.0, 32.0, 34.0]      # seconds from opening to "late"
const CAP_R := 150.0                   # stand this close to connect
const CAP_TIME := 2.0                  # seconds of standing
const MAX_EXTRA := 5                   # helpers added by columns never exceed this many in total
const STRINGS := "res://src/data/ui/rule_tien_nhanh.json"

var run
var pts: Array = []                    # world positions of the posts
var bridge := Vector2.ZERO
var opened: Array = [false, false, false]
var clock: Array = [0.0, 0.0, 0.0]
var joined: Array = [false, false, false]
var on_time_p: Array = [false, false, false]
var cap: Array = [0.0, 0.0, 0.0]
var columns: Array = []                # {from, t, n, late}
var extra := 0
var on_time := 0
var _t := 0.0
var _str: Dictionary = {}
var _rewarded := false


func setup(r) -> void:
	run = r
	_load_strings()
	var ws := Vector2(run.WW, run.WH)
	for q in POSTS:
		pts.append((q as Vector2) * ws)
	bridge = BRIDGE * ws


func on_wave_start(c: int) -> void:
	var i := mini(c, POSTS.size() - 1)
	if c == 0:
		Say.tell(run, "tn_intro", UI.GOLD)
	_open(i, c > 0)  # the first road is named by the order above and by the HUD


func _open(i: int, announce: bool) -> void:
	if opened[i]:
		return
	opened[i] = true
	clock[i] = float(TIMES[i])
	if announce:
		Say.tell(run, "tn_open", UI.INK, [i + 1, int(clock[i])])


func update(delta: float) -> void:
	_t += delta
	if run.tut >= 0 or run.player == null:
		return
	var pp: Vector2 = run.player.position
	for i in POSTS.size():
		if not opened[i] or joined[i]:
			continue
		clock[i] = maxf(clock[i] - delta, -1.0)
		if clock[i] <= 0.0 and clock[i] > -0.5:
			clock[i] = -1.0
			Say.tell(run, "tn_late", UI.RED, [i + 1])
		if pp.distance_to(pts[i]) < CAP_R:
			cap[i] = minf(cap[i] + delta, CAP_TIME)
			if cap[i] >= CAP_TIME:
				_join(i)
		else:
			cap[i] = maxf(cap[i] - delta * 0.5, 0.0)
	_march(delta)


func _join(i: int) -> void:
	joined[i] = true
	var late: bool = clock[i] <= 0.0
	if not late:
		on_time += 1
		on_time_p[i] = true
	var n := 1 if late else 2
	columns.append({"from": pts[i], "t": 0.0, "n": n, "late": late})
	run._particle(pts[i], Color(1.0, 0.85, 0.3, 1.0), 16)
	Sfx.play("good")
	var count := 0
	for j in joined:
		if j:
			count += 1
	Say.note(run, "tn_hist_%d" % clampi(count, 1, 3))
	if i + 1 < POSTS.size() and not opened[i + 1]:
		_open(i + 1, false)
	if count >= POSTS.size():
		_reward()
		return
	var next := _next_open()  # one message: what is done and where to go now
	if next >= 0:
		Say.tell(run, "tn_connected", UI.GREEN, [next + 1])
	else:
		Say.tell(run, "tn_connected_last", UI.GREEN, [i + 1])


## The open road with the least time left (late ones last), -1 when none waits.
func _next_open() -> int:
	var best := -1
	for i in POSTS.size():
		if not opened[i] or joined[i]:
			continue
		if best < 0 or clock[i] > 0.0 and (clock[best] <= 0.0 or clock[i] < clock[best]):
			best = i
	return best


## helpers appear one by one at the post and walk to the army near the bridge
func _march(delta: float) -> void:
	for c in columns:
		c["t"] = float(c["t"]) + delta
	if run.army == null or not run.army.has_method("_spawn_ally"):
		columns.clear()
		return
	for c in columns:
		var n: int = int(c["n"])
		if n > 0 and float(c["t"]) >= 0.0 and extra < MAX_EXTRA:
			c["n"] = n - 1
			c["t"] = -0.6
			extra += 1
			run.army._spawn_ally(str(run.army._most_missing_type()), (c["from"] as Vector2) + Vector2(randf_range(-30.0, 30.0), randf_range(-30.0, 30.0)))
		elif n > 0 and extra >= MAX_EXTRA:
			c["n"] = 0
	columns = columns.filter(func(c): return int(c["n"]) > 0)


func _reward() -> void:
	if _rewarded:
		return
	_rewarded = true
	var n := POSTS.size()
	var grade := 3 if on_time >= n else (2 if on_time >= n - 1 else 1)
	var bonus := [0, 3, 8, 15][grade] as int
	run.run_merit += bonus
	Say.tell(run, "tn_all", UI.GOLD, [on_time, bonus])
	if run.bot:
		print("BOT tien_nhanh on_time=%d/%d grade=%d t=%.1f" % [on_time, n, grade, run.time_total])


func hud_text() -> String:
	var line := _s("tn_hud") % joined.count(true)
	var i := _next_open()
	if i < 0:
		return line
	return line + "\n" + (_s("tn_hud_open") % [i + 1, int(ceil(clock[i]))] if clock[i] > 0.0 else _s("tn_hud_late") % (i + 1))


func hud_icon() -> String:
	return "flag"


func hud_ratio() -> float:
	return float(joined.count(true)) / float(POSTS.size())


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	if pts.is_empty():
		return
	var f: Font = UI.FONT_STRONG
	for i in POSTS.size():
		var col := Color(UI.GOLD, 0.7) if joined[i] else (Color(UI.PAPER, 0.5) if opened[i] else Color(UI.INK, 0.25))
		_dashes(c, pts[i], bridge, col)
	_bridge(c)
	_label(c, f, bridge + Vector2(0, 110), _s("tn_bridge"), UI.PAPER)
	for i in POSTS.size():
		_post(c, f, i)


func draw_spot(o: Node2D) -> void:
	if pts.is_empty():
		return
	for i in POSTS.size():
		if not opened[i] or joined[i]:
			continue
		# clock ring above the post
		var cp: Vector2 = pts[i] + Vector2(0, -140)
		var frac := clampf(clock[i] / float(TIMES[i]), 0.0, 1.0)
		DrawKit.disc(o, cp, 28.0, Color(UI.PAPER, 0.92))
		DrawKit.arc(o, cp, 22.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 32, UI.GREEN.lerp(UI.RED, 1.0 - frac), 8.0)
		DrawKit.circle_line(o, cp, 28.0, UI.INK, 3.0, 32)
		o.draw_string(UI.FONT_STRONG, cp + Vector2(-28, 8), str(int(ceil(maxf(clock[i], 0.0)))), HORIZONTAL_ALIGNMENT_CENTER, 56, 20, UI.INK)


## Guide arrow to the nearest open post.
func draw_near(o: Node2D) -> void:
	if pts.is_empty() or run.player == null:
		return
	var pp: Vector2 = run.player.position
	var best := -1
	for i in POSTS.size():
		if opened[i] and not joined[i] and (best < 0 or pp.distance_to(pts[i]) < pp.distance_to(pts[best])):
			best = i
	if best >= 0 and pp.distance_to(pts[best]) > CAP_R * 1.5:
		var dir: Vector2 = (pts[best] - pp).normalized()
		var base: Vector2 = pp + dir * 78.0
		var tri := PackedVector2Array([base + dir * 22.0, base + dir.orthogonal() * 13.0, base - dir.orthogonal() * 13.0])
		DrawKit.poly(o, tri, Color(UI.GOLD, 0.9))
		DrawKit.pline(o, PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), UI.INK, 2.5)


func _post(c: Node2D, f: Font, i: int) -> void:
	var p: Vector2 = pts[i]
	var active: bool = opened[i] and not joined[i]
	if active:
		var pulse := 0.5 + 0.5 * sin(_t * 4.0)
		DrawKit.circle_line(c, p, CAP_R, Color(UI.GOLD, 0.25 + 0.35 * pulse), 5.0, 64)
		if cap[i] > 0.0:
			DrawKit.arc(c, p, CAP_R - 14.0, -PI * 0.5, -PI * 0.5 + TAU * cap[i] / CAP_TIME, 48, UI.GREEN, 8.0)
	# a wooden signpost with a flag: gold when connected, grey when still closed
	var flag := UI.GOLD if joined[i] else (UI.RED if opened[i] else Color(0.55, 0.55, 0.55))
	DrawKit.line(c, p + Vector2(0, 30), p + Vector2(0, -60), UI.INK, 9.0)
	DrawKit.line(c, p + Vector2(0, 30), p + Vector2(0, -60), Color("7a4a26"), 5.0)
	var top := p + Vector2(0, -60)
	var wave := sin(_t * 5.0 + p.x) * 4.0
	var cloth := PackedVector2Array([top, top + Vector2(46, 9 + wave), top + Vector2(0, 28)])
	DrawKit.poly(c, cloth, flag)
	DrawKit.pline(c, PackedVector2Array([cloth[0], cloth[1], cloth[2], cloth[0]]), UI.INK, 2.5)
	if joined[i]:
		DrawKit.pline(c, PackedVector2Array([p + Vector2(-22, -20), p + Vector2(-12, -8), p + Vector2(8, -34)]), UI.INK, 5.0)
	_label(c, f, p + Vector2(0, 62), _s("tn_name") % (i + 1), UI.PAPER)


func _bridge(c: Node2D) -> void:
	var wood := Color("7a4a26")
	var body := Rect2(bridge + Vector2(-120, -26), Vector2(240, 52))
	DrawKit.rect(c, body, wood)
	DrawKit.rect(c, body, UI.INK, false, 4.0)
	for k in 7:
		var x := -100.0 + k * 33.0
		DrawKit.line(c, bridge + Vector2(x, -24), bridge + Vector2(x, 24), Color(UI.INK, 0.6), 2.0)
	DrawKit.line(c, bridge + Vector2(-120, -26), bridge + Vector2(120, -26), UI.INK, 6.0)
	DrawKit.line(c, bridge + Vector2(-120, 26), bridge + Vector2(120, 26), UI.INK, 6.0)


func _dashes(c: Node2D, a: Vector2, b: Vector2, col: Color) -> void:
	var L := a.distance_to(b)
	var dir := (b - a) / maxf(L, 0.001)
	var s := 0.0
	while s < L:
		DrawKit.line(c, a + dir * s, a + dir * minf(s + 24.0, L), col, 5.0)
		s += 50.0


func _label(c: Node2D, f: Font, at: Vector2, title: String, col: Color) -> void:
	var w := 260.0
	c.draw_string_outline(f, at + Vector2(-w * 0.5, 0), title, HORIZONTAL_ALIGNMENT_CENTER, w, 26, 7, UI.INK)
	c.draw_string(f, at + Vector2(-w * 0.5, 0), title, HORIZONTAL_ALIGNMENT_CENTER, w, 26, col)


# ---------------------------------------------------------------- strings
func _s(key: String) -> String:
	var s := Loc.t(key)
	if s != key:
		return s
	var e: Variant = _str.get(key)
	if e is Dictionary:
		return str((e as Dictionary).get(Loc.lang, (e as Dictionary).get("vi", key)))
	return key


func _load_strings() -> void:
	if not FileAccess.file_exists(STRINGS):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STRINGS))
	if parsed is Dictionary:
		_str = parsed
