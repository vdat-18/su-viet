extends SceneTree
## Headless tests for src/core/daily_life.gd, src/data/daily_life.json, the dlife_ strings and the screen
## (the real save is never written: the screen test points Save at a scratch file).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/daily_life_tests.gd --quit-after 3000

const ICONS: Array[String] = ["bowl", "tunic", "stilt", "tile_house", "tube_house", "village", "castle", "plough", "anvil", "coin", "stall", "scroll", "drum", "boat", "train"]
var K: GDScript = null
var _d: Dictionary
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
	K = load("res://src/core/daily_life.gd")
	_loc = root.get_node("Loc")
	_d = K.load_all()
	var tests: Array[Callable] = [t_coverage, t_cards, t_sentences, t_quiz, t_masking, t_save, t_ui_keys, t_icons]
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
	if not bool(_d.get("check", false)):
		e.append("data must stay flagged check:true until a teacher signs it off")
	if K.periods(_d).size() != 10:
		e.append("%d periods" % K.periods(_d).size())
	var themes: Array = _d.get("themes", [])
	if themes.size() != 6:
		e.append("%d themes" % themes.size())
	for p: Dictionary in K.periods(_d):
		var cs: Array = K.cards_of(_d, str(p["id"]))
		if cs.size() != 6:
			e.append("%s has %d cards" % [p["id"], cs.size()])
		for i in cs.size():
			if i < themes.size() and cs[i]["t"] != themes[i]:
				e.append("%s: card %d is %s, want %s" % [p["id"], i, cs[i]["t"], themes[i]])
		for l: String in ["vi", "en"]:
			if str(p.get(l, "")) == "" or str(p.get("years_" + l, "")) == "":
				e.append("%s: empty %s name or years" % [p["id"], l])
	return e


func t_cards() -> Array:
	var e: Array = []
	var seen := {}
	for c: Dictionary in K.cards(_d):
		var id := str(c["id"])
		if seen.has(id):
			e.append("duplicate id " + id)
		seen[id] = true
		if id != "%s_%s" % [c["p"], c["t"]]:
			e.append("id %s does not match period and theme" % id)
		if not K.KINDS.has(str(c["kind"])):
			e.append("%s: bad kind %s" % [id, c["kind"]])
		for f: String in ["vi", "en", "now_vi", "now_en", "src", "icon"]:
			if str(c.get(f, "")).strip_edges() == "":
				e.append("%s: empty %s" % [id, f])
		if bool(c.get("thin", false)) and c["kind"] != "disputed":
			e.append("%s: a thin-evidence card must be labelled disputed" % id)
		if bool(c.get("thin", false)) and K.quizzable(c):
			e.append("%s: thin card in quiz" % id)
		if K.period(_d, str(c["p"])).is_empty():
			e.append("%s: unknown period" % id)
	return e


func _sentences(s: String) -> int:
	s = s.replace("TP. ", "TP ")
	var n := 0
	for m in RegEx.create_from_string("[.!?](\\s|$)").search_all(s):
		n += 1
	return n


func t_sentences() -> Array:
	var e: Array = []
	for c: Dictionary in K.cards(_d):
		for l: String in ["vi", "en"]:
			var n := _sentences(str(c[l]))
			if n < 2 or n > 3:
				e.append("%s %s has %d sentences" % [c["id"], l, n])
		for l: String in ["now_vi", "now_en"]:
			if _sentences(str(c[l])) != 1:
				e.append("%s %s should be one sentence" % [c["id"], l])
	return e


func t_quiz() -> Array:
	var e: Array = []
	var rng := RandomNumberGenerator.new()
	var order_seen := {}
	for seed_v in 60:
		rng.seed = seed_v
		var qs: Array = K.quiz(_d, rng)
		if qs.size() != 10:
			return ["seed %d: %d questions" % [seed_v, qs.size()]]
		var used := {}
		order_seen[str(qs.map(func(q): return q["card"]))] = true
		for q: Dictionary in qs:
			var c: Dictionary = K.card(_d, str(q["card"]))
			var opts: Array = q["options"]
			if c.is_empty() or used.has(q["card"]):
				return ["seed %d: bad or repeated card %s" % [seed_v, q["card"]]]
			used[q["card"]] = true
			var s := {}
			for o in opts:
				s[o] = true
				if K.period(_d, str(o)).is_empty():
					e.append("unknown option " + str(o))
			if opts.size() != 3 or s.size() != 3:
				e.append("seed %d %s: options %s" % [seed_v, q["card"], str(opts)])
			elif int(q["answer"]) < 0 or opts[int(q["answer"])] != c["p"]:
				e.append("seed %d %s: wrong answer index" % [seed_v, q["card"]])
			if not K.quizzable(c):
				e.append("%s is not quizzable" % c["id"])
		if e.size() > 5:
			break
	if order_seen.size() < 20:
		e.append("quiz barely shuffles (%d different orders in 60 runs)" % order_seen.size())
	return e


## The question text must not name the period (the regex needs \p{L} support, so this also checks the engine).
func t_masking() -> Array:
	var e: Array = []
	for c: Dictionary in K.cards(_d):
		if not K.quizzable(c):
			continue
		for l: String in ["vi", "en"]:
			var m: String = K.masked(c, l)
			for w: String in K.LEAKS[str(c["p"])]:
				if RegEx.create_from_string("(?<![\\p{L}])%s(?![\\p{L}])" % w).search(m) != null:
					e.append("%s %s still says '%s'" % [c["id"], l, w])
	var t: String = K.masked({"p": "ly", "vi": "Nhà Lý đắp đê. Lý lịch rõ.", "en": "The Ly built dykes."}, "vi")
	if t != "Nhà ... đắp đê. Lý lịch rõ." and t != "Nhà ... đắp đê. ... lịch rõ.":
		e.append("masking sample gave: " + t)
	if K.masked({"p": "ly", "vi": "", "en": "The Ly built dykes, Lyon stays."}, "en") != "The ... built dykes, Lyon stays.":
		e.append("English masking must keep whole words")
	return e


func t_save() -> Array:
	var e: Array = []
	var s := FakeSave.new()
	if not K.seen(s).is_empty() or K.best(s) != 0:
		e.append("fresh save is not empty")
	if not K.mark_seen(s, "ly_food") or K.mark_seen(s, "ly_food") or K.seen(s).size() != 1:
		e.append("mark_seen must add once")
	if not K.record_score(s, 6) or K.record_score(s, 6) or K.record_score(s, 3) or K.best(s) != 6:
		e.append("record_score keeps only a better score")
	for k: String in s.d:
		if not k.begins_with("dl_"):
			e.append("key outside dl_ namespace: " + k)
	return e


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/daily_life.json"))
	var src := FileAccess.get_file_as_string("res://src/ui/daily_life.gd")
	var re := RegEx.create_from_string("\"(dlife_[a-z_]*[a-z])\"")
	var used := {}
	for m in re.search_all(src):
		used[m.get_string(1)] = true
		if not d.has(m.get_string(1)):
			e.append("missing ui key " + m.get_string(1))
	for t: String in _d.get("themes", []):
		if not d.has("dlife_theme_" + t):
			e.append("missing theme string " + t)
	for k: String in K.KINDS:
		if not d.has("dlife_kind_" + k):
			e.append("missing kind string " + k)
	for k: String in d:
		if not k.begins_with("dlife_") or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("bad entry " + k)
	# no other strings file may define the same keys
	var dir := DirAccess.open("res://src/data/ui")
	for f in dir.get_files():
		if f == "daily_life.json" or not f.ends_with(".json"):
			continue
		var o: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/" + f))
		if o is Dictionary:
			for k: String in d:
				if (o as Dictionary).has(k):
					e.append("key %s also in %s" % [k, f])
	return e


func t_icons() -> Array:
	var e: Array = []
	for c: Dictionary in K.cards(_d):
		if not ICONS.has(str(c["icon"])):
			e.append("%s: unknown icon %s" % [c["id"], c["icon"]])
	return e


func t_screen() -> Array:
	var e: Array = []
	var save: Node = root.get_node("Save")
	var old_path: String = save.path
	save.path = "user://dl_test_save.json"
	var ui: GDScript = load("res://src/ui/ui.gd")
	for size in [Vector2(1280, 720), Vector2(844, 390)]:
		var host := Control.new()
		host.theme = ui.make_theme()
		host.size = size
		root.add_child(host)
		var s: Control = load("res://src/ui/daily_life.gd").new()
		s.size = size
		host.add_child(s)
		for cfg: Array in [["vi", false], ["en", true]]:
			_loc.lang = cfg[0]
			_loc.bilingual = cfg[1]
			for p: Dictionary in K.periods(_d):
				for c: Dictionary in K.cards_of(_d, str(p["id"])):
					s.show_period(str(p["id"]), str(c["t"]))
					await process_frame
					_check(s, "%s %s %s" % [size, cfg, c["id"]], e)
			s.start_quiz()
			for i in 10:
				await process_frame
				_check(s, "%s quiz %d" % [size, i], e)
				var q: Dictionary = s._qs[i]
				var wrong := (int(q["answer"]) + 1) % 3 if i % 2 == 0 else int(q["answer"])
				s.answer(wrong)
				if not (s.find_child("QNext", true, false) as Button).visible:
					e.append("next button hidden after an answer")
				(s.find_child("QNext", true, false) as Button).pressed.emit()
			await process_frame
			_check(s, "%s result" % size, e)
			if s._score != 5:
				e.append("score %d, want 5" % s._score)
		host.queue_free()
		await process_frame
	save.path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://dl_test_save.json"))
	return e.slice(0, 12)


func _check(s: Control, where: String, e: Array) -> void:
	for n in s.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and b.size.y < 55.0:
			e.append("%s: small button '%s' %s" % [where, b.text, str(b.size)])
