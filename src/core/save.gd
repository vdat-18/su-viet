extends Node
## Local save. Anonymous by design: no real name or email is ever collected.

signal codex_unlocked(id: String)
signal save_failed

var failed := false

const PATH := "user://save.json"  # the original save = profile 1 (see core/profiles.gd)
const Profiles = preload("res://src/core/profiles.gd")
var path := PATH  # save file of the active pupil profile
var d: Dictionary = {}
var _dirty := false
var _timer := 0.0


func _defaults() -> Dictionary:
	return {
		"lang": "vi", "bilingual": true, "music": 0.55, "sfx": 0.8, "voice": true,
		"shake": true, "assist": false, "touch": false,
		"nickname": "", "class_code": "", "teacher_pin": "",  # empty = not chosen yet: the adult area asks for one on first open
		"proxy_url": "http://127.0.0.1:8787", "ai_enabled": true,
		"codex": [], "done": {}, "stars": {}, "seen": [],
		"merit": 0, "unlocks": ["cung"], "weapon": "cung", "heat": 0,
		"perm": {}, "runs": 0, "wins": 0, "deaths": 0, "kills": 0, "play_seconds": 0.0,
		"quiz": {}, "qlog": [], "unlock_all": false, "tutor_questions": 0,
		# classroom mode (offline): the joined lesson code, the student's nickname and their result codes
		"class_lesson": "", "class_nick": "", "class_results": [], "class_watch": "",
		# teacher side of classroom mode: last lesson made and the result codes pasted in
		"teacher_lesson": "", "teacher_lesson_sel": [], "teacher_lesson_story": true, "teacher_import": "",
	}


func _ready() -> void:
	load_profile(Profiles.active_path())
	process_mode = Node.PROCESS_MODE_ALWAYS


## Load a save file (defaults for anything missing). Used at start and when a pupil profile is picked.
func load_profile(p_path: String) -> void:
	path = p_path
	d = _defaults()
	_dirty = false
	var had_lang := false
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				had_lang = p.has("lang")
				for k in p:
					d[k] = p[k]
	if not had_lang:  # first visit: follow the browser / OS language instead of forcing Vietnamese
		d["lang"] = "vi" if OS.get_locale_language() in ["vi", ""] else "en"
	Loc.lang = str(d["lang"])
	Loc.bilingual = bool(d["bilingual"])


func _process(delta: float) -> void:
	_timer += delta
	if _timer > 5.0:
		_timer = 0.0
		if _dirty:
			save()


func set_v(k: String, v: Variant) -> void:
	d[k] = v
	_dirty = true


func get_v(k: String, fallback: Variant = null) -> Variant:
	return d.get(k, fallback)


func save() -> void:
	_dirty = false
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d, "\t"))
		failed = false
	elif not failed:  # tell the player once (private mode / blocked storage), not every 5 seconds
		failed = true
		save_failed.emit()


## A tab that is hidden or closed on the web may never send a close request, so save when focus is lost.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if _dirty:
			save()


func has_codex(id: String) -> bool:
	return (d["codex"] as Array).has(id)


func unlock_codex(id: String) -> bool:
	if has_codex(id) or not Data.codex.has(id):
		return false
	(d["codex"] as Array).append(id)
	_dirty = true
	codex_unlocked.emit(id)
	save()
	return true


func mark_seen(key: String) -> bool:
	var a: Array = d["seen"]
	if a.has(key):
		return false
	a.append(key)
	_dirty = true
	return true


func record_quiz(topic: String, qid: String, ok: bool) -> void:
	var q: Dictionary = d["quiz"]
	if not q.has(topic):
		q[topic] = {"right": 0, "wrong": 0}
	q[topic]["right" if ok else "wrong"] += 1
	var log: Array = d["qlog"]
	log.append({"q": qid, "ok": ok})
	if log.size() > 300:
		log.pop_front()
	_dirty = true


## True when at least 4 of the last 10 quiz answers exist and fewer than half were right.
func struggling() -> bool:
	var log: Array = d["qlog"]
	if log.size() < 4:
		return false
	var n := mini(10, log.size())
	var ok := 0
	for i in n:
		if log[log.size() - 1 - i]["ok"]:
			ok += 1
	return float(ok) / float(n) < 0.5


func episode_done(id: String) -> bool:
	return (d["done"] as Dictionary).has(id)


func mark_done(id: String, stars: int) -> void:
	(d["done"] as Dictionary)[id] = true
	var s: Dictionary = d["stars"]
	s[id] = maxi(int(s.get(id, 0)), stars)
	_dirty = true
	save()


func add_merit(n: int) -> void:
	d["merit"] = int(d["merit"]) + n
	_dirty = true


func perm_level(id: String) -> int:
	return int((d["perm"] as Dictionary).get(id, 0))


func reset_all() -> void:
	d = _defaults()
	save()


## Classroom mode is on while a lesson code is stored.
func in_class() -> bool:
	return str(d.get("class_lesson", "")) != ""


## Keep a class result (one per code), newest last, capped so the save stays small.
func add_class_result(entry: Dictionary) -> void:
	var a: Array = d["class_results"]
	for r in a:
		if str(r.get("code", "")) == str(entry.get("code", "")):
			return
	a.append(entry)
	while a.size() > 200:
		a.pop_front()
	_dirty = true
	save()
