extends SceneTree
## Headless tests for the share card (src/core/share_card_logic.gd, src/ui/share_card.gd) and the parent privacy page
## (src/ui/privacy_page.gd). Run:  bash tools/godot.sh --headless --path . -s res://tests/share_card_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used); pictures go to user://_sc_tests/.

var SC: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var Loc: Node
var Data: Node
const OUT := "user://_sc_tests"
const SECRETS := ["PINSECRET4821", "CLASSXYZ77", "pupil.private@mail.test", "http://10.9.8.7:1234", "KIDCLASSNICK"]


func _initialize() -> void:
	await process_frame
	SC = load("res://src/core/share_card_logic.gd")
	_save = root.get_node("Save")
	Loc = root.get_node("Loc")
	Data = root.get_node("Data")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var saved_lang: String = str(Loc.lang)
	_save.path = "user://_sc_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_strings, test_clean_name, test_collect, test_no_private_data, test_layout_fits, test_render_all,
		test_text_really_drawn, test_web_helpers, test_screen_card, test_screen_privacy,
		test_today_every_day, test_bad_saved_style,
	]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	Loc.lang = saved_lang
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d fail" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _fill_save() -> void:
	_save.d = _save._defaults()
	_save.d["nickname"] = "Bé Na"
	_save.d["class_code"] = "CLASSXYZ77"
	_save.d["teacher_pin"] = "PINSECRET4821"
	_save.d["class_nick"] = "KIDCLASSNICK"
	_save.d["proxy_url"] = "http://10.9.8.7:1234"
	_save.d["class_lesson"] = "pupil.private@mail.test"
	var ids: Array = []
	for ep in Data.episodes:
		ids.append(str(ep["id"]))
	for i in mini(9, ids.size()):
		_save.mark_done(ids[i], 1 + i % 3)
	var pd: Dictionary = _json("res://src/data/people.json")
	for p in (pd.get("people", []) as Array).slice(0, 3):
		for c in p.get("cards", []):
			if Data.codex.has(str(c)) and not _save.d["codex"].has(str(c)):
				_save.d["codex"].append(str(c))


func _json(path: String) -> Dictionary:
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return p if p is Dictionary else {}


func test_strings() -> Array:
	var e: Array = []
	var all: Dictionary = {}
	for f in ["share_card", "privacy_page"]:
		var d := _json("res://src/data/ui/%s.json" % f)
		if d.is_empty():
			e.append("cannot read %s.json" % f)
		for k in d:
			all[k] = d[k]
			if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
				e.append("empty text in %s" % k)
	for k in ["sc_btn", "sc_title", "sc_desc", "pv_btn", "pv_title", "pv_desc", "pv_draft", "pv_foot"]:
		if not all.has(k):
			e.append("missing menu/page key " + k)
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"((?:sc|pv)_[a-z_0-9]+)\"")
	var rx2 := RegEx.new()
	rx2.compile("\"((?:sc|pv)_[a-z_0-9]+)\"")
	for f in ["res://src/ui/share_card.gd", "res://src/ui/privacy_page.gd", "res://src/core/share_card_logic.gd"]:
		var src := FileAccess.get_file_as_string(f)
		for m in rx.search_all(src):
			if not all.has(m.get_string(1)) and not m.get_string(1).ends_with("_"):
				e.append("%s uses missing key %s" % [f, m.get_string(1)])
		for m in rx2.search_all(src):
			if not all.has(m.get_string(1)) and not m.get_string(1).ends_with("_") and not ["sc_style", "sc_hide_name"].has(m.get_string(1)):
				e.append("%s names missing key %s" % [f, m.get_string(1)])
	for s in SC.STYLES:
		if not all.has("sc_style_" + s):
			e.append("missing style name " + s)
	var PP: GDScript = load("res://src/ui/privacy_page.gd")
	for sec: Array in PP.SECTIONS:
		if not all.has(sec[0]):
			e.append("missing heading " + sec[0])
		for k in sec[1]:
			if not all.has(k):
				e.append("missing paragraph " + k)
	for k in ["rank_0", "rank_1", "rank_2", "rank_3", "rank_4"]:
		if Loc.t(k) == k:
			e.append("rank text missing " + k)
	return e


func test_clean_name() -> Array:
	var e: Array = []
	if SC.clean_name("  Bé Na ") != "Bé Na":
		e.append("trim")
	for bad in ["a@b.com", "0912345678", "https://x.y", "www.abc.vn"]:
		if SC.clean_name(bad) != "":
			e.append("accepted " + bad)
	if SC.clean_name("Nguyễn Văn An Khánh Hòa Bình Dương").length() > SC.NAME_MAX:
		e.append("name not cut")
	return e


func test_collect() -> Array:
	var e: Array = []
	_save.d = _save._defaults()
	var st: Dictionary = SC.collect()
	if st["name"] != Loc.t("sc_default_name"):
		e.append("default name expected, got %s" % st["name"])
	if int(st["done"]) != 0 or int(st["stars"]) != 0:
		e.append("empty save should give zeros")
	if int(st["total"]) < 30:
		e.append("total lessons %d" % int(st["total"]))
	_fill_save()
	st = SC.collect()
	if st["name"] != "Bé Na":
		e.append("nickname not used: %s" % st["name"])
	if int(st["done"]) != 9 or int(st["stars"]) < 9:
		e.append("progress %s" % str({"d": st["done"], "s": st["stars"]}))
	if (st["fav"] as Array).is_empty():
		e.append("no favourite figure although cards of three figures were unlocked")
	if (st["fav"] as Array).size() > 2:
		e.append("more than two favourites")
	if SC.collect(true)["name"] != Loc.t("sc_default_name"):
		e.append("hidden name not default")
	if SC.rank_key(0, 38) != "rank_0" or SC.rank_key(38, 38) != "rank_4" or SC.rank_key(8, 38) != "rank_2":
		e.append("rank thresholds")
	if SC.event_for_today().is_empty():
		e.append("no today event at all")
	return e


func _all_texts(st: Dictionary) -> Array:
	var out: Array = []
	for s in SC.STYLES:
		out.append_array(SC.texts(SC.build(st, s)))
	return out


func test_no_private_data() -> Array:
	var e: Array = []
	_fill_save()
	for lang in ["vi", "en"]:
		Loc.lang = lang
		for hidden in [false, true]:
			var st: Dictionary = SC.collect(hidden)
			var blob: String = "\n".join(_all_texts(st)) + "\n" + SC.caption(st)
			for sec in SECRETS:
				if sec in blob:
					e.append("private value %s on the card (%s)" % [sec, lang])
			if hidden and "Bé Na" in blob:
				e.append("nickname shown although hidden")
			if not hidden and "Bé Na" not in blob:
				e.append("nickname missing when allowed")
			if "@" in blob:
				e.append("an @ on the card")
		if "Bé Na" in SC.caption(SC.collect()):
			e.append("caption carries the name")
		var js = SC.share_js("QUJD", SC.caption(SC.collect()))
		for sec in SECRETS:
			if sec in js:
				e.append("private value in the share script")
	Loc.lang = "vi"
	return e


func test_layout_fits() -> Array:
	var e: Array = []
	_fill_save()
	for lang in ["vi", "en"]:
		Loc.lang = lang
		for s in SC.STYLES:
			var ops = SC.build(SC.collect(), s)
			for o: Dictionary in ops:
				if o["k"] == "text":
					var f: Font = SC._font(str(o["font"]))
					var w := f.get_string_size(str(o["s"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(o["size"])).x
					if w > SC.W - 160:
						e.append("%s/%s text too wide (%d): %s" % [lang, s, int(w), str(o["s"]).left(30)])
					if float(o["y"]) > SC.H - 40 or float(o["y"]) < 40:
						e.append("%s/%s text off the card: %s" % [lang, s, str(o["s"]).left(30)])
	Loc.lang = "vi"
	return e


func test_render_all() -> Array:
	var e: Array = []
	_fill_save()
	DirAccess.make_dir_recursive_absolute(OUT)
	for lang in ["vi", "en"]:
		Loc.lang = lang
		for s in SC.STYLES:
			var img: Image = SC.render(SC.build(SC.collect(), s))
			if img.get_width() != SC.W or img.get_height() != SC.H:
				e.append("size %s" % str(img.get_size()))
			if not SC.looks_drawn(img):
				e.append("%s/%s picture looks blank" % [lang, s])
			var p = SC.save_png(img, OUT, "card_%s_%s.png" % [s, lang])
			if p == "" or not FileAccess.file_exists(p):
				e.append("png not saved %s/%s" % [lang, s])
				continue
			var back := Image.load_from_file(p)
			if back == null or back.get_width() != SC.W or back.get_height() != SC.H:
				e.append("saved png has wrong size")
			if FileAccess.get_file_as_bytes(p).size() < 8000:
				e.append("png suspiciously small %s/%s" % [lang, s])
	Loc.lang = "vi"
	if SC.save_png(null, OUT) != "":
		e.append("null image saved")
	return e


## The glyph path really draws: the same card without its text must differ in many pixels.
func test_text_really_drawn() -> Array:
	var e: Array = []
	_fill_save()
	var ops = SC.build(SC.collect(), "achieve")
	var no_text: Array = ops.filter(func(o): return o["k"] != "text")
	var a: Image = SC.render(ops)
	var b: Image = SC.render(no_text)
	var diff := 0
	for y in range(0, SC.H, 2):
		for x in range(0, SC.W, 2):
			if a.get_pixel(x, y) != b.get_pixel(x, y):
				diff += 1
	if diff < 3000:
		e.append("text barely changes the picture (%d px)" % diff)
	return e


func test_web_helpers() -> Array:
	var e: Array = []
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	if SC.web_download(img):
		e.append("download claimed success off the web")
	if SC.web_share_file(img, "x") != "":
		e.append("share claimed success off the web")
	var js = SC.share_js("QUJD", "hello \"quoted\"")
	for needle in ["navigator.canShare", "navigator.share", "typeof File", "catch"]:
		if needle not in js:
			e.append("share script lacks " + needle)
	if js.count("(") != js.count(")") or js.count("{") != js.count("}"):
		e.append("share script brackets unbalanced")
	if not SC.link().begins_with("http"):
		e.append("link")
	SC.copy("test")   # must not error whatever the platform
	return e


func _open(path: String, a: Dictionary, size: Vector2i) -> Control:
	root.size = size
	var scr: GDScript = load(path)
	var n: Control = scr.new()
	n.set("args", a)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func test_screen_card() -> Array:
	var e: Array = []
	_fill_save()
	for lang in ["vi", "en"]:
		Loc.lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open("res://src/ui/share_card.gd", {"out_dir": OUT}, size)
			if n.img == null or n.img.get_width() != SC.W:
				e.append("no card image at %s %s" % [str(size), lang])
			elif not SC.looks_drawn(n.img):
				e.append("card blank at %s" % str(size))
			if not bool(n.call("_buttons_ok")):
				e.append("a button is smaller than 56 px at %s" % str(size))
			var view: TextureRect = n._view
			if view.texture == null or view.size.y < 150:
				e.append("preview has no room at %s: %s" % [str(size), str(view.size)])
			for s in SC.STYLES:
				n.set_style(s)
				if n.style != s or n.img == null:
					e.append("style %s failed" % s)
			var p: String = n.do_save()
			if p == "" or not FileAccess.file_exists(p):
				e.append("do_save gave no file: %s" % p)
			if n.do_share() == "":
				e.append("do_share did nothing")
			n.do_copy()
			n.toggle_name()
			if not SC.hide_name():
				e.append("toggle_name did not hide")
			n.toggle_name()
			n.queue_free()
			await process_frame
	Loc.lang = "vi"
	if str(_save.get_v("sc_style", "")) == "":
		e.append("sc_style not saved")
	# empty save must also open
	_save.d = _save._defaults()
	var n2: Control = await _open("res://src/ui/share_card.gd", {"style": "today", "out_dir": OUT}, Vector2i(844, 390))
	if n2.img == null:
		e.append("empty save: no card")
	n2.queue_free()
	await process_frame
	return e


func test_screen_privacy() -> Array:
	var e: Array = []
	_fill_save()
	for lang in ["vi", "en"]:
		Loc.lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open("res://src/ui/privacy_page.gd", {}, size)
			if not bool(n.call("_buttons_ok")):
				e.append("a button is smaller than 56 px at %s" % str(size))
			var labels := n.find_children("*", "Label", true, false)
			if labels.size() < 15:
				e.append("page has too few texts: %d" % labels.size()) 
			var blob := ""
			for l in labels:
				blob += (l as Label).text + "\n"
			if "Bé Na" in blob or "PINSECRET4821" in blob:
				e.append("page shows private values")
			if (n.get_script() as GDScript).source_code.find("Fx.goto(\"parent\")") < 0:
				e.append("no link to the parent area")
			n.queue_free()
			await process_frame
	Loc.lang = "vi"
	return e


## The "today" style must draw on every day of a normal and a leap year (dates injected, no clock needed).
func test_today_every_day() -> Array:
	var e: Array = []
	_fill_save()
	Loc.lang = "vi"
	var st: Dictionary = SC.collect(false)
	var with_event := 0
	for y in [2026, 2028]:
		for m in range(1, 13):
			for d in range(1, Today_days(m, y) + 1):
				var ev: Dictionary = SC.event_for_date(d, m, y)
				if not ev.is_empty():
					with_event += 1
					for k in ["y", "m", "d", "title", "text"]:
						if not ev.has(k):
							e.append("event for %d/%d/%d lacks %s" % [d, m, y, k])
				st["event"] = ev
				var ops: Array = SC.build(st, "today")
				if ops.is_empty():
					e.append("no ops for %d/%d/%d" % [d, m, y])
	if with_event < 700:
		e.append("fallback to the next event is not working (%d days with an event)" % with_event)
	# an event shaped like a day row (the old bug) must degrade to the 'none' text instead of erroring
	st["event"] = {"days": 3, "d": 1, "m": 1, "events": []}
	if SC.build(st, "today").is_empty():
		e.append("malformed event not survived")
	return e


func Today_days(m: int, y: int) -> int:
	if m == 2:
		return 29 if (y % 4 == 0 and y % 100 != 0) or y % 400 == 0 else 28
	return 30 if m in [4, 6, 9, 11] else 31


## A junk saved style must not break the screen.
func test_bad_saved_style() -> Array:
	var e: Array = []
	_fill_save()
	for bad in ["nope", 7, "", null]:
		_save.d["sc_style"] = bad
		var n: Control = await _open("res://src/ui/share_card.gd", {"out_dir": OUT}, Vector2i(844, 390))
		if n.img == null or n.img.is_empty() or not SC.STYLES.has(n.style):
			e.append("screen broken by saved style %s" % str(bad))
		n.queue_free()
		await process_frame
	_save.d["sc_style"] = "today"
	var n2: Control = await _open("res://src/ui/share_card.gd", {"out_dir": OUT}, Vector2i(844, 390))
	if n2.img == null or n2.style != "today":
		e.append("saved today style does not open")
	n2.queue_free()
	await process_frame
	return e
