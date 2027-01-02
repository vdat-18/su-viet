extends SceneTree
## Headless tests for the web warm-up (src/core/warmup.gd) and the opening card of main.gd.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/warmup_tests.gd --quit-after 6000

var W: GDScript
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	W = load("res://src/core/warmup.gd")
	var tests: Array[Callable] = [t_staged, t_fits, t_lists, t_battle_parts, t_boot_budget, t_idle, t_goto, t_parts, t_whole]
	for t in tests:
		var got: Variant = await t.call()
		var errs: Array = got if got is Array else ["stopped by a script error"]
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	W.forget()
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func t_staged() -> Array:
	if not W.staged(true, false, false, false):
		return ["the single-threaded web build must warm up in stages"]
	for c: Array in [[false, false, false, false], [true, true, false, false], [true, false, true, false], [true, false, false, true]]:
		if W.staged(c[0], c[1], c[2], c[3]):
			return ["must not run for %s" % str(c)]
	return []


func t_fits() -> Array:
	W.forget()
	if W.pace() != 1.0:
		return ["pace before anything ran"]
	W._planned = 200.0
	W._spent = 800.0
	var slow: float = W.pace()
	W.forget()
	if not is_equal_approx(slow, 4.0):
		return ["pace of a slow device: %s" % slow]
	var run := 0.0
	for st: Array in W.BATTLE:
		if str(st[0]).ends_with("/run.gd"):
			run = float(st[1])
	if not W.fits(run, 1.0, W.BOOT_MS) or W.fits(run, slow, W.BOOT_MS) or W.fits(run, 1.0, W.IDLE_MAX_MS):
		return ["run.gd belongs behind the loading page, on a slow phone behind the opening card, never in a still menu"]
	return []


func t_lists() -> Array:
	var e: Array = []
	var seen := {}
	for st: Array in W.BATTLE + W.LATER:
		if not ResourceLoader.exists(st[0]):
			e.append("no such script: %s" % st[0])
		if float(st[1]) <= 0.0 or seen.has(st[0]):
			e.append("bad entry: %s" % str(st))
		seen[st[0]] = true
	for st: Array in W.LATER:
		if not W.fits(float(st[1]), 1.0, W.IDLE_MAX_MS):
			e.append("too long for a still menu: %s" % st[0])
	for p in ["ui/upgrade_panel", "ui/card_face", "ui/quiz_panel", "game/boss_art"]:
		if not seen.has("res://src/%s.gd" % p) or not (W.PATHS as Array).has("res://src/%s.gd" % p):
			e.append(p + " would compile in the middle of a fight")
	for p: String in W.RESULTS:
		if p.begins_with("res://") and not ResourceLoader.exists(p):
			e.append("no such script: %s" % p)
	if not (W.RESULTS as Array).has("res://src/ui/results.gd"):
		e.append("the results screen would compile when it opens")
	var sum := 0.0
	for st: Array in W.BATTLE:
		sum += float(st[1])
	if sum > W.BOOT_MS:
		e.append("the battle set (%d ms) does not fit behind the loading page" % int(sum))
	return e


## Every part run.gd attaches in a normal battle is on one of the lists, so a new module is not forgotten.
func t_battle_parts() -> Array:
	var e: Array = []
	var listed := {}
	for st: Array in W.BATTLE + W.LATER:
		listed[st[0]] = true
	var special := ["mutators", "coop"]  # chosen modes only
	var re := RegEx.create_from_string("(?:_attach|_module|load)\\(\"(res://src/(?:game|ui)/(\\w+)\\.gd)\"\\)")
	var hits := re.search_all(FileAccess.get_file_as_string("res://src/game/run.gd"))
	if hits.size() < 15:
		e.append("found only %d parts in run.gd" % hits.size())
	for m in hits:
		if not listed.has(m.get_string(1)) and not special.has(m.get_string(2)):
			e.append("%s is loaded by run.gd but never warmed up" % m.get_string(1))
	return e


func t_boot_budget() -> Array:
	W.forget()
	var a := "res://src/core/wait_none.gd"
	var steps := [["res://src/ui/stickers.gd", 5], [a, 5], ["res://src/ui/season.gd", 99999]]
	await W.warm_battle(self, steps, 1000.0)
	if not W.is_warm(steps[0][0]):
		return ["the first step was not loaded"]
	if W._kept.has(steps[2][0]):
		return ["a step over the time limit was loaded"]
	if W._kept.has(a) or W.is_cold(a):
		return ["a missing script is neither kept nor cold"]
	return []


func t_idle() -> Array:
	var e: Array = []
	W.forget()
	var host := Node.new()
	var hs := GDScript.new()
	hs.source_code = "extends Node\nvar current: Node = null\nvar _busy := false\n"
	hs.reload()
	host.set_script(hs)
	root.add_child(host)
	var one := "res://src/ui/quests.gd"
	var idle: Node = W.Idle.new([[one, 10], ["res://src/ui/grade.gd", 10]])
	host.add_child(idle)
	idle.set_process(false)  # driven by hand below
	var screen := Control.new()
	screen.set_script(load("res://src/ui/privacy_page.gd"))  # a still screen; not in the tree, only its script counts
	var tick := func(sec: float) -> void:
		for i in int(ceil(sec / 0.05)):
			if is_instance_valid(idle) and not idle.is_queued_for_deletion():
				idle._process(0.05)
	tick.call(5.0)
	if W._kept.has(one):
		e.append("worked with no screen up")
	host.set("current", screen)
	tick.call(0.5)
	if W._kept.has(one):
		e.append("worked during the entrance")
	idle._input(InputEventMouseMotion.new())
	tick.call(1.0)
	if W._kept.has(one):
		e.append("input must hold it back")
	host.set("_busy", true)
	tick.call(3.0)
	if W._kept.has(one):
		e.append("worked during a screen change")
	host.set("_busy", false)
	tick.call(0.1)
	if not W._kept.has(one) or W._kept.has("res://src/ui/grade.gd"):
		e.append("one step at a time")
	tick.call(2.0)
	if not W._kept.has("res://src/ui/grade.gd") or not idle.is_queued_for_deletion():
		e.append("should finish the list and go away")
	var fight := Node.new()
	for s in ["res://src/ui/story.gd", "res://src/ui/drum.gd"]:
		var c := Control.new()
		c.set_script(load(s))
		if W.Idle.may_run(c):
			e.append(s + " is not a still screen")
		c.free()
	if W.Idle.may_run(null) or W.Idle.may_run(fight):
		e.append("no screen, or one without a script, is not idle")
	fight.free()
	screen.free()
	host.queue_free()
	await process_frame
	return e


## A battle opened by main.gd is built one part a frame under the cover: hidden and asleep until it stands, and the
## screen change is not over before that.
func t_parts() -> Array:
	var e: Array = []
	var save := root.get_node("Save")
	var saved: Dictionary = (save.d as Dictionary).duplicate(true)
	var path: String = save.path
	save.path = "user://_warmup_tests_save.json"
	save.d = save._defaults()
	var main: Node = load("res://src/main.gd").new()
	root.add_child(main)
	await process_frame
	main.goto("run", {"episode": "ep11_bachdang938", "helper_asked": true})
	var frames := 0
	var turned := {}
	for i in 900:
		await process_frame
		var r: Node = main.current
		if r != null and "is_built" in r and not r.is_built:
			frames += 1
			turned[main._drum.offset_transform_rotation] = true
			if r.can_process() or r.visible or not main._busy or main.fade.color.a < 1.0 or not main._opening.visible:
				e.append("frame %d: a half-built battle runs, shows or is uncovered" % frames)
				break
		if not main._busy and r != null and "is_built" in r:
			break
	var run: Node = main.current
	if frames < 5 or turned.size() < 4:
		e.append("built in %d frames, the drum stood in %d places" % [frames, turned.size()])
	if not run.is_built or not run.can_process() or run.visible != (run.view3d == null) or run.state != "intro":
		e.append("the battle does not stand after the change")
	var briefing := false
	for n in run.hud.get_children():
		briefing = briefing or n.has_signal("done") and n.has_method("_finish")
	if not briefing:
		e.append("no briefing")
	main.queue_free()
	await process_frame
	save.d = saved
	save.path = path
	return e


## Without main.gd's cover (tests, tools) the battle stands as soon as it is in the tree.
func t_whole() -> Array:
	var save := root.get_node("Save")
	var saved: Dictionary = (save.d as Dictionary).duplicate(true)
	var path: String = save.path
	save.path = "user://_warmup_tests_save.json"
	var r: Node = load("res://src/game/run.gd").new()
	r.args = {"episode": "ep11_bachdang938", "helper_asked": true}
	root.add_child(r)
	var ok: bool = r.is_built and r.visible and r.can_process() and r.hud != null
	r.queue_free()
	await process_frame
	save.d = saved
	save.path = path
	return [] if ok else ["_ready() must be over at once"]


## goto: the card shows for a cold screen only, the change is over (_busy) before the fade-in ends, both languages.
func t_goto() -> Array:
	var e: Array = []
	var loc := root.get_node("Loc")
	var main: Node = load("res://src/main.gd").new()
	root.add_child(main)
	await process_frame
	var path := "res://src/ui/bingo.gd"
	if not W.is_cold(path):
		return ["test needs a screen nobody loaded yet"]
	for lang in ["vi", "en"]:
		loc.lang = lang
		main._show_opening({"vi": "Đang mở…", "en": "Opening…"})
		var words: Label = main._opening.find_child("Words", true, false)
		if words.text != ("Đang mở…" if lang == "vi" else "Opening…"):
			e.append("words in %s: %s" % [lang, words.text])
	loc.lang = "vi"
	await process_frame
	var plate: Control = main._opening.get_child(0)
	if not main.get_viewport().get_visible_rect().encloses(plate.get_global_rect()) or plate.size.x < 150.0:
		e.append("the plate is off screen or empty: %s" % str(plate.get_global_rect()))
	if main._opening.get_index() != main.fade.get_index() + 1:
		e.append("the card must lie just over the fade")
	main._opening.hide()
	main.goto("bingo")
	main.goto("menu")  # ignored: one change at a time
	var shown := 0
	for i in 600:
		await process_frame
		if main._opening.visible and main.fade.color.a >= 1.0 and not main.current.get_script().resource_path.ends_with("bingo.gd"):
			shown += 1
		if not main._busy:
			break
	if shown < 1:
		e.append("no opening card before a cold screen")
	if main._busy or not main.current.get_script().resource_path.ends_with("bingo.gd"):
		return e + ["did not arrive"]
	if main.fade.color.a <= 0.0:
		e.append("_busy must clear before the fade-in is over")
	# a second change during the fade-in is taken, and a warm screen shows no card (the first one is still fading)
	main.goto("bingo")
	if not main._busy:
		e.append("a change during the fade-in must be accepted")
	for i in 600:
		if main._opening.visible:
			e.append("card shown for a loaded screen")
			break
		if not main._busy:
			break
		await process_frame
	await create_timer(0.4).timeout
	if main.fade.color.a > 0.0 or main._busy:
		e.append("the cover did not come off")
	main.queue_free()
	await process_frame
	return e
