extends SceneTree
## Headless unit tests for the lesson-plan generator (src/core/lesson_gen.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/lesson_tests.gd --quit-after 3000
## Exit code is non-zero when anything fails. Reads game data only; the save is checked to be unchanged.

var LG: GDScript = null
var _pass := 0
var _fail := 0
var _data: Node
var _loc: Node
var _save: Node


func _initialize() -> void:
	await process_frame  # let the autoloads run their _ready
	LG = load("res://src/core/lesson_gen.gd")
	_data = root.get_node("Data")
	_loc = root.get_node("Loc")
	_save = root.get_node("Save")
	var before := JSON.stringify(_save.d)
	var tests: Array[Callable] = [
		test_deterministic, test_all_episodes_build, test_sections_and_minutes, test_routes_exist,
		test_goals_from_cards, test_warm_and_exit_from_bank, test_discussion_three, test_story_text,
		test_grades, test_languages, test_review_flag, test_key_has_sources, test_no_external_or_fixed,
		test_unknown_episode, test_ui_keys,
	]
	for t in tests:
		var errs: Array = t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	if before != JSON.stringify(_save.d):
		_fail += 1
		print("FAIL  save was modified")
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _chk(errs: Array, cond: bool, what: String) -> void:
	if not cond:
		errs.append(what)


func _ids() -> Array:
	var ids: Array = []
	for ep in _data.episodes:
		ids.append(str(ep["id"]))
	return ids


func test_deterministic() -> Array:
	var e: Array = []
	for id in ["ep04_haibatrung", "ep11_bachdang938"]:
		for g in ["", "45", "69"]:
			var o := {"lang": "both", "grade": g}
			_chk(e, LG.html(id, o) == LG.html(id, o), "html differs between runs " + id + g)
			_chk(e, LG.text(id, o) == LG.text(id, o), "text differs between runs " + id + g)
	return e


func test_all_episodes_build() -> Array:
	var e: Array = []
	for id in _ids():
		for g in ["45", "69"]:
			var h: String = LG.html(id, {"grade": g})
			_chk(e, h.length() > 2000, "plan too short for " + id)
			_chk(e, (LG.plan(id, g)["exit"] as Array).size() == 3, "exit ticket needs 3 questions: " + id)
			_chk(e, (LG.plan(id, g)["discuss"] as Array).size() == 3, "3 discussion questions: " + id)
			_chk(e, not (LG.plan(id, g)["goals"] as Array).is_empty(), "has goals: " + id)
	return e


func test_sections_and_minutes() -> Array:
	var e: Array = []
	var h: String = LG.html("ep04_haibatrung")
	for need in ["id=\"goals\"", "id=\"warmup\"", "id=\"story\"", "id=\"game\"", "id=\"discuss\"", "id=\"exit\"", "id=\"key\"", "@media print", "charset=\"utf-8\"", "<footer>"]:
		_chk(e, h.contains(need), "missing " + need)
	var total := 0
	for k in LG.MINUTES:
		total += int(LG.MINUTES[k])
	_chk(e, total == 45, "minutes add up to 45 (got %d)" % total)
	var g := 0
	for st in LG.plan("ep04_haibatrung")["steps"]:
		g += int(st["mins"])
	_chk(e, g == int(LG.MINUTES["game"]), "game steps add up to the game slot")
	return e


func test_routes_exist() -> Array:
	var e: Array = []
	var main_src := FileAccess.get_file_as_string("res://src/main.gd")
	var h: String = LG.html("ep04_haibatrung")
	for r in ["timeline", "factcheck", "classquiz"]:
		_chk(e, main_src.contains("\"%s\": \"res://" % r), "route exists in main.gd: " + r)
		_chk(e, h.contains(">" + _loc.t("lsn_route") + ": " + r + "<"), "plan names route " + r)
	return e


func test_goals_from_cards() -> Array:
	var e: Array = []
	for id in _ids():
		var ep: Dictionary = _data.episode(id)
		var p: Dictionary = LG.plan(id, "69")
		_chk(e, (p["goals"] as Array).size() <= 5, "at most 5 goals " + id)
		for c in p["goals"]:
			_chk(e, ep["codex"].has(c), "goal is a card of the episode " + id)
			_chk(e, str(c["kind"]) != "fiction", "fiction card is never a goal " + id)
		_chk(e, (LG.plan(id, "45")["goals"] as Array).size() <= 3, "at most 3 goals for 4-5 " + id)
	return e


func test_warm_and_exit_from_bank() -> Array:
	var e: Array = []
	for id in _ids():
		var ep: Dictionary = _data.episode(id)
		for g in ["45", "69"]:
			var p: Dictionary = LG.plan(id, g)
			_chk(e, ep["quiz"].has(p["warm"]), "warm-up is a bank question " + id)
			var seen := {str(p["warm"]["id"]): true}
			for q in p["exit"]:
				_chk(e, ep["quiz"].has(q), "exit question is a bank question " + id)
				_chk(e, not seen.has(str(q["id"])), "no repeated question " + id)
				seen[str(q["id"])] = true
	return e


func test_discussion_three() -> Array:
	var e: Array = []
	for id in _ids():
		var p: Dictionary = LG.plan(id, "")
		for d in p["discuss"]:
			_chk(e, str(d["vi"]).length() > 20 and str(d["en"]).length() > 20, "discussion has vi and en " + id)
			_chk(e, not str(d["vi"]).contains("%s") and not str(d["en"]).contains("%s"), "no unfilled slot " + id)
	var fic: Dictionary = LG.plan("ep04_haibatrung", "")
	var d1 := str(fic["discuss"][1]["vi"])
	_chk(e, d1.contains("hư cấu"), "fiction card is used for the second question when one exists")
	return e


func test_story_text() -> Array:
	var e: Array = []
	for id in ["ep04_haibatrung", "ep11_bachdang938"]:
		var ep: Dictionary = _data.episode(id)
		var h: String = LG.html(id, {"grade": "69"})
		var pages: Array = (ep["intro"] as Array) + (ep["outro"] as Array)
		var pg: Dictionary = LG.plan(id, "69")
		_chk(e, (pg["story"] as Array).size() == pages.size(), "full story for 6-9 " + id)
		_chk(e, h.contains(LG._esc(str(pages[0]["text"]["vi"]))), "story text appears in html " + id)
	return e


func test_grades() -> Array:
	var e: Array = []
	var p45: Dictionary = LG.plan("ep04_haibatrung", "45")
	var p69: Dictionary = LG.plan("ep04_haibatrung", "69")
	_chk(e, (p45["story"] as Array).size() < (p69["story"] as Array).size(), "4-5 story is shorter")
	_chk(e, bool(p45["story_short"]) and not bool(p69["story_short"]), "short flag")
	_chk(e, LG.html("ep04_haibatrung", {"grade": "45"}) != LG.html("ep04_haibatrung", {"grade": "69"}), "grade changes the plan")
	_chk(e, LG.html("ep04_haibatrung", {"grade": "zz"}) == LG.html("ep04_haibatrung", {"grade": ""}), "unknown grade = any")
	return e


func test_languages() -> Array:
	var e: Array = []
	var vi: String = LG.html("ep04_haibatrung", {"lang": "vi"})
	var en: String = LG.html("ep04_haibatrung", {"lang": "en"})
	var both: String = LG.html("ep04_haibatrung", {"lang": "both"})
	_chk(e, vi.contains("<html lang=\"vi\">") and en.contains("<html lang=\"en\">"), "html lang attribute")
	_chk(e, vi != en and both.length() > vi.length(), "languages differ, both is the longest")
	_chk(e, en.contains("Learning goals") and vi.contains("Mục tiêu bài học"), "headings follow language")
	_chk(e, LG.text("ep04_haibatrung", {"lang": "en"}).contains("====="), "txt has the key")
	return e


func test_review_flag() -> Array:
	var e: Array = []
	for lang in ["vi", "en", "both"]:
		var h: String = LG.html("ep04_haibatrung", {"lang": lang})
		var t: String = LG.text("ep04_haibatrung", {"lang": lang})
		_chk(e, h.contains("class=\"review\""), "review box in html " + lang)
		_chk(e, h.count("class=\"review\"") >= 2, "review box in header and key " + lang)
		_chk(e, t.contains("***"), "review banner in txt " + lang)
		_chk(e, h.contains("AI") and t.contains("AI"), "mentions AI " + lang)
	return e


func test_key_has_sources() -> Array:
	var e: Array = []
	for id in _ids():
		var p: Dictionary = LG.plan(id, "69")
		_chk(e, not (p["sources"] as Array).is_empty(), "sources listed " + id)
		for s in p["sources"]:
			_chk(e, str(s["source"]) != "", "card source not empty " + id)
	var h: String = LG.html("ep04_haibatrung")
	_chk(e, h.contains("Wikipedia"), "source text printed")
	_chk(e, h.contains("q04_"), "question ids printed in key")
	return e


func test_no_external_or_fixed() -> Array:
	var e: Array = []
	for lang in ["vi", "en", "both"]:
		var h: String = LG.html("ep04_haibatrung", {"lang": lang})
		_chk(e, not h.contains("http://") and not h.contains("https://"), "no external url " + lang)
		_chk(e, not h.contains("position:fixed"), "no fixed positioning")
		_chk(e, not h.contains("<script"), "no script")
	return e


func test_unknown_episode() -> Array:
	var e: Array = []
	_chk(e, LG.html("nope") == "" and LG.text("nope") == "" and (LG.plan("nope") as Dictionary).is_empty(), "unknown episode gives empty output")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var f := FileAccess.open("res://src/data/ui/lesson.json", FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text())
	_chk(e, d is Dictionary, "lesson.json parses")
	if d is Dictionary:
		for k in d:
			_chk(e, str(k).begins_with("lsn_"), "prefix lsn_: " + str(k))
			_chk(e, str(d[k].get("vi", "")) != "" and str(d[k].get("en", "")) != "", "vi and en for " + str(k))
			_chk(e, _loc._ui.has(k), "Loc loaded " + str(k))
	for k in ["timeline_title", "fc_title", "cq_title", "kind_true", "kind_legend", "kind_fiction"]:
		_chk(e, _loc._ui.has(k), "existing key present " + k)
	return e
