extends SceneTree
## Headless tests for the data saver (src/core/data_saver.gd, src/ui/data_saver.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/data_saver_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var _pass := 0
var _fail := 0
var _save: Node
var DS: GDScript = null


func _initialize() -> void:
	await process_frame
	DS = load("res://src/core/data_saver.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_ds_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [test_pure, test_save_and_off_web, test_strings, test_screen]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func test_pure() -> Array:
	var e: Array = []
	if not DS.is_slow_type("2g") or not DS.is_slow_type("3G") or DS.is_slow_type("4g") or DS.is_slow_type(""):
		e.append("is_slow_type")
	if not DS.low_end(4, 8.0) or not DS.low_end(8, 2.0) or DS.low_end(8, 8.0) or DS.low_end(0, 0.0):
		e.append("low_end")
	if DS.norm_mode("zzz") != "auto" or DS.norm_mode("on") != "on":
		e.append("norm_mode")
	# reduce art
	if not DS.decide_reduce_art("on", false, false, false) or DS.decide_reduce_art("off", true, true, true):
		e.append("reduce on/off")
	if DS.decide_reduce_art("auto", false, false, false) or not DS.decide_reduce_art("auto", false, true, false) \
			or not DS.decide_reduce_art("auto", false, false, true) or not DS.decide_reduce_art("auto", true, false, false):
		e.append("reduce auto")
	# skip voice
	if not DS.decide_skip_voice("off", false, false, false):
		e.append("no wish must skip")
	if not DS.decide_skip_voice("on", true, false, false):
		e.append("on must skip")
	if DS.decide_skip_voice("off", true, true, true):
		e.append("off must follow the wish")
	if DS.decide_skip_voice("auto", true, false, false) or not DS.decide_skip_voice("auto", true, true, false) \
			or not DS.decide_skip_voice("auto", true, false, true):
		e.append("auto voice")
	# sizes
	if DS.remaining_mb(false, false) != 39 or DS.remaining_mb(true, false) != 0 or DS.remaining_mb(false, true) != 0:
		e.append("remaining_mb")
	if DS.total_mb(true) != 35 or DS.total_mb(false) != 74:
		e.append("total_mb")
	# hints always non-empty and use known keys
	for sv in [false, true]:
		for sl in [false, true]:
			for wk in [false, true]:
				for m in DS.MODES:
					for fx in [false, true]:
						var h: Array = DS.hints(sv, sl, wk, m, fx)
						if h.is_empty():
							e.append("hints empty")
						for k: String in h:
							if root.get_node("Loc").t(k) == k:
								e.append("hint key missing: " + k)
	return e


func test_save_and_off_web() -> Array:
	var e: Array = []
	# not on the web: probes are safe and say "nothing known"
	if DS.is_save_data() or DS.effective_type() != "" or DS.is_slow_network():
		e.append("web probes must be quiet off the web")
	DS.low_end_hint()  # must not raise
	if DS.mode() != "auto" or not DS.wants_voice():
		e.append("defaults should be auto + voice yes")
	DS.set_mode("on")
	if DS.mode() != "on" or not DS.should_skip_voice_download() or not DS.should_reduce_art():
		e.append("mode on")
	DS.set_mode("junk")
	if DS.mode() != "auto":
		e.append("junk mode must fall back to auto")
	DS.set_mode("off")
	DS.set_wants_voice(false)
	if not DS.should_skip_voice_download():
		e.append("no wish -> skip")
	DS.set_wants_voice(true)
	if DS.should_skip_voice_download():
		e.append("off + wish -> download")
	DS.mb_left()
	DS.set_mode("auto")
	return e


func test_strings() -> Array:
	var e: Array = []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/data_saver.json"))
	if not (d is Dictionary):
		return ["json did not parse"]
	for k: String in d:
		if not k.begins_with("ds_"):
			e.append("key without ds_ prefix: " + k)
		for l in ["vi", "en"]:
			if str(d[k].get(l, "")) == "":
				e.append("%s missing %s" % [k, l])
	return e


func _open(size: Vector2i, probe: Dictionary) -> Control:
	root.size = size
	var n: Control = load("res://src/ui/data_saver.gd").new()
	n.set("probe", probe)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func test_screen() -> Array:
	var e: Array = []
	var loc: Node = root.get_node("Loc")
	var old_lang := str(loc.lang)
	for lang in ["vi", "en"]:
		loc.lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			for probe in [{"save": false, "slow": false, "weak": false}, {"save": true, "slow": true, "weak": true}]:
				for mode in DS.MODES:
					DS.set_mode(mode)
					var n: Control = await _open(size, probe)
					if not bool(n.call("_buttons_ok")):
						e.append("button < 56 px: %s %s %s" % [lang, str(size), mode])
					var body: Control = n.get("_body")
					if body == null or body.get_child_count() < 4:
						e.append("body not built: %s %s" % [lang, str(size)])
					# a tap on a mode button rebuilds without error
					n.call("_rebuild")
					await process_frame
					n.queue_free()
					await process_frame
	loc.lang = old_lang
	DS.set_mode("auto")
	return e
