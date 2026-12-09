extends SceneTree
## Headless tests for src/core/instruments.gd, src/data/instruments.json, the ins_ strings and the screen
## (the real save is never written: the screen test points Save at a scratch file).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/instruments_tests.gd --quit-after 3000

const IDS: Array[String] = ["trongdong", "danbau", "saotruc", "dantranh", "dannguyet", "dannhi", "trongcom", "trung", "congchieng", "danda"]
var K: GDScript = null
var _d: Dictionary
var _loc: Node
var _pass := 0
var _fail := 0


class FakeSave extends RefCounted:
	var d := {}
	func get_v(k: String, fallback: Variant = null) -> Variant:
		return d.get(k, fallback)
	func set_v(k: String, v: Variant) -> void:
		d[k] = v


func _initialize() -> void:
	await process_frame
	K = load("res://src/core/instruments.gd")
	_loc = root.get_node("Loc")
	_d = K.load_all()
	var tests: Array[Callable] = [t_data, t_synth, t_lick, t_quiz, t_volume, t_save, t_ui_keys]
	for t in tests:
		_report(t.get_method(), t.call())
	_report("t_screen", await t_screen())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _report(test_name: String, errs: Array) -> void:
	for m in errs:
		_fail += 1
		print("FAIL  %s: %s" % [test_name, m])
	if errs.is_empty():
		_pass += 1
		print("PASS  %s" % test_name)


func t_data() -> Array:
	var e: Array = []
	if not bool(_d.get("check", false)):
		e.append("data must stay flagged check:true until reviewed")
	var ids: Array = K.instruments(_d).map(func(i): return str(i["id"]))
	if ids != IDS:
		e.append("ids %s" % str(ids))
	for i: Dictionary in K.instruments(_d):
		for f: String in ["people", "era", "desc", "clue"]:
			for l: String in ["vi", "en"]:
				if K.text(i, f, l).strip_edges() == "":
					e.append("%s: empty %s_%s" % [i["id"], f, l])
		for l: String in ["vi", "en"]:
			if str(i.get(l, "")) == "":
				e.append("%s: no name %s" % [i["id"], l])
		if not K.TIMBRES.has(str(i.get("timbre", ""))):
			e.append("%s: unknown timbre" % i["id"])
		if str(i.get("src", "")) == "":
			e.append("%s: no source" % i["id"])
		# the clue must not name the instrument
		for l: String in ["vi", "en"]:
			if K.text(i, "clue", l).to_lower().contains(str(i[l]).to_lower()):
				e.append("%s: clue %s names the instrument" % [i["id"], l])
	if K.has_keys(K.inst(_d, "saotruc")) == false or K.has_keys(K.inst(_d, "dantranh")) == false:
		e.append("flute and zither need the keyboard")
	return e


func t_synth() -> Array:
	var e: Array = []
	for t: String in K.TIMBRES:
		var b: PackedFloat32Array = K.synth_note(t, 60, 0.5)
		if b.size() != int(0.5 * K.SR):
			e.append("%s: length %d" % [t, b.size()])
		var peak := 0.0
		for v in b:
			peak = maxf(peak, absf(v))
			if is_nan(v) or is_inf(v):
				e.append("%s: NaN" % t)
				break
		if peak < 0.05:
			e.append("%s: silent" % t)
	if K.degree_midi(60, 0) != 60 or K.degree_midi(60, 2) != 64 or K.degree_midi(60, 5) != 72 or K.degree_midi(60, 9) != 81 or K.degree_midi(60, -1) != 57:
		e.append("degree_midi wrong")
	if absf(K.mtof(69) - 440.0) > 0.01:
		e.append("mtof")
	return e


func t_lick() -> Array:
	var e: Array = []
	for i: Dictionary in K.instruments(_d):
		var t0 := Time.get_ticks_usec()
		var b: PackedFloat32Array = K.render_lick(i)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		if b.size() > int(K.MAX_LEN * K.SR) or b.size() < int(0.3 * K.SR):
			e.append("%s: lick %d samples" % [i["id"], b.size()])
		var peak := 0.0
		for v in b:
			peak = maxf(peak, absf(v))
		if peak < 0.5 or peak > 0.85:
			e.append("%s: peak %f" % [i["id"], peak])
		if ms > 400.0:
			e.append("%s: lick took %d ms" % [i["id"], ms])
		var w: AudioStreamWAV = K.to_wav(b)
		if w.mix_rate != K.SR or w.format != AudioStreamWAV.FORMAT_16_BITS or w.data.size() != b.size() * 2 or w.stereo:
			e.append("%s: bad wav" % i["id"])
		for k in K.NOTE_COUNT:
			var kb: PackedFloat32Array = K.render_key(i, k)
			if kb.is_empty() or kb.size() > int(K.MAX_LEN * K.SR):
				e.append("%s: key %d" % [i["id"], k])
	return e


func t_quiz() -> Array:
	var e: Array = []
	var a: Array = K.quiz_seeded(_d, 7)
	if a != K.quiz_seeded(_d, 7):
		e.append("same seed must give the same quiz")
	var differs := false
	for s in range(8, 30):
		if K.quiz_seeded(_d, s) != a:
			differs = true
	if not differs:
		e.append("seeds never change the quiz")
	for s in 40:
		var q: Array = K.quiz_seeded(_d, s)
		if q.size() != K.QUIZ_LEN:
			e.append("seed %d: %d questions" % [s, q.size()])
			break
		var seen: Array = []
		for x: Dictionary in q:
			var opts: Array = x["options"]
			if opts.size() != K.CHOICES or opts.find(x["id"]) != int(x["answer"]):
				e.append("seed %d: bad question %s" % [s, str(x)])
			var uniq: Array = []
			for o in opts:
				if uniq.has(o) or K.inst(_d, str(o)).is_empty():
					e.append("seed %d: bad options %s" % [s, str(opts)])
				uniq.append(o)
			if seen.has(x["id"]):
				e.append("seed %d: repeated instrument" % s)
			seen.append(x["id"])
	return e.slice(0, 8)


func t_volume() -> Array:
	var e: Array = []
	var sv := FakeSave.new()
	if K.volume(sv) != 0.8:
		e.append("default volume %f" % K.volume(sv))
	sv.d["sfx"] = 0.3
	if absf(K.volume(sv) - 0.3) > 0.001:
		e.append("sfx volume ignored")
	sv.d["mute"] = true
	if K.volume(sv) != 0.0:
		e.append("mute ignored")
	sv.d["mute"] = false
	sv.d["sfx"] = 0.0
	if K.volume(sv) != 0.0:
		e.append("zero volume")
	return e


func t_save() -> Array:
	var e: Array = []
	var sv := FakeSave.new()
	if not K.mark_seen(sv, "danbau") or K.mark_seen(sv, "danbau") or K.seen(sv).size() != 1:
		e.append("mark_seen")
	if not K.record_score(sv, 2) or K.record_score(sv, 2) or K.record_score(sv, 1) or K.best(sv) != 2:
		e.append("record_score")
	return e


func t_ui_keys() -> Array:
	var e: Array = []
	var keys: Array[String] = ["ins_title", "ins_btn", "ins_intro", "ins_listen", "ins_muted", "ins_quiz_btn", "ins_q_ask", "ins_draft"]
	for k in K.NOTE_COUNT:
		keys.append("ins_key_%d" % k)
	for lang: String in ["vi", "en"]:
		_loc.lang = lang
		for k in keys:
			if _loc.t(k) == k:
				e.append("missing %s %s" % [lang, k])
	_loc.lang = "vi"
	return e


func t_screen() -> Array:
	var e: Array = []
	var save: Node = root.get_node("Save")
	var old_path: String = save.path
	save.path = "user://ins_test_save.json"
	var ui: GDScript = load("res://src/ui/ui.gd")
	for size in [Vector2(1280, 720), Vector2(844, 390)]:
		var host := Control.new()
		host.theme = ui.make_theme()
		host.size = size
		root.add_child(host)
		var s: Control = load("res://src/ui/instruments.gd").new()
		s.size = size
		host.add_child(s)
		for cfg: Array in [["vi", false], ["en", true]]:
			_loc.lang = cfg[0]
			_loc.bilingual = cfg[1]
			for id: String in IDS:
				s.show_instrument(id)
				await process_frame
				_check(s, "%s %s %s" % [size, cfg, id], e)
				if not s.play_lick(id) and save.get_v("mute", false) == false and float(save.get_v("sfx", 0.8)) > 0.0:
					e.append("%s: lick did not play" % id)
			s.show_instrument("saotruc")
			await process_frame
			for k in 5:
				if s.find_child("Key%d" % k, true, false) == null:
					e.append("missing key %d" % k)
				s.play_key("saotruc", k)
			s.show_instrument("danbau")
			await process_frame
			if s.find_child("Key0", true, false) != null:
				e.append("keyboard on an instrument without keys")
			s.start_quiz()
			for i in 4:
				await process_frame
				_check(s, "%s quiz %d" % [size, i], e)
				var q: Dictionary = s._qs[i]
				var wrong := (int(q["answer"]) + 1) % 3 if i % 2 == 0 else int(q["answer"])
				s.answer(wrong)
				if not (s.find_child("QNext", true, false) as Button).visible:
					e.append("next button hidden after an answer")
				(s.find_child("QNext", true, false) as Button).pressed.emit()
			await process_frame
			_check(s, "%s result" % size, e)
			if s._score != 2:
				e.append("score %d, want 2" % s._score)
		host.queue_free()
		await process_frame
	_loc.lang = "vi"
	_loc.bilingual = false
	save.path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ins_test_save.json"))
	return e.slice(0, 12)


func _check(s: Control, where: String, e: Array) -> void:
	for n in s.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and b.size.y < 55.0:
			e.append("%s: small button '%s' %s" % [where, b.text, str(b.size)])
