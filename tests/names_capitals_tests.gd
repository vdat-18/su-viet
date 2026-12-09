extends SceneTree
## Headless tests for src/core/names_capitals.gd, src/data/names_capitals.json, the ncap_ strings and the screen
## (the real save is never written: the screen test points Save at a scratch file).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/names_capitals_tests.gd --quit-after 3000

var K: GDScript = null
var _loc: Node
var _pass := 0
var _fail := 0


class FakeSave extends RefCounted:
	var d := {}
	func get_v(k: String, fallback: Variant = null) -> Variant:
		return d.get(k, fallback)
	func set_v(k: String, v: Variant) -> void:
		d[k] = v


func _initialize() -> void:
	await process_frame
	K = load("res://src/core/names_capitals.gd")
	_loc = root.get_node("Loc")
	var tests: Array[Callable] = [t_data, t_episodes, t_quiz, t_save, t_ui_keys]
	for t in tests:
		_report(t.get_method(), t.call())
	_report("t_screen", await t_screen())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _report(test_name: String, errs: Array) -> void:
	for m in errs:
		_fail += 1
		print("FAIL  %s: %s" % [test_name, m])
	if errs.is_empty():
		_pass += 1
		print("PASS  %s" % test_name)


func t_data() -> Array:
	var e: Array = []
	if not bool(K.data().get("check", false)):
		e.append("data must stay flagged check:true until a historian signs it off")
	var ids := {}
	for tab: String in K.TABS:
		if K.of_tab(tab).size() < 8:
			e.append("tab %s has %d items" % [tab, K.of_tab(tab).size()])
	for it: Dictionary in K.items():
		var id := str(it["id"])
		if ids.has(id):
			e.append("duplicate id " + id)
		ids[id] = true
		if not K.TABS.has(str(it["tab"])) or not K.LABELS.has(str(it["label"])):
			e.append("%s: bad tab or label" % id)
		for f: String in ["year", "title", "who", "what"]:
			for l: String in ["vi", "en"]:
				if str(it.get(f, {}).get(l, "")) == "":
					e.append("%s: empty %s.%s" % [id, f, l])
		for f: String in ["meaning", "note", "gloss", "q_year", "q_who"]:
			if it.has(f):
				for l: String in ["vi", "en"]:
					if str(it[f].get(l, "")) == "":
						e.append("%s: empty %s.%s" % [id, f, l])
		if str(it["label"]) == "legend" and it.has("q_year"):
			e.append("%s: a legend has no quizzable year" % id)
	for id: String in ["vanxuan", "daicoviet", "daiviet", "daingu", "vietnam1804", "thanglong", "hoalu", "taydo"]:
		if K.item(id).is_empty():
			e.append("missing item " + id)
	if str(K.item("vanxuan")["gloss"]["vi"]) != "muôn mùa xuân":
		e.append("Van Xuan meaning")
	return e


func t_episodes() -> Array:
	var e: Array = []
	var idx: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/index.json"))
	for it: Dictionary in K.items():
		for ep in it.get("eps", []):
			if not (idx as Array).has(ep):
				e.append("%s links to unknown episode %s" % [it["id"], ep])
	return e


func t_quiz() -> Array:
	var e: Array = []
	for s in range(1, 40):
		var q: Array = K.quiz(s)
		if q.size() != K.QUIZ_LEN:
			e.append("seed %d: %d questions" % [s, q.size()])
		var items := {}
		for x: Dictionary in q:
			if items.has(x["item"]):
				e.append("seed %d: item %s twice" % [s, x["item"]])
			items[x["item"]] = true
			var opts: Array = x["options"]
			if opts.size() != 4:
				e.append("seed %d: %d options" % [s, opts.size()])
			var seen := {}
			for o: Dictionary in opts:
				if seen.has(str(o["vi"])):
					e.append("seed %d: repeated option %s" % [s, o["vi"]])
				seen[str(o["vi"])] = true
			var it: Dictionary = K.item(str(x["item"]))
			if str(opts[int(x["answer"])]["vi"]) != str(it[K.KIND_FIELD[x["kind"]]]["vi"]):
				e.append("seed %d: wrong answer index for %s" % [s, x["item"]])
	if JSON.stringify(K.quiz(7)) != JSON.stringify(K.quiz(7)):
		e.append("same seed must give the same quiz")
	var diff := false
	for s in range(1, 10):
		if JSON.stringify(K.quiz(s)) != JSON.stringify(K.quiz(s + 100)):
			diff = true
	if not diff:
		e.append("different seeds never differ")
	return e.slice(0, 12)


func t_save() -> Array:
	var e: Array = []
	var s := FakeSave.new()
	if not K.mark_seen(s, "vanxuan") or K.mark_seen(s, "vanxuan") or K.seen(s).size() != 1:
		e.append("mark_seen")
	if not K.record_score(s, 3) or K.record_score(s, 2) or K.best(s) != 3:
		e.append("record_score")
	return e


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/names_capitals.json"))
	var src := FileAccess.get_file_as_string("res://src/ui/names_capitals.gd")
	var re := RegEx.create_from_string("\"(ncap_[a-z_]*[a-z])\"")
	for m in re.search_all(src):
		if not d.has(m.get_string(1)):
			e.append("missing ui key " + m.get_string(1))
	for l: String in K.LABELS:
		if not d.has("ncap_kind_" + l):
			e.append("missing label string " + l)
	for t: String in K.TABS:
		if not d.has("ncap_tab_" + t) or not d.has("ncap_q_who_" + t):
			e.append("missing tab string " + t)
	for k: String in d:
		if not k.begins_with("ncap_") or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("bad entry " + k)
	var dir := DirAccess.open("res://src/data/ui")
	for f in dir.get_files():
		if f == "names_capitals.json" or not f.ends_with(".json"):
			continue
		var o: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/" + f))
		if o is Dictionary:
			for k: String in d:
				if (o as Dictionary).has(k):
					e.append("key %s also in %s" % [k, f])
	return e


func t_screen() -> Array:
	var e: Array = []
	var save: Node = root.get_node("Save")
	var old_path: String = save.path
	save.path = "user://nc_test_save.json"
	var ui: GDScript = load("res://src/ui/ui.gd")
	for size in [Vector2(1280, 720), Vector2(844, 390)]:
		var host := Control.new()
		host.theme = ui.make_theme()
		host.size = size
		root.add_child(host)
		var s: Control = load("res://src/ui/names_capitals.gd").new()
		s.size = size
		host.add_child(s)
		for cfg: Array in [["vi", false], ["en", true]]:
			_loc.lang = cfg[0]
			_loc.bilingual = cfg[1]
			for tab: String in K.TABS:
				s.show_tab(tab)
				await process_frame
				_check(s, "%s %s list" % [size, tab], e)
				for it: Dictionary in K.of_tab(tab):
					s.show_item(str(it["id"]))
					await process_frame
					_check(s, "%s %s" % [size, it["id"]], e)
			s.start_quiz()
			for i in K.QUIZ_LEN:
				await process_frame
				_check(s, "%s quiz %d" % [size, i], e)
				var q: Dictionary = s._qs[i]
				var wrong := (int(q["answer"]) + 1) % 4 if i % 2 == 0 else int(q["answer"])
				s.answer(wrong)
				if not (s.find_child("QNext", true, false) as Button).visible:
					e.append("next button hidden after an answer")
				(s.find_child("QNext", true, false) as Button).pressed.emit()
			await process_frame
			_check(s, "%s result" % size, e)
			if s._score != 2:
				e.append("score %d, want 2" % s._score)
		host.queue_free()
		await process_frame
	save.path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://nc_test_save.json"))
	return e.slice(0, 12)


func _check(s: Control, where: String, e: Array) -> void:
	for n in s.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and b.size.y < 55.0:
			e.append("%s: small button '%s' %s" % [where, b.text, str(b.size)])
