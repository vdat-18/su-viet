extends SceneTree
## Headless tests for "Thu tu qua khu" (src/core/letters.gd, src/data/letters.json, src/ui/letters.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/letters_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var LT: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _data: Node


func _initialize() -> void:
	await process_frame
	LT = load("res://src/core/letters.gd")
	_save = root.get_node("Save")
	_data = root.get_node("Data")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_ltr_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_letters_valid, test_ui_keys, test_unlock_logic, test_screen_list,
		test_screen_read_and_nav, test_screen_locked_and_open_all,
	]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _ep_ids() -> Array:
	var ids: Array = []
	for ep in _data.episodes:
		ids.append(str(ep["id"]))
	return ids


func test_counts() -> Array:
	var e: Array = []
	var all: Array = LT.letters()
	if all.size() < 24:
		e.append("only %d letters" % all.size())
	var eps := {}
	for l in all:
		eps[str(l["ep"])] = true
	if eps.size() < 20:
		e.append("only %d distinct episodes" % eps.size())
	return e


func test_letters_valid() -> Array:
	var e: Array = []
	var ids := _ep_ids()
	var seen := {}
	var used_ep := {}
	for l in LT.letters():
		e.append_array(LT.validate(l, ids))
		if seen.has(l["id"]):
			e.append("duplicate letter id %s" % l["id"])
		seen[l["id"]] = true
		used_ep[l["ep"]] = true
		# a letter must not contain emoji-like or exotic symbols
		var all_text := JSON.stringify(l)
		for ch in all_text:
			if ch.unicode_at(0) >= 0x2190 and ch.unicode_at(0) <= 0x1FAFF and ch != "●" and ch != "–" and ch != "·":
				var cp := ch.unicode_at(0)
				if (cp >= 0x2190 and cp <= 0x2BFF) or cp >= 0x1F000:
					e.append("%s: exotic symbol U+%04X" % [l["id"], cp])
	# validator catches problems
	var bad := {"id": "x", "ep": "nope", "writer": {"vi": "a", "en": "a"}, "to": {"vi": "a", "en": "a"}, "when": {"vi": "a", "en": "a"},
		"body": {"vi": "qua ngan", "en": "too short"}, "facts": [{"label": "legend", "vi": "a", "en": "a", "src": ""}], "q": {"vi": "a", "en": "a"}, "a": {"vi": "a", "en": "a"}}
	if (LT.validate(bad, ids) as Array).size() < 5:
		e.append("validator missed problems in a bad letter")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var f := FileAccess.open("res://src/data/ui/letters.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	for k in d:
		if not str(k).begins_with("ltr_"):
			e.append("key without ltr_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/letters.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(ltr_[a-z_]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not d.has(key):
			e.append("screen uses missing key %s" % key)
	return e


func test_unlock_logic() -> Array:
	var e: Array = []
	var l: Dictionary = LT.letters()[0]
	if LT.is_unlocked(l, {}, false):
		e.append("letter unlocked without clearing the episode")
	if not LT.is_unlocked(l, {str(l["ep"]): true}, false):
		e.append("cleared episode did not unlock its letter")
	if not LT.is_unlocked(l, {}, true):
		e.append("open all did not unlock")
	if LT.unlocked_count({}, false) != 0 or LT.unlocked_count({}, true) != LT.letters().size():
		e.append("unlocked_count wrong")
	var r: Dictionary = LT.mark_read({}, "a")
	if not r.has("a") or LT.step(0, -1) != -1 or LT.step(0, 1) != 1 or LT.step(LT.letters().size() - 1, 1) != -1:
		e.append("mark_read / step wrong")
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/letters.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func test_screen_list() -> Array:
	var e: Array = []
	_save.set_v("ltr_all", false)
	_save.set_v("ltr_read", {})
	var n: Control = await _open({})
	var btns := 0
	for b in n.find_children("*", "Button", true, false):
		if (b as Button).custom_minimum_size.y >= 56:
			btns += 1
	if btns < LT.letters().size():
		e.append("list shows only %d big buttons" % btns)
	n.queue_free()
	await process_frame
	return e


func test_screen_read_and_nav() -> Array:
	var e: Array = []
	_save.set_v("ltr_all", true)
	_save.set_v("ltr_read", {})
	var n: Control = await _open({"open": 0})
	if int(n.idx) != 0:
		e.append("did not open letter 0")
	if not (n.read_map() as Dictionary).has(str(LT.letters()[0]["id"])):
		e.append("letter 0 not stamped read")
	if n.go(-1):
		e.append("went before the first letter")
	if not n.go(1) or int(n.idx) != 1:
		e.append("next failed")
	if (n.read_map() as Dictionary).size() != 2:
		e.append("read count %d" % (n.read_map() as Dictionary).size())
	n.show_answer()
	await process_frame
	var d: Variant = _save.get_v("ltr_read", {})
	if not (d is Dictionary) or (d as Dictionary).size() != 2:
		e.append("ltr_read not saved")
	n.open_letter(LT.letters().size() - 1)
	if n.go(1):
		e.append("went past the last letter")
	n.queue_free()
	await process_frame
	return e


func test_screen_locked_and_open_all() -> Array:
	var e: Array = []
	_save.set_v("ltr_all", false)
	_save.set_v("ltr_read", {})
	_save.d["done"] = {}
	var n: Control = await _open({"open": 3})
	if n.is_open(3):
		e.append("letter 3 should be sealed")
	if (n.read_map() as Dictionary).size() != 0:
		e.append("sealed letter was stamped read")
	n.unlock_all_here()
	await process_frame
	if not n.is_open(3) or not bool(_save.get_v("ltr_all", false)):
		e.append("open all did not unlock")
	if (n.read_map() as Dictionary).size() != 1:
		e.append("letter not stamped read after opening")
	# clearing the episode unlocks without open all
	_save.set_v("ltr_all", false)
	_save.d["done"] = {str(LT.letters()[5]["ep"]): true}
	if not n.is_open(5) or n.is_open(6):
		e.append("episode-based unlock wrong")
	n.queue_free()
	await process_frame
	return e
