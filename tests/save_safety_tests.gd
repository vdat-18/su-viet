extends SceneTree
## Headless tests for save safety: corrupt / wrong-typed saves, atomic writes, backups, growth caps, the
## transfer code (old codes still decode, per-game results travel), profiles with a damaged index and
## the screen-time write rate.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/save_safety_tests.gd --quit-after 3000
## The real save and profiles.json are never touched: everything lives in user://_ss_tests/.

var Transfer: GDScript = null  # loaded after the autoloads exist (a preload would not compile under -s)
var Profiles: GDScript = null
var Playtime: GDScript = null
const DIR := "user://_ss_tests/"

var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	Transfer = load("res://src/core/transfer.gd")
	Profiles = load("res://src/core/profiles.gd")
	Playtime = load("res://src/core/playtime.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var saved_dir: String = Profiles.dir
	var loc: Node = root.get_node("Loc")
	var saved_lang: String = loc.lang
	var saved_bi: bool = loc.bilingual
	Profiles.dir = DIR
	var tests: Array[Callable] = [
		test_corrupt_files, test_backup_restore, test_wrong_types, test_huge_values, test_failed_write,
		test_atomic_write, test_transfer_old_code, test_transfer_extras, test_transfer_bad_extras, test_transfer_later_keys,
		test_profiles_corrupt_index, test_profiles_delete, test_empty_save_recovers, test_profiles_playtime, test_transfer_type_guard, test_playtime_rate, test_run_tests_sh,
	]
	for t in tests:
		_reset_dir()
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_reset_dir()
	DirAccess.remove_absolute(DIR)
	Profiles.dir = saved_dir
	_save.d = saved
	_save.path = saved_path
	_save._dirty = false
	loc.lang = saved_lang
	loc.bilingual = saved_bi
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _reset_dir() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var da := DirAccess.open(DIR)
	for f in da.get_files():
		da.remove(f)
	_save.path = DIR + "save.json"
	_save.d = _save._defaults()
	_save._dirty = false
	_save.failed = false


func _write(name: String, text: String) -> void:
	var f := FileAccess.open(DIR + name, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _read(name: String) -> String:
	return FileAccess.get_file_as_string(DIR + name)


func _has(name: String) -> bool:
	return FileAccess.file_exists(DIR + name)


func test_corrupt_files() -> Array:
	var errs: Array = []
	var cases := {"trunc": '{"merit": 5, "done": {"e1": tr', "arr": "[1,2,3]", "str": '"hello"', "null": "null"}
	for c in cases:
		_write("save.json", cases[c])
		_save.load_profile(DIR + "save.json")
		if int(_save.d["merit"]) != 0 or not (_save.d["done"] is Dictionary):
			errs.append("%s: defaults expected" % c)
		if not _has("save.json.bad") or _read("save.json.bad") != cases[c]:
			errs.append("%s: bad copy not kept" % c)
		if _save.recovered != "corrupt":
			errs.append("%s: recovered=%s" % [c, _save.recovered])
		DirAccess.remove_absolute(DIR + "save.json.bad")
	# an empty or missing file is not an error
	_write("save.json", "")
	_save.load_profile(DIR + "save.json")
	if _save.recovered != "":
		errs.append("empty file flagged")
	# a corrupt file is not rotated into .bak by the first save, and the bad copy survives
	_write("save.json", "{oops")
	_save.load_profile(DIR + "save.json")
	_save.mark_done("e1", 2)
	if _has("save.json.bak"):
		errs.append("corrupt file rotated into .bak")
	if not _has("save.json.bad"):
		errs.append("bad copy lost after save")
	if not _save.episode_done("e1"):
		errs.append("win not recorded")
	return errs


func test_backup_restore() -> Array:
	var errs: Array = []
	_save.set_v("merit", 7)
	_save.save()
	_save.set_v("merit", 9)
	_save.save()
	if not _has("save.json.bak"):
		errs.append("no .bak after second save")
	_write("save.json", '{"merit": 9, "do')  # crash mid-write simulated
	_save.load_profile(DIR + "save.json")
	if _save.recovered != "restored" or int(_save.d["merit"]) != 7:
		errs.append("not restored from .bak: %s %s" % [_save.recovered, _save.d["merit"]])
	# main file missing, .bak present
	DirAccess.remove_absolute(DIR + "save.json")
	_save.load_profile(DIR + "save.json")
	if int(_save.d["merit"]) != 7:
		errs.append("missing main file did not use .bak")
	return errs


func test_wrong_types() -> Array:
	var errs: Array = []
	var bad := {"codex": "abc", "done": [], "seen": {}, "quiz": "a", "qlog": 3, "perm": [], "class_results": "x",
		"merit": "lots", "bilingual": null, "lang": 5, "music": "loud", "runs": null, "weapon": [], "stars": {"a": "x", "b": 2.0},
		"quiz2": 1}
	_write("save.json", JSON.stringify(bad))
	_save.load_profile(DIR + "save.json")
	var s: Node = _save
	if s.has_codex("x") or s.unlock_codex("none") or s.mark_seen("k") != true:
		errs.append("codex/seen methods misbehave")
	s.record_quiz("t", "q", true)
	if s.struggling():
		errs.append("struggling")
	if s.episode_done("e1"):
		errs.append("episode_done")
	s.mark_done("e1", 3)
	s.add_merit(4)
	if s.perm_level("x") != 0:
		errs.append("perm_level")
	s.add_class_result({"code": "c"})
	if int(s.d["merit"]) != 4 or not (s.d["weapon"] is String) or not (s.d["bilingual"] is bool):
		errs.append("core values not coerced")
	if typeof(s.d["stars"].get("b")) != TYPE_INT or s.d["stars"].has("a"):
		errs.append("stars values not cleaned")
	if str(s.d["lang"]) != "vi" and str(s.d["lang"]) != "en":
		errs.append("lang invalid")
	# nulls inside lists and dictionaries
	_write("save.json", JSON.stringify({"qlog": [null, 3, {"q": "a", "ok": true}], "quiz": {"t": null, "u": {"right": 1.0, "wrong": "z"}},
		"codex": [1, null, "a"], "done": {"e": true}}))
	_save.load_profile(DIR + "save.json")
	if (_save.d["qlog"] as Array).size() != 1 or (_save.d["quiz"] as Dictionary).size() != 0 or _save.d["codex"] != ["a"]:
		errs.append("element cleanup: %s" % [_save.d])
	return errs


func test_huge_values() -> Array:
	var errs: Array = []
	var qlog: Array = []
	for i in 1000:
		qlog.append({"q": "q%d" % i, "ok": true})
	var seen: Array = []
	for i in 6000:
		seen.append("s%d" % i)
	var other: Array = []
	for i in 9000:
		other.append(i)
	_write("save.json", JSON.stringify({"qlog": qlog, "seen": seen, "teacher_import": "x".repeat(200000),
		"zz_list": other, "merit": 1.0e30, "play_seconds": -1.0e30}))
	_save.load_profile(DIR + "save.json")
	var d: Dictionary = _save.d
	if (d["qlog"] as Array).size() != 300 or (d["qlog"][299] as Dictionary)["q"] != "q999":
		errs.append("qlog not capped to the newest 300")
	if (d["seen"] as Array).size() != 2000 or d["seen"][1999] != "s5999":
		errs.append("seen cap")
	if str(d["teacher_import"]).length() != 20000:
		errs.append("teacher_import cap %d" % str(d["teacher_import"]).length())
	if (d["zz_list"] as Array).size() != 5000:
		errs.append("unknown list cap")
	if int(d["merit"]) > 1000000000000 or float(d["play_seconds"]) < -1.0e12:
		errs.append("number clamp")
	# a growing list is capped at save time too
	for i in 3000:
		(_save.d["qlog"] as Array).append({"q": "n", "ok": false})
	_save.save()
	if (_save.d["qlog"] as Array).size() != 300:
		errs.append("qlog not capped at save")
	return errs


func test_failed_write() -> Array:
	var errs: Array = []
	var got := [0]
	var cb := func(): got[0] += 1
	_save.save_failed.connect(cb)
	_save.path = DIR + "nope/dir/save.json"  # folder does not exist: every write fails
	_save.set_v("merit", 3)
	_save.save()
	if not _save._dirty:
		errs.append("dirty flag cleared by a failed write")
	_save.save()
	if got[0] != 1:
		errs.append("save_failed emitted %d times" % got[0])
	_save.path = DIR + "save.json"  # storage is back: the retry writes it
	_save.save()
	if _save._dirty or _save.failed:
		errs.append("retry did not succeed")
	if not _has("save.json"):
		errs.append("file missing after retry")
	_save.save_failed.disconnect(cb)
	return errs


func test_atomic_write() -> Array:
	var errs: Array = []
	_save.set_v("merit", 12)
	_save.save()
	_save.set_v("merit", 13)
	_save.save()
	if _has("save.json.tmp"):
		errs.append("temp file left behind")
	var p: Variant = JSON.parse_string(_read("save.json"))
	if not (p is Dictionary) or int(p["merit"]) != 13:
		errs.append("main file not the latest")
	var b: Variant = JSON.parse_string(_read("save.json.bak"))
	if not (b is Dictionary) or int(b["merit"]) != 12:
		errs.append(".bak not the previous save")
	return errs


# ---- transfer

func _old_style_code(p: Dictionary) -> String:
	# exactly what the previous export_code produced: no "x" field
	return Transfer._build(p, {})


func test_transfer_old_code() -> Array:
	var errs: Array = []
	var code := _old_style_code({"merit": 40, "done": {"e1": true}, "stars": {"e1": 3}, "codex": ["a_b"]})
	var r: Dictionary = Transfer.decode(code)
	if not r["ok"] or int(r["data"]["merit"]) != 40 or r["data"].has("x"):
		errs.append("old code did not decode: %s" % [r])
	_save.set_v("merit", 1)
	_save.set_v("lang", "vi")
	Transfer.apply(r["data"])
	if int(_save.d["merit"]) != 40 or not _save.episode_done("e1"):
		errs.append("apply of an old code failed")
	return errs


func test_transfer_later_keys() -> Array:
	var errs: Array = []
	var want := {"secrets": ["ep01_hongbang"], "mastery": {"cung": {"wins": 3, "combo": 21, "dodges": 4}},
		"skill_marks": {"ep01_hongbang": ["dodge", "snag"]}, "bch_stars": {"play_n": 2}, "bch_best": {"play_n": 90}}
	for k: String in want:
		_save.d[k] = want[k].duplicate(true)
	var code: String = Transfer.export_code()
	for k: String in want:
		_save.d.erase(k)
	var r: Dictionary = Transfer.decode(code)
	if not r["ok"]:
		return ["decode failed: %s" % [r]]
	Transfer.apply(r["data"])
	for k: String in want:
		if _save.d.get(k) != want[k]:
			errs.append("%s not restored: %s" % [k, _save.d.get(k)])
	# an older code has none of these fields: the device keeps its own
	Transfer.apply({"merit": 5})
	for k: String in ["secrets", "mastery", "skill_marks"]:
		if _save.d.get(k) != want[k]:
			errs.append("old code changed %s" % k)
	# a new code from a device without them replaces, and undo brings them back
	for k: String in want:
		_save.d.erase(k)
	var empty: String = Transfer.export_code()
	for k: String in want:
		_save.d[k] = want[k].duplicate(true)
	Transfer.apply(Transfer.decode(empty)["data"])
	if not (_save.d.get("secrets", []) as Array).is_empty():
		errs.append("new code did not replace secrets")
	Transfer.apply(Transfer.decode(Transfer.undo_code())["data"])
	if _save.d.get("mastery") != want["mastery"]:
		errs.append("undo lost mastery")
	if Transfer.clean_field("mastery", {"cung": {"wins": -1}}) != null or Transfer.clean_field("skill_marks", {"e": "x"}) != null:
		errs.append("bad values accepted")
	return errs


func test_transfer_extras() -> Array:
	var errs: Array = []
	_save.set_v("m3_stars", {"l1": 3, "l2": 1})
	_save.set_v("mge_best", 12)
	_save.set_v("pot_best", {"a": 5})
	_save.set_v("merit", 21)
	_save.set_v("journal", {"x": 1})
	_save.set_v("nickname", "Bé")
	var code: String = Transfer.export_code()
	if int(Transfer.last_export["extras"]) != 3:
		errs.append("extras exported: %s" % [Transfer.last_export])
	var nc: Array = Transfer.not_carried()
	if not nc.has("journal") or nc.has("m3_stars") or nc.has("nickname") or nc.has("merit"):
		errs.append("not_carried wrong: %s" % [nc])
	if Transfer.warning_text() == "":
		errs.append("no warning text")
	var r: Dictionary = Transfer.decode(code)
	if not r["ok"] or not (r["data"].get("x") is Dictionary) or (r["data"]["x"] as Dictionary).size() != 3:
		errs.append("decode extras: %s" % [r])
		return errs
	_save.d.erase("m3_stars")
	_save.set_v("mge_best", 0)
	Transfer.apply(r["data"])
	if _save.d.get("m3_stars") != {"l2": 1, "l1": 3} and (_save.d.get("m3_stars") as Dictionary).get("l1") != 3:
		errs.append("m3_stars not restored")
	if int(_save.d.get("mge_best", 0)) != 12:
		errs.append("mge_best not restored")
	if not _save.d.has("journal"):
		errs.append("apply erased a key it does not own")
	return errs


func test_transfer_bad_extras() -> Array:
	var errs: Array = []
	var p := {"merit": 5}
	var raw := JSON.stringify({"v": 1, "p": p, "x": {"good_best": 4, "evil_key": 9, "big_best": 1.0e30, "nest_stars": {"a": {"b": 1}},
		"../x_best": 3, "ok_stars": {"a": 2}}}).to_utf8_buffer()
	var check := raw.get_string_from_utf8().sha256_text().substr(0, 8)
	var b64 := Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE)).replace("+", "-").replace("/", "_").replace("=", "")
	var r: Dictionary = Transfer.decode("SVT1.%d.%s.%s" % [raw.size(), check, b64])
	if not r["ok"]:
		return ["decode failed: %s" % [r]]
	var x: Dictionary = r["data"].get("x", {})
	if x.size() != 2 or not x.has("good_best") or not x.has("ok_stars"):
		errs.append("extras not filtered: %s" % [x])
	return errs


# ---- profiles

func test_profiles_corrupt_index() -> Array:
	var errs: Array = []
	_write("save.json", JSON.stringify({"nickname": "An", "merit": 11}))
	_write("save_2.json", JSON.stringify({"nickname": "Binh", "merit": 222}))
	_write("save_3.json", JSON.stringify({"nickname": "Chi", "merit": 3333}))
	for bad in ['{"active": 2, "list": [{"slot":', "[1]", "null", ""]:
		_write("profiles.json", bad)
		if Profiles.count() != 3:
			errs.append("index %s: count %d" % [bad.left(12), Profiles.count()])
		var s: int = Profiles.add("New")
		if s != 4:
			errs.append("add used slot %d" % s)
		for f in ["save.json", "save_2.json", "save_3.json"]:
			if not _has(f):
				errs.append("%s deleted by add (%s)" % [f, bad.left(8)])
		if int(JSON.parse_string(_read("save_2.json"))["merit"]) != 222:
			errs.append("save_2 changed")
		DirAccess.remove_absolute(DIR + "profiles.json")
	# a leftover save in a free slot is set aside, not deleted
	_write("profiles.json", JSON.stringify({"active": 1, "list": [{"slot": 1, "name": ""}]}))
	var s2: int = Profiles.add("Z")
	if s2 != 2 or not _has("save_2.json.orphan") or _has("save_2.json"):
		errs.append("leftover not set aside (slot %d)" % s2)
	# a deleted profile's playtest file is not inherited
	_write("playtest_3.json", "{}")
	Profiles.remove(2)
	var s3: int = Profiles.add("Y")
	_write("playtest_%d.json" % s3, "{}")
	Profiles.remove(s3)
	if _has("playtest_%d.json" % s3):
		errs.append("playtest file survived remove")
	# the index is written through a temp file
	if _has("profiles.json.tmp"):
		errs.append("index temp left")
	return errs


func test_profiles_delete() -> Array:
	var errs: Array = []
	_write("profiles.json", JSON.stringify({"active": 1, "list": [{"slot": 1, "name": "A"}, {"slot": 2, "name": "B"}]}))
	_write("save_2.json", JSON.stringify({"nickname": "B", "merit": 50, "music": 0.1}))
	_write("save.json", JSON.stringify({"nickname": "A", "merit": 10, "music": 0.9}))
	_save.load_profile(DIR + "save.json")
	if not Profiles.switch_to(2) or _save.path != DIR + "save_2.json" or absf(float(_save.d["music"]) - 0.1) > 0.001:
		errs.append("switch_to did not load slot 2")
	Profiles.delete_active_data()
	if _save.path != DIR + "save_2.json" or int(_save.d["merit"]) != 0:
		errs.append("active data not reset")
	if int(JSON.parse_string(_read("save.json"))["merit"]) != 10:
		errs.append("other pupil's save touched by delete_active_data")
	Profiles.delete_everything()
	if _save.path != DIR + "save.json" or not _has("save.json") or _has("save_2.json") or _has("profiles.json"):
		errs.append("delete_everything: path %s" % _save.path)
	if Profiles.count() != 1 or Profiles.active_slot() != 1:
		errs.append("index after delete_everything")
	var p: Variant = JSON.parse_string(_read("save.json"))
	if not (p is Dictionary):
		errs.append("Save left on an invalid file")
	return errs


func test_empty_save_recovers() -> Array:
	var errs: Array = []
	_save.load_profile(DIR + "save.json")
	_save.set_v("merit", 7)
	_save.save()
	_save.set_v("merit", 9)
	_save.save()  # .bak = merit 7
	_write("save.json", "")  # power loss: zero-byte file
	_save.load_profile(DIR + "save.json")
	if _save.recovered != "restored" or int(_save.d["merit"]) != 7:
		errs.append("empty file not restored from .bak: %s %s" % [_save.recovered, _save.d["merit"]])
	if _has("save.json.bad"):
		errs.append("a .bad copy was kept for an empty file")
	_save.set_v("merit", 8)
	_save.save()
	_save.set_v("merit", 10)
	_save.save()
	if int(JSON.parse_string(_read("save.json.bak"))["merit"]) != 8:
		errs.append(".bak not rotated from the restored good file")
	# empty file and no .bak: fresh defaults, .bak never created from the empty file
	DirAccess.remove_absolute(DIR + "save.json.bak")
	_write("save.json", "")
	_save.load_profile(DIR + "save.json")
	_save.set_v("merit", 1)
	_save.save()
	if _has("save.json.bak") and _read("save.json.bak") == "":
		errs.append("empty file rotated into .bak")
	return errs


func test_profiles_playtime() -> Array:
	var errs: Array = []
	_write("profiles.json", JSON.stringify({"active": 1, "list": [{"slot": 1, "name": "A"}, {"slot": 2, "name": "B"}]}))
	_write("save.json", JSON.stringify({"nickname": "A", "merit": 1}))
	_write("save_2.json", JSON.stringify({"nickname": "B", "merit": 2}))
	_write("playtest.csv", "x")
	_save.load_profile(DIR + "save.json")
	var pt: Node = Playtime.new()
	pt._ready()
	pt.tick(10.0)
	Profiles.switch_to(2)
	var a: Variant = JSON.parse_string(_read("save.json"))
	if not (a is Dictionary) or float(a.get("pt_seconds", 0.0)) < 9.9:
		errs.append("pending seconds not written to the first pupil: %s" % [a])
	if float(_save.d.get("pt_seconds", 0.0)) > 0.1:
		errs.append("pupil 2 got pupil 1's seconds")
	pt.tick(10.0)
	Profiles.delete_active_data()  # pupil 2 deleted: pending seconds dropped
	_save.flushing.emit()
	if float(_save.d.get("pt_seconds", 0.0)) > 0.1:
		errs.append("pending seconds survived delete_active_data")
	if not _has("playtest.csv"):
		errs.append("delete_active_data removed a shared csv")
	pt.tick(7.0)
	Profiles.remove(2)  # active slot removed: seconds must not land on pupil 1
	_save.flushing.emit()
	if float(_save.d.get("pt_seconds", 0.0)) > 10.5 or _save.path != DIR + "save.json":
		errs.append("removed pupil's seconds leaked: %s %s" % [_save.path, _save.d.get("pt_seconds")])
	_save.flushing.disconnect(pt._flush)
	pt.free()
	return errs


func test_transfer_type_guard() -> Array:
	var errs: Array = []
	_save.load_profile(DIR + "save.json")
	_save.set_v("a_best", 5)
	_save.set_v("b_stars", {"l": 1})
	_save.set_v("c_best", 3)
	Transfer.apply({"x": {"a_best": {"z": 1}, "b_stars": 4, "c_best": 9, "new_best": {"q": 1}, "n_best": 2}})
	if not (_save.d["a_best"] is int) or int(_save.d["a_best"]) != 5:
		errs.append("int key became %s" % [_save.d["a_best"]])
	if not (_save.d["b_stars"] is Dictionary):
		errs.append("dict key became %s" % [_save.d["b_stars"]])
	if int(_save.d["c_best"]) != 9 or int(_save.d.get("n_best", -1)) != 2:
		errs.append("valid extras not applied")
	if _save.d.has("new_best"):
		errs.append("new dict key accepted")
	return errs


# ---- screen-time write rate

func test_playtime_rate() -> Array:
	var errs: Array = []
	var pt: Node = Playtime.new()
	pt._ready()
	_save.d["pt_limit"] = 0
	_save._dirty = false
	for i in 200:  # 200 seconds of play
		pt.tick(1.0)
	if _save._dirty:
		errs.append("play time alone marked the save dirty")
	if float(_save.d.get("pt_seconds", 0.0)) < 150.0:
		errs.append("pt_seconds not handed over: %s" % _save.d.get("pt_seconds"))
	pt.tick(5.0)
	_save.flushing.emit()  # what pause / close / page hide do
	if not _save._dirty:
		errs.append("flush did not mark the save for writing")
	if float(_save.d["pt_seconds"]) < 204.0:
		errs.append("flush lost pending seconds: %s" % _save.d["pt_seconds"])
	_save.flushing.disconnect(pt._flush)
	pt.free()
	return errs


func test_run_tests_sh() -> Array:
	var errs: Array = []
	var t := FileAccess.get_file_as_string("res://tools/run_tests.sh")
	if t.contains('find "$APPDATA" -name'):
		errs.append("run_tests.sh still walks all of %APPDATA%")
	if not t.contains("maxdepth 1"):
		errs.append("run_tests.sh find is not limited to the top level")
	return errs
