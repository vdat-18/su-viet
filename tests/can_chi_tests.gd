extends SceneTree
## Headless tests for src/core/can_chi.gd, src/data/can_chi.json, the cc_ strings and the screen.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/can_chi_tests.gd --quit-after 3000

var K: GDScript = null
var _d: Dictionary
var _events: Array
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	K = load("res://src/core/can_chi.gd")
	_d = K.load_all()
	_events = K.build_events(root.get_node("Data").episodes, K.load_yearline())
	var tests: Array[Callable] = [t_known_years, t_cycle, t_element, t_reigns, t_events, t_quiz, t_hints, t_ui_keys]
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


func t_known_years() -> Array:
	var e: Array = []
	var known := {2000: "Canh Thìn", 1789: "Kỷ Dậu", 1945: "Ất Dậu", 1010: "Canh Tuất", 1288: "Mậu Tý", 1427: "Đinh Mùi", 1075: "Ất Mão",
		1077: "Đinh Tỵ", 938: "Mậu Tuất", 40: "Canh Tý", 1884: "Giáp Thân", 1954: "Giáp Ngọ", 1975: "Ất Mão", 1: "Tân Dậu", 4: "Giáp Tý",
		1976: "Bính Thìn", 2024: "Giáp Thìn", 1911: "Tân Hợi", 1930: "Canh Ngọ"}
	for y: int in known:
		var got: String = K.name_of(_d, y)
		if got != known[y]:
			e.append("%d: %s, want %s" % [y, got, known[y]])
	if K.animal(_d, 2000) != "Rồng" or K.animal(_d, 1789) != "Gà" or K.animal(_d, 1975) != "Mèo":
		e.append("animals wrong")
	if K.name_of(_d, 2000, "en") != "Canh Thin":
		e.append("en name")
	return e


func t_cycle() -> Array:
	var e: Array = []
	for y in range(1, 2100):
		if K.cycle(y) != K.cycle(y + 60):
			e.append("period 60 broken at %d" % y)
			break
		if K.can_idx(y) != (y + 6) % 10 or K.chi_idx(y) != (y + 8) % 12:
			e.append("formula mismatch at %d" % y)
			break
	if K.supported(_d, 0) or K.supported(_d, -100) or not K.supported(_d, 1) or K.supported(_d, 99999):
		e.append("supported range")
	if K.clamp_year(_d, -5) != 1 or K.clamp_year(_d, 99999) != K.max_year(_d):
		e.append("clamp")
	return e


func t_element() -> Array:
	var e: Array = []
	var want := {2000: "Kim", 1789: "Thổ", 1945: "Mộc", 1954: "Mộc", 1884: "Mộc", 1288: "Thổ", 2020: "Kim", 2022: "Thủy", 2023: "Thủy", 2025: "Mộc", 2026: "Hỏa"}
	for y: int in want:
		if not K.element(_d, y).begins_with(want[y]):
			e.append("%d: %s, want %s" % [y, K.element(_d, y), want[y]])
	return e


func t_reigns() -> Array:
	var e: Array = []
	var r: Dictionary = K.reign(_d, 1789)
	if r.is_empty() or r["id"] != "quang_trung" or r["n"] != 2:
		e.append("1789 should be Quang Trung year 2: %s" % str(r))
	var cases := {1010: ["ly_thai_to", 1], 1028: ["ly_thai_to", 19], 1288: ["tran_nhan_tong_2", 4], 1428: ["le_thai_to", 1], 1460: ["le_thanh_tong_1", 1],
		1470: ["le_thanh_tong_2", 1], 1497: ["le_thanh_tong_2", 28], 1802: ["gia_long", 1], 1820: ["minh_mang", 1], 1840: ["minh_mang", 21]}
	for y: int in cases:
		var rr: Dictionary = K.reign(_d, y)
		if rr.is_empty() or rr["id"] != cases[y][0] or rr["n"] != cases[y][1]:
			e.append("%d: %s" % [y, str(rr)])
	for y: int in [1000, 1100, 1500, 1945, 2000, 40]:
		if not K.reign(_d, y).is_empty():
			e.append("%d should have no reign" % y)
	var prev := 0
	for x: Dictionary in _d["reigns"]:
		if int(x["from"]) <= prev or int(x["to"]) < int(x["from"]):
			e.append("reign table not ordered at %s" % x["id"])
		prev = int(x["to"])
		for l: String in ["vi", "en"]:
			if str(x["king"].get(l, "")) == "" or str(x["era"].get(l, "")) == "":
				e.append("reign %s missing %s" % [x["id"], l])
	if not bool(_d.get("check", false)):
		e.append("data must stay check:true")
	return e


func t_events() -> Array:
	var e: Array = []
	if _events.size() < 20:
		e.append("only %d events" % _events.size())
	var n: Array = K.near_events(_events, 1789)
	if n.is_empty() or n[0]["ev"]["id"] != "ep21_quangtrung1789" or n[0]["gap"] != 0:
		e.append("1789 first event: %s" % str(n))
	if n.size() > 3:
		e.append("more than 3 events")
	var far: Array = K.near_events(_events, 2090)
	if far.is_empty() or far.size() > 2 or int(far[0]["gap"]) <= 0:
		e.append("far year: %s" % str(far))
	for y in [1, 500, 1200, 1700, 2000, 2100]:
		var r: Array = K.near_events(_events, y)
		if r.is_empty() or r.size() > 3:
			e.append("%d: %d events" % [y, r.size()])
	return e


func t_quiz() -> Array:
	var e: Array = []
	var a: Array = K.make_quiz(_d, _events, 42)
	var b: Array = K.make_quiz(_d, _events, 42)
	var c: Array = K.make_quiz(_d, _events, 43)
	if a.size() != 5:
		e.append("%d questions" % a.size())
	if str(a) != str(b):
		e.append("same seed must give same quiz")
	if str(a) == str(c):
		e.append("different seeds should differ")
	for seed_v in range(1, 30):
		var qs: Array = K.make_quiz(_d, _events, seed_v)
		var ids := {}
		for q: Dictionary in qs:
			if ids.has(q["id"]):
				e.append("duplicate event in quiz %d" % seed_v)
			ids[q["id"]] = true
			var ch: Array = q["choices"]
			if ch.size() != 4 or ch.find(ch[q["answer"]]) != q["answer"]:
				e.append("bad choices")
			var uniq := {}
			for v in ch:
				uniq[v] = true
			if uniq.size() != 4:
				e.append("duplicate choices")
			var want: int = K.cycle(q["year"]) if q["kind"] == "canchi" else K.chi_idx(q["year"])
			if ch[q["answer"]] != want:
				e.append("wrong answer index (%s %d)" % [q["kind"], q["year"]])
		if e.size() > 6:
			break
	return e


func t_hints() -> Array:
	var h: Array = K.birth_hints(2026)
	if h.size() != 9 or h[0] != 2020 or h[8] != 2012:
		return ["hints: %s" % str(h)]
	return []


func t_ui_keys() -> Array:
	var e: Array = []
	var loc: Node = root.get_node("Loc")
	var f: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/can_chi.json"))
	if not f is Dictionary:
		return ["ui json invalid"]
	for k: String in f:
		for l: String in ["vi", "en"]:
			if str(f[k].get(l, "")) == "":
				e.append("%s missing %s" % [k, l])
		if loc.t(k) == k:
			e.append("Loc does not know %s" % k)
	return e


func t_screen() -> Array:
	var e: Array = []
	var loc: Node = root.get_node("Loc")
	var ui: GDScript = load("res://src/ui/ui.gd")
	for size in [Vector2(1280, 720), Vector2(844, 390)]:
		var host := Control.new()
		host.theme = ui.make_theme()
		host.size = size
		root.add_child(host)
		var s: Control = load("res://src/ui/can_chi.gd").new()
		s.size = size
		host.add_child(s)
		for cfg: Array in [["vi", false], ["en", true]]:
			loc.lang = cfg[0]
			loc.bilingual = cfg[1]
			for y in [2000, 1789, 1, 2100, 1010]:
				s.set_year(y)
				await process_frame
				_check(s, "%s %s %d" % [size, cfg, y], e)
			s._on_text("1945")
			if s._y != 1945:
				e.append("text input 1945 gave %d" % s._y)
			s._on_text("-50")
			if s._y != 1:
				e.append("negative input gave %d" % s._y)
			s._on_text("abc")
			if s._y != 1:
				e.append("junk input changed year")
			s.start_quiz()
			for i in 5:
				await process_frame
				_check(s, "%s quiz %d" % [size, i], e)
				var q: Dictionary = s._qs[i]
				s.answer(int(q["answer"]) if i % 2 == 0 else (int(q["answer"]) + 1) % 4)
				(s.find_child("QNext", true, false) as Button).pressed.emit()
			await process_frame
			if s._score != 3:
				e.append("score %d, want 3" % s._score)
			s.show_tool()
			await process_frame
		host.queue_free()
		await process_frame
	loc.lang = "vi"
	loc.bilingual = true
	return e.slice(0, 12)


func _check(s: Control, where: String, e: Array) -> void:
	for n in s.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and b.size.y < 55.0:
			e.append("%s: small button '%s' %s" % [where, b.text, str(b.size)])
