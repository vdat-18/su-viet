extends Control
## "Thám tử sử" (history detective): a static deduction screen. No timer, no _process: the tree is built once per
## case and only button texts change afterwards.
## Home = mode (easy / normal) + 10 cases. Play = the question, clue cards (each: trust / doubt, and a who / when /
## where tag on hand-written cases), a small reasoning board, and the answers to accuse. After the case: "Hồ sơ vụ án"
## (answer, every clue you opened with its real label, source episodes) and the "You just learned" lines.
## Logic: src/core/detective_logic.gd. Data: src/data/detective.json (AI draft, needs a teacher's review).
## Save keys: det_stars {"n_d01": 0-3, "e_d01": ...}, det_best {same keys: score}, det_easy (bool).
## Args: back (scene to return to, default "explore"), level (int: start that case), easy (bool), seed (int).

const DG := preload("res://src/core/detective_logic.gd")

var args: Dictionary = {}
var s: Dictionary = {}
var li := -1
var easy := false
var _body: VBoxContainer
var _hud: Label
var _msg: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _cards: VBoxContainer
var _card_nodes: Array = []
var _board_lbl: Label
var _accuse_btns: Array = []
var _open_btn: Button
var _over := false
var _seed := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Sfx.music("story")
	_rng.randomize()
	easy = bool(args["easy"]) if args.has("easy") else bool(Save.get_v("det_easy", false))
	if args.has("seed"):
		_seed = int(args["seed"])
	var content := UI.page(self, Loc.t("det_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	if DG.level_count() == 0:
		_body.add_child(UI.label(Loc.t("det_empty"), 26, UI.RED))
		return
	if args.has("level"):
		open_level(int(args["level"]))
	else:
		_show_home()


func _txt(d: Variant) -> String:
	var a := Loc.pick(d)
	if Loc.bilingual and d is Dictionary:
		var b := Loc.pick(d, Loc.other())
		if b != "" and b != a:
			return a + "\n" + b
	return a


func _clear() -> void:
	_hud = null
	_msg = null
	_list = null
	_scroll = null
	_cards = null
	_board_lbl = null
	_open_btn = null
	_card_nodes = []
	_accuse_btns = []
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


# ---- progress ------------------------------------------------------------------------------------

func _map(k: String) -> Dictionary:
	var d: Variant = Save.get_v(k, {})
	return d if d is Dictionary else {}


func stars_of(i: int, mode_easy: bool) -> int:
	return int(_map("det_stars").get(("e_" if mode_easy else "n_") + DG.level_id(i), 0))


func best_of(i: int, mode_easy: bool) -> int:
	return int(_map("det_best").get(("e_" if mode_easy else "n_") + DG.level_id(i), 0))


## A case opens when the one before it was solved (in either mode).
func unlocked(i: int) -> bool:
	return i == 0 or maxi(stars_of(i - 1, false), stars_of(i - 1, true)) >= 1


func _scroll_box() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	_scroll = sc
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	return vb


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	_over = false
	s = {}
	var vb := _scroll_box()
	vb.add_child(UI.label(Loc.t("det_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("det_intro2"), 20, Color(UI.INK, 0.85)))
	vb.add_child(UI.label(Loc.t("det_mode"), 22, UI.INDIGO))
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 10)
	vb.add_child(mrow)
	for m in [true, false]:
		var mode_easy: bool = m
		var sel := easy == mode_easy
		var mb := UI.button(("[x] " if sel else "[ ] ") + Loc.t("det_mode_easy" if mode_easy else "det_mode_normal"), func(): _set_mode(mode_easy), Vector2(0, 60))
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mb.modulate = Color(1.0, 0.88, 0.45) if sel else Color.WHITE
		mrow.add_child(mb)
	var n := DG.level_count()
	var cleared := 0
	var total := 0
	for i in n:
		var st := maxi(stars_of(i, false), stars_of(i, true))
		total += st
		if st >= 1:
			cleared += 1
	vb.add_child(UI.label(Loc.t("det_progress") % [cleared, n, total], 20, UI.INDIGO))
	var first: Button = null
	for i in n:
		var txt: String
		if unlocked(i):
			var tail := (Loc.t("det_level_stars") % [stars_of(i, easy), best_of(i, easy)]) if _map("det_stars").has(("e_" if easy else "n_") + DG.level_id(i)) else Loc.t("det_level_new")
			txt = "%s  (%s)" % [Loc.t("det_level_btn") % [i + 1, Loc.pick(DG.level_name(i))], tail]
		else:
			txt = Loc.t("det_level_locked") % (i + 1)
		var b := UI.button(txt, func(): open_level(i), Vector2(0, 64))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = not unlocked(i)
		vb.add_child(b)
		if unlocked(i) and (not unlocked(i + 1) if i + 1 < n else true):
			first = b   # focus the newest open case
	vb.add_child(UI.label(Loc.t("det_draft"), 16, Color(UI.INK, 0.7)))
	if first:
		first.grab_focus()


func _set_mode(mode_easy: bool) -> void:
	easy = mode_easy
	Save.set_v("det_easy", easy)
	_show_home()


## True when every button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true


# ---- play ----------------------------------------------------------------------------------------

## Start (or restart) case i.
func open_level(i: int) -> void:
	if i < 0 or i >= DG.level_count():
		_show_home()
		return
	li = i
	if args.has("seed") and _seed != 0:
		_seed = _seed + 1   # same start seed gives the same first case; replays differ
	else:
		_seed = _rng.randi_range(1, 1000000)
	s = DG.new_game(Data.episodes, li, easy, _seed)
	if s.is_empty():
		_show_home()
		return
	_over = false
	_build_play()


func restart() -> void:
	if li >= 0:
		open_level(li)


func _build_play() -> void:
	_clear()
	_hud = UI.label("", 20, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	_body.add_child(_hud)
	_msg = UI.label("", 20, UI.INDIGO)
	_msg.visible = false
	_body.add_child(_msg)
	_list = _scroll_box()
	var qbox := VBoxContainer.new()
	qbox.add_theme_constant_override("separation", 6)
	qbox.add_child(UI.label(Loc.t("det_question"), 20, UI.RED))
	qbox.add_child(UI.label(_txt(s["q"]), 24, UI.INK))
	var hint := ""
	if easy:
		hint = _txt(s["hint"]) if (s["hint"] is Dictionary and not (s["hint"] as Dictionary).is_empty()) else ""
		hint = (Loc.t("det_hint") % hint) if hint != "" else Loc.t("det_hint_gen")
	if hint != "":
		qbox.add_child(UI.label(hint, 20, Color(UI.INK, 0.85)))
	_list.add_child(UI.panel(qbox))
	_cards = VBoxContainer.new()
	_cards.add_theme_constant_override("separation", 8)
	_list.add_child(_cards)
	for i in int(s["open"]):
		_add_card(i)
	if bool(s["board"]):
		var bb := VBoxContainer.new()
		bb.add_theme_constant_override("separation", 4)
		bb.add_child(UI.label(Loc.t("det_board_title"), 22, UI.INDIGO))
		bb.add_child(UI.label(Loc.t("det_board_how"), 18, Color(UI.INK, 0.8)))
		_board_lbl = UI.label("", 20, UI.INK)
		bb.add_child(_board_lbl)
		_list.add_child(UI.panel(bb))
	_list.add_child(UI.label(Loc.t("det_accuse_title"), 24, UI.RED))
	for k in (s["choices"] as Array).size():
		var kk := k
		var b := UI.button(_txt(s["choices"][k]), func(): accuse(kk), Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(b)
		_accuse_btns.append(b)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	_body.add_child(bar)
	_open_btn = UI.button("", open_clue, Vector2(0, 56))
	_open_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_open_btn)
	var ex := UI.button(Loc.t("det_exit"), _show_home, Vector2(0, 56))
	ex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(ex)
	_refresh()
	if _open_btn:
		_open_btn.grab_focus()


func _kind_label(k: String) -> String:
	return Loc.t("det_kind_" + k)


func _add_card(i: int) -> void:
	var c: Dictionary = s["clues"][i]
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.add_child(UI.label(Loc.t("det_clue_n") % [i + 1, _txt(c["title"])], 22, UI.INDIGO))
	vb.add_child(UI.label(_txt(c["body"]), 20, UI.INK))
	if easy and str(c["source"]) != "":
		vb.add_child(UI.label(Loc.t("det_source") % str(c["source"]), 16, Color(UI.INK, 0.75)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)
	var tb := UI.button("", func(): mark(i, 1), Vector2(0, 56))
	var db := UI.button("", func(): mark(i, 2), Vector2(0, 56))
	for b: Button in [tb, db]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(b)
	var sb: Button = null
	if bool(s["board"]):
		sb = UI.button("", func(): cycle_slot(i), Vector2(0, 56))
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(sb)
	_cards.add_child(UI.panel(vb))
	_card_nodes.append({"tb": tb, "db": db, "sb": sb})
	_refresh_card(i)


func _refresh_card(i: int) -> void:
	if i >= _card_nodes.size():
		return
	var nd: Dictionary = _card_nodes[i]
	var m := int((s["marks"] as Array)[i])
	var tb: Button = nd["tb"]
	var db: Button = nd["db"]
	tb.text = ("[x] " if m == 1 else "[ ] ") + Loc.t("det_trust")
	db.text = ("[x] " if m == 2 else "[ ] ") + Loc.t("det_doubt")
	tb.modulate = Color(0.75, 1.0, 0.75) if m == 1 else Color.WHITE
	db.modulate = Color(1.0, 0.8, 0.7) if m == 2 else Color.WHITE
	if nd["sb"] != null:
		var sl := int((s["slots"] as Array)[i])
		(nd["sb"] as Button).text = Loc.t("det_slot_btn") % Loc.t("det_slot_none" if sl == 0 else "det_slot_" + DG.SLOTS[sl])


func _refresh_board() -> void:
	if _board_lbl == null:
		return
	var lines: Array = []
	for sl in range(1, DG.SLOTS.size()):
		var names: Array = []
		for i in int(s["open"]):
			if int((s["slots"] as Array)[i]) == sl:
				names.append(_txt_first(s["clues"][i]["title"]))
		lines.append("%s: %s" % [Loc.t("det_slot_" + DG.SLOTS[sl]), ", ".join(names) if not names.is_empty() else Loc.t("det_board_empty")])
	_board_lbl.text = "\n".join(lines)


func _txt_first(d: Variant) -> String:
	return Loc.pick(d)


func _refresh() -> void:
	if s.is_empty() or _hud == null:
		return
	_hud.text = Loc.t("det_hud") % [li + 1, int(s["open"]), (s["clues"] as Array).size(), int(s["wrong"])]
	var left := (s["clues"] as Array).size() - int(s["open"])
	if _open_btn:
		_open_btn.text = Loc.t("det_open_btn") % [int(s["open"]), (s["clues"] as Array).size()] if left > 0 else Loc.t("det_open_none")
		_open_btn.disabled = left <= 0
	for k in _accuse_btns.size():
		var b: Button = _accuse_btns[k]
		var gone := bool((s["elim"] as Array)[k])
		b.text = (Loc.t("det_gone") % _txt(s["choices"][k])) if gone else _txt(s["choices"][k])
		b.disabled = gone
	_refresh_board()


func _say(text: String) -> void:
	if _msg:
		_msg.text = text
		_msg.visible = text != ""


## Open the next clue by choice. Returns true if one was opened.
func open_clue() -> bool:
	if s.is_empty() or _over:
		return false
	if not DG.open_next(s):
		return false
	_add_card(int(s["open"]) - 1)
	_say("")
	_refresh()
	_show_last_card()
	return true


func _show_last_card() -> void:
	if _scroll and _cards and _cards.get_child_count() > 0:
		var last := _cards.get_child(_cards.get_child_count() - 1) as Control
		_scroll.call_deferred("ensure_control_visible", last)


## Mark clue i: 1 trust, 2 doubt (tap again to clear).
func mark(i: int, v: int) -> bool:
	if s.is_empty() or _over or i < 0 or i >= int(s["open"]):
		return false
	var cur := int((s["marks"] as Array)[i])
	DG.set_mark(s, i, 0 if cur == v else v)
	_refresh_card(i)
	return true


func cycle_slot(i: int) -> bool:
	if s.is_empty() or _over or i < 0 or i >= int(s["open"]):
		return false
	var cur := int((s["slots"] as Array)[i])
	DG.set_slot(s, i, (cur + 1) % DG.SLOTS.size())
	_refresh_card(i)
	_refresh_board()
	return true


## Accuse answer ci. Returns "right", "wrong", "gone", "done" or "bad".
func accuse(ci: int) -> String:
	if s.is_empty():
		return "done"
	var before := int(s["open"])
	var r := DG.accuse(s, ci)
	match r:
		"right":
			Sfx.play("win")
			_finish()
		"wrong":
			Sfx.play("bad")
			if int(s["open"]) > before:
				_add_card(int(s["open"]) - 1)
				_say(Loc.t("det_ev_wrong"))
				_show_last_card()
			else:
				_say(Loc.t("det_ev_wrong_all"))
			_refresh()
		"gone":
			_say(Loc.t("det_ev_gone"))
	return r


# ---- result --------------------------------------------------------------------------------------

func _finish() -> void:
	_over = true
	var st := DG.stars(s)
	var sc := DG.score(s)
	var k := DG.key(s)
	var stars := _map("det_stars").duplicate()
	var best := _map("det_best").duplicate()
	var new_best := sc > int(best.get(k, 0))
	stars[k] = maxi(int(stars.get(k, 0)), st)
	best[k] = maxi(sc, int(best.get(k, 0)))
	Save.set_v("det_stars", stars)
	Save.set_v("det_best", best)
	_show_result(new_best)


func _ep_title(id: String) -> String:
	for ep: Dictionary in Data.episodes:
		if str(ep["id"]) == id:
			return "%s (%s)" % [Loc.pick(ep.get("title", {})), id]
	return id


func _show_result(new_best: bool) -> void:
	_clear()
	var vb := _scroll_box()
	vb.add_child(UI.label(Loc.t("det_closed"), 34, UI.GREEN))
	var star_row := UI.stars(DG.stars(s), 36.0)
	star_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(star_row)
	var best := _map("det_best")
	var line := Loc.t("det_score") % DG.score(s)
	line += " · " + Loc.t("det_best_line") % int(best.get(DG.key(s), 0))
	if new_best:
		line += " · " + Loc.t("det_new_best")
	vb.add_child(UI.label(line, 24, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("det_stats") % [int(s["wrong"]), DG.marks_right(s), int(s["open"])], 20, Color(UI.INK, 0.85)))
	# the case file
	var file := VBoxContainer.new()
	file.add_theme_constant_override("separation", 6)
	file.add_child(UI.label(Loc.t("det_file"), 26, UI.RED))
	file.add_child(UI.label(_txt(s["q"]), 22, UI.INK))
	file.add_child(UI.label(Loc.t("det_file_answer") % _txt(s["choices"][int(s["answer"])]), 22, UI.GREEN))
	file.add_child(UI.label(Loc.t("det_file_clues"), 22, UI.INDIGO))
	for i in int(s["open"]):
		var c: Dictionary = s["clues"][i]
		var m := int((s["marks"] as Array)[i])
		var mine := Loc.t("det_trust") if m == 1 else (Loc.t("det_doubt") if m == 2 else Loc.t("det_file_unmarked"))
		var verdict := Loc.t("det_file_ok") if DG.mark_ok(s, i) else Loc.t("det_file_bad")
		file.add_child(UI.label(Loc.t("det_file_row") % [Loc.pick(c["title"]), _kind_label(str(c["kind"])), mine, verdict], 19, UI.INK))
	var srcs: Array = []
	for id in s["sources"]:
		srcs.append(_ep_title(str(id)))
	file.add_child(UI.label(Loc.t("det_file_sources") % ", ".join(srcs), 17, Color(UI.INK, 0.8)))
	vb.add_child(UI.panel(file))
	var learn := VBoxContainer.new()
	learn.add_theme_constant_override("separation", 6)
	learn.add_child(UI.label(Loc.t("det_learned"), 24, UI.RED))
	for f in DG.facts(s):
		learn.add_child(UI.label(_txt(f), 22, UI.INK))
	if bool(s["gen"]):
		learn.add_child(UI.label(Loc.t("det_learned_rule"), 20, UI.INK))
	learn.add_child(UI.label(Loc.t("det_draft"), 15, Color(UI.INK, 0.65)))
	vb.add_child(UI.panel(learn))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_body.add_child(hb)
	var again := UI.button(Loc.t("det_again"), restart, Vector2(0, 56))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(again)
	if li + 1 < DG.level_count():
		var nx := UI.primary(UI.button(Loc.t("det_next"), func(): open_level(li + 1), Vector2(0, 56)))
		nx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(nx)
		nx.grab_focus()
	else:
		again.grab_focus()
	var ex := UI.button(Loc.t("det_exit"), _show_home, Vector2(0, 56))
	ex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(ex)
