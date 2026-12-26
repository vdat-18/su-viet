extends SceneTree
## Weapon mastery and the commanders collection (src/core/mastery_logic.gd, src/data/commanders.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/mastery_tests.gd --quit-after 600

var _fail := 0


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fail += 1
		print("FAIL ", what)


## Non-button controls inside a ScrollContainer that keep a finger swipe to themselves.
func _swipe_blockers(screen: Node) -> Array:
	var out: Array = []
	var scrolls := screen.find_children("*", "ScrollContainer", true, false)
	if scrolls.is_empty():
		out.append("no scroller")
	for sc: Node in scrolls:
		for n: Control in sc.find_children("*", "Control", true, false):
			if not (n is BaseButton or n is ScrollBar) and n.mouse_filter == Control.MOUSE_FILTER_STOP:
				out.append(n.get_class())
	return out


func _labels(screen: Node) -> Array:
	return screen.find_children("*", "Label", true, false).map(func(l): return l.text)


func _initialize() -> void:
	await process_frame
	var M: GDScript = load("res://src/core/mastery_logic.gd")
	var a: Dictionary = M.apply({}, "cung", {"win": false, "best_combo": 25, "perfect_dodges": 4})
	_ok(a["data"]["cung"] == {"wins": 0, "combo": 25, "dodges": 4}, "a loss records combo and dodges, no win")
	_ok(a["new"] == ["combo20"], "combo mark")
	var b: Dictionary = M.apply(a["data"], "cung", {"win": true, "best_combo": 3, "perfect_dodges": 6})
	_ok(b["data"]["cung"] == {"wins": 1, "combo": 25, "dodges": 10}, "best combo never drops")
	_ok(b["new"] == ["first_win", "dodge10"], "each mark is announced once")
	_ok(a["data"]["cung"]["wins"] == 0, "input not mutated")
	_ok(M.apply({}, "sword", {"win": true})["data"].is_empty(), "unknown weapon ignored")
	_ok(M.record_of({"cung": "junk"}, "cung")["wins"] == 0 and M.record_of(7, "giao")["combo"] == 0, "bad save data")

	var data: Node = root.get_node("Data")
	var list: Array = M.commanders(data.episodes)
	var ids: Array = list.map(func(c): return c["episode"])
	_ok(ids.has("ep17_bachdang1288") and ids.has("ep01_hongbang"), "history and legend commanders listed")
	_ok(not ids.has("ep00_tiensu_dongson") and not ids.has("ep02_aduongvuong") and not ids.has("ep27_doimoi1986"), "invented opponents and storms left out")
	var facts: Dictionary = M.facts()
	for id: String in facts:
		var c: Array = list.filter(func(x): return x["episode"] == id)
		_ok(c.size() == 1 and not c[0]["fate"].is_empty(), "fate attaches to a commander: " + id)
		var card: Array = data.episode(id).get("codex", []).filter(func(x): return x["id"] == facts[id]["card"])
		_ok(card.size() == 1, "card exists: " + id)
		for l in ["vi", "en"]:
			_ok(card.size() == 1 and str(card[0]["body"][l]).contains(facts[id][l]), "fate is verbatim card text: %s %s" % [id, l])
	for c: Dictionary in list:
		_ok(c["fate"].is_empty() == not facts.has(c["episode"]), "no invented fate: " + c["episode"])
	# recording from the results screen: counted once per result; a weapon not owned fought as the bow
	var sv: Node = root.get_node("Save")
	sv.d["mastery"] = "junk"
	sv.d["weapon"] = "giao"
	sv.d["unlocks"] = ["cung"]
	var res_screen: Control = load("res://src/ui/results.gd").new()
	res_screen.args = {"episode": "ep01_hongbang", "win": true, "quiz_total": 3, "perfect_dodges": 2}
	res_screen._mastery()
	res_screen._mastery()
	_ok(sv.d["mastery"] == {"cung": {"wins": 1, "combo": 0, "dodges": 2}}, "results record once, as the bow: %s" % [sv.d["mastery"]])
	res_screen.free()

	# the screen with everything beaten: every commander has a focusable button and nothing overflows sideways
	var save: Node = root.get_node("Save")
	for id: String in ids:
		save.d["done"][id] = true
		save.d["stars"][id] = 1
	save.d["stars"][ids[0]] = 0  # only watched: not beaten
	save.d["mastery"] = b["data"]
	save.d["mastery"]["giao"] = {"wins": 5, "combo": 20, "dodges": 10}
	var loc: Node = root.get_node("Loc")
	for size in [Vector2i(1280, 720), Vector2i(1558, 720)]:
		for tab: String in ["cmd", "weapons"]:
			var vp := SubViewport.new()
			vp.size = size
			root.add_child(vp)
			var s: Control = load("res://src/ui/mastery.gd").new()
			s.args = {"tab": tab}
			s.theme = load("res://src/ui/ui.gd").make_theme()
			s.size = Vector2(size)
			vp.add_child(s)
			await process_frame
			await process_frame
			var buttons := s.find_children("*", "Button", true, false)
			_ok(buttons.size() == 3 + (ids.size() - 1 if tab == "cmd" else 0), "%s buttons: %d" % [tab, buttons.size()])
			for n: Button in buttons:
				_ok(n.get_global_rect().end.x <= size.x and n.size.y >= 56 and n.focus_mode != Control.FOCUS_NONE, "%s button fits %s" % [tab, n.text])
			for n: Control in s.find_children("*", "PanelContainer", true, false):
				_ok(n.get_global_rect().end.x <= size.x, "%s panel fits %s" % [tab, size])
			for n: Control in s.find_children("*", "PanelContainer", true, false):
				_ok(n.has_theme_stylebox_override("panel"), "%s: a card or a well, never an ornate sheet" % tab)
			if tab == "cmd":
				_ok(s.find_children("*", "Button", true, false).filter(func(x): return x.get_global_rect().position.x > size.x * 0.5).size() >= (ids.size() - 1) / 2, "commanders stand in two columns")
				_ok(_labels(s).has(loc.t("ck_more_cmd_1") % 1), "the one not beaten is only counted")
				for c: Dictionary in list.slice(1):
					_ok(_labels(s).has(loc.t("kind_" + c["kind"])), "truth label shown: " + c["kind"])
			else:
				var widths: Array = s.find_children("*", "PanelContainer", true, false).filter(func(x): return x.get_parent() is HBoxContainer).map(func(x): return x.size.x)
				_ok(widths.size() == 3 and widths.max() - widths.min() <= 1.0, "three equal weapon cards: %s" % [widths])
				_ok(s.find_children("MasterSeal*", "Control", true, false).size() == 1, "only the weapon with every mark wears the seal")
				_ok(_labels(s).filter(func(x): return x.contains("%")).is_empty(), "no raw placeholders")
			_ok(_swipe_blockers(s).is_empty(), "%s swipes reach the scroller: %s" % [tab, _swipe_blockers(s)])
			vp.queue_free()
	# results after a loss with a missed question: nothing but a button stops a swipe on the recap
	var res: Control = load("res://src/ui/results.gd").new()
	res.args = {"episode": "ep01_hongbang", "win": false, "quiz_total": 3, "side": "(demo)", "missed": [str(data.quiz[0]["id"])]}
	root.add_child(res)
	await process_frame
	_ok(_swipe_blockers(res).is_empty(), "results swipes reach the scroller: %s" % [_swipe_blockers(res)])
	res.queue_free()
	print("MASTERY_TESTS %d failed" % _fail)
	quit(1 if _fail else 0)
