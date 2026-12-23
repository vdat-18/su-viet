extends SceneTree
## Round 17 "screen-perf": bounded texture cache, lazy gallery, no orphan in review, HomeStrip added once,
## idle screens, journey pulse rests, relations layout cache, timeline buttons on screen, idle warm-up.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/screen_perf_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

# loaded in _initialize: preload() would compile these before the autoloads (Save, Data) exist
var Platform: GDScript
var RL: GDScript
var INDEX: GDScript
var Warmup: GDScript

var _pass := 0
var _fail := 0
var _save: Node
var _fx: Node
var _loc: Node


func _initialize() -> void:
	await process_frame
	Platform = load("res://src/core/platform.gd")
	RL = load("res://src/core/relations.gd")
	INDEX = load("res://src/core/gallery_index.gd")
	Warmup = load("res://src/core/warmup.gd")
	_save = root.get_node("Save")
	_fx = root.get_node("Fx")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var saved_lang: String = _loc.lang
	_save.path = "user://_screen_perf_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_tex_cache_bounded, test_tex_thumb, test_missing_art_not_cached, test_layout_cache_and_golden,
		test_person_index, test_idle_screens_are_static, test_pace, test_gallery_index_cached,
		test_gallery_lazy, test_review_no_orphan, test_menu_home_strip_once, test_journey_rests,
		test_timeline_on_screen, test_warmup, test_colouring_anchor_cache, test_picquiz_opens_lazily,
	]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_loc.lang = saved_lang
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _art_names(n: int) -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at("res://assets/art"):
		if f.begins_with("ep") and f.ends_with(".webp.import"):
			out.append(f.trim_suffix(".webp.import"))
			if out.size() >= n:
				break
	return out


func _open(path: String, args: Dictionary = {}) -> Control:
	var n: Control = load(path).new()
	n.set("args", args)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # like main.gd does for every screen
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func _close(n: Node) -> void:
	n.queue_free()
	await process_frame
	await process_frame


func test_tex_cache_bounded() -> Array:
	var e: Array = []
	var names := _art_names(70)
	if names.size() < 40:
		return ["need 40+ art files to test the cache, found %d" % names.size()]
	for nm in names:
		_fx.tex(nm)
	var st: Dictionary = _fx.cache_stats()
	if int(st["bytes"]) > _fx._tex_budget() + 28 * 1024 * 1024:
		e.append("cache holds %d bytes, budget %d" % [st["bytes"], _fx._tex_budget()])
	if int(st["tex"]) >= names.size():
		e.append("nothing was evicted (%d of %d kept)" % [st["tex"], names.size()])
	# a texture some screen still holds is never dropped from the cache, however many others come after it
	_fx._tex.clear()
	var held: Texture2D = _fx.tex(names[0])
	for nm in names:
		_fx.tex(nm)
	if not _fx._tex.has(names[0]) or _fx._tex[names[0]] != held:
		e.append("a texture that is still in use was evicted")
	held = null
	# the most recent one is kept, and the same object comes back
	var last: Texture2D = _fx.tex(names[-1])
	if last == null or _fx.tex(names[-1]) != last:
		e.append("recent texture not returned from the cache")
	return e


func test_tex_thumb() -> Array:
	var e: Array = []
	var nm: String = _art_names(1)[0]
	var big: Texture2D = _fx.tex(nm)
	var th: Texture2D = _fx.tex_thumb(nm, 300)
	if th == null or big == null:
		return ["texture missing"]
	if th.get_width() > 300:
		e.append("thumb is %d wide, wanted 300" % th.get_width())
	if absf(float(th.get_width()) / th.get_height() - float(big.get_width()) / big.get_height()) > 0.02:
		e.append("thumb changed the aspect ratio")
	if _fx.tex_thumb(nm, 300) != th:
		e.append("thumb is not cached")
	if _fx.tex_thumb("no_such_art_file_xyz", 300) != null:
		e.append("a missing picture must give null")
	return e


func test_missing_art_not_cached() -> Array:
	var e: Array = []
	_fx.tex("no_such_art_file_abc")
	for k in _fx._tex:
		if _fx._tex[k] == null:
			e.append("null entry in the texture cache: %s" % k)
	if _fx.tex("no_such_art_file_abc") != null:
		e.append("missing art must stay null")
	return e


func test_layout_cache_and_golden() -> Array:
	var e: Array = []
	var ids := ["a", "b", "c", "d", "e"]
	var edges := [["a", "b"], ["b", "c"], ["c", "d"], ["d", "e"], ["e", "a"], ["a", "c"]]
	var want := {"a": Vector2(0.96000004, 0.5189504), "b": Vector2(0.83131665, 0.96000004),
		"c": Vector2(0.31139687, 0.65034103), "d": Vector2(0.04, 0.18126038), "e": Vector2(0.73732436, 0.04)}
	for pass_i in 2:  # cold, then from the cache: the same positions both times
		var got: Dictionary = RL.layout(ids, edges)
		for k in want:
			if not (got[k] as Vector2).is_equal_approx(want[k]):
				e.append("pass %d: %s is %s, golden %s" % [pass_i, k, got[k], want[k]])
		got["a"] = Vector2(9, 9)  # a caller may edit its copy: the cache must not change
	var ids_all: Array = RL.ids_of_era("")
	var ed: Array = RL.edges_within(ids_all)
	var a: Dictionary = RL.layout(ids_all, ed)
	var b: Dictionary = RL._layout(ids_all, ed, 150)
	if a != b:
		e.append("cached layout differs from a fresh one")
	var t0 := Time.get_ticks_usec()
	RL.layout(ids_all, ed)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	if ms > 20.0:
		e.append("a cached layout of %d people took %.1f ms" % [ids_all.size(), ms])
	return e


func test_person_index() -> Array:
	var e: Array = []
	for p in RL.people():
		if RL.person(str(p["id"])).get("id", "") != p["id"]:
			e.append("person() lost %s" % p["id"])
			break
	if not RL.person("nobody_here").is_empty():
		e.append("unknown id must give {}")
	return e


## Every screen allowed to sleep must really be static: no _process, no timers, no tweens, no drawn-frame waits.
## (gallery and journey have a _process that only runs when something changed / for a few seconds.)
func test_idle_screens_are_static() -> Array:
	var e: Array = []
	var files: Dictionary = {}
	for dir in ["res://src/ui", "res://src/game", "res://src/core"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				files[f.get_basename()] = dir + "/" + f
	var re := RegEx.new()
	re.compile("func _process\\(|func _physics_process|Timer\\.new|create_timer|create_tween|set_process\\(true|set_physics_process\\(true")
	var allowed_active := ["gallery", "journey"]
	var list: Array = Platform.IDLE_SCREENS
	# the first 26 entries are older (settings, search, ... use a timer only for a toast); check the rest
	for s: String in list.slice(list.find("first_run") + 1):
		if not files.has(s):
			e.append("IDLE_SCREENS lists %s but no script has that name" % s)
			continue
		if allowed_active.has(s):
			continue
		var src := FileAccess.get_file_as_string(files[s])
		if re.search(src) != null:
			e.append("%s is in IDLE_SCREENS but has _process / timers / tweens" % s)
	return e


func test_pace() -> Array:
	var e: Array = []
	for s in ["results", "review", "colouring", "kidstory", "relations", "order_game", "tutor_screen"]:
		if not bool(Platform.pace(s, 0.0, true)["low"]):
			e.append("%s should let the screen sleep" % s)
	for s in ["run", "story", "battle_puzzle", "era_runner", "wall_defense", "certificate", "match_three"]:
		if bool(Platform.pace(s, 0.0, true)["low"]):
			e.append("%s must keep rendering" % s)
	if Platform.IDLE_SCREENS.size() < 90:
		e.append("IDLE_SCREENS shrank to %d" % Platform.IDLE_SCREENS.size())
	return e


func test_gallery_index_cached() -> Array:
	var e: Array = []
	var a: Array = INDEX.build()
	var b: Array = INDEX.build()
	if a.is_empty() or a != b:
		e.append("two builds differ")
		return e
	a[0]["voice"] = "x"
	a[0]["unlocked"] = not a[0]["unlocked"]
	if INDEX.build()[0] == a[0]:
		e.append("items must be fresh dictionaries (a caller edit leaked into the next build)")
	var s: String = INDEX._shorten("Mot cau. Hai cau! Ba cau? Bon cau.")
	if s != "Mot cau. Hai cau!":
		e.append("_shorten gave '%s'" % s)
	if INDEX._shorten("  khong dau cham  ") != "khong dau cham":
		e.append("_shorten without a full stop")
	var long := "x".repeat(300)
	if INDEX._shorten(long).length() != 231:
		e.append("_shorten of one long run")
	var t0 := Time.get_ticks_usec()
	INDEX.build()
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	if ms > 60.0:
		e.append("a repeat build took %.1f ms" % ms)
	return e


func _count(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _count(ch)
	return c


func test_gallery_lazy() -> Array:
	var e: Array = []
	_save.set_v("done", {})
	var g: Control = await _open("res://src/ui/gallery.gd", {"back": "menu"})
	for i in 8:
		await process_frame
	var total: int = g._tiles.size()
	var built: int = g.built_count()
	var nodes := _count(g)
	if total < 100:
		e.append("expected the full gallery, got %d tiles" % total)
	if built == 0 or built > total / 3:
		e.append("%d of %d tiles built at the top (want some, but a small share)" % [built, total])
	if nodes > total * 2:
		e.append("%d nodes for %d tiles (was ~5 per tile)" % [nodes, total])
	# scroll to the bottom: the top tiles go away again, the bottom ones appear, the count stays bounded
	var sc: ScrollContainer = g._scroll
	sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
	for i in 40:
		await process_frame
	var built2: int = g.built_count()
	if built2 > total / 3:
		e.append("after scrolling %d tiles are built" % built2)
	if g._tiles[0]["built"]:
		e.append("the first tile is still built after scrolling to the end")
	if not g._tiles[total - 1]["built"]:
		e.append("the last tile was not built at the bottom")
	var tex_ok := true
	for t in g._tiles:
		if t["built"] and (t["tex"] as TextureRect).texture == null:
			tex_ok = false
	if not tex_ok:
		e.append("a built tile has no picture")
	await _close(g)
	return e


func test_review_no_orphan() -> Array:
	var e: Array = []
	var done := {}
	for ep in root.get_node("Data").episodes.slice(0, 5):
		done[str(ep["id"])] = true
	_save.set_v("done", done)
	await process_frame
	var before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for i in 3:
		var r: Control = await _open("res://src/ui/review.gd", {"back": "menu"})
		if r._picker == null:
			e.append("with progress the era picker should show")
		await _close(r)
	var after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	if after != before:
		e.append("orphan nodes grew by %d over 3 opens" % (after - before))
	# starting still shows the status line
	var r2: Control = await _open("res://src/ui/review.gd", {"back": "menu", "episode": str(done.keys()[0])})
	if r2._status == null or not r2._status.is_inside_tree():
		e.append("the status label must be in the tree once the quiz starts")
	await _close(r2)
	_save.set_v("done", {})
	return e


func test_menu_home_strip_once() -> Array:
	var e: Array = []
	var m: Control = await _open("res://src/ui/menu.gd")
	var strips := m.find_children("HomeStrip", "", true, false)
	if get_root_height() >= 540.0 and strips.size() != 1:
		e.append("expected one HomeStrip, found %d" % strips.size())
	for s in strips:
		if s.get_parent() == null or not (s.get_parent() is VBoxContainer):
			e.append("HomeStrip is not inside the left column")
	await _close(m)
	return e


func get_root_height() -> float:
	return root.get_visible_rect().size.y


func test_journey_rests() -> Array:
	var e: Array = []
	_save.set_v("done", {})
	var j: Control = await _open("res://src/ui/journey.gd", {"back": "menu"})
	if j._pulse == null:
		await _close(j)
		return ["journey has no pulse ring with a fresh save"]
	if not j.is_processing():
		e.append("the pulse should run right after opening")
	j._awake_left = 0.05
	for i in 12:
		await process_frame
	if j.is_processing() or not j._settled:
		e.append("the pulse must stop when nobody touches the page")
	var key := InputEventKey.new()
	key.keycode = KEY_DOWN
	key.pressed = true
	j._input(key)
	if not j.is_processing() or j._settled:
		e.append("a key press should wake the pulse")
	await _close(j)
	return e


func test_timeline_on_screen() -> Array:
	var e: Array = []
	_save.set_v("done", {})
	for lang in ["en", "vi"]:
		_loc.lang = lang
		var sv := SubViewport.new()
		sv.size = Vector2i(1280, 720)
		root.add_child(sv)
		var t: Control = load("res://src/ui/timeline.gd").new()
		t.set("args", {})
		sv.add_child(t)
		t.size = Vector2(1280, 720)
		for i in 12:
			await process_frame
		var bad: Array = []
		for b in t.find_children("*", "Button", true, false):
			var bt := b as Button
			if bt.is_visible_in_tree() and bt.text != "" and bt.get_global_rect().end.y > 720.5:
				bad.append("%s (bottom %.0f)" % [bt.text, bt.get_global_rect().end.y])
		if not bad.is_empty():
			e.append("%s: buttons below the 720 px canvas: %s" % [lang, ", ".join(bad)])
		# the pictures arrive (a few per frame)
		for i in 60:
			await process_frame
		if t._art_jobs.size() > 0:
			e.append("%s: %d card pictures still waiting after 60 frames" % [lang, t._art_jobs.size()])
		sv.queue_free()
		await process_frame
	_loc.lang = "vi"
	return e


func test_warmup() -> Array:
	var e: Array = []
	if Warmup.allowed(true, true, 8, false):
		e.append("never warm up in automated runs")
	if Warmup.allowed(false, false, 8, false):
		e.append("never warm up without threads")
	if Warmup.allowed(false, true, 2, false):
		e.append("never warm up on a weak device")
	if Warmup.allowed(false, true, 8, true):
		e.append("never warm up when the player asked to save data")
	if not Warmup.allowed(false, true, 8, false):
		e.append("a strong desktop should warm up")
	var holder := Node.new()
	root.add_child(holder)
	if Warmup.start(holder) != null:
		e.append("start() must do nothing in a headless run")
	var path := "res://src/ui/stickers.gd"
	var t: Timer = Warmup.start(holder, true, [path])
	if t == null:
		e.append("forced start returned no timer")
	else:
		t.wait_time = 0.05
		t.start()
		await create_timer(0.4).timeout
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			e.append("the warm-up never asked for the script")
		if not t.is_stopped():
			e.append("the timer should stop after the last path")
	holder.queue_free()
	await process_frame
	return e


func test_colouring_anchor_cache() -> Array:
	var e: Array = []
	var c: Control = await _open("res://src/ui/colouring.gd", {"back": "menu"})
	var first: Array = c._canvas.points
	c.show_picture(1)
	c.show_picture(0)
	if c._canvas.points != first or not c._anchors.has("" + c.LOGIC.PICTURES[0]):
		e.append("anchors of picture 0 should come from the cache")
	var t0 := Time.get_ticks_usec()
	c.show_picture(1)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	if ms > 30.0:
		e.append("switching to a cached picture took %.1f ms" % ms)
	await _close(c)
	return e


func test_picquiz_opens_lazily() -> Array:
	var e: Array = []
	for ep in root.get_node("Data").episodes:
		_save.mark_done(str(ep["id"]), 1)
	_fx._tex.clear()
	var t0 := Time.get_ticks_usec()
	var c: Control = await _open("res://src/ui/picquiz.gd", {"back": "menu", "seed": 7})
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var cached: int = (_fx._tex as Dictionary).size()
	if cached > 12:
		e.append("opening picquiz decoded %d pictures (should be only the rounds')" % cached)
	if ms > 1000.0:
		e.append("picquiz took %.0f ms to open" % ms)
	await _close(c)
	return e
