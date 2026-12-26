extends SceneTree
## The two play modes inside a battle: no quiz and no reading in "Chơi thôi", the stand-in reward, which lines are
## kept, the briefing, the pause choice, the results, and "Chơi và học" as it always was.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/learn_battle_tests.gd --quit-after 9000
## The real save is never touched (a scratch save path is used).

const TIDE := "ep11_bachdang938"
const LAND := "ep10_duongdinhnghe931"
const TESTS := ["t_learn_wave", "t_plain_wave", "t_first_wave", "t_endless", "t_cards", "t_lines", "t_cache", "t_switch",
	"t_pause", "t_pause_locked", "t_end", "t_end_mixed", "t_brief", "t_brief_fits", "t_context"]

var _fail := 0
var _ran := 0
var _save: Node
var _loc: Node
var _data: Node
var _fx: Node
var _main: Node
var _run: Node = null
var L: GDScript


func _initialize() -> void:
	await process_frame
	L = load("res://src/core/learn.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_data = root.get_node("Data")
	_fx = root.get_node("Fx")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path := str(_save.path)
	var saved_lang: String = _loc.lang
	_save.path = "user://_learn_battle_tests_save.json"
	root.size = Vector2i(1280, 720)
	var stub := GDScript.new()
	stub.source_code = "extends Node\nvar said: Array = []\nvar went: Array = []\nfunc toast(t, _c = Color.WHITE) -> void:\n\tsaid.append(str(t))\nfunc goto(s, a = {}) -> void:\n\twent.append([s, a])\n"
	stub.reload()
	var saved_main: Node = _fx.main
	_main = stub.new()
	root.add_child(_main)
	_fx.main = _main
	for t: String in TESTS:
		var before := _fail
		_save.d = _save._defaults()
		(_save.d["seen"] as Array).append("tutorial_controls")
		_loc.lang = "vi"
		_main.said.clear()
		_main.went.clear()
		await call(t)
		_ran += 1
		await _drop()
		print("%s  %s" % ["PASS" if _fail == before else "FAIL", t])
	_ok(_ran == TESTS.size(), "%d of %d sections finished" % [_ran, TESTS.size()])
	_fx.main = saved_main
	_main.queue_free()
	for end: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(_save.path + end):
			DirAccess.remove_absolute(_save.path + end)
	_save.d = saved
	_save.path = saved_path
	_save._dirty = false
	_loc.lang = saved_lang
	print("---- learn battle: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fail += 1
		print("FAIL  ", what)


func _eq(got: Variant, want: Variant, what: String) -> void:
	_ok(got == want, "%s: got %s, want %s" % [what, got, want])


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _make(learn: bool, ep: String, more := {}) -> Node:
	await _drop()
	_save.d["learn"] = learn
	var r: Node = load("res://src/game/run.gd").new()
	var args := {"episode": ep, "no_brief": true, "helper_asked": true, "difficulty": "normal"}
	args.merge(more, true)
	if not args["no_brief"]:
		args.erase("no_brief")
	r.set("args", args)
	root.add_child(r)
	_run = r
	await _frames(3)
	r.set_process(false)
	if more.get("no_brief", true):
		r.state = "play"
		r.tut = -1
	return r


func _drop() -> void:
	Engine.time_scale = 1.0
	_fx.base_ts = 1.0
	if is_instance_valid(_run):
		_run.queue_free()
		await _frames(2)
	_run = null


func _is(panel: Variant, script: String) -> bool:
	return panel != null and str((panel.get_script() as Script).resource_path if panel.get_script() else "").ends_with(script)


func _button(n: Node, words: String) -> Button:
	for b: Button in n.find_children("*", "Button", true, false):
		if b.text.strip_edges() == words:
			return b
	return null


func t_learn_wave() -> void:
	for ep: String in [TIDE, LAND]:
		var r: Node = await _make(true, ep)
		r.player.hp = 40.0
		r.run_merit = 0
		r._cycle_done()
		_ok(_is(r.modal, "quiz_panel.gd") and r.state == "quiz" and r.cycle == 1, ep + ": a quiz after the wave")
		_eq([r.player.hp, r.run_merit, r._gift], [40.0, 0, {}], ep + ": no stand-in")


func t_plain_wave() -> void:
	for ep: String in [TIDE, LAND]:
		var r: Node = await _make(false, ep)
		r.player.hp = 40.0
		r.run_merit = 0
		_main.said.clear()
		r._cycle_done()
		_ok(_is(r.modal, "upgrade_panel.gd") and r.state == "choice" and r.cycle == 1, ep + ": straight to the cards")
		var gift: Dictionary = L.wave_gift()
		_eq([r.player.hp, r.run_merit], [40.0 + gift["hp"], gift["merit"]], ep + ": the stand-in")
		_eq([r.quiz_total, (_save.d["qlog"] as Array).size()], [0, 0], ep + ": no answer is recorded")
		r.modal.picked.emit((r.modal.choices as Array)[0])
		_eq([_main.said.filter(func(s: String): return s.contains("+")), r._gift], [[], {}], ep + ": the reward flies to its counters once, without a word")
		_ok(r.state == "play" and r.modal == null, ep + ": the next wave runs")
		r.player.hp = r.player.max_hp - 3.0
		r._open_quiz()
		_eq(r.player.hp, r.player.max_hp, ep + ": never above full health")


func t_first_wave() -> void:
	var r: Node = await _make(false, str(_data.episodes[0]["id"]))
	r.run_merit = 0
	r._cycle_done()
	_ok(_is(r.modal, "upgrade_panel.gd"), "the first battle: cards")
	_eq([r.run_merit, r._gift], [0, {}], "no quiz is left out there, so nothing stands in for it")


func t_endless() -> void:
	for learn: bool in [true, false]:
		var r: Node = await _make(learn, LAND, {"endless": true})
		for want: int in [1, 2, 3]:
			r.run_merit = 0
			r._cycle_done()
			var quiz := learn and want == 3
			_ok(_is(r.modal, "quiz_panel.gd" if quiz else "upgrade_panel.gd"), "endless, learn %s, wave %d: %s" % [learn, want, r.state])
			_eq(r.run_merit, 4 + want + (6 if want == 3 and not learn else 0), "endless, learn %s, wave %d: merit" % [learn, want])
			if not quiz:
				r.modal.picked.emit((r.modal.choices as Array)[0])


func t_cards() -> void:
	for lang: String in ["vi", "en"]:
		_loc.lang = lang
		var r: Node = await _make(false, TIDE)
		for c: Dictionary in r.ep["codex"]:
			var id := str(c["id"])
			_main.said.clear()
			r.phase = "high"
			r._spawn("light", r.player.position + Vector2(400, 0))
			r._read_scroll(id)
			var card: Dictionary = _data.codex[id]
			_eq(_main.said, [], str(card["id"]) + ": no words in the fight, the pause and the results have the card")
			_eq(r.hud_scrolls.text, str(r.scrolls_read.size()), "the counter goes up")
			_ok(_save.has_codex(id) and r.scrolls_read.has(id), id + " is saved")
			_ok(not r.bark_panel.visible and r.held_cards.is_empty(), id + ": no portrait, nothing held")
		r._cycle_done()
		_ok(_is(r.modal, "upgrade_panel.gd"), "no reading after the wave")


## Every line of every episode: what stays, and that the boss is always announced.
func t_lines() -> void:
	var r: Node = await _make(false, TIDE)
	var kept := {}
	var cut := {}
	for e: Dictionary in _data.episodes:
		r.ep = _data.episode(str(e["id"]))
		var barks: Dictionary = r.ep.get("barks", {})
		for key: String in barks:
			r.learn = true
			var all: Array = r._bark_lines(key)
			r.learn = false
			var some: Array = r._bark_lines(key)
			kept[key] = int(kept.get(key, 0)) + some.size()
			cut[key] = int(cut.get(key, 0)) + all.size() - some.size()
			if key.begins_with("boss") or key == "snag":
				_eq(some, all, "%s %s is kept" % [r.ep["id"], key])
			else:
				_eq(some, [], "%s %s is left out: the title and the picture say it" % [r.ep["id"], key])
	print("      lines kept %s, left out %s" % [kept, cut])
	r.ep = _data.episode(TIDE)
	r.clear_say()
	r._bark("win")
	_ok(not r.bark_panel.visible, "a line left out opens no panel")
	r._bark("boss")
	_ok(r.bark_panel.visible, "the boss still speaks")
	r._show_boss_bar(r.mode["boss"])
	var chip: Label = r.hud_boss_name.get_node("Kind")
	_ok(chip.visible and chip.text.contains(_loc.t("kind_true")), "his truth label stays")


func t_cache() -> void:
	var r: Node = await _make(true, LAND)
	_ok(r.secrets != null, "play and learn has the evidence cache")
	r = await _make(false, LAND)
	_ok(r.secrets == null, "just play has no card question on the field")


func t_switch() -> void:
	var r: Node = await _make(true, LAND)
	r.held_cards.append("c10_tran_bao")
	L.set_on(false)
	_ok(r.learn, "the running wave goes on as it was")
	r._cycle_done()
	_ok(not r.learn and _is(r.modal, "upgrade_panel.gd") and r.secrets == null, "off: from the end of the wave on")
	r.modal.picked.emit((r.modal.choices as Array)[0])
	L.set_on(true)
	_ok(not r.learn, "the running wave again")
	r._cycle_done()
	_ok(r.learn and _is(r.modal, "quiz_panel.gd"), "on: the quiz is back")
	r = await _make(false, LAND, {"back": "classroom"})
	r._cycle_done()
	_ok(_is(r.modal, "quiz_panel.gd"), "a lesson always has its quiz")


func t_pause() -> void:
	for lang: String in ["vi", "en"]:
		for size: int in [100, 115, 130]:
			for touch: bool in [false, true]:
				_loc.lang = lang
				_save.d["text_scale"] = size
				var r: Node = await _make(true, "ep01_hongbang")
				r.helper_avail = true
				r.hud_touchy = touch
				r._open_pause()
				await _frames(4)
				var tag := "%s %d %s" % [lang, size, "touch" if touch else "keys"]
				var sheet: Control = r.modal.get_child(1).get_child(0)
				_ok(sheet.size.x <= 1264.0 and sheet.size.y <= 704.0, "%s: the sheet fits (%s)" % [tag, sheet.size])
				_ok(size > 100 or sheet.size.x <= 740.0, "%s: about 720 wide (%s)" % [tag, sheet.size])
				var plain := _button(r.modal, _loc.t("learn_play"))
				var study := _button(r.modal, _loc.t("learn_study"))
				_ok(plain != null and study != null, tag + ": both ways to play")
				if plain == null or study == null:
					continue
				_ok(is_equal_approx(plain.global_position.y, study.global_position.y), tag + ": side by side")
				for b: Button in [plain, study]:
					_ok(b.size.y >= 56.0 and sheet.get_global_rect().encloses(b.get_global_rect()), "%s: a full target (%s)" % [tag, b.size])
				_ok(study.has_meta("sel_prev") and not plain.has_meta("sel_prev"), tag + ": the current one is marked")
				var at := root.gui_get_focus_owner()
				var seen := {}
				while not seen.has(at) and seen.size() < 20:
					seen[at] = true
					at = at.find_valid_focus_neighbor(SIDE_BOTTOM)
				_ok(seen.size() == 9 and (seen.has(plain) or seen.has(study)), "%s: down reaches the choice (%d stops)" % [tag, seen.size()])
				_ok(plain.find_valid_focus_neighbor(SIDE_RIGHT) == study and study.find_valid_focus_neighbor(SIDE_LEFT) == plain, tag + ": left and right between the two")
				plain.pressed.emit()
				_ok(not L.on() and plain.has_meta("sel_prev") and not study.has_meta("sel_prev"), tag + ": one press changes it")
				_ok(r.learn and r.modal != null, tag + ": and nothing in this wave")
				r._pause_back.call()


func t_pause_locked() -> void:
	var r: Node = await _make(false, LAND, {"back": "classroom"})
	r._open_pause()
	_ok(_button(r.modal, _loc.t("learn_play")) == null, "a lesson offers no choice")
	_ok(r.modal.find_children("*", "Label", true, false).any(func(l: Label): return l.text == _loc.t("learn_locked")), "and says why")


func t_end() -> void:
	# [learn, win, right, total, combo] -> stars, screen
	for row: Array in [[true, true, 2, 2, 0, 3, "story"], [true, true, 0, 2, 90, 2, "story"], [true, false, 2, 2, 90, 0, "results"],
			[false, true, 0, 0, 40, 3, "results"], [false, true, 0, 0, 39, 2, "results"], [false, false, 0, 0, 90, 0, "results"]]:
		var r: Node = await _make(row[0], LAND)
		r.side = null
		r.quiz_right = row[2]
		r.quiz_total = row[3]
		r.best_combo = row[4]
		_main.went.clear()
		_fx.base_ts = 8.0
		r._end_run(row[1])
		var stop := Time.get_ticks_msec() + 5000
		while _main.went.is_empty() and Time.get_ticks_msec() < stop:
			await process_frame
		_eq(_main.went.size(), 1, "%s: one way out" % [row])
		if _main.went.is_empty():
			continue
		_eq(_main.went[0][0], row[6], "%s: goes to" % [row])
		var a: Dictionary = _main.went[0][1]
		if row[6] == "story":
			_eq([a["episode"], a["beats"], a["then"]], [LAND, "outro", "results"], "the closing story, then the results")
			a = a["results"]
		_eq([a["stars"], a["learn"], a["win"]], [row[5], row[0], row[1]], "%s: stars, learn, win" % [row])


## A battle fought partly in each mode: the stars and the goals on the results never contradict each other.
func t_end_mixed() -> void:
	var goals: GDScript = load("res://src/core/goals_logic.gd")
	# [mode at the start, a wave ends in just play, mode at the end]
	for row: Array in [[false, true, true], [true, false, false], [true, true, false]]:
		var r: Node = await _make(row[0], LAND)
		r.side = null
		r.quiz_total = 2
		r.best_combo = 40
		r.plain_waves = row[1]
		L.set_on(row[2])
		_main.went.clear()
		_fx.base_ts = 8.0
		r._end_run(true)
		var stop := Time.get_ticks_msec() + 5000
		while _main.went.is_empty() and Time.get_ticks_msec() < stop:
			await process_frame
		var a: Dictionary = _main.went[0][1]
		a = a.get("results", a)
		_eq(a["stars"], 3, "%s: the combo star" % [row])
		_ok(not (goals.compute(a, {}, [])["goals"] as Array).any(func(g): return g["type"] == "stars"), "%s: and no goal asking for it again" % [row])


func _brief(r: Node) -> Control:
	for c: Node in r.hud.get_children():
		if _is(c, "briefing.gd"):
			return c
	return null


func t_brief() -> void:
	for learn: bool in [true, false]:
		var r: Node = await _make(learn, TIDE, {"no_brief": false})
		var b := _brief(r)
		_ok(b != null and r.state == "intro", "the briefing is up")
		if b == null:
			continue
		_ok(b.find_child("HearStory", true, false) == null and b._more != null, "learn %s: it opens as the poster" % learn)
		b.show_details(true)
		await process_frame
		var words: Array = b.find_children("*", "Label", true, false).map(func(l: Label): return l.text.replace("\n", " "))
		var line: String = load("res://src/core/brief_words.gd").context(r.ep)
		var hear: Button = b.find_child("HearStory", true, false)
		_eq([words.has(line), hear != null], [not learn, not learn], "learn %s: the context line and the way to the story" % learn)
		_eq(words.any(func(w: String): return w.begins_with(_loc.t("sl_previous"))), learn, "learn %s: the recap" % learn)
		_ok(words.has(_loc.pick(r.ep["objective"])), "the goal")
		if hear != null:
			hear.pressed.emit()
			_eq(_main.went, [["story", {"episode": TIDE, "beats": "intro", "then": "run"}]], "the story, then the battle")
	var once: Node = await _make(false, TIDE, {"no_brief": false, "difficulty": "easy"})
	_brief(once).show_details(true)
	_ok(_brief(once).find_child("HearStory", true, false) == null, "a retry on another difficulty is not lost through the story")
	(_save.d["seen"] as Array).erase("tutorial_controls")
	var first: Node = await _make(false, "ep01_hongbang", {"no_brief": false})
	_eq(_brief(first).find_children("*", "Button", true, false).size(), 1, "the first battle has one button")


## Just play must not make the sheet smaller than play and learn does.
func t_brief_fits() -> void:
	for lang: String in ["vi", "en"]:
		for size: int in [100, 130]:
			var low := {true: 9.0, false: 9.0}
			var who := ""
			for e: Dictionary in _data.episodes:
				for learn: bool in [true, false]:
					_loc.lang = lang
					_save.d["text_scale"] = size
					var r: Node = await _make(learn, str(e["id"]), {"no_brief": false})
					var b := _brief(r)
					_ok(b._pan.scale.y >= 0.9 and b.get_global_rect().grow(1.0).encloses(b._pan.get_global_rect()), "%s %d %s learn %s: the poster, %.2f" % [lang, size, e["id"], learn, b._pan.scale.y])
					b.show_details(true)
					await process_frame
					var k: float = b._pan.scale.y
					if k < low[learn]:
						low[learn] = k
						if not learn:
							who = str(e["id"])
					_ok(b.get_global_rect().grow(1.0).encloses(b._pan.get_global_rect()), "%s %d %s learn %s: on screen" % [lang, size, e["id"], learn])
			print("      %s %d: smallest scale, learn %.2f, just play %.2f (%s)" % [lang, size, low[true], low[false], who])
			_ok(low[false] >= minf(low[true], 1.0) - 0.08, "%s %d: about as large as before (%s)" % [lang, size, low])


func t_context() -> void:
	var B: GDScript = load("res://src/core/brief_words.gd")
	for id: String in B.CONTEXT_AT:
		_ok(_data.episodes.any(func(e: Dictionary): return str(e["id"]) == id), id + " exists")
	for e: Dictionary in _data.episodes:
		var ep: Dictionary = _data.episode(str(e["id"]))
		for lang: String in ["vi", "en"]:
			_loc.lang = lang
			var s: String = B.context(ep)
			_ok(s.length() > 20 and s.right(1) in [".", "!", "?"] and _loc.pick(ep["blurb"]).contains(s), "%s %s: one whole sentence (%s)" % [e["id"], lang, s])
