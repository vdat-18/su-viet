extends SceneTree
## Headless tests for "Nghe va doan" (src/core/sound_clue.gd, src/ui/sound_clue.gd, src/data/ui/sound_clue.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/sound_clue_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var SC: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _ui: Dictionary = {}
var _loc: Node


func _initialize() -> void:
	await process_frame
	SC = load("res://src/core/sound_clue.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_ui = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/sound_clue.json"))
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_sound_clue_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_items, test_audio_exists, test_text_covers_all, test_quiz_shape, test_quiz_deterministic,
		test_default_mode, test_ui_keys, test_facts_in_data, test_screen_audio, test_screen_text, test_screen_flow,
		test_auto_channels, test_muted_silent, test_toggle_keeps_feedback, test_strings_wording,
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


func _t(k: String, l: String) -> String:
	return str((_ui.get(k, {}) as Dictionary).get(l, ""))


func test_items() -> Array:
	var e: Array = []
	if SC.count() < 4:
		e.append("need at least 4 items to give 4 choices")
	var seen := {}
	for it in SC.items():
		var id := str(it["id"])
		if seen.has(id):
			e.append("duplicate id " + id)
		seen[id] = true
		if not SC.LABELS.has(str(it["label"])):
			e.append("bad label " + id)
		if SC.find(id).is_empty():
			e.append("find fails " + id)
	return e


func test_audio_exists() -> Array:
	var e: Array = []
	for it in SC.items():
		if not SC.audio_exists(it):
			e.append("no audio file for %s: %s" % [it["id"], SC.audio_path(it)])
	return e


func test_text_covers_all() -> Array:
	var e: Array = []
	for it in SC.items():
		for part in ["name", "fact", "desc"]:
			for l in ["vi", "en"]:
				if _t(SC.key(str(it["id"]), part), l).strip_edges() == "":
					e.append("missing %s %s for %s" % [part, l, it["id"]])
		# the description must not give the answer away
		for l in ["vi", "en"]:
			var d := _t(SC.key(str(it["id"]), "desc"), l).to_lower()
			var nm := _t(SC.key(str(it["id"]), "name"), l).to_lower()
			if d.find(nm) != -1:
				e.append("description contains the name for %s (%s)" % [it["id"], l])
	# names unique so choices are never visually identical
	for l in ["vi", "en"]:
		var names := {}
		for it in SC.items():
			var n := _t(SC.key(str(it["id"]), "name"), l)
			if names.has(n):
				e.append("duplicate name " + n)
			names[n] = true
	return e


func test_quiz_shape() -> Array:
	var e: Array = []
	for seed in range(1, 40):
		var quiz: Array = SC.make_quiz(seed, SC.QUIZ_LEN)
		if quiz.size() != mini(SC.QUIZ_LEN, SC.count()):
			e.append("quiz size %d (seed %d)" % [quiz.size(), seed])
		var asked := {}
		for q in quiz:
			var opts: Array = q["options"]
			if opts.size() != SC.OPTIONS:
				e.append("options %d (seed %d)" % [opts.size(), seed])
			var u := {}
			for o in opts:
				u[o] = true
				if SC.find(str(o)).is_empty():
					e.append("unknown option " + str(o))
			if u.size() != opts.size():
				e.append("duplicate choices (seed %d)" % seed)
			if not opts.has(q["id"]) or str(opts[int(q["answer"])]) != str(q["id"]):
				e.append("answer missing (seed %d)" % seed)
			if asked.has(q["id"]):
				e.append("sound repeated in a round (seed %d)" % seed)
			asked[q["id"]] = true
	return e


func test_quiz_deterministic() -> Array:
	var e: Array = []
	if str(SC.make_quiz(7, 5)) != str(SC.make_quiz(7, 5)):
		e.append("same seed must give same round")
	var differ := false
	for s in range(1, 10):
		if str(SC.make_quiz(s, 5)) != str(SC.make_quiz(s + 1, 5)):
			differ = true
	if not differ:
		e.append("seeds never change the round")
	return e


func test_default_mode() -> Array:
	var e: Array = []
	if not SC.default_text_mode(true, 0.8, 0.5, false):
		e.append("muted -> text")
	if not SC.default_text_mode(false, 0.8, 0.5, true):
		e.append("locked web audio -> text")
	if not SC.default_text_mode(false, 0.0, 0.0, false):
		e.append("both volumes 0 -> text")
	if SC.default_text_mode(false, 0.8, 0.5, false):
		e.append("both volumes on -> audio")
	if SC.text_mode(false, true) != false or SC.text_mode(true, false) != true or SC.text_mode(null, true) != true:
		e.append("saved choice wins, null = auto")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	for k in _ui:
		if not str(k).begins_with("snd_"):
			e.append("key without snd_ prefix: %s" % k)
		if str(_ui[k].get("vi", "")) == "" or str(_ui[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/sound_clue.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(snd_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		if not m.get_string(1).ends_with("_") and not _ui.has(m.get_string(1)):
			e.append("screen uses missing key %s" % m.get_string(1))
	for k in ["snd_label_true", "snd_label_legend"]:
		if not _ui.has(k):
			e.append("missing " + k)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in _ui:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	return e


## Every fact must trace to data already in the game: check a distinctive source phrase exists.
func test_facts_in_data() -> Array:
	var e: Array = []
	var checks := {
		"res://src/data/instruments.json": ["Mặt có ngôi sao nhiều cánh", "tiếng trong và nhẹ"],
		"res://src/data/episodes/ep11_bachdang938.json": ["thủy triều và cọc ngầm", "chịu ảnh hưởng của thủy triều"],
		"res://src/data/cause_effect.json": ["Thành Cổ Loa có thật, nhưng nỏ thần và Mỵ Châu là truyền thuyết"],
	}
	for p in checks:
		var txt := FileAccess.get_file_as_string(p)
		for s in checks[p]:
			if txt.find(s) == -1:
				e.append("%s lacks '%s'" % [p, s])
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/sound_clue.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func _all_text(n: Node) -> String:
	var s := ""
	if n is Label:
		s += (n as Label).text + "\n"
	if n is Button:
		s += (n as Button).text + "\n"
	for c in n.get_children():
		s += _all_text(c)
	return s


func _small_buttons(n: Node, out: Array) -> void:
	if n is BaseButton and (n as Control).is_visible_in_tree() and not (n as Control).custom_minimum_size.y >= 56:
		out.append((n as Button).text)
	for c in n.get_children():
		_small_buttons(c, out)


func test_screen_audio() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 3, "text": false})
	n.start_quiz()
	await process_frame
	var txt := _all_text(n._body)
	if txt.find(_loc.t("snd_play")) == -1:
		e.append("audio mode shows a play button")
	var it: Dictionary = SC.find(str(n._quiz[0]["id"]))
	n.play_item(it)   # must not crash with the real autoloads
	var small: Array = []
	_small_buttons(n._body, small)
	if not small.is_empty():
		e.append("buttons under 56 px: %s" % str(small))
	await _close(n)
	return e


func test_screen_text() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 3, "text": true})
	n.start_quiz()
	for i in n._quiz.size():
		var it: Dictionary = SC.find(str(n._quiz[i]["id"]))
		var txt := _all_text(n._body)
		if txt.find(_loc.t(SC.key(str(it["id"]), "desc"))) == -1:
			e.append("text mode lacks the description of %s" % it["id"])
		if txt.find(_loc.t("snd_play")) != -1:
			e.append("text mode must not need a play button")
		n.answer(int(n._quiz[i]["answer"]))
		n._next()
		await process_frame
	await _close(n)
	return e


func test_screen_flow() -> Array:
	var e: Array = []
	_save.set_v("snd_best", 0)
	_save.set_v("snd_runs", 0)
	var n: Control = await _open({"seed": 5, "text": true})
	n.start_quiz()
	var total: int = n._quiz.size()
	for i in total:
		if i == 1:
			n.answer((int(n._quiz[i]["answer"]) + 1) % 4)
			n.answer(int(n._quiz[i]["answer"]))   # locked: cannot be corrected
		else:
			n.answer(int(n._quiz[i]["answer"]))
		await process_frame
		var txt := _all_text(n._body)
		if txt.find(_loc.t(SC.key(str(n._quiz[i]["id"]), "fact"))) == -1:
			e.append("fact not shown after answering")
		n._next()
		await process_frame
	if n._score != total - 1:
		e.append("score %d, expected %d" % [n._score, total - 1])
	if int(_save.get_v("snd_best", 0)) != total - 1 or int(_save.get_v("snd_runs", 0)) != 1:
		e.append("result not saved")
	await _close(n)
	# automatic text mode when muted
	_save.set_v("muted", true)
	_save.set_v("snd_text", null)
	var m: Control = await _open({})
	if m._text != true:
		e.append("muted device should start in text mode")
	await _close(m)
	_save.set_v("muted", false)
	return e


func test_auto_channels() -> Array:
	var e: Array = []
	if not SC.default_text_mode(false, 0.8, 0.0, false):
		e.append("music 0 -> text (cues follow music)")
	if not SC.default_text_mode(false, 0.0, 0.5, false):
		e.append("sfx 0 -> text (effects follow sfx)")
	var cue: Dictionary = SC.find("drum")
	var fx: Dictionary = SC.find("stake")
	if not SC.item_silent(cue, 0.8, 0.0) or SC.item_silent(cue, 0.0, 0.5):
		e.append("a cue follows the music volume only")
	if not SC.item_silent(fx, 0.0, 0.5) or SC.item_silent(fx, 0.8, 0.0):
		e.append("an effect follows the sfx volume only")
	# screen: auto note on the home screen and in an audio-mode question when the channel is 0
	_save.set_v("muted", false)
	_save.set_v("snd_text", null)
	_save.set_v("sfx", 0.8)
	_save.set_v("music", 0.0)
	var n: Control = await _open({"seed": 3})
	if n._text != true:
		e.append("music volume 0 should start in text mode")
	if _all_text(n._body).find(_loc.t("snd_auto_note")) == -1:
		e.append("home lacks the auto note when music is 0")
	await _close(n)
	_save.set_v("music", 0.55)
	_save.set_v("sfx", 0.0)
	var m: Control = await _open({"seed": 3, "text": false})
	m.start_quiz()
	for i in m._quiz.size():
		var it: Dictionary = SC.find(str(m._quiz[i]["id"]))
		var has_note: bool = _all_text(m._body).find(_loc.t("snd_auto_note")) != -1
		if has_note != (str(it["kind"]) == "sfx"):
			e.append("hint should show exactly for effects when sfx is 0 (%s)" % it["id"])
		m.answer(int(m._quiz[i]["answer"]))
		m._next()
		await process_frame
	await _close(m)
	_save.set_v("sfx", 0.8)
	return e


func test_toggle_keeps_feedback() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 4, "text": false})
	n.start_quiz()
	var q: Dictionary = n._quiz[0]
	n.answer((int(q["answer"]) + 1) % 4)
	await process_frame
	var fact: String = _loc.t(SC.key(str(q["id"]), "fact"))
	var fb: String = str(n._last_fb)
	if fb == "":
		e.append("feedback not stored")
	for k in 2:
		n._toggle_mode()
		await process_frame
		var txt := _all_text(n._body)
		if txt.find(fact) == -1:
			e.append("fact lost after toggling mode (%d)" % k)
		if fb != "" and txt.find(fb) == -1:
			e.append("feedback lost after toggling mode (%d)" % k)
		if n._answered != true:
			e.append("answered state lost")
	n._next()
	if str(n._last_fb) != "":
		e.append("feedback must reset on the next question")
	await _close(n)
	return e


func test_strings_wording() -> Array:
	var e: Array = []
	for l in ["vi", "en"]:
		if _t("snd_btn", l).strip_edges() == "" or _t("snd_btn", l).length() > 24:
			e.append("snd_btn missing or too long (%s)" % l)
	if _t("snd_stake_name", "vi") != "Tiếng đập nặng (như đóng cọc)" or _t("snd_stake_name", "en") != "A heavy thud (like driving a stake)":
		e.append("stake item name")
	for l in ["vi", "en"]:
		var note := _t("snd_sound_note", l).to_lower()
		if note.find("theo cách trò chơi dùng") != -1 or note.find("follow how the game uses") != -1:
			e.append("sound note must not claim names follow game use (%s)" % l)
	return e


func test_muted_silent() -> Array:
	var e: Array = []
	for id in SC.ids():
		var it: Dictionary = SC.find(id)
		if not SC.item_silent(it, 0.8, 0.5, true):
			e.append("%s: muted device must be silent" % id)
		if SC.item_silent(it, 0.8, 0.5, false):
			e.append("%s: audible at volume 0.8/0.5" % id)
		if not SC.item_silent(it, 0.8, 0.5, false, true):
			e.append("%s: locked web audio must be silent" % id)
	# explicit audio choice on a muted device is kept, and the hint note is shown
	_save.set_v("muted", true)
	_save.set_v("snd_text", false)
	_save.set_v("sfx", 0.8)
	_save.set_v("music", 0.55)
	var n: Control = await _open({"seed": 3})
	if n._text != false:
		e.append("explicit audio mode must be kept when muted")
	n.start_quiz()
	await process_frame
	if _all_text(n._body).find(_loc.t("snd_auto_note")) == -1:
		e.append("muted device in audio mode must show the hint note")
	await _close(n)
	_save.set_v("muted", false)
	_save.set_v("snd_text", null)
	return e
