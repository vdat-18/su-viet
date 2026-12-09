extends SceneTree
## Headless tests for src/core/hero_match.gd, src/data/hero_match.json, the hm_ strings and the screen
## (the real save is never written: the screen test points Save at a scratch file).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/hero_match_tests.gd --quit-after 3000

var K: GDScript = null
var _d: Dictionary
var _loc: Node
var _pass := 0
var _fail := 0


class FakeSave extends RefCounted:
	var d := {}
	func get_v(k: String, fallback: Variant = null) -> Variant:
		return d.get(k, fallback)
	func set_v(k: String, v: Variant) -> void:
		d[k] = v


func _initialize() -> void:
	await process_frame
	K = load("res://src/core/hero_match.gd")
	_loc = root.get_node("Loc")
	_d = K.load_all()
	var tests: Array[Callable] = [t_data, t_text, t_scoring, t_reachable, t_save, t_ui_keys, t_people_links]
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


func t_data() -> Array:
	var e: Array = []
	if not bool(_d.get("check", false)):
		e.append("data must stay flagged check:true until a teacher signs it off")
	var tids: Array = K.trait_ids(_d)
	if tids.size() < 5:
		e.append("%d traits" % tids.size())
	for t: Dictionary in K.traits(_d):
		if str(t.get("vi", "")) == "" or str(t.get("en", "")) == "":
			e.append("trait %s lacks vi/en" % t.get("id"))
	var qs: Array = K.questions(_d)
	if qs.size() != 8:
		e.append("%d questions, want 8" % qs.size())
	for q: Dictionary in qs:
		if str(q.get("vi", "")) == "" or str(q.get("en", "")) == "":
			e.append("%s: empty text" % q.get("id"))
		var a: Array = q["answers"]
		if a.size() != 4:
			e.append("%s: %d answers" % [q["id"], a.size()])
		for o: Dictionary in a:
			if str(o.get("vi", "")) == "" or str(o.get("en", "")) == "":
				e.append("%s: answer without vi/en" % q["id"])
			if (o["pts"] as Dictionary).is_empty():
				e.append("%s: answer without points" % q["id"])
			for t: String in o["pts"]:
				if not tids.has(t) or int(o["pts"][t]) <= 0:
					e.append("%s: bad points %s" % [q["id"], t])
	var hs: Array = K.heroes(_d)
	if hs.size() < 12 or hs.size() > 16:
		e.append("%d heroes, want 12-16" % hs.size())
	var seen := {}
	for h: Dictionary in hs:
		var id := str(h["id"])
		if seen.has(id):
			e.append("duplicate hero " + id)
		seen[id] = true
		for f: String in ["vi", "en", "facts_vi", "facts_en"]:
			if str(h.get(f, "")).strip_edges() == "":
				e.append("%s: empty %s" % [id, f])
		for t: String in h["w"]:
			if not tids.has(t):
				e.append("%s: unknown trait %s" % [id, t])
		var strong := 0
		for t: String in h["w"]:
			if int(h["w"][t]) >= 2:
				strong += 1
		if strong < 1:
			e.append("%s: no strong trait" % id)
	return e


func _sentences(s: String) -> int:
	var n := 0
	for m in RegEx.create_from_string("[.!?](\\s|$)").search_all(s):
		n += 1
	return n


func t_text() -> Array:
	var e: Array = []
	for h: Dictionary in K.heroes(_d):
		for l: String in ["facts_vi", "facts_en"]:
			var s := str(h[l])
			if s.find("\"") >= 0 or s.find("“") >= 0 or s.find("”") >= 0:
				e.append("%s %s contains a quotation (do not invent sayings)" % [h["id"], l])
			if _sentences(s) != 2:
				e.append("%s %s has %d sentences, want 2" % [h["id"], l, _sentences(s)])
	return e


func t_scoring() -> Array:
	var e: Array = []
	# deterministic and pure
	var a := [0, 1, 2, 3, 0, 1, 2, 3]
	if K.result(_d, a) != K.result(_d, a):
		e.append("result not deterministic")
	var tot: Dictionary = K.totals(_d, [0])
	if int(tot["u"]) != 2 or int(tot["k"]) != 1:
		e.append("totals for q1 answer 0 wrong: " + str(tot))
	var r: Array = K.rank(_d, a)
	if r.size() != K.heroes(_d).size():
		e.append("rank size")
	for i in r.size() - 1:
		if float(r[i]["score"]) < float(r[i + 1]["score"]) - 1e-9:
			e.append("rank not sorted")
	var res: Dictionary = K.result(_d, a)
	if res["hero"] == res["second"] or str(res["second"]) == "":
		e.append("second must be a different figure")
	if (res["why"] as Array).is_empty() or (res["why"] as Array).size() > 2:
		e.append("why should list 1-2 traits: " + str(res["why"]))
	# empty answers do not crash and fall to the first figure
	var z: Dictionary = K.result(_d, [])
	if z["hero"] != str(K.heroes(_d)[0]["id"]):
		e.append("no answers should give the first figure (stable tie order)")
	return e


## Every figure must be the winner for at least one of the 4^8 answer sets.
func t_reachable() -> Array:
	var e: Array = []
	var tids: Array = K.trait_ids(_d)
	var qs: Array = K.questions(_d)
	var hs: Array = K.heroes(_d)
	var wins := {}
	var n: int = int(pow(4, qs.size()))
	var ans: Array = []
	ans.resize(qs.size())
	for code in n:
		var c := code
		for i in qs.size():
			ans[i] = c % 4
			c /= 4
		var tot: Dictionary = K.totals(_d, ans)
		var best := ""
		var bs := -1.0
		for h: Dictionary in hs:
			var s: float = K.similarity(_d, tot, h)
			if s > bs + K.EPS:
				bs = s
				best = str(h["id"])
		wins[best] = int(wins.get(best, 0)) + 1
	for h: Dictionary in hs:
		if not wins.has(str(h["id"])):
			e.append("%s can never be the result" % h["id"])
	if tids.is_empty():
		e.append("no traits")
	print("  winners over %d answer sets: %s" % [n, str(wins)])
	return e


func t_save() -> Array:
	var e: Array = []
	var s := FakeSave.new()
	if not K.found(s).is_empty() or not K.saved(s).is_empty():
		e.append("fresh save is not empty")
	if not K.record(s, "le_loi", "nguyen_trai") or K.record(s, "le_loi", "ngo_quyen") or K.found(s).size() != 1:
		e.append("record must flag a new figure once")
	if str(K.saved(s)["last"]) != "le_loi" or str(K.saved(s)["second"]) != "ngo_quyen" or int(K.saved(s)["plays"]) != 2:
		e.append("last / second / plays wrong: " + str(K.saved(s)))
	for k: String in s.d:
		if k != "hero_match":
			e.append("key outside hero_match: " + k)
	return e


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/hero_match.json"))
	var src := FileAccess.get_file_as_string("res://src/ui/hero_match.gd")
	for m in RegEx.create_from_string("\"(hm_[a-z_]*[a-z])\"").search_all(src):
		if not d.has(m.get_string(1)):
			e.append("missing ui key " + m.get_string(1))
	for k: String in d:
		if not k.begins_with("hm_") or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("bad entry " + k)
	var dir := DirAccess.open("res://src/data/ui")
	for f in dir.get_files():
		if f == "hero_match.json" or not f.ends_with(".json"):
			continue
		var o: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/" + f))
		if o is Dictionary:
			for k: String in d:
				if (o as Dictionary).has(k):
					e.append("key %s also in %s" % [k, f])
	return e


func t_people_links() -> Array:
	var e: Array = []
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/people.json"))
	var ids := {}
	for x: Dictionary in (p as Dictionary)["people"]:
		ids[str(x["id"])] = true
	for h: Dictionary in K.heroes(_d):
		var pid := str(h.get("person", ""))
		if pid != "" and not ids.has(pid):
			e.append("%s links to unknown person %s" % [h["id"], pid])
	return e


func t_screen() -> Array:
	var e: Array = []
	var save: Node = root.get_node("Save")
	var old_path: String = save.path
	save.path = "user://hm_test_save.json"
	var ui: GDScript = load("res://src/ui/ui.gd")
	for size in [Vector2(1280, 720), Vector2(844, 390)]:
		var host := Control.new()
		host.theme = ui.make_theme()
		host.size = size
		root.add_child(host)
		var s: Control = load("res://src/ui/hero_match.gd").new()
		s.size = size
		host.add_child(s)
		for cfg: Array in [["vi", false], ["en", true]]:
			_loc.lang = cfg[0]
			_loc.bilingual = cfg[1]
			s.show_intro()
			await process_frame
			_check(s, "%s %s intro" % [size, cfg], e)
			s.start()
			for i in 8:
				await process_frame
				_check(s, "%s %s q%d" % [size, cfg, i], e)
				if s.find_child("Progress", true, false) == null or s.find_child("Answer3", true, false) == null:
					e.append("question %d lacks progress bar or answers" % i)
				s.answer(i % 4)
			await process_frame
			_check(s, "%s %s result" % [size, cfg], e)
			if s.find_child("HeroName", true, false) == null or s.find_child("Share", true, false) == null or s.find_child("Again", true, false) == null:
				e.append("result lacks hero name / share / again")
		host.queue_free()
		await process_frame
	_loc.lang = "vi"
	_loc.bilingual = false
	save.path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://hm_test_save.json"))
	return e.slice(0, 12)


func _check(s: Control, where: String, e: Array) -> void:
	for n in s.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and b.size.y < 55.0:
			e.append("%s: small button '%s' %s" % [where, b.text, str(b.size)])
