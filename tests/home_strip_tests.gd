extends SceneTree
## Headless tests for the "Bang hom nay" strip (src/core/streak_logic.gd, src/ui/home_strip.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/home_strip_tests.gd --quit-after 3000

var SL: GDScript = null
var HS: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	SL = load("res://src/core/streak_logic.gd")
	HS = load("res://src/ui/home_strip.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_hs_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [test_basic, test_freeze, test_reset_keeps_best, test_clock_back, test_simulation, test_milestones_once, test_strip, test_routes, test_tray, test_tray_event_day, test_tray_states, test_tray_just_play]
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


func test_basic() -> Array:
	var e: Array = []
	var s := {}
	var r: Dictionary = SL.touch(s, 100)
	if r["streak"] != 1: e.append("first day should be 1")
	SL.touch(s, 100)
	if s["ps_streak"] != 1: e.append("same day changed streak")
	SL.touch(s, 101)
	if s["ps_streak"] != 2: e.append("next day should be 2")
	return e


func test_freeze() -> Array:
	var e: Array = []
	var s := {}
	SL.touch(s, 100)
	SL.touch(s, 101)
	var r: Dictionary = SL.touch(s, 103)  # missed 102
	if not r["used_freeze"] or s["ps_streak"] != 3 or s["ps_freezes"] != 1: e.append("one missed day should use a card: %s" % str(r))
	SL.touch(s, 105)
	if s["ps_freezes"] != 0 or s["ps_streak"] != 4: e.append("second card")
	SL.touch(s, 107)
	if s["ps_streak"] != 1: e.append("no card: reset to 1, got %d" % s["ps_streak"])
	return e


func test_reset_keeps_best() -> Array:
	var e: Array = []
	var s := {}
	for d in range(100, 110):
		SL.touch(s, d)
	SL.touch(s, 200)
	if s["ps_streak"] != 1 or s["ps_best"] != 10: e.append("best lost: %s" % str(s))
	if SL.live(s, 300) != 0: e.append("stale streak should show 0")
	return e


func test_clock_back() -> Array:
	var e: Array = []
	var s := {}
	SL.touch(s, 100)
	SL.touch(s, 101)
	SL.touch(s, 50)
	if s["ps_streak"] != 2 or s["ps_last_day"] != 101: e.append("clock back changed state: %s" % str(s))
	if SL.live(s, 50) != 2: e.append("live with past clock")
	return e


func test_simulation() -> Array:
	var e: Array = []
	var rng := RandomNumberGenerator.new()
	for seed_i in 20:
		rng.seed = 1000 + seed_i
		var s := {}
		var day := 20000
		var rewards := {}
		var best_seen := 0
		for i in 200:
			day += 1 + (rng.randi() % 3 if rng.randf() < 0.3 else 0)
			if rng.randf() < 0.03:
				day -= rng.randi_range(1, 5)  # clock set back
			var r: Dictionary = SL.touch(s, day)
			if int(s["ps_streak"]) < 0 or int(s["ps_freezes"]) < 0 or int(s["ps_freezes"]) > 2:
				e.append("bad state %s" % str(s))
				return e
			if int(s["ps_best"]) < best_seen or int(s["ps_best"]) < int(s["ps_streak"]):
				e.append("best went down")
				return e
			best_seen = int(s["ps_best"])
			for m: int in r["rewards"]:
				if rewards.has(m):
					e.append("milestone %d paid twice" % m)
					return e
				rewards[m] = true
			if SL.live(s, day) < 0: e.append("live < 0")
	return e


func test_milestones_once() -> Array:
	var e: Array = []
	var s := {}
	var got: Array = []
	for d in range(1, 105):
		got.append_array(SL.touch(s, d)["rewards"])
	if got != [3, 7, 14, 30, 60, 100]: e.append("rewards %s" % str(got))
	if SL.next_milestone(100) != 0 or SL.next_milestone(5) != 7: e.append("next_milestone")
	# JSON round trip (floats)
	var back: Variant = JSON.parse_string(JSON.stringify(s))
	if SL.touch(back, 106)["rewards"] != []: e.append("float save repaid")
	return e


func test_strip() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		root.get_node("Loc").lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			root.size = size
			var host := Control.new()
			host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var vb := VBoxContainer.new()
			host.add_child(vb)
			root.add_child(host)
			var strip: Control = HS.build(vb)
			await process_frame
			await process_frame
			if strip.size.y > 150.0 or strip.get_combined_minimum_size().y > 150.0:
				e.append("strip too tall %s at %s" % [str(strip.size.y), str(size)])
			var n := 0
			for b in strip.find_children("*", "Button", true, false):
				n += 1
				if (b as Button).size.y < 56.0: e.append("button < 56 px at %s" % str(size))
				if (b as Button).text.contains("hs_"): e.append("missing string in %s" % (b as Button).text)
			if n != 5: e.append("expected 5 cards, got %d" % n)
			host.queue_free()
			await process_frame
	root.get_node("Loc").lang = "vi"
	return e


func test_routes() -> Array:
	var e: Array = []
	var src := FileAccess.get_file_as_string("res://src/main.gd")
	for r in ["story", "daily", "word_guess", "today", "game_picker"]:
		if not src.contains('"%s": "res://' % r): e.append("route %s missing in main.gd SCENES" % r)
	var strs := FileAccess.get_file_as_string("res://src/ui/home_strip.gd")
	for r in ["story", "daily", "word_guess", "today", "game_picker"]:
		if not strs.contains('"%s"' % r): e.append("route %s unused" % r)
	for m in [3, 7, 14, 30, 60, 100]:
		if root.get_node("Loc").t("hs_title_%d" % m) == "hs_title_%d" % m: e.append("title %d missing" % m)
	return e


## A date with neither an anniversary nor a festival near it.
func _quiet_day() -> Dictionary:
	var today: GDScript = load("res://src/core/today.gd")
	var seasons: GDScript = load("res://src/core/seasons.gd")
	for m in range(1, 13):
		for d in range(1, 29):
			var dt := {"d": d, "m": m, "y": 2026}
			if today.events_on(d, m).is_empty() and seasons.active(dt).is_empty():
				return dt
	return {}


func _event_day(festival: bool) -> Dictionary:
	var today: GDScript = load("res://src/core/today.gd")
	var seasons: GDScript = load("res://src/core/seasons.gd")
	for ev: Dictionary in today.all_events():
		var dt := {"d": int(ev["d"]), "m": int(ev["m"]), "y": 2026}
		if seasons.active(dt).is_empty() != festival:
			return dt
	return {}


func _tray(date: Dictionary) -> Array:
	var vb := VBoxContainer.new()
	vb.custom_minimum_size.x = 600
	root.add_child(vb)
	var strip: Control = HS.build(vb, true, date)
	await process_frame
	await process_frame
	return [vb, strip, strip.get_child(0).get_children()]


func test_tray() -> Array:
	var e: Array = []
	var quiet := _quiet_day()
	for progress in [false, true]:
		_save.d = _save._defaults()
		if progress:
			_save.d["done"] = {str(root.get_node("Data").episodes[0]["id"]): true}
			_save.d["runs"] = 3
			_save.d["daily_last"] = load("res://src/core/srs.gd").day_number()
		for lang in ["vi", "en"]:
			root.get_node("Loc").lang = lang
			for pct in [100, 115, 130]:
				_save.d["text_scale"] = pct
				for date: Dictionary in [quiet, _event_day(false), _event_day(true)]:
					var at := "%s %d%% %s" % [lang, pct, str(date)]
					var t: Array = await _tray(date)
					var cards: Array = t[2]
					if cards.size() < 5 or cards.size() > 7: e.append("%d cards at %s" % [cards.size(), at])
					if (t[1] as Control).size.y > 150.0: e.append("tray %s high at %s" % [(t[1] as Control).size.y, at])
					for i in cards.size():
						var b := cards[i] as Button
						if b == null:
							e.append("a tray child is not a Button")
							continue
						if str(b.get_meta("route", "story")) == "story": e.append("card %d routes to story at %s" % [i, at])
						if b.icon == null: e.append("no icon on %s" % b.text)
						if b.size.y < 56.0 or b.size.y > 112.5: e.append("card %s is %s high at %s" % [b.text, b.size.y, at])
						if b.focus_mode != Control.FOCUS_ALL: e.append("%s cannot take focus" % b.text)
						if (b.focus_neighbor_right != NodePath()) != (i < cards.size() - 1): e.append("right neighbour of card %d at %s" % [i, at])
						elif i < cards.size() - 1 and b.get_node(b.focus_neighbor_right) != cards[i + 1]: e.append("card %d leads to the wrong card" % i)
						var sub := b.get_node("Sub") as Label
						if b.get_theme_font_size("font_size") < 18 or sub.get_theme_font_size("font_size") < 18: e.append("text under 18 on %s" % b.text)
						for key in ["hs_", "hm_", "sp_", "%"]:
							if (b.text + sub.text).contains(key): e.append("raw text '%s / %s'" % [b.text, sub.text])
						if not Rect2(Vector2.ZERO, b.size).encloses(sub.get_rect()): e.append("second line leaves card %s at %s" % [b.text, at])
						# only the open-ended lines (anniversary, festival names) may end in an ellipsis
						if not str(b.get_meta("route")) in ["today", "season"] and sub.get_line_count() > 2: e.append("cut text '%s' at %s" % [sub.text, at])
					(t[0] as Node).queue_free()
					await process_frame
	_save.d = _save._defaults()
	root.get_node("Loc").lang = "vi"
	return e


func test_tray_event_day() -> Array:
	var e: Array = []
	var t: Array = await _tray(_event_day(false))
	var first := t[2][0] as Button
	if first.get_meta("route") != "today" or not is_equal_approx(first.size.x, 348.0): e.append("event day: first card %s, %s wide" % [first.get_meta("route"), first.size.x])
	if (first.get_node("Sub") as Label).text == root.get_node("Loc").t("hs_today_sub"): e.append("event not named")
	(t[0] as Node).queue_free()
	t = await _tray(_event_day(true))
	if not (t[2] as Array).any(func(b: Button) -> bool: return b.get_meta("route") == "season"): e.append("no season card near a festival")
	(t[0] as Node).queue_free()
	t = await _tray(_quiet_day())
	if t[2][0].get_meta("route") != "daily": e.append("quiet day should open with the tip")
	(t[0] as Node).queue_free()
	await process_frame
	return e


## The streak has no card but its data stays; a finished word guess shows the check icon.
func test_tray_states() -> Array:
	var e: Array = []
	var wg: GDScript = load("res://src/core/word_guess_logic.gd")
	_save.d["ps_streak"] = 5
	_save.d["ps_last_day"] = load("res://src/core/srs.gd").day_number()
	var before: Dictionary = (_save.d as Dictionary).duplicate(true)
	var t: Array = await _tray(_quiet_day())
	var todo: Texture2D = null
	for b: Button in t[2]:
		if b.text.contains(root.get_node("Loc").t("hs_streak") % 5): e.append("streak card is on the tray")
		if b.get_meta("route") == "word_guess": todo = b.icon
	if _save.d != before: e.append("building the tray changed the save")
	(t[0] as Node).queue_free()
	_save.d["wg_last_day"] = wg.today_days()
	_save.d["wg_daily"] = {"day": wg.today_days()}
	t = await _tray(_quiet_day())
	for b: Button in t[2]:
		if b.get_meta("route") == "word_guess" and b.icon == todo: e.append("done word guess keeps the book icon")
	(t[0] as Node).queue_free()
	await process_frame
	_save.d = _save._defaults()
	return e


## "Chơi thôi": battles and games first, no quiz of the day, the learning card last.
func test_tray_just_play() -> Array:
	var e: Array = []
	var el: GDScript = load("res://src/core/explore_logic.gd")
	_save.d["learn"] = false
	for lang in ["vi", "en"]:
		root.get_node("Loc").lang = lang
		for pct in [100, 130]:
			_save.d["text_scale"] = pct
			for date: Dictionary in [_quiet_day(), _event_day(false), _event_day(true)]:
				var t: Array = await _tray(date)
				var routes: Array = (t[2] as Array).map(func(b: Button) -> String: return str(b.get_meta("route")))
				if el.play_pool([["", routes[0]]]).is_empty() or routes[1] != "boss_rush": e.append("first cards %s" % [routes])
				if routes.has("daily") or routes.has("review") or routes[-1] != "today": e.append("order %s" % [routes])
				if routes.size() < 5 or routes.size() > 7: e.append("%d cards" % routes.size())
				for b: Button in t[2]:
					var sub := b.get_node("Sub") as Label
					if b.icon == null: e.append("no icon on " + b.text)
					if not str(b.get_meta("route")) in ["today", "season"] and sub.get_line_count() > 2: e.append("cut text '%s'" % sub.text)
				(t[0] as Node).queue_free()
	await process_frame
	_save.d = _save._defaults()
	root.get_node("Loc").lang = "vi"
	return e
