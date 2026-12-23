extends SceneTree
## Headless tests for src/core/ethnic_groups.gd, src/data/ethnic_groups.json, the eth_ strings and the screen.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/ethnic_groups_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var EG: GDScript = null
var _loc: Node
var _pass := 0
var _fail := 0
const VIET := "àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ"


func _initialize() -> void:
	await process_frame
	EG = load("res://src/core/ethnic_groups.gd")
	_loc = root.get_node("Loc")
	var tests: Array[Callable] = [t_groups, t_regions_families, t_profiles, t_profile_text, t_history_links,
		t_format, t_quiz_who, t_quiz_fest, t_quiz_deterministic, t_badge, t_ui_keys]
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


func _has_viet(s: String) -> bool:
	for ch in s.to_lower():
		if VIET.contains(ch):
			return true
	return false


func t_groups() -> Array:
	var e: Array = []
	var gs: Array = EG.groups()
	if gs.size() != 54:
		e.append("need 54 communities, have %d" % gs.size())
	var ids := {}
	var names := {}
	var prev := 1 << 60
	var sum := 0
	for g: Dictionary in gs:
		if ids.has(g["id"]):
			e.append("duplicate id " + str(g["id"]))
		ids[g["id"]] = true
		if names.has(g["name"]):
			e.append("duplicate name " + str(g["name"]))
		names[g["name"]] = true
		if str(g["name"]).strip_edges() == "" or int(g["pop"]) <= 0:
			e.append("bad entry " + str(g["id"]))
		if int(g["pop"]) > prev:
			e.append("not in descending population order at " + str(g["id"]))
		prev = int(g["pop"])
		sum += int(g["pop"])
		if (g["reg"] as Array).is_empty():
			e.append("no region for " + str(g["id"]))
	if sum > EG.census_total():
		e.append("sum %d above census total" % sum)
	if EG.group("kinh").is_empty() or int(EG.group("kinh")["pop"]) != 82085826:
		e.append("Kinh figure wrong")
	if int(EG.group("o_du")["pop"]) != 428:
		e.append("O Du figure wrong")
	return e


func t_regions_families() -> Array:
	var e: Array = []
	var rids := {}
	for r: Dictionary in EG.regions():
		rids[r["id"]] = true
		var b: Array = r["box"]
		if b.size() != 4 or b[0] < 0 or b[1] < 0 or b[0] + b[2] > 1.001 or b[1] + b[3] > 1.001:
			e.append("box out of range for " + str(r["id"]))
		if EG.groups_in_region(str(r["id"])).is_empty():
			e.append("empty region " + str(r["id"]))
	if rids.size() != 8:
		e.append("need 8 regions")
	for g: Dictionary in EG.groups():
		for rid in g["reg"]:
			if not rids.has(rid):
				e.append("%s: unknown region %s" % [g["id"], rid])
		if EG.family(str(g["fam"])).is_empty():
			e.append("%s: unknown family %s" % [g["id"], g["fam"]])
	# rectangles must not overlap
	var rs: Array = EG.regions()
	for i in rs.size():
		for j in range(i + 1, rs.size()):
			var a: Array = rs[i]["box"]
			var b: Array = rs[j]["box"]
			if Rect2(a[0], a[1], a[2], a[3]).intersects(Rect2(b[0], b[1], b[2], b[3])):
				e.append("regions %s and %s overlap" % [rs[i]["id"], rs[j]["id"]])
	return e


func t_profiles() -> Array:
	var e: Array = []
	var ps: Array = EG.profiles()
	if ps.size() < 14 or ps.size() > 18:
		e.append("profiles must be 14-18, have %d" % ps.size())
	var covered := {}
	var seen := {}
	for p: Dictionary in ps:
		if seen.has(p["id"]):
			e.append("duplicate profile " + str(p["id"]))
		seen[p["id"]] = true
		var g: Dictionary = EG.group(str(p["id"]))
		if g.is_empty():
			e.append("profile without community: " + str(p["id"]))
			continue
		for rid in g["reg"]:
			covered[rid] = true
		var urls := {}
		for s: Dictionary in p["sources"]:
			if not str(s["u"]).begins_with("http") or str(s["t"]) == "":
				e.append("%s: bad source %s" % [p["id"], str(s)])
			urls[s["u"]] = true
		if urls.size() < 2:
			e.append("%s: needs two different sources" % p["id"])
		var intro: Dictionary = p["intro"]
		if str(intro["vi"]) == "" or str(intro["en"]) == "":
			e.append("%s: empty intro" % p["id"])
	for r: Dictionary in EG.regions():
		if not covered.has(r["id"]):
			e.append("no profile covers region " + str(r["id"]))
	return e


func _each_text(v: Variant, out: Array, path: String) -> void:
	if v is Dictionary:
		var d: Dictionary = v
		if d.has("vi") and d.has("en") and d["vi"] is String:
			out.append([path, d])
		else:
			for k in d:
				_each_text(d[k], out, path + "/" + str(k))
	elif v is Array:
		for i in (v as Array).size():
			_each_text(v[i], out, path + "[%d]" % i)


func t_profile_text() -> Array:
	var e: Array = []
	var texts: Array = []
	for p: Dictionary in EG.profiles():
		_each_text(p, texts, str(p["id"]))
	for t: Array in texts:
		var d: Dictionary = t[1]
		var skip := str(t[0]).ends_with("/text") and str(t[0]).contains("history") and str(d["vi"]) == ""
		if skip:
			continue
		if str(d["vi"]).strip_edges() == "" or str(d["en"]).strip_edges() == "":
			e.append("%s: empty vi/en" % t[0])
		if _has_viet(str(d["en"])):
			e.append("%s: English text contains Vietnamese letters" % t[0])
	return e


func t_history_links() -> Array:
	var e: Array = []
	var data: Node = root.get_node("Data")
	for p: Dictionary in EG.profiles():
		var h: Variant = p.get("history")
		if h == null:
			continue
		if not ["true", "legend", "disputed"].has(str(h["label"])):
			e.append("%s: bad label" % p["id"])
		var ep := str(h.get("ep", ""))
		if ep != "" and (data.episode(ep) as Dictionary).is_empty():
			e.append("%s: unknown episode %s" % [p["id"], ep])
	# the Ba Na / Tay Son tie is a legend and the Nung one is disputed: they must stay labelled
	if str(EG.profile("ba_na")["history"]["label"]) != "legend":
		e.append("Ba Na history must be labelled legend")
	if str(EG.profile("nung")["history"]["label"]) != "disputed":
		e.append("Nung history must be labelled disputed")
	return e


func t_format() -> Array:
	var e: Array = []
	if EG.fmt_int(1234567, "vi") != "1.234.567":
		e.append("fmt vi " + EG.fmt_int(1234567, "vi"))
	if EG.fmt_int(1234567, "en") != "1,234,567":
		e.append("fmt en")
	if EG.fmt_int(428, "vi") != "428" or EG.fmt_int(1000, "en") != "1,000":
		e.append("fmt small")
	var a: Dictionary = EG.approx(1845492, "vi")
	if a["unit"] != "million" or a["v"] != "1,8":
		e.append("approx vi " + str(a))
	if EG.approx(1845492, "en")["v"] != "1.8":
		e.append("approx en")
	var b: Dictionary = EG.approx(178948, "vi")
	if b["unit"] != "thousand" or b["v"] != "179":
		e.append("approx thousand " + str(b))
	var c: Dictionary = EG.approx(903, "en")
	if c["unit"] != "" or c["v"] != "903":
		e.append("approx exact " + str(c))
	if absf(EG.share(82085826) - 85.3) > 0.01:
		e.append("share %s" % EG.share(82085826))
	return e


func _check_quiz(mode: String, rnd: int) -> Array:
	var e: Array = []
	var qs: Array = EG.new_quiz(mode, rnd)
	if qs.size() != EG.QUIZ_LEN:
		e.append("%s r%d: %d questions" % [mode, rnd, qs.size()])
	for i in qs.size():
		var q: Dictionary = qs[i]
		var opts: Array = q["options"]
		if opts.size() != 4:
			e.append("%s r%d q%d: %d options" % [mode, rnd, i, opts.size()])
			continue
		var texts := {}
		var gids := {}
		for o: Dictionary in opts:
			texts[str(o["text"]["vi"])] = true
			gids[o["gid"]] = true
			if str(o["text"]["en"]) == "" or str(o["text"]["vi"]) == "":
				e.append("%s r%d q%d: empty option" % [mode, rnd, i])
		if texts.size() != 4 or gids.size() != 4:
			e.append("%s r%d q%d: options not distinct" % [mode, rnd, i])
		var ai := int(q["answer"])
		if ai < 0 or ai > 3 or str(opts[ai]["gid"]) != str(q["gid"]):
			e.append("%s r%d q%d: answer index wrong" % [mode, rnd, i])
	return e


func t_quiz_who() -> Array:
	var e: Array = []
	if EG.quiz_pool("who") < 12:
		e.append("who pool too small: %d" % EG.quiz_pool("who"))
	for r in 6:
		e.append_array(_check_quiz("who", r))
	# clue "not" lists must keep the excluded communities out of the options
	var ban := {}
	for p: Dictionary in EG.profiles():
		for c: Dictionary in p["clues"]:
			ban[str(c["vi"])] = c.get("not", [])
	for r in EG.quiz_pool("who"):
		for q: Dictionary in EG.new_quiz("who", r):
			for o: Dictionary in q["options"]:
				if (ban[str(q["prompt"]["vi"])] as Array).has(o["gid"]):
					e.append("banned option %s offered" % o["gid"])
	# every clue appears once over the rounds that cover the pool
	var shown := {}
	for r in 3:
		for q: Dictionary in EG.new_quiz("who", r):
			shown[str(q["prompt"]["vi"])] = true
	if shown.size() < 12:
		e.append("rounds do not cycle through the pool: %d" % shown.size())
	return e


func t_quiz_fest() -> Array:
	var e: Array = []
	if EG.quiz_pool("fest") < 8:
		e.append("fest pool too small: %d" % EG.quiz_pool("fest"))
	for r in 6:
		e.append_array(_check_quiz("fest", r))
	# a distractor may never be a festival the asked community itself has
	for r in 3:
		for q: Dictionary in EG.new_quiz("fest", r):
			var own: Array = []
			for f: Dictionary in EG.profile(str(q["gid"]))["festivals"]:
				own.append(str(f["name"]["vi"]))
			for i in 4:
				if i != int(q["answer"]) and own.has(str((q["options"][i] as Dictionary)["text"]["vi"])):
					e.append("distractor is the community's own festival (%s)" % q["gid"])
	return e


func t_quiz_deterministic() -> Array:
	var e: Array = []
	for mode: String in EG.MODES:
		var a: Array = EG.new_quiz(mode, 2)
		var b: Array = EG.new_quiz(mode, 2)
		if JSON.stringify(a) != JSON.stringify(b):
			e.append(mode + ": same round differs")
		if JSON.stringify(EG.new_quiz(mode, 0)) == JSON.stringify(EG.new_quiz(mode, 1)):
			e.append(mode + ": rounds identical")
		var slots := {}
		for q: Dictionary in a:
			slots[q["answer"]] = true
		if slots.size() < 3:
			e.append(mode + ": answer always in the same slot")
	return e


func t_badge() -> Array:
	var e: Array = []
	var np: int = EG.profiles().size()
	var got := [EG.badge_level(0, 0, 0, 0), EG.badge_level(10, 0, 0, 0), EG.badge_level(27, 8, 0, 0),
		EG.badge_level(27, 7, 0, 0), EG.badge_level(54, np, 6, 6), EG.badge_level(54, np, 8, 5)]
	var want := [0, 1, 2, 1, 3, 2]
	if got != want:
		e.append("badge levels %s want %s" % [str(got), str(want)])
	return e


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/ethnic_groups.json"))
	if not (d is Dictionary):
		return ["strings file does not parse"]
	for k: String in d:
		if not k.begins_with("eth_"):
			e.append("key %s lacks eth_ prefix" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("%s: empty vi/en" % k)
		if _has_viet(str(d[k].get("en", ""))):
			e.append("%s: English contains Vietnamese letters" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/ethnic_groups.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(eth_[a-z_]+)\"")
	for m in rx.search_all(src):
		var key := m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key " + key)
	for sec in ["festivals", "craft", "house", "heritage", "history", "sources"]:
		if not d.has("eth_sec_" + sec):
			e.append("missing section text " + sec)
	for i in 4:
		if not d.has("eth_badge_%d" % i):
			e.append("missing badge text %d" % i)
	for lb in ["true", "legend", "disputed"]:
		if not d.has("eth_label_" + lb):
			e.append("missing label text " + lb)
	if not d.has("eth_btn"):
		e.append("missing menu key eth_btn")
	return e


func t_screen() -> Array:
	var e: Array = []
	var save: Node = root.get_node("Save")
	var old_path: String = save.path
	var old_d: Dictionary = (save.d as Dictionary).duplicate(true)
	save.path = "user://eth_test_save.json"
	save.d = save._defaults()
	var ui: GDScript = load("res://src/ui/ui.gd")
	for size in [Vector2(1280, 720), Vector2(844, 390)]:
		var host := Control.new()
		host.theme = ui.make_theme()
		host.size = size
		root.add_child(host)
		var s: Control = load("res://src/ui/ethnic_groups.gd").new()
		s.size = size
		host.add_child(s)
		for cfg: Array in [["vi", false], ["en", true]]:
			_loc.lang = cfg[0]
			_loc.bilingual = cfg[1]
			s._show_home()
			await process_frame
			s._show_map()
			await process_frame
			for r: Dictionary in EG.regions():
				s._on_region(str(r["id"]))
			await process_frame
			s._show_list()
			await process_frame
			s._show_profiles()
			await process_frame
			for gid in ["kinh", "cham", "o_du", "nung"]:
				s._show_detail(gid, "list")
				await process_frame
			for mode: String in EG.MODES:
				s._start_quiz(mode)
				await process_frame
				for i in EG.QUIZ_LEN:
					var q: Dictionary = s._quiz[i]
					s._answer(int(q["answer"]) if i % 2 == 0 else (int(q["answer"]) + 1) % 4)
					s._advance()
					await process_frame
		host.queue_free()
		await process_frame
	var seen: Variant = save.get_v("eth_seen", {})
	if not (seen is Dictionary) or (seen as Dictionary).size() != 4:
		e.append("eth_seen not recorded: %s" % str(seen))
	var best: Variant = save.get_v("eth_best", {})
	if not (best is Dictionary) or int((best as Dictionary).get("who", -1)) != 4 or int((best as Dictionary).get("fest", -1)) != 4:
		e.append("eth_best wrong: %s" % str(best))
	_loc.lang = "vi"
	_loc.bilingual = true
	save.d = old_d
	save.path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://eth_test_save.json"))
	return e
