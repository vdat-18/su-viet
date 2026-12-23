extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
## Episode rule "thanh_da" (ep16, Mong-Nguyen 1285): "vuon khong nha trong" (empty gardens, empty houses).
## History (codex c16_1285): in 1285 the Yuan army took Thang Long, then ran short of food, was counterattacked
## and had to retreat by June. The Tran "vuon khong nha trong" plan aimed to cut off the Yuan food supply
## (vi.wikipedia, Chien tranh Nguyen Mong - Dai Viet lan 2; still to be added to docs/research/ep16).
## Game version (a simplification): a few granaries stand between the hero and the enemy entries.
## Stand next to a granary for a moment to carry its rice away. A granary the enemy reaches first
## feeds them (they heal and get stronger); every emptied granary leaves them hungrier (slower, weaker).

const SPOTS := [Vector2(0.36, 0.40), Vector2(0.42, 0.18), Vector2(0.62, 0.50), Vector2(0.60, 0.80)]  # world fractions, clear of rocks on the ep16 map
const EMPTY_TIME := 2.0        # seconds the hero stands next to a granary to carry its rice away
const USE_R := 100.0           # hero must be this close
const GRAB_R := 80.0           # enemies this close start looting the rice
const LOOT_TIME := 3.0         # seconds of looting before the rice is lost: time for the hero to chase them off
const SMELL_R := 340.0         # enemies this close to a full granary march to it instead of the hero
const TARGET_HP := 600.0      # run.gd default is 400
const CHASE_MAX := 10.0        # seconds one soldier spends going for granaries before it forgets them
const HEAD_START := 12.0       # first wave arrives a little later: time to start the plan "before the enemy comes"
const HUNGRY := 0.07           # per emptied granary: enemy speed and hit -7%
const FED := 0.04              # per seized granary: enemy speed and hit +4% (kept small: not too punishing)

var run
var granaries: Array = []      # {p: Vector2, stock: 1..0, state: "full" | "empty" | "taken", t: anim}
var emptied := 0
var taken := 0
var _t := 0.0
var _told_history := false
var _later: Array = []          # [time, key, color]: second half of a message, so each toast stays short enough to read
var _own: Dictionary = {}     # fallback copy of src/data/ui/rule_thanh_da.json
var _bot_rule := false         # --bot-rule: the test bot also walks to the granaries (checks the mechanic itself)


func setup(r) -> void:
	run = r
	z_index = 0
	_bot_rule = OS.get_cmdline_user_args().has("--bot-rule")
	granaries.clear()
	for f in SPOTS:
		var p := Vector2((f as Vector2).x * run.WW, (f as Vector2).y * run.WH)
		if run.terrain:
			p = run.terrain.push_out(p, 60.0)  # never inside a rock or hut
		granaries.append({"p": p, "stock": 1.0, "loot": 0.0, "state": "full", "t": 0.0})
	# balance: the hero now spends time running between granaries, so the defended camp is sturdier
	if run.target:
		run.target.max_hp = TARGET_HP
		run.target.hp = TARGET_HP


func on_spawn(u) -> void:
	if is_instance_valid(u) and not u.is_boss:
		u.set_meta("td_contact", u.contact_dmg)
		u.contact_dmg = u.contact_dmg * _strength()


## Hunger / food changes how hard every soldier on the field hits (the hero and the camp).
func _restrength() -> void:
	var k := _strength()
	for e in run.enemies:
		if is_instance_valid(e) and e.has_meta("td_contact"):
			e.contact_dmg = float(e.get_meta("td_contact")) * k


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		run.spawn_timer = HEAD_START
		_toast(_s("td_intro"), UI.GOLD)
		_later.append([_t + 4.0, "td_intro2", UI.GOLD])
	elif not _told_history:
		_told_history = true
		_toast(_s("td_history"), UI.INDIGO)
		_later.append([_t + 4.2, "td_history2", UI.INDIGO])


## First wave marches in along the main road (the entry farthest from the granaries), so the plan can start in time.
func entry_point() -> Vector2:
	if run.cycle == 0 and run.terrain:
		var pts: Array = run.terrain.entry_points()
		var best := Vector2.INF
		var bd := -1.0
		for q in pts:
			var near := INF
			for g in granaries:
				near = minf(near, (q as Vector2).distance_to(g["p"]))
			if near > bd:
				bd = near
				best = q
		return best
	return Vector2.INF


func update(delta: float) -> void:
	_t += delta
	if not _later.is_empty() and _t >= float(_later[0][0]):
		var m: Array = _later.pop_front()
		_toast(_s(str(m[1])), m[2])
	var pl: Unit = run.player
	if _bot_rule and run.bot:
		_bot_walk(delta)
	for g in granaries:
		g["t"] = maxf(0.0, float(g["t"]) - delta)
		if g["state"] != "full":
			continue
		var gp: Vector2 = g["p"]
		# the hero carries the rice away
		if is_instance_valid(pl) and pl.hp > 0.0 and pl.position.distance_to(gp) < USE_R:
			g["stock"] = float(g["stock"]) - delta / EMPTY_TIME
			if int(_t * 4.0) != int((_t - delta) * 4.0):
				run._particle(gp + Vector2(randf_range(-30, 30), -20), Color(0.95, 0.85, 0.45, 0.9), 2)
			if float(g["stock"]) <= 0.0:
				_empty(g)
				continue
		# enemies that reach it first loot it; driving them off lets the loot bar fall back
		var looting := false
		for e in run.enemies:
			if is_instance_valid(e) and not e.is_boss and e.position.distance_to(gp) < GRAB_R:
				looting = true
				break
		g["loot"] = clampf(float(g["loot"]) + (delta / LOOT_TIME if looting else -delta / (LOOT_TIME * 2.0)), 0.0, 1.0)
		if float(g["loot"]) >= 1.0:
			_seize(g)


func _empty(g: Dictionary) -> void:
	g["state"] = "empty"
	g["stock"] = 0.0
	g["t"] = 1.0
	emptied += 1
	run._float_text(g["p"], _s("td_saved"), UI.GREEN)
	run._particle(g["p"], Color(0.95, 0.85, 0.45, 0.9), 12)
	Sfx.play("upgrade", 0.8)
	_hungry_squads()
	_restrength()
	if emptied == granaries.size():
		_toast(_s("td_all"), UI.GREEN)


func _seize(g: Dictionary) -> void:
	g["state"] = "taken"
	g["t"] = 1.0
	taken += 1
	# the rice feeds the soldiers nearby: they heal up
	for e in run.enemies:
		if is_instance_valid(e) and not e.is_boss and e.position.distance_to(g["p"]) < 360.0:
			e.hp = e.max_hp
			run._particle(e.position, Color(0.4, 0.9, 0.4, 0.9), 4)
	_restrength()
	run._float_text(g["p"], _s("td_seized"), UI.RED)
	_toast(_s("td_taken"), UI.RED)
	Sfx.play("horn", 0.6, 0.8)


## Hungry soldiers lose heart: each emptied granary shakes the morale of the squads on the field.
func _hungry_squads() -> void:
	if run.squads == null:
		return
	var list: Variant = run.squads.get("squads")
	if not (list is Array):
		return
	for sq in list:
		if sq is Dictionary and sq.has("morale") and not bool(sq.get("routing", false)):
			sq["morale"] = maxf(0.35, float(sq["morale"]) - 0.12)  # never routs them by itself


## UI string: Loc merges src/data/ui/*.json; if this build's Loc does not, read our own file.
func _s(key: String) -> String:
	var v := Loc.t(key)
	if v != key:
		return v
	if _own.is_empty():
		var f := FileAccess.open("res://src/data/ui/rule_thanh_da.json", FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_own = parsed
	var e: Variant = _own.get(key)
	if e is Dictionary:
		return str((e as Dictionary).get(Loc.lang, (e as Dictionary).get("vi", key)))
	return key


func _toast(msg: String, col: Color) -> void:
	if Fx.main:
		Fx.main.toast(msg, col)


## Optional hook for the test bot (run._bot_move): walk to the nearest granary that still holds rice.
func bot_goal() -> Vector2:
	var pl: Unit = run.player
	var best := Vector2.INF
	var bd := INF
	for g in granaries:
		if g["state"] == "full":
			var d: float = pl.position.distance_to(g["p"])
			if d < bd:
				bd = d
				best = g["p"]
	return best


## Bot test only (--bot-rule): drift towards the nearest full granary when no enemy is close.
func _bot_walk(delta: float) -> void:
	var pl: Unit = run.player
	var best: Dictionary = {}
	var bd := INF
	for g in granaries:
		if g["state"] == "full":
			var d: float = pl.position.distance_to(g["p"])
			if d < bd:
				bd = d
				best = g
	if best.is_empty() or bd < USE_R * 0.5:
		return
	var n: Unit = run._nearest_enemy(pl.position)
	if n and n.position.distance_to(pl.position) < 180.0:
		return
	pl.position += pl.position.direction_to(best["p"]) * 560.0 * delta


# ---------------------------------------------------------------- hooks that change the enemy
func _strength() -> float:
	return maxf(0.55, 1.0 - HUNGRY * emptied + FED * taken)


func enemy_speed_mul(e) -> float:
	return 1.0 if e.is_boss else _strength()


## Arrows: contact hits are already scaled through contact_dmg (see _restrength).
func hurt_mul(_dmg: float, src) -> float:
	if src is Unit:
		return 1.0
	return _strength()


## Soldiers near a full granary go for the rice first (unless the hero is right in front of them).
func enemy_desired(e, desired: Vector2, delta: float) -> Vector2:
	if e.is_boss or e.kind == "archer":
		return desired
	if run.squads and run.squads.is_routing(e):
		return desired
	var pl: Unit = run.player
	if is_instance_valid(pl) and e.position.distance_to(pl.position) < 170.0:
		return desired
	# a soldier gives up on the rice after a while, so nobody stays stuck behind a rock and the wave can end
	var spent := float(e.get_meta("td_chase", 0.0))
	if spent > CHASE_MAX:
		return desired
	for g in granaries:
		var d: float = e.position.distance_to(g["p"])
		if g["state"] == "full" and d < SMELL_R:
			e.set_meta("td_chase", spent + delta)
			var dir: Vector2 = e.position.direction_to(g["p"])
			if run.terrain and d > 90.0:
				dir = run.terrain.path_dir(e.position, g["p"])  # round rocks and huts, like run.gd does
			return dir * maxf(desired.length(), e.speed * 0.8)
	return desired


func hud_text() -> String:
	var s := _s("td_hud") % [emptied, granaries.size()]
	if taken > 0:
		s += "  ·  " + _s("td_hud_taken") % taken
	var k := _strength()
	if k < 0.999:
		s += "\n" + _s("td_hud_hungry") % int(round((1.0 - k) * 100.0))
	elif k > 1.001:
		s += "\n" + _s("td_hud_fed") % int(round((k - 1.0) * 100.0))
	return s


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	for g in granaries:
		_draw_granary(c, g)


func _draw_granary(c: Node2D, g: Dictionary) -> void:
	var p: Vector2 = g["p"]
	var ink := UI.INK
	var st: String = g["state"]
	var full := st == "full"
	# the spot to stand on: a dashed gold ring while there is rice to save
	if full:
		var pulse := 0.5 + 0.3 * sin(_t * 4.0)
		DrawKit.disc(c, p, USE_R, Color(UI.GOLD, 0.12))
		for i in 16:
			var a := TAU * i / 16.0 + _t * 0.4
			c.draw_arc(p, USE_R, a, a + TAU / 32.0, 4, Color(UI.GOLD, pulse), 4.0)
	# shadow
	c.draw_set_transform(p + Vector2(8, 34), 0.0, Vector2(1.0, 0.35))
	DrawKit.disc(c, Vector2.ZERO, 62.0, Color(ink, 0.28))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# stilts (a raised village granary)
	var wood := Color("8a5a33")
	for x in [-38.0, -13.0, 13.0, 38.0]:
		c.draw_line(p + Vector2(x, 0), p + Vector2(x, 34), ink, 7.0)
		c.draw_line(p + Vector2(x, 0), p + Vector2(x, 34), wood, 4.0)
	# floor and walls
	var body := Rect2(p + Vector2(-46, -34), Vector2(92, 36))
	c.draw_rect(body, wood.lightened(0.15) if st != "taken" else wood.darkened(0.15))
	for i in 4:
		var x := body.position.x + 18.0 + i * 19.0
		c.draw_line(Vector2(x, body.position.y + 2), Vector2(x, body.end.y - 2), Color(ink, 0.35), 2.0)
	c.draw_rect(body, ink, false, 3.0)
	# doorway: dark when emptied (nothing left inside)
	var door := Rect2(p + Vector2(-11, -26), Vector2(22, 28))
	c.draw_rect(door, Color("2a1a10") if st == "empty" else Color("c8963c"))
	c.draw_rect(door, ink, false, 2.0)
	# thatch roof
	var thatch := Color("d7b25a") if st != "taken" else Color("a88a48")
	var roof := PackedVector2Array([p + Vector2(-60, -30), p + Vector2(0, -84), p + Vector2(60, -30)])
	c.draw_colored_polygon(roof, thatch)
	c.draw_polyline(PackedVector2Array([roof[0], roof[1], roof[2], roof[0]]), ink, 3.0)
	for i in 5:
		var k := (float(i) + 0.5) / 5.0
		var a := roof[0].lerp(roof[2], k)
		c.draw_line(a, a.lerp(roof[1], 0.65), Color(ink, 0.3), 1.5)
	# rice sacks beside it: fewer as the rice is carried away
	var sacks := int(ceil(float(g["stock"]) * 3.0)) if full else 0
	for i in sacks:
		var sp := p + Vector2(58 + (i % 2) * 18, 24 - int(i / 2.0) * 16 - (i % 2) * 4)
		DrawKit.disc(c, sp, 12.0, ink)
		DrawKit.disc(c, sp, 9.5, Color("efe0b8"))
		c.draw_line(sp + Vector2(-4, -9), sp + Vector2(4, -9), ink, 2.0)
	# little flag on top: green tick = saved, red = seized by the enemy
	if st != "full":
		var top := p + Vector2(0, -84)
		var col := UI.GREEN if st == "empty" else UI.RED
		var bounce := float(g["t"]) * 10.0
		c.draw_line(top, top + Vector2(0, -42 - bounce), ink, 3.0)
		var fl := PackedVector2Array([top + Vector2(1, -42 - bounce), top + Vector2(30, -34 - bounce), top + Vector2(1, -24 - bounce)])
		c.draw_colored_polygon(fl, col)
		c.draw_polyline(PackedVector2Array([fl[0], fl[1], fl[2]]), ink, 2.0)
	# progress ring while the hero carries the rice out
	if full and float(g["stock"]) < 1.0:
		var done := 1.0 - float(g["stock"])
		c.draw_arc(p + Vector2(0, -20), 74.0, -PI * 0.5, -PI * 0.5 + TAU * done, 40, ink, 11.0)
		c.draw_arc(p + Vector2(0, -20), 74.0, -PI * 0.5, -PI * 0.5 + TAU * done, 40, UI.GREEN, 7.0)
	# red ring while enemy soldiers loot it
	if full and float(g["loot"]) > 0.0:
		c.draw_arc(p + Vector2(0, -20), 88.0, -PI * 0.5, -PI * 0.5 - TAU * float(g["loot"]), 40, ink, 11.0)
		c.draw_arc(p + Vector2(0, -20), 88.0, -PI * 0.5, -PI * 0.5 - TAU * float(g["loot"]), 40, UI.RED, 7.0)
	# label
	var f: Font = UI.FONT_STRONG  # the game font: full Vietnamese diacritics, same look as the HUD
	var txt := _s("td_label") if full else (_s("td_label_empty") if st == "empty" else _s("td_label_taken"))
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var lp := p + Vector2(-w * 0.5, 66)
	c.draw_string_outline(f, lp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, ink)
	c.draw_string(f, lp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.GOLD if full else (UI.GREEN.lightened(0.4) if st == "empty" else Color("ff8a70")))


## Gold arrows at the screen edge point to granaries that still hold rice.
func draw_overlay(o: Node2D) -> void:
	if run.cam == null:
		return
	var vs := o.get_viewport_rect().size
	var view := Rect2(run.cam.get_screen_center_position() - vs * 0.5, vs)
	var inner := view.grow(-60.0)
	var cc := inner.get_center()
	for g in granaries:
		if g["state"] != "full" or view.has_point(g["p"]):
			continue
		var d: Vector2 = g["p"] - cc
		var k := minf(absf(inner.size.x * 0.5 / maxf(absf(d.x), 0.01)), absf(inner.size.y * 0.5 / maxf(absf(d.y), 0.01)))
		var ap := cc + d * k
		var dn := d.normalized()
		var sz := 22.0 + 3.0 * sin(_t * 5.0)
		var tri := PackedVector2Array([ap + dn * sz, ap - dn * sz * 0.6 + dn.orthogonal() * sz * 0.75, ap - dn * sz * 0.6 - dn.orthogonal() * sz * 0.75])
		o.draw_colored_polygon(tri, UI.GOLD)
		o.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), UI.INK, 3.0)
		# a tiny rice sack next to the arrow so it reads as "granary", not "enemy"
		var sp := ap - dn * sz * 1.5
		DrawKit.disc(o, sp, 9.0, UI.INK)
		DrawKit.disc(o, sp, 7.0, Color("efe0b8"))
