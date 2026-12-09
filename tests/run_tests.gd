extends SceneTree
## Headless unit tests for core logic.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/run_tests.gd --quit-after 3000
## Prints one PASS/FAIL line per test and a summary; exit code is non-zero when anything fails.
## The real save is never touched: Save is pointed at a scratch file and restored afterwards.

var Srs: GDScript = null
var Transfer: GDScript = null
var Classroom: GDScript = null
var Glossary: GDScript = null

const SCRATCH := "user://_unit_test_save.json"
## Entries of ui files that are data blobs, not {vi, en} strings.
const UI_BLOBS := ["yl_data"]

var _pass := 0
var _fail := 0
var _save: Node
var _data: Node
var _loc: Node
var _saved_d: Dictionary = {}
var _saved_path := ""


func _initialize() -> void:
	await process_frame   # let the autoloads run their _ready
	# loaded at run time: in -s mode autoload names only resolve once the tree exists
	Srs = load("res://src/core/srs.gd")
	Transfer = load("res://src/core/transfer.gd")
	Classroom = load("res://src/ui/classroom.gd")
	Glossary = load("res://src/core/glossary.gd")
	_save = root.get_node("Save")
	_data = root.get_node("Data")
	_loc = root.get_node("Loc")
	_saved_d = (_save.d as Dictionary).duplicate(true)
	_saved_path = str(_save.path)
	_save.path = SCRATCH
	_save.d = _save._defaults()

	var tests: Array[Callable] = [
		test_srs_day_number, test_srs_miss_schedule, test_srs_correct_advances, test_srs_early_not_skipped,
		test_srs_clock_back, test_srs_first_build,
		test_symbols_in_fonts, test_no_localhost_from_public_page, test_sound_miss_not_cached, test_transfer_roundtrip, test_transfer_rejects, test_transfer_ignores_unknown_and_secrets,
		test_classroom_lesson, test_classroom_lesson_tamper, test_classroom_result, test_classroom_result_tamper,
		test_classroom_junk,
		test_glossary_search, test_loc_fold, test_loc_keys_bilingual,
		test_save_scratch, test_save_codex_and_quiz,
		test_data_episodes_load, test_data_quiz, test_data_codex_refs,
	]
	for t in tests:
		_run(t)

	# restore the real state, remove the scratch file
	_save.d = _saved_d
	_save.path = _saved_path
	_save._dirty = false
	if FileAccess.file_exists(SCRATCH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH))
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _run(t: Callable) -> void:
	_save.d = _save._defaults()
	var before := _fail
	var msg: Array = t.call()   # each test returns a list of failure messages
	for m in msg:
		_fail += 1
		print("FAIL  %s: %s" % [t.get_method(), m])
	if _fail == before:
		_pass += 1
		print("PASS  %s" % t.get_method())


# small helper: collect failures
func _chk(errs: Array, cond: bool, what: String) -> void:
	if not cond:
		errs.append(what)


# ------------------------------------------------------------------ srs

func test_srs_day_number() -> Array:
	var e: Array = []
	var a: int = Srs.day_number({"year": 2025, "month": 3, "day": 10})
	var b: int = Srs.day_number({"year": 2025, "month": 3, "day": 11})
	_chk(e, b - a == 1, "consecutive days differ by 1")
	_chk(e, Srs.day_number({"year": 2025, "month": 3, "day": 1}) - Srs.day_number({"year": 2025, "month": 2, "day": 1}) == 28, "february 2025 has 28 days")
	return e


func test_srs_miss_schedule() -> Array:
	var e: Array = []
	_save.set_v(Srs.KEY, {})
	Srs.record("qx", false, 100)
	var c: Dictionary = Srs.cards()
	_chk(e, c.has("qx") and int(c["qx"]["stage"]) == 0 and int(c["qx"]["due"]) == 100, "miss -> stage 0 due today")
	Srs.record("", false, 100)
	_chk(e, not Srs.cards().has(""), "empty id ignored")
	return e


func test_srs_correct_advances() -> Array:
	var e: Array = []
	_save.set_v(Srs.KEY, {})
	Srs.record("qx", false, 100)
	Srs.record("qx", true, 100)   # stage 0 -> 1, due +3
	var c: Dictionary = Srs.cards()
	_chk(e, int(c["qx"]["stage"]) == 1 and int(c["qx"]["due"]) == 103, "stage 1 due +3 (got %s)" % str(c["qx"]))
	Srs.record("qx", true, 103)   # stage 1 -> 2, due +4 (3 + 4 = day 7 after the miss)
	c = Srs.cards()
	_chk(e, int(c["qx"]["stage"]) == 2 and int(c["qx"]["due"]) == 107, "stage 2 due +4 (got %s)" % str(c["qx"]))
	Srs.record("qx", true, 107)   # learnt
	_chk(e, not Srs.cards().has("qx"), "correct at last stage removes the card")
	Srs.record("qx", true, 200)   # unknown card, correct: no effect
	_chk(e, not Srs.cards().has("qx"), "correct answer for unknown card adds nothing")
	return e


func test_srs_early_not_skipped() -> Array:
	var e: Array = []
	_save.set_v(Srs.KEY, {"qy": {"stage": 1, "due": 105}})
	Srs.record("qy", true, 102)
	_chk(e, int(Srs.cards()["qy"]["stage"]) == 1, "early correct answer does not advance")
	Srs.record("qy", false, 102)
	_chk(e, int(Srs.cards()["qy"]["stage"]) == 0 and int(Srs.cards()["qy"]["due"]) == 102, "miss restarts schedule")
	return e


func test_srs_clock_back() -> Array:
	var e: Array = []
	_chk(e, Srs.is_due({"due": 50}, 50), "due today")
	_chk(e, Srs.is_due({"due": 40}, 50), "overdue")
	_chk(e, not Srs.is_due({"due": 53}, 50), "future not due")
	_chk(e, Srs.is_due({"due": 50 + Srs.MAX_WAIT + 1}, 50), "date too far ahead counts as due (clock moved back)")
	return e


func test_srs_first_build() -> Array:
	var e: Array = []
	_save.d.erase(Srs.KEY)
	_save.set_v("qlog", [{"q": "a", "ok": false}, {"q": "a", "ok": true}, {"q": "b", "ok": false}])
	var c: Dictionary = Srs.cards()
	_chk(e, c.has("b") and not c.has("a"), "built from log: only last-miss questions (got %s)" % str(c.keys()))
	return e


# ------------------------------------------------------------------ fonts

## The web build has no system fonts: every symbol the screens use must be in the bundled ones.
func test_symbols_in_fonts() -> Array:
	var e: Array = []
	var ui: GDScript = load("res://src/ui/ui.gd")
	ui.make_theme()
	for ch in "✓✔✘✕★▶▼▲◀●○◆◇■□☐△➜✎▾▴▬◉→←↑↓":
		for f: Font in [ui.FONT_BODY, ui.FONT_STRONG, ui.FONT_TITLE]:
			_chk(e, f.has_char(ch.unicode_at(0)), "missing " + ch)
	return e


# ------------------------------------------------------------------ tutor

func test_no_localhost_from_public_page() -> Array:
	var e: Array = []
	var t: GDScript = load("res://src/core/tutor.gd")
	_chk(e, not t.may_reach("http://127.0.0.1:8787", "vdat-18.github.io"), "public page called localhost")
	_chk(e, not t.may_reach("http://[::1]:8787", "example.com"), "public page called ::1")
	_chk(e, t.may_reach("http://127.0.0.1:8787", "localhost"), "local page may")
	_chk(e, t.may_reach("https://tutor.example.com", "vdat-18.github.io"), "remote proxy may")
	return e


# ------------------------------------------------------------------ sound

## A missing recording must not be remembered as missing: voice.pck is mounted later on the web.
func test_sound_miss_not_cached() -> Array:
	var e: Array = []
	var sfx: Node = root.get_node("Sfx")
	var path := "res://assets/audio/vo/not_there_yet.mp3"
	_chk(e, sfx._load(path) == null and not sfx._cache.has(path), "miss was cached")
	return e


# ------------------------------------------------------------------ transfer

func test_transfer_roundtrip() -> Array:
	var e: Array = []
	_save.set_v("codex", ["c01_son_tinh"])
	_save.set_v("done", {"ep01_hongbang": true})
	_save.set_v("stars", {"ep01_hongbang": 3})
	_save.set_v("merit", 1234)
	_save.set_v("weapon", "cung")
	_save.set_v("play_seconds", 12.5)
	_save.set_v("seasons_done", ["tet@2027"])
	_save.set_v("jigsaw_best", {"3x2": 4})
	_save.set_v("drum_best", 5)
	_save.set_v("qlog", [{"q": "q01_01", "ok": true}, {"q": "q01_02", "ok": false}])
	var code: String = Transfer.export_code()
	_chk(e, code.begins_with("SVT1."), "code prefix")
	var r: Dictionary = Transfer.decode(code)
	_chk(e, bool(r["ok"]), "decode ok (err %s)" % str(r.get("err")))
	if r["ok"]:
		var d: Dictionary = r["data"]
		_chk(e, int(d["merit"]) == 1234, "merit survives")
		_chk(e, (d["codex"] as Array) == ["c01_son_tinh"], "codex survives")
		_chk(e, int((d["stars"] as Dictionary)["ep01_hongbang"]) == 3, "stars survive")
		_chk(e, absf(float(d["play_seconds"]) - 12.5) < 0.001, "float survives")
		_chk(e, (d["qlog"] as Array).size() == 2, "qlog survives")
		_chk(e, (d.get("seasons_done", []) as Array) == ["tet@2027"] and int(d.get("drum_best", 0)) == 5 and int((d.get("jigsaw_best", {}) as Dictionary).get("3x2", 0)) == 4, "new progress survives")
	# whitespace/line breaks inside a pasted code are tolerated
	var spaced: String = code.substr(0, 20) + "\n " + code.substr(20)
	_chk(e, bool(Transfer.decode(spaced)["ok"]), "whitespace tolerated")
	return e


func test_transfer_rejects() -> Array:
	var e: Array = []
	_save.set_v("merit", 77)
	var code: String = Transfer.export_code()
	var bad: Array[String] = [
		"", "   ", "hello", "SVT1", "SVT1...", "SVT1.5.zz.abc", "SVT9.10.00000000.abcd",
		code.substr(0, code.length() / 2),        # truncated
		"x".repeat(30000),
		"SVT1.99999999.00000000.AAAA",
		"SVT1.10.00000000.!!!!",
	]
	for b in bad:
		var r: Dictionary = Transfer.decode(b)
		_chk(e, not bool(r["ok"]), "rejects '%s'" % b.left(24))
	# losing a few trailing characters, or gaining some, may still decode, but only to the SAME data
	var orig: Dictionary = Transfer.decode(code)
	for variant in [code.substr(0, code.length() - 3), code + "AAAA"]:
		var rv: Dictionary = Transfer.decode(variant)
		_chk(e, not bool(rv["ok"]) or rv["data"] == orig["data"], "trailing damage never changes the data")
	# wrong checksum
	var parts := code.split(".")
	var flipped := "0" if parts[2][0] != "0" else "1"
	var wrong := ".".join([parts[0], parts[1], flipped + parts[2].substr(1), parts[3]])
	var r2: Dictionary = Transfer.decode(wrong)
	_chk(e, not bool(r2["ok"]) and str(r2["err"]) == "tr_err_checksum", "wrong checksum -> tr_err_checksum (got %s)" % str(r2.get("err")))
	# flipped payload character
	var pl: String = parts[3]
	var i := pl.length() / 2
	var swapped := pl.substr(0, i) + ("A" if pl[i] != "A" else "B") + pl.substr(i + 1)
	var r3: Dictionary = Transfer.decode(".".join([parts[0], parts[1], parts[2], swapped]))
	_chk(e, not bool(r3["ok"]), "corrupted payload rejected")
	return e


func test_transfer_ignores_unknown_and_secrets() -> Array:
	var e: Array = []
	_save.set_v("merit", 5)
	_save.set_v("teacher_pin", "9999")
	_save.set_v("nickname", "Minh")
	var code: String = Transfer.export_code()
	var raw := code.split(".")
	# decode the payload by hand: it must not contain the PIN or nickname
	var b64: String = raw[3].replace("-", "+").replace("_", "/")
	while b64.length() % 4 != 0:
		b64 += "="
	var txt := Marshalls.base64_to_raw(b64).decompress(int(raw[1]), FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8()
	_chk(e, not txt.contains("9999") and not txt.contains("Minh") and not txt.contains("teacher_pin"), "no PIN or nickname in code")
	# clean_field strictness
	_chk(e, Transfer.clean_field("merit", "abc") == null, "string for int rejected")
	var h: Variant = Transfer.clean_field("heat", 99999)
	_chk(e, h == null or int(h) <= 1000, "heat out of range handled")
	return e


# ------------------------------------------------------------------ classroom

func test_classroom_lesson() -> Array:
	var e: Array = []
	var ids := ["ep01_hongbang", "ep04_haibatrung", "ep25_dienbienphu1954"]
	var code: String = Classroom.encode_lesson(ids, true)
	_chk(e, code.begins_with("SV-"), "lesson code prefix (%s)" % code)
	var d: Dictionary = Classroom.decode_lesson(code)
	_chk(e, bool(d["ok"]), "lesson decodes")
	if d["ok"]:
		_chk(e, (d["ids"] as Array) == ids, "episode ids round trip (got %s)" % str(d["ids"]))
		_chk(e, bool(d["story_ok"]), "story option round trip")
		_chk(e, str(d["code"]) == code, "canonical code equals encoded code")
	var d2: Dictionary = Classroom.decode_lesson(Classroom.encode_lesson(["ep02_aduongvuong"], false))
	_chk(e, bool(d2["ok"]) and not bool(d2["story_ok"]) and (d2["ids"] as Array) == ["ep02_aduongvuong"], "single episode, story off")
	var sloppy: String = code.to_lower().replace("-", " ")
	_chk(e, bool(Classroom.decode_lesson(sloppy)["ok"]), "sloppy typing accepted")
	_chk(e, Classroom.encode_lesson([], true) == "", "empty selection gives no code")
	_chk(e, Classroom.encode_lesson(["nope"], true) == "", "unknown id gives no code")
	_chk(e, Classroom.lesson_tag(code) >= 0, "lesson tag valid")
	_chk(e, Classroom.lesson_tag("SV-0000") == -1, "lesson tag of junk is -1")
	return e


func test_classroom_lesson_tamper() -> Array:
	var e: Array = []
	var want := ["ep01_hongbang", "ep04_haibatrung"]
	var code: String = Classroom.encode_lesson(want, true)
	var accepted := 0
	var tries := 0
	for i in code.length():
		if code[i] == "-":
			continue
		var cur := code[i]
		for ch in Classroom.ALPHABET:
			if ch == cur:
				continue
			var t: String = code.substr(0, i) + ch + code.substr(i + 1)
			tries += 1
			var r: Dictionary = Classroom.decode_lesson(t)
			if r["ok"] and (r["ids"] as Array) == want and bool(r["story_ok"]):
				accepted += 1
	_chk(e, accepted == 0, "%d of %d single-char edits still decode to the same lesson" % [accepted, tries])
	_chk(e, not bool(Classroom.decode_lesson(code.left(code.length() - 2))["ok"]), "truncated code rejected")
	return e


func _result(nick: String, code: String) -> String:
	return Classroom.encode_result(nick, code, "ep01_hongbang", {"win": true, "watched": false, "stars": 2, "right": 3, "total": 4, "wrong": ["q01_02"]})


func test_classroom_result() -> Array:
	var e: Array = []
	var lesson: String = Classroom.encode_lesson(["ep01_hongbang"], true)
	var rc: String = _result("Minh An", lesson)
	_chk(e, rc != "" and rc.begins_with("MINHAN-"), "result code nick readable (%s)" % rc)
	var d: Dictionary = Classroom.decode_result(rc)
	_chk(e, bool(d["ok"]), "result decodes")
	if d["ok"]:
		_chk(e, d["ep"] == "ep01_hongbang" and bool(d["win"]) and not bool(d["watched"]), "episode/win/watched")
		_chk(e, int(d["stars"]) == 2 and int(d["right"]) == 3 and int(d["total"]) == 4, "stars/right/total")
		_chk(e, int(d["tag"]) == Classroom.lesson_tag(lesson), "lesson tag matches")
		_chk(e, (d["wrong"] as Array) == ["q01_02"], "wrong question list (got %s)" % str(d["wrong"]))
	_chk(e, bool(Classroom.decode_result("  " + rc.to_lower() + "  ")["ok"]), "case and spaces tolerated")
	_chk(e, Classroom.encode_result("A", lesson, "ep01_hongbang", {}) == "", "nickname too short -> no code")
	_chk(e, Classroom.encode_result("Minh", "SV-0000", "ep01_hongbang", {}) == "", "bad lesson code -> no code")
	var nick: String = Classroom.clean_nick("Nguyễn Đức Minh 123")
	_chk(e, nick == "NGUYENDU", "clean_nick folds and cuts (got %s)" % nick)
	return e


func test_classroom_result_tamper() -> Array:
	var e: Array = []
	var lesson: String = Classroom.encode_lesson(["ep01_hongbang"], true)
	var rc: String = _result("Minh", lesson)
	var dash := rc.find("-")
	var same := 0
	for i in range(dash + 1, rc.length()):
		if rc[i] == "-":
			continue
		var cur := rc[i]
		for ch in Classroom.ALPHABET:
			if ch == cur:
				continue
			var t: String = rc.substr(0, i) + ch + rc.substr(i + 1)
			var r: Dictionary = Classroom.decode_result(t)
			if r["ok"] and int(r["stars"]) == 2 and int(r["right"]) == 3 and (r["wrong"] as Array) == ["q01_02"] and r["nick"] == "MINH":
				same += 1
	_chk(e, same == 0, "%d single-char edits decode to identical result" % same)
	var forged: String = "ANNA" + rc.substr(dash)
	_chk(e, not bool(Classroom.decode_result(forged)["ok"]), "nickname swap rejected")
	var rc2: String = Classroom.encode_result("Minh", lesson, "ep01_hongbang", {"win": true, "stars": 3, "right": 4, "total": 4, "wrong": []})
	var spliced: String = rc2.left(rc2.length() - 2) + rc.right(2)
	_chk(e, not bool(Classroom.decode_result(spliced)["ok"]), "spliced checksum rejected")
	return e


func test_classroom_junk() -> Array:
	var e: Array = []
	var junk: Array[String] = ["", "-", "--", "A-", "AB-", "SV-", "SV", "!!!!", "😀😀", "MINH-0000", "MINH-ZZZZZ-ZZZZZ-ZZZZZ", "\t\n", "x".repeat(2000)]
	for j in junk:
		var l: Dictionary = Classroom.decode_lesson(j)
		var r: Dictionary = Classroom.decode_result(j)
		_chk(e, not bool(l["ok"]), "lesson junk '%s' rejected" % j.left(12))
		_chk(e, not bool(r["ok"]), "result junk '%s' rejected" % j.left(12))
	return e


# ------------------------------------------------------------------ glossary / loc

func test_glossary_search() -> Array:
	var e: Array = []
	var all: Array = Glossary.all()
	_chk(e, all.size() > 10, "glossary loaded (%d terms)" % all.size())
	if all.is_empty():
		return e
	var tested := 0
	for t in all.slice(0, 40):
		var vi := str(t["vi"])
		var plain: String = _loc.fold(vi)
		if plain == vi.to_lower():
			continue   # no diacritics: nothing to test
		tested += 1
		var hit := false
		for r in Glossary.search(plain):
			if r["id"] == t["id"]:
				hit = true
				break
		_chk(e, hit, "search '%s' finds '%s'" % [plain, vi])
		var hit2 := false
		for r in Glossary.search(vi.to_upper()):
			if r["id"] == t["id"]:
				hit2 = true
				break
		_chk(e, hit2, "upper-case search finds '%s'" % vi)
	_chk(e, tested > 0, "some diacritic terms were tested")
	_chk(e, Glossary.search("").size() == all.size(), "empty query lists everything")
	_chk(e, Glossary.search("zzzzqqqq").is_empty(), "nonsense query finds nothing")
	return e


func test_loc_fold() -> Array:
	var e: Array = []
	var s: String = _loc.fold("Đại Việt Quốc")
	_chk(e, s == "dai viet quoc", "fold sentence (got %s)" % s)
	_chk(e, _loc.fold("Nguyễn Trãi") == "nguyen trai", "fold name")
	_chk(e, _loc.fold("abc 123") == "abc 123", "ascii unchanged")
	_chk(e, _loc.fold("") == "", "empty")
	return e


func _read_json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func test_loc_keys_bilingual() -> Array:
	var e: Array = []
	var files: Array[String] = ["res://src/data/ui.json"]
	for f in DirAccess.get_files_at("res://src/data/ui"):
		if f.ends_with(".json"):
			files.append("res://src/data/ui/" + f)
	var total := 0
	for path in files:
		var d: Variant = _read_json(path)
		if not (d is Dictionary):
			e.append("%s is not a JSON object" % path)
			continue
		for k: String in d:
			if k in UI_BLOBS:
				continue
			total += 1
			var v: Variant = d[k]
			if not (v is Dictionary):
				e.append("%s: %s is not {vi,en}" % [path.get_file(), k])
				continue
			for l in ["vi", "en"]:
				if str(v.get(l, "")).strip_edges() == "":
					e.append("%s: %s missing '%s'" % [path.get_file(), k, l])
	_chk(e, total > 300, "many ui strings found (%d)" % total)
	# Loc itself: a known key resolves in both languages, an unknown key falls back to itself
	var old_lang: String = _loc.lang
	_loc.lang = "en"
	var en := str(_loc.t("tr_err_empty"))
	_loc.lang = "vi"
	var vi := str(_loc.t("tr_err_empty"))
	_loc.lang = old_lang
	_chk(e, en != "tr_err_empty" and vi != "tr_err_empty" and en != vi, "Loc.t resolves vi and en")
	_chk(e, _loc.t("___no_such_key___") == "___no_such_key___", "unknown key falls back to key")
	return e


# ------------------------------------------------------------------ save (scratch file)

func test_save_scratch() -> Array:
	var e: Array = []
	_chk(e, str(_save.path) == SCRATCH, "Save is on the scratch path")
	_save.set_v("merit", 10)
	_save.add_merit(5)
	_chk(e, int(_save.get_v("merit")) == 15, "add_merit")
	_chk(e, _save.get_v("nope", 42) == 42, "get_v fallback")
	_save.mark_done("ep01_hongbang", 2)
	_save.mark_done("ep01_hongbang", 1)
	_chk(e, _save.episode_done("ep01_hongbang") and int(_save.d["stars"]["ep01_hongbang"]) == 2, "stars keep the best")
	_chk(e, FileAccess.file_exists(SCRATCH), "scratch file written")
	var back: Variant = _read_json(SCRATCH)
	_chk(e, back is Dictionary and int(back.get("merit", -1)) == 15, "saved file reads back")
	_save.reset_all()
	_chk(e, int(_save.get_v("merit")) == 0 and not _save.episode_done("ep01_hongbang"), "reset_all")
	_chk(e, not _save.in_class(), "not in class by default")
	_save.set_v("class_lesson", "SV-ABCD")
	_chk(e, _save.in_class(), "in_class when lesson stored")
	_save.add_class_result({"code": "X"})
	_save.add_class_result({"code": "X"})
	_chk(e, (_save.d["class_results"] as Array).size() == 1, "class result deduplicated")
	return e


func test_save_codex_and_quiz() -> Array:
	var e: Array = []
	var any_id := ""
	for id in _data.codex:
		any_id = str(id)
		break
	_chk(e, any_id != "", "codex has cards")
	_chk(e, _save.unlock_codex(any_id), "unlock new card")
	_chk(e, not _save.unlock_codex(any_id), "unlock twice is a no-op")
	_chk(e, _save.has_codex(any_id), "has_codex")
	_chk(e, not _save.unlock_codex("no_such_card"), "unknown card not unlocked")
	_chk(e, _save.mark_seen("k") and not _save.mark_seen("k"), "mark_seen once")
	for i in 5:
		_save.record_quiz("t", "q%d" % i, false)
	_chk(e, _save.struggling(), "struggling after many misses")
	for i in 10:
		_save.record_quiz("t", "r%d" % i, true)
	_chk(e, not _save.struggling(), "not struggling after many hits")
	for i in 400:
		_save.record_quiz("t", "z%d" % i, true)
	_chk(e, (_save.d["qlog"] as Array).size() <= 300, "qlog capped at 300")
	return e


# ------------------------------------------------------------------ data integrity

func _episode_files() -> Array:
	var idx: Variant = _read_json("res://src/data/episodes/index.json")
	return idx if idx is Array else []


func test_data_episodes_load() -> Array:
	var e: Array = []
	var ids := _episode_files()
	_chk(e, ids.size() >= 20, "episode index lists episodes (%d)" % ids.size())
	for id in ids:
		var p := "res://src/data/episodes/%s.json" % id
		_chk(e, FileAccess.file_exists(p), "%s exists" % id)
		var ep: Variant = _read_json(p)
		if not (ep is Dictionary):
			e.append("%s does not parse" % id)
			continue
		_chk(e, ep.get("id") == id, "%s id matches file name" % id)
		for k in ["era", "year", "title", "blurb", "objective", "art", "mode", "intro", "outro", "codex", "quiz"]:
			_chk(e, ep.has(k), "%s has %s" % [id, k])
		_chk(e, _data.episode_by_id.has(id), "%s loaded by Data" % id)
	_chk(e, _data.episodes.size() == ids.size(), "Data loaded all episodes (%d of %d)" % [_data.episodes.size(), ids.size()])
	return e


func test_data_quiz() -> Array:
	var e: Array = []
	var seen := {}
	for q in _data.quiz:
		var id := str(q.get("id", ""))
		_chk(e, id != "" and not seen.has(id), "quiz id unique: %s" % id)
		seen[id] = true
		var ch: Variant = q.get("choices")
		if not (ch is Array) or (ch as Array).size() < 2:
			e.append("%s has no choices" % id)
			continue
		var a: Variant = q.get("answer")
		_chk(e, (a is int or a is float) and float(a) == int(a) and int(a) >= 0 and int(a) < (ch as Array).size(), "%s answer index in range (%s)" % [id, str(a)])
		for c in ch:
			_chk(e, c is Dictionary and str(c.get("vi", "")) != "" and str(c.get("en", "")) != "", "%s choice bilingual" % id)
		_chk(e, q.get("q") is Dictionary and str(q["q"].get("vi", "")) != "" and str(q["q"].get("en", "")) != "", "%s question bilingual" % id)
	_chk(e, _data.quiz.size() > 100, "many questions (%d)" % _data.quiz.size())
	return e


func _collect_unlocks(node: Variant, out: Array) -> void:
	if node is Dictionary:
		for k in node:
			if k == "unlock" and node[k] is Array:
				out.append_array(node[k])
			elif k == "codex" and node[k] is String:
				out.append(node[k])
			else:
				_collect_unlocks(node[k], out)
	elif node is Array:
		for x in node:
			_collect_unlocks(x, out)


func test_data_codex_refs() -> Array:
	var e: Array = []
	for id in _episode_files():
		var ep: Variant = _read_json("res://src/data/episodes/%s.json" % id)
		if not (ep is Dictionary):
			continue
		var refs: Array = []
		for k in ep:
			if k != "codex":   # the cards themselves are not references
				_collect_unlocks(ep[k], refs)
		for r in refs:
			_chk(e, _data.codex.has(str(r)), "%s references unknown codex id %s" % [id, str(r)])
	return e
