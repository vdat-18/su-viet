extends Node
## Local save. Anonymous by design: no real name or email is ever collected.

signal codex_unlocked(id: String)
signal save_failed
signal save_recovered(kind: String)  ## "corrupt" (started fresh, bad copy kept) or "restored" (loaded path.bak)
signal flushing  ## about to write on pause / close / page hide: counters should hand over what they hold

var failed := false

const PATH := "user://save.json"  # the original save = profile 1 (see core/profiles.gd)
const Profiles = preload("res://src/core/profiles.gd")
const Schema = preload("res://src/core/save_schema.gd")
var path := PATH  # save file of the active pupil profile
var d: Dictionary = {}
var _dirty := false
var _timer := 0.0
var _file_ok := true  # the file on disk is a good copy (safe to rotate into path.bak)
var recovered := ""   # "", "corrupt" or "restored": how the last load_profile went
var _js_cb: JavaScriptObject = null
const BAD_KEEP := 3
const MAX_TEXT := 65536
const MAX_LIST := 5000
const LOG_CAPS := {"qlog": 300, "class_results": 200, "seen": 2000}
const TEXT_CAPS := {"teacher_import": 20000, "nickname": 64, "class_nick": 64}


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
	_hook_web()


## Load a save file (defaults for anything missing). Used at start and when a pupil profile is picked.
## A corrupt file is never silently replaced: the bad copy is kept (path.bad*), the last good copy
## (path.bak) is tried, and `recovered` says what happened so the UI can tell the player.
func load_profile(p_path: String) -> void:
	path = p_path
	d = _defaults()
	_dirty = false
	_file_ok = true
	recovered = ""
	var had_lang := false
	var p: Variant = null
	if FileAccess.file_exists(path):
		p = _read_dict(path)
		if p == null:  # unreadable, not an object, or empty (power loss): never a good copy to rotate into .bak
			_file_ok = false
			if _file_len(path) > 0:  # only a file with bytes is worth keeping
				_keep_bad_copy()
				recovered = "corrupt"
			if FileAccess.file_exists(path + ".bak"):
				p = _read_dict(path + ".bak")
				if p != null:
					recovered = "restored"
	elif FileAccess.file_exists(path + ".bak"):  # the main file vanished mid-rename: use the last good copy
		p = _read_dict(path + ".bak")
		if p != null:
			recovered = "restored"
			_file_ok = false
	if p is Dictionary:
		for k in p:
			d[k] = p[k]
		had_lang = str((p as Dictionary).get("lang")) in ["vi", "en"]
	_repair(d)
	if not had_lang:  # first visit: follow the browser / OS language instead of forcing Vietnamese
		d["lang"] = "vi" if OS.get_locale_language() in ["vi", ""] else "en"
	Loc.lang = str(d["lang"])
	Loc.bilingual = bool(d["bilingual"])
	if recovered != "":
		call_deferred("emit_signal", "save_recovered", recovered)


static func _file_len(p: String) -> int:
	var f := FileAccess.open(p, FileAccess.READ)
	return f.get_length() if f else 0


## The parsed JSON object of a file, or null when it is unreadable or not an object.
static func _read_dict(p: String) -> Variant:
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return null
	var parser := JSON.new()  # no console error spam for a damaged file
	if parser.parse(f.get_as_text()) != OK:
		return null
	return parser.data if parser.data is Dictionary else null


## Copy an unreadable save to path.bad, path.bad2, path.bad3 (newest first, at most BAD_KEEP copies).
func _keep_bad_copy() -> void:
	for i in range(BAD_KEEP, 1, -1):
		var older := path + (".bad" if i == 2 else ".bad%d" % (i - 1))
		if FileAccess.file_exists(older):
			DirAccess.copy_absolute(older, path + ".bad%d" % i)
	DirAccess.copy_absolute(path, path + ".bad")


## Force every value of a loaded dictionary to the type the game expects, so a hand-edited, truncated or
## foreign save can never half-build a screen. Core keys follow _defaults(); free-growing lists are capped.
func _repair(dd: Dictionary) -> void:
	var defs := _defaults()
	for k: String in defs:
		var dv: Variant = defs[k]
		var v: Variant = dd.get(k)
		match typeof(dv):
			TYPE_BOOL:
				if not (v is bool):
					dd[k] = dv
			TYPE_STRING:
				if not (v is String):
					dd[k] = dv
			TYPE_INT:
				dd[k] = int(clampf(float(v), -1.0e12, 1.0e12)) if (v is int or v is float) and is_finite(float(v)) else dv
			TYPE_FLOAT:
				dd[k] = clampf(float(v), -1.0e12, 1.0e12) if (v is int or v is float) and is_finite(float(v)) else dv
			TYPE_ARRAY:
				dd[k] = v if v is Array else []
			TYPE_DICTIONARY:
				dd[k] = v if v is Dictionary else {}
	# elements the core methods index into
	dd["codex"] = _only_strings(dd["codex"])
	dd["seen"] = _only_strings(dd["seen"])
	dd["unlocks"] = _only_strings(dd["unlocks"])
	dd["teacher_lesson_sel"] = _only_strings(dd["teacher_lesson_sel"])
	var qlog: Array = []
	for e in (dd["qlog"] as Array):
		if e is Dictionary and e.get("ok") is bool:
			qlog.append(e)
	dd["qlog"] = qlog
	var quiz := {}
	for t in (dd["quiz"] as Dictionary):
		var e: Variant = dd["quiz"][t]
		if e is Dictionary and (e.get("right") is int or e.get("right") is float) and (e.get("wrong") is int or e.get("wrong") is float):
			quiz[t] = {"right": int(e["right"]), "wrong": int(e["wrong"])}
	dd["quiz"] = quiz
	var stars := {}
	for t in (dd["stars"] as Dictionary):
		var e: Variant = dd["stars"][t]
		if e is int or e is float:
			stars[t] = int(e)
	dd["stars"] = stars
	var perm := {}
	for t in (dd["perm"] as Dictionary):
		var e: Variant = dd["perm"][t]
		if e is int or e is float:
			perm[t] = int(e)
	dd["perm"] = perm
	var cr: Array = []
	for e in (dd["class_results"] as Array):
		if e is Dictionary:
			cr.append(e)
	dd["class_results"] = cr
	Schema.repair(dd)
	_cap_growth(dd)


static func _only_strings(a: Array) -> Array:
	var out: Array = []
	for x in a:
		if x is String:
			out.append(x)
	return out


## Growth cap: logs keep their newest entries, free text and unknown lists cannot grow without bound.
static func _cap_growth(dd: Dictionary) -> void:
	for k: String in LOG_CAPS:
		if dd.get(k) is Array and (dd[k] as Array).size() > int(LOG_CAPS[k]):
			var a: Array = dd[k]
			dd[k] = a.slice(a.size() - int(LOG_CAPS[k]))
	for k in dd:
		var v: Variant = dd[k]
		if v is String:
			var cap := int(TEXT_CAPS.get(k, MAX_TEXT))
			if (v as String).length() > cap:
				dd[k] = (v as String).substr(0, cap)
		elif v is Array and (v as Array).size() > MAX_LIST and not LOG_CAPS.has(k):
			dd[k] = (v as Array).slice((v as Array).size() - MAX_LIST)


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


## Write the save atomically: temp file first, then the previous good file becomes path.bak and the temp
## file takes its place. A failed write keeps the dirty flag so the next tick tries again.
func save() -> void:
	_cap_growth(d)
	var tmp := path + ".tmp"
	var ok := false
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		ok = f.get_error() == OK
		f.close()
		if ok:
			ok = _commit(tmp)
	if ok:
		_dirty = false
		_file_ok = true
		failed = false
	else:
		_dirty = true  # retry on the next autosave tick
		if not failed:  # tell the player once (private mode / blocked storage), not every 5 seconds
			failed = true
			save_failed.emit()


## Move the finished temp file into place; the old good file is kept as path.bak (never a bad one).
func _commit(tmp: String) -> bool:
	var da := DirAccess.open(path.get_base_dir())
	if da == null:
		return false
	var base := path.get_file()
	var had := da.file_exists(base)
	if had and _file_ok:
		da.rename(base, base + ".bak")  # overwrites an older .bak
	if da.rename(base + ".tmp", base) != OK:
		if had and _file_ok:
			da.rename(base + ".bak", base)  # put the old file back
		return false
	return true


## Save now if anything changed; also asks listeners (screen-time counter) to write what they hold.
func flush() -> void:
	flushing.emit()
	if _dirty:
		save()


## On the web, closing or hiding a tab may send no close request: hook pagehide / visibilitychange.
func _hook_web() -> void:
	if not OS.has_feature("web"):
		return
	_js_cb = JavaScriptBridge.create_callback(_on_page_hide)
	var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
	var doc: JavaScriptObject = JavaScriptBridge.get_interface("document")
	if win:
		win.addEventListener("pagehide", _js_cb)
	if doc:
		doc.addEventListener("visibilitychange", _js_cb)


func _on_page_hide(_args: Array) -> void:
	flush()


## A tab that is hidden or closed on the web may never send a close request, so save when focus is lost.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		flush()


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
