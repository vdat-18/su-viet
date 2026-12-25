extends SceneTree
## Headless tests: steady / bold between waves (run.gd, upgrade_panel.gd, boons.gd) and the special trigger after co-op.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/risk_choice_tests.gd --quit-after 3000
## Use a scratch APPDATA; the save is restored in memory afterwards.

var _fail := 0


func _initialize() -> void:
	await process_frame
	var save: Node = root.get_node("Save")
	var before := JSON.stringify(save.d)
	save.set_v("coop", false)
	save.mark_seen("tutorial_controls")

	var run := await _battle({})
	run.cycle = 1
	_check(run._risk_allowed(), "offered before an ordinary wave")
	var steady: int = _wave(run, false)
	var bold: int = _wave(run, true)
	_check(steady > 0 and bold == steady + maxi(1, roundi(steady * 0.4)), "bold adds 40%%: %d -> %d" % [steady, bold])
	_check(_wave(run, false) == steady, "steady is the usual wave")
	for c in run.cycles:
		run.cycle = c
		_wave(run, false)
		var base: Array = run.wave_queue.duplicate()
		_wave(run, true)
		for k in ["heavy", "archer", "light"]:
			var more: int = run.wave_queue.count(k) - base.count(k)
			_check(absf(more - base.count(k) * 0.4) <= 1.0, "bold grows %s alike, wave %d: %d +%d" % [k, c, base.count(k), more])
	run.cycle = 1

	run.cycle = run.cycles
	_check(not run._risk_allowed(), "not before the boss")
	run.cycle = 1

	var merit: int = run.run_merit
	run.bold = true
	run.boss_dead = false
	run.held_cards.clear()
	run._cycle_done()
	_check(not run.bold and run.rare_next and run.run_merit == merit + run.BOLD_MERIT, "cleared bold wave pays once")
	_check(run.bold_won, "reward message held while panels are up")
	run.tut = 0  # no scroll drop: its toast needs the main scene
	run._begin_cycle()
	_check(not run.bold_won, "reward message shown when the next wave starts")
	run.pad_last = true
	_check(run._special_key() == "RT", "gamepad label is RT")
	run.pad_last = false
	_check(run._special_key() != "RT", "keyboard label comes back")

	var B: Node = run.boons
	var pool: Array = root.get_node("Data").upgrades.duplicate()
	var all_rare := true
	for i in 100:
		var out: Array = B.offer(pool.duplicate(), [], {"rare": true})
		all_rare = all_rare and out.size() == 3 and out.any(B._is_rare)
	_check(all_rare, "rare or duo card guaranteed")
	var plain := false
	for i in 100:
		plain = plain or not (B.offer(pool.duplicate(), [], {}) as Array).any(B._is_rare)
	_check(plain, "steady offer unchanged")

	var offer: Array = B.offer(pool.duplicate(), [], {})
	await _end(run)  # the quiz that followed the wave would hold the tree and the focus
	for take_bold in [false, true]:
		var p: Control = load("res://src/ui/upgrade_panel.gd").new()
		p.choices = offer
		p.ask_risk = true
		p.bold_merit = 12
		var got: Array = []
		p.picked.connect(func(u): got.append(u))
		root.add_child(p)
		p._take(p.choices[0])
		_check(got.is_empty() and p._risk != null and p._risk.get_child_count() == 2, "second step shown")
		for b: Button in p._risk.get_children():
			_check(b.custom_minimum_size.y >= 56.0 and b.focus_mode == Control.FOCUS_ALL and not b.text.contains("{"), "button")
		p.risk_pick(take_bold)
		_check(got.is_empty(), "guarded against a double press")
		var until := Time.get_ticks_msec() + 4000
		while p._guard_until != 0 and Time.get_ticks_msec() < until:  # the guard runs on the real clock
			await process_frame
		await process_frame
		_check(root.gui_get_focus_owner() == p._risk.get_child(0), "steady has the focus")
		p.risk_pick(take_bold)
		_check(got.size() == 1 and p.bold == take_bold, "picked, bold=%s" % take_bold)
		p.queue_free()
		await process_frame

	for lang in ["vi", "en"]:  # phone, large text: the second step stays on the 1280x720 canvas
		root.get_node("Loc").set_language(lang)
		save.d["text_scale"] = 130
		root.size = Vector2i(844, 390)
		var p: Control = load("res://src/ui/upgrade_panel.gd").new()
		p.theme = load("res://src/ui/ui.gd").make_theme()
		p.choices = offer
		p.ask_risk = true
		p.touchy = true
		root.add_child(p)
		p._take(p.choices[0])
		for i in 4:
			await process_frame
		var body: Control = p.find_child("Body", true, false)
		_check(p.get_viewport_rect().grow(1.0).encloses(body.get_global_rect()), "fits on a phone %s %s" % [lang, body.get_global_rect()])
		p.queue_free()
		await process_frame

	for a in [{"short": true}, {"boss_only": true}, {"mutators": ["fog"]}]:
		run = await _battle(a)
		run.cycle = 0 if a.has("short") or a.has("boss_only") else 1
		_check(not run._risk_allowed(), "hidden: %s" % str(a.keys()))
		await _end(run)

	run = await _battle({"coop": true})
	_check(run.coop != null and _trigger_device() == 0, "co-op pins the trigger to pad 0")
	await _end(run)
	_check(_trigger_device() == -1, "trigger restored after the co-op battle")

	# Restart of a co-op battle through main._swap: the old battle must not undo the new one's input
	var main: Node = load("res://src/main.gd").new()
	root.add_child(main)
	await process_frame
	save.set_v("coop", true)
	var a := {"episode": "ep02_aduongvuong", "no_brief": true, "coop": true}
	main._swap("run", a)
	await process_frame
	var first := _input_state()
	main._swap("run", a)
	await process_frame
	await process_frame
	_check(_trigger_device() == 0 and _input_state() == first, "co-op restart keeps devices and keys")
	main._swap("menu", {})
	await process_frame
	_check(_trigger_device() == -1, "menu gets the trigger back")
	main.queue_free()
	paused = false
	await process_frame

	save.d = JSON.parse_string(before)
	print("---- %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _battle(extra: Dictionary) -> Node:
	var run: Node = load("res://src/game/run.gd").new()
	run.args = {"episode": "ep02_aduongvuong", "no_brief": true}
	run.args.merge(extra, true)
	root.add_child(run)
	await process_frame
	return run


func _end(run: Node) -> void:
	run.queue_free()
	paused = false
	await process_frame
	await process_frame


func _wave(run: Node, bold: bool) -> int:
	run.bold = bold
	run._queue_wave()
	run.bold = false
	return run.wave_queue.size()


func _input_state() -> String:
	var out := ""
	for act in ["move_up", "move_left", "dash", "attack", "special", "p2_special"]:
		for e in InputMap.action_get_events(act) if InputMap.has_action(act) else []:
			out += "%s:%d:%s;" % [act, e.device, e.as_text()]
	return out


func _trigger_device() -> int:
	for e in InputMap.action_get_events("special"):
		if e is InputEventJoypadMotion:
			return e.device
	return 99


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
