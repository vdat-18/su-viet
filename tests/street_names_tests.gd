extends SceneTree
## Headless tests for src/core/street_names.gd, src/data/street_names.json, the sn_ strings and the screen
## (the real save is never written: the screen test points Save at a scratch file).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/street_names_tests.gd --quit-after 3000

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
	K = load("res://src/core/street_names.gd")
	_loc = root.get_node("Loc")
	_d = K.load_all()
	var tests: Array[Callable] = [t_data, t_episodes, t_search, t_quiz, t_save, t_ui_keys]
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


func _sentences(s: String) -> int:
	var n := 0
	for m in RegEx.create_from_string("[.!?](\\s|$)").search_all(s):
		n += 1
	return n


func t_data() -> Array:
	var e: Array = []
	if not bool(_d.get("check", false)):
		e.append("data must stay flagged check:true until a teacher signs it off")
	var its: Array = K.items(_d)
	if its.size() < 60 or its.size() > 90:
		e.append("%d entries" % its.size())
	var ids := {}
	var tags := {}
	var vi_re := RegEx.create_from_string("[àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ]")
	for it: Dictionary in its:
		var id := str(it["id"])
		if ids.has(id):
			e.append("duplicate id " + id)
		ids[id] = true
		if not K.KINDS.has(str(it["k"])):
			e.append("%s: bad kind" % id)
		for f: String in ["vi", "en", "yv", "ye", "tv", "te", "dv", "de"]:
			if str(it.get(f, "")).strip_edges() == "":
				e.append("%s: empty %s" % [id, f])
		for f: String in ["en", "ye", "te", "de"]:
			if vi_re.search(str(it.get(f, "")).to_lower()) != null:
				e.append("%s: Vietnamese letters in %s" % [id, f])
		for l: String in ["dv", "de"]:
			var n := _sentences(str(it[l]))
			if n < 2 or n > 3:
				e.append("%s %s has %d sentences" % [id, l, n])
		var tg := str(it["tv"])
		if tags.has(tg):
			e.append("%s: same tag as %s" % [id, tags[tg]])
		tags[tg] = id
	for id in K.SUGGEST:
		if K.item(_d, id).is_empty():
			e.append("suggestion %s missing" % id)
	return e.slice(0, 12)


func t_episodes() -> Array:
	var e: Array = []
	var eps: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/index.json"))
	for it: Dictionary in K.items(_d):
		var ep := str(it.get("ep", ""))
		if ep != "" and not (eps as Array).has(ep):
			e.append("%s: unknown episode %s" % [it["id"], ep])
	return e


func _top(q: String) -> String:
	var r: Array = K.search(_d, q)
	return str(r[0]["id"]) if not r.is_empty() else ""


func t_search() -> Array:
	var e: Array = []
	var want := {
		"Trần Hưng Đạo": "tran_hung_dao", "tran hung dao": "tran_hung_dao", "  TRAN  hung DAO ": "tran_hung_dao",
		"đường Lê Lợi": "le_loi", "le loi": "le_loi", "Hai Bà Trưng": "hai_ba_trung", "hai ba trung": "hai_ba_trung",
		"Nguyễn Huệ": "quang_trung", "nguyen hue": "quang_trung", "Lý Thường Kiệt": "ly_thuong_kiet",
		"Điện Biên Phủ": "dien_bien_phu", "dien bien phu": "dien_bien_phu", "30/4": "ba_muoi_thang_tu",
		"30 Tháng 4": "ba_muoi_thang_tu", "2/9": "hai_thang_chin", "2 Tháng 9": "hai_thang_chin",
		"Cách Mạng Tháng Tám": "cach_mang_thang_tam", "nam ky khoi nghia": "nam_ky_khoi_nghia",
		"Phố Hồ Chí Minh": "ho_chi_minh", "ngo quyen": "ngo_quyen",
	}
	for q: String in want:
		if _top(q) != want[q]:
			e.append("'%s' -> '%s', want %s" % [q, _top(q), want[q]])
	if not K.search(_d, "").is_empty() or not K.search(_d, "a").is_empty():
		e.append("empty or one-letter query must give nothing")
	if not K.search(_d, "zzzzqq").is_empty():
		e.append("nonsense query matched")
	if K.search(_d, "tran", 3).size() != 3:
		e.append("limit not applied")
	if K.fold("Đống Đa - 1789!") != "dong da 1789":
		e.append("fold gave '%s'" % K.fold("Đống Đa - 1789!"))
	return e


func t_quiz() -> Array:
	var e: Array = []
	var rng := RandomNumberGenerator.new()
	var orders := {}
	for seed_v in 40:
		rng.seed = seed_v
		var qs: Array = K.quiz(_d, rng)
		rng.seed = seed_v
		if str(qs) != str(K.quiz(_d, rng)):
			e.append("seed %d is not repeatable" % seed_v)
		if qs.size() != K.QUIZ_LEN:
			return ["seed %d: %d questions" % [seed_v, qs.size()]]
		orders[str(qs.map(func(q): return q["id"]))] = true
		var used := {}
		for q: Dictionary in qs:
			var opts: Array = q["options"]
			var s := {}
			for o in opts:
				s[o] = true
				if K.item(_d, str(o)).is_empty():
					e.append("unknown option " + str(o))
			if used.has(q["id"]):
				e.append("repeated street " + str(q["id"]))
			used[q["id"]] = true
			if opts.size() != K.CHOICES or s.size() != K.CHOICES:
				e.append("seed %d %s: options %s" % [seed_v, q["id"], str(opts)])
			elif int(q["answer"]) < 0 or opts[int(q["answer"])] != q["id"]:
				e.append("seed %d %s: wrong answer index" % [seed_v, q["id"]])
	if orders.size() < 20:
		e.append("quiz barely shuffles (%d orders in 40 seeds)" % orders.size())
	return e.slice(0, 8)


func t_save() -> Array:
	var e: Array = []
	var s := FakeSave.new()
	if not K.seen(s).is_empty() or K.best(s) != 0:
		e.append("fresh save is not empty")
	if not K.mark_seen(s, "le_loi") or K.mark_seen(s, "le_loi") or K.seen(s).size() != 1:
		e.append("mark_seen must add once")
	if not K.record_score(s, 3) or K.record_score(s, 3) or K.record_score(s, 1) or K.best(s) != 3:
		e.append("record_score keeps only a better score")
	for k: String in s.d:
		if not k.begins_with("sn_"):
			e.append("key outside sn_ namespace: " + k)
	return e


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/street_names.json"))
	var src := FileAccess.get_file_as_string("res://src/ui/street_names.gd")
	for m in RegEx.create_from_string("\"(sn_[a-z_]*[a-z])\"").search_all(src):
		if not d.has(m.get_string(1)):
			e.append("missing ui key " + m.get_string(1))
	for k: String in K.KINDS:
		if not d.has("sn_kind_" + k):
			e.append("missing kind string " + k)
	for k: String in d:
		if not k.begins_with("sn_") or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("bad entry " + k)
	var dir := DirAccess.open("res://src/data/ui")
	for f in dir.get_files():
		if f != "street_names.json" and f.ends_with(".json"):
			var o: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/" + f))
			if o is Dictionary:
				for k in d:
					if o.has(k):
						e.append("key %s also defined in %s" % [k, f])
	return e


func t_screen() -> Array:
	var e: Array = []
	var save: Node = root.get_node("Save")
	var old_path: String = save.path
	save.path = "user://sn_test_save.json"
	var ui: GDScript = load("res://src/ui/ui.gd")
	for size in [Vector2(1280, 720), Vector2(844, 390)]:
		var host := Control.new()
		host.theme = ui.make_theme()
		host.size = size
		root.add_child(host)
		var s: Control = load("res://src/ui/street_names.gd").new()
		s.size = size
		host.add_child(s)
		for cfg: Array in [["vi", false], ["en", true]]:
			_loc.lang = cfg[0]
			_loc.bilingual = cfg[1]
			await process_frame
			_check(s, "%s %s welcome" % [size, cfg], e)
			for it: Dictionary in K.items(_d):
				s.show_item(str(it["id"]))
				await process_frame
				_check(s, "%s %s %s" % [size, cfg, it["id"]], e)
			var inp: LineEdit = s.find_child("StreetInput", true, false)
			if inp == null:
				e.append("no input box")
			else:
				inp.text = "tran hung"
				inp.text_changed.emit("tran hung")
				await process_frame
				if s.find_child("Pick_tran_hung_dao", true, false) == null:
					e.append("typed text found nothing")
				_check(s, "%s search" % size, e)
				inp.text = ""
				inp.text_changed.emit("")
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sn_test_save.json"))
	return e.slice(0, 12)


func _check(s: Control, where: String, e: Array) -> void:
	for n in s.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and b.size.y < 55.0:
			e.append("%s: small button '%s' %s" % [where, b.text, str(b.size)])
