extends Control
## "Tho van xua": reader for short public-domain Vietnamese historical texts, with hard-word cards,
## a fill-the-gap quiz (3 choices) and an order-the-lines game (4-line texts).
## Args: back (scene to return to, default "menu"), id (text to open at once), seed (int, for tests).
## Header, score plaque and end cards: game_shell.gd.
## Save keys: pm_read (ids read), pm_fill (id -> best correct count), pm_order (ids put in order).

const Poems := preload("res://src/core/poems.gd")
const Shell := preload("res://src/ui/game_shell.gd")

var args: Dictionary = {}
var _body: VBoxContainer
var _page: VBoxContainer
var _end: Control          # the end card, in the place of the text
var _plaque_on := true
var _score_lbl: Label
var _missed: Array = []    # gaps filled wrong in this round
var _scroll: ScrollContainer
var _cur := ""
var _seed := 0
# fill mode
var _qn := 0
var _right := 0
var _answered := false
# order mode
var _perm: Array = []
var _next_line := 0
var _tapped: Array = []


func _ready() -> void:
	var content := Shell.open(self, Loc.t("pm_title"), str(args.get("back", "menu")), {
		"help": Shell.steps([Loc.t("pm_intro"), Loc.t("pm_order_help")])})
	_page = content
	_seed = int(args.get("seed", Time.get_ticks_usec() % 100000))
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	_scroll.add_child(_body)
	var id := str(args.get("id", ""))
	if not Poems.get_text(id).is_empty():
		open_text(id)
	else:
		show_list()


func _clear() -> void:
	if _end != null:
		_page.remove_child(_end)
		_end.queue_free()
		_end = null
	_scroll.visible = true
	_readouts(false)
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_scroll.scroll_vertical = 0


## The plaque belongs to a round; a list or a card to read has none.
func _readouts(on: bool) -> void:
	if on != _plaque_on:
		_plaque_on = on
		_page.get_meta("shell").on_card(-1 if on else 1)


## End card of either game; the reading page stays one press away.
func _finish(spec: Dictionary, again: Array) -> void:
	_clear()
	_scroll.visible = false
	spec["buttons"] = [[Loc.t("pm_back_list"), show_list, "quiet"], [Loc.t("pm_tab_read"), show_read, ""], again]
	_end = Shell.finish(_page, spec).get_parent()


func _read_ids() -> Array:
	var v: Variant = Save.get_v("pm_read", [])
	return v if v is Array else []


func _mark_read(id: String) -> void:
	var r := _read_ids()
	if not r.has(id):
		r.append(id)
		Save.set_v("pm_read", r)


func show_list() -> void:
	_clear()
	_cur = ""
	var all := Poems.all()
	if all.is_empty():
		_body.add_child(UI.label(Loc.t("pm_empty"), 24))
		return
	_body.add_child(UI.label(Loc.t("pm_intro"), 21, Color(UI.INK, 0.85)))
	var read := _read_ids()
	var n_read := 0
	for e in all:
		if read.has(str(e["id"])):
			n_read += 1
	_body.add_child(UI.label(Loc.t("pm_done_n") % [n_read, all.size()], 19, UI.INDIGO))
	var first: Button = null
	for e in all:
		var id := str(e["id"])
		var mark := ("  ✓ " + Loc.t("pm_read_mark")) if read.has(id) else ""
		var b := UI.button("%s  (%s)%s" % [Loc.pick(e["title"]), Loc.pick(e["year"]), mark], func(): open_text(id), Vector2(0, 64))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_body.add_child(b)
		if first == null:
			first = b
	if first:
		_focus.call_deferred(first)


func open_text(id: String) -> void:
	if Poems.get_text(id).is_empty():
		return
	_cur = id
	show_read()


func _header(tab: String) -> void:
	_clear()
	var e := Poems.get_text(_cur)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	_body.add_child(row)
	row.add_child(UI.button(Loc.t("pm_back_list"), show_list, Vector2(150, 56)))
	var tabs: Array = [["read", "pm_tab_read", show_read], ["fill", "pm_tab_fill", start_fill]]
	if Poems.can_order(_cur):
		tabs.append(["order", "pm_tab_order", start_order])
	var first: Button = null
	for t in tabs:
		var b := UI.button(Loc.t(str(t[1])), t[2], Vector2(120, 56))
		if str(t[0]) == tab:
			UI.selected(b)
		else:
			first = first if first else b
		row.add_child(b)
	_body.add_child(UI.label(Loc.pick(e["title"]), 32, UI.RED))
	if first:
		_focus.call_deferred(first)


# ---- reading ----

func show_read() -> void:
	_header("read")
	var e := Poems.get_text(_cur)
	_mark_read(_cur)
	_body.add_child(UI.label(Loc.t("pm_by") % Loc.pick(e["author"]) + "   " + Loc.t("pm_when") % Loc.pick(e["year"]), 19, UI.INDIGO))
	_body.add_child(UI.rich(UI.kind_badge(str(e["kind"])), 20))
	_body.add_child(UI.label(Loc.t("pm_original") + ": " + Loc.pick(e["form"]), 18, Color(UI.INK, 0.7)))
	var verse := VBoxContainer.new()
	verse.add_theme_constant_override("separation", 6)
	for ln in e["lines"]:
		var l := UI.label(str(ln), 28, UI.INK)
		verse.add_child(l)
	var pn := UI.panel(verse)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	_section(Loc.t("pm_modern"), str(e["modern"].get("vi", "")), 22)
	if Loc.lang == "en" or Loc.bilingual:
		_section(Loc.t("pm_english"), str(e["translation"].get("en", "")), 21)
	_section(Loc.t("pm_about"), Loc.pick(e["about"]), 21)
	_body.add_child(UI.label(Loc.t("pm_terms"), 20, UI.INDIGO))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	_body.add_child(flow)
	var def := UI.label("", 21, UI.INK)
	var def_pn := UI.panel(def)
	def_pn.visible = false
	def_pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for t in e["terms"]:
		var term: Dictionary = t
		flow.add_child(UI.button(str(term["w"]), func():
			def.text = "%s: %s" % [term["w"], Loc.pick(term)]
			def_pn.visible = true, Vector2(0, 56)))
	_body.add_child(def_pn)
	_body.add_child(UI.label(Loc.t("pm_source") % str(e["source"]), 15, Color(UI.INK, 0.6)))


func _section(title: String, text: String, size: int) -> void:
	_body.add_child(UI.label(title, 18, UI.INDIGO))
	_body.add_child(UI.label(text, size, UI.INK))


# ---- fill the gap ----

func start_fill() -> void:
	_qn = 0
	_right = 0
	_missed.clear()
	_score_lbl = Shell.stat(_page, "score", "star", 28)
	_show_question()


func _show_question() -> void:
	_header("fill")
	_readouts(true)
	_score_lbl.text = str(_right)
	_answered = false
	var total := Poems.question_count(_cur)
	var q := Poems.question(_cur, _qn, _seed)
	if q.is_empty():
		_body.add_child(UI.label(Loc.t("pm_empty"), 22))
		return
	_body.add_child(UI.label(Loc.t("pm_q") % [_qn + 1, total], 22, UI.INDIGO))
	var verse := VBoxContainer.new()
	verse.add_theme_constant_override("separation", 6)
	for i in (q["lines"] as Array).size():
		var l := UI.label(str(q["lines"][i]), 26, UI.RED if i == int(q["line"]) else UI.INK)
		verse.add_child(l)
	var pn := UI.panel(verse)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	var fb := UI.label("", 22, UI.INK)
	var nb := UI.primary(UI.button(Loc.t("pm_next") if _qn + 1 < total else Loc.t("pm_finish"), _after_question, Vector2(0, 60)))
	nb.visible = false
	var opts: Array[Button] = []
	for i in (q["choices"] as Array).size():
		var idx := i
		var b := UI.button("%d. %s" % [i + 1, str(q["choices"][i])], func(): pass, Vector2(0, 60))
		b.pressed.connect(func():
			if _answered:
				return
			_answered = true
			var ok: bool = idx == int(q["answer"])
			if ok:
				_right += 1
				_score_lbl.text = str(_right)
				Shell.bump(_score_lbl)
				Sfx.play("good")
				fb.text = Loc.t("pm_right")
				fb.add_theme_color_override("font_color", UI.GREEN)
			else:
				_missed.append(q)
				Sfx.play("bad")
				fb.text = Loc.t("pm_wrong") % str(q["word"])
				fb.add_theme_color_override("font_color", UI.RED)
			for o in opts:
				o.disabled = true
			nb.visible = true
			nb.grab_focus())
		opts.append(b)
		_body.add_child(b)
	_body.add_child(fb)
	_body.add_child(nb)
	if not opts.is_empty():
		_focus.call_deferred(opts[0])


func _after_question() -> void:
	_qn += 1
	if _qn < Poems.question_count(_cur):
		_show_question()
		return
	var best := int(Save.get_v("pm_fill", {}).get(_cur, 0)) if Save.get_v("pm_fill", {}) is Dictionary else 0
	if _right > best:
		var d: Dictionary = Save.get_v("pm_fill", {}) if Save.get_v("pm_fill", {}) is Dictionary else {}
		d[_cur] = _right
		Save.set_v("pm_fill", d)
	var total := Poems.question_count(_cur)
	var won := _right * 2 >= total
	var learn: Array = []
	for q: Dictionary in _missed:
		learn.append("%s\n[color=#%s]%s[/color]" % [str(q["lines"][int(q["line"])]), UI.GREEN.to_html(false), str(q["word"])])
	_finish({"won": won, "head": Loc.t("pm_score") % [_right, total], "score": _right, "score_fmt": "%d/" + str(total),
		"seal": Shell.tier(won, _right > best, _right, total), "learn": learn}, [Loc.t("pm_again"), start_fill, "primary"])


# ---- order the lines ----

func start_order() -> void:
	_seed += 1
	var n: int = Poems.get_text(_cur)["lines"].size()
	_perm = Poems.shuffled(n, _seed)
	_next_line = 0
	_tapped.clear()
	_show_order()


func _show_order() -> void:
	var e := Poems.get_text(_cur)
	if _next_line >= _perm.size():  # the reward is the whole text, in its right order
		_finish({"won": true, "head": Loc.t("pm_order_done"), "learn_title": Loc.pick(e["title"]), "learn": e["lines"]},
			[Loc.t("pm_shuffle"), start_order, "primary"])
		return
	_header("order")
	_body.add_child(UI.label(Loc.t("pm_order_help"), 20, Color(UI.INK, 0.85)))
	_body.add_child(UI.label(Loc.t("pm_order_next") % (_next_line + 1), 22, UI.INDIGO))
	var first: Button = null
	for slot in _perm.size():
		var li: int = _perm[slot]
		var placed := _tapped.has(li)
		var txt := ("%d. %s" % [li + 1, str(e["lines"][li])]) if placed else str(e["lines"][li])
		var b := UI.button(txt, func(): _tap_line(li), Vector2(0, 60))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = placed
		_body.add_child(b)
		if not placed and first == null:
			first = b
	if first:
		_focus.call_deferred(first)


func _tap_line(li: int) -> void:
	if _next_line >= _perm.size() or _tapped.has(li):
		return
	if li == _next_line:
		Sfx.play("good")
		_tapped.append(li)
		_next_line += 1
		if _next_line >= _perm.size():
			var d: Variant = Save.get_v("pm_order", [])
			var arr: Array = d if d is Array else []
			if not arr.has(_cur):
				arr.append(_cur)
				Save.set_v("pm_order", arr)
		_show_order()
	else:
		Sfx.play("bad")
		Fx.main.toast(Loc.t("pm_order_oops"), UI.RED)


func _focus(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree():
		c.grab_focus()
