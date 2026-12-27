extends SceneTree
## Headless tests for the per-episode narration packs (src/core/voicepack.gd). No network, no real packs.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/voicepack_tests.gd --quit-after 3000
## The file-to-group rule itself (every vo file in exactly one group) is checked in python: tests/web_shell_check.py.

var _pass := 0
var _fail := 0
var VP: GDScript = null


func _initialize() -> void:
	await process_frame
	VP = load("res://src/core/voicepack.gd")
	var tests: Array[Callable] = [test_manifest, test_codes, test_episode_codes_match_files, test_loader, test_retry, test_skip,
			test_scene_probe, test_not_web, test_manifest_action, test_keep]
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


const GOOD := '{"version":1,"groups":{"ep01":{"name":"voice_ep01.pck","bytes":1000000,"files":18},"ep04b":{"name":"voice_ep04b.pck","bytes":2500000,"files":26},"guide":{"name":"voice_guide.pck","bytes":200000,"files":8}}}'


func _loader(fetch: Callable, ok_mount := true) -> RefCounted:
	var l: RefCounted = VP.Loader.new()
	l.load_manifest(GOOD)
	l.fetch = fetch
	l.mount = func(_p: String) -> bool: return ok_mount
	l.allowed = func() -> bool: return true
	return l


func test_manifest() -> Array:
	var e: Array = []
	var g: Dictionary = VP.Loader.parse_manifest(GOOD)
	if g.size() != 3 or int(g["ep04b"]["bytes"]) != 2500000 or str(g["ep01"]["name"]) != "voice_ep01.pck" or int(g["guide"]["files"]) != 8:
		e.append("good manifest parsed wrong: %s" % str(g))
	for bad in ["", "nonsense", "[]", '{"version":2,"groups":{}}', '{"version":1}', '{"version":1,"groups":[]}']:
		if not (VP.Loader.parse_manifest(bad) as Dictionary).is_empty():
			e.append("bad manifest accepted: " + bad)
	# bad entries are dropped, good ones stay; no path tricks in a pack name
	var mixed := '{"version":1,"groups":{"a":{"name":"../evil.pck","bytes":5,"files":1},"b":{"name":"voice_b.pck","bytes":0,"files":1},"c":{"name":"voice_c.pck","bytes":5,"files":0},"d":{"name":"voice_d.pck","bytes":5,"files":1},"e":5,"f":{"name":"voice_f.txt","bytes":5,"files":1},"g":{"name":"voice_G.pck","bytes":5,"files":1}}}'
	var m: Dictionary = VP.Loader.parse_manifest(mixed)
	if m.keys() != ["d"]:
		e.append("only the valid entry must survive, got %s" % str(m.keys()))
	return e


## A downloaded pack is written by the game itself (HTTPRequest.download_file loses it on the web).
func test_keep() -> Array:
	var e: Array = []
	var path := "user://keep_test.bin"
	var body := PackedByteArray([1, 2, 3, 250])
	if not VP.keep(path, body) or FileAccess.get_file_as_bytes(path) != body:
		e.append("the body was not written")
	DirAccess.remove_absolute(path)
	if VP.keep(path, PackedByteArray()) or VP.keep("user://no_such_folder/x", body):
		e.append("an empty body or a bad path must not count as kept")
	for p in ["res://src/core/voicepack.gd", "res://src/core/artpack.gd"]:
		if FileAccess.get_file_as_string(p).contains(".download_file ="):
			e.append("%s uses download_file" % p)
	return e


func test_codes() -> Array:
	var e: Array = []
	var cases := {"ep04b_xyz_intro": "ep04b", "ep01_hongbang": "ep01", "_prologue": "guide", "guide": "guide", "": "", "ep00_tiensu_dongson": "ep00"}
	for k: String in cases:
		if VP.code_of(k) != cases[k]:
			e.append("code_of(%s) = %s" % [k, VP.code_of(k)])
	return e


## Every real episode id has a code, codes are unique, and every narration file belongs to one of those codes.
func test_episode_codes_match_files() -> Array:
	var e: Array = []
	var codes := {}
	for f in DirAccess.get_files_at("res://src/data/episodes"):
		if f.ends_with(".json") and f.begins_with("ep"):
			var c: String = VP.code_of(f.get_basename())
			if codes.has(c):
				e.append("two episodes share the code " + c)
			codes[c] = true
	codes["guide"] = true
	var seen := 0
	for f in DirAccess.get_files_at("res://assets/audio/vo"):
		if f.ends_with(".mp3.import"):
			seen += 1
			var c: String = "guide" if f.begins_with("guide_") else VP.code_of(f)
			if not codes.has(c):
				e.append("no episode for narration file " + f)
	for f in DirAccess.get_files_at("res://assets/audio/vo/quiz"):  # their owner episode comes from the data: python test
		seen += 1 if f.ends_with(".mp3.import") else 0
	if seen < 500:
		e.append("expected the narration files, saw %d" % seen)
	return e


func test_loader() -> Array:
	var e: Array = []
	var log: Array = []
	var pending: Array = []  # fake network: each fetch waits until the test completes it
	var l: RefCounted = _loader(func(name: String, done: Callable) -> void:
		log.append(name)
		pending.append(done))
	var ready: Array = []
	l.on_ready = func(c: String) -> void: ready.append(c)
	if l.need("nope") != "idle" or not log.is_empty():
		e.append("unknown group must do nothing")
	if l.need("ep01") != "loading" or log != ["voice_ep01.pck"]:
		e.append("first need must start the fetch")
	if l.need("ep01") != "loading" or log.size() != 1:
		e.append("a second need must not fetch twice")
	if l.need("ep04b") != "queued" or log.size() != 1:
		e.append("only one download at a time: the next waits")
	if l.unloaded_bytes() != 3700000 or l.loaded_bytes() != 0:
		e.append("bytes before: %d / %d" % [l.unloaded_bytes(), l.loaded_bytes()])
	pending.pop_front().call(true, "/tmp/voice_ep01.pck")
	if l.state_of("ep01") != "ready" or ready != ["ep01"]:
		e.append("ep01 should be ready and announced")
	if l.state_of("ep04b") != "loading" or log != ["voice_ep01.pck", "voice_ep04b.pck"]:
		e.append("the queue must move on by itself")
	pending.pop_front().call(true, "/tmp/voice_ep04b.pck")
	if l.loaded_bytes() != 3500000 or l.unloaded_bytes() != 200000:
		e.append("bytes after: %d / %d" % [l.loaded_bytes(), l.unloaded_bytes()])
	if l.need("ep01") != "ready" or log.size() != 2:
		e.append("a ready pack is never fetched again")
	return e


func test_retry() -> Array:
	var e: Array = []
	var log: Array = []
	var pending: Array = []
	var l: RefCounted = _loader(func(name: String, done: Callable) -> void:
		log.append(name)
		pending.append(done))
	l.tick(100.0)
	l.need("ep01")
	pending.pop_front().call(false, "")  # network error
	if l.state_of("ep01") != "failed":
		e.append("a failed fetch is 'failed' (silent fallback: nothing else happens)")
	l.tick(105.0)
	if l.need("ep01") != "failed" or log.size() != 1:
		e.append("no retry before the pause is over")
	l.tick(130.0)
	if l.need("ep01") != "loading" or log.size() != 2:
		e.append("retry after the pause")
	pending.pop_front().call(false, "")
	l.tick(200.0)
	l.need("ep01")
	pending.pop_front().call(false, "")  # third failure
	l.tick(900.0)
	if l.need("ep01") != "failed" or log.size() != 3:
		e.append("gives up after %d tries" % l.MAX_TRIES)
	# a pack that arrives but cannot be mounted counts as a failure too
	var l2: RefCounted = _loader(func(_n: String, done: Callable) -> void: done.call(true, "/tmp/x.pck"), false)
	l2.need("guide")
	if l2.state_of("guide") != "failed":
		e.append("mount failure must be 'failed'")
	return e


func test_skip() -> Array:
	var e: Array = []
	var log: Array = []
	var l: RefCounted = _loader(func(name: String, _d: Callable) -> void: log.append(name))
	var on := [false]
	l.allowed = func() -> bool: return on[0]
	if l.need("ep01") != "skipped" or not log.is_empty() or l.state_of("ep01") != "idle":
		e.append("voice off / data saver on: nothing is fetched")
	on[0] = true
	if l.need("ep01") != "loading" or log.size() != 1:
		e.append("once allowed it fetches")
	# data-saver decision used by the node: voice off, mode on, saver -> skip (pure function)
	var DS: GDScript = load("res://src/core/data_saver.gd")
	if not DS.decide_skip_voice("auto", false, false, false) or not DS.decide_skip_voice("on", true, false, false):
		e.append("data saver must skip")
	return e


func test_scene_probe() -> Array:
	var e: Array = []
	var gs := GDScript.new()
	gs.source_code = "extends Node\nvar args := {}\nvar entries := []\nvar cur := -1\nvar tracks := []\nvar index := 0\n"
	gs.reload()
	var n: Node = gs.new()
	if not (VP.episodes_of_scene(n) as Array).is_empty() or not (VP.episodes_of_scene(null) as Array).is_empty():
		e.append("empty scene needs nothing")
	n.args = {"episode": "ep04b_abc"}
	n.entries = [{"id": "ep01_hongbang"}, {"id": "_prologue"}]
	n.cur = 1
	n.tracks = [{"ep": "ep01_hongbang"}]
	var got: Array = VP.episodes_of_scene(n)
	if got != ["ep04b", "guide", "ep01"]:
		e.append("probe gave %s" % str(got))
	n.free()
	return e


func test_not_web() -> Array:
	var e: Array = []
	# off the web the node does nothing: no manifest request, no children, no timers
	var node: Node = VP.new()
	root.add_child(node)
	if node.get_child_count() != 0:
		e.append("non-web build must not start any download")
	node.queue_free()
	if VP.USE_GROUPS != true or VP.LEGACY_FALLBACK != true:
		e.append("flags changed: update the tests and the build script together")
	return e


func test_manifest_action() -> Array:
	var e: Array = []
	var ok := HTTPRequest.RESULT_SUCCESS
	var bad := HTTPRequest.RESULT_TIMEOUT
	if VP.manifest_action(ok, 200, 0, true) != "ok":
		e.append("good manifest must be accepted")
	if VP.manifest_action(ok, 404, 0, false) != "legacy":
		e.append("a clean 404 uses the legacy fallback")
	if VP.manifest_action(bad, 0, 0, false) != "retry" or VP.manifest_action(ok, 503, 1, false) != "retry":
		e.append("a timeout or 5xx must be retried")
	if VP.manifest_action(bad, 0, 2, false) != "give_up" or VP.manifest_action(ok, 500, 2, false) != "give_up":
		e.append("after the last try give up, never fall back to the 39 MB legacy pack")
	if VP.manifest_action(ok, 200, 0, false) != "retry":
		e.append("an unparsable 200 is retried")
	return e
