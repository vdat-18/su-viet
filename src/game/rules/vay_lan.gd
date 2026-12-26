extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
const Say := preload("res://src/game/battle_say.gd")
## Episode rule "vay_lan" (ep25 Dien Bien Phu 1954): dig trenches toward Hill A1.
##
## The history lesson: the command changed from "fast attack" to "steady, sure advance"
## (đánh chắc, tiến chắc) and soldiers dug trenches around the French base before attacking
## (docs/research/ep25_dienbienphu1954.md, codex c25_strategy). In the game:
## - one trench grows from the hero's start toward the A1 strongpoint. It always grows a
##   little (the soldiers dig), faster when the hero and allies stand at the trench head;
## - inside the dug trench the hero takes much less damage from shots, outside a bit more;
## - enemy fire falls around the trench head (red warning circles) to slow the digging;
## - the final wave (the A1 strongpoint and its escort) only comes once the trench reaches A1.
## Rates, damage numbers and the route are game simplifications, not real figures.

var run

# trench route as fractions of the world size: from the hero's start to the west gap of
# the earthwork ring on Hill A1 (see src/data/maps.json, ep25)
const ROUTE := [[0.09, 0.6], [0.2, 0.665], [0.32, 0.63], [0.44, 0.62], [0.49, 0.555],
	[0.56, 0.52], [0.62, 0.535], [0.68, 0.5], [0.745, 0.43]]
const A1 := Vector2(0.83, 0.42)       # centre of the A1 earthwork ring in maps.json
const HALF_W := 34.0                   # half width of the trench: "inside" test
const HEAD_R := 95.0                   # stand this close to the head to dig
const BASE_DIG := 11.0                 # px/s the soldiers dig on their own
const HERO_DIG := 32.0                 # extra px/s while the hero is at the head
const ALLY_DIG := 4.0                  # extra px/s per ally at the head (up to 4)
const WAVE_BONUS := 60.0               # px added when a wave is cleared
const IN_MUL := 0.4                    # damage from shots inside the trench
const OUT_MUL := 1.2                   # damage from shots out in the open
const SHELL_R := 70.0
const SHELL_DMG := 12.0
const SALLY_AFTER := 18.0              # boss leaves the hill if the hero stays far away this long

const EARTH := Color("a86a3c")
const DARK := Color("2a1a10")
const SAND := Color("ecd59a")
const OLIVE := Color("6b6a3a")
const STONE := Color("8a8172")

var pts: PackedVector2Array = PackedVector2Array()
var cum: PackedFloat32Array = PackedFloat32Array()   # length along the route at each point
var total := 1.0
var dug := 0.0
var done := false
var a1 := Vector2.ZERO
var digging := false
var in_trench := false
var shells: Array = []                 # {p, t} warning circles; t counts down to the hit
var booms: Array = []                  # {p, age} short blast rings
var shell_cd := 4.0
var far_t := 0.0
var sally := false
var _said := {}
var _own: Dictionary = {}
var _t := 0.0
var _dirt_t := 0.0
var wet := PackedByteArray()           # 1 where the route crosses the river (sampled every WET_STEP px)
const WET_STEP := 12.0


func setup(r) -> void:
	run = r
	var ws := Vector2(run.WW, run.WH)
	for q in ROUTE:
		pts.append(Vector2(float(q[0]), float(q[1])) * ws)
	cum.append(0.0)
	for i in range(1, pts.size()):
		cum.append(cum[i - 1] + pts[i - 1].distance_to(pts[i]))
	total = cum[cum.size() - 1]
	a1 = A1 * ws
	dug = 70.0  # a short first stretch so the trench is visible at once
	# where the route crosses the river there is no trench, only a plank footbridge
	# (drawn), and standing there does not count as "in the trench"
	var d := 0.0
	while d <= total + WET_STEP:
		wet.append(1 if _river_at(point_at(d)) else 0)
		d += WET_STEP


func _river_at(p: Vector2) -> bool:
	return run.terrain != null and run.terrain.has_method("in_zone") and run.terrain.in_zone(p, "river")


func _wet_at(d: float) -> bool:
	var i := int(clampf(d, 0.0, total) / WET_STEP)
	return i < wet.size() and wet[i] == 1


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "rule_vay_lan_intro", UI.GREEN)
	elif run.boss_cycle and not done:
		_say("wait", "rule_vay_lan_wait", UI.GOLD)


func on_cycle_done(_cycle: int) -> void:
	if not done:
		dug = minf(total, dug + WAVE_BONUS)
	if run.bot:
		print("BOT vay_lan trench=%d%% t=%.1f" % [int(dug / total * 100.0), run.time_total])


func on_spawn(u) -> void:
	if u.is_boss:
		u.position = a1  # the strongpoint sits on its hill, inside the earthwork ring


func head() -> Vector2:
	return point_at(dug)


func point_at(d: float) -> Vector2:
	d = clampf(d, 0.0, total)
	for i in range(1, pts.size()):
		if d <= cum[i]:
			var seg := cum[i] - cum[i - 1]
			return pts[i - 1].lerp(pts[i], (d - cum[i - 1]) / maxf(seg, 0.001))
	return pts[pts.size() - 1]


## distance from p to the part of the trench that is already dug
func dist_to_dug(p: Vector2) -> float:
	var best := 1e9
	var h := head()
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		if cum[i - 1] >= dug:
			break
		if cum[i] > dug:
			b = h
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return best


func update(delta: float) -> void:
	_t += delta
	var pp: Vector2 = run.player.position
	in_trench = dist_to_dug(pp) < HALF_W and not _river_at(pp)
	digging = false
	if not done:
		var rate := BASE_DIG
		var h := head()
		if pp.distance_to(h) < HEAD_R:
			rate += HERO_DIG
			digging = true
			if run.bot == false:
				_say("dig", "rule_vay_lan_dig", UI.GREEN)
		if run.army:
			var n := 0
			for a in run.army.allies:
				if is_instance_valid(a) and a.position.distance_to(h) < HEAD_R + 40.0:
					n += 1
			rate += ALLY_DIG * mini(n, 4)
		var before := dug / total
		dug = minf(total, dug + rate * delta)
		if before < 0.5 and dug / total >= 0.5:
			_say("half", "rule_vay_lan_half", UI.GOLD)
		if digging:
			_dirt_t -= delta
			if _dirt_t <= 0.0:
				_dirt_t = 0.35
				run._particle(h, EARTH, 3)
		if dug >= total:
			done = true
			if run.bot:
				print("BOT vay_lan trench reached A1 t=%.1f" % run.time_total)
			Sfx.play("horn", 0.9, 1.1)
			_say("done", "rule_vay_lan_done" if run.boss_cycle else "rule_vay_lan_done_early", UI.GREEN)
	# the last wave (A1 and its escort) waits until the trench reaches the hill
	if run.boss_cycle and not done:
		run.spawn_timer = maxf(run.spawn_timer, 0.4)
	_update_shells(delta, pp)
	_update_boss(delta, pp)


func _update_shells(delta: float, pp: Vector2) -> void:
	for s in shells:
		s["t"] = float(s["t"]) - delta
		if float(s["t"]) <= 0.0:
			var p: Vector2 = s["p"]
			booms.append({"p": p, "age": 0.0})
			run._particle(p, Color(0.45, 0.35, 0.25, 0.9), 10)
			Sfx.play("boom", 0.5, 1.2)
			if pp.distance_to(p) < SHELL_R + run.player.radius * 0.5:
				run._hurt_player(SHELL_DMG, self)
	shells = shells.filter(func(s): return float(s["t"]) > 0.0)
	for b in booms:
		b["age"] = float(b["age"]) + delta
	booms = booms.filter(func(b): return float(b["age"]) < 0.45)
	# enemy fire falls around the trench head, only while the hero is near it
	if done or pp.distance_to(head()) > 450.0:
		return
	shell_cd -= delta
	if shell_cd <= 0.0:
		shell_cd = randf_range(3.8, 5.5)
		var at := head() + Vector2.from_angle(randf() * TAU) * randf_range(20.0, 110.0)
		shells.append({"p": at, "t": 1.5})


func _update_boss(delta: float, pp: Vector2) -> void:
	var b = run.boss
	if b == null or not is_instance_valid(b) or b.hp <= 0.0:
		return
	if not sally:
		far_t = far_t + delta if pp.distance_to(a1) > 800.0 else 0.0
		if far_t > SALLY_AFTER:
			# nobody comes: the garrison comes out to fight (game fiction that keeps the battle moving).
			# The boss is too big for the gaps in the A1 earthwork ring, so it is placed just
			# outside the west gap; the hero is far away and off screen when this happens.
			sally = true
			if b.position.distance_to(a1) < 240.0:
				b.position = a1 + Vector2(-270.0, 0.0)
				run._particle(b.position, EARTH, 12)
		b.charge_t = 0.0  # a strongpoint does not charge across the field


## Enemy squads come out from around Hill A1 (north and south of the earthwork ring) or from
## the north road, away from the hero. Points outside the ring so big units never squeeze
## through its narrow gaps.
func entry_point() -> Vector2:
	var ws := Vector2(run.WW, run.WH)
	var pool: Array = []
	for q in [Vector2(0.83, 0.2), Vector2(0.83, 0.63), Vector2(0.72, 0.05)]:
		var p: Vector2 = q * ws
		if p.distance_to(run.player.position) > 650.0:
			pool.append(p)
	if pool.is_empty():
		return Vector2.INF
	return pool[randi() % pool.size()]


## run.gd asks before a boss lunges or leaps: the strongpoint holds its hill until the sally.
func allows_charge(e) -> bool:
	return sally or not e.is_boss


func enemy_desired(e, desired: Vector2, _delta: float) -> Vector2:
	if e.is_boss and not sally:
		var off: Vector2 = e.position - a1
		if off.length() > 110.0:
			return -off.normalized() * e.speed
		return desired * 0.25
	if e.is_boss and run.terrain and run.terrain.has_method("path_dir") and desired.length() > 1.0:
		# out on the field the boss walks round rocks instead of pushing against them
		return run.terrain.path_dir(e.position, run.player.position) * desired.length()
	return desired


func hurt_mul(_dmg: float, src) -> float:
	# shots and blasts (src null = a projectile, self = a blast); melee contact is unchanged
	if src == null or src == self:
		return IN_MUL if in_trench else OUT_MUL
	return 1.0


func hud_text() -> String:
	var pct := int(round(dug / total * 100.0))
	var line := _s("rule_vay_lan_hud") % pct if not done else _s("rule_vay_lan_hud_done")
	var where := _s("rule_vay_lan_in") if in_trench else _s("rule_vay_lan_out")
	return line + "\n" + where


func hud_icon() -> String:
	return "shield"


func hud_ratio() -> float:
	return clampf(dug / total, 0.0, 1.0)


## UI string: Loc first; if Loc does not merge src/data/ui/*.json yet, read our own file
func _s(key: String) -> String:
	var v := Loc.t(key)
	if v != key:
		return v
	if _own.is_empty():
		var f := FileAccess.open("res://src/data/ui/rule_vay_lan.json", FileAccess.READ)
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
## Something quick is on the ground: draw_world runs 30 times a second instead of 20.
func world_fast() -> bool:
	return not (shells.is_empty() and booms.is_empty())


func draw_world(c: Node2D) -> void:
	_draw_hill(c)
	# planned route: a faint dashed line from the head to Hill A1
	if not done:
		var d := dug + 14.0
		var on := true
		while d < total:
			var nd := minf(d + 18.0, total)
			if on:
				DrawKit.line(c, point_at(d), point_at(nd), Color(UI.INK, 0.55), 6.0)
				DrawKit.line(c, point_at(d), point_at(nd), Color(UI.GOLD, 0.75), 3.0)
			on = not on
			d = nd
	# dug trench: earth rim, dark channel with ink outline, sandbag dots on both lips;
	# a plank footbridge where it crosses the river
	for run_pts in _dug_runs():
		var dp: PackedVector2Array = run_pts[0]
		if dp.size() < 2:
			continue
		if run_pts[1]:
			c.draw_polyline(dp, UI.INK, 26.0, true)
			c.draw_polyline(dp, Color("9a6a3c"), 20.0, true)
			for i in range(1, dp.size()):
				var dir := (dp[i] - dp[i - 1]).normalized()
				var n := Vector2(-dir.y, dir.x) * 10.0
				DrawKit.line(c, dp[i] - n, dp[i] + n, UI.INK, 2.0)
			continue
		c.draw_polyline(dp, Color(EARTH, 0.55), HALF_W * 2.2, true)
		c.draw_polyline(dp, UI.INK, HALF_W * 1.05 + 4.0, true)
		c.draw_polyline(dp, DARK, HALF_W * 1.05, true)
	var d2 := 10.0
	while d2 < dug:
		if not _wet_at(d2) and not _wet_at(d2 - 14.0) and not _wet_at(d2 + 14.0):
			var p := point_at(d2)
			var dir := (point_at(d2 + 4.0) - point_at(d2 - 4.0)).normalized()
			var n := Vector2(-dir.y, dir.x) * (HALF_W * 0.72)
			for sgn in [-1.0, 1.0]:
				DrawKit.disc(c, p + n * sgn, 5.5, UI.INK)
				DrawKit.disc(c, p + n * sgn, 4.0, SAND)
		d2 += 24.0
	# trench head: dig zone ring and a shovel
	if not done:
		var h := head()
		var pulse := 0.5 + 0.5 * sin(_t * 4.0)
		var col := Color(UI.GOLD, 0.55 + 0.35 * pulse) if digging else Color(UI.GOLD, 0.35 + 0.3 * pulse)
		DrawKit.circle_line(c, h, HEAD_R, col, 4.0, 40)
		DrawKit.disc(c, h, HEAD_R, Color(UI.GOLD, 0.08))
		_draw_shovel(c, point_at(dug + 34.0) + Vector2(0, -6), digging)  # just ahead of the head, not under the hero
	# incoming fire: red warning circles that fill up, then a blast ring
	for s in shells:
		var p: Vector2 = s["p"]
		var k := clampf(1.0 - float(s["t"]) / 1.5, 0.0, 1.0)
		DrawKit.disc(c, p, SHELL_R * k, Color(UI.RED, 0.22))
		DrawKit.circle_line(c, p, SHELL_R, Color(UI.RED, 0.8), 3.0, 32)
		DrawKit.line(c, p + Vector2(-10, -10), p + Vector2(10, 10), Color(UI.RED, 0.8), 3.0)
		DrawKit.line(c, p + Vector2(-10, 10), p + Vector2(10, -10), Color(UI.RED, 0.8), 3.0)
	for b in booms:
		var a := float(b["age"]) / 0.45
		DrawKit.disc(c, b["p"], SHELL_R * (0.6 + 0.5 * a), Color(0.95, 0.85, 0.6, 0.5 * (1.0 - a)))
		DrawKit.circle_line(c, b["p"], SHELL_R * (0.6 + 0.5 * a), Color(UI.INK, 0.7 * (1.0 - a)), 3.0, 28)


## the dug part of the route split into dry runs and river (footbridge) runs: [[points, wet], ...]
func _dug_runs() -> Array:
	var out: Array = []
	var cur := PackedVector2Array()
	var cur_wet := _wet_at(0.0)
	var d := 0.0
	while true:
		var p := point_at(d)
		var w := _wet_at(d)
		cur.append(p)
		if w != cur_wet:
			out.append([cur, cur_wet])
			cur = PackedVector2Array([p])
			cur_wet = w
		if d >= dug:
			break
		d = minf(d + WET_STEP, dug)
	out.append([cur, cur_wet])
	return out


func _draw_hill(c: Node2D) -> void:
	# Hill A1: a low mound with a bunker on top (simple painted shapes)
	var mound := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		mound.append(a1 + Vector2(cos(a) * 150.0, sin(a) * 120.0 + 10.0))
	DrawKit.poly(c, mound, Color(OLIVE, 0.5))
	mound.append(mound[0])
	DrawKit.pline(c, mound, Color(UI.INK, 0.6), 3.0)
	var r := Rect2(a1 + Vector2(-46, -68), Vector2(92, 40))
	DrawKit.rect(c, r, STONE)
	DrawKit.rect(c, r, UI.INK, false, 3.0)
	DrawKit.rect(c, Rect2(r.position + Vector2(18, 14), Vector2(56, 8)), DARK)
	# a gold ring around the hill once the trench has reached it: time for the assault
	if done and run.boss and is_instance_valid(run.boss) and run.boss.hp > 0.0:
		DrawKit.circle_line(c, a1, 200.0 + 8.0 * sin(_t * 5.0), Color(UI.GOLD, 0.7), 5.0, 48)


func _draw_shovel(c: Node2D, p: Vector2, busy: bool) -> void:
	var ang := -0.5 + (0.35 * sin(_t * 10.0) if busy else 0.0)
	var dir := Vector2.from_angle(ang - PI * 0.5)
	var top := p - dir * 26.0
	var tip := p + dir * 14.0
	DrawKit.line(c, top, tip, UI.INK, 7.0)
	DrawKit.line(c, top, tip, Color("7a4a26"), 4.0)
	var blade := PackedVector2Array([tip + dir.orthogonal() * 9.0, tip + dir * 18.0 + dir.orthogonal() * 5.0,
		tip + dir * 22.0, tip + dir * 18.0 - dir.orthogonal() * 5.0, tip - dir.orthogonal() * 9.0])
	DrawKit.poly(c, blade, STONE.lightened(0.2))
	blade.append(blade[0])
	DrawKit.pline(c, blade, UI.INK, 2.5)


func draw_near(o: Node2D) -> void:
	# a small sandbag badge over the hero while inside the trench
	if not in_trench:
		return
	var p: Vector2 = run.player.position + Vector2(-34, -run.player.tex_h * 0.5 - 4.0)
	DrawKit.disc(o, p, 15.0, Color(UI.PAPER, 0.9))
	DrawKit.circle_line(o, p, 15.0, UI.INK, 2.0, 20)
	for k in 3:
		var q := p + Vector2(-7 + k * 7, 3)
		DrawKit.disc(o, q, 4.5, UI.INK)
		DrawKit.disc(o, q, 3.2, SAND)
	DrawKit.disc(o, p + Vector2(-3.5, -4), 4.5, UI.INK)
	DrawKit.disc(o, p + Vector2(-3.5, -4), 3.2, SAND)
	DrawKit.disc(o, p + Vector2(3.5, -4), 4.5, UI.INK)
	DrawKit.disc(o, p + Vector2(3.5, -4), 3.2, SAND)
