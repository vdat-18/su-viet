extends SceneTree
## Headless tests for src/core/seasons.gd (pure date logic; the save is not touched).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/seasons_tests.gd --quit-after 3000

var S: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	S = load("res://src/core/seasons.gd")
	var tests: Array[Callable] = [t_tet_2030, t_national_day, t_empty, t_soon, t_tet_window, t_table_years, t_year_wrap, t_content, t_junk, t_ui_keys]
	for t in tests:
		var errs: Array = t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _d(y: int, m: int, d: int) -> Dictionary:
	return {"y": y, "m": m, "d": d}


func t_national_day() -> Array:
	var r: Dictionary = S.active(_d(2026, 9, 2))
	if r.is_empty() or r["id"] != "quoc_khanh_2_9" or r["soon"]:
		return ["2026-09-02 should be quoc_khanh_2_9 now: %s" % str(r.get("id"))]
	var r2: Dictionary = S.active({"year": 2026, "month": 9, "day": 2})
	return [] if r2.get("id", "") == "quoc_khanh_2_9" else ["Time-style date dict not accepted"]


func t_empty() -> Array:
	return [] if (S.active(_d(2026, 6, 15)) as Dictionary).is_empty() else ["2026-06-15 should be empty"]


func t_soon() -> Array:
	var e: Array = []
	var r: Dictionary = S.active(_d(2026, 8, 30))
	if r.get("id", "") != "quoc_khanh_2_9" or not r["soon"] or r["days_to"] != 3:
		e.append("30/8 should be 2/9 soon in 3 days: %s" % str(r.get("id")))
	if not (S.active(_d(2026, 8, 29)) as Dictionary).is_empty():
		e.append("29/8 is 4 days before: empty")
	var r2: Dictionary = S.active(_d(2026, 4, 30))
	if r2.get("id", "") != "giai_phong_30_4" or r2["soon"]:
		e.append("30/4 now beats 1/5 soon")
	return e


func t_tet_window() -> Array:
	var e: Array = []
	for dd in [17, 18, 19, 20, 21, 22]:
		if S.active(_d(2026, 2, dd)).get("id", "") != "tet_nguyen_dan":
			e.append("2026-02-%d should be Tet" % dd)
	if not (S.active(_d(2026, 2, 23)) as Dictionary).is_empty():
		e.append("mung 7 is outside")
	if S.active(_d(2026, 2, 14)).get("id", "") != "tet_nguyen_dan":
		e.append("3 days before Tet is soon")
	return e


## Vietnam counts the lunar calendar at UTC+7: Tet 2030 is 2 February (3 February in China).
func t_tet_2030() -> Array:
	var table: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/seasons.json"))
	for ev: Dictionary in table["events"]:
		if ev["id"] == "tet_nguyen_dan":
			var d: Array = ev["rule"]["start"]["2030"]
			return [] if int(d[0]) == 2 and int(d[1]) == 2 else ["Tet 2030 is %s" % str(d)]
	return ["no Tet event"]


func t_table_years() -> Array:
	var e: Array = []
	var ys: Array = S.table_years()
	for y in [2026, 2027, 2028, 2029, 2030]:
		if not ys.has(y):
			e.append("table lacks %d" % y)
	for ev: Dictionary in S.all():
		if ev["rule"]["type"] != "lunar":
			continue
		for y in [2026, 2027, 2028, 2029, 2030]:
			var o: Dictionary = S.occurrence(ev, y)
			if o.is_empty():
				e.append("%s has no %d" % [ev["id"], y])
	return e


func t_year_wrap() -> Array:
	var r: Dictionary = S.active(_d(2026, 12, 30))
	var e: Array = []
	if r.get("id", "") != "tet_duong_lich" or not r["soon"] or r["year"] != 2027:
		e.append("30/12 should show New Year soon (year 2027): %s" % str(r))
	if S.day_num(1970, 1, 1) != 0 or S.day_num(2000, 3, 1) != 11017:
		e.append("day_num wrong")
	return e


func t_content() -> Array:
	var e: Array = []
	var ids: Dictionary = {}
	for ev: Dictionary in S.all():
		var id := str(ev["id"])
		if ids.has(id):
			e.append("duplicate id " + id)
		ids[id] = true
		if not ev.get("draft", false):
			e.append(id + ": must carry draft:true until reviewed")
		for k in ["title", "story"]:
			for l in ["vi", "en"]:
				if str(ev[k].get(l, "")) == "":
					e.append("%s: %s.%s empty" % [id, k, l])
		var q: Dictionary = ev["quiz"]
		if (q["choices"] as Array).size() != 3 or int(q["correct"]) < 0 or int(q["correct"]) > 2:
			e.append(id + ": quiz needs 3 choices and a correct index 0..2")
		for l in ["vi", "en"]:
			if str(q["why"].get(l, "")) == "" or str(q["q"].get(l, "")) == "":
				e.append("%s: quiz text %s empty" % [id, l])
		if str(ev.get("badge", "")) == "":
			e.append(id + ": no badge id")
	if ids.size() != 9:
		e.append("expected 9 events, got %d" % ids.size())
	return e


func t_junk() -> Array:
	var e: Array = []
	if not (S.active({}) as Dictionary).is_empty():
		e.append("empty date must give {}")
	if not (S.active(_d(2026, 13, 40)) as Dictionary).is_empty():
		e.append("bad date must give {}")
	if not (S.active(_d(2040, 6, 1)) as Dictionary).is_empty():
		e.append("uncovered year in June: {}")
	return e


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/season.json"))
	for k in ["se_title", "se_card_head_now", "se_card_head_soon", "se_soon_tomorrow", "se_soon_days", "se_done_tag", "se_none", "se_quiz_head", "se_right", "se_wrong", "se_why", "se_finished", "se_draft", "se_to_menu"]:
		if not d.has(k):
			e.append("missing ui key " + k)
	return e
