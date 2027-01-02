extends SceneTree
## Headless tests for the two play modes: src/core/learn.gd, its strings, and every goal, star, badge, quest and
## sticker rule that would otherwise ask a "Chơi thôi" player for quiz answers.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/learn_tests.gd --quit-after 3000
## Uses a scratch save path; the real save is not touched.

const MONDAY := 20003 - (20003 + 3) % 7
const NEW_KEYS := ["learn_q", "learn_play", "learn_study", "learn_play_d", "learn_study_d", "learn_set", "learn_set_note",
	"learn_pause_note", "learn_locked", "learn_notice_title", "learn_notice", "learn_notice_keep", "learn_notice_try",
	"learn_hear", "learn_true_story", "learn_card", "learn_wave_gift"]

var L: GDScript
var G: GDScript
var _save: Node
var _loc: Node
var _data: Node
var _errs: Array = []
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	L = load("res://src/core/learn.gd")
	G = load("res://src/core/goals_logic.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_data = root.get_node("Data")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path := str(_save.path)
	_save.path = "user://_learn_tests_save.json"
	for t: Callable in [t_default, t_locked, t_choice, t_notice, t_repair, t_routes, t_cards, t_gift, t_star, t_goals,
			t_badges, t_quests, t_quest_switch, t_journal, t_suggest, t_stickers, t_strings]:
		_save.d = _save._defaults()
		_errs = []
		t.call()
		for m in _errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if _errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	for end: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(_save.path + end):
			DirAccess.remove_absolute(_save.path + end)
	_save.d = saved
	_save.path = saved_path
	_save._dirty = false
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _eq(got: Variant, want: Variant, what: String) -> void:
	if got != want:
		_errs.append("%s: got %s, want %s" % [what, got, want])


func t_default() -> void:
	_eq(L.on(), true, "a save without the key")
	_eq(L.on({}, {"learn": "no"}), true, "a value of the wrong type")
	_eq(L.on({}, {"learn": false}), false, "just play")


func t_locked() -> void:
	var sv := {"learn": false}
	for args: Dictionary in [{"classroom": true}, {"assigned": 1}, {"class_code": "A1"}, {"exam": true}, {"back": "classroom"}, {"back": "teacher"}]:
		_eq([L.locked(args, sv), L.on(args, sv)], [true, true], str(args))
	for args: Dictionary in [{}, {"classroom": false}, {"class_code": ""}, {"back": "daily"}, {"episode": "x"}]:
		_eq([L.locked(args, sv), L.on(args, sv)], [false, false], str(args))
	for k: String in ["class_lesson", "class_code"]:
		_eq(L.on({}, {"learn": false, k: "ABC"}), true, "joined: " + k)
	_eq(L.on({}, {"learn": false, "class_lesson": ""}), false, "left the class: the old choice is back")


func t_choice() -> void:
	_save.d["merit"] = 70
	var before: Dictionary = (_save.d as Dictionary).duplicate(true)
	_eq(L.chosen(), false, "a new player")
	L.set_on(false)
	_eq([L.on(), L.chosen()], [false, true], "just play chosen")
	L.set_on(true)
	_eq([L.on(), L.chosen()], [true, true], "back to learning")
	for k: String in before:
		_eq(_save.d[k], before[k], "changing the mode touched " + k)


func t_notice() -> void:
	_eq(L.notice_due({}), false, "a new player is asked in the first run instead")
	_eq(L.notice_due({"runs": 2}), true, "played before")
	_eq(L.notice_due({"done": {"a": true}}), true, "finished a lesson")
	_eq(L.notice_due({"runs": 2, "learn_seen": true}), false, "chosen already")
	_eq(L.notice_due({"runs": 2, "class_lesson": "X"}), false, "in a class")
	_save.d["runs"] = 2
	L.notice_done()
	_eq([L.notice_due(), L.on()], [false, true], "told once, still learning")


func t_repair() -> void:
	var dd := {"learn": 0, "learn_seen": "yes"}
	load("res://src/core/save_schema.gd").repair(dd)
	_eq(dd, {}, "wrong types dropped")
	dd = {"learn": false, "learn_seen": true}
	load("res://src/core/save_schema.gd").repair(dd)
	_eq(dd, {"learn": false, "learn_seen": true}, "good values kept")


func t_routes() -> void:
	var story := ["story", {"episode": "e", "beats": "intro", "then": "run"}]
	var win := {"episode": "e", "win": true}
	_eq(L.route("e"), story, "learn starts with the story")
	_eq(L.finish_route(win)[0], "story", "learn ends with the closing story")
	_eq(L.finish_route(win)[1]["results"], win, "and then the results")
	_save.d["learn"] = false
	_eq(L.route("e"), ["run", {"episode": "e"}], "just play starts the battle")
	_eq(L.route("e", {"back": "classroom"}), story, "an assigned lesson keeps its story")
	_eq(L.story_route("e"), story, "hear the story")
	_eq(L.keep_view({"episode": "e"}, {"view": "2d"}), {"episode": "e", "view": "2d"}, "after a battle in 2D by choice the next one is in 2D")
	_eq(L.keep_view({"episode": "e"}, {"episode": "d"}), {"episode": "e"}, "else nothing is said: the usual picture")
	_eq(L.finish_route(win), ["results", win], "just play goes to the results")
	L.play_next()
	_eq((_save.d["seen"] as Array).has("prologue"), false, "the prologue is kept for later")
	_save.d["learn"] = true
	L.play_next()
	_eq((_save.d["seen"] as Array).has("prologue"), true, "learn plays the prologue once")
	_eq(L.finish_route({"episode": "e", "win": false})[0], "results", "a loss")
	var bd := "ep11_bachdang938"
	(_save.d["seen"] as Array).erase("first_tide")
	_eq(L.with_tide("e", ["run", {}]), ["run", {}], "other battles have no opening")
	_eq(L.with_tide(bd, ["run", {"episode": bd}]), ["first_tide", {"then": "run", "then_args": {"episode": bd}}], "the opening comes first")
	_eq(L.with_tide(bd, ["run", {}], {"back": "classroom"}), ["run", {}], "never in a class")
	(_save.d["seen"] as Array).append("first_tide")
	_eq(L.with_tide(bd, ["run", {}]), ["run", {}], "only once")
	for f: String in ["grade", "tactics_codex", "names_capitals"]:
		var code := FileAccess.get_file_as_string("res://src/ui/%s.gd" % f)
		_eq(code.contains("learn.gd\").start(") and not code.contains("\"then\": \"run\""), true, f + " starts lessons the chosen way")


func t_cards() -> void:
	var ep: Dictionary = _data.episodes[1]
	var want: Array = []
	for kind: String in ["intro", "outro"]:
		for b: Dictionary in ep[kind]:
			want.append_array(b.get("unlock", []))
	_eq(want.is_empty(), false, "the test episode has story cards")
	_save.d["learn"] = false
	L.start(str(ep["id"]))
	L.finish({"episode": ep["id"], "win": true})
	for id: String in want:
		_eq(_save.has_codex(id), true, "card " + id)


## The stand-in is an average answer: it never beats a learner who earns the quiz star.
func t_gift() -> void:
	var src := FileAccess.get_file_as_string("res://src/game/run.gd").replace("\r\n", "\n")
	_eq(src.contains("player.hp + %.1f)" % L.QUIZ_HP) and src.contains("run_merit += %d\n" % L.QUIZ_MERIT), true, "same rule as run.gd")
	_eq(L.wave_gift(), {"hp": 15.0, "merit": 6}, "gift")
	_eq(L.ANSWER_RATE >= 0.5 and L.ANSWER_RATE < G.QUIZ_STAR, true, "rate between struggling and the star")


func t_star() -> void:
	_eq(G.third_star({"quiz_total": 3, "quiz_right": 2}), true, "learn: 2 of 3")
	_eq(G.third_star({"quiz_total": 2, "quiz_right": 1, "bonus": true, "best_combo": 99}), false, "learn: 1 of 2")
	_eq(G.third_star({}), false, "learn: no quiz")
	_eq(G.third_star({"learn": false, "best_combo": G.COMBO_STAR}), true, "play: combo")
	_eq(G.third_star({"learn": false, "bonus": true}), true, "play: side objective")
	_eq(G.third_star({"learn": false, "best_combo": G.COMBO_STAR - 1}), false, "play: neither")
	_eq(G.third_star({"learn": false, "quiz_total": 2, "quiz_right": 2}), true, "changed mode after the quiz")


func t_goals() -> void:
	var res := {"episode": "e", "win": true, "learn": false, "quiz_total": 0, "quiz_right": 0, "hp_frac": 1.0, "best_combo": 12, "side": "S"}
	var lines := _star_lines(res)
	_eq(lines, [["learn_star_side", [G.COMBO_STAR, 12]]], "side objective or combo")
	res["side"] = ""
	_eq(_star_lines(res)[0][0], "learn_star_combo", "no side objective in this battle")
	res["quiz_total"] = 2
	_eq(_star_lines(res)[0][0], "learn_star_combo", "changed mode: no quiz goal")
	res["best_combo"] = 50
	_eq(_star_lines(res), [], "star earned")
	res["learn"] = true
	_eq(_star_lines(res), [["goal_star_quiz", [0, 2]]], "learn asks for the quiz")
	for k: String in ["learn_star_side", "learn_star_combo"]:
		for lang: String in ["vi", "en"]:
			_loc.lang = lang
			_eq((_loc.t(k) % [40, 12]).contains("40"), true, k)
	_loc.lang = "vi"


func _star_lines(res: Dictionary) -> Array:
	for g: Dictionary in G.compute(res, {}, [])["goals"]:
		if g["type"] == "stars":
			return g["lines"]
	return []


func t_badges() -> void:
	var B: GDScript = load("res://src/core/badges.gd")
	var ids := func() -> Array: return B.all().map(func(b): return b["id"])
	_eq(ids.call().size(), B.DEFS.size(), "learn shows every badge")
	_save.d["learn"] = false
	_save.d["badges"] = ["quiz10"]
	var got: Array = ids.call()
	_eq(got.has("quiz10"), true, "an earned badge stays")
	for id: String in B.QUIZ_IDS.slice(1):
		_eq(got.has(id), false, id)
	_eq(got.size(), B.DEFS.size() - B.QUIZ_IDS.size() + 1, "the others stay")


func t_quests() -> void:
	var Q: GDScript = load("res://src/core/quests.gd")
	for w in 8:
		var day := MONDAY + w * 7
		for room: int in [0, 200]:
			var days := {}
			var s := {"learn": false, "codex": [], "done": {}, "stickers_placed": [], "stickers_got": [], "journal": {"days": days}}
			var ids: Array = Q.refresh(day, room, s)["quests"].map(func(q): return q["id"])
			_eq(ids.has("quiz") or ids.has("daily"), false, "week %d asks for a quiz" % w)
			_eq([ids.size(), ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2]], [3, true], "three different quests")
			days[str(day)] = {"battle": 3, "card": 3}
			days[str(day + 1)] = {"battle": 2}
			s["stickers_placed"] = ["a@1@1", "b@2@2"]
			_eq(Q.refresh(day + 1, room, s)["stamps"], 1, "week %d can be finished by playing: %s" % [w, ids])
			for id: String in ids:
				_eq(_loc.t("qs_q_" + id) != "qs_q_" + id, true, "text of " + id)


func t_quest_switch() -> void:
	var Q: GDScript = load("res://src/core/quests.gd")
	var s := {"codex": [], "done": {}, "journal": {"days": {str(MONDAY): {"quiz": 8}}}}
	var first: Array = Q.refresh(MONDAY, 0, s)["quests"].map(func(q): return q["id"])
	s["learn"] = false
	var play: Array = Q.refresh(MONDAY, 0, s)["quests"]
	_eq(play.filter(func(q): return q["id"] == "quiz" and q["done"]).size(), 1, "a finished quiz quest stays finished")
	_eq(play.any(func(q): return q["id"] == "daily"), false, "the open one changes")
	s["learn"] = true
	_eq(Q.refresh(MONDAY, 0, s)["quests"].map(func(q): return q["id"]), first, "and changes back")


func t_journal() -> void:
	var J: GDScript = load("res://src/core/journal.gd")
	var s := {"journal": {"days": {str(MONDAY): {"battle": 1}, str(MONDAY + 1): {"quiz": 1}}}}
	var g: Dictionary = J.week_goals(MONDAY, s)[0]
	_eq([g["id"], g["have"]], ["days", 1], "learn counts revising")
	s["learn"] = false
	g = J.week_goals(MONDAY, s)[0]
	_eq([g["id"], g["have"]], ["play_days", 2], "just play counts battles too")
	_eq((_loc.t("jn_goal_play_days") % 3).contains("3"), true, "text")


func t_suggest() -> void:
	var S: GDScript = load("res://src/core/suggest.gd")
	var today := {"day": 100, "due": 4, "episodes": ["a", "b"]}
	var s := {"learn": false}
	_eq(S.suggest(s, today)["args"], {"episode": "a"}, "a new player goes to the battle")
	s["done"] = {"a": true}
	var r: Dictionary = S.suggest(s, today)
	_eq([r["route"], r["args"]], ["run", {"episode": "b"}], "next battle, no daily quiz or review")
	s["done"] = {"a": true, "b": true}
	_eq(S.suggest(s, today)["route"], "explore", "all done")


func t_stickers() -> void:
	var K: GDScript = load("res://src/core/sticker_logic.gd")
	_save.d["learn"] = false
	var cat: Array = K.catalog()
	for c: Dictionary in cat:
		_eq(["daily", "streak", "season"].has(c["need"]), false, "%s asks for questions" % c["id"])
		_eq(_loc.t("sk_how_" + str(c["need"])) != "sk_how_" + str(c["need"]), true, "text for " + str(c["need"]))
	_eq(_loc.t("sk_how_days").contains("%d"), true, "days in the text")
	var days := {"1": {"battle": 1}, "3": {"battle": 2}, "9": {"battle": 1}, "10": {"quiz": 4}}
	var got: Array = K.earned({"journal": {"days": days}}, cat)["got"]
	_eq([got.has("sun"), got.has("bamboo"), got.has("lantern")], [true, true, false], "three days of battles")
	_save.d["journal"] = {"days": days}
	L.set_on(true)
	got = K.earned(_save.d, K.catalog())["got"]
	_eq([got.has("sun"), got.has("bamboo"), got.has("lantern")], [true, true, false], "kept after the change to learning")
	_eq(K.earned({"daily_streak": 3}, cat)["got"].has("bamboo"), true, "the first way still counts")
	_eq(K.earned({"journal": {"days": [4]}}, cat)["got"].has("sun"), false, "junk")


func t_strings() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/learn.json"))
	for k: String in NEW_KEYS:
		_eq(d.has(k), true, "key " + k)
	for k: String in d:
		var vi := str(d[k].get("vi", ""))
		var en := str(d[k].get("en", ""))
		_eq(vi != "" and en != "", true, "both languages of " + k)
		for mark: String in ["%d", "%s"]:
			_eq(vi.count(mark), en.count(mark), "placeholders of " + k)
	_eq([d["learn_play"]["vi"], d["learn_study"]["vi"]], ["Chơi thôi", "Chơi và học"], "names")
