extends SceneTree
## Few words around a battle: the cards' short effects agree with their full text, a cut text never hides how true it is,
## the results show one goal and keep the battle's notes, the quiz leaves only what matters.
## godot --headless --path . -s res://tests/around_battle_tests.gd

const DIR := "user://_around_tests/"
const ShortText := preload("res://src/core/short_text.gd")
const EP := "ep02_aduongvuong"

var _save: Node
var _loc: Node
var _data: Node
var _ui: GDScript
var _fail := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_data = root.get_node("Data")
	_ui = load("res://src/ui/ui.gd")
	DirAccess.make_dir_recursive_absolute(DIR)
	_save.path = DIR + "save.json"
	_save.d = _save._defaults()
	_save.d["reduce_motion"] = true
	root.size = Vector2i(1280, 720)
	_shorts()
	_cutting()
	_goals()
	await _cards()
	await _results()
	await _quiz()
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR + f)
	DirAccess.remove_absolute(DIR)
	print("---- around the battle: %d failed" % _fail)
	quit(1 if _fail else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what)


func _numbers(text: String) -> Array:
	var re := RegEx.create_from_string("\\d+(?:[.,]\\d+)?")
	return re.search_all(text).map(func(m): return m.get_string())


func _words(n: Node) -> int:
	var count := 0
	for c: Control in n.find_children("*", "Control", true, false):
		if (c is Label or c is Button) and c.is_visible_in_tree():
			count += str(c.get("text")).split(" ", false).size()
		elif c is RichTextLabel and c.is_visible_in_tree():
			count += c.get_parsed_text().split(" ", false).size()
	return count


func _boons() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://src/data/boons.json"))["boons"]


func _shorts() -> void:
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/upgrades.json"))
	for u: Dictionary in _boons() + (file["upgrades"] as Array):
		if _boons().has(u):
			_check(u.has("short"), "no short effect: " + str(u["id"]))
		if not u.has("short"):
			continue
		for lang in ["vi", "en"]:
			var short := str(u["short"].get(lang, ""))
			_check(short != "" and short.length() <= 40, "%s.%s: '%s'" % [u["id"], lang, short])
			for n: String in _numbers(short):
				var full := str(u["desc"][lang])
				# written out in the full text: one hit, twice, three times
				var said: bool = {"1": ["một", "one", " a "], "2": ["đôi", "double", "twice"], "3": ["ba", "three"]}.get(n, []).any(func(w): return full.contains(w))
				_check(_numbers(full).has(n) or _numbers(full).has(n.replace(",", ".")) or said, "%s.%s: %s is not in the full text '%s'" % [u["id"], lang, n, full])


func _cutting() -> void:
	_check(ShortText.opening("Trận đánh có 3.000 quân. Họ thắng.") == "Trận đánh có 3.000 quân.", "first sentence")
	_check(ShortText.opening("Đúng vậy. Ông lên ngôi rất sớm. Rồi mất.") == "Đúng vậy. Ông lên ngôi rất sớm.", "two words alone say nothing")
	var legend := "Rùa Vàng cho nhà vua móng thần. Đây là truyền thuyết."
	_check(ShortText.opening(legend) == legend, "a legend was cut in front of its label")
	var whole := "The king built a great citadel. Historians still debate the date."
	_check(ShortText.opening(whole) == whole, "a disputed fact was cut in front of its label")
	for q: Dictionary in _data.quiz:
		for lang in ["vi", "en"]:
			var text := str(q["explain"].get(lang, ""))
			_check(text.begins_with(ShortText.opening(text)) and (text == "" or ShortText.opening(text) != ""), "cut of " + str(q["id"]))


func _goals() -> void:
	var R: GDScript = load("res://src/ui/results.gd")
	var line := func(k: String) -> Array: return [k, []]
	var star := {"type": "stars", "lines": [line.call("a"), line.call("b")], "action": ""}
	var shop := {"type": "perm", "lines": [line.call("c")], "action": "shop"}
	var hard := {"type": "difficulty", "lines": [line.call("d")], "action": "difficulty"}
	var got: Array = R.pick_goals([shop, star, hard])
	_check(got.size() == 1 and got[0]["type"] == "stars" and got[0]["lines"].size() == 1, "not one goal with one line: %s" % str(got))
	_check(star["lines"].size() == 2, "the goal itself was changed")
	var lost: Array = R.pick_goals([{"type": "cause", "lines": [line.call("a"), line.call("b")], "action": ""}, {"type": "easy", "lines": [line.call("e")], "action": "difficulty"}, star])
	_check(lost.map(func(g): return g["type"]) == ["cause", "easy"], "after a loss: %s" % str(lost))
	_check(R.goal_progress(["learn_star_combo", [40, 23]]) == [23, 40], "progress of a combo")


func _panel(script: String, set_up: Callable) -> Control:
	var n: Control = load(script).new()
	n.theme = _ui.make_theme()
	set_up.call(n)
	root.add_child(n)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return n


func _cards() -> void:
	var by := {}
	for c: Dictionary in _boons():
		by[c["id"]] = c
	for lang in ["vi", "en"]:
		_loc.lang = lang
		for learn in [false, true]:
			_loc.bilingual = learn
			var n := _panel("res://src/ui/upgrade_panel.gd", func(p):
				p.choices = [by["lua_finisher"], by["song_ring"], by["duo_bong_lua"]]
				p.learn = learn
				p.owned_tags = {"lua": true})
			await process_frame
			_check(learn or _words(n) <= 45, "%s: %d words on the upgrade choice" % [lang, _words(n)])
			var take: Array = n.find_children("Take", "Button", true, false)
			_check(take.size() == 3, "three cards to take")
			for i in take.size():
				var full: String = _loc.pick(n.choices[i]["desc"])
				_check(str(take[i].get_meta("tip")).contains(full) and take[i].accessibility_name.contains(full), "the full effect is lost: " + full)
			_check(n.find_child("Link", true, false) != null, "no mark on a card that builds on an owned school")
			n.queue_free()
			await process_frame
	_loc.lang = "vi"
	_loc.bilingual = false


func _results() -> void:
	var note := "Truyền thuyết: rùa thần giúp xây thành."
	for win in [true, false]:
		var n := _panel("res://src/ui/results.gd", func(p):
			p.args = {"episode": EP, "win": win, "stars": 2, "kills": 41, "merit": 120, "time": 143, "best_combo": 23, "cause": "" if win else "hero",
				"quiz_total": 0, "quiz_right": 0, "learn": false, "facts_kept": [note, note, "Có [thật]"]})
		for i in 4:
			await process_frame
		_check(_words(n) <= 55, "%d words on the results (win=%s)" % [_words(n), win])  # a first win may bring a feedback row
		var more: Control = n.find_child("TrueStory", true, false)
		var texts: Array = more.find_children("*", "RichTextLabel", true, false).map(func(l): return l.get_parsed_text())
		_check(texts.filter(func(t): return t.contains(note)).size() == 1, "a note of the battle is lost or doubled")
		_check(texts.any(func(t): return t.contains("Có [thật]")), "brackets eaten")
		_check(not more.visible, "history open at first")
		n.queue_free()
		await process_frame


func _quiz() -> void:
	var q := {"id": "zz_around", "q": {"vi": "Ai?", "en": "Who?"}, "answer": 0,
		"choices": [{"vi": "Một", "en": "One"}, {"vi": "Hai", "en": "Two"}, {"vi": "Ba", "en": "Three"}, {"vi": "Bốn", "en": "Four"}],
		"explain": {"vi": "Đây là câu đầu tiên. Đây là câu thứ hai.", "en": "This is the first sentence. This is the second one."}}
	_loc.bilingual = true
	var n := _panel("res://src/ui/quiz_panel.gd", func(p): p.question = q)
	await process_frame
	for pair: Array in n._buttons:
		var b: Button = pair[1]
		_check(b.text == q["choices"][pair[0]]["vi"] and b.get_meta("tip", "") == q["choices"][pair[0]]["en"], "answer '%s'" % b.text)
	n._pick(2)
	await process_frame
	var left: Array = n._buttons.filter(func(p): return p[1].visible).map(func(p): return p[0])
	left.sort()
	_check(left == [0, 2], "answers left: %s" % str(left))
	_check(n._fb.text.contains("câu đầu tiên") and not n._fb.text.contains("câu thứ hai"), "the explanation is not cut")
	n._more.pressed.emit()
	_check(n._fb.text.contains("câu thứ hai") and n._fb.text.contains("the second one") and not n._more.visible, "the whole explanation does not open")
	n.queue_free()
	await process_frame
	_loc.bilingual = false
