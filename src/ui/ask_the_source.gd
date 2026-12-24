extends Control
## "Hoi nhu nha su hoc": read a short source card, sort six questions into "this source can answer" and
## "needs more sources", see the answering words highlighted, then pick the best next question for the notebook.
## Logic: src/core/ask_the_source.gd. Data: people.json, today.json, causes.json, ask_the_source.json (AI draft,
## needs teacher review). No score, no timer. Static screens: each step rebuilds the controls once, no per-frame work.
## Save: hqs_notebook (Array of "card|question"). Args: back (default "menu"), seed (fixed deck for tests).

const AS := preload("res://src/core/ask_the_source.gd")
const PAL := preload("res://src/core/palette.gd")

var args: Dictionary = {}
var _body: VBoxContainer
var _seed := 0
var _deck: Array[String] = []
var _ci := 0
var _placed: Dictionary = {}     ## question -> true (answerable tray) / false (needs more sources)
var _sel := ""
var _session: Array = []         ## "card|question" written during this run
var _noted := ""                 ## question chosen on the current card ("" until chosen)


func _ready() -> void:
	var content := UI.page(self, Loc.t("hqs_title"), str(args.get("back", "menu")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	if AS.cards().is_empty():
		_body.add_child(UI.label(Loc.t("hqs_empty"), 24, UI.RED))
		return
	show_intro()


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _btn(text: String, cb: Callable, h: float = 60.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _qtext(q: String) -> String:
	return Loc.t("hqs_q_" + q)


func _book() -> Array:
	var b: Variant = Save.get_v("hqs_notebook", [])
	return b if b is Array else []


func _card() -> Dictionary:
	return AS.find(_deck[_ci]) if _ci < _deck.size() else {}


# ---- intro -----------------------------------------------------------------------------------------

func show_intro() -> void:
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("hqs_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("hqs_book_count") % _book_size(), 20, UI.INDIGO))
	var go := UI.primary(_btn(Loc.t("hqs_start"), func(): start()))
	vb.add_child(go)
	vb.add_child(UI.label(Loc.t("hqs_note"), 17, Color(UI.INK, 0.7)))
	_focus.call_deferred(go)


func _book_size() -> int:
	return AS.valid_notes(_book()).size()


func start() -> void:
	_seed += 1
	_deck = AS.make_deck(_seed, AS.DECK_LEN)
	_ci = 0
	_session = []
	_open_card()


func _open_card() -> void:
	_placed = {}
	_sel = ""
	_noted = ""
	show_sort()


# ---- sorting -----------------------------------------------------------------------------------------

func _card_header(vb: VBoxContainer, c: Dictionary, highlight: Array) -> void:
	vb.add_child(UI.label(Loc.t("hqs_card_n") % [_ci + 1, _deck.size()], 20, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("hqs_about") % Loc.pick(c["title"]), 28, UI.RED))
	vb.add_child(UI.label(Loc.t("hqs_label_" + str(c["label"])), 18, Color(UI.INK, 0.8)))
	var txt := Loc.pick(c["text"])
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("fff8e4")
	sb.set_border_width_all(2)
	sb.border_color = UI.GOLD
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	panel.add_child(UI.rich(AS.mark(txt, highlight), 24))
	vb.add_child(panel)


func show_sort() -> void:
	_clear()
	var c := _card()
	var vb := _scroll()
	_card_header(vb, c, [])
	var unplaced: Array[String] = []
	for q in AS.QS:
		if not _placed.has(q):
			unplaced.append(q)
	var first: Button = null
	if not unplaced.is_empty():
		vb.add_child(UI.label(Loc.t("hqs_pool_h"), 21, UI.INDIGO))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 8)
		vb.add_child(grid)
		for q in unplaced:
			var qq := q
			var b := _btn(("> " if _sel == q else "") + _qtext(q), func(): pick(qq), 64)
			grid.add_child(b)
			if first == null or _sel == q:
				first = b
	else:
		vb.add_child(UI.label(Loc.t("hqs_pool_done"), 21, UI.INDIGO))
	if _sel != "":
		vb.add_child(UI.label(Loc.t("hqs_picked") % _qtext(_sel), 20, UI.GOLD_TEXT))
	var trays := HBoxContainer.new()
	trays.add_theme_constant_override("separation", 12)
	trays.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(trays)
	for yes in [true, false]:
		trays.add_child(_tray(bool(yes)))
	vb.add_child(UI.label(Loc.t("hqs_tray_hint"), 17, Color(UI.INK, 0.7)))
	var ready := _placed.size() >= AS.QS.size()
	var chk := UI.primary(_btn(Loc.t("hqs_check") if ready else Loc.t("hqs_check_wait"), func(): reveal(), 64))
	chk.disabled = not ready
	vb.add_child(chk)
	_focus.call_deferred(chk if ready else first)


func _tray(yes: bool) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	var mine: Array[String] = []
	for q in AS.QS:
		if _placed.has(q) and bool(_placed[q]) == yes:
			mine.append(q)
	var head := _btn(Loc.t("hqs_tray_yes" if yes else "hqs_tray_no") % mine.size(), func(): place(yes), 76)
	col.add_child(head)
	if mine.is_empty():
		col.add_child(UI.label(Loc.t("hqs_tray_empty"), 18, Color(UI.INK, 0.6)))
	for q in mine:
		var qq := q
		col.add_child(_btn(_qtext(q), func(): unplace(qq), 64))
	return col


func pick(q: String) -> void:
	if _placed.has(q) or not AS.QS.has(q):
		return
	_sel = "" if _sel == q else q
	show_sort()


func place(yes: bool) -> void:
	if _sel == "":
		return
	_placed[_sel] = yes
	_sel = ""
	show_sort()


func unplace(q: String) -> void:
	if not _placed.has(q):
		return
	_placed.erase(q)
	show_sort()


# ---- reveal --------------------------------------------------------------------------------------------

func reveal() -> void:
	if _placed.size() < AS.QS.size():
		return
	_clear()
	var c := _card()
	var lang: String = Loc.lang
	var an := AS.analyse(c, lang)
	var spans: Array = []
	for q in AS.QS:
		spans.append_array(an[q]["spans"])
	var g := AS.grade(c, _placed)
	var vb := _scroll()
	_card_header(vb, c, spans)
	vb.add_child(UI.label(Loc.t("hqs_reveal_h"), 21, UI.INDIGO))
	var nd := (g["wrong"] as Array).size()
	vb.add_child(UI.label(Loc.t("hqs_diff") % nd if nd > 0 else Loc.t("hqs_diff_none"), 20, UI.INK))
	var txt := Loc.pick(c["text"])
	for q in AS.QS:
		var same := bool(_placed[q]) == bool(an[q]["ok"])
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		vb.add_child(row)
		var mark := Loc.t("hqs_row_same") if same else Loc.t("hqs_row_diff")
		var colr := PAL.color("ok") if same else PAL.color("bad")
		row.add_child(UI.label("%s  [%s]" % [_qtext(q), mark], 23, colr))
		row.add_child(UI.label(_explain(q, an[q], txt, c), 20, UI.INK))
	var ask := UI.primary(_btn(Loc.t("hqs_ask_btn"), func(): show_ask(), 64))
	vb.add_child(ask)
	_focus.call_deferred(ask)


func _explain(q: String, a: Dictionary, txt: String, c: Dictionary) -> String:
	var out := ""
	if not bool(a["ok"]):
		var names: Array[String] = []
		for h in AS.hints(q, c):
			names.append(Loc.t("hqs_hint_" + str(h)))
		out = Loc.t("hqs_need") % ", ".join(PackedStringArray(names))
		if q == "why":
			out = Loc.t("hqs_need_why") + " " + out
		if q == "who" and str(c["kind"]) == "person":
			out = Loc.t("hqs_who_subject") % Loc.pick(c["title"]) + " " + out
		var other: Dictionary = a.get("other", {})
		if not other.is_empty():
			out += "\n" + Loc.t("hqs_other") % Loc.pick(other["answer"])
	else:
		if not (a["spans"] as Array).is_empty():
			out = Loc.t("hqs_found") % ("\"" + AS.quote(txt, a["spans"]) + "\"")
		else:
			out = Loc.t("hqs_found_nospan")
		if q == "who":
			out += " " + Loc.t("hqs_who_note")
			if str(c["kind"]) == "person" and not txt.contains(Loc.pick(c["title"])):
				out += " " + Loc.t("hqs_who_subject") % Loc.pick(c["title"])
	if q == "sure" and bool(a.get("flag", false)):
		out += "\n" + Loc.t("hqs_flag_note")
	return out


# ---- best next question -----------------------------------------------------------------------------------

func show_ask() -> void:
	_clear()
	var c := _card()
	var an := AS.analyse(c)
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("hqs_about") % Loc.pick(c["title"]), 28, UI.RED))
	vb.add_child(UI.label(Loc.t("hqs_ask_h"), 22, UI.INDIGO))
	var first: Button = null
	for q in AS.QS:
		var qq := q
		var t := _qtext(q)
		if not bool(an[q]["ok"]):
			t += "  " + Loc.t("hqs_ask_open")
		var b := _btn(("> " if _noted == q else "") + t, func(): choose(qq), 64)
		b.disabled = _noted != ""
		vb.add_child(b)
		if first == null:
			first = b
	var focus: Control = first
	if _noted != "":
		var line: String = Loc.t("hqs_note_line") % [_qtext(_noted), Loc.pick(c["title"])]
		vb.add_child(UI.label(Loc.t("hqs_noted") % line, 21, PAL.color("ok")))
		var last := _ci + 1 >= _deck.size()
		var nb := UI.primary(_btn(Loc.t("hqs_finish") if last else Loc.t("hqs_next"), func(): next_card(), 64))
		vb.add_child(nb)
		focus = nb
	_focus.call_deferred(focus)


func choose(q: String) -> void:
	if _noted != "" or not AS.QS.has(q):
		return
	_noted = q
	var key := str(_card()["id"]) + "|" + q
	Save.set_v("hqs_notebook", AS.add_note(_book(), str(_card()["id"]), q))  # autosave tick writes it
	_session.erase(key)
	_session.append(key)
	show_ask()


func next_card() -> void:
	if _noted == "":
		return
	_ci += 1
	if _ci >= _deck.size():
		show_notebook()
	else:
		_open_card()


# ---- notebook ----------------------------------------------------------------------------------------------

func show_notebook() -> void:
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("hqs_done_h"), 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	if _session.is_empty():
		vb.add_child(UI.label(Loc.t("hqs_session_none"), 21, UI.INK))
	else:
		vb.add_child(UI.label(Loc.t("hqs_session_h"), 22, UI.INDIGO))
	for key in _session:
		var parts := str(key).split("|")
		var c := AS.find(parts[0])
		if c.is_empty():
			continue
		vb.add_child(UI.label("- " + Loc.t("hqs_note_line") % [_qtext(parts[1]), Loc.pick(c["title"])], 21, UI.INK))
	vb.add_child(UI.label(Loc.t("hqs_book_total") % _book_size(), 20, UI.GOLD_TEXT))
	vb.add_child(UI.label(Loc.t("hqs_note"), 17, Color(UI.INK, 0.7)))
	var again := UI.primary(_btn(Loc.t("hqs_again"), func(): start(), 64))
	vb.add_child(again)
	_focus.call_deferred(again)
