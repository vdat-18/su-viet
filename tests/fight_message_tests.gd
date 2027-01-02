extends SceneTree
## Messages in a battle: one at a time, short, in one language, the important one first; facts go to the notes.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/fight_message_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var Say: GDScript   # loaded late: it needs the autoloads
var _fail := 0
var _save: Node
var _loc: Node
var _main: Node


func _initialize() -> void:
	await process_frame
	Say = load("res://src/game/battle_say.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_fight_message_test_save.json"
	_save.d = _save._defaults()
	_save.mark_seen("first_run")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(3)
	for t: Callable in [test_order, test_long, test_long_danger, test_notice, test_banner_waits, test_swap, test_panels, test_notes, test_card_teaches, test_card_brief, test_card_short, test_card_note, test_phone_view, test_eras, test_strings]:
		var before := _fail
		await t.call()
		print("%s  %s" % ["PASS" if _fail == before else "FAIL", t.get_method()])
	_main.queue_free()
	_save.d = saved
	_save.path = saved_path
	print("---- fight messages: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _battle(learn := false, episode := "ep11_bachdang938") -> Node:
	load("res://src/core/learn.gd").set_on(learn)
	_main._swap("run", {"episode": episode, "view": "2d", "no_brief": true, "helper_asked": true, "difficulty": "normal"})
	await _frames(3)
	var r: Node = _main.current
	r.set_process(false)
	_main.set_process(false)
	r.state = "play"
	r.tut = -1
	_clean(r)
	return r


func _clean(r: Node) -> void:
	r.clear_say()
	r._line_next = {}
	_main._clear_toasts(true)


func _toast() -> String:
	var out: Array = _main.toast_box.find_children("*", "Label", true, false).map(func(l: Label): return l.text)
	return " | ".join(out)


func test_order() -> void:
	var UI: GDScript = load("res://src/ui/ui.gd")
	var r := await _battle()
	_main.toast("Nhặt cuộn sử!", UI.GREEN)
	_main.toast("Địch đánh vòng!", UI.GREEN)
	_check(_toast() == "Nhặt cuộn sử!", "the second order waits: " + _toast())
	_main.toast("+5", UI.GOLD)
	_check(_main._next["msg"] == "Địch đánh vòng!", "a gain does not take an order's turn")
	_main.toast("Né ngay!", UI.RED)
	_check(_toast() == "Né ngay!", "danger comes at once, alone: " + _toast())
	r.say_line("ngo_quyen", "Ngô Quyền", "Giữ hàng!")
	_check(not r.bark_panel.visible, "a line waits for the danger")
	_main._battle_step(1.0)
	_check(_toast() == "Né ngay!", "nothing covers the danger")
	_main._clear_toasts(true)
	r._step_line(0.1)
	_check(r.bark_panel.visible and r.bark_text.text.contains("Giữ hàng!"), "then the line is said")
	_main.toast("Né ngay!", UI.RED)
	_check(_toast() == "Né ngay!" and not r.bark_panel.visible, "danger takes the place of a line")
	_main.toast("Địch đánh vòng!", UI.GREEN)
	_main._battle_step(_main.WAIT_MAX + 0.1)
	_main._clear_toasts(false)
	_check(_main._next.is_empty(), "an order that waited too long is dropped")
	_clean(r)
	r._line_next = {"who": "ngo_quyen", "name": "A", "text": "Muộn rồi!", "t": 0.0}
	_main.toast("Né ngay!", UI.RED)
	r._step_line(r.LINE_WAIT + 0.1)
	_check(r._line_next.is_empty() and not r.bark_panel.visible, "so is a line")


func test_long() -> void:
	var r := await _battle()
	var UI: GDScript = load("res://src/ui/ui.gd")
	var fact := "Toàn thư chép quân ta đóng cọc dưới sông rồi phủ cỏ che đi."
	_main.toast(fact, UI.GREEN)
	_main.toast(fact, UI.GREEN)
	_check(_toast() == "" and _main._next.is_empty(), "more than eight words are no message for a fight")
	_check(r.facts_kept == [fact], "they are kept for the notes, once")
	_check(is_equal_approx(_main.read_time("một hai ba bốn năm sáu bảy tám"), 3.2) and is_equal_approx(_main.read_time("Né!"), 2.0), "time to read")


## A warning must never be lost, even when somebody writes one that is too long.
func test_long_danger() -> void:
	var UI: GDScript = load("res://src/ui/ui.gd")
	var r := await _battle()
	var long := "Nơi cần giữ chỉ còn một nửa, về ngay kẻo mất!"
	_main.toast(long, UI.RED)
	_check(_toast() == long and r.facts_kept.is_empty(), "a long warning is said: " + _toast())


## "Your progress could not be saved" outlives a message of the fight, a panel and the end of the battle.
func test_notice() -> void:
	var UI: GDScript = load("res://src/ui/ui.gd")
	var r := await _battle()
	_main._show_notice("Chưa lưu được!")
	_check(_main.slot_prio() == _main.PRIO_NONE, "a notice does not take the place of the messages")
	_main.toast("Né ngay!", UI.RED)
	_check(_toast() == "Chưa lưu được! | Né ngay!", "danger beside it: " + _toast())
	_main.toast("+5", UI.GOLD)
	r._cover_hud(true)
	_check(_toast() == "Chưa lưu được!", "a panel leaves it: " + _toast())
	_main._swap("timeline", {})
	_check(_toast() == "Chưa lưu được!", "so does another screen")
	for t in _main.toast_box.get_children():   # it would stay for the next tests too
		_main.toast_box.remove_child(t)
		t.queue_free()
	_main.set_process(true)
	await _frames(3)


func test_banner_waits() -> void:
	var UI: GDScript = load("res://src/ui/ui.gd")
	var r := await _battle()
	_main.toast("Né ngay!", UI.RED)
	r._show_banner("Tướng địch", "")
	_check(_toast() == "Né ngay!" and not r.banner.visible, "a banner does not wipe a warning")
	_main._clear_toasts(true)
	r._step_line(0.1)
	_check(r.banner.visible and r._banner_next.is_empty(), "it comes after it")
	_clean(r)


func test_swap() -> void:
	var UI: GDScript = load("res://src/ui/ui.gd")
	var r := await _battle()
	_main.toast("Né ngay!", UI.RED)
	_main.toast("Địch đánh vòng!", UI.GREEN)
	r.tut = -1
	_main._swap("timeline", {})
	_check(_toast() == "" and _main._next.is_empty(), "another screen, no old message")
	_main.set_process(true)
	await _frames(3)


func test_panels() -> void:
	for learn: bool in [true, false]:
		var r := await _battle(learn)
		r.say_line("ngo_quyen", "Ngô Quyền", "Giữ hàng!")
		r._cycle_done()
		_check(r.modal != null and not r.hud_top.is_visible_in_tree() and not r.hud_info.is_visible_in_tree() and not r.bark_panel.visible,
			"learn=%s: a panel stands alone (%s)" % [learn, r.state])
		r._cover_hud(false)
		_check(r.hud_top.visible, "learn=%s: the plates come back" % learn)
		_main.toast("Nhặt cuộn sử!", load("res://src/ui/ui.gd").GREEN)
		_check(_toast() == "", "learn=%s: no message over a panel" % learn)


func test_notes() -> void:
	var r := await _battle()
	r.keep_fact("Truyện Nỏ thần là truyền thuyết.")
	r._open_pause()
	await _frames(2)
	var b: Array = r.modal.find_children("*", "Button", true, false).filter(func(x: Button): return x.text == _loc.t("ps_notes"))
	_check(b.size() == 1, "the pause has the notes")
	(b[0] as Button).pressed.emit()
	await _frames(2)
	_check(_shows(r.modal, "Truyện Nỏ thần là truyền thuyết."), "with the fact in full")
	r._pause_back.call()
	b = r.modal.find_children("*", "Button", true, false).filter(func(x: Button): return x.text == _loc.t("ps_how"))
	(b[0] as Button).pressed.emit()
	await _frames(2)
	_check(_shows(r.modal, r._objective()) and _shows(r.modal, _loc.t("ps_design")), "how to fight: the goal, and what is the game's own")
	r._pause_back.call()
	r._pause_back.call()
	await _frames(2)


## Play and learn: the fight stops for a fact or a legend, never for a rule of the game alone. Vietnamese and English agree.
func test_card_teaches() -> void:
	var r := await _battle(true, "ep00_tiensu_dongson")
	Say.note(r, "muagat_intro")
	r._facts_new = r._facts_new.filter(r.ShortText.teaches)
	_check(r._facts_new.is_empty() and r.facts_kept.size() == 1, "a rule stays in the notes only")
	Say.note(r, "muagat_fact0")
	_check(r._facts_new.filter(r.ShortText.teaches).size() == 1, "a fact is shown")
	r._facts_new.clear()
	for f: String in DirAccess.get_files_at("res://src/data/ui"):
		if not f.begins_with("rule_"):
			continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/" + f))
		for k: String in d:
			if k.ends_with("_note"):
				_check(r.ShortText.teaches(d[k]["vi"]) == r.ShortText.teaches(d[k]["en"]), k + ": a card in one language only")


## A long record on the card after a wave: shorter, and every sentence that says "legend" or "disputed" is still there.
func test_card_brief() -> void:
	var T: GDScript = load("res://src/core/short_text.gd")
	var long := 0
	var most := 0
	for id: String in root.get_node("Data").codex:
		var body: Dictionary = root.get_node("Data").codex[id].get("body", {})
		for lang: String in ["vi", "en"]:
			var full := str(body.get(lang, ""))
			var got: String = T.brief(full)
			_check(got.begins_with(T.first_sentence(full)), id + ": the first sentence is gone")
			var low := got.to_lower()
			for w: String in T.LABELS:
				_check(low.contains(w) or T.opening(full) != full or not full.to_lower().contains(w), "%s.%s: '%s' was cut" % [id, lang, w])
			long += int(T.opening(full).split(" ", false).size() > 40)
			var written := str((root.get_node("Data").codex[id].get("short", {}) as Dictionary).get(lang, ""))
			var shown := written if written != "" else got
			_check(shown.split(" ", false).size() <= 40, "%s.%s: %d words after a wave" % [id, lang, shown.split(" ", false).size()])
			most += int(shown.split(" ", false).size() > 40)
	print("      cards over 40 words: %d before, %d now" % [long, most])


## A record with a written short text shows that one first; "Read more" still opens the whole record.
func test_card_short() -> void:
	var r := await _battle(true, "ep26b_1976_1989")
	var card: Dictionary = root.get_node("Data").codex["c26b_campuchia"]
	r.held_cards.append("c26b_campuchia")
	r._open_held_cards()
	await _frames(2)
	var short := str(card["short"][_loc.lang])
	var full := str(card["body"][_loc.lang])
	_check(_reads(r.modal, short) and not _reads(r.modal, full), "the short text comes first")
	for x: Button in r.modal.find_children("*", "Button", true, false):
		if x.text == _loc.t("learn_read_more"):
			x.pressed.emit()
	await _frames(2)
	_check(_reads(r.modal, full), "read more shows the whole record")


## The same card can show a note of the episode rule: 40 words at most too, with the whole note behind "Read more".
func test_card_note() -> void:
	var T: GDScript = load("res://src/core/short_text.gd")
	var num := RegEx.create_from_string("[0-9]+")
	for f: String in DirAccess.get_files_at("res://src/data/ui"):
		if not f.ends_with(".json"):
			continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/" + f))
		for k: String in d:
			if not k.ends_with("_note") or not d[k] is Dictionary:
				continue
			for lang: String in ["vi", "en"]:
				var full := str(d[k][lang])
				if not T.teaches(full):
					continue
				var card := str((d.get(k.trim_suffix("_note") + Say.CARD, {}) as Dictionary).get(lang, ""))
				var shown: String = card if card != "" else T.brief(full)
				_check(shown.split(" ", false).size() <= 40, "%s.%s: %d words after a wave" % [k, lang, shown.split(" ", false).size()])
				for m: RegExMatch in num.search_all(card):
					_check(full.contains(m.get_string()), "%s.%s: %s is not in the note" % [k, lang, m.get_string()])
	var r := await _battle(true, "ep17b_nhaho1400")
	r.held_cards.clear()
	r._facts_new.clear()
	r.facts_kept.clear()
	Say.note(r, "td_rule_lesson_support")
	r._open_held_cards()
	await _frames(2)
	_check(_reads(r.modal, _loc.t("td_rule_lesson_support_card")), "the short note comes first")
	for x: Button in r.modal.find_children("*", "Button", true, false):
		if x.text == _loc.t("learn_read_more"):
			x.pressed.emit()
	await _frames(2)
	_check(_reads(r.modal, _loc.t("td_rule_lesson_support_note")), "read more shows the whole note")
	_check(r.facts_kept == [_loc.t("td_rule_lesson_support_note")], "the pause screen keeps the whole note")


func _reads(n: Node, text: String) -> bool:
	return n.find_children("*", "RichTextLabel", true, false).any(func(l: RichTextLabel): return l.is_visible_in_tree() and l.text.contains(text))


## A screen wider than the river: with touch buttons most of the spare ground lies under them, on either hand.
func test_phone_view() -> void:
	var r := await _battle()
	var keep: float = r.VW
	r.VW = r.WW + 278.0
	for hand: String in ["right", "left"]:
		_save.set_v("km_touch_hand", hand)
		r.hud_touchy = true
		r._limit_cam()
		var left: int = -r.cam.limit_left
		var right: int = r.cam.limit_right - int(r.WW)
		_check([left, right] == ([38, 240] if hand == "right" else [240, 38]), "%s hand: %d / %d" % [hand, left, right])
	r.VW = r.WW - 200.0
	r._limit_cam()
	_check(r.cam.limit_left == -240 and r.cam.limit_right == int(r.WW), "a map wider than the screen: ground under the buttons of the left hand")
	r.VW = r.WW + 278.0
	r.hud_touchy = false
	r._limit_cam()
	_check(r.cam.limit_left == -139 and r.cam.limit_right == int(r.WW) + 139, "no buttons: in the middle")
	_save.set_v("km_touch_hand", "right")
	r.VW = keep
	r._limit_cam()


## One Vietnamese era name has one English name (the maps group by it), and Funan was no part of the northern domination.
func test_eras() -> void:
	var names := {}
	for ep: Dictionary in root.get_node("Data").episodes:
		var e: Dictionary = ep["era"]
		_check(names.get_or_add(e["vi"], e["en"]) == e["en"], "%s: %s / %s" % [ep["id"], names[e["vi"]], e["en"]])
		if ep["id"] == "ep04c_phunam_oceo":
			_check(e["vi"] == "Vương quốc Phù Nam", "Funan stands on its own")


func _shows(n: Node, text: String) -> bool:
	return n.find_children("*", "Label", true, false).any(func(l: Label): return l.is_visible_in_tree() and l.text.contains(text))


func test_strings() -> void:
	var run: GDScript = load("res://src/game/run.gd")
	for lang: String in ["vi", "en"]:
		_loc.lang = lang
		for id: String in ["ep00_tiensu_dongson", "ep01_hongbang", "ep02_aduongvuong", "ep11_bachdang938"]:
			var barks: Dictionary = root.get_node("Data").episode(id)["barks"]
			for key: String in barks:
				for b: Dictionary in barks[key]:
					_check(Say.words(run.short_line(b, key)) in range(1, Say.MAX_WORDS + 1), "%s %s %s: '%s'" % [lang, id, key, run.short_line(b, key)])
		for key: String in ["goal_watch_hit", "goal_watch_half", "goal_watch_low", "boss_escaped", "tip_scroll", "line_intro", "endless_big",
				"foe_tip_shield", "foe_tip_charger", "mu_warn", "mu_timeup", "mu_horde", "ps_helper"]:
			_check(Say.words(_loc.t(key)) in range(1, Say.MAX_WORDS + 1), "%s %s: '%s'" % [lang, key, _loc.t(key)])
		for h: Dictionary in load("res://src/game/hero_ally.gd").all():
			var joins: String = _loc.t("ally_joins") % _loc.pick(h["name"])
			_check(Say.words(joins) <= Say.MAX_WORDS, "%s: %s" % [lang, joins])
		for file: String in ["boss_moves", "combat"]:
			var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/%s.json" % file))
			for key: String in all:
				if key.ends_with("_tip") or key.ends_with("_bark") or key.begins_with("bk_") or key == "cmb_tip_special":
					_check(Say.words(_loc.t(key)) <= Say.MAX_WORDS, "%s %s: '%s'" % [lang, key, _loc.t(key)])
	_loc.lang = "vi"
