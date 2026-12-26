extends SceneTree
## Headless tests for the boon cards: src/core/boon_logic.gd, src/game/boons.gd, src/data/boons.json, the upgrade panel.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/boon_logic_tests.gd --quit-after 3000
## The real save is restored in memory and never written.

var L: GDScript
var _pass := 0
var _fail := 0
var _save: Node
var _loc: Node
var cards: Array = []

const STATS := [
	{"id": "s_a", "name": {"vi": "a", "en": "a"}, "desc": {"vi": "a", "en": "a"}},
	{"id": "s_b", "rarity": "rare", "name": {"vi": "b", "en": "b"}, "desc": {"vi": "b", "en": "b"}},
	{"id": "s_c", "name": {"vi": "c", "en": "c"}, "desc": {"vi": "c", "en": "c"}},
]
const FAKE_RUN := """extends Node2D
var enemies: Array = []
var stakes: Array = []
var dm := {"hero": 1.0, "ally": 0.5}
var player: Unit
var endless := false
var short := false
var dash_cd_t := 1.0
var module: Node2D
var hits: Array = []
func _damage_enemy(e: Unit, dmg: float, from_ally := false, _amb := false, info: Dictionary = {}) -> void:
	hits.append([dmg, from_ally, info.get("src", "")])
	module.on_hit(e, dmg, {"src": info.get("src", ""), "finisher": true})
	e.hp -= dmg
	if e.hp <= 0.0:
		enemies.erase(e)
		module.on_kill(e, from_ally)
"""


func _initialize() -> void:
	await process_frame
	L = load("res://src/core/boon_logic.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	cards = L.load_cards()
	var before := JSON.stringify(_save.d)
	for t in [test_data, test_offer, test_opening, test_showcase, test_duo_and_need, test_taken_and_rare, test_reroll_and_maths, test_module, test_shop_perm, test_panel, test_panel_keys, test_panel_phone]:
		var errs: Array = []
		await t.call(errs)
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = JSON.parse_string(before)
	print("---- %d passed, %d fail" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _ids(a: Array) -> Array:
	return a.map(func(c): return c["id"])


func test_data(e: Array) -> void:
	if cards.size() != 20:
		e.append("20 cards, got %d" % cards.size())
	var seen := {}
	for c in cards:
		var id := str(c["id"])
		if seen.has(id):
			e.append("duplicate " + id)
		seen[id] = true
		if not L.EFFECTS.has(id):
			e.append("no effect for " + id)
		for f in ["name", "desc"]:
			for l in ["vi", "en"]:
				if str(c[f].get(l, "")).is_empty():
					e.append("%s %s.%s empty" % [id, f, l])
		for k in ["add", "mul", "set"]:
			if c.has(k):
				e.append(id + " has stat key " + k)
		for t in c["tags"]:
			if not L.TAGS.has(t):
				e.append(id + " bad tag")
		if (c["tags"].size() == 2) != (c["rarity"] == "duo"):
			e.append(id + " duo tags")
	if L.EFFECTS.size() != cards.size():
		e.append("effects without a card")
	for tag in L.TAGS:
		if cards.filter(func(c): return c["tags"] == [tag]).size() != 4:
			e.append("4 cards for " + tag)


func test_offer(e: Array) -> void:
	for s in 200:
		var o: Array = L.offer(STATS, cards, [], _rng(s))
		var ids := _ids(o)
		if ids.size() != 3 or ids.any(func(i): return ids.count(i) > 1):
			e.append("seed %d not 3 unique: %s" % [s, ids])
			return
		if o.filter(func(c): return c.has("tags")).size() < 2:
			e.append("seed %d fewer than 2 boons" % s)
			return
	if _ids(L.offer(STATS, cards, [], _rng(5))) != _ids(L.offer(STATS, cards, [], _rng(5))):
		e.append("same seed, different offer")
	var all := _ids(cards)
	if L.offer(STATS, cards, all, _rng(1)).size() != 3:
		e.append("stat cards fill in when every boon is taken")


func test_opening(e: Array) -> void:
	for s in 200:
		var o: Array = L.opening_offer(cards, [], _rng(s))
		var tags := {}
		for c in o:
			tags[c["tags"][0]] = true
		if o.size() != 3 or tags.size() != 3 or o.any(func(c): return c["rarity"] == "duo" or c.has("need")):
			e.append("seed %d: %s" % [s, _ids(o)])
			return
		if o.any(func(c): return not L.OPENING.has(c["id"])):
			e.append("seed %d: a first card that does not act at once: %s" % [s, _ids(o)])
			return


## The first card shows itself: one burst at the first enemy near the hero, once; shots wear its colour.
func test_showcase(e: Array) -> void:
	var sc := GDScript.new()
	sc.source_code = FAKE_RUN
	sc.reload()
	var run: Node2D = sc.new()
	var m: Node2D = load("res://src/game/boons.gd").new()
	run.module = m
	run.player = _unit(Vector2.ZERO, 50.0)
	m.setup(run)
	var far := _unit(Vector2(L.SHOW_REACH + 40.0, 0), 500.0)
	run.enemies = [far]
	m.on_take(cards.filter(func(c): return c["id"] == "lua_dash")[0])
	m.update(0.1)
	if not run.hits.is_empty():
		e.append("nobody near yet")
	far.position = Vector2(200, 0)
	m.update(0.1)
	if run.hits.size() != 1 or not m.burns.has(far.get_instance_id()) or far.stagger_t < L.SHOW_STAGGER:
		e.append("the burst hits, staggers and (fire) burns: %s" % [run.hits])
	m.burns.clear()
	m.update(0.1)
	if run.hits.size() != 1:
		e.append("only once")
	if L.shot_color(cards, [], 0, Color.RED) != Color.RED or L.shot_color(cards, ["up_x"], 3, Color.RED) != Color.RED:
		e.append("no card: the plain colour")
	var two := {}
	for i in 4:
		two[L.shot_color(cards, ["lua_dash", "song_knock", "bong_ward"], i, Color.RED)] = true
	if two.size() != 2 or not two.has(L.TAG_COLORS["lua"]) or not two.has(L.TAG_COLORS["song"]):
		e.append("the first two colours take turns")
	for c in cards:
		if c["id"] == "trong_combo":
			for lang in ["vi", "en"]:
				for f in ["desc", "short"]:
					if c.has(f) and not str(c[f][lang]).contains(str(L.SHOCK_EVERY)):
						e.append("card text and rule differ: %s" % c[f][lang])
	for u in [far, run.player]:
		u.free()
	m.free()
	run.free()


func test_duo_and_need(e: Array) -> void:
	for s in 500:
		for c in L.offer([], cards, ["lua_finisher"], _rng(s)):
			if c["rarity"] == "duo":
				e.append("duo with one tag: " + c["id"])
				return
	var got := {}
	for s in 500:
		for c in L.offer([], cards, ["lua_finisher", "song_knock"], _rng(s)):
			got[c["id"]] = true
	if not got.has("duo_lua_song") or got.has("duo_lua_trong"):
		e.append("lua+song duo gating: %s" % [got.keys()])
	var spread: Dictionary = cards.filter(func(c): return c["id"] == "lua_spread")[0]
	var drum: Dictionary = cards.filter(func(c): return c["id"] == "duo_lua_trong")[0]
	if L.available(spread, cards, []) or not L.available(spread, cards, ["lua_dash"]):
		e.append("burn need")
	if L.available(drum, cards, ["lua_dash", "trong_meter"]) or not L.available(drum, cards, ["lua_dash", "trong_combo"]):
		e.append("shock need")


func test_taken_and_rare(e: Array) -> void:
	for s in 300:
		if _ids(L.offer(STATS, cards, ["song_knock", "trong_meter"], _rng(s))).any(func(i): return i == "song_knock" or i == "trong_meter"):
			e.append("taken card offered")
			return
	var pool := cards.filter(func(c): return L.available(c, cards, []))
	var total := 0.0
	var rare := 0.0
	for c in pool:
		var w: float = L.weight(c, {})
		total += w
		if c["rarity"] == "rare":
			rare += w
	var r := _rng(7)
	var hits := 0
	for i in 10000:
		if pool[L._draw_index(pool, {}, r)]["rarity"] == "rare":
			hits += 1
	if absf(hits / 10000.0 - rare / total) > 0.015:
		e.append("rare share %f want %f" % [hits / 10000.0, rare / total])
	if not is_equal_approx(L.weight(pool[0], {pool[0]["tags"][0]: true}), L.weight(pool[0], {}) * 1.8):
		e.append("shared tag weight")


func test_reroll_and_maths(e: Array) -> void:
	for p in [[0, 1], [1, 2], [2, 3], [9, 3]]:
		if L.rerolls(p[0]) != p[1]:
			e.append("rerolls %s" % str(p))
	var t := ["song_crush", "trong_rally", "trong_cadence", "bong_counter", "bong_strike", "song_knock", "trong_meter"]
	if not (is_equal_approx(L.damage_mul(t, "ally", true, true), 1.89) and L.damage_mul([], "melee", true, true) == 1.0):
		e.append("damage_mul")
	if L.finisher_every(t, 5) != 4 or L.counter_mul(t, 2.0) != 3.0 or L.counter_mul([], 2.0) != 2.0 or L.dash_strike_mul(t, 1.6) != 2.2 \
			or L.knock_mul(t) != 1.5 or L.meter_mul(t) != 1.35:
		e.append("query values")
	if L.burn_dps(["lua_special", "duo_lua_song"], 10.0, true) != 60.0 or L.burn_dps([], 10.0, true) != 10.0:
		e.append("burn_dps")
	if L.procs_from("boon") or L.procs_from("ally") or not L.procs_from("melee"):
		e.append("procs_from")


func _unit(at: Vector2, hp: float) -> Node2D:
	var u: Node2D = load("res://src/game/unit.gd").new()
	u.position = at
	u.hp = hp
	u.radius = 20.0
	return u


func test_module(e: Array) -> void:
	var sc := GDScript.new()
	sc.source_code = FAKE_RUN
	sc.reload()
	var run: Node2D = sc.new()
	var m: Node2D = load("res://src/game/boons.gd").new()
	run.module = m
	run.player = _unit(Vector2.ZERO, 50.0)
	run.player.max_hp = 100.0
	m.setup(run)
	for c in cards:
		m.on_take(c)
	m.on_take({"id": "s_a"})
	if m.taken.size() != 20:
		e.append("on_take")
	var a := _unit(Vector2(30, 0), 40.0)
	var b := _unit(Vector2(60, 0), 500.0)
	run.enemies = [a, b]
	m.on_hit(a, 1.0, {"src": "boon", "finisher": true})
	m.on_hit(a, 1.0, {"src": "ally", "finisher": true})
	if not m.burns.is_empty():
		e.append("boon / ally hits must not proc")
	m.on_hit(a, 1.0, {"src": "melee", "finisher": true})
	m.on_dash(Vector2.ZERO, Vector2.RIGHT)
	m.on_dash(Vector2.ZERO, Vector2.RIGHT)
	m.on_dash(Vector2.ZERO, Vector2.RIGHT)
	m.on_dash(Vector2.ZERO, Vector2.RIGHT)
	if m.burns.is_empty() or m.patches.size() != 12:
		e.append("burn %d patches %d" % [m.burns.size(), m.patches.size()])
	m.on_perfect_dodge()
	m.on_combo(L.SHOCK_EVERY)
	m.on_special("cung")
	a.knock = Vector2(400, 0)
	b.position = a.position + Vector2(10, 0)
	for i in 120:
		m.update(1.0 / 60.0)
	if run.hits.is_empty():
		e.append("no boon damage")
	elif run.hits.any(func(h): return h[2] != "boon" or h[1] != false):
		e.append("boon damage must be the hero's, tagged boon")
	if run.enemies.has(a):
		e.append("a should have died")
	if run.player.hp != 56.0 or run.dash_cd_t != 0.0:
		e.append("ward heal / dash refresh: %s %s" % [run.player.hp, run.dash_cd_t])
	var pool := STATS.duplicate()
	if not m.wants_opening_pick() or m.offer(pool, [], {}).any(func(c): return not c.has("tags")):
		e.append("opening offer is boons only")
	m.rerolls_left = 1
	var panel: Control = load("res://src/ui/upgrade_panel.gd").new()
	m.decorate_panel(panel, pool, [], {})
	var cb: Callable = panel.reroll_cb
	if cb.call().size() != 3 or not cb.call().is_empty() or m.rerolls_left != 0:
		e.append("reroll count")
	run.endless = true
	if m.wants_opening_pick():
		e.append("no opening pick in endless")
	panel.free()
	for u in [a, b, run.player]:
		u.free()
	m.free()
	run.free()


func test_shop_perm(e: Array) -> void:
	var p: Array = root.get_node("Data").perms.filter(func(x): return x["id"] == "reroll")
	if p.size() != 1 or int(p[0]["cost"]) != 60 or int(p[0]["max"]) != 2:
		e.append("reroll perm")


func test_panel(e: Array) -> void:
	var by := {}
	for c in cards:
		by[c["id"]] = c
	var long := [by["duo_lua_song"], by["song_crash"], by["duo_bong_lua"]]
	for lang in ["vi", "en"]:
		_loc.set_language(lang)
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			for sc in [100, 130]:
				_save.d["text_scale"] = sc
				root.size = size
				var n: Control = load("res://src/ui/upgrade_panel.gd").new()
				n.theme = load("res://src/ui/ui.gd").make_theme()
				n.choices = long
				n.owned_tags = {"lua": true, "song": true}
				n.rerolls = 2
				n.reroll_cb = func(): return [by["trong_combo"], by["lua_dash"], by["bong_ward"]]
				root.add_child(n)
				for i in 4:
					await process_frame
				var view := n.get_viewport_rect().grow(1.0)
				var body: Control = n.find_child("Body", true, false)
				if not view.encloses(body.get_global_rect()):
					e.append("off screen %s %s %d: %s in %s" % [lang, size, sc, body.get_global_rect(), view])
				n._reroll()
				for i in 3:
					await process_frame
				if not view.encloses(body.get_global_rect()) or n.get_viewport().gui_get_focus_owner() == null:
					e.append("after reroll %s %s %d" % [lang, size, sc])
				n.queue_free()
				await process_frame
	_loc.set_language("vi")


func _panel(choices: Array, touch: bool) -> Control:
	var n: Control = load("res://src/ui/upgrade_panel.gd").new()
	n.theme = load("res://src/ui/ui.gd").make_theme()
	n.choices = choices
	n.touchy = touch
	n.opening = true
	n.owned_tags = {"lua": true, "song": true, "trong": true, "bong": true}
	n.rerolls = 2
	n.reroll_cb = func(): return []
	root.add_child(n)
	return n


func _key(code: int) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await process_frame
		await process_frame


## Keys 1/2/3 and the first focus, both only after the input guard.
func test_panel_keys(e: Array) -> void:
	var n := _panel(cards.slice(0, 3), false)
	var got: Array = []
	n.picked.connect(func(u): got.append(u["id"]))
	await process_frame
	await _key(KEY_2)
	await _key(KEY_SPACE)
	if not got.is_empty() or n.get_viewport().gui_get_focus_owner() != null:
		e.append("input during the guard")
	await create_timer(0.7, true, false, true).timeout
	var fo := n.get_viewport().gui_get_focus_owner()
	if not (fo is Button) or fo.name != "Take":
		e.append("first card has no focus")
	await _key(KEY_2)
	await _key(KEY_2)
	if got != [cards[1]["id"]]:
		e.append("key 2 picks card 2 once: %s" % str(got))
	n.queue_free()
	await process_frame


## The bigger phone cards still fit the 1280x720 battle canvas, whichever cards are offered.
func test_panel_phone(e: Array) -> void:
	for lang in ["vi", "en"]:
		_loc.set_language(lang)
		for sc in [100, 130]:
			_save.d["text_scale"] = sc
			root.size = Vector2i(1280, 720)
			var worst := Vector2.ZERO
			for i in range(0, cards.size(), 3):
				var n := _panel(cards.slice(i, i + 3) if i + 3 <= cards.size() else cards.slice(cards.size() - 3), true)
				for f in 3:
					await process_frame
				var body: Control = n.find_child("Body", true, false)
				worst = worst.max(body.size)
				n.queue_free()
				await process_frame
			if worst.x > 1280.0 or worst.y > 720.0:
				e.append("%s %d: cards need %s" % [lang, sc, worst])
	_save.d["text_scale"] = 100
	_loc.set_language("vi")
