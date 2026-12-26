extends SceneTree
## Headless tests for two-player battle rules (src/core/coop_logic.gd), the P2 actions in src/core/keymap.gd and src/data/ui/coop.json.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/coop_tests.gd --quit-after 3000
## The real save is restored afterwards. The battle itself (run.gd + coop.gd) is measured with the bot: --coop, see docs/modules.md.

var L: GDScript
var K: GDScript
var _pass := 0
var _fail := 0
var _save: Node
var _loc: Node


func _initialize() -> void:
	await process_frame
	L = load("res://src/core/coop_logic.gd")
	K = load("res://src/core/keymap.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var before := JSON.stringify(_save.d)
	for t in [test_scale, test_touch, test_move, test_revive, test_team, test_frame, test_tether, test_target, test_nearer, test_bot, test_keymap_defaults,
			test_keymap_compat, test_keymap_conflict, test_keymap_apply, test_strings, test_p2_hits, test_p2_dodge, test_p2_events, test_p2_boss, test_p2_rescue]:
		var errs: Array = []
		t.call(errs)
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = JSON.parse_string(before)
	K.apply_saved()  # the apply() tests changed the InputMap
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _eq(errs: Array, got: Variant, want: Variant, what: String) -> void:
	if got != want:
		errs.append("%s: got %s want %s" % [what, str(got), str(want)])


func test_scale(errs: Array) -> void:
	var dm := {"hp": 1.2, "count": 1.15, "speed": 1.08}
	var s: Dictionary = L.scaled(dm)
	_eq(errs, snappedf(float(s["hp"]), 0.001), 1.68, "hp x1.4")
	_eq(errs, snappedf(float(s["count"]), 0.001), 1.61, "count x1.4")
	_eq(errs, s["speed"], 1.08, "speed unchanged")
	_eq(errs, dm["hp"], 1.2, "input untouched")


func test_touch(errs: Array) -> void:
	_eq(errs, L.touch_only(["web", "web_android"]), true, "android web")
	_eq(errs, L.touch_only(["mobile"]), true, "mobile")
	_eq(errs, L.touch_only(["web"]), false, "desktop web")
	_eq(errs, L.touch_only([]), false, "desktop")


func test_move(errs: Array) -> void:
	_eq(errs, L.move_vector(0, 0, 0, 0), Vector2.ZERO, "idle")
	_eq(errs, L.move_vector(0, 0, 0, 1), Vector2.RIGHT, "right")
	_eq(errs, L.move_vector(1, 0, 0, 0), Vector2.UP, "up")
	_eq(errs, L.move_vector(0, 0, 1, 1), Vector2.ZERO, "opposite keys cancel")
	var d: Vector2 = L.move_vector(1, 0, 0, 1)
	if absf(d.length() - 1.0) > 0.001:
		errs.append("diagonal is not faster: %s" % str(d))
	_eq(errs, L.stick_vector(0.1, 0.1), Vector2.ZERO, "stick dead zone")
	var s: Vector2 = L.stick_vector(1.0, 0.0)
	if absf(s.x - 1.0) > 0.001:
		errs.append("full stick = 1: %s" % str(s))
	if L.stick_vector(0.6, 0.0).x >= 0.6:
		errs.append("stick is rescaled past the dead zone")


func test_revive(errs: Array) -> void:
	var t := 0.0
	var steps := 0
	while not L.revived(t) and steps < 1000:
		t = L.revive_step(t, true, 0.1)
		steps += 1
	if steps < 19 or steps > 21:
		errs.append("2 s of standing next to them revives (%d steps of 0.1)" % steps)
	t = L.revive_step(1.0, false, 0.25)
	_eq(errs, t, 0.5, "leaving makes progress fall back twice as fast")
	_eq(errs, L.revive_step(0.1, false, 5.0), 0.0, "never below zero")
	_eq(errs, L.revive_step(1.9, true, 5.0), L.REVIVE_TIME, "capped at the revive time")
	_eq(errs, L.near_enough(Vector2.ZERO, Vector2(100, 0)), true, "near")
	_eq(errs, L.near_enough(Vector2.ZERO, Vector2(150, 0)), false, "far")


func test_team(errs: Array) -> void:
	_eq(errs, L.team_lost(0.0, 50.0), false, "one standing")
	_eq(errs, L.team_lost(10.0, 0.0), false, "other standing")
	_eq(errs, L.team_lost(0.0, 0.0), true, "both down")
	_eq(errs, L.team_lost(-5.0, -1.0), true, "negative hp counts as down")


func test_frame(errs: Array) -> void:
	var view := Vector2(1280, 720)
	var f: Dictionary = L.frame(Vector2(500, 400), Vector2(560, 440), view)
	_eq(errs, f["zoom"], 1.0, "close together: no zoom")
	_eq(errs, f["center"], Vector2(530, 420), "centre between")
	f = L.frame(Vector2(0, 0), Vector2(1200, 650), view)
	if float(f["zoom"]) >= 1.0 or float(f["zoom"]) < 0.6:
		errs.append("max apart zooms out a bit: %s" % str(f["zoom"]))
	f = L.frame(Vector2(0, 0), Vector2(9000, 9000), view)
	_eq(errs, f["zoom"], L.MIN_ZOOM, "never below the minimum")
	# at the tether limit both heroes are inside the view with margin
	f = L.frame(Vector2(0, 0), L.MAX_APART, view)
	var half: Vector2 = view / float(f["zoom"]) * 0.5
	if L.MAX_APART.x * 0.5 > half.x or L.MAX_APART.y * 0.5 > half.y:
		errs.append("both heroes fit on screen at the tether limit")
	_eq(errs, L.frame_one(Vector2(3, 4))["zoom"], 1.0, "single hero")


func test_tether(errs: Array) -> void:
	_eq(errs, L.tether(Vector2(500, 500), Vector2(520, 480)), Vector2(520, 480), "inside is untouched")
	var t: Vector2 = L.tether(Vector2(0, 0), Vector2(5000, -5000))
	_eq(errs, t, Vector2(L.MAX_APART.x * 0.5, -L.MAX_APART.y * 0.5), "clamped to the box")
	if L.MAX_APART.x > 1280.0 or L.MAX_APART.y > 720.0:
		errs.append("never further than one screen apart")


func test_target(errs: Array) -> void:
	var a := Vector2(0, 0)
	var b := Vector2(1000, 0)
	_eq(errs, L.pick_target(Vector2(100, 0), a, false, b, false), 0, "nearer to P1")
	_eq(errs, L.pick_target(Vector2(900, 0), a, false, b, false), 1, "nearer to P2")
	_eq(errs, L.pick_target(Vector2(100, 0), a, true, b, false), 1, "P1 down: go for P2")
	_eq(errs, L.pick_target(Vector2(100, 0), a, false, b, true), 0, "P2 down: go for P1")
	_eq(errs, L.pick_target(Vector2(100, 0), a, true, b, true), -1, "both down: nobody")
	# stickiness: just past the middle keeps the current target, clearly past it switches
	_eq(errs, L.pick_target(Vector2(510, 0), a, false, b, false, 0), 0, "keeps P1 near the middle")
	_eq(errs, L.pick_target(Vector2(700, 0), a, false, b, false, 0), 1, "switches when P2 is clearly closer")
	# a spread of enemies between two heroes splits between them
	var n0 := 0
	for x in range(0, 1001, 50):
		if L.pick_target(Vector2(x, 0), a, false, b, false) == 0:
			n0 += 1
	if n0 < 8 or n0 > 13:
		errs.append("enemies split about evenly (%d of 21 go for P1)" % n0)


func test_nearer(errs: Array) -> void:
	_eq(errs, L.nearer(Vector2(100, 0), Vector2.ZERO, false, Vector2(1000, 0), false), 0, "pickup near P1")
	_eq(errs, L.nearer(Vector2(900, 0), Vector2.ZERO, false, Vector2(1000, 0), false), 1, "pickup near P2")
	_eq(errs, L.nearer(Vector2(100, 0), Vector2.ZERO, true, Vector2(1000, 0), false), 1, "downed hero cannot pick up")
	_eq(errs, L.nearer(Vector2(100, 0), Vector2.ZERO, true, Vector2(1000, 0), true), -1, "both down")


func test_bot(errs: Array) -> void:
	var me := Vector2(0, 0)
	var p: Dictionary = L.bot_plan(me, Vector2(500, 0), true, [])
	if (p["move"] as Vector2).x <= 0.9:
		errs.append("walks to a downed partner")
	p = L.bot_plan(me, Vector2(40, 0), true, [])
	_eq(errs, p["move"], Vector2.ZERO, "stays when next to the downed partner")
	p = L.bot_plan(me, Vector2(100, 0), false, [Vector2(300, 0)])
	_eq(errs, p["attack"], true, "attacks an enemy in range")
	p = L.bot_plan(me, Vector2(100, 0), false, [Vector2(900, 0)])
	_eq(errs, p["attack"], false, "no attack on a far enemy")
	p = L.bot_plan(me, Vector2(0, 0), false, [Vector2(50, 0), Vector2(0, 60)])
	_eq(errs, p["dash"], true, "dashes out of a crowd")
	p = L.bot_plan(me, Vector2(800, 0), false, [])
	if (p["move"] as Vector2).x <= 0.5:
		errs.append("catches up with the partner")


func test_keymap_defaults(errs: Array) -> void:
	var d: Dictionary = K.default_data()
	_eq(errs, K.key_of(d, "p2_up", 0), KEY_UP, "p2 up")
	_eq(errs, K.key_of(d, "p2_attack", 0), KEY_ENTER, "p2 attack")
	_eq(errs, K.key_of(d, "p2_attack", 1), KEY_KP_ENTER, "p2 attack 2")
	_eq(errs, K.key_of(d, "p2_dash", 0), KEY_SHIFT, "p2 dash")
	_eq(errs, K.key_of(d, "move_up", 1), KEY_UP, "P1 default keeps its arrow keys")
	_eq(errs, K.detect_preset(d), "wasd", "P2 keys do not change preset detection")


func test_keymap_compat(errs: Array) -> void:
	# an old save with no P2 keys: P2 gets the defaults, P1 keys survive
	var old := {"keys": {"move_up": [KEY_I, 0], "attack": [KEY_F, 0]}, "pad": {}}
	var d: Dictionary = K.from_dict(old)
	_eq(errs, K.key_of(d, "move_up", 0), KEY_I, "old P1 key kept")
	_eq(errs, K.key_of(d, "p2_left", 0), KEY_LEFT, "P2 default filled in")
	# a saved P2 binding round-trips through JSON (floats) and the P1 actions list is unchanged
	var d2: Dictionary = K.default_data()
	K.set_key(d2, "p2_dash", 0, KEY_M)
	var back: Dictionary = K.from_dict(JSON.parse_string(JSON.stringify(K.to_dict(d2))))
	_eq(errs, K.key_of(back, "p2_dash", 0), KEY_M, "p2 round trip")
	_eq(errs, K.ACTIONS.size(), 12, "P1 actions: 11 plus special")


func test_keymap_conflict(errs: Array) -> void:
	var d: Dictionary = K.default_data()
	_eq(errs, K.set_key(d, "p2_dash", 0, KEY_ENTER), "conflict", "P2 keys conflict with each other")
	_eq(errs, K.set_key(d, "p2_dash", 0, KEY_W), "ok", "P2 may share a key with P1 (P1 loses it in co-op)")
	var s: Dictionary = K.sanitize({"keys": {"p2_up": [KEY_Q, 0], "p2_down": [KEY_Q, 0]}, "pad": {}})
	_eq(errs, K.key_of(s, "p2_up", 0), KEY_Q, "first P2 owner keeps the key")
	_eq(errs, K.key_of(s, "p2_down", 0), KEY_DOWN, "duplicate P2 key replaced by the default")
	_eq(errs, K.key_of(s, "move_up", 1), KEY_UP, "P1 default arrow keys not removed by sanitize")


func _has_key(action: String, code: int, loc: int = -1) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and (e as InputEventKey).physical_keycode == code:
			if loc < 0 or int((e as InputEventKey).location) == loc:
				return true
	return false


func test_keymap_apply(errs: Array) -> void:
	K.apply(K.default_data())
	if not _has_key("p2_up", KEY_UP) or not _has_key("move_up", KEY_UP):
		errs.append("single player: both clusters exist, P1 keeps the arrows")
	K.apply(K.default_data(), true)
	if _has_key("move_up", KEY_UP) or _has_key("move_left", KEY_LEFT):
		errs.append("co-op: P1 loses the arrow keys")
	if not _has_key("move_up", KEY_W) or not _has_key("attack", KEY_J):
		errs.append("co-op: P1 keeps WASD / J")
	if not _has_key("p2_dash", KEY_SHIFT, KEY_LOCATION_RIGHT):
		errs.append("co-op: P2 dash is the RIGHT Shift")
	if not _has_key("dash", KEY_SHIFT, KEY_LOCATION_LEFT) or _has_key("dash", KEY_SHIFT, KEY_LOCATION_RIGHT):
		errs.append("co-op: P1 dash is the LEFT Shift only")
	K.apply_saved()
	if not _has_key("move_up", KEY_UP) or not _has_key("dash", KEY_SHIFT):
		errs.append("leaving co-op restores the normal layout")
	if _has_key("dash", KEY_SHIFT, KEY_LOCATION_LEFT):
		errs.append("normal layout has no location restriction")


func test_strings(errs: Array) -> void:
	var keys := ["cp_title", "cp_chip", "cp_on", "cp_off", "cp_set_label", "cp_set_desc", "cp_touch_note", "cp_briefing_note", "cp_joined", "cp_p1", "cp_p2",
		"cp_hud", "cp_down", "cp_reviving", "cp_revived", "cp_keys_title", "cp_keys_note"]
	for a in K.ACTIONS_P2:
		keys.append("cp_act_" + a)
	for lang in ["vi", "en"]:
		_loc.set_language(lang)
		for k in keys:
			if _loc.t(k) == k:
				errs.append("missing string %s (%s)" % [k, lang])
	_loc.set_language("vi")
	_eq(errs, K.act_label("p2_attack"), _loc.t("cp_act_p2_attack"), "act_label P2")
	_eq(errs, K.act_label("attack"), K.text("km_act_attack"), "act_label P1")


class StubSide:
	var n := 0
	func on_perfect_dodge() -> void:
		n += 1


class StubShot:
	var position := Vector2.ZERO
	var prev := Vector2.INF
	var radius := 9.0
	var dmg := 10.0


class StubRun:
	var side = StubSide.new()
	var run_merit := 0
	var perfect_dodges := 0
	var meter := 0.0
	var coop = null
	var player = null
	func _gain_meter(v: float) -> void:
		meter += v
	const WEAPONS := {"cheo": {"melee": true, "rate": 0.5, "dmg": 10.0}}
	const HELPER_DMG := 0.5
	var weapon := "cheo"
	var mods := {"melee_r": 1.0, "dmg": 1.0}
	var dm := {"damage": 1.0}
	var helper := false
	var bot := true
	var terrain = null
	var enemies: Array = []
	var from := Vector2.ZERO
	var target = null
	var rule = null
	var tide_mode := false
	func _damage_enemy(_e, _d, _a, _b, _i, from_dir := Vector2.ZERO) -> void:
		from = from_dir
	func _float_text(_p, _s, _c) -> void:
		pass
	func _particle(_p, _c, _n) -> void:
		pass
	func _lunge_hit(e) -> float:   # the real rule is run.gd's, checked with a real battle in tide_drops_tests
		return 2.0 if e.lunge_t > 0.0 else 1.0


## Player 2's hits and hurts: the shield guard sees P2's side, and a charger's lunge hits as hard as on P1.
func test_p2_hits(errs: Array) -> void:
	var co: Node2D = load("res://src/game/coop.gd").new()
	var run := StubRun.new()
	var me = load("res://src/game/unit.gd").new()
	var foe = load("res://src/game/unit.gd").new()
	co.run = run
	co.unit = me
	me.hp = 100.0
	me.radius = 22.0
	foe.radius = 20.0
	foe.position = Vector2(50, 0)
	foe.contact_dmg = 10.0
	run.enemies = [foe]
	co._attack(true)
	_eq(errs, run.from, Vector2(-50, 0), "melee passes the direction to P2")
	foe.position = Vector2(10, 0)
	co.contact(foe)
	_eq(errs, me.hp, 90.0, "plain contact")
	me.hurt_cd = 0.0
	foe.lunge_t = 0.3
	co.contact(foe)
	_eq(errs, me.hp, 70.0, "lunge contact is doubled")
	for n in [co, me, foe]:
		n.free()


## A dash early enough counts as a perfect dodge for player 2 too, once per dash; fast shots do not tunnel.
func test_p2_dodge(errs: Array) -> void:
	var co: Node2D = load("res://src/game/coop.gd").new()
	var run := StubRun.new()
	var me = load("res://src/game/unit.gd").new()
	co.run = run
	co.unit = me
	me.hp = 100.0
	me.radius = 22.0
	co.dash_t = 0.2
	co.hurt(10.0)
	co.hurt(10.0)
	_eq(errs, me.hp, 100.0, "dash blocks")
	_eq(errs, [run.side.n, run.perfect_dodges, run.run_merit], [1, 1, 1], "one perfect dodge per dash")
	if run.meter <= 0.0:
		errs.append("the dodge fills the shared meter")
	co.dodged = false
	co.dash_t = 0.01
	co.hurt(10.0)
	_eq(errs, run.side.n, 1, "late dash only blocks")
	co.dash_t = 0.0
	var shot := StubShot.new()
	shot.prev = Vector2(-60, 0)
	shot.position = Vector2(60, 0)
	_eq(errs, co.hit_by_shot(shot), true, "shot hits along its step")
	_eq(errs, me.hp, 90.0, "shot damage")
	for n in [co, me]:
		n.free()


## An event's heal reaches both standing heroes and revives nobody.
func test_p2_events(errs: Array) -> void:
	var ev: Node2D = load("res://src/game/events.gd").new()
	var co: Node2D = load("res://src/game/coop.gd").new()
	var run := StubRun.new()
	var one = load("res://src/game/unit.gd").new()
	var two = load("res://src/game/unit.gd").new()
	for u in [one, two]:
		u.max_hp = 100.0
		u.hp = 40.0
	run.player = one
	co.unit = two
	run.coop = co
	ev.run = run
	ev._reward("cart")
	_eq(errs, [one.hp, two.hp], [65.0, 65.0], "both healed")
	one.hp = 0.0
	ev._reward("cart")
	_eq(errs, [one.hp, two.hp], [0.0, 90.0], "downed hero is not revived")
	for n in [ev, co, one, two]:
		n.free()


## A flagship boss turns to player 2 while player 1 is down.
func test_p2_boss(errs: Array) -> void:
	var boss: Node2D = load("res://src/game/flagship_boss.gd").new()
	var co: Node2D = load("res://src/game/coop.gd").new()
	var run := StubRun.new()
	var one = load("res://src/game/unit.gd").new()
	var two = load("res://src/game/unit.gd").new()
	var foe = load("res://src/game/unit.gd").new()
	for u in [one, two]:
		u.hp = 100.0
	one.position = Vector2(-900, 0)
	two.position = Vector2(900, 0)
	foe.speed = 100.0
	run.player = one
	run.target = load("res://src/game/unit.gd").new()
	co.run = run
	co.unit = two
	run.coop = co
	boss.run = run
	boss.cfg = {"moves": ["ram"]}
	boss.land = true
	_eq(errs, boss._hero(), one, "player 1 while standing")
	one.hp = 0.0
	_eq(errs, boss._hero(), two, "player 2 while player 1 is down")
	var v: Vector2 = boss.think(foe, 0.1, run.target)
	if v.x <= 0.0:
		errs.append("the boss walks to the standing hero: %s" % str(v))
	for n in [boss, co, one, two, foe, run.target]:
		n.free()


## Player 2 can reach a villager; a downed player 2 cannot.
func test_p2_rescue(errs: Array) -> void:
	var side: Node2D = load("res://src/game/objectives.gd").new()
	var co: Node2D = load("res://src/game/coop.gd").new()
	var run := StubRun.new()
	var one = load("res://src/game/unit.gd").new()
	var two = load("res://src/game/unit.gd").new()
	two.position = Vector2(500, 0)
	two.radius = 22.0
	run.player = one
	co.unit = two
	run.coop = co
	side.run = run
	side.n = 1
	side.folk = [{"p": Vector2(500, 0), "safe": Vector2.ZERO, "saved": false, "t": 0.0, "ph": 0.0}]
	two.hp = 0.0
	side._update_folk(0.1)
	_eq(errs, side.got, 0, "a downed player 2 saves nobody")
	two.hp = 50.0
	side._update_folk(0.1)
	_eq(errs, side.got, 1, "player 2 saves the villager")
	for n in [side, co, one, two]:
		n.free()
