extends SceneTree
## Headless unit tests for src/core/search_index.gd (read-only; no save is touched).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/search_tests.gd --quit-after 3000

var S: GDScript = null
var _pass := 0
var _fail := 0
## Routes in main.gd SCENES that a result may open, with the args each target screen reads.
const ROUTES := {"people": ["person"], "dynasties": ["id"], "glossary": ["term"], "codex": ["episode", "card"]}


func _initialize() -> void:
	await process_frame
	S = load("res://src/core/search_index.gd")
	var tests: Array[Callable] = [t_normalize, t_short, t_trung, t_diacritics, t_rank, t_shape, t_limit, t_none, t_ui_keys]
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


func t_normalize() -> Array:
	var e: Array = []
	if S.normalize("Trưng Trắc") != "trung trac":
		e.append("Trưng Trắc -> '%s'" % S.normalize("Trưng Trắc"))
	if S.normalize("Đại Cồ Việt, Đông Sơn") != "dai co viet, dong son":
		e.append("đ not folded: '%s'" % S.normalize("Đại Cồ Việt, Đông Sơn"))
	if S.normalize("") != "":
		e.append("empty")
	return e


func t_short() -> Array:
	var e: Array = []
	for q in ["", "a", " a ", "  "]:
		if not S.query(q, 10).is_empty():
			e.append("query '%s' should be empty" % q)
	return e


func t_trung() -> Array:
	var r: Array = S.query("trung", 50)
	for y in r:
		if str(y["kind"]) == "person" and str(y["id"]) == "trung_sisters" and y["route"] == "people":
			return []
	return ["no person trung_sisters among %d results for 'trung'" % r.size()]


func t_diacritics() -> Array:
	var a: Array = S.query("trưng", 20)
	var b: Array = S.query("TRUNG", 20)
	if a.is_empty() or a.size() != b.size():
		return ["accented/plain queries differ: %d vs %d" % [a.size(), b.size()]]
	if a[0]["id"] != b[0]["id"]:
		return ["first hit differs"]
	return []


func t_rank() -> Array:
	var r: Array = S.query("hai ba", 50)
	var e: Array = []
	var seen_body := false
	for x in r:
		var starts: bool = S.normalize(str(x["title"])).begins_with("hai ba")
		if starts and seen_body:
			e.append("title-prefix hit '%s' after a weaker hit" % x["title"])
		if not starts:
			seen_body = true
	if r.is_empty():
		e.append("no result for 'hai ba'")
	return e


func t_shape() -> Array:
	var e: Array = []
	for q in ["trung", "ly", "nha", "dong", "tran"]:
		for x in S.query(q, 30):
			for k in ["kind", "id", "title", "snippet", "route", "args"]:
				if not x.has(k):
					e.append("%s: result lacks %s" % [q, k])
			if not ROUTES.has(x["route"]):
				e.append("unexpected route %s" % x["route"])
				continue
			for k in (x["args"] as Dictionary).keys():
				if not (ROUTES[x["route"]] as Array).has(k):
					e.append("route %s: unexpected arg %s" % [x["route"], k])
			if str(x["title"]) == "" or str(x["snippet"]).contains("\n"):
				e.append("bad title/snippet for %s" % x["id"])
	return e


func t_limit() -> Array:
	var r: Array = S.query("nguoi", 3)
	return [] if r.size() <= 3 else ["limit ignored: %d" % r.size()]


func t_none() -> Array:
	return [] if S.query("zzqxjv", 10).is_empty() else ["garbage query matched"]


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/search.json"))
	if not (d is Dictionary):
		return ["search.json unreadable"]
	for k in ["sr_title", "sr_ph", "sr_empty", "sr_none", "sr_tip", "sr_k_person", "sr_k_dynasty", "sr_k_term", "sr_k_episode", "sr_k_card"]:
		if not d.has(k):
			e.append("missing " + k)
			continue
		for l in ["vi", "en"]:
			if str(d[k].get(l, "")).strip_edges() == "":
				e.append("%s missing %s" % [k, l])
	return e
