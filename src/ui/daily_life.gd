extends Control
## "Đời sống xưa" (everyday life): for 10 periods, 6 cards each (food, clothes, homes, work, school and
## festivals, travel). Every card has a label (history / debated / fiction), a source note, a code-drawn
## icon and a "Then vs now" box. Plus a 10-question "Which period?" quiz built from the cards.
## Logic: src/core/daily_life.gd. Data: src/data/daily_life.json (AI draft, check: true, needs a teacher's
## review; see docs/research/daily_life.md). Save keys: dl_seen, dl_best.
## Args: back (scene to return to, default "explore"), period (period id to open first), quiz (true = start the quiz).

const Shell := preload("res://src/ui/game_shell.gd")
const Core := preload("res://src/core/daily_life.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const ACCENTS: Array[Color] = [UI.RED, UI.INDIGO, UI.GREEN, Color("a8761a")]
const ICON := 120.0

var args: Dictionary = {}
var _d: Dictionary = {}
var _pid := ""
var _theme := ""
var _list_btns: Dictionary = {}   # period id -> button
var _seen_lbl: Label
var _content: VBoxContainer
var _main: Control              # list and cards; steps aside for the end card
var _end: Control
var _score_lbl: Label           # in the plaque
var _plaque_on := true
var _scroll: ScrollContainer
var _detail: VBoxContainer
var _in_quiz := false
var _rng := RandomNumberGenerator.new()
var _qs: Array = []
var _qi := 0
var _score := 0
var _answered := false
var _choice_btns: Array[Button] = []
var _feedback: Label
var _next_btn: Button


func _ready() -> void:
	_rng.randomize()
	_d = Core.load_all()
	var content := Shell.open(self, Loc.t("dlife_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("dlife_intro")])})
	_content = content
	content.add_theme_constant_override("separation", 8)
	if Core.cards(_d).is_empty():
		content.add_child(UI.label(Loc.t("dlife_empty"), 26, UI.RED))
		return
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 14)
	content.add_child(hb)
	_main = hb
	_build_list(hb)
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
	var want := str(args.get("period", ""))
	if bool(args.get("quiz", false)):
		start_quiz()
	else:
		show_period(want if not Core.period(_d, want).is_empty() else str(Core.periods(_d)[0]["id"]))


func _narrow() -> bool:
	return get_viewport_rect().size.x < 1000.0


# ---- period list ----------------------------------------------------------------------------------

func _build_list(hb: HBoxContainer) -> void:
	var lp := PanelContainer.new()
	lp.custom_minimum_size = Vector2(250 if _narrow() else 340, 0)
	hb.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lp.add_child(lv)
	lv.add_child(UI.button(Loc.t("dlife_quiz_btn"), start_quiz, Vector2(0, 56)))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)
	for p: Dictionary in Core.periods(_d):
		var id := str(p["id"])
		var b := UI.button("%s\n%s" % [Loc.pick(p), Loc.pick({"vi": p.get("years_vi", ""), "en": p.get("years_en", "")})], show_period.bind(id), Vector2(0, 68))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(b)
		_list_btns[id] = b
	_seen_lbl = UI.label("", 16, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	lv.add_child(_seen_lbl)
	_refresh_seen()


func _refresh_seen() -> void:
	_seen_lbl.text = Loc.t("dlife_seen") % [Core.seen(Save).size(), Core.cards(_d).size()]


func _mark_list() -> void:
	for id: String in _list_btns:
		var b: Button = _list_btns[id]
		UI.selected(b, id == _pid and not _in_quiz)


## The score plaque belongs to the quiz: reading pages go without it.
func _show_plaque(on: bool) -> void:
	if on == _plaque_on:
		return
	_plaque_on = on
	_content.get_meta("shell").on_card(-1 if on else 1)


func _drop_end() -> void:
	if _end != null:
		_content.remove_child(_end)
		_end.queue_free()
		_end = null
	_main.visible = true


func _clear() -> void:
	_drop_end()
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	_choice_btns.clear()
	_scroll.scroll_vertical = 0


# ---- cards ----------------------------------------------------------------------------------------

func show_period(id: String, theme: String = "") -> void:
	_in_quiz = false
	_pid = id
	var cs := Core.cards_of(_d, id)
	if cs.is_empty():
		return
	if theme == "" or Core.card(_d, "%s_%s" % [id, theme]).is_empty():
		theme = str(cs[0]["t"])
	_theme = theme
	_clear()
	_show_plaque(false)
	_mark_list()
	var p := Core.period(_d, id)
	var idx := Core.periods(_d).find(p)
	var accent: Color = ACCENTS[idx % ACCENTS.size()]
	var head := UI.label(Loc.pick(p), 32, accent, HORIZONTAL_ALIGNMENT_LEFT, false)
	_detail.add_child(head)
	_detail.add_child(UI.label(Loc.pick({"vi": p.get("years_vi", ""), "en": p.get("years_en", "")}), 19, UI.INK_SOFT))
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	_detail.add_child(tabs)
	for c: Dictionary in cs:
		var t := str(c["t"])
		var b := UI.button(Loc.t("dlife_theme_" + t), show_period.bind(id, t), Vector2(110, 56))
		if t == theme:
			UI.selected(b)
		tabs.add_child(b)
	var cur := Core.card(_d, "%s_%s" % [id, theme])
	_add_card(cur, accent)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 10)
	_detail.add_child(nav)
	var at := cs.find(cur)
	var prev_t := str(cs[(at - 1 + cs.size()) % cs.size()]["t"])
	var next_t := str(cs[(at + 1) % cs.size()]["t"])
	var pb := UI.button("< " + Loc.t("dlife_prev"), show_period.bind(id, prev_t), Vector2(0, 56))
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(pb)
	var nb := UI.button(Loc.t("dlife_next") + " >", show_period.bind(id, next_t), Vector2(0, 56))
	nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(nb)
	_detail.add_child(UI.label(Loc.t("dlife_draft"), 16, UI.INK_SOFT))
	if Core.mark_seen(Save, str(cur["id"])):
		_refresh_seen()


func _add_card(c: Dictionary, accent: Color) -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER_DARK, 0.5), accent, 12, 3, 12))
	_detail.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	box.add_child(v)
	v.add_child(UI.label(Loc.t("dlife_theme_" + str(c["t"])), 26, accent, HORIZONTAL_ALIGNMENT_LEFT, false))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	row.add_child(_icon(str(c["icon"]), accent))
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 6)
	row.add_child(tv)
	tv.add_child(_kind_label(str(c["kind"])))
	_add_text(tv, Core.text(c, "vi"), Core.text(c, "en"), 21)
	if bool(c.get("thin", false)):
		tv.add_child(UI.label(Loc.t("dlife_thin"), 17, UI.RED))
	var src := UI.label("%s: %s" % [Loc.t("dlife_source"), str(c.get("src", ""))], 15, UI.INK_SOFT)
	v.add_child(src)
	# Then vs now
	var pair: BoxContainer = VBoxContainer.new() if _narrow() else HBoxContainer.new()
	pair.add_theme_constant_override("separation", 10)
	v.add_child(pair)
	var p := Core.period(_d, str(c["p"]))
	pair.add_child(_mini_panel(Loc.t("dlife_then") + " - " + Loc.pick(p), _first_sentence(Core.text(c, Loc.lang)), UI.INDIGO))
	pair.add_child(_mini_panel(Loc.t("dlife_now"), Core.now_text(c, Loc.lang), UI.GREEN))


func _first_sentence(s: String) -> String:
	var i := s.find(". ")
	return s if i < 0 else s.substr(0, i + 1)


func _mini_panel(head: String, body: String, col: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER, 0.8), col, 10, 2, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	pc.add_child(v)
	v.add_child(UI.label(head, 18, col))
	v.add_child(UI.label(body, 18))
	return pc


## Text in the chosen language, and the other one beneath it in bilingual mode.
func _add_text(into: Control, vi: String, en: String, size: int) -> void:
	var d := {"vi": vi, "en": en}
	into.add_child(UI.label(Loc.pick(d), size))
	if Loc.bilingual and Loc.pick(d, Loc.other()) != "":
		into.add_child(UI.label(Loc.pick(d, Loc.other()), maxi(size - 3, 15), UI.INK_SOFT))


func _kind_label(kind: String) -> Label:
	var col := UI.GREEN
	var sym := "●"
	match kind:
		"disputed":
			col = Color("a8761a")
			sym = "◐"
		"fiction":
			col = UI.INDIGO
			sym = "◇"
	return UI.label("%s %s" % [sym, Loc.t("dlife_kind_" + kind)], 18, col, HORIZONTAL_ALIGNMENT_LEFT, false)


# ---- quiz -----------------------------------------------------------------------------------------

func start_quiz() -> void:
	_in_quiz = true
	_qs = Core.quiz(_d, _rng)
	_qi = 0
	_score = 0
	_score_lbl = Shell.stat(_content, "score", "coin")
	_score_lbl.text = "0/%d" % _qs.size()
	_show_plaque(true)
	_mark_list()
	_show_question()


func _show_question() -> void:
	_clear()
	_answered = false
	var q: Dictionary = _qs[_qi]
	var c := Core.card(_d, str(q["card"]))
	_detail.add_child(UI.label(Loc.t("dlife_q_head") % [_qi + 1, _qs.size()], 26, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	_detail.add_child(UI.label(Loc.t("dlife_q_ask"), 22, UI.INDIGO))
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER_DARK, 0.5), UI.INDIGO, 12, 3, 12))
	_detail.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	row.add_child(_icon(str(c["icon"]), UI.INDIGO))
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 6)
	row.add_child(tv)
	tv.add_child(UI.label(Loc.t("dlife_theme_" + str(c["t"])), 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false))
	_add_text(tv, Core.masked(c, "vi"), Core.masked(c, "en"), 21)
	var opts: Array = q["options"]
	for i in opts.size():
		var p := Core.period(_d, str(opts[i]))
		var b := UI.button(Loc.pick(p), answer.bind(i), Vector2(0, 60))
		b.name = "Choice%d" % i
		_detail.add_child(b)
		_choice_btns.append(b)
	if not _choice_btns.is_empty() and is_inside_tree():
		_choice_btns[0].grab_focus()
	_feedback = UI.label("", 20, UI.INK)
	_detail.add_child(_feedback)
	_next_btn = UI.button(Loc.t("dlife_q_next") if _qi + 1 < _qs.size() else Loc.t("dlife_q_finish"), _on_next, Vector2(0, 56))
	_next_btn.name = "QNext"
	_next_btn.visible = false
	_detail.add_child(_next_btn)
	_detail.add_child(UI.label(Loc.t("dlife_draft"), 16, UI.INK_SOFT))


func answer(i: int) -> void:
	if _answered or _qi >= _qs.size():
		return
	_answered = true
	var q: Dictionary = _qs[_qi]
	var ok := i == int(q["answer"])
	if ok:
		_score += 1
		_score_lbl.text = "%d/%d" % [_score, _qs.size()]
		Shell.bump(_score_lbl)
		_feedback.text = Loc.t("dlife_right")
		_feedback.add_theme_color_override("font_color", UI.GREEN)
	else:
		var right := Core.period(_d, str(q["options"][int(q["answer"])]))
		_feedback.text = Loc.t("dlife_wrong") % Loc.pick(right)
		_feedback.add_theme_color_override("font_color", UI.RED)
	for b in _choice_btns:
		b.disabled = true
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
	var home := _pid if _pid != "" else str(Core.periods(_d)[0]["id"])
	_main.visible = false
	_end = Shell.finish(_content, {"won": _score * 2 >= _qs.size(), "head": Loc.t("dlife_result") % [_score, _qs.size()],
		"score": _score, "score_fmt": "%d/" + str(_qs.size()), "new_best": fresh,
		"best": Loc.t("dlife_new_best") if fresh else Loc.t("dlife_best") % [Core.best(Save), Core.QUIZ_LEN], "note": Loc.t("dlife_draft"),
		"buttons": [[Loc.t("dlife_to_cards"), show_period.bind(home), "quiet"], [Loc.t("dlife_again"), start_quiz, "primary", "Again"]]}).get_parent()


# ---- icons ----------------------------------------------------------------------------------------

func _icon(kind: String, accent: Color) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(ICON, ICON) if not _narrow() else Vector2(84, 84)
	c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(UI.PAPER, 0.9))
		c.draw_rect(Rect2(Vector2.ZERO, c.size), UI.INK, false, 2.0)
		draw_icon(c, kind, Rect2(Vector2.ONE * 6.0, c.size - Vector2.ONE * 12.0), accent))
	return c


static func _pt(r: Rect2, x: float, y: float) -> Vector2:
	return r.position + Vector2(x, y) * r.size


static func _poly(ci: CanvasItem, r: Rect2, pts: Array, fill: Color, line: bool = true) -> void:
	var a := PackedVector2Array()
	for p: Vector2 in pts:
		a.append(_pt(r, p.x, p.y))
	ci.draw_colored_polygon(a, fill)
	if line:
		a.append(a[0])
		ci.draw_polyline(a, UI.INK, 2.0, true)


static func _rect(ci: CanvasItem, r: Rect2, x: float, y: float, w: float, h: float, fill: Color) -> void:
	var rr := Rect2(_pt(r, x, y), Vector2(w, h) * r.size)
	ci.draw_rect(rr, fill)
	ci.draw_rect(rr, UI.INK, false, 2.0)


static func _arc_pts(cx: float, cy: float, rx: float, ry: float, a0: float, a1: float, n: int = 16) -> Array:
	var out: Array = []
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		out.append(Vector2(cx + cos(a) * rx, cy + sin(a) * ry))
	return out


## Simple pictures drawn from polygons, rectangles and circles (no image files).
static func draw_icon(ci: CanvasItem, kind: String, r: Rect2, accent: Color) -> void:
	var wood := Color("a9743a")
	var cream := Color("f7efd8")
	var water := Color("5b86a8")
	match kind:
		"bowl":
			_poly(ci, r, _arc_pts(0.5, 0.52, 0.3, 0.2, PI, TAU), cream)
			_poly(ci, r, _arc_pts(0.5, 0.5, 0.4, 0.36, 0.0, PI), accent)
			ci.draw_line(_pt(r, 0.62, 0.08), _pt(r, 0.8, 0.5), wood, 4.0)
			ci.draw_line(_pt(r, 0.7, 0.06), _pt(r, 0.88, 0.46), wood, 4.0)
		"tunic":
			_poly(ci, r, [Vector2(0.3, 0.15), Vector2(0.42, 0.15), Vector2(0.5, 0.3), Vector2(0.58, 0.15), Vector2(0.7, 0.15), Vector2(0.94, 0.36), Vector2(0.82, 0.52), Vector2(0.73, 0.44), Vector2(0.73, 0.88), Vector2(0.27, 0.88), Vector2(0.27, 0.44), Vector2(0.18, 0.52), Vector2(0.06, 0.36)], accent)
			ci.draw_line(_pt(r, 0.5, 0.3), _pt(r, 0.5, 0.88), UI.INK, 2.0)
		"stilt":
			_poly(ci, r, [Vector2(0.06, 0.4), Vector2(0.22, 0.12), Vector2(0.78, 0.12), Vector2(0.94, 0.4)], wood)
			_rect(ci, r, 0.2, 0.4, 0.6, 0.22, cream)
			for x in [0.24, 0.46, 0.7]:
				_rect(ci, r, x, 0.62, 0.06, 0.3, wood)
			ci.draw_line(_pt(r, 0.84, 0.62), _pt(r, 0.94, 0.92), UI.INK, 3.0)
			_rect(ci, r, 0.44, 0.46, 0.12, 0.16, accent)
		"tile_house":
			_poly(ci, r, [Vector2(0.04, 0.46), Vector2(0.3, 0.14), Vector2(0.7, 0.14), Vector2(0.96, 0.46)], accent)
			_rect(ci, r, 0.14, 0.46, 0.72, 0.42, cream)
			_rect(ci, r, 0.42, 0.58, 0.16, 0.3, wood)
		"tube_house":
			_rect(ci, r, 0.3, 0.1, 0.4, 0.82, cream)
			_rect(ci, r, 0.26, 0.06, 0.48, 0.07, accent)
			for y in [0.2, 0.42, 0.64]:
				_rect(ci, r, 0.38, y, 0.24, 0.12, water)
			_rect(ci, r, 0.42, 0.8, 0.16, 0.12, wood)
			_rect(ci, r, 0.08, 0.5, 0.18, 0.42, Color("e9d9b0"))
			_rect(ci, r, 0.74, 0.4, 0.18, 0.52, Color("e9d9b0"))
		"village":
			_poly(ci, r, [Vector2(0.04, 0.48), Vector2(0.2, 0.22), Vector2(0.4, 0.22), Vector2(0.54, 0.48)], accent)
			_rect(ci, r, 0.1, 0.48, 0.38, 0.28, cream)
			_poly(ci, r, [Vector2(0.52, 0.56), Vector2(0.66, 0.34), Vector2(0.82, 0.34), Vector2(0.96, 0.56)], accent)
			_rect(ci, r, 0.58, 0.56, 0.32, 0.22, cream)
			ci.draw_polyline(PackedVector2Array([_pt(r, 0.02, 0.88), _pt(r, 0.25, 0.82), _pt(r, 0.5, 0.9), _pt(r, 0.75, 0.82), _pt(r, 0.98, 0.88)]), water, 4.0, true)
		"castle":
			_rect(ci, r, 0.08, 0.36, 0.84, 0.54, Color("c9bba0"))
			for x in [0.08, 0.28, 0.48, 0.68, 0.84]:
				_rect(ci, r, x, 0.24, 0.08, 0.12, Color("c9bba0"))
			_poly(ci, r, [Vector2(0.38, 0.9), Vector2(0.38, 0.62)] + _arc_pts(0.5, 0.62, 0.12, 0.14, PI, TAU, 8) + [Vector2(0.62, 0.9)], Color("5a4030"))
			_poly(ci, r, [Vector2(0.5, 0.04), Vector2(0.5, 0.24), Vector2(0.72, 0.14)], accent)
		"plough":
			ci.draw_line(_pt(r, 0.08, 0.86), _pt(r, 0.92, 0.86), wood, 5.0)
			var arc := PackedVector2Array()
			for p: Vector2 in _arc_pts(0.46, 0.5, 0.34, 0.3, PI * 0.9, PI * 2.0 + 0.2, 20):
				arc.append(_pt(r, p.x, p.y))
			ci.draw_polyline(arc, Color("8a8f98"), 6.0, true)
			ci.draw_line(_pt(r, 0.82, 0.52), _pt(r, 0.9, 0.84), wood, 7.0)
			for x in [0.14, 0.24]:
				ci.draw_line(_pt(r, x, 0.86), _pt(r, x, 0.52), UI.GREEN, 3.0)
				DrawKit.disc(ci, _pt(r, x, 0.5), 5.0, Color("d9a12b"))
		"anvil":
			_poly(ci, r, [Vector2(0.1, 0.3), Vector2(0.9, 0.3), Vector2(0.78, 0.46), Vector2(0.64, 0.5), Vector2(0.7, 0.72), Vector2(0.84, 0.84), Vector2(0.16, 0.84), Vector2(0.3, 0.72), Vector2(0.36, 0.5), Vector2(0.22, 0.46)], Color("6b7078"))
			ci.draw_line(_pt(r, 0.3, 0.08), _pt(r, 0.56, 0.26), wood, 6.0)
			_poly(ci, r, [Vector2(0.18, 0.04), Vector2(0.34, 0.0), Vector2(0.4, 0.16), Vector2(0.24, 0.2)], accent)
		"coin":
			DrawKit.disc(ci, _pt(r, 0.5, 0.5), r.size.x * 0.4, Color("d9a12b"))
			ci.draw_arc(_pt(r, 0.5, 0.5), r.size.x * 0.4, 0.0, TAU, 32, UI.INK, 2.0, true)
			_rect(ci, r, 0.4, 0.4, 0.2, 0.2, cream)
		"stall":
			for i in 4:
				var x0 := 0.08 + i * 0.21
				_poly(ci, r, [Vector2(x0, 0.2), Vector2(x0 + 0.21, 0.2), Vector2(x0 + 0.21, 0.38), Vector2(x0, 0.38)], accent if i % 2 == 0 else cream)
			_rect(ci, r, 0.1, 0.38, 0.05, 0.5, wood)
			_rect(ci, r, 0.85, 0.38, 0.05, 0.5, wood)
			_rect(ci, r, 0.1, 0.62, 0.8, 0.1, wood)
			DrawKit.disc(ci, _pt(r, 0.36, 0.56), 9.0, Color("d9a12b"))
			DrawKit.disc(ci, _pt(r, 0.52, 0.56), 9.0, UI.GREEN)
			DrawKit.disc(ci, _pt(r, 0.68, 0.56), 9.0, UI.RED)
		"scroll":
			_rect(ci, r, 0.2, 0.14, 0.6, 0.72, cream)
			_rect(ci, r, 0.14, 0.08, 0.72, 0.09, wood)
			_rect(ci, r, 0.14, 0.83, 0.72, 0.09, wood)
			for y in [0.28, 0.42, 0.56, 0.7]:
				ci.draw_line(_pt(r, 0.3, y), _pt(r, 0.7, y), accent, 3.0)
		"drum":
			_poly(ci, r, [Vector2(0.16, 0.3), Vector2(0.84, 0.3), Vector2(0.72, 0.62), Vector2(0.78, 0.9), Vector2(0.22, 0.9), Vector2(0.28, 0.62)], Color("b0793a"))
			_poly(ci, r, _arc_pts(0.5, 0.3, 0.34, 0.14, 0.0, TAU, 24), Color("c9964f"))
			var star: Array = []
			for i in 16:
				var a := TAU * i / 16.0
				var rad := 0.11 if i % 2 == 0 else 0.045
				star.append(Vector2(0.5 + cos(a) * rad * 1.4, 0.3 + sin(a) * rad * 0.6))
			_poly(ci, r, star, Color("8a5a24"), false)
		"boat":
			_poly(ci, r, [Vector2(0.06, 0.52), Vector2(0.94, 0.52), Vector2(0.8, 0.76), Vector2(0.2, 0.76)], wood)
			ci.draw_line(_pt(r, 0.5, 0.52), _pt(r, 0.5, 0.12), UI.INK, 3.0)
			_poly(ci, r, [Vector2(0.52, 0.14), Vector2(0.52, 0.48), Vector2(0.84, 0.48)], accent)
			ci.draw_polyline(PackedVector2Array([_pt(r, 0.02, 0.84), _pt(r, 0.2, 0.78), _pt(r, 0.4, 0.86), _pt(r, 0.6, 0.78), _pt(r, 0.8, 0.86), _pt(r, 0.98, 0.8)]), water, 4.0, true)
		"train":
			_rect(ci, r, 0.08, 0.36, 0.56, 0.34, accent)
			_rect(ci, r, 0.64, 0.24, 0.26, 0.46, Color("4a4f58"))
			_rect(ci, r, 0.12, 0.22, 0.1, 0.14, Color("4a4f58"))
			_rect(ci, r, 0.7, 0.3, 0.14, 0.14, water)
			for x in [0.2, 0.4, 0.6, 0.78]:
				DrawKit.disc(ci, _pt(r, x, 0.76), 8.0, UI.INK)
			ci.draw_line(_pt(r, 0.02, 0.86), _pt(r, 0.98, 0.86), UI.INK, 3.0)
		_:
			DrawKit.disc(ci, _pt(r, 0.5, 0.5), r.size.x * 0.3, accent)
