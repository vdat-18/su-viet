extends SceneTree
## Headless tests for the story bridges, the storyline screen and the sl_ strings (the save is not written).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/storyline_tests.gd --quit-after 3000

## Years a bridge may name although neither its own nor a neighbouring episode file does.
const EXTRA_YEARS := ["1792", "1946"]  # Quang Trung's death; start of the national resistance war

var B: GDScript = null
var _pass := 0
var _fail := 0
var _ids: Array = []
var _d: Dictionary = {}


func _initialize() -> void:
	await process_frame
	B = load("res://src/core/story_bridge.gd")
	_ids = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/index.json"))
	_d = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/story_bridges.json"))
	var tests: Array[Callable] = [t_coverage, t_sentences, t_years, t_characters, t_api, t_ui_keys]
	for t in tests:
		_report(t.get_method(), t.call())
	_report("t_screen", await t_screen())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _report(name: String, errs: Array) -> void:
	for m in errs:
		_fail += 1
		print("FAIL  %s: %s" % [name, m])
	if errs.is_empty():
		_pass += 1
		print("PASS  %s" % name)


func t_coverage() -> Array:
	var e: Array = []
	if _d.keys() != _ids:
		e.append("bridge ids differ from episode index (or order)")
	for id in _ids:
		for k in ["prev", "next"]:
			for l in ["vi", "en"]:
				if str(_d.get(id, {}).get(k, {}).get(l, "")).strip_edges() == "":
					e.append("empty %s %s %s" % [id, k, l])
	return e


func t_sentences() -> Array:
	var e: Array = []
	var re := RegEx.create_from_string("[.!?](\\s|$)")
	for id in _d:
		for l in ["vi", "en"]:
			var p := re.search_all(_d[id]["prev"][l]).size()
			var n := re.search_all(_d[id]["next"][l]).size()
			if p < 1 or p > 2 or n != 1:
				e.append("%s %s: %d previous / %d next sentences" % [id, l, p, n])
	return e


## Both languages name the same years, and every year is backed by a nearby episode file.
func t_years() -> Array:
	var e: Array = []
	var re := RegEx.create_from_string("\\b(1\\d{3}|20\\d\\d|[1-9]\\d\\d)\\b")
	for i in _ids.size():
		var source := ""
		for j in range(maxi(0, i - 1), mini(_ids.size(), i + 2)):
			source += FileAccess.get_file_as_string("res://src/data/episodes/%s.json" % _ids[j])
		for k in ["prev", "next"]:
			var seen := {}
			for l in ["vi", "en"]:
				var found: Array = []
				for m in re.search_all(_d[_ids[i]][k][l]):
					var y := m.get_string()
					found.append(y)
					# "100 years", "350 years" are gaps, not dates
					if y.to_int() % 50 != 0 and not source.contains(y) and not EXTRA_YEARS.has(y):
						e.append("%s %s: year %s not in the episode files" % [_ids[i], k, y])
				found.sort()
				seen[l] = found
			if seen["vi"] != seen["en"]:
				e.append("%s %s: vi %s, en %s" % [_ids[i], k, seen["vi"], seen["en"]])
	return e


## No emoji or symbol characters: Latin, Vietnamese and plain punctuation only.
func t_characters() -> Array:
	var e: Array = []
	for path in ["res://src/data/story_bridges.json", "res://src/data/ui/storyline.json"]:
		var s := FileAccess.get_file_as_string(path)
		for i in s.length():
			var c := s.unicode_at(i)
			if not (c < 0x250 or (c >= 0x300 and c < 0x370) or (c >= 0x1E00 and c < 0x1F00)):
				e.append("%s: character U+%04X" % [path, c])
	return e


func t_api() -> Array:
	var loc: Node = root.get_node("Loc")
	var was: String = loc.lang
	var e: Array = []
	for l in ["vi", "en"]:
		loc.lang = l
		for id in _ids:
			if B.previous(id) != _d[id]["prev"][l] or B.next(id) != _d[id]["next"][l]:
				e.append("wrong text for %s %s" % [id, l])
	if B.previous("nope") != "" or B.next("") != "":
		e.append("unknown id should give an empty string")
	loc.lang = was
	return e


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/storyline.json"))
	var src := FileAccess.get_file_as_string("res://src/ui/storyline.gd")
	var re := RegEx.create_from_string("\"(sl_[a-z_]+)\"")
	for m in re.search_all(src):
		if not d.has(m.get_string(1)):
			e.append("missing ui key " + m.get_string(1))
	for k: String in d:
		if not k.begins_with("sl_") or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("bad entry " + k)
	return e


## Builds the screen with whatever progress the save holds; one big button per reached page.
func t_screen() -> Array:
	var data: Node = root.get_node("Data")
	var save: Node = root.get_node("Save")
	var screen: Control = load("res://src/ui/storyline.gd").new()
	screen.size = Vector2(1280, 720)
	root.add_child(screen)
	for i in 5:
		await process_frame
	var reached := 0
	for ep in data.episodes:
		if save.episode_done(ep["id"]) or data.is_unlocked(ep):
			reached += 1
	var e: Array = []
	var buttons := screen.find_children("*", "Button", true, false)
	if buttons.size() != reached + 1:  # plus Back
		e.append("%d buttons for %d reached pages" % [buttons.size(), reached])
	for b: Button in buttons:
		if b.size.y < 56.0:
			e.append("button only %d px high" % int(b.size.y))
	screen.queue_free()
	return e
