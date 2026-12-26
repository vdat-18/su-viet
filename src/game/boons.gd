extends Node2D
## Battle module for the boon cards (hook contract: docs/modules.md). Rules and numbers: src/core/boon_logic.gd.
## Boon damage goes through run._damage_enemy as a hero hit tagged src "boon": no combo, no meter, no procs.

const Logic := preload("res://src/core/boon_logic.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const RINGS_MAX := 6
const SHOCK_R := 170.0
const DART_DMG := 12.0

var run: Node2D = null
var rng := RandomNumberGenerator.new()
var cards: Array = []
var taken: Array = []            # boon ids owned in this battle
var rerolls_left := 1
var burns := {}                  # instance id -> {e, t, dps, tick}
var patches: Array = []          # {p, t, tick}
var rings: Array = []            # {p, r, t, c}: drawn only
var echoes: Array = []           # song_ring: {p, t}
var darts: Array = []            # {p, v, t}
var rally_t := 0.0
var after_dash_t := 0.0
var _crash_cd := {}              # instance id -> seconds left
var _busy := false               # inside our own damage call
var _opening := false
var _last_echo := -1000
var _last_shock := 0
var _show: Dictionary = {}       # the card just taken, until its burst has shown it
var _shots := 0


func setup(r: Node2D) -> void:
	run = r
	rng.randomize()
	cards = Logic.load_cards()
	rerolls_left = Logic.rerolls(Save.perm_level("reroll"))


func has(id: String) -> bool:
	return taken.has(id)


# ---- cards ----------------------------------------------------------------------------------------

func wants_opening_pick() -> bool:
	_opening = run.get("endless") != true and run.get("short") != true and not cards.is_empty()
	return _opening


func offer(pool: Array, run_taken: Array, ctx: Dictionary) -> Array:
	if _opening:
		return Logic.opening_offer(cards, run_taken, rng)
	var out := Logic.offer(pool, cards, run_taken, rng)
	if bool(ctx.get("rare", false)):  # reward of a bold wave; rerolls keep it
		_ensure_rare(out, pool, run_taken)
	return out


## Put a rare or duo card in the offer when it has none and one is still available.
func _ensure_rare(out: Array, pool: Array, run_taken: Array) -> void:
	if out.is_empty() or out.any(_is_rare):
		return
	var good := cards.filter(func(c): return _is_rare(c) and Logic.available(c, cards, run_taken))
	good.append_array(pool.filter(_is_rare))
	if good.is_empty():
		return
	var slot := rng.randi_range(0, out.size() - 1)
	for i in out.size():
		if not (out[i] as Dictionary).has("tags"):  # give up a stat card first, to keep the boons
			slot = i
	out[slot] = good[rng.randi_range(0, good.size() - 1)]


func _is_rare(c: Dictionary) -> bool:
	return str(c.get("rarity", "")) in ["rare", "duo"]


func decorate_panel(panel: Control, pool: Array, run_taken: Array, ctx: Dictionary) -> void:
	var was_opening := _opening
	_opening = false
	panel.set("owned_tags", Logic.owned_tags(cards, run_taken))
	panel.set("opening", was_opening)
	panel.set("rerolls", rerolls_left)
	panel.set("reroll_cb", func() -> Array:
		if rerolls_left <= 0:
			return []
		rerolls_left -= 1
		panel.set("rerolls", rerolls_left)
		_opening = was_opening
		var out := offer(pool, run_taken, ctx)
		_opening = false
		return out)


func on_take(card: Dictionary) -> void:
	var id := str(card.get("id", ""))
	if Logic.EFFECTS.has(id) and not taken.has(id):
		taken.append(id)
		_show = card


# ---- queries --------------------------------------------------------------------------------------

func damage_mul(e: Unit, info: Dictionary) -> float:
	return Logic.damage_mul(taken, "boon" if _busy else str(info.get("src", "")), _held(e), rally_t > 0.0)


func knock_mul() -> float:
	return Logic.knock_mul(taken)


func finisher_every(base: int) -> int:
	return Logic.finisher_every(taken, base)


func meter_mul() -> float:
	return Logic.meter_mul(taken)


func counter_mul(base: float) -> float:
	return Logic.counter_mul(taken, base)


func dash_strike_mul(base: float) -> float:
	return Logic.dash_strike_mul(taken, base)


## The hero's next finisher shot wears the colour of a card he owns.
func shot_color(plain: Color) -> Color:
	_shots += 1
	return Logic.shot_color(cards, taken, _shots, plain)


# ---- events ---------------------------------------------------------------------------------------

func on_hit(e: Unit, _dmg: float, info: Dictionary) -> void:
	var src := str(info.get("src", ""))
	if _busy or not Logic.procs_from(src) or not is_instance_valid(e):
		return
	var finisher := bool(info.get("finisher", false))
	if finisher and has("lua_finisher"):
		ignite(e)
	if src == "special" and has("lua_special"):
		ignite(e)
	if finisher and has("song_ring") and Time.get_ticks_msec() - _last_echo > 200:  # one echo per swing / shot
		_last_echo = Time.get_ticks_msec()
		echoes.append({"p": e.position, "t": 0.25})


func on_kill(e: Unit, from_ally: bool) -> void:
	var id := e.get_instance_id()
	if burns.has(id):
		burns.erase(id)
		if has("lua_spread"):
			_ring(e.position, 90.0, Color(1.0, 0.5, 0.1))
			for o: Unit in run.enemies:
				if o != e and o.position.distance_to(e.position) < 90.0 + o.radius:
					ignite(o)
	if has("bong_refresh") and after_dash_t > 0.0 and not from_ally:
		run.dash_cd_t = 0.0


func on_dash(from: Vector2, dir: Vector2) -> void:
	after_dash_t = 1.7  # the 0.2 s dash itself plus 1.5 s
	if has("lua_dash"):
		for i in 4:
			patches.append({"p": from + dir * (40.0 * i), "t": Logic.PATCH_TIME, "tick": 0.0})
		while patches.size() > Logic.PATCH_MAX:
			patches.pop_front()


func on_perfect_dodge() -> void:
	var at: Vector2 = run.player.position
	if has("bong_ward"):
		run.player.hp = minf(run.player.max_hp, run.player.hp + 6.0)
		darts.clear()
		for i in 8:
			darts.append({"p": at, "v": Vector2.from_angle(TAU * i / 8.0) * 600.0, "t": 0.5})
	if has("duo_bong_lua"):
		_ring(at, 130.0, Color(1.0, 0.45, 0.1))
		for e: Unit in _within(at, 130.0):
			ignite(e)
			_hurt(e, 20.0)


func on_special(_weapon: String) -> void:
	if has("trong_rally"):
		rally_t = 5.0


func on_combo(n: int) -> void:
	if not has("trong_combo") or n <= 0 or n % Logic.SHOCK_EVERY != 0:
		_last_shock = 0
		return
	if n == _last_shock:
		return
	_last_shock = n
	var at: Vector2 = run.player.position
	_ring(at, SHOCK_R, Color(0.95, 0.75, 0.25))
	for e: Unit in _within(at, SHOCK_R):
		if not e.is_boss:
			if e.get("stagger_t") != null:
				e.set("stagger_t", maxf(float(e.get("stagger_t")), 0.4))
			if has("duo_song_trong"):
				e.knock = (e.position - at).normalized() * 600.0
		if has("duo_lua_trong"):
			ignite(e)
		_hurt(e, 18.0)


# ---- simulation -----------------------------------------------------------------------------------

func ignite(e: Unit, dps: float = Logic.BURN_DPS, time: float = Logic.BURN_TIME) -> void:
	if not is_instance_valid(e) or e.hp <= 0.0:
		return
	var id := e.get_instance_id()
	if burns.has(id):
		var b: Dictionary = burns[id]
		b["t"] = maxf(b["t"], time)
		b["dps"] = maxf(b["dps"], dps)
	else:
		burns[id] = {"e": e, "t": time, "dps": dps, "tick": Logic.BURN_TICK}


func update(delta: float) -> void:
	if taken.is_empty():
		return
	if not _show.is_empty():
		_show_card()
	rally_t = maxf(0.0, rally_t - delta)
	after_dash_t = maxf(0.0, after_dash_t - delta)
	if not _crash_cd.is_empty():
		for id in _crash_cd.keys():
			_crash_cd[id] -= delta
			if _crash_cd[id] <= 0.0:
				_crash_cd.erase(id)
	_update_patches(delta)
	_update_burns(delta)
	if has("song_crash"):
		_update_crashes()
	_update_echoes(delta)
	_update_darts(delta)
	for i in range(rings.size() - 1, -1, -1):
		rings[i]["t"] -= delta
		if rings[i]["t"] <= 0.0:
			rings.remove_at(i)


## The first enemy near the hero after a pick sets off one free burst in the card's colour: what was chosen is seen at once.
func _show_card() -> void:
	var first: Unit = null
	for e: Unit in run.enemies:
		if e.hp > 0.0 and e.spawn_t <= 0.0 and e.position.distance_squared_to(run.player.position) < Logic.SHOW_REACH * Logic.SHOW_REACH:
			first = e
			break
	if first == null:
		return
	var tag := str(_show["tags"][0])
	_show = {}
	var at := first.position
	_ring(at, Logic.SHOW_R, Logic.TAG_COLORS[tag])
	Sfx.play("finisher")
	for e: Unit in _within(at, Logic.SHOW_R):
		if not e.is_boss:
			e.stagger_t = maxf(e.stagger_t, Logic.SHOW_STAGGER)
		if tag == "lua":
			ignite(e)
		_hurt(e, Logic.SHOW_DMG)


func _update_burns(delta: float) -> void:
	var due := false
	for id in burns:  # no allocation on the frames where nothing ticks
		var b: Dictionary = burns[id]
		b["t"] -= delta
		b["tick"] -= delta
		due = due or b["tick"] <= 0.0 or b["t"] <= 0.0 or not is_instance_valid(b["e"])
	if not due:
		return
	for id in burns.keys():
		if not burns.has(id):
			continue
		var b: Dictionary = burns[id]
		if not is_instance_valid(b["e"]) or b["e"].hp <= 0.0:
			burns.erase(id)
			continue
		var e: Unit = b["e"]
		if b["tick"] <= 0.0:
			b["tick"] += Logic.BURN_TICK
			_hurt(e, Logic.burn_dps(taken, b["dps"], e.is_stuck() or e.knock.length() > Logic.KNOCKED) * Logic.BURN_TICK)
		if b["t"] <= 0.0:
			burns.erase(id)


func _update_patches(delta: float) -> void:
	for i in range(patches.size() - 1, -1, -1):
		var p: Dictionary = patches[i]
		p["t"] -= delta
		p["tick"] -= delta
		if p["tick"] <= 0.0:
			p["tick"] = 0.25
			# standing in a patch keeps a short burn alive: overlapping patches do not stack
			for e: Unit in run.enemies:
				if e.position.distance_to(p["p"]) < Logic.PATCH_R + e.radius:
					ignite(e, Logic.PATCH_DPS, Logic.BURN_TICK + 0.05)
		if p["t"] <= 0.0:
			patches.remove_at(i)


func _update_crashes() -> void:
	var i: int = run.enemies.size()
	while i > 0:
		i = mini(i - 1, run.enemies.size() - 1)  # _hurt may remove entries
		if i < 0:
			return
		var e: Unit = run.enemies[i]
		if not is_instance_valid(e) or e.hp <= 0.0 or e.knock.length_squared() < Logic.KNOCKED * Logic.KNOCKED:
			continue
		var id := e.get_instance_id()
		if _crash_cd.has(id):
			continue
		var other: Unit = null
		for o: Unit in run.enemies:
			if o != e and not _crash_cd.has(o.get_instance_id()) and e.position.distance_to(o.position) < e.radius + o.radius:
				other = o
				break
		var hit_stake := false
		if other == null:
			for s: Node2D in run.stakes:
				if is_instance_valid(s) and e.position.distance_to(s.position) < e.radius + 16.0:
					hit_stake = true
					break
		if other == null and not hit_stake:
			continue
		_crash_cd[id] = 1.0
		if other:
			_crash_cd[other.get_instance_id()] = 1.0
			_hurt(other, 20.0)
		_hurt(e, 20.0)


func _update_echoes(delta: float) -> void:
	for i in range(echoes.size() - 1, -1, -1):
		echoes[i]["t"] -= delta
		if echoes[i]["t"] <= 0.0:
			var at: Vector2 = echoes[i]["p"]
			echoes.remove_at(i)
			_ring(at, 120.0, Color(0.55, 0.8, 1.0))
			for e: Unit in _within(at, 120.0):
				_hurt(e, 15.0)


func _update_darts(delta: float) -> void:
	for i in range(darts.size() - 1, -1, -1):
		var d: Dictionary = darts[i]
		d["p"] += d["v"] * delta
		d["t"] -= delta
		for e: Unit in run.enemies:
			if e.position.distance_to(d["p"]) < e.radius + 8.0:
				_hurt(e, DART_DMG)
				d["t"] = 0.0
				break
		if d["t"] <= 0.0:
			darts.remove_at(i)


# ---- helpers --------------------------------------------------------------------------------------

func _held(e: Unit) -> bool:
	if not is_instance_valid(e):
		return false
	var st: Variant = e.get("stagger_t")
	return e.is_stuck() or (st != null and float(st) > 0.0)


func _within(at: Vector2, r: float) -> Array:
	return run.enemies.filter(func(e): return is_instance_valid(e) and e.position.distance_to(at) < r + e.radius)


func _hurt(e: Unit, amount: float) -> void:
	if not is_instance_valid(e) or e.hp <= 0.0:
		return
	# the hero's own hit (episode rules count the kill as the hero's); src "boon" keeps out combo, meter and procs
	var outer := _busy
	_busy = true
	run._damage_enemy(e, amount, false, false, {"src": "boon", "finisher": false, "dash_strike": false})
	_busy = outer


func _ring(p: Vector2, r: float, c: Color) -> void:
	rings.append({"p": p, "r": r, "t": 0.25, "c": c})
	while rings.size() > RINGS_MAX:
		rings.pop_front()


func draw_world(c: CanvasItem) -> void:
	for p in patches:
		c.draw_circle(p["p"], Logic.PATCH_R, Color(1.0, 0.45, 0.1, 0.28))
		c.draw_circle(p["p"], Logic.PATCH_R * 0.45, Color(1.0, 0.75, 0.2, 0.4))
	for id in burns:
		var e: Variant = burns[id]["e"]
		if is_instance_valid(e):
			DrawKit.circle_line(c, e.position, e.radius + 5.0, Color(1.0, 0.5, 0.05, 0.85), 3.0, 16)
	for r in rings:
		var k: float = 1.0 - float(r["t"]) / 0.25
		DrawKit.arc(c, r["p"], float(r["r"]) * (0.4 + 0.6 * k), 0.0, TAU, 32, Color(r["c"], 1.0 - k * 0.7), 5.0)
	for d in darts:
		DrawKit.line(c, d["p"] - (d["v"] as Vector2) * 0.035, d["p"], Color(0.25, 0.15, 0.45, 0.9), 4.0)
