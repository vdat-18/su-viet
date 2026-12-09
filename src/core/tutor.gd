extends Node
## History tutor. Online: asks the local proxy (which holds the API key and does retrieval over the
## approved Codex). Offline: keyword retrieval over the same Codex. The game never talks to an AI provider
## directly and never contains an API key.

signal answer_ready(result: Dictionary)

var online := false
var busy := false
var _http: HTTPRequest
var _ping: HTTPRequest


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 90.0
	add_child(_http)
	_http.request_completed.connect(_on_answer)
	_ping = HTTPRequest.new()
	_ping.timeout = 4.0
	add_child(_ping)
	_ping.request_completed.connect(_on_ping)
	check()


func check() -> void:
	if not bool(Save.get_v("ai_enabled", true)):
		online = false
		return
	if OS.has_feature("web") and not may_reach(str(Save.get_v("proxy_url")),
			str(JavaScriptBridge.eval("window.location.hostname", true))):
		online = false
		return
	if _ping.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		_ping.request(str(Save.get_v("proxy_url")) + "/health")


## A public web page must not call the visitor's own machine: browsers block it or show a
## "access your local network" prompt. Only a page that is itself served locally may.
static func may_reach(url: String, page_host: String) -> bool:
	var local := ["127.0.0.1", "localhost", "[::1]"]
	var host := url.get_slice("://", 1).get_slice("/", 0)
	if not host.begins_with("["):
		host = host.get_slice(":", 0)
	else:
		host = host.get_slice("]", 0) + "]"
	return not local.has(host) or local.has(page_host)


func _on_ping(_r: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	online = code == 200


func ask(question: String, character: String = "ong_su") -> void:
	question = question.strip_edges().left(300)
	if question == "":
		return
	Save.set_v("tutor_questions", int(Save.get_v("tutor_questions", 0)) + 1)
	if online and bool(Save.get_v("ai_enabled", true)) and not busy:
		busy = true
		var body := JSON.stringify({
			"question": question, "character": character,
			"lang": Loc.lang, "bilingual": Loc.bilingual,
			"unlocked": Save.get_v("codex"),
		})
		var err := _http.request(str(Save.get_v("proxy_url")) + "/tutor",
			PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, body)
		if err == OK:
			return
		busy = false
	answer_ready.emit(offline_answer(question))


func _on_answer(_r: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	busy = false
	if code == 200:
		var p: Variant = JSON.parse_string(body.get_string_from_utf8())
		if p is Dictionary and p.has("answer"):
			p["mode"] = "ai"
			answer_ready.emit(p)
			return
	online = false
	answer_ready.emit({"text": Loc.t("tutor_fail"), "answer": Loc.t("tutor_fail"), "sources": [], "mode": "offline", "grounded": false})


## Keyword retrieval over the approved Codex; works with no network at all.
func offline_answer(question: String) -> Dictionary:
	var q := Loc.fold(question)
	var words: Array = []
	for w in q.split(" ", false):
		var t: String = str(w).strip_edges()
		t = t.trim_prefix("?").trim_suffix("?").trim_suffix(".").trim_suffix(",")
		if t.length() >= 3:
			words.append(t)
	var scored: Array = []
	for id in Data.codex:
		var c: Dictionary = Data.codex[id]
		var hay := Loc.fold(Loc.pick(c["title"], "vi") + " " + Loc.pick(c["body"], "vi") + " " + Loc.pick(c["title"], "en") + " " + Loc.pick(c["body"], "en"))
		var s := 0
		for w in words:
			if hay.find(w) >= 0:
				s += 1
		if Loc.fold(Loc.pick(c["title"], "vi")).find(q.strip_edges()) >= 0:
			s += 3
		if s > 0:
			scored.append([s, id])
	scored.sort_custom(func(a, b): return a[0] > b[0])
	if scored.is_empty():
		return {"answer": Loc.t("tutor_unknown"), "sources": [], "mode": "offline", "grounded": false}
	var best: Dictionary = Data.codex[scored[0][1]]
	var txt := Loc.pick(best["body"])
	if Loc.bilingual:
		txt += "\n\n" + Loc.pick(best["body"], Loc.other())
	return {"answer": txt, "sources": [scored[0][1]], "mode": "offline", "grounded": true}
