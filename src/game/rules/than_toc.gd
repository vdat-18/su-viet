extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
## Episode rule "than_toc" (ep21, Tết Kỷ Dậu 1789): the lightning march.
##
## The world is a long road from Tam Điệp (south, bottom of the map) to Thăng Long (north, top).
## Each wave is the garrison of one fort on that road, taken in order: Gián Khẩu, then Hà Hồi,
## then Ngọc Hồi with the boss. Each leg has a march clock. Reaching the fort in time catches the
## garrison before it is ready (game rule: they are slowed for a few seconds); arriving late lets
## reinforcements come in. Being late never loses the battle: it only makes it harder and costs
## the speed reward, because the lesson is "speed wins", not "hurry or fail".
##
## History used (docs/research/ep21_quangtrung1789.md and the ep21 codex cards): the army left
## Tam Điệp on the night of 30 Tết, took Gián Khẩu, Nguyệt Quyết, Nhật Tảo (merged into one fort
## here, and the text says so), reached Hà Hồi on mùng 3 (garrison surrendered or scattered),
## broke Ngọc Hồi (iron spikes, land mines) on mùng 5 and entered Thăng Long that afternoon:
## about five days. Clock lengths, reinforcements and the "not ready" slow-down are game rules.

const WORLD := Vector2(1600.0, 4000.0)   # tall map: walk north up the road
const START := Vector2(800.0, 3720.0)     # Tam Điệp
const CITY := Vector2(800.0, 140.0)       # Thăng Long gate (only drawn: the march ends at Ngọc Hồi)
const ARRIVE_R := 400.0                   # this close to a fort = "arrived"
const ALERT_R := 470.0                    # garrisons wake up when the hero or an ally gets this close
const DAZE_TIME := 4.0                    # on-time arrival: garrison slowed this long
const DAZE_MUL := 0.45
const MEET_R := 300.0                     # fighting the garrison this close also counts as "arrived"
const STRINGS := "res://src/data/ui/rule_than_toc.json"

## one leg per wave; the last one is the boss wave (Ngọc Hồi, Tôn Sĩ Nghị)
const POSTS := [
	{"key": "gk", "p": Vector2(760.0, 2750.0), "time": 20.0, "extra": {"light": 2, "archer": 1}},
	{"key": "hh", "p": Vector2(840.0, 1750.0), "time": 22.0, "extra": {"light": 2, "archer": 1, "heavy": 1}},
	{"key": "nh", "p": Vector2(800.0, 700.0), "time": 24.0, "extra": {"light": 3, "heavy": 1}},
]

## terrain for the long map (fractions of the world size; r, w of lines and wall t are fractions
## of the world HEIGHT, as in src/data/maps.json). Pure scenery: no historical claim.
const LAYOUT := [
	{"type": "road", "pts": [[0.5, 1.0], [0.5, 0.93], [0.47, 0.8], [0.475, 0.69], [0.52, 0.56], [0.525, 0.44], [0.5, 0.3], [0.5, 0.175], [0.5, 0.0]], "w": 0.016},
	# Gián Khẩu: a small palisade, open to the south and north along the road
	{"type": "palisade", "arc": [0.475, 0.6875, 0.1, 0.035, -60, 60], "t": 0.0035},
	{"type": "palisade", "arc": [0.475, 0.6875, 0.1, 0.035, 120, 240], "t": 0.0035},
	# Hà Hồi: a bigger palisade
	{"type": "palisade", "arc": [0.525, 0.4375, 0.125, 0.045, -65, 65], "t": 0.0035},
	{"type": "palisade", "arc": [0.525, 0.4375, 0.125, 0.045, 115, 245], "t": 0.0035},
	{"type": "hut", "x": 0.6, "y": 0.43, "r": 0.007},
	# Ngọc Hồi: an earth rampart ring with gates, iron-spike fields in front (codex c21_ngoc_hoi)
	{"type": "rampart", "arc": [0.5, 0.175, 0.15, 0.06, 0, 360], "gaps": [[62, 118], [242, 298], [168, 192], [-12, 12]], "t": 0.005},
	{"type": "stakes", "x": 0.3, "y": 0.255, "w": 0.24, "h": 0.03},
	{"type": "stakes", "x": 0.7, "y": 0.255, "w": 0.24, "h": 0.03},
	{"type": "hut", "x": 0.44, "y": 0.16, "r": 0.007},
	{"type": "hut", "x": 0.57, "y": 0.19, "r": 0.007},
	# Thăng Long wall with its gate on the road
	{"type": "wall", "pts": [[0.0, 0.035], [0.44, 0.035]], "t": 0.006},
	{"type": "wall", "pts": [[0.56, 0.035], [1.0, 0.035]], "t": 0.006},
	# countryside
	{"type": "forest", "x": 0.18, "y": 0.86, "w": 0.24, "h": 0.06},
	{"type": "forest", "x": 0.84, "y": 0.62, "w": 0.2, "h": 0.07},
	{"type": "forest", "x": 0.15, "y": 0.5, "w": 0.2, "h": 0.08},
	{"type": "forest", "x": 0.86, "y": 0.3, "w": 0.18, "h": 0.06},
	{"type": "forest", "x": 0.16, "y": 0.2, "w": 0.18, "h": 0.05},
	{"type": "marsh", "x": 0.8, "y": 0.82, "w": 0.2, "h": 0.05},
	{"type": "marsh", "x": 0.22, "y": 0.36, "w": 0.18, "h": 0.04},
	{"type": "grass", "x": 0.3, "y": 0.95, "w": 0.14, "h": 0.03},
	{"type": "grass", "x": 0.74, "y": 0.5, "w": 0.14, "h": 0.03},
	{"type": "grass", "x": 0.3, "y": 0.62, "w": 0.12, "h": 0.03},
	{"type": "rock", "x": 0.12, "y": 0.72, "r": 0.009},
	{"type": "rock", "x": 0.88, "y": 0.45, "r": 0.01},
	{"type": "rock", "x": 0.9, "y": 0.9, "r": 0.009},
	{"type": "rock", "x": 0.1, "y": 0.28, "r": 0.01},
	{"type": "rock", "x": 0.7, "y": 0.72, "r": 0.008},
]

var run
var leg := -1                 # index into POSTS (= run.cycle, capped)
var clock := 0.0              # seconds left to reach the current fort
var arrived := false
var alerted := false          # garrison left its fort / fights back
var late := false
var daze_t := 0.0
var taken: Array = [false, false, false]
var on_time := 0              # legs reached before the clock ran out
var _str: Dictionary = {}
var _t := 0.0
var _mm_done := false


## Small marker layer drawn on top of run.gd's minimap: forts (blue = enemy, gold = taken) and the city.
class MapMarks extends Control:
	var rule

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var k := Vector2(size.x / rule.WORLD.x, size.y / rule.WORLD.y)
		draw_rect(Rect2(rule.CITY * k - Vector2(8, 3), Vector2(16, 6)), Color("b8562f"))
		for i in rule.POSTS.size():
			var p: Vector2 = rule.POSTS[i]["p"] * k
			var col: Color = UI.GOLD if rule.taken[i] else Color("2f5d8a")
			draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), col)
			draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), UI.INK, false, 1.5)
			if i == rule.leg and not rule.taken[i]:
				DrawKit.circle_line(self, p, 9.0, UI.GOLD, 2.0, 16)


# ---------------------------------------------------------------- hooks
func configure(r) -> void:
	run = r
	run.WW = WORLD.x
	run.WH = WORLD.y


func setup(r) -> void:
	run = r
	_load_strings()
	_relayout()
	run.player.position = START
	run.player.heading = -PI * 0.5
	if run.army and run.army.has_method("_place_on_slots"):
		run.army._place_on_slots()  # allies stand around the hero at the new start


func on_wave_start(c: int) -> void:
	leg = mini(c, POSTS.size() - 1)
	clock = float(POSTS[leg]["time"])
	arrived = false
	alerted = false
	late = false
	daze_t = 0.0
	if c == 0:
		Fx.main.toast(_s("tt_intro"), UI.GOLD)
	Fx.main.toast(_s("tt_leg") % [_name(leg), int(clock)], UI.INK)
	if c == 0:
		# the history line comes a moment later, so children are not given three toasts at once
		get_tree().create_timer(3.8, false).timeout.connect(_history_toast)


func _history_toast() -> void:
	if _playing():
		Fx.main.toast(_s("tt_intro_history"), UI.GREEN)


func _playing() -> bool:
	return is_inside_tree() and run != null and str(run.get("state")) != "end"
	if str(POSTS[leg]["key"]) == "nh":
		Fx.main.toast(_s("tt_leg_nh"), UI.RED)


func update(delta: float) -> void:
	_t += delta
	if not _mm_done:
		_mm_done = true
		_fit_minimap()
	if leg < 0 or taken[leg] or run.tut >= 0:
		return  # the controls tutorial pauses the march (waves do not start during it either)
	daze_t = maxf(0.0, daze_t - delta)
	var post: Vector2 = POSTS[leg]["p"]
	if not arrived:
		clock -= delta
		if run.player.position.distance_to(post) < ARRIVE_R or _near_garrison(MEET_R):
			arrived = true  # at the fort, or already fighting its garrison on the road
			alerted = true
			if not late:
				on_time += 1
				daze_t = DAZE_TIME
				Fx.main.toast(_s("tt_on_time"), UI.GREEN)
				run._float_text(post + Vector2(-60, -120), _s("tt_hud_arrived"), UI.GOLD)
				Sfx.play("good")
		elif clock <= 0.0 and not late:
			late = true
			alerted = true
			_reinforce()
	if not alerted and _garrison_stirred(post):
		alerted = true


func on_spawn(u) -> void:
	if leg < 0 or u.team != 1:
		return
	var post: Vector2 = POSTS[leg]["p"]
	u.set_meta("tt_leg", leg)
	if u.is_boss:
		u.position = post + Vector2(0.0, -70.0)  # Tôn Sĩ Nghị waits inside Ngọc Hồi, not at a map edge
	u.set_meta("tt_spot", post + Vector2(randf_range(-130.0, 130.0), randf_range(-110.0, 110.0)))


## where the next enemy squad comes in: at the current fort; reinforcements come from the north
func entry_point() -> Vector2:
	if leg < 0:
		return Vector2.INF
	var post: Vector2 = POSTS[leg]["p"]
	if late:
		return post + Vector2(randf_range(-80.0, 80.0), -300.0)
	return post + Vector2(randf_range(-60.0, 60.0), randf_range(-60.0, 40.0))


## a garrison that is not alerted stays in its fort; once alerted and still far away, it marches
## straight down the road (the squads' wide flanking swing would pin it against its own palisade)
func enemy_desired(e, desired: Vector2, _delta: float) -> Vector2:
	if not e.has_meta("tt_leg") or int(e.get_meta("tt_leg")) != leg:
		return desired
	if run.squads and run.squads.is_routing(e):
		return desired
	if alerted:
		var goal: Vector2 = run.player.position
		if e.position.distance_to(goal) > 520.0 and run.terrain:
			return run.terrain.path_dir(e.position, goal) * e.speed
		return desired
	var to: Vector2 = (e.get_meta("tt_spot") as Vector2) - e.position
	if to.length() < 24.0:
		return Vector2.ZERO
	return to.normalized() * e.speed * 0.5


func enemy_speed_mul(e) -> float:
	if daze_t > 0.0 and e.has_meta("tt_leg") and int(e.get_meta("tt_leg")) == leg:
		return DAZE_MUL
	return 1.0


func on_cycle_done(c: int) -> void:
	var i := mini(c, POSTS.size() - 1)
	if run.boss_cycle and not run.boss_dead:
		return  # boss still alive: the fort is not taken yet
	if taken[i]:
		return
	taken[i] = true
	if not arrived and not late:
		on_time += 1  # garrison beaten before the clock ran out: that is on time too
		arrived = true
	var post: Vector2 = POSTS[i]["p"]
	Fx.main.toast(_s("tt_taken_" + str(POSTS[i]["key"])), UI.GOLD)
	run._float_text(post + Vector2(-50, -150), _name(i) + "!", UI.GOLD)
	run._particle(post, Color(1.0, 0.85, 0.3, 1.0), 18)
	if run.boss_dead:
		_speed_reward()


## stars: speed counts (needs the stars_mod hook in run._end_run, see the agent notes)
func stars_mod(stars: int) -> int:
	if on_time >= POSTS.size():
		return mini(3, stars + 1)
	if on_time == 0:
		return maxi(1, stars - 1)
	return stars


func hud_text() -> String:
	if leg < 0:
		return ""
	# two short lines: the HUD corner is shared with the side objective and the troop buttons
	var lines: Array = [_s("tt_hud_leg") % [leg + 1, POSTS.size(), _name(leg)] + " · " + _s("tt_hud_ontime") % on_time]
	if taken[leg]:
		pass
	elif arrived:
		lines.append(_s("tt_hud_arrived"))
	elif late:
		lines.append(_s("tt_hud_late"))
	else:
		lines.append(_s("tt_hud_clock") % int(ceil(maxf(clock, 0.0))))
	return "\n".join(lines)


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	var f: Font = UI.FONT_STRONG
	# the march route, dashed, from Tam Điệp to Thăng Long
	var route: Array = [START]
	for p in POSTS:
		route.append(p["p"])
	route.append(CITY + Vector2(0, 60))
	for k in route.size() - 1:
		_dashes(c, route[k], route[k + 1], Color(UI.GOLD, 0.55) if k > leg else Color(UI.PAPER, 0.35))
	# Tam Điệp camp
	_flag(c, START + Vector2(70, 10), UI.RED)
	_label(c, f, START + Vector2(70, 50), _s("tt_name_td"), _s("tt_date_td"))
	# forts
	for i in POSTS.size():
		var p: Vector2 = POSTS[i]["p"]
		var active: bool = i == leg and not taken[i]
		if active:
			var pulse := 0.5 + 0.5 * sin(_t * 4.0)
			DrawKit.circle_line(c, p, ARRIVE_R, Color(UI.GOLD, 0.25 + 0.35 * pulse), 5.0, 72)
		_tower(c, p + Vector2(0, -20), taken[i])
		var date := _s("tt_date_" + str(POSTS[i]["key"])) if str(POSTS[i]["key"]) != "gk" else ""
		_label(c, f, p + Vector2(0, 70), _name(i), date)
	# Thăng Long gate
	_gate(c, CITY)
	_label(c, f, CITY + Vector2(0, 100), _s("tt_name_tl"), _s("tt_date_tl"))


func draw_spot(o: Node2D) -> void:
	if leg < 0 or taken[leg] or run.player == null:
		return
	var post: Vector2 = POSTS[leg]["p"]
	# clock ring over the fort: shrinks as time runs out
	if not arrived and not late:
		var frac := clampf(clock / float(POSTS[leg]["time"]), 0.0, 1.0)
		var cp := post + Vector2(0, -150)
		var col := UI.GREEN.lerp(UI.RED, 1.0 - frac)
		DrawKit.disc(o, cp, 30.0, Color(UI.PAPER, 0.92))
		DrawKit.arc(o, cp, 24.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 32, col, 9.0)
		DrawKit.circle_line(o, cp, 30.0, UI.INK, 3.0, 32)
		var f: Font = UI.FONT_STRONG
		var txt := str(int(ceil(maxf(clock, 0.0))))
		o.draw_string(f, cp + Vector2(-30, 8), txt, HORIZONTAL_ALIGNMENT_CENTER, 60, 22, UI.INK)


## Guide arrow next to the hero pointing at the fort.
func draw_near(o: Node2D) -> void:
	if leg < 0 or taken[leg] or run.player == null:
		return
	var post: Vector2 = POSTS[leg]["p"]
	var d: Vector2 = post - run.player.position
	if not arrived and d.length() > ARRIVE_R:
		var dir := d.normalized()
		var base: Vector2 = run.player.position + dir * 78.0
		var tri := PackedVector2Array([base + dir * 22.0, base + dir.orthogonal() * 13.0, base - dir.orthogonal() * 13.0])
		DrawKit.poly(o, tri, Color(UI.GOLD, 0.9))
		DrawKit.pline(o, PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), UI.INK, 2.5)


func _dashes(c: Node2D, a: Vector2, b: Vector2, col: Color) -> void:
	var L := a.distance_to(b)
	var dir := (b - a) / maxf(L, 0.001)
	var s := 0.0
	while s < L:
		DrawKit.line(c, a + dir * s, a + dir * minf(s + 26.0, L), col, 6.0)
		s += 52.0


## a watchtower: wooden posts, a platform and a thatched roof, with a flag on top
func _tower(c: Node2D, p: Vector2, won: bool) -> void:
	var wood := Color("7a4a26")
	var thatch := Color("c7963f")
	for x in [-26.0, 26.0]:
		DrawKit.line(c, p + Vector2(x, 40), p + Vector2(x * 0.7, -30), UI.INK, 9.0)
		DrawKit.line(c, p + Vector2(x, 40), p + Vector2(x * 0.7, -30), wood, 5.0)
	DrawKit.line(c, p + Vector2(-24, 20), p + Vector2(22, -12), wood, 4.0)
	var deck := Rect2(p + Vector2(-34, -40), Vector2(68, 14))
	DrawKit.rect(c, deck, wood)
	DrawKit.rect(c, deck, UI.INK, false, 3.0)
	var roof := PackedVector2Array([p + Vector2(-42, -40), p + Vector2(0, -78), p + Vector2(42, -40)])
	DrawKit.poly(c, roof, thatch)
	DrawKit.pline(c, PackedVector2Array([roof[0], roof[1], roof[2], roof[0]]), UI.INK, 3.0)
	# enemy fort: their colour; taken: a gold flag with a tick
	var fc: Color = Color.from_string(str(run.mode.get("faction_color", "#2f5d8a")), UI.INDIGO) if not won else UI.GOLD
	_flag(c, p + Vector2(0, -78), fc)
	if won:
		DrawKit.pline(c, PackedVector2Array([p + Vector2(8, -116), p + Vector2(15, -108), p + Vector2(30, -124)]), UI.INK, 4.0)


func _flag(c: Node2D, foot: Vector2, col: Color) -> void:
	var top := foot + Vector2(0, -56)
	DrawKit.line(c, foot, top, UI.INK, 4.0)
	var wave := sin(_t * 5.0 + foot.x) * 4.0
	var cloth := PackedVector2Array([top, top + Vector2(40, 8 + wave), top + Vector2(0, 24)])
	DrawKit.poly(c, cloth, col)
	DrawKit.pline(c, PackedVector2Array([cloth[0], cloth[1], cloth[2]]), UI.INK, 2.5)


## Thăng Long gate house over the gap in the wall
func _gate(c: Node2D, p: Vector2) -> void:
	var brick := Color("b8562f")
	var body := Rect2(p + Vector2(-110, -20), Vector2(220, 70))
	DrawKit.rect(c, body, brick)
	DrawKit.rect(c, body, UI.INK, false, 4.0)
	var arch := Rect2(p + Vector2(-34, 4), Vector2(68, 46))
	DrawKit.rect(c, arch, Color("3b2416"))
	var roof := PackedVector2Array([p + Vector2(-130, -20), p + Vector2(-90, -62), p + Vector2(90, -62), p + Vector2(130, -20)])
	DrawKit.poly(c, roof, Color("7d8fa6"))
	DrawKit.pline(c, PackedVector2Array([roof[0], roof[1], roof[2], roof[3], roof[0]]), UI.INK, 4.0)


func _label(c: Node2D, f: Font, at: Vector2, title: String, sub: String) -> void:
	var w := 260.0
	c.draw_string_outline(f, at + Vector2(-w * 0.5, 0), title, HORIZONTAL_ALIGNMENT_CENTER, w, 28, 7, UI.INK)
	c.draw_string(f, at + Vector2(-w * 0.5, 0), title, HORIZONTAL_ALIGNMENT_CENTER, w, 28, UI.PAPER)
	if sub != "":
		c.draw_string_outline(f, at + Vector2(-w * 0.5, 26), sub, HORIZONTAL_ALIGNMENT_CENTER, w, 20, 6, UI.INK)
		c.draw_string(f, at + Vector2(-w * 0.5, 26), sub, HORIZONTAL_ALIGNMENT_CENTER, w, 20, UI.GOLD)


# ---------------------------------------------------------------- helpers
## late: the fort calls for help; extra soldiers join the queue and enter from the north
func _reinforce() -> void:
	var extra: Dictionary = POSTS[leg]["extra"]
	for k in extra:
		for i in int(extra[k]):
			run.wave_queue.append(k)
	run.spawn_timer = minf(run.spawn_timer, 0.8)
	Fx.main.toast(_s("tt_late") % _name(leg), UI.RED)
	Sfx.play("horn", 0.9, 0.8)


## true when the hero is within r of a living soldier of the current fort
func _near_garrison(r: float) -> bool:
	for e in run.enemies:
		if is_instance_valid(e) and e.has_meta("tt_leg") and int(e.get_meta("tt_leg")) == leg and e.position.distance_to(run.player.position) < r:
			return true
	return false


## the garrison wakes up when someone gets close or one of them is hurt
func _garrison_stirred(post: Vector2) -> bool:
	if run.player.position.distance_to(post) < ALERT_R:
		return true
	if run.army and run.army.nearest_ally(post, ALERT_R * 0.8) != null:
		return true
	for e in run.enemies:
		if is_instance_valid(e) and e.has_meta("tt_leg") and int(e.get_meta("tt_leg")) == leg and e.hp < e.max_hp:
			return true
	return false


func _speed_reward() -> void:
	var n := POSTS.size()
	var grade := 3 if on_time >= n else (2 if on_time >= n - 1 else 1)
	var bonus := [0, 3, 8, 15][grade] as int
	run.run_merit += bonus
	Fx.main.toast(_s("tt_speed") % [on_time, n, _s("tt_grade_%d" % grade), bonus], UI.GOLD)
	if run.bot:
		print("BOT than_toc on_time=%d/%d grade=%d" % [on_time, n, grade])


## Replace the episode's map with the long south-north road. Uses terrain.gd's own builders, in
## the same order as terrain.setup(); if any is missing, the normal map from maps.json stays.
func _relayout() -> void:
	var t = run.terrain
	if t == null:
		return
	for m in ["_feature", "_ensure_reachable", "_bucket_solids", "_bake", "_build_nav", "_scatter", "_make_children"]:
		if not t.has_method(m):
			return
	for k in ["zones", "solids", "trees", "clumps", "entries", "flows", "buckets"]:
		if t.get(k) == null:
			return
	for k in ["zones", "solids", "trees", "clumps", "entries"]:
		(t.get(k) as Array).clear()
	(t.get("flows") as Dictionary).clear()
	(t.get("buckets") as Dictionary).clear()
	t.set("start", START)
	t.set("target_hint", Vector2.ZERO)
	for f in LAYOUT:
		t.call("_feature", f)
	for p in POSTS:
		(t.get("entries") as Array).append(p["p"])
	t.call("_ensure_reachable", false)
	t.call("_bucket_solids")
	t.call("_bake")
	t.call("_build_nav")
	t.call("_scatter")
	t.call("_make_children")
	t.queue_redraw()


## run.gd sizes its minimap 224 px wide with the world's shape, which is 560 px tall here and covers
## the left of the screen: make it narrow, and add the fort markers on top.
func _fit_minimap() -> void:
	if run.ui == null:
		return
	for ch in run.ui.get_children():
		# the minimap is the Control with a "run" property shaped like this tall world
		if ch is Control and ch.get("run") == run and (ch as Control).size.y > (ch as Control).size.x * 1.5:
			var mm := ch as Control
			if mm.size.y > 270.0:
				mm.size = Vector2(104.0, 104.0 * WORLD.y / WORLD.x)
			var marks := MapMarks.new()
			marks.rule = self
			marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mm.add_child(marks)
			marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # follows the minimap if run.gd resizes it
			return


func _name(i: int) -> String:
	return _s("tt_name_" + str(POSTS[i]["key"]))


## Strings: Loc first (it merges src/data/ui/*.json); our own file as a fallback.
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
