extends Node
## Web only: the narration (about 39 MB) is not in index.pck, so the game starts sooner.
## Two ways to get it, chosen by USE_GROUPS (and by what the server has):
##  - per-episode packs (default): voice_manifest.json lists voice_<ep code>.pck files (about 1 MB each, made by
##    tools/split_voice.py + tools/make_voice_packs.gd). A pack is fetched the first time a screen of that episode is
##    open (story, listen, kid story, bedtime, quiz ...), only if narration is wanted and data-saver mode is off.
##    Nothing blocks: text shows at once, the recording follows; a failed pack is retried a few times, then ignored.
##  - legacy: one voice.pck with everything (USE_GROUPS = false, or no manifest on the server and LEGACY_FALLBACK).
## Not on the web nothing happens here: the recordings are in the exported game itself.
## Screens are not edited: the node looks at the open screen (see episodes_of_scene) and calls "voice_ready" on
## the group "voice_listeners" when a pack was mounted.

const USE_GROUPS := true         # false = the old single voice.pck path only
const LEGACY_FALLBACK := true    # groups on, but the server has no voice_manifest.json -> try voice.pck
const SAMPLE := "res://assets/audio/vo/ep01_hongbang_intro0.mp3"
const GROUP := "voice_listeners"
const TARGET := "/tmp/voice.pck"  # in-memory file system: not kept in the browser's storage
const MANIFEST := "voice_manifest.json"
const TMP_DIR := "/tmp/"
const POLL_S := 0.6

var _loader: Loader


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.has_feature("web"):
		return
	if USE_GROUPS:
		_start_groups()
	elif not ResourceLoader.exists(SAMPLE):
		_start_legacy()


# ---------------------------------------------------------------- legacy: one voice.pck
func _start_legacy() -> void:
	if ResourceLoader.exists(SAMPLE):
		return
	if load("res://src/core/data_saver.gd").should_skip_voice_download():  # data-saver mode: skip the voice pack
		return
	var http := HTTPRequest.new()
	http.accept_gzip = false  # the browser has already unpacked the response; a second pass fails
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray):
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			if keep(TARGET, body) and mount(TARGET):
				get_tree().call_group(GROUP, "voice_ready")  # screens that listed the recordings
		http.queue_free())
	http.request(_url("voice.pck"))


## Writes a downloaded pack where load_resource_pack can read it. HTTPRequest.download_file is no use on the web: in
## Godot 4.7 it deletes the finished file whenever the browser does not tell the length of the answer.
static func keep(path: String, body: PackedByteArray) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null or body.is_empty():
		return false
	f.store_buffer(body)
	return f.get_error() == OK


static func mount(path: String) -> bool:
	return ProjectSettings.load_resource_pack(path, false)


# ---------------------------------------------------------------- per-episode packs
func _url(name: String) -> String:
	return str(JavaScriptBridge.eval("new URL('%s', window.location.href).href" % name, true))


const MANIFEST_TRIES := 3


## What to do after a manifest request: "ok" | "retry" | "legacy" (a clean 404 only) | "give_up".
static func manifest_action(result: int, code: int, attempt: int, parsed_ok: bool) -> String:
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		return "ok" if parsed_ok else ("retry" if attempt + 1 < MANIFEST_TRIES else "give_up")
	if result == HTTPRequest.RESULT_SUCCESS and code == 404:
		return "legacy" if LEGACY_FALLBACK else "give_up"
	return "retry" if attempt + 1 < MANIFEST_TRIES else "give_up"


func _start_groups(attempt: int = 0) -> void:
	var http := HTTPRequest.new()
	http.accept_gzip = false
	http.timeout = 20.0
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray):
		http.queue_free()
		_on_manifest(result, code, body, attempt))
	if http.request(_url(MANIFEST)) != OK:
		http.queue_free()
		_on_manifest(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedByteArray(), attempt)


func _on_manifest(result: int, code: int, body: PackedByteArray, attempt: int) -> void:
	var l := Loader.new()
	var parsed := result == HTTPRequest.RESULT_SUCCESS and code == 200 and l.load_manifest(body.get_string_from_utf8())
	var act := manifest_action(result, code, attempt, parsed)
	if act == "ok":
		l.fetch = _fetch_pack
		l.mount = mount
		l.allowed = _voice_allowed
		l.on_ready = func(g: String): get_tree().call_group(GROUP, "voice_ready")
		_loader = l
		var t := Timer.new()
		t.wait_time = POLL_S
		t.timeout.connect(_poll)
		add_child(t)
		t.start()
	elif act == "retry":
		_retry_manifest(attempt + 1)
	elif act == "legacy":
		_start_legacy()


func _retry_manifest(attempt: int) -> void:
	await get_tree().create_timer(2.0 * pow(2.0, attempt - 1)).timeout  # 2 s, 4 s
	_start_groups(attempt)


func _voice_allowed() -> bool:
	return bool(Save.get_v("voice", true)) and not load("res://src/core/data_saver.gd").should_skip_voice_download()


func _fetch_pack(name: String, done: Callable) -> void:
	var http := HTTPRequest.new()
	var path := TMP_DIR + name
	http.accept_gzip = false
	http.timeout = 90.0
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray):
		http.queue_free()
		done.call(result == HTTPRequest.RESULT_SUCCESS and code == 200 and keep(path, body), path))
	if http.request(_url(name)) != OK:
		http.queue_free()
		done.call(false, path)


func _poll() -> void:
	if _loader == null:
		return
	var main := get_parent()
	var scene: Object = main.get("current") if main != null else null
	var codes := episodes_of_scene(scene)
	_loader.tick(Time.get_ticks_msec() / 1000.0)
	for c in codes:
		_loader.need(c)
	if codes.is_empty() or _loader.active == "":
		_prefetch_one()


## When nothing else is loading, quietly fetch one pack of an episode the player has already finished, so the
## gallery, bedtime playlists and general quiz modes (which cannot name an episode) find their narration.
## One small pack (about 1 MB) at a time; skipped in data-saver mode or with narration off (Loader.allowed).
func _prefetch_one() -> void:
	if _loader.active != "" or not _loader.queue.is_empty():
		return
	var done: Variant = Save.get_v("done", {})
	if not (done is Dictionary):
		return
	for id in (done as Dictionary):
		var c := code_of(str(id))
		if c != "" and _loader.state_of(c) == "idle" and _loader.groups.has(c):
			_loader.need(c)
			return


## Ask for an episode's pack now (a screen can call this when the player picks an episode). Safe anywhere.
func need(episode_id: String) -> void:
	if _loader != null:
		_loader.need(code_of(episode_id))


## "ep04b_xxx" -> "ep04b"; the prologue and the guide -> "guide"; "" -> "".
static func code_of(episode_id: String) -> String:
	if episode_id == "":
		return ""
	if episode_id.begins_with("_") or episode_id == "guide":
		return "guide"
	return episode_id.split("_")[0]


## Episode codes the open screen can need recordings of. Looks at plain properties only (no screen is edited):
## args.episode (listen, kid story, quiz, games), _ep_id (story; "" = the guide's prologue), _id (kid story),
## entries[cur] (listen picker/player), tracks[index].ep (bedtime player).
static func episodes_of_scene(scene: Object) -> Array[String]:
	var out: Array[String] = []
	if scene == null or not is_instance_valid(scene):
		return out
	var a: Variant = scene.get("args")
	if a is Dictionary and str((a as Dictionary).get("episode", "")) != "":
		out.append(code_of(str((a as Dictionary)["episode"])))
	var scr: Variant = scene.get_script()
	var sname: String = str((scr as Script).resource_path).get_file() if scr is Script else ""
	if sname == "story.gd":
		var ep: Variant = scene.get("_ep_id")
		out.append(code_of(str(ep) if ep != null else "") if str(ep) != "" else "guide")
	var kid: Variant = scene.get("_id")
	if sname == "kidstory.gd" and kid != null and str(kid) != "":
		out.append(code_of(str(kid)))
	var ents: Variant = scene.get("entries")
	var cur: Variant = scene.get("cur")
	if ents is Array and cur != null and int(cur) >= 0 and int(cur) < (ents as Array).size():
		var e: Variant = (ents as Array)[int(cur)]
		if e is Dictionary:
			out.append(code_of(str((e as Dictionary).get("id", ""))))
	var tr: Variant = scene.get("tracks")
	var ix: Variant = scene.get("index")
	if tr is Array and ix != null and int(ix) >= 0 and int(ix) < (tr as Array).size():
		var t: Variant = (tr as Array)[int(ix)]
		if t is Dictionary:
			out.append(code_of(str((t as Dictionary).get("ep", ""))))
	var uniq: Array[String] = []
	for c in out:
		if c != "" and not uniq.has(c):
			uniq.append(c)
	return uniq


## Megabytes (10^6 bytes) of the packs not mounted yet; -1 when there is no manifest (not on the web, or legacy).
static func unloaded_mb() -> int:
	var b := _static_unloaded_bytes
	return -1 if b < 0 else int(ceil(float(b) / 1e6))


static var _static_unloaded_bytes := -1


static func _set_unloaded(b: int) -> void:
	_static_unloaded_bytes = b


# ---------------------------------------------------------------- the loader (pure, tested with a fake fetch)
class Loader extends RefCounted:
	const MAX_TRIES := 3
	const RETRY_S := 20.0
	const NAME_RE := "^voice_[a-z0-9]+\\.pck$"
	var groups: Dictionary = {}   # code -> {name, bytes, files}
	var state: Dictionary = {}    # code -> "queued" | "loading" | "ready" | "failed"
	var tries: Dictionary = {}
	var retry_at: Dictionary = {}
	var queue: Array[String] = []
	var active := ""
	var now := 0.0
	var retry_s := RETRY_S
	var counted := true        # report what is left to unloaded_mb(); the picture packs (artpack.gd) do not
	var fetch: Callable        # (name: String, done: Callable(ok: bool, path: String))
	var mount: Callable        # (path: String) -> bool
	var allowed: Callable      # () -> bool: voice wanted and not in data-saver mode
	var on_ready: Callable     # (code: String)

	## {code: {name, bytes, files}} from the manifest text; {} when it is not valid. Bad entries are dropped.
	static func parse_manifest(text: String) -> Dictionary:
		var d: Variant = JSON.parse_string(text)
		if not (d is Dictionary) or int((d as Dictionary).get("version", 0)) != 1:
			return {}
		var g: Variant = (d as Dictionary).get("groups", {})
		if not (g is Dictionary):
			return {}
		var re := RegEx.create_from_string(NAME_RE)
		var out := {}
		for code in (g as Dictionary):
			var e: Variant = (g as Dictionary)[code]
			if not (e is Dictionary) or not re.search(str((e as Dictionary).get("name", ""))):
				continue
			var bytes := int((e as Dictionary).get("bytes", 0))
			var files := int((e as Dictionary).get("files", 0))
			if bytes <= 0 or files <= 0 or str(code) == "":
				continue
			out[str(code)] = {"name": str((e as Dictionary)["name"]), "bytes": bytes, "files": files}
		return out

	func load_manifest(text: String) -> bool:
		groups = parse_manifest(text)
		load("res://src/core/voicepack.gd")._set_unloaded(unloaded_bytes())
		return not groups.is_empty()

	func tick(t: float) -> void:
		now = t

	func state_of(code: String) -> String:
		return str(state.get(code, "idle"))

	## Make sure a group's pack is coming. Returns its state: idle (no such group), queued, loading, ready, failed,
	## or "skipped" when narration is not wanted (nothing is fetched).
	## `first`: before the others that wait.
	func need(code: String, first := false) -> String:
		if not groups.has(code):
			return "idle"
		var s := state_of(code)
		if s == "queued" and first:
			queue.erase(code)
			queue.push_front(code)
		if s == "ready" or s == "loading" or s == "queued":
			return s
		if s == "failed" and (int(tries.get(code, 0)) >= MAX_TRIES or now < float(retry_at.get(code, 0.0))):
			return s
		if allowed.is_valid() and not bool(allowed.call()):
			return "skipped"
		state[code] = "queued"
		if first:
			queue.push_front(code)
		else:
			queue.append(code)
		_pump()
		return state_of(code)

	func _pump() -> void:
		if active != "" or queue.is_empty():
			return
		active = queue.pop_front()
		state[active] = "loading"
		fetch.call(str(groups[active]["name"]), _finished.bind(active))

	func _finished(ok: bool, path: String, code: String) -> void:
		active = ""
		if ok and mount.call(path):
			state[code] = "ready"
			if counted:
				load("res://src/core/voicepack.gd")._set_unloaded(unloaded_bytes())
			if on_ready.is_valid():
				on_ready.call(code)
		else:
			state[code] = "failed"
			tries[code] = int(tries.get(code, 0)) + 1
			retry_at[code] = now + retry_s
		_pump()

	func loaded_bytes() -> int:
		var n := 0
		for c in groups:
			if state_of(c) == "ready":
				n += int(groups[c]["bytes"])
		return n

	func unloaded_bytes() -> int:
		var n := 0
		for c in groups:
			if state_of(c) != "ready":
				n += int(groups[c]["bytes"])
		return n

