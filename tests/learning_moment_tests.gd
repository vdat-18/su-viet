extends SceneTree
## Learning at calm moments: a record picked up in a fight shows its text after the wave, and the results
## screen shows the quiz questions that were missed.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/learning_moment_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

const SCRATCH := "user://_learning_test_save.json"

var _fail := 0
var _save: Node
var _loc: Node
var _data: Node


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_data = root.get_node("Data")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = SCRATCH
	_save.d = _save._defaults()
	var stub := GDScript.new()  # hero_ally and the quiz bonus toast through Fx.main, which a script run has not got
	stub.source_code = "extends Node\nfunc toast(_text, _color = Color.WHITE) -> void:\n\tpass\n"
	stub.reload()
	var fx: Node = root.get_node("Fx")
	var saved_main: Node = fx.main
	var main: Node = stub.new()
	root.add_child(main)
	fx.main = main
	for t in [test_pickup, test_after_wave, test_skips, test_missed, test_results]:
		var before := _fail
		await t.call()
		print("%s  %s" % ["PASS" if _fail == before else "FAIL", t.get_method()])
	fx.main = saved_main
	main.queue_free()
	_save.d = saved
	_save.path = saved_path
	DirAccess.remove_absolute(SCRATCH)
	print("---- learning moments: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _make_run() -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	r.set("args", {"episode": "ep11_bachdang938", "no_brief": true, "helper_asked": true, "difficulty": "normal"})
	root.add_child(r)
	await _frames(2)
	r.state = "play"
	r.tut = -1
	r.phase = "high"
	r.set_process(false)
	return r


func _free(r: Node) -> void:
	Engine.time_scale = 1.0
	r.queue_free()
	await _frames(2)


func _card(r: Node) -> Dictionary:
	return _data.codex[str((r.ep["codex"] as Array)[0]["id"])]


func _text(n: Node) -> String:
	if n.is_queued_for_deletion():
		return ""
	var out := ""
	if n is RichTextLabel:
		out = (n as RichTextLabel).text
	elif n is Label:
		out = (n as Label).text
	for ch in n.get_children():
		out += "\n" + _text(ch)
	return out


func _button(n: Node, label: String) -> Button:
	if n is Button and (n as Button).text == label:
		return n
	for ch in n.get_children():
		var b := _button(ch, label)
		if b != null:
			return b
	return null


func test_pickup() -> void:
	var r: Node = await _make_run()
	var c := _card(r)
	r._spawn("light", r.player.position + Vector2(400, 0))
	for phase: String in ["high", "prep"]:
		r.clear_say()
		r.phase = phase
		r._read_scroll(str(c["id"]))
		_check(not r.bark_panel.visible and not _text(r.ui).contains(_loc.pick(c["title"])), phase + ": nothing to read in a fight")
	_check(r.held_cards.has(str(c["id"])) and r.scrolls_read.has(str(c["id"])), "the card is held")
	_check(r.hud_scrolls_box.visible and r.hud_scrolls.text == "2", "the counter shows it")
	await _free(r)


func test_after_wave() -> void:
	var r: Node = await _make_run()
	var c := _card(r)
	var body: String = _loc.pick(c["body"])
	var opening: String = load("res://src/core/short_text.gd").opening(body)
	r._spawn("light", r.player.position + Vector2(400, 0))
	r._read_scroll(str(c["id"]))
	_check(not _text(r.ui).contains(opening), "no body anywhere during combat")
	r._cycle_done()
	_check(r.state == "card" and r.modal != null and r.cycle == 0, "the wave waits on the card")
	var seen := _text(r.modal)
	_check(seen.contains(_loc.pick(c["title"])) and seen.contains(_loc.t("kind_" + str(c.get("kind", "true")))), "title and truth label")
	_check(seen.count(opening) == 1 and (opening == body or not seen.contains(body)), "its first sentence, once")
	if opening != body:
		_button(r.modal, _loc.t("learn_read_more")).pressed.emit()
		_check(_text(r.modal).count(body) == 1, "Read more opens the rest")
	var b := _button(r.modal, _loc.t("btn_continue"))
	_check(b != null, "a Continue button")
	if b != null:
		b.pressed.emit()
		b.pressed.emit()
		await _frames(2)
		_check(r.state == "quiz" and r.cycle == 1 and r.modal != null, "Continue goes on to the quiz, once (%s %d)" % [r.state, r.cycle])
		_check(not _text(r.ui).contains(opening) and r.held_cards.is_empty(), "not shown twice")
	await _free(r)


func test_skips() -> void:
	var r: Node = await _make_run()
	r.held_cards.append(str(_card(r)["id"]))
	r.bot = true
	r._cycle_done()
	_check(r.state == "quiz" and r.held_cards.is_empty(), "bots skip the panel")
	await _free(r)
	r = await _make_run()
	var hold := GDScript.new()
	hold.source_code = "extends Node2D\nfunc hold_end(_go: Callable) -> bool:\n\treturn true\n"
	hold.reload()
	var m: Node = hold.new()
	r.add_child(m)
	r.bossctl = m
	r.held_cards.append(str(_card(r)["id"]))
	r.boss_dead = true
	r._cycle_done()
	_check(r.state == "end" and r.modal == null, "a campaign win goes to the results, which list the record")
	await _free(r)
	r = await _make_run()
	r.bossctl = null
	r.held_cards.append(str(_card(r)["id"]))
	r._cycle_done()
	var hold2: Node = hold.new()
	r.add_child(hold2)
	r.bossctl = hold2
	r._end_run(true)
	_check(r.modal == null, "a battle ended by its rule closes the card panel")
	await _free(r)


func test_missed() -> void:
	for wrong in [true, false]:
		var r: Node = await _make_run()
		r._open_quiz()
		var q: Dictionary = r.modal.question
		var n := (q["choices"] as Array).size()
		r.modal._pick((int(q["answer"]) + (1 if wrong else 0)) % n)
		_check(r.missed_q == ([str(q["id"])] if wrong else []), "missed list after a %s answer: %s" % ["wrong" if wrong else "right", r.missed_q])
		await _free(r)


func test_results() -> void:
	var q: Dictionary = _data.questions_for("ep11_bachdang938")[0]
	for lang in ["vi", "en"]:
		_loc.lang = lang
		var right: String = _loc.both((q["choices"] as Array)[int(q["answer"])]).replace("[i]", "").replace("[/i]", "")
		for missed: Array in [[str(q["id"])], []]:
			var s: Control = load("res://src/ui/results.gd").new()
			s.set("args", {"episode": "ep11_bachdang938", "win": true, "quiz_total": 3, "quiz_right": 2, "missed": missed})
			root.add_child(s)
			await _frames(4)
			var text := _text(s)
			if missed.is_empty():
				_check(not text.contains(_loc.t("lm_look_again")), "no heading when nothing was missed (%s)" % lang)
			else:
				_check(text.contains(_loc.t("lm_look_again")), "heading (%s)" % lang)
				_check(text.contains(_loc.both(q["q"])) and text.contains("✔ " + right) and text.contains(_loc.both(q["explain"])), "question, answer, explanation (%s)" % lang)
			s.queue_free()
			await _frames(2)
