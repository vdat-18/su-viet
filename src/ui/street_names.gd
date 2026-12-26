extends Control
## "Tên đường quê em" (street names): type a street name (accents optional) or tap a suggestion and see who or
## what it is named after: years, one line, 2-3 easy sentences, and a button to the related lesson/cards.
## Plus a 5-question "Who is this street named for?" quiz. A static screen: no _process, no drawing.
## Logic: src/core/street_names.gd. Data: src/data/street_names.json (AI draft, check: true, needs a teacher's
## review; see docs/research/street_names.md). Save keys: sn_seen, sn_best.
## Args: back (scene to return to, default "explore"), q (text to search first), id (entry to open first),
## quiz (true = start the quiz).

const Core := preload("res://src/core/street_names.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const ACCENTS := {"person": UI.RED, "event": UI.INDIGO, "place": UI.GREEN, "legend": Color("a8761a")}
const SYMBOLS := {"person": "●", "event": "◆", "place": "▲", "legend": "◇"}

var args: Dictionary = {}
var _d: Dictionary = {}
var _input: LineEdit
var _list: VBoxContainer
var _seen_lbl: Label
var _scroll: ScrollContainer
var _detail: VBoxContainer
var _cur := ""
var _rng := RandomNumberGenerator.new()
var _qs: Array = []
var _qi := 0
var _score := 0
var _answered := false
var _choice_btns: Array[Button] = []
var _feedback: Label
var _next_btn: Button
var _page: VBoxContainer
var _columns: Control   # list and detail; steps aside for the end card
var _end: Control       # the end card while it shows


func _ready() -> void:
	_rng.randomize()
	_d = Core.load_all()
	var content := Shell.open(self, Loc.t("sn_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("sn_intro")])})
	_page = content
	content.add_theme_constant_override("separation", 8)
	if Core.items(_d).is_empty():
		content.add_child(UI.label(Loc.t("sn_empty"), 26, UI.RED))
		return
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 14)
	content.add_child(hb)
	_columns = hb
	_build_left(hb)
	var rp := PanelContainer.new()
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(rp)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rp.add_child(_scroll)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 10)
	_scroll.add_child(_detail)
	var q := str(args.get("q", ""))
	if q != "":
		_input.text = q
		search_text(q)
	if bool(args.get("quiz", false)):
		start_quiz()
	elif not Core.item(_d, str(args.get("id", ""))).is_empty():
		show_item(str(args["id"]))
	elif q != "" and not Core.search(_d, q).is_empty():
		show_item(str(Core.search(_d, q)[0]["id"]))
	else:
		_show_welcome()


func _narrow() -> bool:
	return get_viewport_rect().size.x < 1000.0


# ---- left column: input, suggestions / results ----------------------------------------------------

func _build_left(hb: HBoxContainer) -> void:
	var lp := PanelContainer.new()
	lp.custom_minimum_size = Vector2(330 if _narrow() else 420, 0)
	hb.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lp.add_child(lv)
	_input = LineEdit.new()
	_input.name = "StreetInput"
	_input.placeholder_text = Loc.t("sn_placeholder")
	_input.clear_button_enabled = true
	_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	_input.virtual_keyboard_enabled = true
	_input.context_menu_enabled = false
	_input.max_length = 40
	_input.custom_minimum_size = Vector2(0, 60)
	_input.add_theme_font_size_override("font_size", UI.fs(24))
	_input.text_changed.connect(search_text)
	_input.text_submitted.connect(_on_submit)
	lv.add_child(_input)
	lv.add_child(UI.button(Loc.t("sn_quiz_btn"), start_quiz, Vector2(0, 56)))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(sc)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	sc.add_child(_list)
	search_text("")
	_seen_lbl = UI.label("", 16, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	lv.add_child(_seen_lbl)
	_refresh_seen()


func _refresh_seen() -> void:
	_seen_lbl.text = Loc.t("sn_seen") % [Core.seen(Save).size(), Core.items(_d).size()]


func _on_submit(text: String) -> void:
	var r := Core.search(_d, text)
	if not r.is_empty():
		show_item(str(r[0]["id"]))
		_input.release_focus()


func _clear_list() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()


## Fills the left list: suggestions when the box is empty, otherwise the matches.
func search_text(text: String) -> void:
	_clear_list()
	var q := text.strip_edges()
	if q == "":
		_list.add_child(UI.label(Loc.t("sn_suggest"), 18, UI.INK_SOFT))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		_list.add_child(flow)
		for it: Dictionary in Core.suggestions(_d):
			flow.add_child(_name_button(it, Vector2(150, 56)))
		return
	var r := Core.search(_d, q)
	if r.is_empty():
		_list.add_child(UI.label(Loc.t("sn_none"), 20, UI.RED))
		return
	for it: Dictionary in r:
		var b := _name_button(it, Vector2(0, 56))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_list.add_child(b)


func _name_button(it: Dictionary, min_size: Vector2) -> Button:
	var b := UI.button(Core.name_of(it, Loc.lang), show_item.bind(str(it["id"])), min_size)
	b.name = "Pick_" + str(it["id"])
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if str(it["id"]) == _cur:
		UI.primary(b)
	return b


# ---- detail ---------------------------------------------------------------------------------------

func _clear() -> void:
	if _end != null:
		_page.remove_child(_end)
		_end.queue_free()
		_end = null
	_columns.show()
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	_choice_btns.clear()
	_scroll.scroll_vertical = 0


func _show_welcome() -> void:
	_cur = ""
	_clear()
	_detail.add_child(UI.label(Loc.t("sn_intro"), 24, UI.INK))
	_detail.add_child(UI.label(Loc.t("sn_draft"), 16, UI.INK_SOFT))
	if get_viewport_rect().size.x >= 1100.0:
		_detail.add_child(Shell.picture(["ep04_haibatrung_card", 0.5], Vector2(0, 380)))


## Text in the chosen language, and the other one beneath it in bilingual mode.
func _add_text(into: Control, vi: String, en: String, size: int) -> void:
	var d := {"vi": vi, "en": en}
	into.add_child(UI.label(Loc.pick(d), size))
	if Loc.bilingual and Loc.pick(d, Loc.other()) != "":
		into.add_child(UI.label(Loc.pick(d, Loc.other()), maxi(size - 3, 15), UI.INK_SOFT))


func show_item(id: String) -> void:
	var it := Core.item(_d, id)
	if it.is_empty():
		return
	_cur = id
	_clear()
	var kind := str(it["k"])
	var accent: Color = ACCENTS.get(kind, UI.RED)
	_detail.add_child(UI.label(Loc.t("sn_head"), 18, UI.INK_SOFT))
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER_DARK, 0.5), accent, 12, 3, 12))
	_detail.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	box.add_child(v)
	v.add_child(UI.label(Core.name_of(it, Loc.lang), 32, accent, HORIZONTAL_ALIGNMENT_LEFT, false))
	if Loc.bilingual and Core.name_of(it, Loc.other()) != Core.name_of(it, Loc.lang):
		v.add_child(UI.label(Core.name_of(it, Loc.other()), 19, UI.INK_SOFT))
	v.add_child(UI.label("%s %s" % [SYMBOLS.get(kind, "●"), Loc.t("sn_kind_" + kind)], 18, accent, HORIZONTAL_ALIGNMENT_LEFT, false))
	v.add_child(UI.label("%s: %s" % [Loc.t("sn_years"), Core.years_of(it, Loc.lang)], 22))
	v.add_child(UI.label(Core.tag_of(it, Loc.lang), 22, UI.INDIGO))
	_add_text(v, Core.desc_of(it, "vi"), Core.desc_of(it, "en"), 21)
	if kind == "legend":
		v.add_child(UI.label(Loc.t("sn_legend_note"), 17, UI.RED))
	var ep := str(it.get("ep", ""))
	if ep != "" and Data.episode_by_id.has(ep):
		var eb := UI.button(Loc.t("sn_open_lesson"), _open_codex.bind(ep), Vector2(0, 60))
		eb.name = "OpenLesson"
		_detail.add_child(UI.primary(eb))
	_detail.add_child(UI.label(Loc.t("sn_draft"), 16, UI.INK_SOFT))
	if Core.mark_seen(Save, id):
		_refresh_seen()
	if _list != null and _input != null and _input.text.strip_edges() == "":
		search_text("")


func _open_codex(ep: String) -> void:
	Fx.goto("codex", {"episode": ep, "back": "street_names"})


# ---- quiz -----------------------------------------------------------------------------------------

func start_quiz() -> void:
	_cur = ""
	_qs = Core.quiz(_d, _rng)
	_qi = 0
	_score = 0
	_show_question()


func _show_question() -> void:
	_clear()
	_answered = false
	var q: Dictionary = _qs[_qi]
	var it := Core.item(_d, str(q["id"]))
	_detail.add_child(UI.label(Loc.t("sn_q_head") % [_qi + 1, _qs.size()], 26, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	_detail.add_child(UI.label(Loc.t("sn_q_ask"), 22, UI.INDIGO))
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER_DARK, 0.5), UI.INDIGO, 12, 3, 12))
	_detail.add_child(box)
	box.add_child(UI.label(Core.name_of(it, Loc.lang), 32, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	var opts: Array = q["options"]
	for i in opts.size():
		var o := Core.item(_d, str(opts[i]))
		var b := UI.button(Core.tag_of(o, Loc.lang), answer.bind(i), Vector2(0, 60))
		b.name = "Choice%d" % i
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail.add_child(b)
		_choice_btns.append(b)
	_feedback = UI.label("", 20, UI.INK)
	_detail.add_child(_feedback)
	_next_btn = UI.button(Loc.t("sn_q_next") if _qi + 1 < _qs.size() else Loc.t("sn_q_finish"), _on_next, Vector2(0, 56))
	_next_btn.name = "QNext"
	_next_btn.visible = false
	_detail.add_child(_next_btn)
	_detail.add_child(UI.label(Loc.t("sn_draft"), 16, UI.INK_SOFT))


func answer(i: int) -> void:
	if _answered or _qi >= _qs.size():
		return
	_answered = true
	var q: Dictionary = _qs[_qi]
	var right := int(q["answer"])
	if i == right:
		_score += 1
		_feedback.text = Loc.t("sn_right")
		_feedback.add_theme_color_override("font_color", UI.GREEN)
	else:
		_feedback.text = Loc.t("sn_wrong") % Core.tag_of(Core.item(_d, str(q["options"][right])), Loc.lang)
		_feedback.add_theme_color_override("font_color", UI.RED)
	for b in _choice_btns:
		b.disabled = true
	_choice_btns[right].text = "✓ " + _choice_btns[right].text
	if i != right:
		_choice_btns[i].text = "✗ " + _choice_btns[i].text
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
	var learn: Array = []
	for q: Dictionary in _qs:
		var it := Core.item(_d, str(q["id"]))
		var line := {}
		for lang: String in ["vi", "en"]:
			line[lang] = "%s: %s" % [Core.name_of(it, lang), Core.tag_of(it, lang)]
			if str(it["k"]) == "legend":  # the truth label travels with the name
				line[lang] += " (%s)" % Loc.pick(Loc._ui["sn_kind_legend"], lang)
		learn.append(line)
	_columns.hide()
	Shell.finish(_page, {"won": _score > 0, "head": Loc.t("sn_result") % [_score, _qs.size()], "stars": _score, "stars_total": _qs.size(),
		"new_best": fresh, "best": Loc.t("sn_new_best") if fresh else Loc.t("sn_best") % [Core.best(Save), Core.QUIZ_LEN],
		"learn": learn, "note": Loc.t("sn_draft"),
		"buttons": [[Loc.t("sn_to_lookup"), _show_welcome, "quiet"], [Loc.t("sn_again"), start_quiz, "primary"]]})
	_end = _page.get_child(-1)
