extends SceneTree
## Headless tests for src/core/home_province.gd, src/data/home_province.json, the qe_ strings and the screen.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/home_province_tests.gd --quit-after 3000

var K: GDScript = null
var _loc: Node
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	K = load("res://src/core/home_province.gd")
	_loc = root.get_node("Loc")
	var tests: Array[Callable] = [t_provinces, t_problems, t_coverage, t_matching, t_quiz, t_ui_keys]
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


func t_provinces() -> Array:
	var e: Array = []
	if not bool(K.data().get("check", false)):
		e.append("data must stay check:true until a teacher signs it off")
	if K.provinces().size() != 34:
		e.append("%d provinces, want 34" % K.provinces().size())
	var unchanged := 0
	var old_total := 0
	var cities := 0
	for p: Dictionary in K.provinces():
		if p.has("merged"):
			old_total += (p["merged"] as Array).size()
		else:
			unchanged += 1
			old_total += 1
		if str(p["kind"]) == "city":
			cities += 1
	if unchanged != 11:
		e.append("%d unchanged provinces, want 11" % unchanged)
	if old_total != 63:
		e.append("old provinces add up to %d, want 63" % old_total)
	if cities != 6:
		e.append("%d centrally run cities, want 6" % cities)
	# ids that old_names.json already uses must agree with its names
	var on: Dictionary = K._read("res://src/data/old_names.json").get("provinces", {})
	for pid: String in on:
		if str(pid).begins_with("_"):
			continue
		var p: Dictionary = K.province(pid)
		if p.is_empty():
			e.append("old_names province %s missing here" % pid)
		elif str(on[pid]["name"]["vi"]) != str(p["vi"]):
			e.append("name of %s differs from old_names.json" % pid)
	return e


func t_problems() -> Array:
	return K.problems()


func t_coverage() -> Array:
	var e: Array = []
	for pid: String in K.ids():
		var n: int = K.count_of(pid)
		var core: bool = K.has_core(pid)
		# either real content, or the UI shows the explicit "no data, please contribute" state
		if n == 0 and Loc_t("qe_empty") == "":
			e.append("%s: no content and no fallback text" % pid)
		if not core and K.facts_of(pid).is_empty():
			e.append("%s: neither heritage/people/events nor facts" % pid)
	var c: Dictionary = K.coverage(3)
	print("coverage: %d provinces, %d with >=3 items, %d with heritage/people/events" % [c["total"], c["with_min"], c["with_core"]])
	for pid: String in K.ids():
		if K.count_of(pid) < 3:
			print("  below 3 items: %s (%d)" % [pid, K.count_of(pid)])
	return e


func Loc_t(k: String) -> String:
	return _loc.t(k)


func t_matching() -> Array:
	var e: Array = []
	# every heritage.json site is mapped (none silently dropped)
	var h: Dictionary = K._read("res://src/data/heritage.json")
	var mapped: Dictionary = K.data().get("heritage", {})
	for s: Dictionary in h["sites"]:
		if not mapped.has(str(s["id"])):
			e.append("heritage site %s has no province" % s["id"])
	# the Hai Phong - Quang Ninh river site is listed under both
	if not K.heritage_of("haiphong").any(func(s): return s["id"] == "bach_dang") or not K.heritage_of("quangninh").any(func(s): return s["id"] == "bach_dang"):
		e.append("bach_dang must be in both provinces")
	# every game place is mapped
	var pl: Dictionary = K._read("res://src/data/places.json")
	for s: Dictionary in pl["places"]:
		if not K.data()["events"].has(str(s["id"])):
			e.append("place %s has no province" % s["id"])
	# merged names show old provinces
	if not (K.province("ninhbinh")["merged"] as Array).has("Nam Định"):
		e.append("ninhbinh merge list")
	return e


func t_quiz() -> Array:
	var e: Array = []
	for pid: String in K.ids():
		for sd in [1, 7, 12345]:
			var qs: Array = K.quiz(pid, sd)
			if qs.size() != 5:
				e.append("%s seed %d: %d questions" % [pid, sd, qs.size()])
				continue
			for q: Dictionary in qs:
				var opts: Array = q["options"]
				var seen := {}
				var oks := 0
				for o: Dictionary in opts:
					seen[str(o["text"]["vi"])] = true
					if o["ok"]:
						oks += 1
				if opts.size() != 4 or seen.size() != 4:
					e.append("%s: %s question has %d options, %d distinct" % [pid, q["kind"], opts.size(), seen.size()])
				if oks != 1 or not opts[q["answer"]]["ok"]:
					e.append("%s: %s question needs exactly one right answer" % [pid, q["kind"]])
	if JSON.stringify(K.quiz("hanoi", 5)) != JSON.stringify(K.quiz("hanoi", 5)):
		e.append("quiz is not deterministic for a seed")
	return e


func t_ui_keys() -> Array:
	var e: Array = []
	var f := FileAccess.open("res://src/data/ui/home_province.json", FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary):
		return ["strings file does not parse"]
	for k: String in d:
		if not k.begins_with("qe_"):
			e.append("key %s lacks qe_ prefix" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("%s: empty vi/en" % k)
	for r: String in K.REGIONS:
		if not d.has("qe_region_" + r):
			e.append("missing region string " + r)
	return e


func t_screen() -> Array:
	var e: Array = []
	var save: Node = root.get_node("Save")
	var old_path: String = save.path
	save.path = "user://hp_test_save.json"
	var ui: GDScript = load("res://src/ui/ui.gd")
	for size in [Vector2(1280, 720), Vector2(844, 390)]:
		var host := Control.new()
		host.theme = ui.make_theme()
		host.size = size
		root.add_child(host)
		var s: Control = load("res://src/ui/home_province.gd").new()
		s.size = size
		host.add_child(s)
		for cfg: Array in [["vi", false], ["en", true]]:
			_loc.lang = cfg[0]
			_loc.bilingual = cfg[1]
			s.show_home()
			await process_frame
			s.show_map()
			await process_frame
			for pid: String in ["hanoi", "laichau", "camau"]:
				s.show_profile(pid)
				await process_frame
				s.start_quiz(pid, 3)
				await process_frame
				for i in 5:
					if not s.answer(0):
						e.append("%s answer %d refused" % [pid, i])
					s.qi += 1
					s._show_question()
					await process_frame
	var seen: Variant = save.get_v("hp_seen", {})
	if not (seen is Dictionary) or (seen as Dictionary).size() != 3:
		e.append("hp_seen not recorded: %s" % str(seen))
	_loc.lang = "vi"
	_loc.bilingual = true
	save.path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://hp_test_save.json"))
	return e
