extends SceneTree
## Headless tests for "Ho chieu di san" (src/core/heritage_passport.gd, src/data/heritage_passport.json,
## src/ui/heritage_passport.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/heritage_passport_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var HP: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	HP = load("res://src/core/heritage_passport.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_heritage_passport_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_data_valid, test_sources_and_languages, test_no_opening_hours, test_provinces,
		test_filter_and_cycle, test_stamp_and_badge, test_clean_note, test_ui_keys,
		test_screen_sites, test_screen_stamps_and_notes, test_screen_filter, test_screen_damaged_save,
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


func _episode_ids() -> Array:
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/index.json"))
	return p if p is Array else []


func test_counts() -> Array:
	var e: Array = []
	if HP.count() != 40:
		e.append("need 40 sites, have %d" % HP.count())
	var h: Array = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/heritage.json"))["sites"]
	if h.size() != HP.count():
		e.append("heritage.json has %d sites" % h.size())
	for s in h:
		if not HP.has_site(str(s["id"])):
			e.append("missing passport entry for " + str(s["id"]))
	return e


func test_data_valid() -> Array:
	var e: Array = []
	if _episode_ids().is_empty():
		e.append("episode list could not be read")
	e.append_array(HP.problems(_episode_ids()))
	return e


func test_sources_and_languages() -> Array:
	var e: Array = []
	for s in HP.extras():
		var id := str(s["id"])
		var uniq := {}
		for x in s["sources"]:
			if not (str(x).begins_with("https://") or str(x).begins_with("http://")):
				e.append("%s: source is not a URL: %s" % [id, x])
			uniq[str(x)] = true
		if uniq.size() < 2:
			e.append(id + ": fewer than two different sources")
		var qs: Array = s["questions"]
		if qs.size() != 2:
			e.append(id + ": two questions needed")
		var texts := {}
		for q in qs:
			texts[str(q["q"]["vi"])] = true
		if texts.size() != qs.size():
			e.append(id + ": the two questions must differ")
		# a question is answered by looking around, never by a dangerous act
		for q in qs:
			for lang in ["vi", "en"]:
				var t := str(q["q"][lang]).to_lower()
				for bad in ["climb", "swim", "jump", "leo lên", "bơi", "nhảy xuống", "touch the"]:
					if t.contains(bad):
						e.append("%s: question suggests something risky (%s)" % [id, bad])
	return e


func test_no_opening_hours() -> Array:
	var e: Array = []
	var words := ["giờ mở cửa", "mở cửa lúc", "đóng cửa", "giá vé", "opening hours", "opens at", "closes at", "open daily", "ticket price", "admission fee", "o'clock", "7h", "8h"]
	for s in HP.extras():
		var blob := (str(s["know"]["vi"]) + " " + str(s["know"]["en"])).to_lower()
		for q in s["questions"]:
			blob += " " + str(q["q"]["vi"]).to_lower() + " " + str(q["q"]["en"]).to_lower()
		for w in words:
			if blob.contains(w):
				e.append("%s: opening-hours or price claim (%s)" % [s["id"], w])
	return e


func test_provinces() -> Array:
	var e: Array = []
	var used: Array = HP.provinces_used()
	if used.size() < 15:
		e.append("expected many provinces, got %d" % used.size())
	if HP.provinces().size() > 34:
		e.append("more than the 34 provinces of 1 July 2025")
	# no pre-merger province name may be a province id
	for old in ["quang_nam", "binh_dinh", "tien_giang", "bac_giang", "yen_bai", "kien_giang", "hai_duong", "ha_giang"]:
		if not HP.province(old).is_empty():
			e.append("old province still used: " + old)
	# the heritage "where" text of a site names its new province (checked on sites that changed in 2025)
	var checks := {"my_son": "da_nang", "hoi_an": "da_nang", "tay_son": "gia_lai", "yen_the": "bac_ninh",
		"rach_gam": "dong_thap", "ha_tien": "an_giang", "yen_bai": "lao_cai", "cu_chi": "hcm", "hue": "hue"}
	for id in checks:
		if not (HP.extra(id)["provinces"] as Array).has(checks[id]):
			e.append("%s should be in %s" % [id, checks[id]])
	return e


func test_filter_and_cycle() -> Array:
	var e: Array = []
	var all: Array = HP.sites_in("")
	if all.size() != 40:
		e.append("all sites expected, got %d" % all.size())
	var covered := {}
	for p in HP.provinces_used():
		var l: Array = HP.sites_in(p)
		if l.is_empty():
			e.append("province %s has no site" % p)
		for id in l:
			covered[id] = true
	if covered.size() != 40:
		e.append("province filters should cover every site, got %d" % covered.size())
	if HP.sites_in("ha_noi").size() < 8:
		e.append("Hanoi should have many sites")
	if not HP.sites_in("hai_phong").has("bach_dang") or not HP.sites_in("quang_ninh").has("bach_dang"):
		e.append("Bach Dang belongs to both Hai Phong and Quang Ninh")
	# the cycle visits every province once and returns to "all"
	var cur := ""
	var seen := {}
	for i in 60:
		cur = HP.cycle_province(cur, 1)
		if cur == "":
			break
		seen[cur] = true
	if cur != "" or seen.size() != HP.provinces_used().size():
		e.append("the province cycle should come back to all after %d steps" % HP.provinces_used().size())
	if HP.cycle_province("", -1) != HP.provinces_used()[HP.provinces_used().size() - 1]:
		e.append("stepping back from all goes to the last province")
	if HP.cycle_province("not_a_province", 1) == "not_a_province":
		e.append("an unknown province must not stick")
	return e


func test_stamp_and_badge() -> Array:
	var e: Array = []
	var n: int = HP.count()
	if HP.badge_level(0, n) != 0 or HP.badge_level(4, n) != 0:
		e.append("no badge before 5 stamps")
	if HP.badge_level(5, n) != 1:
		e.append("level 1 at 5 stamps")
	if HP.badge_level((n + 1) / 2, n) != 2:
		e.append("level 2 at half")
	if HP.badge_level(n, n) != 3 or HP.badge_level(n - 1, n) != 2:
		e.append("level 3 only when the passport is full")
	if HP.stamp_count({"nui_do": true, "nope": true, "hue": false}) != 1:
		e.append("only real, true entries count")
	if HP.stamp_count("garbage") != 0 or HP.stamp_count(null) != 0 or HP.stamp_count([1, 2]) != 0:
		e.append("a damaged value counts as zero")
	if HP.stamp_count_in({"co_loa": true, "hue": true}, "ha_noi") != 1:
		e.append("per-province count")
	return e


func test_clean_note() -> Array:
	var e: Array = []
	var long_text := "x".repeat(500)
	if HP.clean_note(long_text).length() != HP.NOTE_MAX:
		e.append("a note is cut to NOTE_MAX")
	if HP.clean_note("  a\nb\tc  ") != "a b c":
		e.append("control characters become spaces: [%s]" % HP.clean_note("  a\nb\tc  "))
	if HP.clean_note(12) != "" or HP.clean_note(null) != "" or HP.clean_note({}) != "":
		e.append("non-text input gives an empty note")
	if HP.clean_note("Em thấy cổng đá ong") != "Em thấy cổng đá ong":
		e.append("Vietnamese text must survive")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/heritage_passport.json"))
	for k in d:
		if not str(k).begins_with("hp_"):
			e.append("key without hp_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/heritage_passport.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(hp_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not d.has(key):
			e.append("screen uses missing key %s" % key)
	for k in ["hp_badge_0", "hp_badge_1", "hp_badge_2", "hp_badge_3", "hp_btn", "hp_menu_title", "hp_blurb", "hp_title", "hp_privacy"]:
		if not d.has(k):
			e.append("missing " + k)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	# privacy: the screen and core must not touch location, camera or network
	var core_src := FileAccess.get_file_as_string("res://src/core/heritage_passport.gd")
	for bad in ["HTTPRequest", "OS.request_permission", "Geolocation", "CameraFeed", "JavaScriptBridge", "WebSocket", "StreamPeer"]:
		if src.contains(bad) or core_src.contains(bad):
			e.append("privacy: forbidden API %s" % bad)
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/heritage_passport.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func test_screen_sites() -> Array:
	var e: Array = []
	_save.set_v("hp_visited", {})
	_save.set_v("hp_notes", {})
	_save.set_v("hp_prov", "")
	var n: Control = await _open({})
	for id in HP.ids():
		n.show_site(id)
		await process_frame
	n.show_home()
	await process_frame
	if n.stamp_count() != 0:
		e.append("browsing must not stamp anything")
	await _close(n)
	var m: Control = await _open({"id": "hue"})
	if str(m._cur) != "hue":
		e.append("direct open with an id")
	await _close(m)
	var bad: Control = await _open({"id": "not_a_site"})
	if str(bad._cur) != "":
		e.append("an unknown id falls back to the passport")
	await _close(bad)
	return e


func test_screen_stamps_and_notes() -> Array:
	var e: Array = []
	_save.set_v("hp_visited", {})
	_save.set_v("hp_notes", {})
	var n: Control = await _open({})
	n.set_visited("hue", true)
	n.set_visited("hue", true)
	n.set_visited("not_a_site", true)
	if n.stamp_count() != 1 or not n.is_visited("hue"):
		e.append("one stamp for hue, unknown ids ignored (got %d)" % n.stamp_count())
	n.set_visited("hue", false)
	if n.stamp_count() != 0:
		e.append("a stamp can be removed")
	for id in ["nui_do", "den_hung", "co_loa", "me_linh", "hat_mon"]:
		n.set_visited(id, true)
	if HP.badge_level(n.stamp_count(), HP.count()) != 1:
		e.append("five stamps give the first badge")
	# notes: bounded, saved, per site
	n.set_note("hue", "x".repeat(900))
	if n.note_of("hue").length() != HP.NOTE_MAX:
		e.append("the stored note is bounded to %d" % HP.NOTE_MAX)
	n.set_note("hue", "")
	if (_save.get_v("hp_notes", {}) as Dictionary).has("hue"):
		e.append("an empty note is removed")
	n.show_site("co_loa")
	await process_frame
	n._edit.text = "Em dem duoc ba vong thanh\nvong 2"
	n._save_note()
	if n.note_of("co_loa") != "Em dem duoc ba vong thanh vong 2":
		e.append("note saved from the screen: [%s]" % n.note_of("co_loa"))
	n._edit.text = "mot ghi chu chua luu"
	n.show_site("hue")   # leaving the page keeps what was typed
	await process_frame
	if n.note_of("co_loa") != "mot ghi chu chua luu":
		e.append("leaving a page commits the note")
	# stamp toggle through the button logic
	n.show_site("hue")
	await process_frame
	var stamp: Control = null
	for c in n.find_children("*", "Control", true, false):
		if c.has_method("set_on"):
			stamp = c
	if stamp == null:
		e.append("stamp mark not found")
	else:
		n._toggle_visit("hue", stamp, Label.new(), Button.new())
		if not n.is_visited("hue") or not bool(stamp.on):
			e.append("toggle earns the stamp")
		n._toggle_visit("hue", stamp, Label.new(), Button.new())
		if n.is_visited("hue") or bool(stamp.on):
			e.append("toggle removes the stamp")
	# real button: pressing it updates its own text and the saved state
	var vb: Button = n._visit_btn
	var before := vb.text
	vb.pressed.emit()
	if not n.is_visited("hue") or vb.text == before or not bool(_save.get_v("hp_visited", {}).get("hue", false)):
		e.append("pressing the real visit button must flip text and saved state (text=%s)" % vb.text)
	vb.pressed.emit()
	if n.is_visited("hue") or vb.text != before:
		e.append("pressing again must restore the button text and remove the visit")
	await _close(n)
	var m: Control = await _open({})
	if m.stamp_count() != 5 or m.note_of("co_loa") == "":
		e.append("progress and notes survive a new screen")
	await _close(m)
	return e


func test_screen_filter() -> Array:
	var e: Array = []
	_save.set_v("hp_prov", "")
	var n: Control = await _open({"prov": "ha_noi"})
	if str(n._prov) != "ha_noi":
		e.append("province arg is used")
	n.show_home()
	await process_frame
	n._next_province()
	await process_frame
	if str(n._prov) == "ha_noi" or str(_save.get_v("hp_prov", "x")) != str(n._prov):
		e.append("the filter moves on and is remembered")
	await _close(n)
	var m: Control = await _open({"prov": "zzz"})
	if str(m._prov) != "":
		e.append("an unknown province falls back to all")
	await _close(m)
	return e


func test_screen_damaged_save() -> Array:
	var e: Array = []
	_save.set_v("hp_visited", "garbage")
	_save.set_v("hp_notes", 42)
	_save.set_v("hp_prov", 7)
	var n: Control = await _open({})
	if n.stamp_count() != 0:
		e.append("damaged visited value counts as zero")
	n.show_site("hue")
	await process_frame
	n.set_note("hue", "ok")
	n.set_visited("hue", true)
	if n.note_of("hue") != "ok" or n.stamp_count() != 1:
		e.append("a damaged save value is replaced, not crashed on")
	n.show_home()
	await process_frame
	await _close(n)
	return e
