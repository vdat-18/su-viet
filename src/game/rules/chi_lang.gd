extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "chi_lang" (ep18, Chi Lang 1427).
##
## The history lesson is the tactic itself: our forces hid, let the Ming relief column march
## deep into the pass, drew it onto marshy ground (sources say by feigning retreat) and then
## ambushed it. Liu Sheng (Lieu Thang) was killed there (docs/research/ep18_lamson1418.md).
##
## How it plays:
## - Each wave is a column that enters on the east road and marches west through the pass,
##   toward the marsh. While it marches it is not looking for a fight: it does not shoot.
## - If the column sees the hero (hero not hidden and close), that squad chases him: the hero
##   can "pretend to flee" toward the red flag and lure it into the trap.
## - When the head of the column reaches the red flag by the marsh, the ambush springs by
##   itself: arrows from the hidden troops in both forests, a morale shock, the column is
##   stunned for a moment, our allies charge, +5 merit.
## - Hitting the column before it is deep in the pass springs the ambush too early: the back
##   of the column (still at the pass mouth) turns round and escapes, and the rest of that
##   column never comes in. That is a game simplification and the texts say so.
## The positions below match the hand-made map in src/data/maps.json (ep18_lamson1418).

const STR_PATH := "res://src/data/ui/rule_chi_lang.json"
const ENTRY := Vector2(0.97, 0.5)          # east end of the road
const MARSH := Vector2(0.26, 0.6)          # the marsh at the west end of the pass
const TRAP := Vector2(0.315, 0.575)        # red flag: the end of the road, at the edge of the marsh
const TRAP_R := 0.13                       # * world height
const NEAR_K := 1.6                        # a strike this close to the flag still counts as on time
const PASS_X := 0.58                       # east of this the column is still at the pass mouth (the rocks)
const ZONE := Rect2(0.17, 0.36, 0.45, 0.38)  # kill zone: between the two forests and the marsh
const ROAD := [Vector2(0.97, 0.5), Vector2(0.8, 0.5), Vector2(0.6, 0.5), Vector2(0.42, 0.52), Vector2(0.34, 0.56)]
const FOREST_N := [Vector2(0.47, 0.31), Vector2(0.1, 0.08)]   # centre, half size (from maps.json)
const FOREST_S := [Vector2(0.47, 0.72), Vector2(0.11, 0.085)]
const SEE_R := 300.0
const MARCH_MAX := 95.0                    # marching pace: the column keeps its order
const VOLLEY_T := 3.2
const VOLLEY_EVERY := 0.2
const VOLLEY_DMG := 9.0
const DAZE_T := 3.0
const SHOCK := 0.4                         # squad morale lost when the ambush springs
const ROUT_AT := 0.3                       # same as squads.gd: below this a squad breaks
const FLEE_MAX := 9.0                      # a turned-back soldier stuck on rocks is removed after this
const INK := UI.INK
const RED := UI.RED
const LEAF := Color("5d7a3a")

var run
var S: Dictionary = {}
var state := "wait"       # wait -> march -> sprung (on time) or early
var columns := 0          # columns that entered so far
var good := 0             # ambushes sprung on time
var lured: Dictionary = {}    # squad group id -> true: saw the hero and is chasing him
var dazed: Dictionary = {}    # enemy instance id -> seconds left
var flee: Dictionary = {}     # enemy instance id -> seconds since it turned back
var ambushers: Array = []     # hidden troops at the forest edges (drawn, they shoot the volley)
var shots: Array = []         # volley arrows in flight {a, b, t}
var volley_t := 0.0
var tick := 0.0
var head_d := 0.0
var march_len := 1.0
var _time := 0.0
var _told_lure := false


func _s(key: String) -> String:
	if S.has(key):
		return Loc.pick(S[key])
	return Loc.t(key)


func _w(f: Vector2) -> Vector2:
	return Vector2(f.x * run.WW, f.y * run.WH)


func _toast(key: String, col: Color) -> void:
	if Fx.main and not run.bot:
		Say.tell(run, key, col)


func setup(r) -> void:
	run = r
	if FileAccess.file_exists(STR_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STR_PATH))
		if parsed is Dictionary:
			S = parsed
	march_len = maxf(1.0, _w(ENTRY).distance_to(_w(TRAP)))
	head_d = march_len
	# five hidden soldiers along the inner edge of each forest, facing the road
	for fo in [[FOREST_N, 1.0], [FOREST_S, -1.0]]:
		var c: Vector2 = _w(fo[0][0])
		var hs: Vector2 = _w(fo[0][1])
		for i in 5:
			var k := -0.7 + 0.35 * i
			var y := c.y + float(fo[1]) * hs.y * sqrt(1.0 - k * k) * 0.72
			ambushers.append(Vector2(c.x + hs.x * k, y))


# ---------------------------------------------------------------- hooks
func on_wave_start(c: int) -> void:
	state = "wait"
	lured.clear()
	flee.clear()
	dazed.clear()
	head_d = march_len
	if c == 0:
		_toast("chl_intro", UI.GREEN)
	elif c >= run.cycles:
		_toast("chl_boss", UI.RED)
	else:
		_toast("chl_next", UI.GREEN)


func entry_point() -> Vector2:
	# every squad comes down the road from the east, one after another: a column
	return _w(ENTRY) + Vector2(randf_range(-20.0, 20.0), randf_range(-30.0, 30.0))


func on_spawn(u) -> void:
	u.set_meta("chl_hp", u.hp)  # to notice the first hit on the column
	if u.is_boss:
		# the commander marches in with his column on the road (run.gd would drop him on a random edge)
		u.position = _w(ENTRY) + Vector2(0.0, randf_range(-20.0, 20.0))
		u.heading = PI
	if state == "wait":
		state = "march"
		columns += 1


func update(delta: float) -> void:
	_time += delta
	for sh in shots:
		sh["t"] = float(sh["t"]) + delta
	shots = shots.filter(func(sh): return float(sh["t"]) < 0.3)
	for id in dazed.keys():
		dazed[id] = float(dazed[id]) - delta
		if float(dazed[id]) <= 0.0:
			dazed.erase(id)
	_update_flee(delta)
	if state == "march":
		_update_march()
	if volley_t > 0.0:
		_update_volley(delta)


func enemy_desired(e, desired: Vector2, _delta: float) -> Vector2:
	if state != "march" or _alerted(e) or e.retreating:
		return desired
	# not looking for a fight yet: march along the road toward the marsh
	var goal := _w(MARSH)
	var dir: Vector2 = (goal - e.position).normalized()
	if run.terrain:
		dir = run.terrain.path_dir(e.position, goal)
	return dir * minf(e.speed, MARCH_MAX)


## zero_in.gd: a column on the march has not seen the hero, a stunned soldier cannot throw.
func unaware(e) -> bool:
	return (state == "march" and not _alerted(e)) or dazed.has(e.get_instance_id())


func enemy_speed_mul(e) -> float:
	return 0.3 if dazed.has(e.get_instance_id()) else 1.0


func hud_text() -> String:
	# kept short (about 24 letters): a long line widens the top-right panel over the wave panel
	match state:
		"march":
			return _s("chl_hud_march") % int(round(clampf(1.0 - head_d / march_len, 0.0, 1.0) * 100.0))
		"sprung":
			return _s("chl_hud_sprung") % [good, columns]
		"early":
			return _s("chl_hud_early") % [good, columns]
	return _s("chl_hud_wait")


func hud_icon() -> String:
	return "flag"


func hud_ratio() -> float:
	return clampf(1.0 - head_d / march_len, 0.0, 1.0) if state == "march" else -1.0


# ---------------------------------------------------------------- march, lure and spring
func _alerted(e) -> bool:
	return lured.has(int(e.get_meta("group", -1)))


func _update_march() -> void:
	var trap := _w(TRAP)
	var pl: Vector2 = run.player.position
	var seen: bool = run.terrain == null or not run.terrain.is_hidden(pl)
	var hit := false
	head_d = march_len
	for e in run.enemies:
		if not is_instance_valid(e):
			continue
		head_d = minf(head_d, e.position.distance_to(trap))
		if e.hp < float(e.get_meta("chl_hp", e.hp)) - 0.01:
			hit = true
		if not _alerted(e):
			e.shoot_cd = maxf(e.shoot_cd, 0.6)  # marching, bows not ready
			if seen and e.position.distance_to(pl) < SEE_R:
				lured[int(e.get_meta("group", -1))] = true
				run._float_text(e.position + Vector2(-50.0, -e.tex_h * 0.5 - 20.0), _s("chl_ft_seen"), UI.RED)
				if not _told_lure:
					_told_lure = true
					_toast("chl_lure", UI.RED)
	# our hidden troops hold their fire until the signal
	if run.army:
		for a in run.army.allies:
			if is_instance_valid(a):
				a.tgt = null
				a.retarget = 0.3
	if head_d <= TRAP_R * run.WH:
		_spring(true)
	elif hit:
		_spring(head_d <= TRAP_R * run.WH * NEAR_K)


func _in_zone(p: Vector2) -> bool:
	return Rect2(_w(ZONE.position), _w(ZONE.size)).has_point(p)


func _spring(on_time: bool) -> void:
	if on_time:
		state = "sprung"
		good += 1
		volley_t = VOLLEY_T
		tick = 0.0
		run.run_merit += 5
		run._float_text(run.player.position + Vector2(-60.0, -90.0), _s("chl_ft_bonus"), UI.GOLD)
		var boss_in := false
		for e in run.enemies:
			if is_instance_valid(e) and _in_zone(e.position):
				dazed[e.get_instance_id()] = DAZE_T
				run._float_text(e.position + Vector2(-50.0, -e.tex_h * 0.5 - 24.0), _s("chl_ft_ambush"), UI.GOLD)
				if e.is_boss:
					boss_in = true
		_shock()
		if boss_in and is_instance_valid(run.boss):
			run._damage_enemy(run.boss, run.boss.max_hp * 0.15, true)
		_toast("chl_spring_boss" if boss_in else "chl_spring", UI.GOLD)
		if run.army and run.army.has_method("command"):
			run.army.command("charge")
		Sfx.play("horn", 0.9, 1.1)
		Fx.shake(9.0)
		if run.bot:
			print("BOT chi_lang spring on_time column=%d" % columns)
	else:
		state = "early"
		# the back of the column is still at the pass mouth: it turns round and gets away
		for e in run.enemies:
			if is_instance_valid(e) and not e.is_boss and e.position.x > PASS_X * run.WW:
				e.retreating = true
				flee[e.get_instance_id()] = 0.0
				run._float_text(e.position + Vector2(-40.0, -e.tex_h * 0.5 - 20.0), _s("chl_ft_turn"), UI.PAPER)
		run.wave_queue = run.wave_queue.filter(func(k): return k == "boss")
		_toast("chl_early", UI.RED)
		Sfx.play("horn", 0.6, 0.8)
		if run.bot:
			print("BOT chi_lang spring early column=%d head_d=%d turned=%d" % [columns, int(head_d), flee.size()])


## Morale shock: squads caught in the kill zone lose heart, a weak one breaks at once.
func _shock() -> void:
	var sm = run.squads
	if sm == null or not ("squads" in sm):
		return
	for sq in sm.squads.duplicate():
		if sq["routing"]:
			continue
		var caught := false
		for m in sq["members"]:
			if is_instance_valid(m) and _in_zone(m.position):
				caught = true
				break
		if not caught:
			continue
		sq["morale"] = maxf(0.0, float(sq["morale"]) - SHOCK)
		if float(sq["morale"]) < ROUT_AT and not sq["members"].is_empty() and sm.has_method("_rout_squad"):
			sm._rout_squad(sq, "ambush", true)


func _update_volley(delta: float) -> void:
	volley_t -= delta
	tick -= delta
	if tick > 0.0:
		return
	tick = VOLLEY_EVERY
	var pool: Array = []
	for e in run.enemies:
		if is_instance_valid(e) and e.hp > 0.0 and _in_zone(e.position) and not bool(e.get_meta("routing", false)):
			pool.append(e)
	if pool.is_empty():
		return
	var e = pool[randi() % pool.size()]
	var from: Vector2 = ambushers[0]
	for a in ambushers:
		if (a as Vector2).distance_to(e.position) < from.distance_to(e.position):
			from = a
	shots.append({"a": from, "b": e.position, "t": 0.0})
	run._damage_enemy(e, VOLLEY_DMG * (1.5 if e.is_boss else 1.0), true)


func _update_flee(delta: float) -> void:
	for id in flee.keys():
		var u = instance_from_id(id)
		if u == null or not is_instance_valid(u) or not run.enemies.has(u):
			flee.erase(id)
			continue
		flee[id] = float(flee[id]) + delta
		if float(flee[id]) > FLEE_MAX:
			flee.erase(id)
			run._escape(u)


# ---------------------------------------------------------------- drawing
# Everything is drawn in draw_overlay: the terrain node is drawn over run._draw (draw_world),
# so marks drawn there would be hidden under the forest and the marsh.
func draw_spot(o: Node2D) -> void:
	var before := state in ["wait", "march"]
	if before:
		_draw_route(o)
	_draw_trap(o, before)
	for a in ambushers:
		_draw_ambusher(o, a, before)


func overlay_active() -> bool:
	return not shots.is_empty()


func draw_overlay(o: Node2D) -> void:
	for sh in shots:
		var k: float = float(sh["t"]) / 0.3
		var a: Vector2 = sh["a"]
		var b: Vector2 = sh["b"]
		var d := (b - a).normalized()
		var p := a.lerp(b, k)
		DrawKit.line(o, p - d * 26.0, p, INK, 3.0)
		DrawKit.poly(o, PackedVector2Array([p + d * 9.0, p + d.orthogonal() * 5.0, p - d.orthogonal() * 5.0]), Color("e8e2d0"))


func _draw_route(o: Node2D) -> void:
	# chevrons along the road show where the column will march
	var pts: Array = ROAD.map(func(f): return _w(f))
	var step := 120.0
	var off := fmod(_time * 40.0, step)
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d := (b - a).normalized()
		var n := d.orthogonal()
		var l := a.distance_to(b)
		var s := off
		while s < l:
			var p := a + d * s
			DrawKit.pline(o, PackedVector2Array([p - d * 10.0 + n * 12.0, p + d * 6.0, p - d * 10.0 - n * 12.0]), Color(0.96, 0.9, 0.74, 0.55), 5.0)
			s += step


func _draw_trap(o: Node2D, before: bool) -> void:
	var c := _w(TRAP)
	var r := TRAP_R * float(run.WH)
	var alpha := 0.85 if before else 0.3
	var segs := 24
	for i in segs:
		if i % 2 == 0:
			var a0 := TAU * i / segs + _time * 0.3
			DrawKit.arc(o, c, r, a0, a0 + TAU / segs, 6, Color(RED, alpha), 4.0)
	# flag on a pole
	var base := c + Vector2(0.0, 20.0)
	var top := base + Vector2(0.0, -88.0)
	DrawKit.line(o, base, top, INK, 6.0)
	DrawKit.line(o, base, top, Color("7a4a26"), 3.0)
	var pts := PackedVector2Array()
	for i in 7:
		var x := 54.0 * i / 6.0
		pts.append(top + Vector2(x, sin(_time * 5.0 - x * 0.1) * 4.0 * x / 54.0))
	for i in range(6, -1, -1):
		var x := 54.0 * i / 6.0
		pts.append(top + Vector2(x, 34.0 + sin(_time * 5.0 - x * 0.1) * 4.0 * x / 54.0))
	DrawKit.strip(o, pts, Color(RED, alpha))
	pts.append(pts[0])
	DrawKit.pline(o, pts, Color(INK, alpha), 2.5)
	if before:
		var f: Font = UI.FONT_STRONG  # the game font: full Vietnamese diacritics, same look as the HUD
		var txt := _s("chl_flag")
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var tp := base + Vector2(-w * 0.5, 30.0)
		DrawKit.rect(o, Rect2(tp + Vector2(-8.0, -20.0), Vector2(w + 16.0, 28.0)), Color(0.96, 0.9, 0.74, 0.85))
		DrawKit.rect(o, Rect2(tp + Vector2(-8.0, -20.0), Vector2(w + 16.0, 28.0)), INK, false, 2.0)
		o.draw_string(f, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)


func _draw_ambusher(o: Node2D, p: Vector2, before: bool) -> void:
	# a hidden soldier: a leafy bush with a helmet and a spear tip peeking out, red pennant = ours
	var bob := sin(_time * 2.0 + p.x * 0.03) * 1.5
	if not before:
		bob = -6.0 + sin(_time * 12.0 + p.x) * 2.0  # up and shouting once the ambush is sprung
	var h := p + Vector2(0.0, -14.0 + bob)
	DrawKit.line(o, h + Vector2(10.0, 4.0), h + Vector2(16.0, -34.0), INK, 3.0)
	DrawKit.poly(o, PackedVector2Array([h + Vector2(16.0, -44.0), h + Vector2(19.0, -33.0), h + Vector2(13.0, -34.0)]), Color("e8e2d0"))
	DrawKit.poly(o, PackedVector2Array([h + Vector2(15.0, -30.0), h + Vector2(27.0, -27.0), h + Vector2(15.0, -23.0)]), RED)
	DrawKit.disc(o, h, 10.0, Color("c7963f"))
	DrawKit.circle_line(o, h, 10.0, INK, 2.0, 16)
	for k in 3:
		var bp := p + Vector2(-14.0 + k * 14.0, 2.0)
		DrawKit.disc(o, bp, 12.0, LEAF)
		DrawKit.arc(o, bp, 12.0, PI * 1.05, TAU * 0.98, 10, INK, 2.0)
