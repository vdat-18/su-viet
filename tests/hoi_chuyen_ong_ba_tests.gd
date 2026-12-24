extends SceneTree
## Headless tests for "Hoi chuyen ong ba" (src/core/hoi_chuyen_ong_ba.gd, src/ui/hoi_chuyen_ong_ba.gd,
## src/data/hoi_chuyen_ong_ba.json, src/data/ui/hoi_chuyen_ong_ba.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/hoi_chuyen_ong_ba_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var OH: GDScript = null
var SC: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var L: Node
const OUT := "user://_ohi_tests"


func _initialize() -> void:
	await process_frame
	OH = load("res://src/core/hoi_chuyen_ong_ba.gd")
	SC = load("res://src/core/share_card_logic.gd")
	_save = root.get_node("Save")
	L = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_ohi_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data_complete, test_labels_and_sources, test_no_private_prompts, test_privacy_helpers, test_state_logic,
		test_skip_always, test_restore_merge, test_ui_keys, test_privacy_line, test_card_ops, test_screen_flow,
		test_screen_skip_everywhere, test_save_default_off, test_saving_on, test_stamp, test_layout_sizes, test_source_rules,
		test_none_exclusive, test_double_tap_guard, test_persist_on_exit, test_font_floor_and_note_cap, test_fact_cards,
	]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	L.lang = "vi"
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


const VIET := "àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ"


func _has_viet(s: String) -> bool:
	for i in s.length():
		if VIET.contains(s[i].to_lower()):
			return true
	return false


func _both(d: Variant) -> bool:
	return d is Dictionary and str(d.get("vi", "")).strip_edges() != "" and str(d.get("en", "")).strip_edges() != ""


func test_data_complete() -> Array:
	var e: Array = []
	var eras: Array = OH.eras()
	if eras.size() != 3:
		e.append("want 3 eras, got %d" % eras.size())
	var ids := {}
	for era in eras:
		if ids.has(era["id"]):
			e.append("duplicate era id")
		ids[era["id"]] = true
		if not _both(era.get("title")) or not _both(era.get("blurb")):
			e.append("era %s lacks vi/en title or blurb" % era["id"])
		var ps: Array = era["prompts"]
		if ps.size() != OH.PER_ERA:
			e.append("era %s: %d prompts" % [era["id"], ps.size()])
		var pids := {}
		for p in ps:
			if pids.has(p["id"]):
				e.append("duplicate prompt id %s" % p["id"])
			pids[p["id"]] = true
			if not _both(p.get("q")) or not _both(p.get("theme")):
				e.append("%s: q or theme lacks vi/en" % p["id"])
			var ch: Array = p["choices"]
			if ch.size() < 3 or ch.size() > 5:
				e.append("%s: %d choices" % [p["id"], ch.size()])
			for c in ch:
				if not _both(c):
					e.append("%s: a choice lacks vi/en" % p["id"])
			var f: Dictionary = p["fact"]
			if not _both(f.get("text")):
				e.append("%s: fact lacks vi/en" % p["id"])
			if _has_viet(str(p["q"]["en"])) or _has_viet(str(f["text"]["en"])):
				e.append("%s: Vietnamese letters in an English text" % p["id"])
	return e


func test_labels_and_sources() -> Array:
	var e: Array = []
	var seen := {}
	for era in OH.eras():
		for p in era["prompts"]:
			var f: Dictionary = p["fact"]
			var lbl := str(f["label"])
			seen[lbl] = int(seen.get(lbl, 0)) + 1
			if not OH.LABELS.has(lbl):
				e.append("%s: bad label %s" % [p["id"], lbl])
			var src := str(f.get("source", "")).strip_edges()
			if src == "":
				e.append("%s: fact without a source" % p["id"])
			elif lbl != "unverified" and not (src.contains("http") or src.contains("docs/research/")):
				e.append("%s: source is not a URL or a research note" % p["id"])
			if not src.contains("docs/research/"):
				e.append("%s: source does not point to a research note" % p["id"])
	if not seen.has("unverified") or not seen.has("disputed") or not seen.has("true"):
		e.append("all three labels should appear in the data: %s" % str(seen))
	return e


func test_no_private_prompts() -> Array:
	var e: Array = []
	for era in OH.eras():
		for p in era["prompts"]:
			var blob := ""
			for lang in ["vi", "en"]:
				blob += " " + str(p["q"][lang]) + " " + str(p["theme"][lang])
				for c in p["choices"]:
					blob += " " + str(c[lang])
			if OH.asks_private(blob):
				e.append("%s asks for private data: %s" % [p["id"], blob.substr(0, 80)])
	if not OH.asks_private("What is your home address?") or not OH.asks_private("Số điện thoại của ông?") or OH.asks_private("What did you eat at Tet?"):
		e.append("keyword check itself is wrong")
	return e


func test_privacy_helpers() -> Array:
	var e: Array = []
	for bad in ["call 0912345678", "mail me a@b.vn", "see http://x.y", "www.example.com", "1234567", "091 234 5678", "0912.345.678", "(091) 234-5678", "0912 345 678 is home", "0912,345,678", "0912/345/678", "0912_345_678", "me (at) mail", "x dot com"]:
		if not OH.looks_private(bad):
			e.append("should look private: %s" % bad)
	for ok in ["Tet 1975, we ate banh chung", "5 children, 3 rooms", "1954 to 1975", "Tet 1972, 1973 and 1975", "born 1958, married 1979, moved 1986", "12-03-1958 and 1975", "1972 1973 1975", "in 1975. 1980 was better", "gia 100.000.000 dong"]:
		if OH.looks_private(ok):
			e.append("should not look private: %s" % ok)
	var long := "x".repeat(500)
	if OH.clean_note(long).length() > OH.NOTE_MAX:
		e.append("note not capped")
	if OH.clean_note("  a\nb  ") != "a b":
		e.append("clean_note whitespace")
	return e


func test_transfer_carries_region_stars() -> Array:
	var e: Array = []
	var T: GDScript = load("res://src/core/transfer.gd")
	if not (T.DICT_EXTRAS as Array).has("hnb_region_stars"):
		e.append("hnb_region_stars must travel in Transfer.DICT_EXTRAS")
	return e


func test_state_logic() -> Array:
	var e: Array = []
	var st: Dictionary = OH.new_state("war")
	var pid := "war_school"
	if not OH.toggle_choice(st, pid, 1) or OH.toggle_choice(st, pid, 1):
		e.append("toggle on then off")
	OH.toggle_choice(st, pid, 2)
	OH.toggle_choice(st, pid, 0)
	if OH.answer(st, pid)["c"] != [0, 2]:
		e.append("choices not sorted: %s" % str(OH.answer(st, pid)["c"]))
	if OH.toggle_choice(st, pid, 99) or OH.toggle_choice(st, "nope", 0):
		e.append("bad index accepted")
	if not OH.set_note(st, pid, "we walked far") or OH.answer(st, pid)["t"] != "we walked far":
		e.append("note not stored")
	if OH.set_note(st, pid, "0912345678") or OH.answer(st, pid)["t"] != "we walked far":
		e.append("private note stored")
	if OH.answered_count(st) != 1 or OH.skipped_count(st) != 0:
		e.append("counts after answer")
	if not OH.set_compare(st, pid, "diff") or OH.set_compare(st, pid, "wrong"):
		e.append("compare values")
	return e


func test_skip_always() -> Array:
	var e: Array = []
	for era in OH.era_ids():
		var st: Dictionary = OH.new_state(era)
		for p in OH.prompts(era):
			OH.skip(st, str(p["id"]))
		if OH.skipped_count(st) != OH.PER_ERA or OH.answered_count(st) != 0:
			e.append("%s: skipping every prompt: %d skipped, %d answered" % [era, OH.skipped_count(st), OH.answered_count(st)])
		if OH.earns_stamp(st):
			e.append("%s: a stamp for nothing" % era)
		# skip after ticking clears the ticks, ticking after skip clears the skip
		var pid := str(OH.prompts(era)[0]["id"])
		OH.toggle_choice(st, pid, 0)
		if bool(OH.answer(st, pid)["skip"]):
			e.append("tick should clear skip")
		OH.skip(st, pid)
		if not (OH.answer(st, pid)["c"] as Array).is_empty():
			e.append("skip should clear ticks")
	return e


func test_restore_merge() -> Array:
	var e: Array = []
	var st: Dictionary = OH.new_state("subsidy")
	OH.toggle_choice(st, "sub_tet", 1)
	OH.set_note(st, "sub_tet", "xep hang")
	OH.skip(st, "sub_school")
	OH.set_compare(st, "sub_tet", "new")
	var store: Dictionary = OH.merged({}, st)
	var back: Dictionary = OH.restore(JSON.parse_string(JSON.stringify(store)), "subsidy")   # through JSON like a real save
	if OH.answer(back, "sub_tet")["c"] != [1] or OH.answer(back, "sub_tet")["t"] != "xep hang" or OH.answer(back, "sub_tet")["cmp"] != "new":
		e.append("restore lost an answer: %s" % str(OH.answer(back, "sub_tet")))
	if not bool(OH.answer(back, "sub_school")["skip"]):
		e.append("restore lost a skip")
	var junk: Dictionary = OH.restore({"subsidy": {"sub_tet": {"c": [99, -1, "x"], "t": "0912345678", "cmp": "zzz"}}}, "subsidy")
	if OH.answered_count(junk) != 0 or str(OH.answer(junk, "sub_tet")["cmp"]) != "":
		e.append("restore accepted junk")
	if OH.restore("not a dict", "war")["answers"] != {}:
		e.append("restore of a non-dictionary")
	var m2: Dictionary = OH.merged(store, OH.new_state("war"))
	if not m2.has("subsidy") or not m2.has("war"):
		e.append("merged lost an era")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/hoi_chuyen_ong_ba.json"))
	for k in d:
		if not str(k).begins_with("ohi_"):
			e.append("key without ohi_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
		if _has_viet(str(d[k].get("en", ""))):
			e.append("Vietnamese letters in the English text of %s" % k)
	for k in ["ohi_btn", "ohi_title", "ohi_blurb"]:
		if not d.has(k):
			e.append("missing " + k)
	var srcs := ["res://src/ui/hoi_chuyen_ong_ba.gd", "res://src/core/hoi_chuyen_ong_ba.gd"]
	var used := {}
	var rx := RegEx.new()
	rx.compile("\"(ohi_[a-z_0-9]+)\"")
	for f in srcs:
		var src := FileAccess.get_file_as_string(f)
		for m in rx.search_all(src):
			var key: String = m.get_string(1)
			if key.ends_with("_"):
				continue
			used[key] = true
			if ["ohi_save", "ohi_data", "ohi_stamps"].has(key):
				continue   # Save keys
			if not d.has(key):
				e.append("code uses missing key %s" % key)
	for lbl in OH.LABELS:
		if not d.has("ohi_lbl_" + lbl):
			e.append("missing label key for " + lbl)
	for v in OH.COMPARE:
		for pre in ["ohi_cmp_", "ohi_mem_"]:
			if not d.has(pre + v):
				e.append("missing " + pre + v)
	for k in d:
		if not used.has(k) and not ["ohi_btn", "ohi_blurb"].has(k) and not str(k).begins_with("ohi_lbl_") and not str(k).begins_with("ohi_cmp_") and not str(k).begins_with("ohi_mem_"):
			e.append("unused key %s" % k)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	for f in DirAccess.get_files_at("res://src/data/ui"):
		if f == "hoi_chuyen_ong_ba.json" or not f.ends_with(".json"):
			continue
		var other: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/" + f))
		if other is Dictionary:
			for k in d:
				if (other as Dictionary).has(k):
					e.append("key also in ui/%s: %s" % [f, k])
	return e


func test_privacy_line() -> Array:
	var e: Array = []
	var pp := FileAccess.get_file_as_string("res://src/ui/privacy_page.gd")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/privacy_page.json"))
	if not pp.contains("pv_stored_5") or not d.has("pv_stored_5"):
		e.append("privacy page has no line about Ask an Elder")
	elif _has_viet(str(d["pv_stored_5"]["en"])):
		e.append("privacy line en has Vietnamese")
	return e


func test_card_ops() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		L.lang = lang
		for era in OH.era_ids():
			var st: Dictionary = OH.new_state(era)
			OH.toggle_choice(st, str(OH.prompts(era)[0]["id"]), 0)
			OH.set_note(st, str(OH.prompts(era)[0]["id"]), "SECRETNOTE words")
			OH.skip(st, str(OH.prompts(era)[1]["id"]))
			var sm: Dictionary = OH.summary(st)
			var img: Image = SC.render(OH.card_ops(sm))
			if img == null or img.get_width() != SC.W or not SC.looks_drawn(img):
				e.append("%s %s: card not drawn" % [era, lang])
			var blob := " ".join(OH.card_texts(sm))
			if blob.contains("SECRETNOTE"):
				e.append("free text reached the card")
			if bool(sm["stamp"]) or int(sm["answered"]) != 1:
				e.append("summary counts")
	L.lang = "vi"
	return e


func _open(a: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	root.size = size
	var scr: GDScript = load("res://src/ui/hoi_chuyen_ong_ba.gd")
	if not bool(a.get("keep_progress", false)):
		scr.set("_states", {})
	var n: Control = scr.new()
	var aa := a.duplicate()
	aa["no_lock"] = bool(a.get("no_lock", true))
	aa["out_dir"] = OUT
	n.set("args", aa)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func _buttons(n: Node) -> Array:
	var out: Array = []
	for b in n.find_children("*", "Button", true, false):
		if (b as Button).visible:
			out.append(b)
	return out


func _find(n: Node, needle: String) -> Button:
	for b in _buttons(n):
		if (b as Button).text.contains(needle):
			return b
	return null


func test_screen_flow() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		L.lang = lang
		var n: Control = await _open({})
		if _find(n, L.pick(OH.era("war")["title"])) == null:
			e.append("home lacks the war era card")
		n.start_era("war")
		await process_frame
		for i in OH.PER_ERA:
			var pid := str(OH.prompts("war")[i]["id"])
			if int(n._pi) != i:
				e.append("prompt index %d != %d" % [n._pi, i])
			n.pick(pid, 0)
			if not _find(n, "[x] "):
				e.append("a ticked choice shows no [x] mark")
			n._note.text = "ghi chu"
			n._note.text_changed.emit()
			if i == 2:
				n._note.text = "0912345678"
				n._note.text_changed.emit()
				if not n._warn.visible:
					e.append("private note gave no warning")
				n.done_prompt()
				await process_frame
				if n._note == null:
					e.append("a private note must not pass the Done button")
				n._note.text = "ghi chu"
				n._note.text_changed.emit()
			n.done_prompt()
			await process_frame
			var labels := ""
			for l in n.find_children("*", "Label", true, false):
				labels += (l as Label).text + "\n"
			if not (labels.contains("✓") or labels.contains("?") or labels.contains("△")):
				e.append("fact page has no label symbol")
			if not labels.contains(L.t("ohi_neutral")):
				e.append("fact page lacks the neutral line")
			n.compare("diff")
			await process_frame
			if _find(n, L.t("ohi_link_types")) == null or _find(n, L.t("ohi_link_ask")) == null:
				e.append("no links to source_types_lab / ask_the_source after the compare tap")
			n.next_prompt()
			await process_frame
		if _find(n, L.t("ohi_make_card")) == null:
			e.append("no card button at the end")
		n.make_card()
		await process_frame
		if n._img == null or not SC.looks_drawn(n._img):
			e.append("no card image")
		var path: String = n.do_save()
		if path == "" or not FileAccess.file_exists(path):
			e.append("card not saved: %s" % path)
		await _close(n)
	L.lang = "vi"
	return e


func test_screen_skip_everywhere() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		L.lang = lang
		for era in OH.era_ids():
			var n: Control = await _open({"era": era})
			for i in OH.PER_ERA:
				var sk := _find(n, L.t("ohi_skip"))
				if sk == null:
					e.append("%s %s prompt %d: no Skip button" % [era, lang, i])
					break
				n.skip_prompt()
				await process_frame
				n.next_prompt()
				await process_frame
			var st: Dictionary = n._state(era)
			if OH.skipped_count(st) != OH.PER_ERA:
				e.append("%s: not all skipped" % era)
			n.show_done()
			await process_frame
			if _find(n, L.t("ohi_make_card")) == null:
				e.append("%s: cannot make a card after skipping all" % era)
			await _close(n)
	L.lang = "vi"
	return e


func test_save_default_off() -> Array:
	var e: Array = []
	_save.set_v("ohi_data", {})
	_save.set_v("ohi_save", false)
	var n: Control = await _open({"era": "war"})
	n.pick("war_school", 1)
	n._note.text = "an elder's story"
	n._note.text_changed.emit()
	n.done_prompt()
	await process_frame
	n.show_done()
	await process_frame
	if not (_save.get_v("ohi_data", {}) as Dictionary).is_empty():
		e.append("answers were saved although saving is off")
	await _close(n)
	return e


func test_saving_on() -> Array:
	var e: Array = []
	_save.set_v("ohi_data", {})
	var n: Control = await _open({})
	n.toggle_saving()
	await process_frame
	if not n.save_on():
		e.append("saving did not turn on")
	n.start_era("subsidy")
	await process_frame
	n.pick("sub_school", 2)
	n.done_prompt()
	await process_frame
	var d: Dictionary = _save.get_v("ohi_data", {})
	if not d.has("subsidy") or d["subsidy"]["sub_school"]["c"] != [2]:
		e.append("answer not saved: %s" % str(d))
	var blob := JSON.stringify(d).to_lower()
	for w in ["address", "phone", "name"]:
		if blob.contains("\"" + w):
			e.append("saved data has a key like %s" % w)
	await _close(n)
	# a new screen resumes the saved answer
	var n2: Control = await _open({"era": "subsidy"})
	if OH.answer(n2._state("subsidy"), "sub_school")["c"] != [2]:
		e.append("saved answer not restored")
	n2.show_home()
	await process_frame
	n2.delete_saved()
	if n2.get("_del_armed") != true or _save.get_v("ohi_data", {}).is_empty():
		e.append("delete must need a second tap")
	n2.delete_saved()
	await process_frame
	if not (_save.get_v("ohi_data", {}) as Dictionary).is_empty():
		e.append("delete did not clear saved answers")
	_save.set_v("ohi_save", false)
	await _close(n2)
	return e


func test_stamp() -> Array:
	var e: Array = []
	_save.set_v("ohi_stamps", [])
	var n: Control = await _open({"era": "mine"})
	n.skip_prompt()
	n.show_done()
	await process_frame
	if not (_save.get_v("ohi_stamps", []) as Array).is_empty():
		e.append("a stamp was given for skipping everything")
	n.start_era("mine")
	await process_frame
	n.pick("mine_school", 0)
	n.show_done()
	await process_frame
	if not (_save.get_v("ohi_stamps", []) as Array).is_empty():
		e.append("one tick must not earn a stamp")
	n.pick("mine_tet", 0)
	n.pick("mine_light", 0)
	n.show_done()
	await process_frame
	if (_save.get_v("ohi_stamps", []) as Array) != ["mine"]:
		e.append("stamp missing: %s" % str(_save.get_v("ohi_stamps", [])))
	n.show_done()
	await process_frame
	if (_save.get_v("ohi_stamps", []) as Array).size() != 1:
		e.append("stamp duplicated")
	await _close(n)
	return e


func test_layout_sizes() -> Array:
	var e: Array = []
	for size in [Vector2i(844, 390), Vector2i(1280, 720), Vector2i(1500, 720)]:
		for page in ["home", "prompt", "fact", "done", "card"]:
			var n: Control = await _open({}, size)
			match page:
				"prompt":
					n.start_era("war")
				"fact":
					n.start_era("subsidy")
					n.compare("same")
					n.show_fact(true)
				"done":
					n.start_era("mine")
					n.show_done()
				"card":
					n.start_era("war")
					n.pick("war_school", 0)
					n.make_card()
			await process_frame
			await process_frame
			if not bool(n.call("_buttons_ok")):
				e.append("a button under 56 px: %s %s" % [str(size), page])
			var vp := n.get_global_rect()   # the canvas is stretched: 844x390 is a 1558x720 canvas
			for c in n.find_children("*", "Control", true, false):
				var ctl := c as Control
				if not ctl.is_visible_in_tree() or ctl is ScrollContainer or ctl is ColorRect or ctl is TextureRect and ctl.get_parent() == n:
					continue
				var r := ctl.get_global_rect()
				if r.size.x > 1.0 and r.end.x > vp.end.x + 2.0:
					e.append("%s %s %s sticks out right (%.0f > %.0f)" % [page, str(size), ctl.get_class(), r.end.x, vp.end.x])
					break
			if n.platform_idle() != true:
				e.append("platform_idle should be true on %s" % page)
			await _close(n)
	return e


func test_source_rules() -> Array:
	var e: Array = []
	var ui_src := FileAccess.get_file_as_string("res://src/ui/hoi_chuyen_ong_ba.gd")
	if ui_src.contains("1280"):
		e.append("UI source mentions 1280 in code")
	for bad in ["func _process", "Timer.new", "create_tween"]:
		if ui_src.contains(bad):
			e.append("UI uses %s: the screen must be static" % bad)
	if not ui_src.contains("func platform_idle"):
		e.append("no platform_idle")
	return e


func test_none_exclusive() -> Array:
	var e: Array = []
	var st: Dictionary = OH.new_state("war")
	var pid := "war_hard"
	var none_idx := 4
	if not OH.is_none_choice(OH.prompt("war", pid), none_idx) or OH.is_none_choice(OH.prompt("war", pid), 0):
		e.append("none flag not read")
	OH.toggle_choice(st, pid, 0)
	OH.toggle_choice(st, pid, none_idx)
	if (OH.answer(st, pid)["c"] as Array) != [none_idx]:
		e.append("ticking 'prefers not to say' must clear the others: %s" % str(OH.answer(st, pid)["c"]))
	if OH.is_answered(st, pid) or OH.skipped_count(st) != 1 or OH.answered_count(st) != 0:
		e.append("'prefers not to say' must count as skipped, not answered")
	OH.toggle_choice(st, pid, 1)
	if (OH.answer(st, pid)["c"] as Array) != [1]:
		e.append("ticking another choice must clear 'prefers not to say'")
	OH.toggle_choice(st, pid, none_idx)
	var row: Dictionary = (OH.summary(st)["rows"] as Array)[4]
	if not (row["picked"] as Array).is_empty() or not bool(row["skipped"]):
		e.append("card row must show skipped")
	for era in OH.era_ids():
		var nn := 0
		for p in OH.prompts(era):
			for i in (p["choices"] as Array).size():
				if OH.is_none_choice(p, i):
					nn += 1
		if nn != 1:
			e.append("era %s: %d 'none' choices" % [era, nn])
	return e


func test_double_tap_guard() -> Array:
	var e: Array = []
	var n: Control = await _open({"no_lock": false})
	n.set("_lock_until", 0)
	n.start_era("war")
	await process_frame
	n.start_era("subsidy")   # a second tap inside the 500 ms lock
	if str(n._era) != "war":
		e.append("start_era ignored the lock")
	n.pick("war_school", 0)
	if not (OH.answer(n._state("war"), "war_school")["c"] as Array).is_empty():
		e.append("pick ignored the lock: a double-tap would tick the first choice")
	n.set("_lock_until", 0)
	n.pick("war_school", 0)
	if (OH.answer(n._state("war"), "war_school")["c"] as Array) != [0]:
		e.append("pick does not work after the lock")
	await _close(n)
	return e


func test_persist_on_exit() -> Array:
	var e: Array = []
	_save.set_v("ohi_save", true)
	_save.set_v("ohi_data", {})
	var n: Control = await _open({"era": "war"})
	n.pick("war_school", 1)
	n._note.text = "Tet 1972, 1973 and 1975"
	n._note.text_changed.emit()
	await _close(n)   # no Done, no Next: like the header Back button
	var st: Dictionary = OH.restore(_save.get_v("ohi_data", {}), "war")
	var a: Dictionary = OH.answer(st, "war_school")
	if (a["c"] as Array) != [1] or str(a["t"]) != "Tet 1972, 1973 and 1975":
		e.append("answers lost on exit: %s" % str(a))
	_save.set_v("ohi_save", false)
	_save.set_v("ohi_data", {})
	return e


func test_font_floor_and_note_cap() -> Array:
	var e: Array = []
	var floor_px := 20
	var n: Control = await _open({"era": "war"}, Vector2i(844, 390))
	n._note.text = "x".repeat(300)
	n._note.text_changed.emit()
	if n._note.text.length() != OH.NOTE_MAX:
		e.append("note box not capped at %d: %d" % [OH.NOTE_MAX, n._note.text.length()])
	if not (n._count as Label).text.contains(str(OH.NOTE_MAX)):
		e.append("no character counter")
	await _close(n)
	for page in ["home", "prompt", "fact", "done"]:
		var m: Control = await _open({}, Vector2i(844, 390))
		match page:
			"prompt":
				m.start_era("subsidy")
				m.next_prompt()
				m.pick("sub_school", 0)
				m.done_prompt()
				m._pi = 1
				m.show_prompt()
			"fact":
				m.start_era("war")
				m.show_fact()
			"done":
				m.start_era("war")
				m.show_done()
		await process_frame
		for l in m.find_children("*", "Label", true, false):
			var sz: int = (l as Label).get_theme_font_size("font_size")
			if (l as Label).text != "" and sz < floor_px:
				e.append("%s: label font %d < %d: %s" % [page, sz, floor_px, (l as Label).text.substr(0, 30)])
				break
		if page == "prompt" and _find(m, L.t("ohi_prev")) == null:
			e.append("no Previous question button on question 2")
		await _close(m)
	return e


func test_fact_cards() -> Array:
	var e: Array = []
	for era in OH.eras():
		for p in era["prompts"]:
			var f: Dictionary = p["fact"]
			if str(f.get("source_name", "")).strip_edges() == "":
				e.append("%s: no short source_name for pupils" % p["id"])
			if str(f["source_name"]).contains("docs/research") or str(f["source_name"]).contains("http"):
				e.append("%s: source_name must be a short label" % p["id"])
	if str(OH.prompt("subsidy", "sub_light")["fact"]["label"]) != "true":
		e.append("sub_light is a range of figures, not a dispute among historians")
	var hard := str(OH.prompt("subsidy", "sub_hard")["fact"]["text"]["en"])
	if hard.contains("remembered"):
		e.append("sub_hard carries an unsourced interpretation")
	L.lang = "vi"
	var n: Control = await _open({"era": "subsidy"})
	n.pick("sub_school", 0)
	n.show_fact()
	await process_frame
	var labels := ""
	for l in n.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree():
			labels += (l as Label).text + "\n"
	if labels.contains("docs/research") or labels.contains("http"):
		e.append("developer paths or URLs shown to pupils by default")
	if not labels.contains(L.t("ohi_check")):
		e.append("a Wikipedia-only card must say a teacher should check it")
	await _close(n)
	return e
