extends SceneTree
## Headless tests for "Lam truyen tranh" (src/core/comic_logic.gd, src/data/comic_maker.json, src/ui/comic_maker.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/comic_maker_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used); pictures go to user://_cm_tests/.

var CM: GDScript = null
var SC: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var Loc: Node
var Data: Node
const OUT := "user://_cm_tests"


func _initialize() -> void:
	await process_frame
	CM = load("res://src/core/comic_logic.gd")
	SC = load("res://src/core/share_card_logic.gd")
	_save = root.get_node("Save")
	Loc = root.get_node("Loc")
	Data = root.get_node("Data")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var saved_lang: String = str(Loc.lang)
	_save.path = "user://_cm_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_strings, test_data, test_filter, test_panels, test_chars, test_bubbles, test_normalize, test_fuzz,
		test_saves, test_render_sizes, test_render_content, test_no_private_text, test_screens, test_screen_flow,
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


func _fresh() -> void:
	_save.d = _save._defaults()
	Loc.lang = "vi"


## A comic with some content: two characters and two bubbles in panel 0.
func _sample() -> Dictionary:
	var c: Dictionary = CM.new_comic(3)
	CM.put_char(c, 0, 4, "ngo_quyen")
	CM.put_char(c, 0, 1, "ly_thuong_kiet")
	CM.add_bubble(c, 0)
	CM.set_bubble_phrase(c, 0, 0, "ph_bach_dang")
	CM.add_bubble(c, 0)
	CM.cycle_speaker(c, 0, 1)
	CM.set_bubble_text(c, 0, 1, "Minh viet truyen nay!")
	CM.set_title(c, "Truyen cua em")
	return c


func test_strings() -> Array:
	var e: Array = []
	for k in ["cmk_title", "cmk_btn", "cmk_desc", "cmk_watermark", "cmk_caption", "cmk_default_title", "cmk_err_unsafe", "cmk_save_pic", "cmk_share", "cmk_keep"]:
		for l in ["vi", "en"]:
			Loc.lang = l
			if Loc.t(k) == k or Loc.t(k) == "":
				e.append("%s missing in %s" % [k, l])
	for s in 6:
		for l in ["vi", "en"]:
			Loc.lang = l
			if Loc.t(CM.slot_name_key(s)) == CM.slot_name_key(s):
				e.append("slot name %d missing in %s" % [s, l])
	for kind in ["quote", "fact", "legend", "fiction", "fun"]:
		if Loc.t("cmk_kind_" + kind) == "cmk_kind_" + kind:
			e.append("kind label missing: " + kind)
	Loc.lang = "vi"
	return e


func test_data() -> Array:
	var e: Array = []
	var d: Dictionary = CM.data()
	if not bool(d.get("check", false)):
		e.append("the data must be marked check:true")
	# scenes
	var ids := {}
	for s: Dictionary in CM.scenes(false):
		if not CM.tex_exists(str(s["id"])):
			e.append("scene art missing: %s" % s["id"])
		if ids.has(s["id"]):
			e.append("duplicate scene %s" % s["id"])
		ids[s["id"]] = true
		for l in ["vi", "en"]:
			if str((s["name"] as Dictionary).get(l, "")) == "":
				e.append("scene %s has no %s name" % [s["id"], l])
	for s: Dictionary in d["scenes"]:
		if not CM.tex_exists(str(s["id"])):
			e.append("generic scene art missing: %s" % s["id"])
	if CM.scenes(true).size() < 7:
		e.append("a new player must have at least the 7 generic scenes")
	if CM.scenes(false).size() < CM.scenes(true).size():
		e.append("unlocked scenes must be a subset")
	# characters
	var cids := {}
	for c: Dictionary in CM.chars():
		if not CM.tex_exists(str(c["tex"])):
			e.append("portrait missing: %s" % c["tex"])
		if cids.has(c["id"]):
			e.append("duplicate character %s" % c["id"])
		cids[c["id"]] = true
		if not ["true", "legend", "fiction"].has(str(c["kind"])):
			e.append("character %s has a bad kind" % c["id"])
		for l in ["vi", "en"]:
			if str((c["name"] as Dictionary).get(l, "")) == "":
				e.append("character %s has no %s name" % [c["id"], l])
	if CM.chars().size() < 20:
		e.append("expected at least 20 characters")
	# sample lines
	var ph: Array = CM.phrases()
	if ph.size() < 30:
		e.append("need at least 30 sample lines, have %d" % ph.size())
	var seen := {}
	for p: Dictionary in ph:
		var id := str(p["id"])
		if seen.has(id):
			e.append("duplicate phrase id " + id)
		seen[id] = true
		for l in ["vi", "en"]:
			var t := str(p.get(l, ""))
			if t == "":
				e.append("phrase %s has no %s text" % [id, l])
			if t.length() > CM.MAX_PHRASE:
				e.append("phrase %s %s text is too long (%d)" % [id, l, t.length()])
			if not CM.is_safe(t):
				e.append("phrase %s %s text is not safe" % [id, l])
			if str((p["era"] as Dictionary).get(l, "")) == "":
				e.append("phrase %s has no %s era" % [id, l])
		if not ["quote", "fact", "legend", "fiction", "fun"].has(str(p["kind"])):
			e.append("phrase %s has a bad kind" % id)
		var who: Array = p["who"]
		if who.is_empty():
			e.append("phrase %s has no character or period" % id)
		for w in who:
			if str(w) != "any" and CM.char_by(str(w)).is_empty():
				e.append("phrase %s names an unknown character %s" % [id, w])
	var with_char := 0
	for p: Dictionary in ph:
		if not (p["who"] as Array).has("any"):
			with_char += 1
	if with_char < 20:
		e.append("most lines should belong to a character (%d)" % with_char)
	# the well-known lines are there
	var all_vi := ""
	for p: Dictionary in ph:
		all_vi += str(p["vi"]) + "\n"
	for need in ["Nam quốc sơn hà Nam đế cư", "Việc nhân nghĩa cốt ở yên dân"]:
		if not need in all_vi:
			e.append("missing line: " + need)
	# suggestions put a character's own lines first
	var sug: Array = CM.suggested(["ngo_quyen"])
	if (sug[0] as Dictionary)["id"] != "ph_bach_dang":
		e.append("a character's own line should come first")
	if sug.size() != ph.size():
		e.append("suggested() must keep every line")
	return e


func test_filter() -> Array:
	var e: Array = []
	var bad := ["gửi mail a@b.c", "vào http://x.y", "HTTPS://abc", "xem www.abc.vn", "gọi 0912345678", "mã 123456", "0912 345 678", "091.234.5678", "091-234-5678", "ftp://x"]
	for s in bad:
		if CM.is_safe(s):
			e.append("should be refused: %s" % s)
		if CM.clean(s) != "":
			e.append("clean() should give empty for: %s" % s)
	var good := ["Năm 1010 dời đô", "Năm 938", "Xin chào!", "12345 là 5 số", "Ba lần 1258, 1285, 1288", "Nam quốc sơn hà Nam đế cư."]
	for s in good:
		if not CM.is_safe(s):
			e.append("should be allowed: %s" % s)
	var long_text := "a".repeat(200)
	if CM.tidy(long_text).length() != CM.MAX_TEXT:
		e.append("tidy must cut to %d" % CM.MAX_TEXT)
	if CM.tidy("a\n\tb   c") != "a b c":
		e.append("tidy should collapse spaces: '%s'" % CM.tidy("a\n\tb   c"))
	# a comic written through the model cannot hold unsafe text
	var c: Dictionary = CM.new_comic(1)
	CM.add_bubble(c, 0)
	if CM.set_bubble_text(c, 0, 0, "mail me a@b.c") != "unsafe":
		e.append("set_bubble_text must refuse '@'")
	if CM.set_bubble_text(c, 0, 0, "Xin chao") != "":
		e.append("set_bubble_text should accept plain text")
	if CM.set_bubble_text(c, 0, 0, "gọi 0912345678") != "unsafe" or str(c["panels"][0]["bubbles"][0]["text"]) != "Xin chao":
		e.append("a refused text must leave the old one")
	if CM.set_bubble_text(c, 0, 0, "b".repeat(100)) != "" or str(c["panels"][0]["bubbles"][0]["text"]).length() != CM.MAX_TEXT:
		e.append("typed text is cut to 60")
	if CM.set_title(c, "x@y.z") or CM.set_title(c, "www.abc"):
		e.append("title must be filtered too")
	if not CM.set_title(c, "c".repeat(60)) or str(c["title"]).length() != CM.MAX_TITLE:
		e.append("title is cut to %d" % CM.MAX_TITLE)
	return e


func test_panels() -> Array:
	var e: Array = []
	var c: Dictionary = CM.new_comic(3)
	if CM.panel_count(c) != 3:
		e.append("new comic should have 3 panels")
	if not CM.add_panel(c) or CM.panel_count(c) != 4:
		e.append("add to 4 failed")
	if CM.add_panel(c) or CM.panel_count(c) != 4:
		e.append("a 5th panel must be refused")
	CM.set_scene(c, 0, "s1_dai_la")
	CM.set_scene(c, 1, "s2_meet")
	CM.set_scene(c, 2, "s3_stakes")
	CM.set_scene(c, 3, "s4_tide")
	if CM.move_panel(c, 1, 1) != 2 or str(c["panels"][2]["scene"]) != "s2_meet" or str(c["panels"][1]["scene"]) != "s3_stakes":
		e.append("move later failed")
	if CM.move_panel(c, 2, -1) != 1 or str(c["panels"][1]["scene"]) != "s2_meet":
		e.append("move earlier failed")
	if CM.move_panel(c, 0, -1) != -1 or CM.move_panel(c, 3, 1) != -1:
		e.append("moving past the ends must be refused")
	if not CM.remove_panel(c, 0) or str(c["panels"][0]["scene"]) != "s2_meet":
		e.append("remove failed")
	CM.remove_panel(c, 0)
	CM.remove_panel(c, 0)
	if CM.remove_panel(c, 0) or CM.panel_count(c) != 1:
		e.append("the last panel must stay")
	if CM.set_scene(c, 0, "no_such_scene") or CM.set_scene(c, 5, "bg_hub"):
		e.append("unknown scene or panel must be refused")
	return e


func test_chars() -> Array:
	var e: Array = []
	var c: Dictionary = CM.new_comic(1)
	if CM.put_char(c, 0, 4, "ngo_quyen") != "" or CM.put_char(c, 0, 1, "le_hoan") != "":
		e.append("two characters should fit")
	if CM.put_char(c, 0, 0, "ly_cong_uan") != "full":
		e.append("a third character must be refused")
	if CM.put_char(c, 0, 9, "ngo_quyen") != "bad" or CM.put_char(c, 0, 0, "nobody") != "bad":
		e.append("bad slot or character")
	# swapping: move ngo_quyen onto le_hoan's slot
	if CM.put_char(c, 0, 1, "ngo_quyen") != "":
		e.append("moving failed")
	var p: Dictionary = CM.panel(c, 0)
	if int(p["chars"][0]["slot"]) != 1 or int(p["chars"][1]["slot"]) != 4:
		e.append("characters should swap places: %s" % str(p["chars"]))
	# replacing an occupied slot with a new character
	if CM.put_char(c, 0, 4, "ly_cong_uan") != "" or CM.char_index(p, "le_hoan") >= 0 or (p["chars"] as Array).size() != 2:
		e.append("replace failed: %s" % str(p["chars"]))
	CM.add_bubble(c, 0)
	CM.cycle_speaker(c, 0, 0)
	CM.cycle_speaker(c, 0, 0)
	var who := str(p["bubbles"][0]["who"])
	CM.remove_char(c, 0, int(p["chars"][CM.char_index(p, who)]["slot"]))
	if str(p["bubbles"][0]["who"]) != "":
		e.append("a bubble of a removed character should go to the narrator")
	if CM.remove_char(c, 0, 5):
		e.append("removing an empty slot must fail")
	return e


func test_bubbles() -> Array:
	var e: Array = []
	var c: Dictionary = CM.new_comic(1)
	if CM.add_bubble(c, 0) != 0 or CM.add_bubble(c, 0) != 1 or CM.add_bubble(c, 0) != -1:
		e.append("two bubbles at most")
	if CM.set_bubble_phrase(c, 0, 0, "ph_nam_quoc") != true or CM.set_bubble_phrase(c, 0, 0, "zzz"):
		e.append("phrase picking")
	var b: Dictionary = CM.panel(c, 0)["bubbles"][0]
	Loc.lang = "vi"
	if CM.bubble_text(b) != "Nam quốc sơn hà Nam đế cư.":
		e.append("vi bubble text: %s" % CM.bubble_text(b))
	Loc.lang = "en"
	if not CM.bubble_text(b).begins_with("The mountains and rivers"):
		e.append("en bubble text: %s" % CM.bubble_text(b))
	Loc.lang = "vi"
	if CM.bubble_text(b, "en") == CM.bubble_text(b, "vi"):
		e.append("explicit language ignored")
	CM.set_bubble_text(c, 0, 0, "tự gõ")
	if str(b["ph"]) != "" or CM.bubble_text(b) != "tự gõ":
		e.append("typing should replace a sample line")
	if CM.cycle_speaker(c, 0, 0) != "":
		e.append("with no characters the speaker stays the narrator")
	CM.put_char(c, 0, 3, "minh")
	if CM.cycle_speaker(c, 0, 0) != "minh" or CM.cycle_speaker(c, 0, 0) != "":
		e.append("speaker cycle")
	if not CM.remove_bubble(c, 0, 0) or CM.remove_bubble(c, 0, 5):
		e.append("remove bubble")
	return e


func test_normalize() -> Array:
	var e: Array = []
	for junk in [null, 5, "x", [], {}, {"panels": 3}, {"panels": [1, 2]}]:
		var n: Dictionary = CM.normalize(junk)
		if CM.panel_count(n) < 1:
			e.append("normalize must always give a panel: %s" % str(junk))
	var raw := {"title": "a@b.c", "panels": [
		{"scene": "nope", "chars": [{"id": "ngo_quyen", "slot": 2.0}, {"id": "ngo_quyen", "slot": 3}, {"id": "x", "slot": 1}, {"id": "le_hoan", "slot": 2}, {"id": "minh", "slot": 4}, {"id": "ong_su", "slot": 5}],
		"bubbles": [{"who": "ghost", "text": "mail a@b.c", "ph": ""}, {"who": "ngo_quyen", "text": "ok", "ph": "zzz"}, {"who": "", "text": "third", "ph": ""}]},
		{}, {}, {}, {}, {}]}
	var n: Dictionary = CM.normalize(raw)
	if CM.panel_count(n) != CM.MAX_PANELS:
		e.append("panels must be capped at %d: %d" % [CM.MAX_PANELS, CM.panel_count(n)])
	if str(n["title"]) != "":
		e.append("unsafe title must be dropped")
	var p: Dictionary = n["panels"][0]
	if str(p["scene"]) != "bg_hub":
		e.append("unknown scene must fall back")
	if (p["chars"] as Array).size() != 2 or int(p["chars"][0]["slot"]) != 2 or str(p["chars"][1]["id"]) != "minh":
		e.append("characters not cleaned: %s" % str(p["chars"]))
	if (p["bubbles"] as Array).size() != 2 or str(p["bubbles"][0]["text"]) != "" or str(p["bubbles"][0]["who"]) != "":
		e.append("bubbles not cleaned: %s" % str(p["bubbles"]))
	# JSON round trip (the save file turns ints into floats)
	var c := _sample()
	var back: Dictionary = CM.normalize(JSON.parse_string(JSON.stringify(c)))
	if JSON.stringify(back) != JSON.stringify(c):
		e.append("a comic must survive the save file")
	return e


## Random edits never break the rules.
func test_fuzz() -> Array:
	var e: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var cids: Array = []
	for c: Dictionary in CM.chars():
		cids.append(str(c["id"]))
	var pids: Array = []
	for p: Dictionary in CM.phrases():
		pids.append(str(p["id"]))
	var scenes: Array = CM.scenes(false)
	var words := ["Xin chào", "a@b", "0123456789", "Năm 938", "x".repeat(90), "www.a.b", ""]
	for run in 300:
		var c: Dictionary = CM.new_comic(rng.randi_range(1, 4))
		for step in 40:
			var i := rng.randi_range(0, CM.panel_count(c) - 1)
			match rng.randi_range(0, 9):
				0: CM.add_panel(c)
				1: CM.remove_panel(c, i)
				2: CM.move_panel(c, i, rng.randi_range(-1, 1))
				3: CM.set_scene(c, i, str(scenes[rng.randi() % scenes.size()]["id"]))
				4: CM.put_char(c, i, rng.randi_range(0, 6), cids[rng.randi() % cids.size()])
				5: CM.remove_char(c, i, rng.randi_range(0, 5))
				6: CM.add_bubble(c, i)
				7: CM.set_bubble_text(c, i, rng.randi_range(0, 2), words[rng.randi() % words.size()])
				8: CM.set_bubble_phrase(c, i, rng.randi_range(0, 2), pids[rng.randi() % pids.size()])
				_: CM.cycle_speaker(c, i, rng.randi_range(0, 2))
		var n: int = CM.panel_count(c)
		if n < 1 or n > CM.MAX_PANELS:
			e.append("run %d: %d panels" % [run, n])
			break
		for p: Dictionary in c["panels"]:
			if (p["chars"] as Array).size() > CM.MAX_CHARS or (p["bubbles"] as Array).size() > CM.MAX_BUBBLES:
				e.append("run %d: too many characters or bubbles" % run)
			var slots := {}
			for ch: Dictionary in p["chars"]:
				if slots.has(ch["slot"]):
					e.append("run %d: two characters in one slot" % run)
				slots[ch["slot"]] = true
			for b: Dictionary in p["bubbles"]:
				if not CM.is_safe(str(b["text"])) or str(b["text"]).length() > CM.MAX_TEXT:
					e.append("run %d: bad bubble text" % run)
				if str(b["who"]) != "" and CM.char_index(p, str(b["who"])) < 0:
					e.append("run %d: speaker not in the panel" % run)
		if JSON.stringify(CM.normalize(c)) != JSON.stringify(c):
			e.append("run %d: model is not normalized" % run)
		if not e.is_empty():
			break
	return e


func test_saves() -> Array:
	var e: Array = []
	_fresh()
	if not CM.load_draft().is_empty():
		e.append("no draft at the start")
	var c := _sample()
	CM.save_draft(c)
	if JSON.stringify(CM.load_draft()) != JSON.stringify(c):
		e.append("draft round trip")
	CM.clear_draft()
	if not CM.load_draft().is_empty():
		e.append("clear draft")
	if CM.keep(CM.new_comic(2)) != "empty":
		e.append("an empty comic must not be kept")
	for k in 5:
		var d := _sample()
		d["title"] = "T%d" % k
		d["sid"] = ""
		if CM.keep(d) != "":
			e.append("keep %d failed" % k)
		# sids are made from the clock: make them differ in the test
		var l: Array = _save.get_v("cm_saved", [])
		(l[0] as Dictionary)["sid"] = "sid%d" % k
		_save.set_v("cm_saved", l)
	if CM.saved_list().size() != 5 or str(CM.saved_list()[0]["title"]) != "T4":
		e.append("five kept, newest first")
	if CM.keep(_sample()) != "full" or CM.saved_list().size() != 5:
		e.append("a sixth must be refused")
	var upd: Dictionary = CM.saved_list()[2]
	upd["title"] = "Changed"
	if CM.keep(upd) != "" or CM.saved_list().size() != 5 or str(CM.saved_list()[2]["title"]) != "Changed":
		e.append("keeping a kept comic updates it")
	if not CM.delete_saved(0) or CM.saved_list().size() != 4 or CM.delete_saved(9):
		e.append("delete")
	if CM.keep(_sample()) != "" or CM.saved_list().size() != 5:
		e.append("keep after delete")
	# a damaged save never crashes
	_save.set_v("cm_saved", [1, "x", {"panels": "no"}, null, {}, {}, {}])
	if CM.saved_list().size() > 5 or CM.saved_list().is_empty():
		e.append("damaged save list")
	_save.set_v("cm_draft", 5)
	if not CM.load_draft().is_empty():
		e.append("damaged draft")
	_fresh()
	return e


func test_render_sizes() -> Array:
	var e: Array = []
	DirAccess.make_dir_recursive_absolute(OUT)
	for n in [1, 3, 4]:
		var c: Dictionary = _sample() if n == 3 else CM.new_comic(n)
		if n == 4:
			c = _sample()
			CM.add_panel(c)
			CM.set_scene(c, 3, "s5_victory")
		var img: Image = CM.render(c)
		var want: Vector2i = CM.export_size(CM.panel_count(c))
		if img == null or img.get_size() != want:
			e.append("%d panels: size %s, want %s" % [n, str(img.get_size()) if img else "null", str(want)])
			continue
		if not SC.looks_drawn(img, 0.2):
			e.append("%d panels: the picture looks blank" % n)
		var path: String = CM.save_png(img, OUT, "t%d.png" % n)
		if path == "" or not FileAccess.file_exists(path):
			e.append("%d panels: PNG not written" % n)
			continue
		var back := Image.load_from_file(ProjectSettings.globalize_path(path))
		if back == null or back.get_size() != want:
			e.append("%d panels: PNG reloads at the wrong size" % n)
		if FileAccess.get_file_as_bytes(path).size() < 20000:
			e.append("%d panels: PNG is suspiciously small" % n)
	if CM.export_size(1).x != 1080 or CM.export_size(4).y <= CM.export_size(3).y:
		e.append("export size rule")
	if CM.save_png(null, OUT) != "":
		e.append("saving no picture must fail softly")
	return e


func _diff(a: Image, b: Image, r: Rect2i) -> int:
	var n := 0
	for y in range(r.position.y, r.end.y, 3):
		for x in range(r.position.x, r.end.x, 3):
			if a.get_pixel(x, y) != b.get_pixel(x, y):
				n += 1
	return n


func test_render_content() -> Array:
	var e: Array = []
	var c: Dictionary = CM.new_comic(2)
	CM.set_scene(c, 0, "s1_dai_la")
	CM.set_scene(c, 1, "bg_arena")
	var base: Image = CM.render(c)
	var o: Vector2 = CM.panel_origin(0)
	var r0 := Rect2i(Vector2i(o), Vector2i(CM.PW, CM.PH))
	# the scene picture is really in the panel (not flat paper, and different from the second panel's)
	var o1: Vector2 = CM.panel_origin(1)
	if _diff(base, base, r0) != 0:
		e.append("diff self")
	var colours := {}
	for y in range(r0.position.y, r0.end.y, 17):
		for x in range(r0.position.x, r0.end.x, 17):
			colours[base.get_pixel(x, y).to_html()] = true
	if colours.size() < 40:
		e.append("panel 1 does not show the scene picture (%d colours)" % colours.size())
	# a character changes the portrait area
	var c2: Dictionary = c.duplicate(true)
	CM.put_char(c2, 0, 4, "ngo_quyen")
	var with_char: Image = CM.render(c2)
	var sr: Rect2 = CM.slot_rect(4)
	var area := Rect2i(Vector2i(o + sr.position), Vector2i(sr.size))
	if _diff(base, with_char, area) < 200:
		e.append("the portrait is not drawn")
	if _diff(base, with_char, Rect2i(Vector2i(o1), Vector2i(CM.PW, CM.PH))) != 0:
		e.append("a character in panel 1 changed panel 2")
	# a bubble changes the top of the panel and real glyphs are drawn
	var c3: Dictionary = c.duplicate(true)
	CM.add_bubble(c3, 0)
	CM.set_bubble_text(c3, 0, 0, "Xin chào các bạn!")
	var with_b: Image = CM.render(c3)
	var top := Rect2i(Vector2i(o) + Vector2i(28, 26), Vector2i(560, 100))
	if _diff(base, with_b, top) < 150:
		e.append("the bubble is not drawn")
	# the watermark and the title sit outside the panels
	var foot := Rect2i(Vector2i(300, CM.export_size(2).y - 80), Vector2i(480, 60))
	var plain := Image.create(base.get_width(), base.get_height(), false, Image.FORMAT_RGBA8)
	plain.fill(CM.PAPER)
	if _diff(base, plain, foot) < 40:
		e.append("the watermark is not drawn")
	var texts: Array = CM.texts(c)
	if not texts.has(Loc.t("cmk_watermark")):
		e.append("watermark text missing")
	# the language changes the sample lines
	var c4: Dictionary = CM.new_comic(1)
	CM.add_bubble(c4, 0)
	CM.set_bubble_phrase(c4, 0, 0, "ph_yen_dan")
	var tv: Array = CM.texts(c4, "vi")
	var te: Array = CM.texts(c4, "en")
	if tv == te:
		e.append("vi and en pictures should have different words")
	return e


func test_no_private_text() -> Array:
	var e: Array = []
	var c: Dictionary = CM.new_comic(2)
	CM.add_bubble(c, 0)
	CM.add_bubble(c, 0)
	# bypass the model on purpose: even a damaged comic must not put private text on the picture
	c["panels"][0]["bubbles"][0]["text"] = "mail a@b.com"
	c["panels"][0]["bubbles"][1]["text"] = "goi 0912345678 nhe"
	c["title"] = "www.secret.vn"
	var all := "\n".join(CM.texts(c))
	for bad in ["@", "http", "www.", "0912345678", "secret"]:
		if bad in all:
			e.append("private text on the picture: " + bad)
	_save.d = _save._defaults()
	_save.d["nickname"] = "NICKSECRET"
	_save.d["class_code"] = "CLASSSECRET"
	if "SECRET" in "\n".join(CM.texts(_sample())):
		e.append("the picture must never carry the nickname or class code")
	_fresh()
	return e


func _open(args: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	root.size = size
	var scr: GDScript = load("res://src/ui/comic_maker.gd")
	var n: Control = scr.new()
	n.set("args", args)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func _buttons(n: Control, size: Vector2i, where: String) -> Array:
	var e: Array = []
	await process_frame
	if not bool(n.call("_buttons_ok")):
		e.append("a button is smaller than 56 px (%s, %s)" % [where, str(size)])
	return e


func test_screens() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			_fresh()
			Loc.lang = lang
			var tag := "%s %s" % [lang, str(size)]
			var n: Control = await _open({"out_dir": OUT}, size)
			e.append_array(await _buttons(n, size, "home " + tag))
			n.call("open_comic", _sample())
			await process_frame
			for t in ["scene", "chars", "words", "panel"]:
				n.call("set_tab", t)
				await process_frame
				await process_frame
				e.append_array(await _buttons(n, size, "%s tab %s" % [tag, t]))
				# nothing may fall off the screen horizontally
				# (the game lays out in a fixed 1280x720 space that is scaled to the window)
				var vs: Vector2 = n.size
				var st: Control = n.get("_stage")
				if st == null or st.get_global_rect().end.x > vs.x + 1.0 or st.size.x < 200.0:
					e.append("stage not visible in %s" % tag)
				else:
					# the page-number row under the stage and the scrolled tab body must stay on screen
					var nl: Control = n.get("_nav_label")
					var tb: Control = n.get("_tab_body")
					if nl == null or nl.get_global_rect().end.y > vs.y - 8.0:
						e.append("page row falls off the screen in %s" % tag)
					if tb == null or tb.get_parent().get_global_rect().end.y > vs.y or tb.get_parent().size.y < 110.0:
						e.append("tab body too short or off screen in %s (%s)" % [tag, str(tb.get_parent().size) if tb else "null"])
			n.call("open_picker", 0)
			await process_frame
			n.call("set_tab", "words")
			e.append_array(await _buttons(n, size, "picker " + tag))
			n.call("open_preview")
			await process_frame
			await process_frame
			e.append_array(await _buttons(n, size, "preview " + tag))
			if n.get("mode") != "preview":
				e.append("preview did not open (%s)" % tag)
			n.queue_free()
			await process_frame
	_fresh()
	return e


func test_screen_flow() -> Array:
	var e: Array = []
	_fresh()
	var n: Control = await _open({"out_dir": OUT})
	# home: new comic
	n.call("_on_new")
	await process_frame
	if n.get("mode") != "edit" or CM.panel_count(n.get("comic")) != 3:
		e.append("new comic did not start the editor")
	var c: Dictionary = n.get("comic")
	# scene
	n.call("pick_scene", "s2_meet")
	if str(CM.panel(c, 0)["scene"]) != "s2_meet":
		e.append("pick_scene")
	# characters: two fit, the third is refused with a message
	n.call("set_tab", "chars")
	n.call("select_slot", 3)
	n.call("pick_char", "ngo_quyen")
	n.call("select_slot", 5)
	n.call("pick_char", "le_hoan")
	n.call("select_slot", 1)
	n.call("pick_char", "minh")
	if (CM.panel(c, 0)["chars"] as Array).size() != 2:
		e.append("third character should be refused")
	if str(n.get("last_msg")) != Loc.t("cmk_err_full"):
		e.append("no message about the full panel: %s" % str(n.get("last_msg")))
	n.call("select_slot", 5)
	n.call("remove_slot")
	if (CM.panel(c, 0)["chars"] as Array).size() != 1:
		e.append("remove_slot")
	# words
	n.call("set_tab", "words")
	n.call("add_bubble")
	await process_frame
	n.call("open_picker", 0)
	n.call("pick_phrase", "ph_bach_dang")
	if str(CM.panel(c, 0)["bubbles"][0]["ph"]) != "ph_bach_dang":
		e.append("pick_phrase")
	n.call("add_bubble")
	await process_frame
	var le := n.find_children("*", "LineEdit", true, false)
	if le.is_empty():
		e.append("no text box for typing")
	else:
		(le[0] as LineEdit).text = "ghi a@b.c"
		(le[0] as LineEdit).text_changed.emit("ghi a@b.c")
		if (le[0] as LineEdit).text != "" or str(n.get("last_msg")) != Loc.t("cmk_err_unsafe"):
			e.append("unsafe typing must be reverted with a message")
		(le[0] as LineEdit).text = "Xin chào"
		(le[0] as LineEdit).text_changed.emit("Xin chào")
		if str(CM.panel(c, 0)["bubbles"][1]["text"]) != "Xin chào":
			e.append("typing did not reach the model")
	# panels
	n.call("set_tab", "panel")
	n.call("add_panel")
	if CM.panel_count(c) != 4 or int(n.get("pi")) != 3:
		e.append("add_panel")
	n.call("add_panel")
	if str(n.get("last_msg")) != Loc.t("cmk_err_max_panels") % CM.MAX_PANELS:
		e.append("max panels message")
	n.call("move_panel", -1)
	if int(n.get("pi")) != 2:
		e.append("move_panel")
	# the draft is saved on every change
	if CM.load_draft().is_empty() or CM.panel_count(CM.load_draft()) != 4:
		e.append("draft not saved")
	# preview -> save picture, share, keep
	n.call("open_preview")
	await process_frame
	var p: String = n.call("do_save")
	if p == "" or not FileAccess.file_exists(p):
		e.append("do_save wrote nothing: '%s'" % p)
	else:
		var img := Image.load_from_file(p)
		if img == null or img.get_size() != CM.export_size(4):
			e.append("saved picture has the wrong size")
	var sh: String = n.call("do_share")
	if sh != "saved":
		e.append("do_share off the web should save: '%s'" % sh)
	if n.call("do_keep") != "" or CM.saved_list().size() != 1:
		e.append("do_keep")
	if n.call("do_keep") != "" or CM.saved_list().size() != 1:
		e.append("keeping again must update, not add")
	n.call("back_to_edit")
	await process_frame
	if n.get("mode") != "edit":
		e.append("back to edit")
	# home lists the kept comic, deleting needs two presses
	n.call("_show_home")
	await process_frame
	n.call("_on_delete", 0)
	if CM.saved_list().size() != 1:
		e.append("delete needs a second press")
	n.call("_on_delete", 0)
	await process_frame
	if CM.saved_list().size() != 0:
		e.append("second press should delete")
	n.queue_free()
	await process_frame
	_fresh()
	return e
