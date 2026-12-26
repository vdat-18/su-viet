extends Control
## "Tiếng xưa": a listening room for 10 traditional instruments. Each has a code-drawn picture, a short
## description, who played it and when, and a short tone synthesised in code (cached; plays only on a tap).
## The flute and the zither also get a 5-note pentatonic keyboard. Plus a 4-question "Which instrument?" quiz.
## Logic: src/core/instruments.gd. Data: src/data/instruments.json (AI draft, check: true).
## Args: back (scene to return to, default "explore"), instrument (id to open first), quiz (true = start the quiz).
## Static screen: nothing runs per frame.

const Shell := preload("res://src/ui/game_shell.gd")
const Core := preload("res://src/core/instruments.gd")
const ACCENTS: Array[Color] = [UI.RED, UI.INDIGO, UI.GREEN, Color("a8761a")]

var args: Dictionary = {}
var _d: Dictionary = {}
var _id := ""
var _list_btns: Dictionary = {}
var _seen_lbl: Label
var _scroll: ScrollContainer
var _detail: VBoxContainer
var _player: AudioStreamPlayer
var _cache: Dictionary = {}
var _in_quiz := false
var _rng := RandomNumberGenerator.new()
var _qs: Array = []
var _qi := 0
var _score := 0
var _answered := false
var _choice_btns: Array[Button] = []
var _feedback: Label
var _next_btn: Button
var _status: Label
var _host: VBoxContainer     # page content: list and cards, or the end card
var _main: Control
var _end: Control
var _missed: Array = []      # clues of the instruments not recognised in this round


func _ready() -> void:
	_rng.randomize()
	_d = Core.load_all()
	_player = AudioStreamPlayer.new()
	add_child(_player)
	var content := Shell.open(self, Loc.t("ins_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("ins_intro"), Loc.t("ins_keys_note")])})
	_host = content
	content.add_theme_constant_override("separation", 8)
	if Core.instruments(_d).is_empty():
		content.add_child(UI.label(Loc.t("ins_empty"), 26, UI.RED))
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
	var want := str(args.get("instrument", ""))
	if bool(args.get("quiz", false)):
		start_quiz()
	else:
		show_instrument(want if not Core.inst(_d, want).is_empty() else str(Core.instruments(_d)[0]["id"]))


func _narrow() -> bool:
	return get_viewport_rect().size.x < 1000.0


func _build_list(hb: HBoxContainer) -> void:
	var lp := PanelContainer.new()
	lp.custom_minimum_size = Vector2(230 if _narrow() else 320, 0)
	hb.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lp.add_child(lv)
	lv.add_child(UI.button(Loc.t("ins_quiz_btn"), start_quiz, Vector2(0, 56)))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)
	for i: Dictionary in Core.instruments(_d):
		var id := str(i["id"])
		var b := UI.button(Loc.pick(i), show_instrument.bind(id), Vector2(0, 60))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(b)
		_list_btns[id] = b
	_seen_lbl = UI.label("", 16, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	lv.add_child(_seen_lbl)
	_refresh_seen()


func _refresh_seen() -> void:
	_seen_lbl.text = Loc.t("ins_seen") % [Core.seen(Save).size(), Core.instruments(_d).size()]


func _mark_list() -> void:
	for id: String in _list_btns:
		var on: bool = id == _id and not _in_quiz
		var b: Button = _list_btns[id]
		UI.selected(b, on)


## The end card stands in place of the screen's own scroller.
func _drop_end() -> void:
	if _end != null:
		_host.remove_child(_end)
		_end.queue_free()
		_end = null
	_main.visible = true


func _clear() -> void:
	_drop_end()
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	_choice_btns.clear()
	_status = null
	_scroll.scroll_vertical = 0


# ---- sound ----------------------------------------------------------------------------------------------

func _stream(key: String, make: Callable) -> AudioStreamWAV:
	if not _cache.has(key):
		_cache[key] = Core.to_wav(make.call())
	return _cache[key]


func _play(s: AudioStreamWAV) -> bool:
	var v := Core.volume(Save)
	if v <= 0.0:
		return false
	_player.stream = s
	_player.volume_db = linear_to_db(clampf(v * 0.9, 0.0001, 1.0))
	_player.play()
	return true


func play_lick(id: String) -> bool:
	var i := Core.inst(_d, id)
	if i.is_empty():
		return false
	var ok := _play(_stream("lick_" + id, func(): return Core.render_lick(i)))
	if _status != null:
		_status.text = Loc.t("ins_playing") if ok else Loc.t("ins_muted")
	if ok and Core.mark_seen(Save, id):
		_refresh_seen()
	return ok


func play_key(id: String, degree: int) -> bool:
	var i := Core.inst(_d, id)
	if i.is_empty():
		return false
	var ok := _play(_stream("key_%s_%d" % [id, degree], func(): return Core.render_key(i, degree)))
	if _status != null:
		_status.text = "" if ok else Loc.t("ins_muted")
	return ok


# ---- cards ----------------------------------------------------------------------------------------------

func show_instrument(id: String) -> void:
	var i := Core.inst(_d, id)
	if i.is_empty():
		return
	_in_quiz = false
	_id = id
	_clear()
	_mark_list()
	var idx := Core.instruments(_d).find(i)
	var accent: Color = ACCENTS[idx % ACCENTS.size()]
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER_DARK, 0.5), accent, 12, 3, 12))
	_detail.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	box.add_child(v)
	v.add_child(UI.label(Loc.pick(i), 32, accent, HORIZONTAL_ALIGNMENT_LEFT, false))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	row.add_child(_icon(id, accent))
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 6)
	row.add_child(tv)
	tv.add_child(UI.label("%s: %s" % [Loc.t("ins_people"), Core.text(i, "people", Loc.lang)], 19, UI.INDIGO))
	tv.add_child(UI.label("%s: %s" % [Loc.t("ins_era"), Core.text(i, "era", Loc.lang)], 19, UI.INDIGO))
	_add_text(v, Core.text(i, "desc", "vi"), Core.text(i, "desc", "en"), 21)
	v.add_child(UI.label("%s: %s" % [Loc.t("ins_source"), str(i.get("src", ""))], 15, UI.INK_SOFT))
	var lb := UI.primary(UI.button(Loc.t("ins_listen"), play_lick.bind(id), Vector2(0, 60)))
	lb.name = "ListenBtn"
	_detail.add_child(lb)
	_status = UI.label("", 17, UI.INK_SOFT)
	_detail.add_child(_status)
	if Core.has_keys(i):
		_add_keys(i)
	_detail.add_child(UI.label(Loc.t("ins_draft"), 16, UI.INK_SOFT))


func _add_keys(i: Dictionary) -> void:
	_detail.add_child(UI.label(Loc.t("ins_keys_head"), 22, UI.RED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_detail.add_child(row)
	for k in Core.NOTE_COUNT:
		var b := UI.button(Loc.t("ins_key_%d" % k), play_key.bind(str(i["id"]), k), Vector2(0, 72 + k * 0))
		b.name = "Key%d" % k
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = false
		row.add_child(b)
	_detail.add_child(UI.label(Loc.t("ins_keys_note"), 15, UI.INK_SOFT))


## Text in the chosen language, and the other one beneath it in bilingual mode.
func _add_text(into: Control, vi: String, en: String, size: int) -> void:
	var d := {"vi": vi, "en": en}
	into.add_child(UI.label(Loc.pick(d), size))
	if Loc.bilingual and Loc.pick(d, Loc.other()) != "":
		into.add_child(UI.label(Loc.pick(d, Loc.other()), maxi(size - 3, 15), UI.INK_SOFT))


# ---- quiz -----------------------------------------------------------------------------------------------

func start_quiz() -> void:
	_in_quiz = true
	_qs = Core.quiz(_d, _rng)
	_qi = 0
	_score = 0
	_missed.clear()
	_mark_list()
	_show_question()


func _show_question() -> void:
	_clear()
	_answered = false
	var q: Dictionary = _qs[_qi]
	var i := Core.inst(_d, str(q["id"]))
	_detail.add_child(UI.label(Loc.t("ins_q_head") % [_qi + 1, _qs.size()], 26, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	_detail.add_child(UI.label(Loc.t("ins_q_ask"), 22, UI.INDIGO))
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.box(Color(UI.PAPER_DARK, 0.5), UI.INDIGO, 12, 3, 12))
	_detail.add_child(box)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 6)
	box.add_child(tv)
	_add_text(tv, Core.text(i, "clue", "vi"), Core.text(i, "clue", "en"), 21)
	_status = UI.label("", 17, UI.INK_SOFT)
	var lb := UI.button(Loc.t("ins_listen"), play_lick.bind(str(q["id"])), Vector2(0, 56))
	lb.name = "QListen"
	_detail.add_child(lb)
	_detail.add_child(_status)
	var opts: Array = q["options"]
	for k in opts.size():
		var b := UI.button(Loc.pick(Core.inst(_d, str(opts[k]))), answer.bind(k), Vector2(0, 60))
		b.name = "Choice%d" % k
		_detail.add_child(b)
		_choice_btns.append(b)
	_feedback = UI.label("", 20, UI.INK)
	_detail.add_child(_feedback)
	_next_btn = UI.button(Loc.t("ins_q_next") if _qi + 1 < _qs.size() else Loc.t("ins_q_finish"), _on_next, Vector2(0, 56))
	_next_btn.name = "QNext"
	_next_btn.visible = false
	_detail.add_child(_next_btn)
	_detail.add_child(UI.label(Loc.t("ins_draft"), 16, UI.INK_SOFT))


func answer(k: int) -> void:
	if _answered or _qi >= _qs.size():
		return
	_answered = true
	var q: Dictionary = _qs[_qi]
	if k == int(q["answer"]):
		_score += 1
		_feedback.text = Loc.t("ins_right")
		_feedback.add_theme_color_override("font_color", UI.GREEN)
	else:
		var i := Core.inst(_d, str(q["id"]))
		_missed.append({"vi": "%s: %s" % [i["vi"], Core.text(i, "clue", "vi")], "en": "%s: %s" % [i["en"], Core.text(i, "clue", "en")]})
		_feedback.text = Loc.t("ins_wrong") % Loc.pick(Core.inst(_d, str(q["id"])))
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
	_main.visible = false
	_end = Shell.finish(_host, {"won": _score * 2 >= _qs.size(), "head": Loc.t("ins_result") % [_score, _qs.size()],
		"score": _score, "score_fmt": "%d/" + str(_qs.size()), "new_best": fresh,
		"best": Loc.t("ins_new_best") if fresh else Loc.t("ins_best") % [Core.best(Save), Core.QUIZ_LEN],
		"learn": _missed, "note": Loc.t("ins_draft"),
		"buttons": [[Loc.t("ins_to_cards"), show_instrument.bind(_id if _id != "" else str(Core.instruments(_d)[0]["id"])), "quiet"],
			[Loc.t("ins_again"), start_quiz, "primary"]]}).get_parent()


# ---- icons (drawn once) ---------------------------------------------------------------------------------

func _icon(kind: String, accent: Color) -> Control:
	var c := Control.new()
	var sz := 84.0 if _narrow() else 120.0
	c.custom_minimum_size = Vector2(sz, sz)
	c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(UI.PAPER, 0.9))
		c.draw_rect(Rect2(Vector2.ZERO, c.size), UI.INK, false, 2.0)
		draw_icon(c, kind, Rect2(Vector2.ONE * 6.0, c.size - Vector2.ONE * 12.0), accent))
	return c


static func _pt(r: Rect2, x: float, y: float) -> Vector2:
	return r.position + Vector2(x, y) * r.size


static func _ln(ci: CanvasItem, r: Rect2, a: Vector2, b: Vector2, col: Color, w: float) -> void:
	ci.draw_line(_pt(r, a.x, a.y), _pt(r, b.x, b.y), col, w)


static func _box(ci: CanvasItem, r: Rect2, x: float, y: float, w: float, h: float, fill: Color) -> void:
	var rr := Rect2(_pt(r, x, y), Vector2(w, h) * r.size)
	ci.draw_rect(rr, fill)
	ci.draw_rect(rr, UI.INK, false, 2.0)


static func _disc(ci: CanvasItem, r: Rect2, x: float, y: float, rad: float, fill: Color) -> void:
	var p := _pt(r, x, y)
	var rr := rad * r.size.x
	ci.draw_circle(p, rr, fill)
	ci.draw_arc(p, rr, 0.0, TAU, 28, UI.INK, 2.0, true)


## Simple pictures from rectangles, lines and circles (no image files).
static func draw_icon(ci: CanvasItem, kind: String, r: Rect2, accent: Color) -> void:
	var wood := Color("a9743a")
	var cream := Color("f7efd8")
	var bronze := Color("c9964f")
	match kind:
		"trongdong":
			_box(ci, r, 0.12, 0.2, 0.76, 0.14, bronze)
			var pts := PackedVector2Array([_pt(r, 0.2, 0.34), _pt(r, 0.8, 0.34), _pt(r, 0.7, 0.62), _pt(r, 0.76, 0.88), _pt(r, 0.24, 0.88), _pt(r, 0.3, 0.62)])
			ci.draw_colored_polygon(pts, Color("b0793a"))
			ci.draw_polyline(pts, UI.INK, 2.0, true)
			for k in 8:
				var a := TAU * k / 8.0
				ci.draw_line(_pt(r, 0.5, 0.27), _pt(r, 0.5 + cos(a) * 0.3, 0.27 + sin(a) * 0.05), Color("8a5a24"), 2.0)
		"danbau":
			_box(ci, r, 0.06, 0.55, 0.88, 0.18, wood)
			_ln(ci, r, Vector2(0.1, 0.6), Vector2(0.9, 0.6), cream, 2.0)
			_ln(ci, r, Vector2(0.8, 0.55), Vector2(0.92, 0.2), UI.INK, 4.0)
			_disc(ci, r, 0.14, 0.64, 0.05, accent)
		"saotruc":
			_box(ci, r, 0.05, 0.42, 0.9, 0.16, Color("d9c27a"))
			for x in [0.3, 0.42, 0.54, 0.66, 0.78]:
				_disc(ci, r, x, 0.5, 0.025, UI.INK)
			_ln(ci, r, Vector2(0.2, 0.42), Vector2(0.2, 0.58), UI.GREEN, 3.0)
		"dantranh":
			var pts2 := PackedVector2Array([_pt(r, 0.06, 0.4), _pt(r, 0.94, 0.28), _pt(r, 0.94, 0.78), _pt(r, 0.06, 0.7)])
			ci.draw_colored_polygon(pts2, wood)
			ci.draw_polyline(pts2, UI.INK, 2.0, true)
			for k in 8:
				var f := float(k) / 7.0
				_ln(ci, r, Vector2(0.12, lerpf(0.44, 0.67, f)), Vector2(0.9, lerpf(0.32, 0.74, f)), cream, 2.0)
		"dannguyet":
			_disc(ci, r, 0.32, 0.62, 0.26, wood)
			_disc(ci, r, 0.32, 0.62, 0.08, UI.INK)
			_ln(ci, r, Vector2(0.5, 0.5), Vector2(0.94, 0.14), UI.INK, 6.0)
			_ln(ci, r, Vector2(0.3, 0.62), Vector2(0.94, 0.14), cream, 2.0)
		"dannhi":
			_box(ci, r, 0.38, 0.62, 0.24, 0.26, wood)
			_ln(ci, r, Vector2(0.5, 0.62), Vector2(0.5, 0.08), UI.INK, 5.0)
			_ln(ci, r, Vector2(0.48, 0.62), Vector2(0.48, 0.1), cream, 2.0)
			_ln(ci, r, Vector2(0.14, 0.34), Vector2(0.86, 0.5), accent, 4.0)
		"trongcom":
			_box(ci, r, 0.2, 0.3, 0.6, 0.4, Color("b0793a"))
			_box(ci, r, 0.1, 0.26, 0.1, 0.48, Color("e9d9b0"))
			_box(ci, r, 0.8, 0.26, 0.1, 0.48, Color("e9d9b0"))
			_disc(ci, r, 0.15, 0.5, 0.03, cream)
			_ln(ci, r, Vector2(0.2, 0.4), Vector2(0.8, 0.4), accent, 3.0)
			_ln(ci, r, Vector2(0.2, 0.6), Vector2(0.8, 0.6), accent, 3.0)
		"trung":
			_ln(ci, r, Vector2(0.06, 0.8), Vector2(0.94, 0.8), wood, 5.0)
			_ln(ci, r, Vector2(0.06, 0.55), Vector2(0.94, 0.55), wood, 5.0)
			for k in 6:
				var h := 0.46 - k * 0.06
				_box(ci, r, 0.1 + k * 0.14, 0.78 - h, 0.1, h, Color("d9c27a"))
		"congchieng":
			_disc(ci, r, 0.5, 0.5, 0.42, bronze)
			_disc(ci, r, 0.5, 0.5, 0.26, Color("b0793a"))
			_disc(ci, r, 0.5, 0.5, 0.1, accent)
			_ln(ci, r, Vector2(0.5, 0.0), Vector2(0.5, 0.08), UI.INK, 3.0)
		"danda":
			for k in 6:
				var w := 0.34 + k * 0.1
				_box(ci, r, 0.12 + k * 0.01, 0.1 + k * 0.14, w, 0.1, Color("8a8f98"))
		_:
			_disc(ci, r, 0.5, 0.5, 0.3, accent)
