extends SceneTree
## Headless tests for src/core/kid_story.gd, kid_stories.json, the ks_ strings and the screen
## (the save is not written).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/kidstory_tests.gd --quit-after 3000

var K: GDScript = null
var _data: Node
var _loc: Node
var _stories: Dictionary
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	K = load("res://src/core/kid_story.gd")
	_data = root.get_node("Data")
	_loc = root.get_node("Loc")
	_stories = K.load_all()
	var tests: Array[Callable] = [t_coverage, t_pages, t_accuracy, t_question, t_ui_keys, t_no_symbols]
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


func t_coverage() -> Array:
	var e: Array = []
	if _data.episodes.size() != 38 or _stories.size() != 38:
		e.append("%d episodes, %d stories" % [_data.episodes.size(), _stories.size()])
	for ep: Dictionary in _data.episodes:
		var n: int = (_stories.get(ep["id"], []) as Array).size()
		if n < 3 or n > 4:
			e.append("%s has %d pages" % [ep["id"], n])
	return e


func t_pages() -> Array:
	var e: Array = []
	for ep: Dictionary in _data.episodes:
		var seen: Dictionary = {}
		for p: Dictionary in K.pages(_stories, ep):
			var art: String = p["art"]
			if art == "" or not (ResourceLoader.exists("res://assets/art/%s.webp" % art) or ResourceLoader.exists("res://assets/art/%s.png" % art)):
				e.append("%s: no picture '%s'" % [ep["id"], art])
			if seen.has(art):
				e.append("%s: picture used twice %s" % [ep["id"], art])
			seen[art] = true
			for l: String in ["vi", "en"]:
				var s := str(p["text"][l])
				if s == "" or s.length() > 75 or not s[s.length() - 1] in ".!":
					e.append("%s: bad or long %s sentence '%s'" % [ep["id"], l, s])
	return e


## Every number in a sentence is in the lesson, and legends carry the label (and only legends).
func t_accuracy() -> Array:
	var e: Array = []
	var re := RegEx.create_from_string("[0-9]+")
	for ep: Dictionary in _data.episodes:
		var src := FileAccess.get_file_as_string("res://src/data/episodes/%s.json" % ep["id"])
		for p: Dictionary in K.pages(_stories, ep):
			for l: String in ["vi", "en"]:
				for m in re.search_all(str(p["text"][l])):
					if RegEx.create_from_string("(?<![0-9])%s(?![0-9])" % m.get_string()).search(src) == null:
						e.append("%s: %s is not in the lesson" % [ep["id"], m.get_string()])
			var said := str(p["text"]["vi"]).to_lower().contains("truyền thuyết")
			if said != bool(p["legend"]) or (bool(p["legend"]) and not str(p["text"]["en"]).to_lower().contains("legend")):
				e.append("%s: legend label and wording differ: %s" % [ep["id"], p["text"]["vi"]])
	return e


func t_question() -> Array:
	var rng := RandomNumberGenerator.new()
	for seed_v in 40:
		rng.seed = seed_v
		for ep: Dictionary in _data.episodes:
			var q: Dictionary = K.question(_stories, _data.episodes, ep["id"], rng)
			var mine: Array = K.pages(_stories, ep).map(func(p): return p["art"])
			var opts: Array = q["options"]
			if opts.size() != 3:
				return ["%s: %d choices" % [ep["id"], opts.size()]]
			for i in opts.size():
				if mine.has(opts[i]) != (i == int(q["answer"])) or opts.count(opts[i]) != 1:
					return ["%s: not exactly one right picture %s" % [ep["id"], str(opts)]]
	return []


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/kidstory.json"))
	var src := FileAccess.get_file_as_string("res://src/ui/kidstory.gd")
	var re := RegEx.create_from_string("\"(ks_[a-z_]+)\"")
	for m in re.search_all(src):
		if not d.has(m.get_string(1)):
			e.append("missing ui key " + m.get_string(1))
	for k: String in d:
		if not k.begins_with("ks_") or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("bad entry " + k)
	return e


## No emoji or symbol characters (the web fonts do not have them).
func t_no_symbols() -> Array:
	var e: Array = []
	for f: String in ["res://src/data/kid_stories.json", "res://src/data/ui/kidstory.json", "res://src/ui/kidstory.gd", "res://src/core/kid_story.gd"]:
		for c in FileAccess.get_file_as_string(f):
			if c.unicode_at(0) >= 0x2000:
				e.append("%s: symbol U+%04X" % [f, c.unicode_at(0)])
	return e


## Opens every story in the real screen: pages, a wrong answer, the right one. Target sizes and fit.
func t_screen() -> Array:
	var e: Array = []
	var ui: GDScript = load("res://src/ui/ui.gd")
	var host := Control.new()
	host.theme = ui.make_theme()
	host.size = Vector2(1280, 720)
	root.add_child(host)
	var s: Control = load("res://src/ui/kidstory.gd").new()
	s.size = host.size
	host.add_child(s)
	for cfg: Array in [["vi", false], ["vi", true], ["en", true]]:
		_loc.lang = cfg[0]
		_loc.bilingual = cfg[1]
		s.show_picker()
		await process_frame
		await process_frame
		_check(s, "picker", e)
		for ep: Dictionary in _data.episodes:
			s.open_story(ep["id"])
			var n: int = _stories[ep["id"]].size()
			for i in n:
				await process_frame
				await process_frame
				_check(s, "%s %s page %d" % [cfg, ep["id"], i], e)
				(s.find_child("Next", true, false) as Button).pressed.emit()
			await process_frame
			await process_frame
			_check(s, "%s question" % ep["id"], e)
			var answer := int(s._q["answer"])
			var wrong: Button = s.find_child("Choice%d" % ((answer + 1) % 3), true, false)
			var right: Button = s.find_child("Choice%d" % answer, true, false)
			wrong.pressed.emit()
			if not wrong.disabled or right.disabled or s._solved:
				e.append("%s: a wrong picture must only fade" % ep["id"])
			right.pressed.emit()
			await process_frame
			await process_frame
			_check(s, "%s done" % ep["id"], e)
			if not s._solved:
				e.append("%s: right picture not accepted" % ep["id"])
	host.queue_free()
	return e.slice(0, 12)


func _check(s: Control, where: String, e: Array) -> void:
	for n in s.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and (b.size.x < 80 or b.size.y < 80):
			e.append("%s: small target '%s' %s" % [where, b.text, str(b.size)])
	for m in s.find_children("*", "MarginContainer", false, false):
		var need: Vector2 = (m as Control).get_combined_minimum_size()
		if need.x > 1280 or need.y > 720:
			e.append("%s: does not fit, needs %s" % [where, str(need)])
