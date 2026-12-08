extends SceneTree
## Headless unit tests for src/core/suggest.gd (pure logic; no save is read or written).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/suggest_tests.gd --quit-after 3000

var S: GDScript = null
var _pass := 0
var _fail := 0
const EPS := ["a", "b", "c"]


func _initialize() -> void:
	await process_frame
	S = load("res://src/core/suggest.gd")
	var tests: Array[Callable] = [t_fresh, t_daily_first, t_review, t_next_episode, t_all_done, t_streak, t_junk, t_ui_keys]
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


func _day(due: int = 0) -> Dictionary:
	return {"day": 100, "due": due, "episodes": EPS}


func t_fresh() -> Array:
	var r: Dictionary = S.suggest({}, _day(3))
	var e: Array = []
	if r["route"] != "story" or r["args"]["episode"] != "a" or r["args"]["then"] != "run":
		e.append("fresh player should start episode a: %s" % str(r))
	return e


func t_daily_first() -> Array:
	var r: Dictionary = S.suggest({"done": {"a": 1}, "daily_last": 99}, _day(2))
	return [] if r["route"] == "daily" else ["expected daily, got %s" % r["route"]]


func t_review() -> Array:
	var r: Dictionary = S.suggest({"done": {"a": 1}, "daily_last": 100}, _day(2))
	var e: Array = []
	if r["route"] != "review" or r["fmt"] != [2]:
		e.append("expected review with 2: %s" % str(r))
	return e


func t_next_episode() -> Array:
	var r: Dictionary = S.suggest({"done": {"a": 1, "b": 2}, "daily_last": 100}, _day(0))
	return [] if r["route"] == "story" and r["args"]["episode"] == "c" else ["expected episode c: %s" % str(r)]


func t_all_done() -> Array:
	var r: Dictionary = S.suggest({"done": {"a": 1, "b": 1, "c": 1}, "daily_last": 100}, _day(0))
	return [] if r["route"] == "explore" else ["expected explore: %s" % str(r)]


func t_streak() -> Array:
	var e: Array = []
	var sv := {"daily_last": 99, "daily_streak": 4}
	if S.streak(sv, 100) != 4: e.append("yesterday keeps streak")
	if S.streak(sv, 100 - 0) != 4: e.append("streak value")
	if S.streak(sv, 101) != 0: e.append("2 days gap resets")
	if S.streak({}, 100) != 0: e.append("empty save")
	return e


func t_junk() -> Array:
	var r: Dictionary = S.suggest({"done": 5}, {})
	return [] if r.has("route") and r.has("label_key") else ["junk input must still give an action"]


func t_ui_keys() -> Array:
	var e: Array = []
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/home.json"))
	var d: Dictionary = j
	for r: Dictionary in [S.suggest({}, _day()), S.suggest({"done": {"a": 1}}, _day(1)), S.suggest({"done": {"a": 1}, "daily_last": 100}, _day()),
			S.suggest({"done": {"a": 1, "b": 1, "c": 1}, "daily_last": 100}, _day())]:
		if not d.has(r["label_key"]):
			e.append("missing key " + str(r["label_key"]))
	return e
