extends SceneTree
## Headless tests for the "next goal" rules, seals, the defend-target watch and the layout of the results,
## timeline and story screens. The real save is never written: everything goes to user://_gl_tests/.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/goals_logic_tests.gd --quit-after 3000

const DIR := "user://_gl_tests/"
const SIZES := [Vector2i(1280, 720), Vector2i(1558, 720)]  # 1280x720, and the canvas of an 844x390 phone
const PERMS := [
	{"id": "hp", "name": {"vi": "Máu", "en": "Health"}, "cost": 20, "max": 2},
	{"id": "w_giao", "weapon": "giao", "name": {"vi": "Giáo", "en": "Spear"}, "cost": 40, "max": 1},
]

var G: GDScript = null
var _save: Node
var _loc: Node
var _data: Node
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	G = load("res://src/core/goals_logic.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_data = root.get_node("Data")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path := str(_save.path)
	var saved_lang: String = _loc.lang
	var saved_bi: bool = _loc.bilingual
	DirAccess.make_dir_recursive_absolute(DIR)
	_save.path = DIR + "save.json"
	_save.d = _save._defaults()
	for t: Callable in [t_loss, t_win, t_limit, t_shop, t_seals, t_missing, t_watch, t_strings, t_reload, t_easy]:
		_report(t.get_method(), t.call())
	for t: Callable in [t_results_layout, t_easy_button, t_timeline_layout, t_story_layout]:
		_report(t.get_method(), await t.call())
	_save.d = saved
	_save.path = saved_path
	_save._dirty = false
	_loc.lang = saved_lang
	_loc.bilingual = saved_bi
	var da := DirAccess.open(DIR)
	for f in da.get_files():
		da.remove(f)
	DirAccess.remove_absolute(DIR)
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _report(name: String, errs: Array) -> void:
	for m in errs:
		_fail += 1
		print("FAIL  %s: %s" % [name, m])
	if errs.is_empty():
		_pass += 1
		print("PASS  %s" % name)


func _res(extra: Dictionary) -> Dictionary:
	var r := {"episode": "e", "win": true, "difficulty": "normal", "quiz_right": 1, "quiz_total": 3, "time": 200,
		"side": "Cứu dân", "bonus": false, "hp_frac": 0.3, "best_combo": 12}
	r.merge(extra, true)
	return r


func _types(out: Dictionary) -> Array:
	return (out["goals"] as Array).map(func(g): return g["type"])


func _eq(e: Array, got: Variant, want: Variant, what: String) -> void:
	if got != want:
		e.append("%s: got %s, want %s" % [what, got, want])


func t_loss() -> Array:
	var e: Array = []
	var out: Dictionary = G.compute(_res({"win": false, "cause": "target", "boss_hp_frac": 0.421}), {"merit": 5}, PERMS)
	_eq(e, _types(out), ["cause", "perm"], "loss ranking")
	var lines: Array = out["goals"][0]["lines"]
	_eq(e, lines.map(func(l): return l[0]), ["goal_cause_target", "goal_tip_target", "goal_boss_hp"], "cause lines")
	_eq(e, lines[2][1], [43], "boss percent")
	out = G.compute(_res({"win": false, "cause": "", "boss_hp_frac": -1.0}), {}, [])
	_eq(e, out["goals"], [], "unknown cause, no boss")
	return e


func t_easy() -> Array:
	var e: Array = []
	var lost := {"win": false, "cause": "hero", "quiz_total": 3}
	_eq(e, _types(G.compute(_res(lost), {"losses": 1}, PERMS)).has("easy"), false, "1 loss")
	for d in ["normal", "hard", "hero"]:
		lost["difficulty"] = d
		var out: Dictionary = G.compute(_res(lost), {"losses": 2}, PERMS)
		_eq(e, _types(out), ["cause", "easy", "perm"], "2 losses on " + d)
		_eq(e, out["goals"][1].get("difficulty"), "easy", "offers easy")
	lost["difficulty"] = "easy"
	_eq(e, _types(G.compute(_res(lost), {"losses": 2}, PERMS)).has("easy"), false, "2 losses on easy")
	_eq(e, _types(G.compute(_res({}), {"losses": 5}, PERMS)).has("easy"), false, "a win")
	return e


func t_easy_button() -> Array:
	var e: Array = []
	var id: String = _data.episodes[0]["id"]
	_loc.lang = "en"
	_loc.bilingual = true
	for case in [[1, "normal", false], [2, "normal", true], [2, "easy", false]]:
		_save.d = _save._defaults()
		_save.d["difficulty"] = case[1]
		_save.d["adapt"] = {id: {"losses": case[0]}}
		var args := _res({"episode": id, "win": false, "cause": "hero", "quiz_total": 3, "difficulty": case[1]})
		for size: Vector2i in SIZES:
			var s: Array = await _screen("res://src/ui/results.gd", args, size)
			var found := not (s[1] as Control).find_children("*", "Button", true, false).filter(
				func(b): return (b as Button).text == _loc.t("goal_btn_easy")).is_empty()
			_eq(e, found, case[2], "button after %d losses on %s" % [case[0], case[1]])
			_outside(s[1], Vector2(size), e, "easy offer")
			s[0].queue_free()
			await process_frame
		_eq(e, _save.d["difficulty"], case[1], "saved difficulty")
		_eq(e, bool(_save.d.get("assist", false)), false, "saved assist")
	return e


func t_win() -> Array:
	var e: Array = []
	var out: Dictionary = G.compute(_res({}), {"merit": 0}, PERMS)
	_eq(e, _types(out), ["stars", "side", "difficulty"], "win ranking")
	_eq(e, out["goals"][0]["lines"], [["goal_star_hp", [30]], ["goal_star_quiz", [1, 3]]], "star numbers")
	_eq(e, out["goals"][2]["difficulty"], "hard", "next difficulty")
	var clean := _res({"hp_frac": 0.9, "quiz_right": 3, "bonus": true, "difficulty": "hero", "time": 250})
	out = G.compute(clean, {"merit": 0, "seals": {"e": {"best_time": 200}}}, PERMS)
	_eq(e, _types(out), ["perm", "time"], "nothing missed")
	_eq(e, out["goals"][1]["lines"], [["goal_best_beat", [200, 250]]], "beat best")
	_eq(e, G.next_difficulty("normal", "hard"), "hero", "hard already sealed")
	_eq(e, G.next_difficulty("hard", "hero"), "", "all beaten")
	_eq(e, G.next_difficulty("easy", ""), "", "easy")
	return e


func t_limit() -> Array:
	var e: Array = []
	for win in [true, false]:
		var out: Dictionary = G.compute(_res({"win": win, "cause": "hero", "boss_hp_frac": 0.5}), {"merit": 999}, PERMS)
		if (out["goals"] as Array).size() > 3:
			e.append("more than 3 goals (win=%s)" % win)
	return e


func t_shop() -> Array:
	var e: Array = []
	var o: Dictionary = G.shop_offer(PERMS, {"merit": 25})
	_eq(e, [o["id"], o["affordable"]], ["hp", true], "affordable")
	o = G.shop_offer(PERMS, {"merit": 25, "perm": {"hp": 1}})
	_eq(e, [o["id"], o["affordable"], o["short"]], ["hp", false, 15], "short by N, price grows with level")
	o = G.shop_offer(PERMS, {"merit": 25, "perm": {"hp": 2}})
	_eq(e, [o["id"], o["short"]], ["w_giao", 15], "maxed perm skipped")
	_eq(e, G.shop_offer(PERMS, {"perm": {"hp": 2}, "unlocks": ["giao"]}), {}, "all owned")
	return e


func t_seals() -> Array:
	var e: Array = []
	var a: Dictionary = G.update_seals({}, _res({"difficulty": "hard", "bonus": true, "time": 200, "best_combo": 20}))
	_eq(e, a["e"], {"best_combo": 20, "best_diff": "hard", "side": true, "best_time": 200}, "first win")
	var b: Dictionary = G.update_seals(a, _res({"difficulty": "easy", "bonus": false, "time": 300, "best_combo": 4}))
	_eq(e, b, a, "a worse run changes nothing")
	b = G.update_seals(a, _res({"win": false, "difficulty": "hero", "time": 10, "best_combo": 31}))
	_eq(e, b["e"], {"best_combo": 31, "best_diff": "hard", "side": true, "best_time": 200}, "a loss only raises the combo")
	_eq(e, G.update_seals(a, _res({"side": "(demo)", "time": 1})), a, "demo ignored")
	_eq(e, G.update_seals(a, {"episode": "e", "win": true, "time": 1}), a, "not a battle result")
	_eq(e, a["e"]["best_time"], 200, "input not mutated")
	return e


func t_missing() -> Array:
	var e: Array = []
	var out: Dictionary = G.compute({}, {}, [])
	_eq(e, out, {"goals": [], "seals": {}}, "empty input")
	out = G.compute({"episode": "e", "win": true, "quiz_total": 0}, {"seals": "junk", "perm": 3}, PERMS)
	_eq(e, _types(out), ["perm"], "no new res fields, junk save")
	G.compute({"episode": "e", "win": false, "quiz_total": 0}, {"seals": {"e": 7}}, PERMS)
	return e


func t_watch() -> Array:
	var e: Array = []
	_eq(e, G.watch_toast(1.0, 0, 100.0), 0, "untouched")
	_eq(e, G.watch_toast(0.9, 0, 100.0), 1, "first hit")
	_eq(e, G.watch_toast(0.5, 1, 7.9), 0, "gap")
	_eq(e, G.watch_toast(0.5, 1, 8.0), 2, "half")
	_eq(e, G.watch_toast(0.2, 2, 9.0), 3, "quarter")
	_eq(e, G.watch_toast(0.2, 3, 99.0), 0, "told once")
	var W: GDScript = load("res://src/game/target_watch.gd")
	_eq(e, W.edge_point(Vector2(640, 360), Vector2(700, 300)), Vector2.INF, "on screen")
	var p: Vector2 = W.edge_point(Vector2(1800, 360), Vector2(150, 360))
	_eq(e, p, Vector2(1800 - 570, 360), "left edge")
	return e


func t_strings() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/goals.json"))
	for k in d:
		for l in ["vi", "en"]:
			if str(d[k].get(l, "")) == "":
				e.append("%s has no %s" % [k, l])
		if str(d[k]["vi"]).count("%d") != str(d[k]["en"]).count("%d"):
			e.append("%s: vi / en placeholders differ" % k)
	for c in G.CAUSES:
		for k in ["goal_cause_", "goal_tip_"]:
			if not d.has(k + c):
				e.append("missing " + k + c)
	return e


func t_reload() -> Array:
	var e: Array = []
	_save.set_v("seals", G.update_seals({}, _res({"time": 123})))
	_save.save()
	_save.load_profile(DIR + "save.json")
	var s: Dictionary = _save.get_v("seals", {})
	_eq(e, int(s.get("e", {}).get("best_time", 0)), 123, "best_time after reload")
	_eq(e, str(s.get("e", {}).get("best_diff", "")), "normal", "best_diff after reload")
	return e


func _screen(path: String, args: Dictionary, size: Vector2i) -> Array:
	var vp := SubViewport.new()
	vp.size = size
	root.add_child(vp)
	var c: Control = load(path).new()
	c.set("args", args)
	c.theme = load("res://src/ui/ui.gd").make_theme()
	vp.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 8:
		await process_frame
	return [vp, c]


## Visible buttons that stick out of the canvas and are not inside a scroller.
func _outside(n: Node, size: Vector2, e: Array, what: String) -> void:
	for ch in n.get_children():
		if ch is ScrollContainer:
			var r: Rect2 = (ch as Control).get_global_rect()
			if not Rect2(Vector2.ZERO, size).grow(1.0).encloses(r):
				e.append("%s: scroller %s outside %s" % [what, r, size])
			continue
		if ch is Button and (ch as Button).is_visible_in_tree():
			var r2: Rect2 = (ch as Button).get_global_rect()
			if not Rect2(Vector2.ZERO, size).grow(1.0).encloses(r2):
				e.append("%s: button '%s' %s outside %s" % [what, (ch as Button).text, r2, size])
		_outside(ch, size, e, what)


func t_results_layout() -> Array:
	var e: Array = []
	var id: String = _data.episodes[0]["id"]
	for lang in ["vi", "en"]:
		_loc.lang = lang
		_loc.bilingual = true
		for case in [[true, false], [false, false], [true, true]]:
			_save.d = _save._defaults()
			_save.d["merit"] = 500
			if case[1]:
				_save.d["class_lesson"] = "X"  # the lesson code panel is the tallest layout
			var args := _res({"episode": id, "win": case[0], "stars": 1, "cause": "target", "boss_hp_frac": 0.4, "kills": 40})
			for size: Vector2i in SIZES:
				var s: Array = await _screen("res://src/ui/results.gd", args, size)
				_outside(s[1], Vector2(size), e, "results %s win=%s class=%s" % [lang, case[0], case[1]])
				var f: Control = s[0].gui_get_focus_owner()
				if not case[0] and (not (f is Button) or (f as Button).text != _loc.t("btn_retry")):
					e.append("retry not focused after a loss")
				s[0].queue_free()
				await process_frame
	if not (_save.d.get("seals", {}) as Dictionary).has(id):
		e.append("results did not store a seal")
	return e


func t_timeline_layout() -> Array:
	var e: Array = []
	var id: String = _data.episodes[0]["id"]
	for lang in ["vi", "en"]:
		_loc.lang = lang
		for size: Vector2i in SIZES:
			var heights: Array = []
			for seals in [{}, {id: {"best_diff": "hero", "side": true, "best_time": 999}}]:
				_save.d = _save._defaults()
				_save.d["done"] = {id: true}
				_save.d["seals"] = seals
				var s: Array = await _screen("res://src/ui/timeline.gd", {}, size)
				var card: Control = _find_card(s[1])
				heights.append(card.size)
				_outside(s[1], Vector2(size), e, "timeline " + lang)
				if not seals.is_empty():
					var plate: Control = _find_label(card, "999")
					if plate == null or not card.get_global_rect().encloses(plate.get_parent().get_global_rect()):
						e.append("seal plate missing or outside its card (%s)" % lang)
				s[0].queue_free()
				await process_frame
			_eq(e, heights[1], heights[0], "card size with seals")
	return e


func _find_card(n: Node) -> Control:
	if n is PanelContainer and (n as Control).custom_minimum_size == Vector2(250, 232):
		return n
	for ch in n.get_children():
		var f := _find_card(ch)
		if f:
			return f
	return null


func _find_label(n: Node, part: String) -> Control:
	if n is Label and part in (n as Label).text:
		return n
	for ch in n.get_children():
		var f := _find_label(ch, part)
		if f:
			return f
	return null


func t_story_layout() -> Array:
	var e: Array = []
	_save.d = _save._defaults()
	_loc.lang = "en"
	_loc.bilingual = true
	var best := ["", 0, 0]
	for ep: Dictionary in _data.episodes:
		var beats: Array = ep.get("intro", [])
		for i in beats.size():
			var n := str(_loc.both(beats[i].get("text", ""))).length()
			if n > int(best[2]):
				best = [ep["id"], i, n]
	for size: Vector2i in SIZES:
		for big in [false, true]:
			_save.d["big_text"] = big
			var s: Array = await _screen("res://src/ui/story.gd", {"episode": best[0], "beats": "intro"}, size)
			var st: Control = s[1]
			st.call("_show", int(best[1]))
			for extra in [false, true]:
				if extra:  # far longer than any real beat: the height is capped and the text scrolls
					st._text.text = (st._text.text + "\n").repeat(5)
				for i in 6:
					await process_frame
				var panel: Node = st._text_box
				while not panel is PanelContainer:
					panel = panel.get_parent()
				var r: Rect2 = (panel as Control).get_global_rect()
				if not Rect2(Vector2.ZERO, Vector2(size)).grow(1.0).encloses(r):
					e.append("story %s big=%s long=%s: text box %s outside %s" % [best[0], big, extra, r, size])
				var bar: VScrollBar = st._text_box.get_v_scroll_bar()
				if extra and bar.max_value <= bar.page:
					e.append("very long text does not scroll")
			s[0].queue_free()
			await process_frame
	print("      longest English intro beat: %s #%d (%d chars)" % best)
	return e
