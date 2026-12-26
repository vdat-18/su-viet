extends SceneTree
## Keyboard-only and gamepad-only reach of the cache, quiz and upgrade panels (synthetic ui_* events).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/pad_reach_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

const KEYS := {"ui_accept": KEY_ENTER, "ui_cancel": KEY_ESCAPE, "ui_up": KEY_UP, "ui_down": KEY_DOWN,
	"ui_left": KEY_LEFT, "ui_right": KEY_RIGHT, "pause": KEY_P}
const PAD := {"ui_accept": JOY_BUTTON_A, "ui_cancel": JOY_BUTTON_B, "ui_up": JOY_BUTTON_DPAD_UP,
	"ui_down": JOY_BUTTON_DPAD_DOWN, "ui_left": JOY_BUTTON_DPAD_LEFT, "ui_right": JOY_BUTTON_DPAD_RIGHT,
	"pause": JOY_BUTTON_START}

var _fail := 0
var _pad := false
var _save: Node


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_pad_reach_test_save.json"
	_save.d = _save._defaults()
	for pad in [false, true]:
		_pad = pad
		for t in [test_quiz, test_quiz_confidence, test_upgrades, test_cache, test_pause, test_held_cards]:
			var before := _fail
			_save.d = _save._defaults()
			await t.call()
			print("%s  %s (%s)" % ["PASS" if _fail == before else "FAIL", t.get_method(), "gamepad" if pad else "keyboard"])
	_save.d = saved
	_save.path = saved_path
	print("---- done, %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what, " (gamepad)" if _pad else " (keyboard)")


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
	await _frames(2)


func _event(action: String, down: bool) -> void:
	var ev: InputEvent
	if _pad:
		var b := InputEventJoypadButton.new()
		b.button_index = PAD[action]
		b.pressed = down
		ev = b
	else:
		var k := InputEventKey.new()
		k.keycode = KEYS[action]
		k.physical_keycode = KEYS[action]
		k.pressed = down
		ev = k
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _tap(action: String) -> void:
	_event(action, true)
	await _frames(2)
	_event(action, false)
	await _frames(2)


func _focus() -> Control:
	return root.gui_get_focus_owner()


func _make_run(episode: String) -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	r.set("args", {"episode": episode, "no_brief": true, "helper_asked": true, "difficulty": "normal"})
	root.add_child(r)
	await _frames(2)
	r.state = "play"
	r.tut = -1
	return r


func _free(r: Node) -> void:
	Engine.time_scale = 1.0
	r.queue_free()
	await _frames(3)


func _quiz() -> Array:
	var p: Control = load("res://src/ui/quiz_panel.gd").new()
	p.set("question", {"id": "pad_test", "q": "?", "choices": ["a", "b", "c"], "answer": 0, "explain": "x"})
	var seen := [0, 0]  # answered, closed
	p.connect("answered", func(_ok: bool): seen[0] += 1)
	p.connect("closed", func(): seen[1] += 1)
	root.add_child(p)
	return [p, seen]


func _quiz_flow(p: Control, seen: Array, leave: String) -> void:
	var f := _focus()
	_check(f is Button and p.is_ancestor_of(f), "quiz: an answer has the focus")
	await _tap("ui_down")
	_check(_focus() != f and p.is_ancestor_of(_focus()), "quiz: down moves the focus")
	await _tap("ui_accept")
	_check(seen[0] == 1, "quiz: accept answers once")
	_check(_focus() == p.get("_next"), "quiz: Continue has the focus")
	await _tap(leave)
	_check(seen[1] == 1, "quiz: %s closes once, got %d" % [leave, seen[1]])
	p.queue_free()
	await _frames(2)


## In a battle gamepad A / B are added to ui_accept / ui_cancel by main.gd while a panel is open.
func _pad_menu(on: bool) -> void:
	for pair in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var ev := InputEventJoypadButton.new()
		ev.button_index = pair[1]
		ev.device = -1
		if on and not InputMap.action_has_event(pair[0], ev):
			InputMap.action_add_event(pair[0], ev)
		elif not on and InputMap.action_has_event(pair[0], ev):
			InputMap.action_erase_event(pair[0], ev)


func test_quiz() -> void:
	_pad_menu(true)
	for leave in ["ui_accept", "ui_cancel"]:
		var q := _quiz()
		await _frames(2)
		await _tap("ui_accept")
		_check(q[1][0] == 0, "quiz: a tap in the first moment does not answer")
		await _wait(0.7)
		await _tap("ui_cancel")
		_check(q[1][1] == 0, "quiz: cannot be left unanswered")
		await _quiz_flow(q[0], q[1], leave)
	_pad_menu(false)


func test_quiz_confidence() -> void:
	_pad_menu(true)
	_save.set_v("cfw_on", true)
	var q := _quiz()
	await _wait(0.7)
	_check(q[0].get("_conf_box") != null and _focus() is Button, "confidence: a star has the focus")
	await _tap("ui_accept")
	_check(q[0].get("_conf_box") == null and q[1][0] == 0, "confidence: accept rates, does not answer")
	await _quiz_flow(q[0], q[1], "ui_accept")
	_pad_menu(false)


func test_upgrades() -> void:
	_pad_menu(true)
	var p: Control = load("res://src/ui/upgrade_panel.gd").new()
	var cards: Array = []
	for i in 3:
		cards.append({"id": "c%d" % i, "name": {"vi": "a", "en": "a"}, "desc": {"vi": "b", "en": "b"}})
	p.set("choices", cards)
	p.set("rerolls", 1)
	p.set("reroll_cb", func() -> Array: return cards.duplicate())
	var got: Array = []
	p.connect("picked", func(u: Dictionary): got.append(u["id"]))
	root.add_child(p)
	await _wait(0.8)
	_check(_focus() is Button and p.is_ancestor_of(_focus()), "upgrade: a card has the focus")
	await _tap("ui_cancel")
	_check(got.is_empty(), "upgrade: cancel takes nothing")
	await _tap("ui_down")
	_check(_focus() == p.get("_reroll_btn"), "upgrade: down reaches reroll")
	await _tap("ui_accept")
	_check(_focus() is Button and not (_focus() as Button).disabled and p.is_ancestor_of(_focus()), "upgrade: focus survives a reroll")
	await _tap("ui_right")
	await _tap("ui_accept")
	_check(got == ["c1"], "upgrade: right + accept takes the second card, got %s" % str(got))
	p.queue_free()
	await _frames(2)
	_pad_menu(false)


func test_cache() -> void:
	for leave in ["ui_accept", "ui_cancel"]:
		_save.d = _save._defaults()
		var r: Node = await _make_run("ep01_hongbang")
		var s: Node = r.secrets
		if s == null or s.spot == Vector2.INF:
			_check(false, "cache: the test battle has one")
			await _free(r)
			return
		_pad_menu(true)  # run.gd does this through Fx.main, which a -s run does not have
		s._open()
		await _wait(1.1)
		var m: Control = r.modal
		_check(m != null and _focus() is Button and m.is_ancestor_of(_focus()), "cache: a choice has the focus")
		await _tap("ui_cancel")
		_check(r.modal == m and not m.has_meta("picked"), "cache: cannot be left unanswered")
		await _tap("ui_right")
		await _tap("ui_down")
		await _tap("ui_accept")
		_check(m.get_meta("picked", "") == "legend", "cache: accept answers the focused choice")
		_check(_focus() is Button and m.is_ancestor_of(_focus()), "cache: Close has the focus")
		await _tap(leave)
		_check(r.modal == null and r.state == "play", "cache: %s returns to the battle" % leave)
		_check(not paused, "cache: the tree is not paused")
		await _frames(3)
		_check(r.modal == null, "cache: leaving does not open the pause menu")
		_pad_menu(false)
		await _free(r)



func test_pause() -> void:
	_pad_menu(true)
	var r: Node = await _make_run("ep01_hongbang")
	await _tap("pause")
	var m: Control = r.modal
	_check(r.state == "pause" and m != null and _focus() is Button and m.is_ancestor_of(_focus()), "pause: Resume has the focus")
	await _tap("ui_accept")
	_check(r.state == "play" and r.modal == null, "pause: accept on Resume goes back")
	for leave in ["pause", "ui_cancel"]:
		await _tap("pause")
		await _tap(leave)
		await _frames(3)
		_check(r.state == "play" and r.modal == null, "pause: %s resumes and does not reopen" % leave)
	await _tap("pause")
	m = r.modal
	var opener: Button = null
	for i in 12:
		await _tap("ui_down")
		var f := _focus()
		if f is Button and (f as Button).text == root.get_node("Loc").t("ps_notes"):
			opener = f
			break
	_check(opener != null, "pause: down reaches the card review")
	if opener != null:
		await _tap("ui_accept")
		_check(_focus() != opener and m.is_ancestor_of(_focus()), "review: Back has the focus")
		await _tap("ui_cancel")
		await _frames(2)
		_check(r.modal == m and r.state == "pause" and _focus() == opener, "review: cancel returns to the menu")
		await _tap("ui_cancel")
		_check(r.modal == null and r.state == "play", "pause: cancel then resumes")
	_pad_menu(false)
	await _free(r)


func test_held_cards() -> void:
	_pad_menu(true)
	var r: Node = await _make_run("ep11_bachdang938")
	for c in r.ep["codex"]:
		r.held_cards.append(str(c["id"]))
	r._cycle_done()
	await _wait(0.8)
	var sc: ScrollContainer = r._card_scroll
	_check(r.state == "card" and _focus() is Button and r.modal.is_ancestor_of(_focus()), "cards: Continue has the focus")
	var more: Button = r.modal.find_children("*", "Button", true, false).filter(func(b: Button): return b.text == root.get_node("Loc").t("learn_read_more"))[0]
	var ok := _focus()
	await _tap("ui_left")
	_check(_focus() == more, "cards: left reaches Read more")
	await _tap("ui_accept")
	_check(r.state == "card" and _focus() == ok, "cards: the whole card is open, Continue has the focus again")
	_check(sc.get_child(0).get_parsed_text().length() > 0, "cards: it has its text")
	await _tap("ui_accept")
	_check(r.state != "card", "cards: accept continues")
	_pad_menu(false)
	await _free(r)
