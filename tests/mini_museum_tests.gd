extends SceneTree
## Headless tests for "Bao tang cua em" (src/core/mini_museum.gd, src/ui/mini_museum.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/mini_museum_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var MM: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _fx: Node


func _initialize() -> void:
	await process_frame
	MM = load("res://src/core/mini_museum.gd")
	_save = root.get_node("Save")
	_fx = root.get_node("Fx")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_mini_museum_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_rooms_follow_episode_order, test_candidates, test_place_rules, test_stars_sanitize,
		test_ui_keys, test_screen_flow, test_new_museum_reseeds, test_room_double_tap,
		test_screen_view_and_cache,
	]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _ids() -> Array:
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/index.json"))
	return p if p is Array else []


func test_rooms_follow_episode_order() -> Array:
	var e: Array = []
	var last := 0
	var counts := [0, 0, 0]
	for id in _ids():
		var r: int = MM.room_of(str(id))
		if r < last:
			e.append("room goes backwards at %s" % id)
		last = r
		counts[r] += 1
	for r in 3:
		if counts[r] < MM.SHORTLIST_PER_ROOM:
			e.append("room %d has only %d episodes" % [r, counts[r]])
	if MM.room_of("ep11_bachdang938") != 1 or MM.room_of("ep08_khuc") != 0 or MM.room_of("ep21_quangtrung1789") != 2 \
			or MM.room_of("ep04b_champa") != 0 or MM.room_of("ep19c_namtien") != 1:
		e.append("spot checks of room_of failed")
	return e


func test_candidates() -> Array:
	var e: Array = []
	var all := _ids()
	var a: Array = MM.candidates(5, all, [])
	var b: Array = MM.candidates(5, all, [])
	for sd in 40:
		for cid in MM.candidates(sd, all, []):
			if str(cid).begins_with("ep04b") or str(cid).begins_with("ep04c"):
				e.append("spanning episode offered: %s" % cid)
	if a != b:
		e.append("same seed must give the same shortlist")
	if a.size() != 3 * MM.SHORTLIST_PER_ROOM:
		e.append("shortlist size %d" % a.size())
	var seen := {}
	var per := [0, 0, 0]
	for id in a:
		if seen.has(id):
			e.append("duplicate %s" % id)
		seen[id] = true
		per[MM.room_of(str(id))] += 1
	for r in 3:
		if per[r] != MM.SHORTLIST_PER_ROOM:
			e.append("room %d has %d in shortlist" % [r, per[r]])
	# unlocked episodes come first
	var unl: Array = ["ep11_bachdang938", "ep08_khuc", "ep21_quangtrung1789", "ep20_taysonraygam", "ep14_lythaito1010", "ep05_batrieu", "ep06_lynamde", "ep13_lehoan981"]
	var c: Array = MM.candidates(9, all, unl)
	for id in unl:
		if not c.has(id):
			e.append("unlocked %s should be shortlisted" % id)
	if MM.candidates(1, all, []) == MM.candidates(2, all, []) and MM.candidates(1, all, []) == MM.candidates(3, all, []):
		e.append("seeds should differ")
	return e


func test_place_rules() -> Array:
	var e: Array = []
	var items: Array = ["ep00_tiensu_dongson", "ep04_haibatrung", "ep11_bachdang938", "ep18_lamson1418", "ep21_quangtrung1789", "ep25_dienbienphu1954"]
	var m: Dictionary = MM.new_museum("heroes", items)
	var r: Dictionary = MM.place(m, "ep11_bachdang938", 0)
	if r["ok"] or int(r["state"]["mistakes"]) != 1 or (r["state"]["rooms"] as Dictionary).has("ep11_bachdang938"):
		e.append("wrong room must count a mistake and not place")
	if int(m["mistakes"]) != 0:
		e.append("place must not mutate its input")
	var ok: Dictionary = MM.place(r["state"], "ep11_bachdang938", 1)
	if not ok["ok"]:
		e.append("right room refused")
	var again: Dictionary = MM.place(ok["state"], "ep11_bachdang938", 0)
	if again["ok"] or int(again["state"]["mistakes"]) != 1:
		e.append("placing a placed item is ignored, not a mistake")
	var not_in: Dictionary = MM.place(m, "ep10_duongdinhnghe931", 1)
	if not_in["ok"] or int(not_in["state"]["mistakes"]) != 0:
		e.append("an unknown exhibit is ignored")
	var st: Dictionary = m
	for id in items:
		st = MM.place(st, id, MM.room_of(id))["state"]
	if not MM.complete(st) or MM.next_unplaced(st) != "":
		e.append("all placed should be complete")
	if MM.room_items(st, 0).size() != 2 or MM.room_items(st, 1).size() != 2 or MM.room_items(st, 2).size() != 2:
		e.append("room_items split")
	return e


func test_stars_sanitize() -> Array:
	var e: Array = []
	if MM.stars({"mistakes": 0}) != 3 or MM.stars({"mistakes": 2}) != 2 or MM.stars({"mistakes": 3}) != 1:
		e.append("stars thresholds")
	var all := _ids()
	var items: Array = ["ep00_tiensu_dongson", "ep04_haibatrung", "ep11_bachdang938", "ep18_lamson1418", "ep21_quangtrung1789", "ep25_dienbienphu1954"]
	var st: Dictionary = MM.new_museum("water", items)
	for id in items:
		st = MM.place(st, id, MM.room_of(id))["state"]
	if MM.sanitize(st, all).is_empty():
		e.append("a good museum must survive sanitize")
	if not MM.sanitize("junk", all).is_empty() or not MM.sanitize({}, all).is_empty():
		e.append("junk must give {}")
	var bad: Dictionary = st.duplicate(true)
	bad["rooms"]["ep11_bachdang938"] = 0
	if not MM.sanitize(bad, all).is_empty():
		e.append("a wrong room in the save must be rejected")
	var bad2: Dictionary = st.duplicate(true)
	bad2["theme"] = "nope"
	if not MM.sanitize(bad2, all).is_empty():
		e.append("unknown theme rejected")
	var bad3: Dictionary = st.duplicate(true)
	(bad3["items"] as Array)[0] = "ghost"
	if not MM.sanitize(bad3, all).is_empty():
		e.append("unknown exhibit rejected")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/mini_museum.json"))
	for k in d:
		if not str(k).begins_with("mmu_"):
			e.append("key without mmu_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	for t in MM.THEMES:
		if not d.has("mmu_theme_" + t):
			e.append("missing theme text %s" % t)
	for r in 3:
		if not d.has("mmu_room_%d" % r) or not d.has("mmu_room_span_%d" % r):
			e.append("missing room text %d" % r)
	var src := FileAccess.get_file_as_string("res://src/ui/mini_museum.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(mmu_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		if not m.get_string(1).ends_with("_") and not d.has(m.get_string(1)):
			e.append("UI uses missing key %s" % m.get_string(1))
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/mini_museum.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func _buttons(n: Node, out: Array = []) -> Array:
	for c in n.get_children():
		if c is Button:
			out.append(c)
		_buttons(c, out)
	return out


func test_screen_flow() -> Array:
	var e: Array = []
	_save.set_v("mmu_museum", {})
	var n: Control = await _open({"seed": 3})
	if not (n.call("saved_museum") as Dictionary).is_empty():
		e.append("no museum saved yet")
	n.call("start_new")
	n.call("choose_theme", "heroes")
	await process_frame
	# touch targets
	for b in _buttons(n):
		if (b as Button).visible and (b as Button).get_combined_minimum_size().y < 56.0 and not str((b as Button).text).begins_with("<"):
			e.append("button under 56 px: %s" % (b as Button).text)
	var short: Array = n.get("_short")
	# pick the first PICK ids; the 7th pick is refused
	for i in short.size():
		n.set("_idx", i)
		n.call("toggle_pick", short[i])
	var picked: Array = n.get("_picked")
	if picked.size() != MM.PICK:
		e.append("pick cap %d" % picked.size())
	await process_frame
	n.call("start_place")
	await process_frame
	var st: Dictionary = n.get("_state")
	var first: String = MM.next_unplaced(st)
	var wrong_room: int = (MM.room_of(first) + 1) % 3
	n.call("choose_room", first, wrong_room)
	await process_frame
	if int((n.get("_state") as Dictionary)["mistakes"]) != 1 or not str(n.get("_msg")).begins_with("Sai thời kỳ"):
		e.append("wrong room should give the Sai thoi ky hint, got '%s'" % n.get("_msg"))
	var guard := 0
	while MM.next_unplaced(n.get("_state")) != "" and guard < 20:
		guard += 1
		var id: String = MM.next_unplaced(n.get("_state"))
		n.call("choose_room", id, MM.room_of(id))
		await process_frame
	var saved: Dictionary = _save.get_v("mmu_museum", {})
	if saved.is_empty() or (saved["rooms"] as Dictionary).size() != MM.PICK or int(saved["mistakes"]) != 1:
		e.append("finished museum must be saved with its mistakes: %s" % str(saved))
	await _close(n)
	return e


func test_new_museum_reseeds() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 11})
	var s0: int = n.get("_seed")
	n.call("start_new")
	var a: Array = (n.get("_short") as Array).duplicate()
	if int(n.get("_seed")) != s0 + 1:
		e.append("start_new must bump _seed")
	n.call("start_new")
	if a == n.get("_short") and (n.get("_ids") as Array).size() > MM.SHORTLIST_PER_ROOM * 3:
		e.append("a second new museum showed the same shortlist")
	await _close(n)
	return e


func test_room_double_tap() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 3})
	n.call("start_new")
	n.call("choose_theme", "heroes")
	var short: Array = n.get("_short")
	for i in MM.PICK:
		n.call("toggle_pick", short[i])
	n.call("start_place")
	await process_frame
	var first: String = MM.next_unplaced(n.get("_state"))
	var wrong: int = (MM.room_of(first) + 1) % 3
	n.call("_tap_room", first, wrong)   # an immediate tap is ignored
	if int((n.get("_state") as Dictionary)["mistakes"]) != 0:
		e.append("a tap right after the screen was built must be ignored")
	await create_timer(0.7).timeout
	n.call("_tap_room", first, wrong)
	if int((n.get("_state") as Dictionary)["mistakes"]) != 1:
		e.append("a tap after the guard time must count")
	await _close(n)
	return e


func test_screen_view_and_cache() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 4, "mode": "view"})
	if (n.call("saved_museum") as Dictionary).is_empty():
		e.append("saved museum should reload and validate for this pupil")
	if _buttons(n).size() < 3:
		e.append("summary card needs back / again / home buttons")
	# walk the whole shortlist: art is loaded one at a time and the cache stays bounded
	n.call("start_new")
	n.call("choose_theme", "land")
	for i in (n.get("_short") as Array).size():
		n.set("_idx", i)
		n.call("show_pick")
		await process_frame
	var cached: int = (_fx.get("_tex") as Dictionary).size()
	if cached > 40:
		e.append("texture cache not bounded: %d" % cached)
	await _close(n)
	var m: Control = await _open({"mode": "view", "back": "menu"})
	await _close(m)
	return e
