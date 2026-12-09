extends Control
## "Tên nước và kinh đô qua các thời": two tabs (country names, capitals) as a timeline of cards, tap a card
## for details (year, who, meaning, note, related lessons), plus a 5-question quick quiz.
## Logic: src/core/names_capitals.gd. Data: src/data/names_capitals.json (AI draft, needs a historian's review).
## Static screen: no _process. Save keys: nc_seen, nc_best.
## Args: back (scene to return to, default "explore"), tab ("name" | "capital"), item (card id), quiz (true = start the quiz).

const Core := preload("res://src/core/names_capitals.gd")

var args: Dictionary = {}
var _tab := "name"
var _cur := ""
var _tab_btns: Dictionary = {}
var _quiz_btn: Button
var _scroll: ScrollContainer
var _body: VBoxContainer
var _in_quiz := false
var _qs: Array = []
var _qi := 0
var _score := 0
var _answered := false
var _choice_btns: Array[Button] = []
var _feedback: Label
var _next_btn: Button


func _ready() -> void:
	var content := UI.page(self, Loc.t("ncap_title"), str(args.get("back", "explore")))
	content.add_theme_constant_override("separation", 8)
	if Core.items().is_empty():
		content.add_child(UI.label(Loc.t("ncap_empty"), 26, UI.RED))
		return
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	content.add_child(tabs)
	for t: String in Core.TABS:
		var b := UI.button(Loc.t("ncap_tab_" + t), show_tab.bind(t), Vector2(0, 56))
		b.name = "Tab_" + t
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
		_tab_btns[t] = b
	_quiz_btn = UI.button(Loc.t("ncap_quiz_btn"), start_quiz, Vector2(0, 56))
	_quiz_btn.name = "QuizBtn"
	_quiz_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(_quiz_btn)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	_scroll.add_child(_body)
	var want_tab := str(args.get("tab", "name"))
	var want_item := str(args.get("item", ""))
	if bool(args.get("quiz", false)):
		start_quiz()
	elif not Core.item(want_item).is_empty():
		show_item(want_item)
	else:
		show_tab(want_tab if Core.TABS.has(want_tab) else "name")


func _clear() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_choice_btns.clear()
	_scroll.scroll_vertical = 0


func _mark_tabs() -> void:
	for t: String in _tab_btns:
		var on := t == _tab and not _in_quiz
		var b: Button = _tab_btns[t]
		b.add_theme_color_override("font_color", UI.RED if on else UI.INK)
		b.text = ("> " if on else "") + Loc.t("ncap_tab_" + t)
	_quiz_btn.text = ("> " if _in_quiz else "") + Loc.t("ncap_quiz_btn")
	_quiz_btn.add_theme_color_override("font_color", UI.RED if _in_quiz else UI.INK)


## Text in the chosen language, and the other beneath it in bilingual mode.
func _add_text(into: Control, v: Variant, size: int) -> void:
	into.add_child(UI.label(Core.txt(v, Loc.lang), size))
	if Loc.bilingual and Core.txt(v, Loc.other()) != "" and Core.txt(v, Loc.other()) != Core.txt(v, Loc.lang):
		into.add_child(UI.label(Core.txt(v, Loc.other()), maxi(size - 3, 15), Color(UI.INK, 0.7)))


func _mark(label: String) -> String:
	match label:
		"legend":
			return "◇"
		"disputed":
			return "◐"
	return "●"


func _label_col(label: String) -> Color:
	match label:
		"legend":
			return UI.INDIGO
		"disputed":
			return Color("a8761a")
	return UI.GREEN


# ---- timeline list ----------------------------------------------------------------------------------

func show_tab(tab: String) -> void:
	_in_quiz = false
	_tab = tab
	_cur = ""
	_clear()
	_mark_tabs()
	_body.add_child(UI.label(Loc.t("ncap_hint"), 18, Color(UI.INK, 0.75)))
	for it: Dictionary in Core.of_tab(tab):
		var id := str(it["id"])
		var text := "%s %s   %s\n%s" % [_mark(str(it["label"])), Core.txt(it["year"], Loc.lang), Core.txt(it["title"], Loc.lang), _first_sentence(Core.txt(it["what"], Loc.lang))]
		var b := UI.button(text, show_item.bind(id), Vector2(0, 76))
		b.name = "Card_" + id
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_color_override("font_color", UI.INK)
		_body.add_child(b)
	var seen_lbl := UI.label(Loc.t("ncap_seen") % [Core.seen(Save).size(), Core.items().size()], 16, Color(UI.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	_body.add_child(seen_lbl)
	_body.add_child(UI.label(Loc.t("ncap_draft"), 16, Color(UI.INK, 0.65)))


func _first_sentence(s: String) -> String:
	var i := s.find(". ")
	return s if i < 0 else s.substr(0, i + 1)


# ---- detail -----------------------------------------------------------------------------------------

func show_item(id: String) -> void:
	var it := Core.item(id)
	if it.is_empty():
		return
	_in_quiz = false
	_tab = str(it["tab"])
	_cur = id
	_clear()
	_mark_tabs()
	Core.mark_seen(Save, id)
	var list := Core.of_tab(_tab)
	var at := list.find(it)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	_body.add_child(nav)
	var lb := UI.button(Loc.t("ncap_to_list"), show_tab.bind(_tab), Vector2(0, 56))
	lb.name = "ToList"
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(lb)
	var pb := UI.button("< " + Loc.t("ncap_prev"), show_item.bind(str(list[(at - 1 + list.size()) % list.size()]["id"])), Vector2(0, 56))
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(pb)
	var nb := UI.button(Loc.t("ncap_next") + " >", show_item.bind(str(list[(at + 1) % list.size()]["id"])), Vector2(0, 56))
	nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(nb)
	var col := _label_col(str(it["label"]))
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER_DARK, 0.5), col, 12, 3, 12))
	_body.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	box.add_child(v)
	v.add_child(UI.label(Core.txt(it["title"], Loc.lang), 32, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	v.add_child(UI.label("%s %s" % [_mark(str(it["label"])), Loc.t("ncap_kind_" + str(it["label"]))], 18, col, HORIZONTAL_ALIGNMENT_LEFT, false))
	_section(v, Loc.t("ncap_year"), it["year"], UI.INDIGO)
	_section(v, Loc.t("ncap_who"), it["who"], UI.INDIGO)
	_add_text(v, it["what"], 21)
	if it.has("meaning"):
		_section(v, Loc.t("ncap_meaning"), it["meaning"], UI.GREEN)
	if it.has("note"):
		_section(v, Loc.t("ncap_note"), it["note"], Color("a8761a"))
	var eps: Array = it.get("eps", [])
	if not eps.is_empty():
		v.add_child(UI.label(Loc.t("ncap_lessons"), 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false))
		for e in eps:
			var ep: Dictionary = Data.episode_by_id.get(str(e), {})
			if ep.is_empty():
				continue
			var b := UI.button(Loc.pick(ep.get("title", str(e))), func(): Fx.goto("story", {"episode": str(e), "beats": "intro", "then": "run"}), Vector2(0, 56))
			b.name = "Lesson_" + str(e)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			v.add_child(b)
	_body.add_child(UI.label(Loc.t("ncap_draft"), 16, Color(UI.INK, 0.65)))


func _section(into: Control, head: String, v: Variant, col: Color) -> void:
	into.add_child(UI.label(head, 18, col, HORIZONTAL_ALIGNMENT_LEFT, false))
	_add_text(into, v, 21)


# ---- quiz -------------------------------------------------------------------------------------------

func start_quiz() -> void:
	_in_quiz = true
	_qs = Core.quiz(int(Time.get_ticks_usec()))
	_qi = 0
	_score = 0
	_mark_tabs()
	if _qs.is_empty():
		_clear()
		_body.add_child(UI.label(Loc.t("ncap_empty"), 24, UI.RED))
		return
	_show_question()


func _question_text(q: Dictionary) -> String:
	var it := Core.item(str(q["item"]))
	var title := Core.txt(it["title"], Loc.lang)
	match str(q["kind"]):
		"meaning":
			return Loc.t("ncap_q_meaning") % title
		"who":
			return Loc.t("ncap_q_who_" + str(it["tab"])) % title
	return Loc.t("ncap_q_year") % title


func _show_question() -> void:
	_clear()
	_answered = false
	var q: Dictionary = _qs[_qi]
	_body.add_child(UI.label(Loc.t("ncap_q_head") % [_qi + 1, _qs.size()], 26, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER_DARK, 0.5), UI.INDIGO, 12, 3, 12))
	_body.add_child(box)
	box.add_child(UI.label(_question_text(q), 24))
	var opts: Array = q["options"]
	for i in opts.size():
		var b := UI.button(Core.txt(opts[i], Loc.lang), answer.bind(i), Vector2(0, 60))
		b.name = "Choice%d" % i
		_body.add_child(b)
		_choice_btns.append(b)
	_feedback = UI.label("", 20, UI.INK)
	_body.add_child(_feedback)
	_next_btn = UI.button(Loc.t("ncap_q_next") if _qi + 1 < _qs.size() else Loc.t("ncap_q_finish"), _on_next, Vector2(0, 56))
	_next_btn.name = "QNext"
	_next_btn.visible = false
	_body.add_child(_next_btn)


func answer(i: int) -> void:
	if _answered or _qi >= _qs.size():
		return
	_answered = true
	var q: Dictionary = _qs[_qi]
	var right := int(q["answer"])
	if i == right:
		_score += 1
		_feedback.text = "✔ " + Loc.t("ncap_right")
		_feedback.add_theme_color_override("font_color", UI.GREEN)
	else:
		_feedback.text = "✘ " + Loc.t("ncap_wrong") % Core.txt(q["options"][right], Loc.lang)
		_feedback.add_theme_color_override("font_color", UI.RED)
	for b in _choice_btns:
		b.disabled = true
	_choice_btns[right].text = "✔ " + _choice_btns[right].text
	_next_btn.visible = true
	_next_btn.grab_focus()


func _on_next() -> void:
	_qi += 1
	if _qi < _qs.size():
		_show_question()
	else:
		_show_result()


func _show_result() -> void:
	_clear()
	var fresh := Core.record_score(Save, _score)
	_body.add_child(UI.label(Loc.t("ncap_result") % [_score, _qs.size()], 30, UI.RED))
	if fresh:
		_body.add_child(UI.label(Loc.t("ncap_new_best"), 24, UI.GREEN))
	_body.add_child(UI.label(Loc.t("ncap_best") % [Core.best(Save), Core.QUIZ_LEN], 20, Color(UI.INK, 0.8)))
	_body.add_child(UI.primary(UI.button(Loc.t("ncap_again"), start_quiz, Vector2(0, 60))))
	_body.add_child(UI.button(Loc.t("ncap_to_cards"), show_tab.bind(_tab), Vector2(0, 56)))
