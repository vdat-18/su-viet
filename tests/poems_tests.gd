extends SceneTree
## Headless tests for src/core/poems.gd, src/data/poems.json and the pm_ strings (the save is not touched).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/poems_tests.gd --quit-after 3000

var P: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	P = load("res://src/core/poems.gd")
	var tests: Array[Callable] = [t_data, t_questions, t_shuffle, t_order_flag, t_ui_keys]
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


func t_data() -> Array:
	var errs: Array = P.validate()
	if P.all().size() < 5:
		errs.append("fewer than 5 texts")
	return errs


func t_questions() -> Array:
	for e in P.all():
		var id := str(e["id"])
		for n in P.question_count(id):
			for s in 20:
				var q: Dictionary = P.question(id, n, s)
				if q.is_empty():
					return ["%s %d empty" % [id, n]]
				var ch: Array = q["choices"]
				if ch.size() != 3 or str(ch[int(q["answer"])]) != str(q["word"]):
					return ["%s %d: answer index wrong" % [id, n]]
				if not str(q["lines"][int(q["line"])]).contains(P.BLANK):
					return ["%s %d: no blank shown" % [id, n]]
				if str(q["lines"][int(q["line"])]).contains(str(q["word"])):
					return ["%s %d: word still visible" % [id, n]]
	if not P.question("nam_quoc", 99, 1).is_empty() or not P.question("nope", 0, 1).is_empty():
		return ["out of range must give {}"]
	return []


func t_shuffle() -> Array:
	for n in [2, 3, 4, 6]:
		for s in 200:
			var p: Array = P.shuffled(n, s)
			var sorted := p.duplicate()
			sorted.sort()
			var want: Array = []
			for i in n:
				want.append(i)
			if sorted != want:
				return ["not a permutation"]
			if P.is_ordered(p):
				return ["identity for n=%d seed=%d" % [n, s]]
	return []


func t_order_flag() -> Array:
	if not P.can_order("nam_quoc") or P.can_order("tuyen_ngon") or P.can_order("zzz"):
		return ["can_order wrong"]
	return []


func t_ui_keys() -> Array:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/poems.json"))
	if not (raw is Dictionary):
		return ["ui/poems.json unreadable"]
	var errs: Array = []
	for k in raw:
		if not str(k).begins_with("pm_"):
			errs.append("key without pm_ prefix: " + str(k))
		if str(raw[k].get("vi", "")) == "" or str(raw[k].get("en", "")) == "":
			errs.append("empty string " + str(k))
	return errs
