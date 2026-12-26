extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "tap_hop" (ep04 Hai Ba Trung, 40-43): rally the people to the uprising.
##
## The history lesson (docs/research/ep04_haibatrung.md): after the rising at the Hat river
## mouth, Lac lords and people from many places joined, and the rebels marched on the Han
## strongholds. In the game:
## - several banner posts (Lac lords' bases) stand on the rebels' side of the map;
## - stand at a post (gold ring) to rally it. Allies standing there help. When the ring is
##   full, the post joins: it sends two allied soldiers, heals the hero a little and raises morale;
## - each cleared wave, the news also spreads and the nearest post joins by itself;
## - every joined post lowers the damage the hero takes a little (morale);
## - the last wave (Governor To Dinh) only comes once enough posts have joined, or after a short wait.
## The number of posts, positions, rates and bonuses are game design, not history.

var run

# banner posts as fractions of the world size (see src/data/maps.json, ep04)
const POSTS := [[0.19, 0.5], [0.31, 0.2], [0.31, 0.8], [0.52, 0.3], [0.52, 0.72]]
const NEED := 3                        # posts needed before the governor's wave comes
const RALLY_R := 95.0                  # stand this close to rally
const RALLY_TIME := 2.5                # seconds with the hero in the ring
const ALLY_RATE := 0.35                # an ally in the ring adds this much of the hero's rate (up to 3)
const MORALE := 0.06                   # less damage taken per joined post
const MAX_MORALE := 0.3
const MAX_ALLIES := 12
const WAIT_BOSS := 30.0                # the governor comes anyway after this wait

const CLOTH := Color("c0392b")
const POLE := Color("7a4a26")

var posts: Array = []                  # {p, prog, joined, pulse}
var joined := 0
var boss_wait := 0.0
var _said := {}
var _own: Dictionary = {}
var _t := 0.0


func setup(r) -> void:
	run = r
	var ws := Vector2(run.WW, run.WH)
	for q in POSTS:
		posts.append({"p": Vector2(float(q[0]), float(q[1])) * ws, "prog": 0.0, "joined": false, "pulse": 0.0})


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "rule_tap_hop_intro", UI.GREEN)
	elif run.boss_cycle and joined < NEED:
		_say("wait", "rule_tap_hop_wait", UI.GOLD)


func on_cycle_done(_cycle: int) -> void:
	# the news spreads: the nearest post joins on its own
	var best := -1
	var bd := 1e9
	for i in posts.size():
		if posts[i]["joined"]:
			continue
		var d: float = (posts[i]["p"] as Vector2).distance_to(run.player.position)
		if d < bd:
			bd = d
			best = i
	if best >= 0:
		_join(best, true)
	if run.bot:
		print("BOT tap_hop joined=%d t=%.1f" % [joined, run.time_total])


func update(delta: float) -> void:
	_t += delta
	var pp: Vector2 = run.player.position
	for i in posts.size():
		var po: Dictionary = posts[i]
		po["pulse"] = float(po["pulse"]) + delta
		if po["joined"]:
			continue
		var p: Vector2 = po["p"]
		var rate := 0.0
		if pp.distance_to(p) < RALLY_R:
			rate = 1.0
		if run.army:
			var n := 0
			for a in run.army.allies:
				if is_instance_valid(a) and a.position.distance_to(p) < RALLY_R:
					n += 1
			rate += ALLY_RATE * mini(n, 3)
		if rate > 0.0:
			po["prog"] = float(po["prog"]) + delta * rate / RALLY_TIME
			if float(po["prog"]) >= 1.0:
				_join(i, false)
		else:
			po["prog"] = maxf(0.0, float(po["prog"]) - delta * 0.15)
	# the governor's wave waits until enough posts have joined
	if run.boss_cycle and not run.boss_spawned and joined < NEED:
		boss_wait += delta
		if boss_wait < WAIT_BOSS:
			run.spawn_timer = maxf(run.spawn_timer, 0.4)


func _join(i: int, by_news: bool) -> void:
	var po: Dictionary = posts[i]
	if po["joined"]:
		return
	po["joined"] = true
	po["prog"] = 1.0
	joined += 1
	var p: Vector2 = po["p"]
	run._particle(p, UI.GOLD, 14)
	Sfx.play("horn", 0.9, 1.1)
	run._float_text(p + Vector2(0, -70), _s("rule_tap_hop_joined_short"), UI.GOLD)
	if run.army and run.army.has_method("_spawn_ally") and run.army.alive_count() < MAX_ALLIES:
		for k in 2:
			var at := p + Vector2(randf_range(-50, 50), randf_range(-50, 50))
			run.army._spawn_ally("spear" if k == 0 else "archer", at)
	if not by_news and is_instance_valid(run.player):
		run.player.hp = minf(run.player.max_hp, run.player.hp + run.player.max_hp * 0.15)
	_say("first", "rule_tap_hop_first", UI.GREEN)
	if joined >= NEED:
		_say("enough", "rule_tap_hop_enough", UI.GOLD)
	if run.bot:
		print("BOT tap_hop post %d joined (%s) total=%d t=%.1f" % [i, "news" if by_news else "rally", joined, run.time_total])


func hurt_mul(_dmg: float, _src) -> float:
	return 1.0 - minf(MAX_MORALE, MORALE * joined)


func hud_text() -> String:
	var line := _s("rule_tap_hop_hud") % [joined, posts.size()]
	if run.boss_cycle and joined < NEED:
		line += "\n" + _s("rule_tap_hop_hud_need") % NEED
	return line


func hud_icon() -> String:
	return "flag"


func hud_ratio() -> float:
	return clampf(float(joined) / float(NEED), 0.0, 1.0)


## UI string: Loc first; fall back to our own file
func _s(key: String) -> String:
	var v := Loc.t(key)
	if v != key:
		return v
	if _own.is_empty():
		var f := FileAccess.open("res://src/data/ui/rule_tap_hop.json", FileAccess.READ)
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


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	for po in posts:
		var p: Vector2 = po["p"]
		var t: float = float(po["pulse"])
		if po["joined"]:
			DrawKit.circle_line(c, p, RALLY_R * 0.55, Color(UI.GREEN, 0.35), 3.0, 28)
			_flag(c, p, t, 1.0)
		else:
			var pr := float(po["prog"])
			var pulse := 0.5 + 0.5 * sin(t * 4.0)
			DrawKit.disc(c, p, RALLY_R, Color(UI.GOLD, 0.07))
			DrawKit.circle_line(c, p, RALLY_R, Color(UI.GOLD, 0.35 + 0.3 * pulse), 4.0, 40)
			if pr > 0.0:
				DrawKit.arc(c, p, RALLY_R - 8.0, -PI * 0.5, -PI * 0.5 + TAU * pr, 40, UI.GREEN, 7.0)
			_flag(c, p, t, 0.45)


func _flag(c: Node2D, p: Vector2, t: float, k: float) -> void:
	var top := p + Vector2(0, -64)
	DrawKit.line(c, p + Vector2(0, 8), top, UI.INK, 7.0)
	DrawKit.line(c, p + Vector2(0, 8), top, POLE, 4.0)
	var w := 6.0 * sin(t * 3.0)
	var cloth := PackedVector2Array([top, top + Vector2(40, 6 + w), top + Vector2(34, 22 + w), top + Vector2(0, 28)])
	DrawKit.poly(c, cloth, Color(CLOTH, 0.45 + 0.55 * k))
	var edge := cloth.duplicate()
	edge.append(edge[0])
	DrawKit.pline(c, edge, UI.INK, 2.5)
	DrawKit.disc(c, p + Vector2(0, 8), 8.0, UI.INK)
	DrawKit.disc(c, p + Vector2(0, 8), 5.5, Color(POLE, 0.9))
