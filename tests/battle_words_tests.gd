extends SceneTree
## Text on screen during a fight (episode rules, side goal, events, champions, coach): an order is at most 8 words
## in each language, and facts, legends and lessons are kept for the pause screen with their truth label.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/battle_words_tests.gd --quit-after 3000

## Strings files that are only shown in a fight; every key counts except "_note", "_card" and "_long" ones.
const FILES := ["coach", "foes", "events", "elites", "objectives"]
## In-fight strings that may be longer, and why.
const EXCEPT := {
	"ts_rule_parallel": "name and truth label of a line on the map (provisional, 1954), not a message",
}
## Notes that must carry this label in Vietnamese / English.
const LABELS := {
	"bt_rule_charge_first_note": ["[Truyền thuyết]", "[Legend]"],
	"bt_rule_intro_note": ["hư cấu", "fictional"],
	"cl_rule_fact_note": ["[Có thật]", "[True]"],
	"cl_rule_legend_note": ["[Truyền thuyết]", "[Legend]"],
	"cangbuon_intro_note": ["không phải lịch sử", "not history"],
	"dd_rule_legend_note": ["[Truyền thuyết]", "[Legend]"],
	"dt_intro_note": ["không phải lịch sử", "not history"],
	"gev_note": ["không phải lịch sử", "not to history"],
	"hb_rule_fact_note": ["[Có thật]", "[True]"],
	"hb_rule_intro_note": ["[Truyền thuyết]", "[Legend]"],
	"hb_rule_legend_note": ["[Truyền thuyết]", "[Legend]"],
	"khaihoang_intro_note": ["hư cấu", "fiction"],
	"kr_boss_note": ["ẩn dụ", "metaphor"],
	"lh_boss_note": ["tranh luận", "debated"],
	"lt_rule_intro_note": ["hư cấu", "fictional"],
	"mt_rule_intro_note": ["không phải sử liệu", "not a source"],
	"muagat_intro_note": ["không phải lịch sử", "not history"],
	"nt_rule_intro_note": ["hư cấu", "fiction"],
	"td_rule_lesson_support_note": ["bàn luận", "debated"],
	"tdd_rule_intro_note": ["hư cấu", "fiction"],
	"ts_rule_intro_note": ["tưởng tượng", "imagined"],
}

var Say: GDScript
var _loc: Node
var _main: Node
var _all := {}
var _fail := 0


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fail += 1
		print("FAIL  ", what)


func _initialize() -> void:
	await process_frame
	Say = load("res://src/game/battle_say.gd")
	_loc = root.get_node("Loc")
	var save: Node = root.get_node("Save")
	save.path = "user://_battle_words_tests_save.json"
	save.d = save._defaults()
	(save.d["seen"] as Array).append("tutorial_controls")
	save.set_v("low_fx", true)
	var fx: Node = root.get_node("Fx")
	_main = _script("extends Node\nvar said: Array = []\nvar toast_box = null\nfunc toast(t, _c = null) -> void:\n\tsaid.append(str(t))\n").new()
	root.add_child(_main)
	fx.main = _main
	_strings()
	_labels()
	_sources()
	_helper()
	_coach(save)
	for l: String in ["vi", "en"]:
		_loc.lang = l
		_battles(l)
		await process_frame
	fx.main = null
	print("---- battle words: %d failed, 0 fail" % _fail if _fail == 0 else "---- battle words: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _script(src: String) -> GDScript:
	var s := GDScript.new()
	s.source_code = src
	s.reload()
	return s


func _read(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/" + file + ".json"))


func _short(s: String, what: String) -> void:
	var n: int = Say.words(s.replace("%%", "%"))
	_ok(n <= int(Say.MAX_WORDS), "%s: %d words: %s" % [what, n, s])


func _strings() -> void:
	var files: Array = FILES.duplicate()
	for f in DirAccess.get_files_at("res://src/data/ui"):
		if f.begins_with("rule_") and f.ends_with(".json"):
			files.append(f.get_basename())
	_ok(files.size() >= 36, "every rule file is read: %d" % files.size())
	for f: String in files:
		var d := _read(f)
		_all.merge(d)
		for k: String in d:
			for l in ["vi", "en"]:
				var s := str(d[k].get(l, ""))
				_ok(s != "", "%s lacks %s" % [k, l])
				if not (k.ends_with("_note") or k.ends_with("_card") or k.ends_with("_long") or EXCEPT.has(k)):
					_short(s, "%s.%s %s" % [f, k, l])
	for k: String in EXCEPT:
		_ok(_all.has(k), "stale exception " + k)
	# longest forms of the lines that take names
	for l in ["vi", "en"]:
		for id in ["gk", "hh", "nh"]:
			var fort := str(_all["tt_name_" + id][l])
			_short(str(_all["tt_leg"][l]) % [fort, 60], "tt_leg " + l)
			_short(str(_all["tt_late"][l]) % fort, "tt_late " + l)
			_short(str(_all["tt_taken"][l]) % fort, "tt_taken " + l)
		for g in ["1", "2", "3"]:
			_short(str(_all["tt_speed"][l]) % [3, 3, str(_all["tt_grade_" + g][l]), 15], "tt_speed " + l)
		var places := ["hanoi", "hue", "saigon", "badinh"]
		for i in 3:
			_short(str(_all["tkn_joined"][l]) % [str(_all["tkn_name_" + places[i]][l]), str(_all["tkn_name_" + places[i + 1]][l])], "tkn_joined " + l)


func _labels() -> void:
	for k: String in LABELS:
		if not _all.has(k):
			_ok(false, "missing note " + k)
			continue
		_ok(LABELS[k][0] in str(_all[k]["vi"]) and LABELS[k][1] in str(_all[k]["en"]), k + " lost its truth label")
	# a short line that names a legend, an invented foe or a metaphor keeps the label too
	for k: String in ["bt_rule_charge_ready", "bt_rule_hud_ready", "bt_rule_hud_cd", "bt_rule_float_charge", "hb_rule_hud"]:
		_ok("truyền thuyết" in str(_all[k]["vi"]) and "legend" in str(_all[k]["en"]), k + " needs the legend label")
	for k: String in ["bt_rule_relief_warn", "bt_rule_relief_come", "bt_rule_hud_relief", "tdi_boss", "tdd_rule_boss", "nt_rule_hud_crowd"]:
		_ok("hư cấu" in str(_all[k]["vi"]) and "fiction" in str(_all[k]["en"]), k + " needs the fiction label")


## Every message goes through battle_say.gd and asks for a key that has an order or a note.
func _sources() -> void:
	var re := RegEx.create_from_string("(?:_say\\(\"[^\"]*\"(?: % \\w+)?, |_toast\\(|Say\\.tell\\(run, |Say\\.note\\(run, )\"(\\w+)\"(?! [+%])")
	var n := 0
	for f in DirAccess.get_files_at("res://src/game/rules"):
		if not f.ends_with(".gd"):
			continue
		var src := FileAccess.get_file_as_string("res://src/game/rules/" + f)
		_ok(not "main.toast(" in src, f + " must use battle_say.gd, not toast")
		_ok("func hud_icon" in src and "func hud_ratio" in src, f + " offers hud_icon and hud_ratio")
		for m in re.search_all(src):
			n += 1
			_ok(_all.has(m.get_string(1)) or _all.has(m.get_string(1) + "_note"), "%s: no text for %s" % [f, m.get_string(1)])
	_ok(n > 90, "found the messages: %d" % n)


func _helper() -> void:
	_loc.lang = "vi"
	_ok(Say.words("Lũy: 80% · 70%") == 3 and Say.words("a\nb  c!") == 3, "words are counted without signs")
	var run: RefCounted = _script("extends RefCounted\nvar facts_kept: Array[String] = []\nfunc keep_fact(t: String) -> void:\n\tfacts_kept.append(t)\n").new()
	_main.said.clear()
	Say.tell(run, "cl_rule_intro", Color.WHITE)
	Say.tell(run, "cl_rule_intro", Color.WHITE)
	_ok(_main.said.size() == 2 and _main.said[0] == "Nỏ hết tên? Chạy tới kho!", "the order is shown: %s" % [_main.said])
	_ok(run.facts_kept.size() == 1, "its note is kept once")
	Say.tell(run, "cl_rule_legend", Color.WHITE)
	_ok(_main.said.size() == 2 and run.facts_kept.size() == 2 and str(run.facts_kept[1]).begins_with("[Truyền thuyết]"), "a legend is kept, not shown")
	Say.note(null, "cl_rule_legend")
	Say.tell(RefCounted.new(), "cl_rule_legend", Color.WHITE)
	_ok(_main.said.size() == 2, "a battle without keep_fact shows nothing either")


func _coach(save: Node) -> void:
	var C: GDScript = load("res://src/game/coach.gd")
	var c: Node2D = C.new()
	root.add_child(c)
	_main.said.clear()
	for k in ["cover", "officer", "rout", "marsh"]:
		c._show(k, k, null)
	_ok(_main.said.size() == int(C.MAX_TIPS), "at most %d new tips in a battle: %s" % [C.MAX_TIPS, _main.said])
	_ok(not (save.d["seen"] as Array).has("coach_rout"), "a tip that was not shown comes in a later battle")
	c._show("low_hp", "low_hp", null)
	_ok(_main.said.size() == int(C.MAX_TIPS) + 1, "the low health warning always comes")
	var stub: Node2D = _script("extends Node2D\nvar hud_cmd: Array = []\n").new()
	c.set("run", stub)
	_ok(not c._pulse_orders() and not (save.d["seen"] as Array).has("coach_allies"), "no order buttons: nothing happens, asked again later")
	var btn := Button.new()
	stub.add_child(btn)
	root.add_child(stub)
	stub.hud_cmd = [btn]
	_main.said.clear()
	_ok(c._pulse_orders() and _main.said.is_empty(), "the order buttons light up without words")
	_ok(not c._pulse_orders(), "only once")
	stub.free()
	var long: Array = C.how_to_fight()
	_ok(long.size() == 11, "the pause screen gets every long tip")
	for t: String in long:
		_ok(Say.words(t) > 3 and not t.ends_with("_long"), "long tip: " + t)
	c.free()


## Each episode rule in a real battle: the hero walks where the test bot would go; every toast and HUD line is short.
func _battles(l: String) -> void:
	var seen := 0
	for f in DirAccess.get_files_at("res://src/data/episodes"):
		if not f.begins_with("ep") or not f.ends_with(".json"):
			continue
		var ep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/" + f))
		var id := str(ep.get("mode", {}).get("rule", ""))
		if id == "" or not ResourceLoader.exists("res://src/game/rules/%s.gd" % id):
			continue
		seen += 1
		var r: Node = load("res://src/game/run.gd").new()
		r.args = {"episode": f.get_basename()}
		root.add_child(r)
		r.set_process(false)
		r.set_physics_process(false)
		r.tut = -1
		_main.said.clear()
		var rule: Node = r.rule
		if rule == null:
			_ok(false, f + ": rule not loaded")
			r.free()
			continue
		_hud(rule, "%s %s start" % [id, l])
		rule.on_wave_start(0)
		var orders: int = _main.said.size()
		_ok(orders >= 1 and orders <= 2, "%s %s: the battle opens with one order: %s" % [id, l, _main.said])
		for i in 240:  # 60 seconds
			if rule.has_method("bot_goal"):
				var to: Vector2 = rule.bot_goal()
				if to != Vector2.INF:
					r.player.position = to
			rule.update(0.25)
			if i % 20 == 0:
				_hud(rule, "%s %s" % [id, l])
		if rule.has_method("on_cycle_done"):
			rule.on_cycle_done(0)
		r.boss_cycle = true
		rule.on_wave_start(r.cycles)
		_hud(rule, "%s %s boss" % [id, l])
		for s: String in _main.said:
			_short(s, "%s %s shown" % [id, l])
		r.free()
	_ok(seen >= 31, "every rule was played: %d" % seen)


func _hud(rule: Node, what: String) -> void:
	_short(str(rule.hud_text()), what + " hud")
	_ok(Say.ICONS.has(rule.hud_icon()), what + ": unknown icon " + str(rule.hud_icon()))
	var k: float = rule.hud_ratio()
	_ok(is_equal_approx(k, -1.0) or k >= 0.0 and k <= 1.0001, "%s: ratio %f" % [what, k])
